## MODIFIED Requirements

### Requirement: Standalone Top-Level Dice Overlay
在 UE 5.9 中，`TideFX` MUST 使用 `SceneCapture2D` + 透明 `UTextureRenderTarget2D` 将真 3D 骰子合成至最高 ZOrder 的常驻 UMG Overlay（绝不 reparent），并在掷骰动画期间延迟章节标题卡以防遮挡。

#### Scenario: Roll triggered during dialogue transition
- **WHEN** 玩家在普通选项或对话推进期间触发 CoC 检定
- **THEN** 骰子剧场独立保持可见并播放完整的 3D 滚动动画，不被 `scene_view.refresh()` 隐藏或中断

#### Scenario: Roll triggered during scene entry with intertitle
- **WHEN** 带有检定的选项进入包含章节标题卡的新场景
- **THEN** 标题卡进入队列等待骰子动画与 0.55 秒定格结束后再播放，骰子不被遮挡
