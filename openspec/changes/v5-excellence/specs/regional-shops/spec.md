## ADDED Requirements

### Requirement: Supply-Zone Gated Purchasing
`pause_menu.gd`、`loadout_panel.gd`、`main.gd`、`objective_drawer.gd` MUST NOT 提供在非补给区无条件购买物品的入口；仅案件开局前一次整备（`show_prerun`）与当前场景属于 `supply_zones` 时允许交易。

#### Scenario: Player opens shop outside a supply zone
- **WHEN** 玩家在非补给区尝试进入补给商店
- **THEN** 显示锁定提示页，列出本案所有补给区名称与一键打开地图定位 `商` 徽章的按钮
