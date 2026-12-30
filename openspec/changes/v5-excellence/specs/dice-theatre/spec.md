## MODIFIED Requirements

### Requirement: Standalone Top-Level Dice Overlay
`DicePanel` / `DiceTheatreOverlay` MUST 作为固定顶层节点（`z_index >= 16`）常驻挂接，在场景刷新期间不得被 `remove_child` / `add_child` reparent，也不得随 `_choice_overlay` 一并隐藏。

#### Scenario: Roll triggered during dialogue transition
- **WHEN** 玩家在普通选项或对话推进期间触发 CoC 检定
- **THEN** 骰子剧场独立保持可见并播放完整的 3D 滚动动画，不被 `scene_view.refresh()` 隐藏或中断
