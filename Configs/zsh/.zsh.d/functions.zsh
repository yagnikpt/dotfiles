function clear-screen-and-scrollback() {
	echoti civis >"$TTY"
	printf '%b' '\e[H\e[2J\e[3J' >"$TTY"
	echoti cnorm >"$TTY"
	zle redisplay
}
zle -N clear-screen-and-scrollback
bindkey '^X^L' clear-screen-and-scrollback

_personal_pi_clip() {
	emulate -L zsh
	local types mime ext tmp_clip
	types=$(wl-paste --list-types 2>/dev/null) || types=""

	for mime ext in \
		'image/png' 'png' \
		'image/jpeg' 'jpg' \
		'image/webp' 'webp' \
		'image/gif' 'gif' \
		'image/bmp' 'bmp'; do
		if print -r -- "$types" | grep -qx "$mime"; then
			tmp_clip=$(mktemp --suffix=".$ext") || return 1
			if wl-paste -t "$mime" >"$tmp_clip" 2>/dev/null && [[ -s "$tmp_clip" ]]; then
				print -r -- "$tmp_clip"
				return 0
			fi
			rm -f "$tmp_clip"
		fi
	done

	local db="$HOME/.local/share/vicinae/clipboard.db"
	local data_dir="$HOME/.local/share/vicinae/clipboard-data"
	if [[ -r "$db" ]] && (($+commands[sqlite3])); then
		local offer_id
		local sql="PRAGMA busy_timeout = 1000; PRAGMA query_only = ON;
			SELECT d.id, d.mime_type
			FROM selection s
			JOIN data_offer d ON d.selection_id = s.id
			WHERE d.encryption_type = 0
			  AND d.mime_type IN ('image/png','image/jpeg','image/webp','image/gif','image/bmp')
			ORDER BY s.updated_at DESC, s.created_at DESC,
			  CASE d.mime_type
			    WHEN 'image/png' THEN 1
			    WHEN 'image/jpeg' THEN 2
			    WHEN 'image/webp' THEN 3
			    WHEN 'image/gif' THEN 4
			    WHEN 'image/bmp' THEN 5
			  END
			LIMIT 5;"
		while IFS='|' read -r offer_id mime; do
			[[ -n "$offer_id" && -f "$data_dir/$offer_id" ]] || continue
			case "$mime" in
			image/png) ext="png" ;;
			image/jpeg) ext="jpg" ;;
			image/webp) ext="webp" ;;
			image/gif) ext="gif" ;;
			image/bmp) ext="bmp" ;;
			*) continue ;;
			esac
			tmp_clip=$(mktemp --suffix=".$ext") || return 1
			if cp -- "$data_dir/$offer_id" "$tmp_clip" 2>/dev/null && [[ -s "$tmp_clip" ]]; then
				print -u2 "[clipboard has no image; using most recent image from history]"
				print -r -- "$tmp_clip"
				return 0
			fi
			rm -f "$tmp_clip"
		done < <(sqlite3 -noheader -separator '|' "$db" "$sql" 2>/dev/null)
	fi

	print -u2 "No image found in clipboard or clipboard history (types: ${types:-none})"
	return 1
}

_personal_pi() {
	emulate -L zsh
	local mode="$1"
	shift

	local -a extra_files args tmp_clips shots
	local tmp_clip

	while (($# > 0)); do
		case "$1" in
		-c | --clip)
			tmp_clip=$(_personal_pi_clip) || {
				((${#tmp_clips})) && rm -f "${tmp_clips[@]}"
				return 1
			}
			tmp_clips+=("$tmp_clip")
			extra_files+=("@$tmp_clip")
			shift
			;;
		-s | --latest)
			shots=(~/Pictures/Screenshots/*.(png|jpg|jpeg|webp|PNG|JPG|JPEG|WEBP)(N.om[1]))
			if ((${#shots} == 0)); then
				print -u2 "No screenshots found in ~/Pictures/Screenshots"
				((${#tmp_clips})) && rm -f "${tmp_clips[@]}"
				return 1
			fi
			extra_files+=("@${shots[1]}")
			shift
			;;
		@*)
			extra_files+=("$1")
			shift
			;;
		*)
			if [[ -f "$1" && "${1:l}" == *.(png|jpg|jpeg|gif|webp|bmp) ]]; then
				extra_files+=("@$1")
			else
				args+=("$1")
			fi
			shift
			;;
		esac
	done

	if ((${#args} == 0 && ${#extra_files} == 0)) && [[ -t 0 ]]; then
		print -u2 "Usage: ${funcstack[2]:-_personal_pi} [-c|--clip] [-s|--latest] [image_or_@file...] [prompt]"
		((${#tmp_clips})) && rm -f "${tmp_clips[@]}"
		return 1
	fi

	local sys_prompt="You are a personal assistant answering using Yagnik's attached context (bio, story, resume) and any attached screenshots or files. Output in a subtle, clean structure: prefer plain prose, short labeled lines, and simple '-' bullets. Avoid heavy markdown (no # headings, no tables, no horizontal rules, and avoid overusing **bold**)."

	local -a prompt_args
	case "$mode" in
	ask)
		if ((${#args} > 0)); then
			prompt_args=("${args[@]}")
		elif [[ -t 0 ]]; then
			prompt_args=("Help with what is shown in the attached image(s)/file(s).")
		fi
		;;
	form-text)
		if ((${#args} > 0)); then
			prompt_args=("Answer the following job application question concisely and authentically as Yagnik in simple text format (no markdown, simple list using '-' is allowed): ${(j: :)args}")
		else
			prompt_args=("Answer the job application question shown in the attached image(s) concisely and authentically as Yagnik in simple text format (no markdown, simple list using '-' is allowed).")
		fi
		;;
	form-md)
		if ((${#args} > 0)); then
			prompt_args=("Answer the following job application question concisely and authentically as Yagnik: ${(j: :)args}")
		else
			prompt_args=("Answer the job application question shown in the attached image(s) concisely and authentically as Yagnik.")
		fi
		;;
	esac

	{
		pi -p -nt --no-session \
			--no-mcp -ns -np -nc --no-themes \
			-ne -e "${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}/npm/node_modules/pi-agy-acp/index.ts" \
			--model antigravity-acp/gemini-4-hydrogen \
			--thinking low \
			--system-prompt "$sys_prompt" \
			@~/.personal-context/bio.md \
			@~/.personal-context/story.md \
			@~/.personal-context/resume.md \
			"${extra_files[@]}" \
			"${prompt_args[@]}"
	} always {
		((${#tmp_clips})) && rm -f "${tmp_clips[@]}"
	}
}

ask-me() {
	_personal_pi ask "$@"
}

form-ans() {
	_personal_pi form-text "$@"
}

form-ans-md() {
	_personal_pi form-md "$@"
}
