#!/usr/bin/env python3
"""Cross-worktree file lease manager for Tide Archive multi-cluster development.

All worktrees share ONE canonical lease ledger under <main_repo>/.governance/leases.json
protected by a cross-process lock file. Supports glob matching, TTL expiry, and
pre-commit staged-file enforcement.
"""

from __future__ import annotations

import argparse
import datetime as dt
import fnmatch
import json
import os
import subprocess
import sys
import time
from contextlib import contextmanager
from pathlib import Path


def _main_repo_root() -> Path:
    for candidate in (Path.cwd(), Path(__file__).resolve().parent.parent):
        res = subprocess.run(
            ["git", "worktree", "list", "--porcelain"],
            cwd=str(candidate),
            capture_output=True, text=True, encoding="utf-8", errors="replace",
        )
        if res.returncode == 0:
            for line in res.stdout.splitlines():
                if line.startswith("worktree "):
                    return Path(line.split(" ", 1)[1].strip())
    return Path(__file__).resolve().parent.parent


def _now_utc() -> dt.datetime:
    return dt.datetime.now(dt.timezone.utc)


def _norm(p: str) -> str:
    return p.replace("\\", "/").lstrip("./")


def _matches(path: str, pattern: str) -> bool:
    np = _norm(path)
    pat = _norm(pattern)
    if np == pat:
        return True
    if fnmatch.fnmatch(np, pat):
        return True
    if pat.endswith("/") and np.startswith(pat):
        return True
    return False


def _overlaps(pat_a: str, pat_b: str) -> bool:
    a, b = _norm(pat_a), _norm(pat_b)
    if a == b:
        return True
    if _matches(a, b) or _matches(b, a):
        return True
    # Conservative directory prefix overlap check for globs
    ap = a.split("*", 1)[0].split("?", 1)[0]
    bp = b.split("*", 1)[0].split("?", 1)[0]
    if ("*" in a or "?" in a) and ("*" in b or "?" in b):
        if ap.startswith(bp) or bp.startswith(ap):
            return True
    return False


def _paths() -> tuple[Path, Path]:
    root = _main_repo_root()
    gov = root / ".governance"
    gov.mkdir(parents=True, exist_ok=True)
    return gov / "leases.json", gov / "leases.lock"


@contextmanager
def _file_lock(lock_path: Path, timeout_sec: float = 10.0):
    deadline = time.monotonic() + timeout_sec
    fd = None
    while True:
        try:
            fd = os.open(str(lock_path), os.O_CREAT | os.O_EXCL | os.O_RDWR)
            os.write(fd, str(os.getpid()).encode("ascii"))
            break
        except FileExistsError:
            # Reclaim stale lock older than 30s
            try:
                if time.time() - lock_path.stat().st_mtime > 30.0:
                    lock_path.unlink(missing_ok=True)
                    continue
            except OSError:
                pass
            if time.monotonic() > deadline:
                raise TimeoutError(f"Could not acquire lease lock {lock_path}")
            time.sleep(0.05)
    try:
        yield
    finally:
        if fd is not None:
            os.close(fd)
        try:
            lock_path.unlink(missing_ok=True)
        except OSError:
            pass


def _load(ledger: Path) -> list[dict]:
    if not ledger.exists():
        return []
    data = json.loads(ledger.read_text(encoding="utf-8"))
    items = data.get("leases", []) if isinstance(data, dict) else []
    now = _now_utc()
    active = []
    for item in items:
        exp = item.get("expires")
        if exp:
            try:
                if dt.datetime.fromisoformat(exp.replace("Z", "+00:00")) <= now:
                    continue
            except ValueError:
                pass
        active.append(item)
    return active


def _save(ledger: Path, leases: list[dict]) -> None:
    tmp = ledger.with_suffix(".json.tmp")
    payload = {"schema_version": 1, "updated_at": _now_utc().isoformat(), "leases": leases}
    tmp.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    tmp.replace(ledger)


def cmd_claim(args: argparse.Namespace) -> None:
    ledger, lock = _paths()
    patterns = [_norm(p.strip()) for p in args.paths.split(",") if p.strip()]
    if not patterns:
        print(json.dumps({"ok": False, "error": "empty_paths"}))
        sys.exit(2)
    expires = (_now_utc() + dt.timedelta(minutes=args.ttl_min)).isoformat()
    with _file_lock(lock):
        leases = _load(ledger)
        conflicts = []
        for pat in patterns:
            for item in leases:
                if item.get("owner") == args.owner and item.get("issue") == args.issue:
                    continue
                if _overlaps(pat, item.get("path", "")):
                    conflicts.append({"requested": pat, "held_by": item})
        if conflicts:
            print(json.dumps({"ok": False, "error": "lease_conflict", "conflicts": conflicts}, ensure_ascii=False, indent=2))
            sys.exit(1)
        # Upsert owner+issue patterns
        leases = [x for x in leases if not (x.get("owner") == args.owner and x.get("issue") == args.issue and x.get("path") in patterns)]
        for pat in patterns:
            leases.append({
                "path": pat,
                "owner": args.owner,
                "issue": args.issue,
                "expires": expires,
                "worktree": str(Path.cwd()),
            })
        _save(ledger, leases)
    print(json.dumps({"ok": True, "issue": args.issue, "owner": args.owner, "paths": patterns, "expires": expires}, ensure_ascii=False))


def cmd_release(args: argparse.Namespace) -> None:
    ledger, lock = _paths()
    with _file_lock(lock):
        leases = _load(ledger)
        before = len(leases)
        if args.all:
            leases = [x for x in leases if not (x.get("issue") == args.issue and (not args.owner or x.get("owner") == args.owner))]
        else:
            patterns = {_norm(p.strip()) for p in (args.paths or "").split(",") if p.strip()}
            leases = [
                x for x in leases
                if not (
                    x.get("issue") == args.issue
                    and (not args.owner or x.get("owner") == args.owner)
                    and (not patterns or x.get("path") in patterns)
                )
            ]
        _save(ledger, leases)
    print(json.dumps({"ok": True, "released": before - len(leases)}, ensure_ascii=False))


def cmd_check(args: argparse.Namespace) -> None:
    ledger, lock = _paths()
    files: list[str] = []
    if args.staged:
        res = subprocess.run(
            ["git", "diff", "--cached", "--name-only", "--diff-filter=ACMRD"],
            capture_output=True, text=True, encoding="utf-8", errors="replace", check=True,
        )
        files = [x.strip() for x in res.stdout.splitlines() if x.strip()]
    elif args.files:
        files = [x.strip() for x in args.files.split(",") if x.strip()]
    if not files:
        print(json.dumps({"ok": True, "checked": 0, "violations": []}))
        return

    with _file_lock(lock):
        leases = _load(ledger)
    # If no active leases exist at all and --strict-always is not set, allow non-cluster commits.
    if not leases and not args.strict_always and not args.issue and not args.owner:
        print(json.dumps({"ok": True, "checked": len(files), "note": "no_active_leases"}))
        return

    violations = []
    for f in files:
        nf = _norm(f)
        # Shared metadata managed by bd/governance bypasses lease check only if unleased by others
        matching = [x for x in leases if _matches(nf, x.get("path", ""))]
        if args.owner or args.issue:
            owned = any(
                (not args.owner or x.get("owner") == args.owner)
                and (not args.issue or x.get("issue") == args.issue)
                for x in matching
            )
            if not owned:
                violations.append({"file": nf, "reason": "not_leased_by_caller", "held_by": matching})
        else:
            # Staged pre-commit without explicit caller identity: check TIDE_CLUSTER_OWNER/ISSUE env if set
            env_owner = os.environ.get("TIDE_CLUSTER_OWNER", "")
            env_issue = os.environ.get("TIDE_CLUSTER_ISSUE", "")
            if matching and (env_owner or env_issue):
                owned = any(
                    (not env_owner or x.get("owner") == env_owner)
                    and (not env_issue or x.get("issue") == env_issue)
                    for x in matching
                )
                if not owned:
                    violations.append({"file": nf, "reason": "leased_by_other_cluster", "held_by": matching})
            elif env_owner or env_issue:
                violations.append({"file": nf, "reason": "missing_lease_for_cluster_commit", "held_by": []})
            elif matching:
                violations.append({"file": nf, "reason": "file_leased_without_owner_env", "held_by": matching})

    ok = not violations
    print(json.dumps({"ok": ok, "checked": len(files), "violations": violations}, ensure_ascii=False, indent=2))
    sys.exit(0 if ok else 1)


def cmd_list(_args: argparse.Namespace) -> None:
    ledger, lock = _paths()
    with _file_lock(lock):
        leases = _load(ledger)
    print(json.dumps({"ok": True, "ledger": str(ledger), "leases": leases}, ensure_ascii=False, indent=2))


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    sub = p.add_subparsers(dest="cmd", required=True)

    c = sub.add_parser("claim")
    c.add_argument("--issue", required=True)
    c.add_argument("--owner", required=True)
    c.add_argument("--paths", required=True)
    c.add_argument("--ttl-min", type=int, default=60)
    c.set_defaults(func=cmd_claim)

    r = sub.add_parser("release")
    r.add_argument("--issue", required=True)
    r.add_argument("--owner", default="")
    r.add_argument("--paths", default="")
    r.add_argument("--all", action="store_true")
    r.set_defaults(func=cmd_release)

    k = sub.add_parser("check")
    k.add_argument("--issue", default="")
    k.add_argument("--owner", default="")
    k.add_argument("--files", default="")
    k.add_argument("--staged", action="store_true")
    k.add_argument("--strict-always", action="store_true")
    k.set_defaults(func=cmd_check)

    l = sub.add_parser("list")
    l.set_defaults(func=cmd_list)

    args = p.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
