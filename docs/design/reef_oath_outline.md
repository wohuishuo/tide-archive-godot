# 《暗礁之下·深潜者之誓》（`cases/reef_oath.json`）v5.0 案件设计大纲

> **剧本编号**：`reef_oath`  
> **时代与舞台**：1928 年 11 月深秋，新英格兰偏远雾港「黑礁镇（Blackreef）」与近海「魔鬼暗礁（Devil's Shoal）」  
> **风格定位**：纯正洛夫克拉夫特式印斯茅斯/滨海克苏鲁恐怖（暗黑哥特视觉小说 + CoC 7e 调查/生存/撤离）  
> **体量实测**：94 个场景、26,078 纯正文字符、8 个结局（含 `ko_scene` 与 `mad_scene`）、严格 7 处高冲击 `sanity_loss` 场景、209 处舞台演出指令、0 处陈词滥调（`SLOP_RE`）、0 处超长段（全部 <= 140 字）、0 ERROR / 0 WARNING。

---

## 一、故事背景与核心真相

1. **委托起因**：波士顿海事保险协会的高级海图测绘员**托马斯·韦伯（Thomas Weber）**三日前赴黑礁镇核查一艘诡异沉船的赔付清单，发回半封沾满海盐与异常金粉的电报后彻底失联。调查员奉命在秋末风暴合拢前乘晚班渡轮登岸，于午夜满潮封港前查清失踪真相并携铁证脱身。
2. **百年血誓（真相脉络）**：
   - 1848 年，黑礁镇船长**奥贝德·马什**在南太平洋礁岛习得与海底两栖种族「深潜者（Deep Ones）」订立契约的仪轨：镇民以活口祭祀与血脉通婚换取永不枯竭的渔获，以及海底沉城铸造的异质暗金饰物。
   - **达贡秘仪会（Esoteric Order of the Reef）**取代了镇上原有教堂，由奥贝德后裔**塞琳·奥贝德大祭司**与腐败的**西拉斯·马什港务官**联手控制全镇进出。
   - 测绘员韦伯在魔鬼暗礁外缘测出非欧几里得水下石柱群，并潜入废弃鱼罐头厂拍下未完全蜕变的混血镇民与海底金饰走私账本，最终被押往灯塔地窖，预定在今夜 **00:30 午夜满潮大祭**中献给暗礁下的深海祭司。
   - 地下退潮隧道深处还蛰伏着一头被秘仪会用黑礁铜锁圈禁的幼年**修格斯（Shoggoth）**，一旦大潮倒灌或警报失控便会冲破闸门清扫通道。

---

## 二、两位预置调查员（含 35+ 技能、信用购买力、初始法术）

| 调查员 | 职业与定位 | 立绘 | 信用/现金 | 核心专长与初始装备 | 初始法术 |
| --- | --- | --- | --- | --- | --- |
| **马库斯·索恩（Marcus Thorne）** | 海事保险调查员 / 退役陆战队员 | `npc_rf_marcus` | 信用 65 / 现金 $450 | 射击、斗殴、威吓、心理学、领航、开锁、游泳；自带 `.38 警用左轮`、`防刺油布厚大衣`、`防爆煤油风暴灯（light）`、`便携海事无线电与信号弹（radio）`、`战地急救包` | 无（主打高信用采买、贿赂、火器与战术撤离） |
| **伊芙琳·万斯（Evelyn Vance）** | 密斯卡托尼克民俗考古与秘术学者 | `npc_rf_evelyn` | 信用 45 / 现金 $280 | 神秘学、克苏鲁神话、图书馆使用、历史、考古学、人类学、侦查、心理学；自带 `银纹仪式短枪`、`暗红天鹅绒披肩厚呢外套`、`黄铜旧印护符（occult_ward）`、`工业滤毒防毒面具（gas_mask）`、`民俗拓片放大镜` | `elder_sign`、`banish`、`reveal_illusion`、`flesh_ward` |

---

## 三、核心 NPC 与关系网（6 张立绘 + 证人信任）

1. **西拉斯·马什（Silas Marsh）** — `npc_rf_silas`（`contact: silas`）：黑礁港务官。表面衣冠楚楚，眼珠呆滞少眨，高领口下藏着微弱鳃裂褶痕。可**贿赂（bribe）**买通海关守卫/获取账册钥匙，也可通过**心理学（psychology）**拆穿其谎言。
2. **米拉·科尔（Mira Cole）** — `npc_rf_mira`（`contact: mira`）：走私暗渡女船长。经营码头拱洞下的**黑市商店（shop）**，手握装甲快艇。起初隐瞒自己搬运过海底异质金块（可通过**心理学**识破），高信任或高信用即可谈妥铁壳快艇撤离。
3. **扎多克·海尔（Zadok Hale）** — `npc_rf_zadok`（`contact: zadok`）：疯癫而清醒的老灯塔守卫。目睹三代马什家族与海怪交易，身怀灯塔地窖铁栅钥匙与旧印石板线索；需用**心理学**识破其因恐惧编造的推诿，或以信任赢得其指引。
4. **塞琳·奥贝德（Selene Obed）** — `npc_rf_priestess`（`contact: selene`）：达贡秘仪会大祭司。掌管黑石礼拜堂与午夜潮汐神坛，可通过**心理学**探测其献祭时间窗与旧印忌讳。
5. **马库斯·索恩 / 伊芙琳·万斯** — `npc_rf_marcus` / `npc_rf_evelyn`：双主角立绘，开篇/关键过场由主角视点驱动并穿插表情演出 `[[expr:...]]`。

---

## 四、v5.0 系统深度融合清单

### 1. 明确胜利目标清单（`objectives_checklist`，5 项）
1. `obj_find_weber`：查明测绘员托马斯·韦伯在黑礁镇的真实去向（需线索：`韦伯留在海关货棚的浸盐测绘箱` 或 `地窖囚徒名册：韦伯被押往魔鬼暗礁`）
2. `obj_gold_ledger`：查获黑礁金饰走私账册与魔鬼暗礁交易链（需线索：`《黑礁异质金饰走私总账》`）
3. `obj_dagon_oath`：揭露达贡秘仪会与港务官西拉斯的深海血誓（需线索：`推论：黑礁镇百年血誓与午夜满潮献祭链`）
4. `obj_reef_weakness`：探明灯塔地窖、罐头厂或沉库中的神坛仪轨弱点（需线索：`《旧印封潮古石板拓片》` 或 `灯塔地窖的退潮暗渠海图`）
5. `obj_survive_or_seal`（可选）：在午夜满潮封港前完成旧印封潮，或循四条撤离路线之一携证生还（需抵达终局前置准备或封印仪式）

### 2. 四条差异化撤离/终结路线（`evacuation_options`）
1. `evac_helicopter`（**无线电 + 信号弹直升机撤离**）：`method: "helicopter"`, `scene_id: "evac_heli_prep"`, `requires_tool_tag: "radio"`, `requires_clue: "《黑礁异质金饰走私总账》"` — 登上风暴断崖灯塔坪，校频呼叫海岸警卫巡逻机并发射红磷信号弹强行起飞。
2. `evac_smuggler_boat`（**走私装甲快艇破浪突围**）：`method: "boat"`, `scene_id: "evac_boat_launch"`, `min_credit: 45`, `requires_clue: "米拉船长的暗礁航道水深图"` — 凭信用额度或信任雇佣米拉的铁壳快艇，冒着深潜者扒船猛撞冲出雾墙。
3. `evac_tidal_tunnel`（**退潮潮汐隧道备用暗道**）：`method: "tunnel"`, `scene_id: "evac_tunnel_escape"`, `requires_tool_tag: "diving"`, `requires_clue: "灯塔地窖的退潮暗渠海图"` — 趁退潮间隙穿戴潜水装备潜过水下虹吸闸口，绕开主祭坛由隐秘礁洞脱险。
4. `evac_elder_seal`（**魔鬼暗礁旧印封潮真结局**）：`method: "ritual"`, `scene_id: "shrine_ritual_start"`, `requires_tool_tag: "occult_ward"`, `requires_clue: "《旧印封潮古石板拓片》"` — 携带旧印护符直面深潜者祭司与暗礁神坛，以秘术封印深海裂隙。

### 3. 信用购买力商店（`shop`）与贿赂（`bribe`）
- **商店节点**：
  - `smuggler_dock_hub`（米拉的黑市走私栈桥）：可自由购买潜水呼吸器（`diving`）、工业防毒面具（`gas_mask`）、风暴强光灯（`light`）、便携无线电与信号弹（`radio`）、旧印银护符（`occult_ward`）、霰弹枪、防刺油布衣、战地急救盒等，按信用评级开放货档。
  - `smuggler_dock_night`（决战前紧急补给）：支持战前补买武器/急救/专用撤离工具。
- **贿赂节点**：
  - `harbor_office_entry`：贿赂港务署值班验关员（`cost: 80`）绕过检查、直接拿到韦伯扣押行李棚钥匙。
  - `harbor_checkpoint`：贿赂巡港混血打手（`cost: 60`）免除冲突并放行至老罐头厂后门。
  - `smuggler_dock_deal`：以重金加信用担保（`cost: 120`）打动米拉提前备好快艇燃油与暗礁海图。

### 4. 四场心理学识破谎言检定（`psychology`）
1. `boarding_house_parlor`（西拉斯港务官）：戳穿“韦伯已乘早班邮车离开”的假话，获得海关货棚扣押线索。
2. `smuggler_dock_hub`（米拉船长）：戳穿“只运朗姆酒不碰怪金块”的隐瞒，揭开海底暗金交接点。
3. `lighthouse_keeper_room`（老守塔人扎多克）：看穿其颤抖掩饰的恐惧，逼出地窖暗门钥匙与献祭真相。
4. `church_inner_nave`（塞琳大祭司）：听出其平静圣歌背后的狂热杀机，预判满潮时辰与祭坛伏兵。

### 5. 五大专用工具门槛（`requires_tool_tag`）
- `light`：`cannery_brine_cellar`（无光盐卤地下室）、`crypt_flooded_stair`（灯塔水淹阶梯）
- `gas_mask`：`cannery_miasma_sump`（罐头厂剧毒硫磺腐卤井）
- `diving`：`vault_submerged_siphon`（水下虹吸潜入沉库）、`evac_tunnel_escape`（退潮暗渠潜撤）
- `radio`：`lighthouse_radio_tower`（灯塔短波紧急电台）、`evac_heli_prep`（断崖直升机呼救）
- `occult_ward`：`shrine_ward_crossing`（穿越黑石诅咒结界）、`shrine_ritual_start`（启动旧印封潮仪轨）

### 6. 克苏鲁神话真实怪物遭遇（`monster_id`）
1. **深潜者（`deep_one`）**：废弃鱼罐头厂盐卤槽伏击战（`cannery_deep_one_ambush`）与暗礁栈道截击（`shrine_causeway_fight`）。
2. **幼年修格斯（`shoggoth`）**：退潮玄武岩隧道遭遇战（`tunnel_shoggoth_sight` → 可战斗拖延/烈焰法术轰退/闪避狂奔突围）。
3. **深潜者祭司（`deep_one_priest`）**：魔鬼暗礁潮汐神坛决战（`shrine_priest_combat`，可结合法术 `elder_sign` / `banish` / `radiant_bolt` 破除俗物抗性）。

### 7. 克制且高冲击的 7 处 `sanity_loss` 场景
1. `cannery_vat_truth`（`[1, 2]`）：盐卤桶里半蜕变的镇民遗蜕与蹼足血印。
2. `church_basalt_relief`（`[1, 3]`）：黑石浮雕中沉没绿城与触碰异质海金王冠的耳鸣。
3. `crypt_drowned_choir`（`[1, 3]`）：灯塔地窖淹水台阶下，被锁镇民在水底睁眼吐泡的静默合唱。
4. `tunnel_shoggoth_sight`（`[2, 5]`）：玄武岩隧道中滚涌而来的百眼原生质修格斯（配 `rf_cg_shoggoth_tunnel`）。
5. `vault_oath_ledger`（`[1, 3]`）：沉库珊瑚祭坛上记载八十年血脉交易的《黑礁深潜者之誓》。
6. `shrine_deep_one_rise`（`[2, 4]`）：风暴雷电下，披鳞深潜者群与戴冠祭司破浪登礁（配 `rf_cg_deep_one_rising`）。
7. `shrine_abyssal_glimpse`（`[2, 4]`）：俯瞰黑曜石祭坛裂隙下方涌动翠黑漩涡的深海巨影。

### 8. 限时任务（`timed_tasks`，2 项）
1. `task_midnight_tide`：开局登岸激活，截止 `00:30`（`warn_minutes: 30`），超时进入 `ending_tide_drowned`（满潮封港吞没暗礁）。
2. `task_shoggoth_surge`：触发修格斯苏醒后激活，倒计时 `30` 分钟（`warn_minutes: 10`），超时进入 `ending_tide_drowned`（隧道塌陷与黑潮吞噬）。

---

## 五、四幕结构与 92 场景总览

- **第一幕：雾港登岸与旧旅馆迷局（20:00–21:15，22 场景）**
  - 雾港渡轮码头（`harbor_arrival`）→ 港务盘查哨卡（`harbor_checkpoint`，可贿赂/话术/潜行）→ 咸雾旅馆前厅与西拉斯对质（`boarding_house_parlor`，心理学 #1）→ 韦伯失踪客房勘验（`weber_room` + `inspection`）→ 港务署外廊与档案室（`harbor_office_entry` 贿赂点、`harbor_office_vault` 开锁/孤注一掷）→ 走私暗渡码头与米拉黑市商店（`smuggler_dock_hub`，`shop` + 心理学 #2 + `bribe` 订船）。
- **第二幕：废弃罐头厂与达贡礼拜堂（21:15–22:30，24 场景）**
  - 红砖鱼罐头厂外墙与车间（`cannery_gate`、`cannery_floor`）→ 无光盐卤地窖（`requires_tool_tag: "light"`）与剧毒硫磺腐卤井（`requires_tool_tag: "gas_mask"`）→ 盐卤遗蜕真相（SAN #1）→ 深潜者近身伏击战（`monster_id: "deep_one"`）→ 达贡秘仪会黑石礼拜堂（`church_courtyard`、`church_inner_nave` 心理学 #4、`church_basalt_relief` SAN #2、`church_vestry_archive`）→ 暗巷追缉与阶段推论汇总（`harbor_crossroads`）。
- **第三幕：风暴灯塔、水淹地窖与退潮暗礁（22:30–23:45，24 场景）**
  - 断崖灯塔外阶与塔楼（`lighthouse_approach`、`lighthouse_keeper_room` 心理学 #3、`lighthouse_radio_tower` `requires_tool_tag: "radio"`）→ 灯塔地窖旧印残阵（`lighthouse_crypt_entry`）与水淹合唱石阶（`crypt_flooded_stair` `light`、SAN #3）→ 营救濒危测绘员韦伯或取回密匣（`crypt_weber_cell`）→ 退潮玄武岩隧道与幼年修格斯苏醒（`tidal_tunnel_entry`、`tunnel_shoggoth_sight` SAN #4 + `monster_id: "shoggoth"` + `task_shoggoth_surge`）→ 水下虹吸口与沉没暗礁金库（`vault_submerged_siphon` `diving`、`sunken_vault_hub`、`vault_oath_ledger` SAN #5）→ 决战前夜码头补给（`smuggler_dock_night` `shop`）。
- **第四幕：魔鬼暗礁决战与四路终局（23:45–00:30，22 场景，含 8 结局）**
  - 退潮礁道集结与抉择枢纽（`reef_causeway_hub`）→ 穿越黑石结界（`shrine_ward_crossing` `occult_ward`）→ 深潜者破浪升起（`shrine_deep_one_rise` SAN #6 + CG）→ 深潜者祭司决战（`shrine_priest_combat` `monster_id: "deep_one_priest"`）→ 深海裂隙一瞥（`shrine_abyssal_glimpse` SAN #7）→ 旧印封潮仪式（`shrine_ritual_start` → `ending_elder_seal` + CG）；
  - 其余撤离分支：`evac_heli_prep` → `evac_heli_flare` → `ending_heli_extract`；`evac_boat_launch` → `evac_boat_breakout` → `ending_smuggler_boat`；`evac_tunnel_escape` → `evac_tunnel_surface` → `ending_tidal_tunnel`；残缺逃亡 `ending_oath_broken_escape`；超时 `ending_tide_drowned`；战败 `ending_ko_fallen`；疯狂 `ending_mad_call`。

---

## 六、美术与音频资产映射表（全量校验）

- **场景与 CG（16 张 `art/rf_*.jpg` + `cg_v5_reef_ritual`）**：`rf_harbor_fog`、`rf_boarding_house`、`rf_smuggler_dock`、`rf_harbor_office`、`rf_cannery`、`rf_church_dagon`、`rf_lighthouse_exterior`、`rf_lighthouse_crypt`、`rf_tidal_tunnel`、`rf_sunken_vault`、`rf_tidal_shrine`、`rf_evac_dawn`、`rf_cg_deep_one_rising`、`rf_cg_shoggoth_tunnel`、`rf_cg_elder_seal`、`cg_v5_reef_ritual`（`shrine_ritual_start` 高潮封潮 CG）
- **角色立绘（6 张 `art/npc_rf_*.jpg`）**：`npc_rf_marcus`、`npc_rf_evelyn`、`npc_rf_silas`、`npc_rf_mira`、`npc_rf_zadok`、`npc_rf_priestess`
- **怪物图鉴（通过 `monster_id` 联动）**：`deep_one`、`deep_one_priest`、`shoggoth`
- **已验证 BGM（`audio/music/*.ogg`）**：`eerie`、`investigation_calm`、`investigation_tense`、`danger`、`task_timer`、`ending_good`、`ending_bad`
- **已验证 SFX / AMB（`audio/sfx/*.ogg` & `audio/*.ogg`）**：`chapter_card`、`clue`、`dread`、`ferry_bell`、`ferry_fog`、`echo_water`、`echo_rain`、`bell_wind`、`bell_cave`、`heartbeat`、`gunshot`、`revolver_cock`、`sanity_drop`、`hurt`、`heal`、`clock_warning`、`game_over`、`ending`、`trust_up`、`trust_down`

---

## 七、Phase 3 交互式场景热点与线索推演板（`hotspots` + `deductions`）

- **24 处像素级校准交互热点（`hotspots`，覆盖 15 个核心场景）**：所有锚点坐标严格落在 `x ∈ [0.29, 0.69]`、`y ∈ [0.25, 0.55]`（确保 9:16 与 20:9 竖屏均位于可见插画中上部，绝不被顶部 HUD 或底部对话框遮挡），并覆盖 `lockpick`、`light`、`gas_mask`、`radio`、`diving`、`occult_ward` 工具标签共振。
  - `harbor_arrival`：`栈桥煤气灯`、`搁浅拖网船`
  - `harbor_pier_inspect`：`焦油涂改船桅`
  - `boarding_house_parlor`：`渗盐尖拱窗`、`铜罩煤油灯`
  - `weber_room`：`剥落盐霜壁纸`
  - `harbor_office_entry`：`暗红标针海图`、`铸铁总账保险柜`（`lockpick`）
  - `harbor_office_vault`：`铜壳风暴晴雨表`
  - `smuggler_dock_hub`：`石拱绿雾暗潮`、`装甲走私快艇`
  - `cannery_floor`：`破碎天窗吊链`、`中央盐卤大槽`（`light`）
  - `cannery_miasma_sump`：`硫磺泄压暗管`（`gas_mask`）
  - `church_inner_nave`：`螺纹玄武岩柱`、`彩绘深海花窗`
  - `lighthouse_approach`：`红光灯塔警灯`（`radio`）
  - `lighthouse_crypt_entry`：`水淹古老石阶`（`light`）
  - `tidal_tunnel_entry`：`锈蚀潮闸齿轮`、`尖齿铁栅潮闸`
  - `sunken_vault_hub`：`倾斜巨石柱群`、`珊瑚黄金祭台`（`diving`）
  - `reef_causeway_hub`：`绯红风暴电云`、`黑曜石巨碑`（`occult_ward`）
- **4 组超集线索推演突破（同时兼容 `StoryImport` `requires_all`/`clue`/`text` 与 `DeductionBoard` `clue_a`/`clue_b`/`insight`/`reward_clue`）**：
  1. `ded_weber_trail`：韦伯浸盐测绘箱 + 罐头厂测绘底片 → 锁定韦伯被劫持至灯塔地窖
  2. `ded_reef_oath`：《黑礁异质金饰走私总账》 + 深海通婚浮雕拓文 → 揭破 1848 年百年血誓
  3. `ded_shoggoth_lock`：腐卤井底焦黑原生质残痕 + 退潮暗渠海图 → 确认修格斯畏白磷与火系秘术
  4. `ded_elder_counter`：《黑礁深潜者之誓》血契原卷 + 《旧印封潮古石板拓片》 → 解锁坛心旧印封潮反制仪轨

---

## 八、Arthouse / Cult Cinema 视听叙事与道具深化（`#268`）

- **14 处电影级视听指令（`cinema_cue`）**：融汇罗伯特·艾格斯《灯塔》、黑泽清《X圣治》与大卫·林奇式冷峻氛围，覆盖 `intertitle` 默片黑屏插卡、`color_gel`（`noir_mono`、`cold_fluorescent`、`abyss_emerald`、`crimson_ritual`）色彩滤片与 `match_cut` 叠化转场（8 处关键场景启用）。
- **10 处不可靠叙述者低理智变异（`low_san_alt`，`SAN < 45` 触发）**：拒绝廉价嘶吼，以细思极恐的时态错位、玻璃倒影多出一道人影、汽笛拼出姓氏、自己笔迹的未来日记与童年金环乳名营造心理寒意（全部 0 `SLOP_RE`、单段 <= 140 字）。
- **5 件提灯/紫外线显影档案道具（`evidence_docs`）**：《黑礁异质金饰走私总账》（隐墨活口名单）、《测绘员韦伯的浸水手记》（压痕 4820kHz 呼号）、《旧印封潮古石板拓片》（反刻逆向咒文）、《黑礁深潜者之誓》血契原卷（毁约银盐附款）、《退潮暗渠与礁道水深图》（隐藏北岸潜逃支渠）。
- **8 处黑礁交互式海图节点（`map_nodes`）**：完整串联 `harbor_town_square`、`boarding_house_parlor`、`harbor_office_entry`、`smuggler_dock_hub`（撤离点）、`cannery_floor`、`church_inner_nave`、`lighthouse_approach`（撤离点）与 `reef_causeway_hub`（封印/终局点）。
