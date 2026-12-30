# Design: v6-living-world

## Architecture Notes

### 1. `TideDebug` 模块与命令注册表（E13）
- **独立模块**：新增 `Source/TideDebug/`（`Type: Runtime`，但在 `TideDebug.Build.cs` 中通过 `#if !UE_BUILD_SHIPPING` 裁剪核心注册，或在 Shipping 构建里仅编译空壳；RC 测试包通过显式命令行 `-TideCheats` 启用）。
- **单一事实源**：`UTideCheatRegistry`（`UGameInstanceSubsystem`）维护全部 `tide.*` 命令的元数据（名称、分类分页、参数签名、默认值、说明、执行回调、当前覆写状态）。
- **双前端共享**：
  1. `UTideCheatManager : UCheatManager` + `IConsoleManager` 注册全部 `tide.*` 控制台命令。
  2. `UTideDebugConsoleWidget : UUserWidget`（UMG/Slate 移动端覆盖层），4 指轻触或左上角长按 2 秒唤出，支持搜索、8 大分页、滑块/开关、命令历史、自动补全与 ≥144px 触控区。
- **解耦调用**：所有作弊命令 **SHALL** 仅通过 `UTideSessionSubsystem`、`UTideAudioDirector`、`UTideUIFXSubsystem`、`UTideDiceTheatreSubsystem`（以及后续 `UTidePuppetWidget`）的公共 API 操作游戏状态，严禁直接篡改内部私有字段或 `nlohmann::json` 内存结构。
- **JSON 导入导出**：统一使用 UE 内置 `Json` / `JsonUtilities` 模块序列化 schema `tide-debug/1`；写入 `Saved/TideDebug/tide_debug_<yyyyMMdd_HHmmss>.json`，复制到剪贴板，并在 Android 端同步写入共享 `Download` 目录。

### 2. 活态世界沙盒扩展（E14）
- **纯 C++17 `TideRules` 扩展**：在零 UObject 依赖的 `TideRules` 中新增 `WorldState` 旗标图、`NpcSchedule` 时钟表、热度/警觉计数器与推理板假说校验，保证脱离编辑器仍可 CMake/CTest 回归。
- **黄金轨迹版本化**：旧 `Tests/Golden/*.jsonl` 保持不变以验证历史基线；启用 `WorldState` 的案件另起 `Tests/Golden/v6/<case>.jsonl` 黄金轨迹，避免规则演进造成伪回归。

### 3. 美术圣经与电影化渲染管线（E15）
- **材质与排版**：将黄铜细框、黑曜石玻璃、羊皮纸、火漆与墨迹转场固化为 `TideUI` 公共 Brush 与 Shader 参数；全界面遵循 8pt 间距网格与 3 级字号体系。
- **人偶与深度视差**：在 `TideFX` 现有 `MakeCustomVerts` 人偶渲染器基础上扩展 100+ 分块槽位与弹簧链物理，并利用已导入的 101 张线性 `*_dn` 深度法线图驱动视差偏移与烛火法线受光。
- **音频自适应**：在 `UTideAudioDirector` 上扩充 4 层自适应分轨（exploration / tension / combat / madness），后续按需审批启用 `MetasoundEngine`。

### 4. Risks & Mitigations
| 风险 | 影响 | 缓解策略 |
|---|---|---|
| **范围膨胀** | 延误可玩版本交付 | 所有 E14/E16 功能独立 Feature Flag；E14 仅从旗舰案 `reef_oath` 试点起步，逐步推广。 |
| **移动端性能退化** | Intel Arc 130T / 中端安卓掉帧 | 粒子与视差仅在可见态与中高画质档激活；保留 `TideDebug` FPS/帧时间/内存实时 HUD 监控。 |
| **规则与黄金轨迹漂移** | 破坏已验证 80/80 回归 | `TideRules` 旧路径保持 100% 兼容，活态世界扩展走显式旗标与独立 v6 黄金轨迹。 |
| **Shipping 误留作弊入口** | 破坏正式包平衡 | `#if !UE_BUILD_SHIPPING` 编译期硬裁剪；存档一旦使用作弊即持久写入 `cheated=true`。 |
