#!/usr/bin/env nu

const POOL = [a s d f g h j k l e r u i o w t y p n m c v b x z q 1 2 3 4 5 6 7 8 9]
const LATE = 1000000

def mru-file [] { $env.HOME | path join .local state tuios-jump.mru }

def recent-ids [] {
  let f = (mru-file)
  if not ($f | path exists) { return [] }
  let ids = (open --raw $f | lines)
  if ($ids | length) > 2000 { ($ids | last 500 | str join "\n") + "\n" | save -f $f }
  $ids | reverse | uniq
}

def index-of [items: list] {
  $items | enumerate | reduce -f {} {|it, acc| $acc | upsert $it.item $it.index }
}

def short-path [p: string] {
  if ($p | str starts-with $env.HOME) { "~" + ($p | str substring -g ($env.HOME | str length -g)..) } else { $p }
}

def clip [s: string, n: int] {
  if ($s | str length -g) > $n { ($s | str substring -g 0..($n - 2)) + "…" } else { $s }
}

def vlen [s: string] { $s | ansi strip | str length -g }

def pad [s: string, n: int] {
  let len = (vlen $s)
  if $len >= $n { $s } else { $s + ('' | fill -w ($n - $len)) }
}

def dim [s: string] { $"(ansi dark_gray)($s)(ansi reset)" }

def ago [ts: int] {
  let s = ((date now | into int) // 1_000_000_000) - $ts
  if $s < 60 { "now" } else if $s < 3600 { $"($s // 60)m" } else if $s < 86400 { $"($s // 3600)h" } else { $"($s // 86400)d" }
}

def pane-title [p] {
  let name = ($p.name? | default "")
  let cmd = ($p.command? | default "")
  if ($name | is-empty) or ($name =~ '^[~/]') or ($name =~ ' - /') {
    if ($cmd | is-not-empty) { $cmd } else if $p.cwd == $env.HOME { "~" } else { $p.cwd | path basename }
  } else { $name }
}

def load [] {
  let cur = ($env.TUIOS_SESSION? | default "")
  let now = ((date now | into int) // 1_000_000_000)
  let recent = (index-of (recent-ids))
  let sessions = (^tuios ls --json | from json)
  let panes = (^tuios list-windows --all --json | from json | get panes | where workspace < 1000 | enumerate | each {|it|
    let p = $it.item
    let wsname = ($p.workspace_name? | default "")
    {
      id: $p.window_id
      session: $p.session
      ws: (if ($wsname | is-empty) { $p.workspace | into string } else { $wsname })
      title: (pane-title $p)
      cwd: (short-path ($p.cwd? | default ""))
      state: ($p.agent_state? | default none)
      focused: ($p.focused? | default false)
      rank: ($recent | get -o $p.window_id | default ($LATE + $p.workspace * 1000 + $it.index))
    }
  })
  $panes | group-by session | items {|name, ps|
    let last = ($sessions | where name == $name | get -o 0.last_active | default 0)
    let rank = ($ps | get rank | math min)
    {
      name: $name
      current: ($name == $cur)
      last: $last
      key: (if $rank < $LATE { $rank } else { $LATE + $now - $last })
      panes: ($ps | sort-by rank)
    }
  } | sort-by key
}

def latin [s: string] { $s | str lowercase | split chars | where $it =~ '^[a-z0-9]$' }

def assign [titles: list<string>] {
  let firsts = ($titles | each {|t| latin $t | get -o 0 })
  let spare = ($POOL | where $it not-in $firsts | get -o 0 | default q)
  let heads = ($firsts | each { default $spare })
  $titles | zip $heads | reduce -f [] {|pair, out|
    let head = $pair.1
    if ($heads | where $it == $head | length) == 1 {
      $out | append $head
    } else {
      let tail = (latin $pair.0 | skip 1)
      let second = ($tail ++ $POOL | where {|x| ($head + $x) not-in $out } | first)
      $out | append ($head + $second)
    }
  }
}

def paint [title: string, label: string, typed: string] {
  let live = ($label | str starts-with $typed)
  let want = ($label | split chars)
  let colors = if ($typed | is-empty) { [(ansi red_bold) (ansi yellow_bold)] } else { [(ansi dark_gray) (ansi red_bold)] }
  let base = if $live { ansi default } else { ansi dark_gray }
  let lower = ($title | str lowercase | split chars)
  let res = ($title | split chars | enumerate | reduce -f {k: 0, s: ""} {|c, acc|
    let hit = $live and $acc.k < ($want | length) and ($lower | get -o $c.index) == ($want | get $acc.k)
    if $hit {
      {k: ($acc.k + 1), s: $"($acc.s)($colors | get $acc.k)($c.item)(ansi reset)"}
    } else {
      {k: $acc.k, s: $"($acc.s)($base)($c.item)(ansi reset)"}
    }
  })
  let rest = ($want | skip $res.k | enumerate | each {|c| $"($colors | get ($c.index + $res.k))($c.item)(ansi reset)" } | str join)
  if ($rest | is-empty) or not $live { $res.s } else { $"($rest) ($res.s)" }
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

def cell [p, typed: string] {
  let mark = if $p.focused { $"(ansi blue_bold)▍(ansi reset)" } else { " " }
  $"($mark)(badge $p.state) (paint (clip $p.title 24) $p.label $typed) (dim (clip $p.ws 8))"
}

def frame [sessions: list, typed: string] {
  let size = (term size)
  let cells = ($sessions | each {|s| $s.panes | each {|p| cell $p $typed } })
  let width = ([($cells | flatten | each {|c| vlen $c } | math max) 36] | math min) + 2
  let cols = ([1 (($size.columns - 4) // $width)] | math max)
  let body = ($sessions | zip $cells | each {|pair|
    let s = $pair.0
    let color = if $s.current { ansi blue_bold } else { ansi magenta_bold }
    let count = ($s.panes | length)
    let header = $"  ($color)($s.name)(ansi reset)  (dim $'($count) · (ago $s.last)')"
    let rows = ($pair.1 | chunks $cols | each {|row| "  " + ($row | each {|c| pad $c $width } | str join) })
    [$header] ++ $rows ++ [""]
  } | flatten)
  let prompt = if ($typed | is-empty) { "" } else { $" (ansi red_bold)($typed)(ansi reset)" }
  let head = ["" $"  (ansi magenta_bold)❯ jump(ansi reset)($prompt)" ""]
  let foot = [$"  (dim 'letters jump · / search · esc back/close')"]
  let room = ($size.rows - ($head | length) - ($foot | length))
  let shown = if ($body | length) > $room { ($body | first ($room - 1)) ++ [(dim '  …  / to search the rest')] } else { $body }
  print -n $"(ansi cursor_off)(ansi cursor_home)(ansi clear_entire_screen)(($head ++ $shown ++ $foot) | str join "\n")"
}

def read-key [] {
  let e = (input listen --types [key])
  if $e.code == "c" and ($e.modifiers | any {|m| $m =~ control }) { "esc" } else { $e.code }
}

def go [p] {
  ^tuios focus-window -s $p.session $p.id o+e>| ignore
  if $p.session != ($env.TUIOS_SESSION? | default "") { ^tuios switch-session $p.session o+e>| ignore }
  exit 0
}

def search [panes: list] {
  print -n $"(ansi cursor_on)(ansi cursor_home)(ansi clear_entire_screen)"
  let pick = ($panes | input list --fuzzy --no-footer --display {|p| $"($p.session) › ($p.ws) › ($p.title)  ($p.cwd)" })
  if ($pick | is-not-empty) { go $pick }
}

def main [] {
  let raw = (load)
  let flat = ($raw | get panes | flatten)
  if ($flat | is-empty) { exit 0 }
  let labels = (assign ($flat | get title))
  let labelled = ($flat | zip $labels | each {|pair| $pair.0 | insert label $pair.1 })
  let sessions = ($raw | each {|s| $s | update panes ($labelled | where session == $s.name) })
  mut typed = ""
  loop {
    frame $sessions $typed
    let k = (read-key)
    if $k == "esc" or $k == "backspace" {
      if ($typed | is-empty) { exit 0 }
      $typed = ""
      continue
    }
    if $k == "/" { search $labelled; $typed = ""; continue }
    let next = ($typed + ($k | str lowercase))
    let hit = ($labelled | where label == $next | get -o 0)
    if $hit != null { go $hit }
    if ($labelled | any {|p| $p.label | str starts-with $next }) { $typed = $next }
  }
}
