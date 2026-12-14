#!/usr/bin/env python3
import hashlib
import json
import os
import subprocess
import sys
import termios
import time
import tty
from pathlib import Path

KEYS = "asdfghjkleryuiowtypnmcvbxzq123456789"
MRU_PATH = Path.home() / ".local/state/tuios-jump.mru"
BADGES = {
    "working": "●",
    "needs_input": "!",
    "blocked": "!",
    "error": "✗",
    "done": "✓",
    "idle": "○",
}


def tuios(*args):
    res = subprocess.run(["tuios", *args], capture_output=True, text=True)
    if res.returncode != 0:
        return [] if "--json" in args else None
    return json.loads(res.stdout) if "--json" in args and res.stdout.strip() else None


def load_mru() -> dict[str, int]:
    if not MRU_PATH.exists():
        return {}
    lines = [line for line in MRU_PATH.read_text().splitlines() if line]
    if len(lines) > 2000:
        MRU_PATH.write_text("\n".join(lines[-500:]) + "\n")
    order = list(dict.fromkeys(reversed(lines)))
    return {wid: i for i, wid in enumerate(order)}


def save_mru(wid: str) -> None:
    MRU_PATH.parent.mkdir(parents=True, exist_ok=True)
    with MRU_PATH.open("a") as f:
        f.write(f"{wid}\n")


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


def title_of(pane: dict) -> str:
    name = pane.get("name") or ""
    if name and not name.startswith(("~", "/")) and " - /" not in name:
        return name
    cwd = pane.get("cwd") or ""
    return pane.get("command") or ("~" if cwd == str(Path.home()) else Path(cwd).name)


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


def load():
    cur = os.environ.get("TUIOS_SESSION", "")
    now = int(time.time())
    mru = load_mru()
    sessions_data = tuios("ls", "--json") or []
    wins_data = tuios("list-windows", "--all", "--json")
    raw_panes = wins_data.get("panes", []) if isinstance(wins_data, dict) else []
    last_map = {
        s["name"]: s.get("last_active", 0)
        for s in sessions_data
        if isinstance(s, dict) and s.get("name")
    }
    panes = [p for p in raw_panes if p.get("workspace", 0) < 1000]

    by_session: dict[str, list[dict]] = {}
    for idx, p in enumerate(panes):
        wid = str(p["window_id"])
        ws = p.get("workspace_name") or str(p.get("workspace", 0))
        by_session.setdefault(p["session"], []).append(
            {
                "id": wid,
                "session": p["session"],
                "ws_num": p.get("workspace", 0),
                "ws": ws,
                "title": title_of(p),
                "cwd": short_cwd(p.get("cwd", "")),
                "state": p.get("agent_state") or "",
                "focused": bool(p.get("focused")),
                "rank": mru.get(wid, 1_000_000 + p.get("workspace", 0) * 1000 + idx),
            }
        )

    sessions = []
    for name, ps in by_session.items():
        ps.sort(key=lambda x: (x["ws_num"], x["rank"]))
        by_ws: dict[str, list[dict]] = {}
        for p in ps:
            by_ws.setdefault(p["ws"], []).append(p)

        tabs = []
        for ws, wps in by_ws.items():
            target = next((x for x in wps if x["focused"]), wps[0])
            tabs.append(
                {
                    "id": target["id"],
                    "session": name,
                    "ws_num": min(x["ws_num"] for x in wps),
                    "label": ws,
                    "rank": min(x["rank"] for x in wps),
                    "focused": any(x["focused"] for x in wps),
                    "panes": wps,
                }
            )

        tabs.sort(key=lambda t: (t["ws_num"], t["rank"]))
        tab_items = [(f"{name}::{t['label']}", t["label"]) for t in tabs]
        for tab, k in zip(tabs, keys_for(tab_items)):
            tab["key"] = k

        last = last_map.get(name, 0)
        min_rank = min(x["rank"] for x in ps)
        sessions.append(
            {
                "name": name,
                "current": name == cur,
                "last": last,
                "sort": min_rank if min_rank < 1_000_000 else 1_000_000 + now - last,
                "tabs": tabs,
                "panes": ps,
            }
        )

    sessions.sort(key=lambda s: s["sort"])
    sess_items = [(s["name"], s["name"]) for s in sessions]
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
        name = (
            f"{'\x1b[1;34m' if s['current'] else '\x1b[39m'}{s['name']:<{width}}\x1b[0m"
        )
        alerts = sum(
            1 for p in s["panes"] if p["state"] in ("needs_input", "blocked", "error")
        )
        working = sum(1 for p in s["panes"] if p["state"] == "working")
        alert = (
            f" \x1b[1;31m!{alerts}\x1b[0m"
            if alerts
            else (f" \x1b[33m●{working}\x1b[0m" if working else "")
        )
        rows.append(
            f"  {dot}{cap(s['key'], s['current'])} {name} \x1b[90m{len(s['tabs'])} tabs · {ago(s['last'], now)}\x1b[0m{alert}"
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
    return ch.lower()


def jump_to(target: dict) -> None:
    save_mru(target["id"])
    for cmd in (
        ["focus-window", "-s", target["session"], target["id"]],
        ["switch-session", target["session"]],
    ):
        subprocess.run(
            ["tuios", *cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL
        )
    sys.stdout.write("\x1b[?25h")
    sys.stdout.flush()
    sys.exit(0)


def search(panes: list[dict]) -> None:
    sys.stdout.write("\x1b[?25h\x1b[H\x1b[2J")
    sys.stdout.flush()
    lines = [f"{p['session']} › {p['ws']} › {p['title']}  {p['cwd']}" for p in panes]
    proc = subprocess.run(
        ["fzf", "--no-info", "--layout=reverse"],
        input="\n".join(lines) + "\n",
        text=True,
        capture_output=True,
    )
    if proc.returncode == 0 and proc.stdout.strip() in lines:
        jump_to(panes[lines.index(proc.stdout.strip())])


def main() -> None:
    if not sys.stdin.isatty():
        return
    sessions = load()
    if not sessions:
        return
    all_panes = [p for s in sessions for p in s["panes"]]
    selected = ""

    try:
        while True:
            if not selected:
                render_sessions(sessions)
                k = read_key()
                if k in ("esc", "backspace"):
                    return
                if k == "/":
                    search(all_panes)
                elif hit := next((s for s in sessions if s["key"] == k), None):
                    if len(hit["tabs"]) == 1:
                        jump_to(hit["tabs"][0])
                    selected = hit["name"]
            else:
                cur = next((s for s in sessions if s["name"] == selected), None)
                if not cur:
                    selected = ""
                    continue
                render_tabs(cur)
                k = read_key()
                if k in ("esc", "backspace"):
                    selected = ""
                elif k == "/":
                    search(all_panes)
                elif hit := next((t for t in cur["tabs"] if t["key"] == k), None):
                    jump_to(hit)
    finally:
        sys.stdout.write("\x1b[?25h")
        sys.stdout.flush()


if __name__ == "__main__":
    main()
