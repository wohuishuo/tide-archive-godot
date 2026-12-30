# Performance Specification

## Purpose
保障《潮痕档案》在竖屏 1080×1920 高画质呈现下的稳帧表现（p95 < 20ms）、粒子与扭曲着色器预算控制、3D 骰盘隐藏态 GPU 零空转以及长时运行内存零泄漏。

## Requirements

### Requirement: Frame-Time Budget at 1080x1920
非无头 1080×1920 典型游玩场景（含列表滚动、立绘与切场）SHALL 满足 `p95 < 20ms`，粒子总数上限 <= 60，屏幕扭曲着色器仅在强度 > 0 时激活。

#### Scenario: Running perf_ui benchmark
- **WHEN** 以 1080×1920 非无头模式执行 `tests/perf_ui.gd`
- **THEN** 输出 `p95 < 20ms` 且连续循环无明显内存泄漏

### Requirement: Idle GPU Hygiene for 3D Dice SubViewport
当 `DiceTheatreOverlay` 隐藏时，系统 MUST 将 `Dice3DViewport` 设为 `UPDATE_DISABLED` 并停止 `_process` 与粒子发射，但保持数字图集 `SubViewport` 在 `UPDATE_ONCE`。

#### Scenario: Closing dice theatre after a roll
- **WHEN** 骰子剧场淡出隐藏
- **THEN** 主 3D 视口停止每帧重绘且再次打开时骰面数字不空白
