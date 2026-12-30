# Live2D Cast Specification

## Purpose
定义 69 套 Live2D 人偶在角色、NPC、商人、伙伴与 Boss 上的统一二次元哥特画风、驱动状态与色温融合标准。

## Requirements

### Requirement: Unified Gothic Anime Art and Shader Safety
所有 Live2D 人偶渲染与羽化融合着色器 MUST 维持统一暗黑哥特二次元线稿与环境色温，GL Compatibility 下 `canvas_item` 着色器必须使用 `varying vec4 v_tint` 而非 `COLOR = tex * COLOR`。

#### Scenario: Rendering multiple puppets on a dark gothic backdrop
- **WHEN** 在 GL Compatibility 渲染器中加载主角、队友或 Boss 人偶
- **THEN** 无白边、鬼影、贴纸割裂或色偏 bug，且支持呼吸、眨眼、口型与 `expr` 表情切换

### Requirement: Merchant and Boss Puppet Integration
补给区商人 SHALL 挂载对应 Live2D 人偶与台词；每个主案件高潮 Boss SHALL 具备登场破框与阶段表情/缩放演出。

#### Scenario: Entering a Boss encounter
- **WHEN** 玩家触发案件高潮 Boss 战
- **THEN** Boss 人偶完成入场演出并随半血阶段切换状态表现
