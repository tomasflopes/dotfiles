#!/bin/sh
# Toggle Zed "presentation" font sizes (150%) in ~/.config/zed/settings.json.
# Run by the "Toggle presentation mode" task (ctrl-s); Zed reloads settings on save.
# The original sizes are kept in .presentation-state until you toggle back.
S="$HOME/.config/zed/settings.json"
STATE="$HOME/.config/zed/.presentation-state"

get() { perl -ne "print \$1 and exit if /\"$1\":\\s*(\\d+(?:\\.\\d+)?)/" "$S"; }
set_size() { [ -n "$2" ] && perl -0pi -e "s/(\"$1\":\\s*)\\d+(?:\\.\\d+)?/\${1}$2/" "$S"; }

if [ -f "$STATE" ]; then
  . "$STATE"
  set_size buffer_font_size "$B"; set_size ui_font_size "$U"; set_size font_size "$T"
  rm -f "$STATE"
else
  B=$(get buffer_font_size); U=$(get ui_font_size); T=$(get font_size)  # font_size = terminal
  printf 'B=%s\nU=%s\nT=%s\n' "$B" "$U" "$T" > "$STATE"
  big() { [ -n "$1" ] && perl -e "printf '%d', $1 * 1.5 + 0.5"; }
  set_size buffer_font_size "$(big "$B")"; set_size ui_font_size "$(big "$U")"; set_size font_size "$(big "$T")"
fi
