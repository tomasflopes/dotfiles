#!/usr/bin/env bash
# Sync shell/terminal/nvim config between this repo and the live locations (macOS),
# then run sync-editors.sh for VS Code + IntelliJ.
#
#   ./sync-dotfiles.sh          # pull: live config -> repo (default)
#   ./sync-dotfiles.sh push     # push: repo -> live config (new machine)

set -eo pipefail
MODE="${1:-pull}"
REPO="$(cd "$(dirname "$0")" && pwd)"

GHOSTTY_XDG="$HOME/.config/ghostty"
GHOSTTY_MAC="$HOME/Library/Application Support/com.mitchellh.ghostty"
NVIM="$HOME/.config/nvim"

# grab SRC DST [--delete]: rsync a file or dir, skipping missing sources
grab() {
  local src="$1" dst="$2" del="${3:-}"
  [ -e "$src" ] || { echo "   skip $src (not found)"; return 0; }
  mkdir -p "$(dirname "$dst")"
  if [ -d "$src" ]; then
    rsync -a $del --exclude='.git/' --exclude='.DS_Store' "$src/" "$dst/"
  else
    rsync -a "$src" "$dst"
  fi
  echo "   $src -> $dst"
}

pull() {
  echo "==> zsh / Ghostty / nvim (pull)"
  grab "$HOME/.zshrc" "$REPO/.zshrc"
  if grep -qiE '^[[:space:]]*export[[:space:]]+[A-Za-z_]*(cookie|token|secret|passw(or)?d|api_?key|session)[A-Za-z_]*=["'"'"']?[^"'"'"'$[:space:]]{8,}' "$REPO/.zshrc"; then
    echo "   WARNING: ~/.zshrc has a secret in it. Move it to ~/.zshrc.secrets before committing."
  fi
  if [ -d "$GHOSTTY_XDG" ]; then
    grab "$GHOSTTY_XDG" "$REPO/ghostty" --delete
  else
    grab "$GHOSTTY_MAC" "$REPO/ghostty" --delete
  fi
  grab "$NVIM" "$REPO/nvim" --delete   # plugins live in ~/.local/share/nvim and are re-downloaded
}

push() {
  echo "==> zsh / Ghostty / nvim (push)"
  grab "$REPO/.zshrc"  "$HOME/.zshrc"
  grab "$REPO/ghostty" "$GHOSTTY_XDG"   # never --delete on push: don't wipe local-only files
  grab "$REPO/nvim"    "$NVIM"
}

case "$MODE" in
  pull) pull ;;
  push) push ;;
  *)    echo "usage: $0 [pull|push]"; exit 1 ;;
esac

echo
"$REPO/sync-editors.sh" "$MODE"
