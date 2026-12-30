# Dice Theatre Specification

## Purpose
定义《潮痕档案》3D PBR 天鹅绒骰子剧场的顶层常驻隔离架构、滚动动画完整性、低功耗模式保护、首帧尖峰防护与全 7 类检定路径覆盖，彻底根治投骰跳过与卡死问题。

## Requirements

### Requirement: Standalone Top-Level Dice Overlay
`DicePanel` / `DiceTheatreOverlay` MUST 作为固定顶层节点（`z_index >= 16`）常驻挂接，在场景刷新期间不得被 `remove_child` / `add_child` reparent，也不得随 `_choice_overlay` 一并隐藏。

#### Scenario: Roll triggered during dialogue transition
- **WHEN** 玩家在普通选项或对话推进期间触发 CoC 检定
- **THEN** 骰子剧场独立保持可见并播放完整的 3D 滚动动画，不被 `scene_view.refresh()` 隐藏或中断

### Requirement: Low-Processor Mode Guard and Frame Pacing
骰子滚动动画期间系统 MUST 临时将 `OS.low_processor_usage_mode` 设为 `false`，并在动画结束或隐藏时恢复原值；同时保护首帧 `delta` 尖峰并维持图集 `SubViewport` 在 `UPDATE_ONCE`。

#### Scenario: GPU frame sampling across roll animation
- **WHEN** 非无头模式下触发一次 d100 检定并在 `t=0.05/0.25/0.55/0.90` 采样骰盘区域
- **THEN** 相邻采样帧存在显著像素差异，最终骰面数字清晰无空白，且动画结束后 `low_processor_usage_mode` 恢复原值

### Requirement: All Roll Types Animate with Tap-to-Skip
探索、战斗、燃运、孤注一掷、心理、SAN 与成长 7 类检定 SHALL 全部接入同一骰子剧场并使用 `roll_seq` 去重，落定后保留 0.55 秒结果定格，轻触骰盘可跳过动画。

#### Scenario: Player taps dice tray mid-roll
- **WHEN** 玩家在滚动过程中轻触骰盘
- **THEN** 骰子立即定格到最终结果并展示燃运/孤注一掷等待决操作按钮
