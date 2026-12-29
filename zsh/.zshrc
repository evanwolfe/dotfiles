# ~/.zshrc — initial

# History
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS
setopt EXTENDED_HISTORY
setopt INC_APPEND_HISTORY

# Homebrew (macOS). A new Mac doesn't have it on PATH yet.
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# Claude Code and herdr install here
[[ -d ~/.local/bin ]] && export PATH="$HOME/.local/bin:$PATH"

# Load a zsh plugin from Homebrew or the Linux package folder, if installed
load_plugin() {
  local dir
  for dir in "${HOMEBREW_PREFIX:-/opt/homebrew}/share" /usr/share /usr/share/zsh/plugins; do
    if [[ -r "$dir/$1/$1.zsh" ]]; then
      source "$dir/$1/$1.zsh"
      return
    fi
  done
}

# Sensible defaults
export EDITOR="vim"
export CLICOLOR=1

# Aliases
alias ll='ls -lah'
alias gs='git status'

# Machine-specific, untracked overrides
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

# ── Autosuggestions (gray ghost text; accept with Right arrow) ─────────────
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#6e6a86"
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
load_plugin zsh-autosuggestions

# ── Up/Down = prefix history search ────────────────────────────────────────
# Type "az login" then press Up to cycle only matching past commands.
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search

# ── Starship prompt ────────────────────────────────────────────────────────
if command -v starship >/dev/null; then
  eval "$(starship init zsh)"
fi

# ── Syntax highlighting (must be last) ─────────────────────────────────────
load_plugin zsh-syntax-highlighting