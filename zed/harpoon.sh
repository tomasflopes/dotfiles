#!/bin/sh
# Harpoon for Zed: a per-project list of files you jump to with alt-1..5.
# Run by the "Harpoon: ..." tasks in tasks.json (keys in keymap.json).
#
#   harpoon.sh add  <project-root> <file>   add the current file (alt-a)
#   harpoon.sh go   <project-root> <N>      open entry N (alt-1..5)
#   harpoon.sh edit <project-root>          open the list to reorder/delete lines (alt-e)
#
# Lists live outside your projects, one per project folder:
#   ~/.local/share/zed-harpoon/<folder-name>-<hash of its path>.txt
# One path per line, relative to the project root. Blank lines and lines
# starting with # are skipped.

cmd="$1"; root="${2%/}"; arg="$3"
[ -n "$root" ] || { echo "harpoon: no project open" >&2; exit 1; }

dir="${XDG_DATA_HOME:-$HOME/.local/share}/zed-harpoon"
id=$(printf %s "$root" | shasum | cut -c1-10)
list="$dir/$(basename "$root")-$id.txt"
[ -f "$list" ] || { mkdir -p "$dir"; : > "$list"; }

zed_cli=$(command -v zed || echo /usr/local/bin/zed)

case "$cmd" in
  add)
    [ -n "$arg" ] || exit 0
    rel="${arg#"$root"/}"
    grep -qxF "$rel" "$list" || printf '%s\n' "$rel" >> "$list"
    ;;
  go)
    entry=$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$list" | sed -n "${arg}p")
    [ -n "$entry" ] || exit 0
    case "$entry" in /*) path="$entry" ;; *) path="$root/$entry" ;; esac
    [ -e "$path" ] && exec "$zed_cli" -a "$path"
    ;;
  edit)
    # drop the "# harpoon list for ..." header older versions wrote
    head -n 1 "$list" | grep -q '^# harpoon list for ' && sed -i '' 1d "$list" 2>/dev/null
    exec "$zed_cli" -a "$list"
    ;;
  *)
    echo "usage: harpoon.sh add|go|edit <project-root> [file|N]" >&2; exit 1 ;;
esac
