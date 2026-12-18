#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
backup() {
  python3 "$root/kaizen.py" backup "$@"
}
borg_bin=$(command -v borg)
if [[ $borg_bin == */mise/shims/borg ]]; then borg_bin=$(mise which borg); fi
export TEST_BORG="$borg_bin"
HOME=$(mktemp -d /tmp/kaizen-test.XXXXXX)
export HOME
trap 'rm -rf "$HOME"' EXIT
export PATH="$HOME/bin:$PATH" TMPDIR="$HOME" XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache" XDG_CONFIG_HOME="$HOME/.config"
unset BORG_BASE_DIR BORG_REPO BORG_CACHE_DIR BORG_CONFIG_DIR BORG_SECURITY_DIR BORG_KEYS_DIR BORG_PASSPHRASE BORG_PASSCOMMAND BORG_PASSPHRASE_FD
mkdir -p "$HOME/bin" "$HOME/.config/kaizen" "$HOME/source/.git" "$HOME/source/node_modules" "$HOME/source/private"
cat >"$HOME/bin/borg" <<'SH'
#!/bin/sh
if [ "$1" = debug ]; then echo 'Borg: 1.4.5  fuse: None'; exit 0; fi
if [ -f "$HOME/fail-create" ]; then
  case "$1" in
    --version) echo 'borg 1.4.5';;
    create) exit 2;;
    *) touch "$HOME/unexpected"; exit 2;;
  esac
  exit 0
fi
exec "$TEST_BORG" "$@"
SH
cat >"$HOME/bin/gpg-connect-agent" <<'SH'
#!/bin/sh
printf '%s\n' "$3" | gpg-agent --homedir "$2" --pinentry-program "$HOME/bin/test-pinentry" --server
SH
cat >"$HOME/bin/test-pinentry" <<'SH'
#!/bin/sh
echo OK
while read -r command; do
  case "$command" in
    GETPIN*) echo 'D test';;
    BYE*) exit 0;;
  esac
  echo OK
done
SH
cat >"$HOME/bin/gpgconf" <<'SH'
#!/bin/sh
touch "$HOME/forgotten"
SH
cat >"$HOME/bin/borg-mount" <<'SH'
#!/bin/sh
set -eu
case "$1" in
  debug)
    if test -e "$HOME/bad-arch"; then
      echo 'mise ERROR: Bad CPU type in executable' >&2
      exit 1
    fi
    echo 'Borg: 1.4.1  fuse: llfuse 1.5.0';;
  mount)
    test "$2" = -o && test "$3" = ro || exit 1
    test -d "$5"
    printf '%s\n' "$5" >"$HOME/mounted";;
  umount) test "$2" = "$(cat "$HOME/mounted")";;
  *) exit 1;;
esac
SH
chmod +x "$HOME/bin/"*
backup --help | grep -F 'kaizen backup restore'
config="$HOME/.config/kaizen/config.toml"
cat >"$config" <<'TOML'
[env]
BACKUP_DIR = "${BASE}/disk with spaces"
BASE = "~"
[backup]
repository = "${BACKUP_DIR}"
paths = ["~/source"]
keep_last = 1
exclude = ["*/private"]
TOML
python3 "$root/kaizen.py" env | python3 -c 'import json,os,sys; assert json.load(sys.stdin)["BACKUP_DIR"] == os.path.expanduser("~/disk with spaces")'
echo data >"$HOME/source/file"
touch "$HOME/source/.git/config" "$HOME/source/node_modules/ignored" "$HOME/source/private/ignored"
repo="$HOME/disk with spaces"
mkdir "$repo"
backup init
mv "$repo" "$repo.moved"
python3 - "$root/kaizen.py" "$config" <<'PYTEST'
import os
import select
import signal
import subprocess
import sys
from pathlib import Path

config = Path(sys.argv[2])
original = config.read_text()
config.write_text(original.replace('disk with spaces', 'disk with spaces.moved'))
command = [sys.executable, sys.argv[1], 'backup']
process = subprocess.Popen(command, start_new_session=True, stdin=subprocess.PIPE,
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE)
try:
    prompt = b''
    while b'[yN]' not in prompt:
        assert select.select([process.stderr], [], [], 5)[0], prompt
        chunk = os.read(process.stderr.fileno(), 4096)
        assert chunk, prompt
        prompt += chunk
    concurrent = subprocess.run(command + ['list'], capture_output=True, timeout=3)
    assert concurrent.returncode and b'locked' in concurrent.stderr, concurrent.stderr
    os.killpg(process.pid, signal.SIGINT)
    assert process.wait(timeout=4) == 130
    assert select.select([process.stderr], [], [], 1)[0], 'Borg still waiting after Ctrl-C'
    out, err = process.communicate(timeout=2)
    assert not out and b'Traceback' not in err and b'did not complete cleanly' not in err, err
finally:
    config.write_text(original)
    try:
        os.killpg(process.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
PYTEST
mv "$repo.moved" "$repo"
backup list
printf test | BORG_PASSPHRASE_FD=0 borg create "$repo::manual" "$HOME/source"
backup --dry-run
backup
backup create >"$HOME/created"
grep -E '^kaizen-.+--[0-9]{4}-[0-9]{2}-[0-9]{2}_([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]  ' "$HOME/created"
backup list >"$HOME/list"
grep manual "$HOME/list"
[[ $(grep -c 'kaizen-' "$HOME/list") == 1 ]]
backup browse latest >"$HOME/files"
grep '.git/config' "$HOME/files"
! grep 'ignored' "$HOME/files" || exit 1
backup restore latest --to "$HOME/restored" --path "$HOME/source/file"
cmp "$HOME/source/file" "$HOME/restored/${HOME#/}/source/file"
[[ ! -e "$HOME/restored/${HOME#/}/source/.git" ]]
if backup restore latest --to "$HOME/restored"; then exit 1; fi
backup check --verify-data
if [[ $(uname -s) == Darwin ]]; then
  touch "$HOME/bad-arch"
  if backup mount latest </dev/null 2>"$HOME/error"; then exit 1; fi
  if [[ $(uname -m) == arm64 ]]; then grep -F 'softwareupdate --install-rosetta' "$HOME/error"; fi
  test ! -e "$HOME/.local/state/kaizen-backup/mount"
  rm "$HOME/bad-arch"
  backup mount latest
  test -d "$(cat "$HOME/mounted")"
  backup umount
  test ! -e "$(cat "$HOME/mounted")"
  stale=$(mktemp -d /tmp/kaizen-backup-XXXXXX)
  printf '%s' "$stale" >"$HOME/.local/state/kaizen-backup/mount"
  backup mount latest
  test ! -e "$stale"
  backup umount
fi
touch "$HOME/fail-create"
if backup; then exit 1; fi
[[ ! -e "$HOME/unexpected" ]]
rm "$HOME/fail-create"
backup prune --dry-run
mv "$HOME/source" "$HOME/missing"
if backup; then exit 1; fi
backup list | diff "$HOME/list" -
mv "$HOME/missing" "$HOME/source"
chmod 000 "$HOME/source/file"
backup 2>"$HOME/warning"
chmod 600 "$HOME/source/file"
grep -F 'completed with warnings' "$HOME/warning"
grep -x 'max-cache-ttl 900' "$HOME/.local/state/kaizen-backup/agent/gpg-agent.conf"
rm -f "$HOME/forgotten"
backup lock
test -f "$HOME/forgotten"
cat >"$HOME/bin/custom-backup" <<'SH'
#!/bin/sh
printf '%s|%s|%s\n' "$BACKUP_DIR" "$KAIZEN_CONFIG" "$*"
SH
chmod +x "$HOME/bin/custom-backup"
printf '[env]\nTOOL="custom-backup"\nBACKUP_DIR="~/x"\n[backup]\ncommand = "${TOOL} --flag"\n' >"$config"
[[ $(backup list now) == "$HOME/x|$config|--flag list now" ]]
printf '[env]\nA="${B}"\nB="${A}"\n' >"$config"
if backup list; then exit 1; fi
if python3 "$root/kaizen.py" env; then exit 1; fi
