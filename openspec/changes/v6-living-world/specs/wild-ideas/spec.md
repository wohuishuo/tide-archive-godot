## Purpose
沉淀《潮痕档案》中具有突破性与邪典气质的实验性创意需求，每一项 MUST 挂载于独立特性开关（Feature Flag）之后，仅作规格储备而不阻塞当前 UE 5.9 移植与发布主线。

## ADDED Requirements

### Requirement: Independent Feature Flags for All Wild Ideas
所有实验性创意 MUST 拥有独立关闭的默认 Feature Flag，确保随时可单独启停而不影响主线黄金轨迹与稳定性。

#### Scenario: Toggling an experimental feature off
- **WHEN** 任意 `wild.*` 特性开关处于关闭状态
- **THEN** 游戏运行路径、数值与黄金轨迹 100% 不受该特性影响

### Requirement: Phone-Aware Immersion and SAN Heartbeat Haptics
在开启对应开关时，游戏 MUST 支持读取设备低电量（压暗提灯）、真实夜晚时段（提高 SAN 判定压力）、摇晃手机驱散幻觉，以及与当前 SAN 同步节奏的心跳触觉震动。

#### Scenario: Low battery and night-time environmental reaction
- **WHEN** `wild.phone_sensors` 开启且设备电量低或处于夜间
- **THEN** 提灯亮度随电量衰减且夜晚 SAN 检定出现提示性氛围变化，摇晃设备可中断幻觉覆盖

### Requirement: Fourth-Wall Cult, Unreliable UI, and Self-Rewriting Archive
在开启对应开关时，系统 SHALL 支持通过 VO 音频频谱中隐藏的密码解锁隐藏案件、低 SAN 下发生按钮换字/伪选项/正文句中自改的不可靠 UI，以及在特定结局后微妙改写此前已读案卷文字的自我改写档案。

#### Scenario: Triggering unreliable UI under critically low SAN
- **WHEN** `wild.unreliable_ui` 开启且玩家理智低于阈值
- **THEN** 局部按钮标签或正文句中出现短暂错位/自改演出，但不破坏核心结算与存档正确性

### Requirement: Reverse Dream Sequence, Keeper Co-Op, Rumor Gen, and Diegetic Console
系统 SHALL 为以下独立特性预留规格与开关：倒叙演出的梦境章节、第二台手机担任守秘人（Keeper）经局域网推送事件的协作模式（远期）、基于世界旗标图的无 AI 程序化流言生成器，以及首次通关后解锁的叙事内作弊神器（伪装为通灵板的 lore-safe 控制台）。

#### Scenario: Unlocking the Ouija board artifact console after first clear
- **WHEN** `wild.ouija_console` 开启且玩家至少完成一个结局
- **THEN** 标题/菜单解锁叙事化通灵板界面，允许切换不破坏主线叙事的趣味覆写
