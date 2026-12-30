# ADR-003：伙伴系统作为 CombatEngine 插件动作（COMPANION_SKILL_BASE=40）

状态：proposed
决策者与接受依据：尚无（待用户评审接受）
日期：2026-12-30
取代 / 被取代：无
实现状态：未实施
验证状态：未验证

## 背景
用户要求在特定案件中支持伙伴招募，伙伴能协助探索（检定增益）与战斗（挡刀/补射/急救/主动技能）。现有 `CombatEngine` 使用整数动作码（`RELOAD=4`、`COVER=5`、`RANGE=6`、`SPELL_ACTION_BASE=20`）。关联特征：`C-003`、`C-004`；风险：`R-003`、`R-005`；验证：`V-004`。

## 决策与理由
1. 新增纯数据目录 `scripts/companion_catalog.gd`，定义 13 名伙伴（`rf_*`、`bg2_*`、`bt_*`、`bg_*`、`chen_huaian`、`lin_xiaoman`）及其原型（`vanguard`/`marksman`/`medic`）、专长标签与 Live2D 立绘 ID。
2. `StorySession` 持有当前队伍（上限 2 人）与招募状态，支持 `requires_companion` 与专长奖励骰；
3. `CombatEngine` 新增 `COMPANION_SKILL_BASE = 40` 动作段与 `companion_events` 输出数组，以插件式钩子执行被动：先锋分摊 35% 伤害、射手对暴露/眩晕目标补射 `1d6`、医者低血线自动急救。队友 HP 归零触发“重伤撤离”而不造成主线/战斗软锁。

明确不在此决策范围：不引入独立伙伴战斗 AI 回合或复杂好感树网络（保持单手节奏利落）。

## 替代方案
- **为伙伴另建一套战斗引擎**：复制伤害/骰子/状态逻辑，容易与主角规则漂移。放弃。
- **伙伴仅做纯剧情立绘 BUFF**：缺乏“并肩打怪”的爽感与战术差异。放弃。

## 后果
- **正面**：复用 CoC 7e 全部现有检定与战斗结算，与法术动作段（20..39）隔离无冲突；UI 层仅需消费 `companion_events` 渲染 cut-in 与横幅。
- **负面**：`combat_engine.gd` 与 `story_session.gd`（热点文件）需单一接缝负责人合入钩子。
- **残余风险**：双伙伴 + Boss 同屏 Live2D 挂载对帧率与内存的影响由 `R-003`/`V-005` 监控。

## 合规性与验证
通过新增 `tests/v42_systems.gd` 覆盖招募上限、专长奖励骰、三原型被动、重伤撤离无软锁与存档往返（`V-004`）。

## 重评条件与备注
若未来需要 3+ 队友或复杂行动条（ATB），重评是否重构回合调度器。相关节点：`companion_catalog`、`combat_engine`、`story_session`、`fx_layer`。
