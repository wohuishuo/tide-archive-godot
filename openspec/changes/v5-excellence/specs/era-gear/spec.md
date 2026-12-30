## ADDED Requirements

### Requirement: Zero-Loss Archival Vault
跨时代禁带装备 MUST 存入 `_vaulted_items` 持久化保留，绝不得被删除，并在切换至匹配年代的案件或结案整备时完整归还。

#### Scenario: Switching from 1926 case to 1998 case
- **WHEN** 玩家结束 1926 案件后进入 1998 `beneath_ground` 案件
- **THEN** 此前封存的现代物品可从封存箱完整取出并重新装备
