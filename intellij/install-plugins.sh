#!/usr/bin/env bash
# Install every plugin id listed in plugins.txt. Quit IntelliJ first.
cd "$(dirname "$0")" || exit 1
IDEA="$(command -v idea || true)"
if [ -z "$IDEA" ]; then
  for app in "/Applications/IntelliJ IDEA.app" "/Applications/IntelliJ IDEA Ultimate.app" \
             "/Applications/IntelliJ IDEA CE.app" "$HOME/Applications/IntelliJ IDEA Ultimate.app" \
             "$HOME/Applications/IntelliJ IDEA.app"; do
    [ -x "$app/Contents/MacOS/idea" ] && IDEA="$app/Contents/MacOS/idea" && break
  done
fi
[ -n "$IDEA" ] || { echo "IntelliJ launcher not found (Toolbox: enable 'Generate shell scripts')"; exit 1; }
[ -s plugins.txt ] || { echo "plugins.txt is empty, run ../sync-editors.sh first"; exit 0; }

ids=()
while IFS= read -r line || [ -n "$line" ]; do
  id="$(echo "${line%%#*}" | xargs)"; [ -n "$id" ] && ids+=("$id")
done < plugins.txt
echo "Installing ${#ids[@]} plugins with $IDEA"
"$IDEA" installPlugins "${ids[@]}"
