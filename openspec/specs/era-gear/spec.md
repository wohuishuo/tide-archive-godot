# Era Gear Specification

## Purpose
实现《潮痕档案》按案件年代（1926 西部、1928 雾礁、1932 民国、1998 北境等）限制可携带物品的规则引擎，并通过档案馆年代封存箱确保跨时代装备零删除、可持久化还原。

## Requirements

### Requirement: Item Era Metadata and Rules Engine
`ItemCatalog` 中所有物品 SHALL 补齐 `era_min`、`era_max`、`weight_class` 字段，并由 `EraRules` 按案件 `era_profile` 判定允许携带或封存。

#### Scenario: Entering a 1926 case with modern weapons
- **WHEN** 携带格洛克 17、M4 或凯芙拉防弹衣的调查员进入 1926 年代案件
- **THEN** 系统阻止这些现代装备入案并将它们自动转移至档案馆年代封存箱

### Requirement: Zero-Loss Archival Vault
跨时代禁带装备 MUST 存入 `_vaulted_items` 持久化保留，绝不得被删除，并在切换至匹配年代的案件或结案整备时完整归还。

#### Scenario: Switching from 1926 case to 1998 case
- **WHEN** 玩家结束 1926 案件后进入 1998 `beneath_ground` 案件
- **THEN** 此前封存的现代物品可从封存箱完整取出并重新装备
