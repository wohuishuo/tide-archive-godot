## MODIFIED Requirements

### Requirement: Unified Gothic Anime Art and Shader Safety
UE 5.9 `TideUI` MUST 沿用 4 张暗黑哥特二次元参考图画风与统一色温，通过 C++ UMG/Slate 自定义 Widget（`FSlateDrawElement::MakeCustomVerts`）渲染全部 69 套自研图集+骨骼人偶（非 Cubism `.moc3`），保留呼吸/眨眼/口型/表情切换。

#### Scenario: Rendering multiple puppets on a dark gothic backdrop
- **WHEN** 在 GL Compatibility 渲染器中加载主角、队友或 Boss 人偶
- **THEN** 无白边、鬼影、贴纸割裂或色偏 bug，且支持呼吸、眨眼、口型与 `expr` 表情切换

#### Scenario: Rendering puppets inside UE 5.9 UI layer
- **WHEN** 加载 69 套人偶并在暗黑哥特背景上切换表情与口型
- **THEN** 无需额外离屏 RenderTarget，无白边、鬼影或贴纸割裂
