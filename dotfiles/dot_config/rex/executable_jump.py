#!/usr/bin/env python3
from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
import subprocess
import sys
import termios
import time
import tty
from datetime import datetime
from pathlib import Path

KEYS = "asdfghjkleryuiowtypnmcvbxzq123456789"
RU_ALIASES = {
    "й": "q",
    "ц": "w",
    "у": "f",
    "к": "p",
    "е": "g",
    "н": "j",
    "г": "l",
    "ш": "u",
    "щ": "y",
    "ф": "a",
    "ы": "r",
    "в": "s",
    "а": "t",
    "п": "d",
    "р": "h",
    "о": "n",
    "л": "e",
    "д": "i",
    "ж": "o",
    "я": "z",
    "ч": "x",
    "с": "c",
    "м": "v",
    "и": "b",
    "т": "k",
    "ь": "m",
}
HISTORY_PATH = Path.home() / ".local/state/rex/pane-history.json"
SHELLS = {"nu", "zsh", "bash", "fish", "sh", "login"}
BADGES = {
    "working": "●",
    "needs_input": "!",
    "blocked": "!",
    "error": "✗",
    "done": "✓",
    "idle": "○",
}
ALERT_STATES = {"needs_input", "blocked", "error"}
STATE_PRIORITY = {
    "blocked": 5,
    "needs_input": 5,
    "error": 4,
    "working": 3,
    "done": 2,
    "idle": 1,
}

SNAPSHOT_LUA = """
local sessions = (rex.call("session.list", {}) or {}).sessions or {}
local out = {}
for s_idx, s in ipairs(sessions) do
  local v = rex.session.view{ session_id = s.session_id }
  if not v then
    rex.call("session.attach", { session_id = s.session_id })
    v = rex.session.view{ session_id = s.session_id }
  end
  v = v or {}
  for w_idx, w in ipairs(v.windows or {}) do
    for _, l in ipairs(w.layers or {}) do
      for _, b in ipairs(l.blocks or {}) do
        if b.creator_name == "com.superlogical.terminal" and b.label ~= "jump" then
          local p = rex.block.call("com.superlogical.terminal", "process", { session_id = s.session_id, block_id = b.block_id }) or {}
          local st = rex.block.call("com.superlogical.terminal", "program_status", { session_id = s.session_id, block_id = b.block_id }) or {}
          local fg = p.foreground or {}
          out[#out + 1] = {
            id = b.block_id,
            session_id = s.session_id,
            session = s.label or "session",
            session_order = s_idx,
            window_id = w.window_id,
            window = w.label or "",
            window_order = w_idx,
            active_window = v.active_window_id == w.window_id,
            focused = w.focused_block_id == b.block_id,
            layer_id = l.kind ~= "tiled" and l.layer_id or nil,
            minimized = l.state == "minimized",
            label = b.label or "",
            cmd = fg.name or "",
            cwd = fg.cwd or "",
            status = st.records or {},
          }
        end
      end
    end
  end
end
return out
"""

JUMP_LUA = """
local a = rex.args or {}
if a.layer_id and a.minimized then
  rex.session.set_layer_state{
    session_id = a.session_id,
    layer_id = a.layer_id,
    state = "normal",
    focus = true,
  }
end
rex.session.focus_block{ session_id = a.session_id, block_id = a.block_id }
"""


def find_bin(name: str) -> str:
    found = shutil.which(name)
    if found:
        return found
    for base in (
        Path("/opt/homebrew/bin"),
        Path("/usr/local/bin"),
        Path.home() / ".local/share/mise/shims",
        Path.home() / ".local/bin",
    ):
        candidate = base / name
        if candidate.is_file():
            return str(candidate)
    return name


def rex_do(script: str, args: dict | None = None, json_out: bool = False):
    cmd = [find_bin("rex"), "do", "-e", script]
    if args is not None:
        cmd.extend(["--args", json.dumps(args)])
    if json_out:
        cmd.append("--json")
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        return [] if json_out else None
    if not json_out or not res.stdout.strip():
        return None
    return json.loads(res.stdout)


def load_history() -> dict:
    if not HISTORY_PATH.exists():
        return {"seq": 0, "blocks": {}}
    try:
        data = json.loads(HISTORY_PATH.read_text())
    except (OSError, json.JSONDecodeError):
        return {"seq": 0, "blocks": {}}
    if not isinstance(data, dict) or not isinstance(data.get("blocks"), dict):
        return {"seq": 0, "blocks": {}}
    return {"seq": int(data.get("seq") or 0), "blocks": data["blocks"]}


def save_history(
    origin_id: str, target_id: str, live_ids: set[str]
) -> None:
    history = load_history()
    blocks = {k: v for k, v in history["blocks"].items() if k in live_ids}
    seq = history["seq"]
    now = int(time.time())
    for block_id in (origin_id, target_id):
        if block_id and block_id in live_ids:
            seq += 1
            blocks[block_id] = {"seq": seq, "at": now}
    HISTORY_PATH.parent.mkdir(parents=True, exist_ok=True)
    HISTORY_PATH.write_text(json.dumps({"seq": seq, "blocks": blocks}))


def keys_for(items: list[tuple[str, str]]) -> list[str]:
    used: set[str] = set()
    assigned: list[str] = [""] * len(items)
    n = len(KEYS)

    def hash_candidates(seed: str) -> list[str]:
        digest = int.from_bytes(
            hashlib.blake2b(seed.encode(), digest_size=4).digest(), "big"
        )
        start = digest % n
        return [KEYS[(start + offset) % n] for offset in range(n)]

    for i, (_, label) in enumerate(items):
        first = next((c for c in label.lower() if c in KEYS), "")
        if first and first not in used:
            used.add(first)
            assigned[i] = first

    for i, (seed, label) in enumerate(items):
        if assigned[i]:
            continue
        candidates = [c for c in label.lower() if c in KEYS] + hash_candidates(seed)
        chosen = next((c for c in candidates if c not in used), "")
        if chosen:
            used.add(chosen)
            assigned[i] = chosen

    return assigned


def parse_timestamp(value: str) -> int:
    if not value:
        return 0
    normalized = re.sub(r"\.\d+", "", value.replace("Z", "+00:00"))
    try:
        return int(datetime.fromisoformat(normalized).timestamp())
    except ValueError:
        return 0


def status_of(records: list[dict]) -> tuple[str, int]:
    state = ""
    best = 0
    latest = 0
    for rec in records:
        if not isinstance(rec, dict):
            continue
        latest = max(latest, parse_timestamp(rec.get("updated_at") or ""))
        cand = rec.get("state") or ""
        score = STATE_PRIORITY.get(cand, 0)
        if score > best:
            best = score
            state = cand
    return state, latest


def title_of(pane: dict) -> str:
    label = pane.get("label") or ""
    if label and label != "shell" and not label.startswith(("~", "/")) and " - /" not in label:
        return label
    cmd = pane.get("cmd") or ""
    if cmd and cmd not in SHELLS:
        return cmd
    cwd = pane.get("cwd") or ""
    if cwd:
        return "~" if cwd == str(Path.home()) else Path(cwd).name
    return cmd or "shell"


def tab_label(session_name: str, window_name: str, index: int) -> str:
    prefix = f"{session_name}-"
    if window_name.startswith(prefix):
        window_name = window_name[len(prefix) :]
    return window_name or f"tab {index}"


def short_cwd(cwd: str) -> str:
    home = str(Path.home())
    return "~" + cwd[len(home) :] if cwd.startswith(home) else cwd


def ago(ts: int, now: int) -> str:
    s = max(0, now - ts)
    for limit, unit in ((60, "s"), (3600, "m"), (86400, "h")):
        if s < limit:
            step = 1 if unit == "s" else (60 if unit == "m" else 3600)
            return f"{s // step}{unit}" if unit != "s" else "now"
    return f"{s // 86400}d"


def resolve_client(explicit: str) -> str:
    if explicit:
        return explicit
    res = subprocess.run(
        [find_bin("rex"), "client", "ls", "--json"], capture_output=True, text=True
    )
    if res.returncode != 0 or not res.stdout.strip():
        return ""
    try:
        clients = json.loads(res.stdout).get("clients") or []
    except json.JSONDecodeError:
        return ""
    apps = [
        c.get("client_id") or ""
        for c in clients
        if isinstance(c, dict) and (c.get("info") or {}).get("kind") == "app"
    ]
    return apps[0] if len(apps) == 1 else ""


def load(current_session: str) -> list[dict]:
    raw_panes = rex_do(SNAPSHOT_LUA, json_out=True) or []
    if not isinstance(raw_panes, list):
        return []
    history = load_history()
    seen_blocks = history["blocks"]

    by_session: dict[str, dict] = {}
    for idx, p in enumerate(raw_panes):
        if not isinstance(p, dict):
            continue
        wid = str(p["id"])
        seen = seen_blocks.get(wid)
        seq = int(seen.get("seq") or 0) if isinstance(seen, dict) else 0
        seen_at = int(seen.get("at") or 0) if isinstance(seen, dict) else 0
        state, status_at = status_of(p.get("status") or [])
        session_id = str(p["session_id"])
        session_name = str(p.get("session") or "session")
        entry = by_session.setdefault(
            session_id,
            {
                "id": session_id,
                "name": session_name,
                "order": int(p.get("session_order") or idx),
                "panes": [],
            },
        )
        entry["panes"].append(
            {
                "id": wid,
                "session_id": session_id,
                "session": session_name,
                "window_id": str(p["window_id"]),
                "window_order": int(p.get("window_order") or idx),
                "active_window": bool(p.get("active_window")),
                "ws": tab_label(session_name, p.get("window") or "", int(p.get("window_order") or 1)),
                "layer_id": p.get("layer_id") or "",
                "minimized": bool(p.get("minimized")),
                "title": title_of(p),
                "cwd": short_cwd(p.get("cwd") or ""),
                "state": state,
                "focused": bool(p.get("focused")),
                "seq": seq,
                "at": max(seen_at, status_at),
                "order": idx,
            }
        )

    sessions = []
    for entry in by_session.values():
        ps = entry["panes"]
        ps.sort(key=lambda x: (-x["seq"], x["window_order"], x["order"]))
        by_window: dict[str, list[dict]] = {}
        for p in ps:
            by_window.setdefault(p["window_id"], []).append(p)

        tabs = []
        for wps in by_window.values():
            target = next((x for x in wps if x["focused"]), wps[0])
            tabs.append(
                {
                    "id": target["id"],
                    "session_id": entry["id"],
                    "session": entry["name"],
                    "window_id": target["window_id"],
                    "window_order": min(x["window_order"] for x in wps),
                    "layer_id": target["layer_id"],
                    "minimized": target["minimized"],
                    "label": target["ws"],
                    "seq": max(x["seq"] for x in wps),
                    "focused": any(x["active_window"] for x in wps),
                    "panes": wps,
                }
            )

        tabs.sort(key=lambda t: (-t["seq"], t["window_order"]))
        tab_items = [(f"{entry['id']}::{t['window_id']}", t["label"]) for t in tabs]
        for tab, k in zip(tabs, keys_for(tab_items)):
            tab["key"] = k

        max_seq = max(x["seq"] for x in ps)
        last = max(x["at"] for x in ps)
        sessions.append(
            {
                "id": entry["id"],
                "name": entry["name"],
                "current": entry["id"] == current_session,
                "last": last,
                "seq": max_seq,
                "order": entry["order"],
                "tabs": tabs,
                "panes": ps,
            }
        )

    sessions.sort(key=lambda s: (-s["seq"], s["order"]))
    sess_items = [(s["id"], s["name"]) for s in sessions]
    for s, k in zip(sessions, keys_for(sess_items)):
        s["key"] = k
    return sessions


def draw(lines: list[str]) -> None:
    sys.stdout.write("\x1b[?25l\x1b[H\x1b[2J" + "\n".join(lines))
    sys.stdout.flush()


def cap(key: str, active: bool) -> str:
    color = "\x1b[1;35m" if active else "\x1b[1;33m"
    return f"{color} {key} \x1b[0m"


def render_sessions(sessions: list[dict]) -> None:
    now = int(time.time())
    width = max((len(s["name"]) for s in sessions), default=0) + 2
    rows = []
    for s in sessions:
        dot = "\x1b[1;34m▍\x1b[0m" if s["current"] else " "
        name_color = "\x1b[1;34m" if s["current"] else "\x1b[39m"
        name = f"{name_color}{s['name']:<{width}}\x1b[0m"
        alerts = sum(1 for p in s["panes"] if p["state"] in ALERT_STATES)
        working = sum(1 for p in s["panes"] if p["state"] == "working")
        alert = (
            f" \x1b[1;31m!{alerts}\x1b[0m"
            if alerts
            else (f" \x1b[33m●{working}\x1b[0m" if working else "")
        )
        tab_word = "tab" if len(s["tabs"]) == 1 else "tabs"
        meta = f"{len(s['tabs'])} {tab_word}"
        if s["last"]:
            meta = f"{meta} · {ago(s['last'], now)}"
        rows.append(
            f"  {dot}{cap(s['key'], s['current'])} {name} \x1b[90m{meta}\x1b[0m{alert}"
        )
    draw(
        [
            "",
            "  \x1b[1;35m❯ jump\x1b[0m  \x1b[90mselect session\x1b[0m",
            "",
            *rows,
            "",
            "  \x1b[90mkey session · / search · esc close\x1b[0m",
        ]
    )


def render_tabs(session: dict) -> None:
    panes = [p for t in session["tabs"] for p in t["panes"]]
    width = max([*(len(p["title"][:32]) for p in panes), 16]) + 2
    rows = []
    for t in session["tabs"]:
        dot = "\x1b[1;34m▍\x1b[0m" if t["focused"] else " "
        rows.append(
            f"  {dot}{cap(t['key'], t['focused'])} \x1b[1;36m{t['label']}\x1b[0m"
        )
        for p in t["panes"]:
            icon = BADGES.get(p["state"], " ")
            rows.append(
                f"          {icon} {p['title'][:32]:<{width}} \x1b[90m{p['cwd'][:28]}\x1b[0m"
            )
        rows.append("")
    draw(
        [
            "",
            f"  \x1b[1;35m❯ jump\x1b[0m \x1b[90m›\x1b[0m \x1b[1;34m{session['name']}\x1b[0m",
            "",
            *rows,
            "  \x1b[90mkey tab · / search · esc back\x1b[0m",
        ]
    )


def read_key() -> str:
    fd = sys.stdin.fileno()
    old = termios.tcgetattr(fd)
    try:
        tty.setraw(fd)
        ch = sys.stdin.read(1)
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)
    if ch in ("\x03", "\x1b"):
        return "esc"
    if ch in ("\x7f", "\x08"):
        return "backspace"
    lowered = ch.lower()
    return RU_ALIASES.get(lowered, lowered)


def jump_to(
    target: dict,
    client_id: str,
    origin_block: str,
    live_ids: set[str],
) -> None:
    save_history(origin_block, target["id"], live_ids)
    rex_do(
        JUMP_LUA,
        {
            "session_id": target["session_id"],
            "block_id": target["id"],
            "layer_id": target.get("layer_id") or None,
            "minimized": bool(target.get("minimized")),
        },
    )
    resolved = resolve_client(client_id)
    cmd = [find_bin("rex")]
    if resolved:
        cmd.extend(["-C", resolved])
    cmd.extend(
        [
            "do",
            "session.select",
            f"session_id={target['session_id']}",
            f"window_id={target['window_id']}",
        ]
    )
    subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    sys.stdout.write("\x1b[?25h")
    sys.stdout.flush()
    sys.exit(0)


def search(
    panes: list[dict],
    client_id: str,
    origin_block: str,
    live_ids: set[str],
) -> None:
    sys.stdout.write("\x1b[?25h\x1b[H\x1b[2J")
    sys.stdout.flush()
    lines = [f"{p['session']} › {p['ws']} › {p['title']}  {p['cwd']}" for p in panes]
    proc = subprocess.run(
        [find_bin("fzf"), "--no-info", "--layout=reverse"],
        input="\n".join(lines) + "\n",
        text=True,
        capture_output=True,
    )
    if proc.returncode == 0 and proc.stdout.strip() in lines:
        jump_to(
            panes[lines.index(proc.stdout.strip())],
            client_id,
            origin_block,
            live_ids,
        )


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--session", default="")
    parser.add_argument("--client", default="")
    parser.add_argument("--block", default="")
    return parser.parse_args()


def main() -> None:
    if not sys.stdin.isatty():
        return
    args = parse_args()
    sessions = load(args.session)
    if not sessions:
        return
    all_panes = [p for s in sessions for p in s["panes"]]
    live_ids = {p["id"] for p in all_panes}
    selected = ""

    try:
        while True:
            if not selected:
                render_sessions(sessions)
                k = read_key()
                if k in ("esc", "backspace"):
                    return
                if k == "/":
                    search(all_panes, args.client, args.block, live_ids)
                elif hit := next((s for s in sessions if s["key"] == k), None):
                    if len(hit["tabs"]) == 1:
                        jump_to(hit["tabs"][0], args.client, args.block, live_ids)
                    selected = hit["id"]
            else:
                cur = next((s for s in sessions if s["id"] == selected), None)
                if not cur:
                    selected = ""
                    continue
                render_tabs(cur)
                k = read_key()
                if k in ("esc", "backspace"):
                    selected = ""
                elif k == "/":
                    search(all_panes, args.client, args.block, live_ids)
                elif hit := next((t for t in cur["tabs"] if t["key"] == k), None):
                    jump_to(hit, args.client, args.block, live_ids)
    finally:
        sys.stdout.write("\x1b[?25h")
        sys.stdout.flush()


if __name__ == "__main__":
    main()
