# Unreal Engine 5.9 移植工具链清单与风险评估

> 核查日期：2026-12-30 · 关联架构决策：[ADR-006](../architecture/decisions/ADR-006-migrate-to-ue59.md) · 目标工程：`E:\TideArchiveUE`（Android 竖屏为主）

## 一、UE 5.9 官方工具链要求（2026-12-10 正式版）

| 组件 | 最低要求 | 官方推荐 | 预估磁盘占用 |
|---|---|---|---|
| **Visual Studio（Windows C++）** | VS 2022 **17.14+**（MSVC **14.38**） | VS 2026（MSVC **14.50**） | 主体 ~8–12 GB（可装 D 盘）；共享组件 **3–6 GB 必占 C 盘** |
| **VS 工作负载** | *Game development with C++* + Windows SDK **10.0.22621.0+** | 同左 + Android C++ 调试组件（可选） | 已计入上行 |
| **Android Studio** | Koala（2024.1.2 Patch 1）+ | 最新稳定版 | ~3 GB |
| **Android SDK / Build Tools** | 最低编译 SDK **34**；最低安装（Min SDK）**26** | 目标 SDK **35**（Android 15）；Build Tools **35.0.1** | ~1–2 GB |
| **Android NDK** | **r27c**（`27.2.12479018`） | r27c（随 UE `SetupAndroid.bat` 安装） | ~2.5–3.5 GB |
| **JDK / Java** | **OpenJDK 21.0.3**（或 Android Studio 内置 `jbr`） | OpenJDK 21.0.3 | ~0.5 GB |
| **Unreal Engine 5.9 本体** | Core + Android Target Platform | 取消非必需的 Fab/Quixel 插件 | ~30.9 GB（不含插件） |

> 来源依据：UE 5.9 官方发布说明与 Android / Visual Studio 兼容性文档（检索于 2026-12-30）。待 UE 5.9 安装完成后，以引擎目录 `Engine/Config/Android/*` 与 `Engine/Build/BatchFiles/Android/SetupAndroid.bat` 为最终校验口径。

## 二、本机现状与盘符检查（实测）

- **CPU / GPU**：Intel Core Ultra 5 225H · **Intel Arc 130T 核显**（编辑器与着色器编译偏慢 → 优先命令行 `UBT` / `UnrealEditor-Cmd`，禁用 Lumen/Nanite）。
- **磁盘剩余**：
  - **C 盘**：约 **11.5–11.9 GB**（UE 5.9 下载 69% 时实测；待写完剩余 7.5 GB 后仅剩约 **4 GB**，**严重不足以安装 VS 共享组件**）。
  - **D 盘**：**92.6 GB** 可用（适合迁移 `D:\UE_5.9` 与安装 `D:\VS2022`）。
  - **E 盘**：**70.0 GB** 可用（规划放 `E:\TideArchiveUE`、`E:\TideArchiveUE\DDC`、Intermediate 与打包输出）。
- **C 盘历史占用大户（只读盘点，未删任何文件）**：
  - `C:\Users\艾莉\Documents\Codex`：**87.4 GB**
  - `C:\Users\艾莉\.gemini`：**49.8 GB**（历史 agent 截图、产物与日志）
  - `C:\pagefile.sys`：**35.7 GB**
  - `C:\Users\艾莉\Epic Games\UE_5.9`：**28.3 GB**（本次安装主体）
  - `C:\Users\艾莉\scoop`：**23.6 GB**
  - `C:\hiberfil.sys`：**12.6 GB**
  - `AppData\Local\Android`：4.0 GB · `Downloads`：3.6 GB · `Program Files (x86)\Microsoft Visual Studio`：3.5 GB（仅安装器/共享组件，**无 VS 实例**）

## 三、已具备 vs 缺失项

| 项目 | 本机状态 | 风险与说明 |
|---|---|---|
| Epic Games Launcher + UE 5.9 | ⏳ 下载安装中（`C:\Users\艾莉\Epic Games\UE_5.9`） | **高风险 1**：路径含中文 `艾莉`，UBT / Android Gradle 易异常；**高风险 2**：写完后 C 盘仅剩 ~4 GB，且排队中还有 `FabPlugin_5.9`、`QuixelBridge_5.9` |
| CMake | ✅ `C:\Users\艾莉\scoop\shims\cmake.exe` | 可用于脱离编辑器构建 `TideRules` |
| Visual Studio / MSVC（`cl`） | ❌ **未安装**（`vswhere` 无实例，UE **不会**自动安装 VS） | 无任何 C++ 编译器（`cl`/`clang`/`clang++`/`g++` 均缺失） |
| Android SDK | ⚠ 已存在 `%LOCALAPPDATA%\Android\Sdk`（含 `build-tools`/`platforms`/`platform-tools`） | 需核对是否已含 SDK 35 与 Build Tools 35.0.1 |
| Android NDK r27c | ❌ 缺失（未见 `ndk` 目录） | 可在 UE 装好后通过 `SetupAndroid.bat` 或 sdkmanager 安装 |
| OpenJDK 21 | ❌ 不在 PATH | 需安装 OpenJDK 21 或 Android Studio |

## 四、建议下一步（需用户确认，未经许可不删除/不移动/不安装）
1. 释放 C 盘空间（如管理员执行 `powercfg -h off` 释放 12.6 GB，或将 `pagefile.sys` 移至 D 盘，或清理用户勾选的 `Codex` / `.gemini` 历史大目录）。
2. 取消非必需的 `FabPlugin_5.9` / `QuixelBridge_5.9`；UE 5.9 装完后建议移至纯英文路径 `D:\UE_5.9` 并在 Launcher 重新定位验证。
3. 安装 VS 2022 Community 17.14+（`--installPath D:\VS2022`，工作负载 `Microsoft.VisualStudio.Workload.NativeGame` + Windows SDK），再用 `SetupAndroid.bat` 补齐 NDK r27c / SDK 35 / JDK 21。
