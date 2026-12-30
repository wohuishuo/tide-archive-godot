## ADDED Requirements

### Requirement: Beads Single Authority and Lineage Comments
所有 Epic、`[Ex-00] 最初 idea`、`[Ex-01] 需求/Spec`、实现任务与历史记录（commits/claim/progress/done/revised/bug）MUST 以 Tide 仓库 `.beads/` 为唯一权威源，支持幂等同步与校验。

#### Scenario: Verifying Beads task tree
- **WHEN** 执行 `python tools/beads_tide.py verify`
- **THEN** 报告 11 个 epic，每个 epic 均含 `00` 与 `01` 子项，且每个 issue 均含 >= 1 条历史记录
