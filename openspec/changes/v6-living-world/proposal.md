# Proposal: v6-living-world

## Why
用户于 2026-12-30 提出更高阶的《潮痕档案》目标：打造“像小说里面游戏一样”的高自由度系统化暗黑哥特叙事 RPG、统一的高级二次元哥特审美（拒绝 AI PPT 拼接感）、可供用户亲自调参并一键导出 JSON 发回诊断的**超详细作弊调试台（Cheat Console）**，以及一批可选特性开关驱动的离谱脑洞创意。本变更将这些需求固化进 OpenSpec 与 Beads（`E13`–`E16`），供 Neon 接手按优先级落地。

## What Changes
- **E13 作弊调试台与一键 JSON 导出（P0，最先实现）**：新增仅在非 Shipping 构建（及显式 `-TideCheats` 参数测试包）启用的 `TideDebug` 模块与统一命令注册表 `UTideCheatRegistry`，提供 UE 控制台命令 `tide.*` 与手机端 4 指轻触/左上角长按 2 秒唤出的 `UTideDebugConsoleWidget`（8 大分页、触控 ≥144px、命令历史、自动补全），支持一键导出/导入 schema `tide-debug/1` JSON（剪贴板 + `Saved/TideDebug/` + Android 共享下载目录）并标记存档 `cheated=true`。
- **E14 活态世界高自由度沙盒（P1）**：每案自由漫游街区地图、≥3 种接近动词、时钟驱动的 NPC 日程/记忆/流言/谎言、声响热度/警觉/邪教警戒、世界状态旗标图、≥3 族多结局与“向前失败”、自由推理板、潮汐月相与多周目“档案官”Meta 对话。
- **E15 高级审美与视听圣美（P1）**：统一暗黑哥特 × 二次元 VTuber 级美术圣经、统一材质语言（黄铜细框/黑曜石玻璃/羊皮纸/火漆/墨迹转场）、主角 100+ 网格分块与物理摆动、基于 `*_dn` 深度图的视差演出层、全物品拾取/检视/独立音效、属性→外观联动、自适应音乐分轨与 1080p+/4K 源资产审计。
- **E16 离谱脑洞实验室（P3，全部独立特性开关）**：手机硬件感知、心跳震动、音频频谱彩蛋隐藏案、低 SAN 不可靠 UI、自我改写档案、倒叙梦境、双机守秘人协作、无 AI 程序化流言生成器、通关后可解锁的通灵板作弊神器。

## Capabilities

### New Capabilities
- `cheat-console`: 开发调试与作弊控制台、8 大分页参数调节、一键 `tide-debug/1` JSON 导入/导出与 `Tide.Cheat.ExportRoundTrip` 自动化回归。
- `living-world-freedom`: 小说级高自由度系统化沙盒，含街区地图、接近动词、NPC 日程/记忆/谎言、热度后果、世界旗标图、推理板与档案官多周目。
- `art-direction-excellence`: 统一暗黑哥特二次元美术圣经、材质语言、100+ 分块物理人偶、深度视差电影层、物品检视、属性外观联动与自适应分轨音频。
- `wild-ideas`: 全部以独立 Feature Flag 隔离的可选实验性创意（规格先行，不阻塞主线）。

## Impact
- **UE 5.9 工程**：新增 `Source/TideDebug`（Editor/Development 默认启用，Shipping 宏裁剪）；E14 需在纯 C++17 `TideRules` 中扩展 `WorldState` 图与 NPC 日程并生成新的黄金轨迹版本。
- **兼容性**：不破坏既有 `v5-governance` 80/80 黄金轨迹基线；所有脑洞特性与沙盒扩建均通过 Feature Flag 与按案灰度（自 `reef_oath` 起步）控制风险。
- **交付节奏**：E13 最先落地（无前置阻塞），随后合并 Cluster C/E/F 与 Cluster G 真机认证，再推进 E15 与 E14。
