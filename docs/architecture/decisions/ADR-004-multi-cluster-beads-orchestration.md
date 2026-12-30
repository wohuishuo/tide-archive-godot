# ADR-004：多集群并行开发（契约先行 + worktree + Beads 原生协调）

状态：proposed
决策者与接受依据：尚无（待用户评审接受）
日期：2026-12-30
取代 / 被取代：无
实现状态：试点实施中（M0）
验证状态：未验证

## 背景
用户希望多集群并行推进多个任务乃至同一任务的两个部分，同时避免文件/编译/测试冲突、避免空转浪费 token、保证黑盒测试崩溃后任务能被抢回，并且于 2026-12-30 明确指示“不要 Plane，使用新建 Beads”。关联特征：`C-006`；假设：`A-004`；风险：`R-006`；验证：`V-007`。

## 决策与理由
采用以 Tide 仓库独立 `.beads/`（`bd 1.4.0`，Dolt 嵌入引擎，prefix `tide`）为唯一任务与历史权威的多集群编排架构：
1. **层级与汇报**：总协调 → 集群 leader → worker；一律使用 ≤200 字结构化 JSON 汇报，历史沉淀到 Beads comments + provenance，不把长历史塞进聊天上下文。
2. **契约先行 & 隔离**：拆成两部分的任务先提交接口契约（OpenSpec delta + GDScript 桩/信号/存档字段）；每个集群使用独立 Git worktree（`E:\tide-wt\<issue>`，分支 `cluster/<issue>`）、独立 `.godot` 缓存与独立 APPDATA 档案目录（`E:\tide-tmp\profiles\<cluster>\...`）。
3. **防冲突机制**：
   - 文件级租约：`tools/lease.py`（`.governance/leases.json`）+ pre-commit 钩子拒绝提交未租用文件；热点文件（`main.gd`、`story_session.gd`、`scene_view.gd`）由单一接缝负责人统筹；
   - 合并队列：复用 Beads 原生 `bd merge-slot`（`acquire`/`check`/`release`），封装为 `tools/merge_queue.ps1`（拿 slot → rebase → gate → 快进合并 → 释放 slot）；
   - 并发测试限流：`tools/gate.ps1` 使用具名信号量，全局最多 2 个 headless Godot 并发；打包导出仅限集成者执行。
4. **崩溃抢回 & 异步协调**：复用 Beads 原生 `bd heartbeat`、`bd reclaim` 与 `bd gate`；配合 `.local/clusters/<issue>/state.json` checkpoint 与扩展版 `.local/tide-watchdog.mjs cluster-check`（超过 15 分钟无心跳标 stale），崩溃黑盒测试自动通过 `bd create --type bug --parent <issue>` 建 bug 挂回原任务。
5. **防空转 & 省 token**：轮次/时间预算 + 连续 2 次无 diff/证据即判空转 + 同错 ≤2 次上报 + 机械活走脚本/读码走轻量模型 + 截图先像素初筛再视觉复核。

明确不在此决策范围：不使用 Plane，不触碰 BookRealm 仓库及其 Beads/Plane 数据。

## 替代方案
- **继续使用外部 Plane 服务**：需维护 Postgres/Redis/RabbitMQ/Nginx 等 9 个本机服务，部署重、易断连，不符合用户“使用新 Beads”指令。放弃。
- **单分支多代理直接并发写**：必然触发文件覆盖、`.godot` 缓存损坏与合并冲突。放弃。

## 后果
- **正面**：零外部服务依赖，任务/依赖/评论/merge-slot/heartbeat 全部版本化保存在 `.beads/`，崩溃可精准恢复。
- **负面**：Dolt 嵌入引擎在多进程同时写时需要重试/串行约定；worktree 占用额外磁盘，合并后须及时清理。
- **残余风险**：需通过 V-007 两集群演练实证 `bd merge-slot` 与文件租约行为。

## 合规性与验证
运行 `python tools/beads_tide.py verify`、两 worktree 文件租约争抢测试、3 并发 `gate.ps1` 排队测试以及 M0 双集群试点。

## 重评条件与备注
若 `bd` 嵌入引擎在中文路径或高并发写入下出现锁损坏，重评改用本地独立 SQLite/JSON 锁队列或 Dolt server 模式。相关文档：`docs/orchestration/protocol.md`。
