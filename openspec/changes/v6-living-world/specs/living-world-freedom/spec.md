## Purpose
定义《潮痕档案》面向“像小说里面游戏”的高自由度系统化沙盒体验规格，覆盖自由街区地图、多种接近动词、NPC 日程与记忆流言、声响热度后果、世界状态旗标图、多解法与向前失败、自由推理板、潮汐月相及跨周目“档案官”Meta 循环。

## ADDED Requirements

### Requirement: Free-Roam District Map and Multi-Verb Locations
每个启用活态世界模式的案件 MUST 提供按线索与时间动态解锁的自由漫游街区地图，而不仅限于线性跳转；每个主要地点 MUST 至少提供 3 种接近动词（源自：观察、交谈、潜行、强闯、贿赂、调查、使用道具、施法）。

#### Scenario: Approaching a locked location with multiple verbs
- **WHEN** 玩家在街区地图抵达一处尚未信任开放的地点
- **THEN** 玩家可至少在 3 种不同接近动词（如潜行、贿赂、使用道具或施法）间自由选择并产生不同消耗与后果

### Requirement: Systemic NPC Schedules, Memory, Gossip, and Lies
系统化 NPC MUST 具备时钟驱动的每日日程表、对玩家关键行为的持久记忆、信任/恐惧/怀疑三项独立量表、NPC 之间的流言传播机制以及说谎能力；玩家可通过心理学检定识破谎言。

#### Scenario: NPC remembers loud failure and spreads gossip
- **WHEN** 玩家在某地点闹出动静或欺骗某 NPC 并推进时钟至下一时段
- **THEN** 该 NPC 按日程移动并向关联 NPC 传播流言，导致后续对话出现怀疑度上升与台词变体

### Requirement: Emergent Heat, Consequences, and World-State Flag Graph
引擎 MUST 维护噪声/热度等级、警方关注度与邪教警戒度，并在纯 C++17 `TideRules` 的世界状态旗标图中记录关键事件以驱动后续场景文本与检定修正变体。

#### Scenario: High cult alertness alters a later scene
- **WHEN** 玩家多次强闯失败致使邪教警戒度越过阈值
- **THEN** 后续相关场景依据世界状态旗标自动切换为强化守备版本并记录原因

### Requirement: Multi-Solution Ending Families and Fail-Forward Paths
每个启用本规格的主案 MUST 提供至少 3 个差异显著的结局家族（包含“抽身离开”“加入邪教”“牺牲伙伴”等方向）；非致命失败与死亡事件 MUST 优先触发向前失败路径（重伤、被囚、疯狂分支）而非生硬读档结束。

#### Scenario: Failing forward instead of instant game over
- **WHEN** 玩家在关键调查或战斗中检定失败或生命归零但具备分支条件
- **THEN** 游戏推进至对应的负伤、疯狂或被俘剧情分支，保持叙事连续性

### Requirement: Free-Form Deduction Board and Companion Dynamics
游戏 MUST 提供自由拖拽组合线索形成假说的推理板（错误假说会引发实际误导或信任/时间后果），且已招募伙伴 MUST 依据玩家选择产生争执、离队或背叛分支。

#### Scenario: Submitting a flawed hypothesis on the deduction board
- **WHEN** 玩家拖拽不匹配的线索组合并提交错误假说
- **THEN** 系统记录错误推论状态、消耗时间并触发相应 NPC 质疑或伙伴反应

### Requirement: Time Resource, Tide/Moon Cycle, Economy, and Archivist NG+
每次行动 MUST 消耗分钟并驱动限时任务及影响怪物强度的潮汐/月相周期；区域商店 MUST 支持符合年代的物品与信用评级议价；新游戏+“档案官”层 MUST 跨周目保留元知识并在后续周目解锁 Meta 对话，使角色隐约记住此前轮回。

#### Scenario: Starting a New Game+ run after recording an ending
- **WHEN** 玩家完成至少一次结局并开启档案官多周目
- **THEN** 关键角色在对应场景解锁基于历史周目旗标的 Meta 台词变体
