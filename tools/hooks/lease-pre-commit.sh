#!/usr/bin/env sh
# Enforce Tide Archive cross-worktree file leases before commit.
set -e
python tools/lease.py check --staged
