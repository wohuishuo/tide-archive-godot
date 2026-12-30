## MODIFIED Requirements

### Requirement: File Lease, Merge Slot, and Hot-File Ownership
UE 5.9 移植期间各并行集群（A 规则/B 资产/C UI/D 骰子/E Live2D/F 音画 FX/G 安卓打包）MUST 继续沿用独立 worktree、参数化 `tools/lease.py`、`bd merge-slot` 串行队列与 Beads `E12` 任务历史；GameMode、GameInstance 与主 HUD 为热点文件由总协调单人维护。

#### Scenario: Two clusters compete for the same file
- **WHEN** 第二个集群尝试租用已被其他未过期集群持有的文件
- **THEN** `tools/lease.py claim` 立即拒绝并返回非零退出码

#### Scenario: Parallel UE port clusters claiming disjoint directories
- **WHEN** 集群 A 租用 `Source/TideRules/**` 且集群 C 租用 `Source/TideUI/**`
- **THEN** 双方可并行开发并通过 `merge_queue.ps1` 串行 rebase 与门禁合入
