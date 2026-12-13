#!/usr/bin/env nu

const POOL = [a s d f g h j k l e r u i o w t y p n m c v b x z q 1 2 3 4 5 6 7 8 9]
const LATE = 1000000

def mru-file [] {
  $env.HOME | path join .local state tuios-jump.mru
}

def recent-ids [] {
  let path = (mru-file)
  if not ($path | path exists) { return [] }
  let lines = (open --raw $path | lines)
  if ($lines | length) > 2000 {
    ($lines | last 500 | str join "\n") + "\n" | save -f $path
  }
  $lines | reverse | uniq
}

def index-map [items: list] {
  $items | enumerate | reduce -f {} {|it, acc| $acc | upsert $it.item $it.index }
}

def now-sec [] {
  (date now | into int) // 1_000_000_000
}

def short-path [p: string] {
  if ($p | str starts-with $env.HOME) {
    "~" + ($p | str substring -g ($env.HOME | str length -g)..)
  } else {
    $p
  }
}

def clip [s: string, n: int] {
  if ($s | str length -g) > $n {
    ($s | str substring -g 0..($n - 2)) + "…"
  } else {
    $s
  }
}

def vlen [s: string] {
  $s | ansi strip | str length -g
}

def pad [s: string, n: int] {
  let len = (vlen $s)
  if $len >= $n { $s } else { $s + ('' | fill -w ($n - $len)) }
}

def dim [s: string] {
  $"(ansi dark_gray)($s)(ansi reset)"
}

def ago [ts: int, now: int] {
  let diff = $now - $ts
  if $diff < 60 {
    "now"
  } else if $diff < 3600 {
    $"($diff // 60)m"
  } else if $diff < 86400 {
    $"($diff // 3600)h"
  } else {
    $"($diff // 86400)d"
  }
}

def pane-title [p] {
  let name = ($p.name? | default "")
  let cmd = ($p.command? | default "")
  if ($name | is-empty) or ($name =~ '^[~/]') or ($name =~ ' - /') {
    if ($cmd | is-not-empty) {
      $cmd
    } else if $p.cwd == $env.HOME {
      "~"
    } else {
      $p.cwd | path basename
    }
  } else {
    $name
  }
}

def assign-keys [names: list<string>] {
  mut used = []
  mut keys = []
  for name in $names {
    let preferred = ($name | str lowercase | split chars | where $it =~ '^[a-z0-9]$')
    let key = ($preferred ++ $POOL | where {|k| $k not-in $used } | first)
    $used = ($used | append $key)
    $keys = ($keys | append $key)
  }
  $keys
}

def with-keys [items: list, keys: list<string>] {
  $items | zip $keys | each {|pair| $pair.0 | insert key $pair.1 }
}

def build-tabs [panes: list] {
  let by_ws = ($panes | group-by ws | items {|ws_name, ps|
    let sorted = ($ps | sort-by rank)
    let target = ($sorted | where focused | get -o 0 | default ($sorted | first))
    {
      id: $target.id
      session: $target.session
      ws_num: ($sorted | get ws_num | math min)
      label: $ws_name
      rank: ($sorted | get rank | math min)
      focused: ($sorted | any {|p| $p.focused })
      panes: $sorted
    }
  } | sort-by ws_num rank)

  let tkeys = (assign-keys ($by_ws | get label))
  with-keys $by_ws $tkeys
}

def parse-panes [recent: record] {
  ^tuios list-windows --all --json | from json | get panes | where workspace < 1000 | enumerate | each {|it|
    let p = $it.item
    let wsname = ($p.workspace_name? | default "")
    {
      id: $p.window_id
      session: $p.session
      ws_num: $p.workspace
      ws: (if ($wsname | is-empty) { $p.workspace | into string } else { $wsname })
      title: (pane-title $p)
      cwd: (short-path ($p.cwd? | default ""))
      state: ($p.agent_state? | default none)
      focused: ($p.focused? | default false)
      rank: ($recent | get -o $p.window_id | default ($LATE + $p.workspace * 1000 + $it.index))
    }
  }
}

def load-sessions [] {
  let cur = ($env.TUIOS_SESSION? | default "")
  let now = (now-sec)
  let recent = (index-map (recent-ids))
  let meta = (^tuios ls --json | from json)
  let panes = (parse-panes $recent)

  let grouped = ($panes | group-by session | items {|name, ps|
    let last = ($meta | where name == $name | get -o 0.last_active | default 0)
    let rank = ($ps | get rank | math min)
    let tabs = (build-tabs $ps)
    {
      name: $name
      current: ($name == $cur)
      last: $last
      sort_key: (if $rank < $LATE { $rank } else { $LATE + $now - $last })
      tabs: $tabs
      panes: ($ps | sort-by ws_num rank)
    }
  } | sort-by sort_key)

  with-keys $grouped (assign-keys ($grouped | get name))
}

def badge [state: string] {
  match $state {
    "working" => $"(ansi yellow)●(ansi reset)"
    "needs_input" | "blocked" => $"(ansi red_bold)!(ansi reset)"
    "error" => $"(ansi red)✗(ansi reset)"
    "done" => $"(ansi green)✓(ansi reset)"
    "idle" => $"(ansi dark_gray)○(ansi reset)"
    _ => " "
  }
}

def key-cap [k: string, active: bool] {
  let color = if $active { ansi magenta_bold } else { ansi yellow_bold }
  $"($color) ($k) (ansi reset)"
}

def session-status [panes: list] {
  let alerts = ($panes | where state in ["needs_input" "blocked" "error"] | length)
  let working = ($panes | where state == "working" | length)
  if $alerts > 0 {
    $" (ansi red_bold)!($alerts)(ansi reset)"
  } else if $working > 0 {
    $" (ansi yellow)●($working)(ansi reset)"
  } else {
    ""
  }
}

def draw [lines: list<string>] {
  print -n $"(ansi cursor_off)(ansi cursor_home)(ansi clear_entire_screen)($lines | str join "\n")"
}

def render-sessions [sessions: list] {
  let now = (now-sec)
  let max_name = ($sessions | each {|s| vlen $s.name } | math max) + 2
  let rows = ($sessions | each {|s|
    let dot = if $s.current { $"(ansi blue_bold)▍(ansi reset)" } else { " " }
    let name_color = if $s.current { ansi blue_bold } else { ansi default }
    let name = $"($name_color)(pad $s.name $max_name)(ansi reset)"
    let meta = (dim $"($s.tabs | length) tabs · (ago $s.last $now)")
    let status = (session-status $s.panes)
    $"  ($dot)(key-cap $s.key $s.current) ($name) ($meta)($status)"
  })
  draw ([
    ""
    $"  (ansi magenta_bold)❯ jump(ansi reset)  (dim 'select session')"
    ""
    ...$rows
    ""
    $"  (dim 'key session · / search · esc close')"
  ])
}

def render-tabs [session] {
  let all_panes = ($session.tabs | get panes | flatten)
  let max_title = ([($all_panes | each {|p| vlen (clip $p.title 32) } | math max) 16] | math max) + 2
  mut rows = []
  for t in $session.tabs {
    let dot = if $t.focused { $"(ansi blue_bold)▍(ansi reset)" } else { " " }
    $rows = ($rows | append $"  ($dot)(key-cap $t.key $t.focused) (ansi cyan_bold)($t.label)(ansi reset)")
    for p in $t.panes {
      let title = (pad (clip $p.title 32) $max_title)
      let path = (dim (clip $p.cwd 28))
      $rows = ($rows | append $"          (badge $p.state) ($title) ($path)")
    }
    $rows = ($rows | append "")
  }
  draw ([
    ""
    $"  (ansi magenta_bold)❯ jump(ansi reset) (dim '›') (ansi blue_bold)($session.name)(ansi reset) (dim '· tabs')"
    ""
    ...$rows
    $"  (dim 'key tab · / search · esc back')"
  ])
}

def read-key [] {
  let e = (input listen --types [key])
  let code = ($e.code? | default "" | into string | str lowercase)
  let mods = ($e.modifiers? | default [])
  if $code == "c" and ($mods | any {|m| ($m | into string | str lowercase) =~ "control" }) {
    "esc"
  } else {
    $code
  }
}

def quit [] {
  print -n $"(ansi cursor_on)"
  exit 0
}

def go [target] {
  ^tuios focus-window -s $target.session $target.id o+e>| ignore
  if $target.session != ($env.TUIOS_SESSION? | default "") {
    ^tuios switch-session $target.session o+e>| ignore
  }
  quit
}

def search [panes: list] {
  print -n $"(ansi cursor_on)(ansi cursor_home)(ansi clear_entire_screen)"
  let pick = ($panes | input list --fuzzy --no-footer --display {|p| $"($p.session) › ($p.ws) › ($p.title)  ($p.cwd)" })
  if ($pick | is-not-empty) { go $pick }
}

def main [] {
  let sessions = (load-sessions)
  if ($sessions | is-empty) { exit 0 }
  let all_panes = ($sessions | get panes | flatten)
  mut selected_name = ""

  loop {
    if ($selected_name | is-empty) {
      render-sessions $sessions
      let k = (read-key)
      if ($k | is-empty) { continue }
      if $k in ["esc" "backspace"] { quit }
      if $k == "/" { search $all_panes; continue }
      let hit = ($sessions | where {|s| $s.key == $k } | get -o 0)
      if $hit != null {
        if ($hit.tabs | length) == 1 { go ($hit.tabs | first) }
        $selected_name = $hit.name
      }
    } else {
      let cur = ($sessions | where {|s| $s.name == $selected_name } | get -o 0)
      if $cur == null { $selected_name = ""; continue }
      render-tabs $cur
      let k = (read-key)
      if ($k | is-empty) { continue }
      if $k in ["esc" "backspace"] { $selected_name = ""; continue }
      if $k == "/" { search $all_panes; continue }
      let hit = ($cur.tabs | where {|t| $t.key == $k } | get -o 0)
      if $hit != null { go $hit }
    }
  }
}
