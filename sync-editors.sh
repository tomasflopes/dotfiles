#!/usr/bin/env bash
# Sync nvim + Zed + IntelliJ config between this repo and the live app folders (macOS).
# VS Code was uninstalled (Dec 2026): vscode/ is kept as an archive and is no longer synced.
#
#   ./sync-editors.sh          # pull: live config  -> repo (default)
#   ./sync-editors.sh push     # push: repo -> live config (new machine; quit the IDEs first)
#
# Only an allowlist of files is copied, so things that can hold secrets or
# machine-specific state (VS Code mcp.json, IntelliJ security/github/database/
# other.xml, JDK tables, recent projects...) never reach the repo.

set -eo pipefail
MODE="${1:-pull}"
REPO="$(cd "$(dirname "$0")" && pwd)"
VSC_USER="$HOME/Library/Application Support/Code/User"
JB_ROOT="$HOME/Library/Application Support/JetBrains"
ZED_CFG="$HOME/.config/zed"   # Zed uses ~/.config/zed on macOS too
NVIM_CFG="$HOME/.config/nvim"

# IntelliJ: dirs copied whole, plus individual files from options/
JB_DIRS=(keymaps codestyles colors templates fileTemplates)
JB_OPTIONS=(editor.xml editor-font.xml ui.lnf.xml laf.xml colors.scheme.xml
            code.style.schemes.xml vim_settings.xml ide.general.xml console-font.xml
            terminal.xml editor.codeinsight.xml)

copy() { # copy SRC DST, skipping missing sources and identical files (symlinks)
  [ -e "$1" ] || return 0
  [ -e "$2" ] && [ "$1" -ef "$2" ] && return 0
  mkdir -p "$(dirname "$2")"
  rm -rf "$2"; cp -R "$1" "$2"
  echo "   $1 -> $2"
}

latest_idea_dir() { # newest IntelliJIdea*/IdeaIC* config dir by version
  local d
  for d in "$JB_ROOT"/IntelliJIdea* "$JB_ROOT"/IdeaIC*; do
    [ -d "$d" ] && echo "$d"
  done | sort | tail -1
  return 0
}

keymap_live() { # active-keymap file: options/mac/ on macOS, options/ elsewhere/older
  if [ -e "$1/options/mac/keymap.xml" ] || [ -d "$1/options/mac" ]; then
    echo "$1/options/mac/keymap.xml"
  else
    echo "$1/options/keymap.xml"
  fi
}

plugin_id() { # print the <id> of an installed plugin (dir or jar), fallback to its name
  local p="$1" jar id=""
  for jar in "$p"/lib/*.jar "$p"; do
    [ -f "$jar" ] || continue
    id="$(unzip -p "$jar" META-INF/plugin.xml 2>/dev/null | sed -n 's:.*<id>\(.*\)</id>.*:\1:p' | head -1 || true)"   # most jars have no plugin.xml: not an error
    [ -n "$id" ] && break
  done
  echo "${id:-$(basename "$p" .jar)}"
}

vscode_pull() {
  echo "==> VS Code (pull)"
  copy "$VSC_USER/settings.json"    "$REPO/vscode/settings.json"
  copy "$VSC_USER/keybindings.json" "$REPO/vscode/keybindings.json"
  copy "$VSC_USER/snippets"         "$REPO/vscode/snippets"
  if command -v code >/dev/null; then
    code --list-extensions | sort -f > "$REPO/vscode/extensions.txt"
    echo "   $(wc -l < "$REPO/vscode/extensions.txt" | tr -d ' ') extensions -> vscode/extensions.txt"
  else
    echo "   'code' not on PATH, extensions skipped (VS Code: Cmd+Shift+P > Shell Command: Install 'code' command in PATH)"
  fi
}

vscode_push() {
  echo "==> VS Code (push)"
  copy "$REPO/vscode/settings.json"    "$VSC_USER/settings.json"
  copy "$REPO/vscode/keybindings.json" "$VSC_USER/keybindings.json"
  copy "$REPO/vscode/snippets"         "$VSC_USER/snippets"
  "$REPO/vscode/install-extensions.sh"
}

nvim_pull() {
  echo "==> nvim (pull)"
  [ -d "$NVIM_CFG" ] || { echo "   skip $NVIM_CFG (not found)"; return 0; }
  # plugins live in ~/.local/share/nvim and are re-downloaded from lazy-lock.json
  rsync -a --delete --exclude='.git/' --exclude='.DS_Store' "$NVIM_CFG/" "$REPO/nvim/"
  echo "   $NVIM_CFG -> $REPO/nvim"
}

nvim_push() {
  echo "==> nvim (push)"
  mkdir -p "$NVIM_CFG"
  # never --delete on push: don't wipe local-only files
  rsync -a --exclude='.git/' --exclude='.DS_Store' "$REPO/nvim/" "$NVIM_CFG/"
  echo "   $REPO/nvim -> $NVIM_CFG"
}

zed_pull() {
  echo "==> Zed (pull)"
  # settings.json can hold API keys (language_models); check git diff before committing.
  # Don't pull while presentation mode is on, or the 150% font sizes get saved.
  copy "$ZED_CFG/settings.json" "$REPO/zed/settings.json"
  copy "$ZED_CFG/keymap.json"   "$REPO/zed/keymap.json"
  copy "$ZED_CFG/snippets"      "$REPO/zed/snippets"
  copy "$ZED_CFG/tasks.json"    "$REPO/zed/tasks.json"
  copy "$ZED_CFG/presentation-toggle.sh" "$REPO/zed/presentation-toggle.sh"
  copy "$ZED_CFG/harpoon.sh" "$REPO/zed/harpoon.sh"
}

zed_push() {
  echo "==> Zed (push)"   # extensions install themselves via auto_install_extensions
  copy "$REPO/zed/settings.json" "$ZED_CFG/settings.json"
  copy "$REPO/zed/keymap.json"   "$ZED_CFG/keymap.json"
  copy "$REPO/zed/snippets"      "$ZED_CFG/snippets"
  copy "$REPO/zed/tasks.json"    "$ZED_CFG/tasks.json"
  copy "$REPO/zed/presentation-toggle.sh" "$ZED_CFG/presentation-toggle.sh"
  copy "$REPO/zed/harpoon.sh" "$ZED_CFG/harpoon.sh"
}

intellij_pull() {
  local cfg; cfg="$(latest_idea_dir)"
  [ -n "$cfg" ] || { echo "==> IntelliJ: no config dir in $JB_ROOT, skipped"; return; }
  echo "==> IntelliJ (pull from $(basename "$cfg"))"
  for d in "${JB_DIRS[@]}"; do copy "$cfg/$d" "$REPO/intellij/$d"; done
  for f in "${JB_OPTIONS[@]}"; do copy "$cfg/options/$f" "$REPO/intellij/options/$f"; done
  copy "$(keymap_live "$cfg")" "$REPO/intellij/options/keymap.xml"
  if [ -d "$cfg/plugins" ]; then
    for p in "$cfg"/plugins/*; do if [ -e "$p" ]; then plugin_id "$p"; fi; done | sort -fu > "$REPO/intellij/plugins.txt"
    echo "   $(wc -l < "$REPO/intellij/plugins.txt" | tr -d ' ') plugins -> intellij/plugins.txt"
  fi
  copy "$HOME/.ideavimrc" "$REPO/.ideavimrc"
}

intellij_push() {
  local cfg; cfg="$(latest_idea_dir)"
  [ -n "$cfg" ] || { echo "==> IntelliJ: open IntelliJ once so it creates its config dir, then re-run"; return; }
  echo "==> IntelliJ (push to $(basename "$cfg"))"
  for d in "${JB_DIRS[@]}"; do copy "$REPO/intellij/$d" "$cfg/$d"; done
  for f in "${JB_OPTIONS[@]}"; do copy "$REPO/intellij/options/$f" "$cfg/options/$f"; done
  copy "$REPO/intellij/options/keymap.xml" "$(keymap_live "$cfg")"
  copy "$REPO/.ideavimrc" "$HOME/.ideavimrc"
  "$REPO/intellij/install-plugins.sh"
}

case "$MODE" in
  pull) nvim_pull; zed_pull; intellij_pull
        echo; echo "Review with: git -C \"$REPO\" diff --stat" ;;
  push) nvim_push; zed_push; intellij_push ;;
  *)    echo "usage: $0 [pull|push]"; exit 1 ;;
esac
