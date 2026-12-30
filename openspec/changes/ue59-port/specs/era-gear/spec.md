## MODIFIED Requirements

### Requirement: Zero-Loss Archival Vault
UE 5.9 `TideRules` MUST 将跨时代禁带装备存入持久化封存箱字段，绝不得删除，并在切换回匹配年代案件时完整归还。

#### Scenario: Switching from 1926 case to 1998 case
- **WHEN** 玩家结束 1926 案件后进入 1998 `beneath_ground` 案件
- **THEN** 此前封存的现代物品可从封存箱完整取出并重新装备

#### Scenario: Switching era cases in UE 5.9
- **WHEN** 玩家从 1926 案件切换至 1998 `beneath_ground`
- **THEN** 此前封存的现代物品完整还原并可重新装备
