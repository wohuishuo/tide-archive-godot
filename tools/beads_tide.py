#!/usr/bin/env python3
"""Idempotent Beads (bd 1.4.0) governance tool for Tide Archive.

Manages the 11-epic task tree, mandatory [Ex-00]/[Ex-01] lineage issues,
comment + provenance history backfills, OpenSpec tasks.md ID sync, and
tree integrity verification. Never touches BookRealm or Plane.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TASKS_MD = ROOT / "openspec" / "changes" / "v5-excellence" / "tasks.md"
CARDS_JSON = ROOT / ".local" / "history_cards" / "cards.json"
HANDOFF_MD = ROOT / ".local" / "v4-handoff.md"

KEY_RE = re.compile(r"^\[(E\d+(?:-\d+)?)\]")

EPICS = [
    {
        "key": "E1",
        "title": "[E1] 叙事与案件",
        "spec": "openspec/specs/case-catalog/spec.md",
        "adr": "docs/architecture/decisions/ADR-001-case-data-driven.md",
        "idea": "用户 2026-12-30 试玩反馈：“感觉你没有把你做的剧情，boss等添加到游戏，我只看到了四个超级短剧情”；并要求“从各种艺术cult电影学习剧情技巧”。",
        "accept": "10 个主案通过 validate_cases.py 0 ERROR；旗舰 5 案排在 CASES 前 5；每案含年代规则、补给区、高潮 Boss 演出与 ≥3 项邪典叙事技法。",
        "tasks": [
            ("E1-02", "[M0 试点] 前置 5 大神话旗舰长篇（重排 scripts/case_desk.gd CASES）", "P0", ["E1-01"],
             "CASES 前 5 项依次为 reef_oath、black_goat_sanatorium、thirteenth_bell、beneath_ground、bulltown_revolver（均 scenes>=90, combats>=3）。"),
            ("E1-03", "选案台新增 全部/神话旗舰长篇/经典悬疑中篇 筛选页签与元数据徽章", "P1", ["E1-02"],
             "三页签准确过滤 10/5/5 案；卡片显示年代、幕数、Boss 数、伙伴数。"),
            ("E1-04", "简报卡 briefing_card.gd 展示年代规则、补给区与可招伙伴预览", "P1", ["E1-03"],
             "进入案件前玩家能直观了解禁带范围、可补给地点与可招队友。"),
            ("E1-05", "旗舰组 1（reef_oath/black_goat_sanatorium/bulltown_revolver）补齐年代/补给区/伙伴流", "P1", ["E1-01"],
             "三案均配置 era_profile、carry_rules、supply_zones、9 名伙伴招募流与 Boss 节奏，validate_cases.py 0 ERROR。"),
            ("E1-06", "旗舰组 2（beneath_ground/thirteenth_bell）补齐年代/补给区/伙伴流", "P1", ["E1-01"],
             "两案均配置 era_profile、carry_rules、supply_zones 与伙伴招募流，validate_cases.py 0 ERROR。"),
            ("E1-07", "经典 5 中篇（night_ferry/glass_negative/quiet_ward/zero_echo/last_signal）补齐年代与高潮 Boss", "P1", ["E1-01"],
             "5 个旧中篇补齐 era_profile（1932/1990s 等）、supply_zones 并各新增 1 场高潮 Boss 对决。"),
        ],
    },
    {
        "key": "E2",
        "title": "[E2] 核心循环与系统（伙伴/商店/年代）",
        "spec": "openspec/specs/companions/spec.md; openspec/specs/regional-shops/spec.md; openspec/specs/era-gear/spec.md",
        "adr": "docs/architecture/decisions/ADR-001-case-data-driven.md; docs/architecture/decisions/ADR-003-companion-engine-plugin.md",
        "idea": "用户 2026-12-30 原话：“可以加入队友招募这个玩法（在特定的案件中）然后队友可以帮忙打怪和协助探索，以及补给的话要在特定区域购买，还有每个案件所能携带的东西是不一样的（就像不能古代拿现代的东西一样）”。",
        "accept": "13 名伙伴可招可用（上限 2，重伤撤离零软锁）；无随身商店后门；全物品含 era_min/era_max，禁带品移入封存箱零删件。",
        "tasks": [
            ("E2-02", "新增 scripts/era_rules.gd 与 item_catalog.gd 全量年代/负重元数据", "P1", ["E2-01"],
             "item_catalog.gd 全部物品补齐 era_min/era_max/weight_class；era_rules.gd 通过现代/民国/西部筛选测试。"),
            ("E2-03", "investigator_workshop.gd 与 loadout_panel.gd 实现档案馆年代封存箱（零删件）", "P1", ["E2-02"],
             "跨年代禁带装备自动存入 _vaulted_items 并说明原因，切换回现代案件完整还原。"),
            ("E2-04", "封堵商店后门，实现非补给区锁定页与地图 商 徽章定位", "P1", ["E2-02"],
             "pause_menu/loadout_panel/main/objective_drawer 无非补给区购买入口；补给区支持限购库存持久化与年代过滤。"),
            ("E2-05", "新增 scripts/companion_catalog.gd（13 名伙伴）并接入 story_session.gd", "P1", ["E2-01"],
             "存档支持 companions/_shop_stock/_vaulted_items/roll_seq；老存档缺字段平滑兼容；专长奖励骰生效。"),
            ("E2-06", "combat_engine.gd 新增 COMPANION_SKILL_BASE=40 与三原型被动/重伤撤离", "P1", ["E2-05"],
             "先锋分摊 35% 伤害、射手对暴露/眩晕目标补射 1d6、医者低血线自动急救；倒地触发重伤撤离零软锁。"),
        ],
    },
    {
        "key": "E3",
        "title": "[E3] 骰子与战斗演出",
        "spec": "openspec/specs/dice-theatre/spec.md",
        "adr": "docs/architecture/decisions/ADR-002-dice-theatre-overlay.md",
        "idea": "用户 2026-12-30 试玩反馈：“还有投骨子很多地方卡了没有动画直接显示了最终”；此前要求“能不能做正经动画，现在就是狗屎”。",
        "accept": "7 类检定全走独立顶层 DiceTheatreOverlay（z=16），绝不 reparent；真 GPU 截帧 t=0.05/0.25/0.55/0.90 像素差显著；图集 SubViewport 保持 UPDATE_ONCE。",
        "tasks": [
            ("E3-02", "[M0 试点] 解耦顶层 DiceTheatreOverlay（z=16），修复 reparent/隐藏/low_processor_mode/首帧尖峰", "P0", ["E3-01"],
             "scene_view.gd/dice_panel.gd/poly_dice_widget.gd 不再 reparent 骰盘，滚动期临时关闭 low_processor_usage_mode，防首帧 delta 尖峰，真 GPU 截帧证明动画在播。"),
            ("E3-03", "覆盖全 7 类检定路径 + roll_seq 去重 + 轻触跳过 + 0.55s 定格", "P1", ["E3-02"],
             "探索/战斗/燃运/孤注一掷/心理/SAN/成长均稳定播完动画或轻触即定格，结果与待决按钮准确显示。"),
            ("E3-04", "combat_view.gd 接入伙伴条、技能按钮与 Boss 三段演出 cut-in", "P1", ["E3-01"],
             "战斗界面显示在场伙伴状态/技能入口与 Boss 登场、半血转折、终局定格演出。"),
        ],
    },
    {
        "key": "E4",
        "title": "[E4] 移动端 UI/UX",
        "spec": "openspec/specs/mobile-ui-system/spec.md",
        "adr": "docs/architecture/decisions/ADR-005-unified-mobile-ui-system.md",
        "idea": "用户原话：“竖着游戏，它却开发横着”、“尤其是ui，动画需要保证在手机上使用起来非常非常舒服，不大不小不重叠”、“开启33个并行agent来做ui…可以去android官网学习怎么做ui”。",
        "accept": "全站统一 UiThemeBuilder/UiAaaAssets 雕花组件库，触控目标 >=144px（1080w）/>=96px（720w），无 AI-PPT 风格，chaos HARD=0。",
        "tasks": [
            ("E4-02", "新增 companion_panel.gd、choice_list.gd 协力角标与 hud.gd 队友数角标", "P1", ["E4-01"],
             "720w 与 540w 宽度下均无溢出重叠，选项显示 [队友名] 协力 · 奖励骰 徽章。"),
            ("E4-03", "审计全部主要页面触控尺寸达到 >=144px（1080w）/>=96px（720w）", "P1", ["E4-01"],
             "标题/选案/菜单/对话框/选项/商店/战斗可点控件通过最小尺寸审计。"),
            ("E4-04", "全站统一字号阶梯与雕花板材检查，消除散装 StyleBoxFlat", "P2", ["E4-01"],
             "零新增圆角彩边或发光线框卡片，全部滚动列表使用 SmoothScroll。"),
        ],
    },
    {
        "key": "E5",
        "title": "[E5] 美术与 Live2D",
        "spec": "openspec/specs/live2d-cast/spec.md",
        "adr": "docs/architecture/decisions/ADR-005-unified-mobile-ui-system.md",
        "idea": "用户原话：“尤其是美术，可以使用高质量live2d等等…甚至可以6成预算花费在这方面”、“life2d 是二次元vtuber的质量的”、“需要切上百个块”、“游戏图片等等至少1080p吧，或者2k”。",
        "accept": "69 套 Live2D 人偶符合 4 张暗黑哥特二次元参考图画风与统一色温，GL Compatibility 下 v_tint 着色器安全，商人/Boss 挂载完整。",
        "tasks": [
            ("E5-02", "全量 69 套 Live2D 人偶环境色温与羽化着色器一致性校准（v_tint 安全）", "P1", ["E5-01"],
             "无白边、鬼影、贴纸割裂与 GL Compatibility 变色 bug。"),
            ("E5-03", "补给区商人 Live2D 挂接与 5 旧中篇高潮 Boss 人偶/阶段姿态适配", "P1", ["E5-01"],
             "商店商人显示对应人偶与台词，5 旧中篇 Boss 战具备完整立绘/人偶演出。"),
            ("E5-04", "核心角色/队友立绘与场景光影融合终审", "P2", ["E5-02"],
             "关键角色与背景色温一致，经像素初筛与视觉复核无异常。"),
        ],
    },
    {
        "key": "E6",
        "title": "[E6] 音频与配音",
        "spec": "openspec/specs/audio-vo/spec.md",
        "adr": "docs/architecture/decisions/ADR-001-case-data-driven.md",
        "idea": "用户原话：“音乐，音效等等，特效感觉你做的太少吧？”、“配音免费吗？…对，不用使用付费的api”。",
        "accept": "verify_audio.py 0 错误，离线音频资产 100% 完整，关键事件与 Boss 战音画同步，零付费 API。",
        "tasks": [
            ("E6-02", "伙伴招募、探索协力与重伤撤离 SFX/VO 接入 audio_director.gd", "P1", ["E6-01"],
             "招募/协力/撤离/封存均有清晰音效或语音反馈，不爆音不断音。"),
            ("E6-03", "10 案年代母题 BGM 与 Boss 三段战音乐切换精编", "P2", ["E6-01"],
             "各案件拥有时代氛围匹配的 BGM 淡入淡出与 Boss 阶段曲目切换。"),
            ("E6-04", "运行 tools/audio/verify_audio.py 全量校验与爆音/断音抽检", "P2", ["E6-02"],
             "verify_audio.py 退出码 0，无坏文件或缺失引用。"),
        ],
    },
    {
        "key": "E7",
        "title": "[E7] VFX 与物品反馈",
        "spec": "openspec/specs/item-fx/spec.md",
        "adr": "docs/architecture/decisions/ADR-005-unified-mobile-ui-system.md",
        "idea": "用户原话：“每一个物品也需要有自己的一些动画，特效等等呀，可能有的有自己的音效等等吧。属性不也需要能影响角色外观，ui？”。",
        "accept": "武器/工具/医疗/神秘物具备独立 VFX+SFX 路由；HP/SAN/MP/幸运动态映射至外观/UI；通知严格串行防叠字。",
        "tasks": [
            ("E7-02", "扩展 fx_layer.gd 串行横幅队列（伙伴招募/推理突破/封存提示防叠字）", "P1", ["E7-01"],
             "连续触发多个事件横幅时按序排队播放，chaos HARD=0。"),
            ("E7-03", "扩展 item_fx_router.gd 为武器/工具/医疗/神秘物配置独立 VFX+SFX", "P1", ["E7-01"],
             "四大类物品分别拥有差异化光效/微震/扫光/音效反馈。"),
            ("E7-04", "实现 HP/SAN/MP/幸运对暗角、对话框、立绘表情与按钮质感的动态映射", "P2", ["E7-01"],
             "低 SAN 切换暗角与 mad/tense 表情，重伤叠加暗红脉搏边缘与心跳声。"),
        ],
    },
    {
        "key": "E8",
        "title": "[E8] 性能与稳定性",
        "spec": "openspec/specs/performance/spec.md",
        "adr": "docs/architecture/decisions/ADR-002-dice-theatre-overlay.md",
        "idea": "用户原话：“ui 不同页面切换，动画卡顿，有些滚动动画闪闪的bug等等。有的场景切换时文字提示会互相盖住等等”。",
        "accept": "1080×1920 真 GPU perf_ui.gd p95 < 20ms，粒子 ≤60，骰盘隐藏态停止 GPU 重绘，内存长测无泄漏。",
        "tasks": [
            ("E8-02", "1080×1920 真 GPU perf_ui.gd 基准压测（p95 < 20ms）", "P1", ["E8-01"],
             "输出 p50/p95/p99 实测日志，p95 低于 20ms。"),
            ("E8-03", "双伙伴 + Boss 同屏内存与粒子上限（<=60）审计", "P2", ["E8-01"],
             "确认粒子总数 <= 60 且扭曲着色器仅在强度 > 0 时激活。"),
            ("E8-04", "Dice3DViewport 隐藏态 GPU 零空转与图集 UPDATE_ONCE 回归", "P1", ["E8-01"],
             "关闭骰盘后视口为 UPDATE_DISABLED 且再次打开骰面数字完整。"),
        ],
    },
    {
        "key": "E9",
        "title": "[E9] QA 与认证",
        "spec": "openspec/specs/qa-certification/spec.md",
        "adr": "docs/architecture/decisions/ADR-004-multi-cluster-beads-orchestration.md",
        "idea": "用户原话：“而且需要使用视觉观察，写代码真实像素级分析每一个图，像素级分析每一个动画使用图片识别”、“怎么保证黑盒测试崩溃了能被抢球回来”。",
        "accept": "fast/full 门禁全绿，真 GPU 骰子多帧像素差异 + 视觉复核通过，黑盒崩溃自动留证并创建 Beads bug。",
        "tasks": [
            ("E9-02", "新增 tests/v42_systems.gd 覆盖伙伴/商店/年代封存箱/老存档迁移", "P1", ["E9-01"],
             "覆盖招募上限、协力奖励骰、三原型被动、非补给区拦截、封存还原与老存档兼容。"),
            ("E9-03", "新增真 GPU 骰子多时刻采帧脚本并执行像素差异校验 + 视觉读取", "P0", ["E9-01"],
             "t=0.05/0.25/0.55/0.90 采样帧存在显著像素差异且截图经视觉核验清晰。"),
            ("E9-04", "黑盒崩溃超时封装脚本：自动存日志/截图并 bd create --type bug", "P1", ["E9-01"],
             "超时或非零退出时自动留证并挂接到对应父 issue。"),
            ("E9-05", "全量回归（validate_cases/verify_audio/rules/inventory/soak/release_ui/chaos/perf）", "P1", ["E9-01"],
             "full gate 全部套件退出码 0，使用独立 profile 目录不互相污染。"),
        ],
    },
    {
        "key": "E10",
        "title": "[E10] 发布",
        "spec": "openspec/specs/qa-certification/spec.md",
        "adr": "docs/architecture/decisions/ADR-004-multi-cluster-beads-orchestration.md",
        "idea": "用户原话：“继续开发，到发布新的release为止吧”、“你先把这个4.1版本提交到github吧…给我apk”。（注：本轮 M0 不发布、不改版本号。）",
        "accept": "仅在用户明确批准后升版本号与 version/code>=12，产出签包 APK/EXE 并校验 SHA-256、发布 GitHub Release。",
        "tasks": [
            ("E10-02", "升 config/version、version/name 与 version/code（>=12），更新 README.md", "P3", ["E10-01"],
             "版本号与 Release 说明准确对应实际验证范围。"),
            ("E10-03", "构建 Android APK / Windows EXE 并做 SHA-256 与资源完整性校验", "P3", ["E10-02"],
             "通过 tools/build-android.ps1 与 build-release.ps1 产出并核对 SHA-256。"),
            ("E10-04", "合并 main、打 tag、推送并发布 GitHub Release", "P3", ["E10-03"],
             "远端 tag 与 Release 附件校验一致。"),
        ],
    },
    {
        "key": "E11",
        "title": "[E11] 开发编排基建",
        "spec": "openspec/specs/dev-orchestration/spec.md",
        "adr": "docs/architecture/decisions/ADR-004-multi-cluster-beads-orchestration.md",
        "idea": "用户 2026-12-30 原话：“使用 architecture-workbench 做软件架构，然后使用 openspec 做 spec…不要 plane，使用 bread 新的…如果有两个集群做两个任务但是最终是一个任务的两个部分怎么避免冲突，编译，测试怎么避免冲突…怎么省略token，怎么保证黑盒测试崩溃了能被抢球回来；怎么保证空转浪费token等”。",
        "accept": "11 个 epic 全含 00/01 与 ≥1 条 history；文件租约拒绝双写；gate.ps1 并发 <= 2；watchdog cluster-check 检测 stale 并配合 bd reclaim 回收。",
        "tasks": [
            ("E11-02", "[M0] 初始化仓库独立 .beads/（prefix tide）与 tools/beads_tide.py 幂等工具", "P0", ["E11-01"],
             "bd init 成功，export.auto=true，beads_tide.py verify 输出 11 个 epic 全通过。"),
            ("E11-03", "[M0] 回填全部 19 条历史提交与 v4-handoff 要点到 Beads issue 评论", "P0", ["E11-02"],
             ".local/history_cards/cards.json 覆盖全部提交并幂等写入对应 issue comments/provenance。"),
            ("E11-04", "[M0] 编写 protocol.md、tools/lease.py + pre-commit、tools/gate.ps1、tools/merge_queue.ps1", "P0", ["E11-02"],
             "契约先行/热点单负责人/文件租约/merge-slot 队列/并发<=2 gate 均就绪可用。"),
            ("E11-05", "[M0] 扩展 .local/tide-watchdog.mjs cluster-check 并完成两集群模拟测试", "P0", ["E11-04"],
             "两 worktree 争抢同一文件租约第二个被拒；3 个并发 gate 第 3 个排队；测试后清理 worktree。"),
        ],
    },
    {
        "key": "E12",
        "title": "[E12] UE 5.9 全量移植（Android 竖屏为主）",
        "spec": "openspec/specs/engine-port-parity/spec.md; openspec/changes/ue59-port/proposal.md",
        "adr": "docs/architecture/decisions/ADR-006-migrate-to-ue59.md",
        "idea": "用户 2026-12-30 原话：“你可以开始准备移植到 unreal engine 5.9 我真正在线，godot 还是有点差劲儿”；并确认“android 为主”、“直接一次性把 10 个案件和所有系统全部迁过去”。",
        "accept": "E:/TideArchiveUE 工程 Win64 Editor 与 Android ASTC 打包通过；10 案 × 8 路线黄金轨迹 100% 一致；25 UI 面板/骰子剧场/69 套 Live2D/1,892 音频/特效全部迁移通过。",
        "tasks": [
            ("E12-02", "工具链检查（docs/ue-port/toolchain.md）与 E:\\TideArchiveUE 工程脚手架", "P0", ["E12-01"],
             "确认 UE 5.9/VS/NDK/JDK 版本与 C 盘空间方案；工程 DDC/Intermediate/输出全放 E 盘 + Git LFS。"),
            ("E12-03", "Godot 导出 10 案 × 8 路线黄金轨迹 port/golden/*.jsonl", "P0", ["E12-01"],
             "10 份 JSONL 每份含 8 条确定性路线（scene_id/roll/level/hp/san/mp/luck/clues/inventory/clock/ending）。"),
            ("E12-04", "TideRules 纯 C++17 核心（StorySession + CoC 检定 + RNG）", "P0", ["E12-03"],
             "零 UObject 依赖，CMake 可独立构建并回放黄金轨迹核心流程。"),
            ("E12-05", "TideRules CombatEngine（含 COMPANION_SKILL_BASE=40）+ 物品/年代/伙伴/职业/法术", "P1", ["E12-04"],
             "完整涵盖战斗/伙伴三原型/年代封存规则与 188 级物品表。"),
            ("E12-06", "TideRules 存档序列化、封存箱、限购库存与设置", "P1", ["E12-04"],
             "存档往返零丢件且兼容缺省字段。"),
            ("E12-07", "数据与资产导入管线（UE Python 导入 1,045 美术 + 1,892 音频 + NonUFS JSON）", "P1", ["E12-02"],
             "资产全量导入并生成清单校验报告，JSON 原样打包为 NonUFS。"),
            ("E12-08", "TideUI UMG + CommonUI 统一主题与雕花组件库（1080×1920 触控 ≥144px）", "P1", ["E12-02"],
             "复用 78 张 ui_aaa 板材与 64 枚图标，统一字号阶梯与触控标准。"),
            ("E12-09", "TideUI 25 个移动端 UI 面板（修复结局首帧重叠与第 4 行裁剪）", "P1", ["E12-08", "E12-04"],
             "全流程面板可交互无重叠、无裁剪、无 AI-PPT 样式。"),
            ("E12-10", "TideFX SceneCapture2D + RenderTarget 顶层骰子剧场（延迟标题卡防遮挡）", "P1", ["E12-08"],
             "真 3D 滚动 RenderTarget 合成到最高 ZOrder UMG，动画期推迟章节标题卡。"),
            ("E12-11", "TideUI UMG/Slate 自定义 Live2D Widget（69 套自研人偶）", "P1", ["E12-07", "E12-08"],
             "FSlateDrawElement::MakeCustomVerts 渲染 69 套人偶的呼吸/眨眼/口型/表情。"),
            ("E12-12", "TideFX 音频导演（SoundClass/SoundMix/MetaSounds 承载 1,892 音频）", "P1", ["E12-07"],
             "BGM/AMB/SFX/VO 完整播放切换，零付费 API。"),
            ("E12-13", "TideFX Niagara UI / UMG 材质粒子与物品反馈 + 属性外观联动", "P2", ["E12-08"],
             "四大类物品独立反馈，HP/SAN/MP/幸运联动暗角与表情。"),
            ("E12-14", "Android ASTC 打包、Mobile Forward/Vulkan 配置与真机门禁", "P1", ["E12-09", "E12-10", "E12-11", "E12-12"],
             "禁用 Lumen/Nanite，ASTC APK 构建成功并输出体积与 SHA-256。"),
            ("E12-15", "UE Automation Tide 全量测试、黄金轨迹对照与像素初筛+视觉复核认证", "P0", ["E12-05", "E12-06", "E12-14"],
             "10 案 × 8 路线黄金轨迹 100% 一致，自动化与截图审核全绿。"),
        ],
    },
    {
        "key": "E13",
        "priority": "P0",
        "title": "[E13] 作弊调试台与一键 JSON 导出",
        "spec": "openspec/changes/v6-living-world/specs/cheat-console/spec.md",
        "adr": "openspec/changes/v6-living-world/design.md",
        "idea": "用户 2026-12-30 原话：“添加一个 cheatconsole 用来调试游戏里各种东西，越详细越好，同时能从这个一键导出来设置 json 啥的，为了方便给你看我调的各种设置等”。",
        "accept": "TideDebug 非 Shipping 默认启用（-TideCheats 开关支持 RC 包）；8 大分页命令齐全且经 UTideCheatRegistry 统一注册；tide.export/tide.import tide-debug/1 JSON 往返测试通过；使用作弊的存档标记 cheated=true。",
        "tasks": [
            ("E13-02", "新增 TideDebug 模块、UTideCheatRegistry 与 UE 控制台 tide.* 命令（含 tide.help）", "P0", ["E13-01"],
             "tide.help 枚举全部命令、分页、参数与说明；#if !UE_BUILD_SHIPPING 裁剪，支持 -TideCheats。"),
            ("E13-03", "手机端 UTideDebugConsoleWidget 覆盖层（4 指轻触/左上角长按 2s、搜索/历史/自动补全、≥144px）", "P0", ["E13-02"],
             "触控目标 >=144px（1080×1920），具备搜索框、滑块/开关、命令历史与自动补全。"),
            ("E13-04", "实现 Session、Stats、Dice 三大调试分页与对应 tide.* 命令", "P0", ["E13-02"],
             "覆盖跳场景/选案/撤销/种子/预览后 10 骰/时钟冻结、全属性/无敌/禁掉 SAN/疯狂、指定骰值/必大成功/重播/0.1-2x 慢动作。"),
            ("E13-05", "实现 Items、Clues/Deductions/Trust、Companions/Shops/Combat 分页与命令", "P0", ["E13-02"],
             "覆盖按名/标签刷物/年代过滤开关/FX 预览、线索/推论/信任/旗标图、伙伴/商店/补货/遇怪/一击必杀/详细日志。"),
            ("E13-06", "实现 Visual/Audio、Content QA 分页与命令", "P0", ["E13-02"],
             "覆盖 UI 图层开关、69 人偶检视器、FX/音频/闪避表、低 SAN 强度、安全区/包围盒叠加、性能 HUD、连拍、不可达/跑线/黄金对照。"),
            ("E13-07", "实现 tide.export/tide.import（tide-debug/1 JSON、剪贴板、Saved/TideDebug/、Android Download）", "P0", ["E13-02"],
             "导出含构建/设置/覆写/会话快照/场景/RNG/近 50 日志/UI 图层/近 20 骰/性能；支持文件或剪贴板导入。"),
            ("E13-08", "编写 Tide.Cheat.* 自动化测试（含 Tide.Cheat.ExportRoundTrip 往返校验）", "P0", ["E13-04", "E13-05", "E13-06", "E13-07"],
             "ExportRoundTrip 往返一致且全部注册命令可查可执行。"),
            ("E13-09", "实现存档 cheated=true 持久标记与 UI 小徽章展示", "P0", ["E13-07"],
             "调用任意作弊命令后保存，存档 JSON 含 cheated=true 并在读档列表与局内显示徽章。"),
        ],
    },
    {
        "key": "E14",
        "priority": "P1",
        "title": "[E14] 活态世界高自由度沙盒",
        "spec": "openspec/changes/v6-living-world/specs/living-world-freedom/spec.md",
        "adr": "openspec/changes/v6-living-world/design.md",
        "idea": "用户 2026-12-30 原话：“让游戏变得像小说里面游戏的模样超级牛自由度很高等”。",
        "accept": "每案自由漫游街区、≥3 接近动词、NPC 时钟日程/记忆/流言/谎言、热度警觉后果、世界旗标图、≥3 族多结局与向前失败、推理板、潮汐月相与档案官 NG+；自 reef_oath 试点并建立 v6 黄金轨迹。",
        "tasks": [
            ("E14-02", "每案自由漫游街区地图（按线索与时间解锁节点）", "P1", ["E14-01", "E12-09"],
             "地点按线索/时钟动态解锁，非单一线性跳转。"),
            ("E14-03", "每地点 ≥3 种接近动词（观察/交谈/潜行/强闯/贿赂/调查/道具/施法）", "P1", ["E14-02"],
             "主要地点均可选择至少 3 种动词并产生差异化消耗与结果。"),
            ("E14-04", "系统化 NPC（时钟日程、记忆、信任/恐惧/怀疑值、流言传播、说谎与心理学识破）", "P1", ["E14-01", "E14-11"],
             "NPC 随时间迁移并传播流言，心理学检定可识破谎言。"),
            ("E14-05", "声响热度、警觉与邪教警戒后果系统", "P1", ["E14-11"],
             "闹出动静会抬升热度/警戒并改变后续场景。"),
            ("E14-06", "世界状态旗标图与文本变体驱动", "P1", ["E14-11"],
             "关键事件写入 WorldState 旗标图并驱动后续对话/场景变体。"),
            ("E14-07", "多解法 ≥3 族结局与向前失败（重伤/疯狂替代立即死亡）", "P1", ["E14-06"],
             "含抽身离开/加入邪教/牺牲伙伴等方向，非致命失败优先向前推进。"),
            ("E14-08", "自由拖拽推理板与错误假说后果", "P1", ["E14-01", "E12-09"],
             "可拖拽线索组合假说，错误假说触发NPC质疑或时间/信任代价。"),
            ("E14-09", "时间成本、限时任务与潮汐月相怪物周期联动", "P1", ["E14-11"],
             "行动消耗分钟，潮汐/月相周期影响怪物强度与事件。"),
            ("E14-10", "NG+“档案官”跨周目记忆与 Meta 对话", "P2", ["E14-06"],
             "完成结局后跨周目解锁元知识与角色轮回记忆台词。"),
            ("E14-11", "纯 C++17 TideRules WorldState/NPC 日程扩展与 v6 黄金轨迹（从 reef_oath 试点）", "P1", ["E14-01", "E12-09"],
             "脱离编辑器可 CTest 回归，旧 80/80 基线保持不变且新增 v6 黄金轨迹。"),
        ],
    },
    {
        "key": "E15",
        "priority": "P1",
        "title": "[E15] 高级审美与视听圣美",
        "spec": "openspec/changes/v6-living-world/specs/art-direction-excellence/spec.md",
        "adr": "openspec/changes/v6-living-world/design.md",
        "idea": "用户 2026-12-30 原话：“你需要尽量提出各种要求，各种高级审美等”；结合此前暗黑哥特二次元 VTuber 画风、去 AI PPT、1080p+/2K 与视听融合要求。",
        "accept": "统一美术圣经、五类材质语言与 8pt/3 字阶、主角 100+ 分块物理人偶、深度视差电影层、全物品检视/独立音效、属性外观联动、4 分轨自适应音频与 1080p+ 资产清查。",
        "tasks": [
            ("E15-02", "撰写并固化统一美术圣经（色板/参考画风/禁用清单）", "P1", ["E15-01"],
             "明确暗黑哥特 × 二次元 VTuber 规范并禁用 AI-PPT 样式。"),
            ("E15-03", "统一 UI 材质语言（黄铜细框/黑曜石玻璃/羊皮纸/火漆/墨迹转场 + 8pt 网格/3 级字阶）", "P1", ["E15-02", "E12-08"],
             "全站核心面板统一间距、材质与字阶。"),
            ("E15-04", "主角 100+ 网格分块、发丝衣物物理、视线追踪与怪物专属待机/攻击动画", "P1", ["E15-02", "E12-11"],
             "主角分块 >=100 并具备物理摆动/视线追踪/口型同步，怪物独立动作。"),
            ("E15-05", "电影化演出层（Ken Burns、*_dn 深度视差、雨雾烛火、胶片颗粒、低 SAN 色差、墨迹转场）", "P1", ["E15-02", "E12-13"],
             "复用意导入 *_dn 深度法线图驱动视差并具备完整转场与颗粒氛围。"),
            ("E15-06", "全物品拾取动画、独立音效与旋转缩放检视视图", "P2", ["E15-02", "E12-13"],
             "重要道具均可旋转缩放检视并播报专属音效。"),
            ("E15-07", "属性→外观与 UI 动态联动（伤病绷带、低 SAN 畸变、财富服饰）", "P2", ["E15-03", "E15-04"],
             "HP/SAN/财富变化实时体现于人偶与界面质感。"),
            ("E15-08", "自适应音乐 4 分轨交叉淡入、双耳环境音与情感版全中文配音", "P2", ["E15-01", "E12-12"],
             "exploration/tension/combat/madness 分轨依状态平滑过渡。"),
            ("E15-09", "全量 1080p+/4K 源资产审计（清除模糊 720 资源）", "P1", ["E15-02"],
             "主背景与立绘无未处理 720p 模糊资源。"),
        ],
    },
    {
        "key": "E16",
        "priority": "P3",
        "title": "[E16] 离谱脑洞实验室（全独立特性开关）",
        "spec": "openspec/changes/v6-living-world/specs/wild-ideas/spec.md",
        "adr": "openspec/changes/v6-living-world/design.md",
        "idea": "用户 2026-12-30 原话：“一些很离谱的脑洞大开的想法，写进 spec，beads”。",
        "accept": "全部 9 项创意均以独立默认关闭的 Feature Flag 隔离，仅在开启时生效且不污染主线黄金轨迹。",
        "tasks": [
            ("E16-02", "[Flag: wild.phone_sensors] 手机硬件感知（低电量灯暗、夜晚 SAN 加压、摇晃驱散幻觉）", "P3", ["E16-01"],
             "默认关闭；开启时读取电量/时间/加速度计驱动氛围。"),
            ("E16-03", "[Flag: wild.san_haptics] 与 SAN 同步的心跳触觉震动", "P3", ["E16-01"],
             "默认关闭；低 SAN 时按心率节奏触发手机震动。"),
            ("E16-04", "[Flag: wild.fourth_wall_cult] 第四面墙邪教（VO 频谱隐藏密码解锁隐藏案）", "P3", ["E16-01"],
             "默认关闭；输入频谱密码解锁彩蛋案件。"),
            ("E16-05", "[Flag: wild.unreliable_ui] 低 SAN 不可靠 UI（按钮换字、伪选项、正文句中自改）", "P3", ["E16-01"],
             "默认关闭；低 SAN 触发错位演出但不破坏结算与存档。"),
            ("E16-06", "[Flag: wild.self_rewriting_archive] 自我改写的档案（特定结局后旧案卷文字微妙变化）", "P3", ["E16-01"],
             "默认关闭；特定结局旗标触发已读档案文本改写。"),
            ("E16-07", "[Flag: wild.reverse_dream] 倒叙梦境章节演出", "P3", ["E16-01"],
             "默认关闭；支持逆时序叙事章节流程。"),
            ("E16-08", "[Flag: wild.keeper_coop] 双机局域网守秘人（Keeper）协作模式（远期）", "P3", ["E16-01"],
             "默认关闭；第二台手机可推送实时事件。"),
            ("E16-09", "[Flag: wild.rumor_gen] 基于世界旗标图的无 AI 程序化流言生成器", "P3", ["E16-01"],
             "默认关闭；无外部 API，按世界状态组合流言台词。"),
            ("E16-10", "[Flag: wild.ouija_console] 通关后解锁的叙事内作弊神器（通灵板控制台）", "P3", ["E16-01"],
             "默认关闭；首通后解锁 lore-safe 趣味覆写界面。"),
        ],
    },
]


def run_bd(args: list[str], check: bool = True) -> subprocess.CompletedProcess:
    cmd = ["bd", *args]
    res = subprocess.run(cmd, cwd=str(ROOT), capture_output=True, text=True, encoding="utf-8", errors="replace")
    if check and res.returncode != 0:
        raise RuntimeError(f"bd {' '.join(args)} failed ({res.returncode}):\n{res.stdout}\n{res.stderr}")
    return res


def parse_json(text: str):
    text = text.strip()
    if not text:
        return None
    return json.loads(text)


def load_all_issues(include_comments: bool = True) -> list[dict]:
    args = ["list", "--all", "--limit", "0", "--json"]
    if include_comments:
        args.append("--include-comments")
    res = run_bd(args)
    data = parse_json(res.stdout)
    if isinstance(data, list):
        return data
    if isinstance(data, dict) and isinstance(data.get("issues"), list):
        return data["issues"]
    return []


def extract_key(title: str) -> str | None:
    m = KEY_RE.match((title or "").strip())
    return m.group(1) if m else None


def map_by_key(issues: list[dict]) -> dict[str, dict]:
    out = {}
    for iss in issues:
        k = extract_key(iss.get("title", ""))
        if k:
            out[k] = iss
    return out


def make_desc(idea: str, req: str, accept: str, links: str) -> str:
    return (
        f"## 最初想法\n{idea}\n\n"
        f"## 需求\n{req}\n\n"
        f"## 验收\n{accept}\n\n"
        f"## 链接\n{links}\n\n"
        f"## History\n所有认领、进度、提交、修订与缺陷均追加在本 issue 评论与 provenance 日志中。"
    )


def has_comment_marker(issue: dict, marker: str) -> bool:
    for c in issue.get("comments") or []:
        body = c.get("text") or c.get("body") or ""
        if marker in body:
            return True
    return False


def add_history(issue_id: str, event: str, agent: str, summary: str, commits: str = "", marker: str = "", at: str = "") -> bool:
    issues_res = run_bd(["comments", issue_id, "--json"], check=False)
    existing = []
    if issues_res.returncode == 0 and issues_res.stdout.strip():
        parsed = parse_json(issues_res.stdout)
        if isinstance(parsed, list):
            existing = parsed
        elif isinstance(parsed, dict) and isinstance(parsed.get("comments"), list):
            existing = parsed["comments"]
    dedup = marker or (f"[{event}] {commits}" if commits else "")
    if dedup:
        for c in existing:
            body = c.get("text") or c.get("body") or ""
            if dedup in body and summary[:20] in body:
                return False
    ts = at or dt.datetime.now(dt.timezone.utc).isoformat()
    parts = [f"[{event}] {ts} | agent={agent}"]
    if commits:
        parts.append(f"commits={commits}")
    parts.append(summary)
    text = " | ".join(parts)
    run_bd(["comments", "add", issue_id, text, "--author", agent])
    if commits:
        for sha in [s.strip() for s in commits.split(",") if s.strip()]:
            prov_kind = "commit" if event in ("done", "backfill", "revised") else "handoff"
            run_bd([
                "provenance", "record",
                "--issue", issue_id,
                "--kind", prov_kind,
                "--source", "beads_tide",
                "--ref", sha,
                "--ref-kind", "git-sha",
                "--actor", agent,
                "--payload", json.dumps({"event": event, "summary": summary[:80]}, ensure_ascii=False),
            ], check=False)
    return True


def create_issue(title: str, issue_type: str, priority: str, desc: str, parent: str | None = None, labels: str = "") -> str:
    args = ["create", title, "--type", issue_type, "-p", priority, "--description", desc, "--no-inherit-labels", "--json"]
    if parent:
        args.extend(["--parent", parent])
    if labels:
        args.extend(["--labels", labels])
    res = run_bd(args)
    data = parse_json(res.stdout)
    if isinstance(data, dict) and data.get("id"):
        return data["id"]
    # Fallback regex if text leaked
    m = re.search(r"\b(tide-[a-z0-9.]+)\b", res.stdout)
    if m:
        return m.group(1)
    raise RuntimeError(f"Could not parse created issue id for {title}: {res.stdout}")


def cmd_sync_epics(args: argparse.Namespace) -> None:
    issues = load_all_issues(include_comments=True)
    by_key = map_by_key(issues)
    created = 0
    history_added = 0
    dep_queue: list[tuple[str, list[str]]] = []

    for ep in EPICS:
        ekey = ep["key"]
        epic_links = f"- Spec: {ep['spec']}\n- ADR: {ep['adr']}\n- 总设计: game_excellence_master_plan.md"
        if ekey not in by_key:
            eid = create_issue(
                ep["title"], "epic", ep.get("priority", "P1"),
                make_desc(ep["idea"], f"见 {ep['spec']}", ep["accept"], epic_links),
                labels=f"epic:{ekey.lower()}"
            )
            by_key[ekey] = {"id": eid, "title": ep["title"], "comments": []}
            created += 1
            if add_history(eid, "backfill", "beads_tide", f"建立 Epic {ekey} 基准节点（M0 治理初始化）", marker="[backfill]"):
                history_added += 1
        else:
            eid = by_key[ekey]["id"]

        # [Ex-00] 最初 idea
        k00 = f"{ekey}-00"
        if k00 not in by_key:
            t00 = f"[{k00}] 最初 idea · {ep['title'].split('] ', 1)[1]}"
            id00 = create_issue(
                t00, "story", "P2",
                make_desc(ep["idea"], "保留用户原始意图与纠正来源，不可覆盖。", "原始引述完整可查。", epic_links),
                parent=eid, labels=f"kind:idea,epic:{ekey.lower()}"
            )
            by_key[k00] = {"id": id00, "title": t00, "comments": []}
            created += 1
            if add_history(id00, "backfill", "beads_tide", "录入用户原始需求与试玩反馈（2026-12-30 基线）", marker="[backfill]"):
                history_added += 1

        # [Ex-01] 需求/Spec
        k01 = f"{ekey}-01"
        if k01 not in by_key:
            t01 = f"[{k01}] 需求/Spec · {ep['title'].split('] ', 1)[1]}"
            id01 = create_issue(
                t01, "task", "P1",
                make_desc(f"源自 {k00}", f"对应 OpenSpec：{ep['spec']} 与 ADR：{ep['adr']}", "openspec validate --all --strict --no-interactive 0 错误。", epic_links),
                parent=eid, labels=f"kind:spec,epic:{ekey.lower()}"
            )
            by_key[k01] = {"id": id01, "title": t01, "comments": []}
            created += 1
            dep_queue.append((id01, [k00]))
            if add_history(id01, "backfill", "beads_tide", f"关联 OpenSpec 规格 {ep['spec']} 与 {ep['adr']}", marker="[backfill]"):
                history_added += 1

        for tkey, ttitle, prio, deps, taccept in ep["tasks"]:
            if tkey not in by_key:
                full_title = f"[{tkey}] {ttitle}"
                tid = create_issue(
                    full_title, "task", prio,
                    make_desc(f"源自 {k00}", f"按 {ep['spec']} 实施：{ttitle}", taccept, epic_links),
                    parent=eid, labels=f"kind:impl,epic:{ekey.lower()}"
                )
                by_key[tkey] = {"id": tid, "title": full_title, "comments": []}
                created += 1
                if add_history(tid, "backfill", "beads_tide", f"自 OpenSpec tasks.md 同步创建任务 {tkey}", marker="[backfill]"):
                    history_added += 1
            dep_queue.append((by_key[tkey]["id"], deps))

    # Wire dependencies idempotently (ignore already-exists warnings)
    for blocked_id, blocker_keys in dep_queue:
        for bk in blocker_keys:
            if bk in by_key:
                run_bd(["dep", "add", blocked_id, by_key[bk]["id"]], check=False)

    if args.update_tasks:
        for tmd in (TASKS_MD, ROOT / "openspec" / "changes" / "ue59-port" / "tasks.md", ROOT / "openspec" / "changes" / "v6-living-world" / "tasks.md"):
            if tmd.exists():
                text = tmd.read_text(encoding="utf-8")
                def repl(m: re.Match) -> str:
                    k = m.group(1)
                    bid = by_key.get(k, {}).get("id", "PENDING_BD")
                    return f"- [ ] {k} [{bid}]"
                updated = re.sub(r"^- \[[ x]\] (E\d+-\d+) \[[^\]]+\]", repl, text, flags=re.M)
                tmd.write_text(updated, encoding="utf-8")

    print(json.dumps({
        "ok": True,
        "created": created,
        "history_added": history_added,
        "total_mapped": len(by_key),
        "updated_tasks_md": bool(args.update_tasks),
    }, ensure_ascii=False, indent=2))


def classify_commit(subject: str, files: list[str]) -> tuple[str, str]:
    s = subject.lower()
    joined = " ".join(files).lower()
    if "bump version" in s or "release tide archive" in s:
        return "E10", "E10-02"
    if "beads" in s or "orchestration" in s or "protocol.md" in joined or ".beads/" in joined:
        return "E11", "E11-02"
    if "audio" in s or any(f.startswith("audio/") for f in files):
        if "add 927 studio audio" in s:
            return "E6", "E6-03"
        return "E6", "E6-02"
    if "art" in s and "live2d" in s or "2k dark-gothic art" in s:
        return "E5", "E5-02"
    if "four original reference uploads" in s or "source references" in s:
        return "E5", "E5-00"
    if "bulltown" in s or "thirteenth bell" in s or "flagship mythos" in s or "branching investigations" in s:
        return "E1", "E1-05" if ("flagship" in s or "bulltown" in s) else "E1-06"
    if "engine rules" in s or "coc 7e rules engine" in s or "offline godot interactive document reader" in s:
        return "E2", "E2-05"
    if "test" in s or "perf_ui" in s or "duan zhenghui" in s:
        return "E9", "E9-05"
    if "upgrade aaa dark-gothic mobile ui" in s or "redesign portrait" in s:
        return "E4", "E4-04"
    if "soundtrack" in s and "fx" in s:
        return "E7", "E7-03"
    if any(f.startswith("cases/") for f in files):
        return "E1", "E1-05"
    return "E11", "E11-03"


def cmd_backfill_git(_args: argparse.Namespace) -> None:
    res = subprocess.run(
        ["git", "log", "--no-renames", "--reverse", "--format=COMMIT\t%H\t%aI\t%s", "--name-only"],
        cwd=str(ROOT), capture_output=True, text=True, encoding="utf-8", errors="replace", check=True,
    )
    cards = []
    cur = None
    for raw in res.stdout.splitlines():
        if raw.startswith("COMMIT\t"):
            if cur:
                cards.append(cur)
            _, sha, date, subject = raw.split("\t", 3)
            cur = {"commit": sha[:7], "full_sha": sha, "date": date, "subject": subject, "files": []}
        elif cur and raw.strip():
            cur["files"].append(raw.strip())
    if cur:
        cards.append(cur)

    # Filter out beads auto-init commit only if desired? Keep ALL commits mapped cleanly!
    out_cards = []
    for c in cards:
        epic, issue_key = classify_commit(c["subject"], c["files"])
        summary = c["subject"].strip()
        if len(summary) > 40:
            summary = summary[:39] + "…"
        out_cards.append({
            "commit": c["commit"],
            "date": c["date"],
            "summary": summary,
            "epic": epic,
            "issue_key": issue_key,
            "file_count": len(c["files"]),
        })

    CARDS_JSON.parent.mkdir(parents=True, exist_ok=True)
    CARDS_JSON.write_text(json.dumps(out_cards, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    issues = load_all_issues(include_comments=True)
    by_key = map_by_key(issues)
    posted = 0
    for card in out_cards:
        target = by_key.get(card["issue_key"]) or by_key.get(card["epic"])
        if not target:
            continue
        if add_history(
            target["id"], "backfill", "git-backfill",
            card["summary"], commits=card["commit"], at=card["date"]
        ):
            posted += 1

    # Add concise v4-handoff milestone note onto E11-03 and E10-02
    handoff_note = "v4-handoff 摘要：v4.0.0(96.18MB APK) 与 v4.1.0(287.10MB APK, main@240370f) 均已完成历史发布；BV1wm4y1x7zQ 曾受 412 风控未绕过。"
    if "E11-03" in by_key:
        if add_history(by_key["E11-03"]["id"], "backfill", "handoff-reader", handoff_note, marker="[v4-handoff]"):
            posted += 1

    print(json.dumps({"ok": True, "cards": len(out_cards), "posted_comments": posted, "cards_file": str(CARDS_JSON)}, ensure_ascii=False, indent=2))


def cmd_history(args: argparse.Namespace) -> None:
    issues = load_all_issues(include_comments=False)
    by_key = map_by_key(issues)
    target_id = args.issue
    if target_id in by_key:
        target_id = by_key[target_id]["id"]
    added = add_history(target_id, args.event, args.agent, args.summary, commits=args.commits or "")
    print(json.dumps({"ok": True, "issue": target_id, "added": added}, ensure_ascii=False))


def cmd_verify(_args: argparse.Namespace) -> None:
    issues = load_all_issues(include_comments=True)
    by_key = map_by_key(issues)
    epics = [ep["key"] for ep in EPICS if ep["key"] in by_key]
    missing_epics = [ep["key"] for ep in EPICS if ep["key"] not in by_key]
    missing_00 = [f"{ep['key']}-00" for ep in EPICS if f"{ep['key']}-00" not in by_key]
    missing_01 = [f"{ep['key']}-01" for ep in EPICS if f"{ep['key']}-01" not in by_key]
    missing_history = []
    for iss in issues:
        if iss.get("issue_type") == "gate" or "merge-slot" in iss.get("id", ""):
            continue
        k = extract_key(iss.get("title", ""))
        if not k:
            continue
        if not (iss.get("comments") or []):
            missing_history.append(f"{k}({iss['id']})")
    ok = (len(epics) == len(EPICS) and not missing_epics and not missing_00 and not missing_01 and not missing_history)
    report = {
        "ok": ok,
        "epic_count": len(epics),
        "issue_count": len(by_key),
        "missing_epics": missing_epics,
        "missing_00": missing_00,
        "missing_01": missing_01,
        "missing_history": missing_history,
    }
    print(json.dumps(report, ensure_ascii=False, indent=2))
    sys.exit(0 if ok else 1)


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    sub = p.add_subparsers(dest="cmd", required=True)

    sp = sub.add_parser("sync-epics")
    sp.add_argument("--update-tasks", action="store_true")
    sp.set_defaults(func=cmd_sync_epics)

    bg = sub.add_parser("backfill-git")
    bg.set_defaults(func=cmd_backfill_git)

    hp = sub.add_parser("history")
    hp.add_argument("issue")
    hp.add_argument("--event", required=True, choices=["claimed", "progress", "done", "revised", "bug", "backfill"])
    hp.add_argument("--agent", required=True)
    hp.add_argument("--summary", required=True)
    hp.add_argument("--commits", default="")
    hp.set_defaults(func=cmd_history)

    vp = sub.add_parser("verify")
    vp.set_defaults(func=cmd_verify)

    args = p.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
