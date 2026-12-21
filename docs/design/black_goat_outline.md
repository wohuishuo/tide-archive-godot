# Tide Archive v5.0 新案件 2：《黑山羊之院·黄衣残卷》完整策划与剧本大纲

> **剧本编号**：`black_goat_sanatorium`（输出文件：`cases/black_goat_sanatorium.json`）  
> **体裁定位**：纯正经典克苏鲁宇宙恐怖 × 山顶哥特疗养院邪教调查（拜亚基 / 米-戈 / 廷达罗斯猎犬 / 黑山羊幼崽 / 黄印与卡尔克萨回响）  
> **配套美术清单**：15 张 `bg2_*` 场景底图与关键 CG + 6 名 `npc_bg2_*` 日系暗黑哥特立绘（已发 `@art-master`）+ 复用升级版主角 `cast_gu_ye` / `cast_wen_yu` 与怪物立绘 `mon_hound` / `mon_byakhee` / `mon_migo` / `mon_dark_young` / `mon_king_in_yellow`

---

## 一、剧本定位与硬指标核验

### 1.1 基本元数据（`story` 顶层字段设计）
- **`id`**：`"black_goat_sanatorium"`
- **`title`**：`"黑山羊之院·黄衣残卷"`
- **`subtitle`**：`"灰岭雾峰 · 一九九六年深秋"`
- **`entry`**：`"gate_arrival"`
- **`starting_sanity`**：`75`
- **`field_rules`**：`true`
- **`loadout`**：`true`
- **`pack_slots`**：`5`
- **`clock_start`**：`"19:40"`
- **`default_minutes`**：`8`
- **`time_limit`**：`260`
- **`music`**：`"yellow_sanatorium"`
- **`ko_scene`**：`"ending_ko_harvested"`
- **`mad_scene`**：`"ending_mad_carcosa"`

### 1.2 硬指标预算核验表

| 硬指标项 | 要求 | 本案规划指标 | 余量 |
| --- | --- | --- | --- |
| 场景数量 | `≥ 85` | **96 场景**（88 流程场景 + 8 结局） | +11 场景 |
| 正文总字数（剔除 `[[...]]`） | `≥ 25,000` | **29,000–33,000 字**（均值 ~320 字/场） | +4,000+ 字 |
| 结局数量 | `≥ 6`（含 KO/MAD） | **8 个结局**（4 撤离/驱逐终局 + 2 暗黑/超时终局 + KO + MAD） | +2 结局 |
| 克制高冲击 SAN 场景 | **严格 6–8 场** | **7 场核心神话冲击**（零廉价刷屏扣 SAN） | 精准命中 |
| 神话怪物实战 (`monster_id`) | 4 类核心怪物 | **5 场**：`hound_of_tindalos` / `byakhee` / `migo` / `dark_young` / `king_in_yellow` | 全覆+终局 |
| 明确胜利目标清单 | `objectives_checklist` | **5 项清晰主/选目标**（寻人、追卷、揭秘、备印、脱险/驱逐） | 完备 |
| 多路径撤离/终局方案 | 4 项 `evacuation_options` | **4 条独立方案**：屋顶包机 / 装甲救护车 / 悬崖绳降 / 逆序驱逐仪式 | 100% 达标 |
| 商店与贿赂机制 | `shop` & `bribe` | 地下黑市药库军械库 `shop` + 护工/包机飞行员 2 处 `bribe` | 完备 |
| 心理学真伪核验 | `≥ 3` 处 `psychology` | **4 处**：马伦院长 / 克拉拉护士长 / 雷诺兹飞行员 / 苍白传道者 | +1 处 |
| 特殊工具标签门槛 | 6 种 `requires_tool_tag` | 全覆 `gas_mask` / `emf` / `climbing` / `lockpick` / `occult_ward` / `radio` | 全覆盖 |
| 预设调查员 | 2 名差异化角色 | **顾夜**（高信用/社交/枪械）+ **温渝**（秘术学者，自带 4 法术），含 37 项 `skills_ext` | 完备 |
| 限时/多技能/高阶/推骰 | `timed_tasks≥1`, `alt≥4`, `great≥3`, `push_fail≥8` | **2 限时任务 / 10+ `alternatives` / 8+ `great` / 14+ `push_fail` / 15+ `repeat_text`** | 全面超额 |
| 演出指令与文风质量 | 每 3 场 `≥ 1`；零 `SLOP_RE`；段落 `≤ 140` 字 | **75+ 演出标记**（含 `bgm`/`sfx`/`amb`/`show`/`expr`/`cg`/`title`/`shake`/`flash`）；全手工冷硬哥特白描 | 零警告目标 |

---

## 二、世界观与三层宇宙恐怖真相

1. **表层（山顶哥特疗养院失踪案）**：
   三周前，研究禁忌戏剧史的古籍学者**亚瑟·范斯教授**携一册未删节《黄衣之王》第二幕残卷入住灰岭雾峰的私人疗养所——**黑松圣院**，随后音讯全无。深秋暴雨封山之夜，调查员以家系医疗核查与私家审计名义登山，却发现院长**维克托·马伦**谎称教授自焚手稿并已转院，东翼病区更是戒备森严。
2. **中层（米-戈脑缸手术与莎布·尼古拉丝黑木祭坛）**：
   圣院地基直接坐落于一座古老石灰岩溶洞之上。马伦院长与星外菌类生物**米-戈（Mi-Go）**达成冷酷交易：疗养院暗中摘取高敏感度病患与失踪者的活体大脑装入金属圆筒，换取星外延寿药剂与高频神经共振仪；同时，地底盘结如巨树的黑松根系供奉着一尊**黑山羊幼崽（Dark Young）**，其分泌的黑色孢子正是控制院内病患与维持秘仪活性的催化剂。
3. **深层（锐角时间裂隙、黄印剧场与卡尔克萨双日蚀）**：
   马伦真正的野心并不止于星外药剂。他意图将米-戈的神经共振器接入礼拜堂地下的**沉降黄印剧场**，借范斯带来的《黄衣之王》第二幕真迹在午夜星位撬开卡尔克萨门扉。残卷引发的时空曲率畸变首先在东翼**锐角几何观测室**撕出 120 度异界折角，引来沿时间尖角狩猎的**廷达罗斯猎犬（Hound of Tindalos）**；而在山顶钟塔，身披破旧赭黄长袍的**苍白面具传道者**正召唤星际坐骑**拜亚基（Byakhee）**封锁空域，等待双日蚀将整座灰岭峰拖入苍白哈利湖。

---

## 三、预设调查员与主要人物

### 3.1 预设调查员（2 名，兼容全 37 项 v5 扩展技能）
1. **顾夜 (`gu_ye`, `portrait: "cast_gu_ye"`)**：高信用危机审计师与前安保顾问。`credit_rating: 75`、`cash: 4500`，精于 `firearms`/`persuade`/`intimidate`/`psychology`/`locksmith`/`drive_auto`/`spot_hidden`。携带 `.38左轮手枪`、`万能撬锁工具组`、`战术强光手电`、`战地急救绷带包`，擅长以财力贿赂黑市、包机协调与强硬破局。
2. **温渝 (`wen_yu`, `portrait: "cast_wen_yu"`)**：禁忌典籍学者与神秘学档案员。`credit_rating: 45`、`cash: 1200`，精于 `occult`/`cthulhu_mythos`/`library_use`/`archaeology`/`history`/`psychology`/`medicine`。开局掌握 4 项法术 `["elder_sign", "banish", "mind_shield", "reveal_illusion"]`，携带 `旧印护符`、`便携EMF探测仪`、`乌木手杖剑`、`镇静应急药盒`，擅长破译残卷、识别异象与终局驱逐仪式。

### 3.2 六名核心 NPC（`npc_bg2_*`）
- **维克托·马伦院长 (`npc_bg2_director`)**：冷酷体面的山顶疗养院院长，怀表在提及地下三层时会诡异逆跳半格。
- **克拉拉·维斯护士长 (`npc_bg2_nurse`)**：左颊带细疤的哥特护士长，表面严苛，暗中保护范斯免遭开颅。
- **亚瑟·范斯教授 (`npc_bg2_patient`)**：原 404 号病患，携《黄衣之王》第二幕残卷藏于档案库夹层，清醒时能口述逆序驱逐祝词。
- **雷诺兹·克劳 (`npc_bg2_pilot`)**：经验老道的山岳包机飞行员兼前雇佣兵，停驻车库/屋顶停机坪，可交易包机强行撤离。
- **苍白面具传道者 (`npc_bg2_herald`)**：黄印剧场主持者，裂纹瓷面后渗出暗金浊液，实为借米-戈频段拼合的共鸣化身。
- **吉迪恩·霍尔特 (`npc_bg2_orderly`)**：满身伤疤的守夜护工兼地下黑市药库军械商，认钱不认人，提供 `shop` 与 `bribe` 渠道。

---

## 四、7 场高冲击 SAN 检定严格清单（绝不泛滥）

| 编号 | 场景 ID | 触发意象 | 损失区间 |
| --- | --- | --- | --- |
| 1 | `angled_hound_manifest` | 廷达罗斯猎犬自 120° 锐角蓝白烟雾中倒悬探出（配 CG `bg2_cg_hound_angles`） | `[2, 5]` |
| 2 | `helipad_byakhee_descent` | 暴风雨夜星际坐骑拜亚基自哥特钟塔尖顶俯冲掠袭 | `[1, 4]` |
| 3 | `migo_cylinder_voice` | 09 号金属脑缸接通扬声器，传出失踪同行清醒绝望的求救声 | `[1, 4]` |
| 4 | `blackwood_dark_young_rise` | 溶洞黑木巨根拔地而起，显露五米高黑山羊幼崽真容（配 CG `bg2_cg_dark_young`） | `[2, 6]` |
| 5 | `interlude_lake_hali` | 开启地下剧场石门瞬间的卡尔克萨与苍白哈利湖异象闪回 | `[1, 3]` |
| 6 | `amphitheater_act_two` | 沉降剧场石案上直视未删节《黄衣之王》第二幕扭曲真迹 | `[2, 5]` |
| 7 | `finale_twin_suns` | 灰岭峰风暴眼撕开，云端现出两轮漆黑太阳（配 CG `bg2_cg_carcosa_eclipse`） | `[2, 5]` |

---

## 五、四幕 96 场景总表与结构闭环

### 第一幕：灰岭雾门与圣院前厅（01–20）
- `01 gate_arrival`（入场，铁门/吉迪恩贿赂 1）→ `02 gate_tracks_check` / `03 gate_tracks_slip` / `04 gate_bribe_pass`
- `05 foyer_hall`（枢纽 1）→ `06 foyer_director_interview`（心理学 #1）/ `07 foyer_director_press_fail` / `08 foyer_director_watch_great` / `09 foyer_register_ledger` / `10 foyer_register_caught`
- `11 courtyard_rain_hub`（枢纽 2）→ `12 garage_pilot_crow`（心理学 #2 & 贿赂 2）/ `13 garage_pilot_deal` / `14 garage_pilot_fail` / `15 garage_van_inspect`（`lockpick`）/ `16 garage_van_wired` / `17 garage_van_alarm`
- `18 apothecary_counter`（地下黑市 `shop`）→ `19 apothecary_ledger_sniff` → `20 interlude_vance_diary`（里篇·一）

### 第二幕：东翼病区、禁卷档案库与锐角观测室（21–44）
- `21 east_wing_corridor`（枢纽 3）→ `22 ward_nurse_clara`（心理学 #3）/ `23 ward_nurse_confess` / `24 ward_nurse_cold` / `25 ward_nurse_great`
- `26 room_404_inspect` → `27 room_404_wall_read` / `28 room_404_trap_fail` → `29 ward_deduce_coverup`（推论 1）
- `30 archive_library`（枢纽 4）→ `31 archive_vault_lock`（`lockpick`）/ `32 archive_vault_open` / `33 archive_vault_jam`
- `34 archive_vance_hidden` → `35 archive_vance_treat` / `36 archive_vance_lucid` / `37 archive_vance_relapse`
- `38 angled_room_door` → `39 angled_room_scan`（`emf`）/ `40 angled_ward_circle`（`occult_ward`）→ `41 angled_hound_manifest`（SAN #1 + CG）→ `42 angled_hound_combat`（战斗 #1 `hound_of_tindalos`）→ `43 angled_hound_victory` / `44 angled_hound_scarred`

### 第三幕：后山峭壁、暴风停机坪与地下三层（45–68）
- `45 cliff_path_hub` → `46 cliff_rope_rig`（`climbing`）/ `47 cliff_route_mapped` / `48 cliff_slip_injury`
- `49 helipad_stair_ascent` → `50 helipad_radio_contact`（`radio`）→ `51 helipad_byakhee_descent`（SAN #2）→ `52 helipad_byakhee_combat`（战斗 #2 `byakhee`）→ `53 helipad_beacon_clear` / `54 helipad_window_missed`（限时任务 2 并发症）
- `55 underground_lift_entry`（枢纽 5）→ `56 migo_lab_approach`（`emf`）→ `57 migo_cylinder_voice`（SAN #3）→ `58 migo_cylinder_rescue` → `59 migo_lab_combat`（战斗 #3 `migo`）→ `60 migo_lab_loot` / `61 migo_lab_retreat`
- `62 blackwood_spore_passage`（`gas_mask`）→ `63 blackwood_spore_choke` → `64 blackwood_altar_cavern` → `65 blackwood_dark_young_rise`（SAN #4 + CG）→ `66 altar_dark_young_combat`（战斗 #4 `dark_young`）→ `67 altar_nexus_severed` → `68 interlude_lake_hali`（里篇·二，SAN #5）

### 第四幕：黄印剧场、双日蚀与四路撤离（69–88）
- `69 amphitheater_entry`（枢纽 6）→ `70 amphitheater_deduce_truth`（推论 2 & 3）→ `71 amphitheater_act_two`（SAN #6）
- `72 amphitheater_herald_parley`（心理学 #4）→ `73 amphitheater_herald_exposed` / `74 amphitheater_herald_lured`
- `75 amphitheater_director_confront` → `76 amphitheater_herald_combat`（战斗 #5 `king_in_yellow`）→ `77 amphitheater_maren_fled`
- `78 finale_twin_suns`（SAN #7 + CG）→ `79 finale_decision_hub`（四路总汇）
- 路线 4 驱逐：`80 finale_ritual_start`（`occult_ward`）→ `81 finale_ritual_backlash` / `89 ending_banish_eclipse`
- 路线 1 包机：`82 evac_helipad_launch`（`radio`）→ `83 evac_helipad_turbulence` / `90 ending_evac_helipad`
- 路线 2 铁甲车：`84 evac_van_breakthrough`（`lockpick`）→ `85 evac_van_roadblock` / `91 ending_evac_van`
- 路线 3 峭壁绳降：`86 evac_cliff_descent`（`climbing`）→ `87 evac_cliff_storm_gust` / `92 ending_evac_cliff`
- 暗黑妥协：`88 finale_pact_choice` → `93 ending_pact_ash`

### 八大结局（89–96）
- `89 ending_banish_eclipse`（真结局 · 苍穹合印，`good`）
- `90 ending_evac_helipad`（结局二 · 风暴航线，`good`）
- `91 ending_evac_van`（结局三 · 铁甲破雾，`neutral`）
- `92 ending_evac_cliff`（结局四 · 绝壁孤绳，`neutral`）
- `93 ending_pact_ash`（结局五 · 焦灰密约，`bad`）
- `94 ending_timeout_convergence`（结局六 · 双日沉峰，`bad`，限时任务 1 到期结局）
- `95 ending_ko_harvested`（结局七 · 银缸余识，`bad`，`ko_scene`）
- `96 ending_mad_carcosa`（结局八 · 苍白登台，`bad`，`mad_scene`）

---

## 六、配套美术清单速查（已发 `@art-master`）
- **15 张 `bg2_*`（768x512）**：`bg2_mountain_gate`, `bg2_foyer_hall`, `bg2_ward_corridor`, `bg2_apothecary_armory`, `bg2_archive_library`, `bg2_angled_room`, `bg2_cliff_path`, `bg2_helipad_storm`, `bg2_garage_courtyard`, `bg2_blackwood_altar`, `bg2_migo_lab`, `bg2_yellow_amphitheater`, `bg2_cg_hound_angles`, `bg2_cg_dark_young`, `bg2_cg_carcosa_eclipse`
- **6 张 `npc_bg2_*`（512x686）**：`npc_bg2_director`, `npc_bg2_nurse`, `npc_bg2_patient`, `npc_bg2_pilot`, `npc_bg2_herald`, `npc_bg2_orderly`
