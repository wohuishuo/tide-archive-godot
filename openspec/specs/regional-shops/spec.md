# Regional Shops Specification

## Purpose
限定《潮痕档案》补给采买仅能在案件声明的补给区进行，彻底封堵随身购买后门，并提供锁定引导页、地图 `商` 徽章定位、商人 Live2D 演出、有限持久化库存与年代过滤。

## Requirements

### Requirement: Supply-Zone Gated Purchasing
`pause_menu.gd`、`loadout_panel.gd`、`main.gd`、`objective_drawer.gd` MUST NOT 提供在非补给区无条件购买物品的入口；仅案件开局前一次整备（`show_prerun`）与当前场景属于 `supply_zones` 时允许交易。

#### Scenario: Player opens shop outside a supply zone
- **WHEN** 玩家在非补给区尝试进入补给商店
- **THEN** 显示锁定提示页，列出本案所有补给区名称与一键打开地图定位 `商` 徽章的按钮

### Requirement: Regional Merchant Stock and Era Filtering
补给区商店 SHALL 展示商人 Live2D 人偶、地域台词、持久化有限库存（`_shop_stock`）且仅出售符合当前案件年代规则的物品。

#### Scenario: Re-entering a supply zone after purchase
- **WHEN** 玩家购空某补给区的限量弹药后保存读档并返回该补给区
- **THEN** 该商品剩余库存仍为 0，不会被刷新回满
