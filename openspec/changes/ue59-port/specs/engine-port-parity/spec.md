## ADDED Requirements

### Requirement: Golden Trace Behavioral Parity
`TideRules`（纯 C++17 核心库）在输入与 Godot 黄金轨迹（`port/golden/<case>.jsonl`）相同随机种子与相同选择序列时，MUST 对全部 10 个主案件 × 8 条路线产出 100% 一致的 `scene_id`、骰点、结果等级、`hp`、`san`、`mp`、`luck`、`clues`、`inventory`、时钟与结局。

#### Scenario: Running golden trace parity suite across all 10 cases
- **WHEN** 使用 CTest 或 UE Automation `Tide.Parity` 回放全部 10 份黄金轨迹文件
- **THEN** 0 条轨迹分叉、0 项数值误差，且 80 条路线全部抵达与 Godot 完全一致的结局
