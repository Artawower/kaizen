#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR=$(cd "$(dirname "$0")/.." && pwd)
python3 - "$PROJECT_DIR" <<'PY'
import json
import os
import shutil
import subprocess
import sys
import tempfile
import tomllib
from pathlib import Path

root = Path(sys.argv[1])
source = root / "dotfiles"
config = tomllib.loads((source / "dot_config/atuin/config.toml").read_text())
features = tomllib.loads((root / "features/tools.toml").read_text())
intent = tomllib.loads((root / "config.example.toml").read_text())
assert config["filter_mode"] == "session"
assert config["enter_accept"]
assert features["terminal"]["tools"]["atuin"]
assert "dotfiles/dot_config/atuin" in features["terminal"]["dotfiles"]
assert "dotfiles/dot_config/nushell" in features["terminal"]["dotfiles"]
assert intent["keyboard"]["aliases"]["ru"]["r"] == "ы"
for mode in ("emacs", "vim_insert", "vim_normal"):
    assert config["keymap"][mode]["ctrl-ы"] == "cycle-filter-mode"
assert "def hs " not in (source / "dot_config/nushell/aliases.nu").read_text()
assert not (source / "dot_atuin/init.nu").exists()
mac_shell = source / "private_Library/private_Application Support/nushell"
assert (mac_shell / "config.nu").read_text().strip() == "source ~/.config/nushell/config.nu"
assert (mac_shell / "env.nu").read_text().strip() == "source-env ~/.config/nushell/env.nu"

with tempfile.TemporaryDirectory() as directory:
    home = Path(directory)
    env = {key: value for key, value in os.environ.items()
           if not key.startswith(("ATUIN_", "NU_"))}
    real = Path.home()
    env.setdefault("MISE_CONFIG_DIR", str(real / ".config/mise"))
    env.setdefault("MISE_DATA_DIR", str(real / ".local/share/mise"))
    env.setdefault("MISE_STATE_DIR", str(real / ".local/state/mise"))
    env.update(HOME=str(home), XDG_CONFIG_HOME=str(home / ".config"),
               XDG_DATA_HOME=str(home / ".local/share"),
               XDG_CACHE_HOME=str(home / ".cache"), ATUIN_CONFIG_DIR=str(home / ".config/atuin"))
    shell = home / ".config/nushell"
    shutil.copytree(source / "dot_config/nushell", shell)
    atuin_config = home / ".config/atuin/config.toml"
    atuin_config.parent.mkdir(parents=True)
    atuin_config.write_text("auto_sync = false\nupdate_check = false\n" +
                            (source / "dot_config/atuin/config.toml").read_text())

    def run(*args, overrides=None):
        result = subprocess.run(args, env=env if overrides is None else {**env, **overrides},
                                capture_output=True, text=True, check=True)
        return result.stdout.strip()

    state = json.loads(run("nu", "--no-history", "--env-config", str(shell / "env.nu"),
                           "--config", str(shell / "config.nu"), "-c", """
        {
            session: $env.ATUIN_SESSION,
            hints: $env.config.show_hints,
            completer: ($env.config.completions.external.completer | describe),
            bindings: ($env.config.keybindings | where name in [atuin atuin_ru]),
            pre_execution: ($env.config.hooks.pre_execution | length),
            pre_prompt: ($env.config.hooks.pre_prompt | length),
            hs: (scope commands | where name == hs | length)
        } | to json
    """))
    assert len(state["session"]) == 32
    assert state["hints"] and state["completer"] == "closure"
    assert state["pre_execution"] and state["pre_prompt"]
    assert state["hs"] == 0
    bindings = {binding["name"]: binding for binding in state["bindings"]}
    assert set(bindings) == {"atuin", "atuin_ru"}
    latin = bindings["atuin"]
    russian = bindings["atuin_ru"]
    assert latin["keycode"] == "char_r" and russian["keycode"] == "char_ы"
    assert latin["modifier"] == russian["modifier"] == "control"
    assert latin["mode"] == russian["mode"] == ["emacs", "vi_normal", "vi_insert"]
    assert latin["event"] == russian["event"]
    assert "--interactive" in latin["event"]["cmd"]
    assert "commandline edit --accept" in latin["event"]["cmd"]
    assert "commandline edit $output" in latin["event"]["cmd"]
    assert "if ($output | is-empty)" in latin["event"]["cmd"]
    assert run("atuin", "config", "get", "--resolved", "filter_mode") == "session"
    effective = run("atuin", "config", "print")
    assert effective.count('ctrl-ы = "cycle-filter-mode"') == 3

    sessions = [state["session"], "b" * 32]
    commands = ["printf session-one\nprintf continued", "printf session-two"]
    for session, command in zip(sessions, commands):
        history_id = run("atuin", "history", "start", "--", command,
                         overrides={"ATUIN_SESSION": session})
        run("atuin", "history", "end", "--exit", "0", "--", history_id,
            overrides={"ATUIN_SESSION": session})
    local = run("atuin", "search", "--filter-mode", "session", "--cmd-only",
                overrides={"ATUIN_SESSION": sessions[0]})
    all_sessions = run("atuin", "search", "--filter-mode", "global", "--cmd-only",
                       overrides={"ATUIN_SESSION": sessions[0]})
    assert commands[0] in local and commands[1] not in local, local
    assert all(command in all_sessions for command in commands), all_sessions

print("Atuin startup, session/global filters, Russian bindings, hints and completion checks passed")
PY
