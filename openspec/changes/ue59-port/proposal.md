# Proposal: ue59-port

## Why
用户于 2026-12-30 明确要求准备将《潮痕档案》全量移植至 **Unreal Engine 5.9**（2026-12-10 正式发布），目标平台以 **Android 竖屏为主**，**一次性迁移全部 10 个主案件与全部系统**。Godot `v5-governance` 分支保留为参考基线与黄金轨迹源。

## What Changes
- **架构底座迁移（ADR-006）**：新建独立仓库 `E:\TideArchiveUE`（Git LFS 管 `Content/**/*.uasset`，DDC 放 E 盘）。
- **核心规则抽离**：以零 UObject 依赖的纯 C++17 静态库 `TideRules` 实现全部 CoC 7e 规则、战斗、物品、年代、伙伴与存档逻辑，由 `TideCore`（Subsystem）封装。
- **数据与资产保真**：直接以 NonUFS 读取原始 `cases/*.json`、导入全部 1,045 美术与 1,892 音频资产。
- **表现层重构**：UMG + CommonUI（25 面板 + 雕花板材，1080×1920 触控 ≥144px）、SceneCapture2D 顶层骰子剧场（修复标题卡遮挡）、UMG/Slate 自定义 Live2D Widget（69 套自研人偶）、MetaSounds + Niagara UI 特效。
- **顺带根治 Godot 遗留缺陷**：结局面板首帧布局防重叠、对话框第 4 行防裁剪、骰盘动画期延迟标题卡。

## Capabilities

### New Capabilities
- `engine-port-parity`: Godot 黄金轨迹导出（10 案 × 8 路线 `port/golden/*.jsonl`）与 `TideRules` 100% 行为一致性认证。

### Modified Capabilities
- `case-catalog`、`dice-theatre`、`companions`、`regional-shops`、`era-gear`、`mobile-ui-system`、`live2d-cast`、`audio-vo`、`item-fx`、`performance`、`qa-certification`、`dev-orchestration`：业务与体验需求保持不变，运行载体从 Godot 4.7 切换至 Unreal Engine 5.9（Mobile Forward + Vulkan/ES3.1）。

## Impact
- 不删除 Godot 仓库历史；`v5-governance` 持续作为规范与黄金轨迹权威源。
- 需用户确认后补齐 Visual Studio / MSVC + Android NDK/JDK 工具链（注意 C 盘仅剩 ~24GB）。
