## MODIFIED Requirements

### Requirement: Flagship Cases Fronted
系统 MUST 将 5 个高体量神话旗舰长篇案件（`reef_oath`、`black_goat_sanatorium`、`thirteenth_bell`、`beneath_ground`、`bulltown_revolver`）排列在 `scripts/case_desk.gd` 的 `CASES` 列表前 5 位。

#### Scenario: Player opens Case Desk
- **WHEN** 玩家从标题页进入选案台
- **THEN** 前 5 张案件卡片均为场景数 >= 90 且含 >= 3 场战斗的旗舰长篇，0 战斗短中篇不出现在前 5 位
