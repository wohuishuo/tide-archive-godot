# Engine Port Parity Specification

## Purpose
定义《潮痕档案》从 Godot 4.7（`v5-governance` 基线）全量迁移至 Unreal Engine 5.9（`E:\TideArchiveUE`）期间的行为一致性、黄金轨迹对照、数据结构与工程门禁标准，确保一次性迁移全部 10 案及全部系统而不丢失规则细节。

## Requirements

### Requirement: Golden Trace Behavioral Parity
`TideRules`（纯 C++17 核心库）在输入与 Godot 黄金轨迹（`port/golden/<case>.jsonl`）相同随机种子与相同选择序列时，MUST 对全部 10 个主案件 × 8 条路线产出 100% 一致的 `scene_id`、骰点、结果等级、`hp`、`san`、`mp`、`luck`、`clues`、`inventory`、时钟与结局。

#### Scenario: Running golden trace parity suite across all 10 cases
- **WHEN** 使用 CTest 或 UE Automation `Tide.Parity` 回放全部 10 份黄金轨迹文件
- **THEN** 0 条轨迹分叉、0 项数值误差，且 80 条路线全部抵达与 Godot 完全一致的结局

### Requirement: Raw JSON Data Preservation
UE 5.9 工程 MUST 直接读取原始 `cases/*.json`（保持 `scenes` 为 list 结构）作为只读数据权威源，SHALL NOT 将主案件剧情静默转换为不透明的二进制 DataAsset 而丧失逐字节对照能力。

#### Scenario: Packaging cases for Android
- **WHEN** 构建 Android ASTC 安装包
- **THEN** 全部 10 个主案与 3 个演练案 JSON 通过 NonUFS 目录完整打包并可由 `FFileHelper` 正确解析

### Requirement: Pure C++ Core Decoupling and E-Drive Storage
规则模块 `TideRules` MUST 保持零 UObject 依赖以便独立构建与测试；UE 工程、DDC（`E:\TideArchiveUE\DDC`）、Intermediate 与打包输出 MUST 定向至 E 盘以保护剩余空间紧张的 C 盘。

#### Scenario: Building TideRules without Unreal Editor
- **WHEN** 使用本机 C++ 编译器与 CMake 构建 `TideRules`
- **THEN** 可脱离 Unreal Editor 完成编译并运行黄金轨迹对照测试
