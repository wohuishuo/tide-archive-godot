# Mobile UI System Specification

## Purpose
建立《潮痕档案》统一的暗黑哥特二次元移动端 UI 组件库与主题规范，覆盖 48dp 触控热区、字号阶梯、单手操作布局、惯性滚动以及防重叠防闪烁的切页交互标准。

## Requirements

### Requirement: Minimum Touch Target Size
全部可交互按钮与菜单行 SHALL 满足 Android 48dp 标准（1080×1920 >= 144px，等效 720×1280 >= 96px），主操作位于竖屏下 60% 单手拇指热区。

#### Scenario: Auditing interactive controls on portrait viewport
- **WHEN** 运行移动端 UI 尺寸巡检脚本
- **THEN** 主交互控件高度均不低于基准阈值且无截断溢出

### Requirement: Single Gothic Theme and Anti-Slop Guard
全部页面（含新增伙伴/商店锁定/封存箱/筛选页签）MUST 复用 `UiThemeBuilder` 与 `UiAaaAssets`，禁止手搓圆角彩边、发光线框等 AI-PPT 样式，且滚动统一使用 `SmoothScroll`。

#### Scenario: Rapid panel switching chaos audit
- **WHEN** 执行 `tests/chaos_transition_audit.gd`
- **THEN** 硬性文字重叠与弹窗覆盖计数（HARD）为 0
