## Purpose
定义《潮痕档案》UE 5.9 开发与测试阶段使用的超详细作弊调试台（Cheat Console）双前端架构、8 大功能分页、一键 `tide-debug/1` JSON 导入/导出协议以及存档作弊标记，确保玩家与开发者可精确调参并回传完整复现现场。

## ADDED Requirements

### Requirement: Build-Gated Cheat Module and Unified Registry
`TideDebug` 模块 MUST 仅在非 Shipping 构建中编译生效（`#if !UE_BUILD_SHIPPING`），并在需要供发布候选测试 APK 使用时支持通过 `-TideCheats` 启动参数显式开启；所有控制台命令与手机面板操作 MUST 经由统一的 `UTideCheatRegistry` 注册并调用各子系统的公共 API。

#### Scenario: Shipping build excludes cheats by default
- **WHEN** 以 Shipping 配置构建安装包且未传入 `-TideCheats` 测试开关
- **THEN** 调试命令表与移动端覆盖层入口均不可访问，且不产生调试按钮或手势响应

#### Scenario: Help command enumerates every registered command
- **WHEN** 玩家或开发者在控制台执行 `tide.help`
- **THEN** 输出结果 MUST 列出全部已注册的 `tide.*` 命令名、所属分页、参数签名与简短说明

### Requirement: Dual Front Ends with Mobile-First Overlay
系统 MUST 同时提供 UE 控制台命令前端（`tide.*` 及 `UTideCheatManager : UCheatManager`）与手机端覆盖层 `UTideDebugConsoleWidget`，覆盖层 MUST 支持 4 指轻触或左上角长按 2 秒唤出，并具备搜索框、8 大分页、滑块/开关、命令历史、自动补全与至少 144px 的竖屏触控目标。

#### Scenario: Opening mobile debug overlay via gesture
- **WHEN** 用户在非 Shipping 构建中使用 4 指轻触屏幕或在左上角持续按住 2 秒
- **THEN** `UTideDebugConsoleWidget` 在顶层展开，所有交互按钮高度均 `>= 144px`（按 1080×1920 基准）且支持命令历史与搜索过滤

### Requirement: Session, Stats, and Dice Debug Tabs
`UTideCheatRegistry` MUST provide Session (`tide.scene <id>`, `tide.case <id>`, `tide.choose <n>`, `tide.undo`, `tide.seed <n>`, `tide.rng.next` next 10 rolls, `tide.time <HH:MM>`, `tide.clock.freeze`), Stats (HP/SAN/MP/Luck/CR/cash, every skill/attribute, god mode, no SAN loss, force madness type), and Dice (force next value/tier, always crit/fumble, show threshold math, replay last roll in theatre, slow-motion 0.1–2×) tabs.

#### Scenario: Using dice override and replaying in theatre
- **WHEN** 用户在 Dice 分页开启“必大成功”或指定下次掷骰值后触发一次检定并执行重播
- **THEN** 检定结果严格匹配覆写值，阈值算式可见，且骰子剧场按当前慢动作倍率重播

### Requirement: Items, Clues, Companions, and Combat Debug Tabs
`UTideCheatRegistry` MUST provide Items (spawn by name/tag, clear inventory, toggle era filter, equip, item FX/SFX preview), Clues/Deductions/Trust (grant/revoke clue, solve deduction, set NPC trust, show flag graph), and Companions/Shops/Combat (recruit any companion, open any regional shop, restock, spawn monster encounter, one-hit kill, verbose combat log) tabs.

#### Scenario: Spawning a relic and verifying its FX preview
- **WHEN** 用户在 Items 分页按名称或标签生成一件道具并触发特效/音效预览
- **THEN** 道具进入背包且播放对应的独立视觉反馈与音效

### Requirement: Visual/Audio and Content QA Debug Tabs
`UTideCheatRegistry` MUST provide Visual/Audio (toggle each UI layer, puppet viewer for all 69 rigs with expressions/lip-sync, FX triggers, BGM/SFX/VO browser with ducking meters, low-SAN slider, safe-area/touch-target overlay, layout bounding-box overlay, FPS/frame-time/memory HUD, screenshot burst) and Content QA (unreachable scenes, visited %, auto-play route with seed N, golden-route replay with diff, stage-command validator) tabs.

#### Scenario: Inspecting any of the 69 puppet rigs
- **WHEN** 用户在 Visual/Audio 分页的人偶检视器切换任意人偶 ID、表情与口型测试开关
- **THEN** 画面实时加载对应人偶并显示指定表情与口型动作，无需重启案件

### Requirement: One-Click tide-debug/1 JSON Export and Import Round Trip
`tide.export [name]` MUST 将完整调试现场写入单个 `tide-debug/1` JSON 文件（`Saved/TideDebug/tide_debug_<yyyyMMdd_HHmmss>.json`），同时复制到剪贴板，并在 Android 端额外写入共享 Download 目录；JSON MUST 包含构建信息（commit/平台/设备/分辨率/安全区）、全部用户设置（音量/文字速度/自动速度/字号缩放/震动/语言）、全部激活的作弊覆写、完整会话快照（`StorySession::serialize`）、当前场景 ID/章节、RNG 种子与游标位置、最近 50 条日志、UI 图层状态、最近 20 次骰点与性能统计。`tide.import <file|clipboard>` MUST 完整恢复设置、覆写与会话状态。

#### Scenario: Automated export and import round trip
- **WHEN** 执行 `Tide.Cheat.ExportRoundTrip` 自动化测试（变更状态、激活覆写、导出 JSON、重置会话、从导出 JSON 导入）
- **THEN** 恢复后的场景 ID、属性数值、设置项与激活的作弊覆写 MUST 与导出前 100% 一致

### Requirement: Persistent Cheated-Save Marking
任意存档只要曾在该局会话中触发过任意作弊命令，系统 MUST 在存档快照中持久写入 `cheated=true` 并在存档槽与 HUD 上展示清晰的微型标记徽章。

#### Scenario: Marking a save after invoking a stat cheat
- **WHEN** 玩家在当前调查局调用 `tide.stats.san 99` 或开启无敌模式后保存游戏
- **THEN** 导出的存档 JSON 含 `"cheated": true`，读档列表与局内显示对应的已调试徽章
