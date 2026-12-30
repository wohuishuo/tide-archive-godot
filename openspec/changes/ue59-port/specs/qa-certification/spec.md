## MODIFIED Requirements

### Requirement: Dual-Level Gate with Profile Isolation
UE 5.9 工程 `E:\TideArchiveUE` SHALL 定义双级门禁：`fast`（UBT 编译 + `TideRules` CTest 单测）与 `full`（UE Automation `Tide` + 10 案黄金轨迹对照 + Android ASTC 打包 + 截图像素初筛与视觉复核）。

#### Scenario: Concurrent gate execution
- **WHEN** 3 个集群同时调用 `tools/gate.ps1`
- **THEN** 同时最多 2 个 headless Godot 进程运行，第 3 个自动排队等待且互不污染档案

#### Scenario: Executing UE full gate
- **WHEN** 集群合并前运行 UE `full` 门禁
- **THEN** UBT 编译、黄金轨迹对照、Automation 测试与打包校验全部退出码 0
