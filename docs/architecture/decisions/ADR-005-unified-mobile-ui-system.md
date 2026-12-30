# ADR-005：统一移动端暗黑哥特 UI 组件库与主题

状态：proposed
决策者与接受依据：尚无（待用户评审接受）
日期：2026-12-30
取代 / 被取代：无
实现状态：部分既有（v4.1 基线），待 v5 规范化收口
验证状态：未验证

## 背景
历史迭代中不同页面曾出现风格割裂（AI-PPT 圆角彩边、发光线框、字体与按钮尺寸不统一、切换叠字闪烁）。用户明确要求按商业二次元暗黑哥特美术基准与 Android 官方移动端规范打造一致体验。关联特征：`C-002`；风险：`R-004`；验证：`V-003`、`V-006`。

## 决策与理由
所有页面（含后续新增伙伴面板、封存箱 UI、地区商店锁定页、筛选页签）必须复用 `scripts/ui/theme_builder.gd`（`UiThemeBuilder`）与 `scripts/ui/ui_aaa_assets.gd`（`UiAaaAssets`）作为唯一外观来源：
- 雕花板材（`title_sub_plaque` / `title_cta_ribbon` / `modal_folio_frame`）与复古黄铜/暗绯红配色，严禁手搓彩虹边框或发光线框 StyleBoxFlat；
- 触控目标 ≥48dp（1080×1920 ≥144px，等效 720×1280 ≥96px）；
- 统一字号阶梯（正文 24–28px，标题 28–36px，角标 ≥20px）；
- 滚动统一使用 `SmoothScroll`，通知与横幅统一走 `FxLayer` 串行队列防重叠；
- `canvas_item` 着色器统一使用 `varying vec4 v_tint` 防止 GL Compatibility 变色 bug。

## 替代方案
- **每个功能面板自带独立 StyleBoxFlat**：短期自由，长期必然退化为割裂的 AI-PPT 混杂风。放弃。

## 后果
- **正面**：新页面（如伙伴/商店/封存箱）可天然继承统一材质与触控热区，显著降低视觉回归风险。
- **负面**：新增特殊视觉形态时需先扩展 `UiThemeBuilder`/`UiAaaAssets` 公共原语，增加了前置协调。
- **残余风险**：自动指标无法替代审美审查，关键页面仍须经截图视觉复核。

## 合规性与验证
通过 `V-003`（触控最小尺寸检查）、`V-006`（`chaos_transition_audit.gd` HARD=0 与 `release_ui.gd`）及 `aaa_ui_capture.gd` 像素初筛+人工/视觉审阅。

## 重评条件与备注
当需要更换核心美术风格（如非暗黑哥特题材 DLC）时重评是否引入多主题 Token 切换。相关节点：`scene_view_ui`、`fx_layer`。
