# 多集群并行开发编排协议（Beads 版）

> 关联架构决策：[ADR-004](../architecture/decisions/ADR-004-multi-cluster-beads-orchestration.md) · OpenSpec：[dev-orchestration](../../openspec/specs/dev-orchestration/spec.md) · 唯一任务与历史权威：本仓库 `.beads/`（`bd 1.4.0`，prefix `tide`）。

## 1. 层级与极简汇报（省 Token 原则）
- **三层结构**：总协调（Primary / Planner） → 集群 Leader（每个 Epic 或 Issue 组一个） → Worker（执行原子子任务）。
- **单向汇报**：Worker 只向 Leader 汇报，Leader 只向总协调汇报；严禁跨级群聊与长日志灌入主对话。
- **结构化 JSON 汇报（≤200 字）**：
  ```json
  {"issue":"tide-xxx","status":"done|blocked|progress","changed_files":["scripts/..."],"tests":"fast:pass","evidence_paths":["E:/tide-tmp/..."],"blockers":"","next":"merge_queue"}
  ```
- **长期记忆放在 Beads**：所有决策、进展、提交、修改、缺陷都写入 `bd comments add` / `tools/beads_tide.py history` 与 `bd provenance record`，聊天上下文不堆历史。

## 2. 同一任务拆成两个集群时：如何避免冲突
1. **契约先行（Contract First）**：两个集群开工前，Leader 必须在集成分支先提交接口契约（OpenSpec delta + GDScript 接口桩/信号名/存档字段名）。双方只针对冻结契约并行实现。
2. **Worktree 物理隔离**：每个集群使用独立 Git worktree 与分支：
   - 路径：`E:\tide-wt\<issue>`
   - 分支：`cluster/<issue>`
3. **文件级租约 + Pre-commit 强阻断**：
   - 使用 `python tools/lease.py claim --issue <tide-id> --owner <cluster> --paths "scripts/case_desk.gd"` 登记租约；
   - 租约账本统一存放在主仓库 `.governance/leases.json`（所有 worktree 通过 `git worktree list` 定位同一共享文件 + 跨进程锁）；
   - `tools/hooks/lease-pre-commit.sh` 调用 `python tools/lease.py check --staged`，修改未租用文件或越界租约直接拒绝提交。
4. **热点共享文件单一接缝负责人**：
   - `scripts/main.gd`、`scripts/story_session.gd`、`scripts/ui/scene_view.gd` 属于热点文件；
   - 同一时间只能有 **1 个** 集群租用并修改它们，其余集群如需接线，只提交 patch 说明或接口提案交给接缝负责人合入。
5. **串行合并队列（Beads `merge-slot`）**：
   - 所有合入必须经 `tools/merge_queue.ps1`：获取 `bd merge-slot` → `git rebase <target>` → 运行 `tools/gate.ps1` → `--ff-only` 合并 → `finally` 释放 slot。
   - 若 `bd merge-slot` 不可用，自动退回 Windows 具名 Mutex 串行化。

## 3. 编译与测试防冲突
1. **独立缓存与输出目录**：每个 worktree 拥有自己的 `.godot` 缓存、`E:\tide-tmp\<cluster>\` 输出目录。
2. **独立 APPDATA 档案目录（精确命名）**：
   - `field_inventory.gd` → `E:\tide-tmp\profiles\<cluster>\inventory-test-profile`
   - `expedition_soak.gd` → `E:\tide-tmp\profiles\<cluster>\expedition-soak-profile`
   - `release_ui.gd` → `<worktree>\.work\ui-qa-profile\...`（测毕清理 `.work`）
3. **双级门禁与并发限流（`tools/gate.ps1`）**：
   - 使用具名信号量 `Local\TideArchiveGodotGateSem`，全局最多允许 **2 个** headless Godot 同时运行，第 3 个自动排队等待。
   - `-Level fast`：`validate_cases.py` + 指定/相关单测；
   - `-Level full`：`validate_cases.py` + `verify_audio.py` + `rules_v5` + `rules_v3` + `field_inventory` + `expedition_soak` + `release_ui --portrait/--tall` + `chaos_transition_audit` + `perf_ui`（视环境）。
4. **打包导出互斥**：Android APK 与 Windows EXE 导出仅允许集成者串行执行。

## 4. 崩溃抢回与黑盒测试保护
1. **认领与心跳**：
   - 开工：`bd update <id> --claim`
   - 每完成一步：写入 `.local/clusters/<issue>/state.json`（含 `issue`、`owner`、`cursor`、`heartbeatAt`、`diffHash`、`evidencePaths`、`verifiedOutputs`、`next`），并执行 `bd heartbeat <id>` + `beads_tide.py history`。
2. **巡检与回收**：
   - 运行 `node .local/tide-watchdog.mjs cluster-check`：检查全部 `.local/clusters/*/state.json`，心跳超过 **15 分钟**未更新即标为 `stale`，同时汇报 `bd stale --json`；
   - 执行 `bd reclaim --older-than <window>` 将过期租约退回 `open`/`ready`；
   - 启动全新空上下文子代理接手，**只投喂** `state.json` 与 `bd show <id>`，不继承旧污染上下文。
3. **黑盒测试崩溃自动开 Bug**：
   - 黑盒测试统一通过 `python tools/run_blackbox.py --parent <tide-id> --log <path> -- <cmd...>` 运行（强制带超时）；
   - 超时或非零退出时，保存日志/截图路径并自动执行 `bd create --type bug --parent <tide-id>` 留证追溯。

## 5. 防空转与 Token 节省策略
- **硬预算**：每个 issue 认领时明确时间/轮次预算与退出条件。
- **空转判定**：连续 **2 次** checkpoint 的 `diffHash` 与 `evidencePaths` 均无变化 → 立即判定空转，中止或换人。
- **重试上限**：同一错误重试 **≤2 次**，第三次直接带证据上报 Leader/Planner。
- **严禁 sleep 轮询**：等待子代理或后台命令时直接结束当前 turn，等待系统唤醒。
- **模型分层**：确定性统计/校验/回填交给 Python/PS 脚本；读码与事实卡用轻量模型（`flash_lite`）；模块实现用执行主力（`helium-high`/`xhigh`）；架构裁决与重规划交回 Planner。
- **像素初筛优先**：截图先用脚本计算像素差异、黑屏、空白、边缘饱和度，只有异常或关键验收图才调用视觉读取。
