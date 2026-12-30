## MODIFIED Requirements

### Requirement: Supply-Zone Gated Purchasing
UE 5.9 `TideUI` 与 `TideRules` MUST 仅允许开局整备与 `supply_zones` 场景购买补给，不设任何随身购买后门，并保留持久化限购库存与年代过滤。

#### Scenario: Player opens shop outside a supply zone
- **WHEN** 玩家在非补给区尝试进入补给商店
- **THEN** 显示锁定提示页，列出本案所有补给区名称与一键打开地图定位 `商` 徽章的按钮

#### Scenario: Opening shop outside a supply zone in UE 5.9
- **WHEN** 玩家在非补给区尝试进入补给商店
- **THEN** 显示锁定引导页与地图 `商` 徽章定位按钮
