## MODIFIED Requirements

### Requirement: Frame-Time Budget at 1080x1920
UE 5.9 Android 客户端 MUST 采用 Mobile Forward + Vulkan/ES3.1 渲染管线（禁用 Lumen/Nanite，ASTC 压缩，默认中档画质），并在目标竖屏 1080×1920 下维持稳帧与可控包体（监控 `R-010`）。

#### Scenario: Running perf_ui benchmark
- **WHEN** 以 1080×1920 非无头模式执行 `tests/perf_ui.gd`
- **THEN** 输出 `p95 < 20ms` 且连续循环无明显内存泄漏

#### Scenario: Profiling mobile forward build
- **WHEN** 在 Android 或移动端模拟预览下执行 1080×1920 典型场景
- **THEN** 无持续内存泄漏且帧时间稳定满足 p95 < 20ms 目标
