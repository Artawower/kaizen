#!/usr/bin/env python3
import argparse
import base64
import errno
import fcntl
import hashlib
import json
import os
import platform
import re
import shlex
import shutil
import socket
import subprocess
import sys
import tomllib
from collections.abc import Callable
from contextlib import ExitStack
from dataclasses import dataclass
from datetime import UTC, datetime
from pathlib import Path
from tempfile import mkdtemp

CONFIG_FILE = Path(os.environ.get("KAIZEN_CONFIG") or Path.home() / ".config/kaizen/config.toml")


class BackupError(Exception):
    pass


def _warn(message: str) -> None:
    print(message, file=sys.stderr)


def _confirm(question: str) -> bool:
    if not sys.stdin.isatty():
        return False
    try:
        answer = input(f"{question} [y/N] ")
    except EOFError:
        return False
    return answer.strip().lower() in {"y", "yes"}


def _expand(value: object) -> str:
    if not isinstance(value, str) or "\0" in value:
        raise ValueError("Expected a string without NUL")
    if value == "~" or value.startswith("~/"):
        value = str(Path.home()) + value[1:]

    def substitute(match: re.Match[str]) -> str:
        if match[1] not in os.environ:
            raise ValueError(f"Undefined variable: {match[1]}")
        return os.environ[match[1]]

    return re.sub(r"\$\{([^}]*)\}", substitute, value)


def _local_path(value: object) -> Path:
    expanded = _expand(value)
    if not os.path.isabs(expanded) or re.search(r"[{}\r\n]|::", expanded):
        raise ValueError(f"Expected an absolute local path: {expanded}")
    return Path(os.path.normpath(expanded))


def _private_directory(path: Path) -> None:
    path.mkdir(mode=0o700, parents=True, exist_ok=True)
    stat = path.lstat()
    if path.is_symlink() or stat.st_uid != os.getuid() or stat.st_mode & 0o077:
        raise ValueError(f"Expected private directory: {path}")


def _borg_env() -> dict[str, str]:
    return {key: value for key, value in os.environ.items() if not key.startswith("BORG_")}


def _debug_info(binary: str, env: dict[str, str]) -> str | None:
    try:
        result = subprocess.run([binary, "debug", "info"], env=env, capture_output=True, text=True, check=False)
    except OSError as error:
        if error.errno != getattr(errno, "EBADARCH", 86):
            raise
        return None
    if result.returncode == 0:
        return result.stdout
    if re.search(r"Bad CPU type|EBADARCH", result.stderr):
        return None
    raise BackupError(result.stderr.strip() or f"Cannot run {binary} debug info")


def _has_fuse(binary: str, env: dict[str, str]) -> bool:
    info = _debug_info(binary, env)
    if info is None:
        if platform.machine() != "arm64":
            raise BackupError(f"{binary} is incompatible with this Mac")
        if not _confirm(f"Rosetta is required by {binary}. Install it now from Apple Software Update?"):
            raise BackupError(f"{binary} requires Rosetta on Apple Silicon. Run: softwareupdate --install-rosetta")
        subprocess.run(["/usr/sbin/softwareupdate", "--install-rosetta"], check=True)
        info = _debug_info(binary, env)
    return info is not None and bool(re.search(r"\bfuse: (?:pyfuse3|llfuse)\b", info))


def _mount_binary(env: dict[str, str]) -> str:
    if _has_fuse("borg", env):
        return "borg"
    if sys.platform != "darwin":
        raise BackupError("Borg lacks FUSE support. Install the llfuse or pyfuse3 package for your Borg")
    if shutil.which("borg-mount") and _has_fuse("borg-mount", env):
        return "borg-mount"
    raise BackupError("No FUSE-enabled Borg found. Install macFUSE and run: kaizen install --feature core")


def _active_mount(mount_file: Path) -> Path | None:
    if not mount_file.exists():
        return None
    path = Path(mount_file.read_text())
    if path.parent.parts != ("/", "tmp") or not re.fullmatch(r"kaizen-backup-[a-zA-Z0-9_-]+", path.name):
        raise ValueError("Invalid mount point")
    if path.is_mount():
        return path
    mount_file.unlink()
    if path.exists():
        path.rmdir()
    return None


def _umount(mount_file: Path) -> None:
    path = _active_mount(mount_file)
    if path is None:
        _warn("No backup is mounted")
        return
    env = _borg_env()
    subprocess.run([_mount_binary(env), "umount", str(path)], env=env, check=True)
    mount_file.unlink()
    path.rmdir()


def _forget_passphrase(agent: Path) -> None:
    if agent.exists():
        subprocess.run(["gpgconf", "--homedir", agent, "--kill", "gpg-agent"], check=True)


@dataclass(frozen=True)
class BackupConfig:
    repository: Path
    paths: list[str]
    exclude: list[str]
    exclude_defaults: bool
    compression: str
    keep_last: int | None
    password_ttl: int

    @classmethod
    def load(cls) -> "BackupConfig":
        try:
            with open(CONFIG_FILE, "rb") as file:
                table = tomllib.load(file).get("backup", {})
        except (OSError, tomllib.TOMLDecodeError) as error:
            raise ValueError(f"{CONFIG_FILE}: {error}") from error
        if not isinstance(table, dict) or not table.get("repository"):
            raise ValueError(f"Set [backup].repository in {CONFIG_FILE}")
        for key in ("paths", "exclude"):
            value = table.get(key, [])
            if not isinstance(value, list) or not all(isinstance(item, str) and item for item in value):
                raise TypeError(f"backup.{key} must be a list of non-empty strings")
        keep = table.get("keep_last")
        if keep is not None and (type(keep) is not int or keep <= 0):
            raise ValueError("keep_last must be a positive integer")
        ttl = table.get("password_ttl", "15m")
        if not isinstance(ttl, str) or not re.fullmatch(r"[1-9][0-9]{0,3}m", ttl):
            raise ValueError('Expected password_ttl like "15m"')
        compression = table.get("compression", "lz4")
        if not isinstance(compression, str) or not compression:
            raise ValueError("Invalid compression")
        defaults = table.get("exclude_defaults", True)
        if not isinstance(defaults, bool):
            raise TypeError("Expected boolean exclude_defaults")
        return cls(
            repository=_local_path(table["repository"]),
            paths=table.get("paths", []),
            exclude=table.get("exclude", []),
            exclude_defaults=defaults,
            compression=compression,
            keep_last=keep,
            password_ttl=int(ttl[:-1]) * 60,
        )


class BorgBackup:
    _defaults = (
        ".cache", "node_modules", "__pycache__", ".pytest_cache", ".mypy_cache", ".ruff_cache",
        ".DS_Store", ".Trash", ".Trashes", ".Spotlight-V100", ".fseventsd", ".angular/cache",
    )

    def __init__(self, state: Path, args: argparse.Namespace, config: BackupConfig) -> None:
        self.args = args
        self.config = config
        self.repo = config.repository
        self.agent = state / "agent"
        self.mount_file = state / "mount"
        self.env = _borg_env()
        self.secret = b""
        self.prefix = "kaizen-" + re.sub(r"[^a-zA-Z0-9._-]", "_", socket.gethostname()) + "--"

    def _unlock(self, init: bool) -> None:
        if not shutil.which("gpg-connect-agent") or not shutil.which("gpgconf"):
            if init:
                raise BackupError("Install GnuPG and pinentry to initialize an encrypted repository")
            _warn("GnuPG not available; using Borg prompts without caching.")
            return
        _private_directory(self.agent)
        seconds = self.config.password_ttl
        policy = f"default-cache-ttl {seconds}\nmax-cache-ttl {seconds}\nno-allow-external-cache\n"
        if sys.platform == "darwin" and (pinentry := shutil.which("pinentry-mac")):
            policy += f"pinentry-program {pinentry}\n"
        config = self.agent / "gpg-agent.conf"
        if not config.exists() or config.read_text() != policy:
            _forget_passphrase(self.agent)
            config.write_text(policy)
        elif init:
            _forget_passphrase(self.agent)
        digest = hashlib.sha256(str(self.repo).encode()).digest()
        cache_id = base64.urlsafe_b64encode(digest).decode().rstrip("=")
        query = f"GET_PASSPHRASE {'--repeat=1 ' if init else ''}{cache_id} X Passphrase {'New+' if init else ''}Borg+backup+passphrase"
        env = os.environ.copy()
        if sys.stdin.isatty():
            env["GPG_TTY"] = os.ttyname(sys.stdin.fileno())
        response = subprocess.check_output(
            ["gpg-connect-agent", "--homedir", self.agent, query, "/bye"], stdin=subprocess.DEVNULL, env=env
        )
        if failure := re.search(rb"^ERR .+$", response, re.MULTILINE):
            raise BackupError(f"GPG Agent: {failure[0].decode(errors='replace')}")
        match = re.search(rb"^OK ([a-fA-F0-9]+)$", response, re.MULTILINE)
        if not match:
            raise BackupError("No passphrase received. Check pinentry and GPG_TTY.")
        self.secret = bytes.fromhex(match[1].decode())

    def _borg(self, *args: str, executable: str = "borg", cwd: Path | None = None, capture: bool = False) -> bytes:
        env = self.env.copy()
        with ExitStack() as stack:
            fds = ()
            if self.secret:
                reader, writer = os.pipe()
                stack.callback(os.close, reader)
                with os.fdopen(writer, "wb") as pipe:
                    pipe.write(self.secret)
                fds = (reader,)
                env["BORG_PASSPHRASE_FD"] = str(reader)
            with subprocess.Popen([executable, *args], cwd=cwd, env=env, pass_fds=fds,
                                  stdout=subprocess.PIPE if capture else None) as child:
                try:
                    output, _ = child.communicate()
                except KeyboardInterrupt:
                    child.terminate()
                    raise
        if child.returncode == 1 and args[0] == "create":
            _warn("borg create completed with warnings; the archive was saved")
        elif child.returncode:
            if child.returncode in (-2, 130):
                raise KeyboardInterrupt
            if self.secret:
                _forget_passphrase(self.agent)
            raise subprocess.CalledProcessError(child.returncode, [executable, args[0]])
        return output or b""

    def _initialized(self) -> bool:
        repo = self.repo
        volume = re.match(r"^/(?:Volumes/[^/]+|(?:run/)?media/[^/]+/[^/]+|mnt/[^/]+)(?=/|$)", str(repo))
        if volume and not os.path.ismount(volume[0]):
            raise ValueError(f"Volume not mounted: {volume[0]}")
        if not repo.parent.is_dir() or repo.is_symlink() or (repo.exists() and not repo.is_dir()):
            raise ValueError(f"Expected a local repository directory with an existing parent: {repo}")
        if repo.exists() and any(repo.iterdir()):
            if not (repo / "config").is_file() or not (repo / "data").is_dir():
                raise ValueError(f"Not a Borg repository: {repo}")
            return True
        return False

    def _create_plan(self) -> tuple[list[str], list[Path]]:
        if not self.config.paths:
            raise ValueError("Set [backup].paths")
        target = self.repo.resolve()
        sources = [_local_path(path) for path in self.config.paths]
        for path in sources:
            source = path.resolve(strict=True)
            if source.is_relative_to(target) or target.is_relative_to(source):
                raise ValueError(f"Source overlaps repository: {path}")
        options = ["--compression", self.config.compression]
        if self.config.exclude_defaults:
            options.append("--exclude-caches")
            options.extend(f"--exclude=*/{name}" for name in self._defaults)
        options.extend(f"--exclude={pattern}" for pattern in self.config.exclude)
        return options, sources

    @staticmethod
    def _label(archive: dict[str, str]) -> str:
        local_time = archive["start"][:19].replace("T", "_")
        return re.sub(r"(?<=--)\d{4}-\d{2}-\d{2}T\d{2}-\d{2}-\d{2}\.\d{3}Z$", local_time, archive["name"])

    def _borg_json(self, *args: str) -> dict:
        data = self._borg(*args, "--json", capture=True)
        try:
            result = json.loads(data)
        except json.JSONDecodeError as error:
            raise BackupError(f"borg {args[0]} returned invalid JSON") from error
        if not isinstance(result, dict):
            raise BackupError(f"Unexpected borg {args[0]} response")
        return result

    def _archive(self) -> str:
        archives = self._borg_json("list", "--sort-by", "timestamp", str(self.repo))["archives"]
        if not archives:
            raise ValueError("No archives found")
        prefix = self.args.archive
        if prefix is None and sys.stdin.isatty() and shutil.which("fzf"):
            rows = [a["id"] + "\t" + re.sub(r"[\x00-\x1f\x7f]", "?", self._label(a)) for a in archives]
            choice = subprocess.check_output(["fzf", "--prompt=Archive> ", "--no-multi", "--delimiter=\t", "--with-nth=2"],
                                             input="\n".join(rows), text=True)
            prefix = choice.partition("\t")[0]
        if prefix not in (None, "latest"):
            archives = [a for a in archives if a["id"].startswith(prefix)]
            if not prefix or len(archives) != 1:
                raise ValueError("Unknown or ambiguous archive ID")
        name = archives[-1]["name"]
        if re.search(r"[{}\r\n]", name):
            raise ValueError("Unsupported characters in archive name")
        return f"{self.repo}::{name}"

    def _mount(self, archive: str, executable: str) -> None:
        path = Path(mkdtemp(prefix="kaizen-backup-", dir="/tmp"))
        try:
            with self.mount_file.open("x") as file:
                file.write(str(path))
            self._borg("mount", "-o", "ro", archive, str(path), executable=executable)
        except BaseException:
            if not path.is_mount():
                path.rmdir()
                self.mount_file.unlink(missing_ok=True)
            raise
        print(path)

    def _prune(self) -> None:
        dry = ["--dry-run"] if self.args.dry_run else []
        pattern = self.prefix + "????-??-??T??-??-??.???Z"
        self._borg("prune", "--list", *dry, "--glob-archives", pattern,
                   "--keep-last", str(self.config.keep_last), str(self.repo))
        if not dry:
            self._borg("compact", str(self.repo))

    def _create(self, options: list[str], sources: list[Path]) -> None:
        stamp = datetime.now(UTC).strftime("%Y-%m-%dT%H-%M-%S.%f")[:-3] + "Z"
        args = ["create", *options, f"{self.repo}::{self.prefix}{stamp}", *map(str, sources)]
        if self.args.dry_run:
            self._borg(*args, "--dry-run", "--list")
            return
        progress = ["--progress"] if sys.stderr.isatty() else []
        result = self._borg_json(*args, *progress)["archive"]
        stats = result["stats"]

        def size(value: int) -> str:
            return f"{value} B" if value < 1024 else f"{value / 1048576:.2f} MiB"

        print(f"{self._label(result)}  {stats['nfiles']} files")
        print(f"Original {size(stats['original_size'])}  Compressed {size(stats['compressed_size'])}  New {size(stats['deduplicated_size'])}")
        if self.config.keep_last:
            self._prune()

    def _restore(self, archive: str) -> None:
        dest = self.args.to if self.args.to is not None else f"~/Restored-{datetime.now():%Y%m%d-%H%M%S-%f}"
        destination = Path(_expand(dest)).absolute()
        selected = [str(_local_path(self.args.path))[1:]] if self.args.path is not None else []
        destination.mkdir(mode=0o700)
        print(f"Restoring to {destination}")
        self._borg("extract", archive, "--", *selected, cwd=destination)

    def execute(self) -> None:
        cmd = self.args.command
        if cmd == "mount" and _active_mount(self.mount_file):
            raise ValueError("Run kaizen backup umount first")
        mount_binary = _mount_binary(self.env) if cmd == "mount" else "borg"
        if cmd == "prune" and not self.config.keep_last:
            raise ValueError("Set keep_last to enable pruning")
        init = not self._initialized()
        if cmd == "init" and not init:
            raise ValueError("Repository already exists")
        if init and (self.args.dry_run or cmd not in ("create", "init")):
            raise ValueError("Repository not initialized")
        options, sources = self._create_plan() if cmd == "create" else ([], [])
        if init and cmd != "init" and not _confirm(f"Create encrypted repository at {self.repo}?"):
            raise BackupError("Cancelled")
        version = subprocess.check_output(["borg", "--version"], env=self.env)
        if not re.match(rb"borg 1\.(?:[2-9]|\d{2,})\.", version):
            raise BackupError("Borg 1.2–1.x required")
        self._unlock(init)
        if init:
            self._borg("init", "--encryption=repokey-blake2", str(self.repo))
            print("Store an encrypted key export separately: borg key export <repository> <file>")
        repo = str(self.repo)
        actions: dict[str, Callable[[], object]] = {
            "create": lambda: self._create(options, sources),
            "prune": self._prune,
            "check": lambda: self._borg("check", *(["--verify-data"] if self.args.verify_data else []), repo),
            "list": lambda: self._borg("list", repo),
            "info": lambda: self._borg("info", repo),
            "browse": lambda: self._borg("list", self._archive()),
            "mount": lambda: self._mount(self._archive(), mount_binary),
            "restore": lambda: self._restore(self._archive()),
        }
        if action := actions.get(cmd):
            action()


def run(argv: list[str]) -> None:
    parser = argparse.ArgumentParser(prog="kaizen backup", epilog="kaizen backup restore [ID|latest] [--path PATH] [--to NEW_DIRECTORY]")
    commands = parser.add_subparsers(dest="command", required=True)
    for name in ("create", "prune"):
        commands.add_parser(name).add_argument("--dry-run", action="store_true")
    for name in ("init", "list", "info", "lock", "umount"):
        commands.add_parser(name)
    commands.add_parser("check").add_argument("--verify-data", action="store_true")
    for name in ("browse", "mount", "restore"):
        command = commands.add_parser(name)
        command.add_argument("archive", nargs="?", metavar="ID|latest")
        if name == "restore":
            command.add_argument("--path")
            command.add_argument("--to")
    parser.set_defaults(dry_run=False)
    args = parser.parse_args(["create", *argv] if not argv or argv[0] == "--dry-run" else argv)
    os.umask(0o077)
    state = Path.home() / ".local/state/kaizen-backup"
    _private_directory(state)
    lock = os.open(state, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as error:
            raise BackupError("Backup locked: another backup command is running") from error
        if args.command == "lock":
            _forget_passphrase(state / "agent")
        elif args.command == "umount":
            _umount(state / "mount")
        else:
            BorgBackup(state, args, BackupConfig.load()).execute()
    finally:
        os.close(lock)


def main() -> None:
    try:
        run(sys.argv[1:])
    except KeyboardInterrupt:
        _warn("error: Cancelled")
        sys.exit(130)
    except subprocess.CalledProcessError as error:
        _warn(f"error: {shlex.join(map(str, error.cmd[:2]))} did not complete cleanly ({error.returncode})")
        sys.exit(error.returncode)
    except KeyError as error:
        _warn(f"error: Unexpected Borg output: missing {error}")
        sys.exit(1)
    except (BackupError, OSError, TypeError, ValueError) as error:
        _warn(f"error: {error}")
        sys.exit(1)


if __name__ == "__main__":
    main()
