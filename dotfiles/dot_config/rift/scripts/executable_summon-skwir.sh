#!/bin/bash
set -euo pipefail

export PATH="${PATH:-/usr/bin:/bin}:/opt/homebrew/bin:/usr/local/bin"

for command in rift-cli jq; do
  command -v "$command" >/dev/null || { printf 'Missing command: %s\n' "$command" >&2; exit 1; }
done

displays="$(rift-cli query displays)"
display="$(printf '%s' "$displays" | jq -ec 'map(select(.is_active_context))[0] // error("No active Rift display")')"
uuid="$(printf '%s' "$display" | jq -r '.uuid')"
workspace="$(rift-cli query workspaces --display "$uuid" | jq -er 'map(select(.is_active))[0].index // error("No active Rift workspace")')"

find_window() {
  for screen in $(printf '%s' "$displays" | jq -r '.[].uuid'); do
    rift-cli query workspaces --display "$screen"
  done | jq -sc '[.[][] | .windows[]] | map(select(.bundle_id == "org.skwir.skwir" and .externally_managed == false)) | (map(select(.is_focused))[0] // .[0]) // empty'
}

window="$(find_window)"
if [ -z "$window" ]; then
  open -g -a /Applications/skwir.app
  osascript -l JavaScript -e 'ObjC.import("AppKit"); var apps = $.NSRunningApplication.runningApplicationsWithBundleIdentifier("org.skwir.skwir"); if (apps.count) apps.firstObject.unhide;' >/dev/null
  for ((attempt = 0; attempt < 50; attempt++)); do
    window="$(find_window)"
    [ -z "$window" ] || break
    sleep 0.1
  done
fi
[ -n "$window" ] || { printf 'skwir has no Rift-managed window to summon\n' >&2; exit 1; }

id="$(printf '%s' "$window" | jq -c '.id')"
idx="$(printf '%s' "$window" | jq -r '.id.idx')"
pid="$(printf '%s' "$window" | jq -r '.id.pid')"

rift-cli execute display move-window --uuid "$uuid" --window-id "$idx" >/dev/null
rift-cli execute display focus --uuid "$uuid" >/dev/null
rift-cli execute workspace move-window "$workspace" "$idx" >/dev/null

rift-cli execute window focus --window-id "$id" >/dev/null
float_requested=false
ready=false
for ((attempt = 0; attempt < 150; attempt++)); do
  window="$(rift-cli query windows --display "$uuid" | jq -c --argjson id "$id" 'map(select(.id == $id and .is_focused))[0] // empty')"
  if [ -n "$window" ]; then
    if [ "$(printf '%s' "$window" | jq -r '.is_floating')" = true ]; then
      ready=true
      break
    fi
    if [ "$float_requested" = false ]; then
      rift-cli execute window toggle-float >/dev/null
      float_requested=true
    fi
  fi
  sleep 0.02
done
[ "$ready" = true ] || { printf 'skwir did not become the focused floating window\n' >&2; exit 1; }

geometry="$(printf '%s\n%s' "$display" "$window" | jq -sr '
  .[0].frame as $d | .[1].frame as $w
  | ($d.size.width * 0.8 | floor) as $width | ($d.size.height * 0.8 | floor) as $height
  | [($d.origin.x + ($d.size.width - $width) / 2 | floor),
     ($d.origin.y + ($d.size.height - $height) / 2 | floor), $width, $height] as $target
  | if [$w.origin.x, $w.origin.y, $w.size.width, $w.size.height] == $target then empty
    else $target | map(tostring) | join(" ") end')"
[ -n "$geometry" ] || exit 0

osascript - "$pid" $geometry >/dev/null <<'APPLESCRIPT'
on run argv
  tell application "System Events"
    set targetProcess to first process whose unix id is ((item 1 of argv) as integer)
    set targetWindow to value of attribute "AXFocusedWindow" of targetProcess
    set size of targetWindow to {(item 4 of argv) as integer, (item 5 of argv) as integer}
    set position of targetWindow to {(item 2 of argv) as integer, (item 3 of argv) as integer}
  end tell
end run
APPLESCRIPT
