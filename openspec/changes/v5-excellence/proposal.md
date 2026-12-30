# Proposal: v5-excellence

## Why
v4.1.0 真机试玩暴露出四个核心问题与品质瓶颈：
1. 选案台 `CASES` 顺序把 5 个 0 战斗短篇排在前 5 位，玩家误以为没有长剧情与 Boss；
2. 3D 骰子动画因 reparent、父级隐藏、`low_processor_mode` 与首帧 `delta` 尖峰频繁跳过/卡死；
3. 缺少伙伴招募/协力、地区限定商店（且存在随身购买后门）与按年代限制携带/封存箱；
4. 多代理并行开发缺少统一架构基线、OpenSpec 规格、独立 Beads 任务历史与防冲突/崩溃抢回机制。

## What Changes
- **M0（本轮）**：建立 `docs/architecture/` 架构基线（ADR-001..005）、`openspec/` 12 项规格、Tide 仓库独立 Beads（11 个 Epic + 19 条历史回填）、多集群防冲突编排工具，以及 2 集群试点（`E1` 旗舰前置 + `E3` 骰子剧场修复）。
- **M1–M4（规划）**：按总设计蓝图逐步完成伙伴/地区商店/年代装备（原 v4.2 10-agent 分工）、10 案邪典叙事与 Boss 演出、Live2D/音频/VFX 视听飞跃、1080×1920 `p95 < 20ms` 与最终发布。

## Capabilities

### New Capabilities
- `companions`: 13 名伙伴招募、队伍上限 2 人、探索奖励骰与战斗插件技能/重伤撤离。
- `regional-shops`: 封堵随身购买后门，仅补给区允许交易并带有限库存与商人演出。
- `era-gear`: 全物品年代元数据、案件年代规则与零删件封存箱。
- `dev-orchestration`: 独立 Beads 治理、文件租约、merge-slot 队列、gate 限流与 watchdog 崩溃抢回。

### Modified Capabilities
- `case-catalog`: 前置 5 大旗舰长篇，新增筛选页签、徽章与旧中篇 Boss 规划。
- `dice-theatre`: 独立顶层常驻 Overlay，解决 reparent/隐藏/低功耗/首帧尖峰 4 个跳过根因。
- `mobile-ui-system`: 提升触控最小尺寸标准至 ≥48dp（1080w ≥144px / 720w ≥96px）并强化防重叠。
- `live2d-cast`: 统一二次元哥特色温与商人/Boss 挂载规范。
- `audio-vo`: 强化事件音效联动与零付费 API 约束。
- `item-fx`: 物品独立反馈路由与属性联动外观/UI。
- `performance`: 固化 1080×1920 `p95 < 20ms` 与骰盘隐藏 GPU 节能策略。
- `qa-certification`: 双级门禁、黑盒崩溃自动开 Beads bug 与像素初筛+视觉复核。

## Impact
- 仅 M0 涉及试点修复 `scripts/case_desk.gd`、`scripts/ui/scene_view.gd`、`scripts/dice_panel.gd`、`scripts/ui/poly_dice_widget.gd`（外加新增 `docs/architecture/`、`openspec/`、`.beads/`、`docs/orchestration/`、`tools/`）。
- 不修改版本号、不发布 APK/EXE、不触碰 BookRealm 仓库与 Plane 服务。
