# Audio and Voice-Over Specification

## Purpose
保障《潮痕档案》离线 BGM、环境音、SFX 对象池与 813 条中文配音的声画协同质量、事件动态联动、校验完整性与零付费 API 原则，杜绝爆音、断音与缺失引用。

## Requirements

### Requirement: Offline Audio Integrity
仓库内全部 BGM、环境音、SFX 与中文 VO 资产 SHALL 保持离线可用、格式合规并通过 `tools/audio/verify_audio.py` 校验，不得依赖任何运行时付费 API。

#### Scenario: Running audio verification suite
- **WHEN** 执行 `python tools/audio/verify_audio.py`
- **THEN** 退出码为 0 且无缺失引用或损坏音轨

### Requirement: Dynamic Event Audio Cueing
骰子落定/大成功/大失败、伙伴招募、探索协力、物品使用与 Boss 战阶段转折 SHALL 触发对应 SFX、BGM 切换或环境音渐强。

#### Scenario: Critical success or fumble roll
- **WHEN** 3D 骰盘落定为大成功或大失败
- **THEN** `AudioDirector` 同步播放 `crit_gong` 或 `fumble_shatter` 音效并配合特效反馈
