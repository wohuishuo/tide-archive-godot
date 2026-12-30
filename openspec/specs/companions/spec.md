# Companions Specification

## Purpose
定义《潮痕档案》特定案件中的伙伴招募流程、2 人同行队伍上限、探索专长奖励骰、战斗插件技能与原型被动以及重伤撤离零软锁机制，强化并肩对抗恐怖的体验。

## Requirements

### Requirement: Recruitment and Party Limit
系统 SHALL 允许在声明了可招伙伴的案件中通过剧情/信任/检定招募伙伴，同时同行上限为 2 名。

#### Scenario: Recruiting a third companion
- **WHEN** 队伍已有 2 名同行伙伴且玩家招募第 3 名伙伴
- **THEN** 提示玩家替换或暂留安全区，不突破 2 人上限且不丢失已招募记录

### Requirement: Exploration Specialty Assistance
当选项关联伙伴专长标签时，系统 SHALL 在选项卡片显示 `[队友名] 协力 · 奖励骰`，结算时叠加 1 颗奖励骰。

#### Scenario: Choosing a companion-assisted option
- **WHEN** 玩家在同行医者在场时点击标记医疗专长的选项
- **THEN** 结算自动添加奖励骰并播放协力短台词与反馈

### Requirement: Combat Plugin Actions and Safe Retreat
`CombatEngine` SHALL 在 `COMPANION_SKILL_BASE = 40` 动作段执行伙伴技能与三类原型被动（先锋分摊 35% 伤害、射手对暴露/眩晕目标补射 `1d6`、医者低血线自动急救）；伙伴 HP 归零时触发“重伤撤离”，不得导致软锁。

#### Scenario: Vanguard takes fatal damage
- **WHEN** 先锋伙伴在分摊伤害后 HP 降至 0
- **THEN** 演出“重伤撤离”并继续当前战斗或探索，回到补给区后可休整归队
