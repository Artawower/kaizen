#!/usr/bin/env bash
set -euo pipefail

python3 - "$@" <<'PY'
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import time


def rex(*args):
    result = subprocess.run(["rex", *sys.argv[1:], *args], check=True, capture_output=True, text=True)
    return json.loads(result.stdout) if result.stdout.strip() else None


directory = tempfile.TemporaryDirectory(prefix="rex-scratch-")
cwd = str(Path(directory.name).resolve())
created = rex("new", "kaizen-scratch-test", "-c", cwd, "--shell=none", "--json", "--", "/bin/cat")
session = created["session_id"]
block = created["initial_windows"][0]["block_ids"][0]
sessions = [session]


def view():
    state = rex("api", "call", "session.view", json.dumps({"session_id": session}))
    return next(window for window in state["windows"] if window["window_id"] == state["active_window_id"])


def toggle():
    rex("do", "-s", session, "scratch_toggle", "--json")


def scratch_block():
    state = rex("api", "call", "session.view", json.dumps({"session_id": session}))
    blocks = [
        block
        for window in state["windows"]
        for layer in window["layers"] if layer["kind"] == "floating"
        for block in layer["blocks"] if block.get("label") == "scratch"
    ]
    assert len(blocks) == 1, "scratch is not shared across tabs"
    return blocks[0]["block_id"]


def process(block_id):
    for _ in range(50):
        state = rex("block", "call", "-s", session, "-b", block_id, "process")
        foreground = state.get("foreground") or {}
        if foreground.get("cwd"):
            return foreground
        time.sleep(0.1)
    raise AssertionError("scratch process did not start")


try:
    rex("split", "-b", block, "--focus=false", "--shell=none", "--json", "--", "/bin/cat")
    for zoomed in (True, True, False, False, True):
        rex("api", "call", "session.zoom_block", json.dumps({"session_id": session, "block_id": block, "zoom": zoomed}))
        before = view()
        toggle()
        opened = view()
        scratch = next(layer for layer in opened["layers"] if layer["kind"] == "floating")
        assert scratch.get("state") != "minimized", "scratch did not open"
        assert opened["focused_block_id"] == scratch["blocks"][0]["block_id"]
        toggle()
        after = view()
        assert after.get("zoomed_block_id") == before.get("zoomed_block_id"), "scratch cycle lost full size"
        assert after["focused_block_id"] == before["focused_block_id"], "scratch cycle lost focus"
        assert after["layers"][0] == before["layers"][0], "scratch cycle changed tiled layout"
    scratch_id = scratch_block()
    initial_process = process(scratch_id)
    assert initial_process["cwd"] == cwd, "scratch did not inherit the focused terminal directory"
    first_window = view()["window_id"]
    toggle()
    second = rex("window", "new", "-s", session, "Other", "-c", str(Path.home()), "--shell=none", "--json", "--", "/bin/cat")
    second_block = second["block_ids"][0]
    rex("api", "call", "session.zoom_block", json.dumps({"session_id": session, "block_id": second_block, "zoom": True}))
    for window_id, expected_block, hide in (
        (second["window_id"], second_block, False),
        (first_window, block, True),
        (second["window_id"], second_block, True),
        (first_window, block, True),
    ):
        rex("api", "call", "session.focus_window", json.dumps({"session_id": session, "window_id": window_id}))
        before = view()
        toggle()
        assert scratch_block() == scratch_id, "scratch was recreated on another tab"
        assert view()["focused_block_id"] == scratch_id, "scratch did not follow the active tab"
        assert view()["layers"][0] == before["layers"][0], "moving scratch changed the tiled layout"
        current_process = process(scratch_id)
        assert current_process["pid"] == initial_process["pid"], "moving scratch restarted its shell"
        assert current_process["cwd"] == cwd, "moving scratch changed its working directory"
        if hide:
            toggle()
            assert view().get("zoomed_block_id") == expected_block, "scratch mixed zoom between tabs"
            assert view()["focused_block_id"] == expected_block, "moving scratch lost the original focus"
    floating = rex("api", "call", "session.new_layer", json.dumps({
        "session_id": session,
        "window_id": second["window_id"],
        "bounds": [0.2, 0.2, 0.6, 0.6],
        "focus": True,
        "layout": {"block": {"flavor": "com.superlogical.terminal.shell", "options": {"shell": "none", "command": ["/bin/cat"]}}},
    }))
    before = view()
    toggle()
    assert scratch_block() == scratch_id, "floating destination recreated scratch"
    assert view()["focused_block_id"] == scratch_id, "scratch did not open over a floating terminal"
    assert view()["layers"][0] == before["layers"][0], "floating destination changed the tiled layout"
    toggle()
    assert view()["focused_block_id"] == floating["block_ids"][0], "scratch lost the floating terminal focus"
    rex("block", "close", "-s", session, floating["block_ids"][0])
    rex("api", "call", "session.focus_window", json.dumps({"session_id": session, "window_id": first_window}))
    toggle()
    toggle()
    other = rex("new", "kaizen-scratch-isolation-test", "--shell=none", "--json", "--", "/bin/cat")
    sessions.append(other["session_id"])
    rex("do", "-s", other["session_id"], "scratch_toggle", "--json")
    assert scratch_block() == scratch_id, "another session took the scratch terminal"
    rex("block", "close", "-s", session, scratch_id)
    toggle()
    assert scratch_block() != scratch_id, "closed scratch was not recreated"
    assert process(scratch_block())["cwd"] == cwd, "recreated scratch did not inherit cwd"
    print("Scratch cwd, session sharing, shell reuse, focus, layout, zoom, isolation and recreation checks passed")
finally:
    for session_id in sessions:
        rex("kill", session_id)
    directory.cleanup()
PY
