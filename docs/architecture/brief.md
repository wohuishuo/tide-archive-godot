# 潮痕档案（Tide Archive）架构问题简报

## 用户目标与业务价值
打造一款离线可玩、竖屏单手友好、达到商业二次元暗黑哥特手游品质标准的 CoC 7e 互动恐怖 RPG（《潮痕档案》）。近期关键业务诉求（2026-12-30 用户试玩 `v4.1.0` 后提出）：
1. 解决“只看到 4 个超短剧情”——让 5 部高体量神话旗舰长篇与完整 Boss 演出成为首要入口；
2. 根治投骰动画跳过/卡死——确保全部检定路径播放 3D 天鹅绒骰盘物理滚动；
3. 新增伙伴招募/协力战斗/探索奖励骰、地区限定商店、按年代限制携带与封存箱、物品独立动画/SFX/VFX 及属性联动外观/UI；
4. 建立可持续演进的多集群并行开发体系（架构工作台 + OpenSpec + 仓库独立 Beads 任务与全历史追溯 + 防冲突/防空转/崩溃抢回编排）。

## 已知事实与来源
- **项目基线**：`v4.1.0`（`main @ 240370f`，19 条历史提交），Godot 4.7.2，GL Compatibility 渲染后端，目标平台 Android 竖屏（720×1280 基准视口，1080×1920 实测）。
- **现有内容盘点**：10 个主案件 JSON + 3 个演练案（`cases/`），其中旗舰 5 案（`reef_oath` 94 场/4 战、`black_goat_sanatorium` 96/5、`thirteenth_bell` 108/4、`beneath_ground` 100/8、`bulltown_revolver` 98/3）被排在 `scripts/case_desk.gd` `CASES` 常量第 6–10 位；前 5 位均为 0 战斗短中篇。
- **现有资产盘点**：1,045 个美术文件、69 套 Live2D 人偶（`art/puppets/`）、1,892 个音频文件、78 个 `ui_aaa` 板材、64 枚图标。
- **骰子跳过根因**：(a) `scene_view.refresh()` 中 `_place_dice_panel()` 搬动节点触发 `visibility_changed`，导致 `_sync_poly_viewport_mode(false)` 关闭 `Dice3DViewport`；(b) 骰盘位于 `_choice_overlay` 内，等待对话时父级隐藏；(c) `project.godot` 开启 `run/low_processor_mode=true`；(d) 切场首帧 `delta` 尖峰吞噬动画时长。
- **商店后门**：`pause_menu.gd`、`loadout_panel.gd`、`main.gd`、`objective_drawer.gd` 存在无条件购买入口；`item_catalog.gd` 与案件 JSON 无年代限制字段。

## 关键约束与未知
- **硬约束**：完全离线运行；零付费 API（音频/配音不得调用付费 API）；Android 单手竖屏触控目标 ≥48dp（1080w ≥144px / 720w ≥96px）；GL Compatibility 下 `canvas_item` 着色器禁用 `COLOR = tex * COLOR`（统一用 `varying vec4 v_tint`）；骰子图集 `SubViewport` 必须保持 `UPDATE_ONCE`；保留玩家存档与跨时代封存装备，严禁删件。
- **关键未知**：真机中低端 Android GPU 在 `DiceTheatreOverlay` 独立运行与关闭低功耗模式期间的瞬时耗电/帧率波动（纳入 `V-002` 与 `V-005`）；后续 13 名伙伴同时在 UI 层与 Live2D 舞台挂载时的内存峰值（纳入 `R-003`）。

## 范围与非目标
- **本轮范围（M0）**：完成架构基线档案（含 ADR-001..005 与 F-01..F-06）、OpenSpec 规格与变更提案、Tide 独立 Beads 任务库与 19 条提交历史回填、多集群编排协议与工具，以及 2 集群试点（`E1` 旗舰前置 + `E3` 骰子剧场修复）。
- **非目标**：本轮不发布新版本、不修改 `config/version` 与 `version/code`、不一次性实现全部 M1–M4 游戏系统、不使用 Plane、不接入付费 API、不修改 BookRealm 仓库。
- **核心权衡冲突**：极致视听演出（3D 骰盘、Live2D、全屏特效、长镜头） vs 移动端帧率/内存与低功耗；通过“仅动画期间临时退出 low_processor_mode + 粒子≤60 + 仅强度>0 开启扭曲着色器 + 独立常驻 Overlay 零重建”化解。
