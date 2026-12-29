#!/usr/bin/env bash
#
# install.sh — set up this machine (macOS / Linux): link configs, install tools.
#
#   ./install.sh              shared tools only (use this on a work machine)
#   ./install.sh --personal   also installs Tailscale (macOS) and herdr
#
# Re-runnable and safe: backs up any existing real file before linking, and
# leaves tools that are already installed as they are.
#
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
PERSONAL=0
FAILED=""

usage() {
  echo "Usage: ./install.sh [--personal]"
  echo "  --personal   also install Tailscale (macOS) and herdr"
}

for arg in "$@"; do
  case "$arg" in
    --personal) PERSONAL=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

is_omarchy() { [ -d "$HOME/.local/share/omarchy" ]; }

# link <source-in-repo> <target-in-home>
link() {
  local src="$DOTFILES/$1"
  local dst="$2"

  if [ ! -e "$src" ]; then
    echo "  skip   $1 (not in repo)"
    return
  fi

  mkdir -p "$(dirname "$dst")"

  # If a real file/dir already exists (not our symlink), back it up.
  if [ -e "$dst" ] && [ ! -L "$dst" ]; then
    mkdir -p "$BACKUP_DIR"
    mv "$dst" "$BACKUP_DIR/"
    echo "  backup $dst -> $BACKUP_DIR/"
  fi

  ln -sfn "$src" "$dst"
  echo "  link   $1 -> $dst"
}

# try <name> <command...>: run an install step. If it fails, carry on with the
# rest and report it at the end.
try() {
  local name="$1"
  shift
  echo
  echo "Installing $name"
  if ! "$@"; then
    FAILED="$FAILED $name"
  fi
}

# Download an official install script completely, then run it with <shell>.
run_remote() {
  local url="$1" shell="$2" script status=0
  script="$(mktemp)"
  { curl -fsSL "$url" -o "$script" && "$shell" "$script"; } || status=$?
  rm -f "$script"
  return "$status"
}

load_brew() {
  local brew
  for brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -x "$brew" ]; then
      eval "$("$brew" shellenv)"
      return 0
    fi
  done
  return 1
}

install_homebrew() {
  run_remote https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh /bin/bash && load_brew
}

# --- Configs -----------------------------------------------------------------
echo "Linking dotfiles from $DOTFILES"

link "wezterm/wezterm.lua"     "$HOME/.config/wezterm/wezterm.lua"
if is_omarchy; then
  echo "  skip   git, zsh and starship (Omarchy has its own)"
else
  link "git/.gitconfig"          "$HOME/.gitconfig"
  link "git/.gitignore_global"   "$HOME/.gitignore_global"
  link "zsh/.zshrc"              "$HOME/.zshrc"
  link "starship/starship.toml"  "$HOME/.config/starship.toml"
fi

# --- Tools -------------------------------------------------------------------
export PATH="$HOME/.local/bin:$PATH"   # where Claude Code and herdr install

if [ "$(uname -s)" = Darwin ]; then
  load_brew || try "homebrew" install_homebrew
  if command -v brew >/dev/null; then
    try "mac-tools" brew bundle --no-upgrade --file="$DOTFILES/homebrew/Brewfile"
    if [ "$PERSONAL" = 1 ]; then
      try "mac-personal-tools" brew bundle --no-upgrade --file="$DOTFILES/homebrew/Brewfile.personal"
    fi
  fi
fi

# Claude Code updates itself when installed this way. herdr has `herdr update`.
if ! command -v claude >/dev/null; then
  try "claude-code" run_remote https://claude.ai/install.sh bash
fi
if [ "$PERSONAL" = 1 ] && ! command -v herdr >/dev/null; then
  try "herdr" run_remote https://herdr.dev/install.sh sh
fi

# --- Summary -----------------------------------------------------------------
echo
if [ -d "$BACKUP_DIR" ]; then
  echo "Existing files were backed up to $BACKUP_DIR"
fi
if [ -n "$FAILED" ]; then
  echo "These did not install:$FAILED. Scroll up for the reason, then run this again." >&2
  exit 1
fi
echo "Done. Open a new terminal to pick up the changes."
