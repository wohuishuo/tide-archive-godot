# Dev Orchestration Specification

## Purpose
定义基于仓库独立 Beads（`.beads/`）、OpenSpec、Git worktree 与文件租约的多集群防冲突、防空转、崩溃抢回与低 token 消耗协议。

## Requirements

### Requirement: Beads Single Authority and Lineage Comments
所有 Epic、`[Ex-00] 最初 idea`、`[Ex-01] 需求/Spec`、实现任务与历史记录（commits/claim/progress/done/revised/bug）MUST 以 Tide 仓库 `.beads/` 为唯一权威源，支持幂等同步与校验。

#### Scenario: Verifying Beads task tree
- **WHEN** 执行 `python tools/beads_tide.py verify`
- **THEN** 报告 11 个 epic，每个 epic 均含 `00` 与 `01` 子项，且每个 issue 均含 >= 1 条历史记录

### Requirement: File Lease, Merge Slot, and Hot-File Ownership
并行集群 MUST 各自运行于独立 worktree（`E:\tide-wt\<issue>`）与分支（`cluster/<issue>`）；提交前通过 `tools/lease.py` + pre-commit 钩子阻止未租用文件修改；热点共享文件（`main.gd`、`story_session.gd`、`scene_view.gd`）由单一接缝负责人统筹；合并必须通过 `bd merge-slot` 封装的串行队列。

#### Scenario: Two clusters compete for the same file
- **WHEN** 第二个集群尝试租用已被其他未过期集群持有的文件
- **THEN** `tools/lease.py claim` 立即拒绝并返回非零退出码

### Requirement: Checkpoint Recovery and Anti-Idle Guard
worker 每完成一步 SHALL 更新 `.local/clusters/<issue>/state.json` 并调用 `bd heartbeat`；超过 15 分钟无心跳由 watchdog `cluster-check` 标记 stale 并结合 `bd reclaim` 交由新子代理接手；连续 2 次无 diff/证据或同错重试 > 2 次即中止上报。

#### Scenario: Worker stalls without heartbeat
- **WHEN** 某集群 checkpoint 心跳超过 15 分钟未更新
- **THEN** `node .local/tide-watchdog.mjs cluster-check` 将其标记为 stale 并列出 `bd stale` 信息
