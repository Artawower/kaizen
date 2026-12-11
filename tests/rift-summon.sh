#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
python3 - "$repo_root" <<'PY'
import copy
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(sys.argv[1])
script = root / "dotfiles/dot_config/rift/scripts/executable_summon-skwir.sh"
config = json.loads((root / "dotfiles/private_Library/private_Application Support/Leader Key/config.json").read_text())
action = next(action for action in config["actions"] if action["key"] == "f")
assert action["type"] == "command"
assert action["value"] == "/bin/bash ~/.config/rift/scripts/summon-skwir.sh"

stub = r'''
import json
import os
from pathlib import Path
import sys

path = Path(os.environ["SUMMON_TEST_STATE"])
state = json.loads(path.read_text())
command = Path(sys.argv[0]).name
args = sys.argv[1:]
state["calls"].append([command, *args])
output = None
status = 0
if command == "rift-cli":
    if args[:2] == ["query", "displays"]:
        output = state["displays"]
    elif args[:2] == ["query", "workspaces"]:
        screen = args[args.index("--display") + 1]
        output = [
            {"index": index, "is_active": index == 2,
             "windows": [state["window"]] if state["exists"] and not state.get("hidden") and screen == state["screen"] and index == state["workspace"] else []}
            for index in sorted({2, state["workspace"]})
        ]
    elif args[:2] == ["query", "windows"]:
        screen = args[args.index("--display") + 1]
        output = [state["window"]] if state["exists"] and not state.get("hidden") and screen == state["screen"] and state["workspace"] == 2 else []
    elif args[:3] == ["execute", "display", "move-window"]:
        assert args[-1] == "7"
        state["screen"] = args[args.index("--uuid") + 1]
    elif args[:3] == ["execute", "display", "focus"]:
        assert args[-1] == "current"
    elif args[:3] == ["execute", "workspace", "move-window"]:
        assert args[3:] == ["2", "7"]
        state["workspace"] = 2
    elif args[:3] == ["execute", "window", "focus"]:
        assert json.loads(args[-1]) == {"pid": 42, "idx": 7}
        state["window"]["is_focused"] = not state.get("focus_failure", False)
    elif args[:3] == ["execute", "window", "toggle-float"]:
        assert state["window"]["is_focused"]
        if not state.get("float_failure"):
            state["window"]["is_floating"] = not state["window"]["is_floating"]
    else:
        raise AssertionError(args)
elif command == "open":
    assert args == ["-g", "-a", "/Applications/skwir.app"]
    state["exists"] = not state.get("launch_failure", False)
elif command == "osascript":
    if args[:2] == ["-l", "JavaScript"]:
        assert 'NSRunningApplication.runningApplicationsWithBundleIdentifier("org.skwir.skwir")' in args[-1]
        state["hidden"] = False
    else:
        source = sys.stdin.read()
        assert args == ["-", "42", "-900", "120", "800", "640"]
        assert 'attribute "AXFocusedWindow"' in source
        assert state["window"]["is_floating"] and state["window"]["is_focused"]
        state["window"]["frame"] = {"origin": {"x": -900, "y": 120}, "size": {"width": 800, "height": 640}}
        status = 1 if state.get("accessibility_failure") else 0
elif command != "sleep":
    raise AssertionError(command)
path.write_text(json.dumps(state))
if output is not None:
    print(json.dumps(output))
sys.exit(status)
'''

baseline = {
    "calls": [], "exists": True, "screen": "other", "workspace": 8,
    "displays": [
        {"uuid": "other", "is_active_context": False},
        {"uuid": "current", "is_active_context": True,
         "frame": {"origin": {"x": -1000, "y": 40}, "size": {"width": 1000, "height": 800}}},
    ],
    "window": {"id": {"pid": 42, "idx": 7}, "bundle_id": "org.skwir.skwir",
               "is_focused": False, "is_floating": False, "externally_managed": False},
}

with tempfile.TemporaryDirectory(prefix="rift-summon-test-") as directory:
    directory = Path(directory)
    executable = directory / "mock"
    executable.write_text(f"#!{sys.executable}\n" + stub)
    executable.chmod(0o755)
    for command in ("rift-cli", "open", "osascript", "sleep"):
        (directory / command).symlink_to(executable)
    path = directory / "state.json"
    env = dict(os.environ, PATH=f"{directory}:{os.environ['PATH']}", SUMMON_TEST_STATE=str(path))

    def run(state, success=True):
        path.write_text(json.dumps(state))
        result = subprocess.run(["/bin/bash", str(script)], env=env, capture_output=True, text=True, timeout=30)
        assert (result.returncode == 0) == success, result.stderr
        return json.loads(path.read_text())

    def count(state, prefix):
        return sum(call[:len(prefix)] == prefix for call in state["calls"])

    moved = run(baseline)
    assert moved["screen"] == "current" and moved["workspace"] == 2
    assert moved["window"]["is_floating"]
    assert count(moved, ["rift-cli", "execute", "window", "toggle-float"]) == 1
    assert count(moved, ["open"]) == 0
    assert count(moved, ["osascript"]) == 1
    assert moved["calls"].index(["rift-cli", "execute", "workspace", "move-window", "2", "7"]) < moved["calls"].index(["rift-cli", "execute", "window", "focus", "--window-id", '{"pid":42,"idx":7}'])
    moved["calls"] = []
    repeated = run(moved)
    assert count(repeated, ["rift-cli", "execute", "window", "toggle-float"]) == 0
    assert count(repeated, ["osascript"]) == 0

    closed = copy.deepcopy(baseline)
    closed["exists"] = False
    launched = run(closed)
    assert count(launched, ["open"]) == 1
    assert launched["screen"] == "current" and launched["window"]["is_floating"]

    hidden = copy.deepcopy(baseline)
    hidden["hidden"] = True
    shown = run(hidden)
    assert not shown["hidden"] and shown["screen"] == "current"
    assert shown["window"]["is_floating"] and shown["window"]["is_focused"]

    for failure in ("launch_failure", "focus_failure", "float_failure", "accessibility_failure"):
        state = copy.deepcopy(closed if failure == "launch_failure" else baseline)
        state[failure] = True
        failed = run(state, success=False)
        if failure in ("launch_failure", "focus_failure", "float_failure"):
            assert not any(call[:2] == ["osascript", "-"] for call in failed["calls"])
        if failure == "focus_failure":
            assert count(failed, ["rift-cli", "execute", "window", "toggle-float"]) == 0

    inactive = copy.deepcopy(baseline)
    inactive["displays"][1]["is_active_context"] = False
    failed = run(inactive, success=False)
    assert not any(call[0] in ("open", "osascript") or call[:2] == ["rift-cli", "execute"] for call in failed["calls"])

print("Rift summon: migration, floating idempotence, launch, negative screen origin and failure checks passed")
PY
