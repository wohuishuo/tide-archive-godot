# Tasks: v5-excellence

> 说明：每个任务与仓库内 Beads（`.beads/`，prefix `tide`）的 issue 一一对应；Beads ID 在第 4 步建库后回填至 `[tide-xxxx]` 位置。

## E1 叙事与案件（`case-catalog`）
- [ ] E1-00 [tide-qjo.1] 最初 idea：用户 2026-12-30 试玩反馈“只看到 4 个超短剧情，长剧情和 Boss 没进游戏”
- [ ] E1-01 [tide-qjo.2] 需求/Spec：`openspec/specs/case-catalog/spec.md` 与 `ADR-001`
- [ ] E1-02 [tide-qjo.3] [M0 试点] 前置 5 大神话旗舰长篇（重排 `scripts/case_desk.gd` `CASES` 顺序）
- [ ] E1-03 [tide-qjo.4] 选案台新增 `全部/神话旗舰长篇/经典悬疑中篇` 筛选页签与元数据徽章
- [ ] E1-04 [tide-qjo.5] 简报卡（`briefing_card.gd`）展示年代规则、补给区与可招伙伴
- [ ] E1-05 [tide-qjo.6] 旗舰组 1（`reef_oath`/`black_goat_sanatorium`/`bulltown_revolver`）补齐年代/补给区/伙伴流与邪典技法
- [ ] E1-06 [tide-qjo.7] 旗舰组 2（`beneath_ground`/`thirteenth_bell`）补齐年代/补给区/伙伴流
- [ ] E1-07 [tide-qjo.8] 经典 5 中篇（`night_ferry`/`glass_negative`/`quiet_ward`/`zero_echo`/`last_signal`）补齐年代与高潮 Boss 对决

## E2 核心循环与系统（`companions` / `regional-shops` / `era-gear`）
- [ ] E2-00 [tide-2ca.1] 最初 idea：用户 2026-12-30 要求伙伴招募协力、补给仅特定区域购买、按案件年代限制携带
- [ ] E2-01 [tide-2ca.2] 需求/Spec：`openspec/specs/companions/spec.md`、`regional-shops/spec.md`、`era-gear/spec.md`
- [ ] E2-02 [tide-2ca.3] 新增 `scripts/era_rules.gd` 与 `item_catalog.gd` 全量年代/负重元数据
- [ ] E2-03 [tide-2ca.4] `investigator_workshop.gd` 与 `loadout_panel.gd` 实现档案馆年代封存箱（零删件）
- [ ] E2-04 [tide-2ca.5] 封堵商店后门（`pause_menu`/`loadout_panel`/`main`/`objective_drawer`），实现非补给区锁定页与地图 `商` 徽章
- [ ] E2-05 [tide-2ca.6] 新增 `scripts/companion_catalog.gd`（13 名伙伴）并接入 `story_session.gd`（存档/专长奖励骰/_shop_stock/_vaulted_items）
- [ ] E2-06 [tide-2ca.7] `combat_engine.gd` 新增 `COMPANION_SKILL_BASE=40` 与三原型被动/重伤撤离

## E3 骰子与战斗演出（`dice-theatre`）
- [ ] E3-00 [tide-6sw.1] 最初 idea：用户 2026-12-30 反馈“投骰子很多地方卡了没有动画直接显示最终结果”
- [ ] E3-01 [tide-6sw.2] 需求/Spec：`openspec/specs/dice-theatre/spec.md` 与 `ADR-002`
- [ ] E3-02 [tide-6sw.3] [M0 试点] `scene_view.gd`/`dice_panel.gd`/`poly_dice_widget.gd` 解耦顶层 `DiceTheatreOverlay`（z=16），修复 reparent/隐藏/low_processor_mode/首帧 delta 尖峰
- [ ] E3-03 [tide-6sw.4] 覆盖全 7 类检定路径（探索/战斗/燃运/孤注一掷/心理/SAN/成长）+ `roll_seq` 去重 + 轻触跳过 + 0.55s 定格
- [ ] E3-04 [tide-6sw.5] 战斗视图（`combat_view.gd`）接入伙伴条、技能按钮与 Boss 三段演出 cut-in

## E4 移动端 UI/UX（`mobile-ui-system`）
- [ ] E4-00 [tide-30h.1] 最初 idea：用户要求竖屏手机单手舒服、触控够大、拒绝 AI-PPT 味与叠字闪烁
- [ ] E4-01 [tide-30h.2] 需求/Spec：`openspec/specs/mobile-ui-system/spec.md` 与 `ADR-005`
- [ ] E4-02 [tide-30h.3] 新增 `scripts/ui/companion_panel.gd`、`choice_list.gd` 协力角标与 `hud.gd` 队友数角标
- [ ] E4-03 [tide-30h.4] 审计全部主要页面触控尺寸达到 ≥144px（1080w）/ ≥96px（720w）
- [ ] E4-04 [tide-30h.5] 全站统一字号阶梯与雕花板材检查，消除散装 StyleBoxFlat 风格割裂

## E5 美术与 Live2D（`live2d-cast`）
- [ ] E5-00 [tide-66t.1] 最初 idea：用户要求对标 4 张暗黑哥特二次元参考图画风与高质量多部件 Live2D
- [ ] E5-01 [tide-66t.2] 需求/Spec：`openspec/specs/live2d-cast/spec.md`
- [ ] E5-02 [tide-66t.3] 全量 69 套 Live2D 人偶环境色温与羽化着色器一致性校准（`v_tint` 安全）
- [ ] E5-03 [tide-66t.4] 补给区商人 Live2D 挂接与 5 旧中篇高潮 Boss 人偶/阶段姿态适配
- [ ] E5-04 [tide-66t.5] 核心角色/队友立绘与场景光影融合终审

## E6 音频与配音（`audio-vo`）
- [ ] E6-00 [tide-2f5.1] 最初 idea：用户要求高品质音乐配音融合、不使用付费 API
- [ ] E6-01 [tide-2f5.2] 需求/Spec：`openspec/specs/audio-vo/spec.md`
- [ ] E6-02 [tide-2f5.3] 伙伴招募、探索协力与重伤撤离 SFX/VO 接入 `audio_director.gd`
- [ ] E6-03 [tide-2f5.4] 10 案年代母题 BGM 与 Boss 三段战音乐切换精编
- [ ] E6-04 [tide-2f5.5] 运行 `tools/audio/verify_audio.py` 全量校验与爆音/断音抽检

## E7 VFX 与物品反馈（`item-fx`）
- [ ] E7-00 [tide-8g4.1] 最初 idea：用户要求每个物品有独立动画/特效/音效，属性变化影响角色外观与 UI
- [ ] E7-01 [tide-8g4.2] 需求/Spec：`openspec/specs/item-fx/spec.md`
- [ ] E7-02 [tide-8g4.3] 扩展 `fx_layer.gd` 串行横幅队列（伙伴招募/推理突破/封存提示防叠字）
- [ ] E7-03 [tide-8g4.4] 扩展 `item_fx_router.gd` 为武器/工具/医疗/神秘物配置独立 VFX+SFX
- [ ] E7-04 [tide-8g4.5] 实现 HP/SAN/MP/幸运对暗角、对话框、立绘表情与按钮质感的动态映射

## E8 性能与稳定性（`performance`）
- [ ] E8-00 [tide-6bv.1] 最初 idea：用户反馈切换卡顿、滚动闪烁，要求手机端极度顺滑
- [ ] E8-01 [tide-6bv.2] 需求/Spec：`openspec/specs/performance/spec.md`
- [ ] E8-02 [tide-6bv.3] 1080×1920 真 GPU `perf_ui.gd` 基准压测（`p95 < 20ms`）
- [ ] E8-03 [tide-6bv.4] 双伙伴 + Boss 同屏内存与粒子上限（≤60）审计
- [ ] E8-04 [tide-6bv.5] `Dice3DViewport` 隐藏态 GPU 零空转与图集 `UPDATE_ONCE` 回归

## E9 QA 与认证（`qa-certification`）
- [ ] E9-00 [tide-1xp.1] 最初 idea：用户要求真实像素级截帧检查、防崩溃与自动化测试闭环
- [ ] E9-01 [tide-1xp.2] 需求/Spec：`openspec/specs/qa-certification/spec.md`
- [ ] E9-02 [tide-1xp.3] 新增 `tests/v42_systems.gd` 覆盖伙伴/商店/年代封存箱/老存档迁移
- [ ] E9-03 [tide-1xp.4] 新增真 GPU 骰子多时刻采帧脚本并执行像素差异校验 + 视觉读取
- [ ] E9-04 [tide-1xp.5] 黑盒崩溃超时封装脚本：自动存日志/截图并 `bd create --type bug`
- [ ] E9-05 [tide-1xp.6] 全量回归（`validate_cases`/`verify_audio`/`rules_v5`/`rules_v3`/`field_inventory`/`expedition_soak`/`release_ui`/`chaos_transition_audit`/`perf_ui`）

## E10 发布（`qa-certification` / Release）
- [ ] E10-00 [tide-p2c.1] 最初 idea：后续经用户确认后交付商业级 APK/EXE 新版本
- [ ] E10-01 [tide-p2c.2] 需求/Spec：发布门禁与校验规范（本轮 M0 不执行）
- [ ] E10-02 [tide-p2c.3] 升 `config/version`、`version/name` 与 `version/code`（≥12），更新 `README.md`
- [ ] E10-03 [tide-p2c.4] 构建 Android APK / Windows EXE 并做 SHA-256 与资源完整性校验
- [ ] E10-04 [tide-p2c.5] 合并 `main`、打 tag、推送并发布 GitHub Release

## E11 开发编排基建（`dev-orchestration`）
- [ ] E11-00 [tide-e90.1] 最初 idea：用户 2026-12-30 要求多集群并行防冲突、防空转、崩溃抢回、省 token 且改用新 Beads
- [ ] E11-01 [tide-e90.2] 需求/Spec：`openspec/specs/dev-orchestration/spec.md` 与 `ADR-004`
- [ ] E11-02 [tide-e90.3] 初始化仓库独立 `.beads/`（prefix `tide`）与 `tools/beads_tide.py` 幂等同步/历史/校验脚本
- [ ] E11-03 [tide-e90.4] 回填全部 19 条历史提交与 `.local/v4-handoff.md` 要点到对应 Beads issue 评论
- [ ] E11-04 [tide-e90.5] 编写 `docs/orchestration/protocol.md`、`tools/lease.py` + pre-commit 钩子、`tools/gate.ps1`、`tools/merge_queue.ps1`
- [ ] E11-05 [tide-e90.6] 扩展 `.local/tide-watchdog.mjs` 新增 `cluster-check` 并完成两集群租约/gate 模拟测试
