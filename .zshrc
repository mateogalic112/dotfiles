HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS

fpath=("${HOMEBREW_PREFIX:-/opt/homebrew}/share/zsh/site-functions" $fpath)
autoload -Uz compinit
compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zcompdump"
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

bindkey -v
KEYTIMEOUT=20

FZF_SHELL="${HOMEBREW_PREFIX:-/opt/homebrew}/opt/fzf/shell"
if [ -d "$FZF_SHELL" ]; then
  source "$FZF_SHELL/completion.zsh"
  source "$FZF_SHELL/key-bindings.zsh"
fi

# fd respects .gitignore, keeping node_modules out of every picker
export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
export FZF_DEFAULT_OPTS='--height 60% --layout reverse --border --cycle'
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range :200 {}'"
export FZF_ALT_C_OPTS="--preview 'ls -la {}'"

eval "$(zoxide init zsh)"

# Sourcing nvm.sh costs ~1.4s, so it is deferred until a node tool is first
# called. The shims replace themselves with the real commands on first use.
NVM_SH="/opt/homebrew/opt/nvm/nvm.sh"
if [ -s "$NVM_SH" ]; then
  for cmd in nvm node npm npx corepack yarn; do
    eval "${cmd}() { unfunction nvm node npm npx corepack yarn; . \"${NVM_SH}\"; ${cmd} \"\$@\" }"
  done
  unset cmd
fi

# Run `nvm use` automatically when entering a directory that has an .nvmrc
# (searched upward). nvm is only loaded when an .nvmrc is found, so the lazy
# loader above still keeps startup fast everywhere else.
autoload -U add-zsh-hook
_nvmrc_auto_use() {
  local dir=$PWD nvmrc=
  while true; do
    if [[ -f $dir/.nvmrc ]]; then nvmrc=$dir/.nvmrc; break; fi
    [[ $dir == / ]] && break
    dir=${dir:h}
  done

  if [[ -n $nvmrc ]]; then
    local key="$nvmrc:$(<$nvmrc)"
    [[ $key == $_NVMRC_LAST ]] && return
    _NVMRC_LAST=$key
    nvm use --silent || echo "nvm: version in $nvmrc is not installed (run: nvm install)"
  elif [[ -n $_NVMRC_LAST ]]; then
    # Left a project: go back to the default version
    _NVMRC_LAST=
    nvm use default --silent
  fi
}
add-zsh-hook chpwd _nvmrc_auto_use
_nvmrc_auto_use

# Kill process on a port
kp() {
  lsof -ti:$1 | xargs kill -9
}

# Quick commit & push
gcap() {
  if [[ $# -eq 0 ]]; then
    echo "usage: gcap <commit message>" >&2
    return 1
  fi
  git add . && git commit -m "$*" && git push
}

# Open the nova workspace in tmux: backend (atlas-edge | nova-practice), frontend (shell | claude)
nova() {
  local session_name="nova"
  local projects="$HOME/projects/nova"

  if [[ -n "$TMUX" ]]; then
    echo "Already in a tmux session. Detach first or run from outside tmux."
    return 1
  fi

  if tmux has-session -t "$session_name" 2>/dev/null; then
    tmux attach-session -t "$session_name"
    return
  fi

  tmux new-session -d -s "$session_name" -n backend -c "$projects/atlas-edge" -x "$(tput cols)" -y "$(tput lines)"
  tmux split-window -h -t "$session_name":backend.1 -c "$projects/nova-practice"
  tmux send-keys -t "$session_name":backend.1 'git pull' C-m
  tmux send-keys -t "$session_name":backend.2 'git pull' C-m

  tmux new-window -t "$session_name" -n frontend -c "$projects/nova-web"
  tmux split-window -h -t "$session_name":frontend.1 -c "$projects/nova-web"
  tmux send-keys -t "$session_name":frontend.1 'git pull' C-m
  tmux send-keys -t "$session_name":frontend.2 'claude' C-m

  tmux select-window -t "$session_name":backend
  tmux select-pane -t "$session_name":backend.1

  tmux attach-session -t "$session_name"
}

# Open the nutripro workspace in tmux: backend (shell | claude), frontend (shell | claude)
nutri() {
  local session_name="nutripro"
  local projects="$HOME/projects"

  if [[ -n "$TMUX" ]]; then
    echo "Already in a tmux session. Detach first or run from outside tmux."
    return 1
  fi

  if tmux has-session -t "$session_name" 2>/dev/null; then
    tmux attach-session -t "$session_name"
    return
  fi

  tmux new-session -d -s "$session_name" -n backend -c "$projects/nutripro-backend" -x "$(tput cols)" -y "$(tput lines)"
  tmux split-window -h -t "$session_name":backend.1 -c "$projects/nutripro-backend"
  tmux send-keys -t "$session_name":backend.2 'claude' C-m

  tmux new-window -t "$session_name" -n frontend -c "$projects/nutripro-frontend"
  tmux split-window -h -t "$session_name":frontend.1 -c "$projects/nutripro-frontend"
  tmux send-keys -t "$session_name":frontend.2 'claude' C-m

  tmux select-window -t "$session_name":backend
  tmux select-pane -t "$session_name":backend.1

  tmux attach-session -t "$session_name"
}

eval "$(starship init zsh)"

ZSH_PLUGINS="${HOMEBREW_PREFIX:-/opt/homebrew}/share"

# Falls back to the completion system when nothing in history matches
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
source "$ZSH_PLUGINS/zsh-autosuggestions/zsh-autosuggestions.zsh"

# Bound after the source above, which is where autosuggest-accept comes from
bindkey '^Y' autosuggest-accept

# Must stay last: it wraps every widget defined before it
source "$ZSH_PLUGINS/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
