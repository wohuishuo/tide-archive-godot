# 潮痕档案（Tide Archive）架构档案

当前状态：**M0 基线已建立（提议态，ADR-001..005 均为 `proposed`）**。  
版本基准：`v4.1.0`（`main @ 240370f`）· 工作分支：`v5-governance` · 任务与历史唯一权威：仓库内 `.beads/`（prefix `tide`）。

## 导航
- [问题简报](brief.md)
- [系统模型](model.json) · [组件与数据流图（Mermaid）](diagrams/architecture.mmd)
- [关键架构特征](characteristics.json)
- [假设清单](assumptions.json)
- [风险登记册](risks.json)
- [验证计划与适应度函数 F-01..F-06](validation.json)
- [技术雷达](learning/radar.json)

## 架构决策记录（ADR）
- [ADR-001：案件数据驱动（era_profile / carry_rules / supply_zones / companions）](decisions/ADR-001-case-data-driven.md) — `proposed`
- [ADR-002：骰子剧场独立顶层 Overlay（绝不 reparent）](decisions/ADR-002-dice-theatre-overlay.md) — `proposed`
- [ADR-003：伙伴系统作为 CombatEngine 插件动作（COMPANION_SKILL_BASE=40）](decisions/ADR-003-companion-engine-plugin.md) — `proposed`
- [ADR-004：多集群并行开发（契约先行 + worktree + Beads 原生协调）](decisions/ADR-004-multi-cluster-beads-orchestration.md) — `proposed`
- [ADR-005：统一移动端暗黑哥特 UI 组件库与主题](decisions/ADR-005-unified-mobile-ui-system.md) — `proposed`
- [ADR-006：全量移植至 Unreal Engine 5.9（Android 竖屏为主）](decisions/ADR-006-migrate-to-ue59.md) — `proposed`

> 说明：依据《软件架构：架构模式、特征及实践指南》原则，接受状态、实现状态与验证状态三者分离；`workbench.py validate` 仅验证档案结构与引用一致性，不代表架构已被批准或测试已通过。
