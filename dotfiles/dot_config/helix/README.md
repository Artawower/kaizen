# Helix configuration

The `helix` feature in `features/editor.toml` installs official Helix from Homebrew on macOS or the native package manager on Linux. `config.toml` uses native Helix settings and keymaps. `languages.toml` configures language servers.

The Steel build, Scheme files, and plugin setup are archived under `.arhive/helix-steel/`. Official Helix does not load Steel plugins. Use `Space e` for the built-in file explorer instead of Forest or Oil.

Check `command -v hx` and `hx --version` on a machine that previously ran Steel. If `~/.cargo/bin/hx` still takes precedence, move it out of `PATH`. Also move `~/.config/helix/runtime` aside if it is a symlink into the Steel source checkout, so official Helix uses its bundled runtime.
