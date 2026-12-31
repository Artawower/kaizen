#!/usr/bin/env bash
set -euo pipefail

script="$(dirname "$0")/../dotfiles/dot_config/rift/scripts/executable_focus-edge.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH" calls="$tmp/calls"

tee "$tmp/rift-cli" >/dev/null <<'SH'
#!/bin/sh
set -eu
case "$*" in
  'query workspaces')
    printf '[{"is_active":true,"windows":[{"is_focused":true,"window_server_id":%s}]}]\n' "$focus" ;;
  'query layout')
    if [ -s "$calls" ]; then printf '%s\n' "$after"; else printf '%s\n' "$before"; fi ;;
  'execute window focus '*)
    echo "$*" >> "$calls"
    exit "${focus_status:-0}" ;;
  'execute workspace '*) echo "$*" >> "$calls" ;;
  *) exit 2 ;;
esac
SH
chmod +x "$tmp/rift-cli"

check() {
  local expected="execute window focus $1" status=0
  if [[ -n ${2:-} ]]; then expected+=$'\n'"execute workspace $2"; fi
  : > "$calls"
  sh "$script" "$1" || status=$?
  if [[ $(<"$calls") != "$expected" || $status != "${focus_status:-0}" ]]; then
    printf 'Expected: %s\nActual: %s (status %s)\n' "$expected" "$(<"$calls")" "$status" >&2
    exit 1
  fi
}

export focus before after
for mode in scrolling traditional; do
  for focus in 2 1 3; do
    before=$(jq -nc --arg mode "$mode" --argjson focus "$focus" '
      def id: {pid: 42, idx: .};
      def window: {node_type: "window", window_id: id, children: []};
      {mode: $mode, space_id: 1, workspace_id: 3, is_active_workspace: true,
       focused_window: ($focus | id), selected_window: ($focus | id),
       floating_windows: [], tiled_windows: [range(1;4) | id],
       container_tree: {layout_kind: "horizontal", children: [range(1;4) |
         if $mode == "scrolling" then {layout_kind: "vertical", children: [window]} else window end]}}')
    after=$before
    case $focus in
      2) check left; check right ;;
      1) check left prev; check right ;;
      3) check right next; check left ;;
    esac
  done
done

focus_status=1 check right
after=$(jq '.selected_window.idx = 2' <<< "$before")
check right
after=$(jq '.space_id = 2' <<< "$before")
check right
before=null after=null check right

before=$(jq '.floating_windows = [{pid: 7, idx: 4}]' <<< "$before")
after=$before
check right
before=$(jq '.floating_windows = [.focused_window] | .tiled_windows = [] | .selected_window = null | .container_tree = null' <<< "$before")
after=$before
check left prev

before=$(jq '.mode = "master_stack" | .tiled_windows = [.focused_window] | .floating_windows = []
  | .selected_window = .focused_window | .container_tree = {layout_kind: "horizontal", children: [
      {layout_kind: "vertical", children: [{node_type: "window", window_id: .focused_window}]},
      {layout_kind: "vertical", children: []}]}' <<< "$before")
after=$before
check right next
printf 'Rift horizontal focus and edge fallback checks passed\n'
