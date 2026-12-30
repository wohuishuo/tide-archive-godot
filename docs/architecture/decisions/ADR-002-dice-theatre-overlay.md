# ADR-002：骰子剧场独立顶层 Overlay（绝不 reparent）

状态：proposed
决策者与接受依据：尚无（待用户评审接受）
日期：2026-12-30
取代 / 被取代：无
实现状态：试点实施中（M0）
验证状态：未验证

## 背景
v4.1 真机实测大量投骰跳过动画直接出结果。已查明 4 个根因：(a) `scene_view.refresh()` 先 `_refresh_dice()` 再 `_refresh_action_area()` → `_place_dice_panel()` reparent 触发 `visibility_changed` → `_sync_poly_viewport_mode(false)` 停用 `Dice3DViewport` 与 `_process`；(b) 普通选项模式下骰盘位于 `_choice_overlay` 内，等待对话时父级隐藏导致动画隐形；(c) `project.godot` 开启 `run/low_processor_mode=true` 在 Android 饿死 SubViewport 重绘；(d) 切场首帧 `delta` 尖峰吞噬动画时间。关联特征：`C-001`、`C-002`；假设：`A-003`；风险：`R-001`；验证：`V-002`。

## 决策与理由
将骰盘改造成 `SceneView` 下固定常驻的独立顶层 `DiceTheatreOverlay`（高 `z_index = 16` 或同级独立顶层全屏容器，绝不再被 `remove_child`/`add_child` 搬动）。叠加三项保障：
1. 引入 `roll_seq` 序号去重，同一检定不重复重启也不被 refresh 提前隐藏；
2. 动画播放期间临时将 `OS.low_processor_usage_mode = false`，结束后立即恢复；
3. 首帧 `delta` 尖峰保护（忽略/钳制异常首帧），落定后保留 0.55s 结果定格再淡出，支持轻触跳过；
4. 骰子数字图集 `SubViewport`（`_tens_atlas_vp`/`_units_atlas_vp`）始终保持 `UPDATE_ONCE`（避免未首绘即禁用导致骰面空白）。

明确不在此决策范围：不退回 2D 多边形骰子（用户明确否决），不重绘骰子 3D 网格。

## 替代方案
- **保留 reparent 仅加保护标志位**：无法解决父级 `_choice_overlay` 隐藏问题，且状态耦合极脆。放弃。
- **全局永久关闭 `run/low_processor_mode`**：增加手机待机发热与耗电，不符合移动端功耗目标。放弃。

## 后果
- **正面**：根治全部 4 个跳过根因，探索/战斗/燃运/孤注一掷/心理/SAN/成长检定可走统一剧场。
- **负面**：增加一个顶层常驻遮罩节点，须严格在隐藏时把 `Dice3DViewport` 切回 `UPDATE_DISABLED` 并停止 `_process` 与粒子，防止后台 GPU 消耗。
- **残余风险**：需在 Android 真机与 1080×1920 实测确认瞬时帧率与功耗（`V-002`/`V-005`）。

## 合规性与验证
通过 `V-002`：非无头 GPU 截帧脚本在 `t=0.05/0.25/0.55/0.90` 采样像素差并肉眼读取图片，检查动画完成后 `low_processor_usage_mode` 恢复原值，图集骰面清晰可读。

## 重评条件与备注
若真机仍出现 GL Compatibility SubViewport 丢帧或黑屏，重评是否改用预烘焙物理关键帧序列或独立渲染线程。相关节点：`dice_theatre_overlay`、`scene_view_ui`、`audio_director`、`fx_layer`。
