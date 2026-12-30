# Item FX and Stat Mapping Specification

## Purpose
让每件物品具有可感知的独立动画/音效/特效反馈，并让 HP/SAN/MP/幸运属性变化映射至角色外观与 UI 氛围。

## Requirements

### Requirement: Distinct Per-Item Feedback Routing
`ItemFxRouter` SHALL 按物品类型与标签为武器、工具、医疗与神秘物品分派差异化 VFX、微震、扫光与 SFX，禁止全物品共用单一白闪。

#### Scenario: Triggering a medical or occult item
- **WHEN** 玩家装备、使用或因检定共振触发特定物品
- **THEN** 系统播放该物品类别对应的专属特效与音效且通知经 `FxLayer` 串行队列防叠字

### Requirement: Stat-Driven Character and UI Appearance
调查员理智、生命、魔力与幸运变化 SHALL 可观察地反映在边缘暗角、对话窗状态、立绘表情、心率音效与燃运按钮质感上。

#### Scenario: Sanity drops below threshold
- **WHEN** 调查员 SAN 低于 40
- **THEN** 场景切换 `low_san_alt` 文案（若已配置）、立绘切换 `mad`/`tense` 表情并加深暗角压迫效果
