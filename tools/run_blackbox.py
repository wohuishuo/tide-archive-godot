#!/usr/bin/env python3
"""Run black-box tests with timeout and auto-file a Beads bug on crash/failure."""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def file_bug(parent: str, title: str, log_path: str, summary: str, screenshot: str = "", dry_run: bool = False) -> str:
    desc = (
        f"## 黑盒测试崩溃/失败自动记录\n"
        f"- 父任务：{parent}\n"
        f"- 日志：{log_path}\n"
        f"- 截图：{screenshot or '无'}\n"
        f"- 摘要：{summary[:500]}\n"
    )
    cmd = ["bd", "create", title, "--type", "bug", "-p", "P1", "--description", desc, "--no-inherit-labels", "--json"]
    if parent:
        cmd.extend(["--parent", parent])
    if dry_run:
        return f"DRY_RUN:{' '.join(cmd)}"
    res = subprocess.run(cmd, cwd=str(ROOT), capture_output=True, text=True, encoding="utf-8", errors="replace")
    if res.returncode != 0:
        return f"BUG_CREATE_FAILED:{res.stderr.strip()}"
    try:
        return json.loads(res.stdout).get("id", res.stdout.strip())
    except json.JSONDecodeError:
        return res.stdout.strip()


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--parent", default="", help="Parent Beads issue ID")
    p.add_argument("--title", default="Black-box test failure")
    p.add_argument("--log", required=True)
    p.add_argument("--screenshot", default="")
    p.add_argument("--summary", default="")
    p.add_argument("--timeout", type=int, default=180)
    p.add_argument("--record-only", action="store_true")
    p.add_argument("--dry-run", action="store_true")
    p.add_argument("command", nargs=argparse.REMAINDER)
    args = p.parse_args()

    if args.record_only:
        bug_id = file_bug(args.parent, args.title, args.log, args.summary, args.screenshot, args.dry_run)
        print(json.dumps({"ok": True, "bug": bug_id}, ensure_ascii=False))
        return

    cmd = args.command
    if cmd and cmd[0] == "--":
        cmd = cmd[1:]
    if not cmd:
        print(json.dumps({"ok": False, "error": "no command supplied"}))
        sys.exit(2)

    log_file = Path(args.log)
    log_file.parent.mkdir(parents=True, exist_ok=True)
    try:
        res = subprocess.run(cmd, cwd=str(ROOT), capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=args.timeout)
        log_file.write_text((res.stdout or "") + "\n---STDERR---\n" + (res.stderr or ""), encoding="utf-8")
        if res.returncode != 0:
            bug_id = file_bug(args.parent, args.title, str(log_file), f"exit={res.returncode} " + (res.stderr or res.stdout or "")[-400:], args.screenshot, args.dry_run)
            print(json.dumps({"ok": False, "exit": res.returncode, "log": str(log_file), "bug": bug_id}, ensure_ascii=False))
            sys.exit(res.returncode)
        print(json.dumps({"ok": True, "exit": 0, "log": str(log_file)}, ensure_ascii=False))
    except subprocess.TimeoutExpired as exc:
        log_file.write_text(f"TIMEOUT after {args.timeout}s\n{exc.stdout or ''}\n{exc.stderr or ''}", encoding="utf-8")
        bug_id = file_bug(args.parent, f"TIMEOUT: {args.title}", str(log_file), f"Timed out after {args.timeout}s", args.screenshot, args.dry_run)
        print(json.dumps({"ok": False, "timeout": True, "log": str(log_file), "bug": bug_id}, ensure_ascii=False))
        sys.exit(124)


if __name__ == "__main__":
    main()
