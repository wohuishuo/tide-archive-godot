# Design: ue59-port

## Context
详见 [ADR-006](../../../docs/architecture/decisions/ADR-006-migrate-to-ue59.md) 与 [docs/architecture/model.json](../../../docs/architecture/model.json)。本机：Intel Core Ultra 5 225H + Arc 130T 核显，C 盘 ~24.5GB / D 盘 92.6GB / E 盘 70.0GB。

## Architecture Summary
- **工程结构（`E:\TideArchiveUE`）**：`Source/TideRules`（纯 C++17）、`Source/TideCore`（UObject/Subsystem）、`Source/TideUI`（UMG + CommonUI + Live2D Slate Widget）、`Source/TideFX`（SceneCapture 骰子 + MetaSounds + Niagara UI）。
- **渲染配置**：Mobile Forward + Vulkan/ES3.1，关闭 Lumen/Nanite，ASTC 压缩，Android 默认中档画质。
- **黄金轨迹对照**：Godot `tests/golden_trace_export.gd` 产出 10 案 × 8 路线 `port/golden/<case>.jsonl`；`TideRules` 通过 CMake/CTest 与 UE Automation `Tide.Parity` 逐行验证。
- **并行集群**：沿用 `docs/orchestration/protocol.md`（独立 worktree + `lease.py` + `bd merge-slot` + `gate`）。

## Risks
- `R-007`（核显编辑器性能）→ 优先 CLI `UBT` / `UnrealEditor-Cmd`；
- `R-008`（C 盘空间）→ DDC/Intermediate/输出全放 E 盘，装 VS/NDK 前询问用户；
- `R-009`（自研 Live2D）→ 默认 `FSlateDrawElement::MakeCustomVerts`，备选 `ProceduralMeshComponent`；
- `R-010`（安卓包体）→ ASTC + 精简插件 + 音频压缩。
