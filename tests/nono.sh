#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
packages=${XDG_CONFIG_HOME:-$HOME/.config}/nono/packages
tmp=$(mktemp -d "$repo/.nono-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/.config" XDG_CACHE_HOME="$tmp/.cache"
export XDG_DATA_HOME="$tmp/.local/share" XDG_STATE_HOME="$tmp/.local/state"
mkdir -p "$tmp"/{project,projects,.pi,.pi-bolt,.claude/projects,.codex/sessions,.cache/uv}
mkdir -p "$XDG_CONFIG_HOME"/{kaizen,jj/repos,nvim} "$XDG_DATA_HOME"/{opencode,mise/installs}
cp "$repo/config.example.toml" "$XDG_CONFIG_HOME/kaizen/config.toml"
python3 "$repo/kaizen.py" _dotfiles --feature sandboxing
local_profile="$XDG_CONFIG_HOME/nono/profiles/pi-bolt.json"
[[ ! -e $local_profile ]]
printf '%s\n' '{"extends":"nolabs-ai/pi","meta":{"name":"pi-bolt"},"filesystem":{"read":["~/.pi-bolt"]}}' > "$local_profile"
python3 "$repo/kaizen.py" _dotfiles --feature sandboxing
cp "$local_profile" "$tmp/first-sync.json"
python3 "$repo/kaizen.py" _dotfiles --feature sandboxing
cmp "$tmp/first-sync.json" "$local_profile"
ln -s "$packages" "$XDG_CONFIG_HOME/nono/packages"
cd "$tmp/project"

check() {
    local result
    result=$(nono why --profile "$1" --path "$HOME/$2" --op "$3")
    [[ "$result" == "$4"$'\n'* ]] || { echo "$1 $2 $3: expected $4, got $result" >&2; exit 1; }
}

check pi-bolt .pi-bolt read ALLOWED
for profile in ais ais-audit ais-dotfiles pi-bolt; do
    for path in .config/jj/config.toml .config/jj/repos/example/metadata.binpb; do
        check "$profile" "$path" read ALLOWED
        check "$profile" "$path" write DENIED
    done
done

for profile in ais ais-audit ais-dotfiles; do
    nono profile validate "$profile"
    nono run --silent --dry-run --profile "$profile" --allow-cwd -- pi-bolt
    check "$profile" .local/share/mise/installs read ALLOWED
    check "$profile" .local/share/mise/installs write DENIED
    check "$profile" .cache/uv write ALLOWED
    check "$profile" .cache/other write DENIED
    check "$profile" .local/run/tuios read DENIED
    check "$profile" AGENTS.md write DENIED
    check "$profile" .pi-bolt write DENIED
    check "$profile" projects read DENIED
    check "$profile" .config/chezmoi/key.txt read DENIED
    check "$profile" .local/share/opencode/auth.json read DENIED
    for path in .claude/projects .codex/sessions .local/share/opencode/opencode.db; do
        access=DENIED
        if [[ $profile == ais-audit ]]; then access=ALLOWED; fi
        check "$profile" "$path" read "$access"
        check "$profile" "$path" write DENIED
    done
    access=DENIED
    if [[ $profile == ais-dotfiles ]]; then access=ALLOWED; fi
    check "$profile" .config/chezmoi/chezmoi.toml read "$access"
    check "$profile" .config/nvim read "$access"
    check "$profile" .config/nvim write DENIED
done
