#!/bin/sh
set -eu

direction="${1:?usage: focus-edge.sh left|right}"

case "$direction" in
  left)  side=0; fallback=prev ;;
  right) side=-1; fallback=next ;;
  *) echo "direction must be left or right" >&2; exit 2 ;;
esac

edge_window() {
  layout=$(rift-cli query layout) || return 1
  printf '%s\n' "$layout" | jq -c --argjson side "$side" '
    def edge:
      if .node_type == "window" then .window_id
      elif .layout_kind == "horizontal" or .layout_kind == "horizontal_stack" then
        .children | map(select(.window_id or (.children | length > 0))) | .[$side] | edge
      elif .layout_kind == "vertical" or .layout_kind == "vertical_stack" then
        .children[] | edge
      else empty end;

    .focused_window as $focus
    | select(.is_active_workspace and $focus != null)
    | select(
        (.floating_windows == [$focus] and .tiled_windows == []) or
        (.selected_window == $focus and (.mode == "scrolling" or .floating_windows == [])
         and any(.container_tree | edge; . == $focus))
      )
    | [.space_id, .workspace_id, $focus]
  '
}

before=$(edge_window) || before=
rift-cli execute window focus "$direction" >/dev/null

if [ -n "$before" ] && after=$(edge_window) && [ "$before" = "$after" ]; then
  rift-cli execute workspace "$fallback" >/dev/null
fi
