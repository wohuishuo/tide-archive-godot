# QA Certification Specification

## Purpose
定义《潮痕档案》双级自动化门禁、集群独立 APPDATA 档案隔离、黑盒测试崩溃超时捕获与自动建 bug 流程，以及脚本像素初筛加视觉模型复核的质量认证体系。

## Requirements

### Requirement: Dual-Level Gate with Profile Isolation
验证门禁 SHALL 分为 `fast`（案例校验+相关单测）与 `full`（全量规则/背包/浸泡/UI/chaos/性能/字体），并强制为各集群使用独立 APPDATA 目录（保留测试要求的精确目录名）。

#### Scenario: Concurrent gate execution
- **WHEN** 3 个集群同时调用 `tools/gate.ps1`
- **THEN** 同时最多 2 个 headless Godot 进程运行，第 3 个自动排队等待且互不污染档案

### Requirement: Crash Evidence and Pixel-First Visual Audit
黑盒测试 MUST 置于带超时的子进程中运行；若崩溃或失败，自动保存日志/截图并创建 `bd create --type bug --parent <issue>`；截图先做脚本像素指标初筛，异常图再经视觉模型检查。

#### Scenario: Dice roll visual certification
- **WHEN** 校验骰子动画修复
- **THEN** 必须保存多时刻真实 GPU 截帧、计算像素差异并由代理实际读取图像确认动画与定格可读
