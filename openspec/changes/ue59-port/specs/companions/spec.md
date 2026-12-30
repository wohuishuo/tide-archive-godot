## MODIFIED Requirements

### Requirement: Recruitment and Party Limit
UE 5.9 `TideRules`（纯 C++17）SHALL 与 Godot 契约一致地实现案件伙伴招募、2 人同行上限、探索专长奖励骰、`COMPANION_SKILL_BASE = 40` 战斗插件技能与重伤撤离零软锁。

#### Scenario: Recruiting a third companion
- **WHEN** 队伍已有 2 名同行伙伴且玩家招募第 3 名伙伴
- **THEN** 提示玩家替换或暂留安全区，不突破 2 人上限且不丢失已招募记录

#### Scenario: Recruiting a third companion in UE 5.9
- **WHEN** 队伍已有 2 名同行伙伴且玩家招募第 3 名伙伴
- **THEN** 提示替换或暂留安全区，不突破 2 人上限且不丢失已招募记录
