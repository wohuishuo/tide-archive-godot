# Unreal Engine 5.9 移植工具链清单与风险评估

> 更新日期：2026-12-30 · 关联架构决策：[ADR-006](../architecture/decisions/ADR-006-migrate-to-ue59.md) · 目标工程：`E:\TideArchiveUE`（Android 竖屏为主）· 远端仓库：`wohuishuo/tide-archive-ue`（private）

## 一、UE 5.9 官方工具链要求（以本机引擎脚本与配置为最终口径）

校验来源：`D:\Epic\UE_5.9\Engine\Config\Android\Android_SDK.json` 与 `D:\Epic\UE_5.9\Engine\Extras\Android\SetupAndroid.bat`。

| 组件 | 引擎要求 | 本机安装版本 | 路径 / 状态 |
|---|---|---|---|
| **Unreal Engine 5.9** | Core + Android Target Platform | UE 5.9.0（2026-12-10 正式版） | `D:\Epic\UE_5.9`（已移出中文路径；Android 模块待 Epic Launcher 确认完成） |
| **Visual Studio（Windows C++）** | VS 2022 **17.14+**（MSVC **14.38+**）+ Windows SDK **10.0.22621.0+** | **VS Build Tools 2022 `17.14.35`**（`17.14.37411.7`）、MSVC **`14.44.35207`**、Windows SDK **`10.0.26100.0`** | `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools`（✅ 就绪，无需重装；早期 `vswhere` 漏加 `-products *` 导致误判） |
| **Android SDK Root** | 纯英文路径，免去 NDK/Gradle 中文路径问题 | `cmdline-tools;latest`（`13114758`）+ `platform-tools` **`37.0.3`** | `E:\Android\Sdk`（✅ 就绪；原 `%LOCALAPPDATA%\Android\Sdk` 保留未动） |
| **Android Platforms** | `Android_SDK.json` / `SetupAndroid.bat`: **`android-36`** | **`platforms;android-36`** (rev 2) + **`platforms;android-35`** (rev 2) | `E:\Android\Sdk\platforms\`（✅ 就绪） |
| **Android Build Tools** | `Android_SDK.json`: **`36.0.0`** · `SetupAndroid.bat`: **`36.1.0`** | **`36.0.0`** + **`36.1.0`** + **`35.0.1`** | `E:\Android\Sdk\build-tools\`（✅ 就绪） |
| **Android CMake** | **`3.22.1`** | **`cmake;3.22.1`** | `E:\Android\Sdk\cmake\3.22.1`（✅ 就绪） |
| **Android NDK** | **`r27c`（`27.2.12479018`）**（Min `r27c`, Max `r29`） | **`27.2.12479018`（`r27c`）** | `E:\Android\Sdk\ndk\27.2.12479018`（✅ 就绪） |
| **JDK / Java** | OpenJDK 21 | **Temurin OpenJDK `21.0.11+10`** | `E:\Android\jdk-21`（✅ 就绪，自 scoop `temurin21-jdk` 复制到纯英文路径） |
| **CMake / Ninja / MinGW / LFS** | 脱离编辑器验证 `TideRules` | `cmake 4.3.4`, `ninja 1.13.2`, `g++ 16.2.0`, `git-lfs 3.7.1`, `bd 1.4.0` | ✅ 就绪（运行 `TideRules` CTest 前需将 `C:\Users\艾莉\scoop\apps\mingw\current\bin` 加入 `PATH`） |

> 注：未安装 Android Studio（非必需，已直接通过 `commandlinetools` + `sdkmanager` 配置全部 SDK/NDK/CMake 组件与许可证）。`FabPlugin_5.9` 与 `QuixelBridge_5.9` 跳过不装。

## 二、用户环境变量（已写入 User Scope）

| 变量名 | 值 |
|---|---|
| `ANDROID_HOME` | `E:\Android\Sdk` |
| `ANDROID_SDK_ROOT` | `E:\Android\Sdk` |
| `NDKROOT` | `E:\Android\Sdk\ndk\27.2.12479018` |
| `NDK_ROOT` | `E:\Android\Sdk\ndk\27.2.12479018` |
| `JAVA_HOME` | `E:\Android\jdk-21` |

## 三、硬件与磁盘基线（2026-12-30）

- **CPU / GPU**：Intel Core Ultra 5 225H · **Intel Arc 130T 核显（16 GB）** → 优先命令行 `UBT` / `UnrealEditor-Cmd`，禁用 Lumen / Nanite，**并发 UE 构建上限 = 1**。
- **磁盘剩余**（SDK/NDK/JDK 装至 E 盘后）：
  - **C 盘**：**42.93 GB** 可用
  - **D 盘**：**54.19 GB** 可用（`D:\Epic\UE_5.9` 安装与 Android 模块下载目标盘）
  - **E 盘**：**66.27 GB** 可用（`E:\TideArchiveUE`、`E:\TideArchiveUE\DDC`、`E:\Android\*`、Archive 输出）

## 四、下一步
1. 等待 / 确认 Epic Games Launcher 中 UE 5.9.0 **目标平台 Android（10.2 GB）** 模块安装完成。
2. 在 `E:\TideArchiveUE` 脚手架 UE 5.9 工程（`TideArchive.uproject`、`TideRules.Build.cs`、`TideCore`、`Config/*`），编译 `TideArchiveEditor Win64 Development`，运行 Automation `Tide.Parity.GoldenRoutes`。
3. 使用 `RunUAT BuildCookRun -platform=Android -cookflavor=ASTC` 产出首个 Android 开发 APK，记录体积与 SHA-256 并推送 `wohuishuo/tide-archive-ue`。
