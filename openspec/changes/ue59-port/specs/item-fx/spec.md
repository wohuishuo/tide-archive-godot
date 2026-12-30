## MODIFIED Requirements

### Requirement: Distinct Per-Item Feedback Routing
UE 5.9 `TideFX` SHALL 通过 Niagara UI Renderer（若不可用则退回 UMG 材质动画）为武器/工具/医疗/神秘物提供差异化反馈，并保留属性状态对暗角、对话框与表情的动态映射。

#### Scenario: Triggering a medical or occult item
- **WHEN** 玩家装备、使用或因检定共振触发特定物品
- **THEN** 系统播放该物品类别对应的专属特效与音效且通知经 `FxLayer` 串行队列防叠字

#### Scenario: Triggering sanity threshold in UE 5.9
- **WHEN** 调查员理智低于 40
- **THEN** 切换 `low_san_alt` 文本、暗角加深并联动人偶表情
