# Case Catalog Specification

## Purpose
定义《潮痕档案》10 个主案件与 3 个演练案的目录排序、筛选分类、元数据展示、邪典电影叙事技法与 Boss 演出标准。

## Requirements

### Requirement: Flagship Cases Fronted
系统 MUST 将 5 个高体量神话旗舰长篇案件（`reef_oath`、`black_goat_sanatorium`、`thirteenth_bell`、`beneath_ground`、`bulltown_revolver`）排列在 `scripts/case_desk.gd` 的 `CASES` 列表前 5 位。

#### Scenario: Player opens Case Desk
- **WHEN** 玩家从标题页进入选案台
- **THEN** 前 5 张案件卡片均为场景数 >= 90 且含 >= 3 场战斗的旗舰长篇，0 战斗短中篇不出现在前 5 位

### Requirement: Case Filtering and Metadata Badges
选案台 SHALL 提供 `全部`、`神话旗舰长篇`、`经典悬疑中篇` 三个筛选页签，并在案件卡片与简报卡展示年代、幕数、Boss 数、补给区与可招伙伴数量。

#### Scenario: Filter to Classic Suspense Cases
- **WHEN** 玩家点击 `经典悬疑中篇` 页签
- **THEN** 列表仅显示 5 个经典中篇案件（`night_ferry`、`glass_negative`、`quiet_ward`、`zero_echo`、`last_signal`）

### Requirement: Cult-Film Narrative and Climax Boss Staging
每个主案件 SHALL 在 `scenes` 列表中至少体现 3 项邪典叙事技法（不可靠叙述 `low_san_alt`、重复母题、长镜头压迫、反转揭示），并至少包含 1 场具备登场/阶段转折/终局定格的高潮 Boss 对决。

#### Scenario: Legacy case upgraded in M1
- **WHEN** 校验工具扫描 10 个主案件 JSON
- **THEN** 所有 `scenes` 为 list 结构且通过 `tools/validate_cases.py` 0 ERROR
