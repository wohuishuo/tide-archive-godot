## ADDED Requirements

### Requirement: Recruitment and Party Limit
系统 SHALL 允许在声明了可招伙伴的案件中通过剧情/信任/检定招募伙伴，同时同行上限为 2 名。

#### Scenario: Recruiting a third companion
- **WHEN** 队伍已有 2 名同行伙伴且玩家招募第 3 名伙伴
- **THEN** 提示玩家替换或暂留安全区，不突破 2 人上限且不丢失已招募记录
