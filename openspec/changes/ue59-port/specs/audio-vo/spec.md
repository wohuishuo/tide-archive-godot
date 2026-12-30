## MODIFIED Requirements

### Requirement: Offline Audio Integrity
UE 5.9 `TideFX` MUST 使用 SoundClass/SoundMix 与 MetaSounds 离线承载仓库全部 1,892 个音频资产（BGM/AMB/SFX/813 中文 VO），保持零付费 API 与断音/爆音零缺陷。

#### Scenario: Running audio verification suite
- **WHEN** 执行 `python tools/audio/verify_audio.py`
- **THEN** 退出码为 0 且无缺失引用或损坏音轨

#### Scenario: Playing dynamic audio in UE 5.9 Android package
- **WHEN** 飞行模式下运行 Android 包并触发事件切换、骰子落定与 Boss 阶段转折
- **THEN** 音频淡入淡出与音效联动正常，无缺失音轨
