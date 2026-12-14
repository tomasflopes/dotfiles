#!/usr/bin/env bash
# Install every extension listed in extensions.txt (one id per line, # comments ok).
# Skips ones already installed and keeps going if one fails.
cd "$(dirname "$0")" || exit 1
command -v code >/dev/null || { echo "'code' not on PATH (VS Code: Cmd+Shift+P > Shell Command: Install 'code' command in PATH)"; exit 1; }

installed="$(code --list-extensions | tr '[:upper:]' '[:lower:]')"
failed=()
while IFS= read -r line || [ -n "$line" ]; do
  ext="$(echo "${line%%#*}" | xargs)"
  [ -z "$ext" ] && continue
  if grep -qxF "$(echo "$ext" | tr '[:upper:]' '[:lower:]')" <<<"$installed"; then
    echo "ok       $ext"
  else
    code --install-extension "$ext" </dev/null >/dev/null && echo "added    $ext" || { echo "FAILED   $ext"; failed+=("$ext"); }
  fi
done < extensions.txt

[ ${#failed[@]} -eq 0 ] || { echo; echo "Failed: ${failed[*]}"; exit 1; }
