# Tasks: ue59-port

> 与 Beads Epic `E12`（`tools/beads_tide.py`）一一对应；运行 `sync-epics --update-tasks` 后自动回填 ID。

## E12 UE 5.9 移植（`engine-port-parity`）
- [ ] E12-00 [tide-p8v.1] 最初 idea：用户 2026-12-30 指示移植到 UE 5.9，Android 竖屏为主，一次性全量迁移 10 案与全部系统
- [ ] E12-01 [tide-p8v.2] 需求/Spec：`openspec/specs/engine-port-parity/spec.md`、`openspec/changes/ue59-port/` 与 `ADR-006`
- [ ] E12-02 [tide-p8v.3] 工具链检查（`docs/ue-port/toolchain.md`）与 `E:\TideArchiveUE` 工程脚手架（DDC/输出放 E 盘 + Git LFS）
- [ ] E12-03 [tide-p8v.4] Godot 导出 10 案 × 8 路线黄金轨迹 `port/golden/*.jsonl`
- [ ] E12-04 [tide-p8v.5] `TideRules` 纯 C++17 核心（StorySession + CoC 检定 + RNG）
- [ ] E12-05 [tide-p8v.6] `TideRules` CombatEngine（含 `COMPANION_SKILL_BASE=40`）+ 物品/年代/伙伴/职业/法术
- [ ] E12-06 [tide-p8v.7] `TideRules` 存档序列化、封存箱、限购库存与设置
- [ ] E12-07 [tide-p8v.8] 数据与资产导入管线（UE Python 导入 1,045 美术 + 1,892 音频 + NonUFS JSON 校验）
- [ ] E12-08 [tide-p8v.9] `TideUI` UMG + CommonUI 统一主题与雕花组件库（1080×1920 触控 ≥144px）
- [ ] E12-09 [tide-p8v.10] `TideUI` 25 个移动端 UI 面板（修复结局首帧重叠与第 4 行裁剪）
- [ ] E12-10 [tide-p8v.11] `TideFX` SceneCapture2D + RenderTarget 顶层骰子剧场（延迟标题卡防遮挡）
- [ ] E12-11 [tide-p8v.12] `TideUI` UMG/Slate 自定义 Live2D Widget（69 套自研人偶呼吸/眨眼/口型/表情）
- [ ] E12-12 [tide-p8v.13] `TideFX` 音频导演（SoundClass/SoundMix/MetaSounds 承载 1,892 音频）
- [ ] E12-13 [tide-p8v.14] `TideFX` Niagara UI / UMG 材质粒子与物品反馈路由 + 属性外观联动
- [ ] E12-14 [tide-p8v.15] Android ASTC 打包、Mobile Forward/Vulkan 配置与真机门禁
- [ ] E12-15 [tide-p8v.16] UE Automation `Tide` 全量测试、黄金轨迹对照与像素初筛+视觉复核认证
