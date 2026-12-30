# Design: v5-excellence

## Context
基于 `v4.1.0`（`main @ 240370f`），Godot 4.7.2（GL Compatibility，Android 竖屏），单机离线架构量子（`q_client_monolith`）。详细系统模型、特征、假设与风险见 [docs/architecture/index.md](../../../docs/architecture/index.md) 与 [docs/architecture/diagrams/architecture.mmd](../../../docs/architecture/diagrams/architecture.mmd)。

## Decisions
- [ADR-001：案件数据驱动](../../../docs/architecture/decisions/ADR-001-case-data-driven.md) — `era_profile`/`carry_rules`/`supply_zones`/`companions` 写进案件 JSON（`scenes` 保持 list），封存箱 `_vaulted_items` 零删件。
- [ADR-002：骰子剧场独立顶层 Overlay](../../../docs/architecture/decisions/ADR-002-dice-theatre-overlay.md) — `DiceTheatreOverlay`（z=16）永不 reparent；`roll_seq` 去重；滚动期临时退出 `low_processor_usage_mode`；首帧 `delta` 尖峰保护；图集 SubViewport 保持 `UPDATE_ONCE`。
- [ADR-003：伙伴系统插件动作](../../../docs/architecture/decisions/ADR-003-companion-engine-plugin.md) — `COMPANION_SKILL_BASE = 40`，3 类被动（先锋分摊 35%/射手补射 1d6/医者自动急救），重伤撤离零软锁。
- [ADR-004：多集群 Beads 编排](../../../docs/architecture/decisions/ADR-004-multi-cluster-beads-orchestration.md) — 契约先行 + worktree 隔离 + `tools/lease.py` pre-commit + `bd merge-slot` 串行队列 + `tools/gate.ps1` 并发≤2 + `bd heartbeat`/`reclaim` 与 watchdog 崩溃抢回。
- [ADR-005：统一移动端暗黑哥特 UI 组件库](../../../docs/architecture/decisions/ADR-005-unified-mobile-ui-system.md) — 单一母版 `UiThemeBuilder`/`UiAaaAssets`，触控 ≥48dp，禁用 AI-PPT 样式。

## Risks / Trade-offs
- **R-001 / R-002**（score 9）：当前真实阻断性 bug，由 M0 双集群试点优先根治与验证。
- **R-003**（score 6）：叠加双伙伴 Live2D 后帧率余量收窄 → 通过隐藏视口 `UPDATE_DISABLED`、粒子≤60 与 `perf_ui.gd` 监控。
- **R-006**（score 6）：并行开发冲突 → 热点文件单一接缝负责人 + 租约钩子 + 合并槽位串行化。

## Migration Plan
1. M0 完成后保留在 `v5-governance` 分支（暂不合并 `main`、不升版本号）；
2. M1 按 10-agent 分工基于本规格与 Beads 任务树分批认领推进，老存档缺字段由 `StorySession` 缺省补全；
3. 每次合并必须通过 `tools/merge_queue.ps1` 与对应级别门禁。
