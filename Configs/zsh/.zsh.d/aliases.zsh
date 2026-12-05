alias -s json=jless
alias -s md=glow
alias -s go='$EDITOR'
alias -s rs='$EDITOR'
alias -s txt=bat
alias -s log=bat
alias -s py='$EDITOR'
alias -s js='$EDITOR'
alias -s ts='$EDITOR'
alias -s html=xdg-open

alias -g NE='2>/dev/null'
alias -g NO='>/dev/null'
alias -g NUL='>/dev/null 2>&1'
alias -g J='| jq'
alias -g C='| wl-copy'

alias c="clear"
alias s="fd -H -g"
alias rmf="rm -rf"
alias nv="nvim"
alias nvsu="sudoedit nvim"
alias zshconfig="nvim ~/.zshrc"
alias ls="eza --all --color=always --git --icons=always --no-time"
alias ff="fastfetch"
alias fb="flashback"
alias ds="du -h -s"
alias niriconfig="nvim ~/.config/niri/config.kdl"
alias umcfg="nvim ~/.config/umbriel/config.toml"
alias dysk="dysk -c disk+used+use+free+size"
alias anime="curd"
alias open="xdg-open"
alias dcu="docker compose up -d"
alias dcd="docker compose down"
alias cget="curl -sX GET -H 'Content-Type: application/json'"
alias cgetj="curl -sX GET -H 'Content-Type: application/json' | jq"
# (Usage: cpost url '{"name": "Alice"}')
alias cpost="curl -sX POST -H 'Content-Type: application/json' -d"
# (Usage: cmulti "file=@/path/to/img.png" url)
alias cmulti="curl -sX POST -F"
# (Usage: cform "username=johndoe&password=supersecret" url)
alias cform="curl -sX POST -d"
alias chead="curl -sI"
alias cdump="curl -i"
