# Tide Archive v4.0 新案件 2：《地面之下》完整策划与剧本大纲

> **剧本编号**：`beneath_ground`（Phase 2 将输出至 `cases/beneath_ground.json`）  
> **配套美术清单**：[`beneath_ground_art.json`](file:///E:/tide-learn/beneath_ground_art.json)（15 张场景底图含 3 张关键 CG + 6 名 NPC 半身立绘）  
> **参考素材**：`logs_B.md`《地面之下 / 咕咕》、`gugu_clean.txt` / `gugu_ic.txt`、`presentation.md`、`CONTENT_FORMAT.md`、`validate_cases.py`

---

## 一、剧本定位、改编策略与硬指标校验

### 1.1 基本元数据（`story` 顶层字段设计）
- **`id`**：`"beneath_ground"`
- **`title`**：`"地面之下"`
- **`subtitle`**：`"北境黑松林 · 一九九八年寒冬"`
- **`description`**：暴雪夜，一栋位于北境冷杉林深处的老旧猎人木屋传出失联警报。先行单兵探员杳无音信，木屋地板中央却被凿开一道深达三十米的砖石竖井。踏入冰封林道、顺着染血绳梯下潜的你，将在寒霜、冷库、囚笼与枯骨王座之间，拆解这桩串联了地表冷血灭口与百年地底交易网的连环凶案。
- **`briefing`**：一九九八年腊月廿一，暴雪封锁北境七号林道前夕，特殊调查处（对外掩护名义为联邦联合外勤组）急调四人小队赶赴老猎人卡特的独栋木屋，核查先行女探员克拉拉·万斯的失联讯号。务必在山道彻底封雪前带回有效物证与生还者——并留意随队人员中那些未曾在简报上提及的指令。
- **`entry`**：`"trail_arrival"`
- **`starting_sanity`**：`75`
- **`field_rules`**：`true`
- **`loadout`**：`true`
- **`pack_slots`**：`5`
- **`clock_start`**：`"20:15"`
- **`default_minutes`**：`10`
- **`time_limit`**：`260`（20:15 至次日 00:35）
- **`music`**：`"beneath_ground_theme"`
- **`ko_scene`**：`"ending_ko_fallen"`
- **`mad_scene`**：`"ending_mad_crawl"`

### 1.2 硬指标预算核验表

| 硬指标项 | 要求 | 本案规划指标 | 冗余余量 |
| --- | --- | --- | --- |
| 场景数量 | `≥ 80` | **100 场景**（主流程 `01`~`90` + 结局群 `91`~`100`） | +20 场景 |
| 正文总字数（去指令标签） | `≥ 25,000` | **28,500–31,500 字**（均值 ~300 字/场） | +3,500+ 字 |
| 结局数量 | `≥ 6` | **10 个结局**（8 主线结局 + 2 败北结局） | +4 结局 |
| 限时任务 `timed_tasks` | `≥ 1` | **2 项**（暴雪封山窗口 + 王殿塌方 25 分钟逃亡） | +1 项 |
| 多技能 `alternatives` | `≥ 4` | **10 处**（每处 2–4 个 CoC 7e 可替技能） | +6 处 |
| 对抗战斗 `combat` | `≥ 2` | **4 场**（祭坛食尸鬼 / 黑液甲胄 / 冷库屠夫 / 食尸鬼之王） | +2 场 |
| 困难/极难高阶分支 `great` | `≥ 3` | **8 处**（高阶成功解锁暗藏线索、直通捷径或奇迹急救） | +5 处 |
| 孤注一掷失败 `push_fail` | `≥ 8` | **14 处**（具体化物理损伤、惊动敌人、理智崩扣与失误代价） | +6 处 |
| 演出指令 `[[...]]` 密度 | 平均每 3 场 `≥ 1`（`≥ 30` 处） | **68 处**分布于 46 个场景（平均每 3 场 `~2.2` 处） | 2.2 倍达标 |
| `SLOP_RE` 与段落限制 | 零禁用套话；单段 `≤ 140` 字 | 严格执行全人工白描与冷硬短句分段校验 | 零警告目标 |

### 1.3 原作《地面之下 / 咕咕》严肃化改编对照
1. **彻底剥离破防玩梗，重塑冷硬哥特写实质感**：
   - 删除所有现代元梗与出戏弹幕（“cos疯狂戴夫把电饭煲锅扣头上”“cos 2.5条悟”“Doom BGM”“俺寻思”“原神”等）。
   - **关键重构**：
     - **半截女探员**：保留“腰斩爬回四米洞口”的极强视觉冲击，改写为深渊利爪在绳梯顶端发力撕裂导致的残酷惨死，取消动漫梗比喻，辅以拖曳薄血迹、手里死攥的残缺胶卷和真实证件强化悲壮与惨烈。
     - **古青铜血鼎（原“神秘的锅”）**：在古代反抗军避难室发现的一尊半人膝高三足厚铸青铜血鼎，内壁凝有百年前仪式血痂；玩家可选择刮取血样化验，或顺手拆下鼎盖/提拎厚铜鼎充当高护甲防具（`guard: 3`，阻挡骨刃与钝击），保留原作“把荒废厨房的古鼎变成保命防具”的机智爽感，同时保持严肃冷硬的探险质感。
     - **“光箭”石板（原“伊伦悟出光箭”）**：保留考古学家破译石板的神秘学高光，改写为记载声光共振驱暗密仪的**《灼光真言》石板**——通过特定音律、手势与手电/镁粉强光配合引动克制地底盲眼异族的灼烧强光术式，在终局 Boss 战作为重创王甲的“奇袭底牌”（同时伴随理智与意志考验）。
     - **修复原团逻辑 Bug**：原日志中提到“门旁进来的洞其实是 KP 忘删的破门设定”。本案修正为：**木屋从外反锁、窗台有数日前旧撬痕、地板中央的 4 米竖井是被炸药与人力从古井封盖强行破开后垂下的粗麻绳梯**，门外雪地足迹已被 5 小时前的强暴雪抹平——彻底严密化凶案现场推理。
2. **保留并放大跑团原汁原味高光**：
   - **地毯式搜刮与物证合成**：捡干柴试探 30 米井深、取壁炉草木灰涂抹祭坛缝隙显影血槽与测气流、拿走木屋私酒与布巾火柴合成简易燃烧瓶、在冷库搜刮重型无锈屠刀、从王座后方夹带未标记金砖与加密账本。
   - **“五小时前”精密时间线互证**：壁炉凉透的烤番薯（5 小时前） ↔ 冷库肉堆下最新摩擦痕的军用强光手电（5 小时前） ↔ 女探员死亡时间（4 小时前） ↔ 老猎人弩箭暴毙时间（约 7 小时前）。
   - **团队信任、发狂压制与生死双大成功**：保留伊伦在冷库崩溃高喊“滚开，污垢的爬行者！”时，小队用丝巾堵嘴、绷带蒙眼捆腕以防惊动屠夫的名场面；保留乔·晨星潜行一刀无声割喉三米屠夫；保留王殿决战乔被骨刀斩断左臂、双人极限急救接臂却意外吸食王血异化出惨白骨刺的震撼高潮！

---

## 二、表里双线叙事结构与四幕“里篇”设计

参考 `presentation.md`《淤泥之花与空心石》双线转译技法，全案采用**“表线硬核刑侦破局 × 里线历史与机构黑幕咬合”**结构。

### 2.1 表线（明线）：暴雪孤屋凶案与三十米深渊逃亡
1. **入局谜题**：为什么 70 岁老猎人卡特死在沙发上（被精密弩箭从太阳穴近距射杀），而同屋另一名女性死者竟穿着日常便服、身怀 FBI 探员证件，下半身不翼而飞地爬死在地板四米黑洞旁？
2. **下潜查证**：调查小队沿绳梯下潜 30 米，穿过祭坛与 3 米高通风管，在百年反抗军石室、血肉冷库、人类养殖场与食尸鬼王殿拼出“地面邪教诱骗旅人与雇佣兵供奉给地底畸变食尸鬼之王”的骇人生态。
3. **最终收束**：斩杀食尸鬼之王、夺取王座密室证物与解救囚笼雇佣兵卡尔，并在 25 分钟塌方倒计时内携带断臂变异的乔·晨星爬回地表。

### 2.2 里线（暗线双层）：百年“圈养—收割”链与“伊故海”深井协议
- **里线第一重（地底百年真相）**：百年前一批寻找矿脉与避世的先民在地底遭遇食尸鬼原型聚落。初代“王”与地表隐秘结社（后演变为“寒鸦结社”）达成协约：地面不断输送活口与现代补给，地下提供历久不锈的深渊异质铜锭与秘术；少数不甘成为“两脚牲畜”的反抗者曾在基地刻碑警示，却在封死石门后绝水绝粮而死。
- **里线第二重（冷面女上司与团队秘密）**：
  - 主角团队所属组织并非普通执法机关，而是暗中处理非自然事故的秘密机构**“伊故海档案处”（行动组对外使用伪造 FBI 证件掩护身份）**。
  - **为什么女探员克拉拉独自先死在木屋？** 她正是冷面女上司**凯恩主管**在 5 小时前单独密派的“第零号评估员”——连小队联络官德克特都只受命“优先回收无锈铜锭与王血样本”，却不知克拉拉已被当成探路弃子。
  - **谁用弩箭杀了老猎人？** 老猎人卡特早年曾替寒鸦结社看守地洞入口。5 小时前他良心发现暗中接应潜入调查的克拉拉（还为她烤了番薯），却被赶来巡查封口的邪教外围清道夫用静音猎弩暗杀，并在洞口埋伏截杀了逃回来的克拉拉。
  - **乔·晨星为何能接回断臂并吸食王血异化？** 原来乔多年前在某次冷战遗址任务中体内已残留微弱深渊同源孢子；凯恩主管明知此事却刻意批准他加入这支“连行政休假都积压不放”的工具人小队，借地底王血唤醒了他体内的自适应异化潜能！

### 2.3 四幕“里篇”过场剧本定位（短幕穿插）

| 序号 | 场景 ID | 插入位置 | 视觉与音效指令 | 核心内容（12–16 句凝练白描） |
| --- | --- | --- | --- | --- |
| **里篇·一** | `interlude_five_hours_ago` | 第一幕末（破译木屋时间线后、下井前） | `[[fade:black]] [[bgm:none]] [[amb:bell_wind]] [[title:里篇·五小时前]] [[wait:1.0]]` | 暴雪初起时的壁炉火光：70 岁老猎人卡特搓着老茧往炉灰里埋了两枚番薯，叼着同牌香烟听门口来客说话。窗外暗雪中有抹寒光抬起弩机；同一瞬，三十米下冷库铁门缝里晃过一束急促颤抖的金属手电光。 |
| **里篇·二** | `interlude_zero_order` | 第二幕中（甩脱黑液甲胄、爬入通风管深处时） | `[[fade:black]] [[bgm:none]] [[amb:dread]] [[title:里篇·零号密令]] [[wait:1.0]] [[show:npc_bg_director:right]]` | 出发前两小时保密档案室绿光台灯下：凯恩主管把微缩胶卷与两枚假 FBI 证滑过桌面交给德克特。“不要让史密斯或艾玛触碰第零号先行者的原始电报。如果底下真有未氧化铜锭与活体样本，带回来——必要时，包括晨星特工的生理变化数据。” |
| **里篇·三** | `interlude_sealed_door` | 第三幕中（清理反抗军避难室门后杂物、推门入冷库前） | `[[fade:black]] [[bgm:none]] [[amb:bell_cave]] [[title:里篇·封门之钉]] [[wait:1.0]]` | 百年前微弱火把照亮正在封堵的石室：披锈甲的石匠把最后块巨石顶死外推的门框，听着门外铁钩拖地与重型屠刀刮过门板的刺响。声音渐隐，下一秒同一道金属刮擦声与冷库白霜重重叠合在众人耳边。 |
| **里篇·四** | `interlude_red_stamp` | 终局前（逃出木屋后、切入两天后安全屋审讯前） | `[[fade:black]] [[bgm:none]] [[amb:none]] [[title:里篇·待命赤印]] [[wait:1.0]] [[show:npc_bg_director:center]]` | 灰白色安全屋走廊外档案桌面：一叠厚厚的“伊故海”行政休假积压申请单被推到最底端，上面压着两份新签发的红色加急召回令与“乔·晨星：生物适应性观察期”字样。两周后的平湖渔讯，不过是下一次深渊派单前的短暂停顿。 |

---

## 三、伏笔埋点—误导—终盘回收矩阵（10 条严密闭环）

| 编号 | 伏笔埋点（章节 + 物品/台词） | 初期表层误导 | 终盘回收真相与场景 |
| --- | --- | --- | --- |
| **F-01** | **武器柜断管猎枪**（Act 1）：枪管断口平齐如镜面 | 误以为是猎枪炸膛或高热焊枪破拆 | 王殿实证食尸鬼之王骨刃的极高硬度与锋利度，切面与断枪吻合（`king_boss_combat`） |
| **F-02** | **床头柜全家福 + 女尸真 FBI 证**（Act 1） | 伊伦初步猜想“女探员是老猎人情妇，遭原配复仇虐杀” | 全家福彻底否定情妇猜想；证件印证她是独自潜查密案的先行官（`cabin_deduce_surface`） |
| **F-03** | **壁炉余灰烤番薯（5 小时前）**（Act 1） | 仅作确定木屋生还者离席时间的法医线索 | 与冷库肉堆底下的**5 小时前磨损手电**时间重合，证实 5 小时前有人曾折返地下（`freezer_deduce_timeline`） |
| **F-04** | **床底同牌香烟烟头与老猎人太阳穴弩箭**（Act 1） | 误以为所有死者均死于地底怪物袭击 | 人类弩手杀老猎人 + 怪物撕裂女探员，揭示“地上邪教×地下怪物”双势力勾结（`pens_interrogate_carl`） |
| **F-05** | **刚好够人穿行的 3 米高通风管道**（Act 2） | 误以为单纯是现代排水或通风工程遗留 | 实为当年试图逃亡或反叛的地下劳工刻意留宽的逃生通道，直通避难密室（`bunker_skeletons`） |
| **F-06** | **从内侧死死堵住的“外推式铁门”**（Act 3） | “门往外推却从内侧堵死”，看似结构反常 | 门外正是三米屠夫与冷库，反抗军宁可饿死在石室也不愿放门外怪物冲入（`interlude_sealed_door`） |
| **F-07** | **百年不生锈的暗红铜锭与三足青铜血鼎**（Act 3） | 艾玛初猜“是不是古人用来跟怪物做交易的货币？” | 实为克制地底甲壳、导引声光仪式的深渊特殊合金原料，也是伊故海势在必得的战略样本（`bunker_unrusted_ingot`） |
| **F-08** | **德克特掏出假 FBI 证时的漫不经心与谎报时间**（Act 1~3） | 看似只是个爱抽烟吐槽、业务生疏的庸碌副手 | 实为凯恩主管安插在队内的“双线监督员”，故意在冷库含糊汇报时间线以遮掩零号探员身份（`ded_conspiracy_truth`） |
| **F-09** | **乔·晨星全程沉默、异常抗压与果断割喉屠夫**（Act 2~3） | 以为只是数值过硬的哑巴保镖式老兵 | 体内早带沉睡异化因子，断臂吸收王血后瞬间异化成骨刺并在安全屋被女上司锁定（`king_blood_mutation`） |
| **F-10** | **汤姆/艾玛提起的“积压几十天行政休假与冰湖钓鱼”**（Act 1/4） | 看似调查员紧张任务中的黑色幽默与日常闲聊 | 终局在安全屋对应凯恩主管“短暂批准两周休假随即再度召回”的冷酷工具人宿命（`ending_grey_clearance`） |

---

## 四、预设调查员（2 名）与公共装备池（CoC 7e 完整数据）

> **说明**：玩家可在开始时任选 **汤姆·史密斯** 或 **艾玛·乐福斯** 作为主视角 `"你"`，其余小队成员作为同行 NPC 参与行动与交互；也完全兼容玩家自建/导入的 XLSX 或 JSON 调查员。所有 `skills_ext` 键名与 `inventory` 字段已严格对齐 `validate_cases.py` 白名单。

### 4.1 预设调查员 1：汤姆·史密斯（Tom "Raven" Smith）
- **`id`**：`"tom_smith"`
- **`name`**：`"汤姆·史密斯"`
- **`role` / `occupation`**：`"外勤行动组特勤"` / `"私家侦探与特勤"`
- **`bio`**：伊故海行动四科资深外勤，内部代号“渡鸦”。你曾参与过北欧沉船与黑水档案回收，习惯在案发现场随手收集酒精、纱布与任何能派上用场的硬家伙。手里积压了三十多天从未兑现的行政休假，这趟差事结束后你只想找个没信号的小木屋在冰湖边钓两周鱼。
- **生命 / 理智 / 魔法 / 幸运**：`hp: 12`, `san: 75`, `mp: 15`, `luck: 45`
- **8 项基础属性 (`attributes`)**：
  `{"str": 55, "con": 65, "siz": 60, "dex": 70, "app": 50, "int": 80, "pow": 75, "edu": 70}`
- **核心 5 项技能 (`skills`)**：
  `{"observe": 65, "reason": 72, "resolve": 75, "fight": 62, "agility": 68}`
- **全部 25 项扩展技能 (`skills_ext`)**：
  - `spot_hidden: 65`, `listen: 60`, `library_use: 45`, `occult: 25`, `cthulhu_mythos: 5`
  - `history: 30`, `psychology: 58`, `persuade: 52`, `fast_talk: 45`, `intimidate: 60`
  - `charm: 35`, `stealth: 58`, `dodge: 60`, `climb: 55`, `jump: 50`
  - `swim: 45`, `brawl: 55`, `throw: 52`, `firearms: 68`, `first_aid: 62`
  - `medicine: 20`, `locksmith: 55`, `mechanical_repair: 52`, `navigate: 55`, `track: 58`
- **随身装备 (`inventory`)**：
  1. `heavy_revolver`：`{"id": "heavy_revolver", "name": "大口径定制左轮", "slot": "weapon", "skill": "firearms", "damage": "1d10+2", "impale": true, "description": "装填重型穿甲弹的定制左轮手枪，后坐力极强，可贯穿厚皮甲壳（伤害 1d10+2，支持贯穿）。"}`
  2. `tactical_parka`：`{"id": "tactical_parka", "name": "内衬防刺厚皮夹克", "slot": "armor", "guard": 2, "description": "外勤定制耐磨防寒厚皮夹克，内衬防刺织物，在零下暴雪与利爪扑击下提供稳定防护（减伤 2）。"}`
  3. `lockpick_forensic_kit`：`{"id": "lockpick_forensic_kit", "name": "特勤撬锁与痕检工具袋", "slot": "tool", "skill_tags": ["locksmith", "spot_hidden", "mechanical_repair", "observe"], "minutes_saved": 5, "description": "内含高精度开锁拨片、放大镜与弹痕标尺，成功时提升检定品质并节省 5 分钟。"}`
  4. `field_trauma_kit`：`{"id": "field_trauma_kit", "name": "战地缝合急救包", "slot": "medical", "heal": 5, "charges": 2, "description": "配齐军用皮肤吻合钉、止血绷带与消毒酒精的应急药盒（可使用 2 次，每次至多恢复 5 HP）。"}`
  5. `tungsten_flashlight`：`{"id": "tungsten_flashlight", "name": "防爆钨丝强光手电", "slot": "tool", "skill_tags": ["spot_hidden", "track", "navigate"], "minutes_saved": 5, "description": "强穿透钨丝聚光灯，能刺破地底潮雾与雪幕，缩短侦查耗时。"}`

### 4.2 预设调查员 2：艾玛·乐福斯（Emma Loveforce）
- **`id`**：`"emma_loveforce"`
- **`name`**：`"艾玛·乐福斯"`
- **`role` / `occupation`**：`"现场勘察与博物顾问"` / `"民俗鉴证学者"`
- **`bio`**：曾受雇于北美多家地方博物馆与联合专案组的年轻现场勘察员。你不靠蛮力硬碰，却有一双毒辣到能从半根草木灰与冷却番薯推断出精确时间线的眼睛，外加令人咋舌的绝佳运气。随身包里永远装着相机、短撬棍、丝巾、火柴和一柄半自动手枪。
- **生命 / 理智 / 魔法 / 幸运**：`hp: 11`, `san: 65`, `mp: 13`, `luck: 80`
- **8 项基础属性 (`attributes`)**：
  `{"str": 45, "con": 55, "siz": 55, "dex": 65, "app": 65, "int": 75, "pow": 65, "edu": 80}`
- **核心 5 项技能 (`skills`)**：
  `{"observe": 74, "reason": 75, "resolve": 64, "fight": 52, "agility": 64}`
- **全部 25 项扩展技能 (`skills_ext`)**：
  - `spot_hidden: 72`, `listen: 58`, `library_use: 70`, `occult: 55`, `cthulhu_mythos: 4`
  - `history: 62`, `psychology: 65`, `persuade: 68`, `fast_talk: 58`, `intimidate: 35`
  - `charm: 60`, `stealth: 56`, `dodge: 58`, `climb: 52`, `jump: 48`
  - `swim: 45`, `brawl: 45`, `throw: 50`, `firearms: 60`, `first_aid: 60`
  - `medicine: 35`, `locksmith: 40`, `mechanical_repair: 45`, `navigate: 62`, `track: 64`
- **随身装备 (`inventory`)**：
  1. `compact_pistol`：`{"id": "compact_pistol", "name": "九毫米警用半自动手枪", "slot": "weapon", "skill": "firearms", "damage": "1d8", "description": "便携可靠的半自动随身手枪，弹道稳定，适于狭窄空间还击（伤害 1d8）。"}`
  2. `shearling_field_jacket`：`{"id": "shearling_field_jacket", "name": "羊羔毛厚皮探险夹克", "slot": "armor", "guard": 2, "description": "抗寒耐磨的厚羊羔毛皮夹克，护住肩背与躯干，挡下低温风寒与擦伤（减伤 2）。"}`
  3. `survey_camera_kit`：`{"id": "survey_camera_kit", "name": "防冻拍立得相机与勘验袋", "slot": "tool", "skill_tags": ["spot_hidden", "history", "occult", "reason"], "minutes_saved": 5, "description": "配备防冻电池的拍立得与无菌物证样本袋，记录现场、古迹与时间线物证极快。"}`
  4. `utility_crowbar`：`{"id": "utility_crowbar", "name": "短钢撬棍与防风火柴组", "slot": "tool", "skill_tags": ["locksmith", "mechanical_repair", "climb"], "minutes_saved": 5, "description": "高碳钢短撬棍搭配防水火柴盒，既能撬启木箱门闩，也能借力支撑攀爬。"}`
  5. `silk_scarf_medkit`：`{"id": "silk_scarf_medkit", "name": "应急药盒与长条厚丝巾", "slot": "medical", "heal": 4, "charges": 2, "description": "含镇静嗅盐、止血敷料与一条结实长丝巾，既能急救包扎，必要时也能约束伤员（可用 2 次，每次至多恢复 4 HP）。"}`

> *注：若 P-A 后续需追加主角肖像 `cast_tom_smith` / `cast_emma_loveforce`，可基于以上角色简述出图；Phase 1 按规定仅提交 `15 scenes + 6 npcs`。*

### 4.3 案件公共装备池（`story.equipment`，支持途中拾取/穿戴/更换）
1. `sawed_shotgun`（`slot: "weapon"`, `skill: "firearms"`, `damage: "1d10+2"`, `impale: true`）：**锯短双管霰弹枪**（木屋战前配发/乔支援移交火力）。
2. `butcher_cleaver`（`slot: "weapon"`, `skill: "brawl"`, `damage: "1d8+2"`, `impale: true`）：**无锈重型肢解屠刀**（冷库墙角拾获，异常锋利）。
3. `bronze_cauldron_shield`（`slot: "armor"`, `guard: 3`）：**古代三足厚青铜鼎甲**（反抗军石室拾获，以沉重厚铜鼎阻挡正面劈砍与骨骼冲击，提供高额护甲）。
4. `molotov_flask`（`slot: "weapon"`, `skill: "throw"`, `damage: "2d6"`）：**木屋烈酒燃烧瓶**（由木屋私酒、布巾与火柴合成，对黑液及甲壳生物具克制焰伤）。
5. `unrusted_ingot_focus`（`slot: "tool"`, `skill_tags": ["occult", "history", "reason"]`, `minutes_saved: 5`）：**百年未氧化无锈铜锭**（石室核心证物，亦是解读石板光铭共振的催化剂）。
6. `arctic_torch`（`slot: "tool"`, `skill_tags": ["spot_hidden", "listen", "track"]`, `minutes_saved: 5`）：**冷库五小时前耐寒战术手电**（兼具强光照明与时间线关键证物双重意义）。

---

## 五、NPC 档案、信任系统（`contacts`）与行为弧光

| NPC ID & 姓名 | 立绘 ID | 表层身份 | 隐藏秘密/利益链 | 情感锚点 | `trust` 关键点与结局影响 |
| --- | --- | --- | --- | --- | --- |
| `ilun` / **伊伦** | `npc_bg_ilun` | 随队考古与神秘学顾问 | 质疑一切超自然现象，实则精神防线敏感，受雇查证古物真伪 | 随身钨丝手电与对专业尊严的执念 | 若冷库以安抚/轻伤方式制伏其狂乱、并与之共同破译两块石板，信任提升并会在终局协助稳定全队证词与急救大成功；若粗暴击晕则信任下滑。 |
| `joe` / **乔·晨星** | `npc_bg_joe` | 沉默少言的重装突击手 | 早年任务体内残存深渊孢子，被凯恩暗中列入“活体适应性观察名单” | 与德克特的战友烟火交情 & 活下去的求生本能 | 配合潜行割喉屠夫、在断臂时果断抢救接回断手，信任拉满；若抢救失败或放弃他则触发战友决裂或王血吞噬惨剧。 |
| `deckard` / **德克特** | `npc_bg_deckard` | 假持 FBI 证的外勤联络官 | 怀有凯恩签发的“零号密令”，隐瞒女探员克拉拉真实任务并奉命优先回收样本 | 嘴硬吐槽下的职业麻木，仍对老搭档乔存有一线人情 | 若隐瞒其私令或顺从其抓捕活体样本要求，信任上升并走向机构共谋结局；若揭穿假证与谎报时间线则信任骤降、形成对峙。 |
| `carl` / **卡尔·文斯** | `npc_bg_mercenary` | 囚笼幸存雇佣兵 | 曾受雇于邪教“寒鸦结社”充当搬运保镖，亲眼目睹邪教与地底交货，也知晓谁射杀了老猎人 | 渴求逃出地狱与悔恨出卖同伴的恐惧 | 先安抚威慑再及时撬锁救出且带回地面，信任高，可在安全屋作证揭穿邪教与机构灰产；弃之不顾则死于塌方。 |
| `director` / **凯恩主管** | `npc_bg_director` | 秘密机构“伊故海”冷面女上司 | 借小队充当清道夫与活体实验探针，掌控“深井项目”并掌握所有人的休假与档案生杀 | 绝对冷静的官僚掌控欲 | 不入 `contacts` 刷分，仅由玩家带回物证组合、乔的状态及卡尔证词决定其终局态度（暂缓清洗 / 批准休假 / 抹除数据）。 |
| `ghoul_king` / **食尸鬼之王** | `npc_bg_ghoul_king` | 地下三十米六米级巨怪暴君 | 昔日吞噬初代先民与无数供体的活体污染顶点，靠王座与人皮骨甲压制手下退化群落 | 对地底领土的暴虐支配 | 终极 Boss，死亡后直接引爆地底结构平衡并启动 25 分钟塌方倒计时。 |

---

## 六、推论板（`deductions`）、时间线（`timeline`）与随机事件（`events`）

### 6.1 五组核心推论（`deductions`）
1. **`ded_surface_timeline`（木屋双死者时间差真相）**
   - `requires_all`：`["老猎人与家人的旧合照", "女探员克拉拉·万斯的残破证件", "老猎人太阳穴的近距弩箭伤"]`
   - 推论结论 `clue`：`推论：女探员并非屋主亲属，而是地表弩手与地底怪物先后作案下的先行受害者`
2. **`ded_five_hour_overlap`（五小时前重合轨迹）**
   - `requires_all`：`["壁炉里冷却约五小时的烤番薯", "冷库中五小时前磨损的军用强光手电", "拍立得照片里的六米巨怪与铁笼养殖场"]`
   - 推论结论 `clue`：`推论：五小时前曾有人抵达冷库与木屋之间，克拉拉曾下探底层养殖场并尝试逃返地面`
3. **`ded_kingdom_economy`（百年圈养—收割交易网）**
   - `requires_all`：`["反抗军石板：王圈养人类作牲畜", "雇佣兵卡尔供述的寒鸦结社邪教骗局", "百年未氧化的无锈异质铜锭"]`
   - 推论结论 `clue`：`推论：地面邪教寒鸦结社百年来持续诱骗活人充当食尸鬼之王的肉食与供体并换取异质铜锭`
4. **`ded_light_weakness`（王甲破防与灼光真言）**
   - `requires_all`：`["断管猎枪如刀切般平整的截口", "秘术石板：灼光驱暗仪式"]`
   - 推论结论 `clue`：`推论：王的骨刃可斩断精钢但极度畏惧聚焦灼光与高温火油突袭`
5. **`ded_agency_conspiracy`（深井项目与上层黑幕）**
   - `requires_all`：`["推论：五小时前曾有人抵达冷库与木屋之间，克拉拉曾下探底层养殖场并尝试逃返地面", "王座暗室查获的寒鸦结社与伊故海加密账本", "德克特随身携带的零号优先回收密令"]`
   - 推论结论 `clue`：`推论：冷面女上司早知地底真相，派遣小队实为清理现场并测试王血与无锈铜回收`

### 6.2 八条自动时间线事件（`timeline`）
- **`20:30` 暴雪骤猛**：林海风雪彻底吞没来时车辙，木屋室外气温跌破零下二十度。
- **`21:00` 电离层失联**：加密短波频道被高空暴雪静电彻底切断，手台只余沙沙白噪。
- **`21:30` 井口寒潮倒灌**：地底冷气顺着四米竖井直冲木屋，未及时加添柴火的体表寒意逼人（`sanity: -1`）。
- **`22:00` 备份冷机轰鸣**：地下深处的旧柴油发电机与冷库压缩机突然共振熄火，整片岩窟陷入更沉的黑。
- **`22:30` 养殖场夜间躁动**：铁笼区传来退化人类焦躁抓挠铜栏的刺耳刮响（`sanity: -2`）。
- **`23:00` 远林红光一闪**：寒鸦结社外围哨兵在五百米外山脊打出一发暗红信号弹后彻底隐去踪迹（`clue: "山脊方向一闪而逝的邪教撤离信号灯"`）。
- **`23:30` 郡警巡逻车受阻**：地方警车被七号林道倒伏松树与三尺积雪拦在山脚，无法即时驰援。
- **`00:05` 屋檐积雪崩落**：木屋东侧屋檐在积雪重压下发出惨烈折断声，预示地表退出通路危在旦夕。

### 6.3 十八条分场景池随机事件（`events`）
划分三个事件池确保叙事绝对贴合空间：
- **地表木屋池（6 条）**：`ev_frost_bite`（霜冻裂木响 `sanity: -1`）、`ev_raven_tracks`（雪下半枚军靴残印 `clue: "雪层深处残留的另一双非猎人军靴印"`）、`ev_radio_static`（手台短暂漏出的求救尾音 `sanity: -2`）、`ev_warm_ashes`（余烬暖手定神 `sanity: +2`）、`ev_broken_lock_scrap`（门闩内侧旧刮痕 `clue: "木屋门闩内侧留有几日前被强撬的旧划痕"`）、`ev_wolf_howl`（远林寒鸦群惊飞 `sanity: -1`）。
- **地底前中段池（6 条）**：`ev_ceiling_drip`（粘稠黑水滴落肩头 `sanity: -2`）、`ev_duct_echo`（管道深处传来的微弱窒息呜咽 `sanity: -2`）、`ev_spent_brass`（暗红石缝拾获 9mm 空弹壳 `clue: "祭坛石缝里克拉拉遗落的九毫米空弹壳"`）、`ev_tobacco_scent`（德克特递来半支干燥烟定神 `sanity: +2`）、`ev_bone_rattle`（壁龛盔甲指节轻微咯吱一响 `sanity: -2`）、`ev_brass_tag`（冷库排水沟捡到编号铜牌 `clue: "排水沟里捞出的邪教供体编号铜牌"`）。
- **王殿与塌方池（6 条）**：`ev_throne_breath`（王座阴影里的沉重粗喘 `sanity: -3`）、`ev_falling_pebbles`（穹顶开始簌簌坠落灰石灰尘 `sanity: -1`）、`ev_frenzied_crawl`（黑暗边缘闪过的无目退化者双影 `sanity: -2`）、`ev_gold_glint`（王座墙角漏出的第一块金砖反光 `clue: "王座基石裂缝里卡着一块未标记金砖"`）、`ev_joe_tremor`（乔·晨星左手隐隐抽搐低语 `sanity: -2`）、`ev_cold_air_updraft`（上方竖井吹来的暴雪清风提振求生意志 `sanity: +2`）。

---

## 七、限时任务系统（`timed_tasks`）与时间预算设计

1. **`task_blizzard_window`：暴雪封路前的黄金窗口**
   - **`title`**：`"暴雪封路前的探查窗口"`
   - **`start_scene`**：`"cabin_porch"`（踏上木屋门廊并决定破门入室时自动启动，或由进入木屋选择触发 `start_task`）
   - **`minutes`**：`185`（约 3 小时零 5 分，对应 20:25 ~ 23:30 郡警山脚受阻时间线）
   - **`warn_minutes`**：`35`（剩 35 分钟时 HUD 闪烁预警并响 `clock_warning`）
   - **`expire_scene`**：`"blizzard_road_cut"`（若 23:30 仍未带着重返地面并脱困，雪暴封死山林；并非直接秒杀，而进入极限困守抉择场景，若再无破局手段则滑向 `ending_sealed_by_snow`！）
2. **`task_tunnel_collapse`：地底王殿塌方三十米绝命撤离**
   - **`title`**：`"地底塌方三十米绝命撤离"`
   - **`minutes`**：`25`（击败食尸鬼之王、暗门轰开导致岩柱失稳，点击撤离选项 `start_task: "task_tunnel_collapse"`）
   - **`warn_minutes`**：`8`（剩 8 分钟触发心跳加速与红闪）
   - **`complete_task`**：在成功爬出 30 米绳梯回到地表木屋 `surface_cabin_escape` 时完成
   - **`expire_scene`**：`"ending_entombed_below"`（若途中贪拿全部重箱金砖+硬捉活体+孤注一掷摔落绳梯导致超时，竖井穹顶坍塌永埋地下！）

**时间消耗测算（保证正常玩家流畅通关、探索与紧迫感兼备）**：
- 第一幕（木屋内外+下井）：关键搜查约 4–5 次 × 10 分钟（工具减免每次可省 5 分钟）≈ 40–55 分钟。
- 第二幕（祭坛+战斗+爬通风管）：约 35–45 分钟。
- 第三幕（反抗军石室+冷库+养殖场）：约 45–55 分钟。
- 第四幕（王殿突袭+取证）：约 25–30 分钟。
- 合计抵达王殿宝库耗时约 **145–175 分钟**（距离 185 分钟窗口剩余 10–40 分钟，足够触发限时紧迫感；随后王死启动 **25 分钟** 塌方逃生倒计时，若直奔逃生+救人仅耗 15 分钟安全脱险，若贪全宝+抓活体+失手滑落则刚好逼近 25 分钟死线！）。

---

## 八、100 场景全节点拓扑结构与分支详表

> **说明**：全案共 **100 个场景**（第一幕 22 + 第二幕 22 + 第三幕 24 + 第四幕主线 22 + 结局群 10 = 100）。所有节点均可从 `entry`（或 `timed_tasks` / `ko_scene` / `mad_scene`）可达，且非结局枢钮均设防死锁回环出口。

### 序幕与第一幕：暴雪林道与木屋血案（22 场景：`01` ~ `22`）

| # | 场景 ID | 标题 | 地点 | 底图 (`art`) | 发言人 | 字数 | 核心交互 / 检定 / 线索 / `great` / `push_fail` | 去向 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `trail_arrival` | 风雪界碑 | 北境林道 · 20:15 | `bg_blizzard_trail` | 德克特 | 340 | 开篇定调，选择战术分工、检查配枪与接过手电 (`[[bgm:beneath_ground_theme]] [[amb:bell_wind]]`) | `cabin_porch` |
| 2 | `cabin_porch` | 孤屋雪廊 | 木屋前廊 | `bg_blizzard_trail` | 调查记录 | 320 | 启动 `task_blizzard_window`；作为**地表枢纽**提供 4 项侦查与破门路径 | `cabin_woodpile`, `cabin_window_peep`, `cabin_door_entry`, `cabin_tracks_snow` |
| 3 | `cabin_woodpile` | 冻柴堆与木棍 | 木屋西檐 | `bg_blizzard_trail` | 德克特 | 260 | 拾取坚实木棍（后用于测洞深），可触发 `ev` 随机事件 (`once: true`) | `cabin_porch` |
| 4 | `cabin_tracks_snow` | 雪下靴印 | 木屋北侧林缘 | `bg_blizzard_trail` | 乔·晨星 | 300 | **多技能 `alternatives` #1**：`track` / `spot_hidden` / `navigate` / `observe` 辨认 5h 前风雪抹平的踪迹；**`great` #1** 发现拖拽沟与另一双军靴痕 (`clue`)；**`push_fail` #1** `tracks_frostbite_fail` | `cabin_porch`, `tracks_frostbite_fail` |
| 5 | `tracks_frostbite_fail` | 寒风灼面 | 木屋北侧 | `bg_blizzard_trail` | 调查记录 | 240 | `push_fail`：久蹲冻雪致指尖僵麻失温（`damage: [1,2]`，`sanity_loss: [1,2]`），被迫退回廊下 | `cabin_porch` |
| 6 | `cabin_window_peep` | 结霜的窗棂 | 木屋外窗 | `bg_blizzard_trail` | 伊伦 | 310 | 擦霜窥窗 (`spot_hidden` / `observe`；`sanity_loss: [1,3]`)，瞥见沙发男尸与屋内中央巨洞，拾取窗台旧翻越痕 (`clue`) | `cabin_porch`, `cabin_door_entry` |
| 7 | `cabin_door_entry` | 反锁的木门 | 木屋正门 | `bg_blizzard_trail` | 德克特 | 320 | **多技能 `alternatives` #2**：`locksmith` 静默撬锁（汤姆强项）/ `str` 硬踹破门 / `climb` 翻窗潜入 / `mechanical_repair` 拆合页；**`great` #2** 无声开锁不惊动任何残影 (`clue`)；**`push_fail` #2** `cabin_door_sprain` | `cabin_hub`, `cabin_door_sprain` |
| 8 | `cabin_door_sprain` | 撞裂的门框 | 木屋门廊 | `bg_blizzard_trail` | 乔·晨星 | 250 | `push_fail`：硬撞门栓扭伤肩腕（`damage: [1,3]`）且巨响震落檐雪，仍强行冲入屋内 | `cabin_hub` |
| 9 | `cabin_hub` | 血腥木屋中央 | 猎人木屋室内 | `bg_cabin_interior` | 调查记录 | 360 | **木屋核心侦查枢纽**（含 **插画勘验 `inspection` #1**）：连接 6 处现场细查、推论合成与下井入口 (`[[amb:dread]]`) | `cabin_weapon_rack`, `cabin_fireplace`, `cabin_bedroom`, `cabin_male_corpse`, `cabin_female_corpse`, `cabin_pantry`, `cabin_shaft_edge`, `cabin_deduce_surface` |
| 10 | `cabin_weapon_rack` | 断管猎枪 | 墙角武器柜 | `bg_cabin_interior` | 乔·晨星 | 290 | `spot_hidden` 检视断口；发现断面平齐如利刃切割（`clue: "断管猎枪如刀切般平整的截口"`）；`great` 提取出微末非铁矿粉尘 | `cabin_hub` |
| 11 | `cabin_fireplace` | 凉透的番薯与灰烬 | 砖石壁炉 | `bg_cabin_interior` | 艾玛/伊伦 | 310 | `observe` / `reason` 核对余温：`clue: "壁炉里冷却约五小时的烤番薯"`；可**收取草木灰袋**（`take` / 后续显影与测流） | `cabin_hub` |
| 12 | `cabin_bedroom` | 床底烟头与全家福 | 木屋里间卧铺 | `bg_cabin_interior` | 德克特 | 300 | `spot_hidden` 翻检床垫与床头柜，获 `clue: "老猎人与家人的旧合照"` 与床底同牌香烟蒂 (`push_fail` #3 `cabin_bedroom_dust` 吸灰呛咳扣时间) | `cabin_hub`, `cabin_bedroom_dust` |
| 13 | `cabin_bedroom_dust` | 腐朽木箱划伤 | 木屋里间 | `bg_cabin_interior` | 调查记录 | 220 | `push_fail`：暗格生锈铁片割破掌缘（`damage: [1,2]`），却仍扯出相框后半截合照 | `cabin_hub` |
| 14 | `cabin_male_corpse` | 沙发上的老猎人 | 木屋沙发 | `bg_cabin_interior` | 伊伦 | 310 | 勘验 70 岁猎人卡特双手猎枪老茧、口袋同牌烟盒，以及太阳穴**近距弩箭贯穿伤** (`clue: "老猎人太阳穴的近距弩箭伤"`) | `cabin_hub` |
| 15 | `cabin_female_corpse` | 洞口半截探员 | 四米地洞边沿 | `bg_cg_cabin_hole` | 调查记录 | 350 | **CG 1 触发**：`[[cg:bg_cg_cabin_hole]] [[flash:red]] [[sfx:sanity_drop]]` `sanity_loss: [4, 10]`；翻出染血皮夹 `clue: "女探员克拉拉·万斯的残破证件"`，察觉血迹由井口薄薄爬出 | `cabin_hub` |
| 16 | `cabin_pantry` | 私酒与火柴橱柜 | 木屋厨房壁橱 | `bg_cabin_interior` | 调查记录 | 280 | 搜刮军粮饼干与私酒瓶、干净布巾、防水火柴；选**“就地合成简易燃烧瓶”**获得 `molotov_flask` 装备 | `cabin_hub` |
| 17 | `cabin_shaft_edge` | 投木测深 | 四米石井边缘 | `bg_cg_cabin_hole` | 伊伦 | 310 | **多技能 `alternatives` #3**：扔木棍用 `listen` / `observe` / `throw` / `navigate` 测算回声，得 `clue: "木棍回响测出三十米井深"`；可用草木灰测试上涌气流含氧量 | `cabin_hub`, `shaft_descent_ready` |
| 18 | `cabin_deduce_surface` | 案情对证会 | 木屋火炉旁 | `bg_cabin_interior` | 德克特 | 320 | **推论节点 #1**（`deduce: "ded_surface_timeline"`）：推翻情杀猜测，锁定外敌弩手与地下怪物双方作案；可解锁德克特怀疑对话 (`psychology`) | `shaft_descent_ready` |
| 19 | `shaft_descent_ready` | 绳梯垂降前 | 四米地洞上方 | `bg_cg_cabin_hole` | 伊伦 | 280 | 确认下潜顺序与手电照明分工，进入**里篇·一**过渡 | `interlude_five_hours_ago` |
| 20 | `interlude_five_hours_ago` | 里篇·五小时前 | 暴雪木屋（过去） | `bg_dossier_flashback` | 旁白记录 | 330 | **里线短幕 1**（`[[fade:black]] [[bgm:none]] [[amb:bell_wind]] [[title:里篇·五小时前]] [[wait:1.0]]`）：五小时前卡特烤番薯、雪夜弩箭、与井底晃动的冷库手电光 | `shaft_descent` |
| 21 | `shaft_descent` | 垂降三十米 | 砖石竖井绳梯 | `bg_cg_cabin_hole` | 乔·晨星 | 300 | 攀绳梯下潜 (`climb` / `dex`)；`push_fail` #4 `shaft_slip_bruise` | `altar_landing`, `shaft_slip_bruise` |
| 22 | `shaft_slip_bruise` | 井壁滑坠 | 三十米竖井半空 | `bg_cg_cabin_hole` | 乔·晨星 | 250 | `push_fail`：手套打滑连坠数米撞在井石上（`damage: [2,4]`），所幸重落进下方积水石砖 | `altar_landing` |

### 第二幕：三十米祭坛与金属通风管迷宫（22 场景：`23` ~ `44`）

| # | 场景 ID | 标题 | 地点 | 底图 (`art`) | 发言人 | 字数 | 核心交互 / 检定 / 战斗 / `great` / `push_fail` | 去向 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 23 | `altar_landing` | 碎棍与左右岔道 | 地下祭坛井底 | `bg_altar_hall` | 调查记录 | 320 | 落地见木棍摔成两截卡在凸砖上，两条通路延伸黑暗，右侧满是拖曳血路 (`[[bgm:beneath_ground_theme]] [[amb:bell_cave]]`) | `altar_hall_hub` |
| 24 | `altar_hall_hub` | 四尊执戟雕像 | 祭坛大厅中央 | `bg_altar_hall` | 伊伦 | 330 | **地底祭坛枢纽**（含 **`inspection` #2**）：调查地面暗刻、搬动雕像长戟、查看血迹尽头或高处通风口 | `altar_statues_probe`, `altar_carving_ash`, `altar_polaroid_camera` |
| 25 | `altar_statues_probe` | 震响的铁戟 | 祭坛边缘 | `bg_altar_hall` | 乔·晨星 | 290 | 试图拆解长戟作武器，金属碰撞声惊醒暗影中畏光的猎食者；**多技能 `alternatives` #4**：`listen` / `spot_hidden` / `stealth` 抢占先机 | `altar_ghoul_combat_prep`, `altar_ghoul_ambushed` |
| 26 | `altar_ghoul_combat_prep` | 暗影里的苍白利爪 | 祭坛东侧 | `bg_altar_hall` | 乔·晨星 | 310 | 手电照破黑暗，高瘦无毛类人生物畏光嘶吼扑来——**Combat #1 入口** (`[[bgm:danger]] [[sfx:gunshot]]`) | `combat: 苍白食尸鬼` → `altar_ghoul_dead` / `altar_duct_flee` / `ending_ko_fallen` |
| 27 | `altar_ghoul_ambushed` | 错失先机 | 祭坛暗角 | `bg_altar_hall` | 调查记录 | 270 | 未及察觉方位即遭利爪横扫破防（`damage: [2,3]`），强撑进入反击战 | `combat: 苍白食尸鬼` → `altar_ghoul_dead` / `altar_duct_flee` / `ending_ko_fallen` |
| 28 | `altar_ghoul_dead` | 退化的面孔 | 祭坛血泊旁 | `bg_altar_hall` | 调查记录 | 330 | 验尸见尚带体温的人类骨骼结构、退化灰翳眼窝、双孔鼻腔与外露犬齿 (`sanity_loss: [1,4]`, `clue: "地下怪物实为人类长期退化异变体"`) | `altar_hall_hub`, `altar_carving_ash`, `altar_polaroid_camera` |
| 29 | `altar_carving_ash` | 灰烬显影的祭仪 | 圆形石祭坛 | `bg_altar_hall` | 伊伦 | 310 | 将木屋草木灰撒进刻槽（或强光斜照 `spot_hidden` / `occult`），显现鲜血涂身绑缚图解 (`clue: "祭坛石缝里的血祭捆绑图解"`)，并发现暗角遗物包 | `altar_polaroid_camera`, `altar_hall_hub` |
| 30 | `altar_polaroid_camera` | 血污拍立得照片 | 祭坛南侧砖缝 | `bg_altar_hall` | 调查记录 | 360 | 拾得旧皮包里的掉匣手枪与一叠拍立得废片：**养殖场铁笼 + 癫狂活人 + 六米着甲巨怪虐杀同类**！`[[flash:red]] [[shake:strong]] [[sfx:sanity_drop]]` `sanity_loss: [4,12]` (`clue: "拍立得照片里的六米巨怪与铁笼养殖场"`) | `altar_armor_awaken` |
| 31 | `altar_armor_awaken` | 黑液蠕动 | 祭坛四周 | `bg_altar_hall` | 德克特 | 310 | 四隅铁甲关节渗出黑褐色菌丝液膜开始步步逼近！抉择：**正面对轰击碎甲胄** OR **搭人梯紧急攀入 3 米通风管** | `altar_armor_combat_scene`, `duct_boost_climb` |
| 32 | `altar_armor_combat_scene` | 击碎人骨铁甲 | 祭坛西侧 | `bg_altar_hall` | 乔·晨星 | 300 | **Combat #2 入口**：以重口径弹药/爆破与黑液驱动甲胄交锋 (`[[sfx:gunshot]]`)；胜利见甲内包裹人类白骨且黑液企图重组！ | `combat: 黑液驱动甲胄` → `altar_armor_shattered` / `duct_boost_climb` / `ending_ko_fallen` |
| 33 | `altar_armor_shattered` | 试图重聚的黑液 | 祭坛废铁旁 | `bg_altar_hall` | 调查记录 | 290 | 观测到碎甲内包裹的古人骨殖与缓缓回流重组倾向的黑色胶质 (`clue: "黑液依托人骨驱动古铁甲且具自愈力"`, `sanity_loss: [1,3]`)，迅速转向通风口 | `duct_boost_climb` |
| 34 | `duct_boost_climb` | 三米人梯 | 通风口正下方 | `bg_air_duct` | 调查记录 | 310 | **多技能 `alternatives` #5**：借队友肩膀搭人梯拉脚攀进 3 米高铁皮管 (`climb` / `str` / `jump` / `agility`)；**`great` #3** 零声响全员翻入；**`push_fail` #5** `duct_climb_scrape` | `duct_crawl_entry`, `duct_climb_scrape` |
| 35 | `duct_climb_scrape` | 铁皮巨响 | 通风口边缘 | `bg_air_duct` | 调查记录 | 250 | `push_fail`：金属管口在手拽下撕裂划伤前臂（`damage: [1,3]`）且震响回荡在下方大厅 | `duct_crawl_entry` |
| 36 | `duct_crawl_entry` | 积灰铁皮管 | 金属通风管道 | `bg_air_duct` | 调查记录 | 300 | 管道尺寸竟足够成年人匍匐且积灰数寸，怀疑当年建造者别有用心；进入**里篇·二** | `interlude_zero_order` |
| 37 | `interlude_zero_order` | 里篇·零号密令 | 档案室桌前（过去） | `bg_dossier_flashback` | 凯恩主管 | 340 | **里线短幕 2**（`[[fade:black]] [[bgm:none]] [[amb:dread]] [[title:里篇·零号密令]] [[show:npc_bg_director:right]]`）：出发前两小时凯恩单独召见德克特，密令优先回收无锈铜与乔·晨星样本 | `duct_freezer_grate` |
| 38 | `duct_freezer_grate` | 格栅下的冷库 | 通风管中段铁栅 | `bg_cg_butcher_freezer` | 调查记录 | 340 | **CG 2 预览**：俯视冷库铁钩挂满无头冰冻残骸，三米无毛屠夫正挥动屠刀（`sanity_loss: [1,4]`），可偷拍取证或悄声左转避开直落格栅 | `duct_fork_junction`, `duct_wrong_drop` |
| 39 | `duct_fork_junction` | 管道双岔口 | 通风管深处 | `bg_air_duct` | 伊伦 | 310 | 左/直行管壁粗陋死寂，右行管口做工精细；**多技能 `alternatives` #6**：`listen` / `spot_hidden` / `track` / `observe` 探听声音差异（右侧传来压抑人声惨叫！） | `duct_quiet_path`, `duct_wrong_drop` |
| 40 | `duct_quiet_path` | 无声的直道 | 粗糙支管尽头 | `bg_air_duct` | 调查记录 | 270 | 沿寂静粗管爬行到底，前方通风口微弱风声透出干燥尘土气息，下方似是封闭古室 | `bunker_skeletons` |
| 41 | `duct_wrong_drop` | 坠入屠宰盲区 | 冷库外侧暗廊 | `bg_air_duct` | 乔·晨星 | 300 | 误入或从格栅滑落高处（`damage: [2,4]`），险些直面巡逻屠夫；需疾速闪进通风暗门 | `duct_escape_dash`, `butcher_ambush_early` |
| 42 | `duct_escape_dash` | 盲区潜行脱离 | 管道检修门 | `bg_air_duct` | 乔·晨星 | 280 | `stealth` / `dodge` 抢在脚步回转前滚入反抗军破损风道；**`push_fail` #6** 被肉钩刮伤肩头（`damage: [2,3]`）仍侥幸逃入石室 | `bunker_skeletons` |
| 43 | `butcher_ambush_early` | 提前惊动屠夫 | 冷库侧廊 | `bg_cg_butcher_freezer` | 调查记录 | 290 | 被三米屠夫察觉被迫迎战或掩护撤入风道（可选强行开火周旋再甩脱） | `combat: 冷库三米屠夫` → `duct_escape_dash` / `freezer_post_combat` / `ending_ko_fallen` |
| 44 | `altar_duct_flee` | 狼狈脱身进管 | 通风管入口 | `bg_air_duct` | 德克特 | 260 | 若在祭坛首战选择撤离，全员喘息爬上 3 米铁管避开下方追击 | `duct_crawl_entry` |

### 第三幕：反抗军石室、血肉冷库与养殖场囚笼（24 场景：`45` ~ `68`）

| # | 场景 ID | 标题 | 地点 | 底图 (`art`) | 发言人 | 字数 | 核心交互 / 检定 / 线索 / `great` / `push_fail` | 去向 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 45 | `bunker_skeletons` | 绿锈短剑与骸骨 | 反抗军避难石室 | `bg_rebel_bunker` | 调查记录 | 320 | 落地见数具披绿锈甲、握锈剑的古代反抗军尸骸与空陶罐；石室被从**内侧**用石块死死封门 (`[[amb:bell_cave]]`) | `bunker_hub` |
| 46 | `bunker_hub` | 封死的避难密室 | 古代石室中央 | `bg_rebel_bunker` | 伊伦 | 310 | **石室枢纽**（含 **`inspection` #3**）：可检查《王的背叛》石板、秘术石板、青铜血鼎与无锈铜锭，随后合力清理封门巨石 | `bunker_tablet_rebel`, `bunker_tablet_light`, `bunker_cauldron_ingot`, `bunker_door_clear` |
| 47 | `bunker_tablet_rebel` | 《王的背叛》石碑 | 石室北壁 | `bg_rebel_bunker` | 伊伦 | 330 | **多技能 `alternatives` #7**：`history` / `occult` / `library_use` / `reason` 解读刻石——*“王欺骗我们流血，却将我等如牲畜圈养”* (`clue: "反抗军石板：王圈养人类作牲畜"`)；**`push_fail` #7** 碑文精神冲击 (`sanity_loss: [2,4]`) | `bunker_hub` |
| 48 | `bunker_tablet_light` | 《灼光真言》残碑 | 石室案台 | `bg_rebel_bunker` | 伊伦 | 340 | `occult` / `reason` / `history` 参透古代声光共振驱暗密仪；**`great` #4** 完全掌握强光破甲施术法门（标记线索 `clue: "秘术石板：灼光驱暗仪式"`，Boss战重创奇兵！）；`push_fail` #8 `bunker_light_backlash` | `bunker_hub`, `bunker_light_backlash` |
| 49 | `bunker_light_backlash` | 神经灼痛 | 石室案台 | `bg_rebel_bunker` | 伊伦 | 230 | `push_fail`：强行共鸣晦涩韵脚引致视神经剧痛与鼻血（`damage: [1,2]`, `sanity_loss: [2,4]`），仅记下残缺口诀 | `bunker_hub` |
| 50 | `bunker_cauldron_ingot` | 无锈铜锭与三足青铜鼎 | 石室储物角 | `bg_rebel_bunker` | 德克特 | 330 | `spot_hidden` 发现百年无锈诡异高韧铜锭（`clue: "百年未氧化的无锈异质铜锭"`，**`great` #5** 辨出与伊故海档案同款材质编码）及内含干血痂的古青铜血鼎；可选收入囊中 (`take` 青铜鼎盾 / 铜锭) | `bunker_hub` |
| 51 | `bunker_door_clear` | 从内侧封死的门 | 石室铁门前 | `bg_rebel_bunker` | 调查记录 | 290 | 清开堵门乱石，发现此门乃“向**外**推开”，且门轴锈烂几乎脱离石框随时整扇倾覆 | `bunker_door_brace` |
| 52 | `bunker_door_brace` | 倾倒的腐朽铁门 | 石室门框 | `bg_rebel_bunker` | 乔·晨星 | 310 | **多技能 `alternatives` #8**：全队合力稳门缓缓放下 (`str` / `brawl` / `con` / `dex`)；**`push_fail` #9** `bunker_door_crash` | `interlude_sealed_door`, `bunker_door_crash` |
| 53 | `bunker_door_crash` | 铁门重砸石砖 | 石室门外边缘 | `bg_rebel_bunker` | 调查记录 | 260 | `push_fail`：门板脱手砸磕砖沿，闷响震荡（`damage: [1,2]`），全员屏息拔枪警戒黑暗却未见敌踪，唯寒气扑面 | `interlude_sealed_door` |
| 54 | `interlude_sealed_door` | 里篇·封门之钉 | 石室门内（过去） | `bg_dossier_flashback` | 旁白记录 | 330 | **里线短幕 3**（`[[fade:black]] [[bgm:none]] [[amb:bell_cave]] [[title:里篇·封门之钉]]`）：百年前石匠绝望钉死门栓与冷库外屠刀刮地的跨时空叠音 | `freezer_entry` |
| 55 | `freezer_entry` | 刺骨冷库与无头残骸 | 地下血肉冷库 | `bg_cg_butcher_freezer` | 调查记录 | 360 | **CG 2 高潮**：`[[cg:bg_cg_butcher_freezer]] [[amb:freezer_hum]] [[flash:red]] [[sfx:sanity_drop]]` `sanity_loss: [1, 6]`；成排冰冻人体组织全无头颅，冰霜极寒袭来 | `freezer_ilun_madness` |
| 56 | `freezer_ilun_madness` | 失控的学者 | 地下血肉冷库 | `bg_cg_butcher_freezer` | 伊伦 | 340 | 伊伦理智防线击穿，边呕吐边嘶喊**“滚开，污垢的爬行者！”**冲向出口！**多技能 `alternatives` #9**：物理按住塞丝巾绷带蒙眼 (`str` / `brawl` / `first_aid` / `psychology`)；**`push_fail` #10** `freezer_noise_alert` | `freezer_ilun_restrained`, `freezer_noise_alert` |
| 57 | `freezer_noise_alert` | 惊醒的铁门阴影 | 冷库过道 | `bg_cg_butcher_freezer` | 乔·晨星 | 270 | `push_fail`：拉扯翻倒铁桶惊醒门外屠夫，被迫仓促迎战或强塞堵口退入肉架后 (`sanity_loss: [1,2]`) | `combat: 冷库三米屠夫` → `freezer_post_combat` / `freezer_hub` / `ending_ko_fallen` |
| 58 | `freezer_ilun_restrained` | 丝巾与绷带 | 地下血肉冷库 | `bg_cg_butcher_freezer` | 德克特 | 290 | 伊伦被丝巾堵嘴、绷带稳妥护腕蒙眼暂时安静（`trust_up` 或稳定无伤控场），众人分头细搜冷库 | `freezer_hub` |
| 59 | `freezer_hub` | 肉钩与冰渣案台 | 地下血肉冷库 | `bg_cg_butcher_freezer` | 调查记录 | 310 | **冷库核心搜证枢纽**：检查冰肉堆寻找手电、搜索墙角屠刀、核对五小时时间线推论、贴门侦听出口 | `freezer_search_torch`, `freezer_butcher_cleaver`, `freezer_deduce_timeline`, `freezer_door_listen` |
| 60 | `freezer_search_torch` | 五小时前的手电 | 冷库冻肉堆 | `bg_cg_butcher_freezer` | 德克特 | 330 | `luck` / `spot_hidden` 翻出擦痕崭新的耐寒军用强光手电；德克特失手胡猜“8小时内”，玩家亲勘锁定**约 5 小时前** (`clue: "冷库中五小时前磨损的军用强光手电"`)；**`great` #6** 认出电池仓特殊的伊故海编码 (`take` `arctic_torch`) | `freezer_hub` |
| 61 | `freezer_butcher_cleaver` | 寒光无锈屠刀 | 冷库壁角 | `bg_cg_butcher_freezer` | 乔·晨星 | 270 | `spot_hidden` 发现擦拭得毫发无伤且刃口极锐的重型屠刀，乔·晨星沉声试刀接在手中 (`take` `butcher_cleaver`) | `freezer_hub` |
| 62 | `freezer_deduce_timeline` | 五小时交叉核对 | 冷库冰柜旁 | `bg_cg_butcher_freezer` | 调查记录 | 310 | **推论节点 #2**（`deduce: "ded_five_hour_overlap"`）：木屋 5h 番薯与冷库 5h 手电重合，点破克拉拉曾下探至此并试图携证逃返却遇害；伊伦逐渐清醒恢复神智 | `freezer_hub` |
| 63 | `freezer_door_listen` | 门后的鼾声 | 厚重金属门前 | `bg_cg_butcher_freezer` | 乔·晨星 | 290 | `listen` 闻门外有沉重粗糙的酣睡鼻息，决定：**派乔·晨星掩护无声潜行割喉** OR **正面强攻屠夫** | `butcher_stealth_kill`, `freezer_combat_entry` |
| 64 | `butcher_stealth_kill` | 颈动脉一刀切 | 养殖场入口暗影 | `bg_human_pens` | 乔·晨星 | 310 | `stealth` / `agility` / `brawl`（可附潜行奖励骰）：乔提屠刀滑入门缝瞬间切断三米屠夫颈动脉与气管；**`great` #7** 一击毙命零响动；失败转入 `freezer_combat_entry` | `pens_overview`, `freezer_combat_entry` |
| 65 | `freezer_combat_entry` | 暴怒的屠夫 | 冷库与养殖场交界 | `bg_human_pens` | 乔·晨星 | 290 | **Combat #3 入口**：面对挥舞重型剁肉刀的三米无毛屠夫（`[[bgm:danger]]`） | `combat: 冷库三米屠夫` → `freezer_post_combat` / `pens_overview` / `ending_ko_fallen` |
| 66 | `freezer_post_combat` | 倒下的屠夫 | 养殖场入口 | `bg_human_pens` | 伊伦 | 260 | 喘息平定，伊伦解开丝巾恢复理智并看着眼前荒诞监牢（`sanity_loss: [1,2]`） | `pens_overview` |
| 67 | `pens_overview` | 铜栏铁笼与狂躁囚徒 | 地下人类养殖场 | `bg_human_pens` | 卡尔·文斯 | 350 | 见数名退化同类蜷缩侧笼，中央铜弹簧锁囚笼内雇佣兵卡尔疯狂摇晃喊“救救我”！抉择：**上膛威慑逼问** / **温和心理学安抚** | `pens_interrogate_carl`, `pens_calm_fail` |
| 68 | `pens_calm_fail` | 摇笼惊警 | 地下人类养殖场 | `bg_human_pens` | 德克特 | 260 | 沟通失控引得卡尔嘶喊震荡通道，远处走廊传来铁甲踏步回音 (`push_fail` #11，紧迫消耗时间并降低容错) | `pens_interrogate_carl` |

### 第四幕：长戟幽廊、王殿血战、塌方逃亡与安全屋质询（22 场景：`69` ~ `90`）

| # | 场景 ID | 标题 | 地点 | 底图 (`art`) | 发言人 | 字数 | 核心交互 / 检定 / 战斗 / `great` / `push_fail` | 去向 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 69 | `pens_interrogate_carl` | 雇佣兵的供词 | 中央铜笼前 | `bg_human_pens` | 卡尔·文斯 | 350 | 缴械般冷枪上膛震慑后，卡尔招供“寒鸦结社”骗局、外围弩手灭口老猎人内幕（`clue: "雇佣兵卡尔供述的寒鸦结社邪教骗局"`）；可**推论 #3** `ded_kingdom_economy` 及决定**先撬锁救人** (`locksmith`) 或**暂留铜笼战后带走** | `pens_corridor_fork` |
| 70 | `pens_corridor_fork` | 双门岔路 | 养殖场北侧 | `bg_armor_corridor` | 德克特 | 330 | 直行门 vs 左拐门：`listen` / `spot_hidden` 探直行廊内竟列着 **4 尊灵活加速的黑液长戟盔甲**！可果断合门避战左转，或头铁突袭耗血夺门 (`armor_corridor_skirmish`) | `throne_peek`, `armor_corridor_skirmish` |
| 71 | `armor_corridor_skirmish` | 四甲合围 | 长戟幽廊 | `bg_armor_corridor` | 乔·晨星 | 290 | 硬闯陷入四具长戟甲胄交叉阻击（`damage: [3,5]`），连抛火焰与火力炸开缺口退向左侧主殿 | `throne_peek` |
| 72 | `throne_peek` | 骨座上的六米巨怪 | 食尸鬼之王殿入口 | `bg_ghoul_throne` | 食尸鬼之王 | 350 | **决战前夕**（含 **`inspection` #4**）：窥见六米着皮革骨甲的食尸鬼之王高踞王座（`sanity_loss: [2,5]`）；分配重型枪械火力、准备烈酒燃烧瓶，或先行调用 `ded_light_weakness`！ | `throne_tactics` |
| 73 | `throne_tactics` | 三段奇袭部署 | 王殿柱廊阴影 | `bg_ghoul_throne` | 乔·晨星 | 330 | 抉择先手奇袭方案：**A. 乔重左轮潜行爆头+燃烧瓶烈焰齐射** / **B. 引动《灼光真言》致盲王目破甲** / **C. 强行正面交叉火力压制** (`stealth` / `occult` / `firearms`；**`push_fail` #12** 枪管落灰卡壳脱手砸伤鼻梁扣 2HP！) | `king_boss_combat` |
| 74 | `king_boss_combat` | 王殿死斗 | 食尸鬼之王殿 | `bg_cg_king_ambush` | 食尸鬼之王 | 360 | **CG 3 & Combat #4 终极战**：`[[cg:bg_cg_king_ambush]] [[bgm:danger]] [[sfx:gunshot]] [[shake:strong]]`；轰碎半边颅骨仍暴怒跃下王座的巨怪（此前成功奇袭/灼光可大幅削弱护甲与血量！） | `combat: 食尸鬼之王` → `king_severed_arm` / `king_flee_corridor` / `ending_ko_fallen` |
| 75 | `king_flee_corridor` | 败退的代偿 | 长戟幽廊边缘 | `bg_armor_corridor` | 德克特 | 260 | 若战斗中强行撤退，受挫退回养殖场喘息重整弹药或直奔竖井死撑（无法开启王座后暗门，影响结局） | `collapse_begins` |
| 76 | `king_severed_arm` | 临死一击的骨刀 | 王殿血石阶前 | `bg_cg_king_ambush` | 乔·晨星 | 340 | 王濒死掷出森白骨刀凌空斩断乔·晨星左小臂！德克特惊慌跌落急救包，乔失血昏迷命悬一线 (`[[flash:red]] [[sfx:hurt]]`) | `king_emergency_surgery` |
| 77 | `king_emergency_surgery` | 生死缝合术 | 王殿石阶旁 | `bg_cg_king_ambush` | 伊伦 | 340 | **多技能 `alternatives` #10**：`first_aid` / `medicine` / `dex` / `resolve` 协同伊伦抢救断臂！**`great` #8** 惊天双急救奇迹精准吻合断臂血管神经；**`push_fail` #13** `joe_surgery_fail` | `king_blood_mutation`, `joe_surgery_fail` |
| 78 | `joe_surgery_fail` | 残臂止血 | 王殿石阶 | `bg_ghoul_throne` | 乔·晨星 | 280 | `push_fail`：未及接回断手只能死勒止血带截肢（`trust_down`），重创导致乔丧失战力或王血残留暴走风险剧增 | `throne_vault_open` |
| 79 | `king_blood_mutation` | 骨刺异化与王血低语 | 王殿血泊中 | `bg_cg_king_ambush` | 乔·晨星 | 340 | 接回断手诡异自愈并伸向王尸吸干王血，左小臂渐化森白骨刺！`sanity_loss: [2,5]`；乔低语“我对组织还有价值，别杀我” | `throne_vault_open` |
| 80 | `throne_vault_open` | 骨座后的黄金与账本 | 王殿暗室宝库 | `bg_ghoul_throne` | 德克特 | 350 | 暗门开启露出无标记金砖箱与**寒鸦结社×伊故海加密账本**（`clue: "王座暗室查获的寒鸦结社与伊故海加密账本"`）及王血样本；**推论 #5** `ded_agency_conspiracy`！随即整座岩殿剧烈崩鸣！ | `collapse_begins` |
| 81 | `collapse_begins` | 岩层崩裂倒计时 | 崩塌的王殿 | `bg_tunnel_collapse` | 乔·晨星 | 320 | **启动 `task_tunnel_collapse`（25 分钟倒计时）**：`[[bgm:task_timer]] [[shake:strong]] [[sfx:collapse_crash]]`；塌方分流枢纽，可选择火速直奔绳梯或折返抢救/夺宝/捉活体 | `collapse_save_carl`, `collapse_grab_loot`, `collapse_capture_specimen`, `collapse_ladder_ascent` |
| 82 | `collapse_save_carl` | 轰开弹簧铜锁 | 崩塌的养殖场 | `bg_human_pens` | 卡尔·文斯 | 280 | `[[sfx:gunshot]]` 鸣枪崩碎铜笼弹簧锁（或撬锁快开），在坠石尘烟中拉出卡尔·文斯并肩奔向竖井 (`trust_up`, 耗时 5 分钟) | `collapse_ladder_ascent` |
| 83 | `collapse_grab_loot` | 沉重的金砖铁箱 | 摇摇欲坠的暗室 | `bg_ghoul_throne` | 伊伦 | 260 | 顶着落石冒险抢捞数块无印金砖与铅封铁箱，负重剧增拖慢步伐（耗时 10 分钟，获得金砖标记） | `collapse_ladder_ascent` |
| 84 | `collapse_capture_specimen` | 活体容器束缚 | 烟尘漫卷的廊道 | `bg_human_pens` | 德克特 | 270 | 配合德克特以绳索套锁并压制一名受惊的退化活体标本强拖向绳梯（`sanity_loss: [1,3]`, `trust_up` 德克特，耗时 10 分钟） | `collapse_ladder_ascent` |
| 85 | `collapse_ladder_ascent` | 绝壁绳梯与追爪 | 三十米竖井底部 | `bg_tunnel_collapse` | 德克特 | 340 | 德克特背负单手异化的乔向上爬，几名狂乱退化人类顺梯扑抓；`climb` / `str` / `firearms` 踢落或阻击追兵；**`push_fail` #14** `collapse_ladder_slip` | `surface_cabin_escape`, `collapse_ladder_slip` |
| 86 | `collapse_ladder_slip` | 绳梯断裂危机 | 半空竖井 | `bg_tunnel_collapse` | 乔·晨星 | 270 | `push_fail`：绳股半断险些跌落（`damage: [2,4]`，耗时额外增加），乔用异化骨刺死死钉入砖缝托住众人艰难翻出洞口 | `surface_cabin_escape` |
| 87 | `surface_cabin_escape` | 破雪重见警灯 | 暴雪木屋地面 | `bg_blizzard_trail` | 调查记录 | 330 | **完成 `task_tunnel_collapse` 与 `task_blizzard_window`**；钻出木屋瞬间坍塌尘烟冲天，刺眼蓝红州警车灯穿透雪幕驶来——出示证件周旋 | `interlude_red_stamp` |
| 88 | `blizzard_road_cut` | 暴雪彻底封山 | 孤立木屋 | `bg_blizzard_trail` | 德克特 | 310 | **`task_blizzard_window` 超时分支**：23:30 后山道已被三尺积雪彻底堵死，手台断讯且寒鸦暗哨正从雪林迫近，最终滑向雪封绝境 | `ending_sealed_by_snow` |
| 89 | `interlude_red_stamp` | 里篇·待命赤印 | 安全屋档案走廊 | `bg_dossier_flashback` | 旁白记录 | 310 | **里线短幕 4**（`[[fade:black]] [[bgm:none]] [[title:里篇·待命赤印]] [[show:npc_bg_director:center]]`）：两天后安全屋汇报前的赤印文件剪影 | `safehouse_debrief` |
| 90 | `safehouse_debrief` | 冷光下的质询 | 安全屋审讯室 | `bg_safehouse_interrogation` | 凯恩主管 | 360 | 冷面女上司凯恩盯着乔·晨星包扎着渗血纱布的骨刺左手、桌上的无锈铜锭与账本；依据玩家收集的**推论/账本/生还者/样本/乔状态**分流结局 | `ending_deep_truth`, `ending_grey_clearance`, `ending_golden_silence`, `ending_specimen_zero`, `ending_comrade_consumed`, `ending_buried_dossier` |

### 8.1 十重结局详设（`91` ~ `100`，`ending` + `tone` 分布）

| # | 结局 ID | 结局名称 (`ending`) | `tone` | 触发条件 | 核心落幕画面与余韵 |
| --- | --- | --- | --- | --- | --- |
| 91 | `ending_deep_truth` | 真相破冰与暗火 | `good` | 解出 `ded_agency_conspiracy`、救出卡尔并带回加密账本与无锈铜锭、成功救治乔 | 在安全屋借卡尔口供与双份加密账本副本反制凯恩主管，保住全队与乔的独立监护权，让克拉拉的名字不被抹去。 |
| 92 | `ending_grey_clearance` | 灰鸦档案的休假 | `neutral` | 击杀王、接回乔骨刺异化手、带回王血/铜锭但未亮出全部暗线反制牌 | 经典原作后日谈神韵：凯恩沉吟片刻批了那张积压已久的行政休假单——你在冰封湖畔钓了不到两周的鱼，新的红色加急调令已悄然躺上桌面。 |
| 93 | `ending_golden_silence` | 黄金封口协议 | `neutral` | 顾着搜刮王座箱中金砖而放弃救卡尔或丢弃账本，以“非法废弃矿洞塌方”结案 | 几块无印金砖足以换取后半生体面却再无安眠，夜半新闻里那座雪林被彻底划为军事禁区。 |
| 94 | `ending_specimen_zero` | 零号容器实验 | `neutral` | 配合德克特抓回活体退化食尸鬼并上交乔的骨刺样本、信任站队机构线 | 小队获特殊嘉奖却失去卡尔踪迹，玻璃观察窗后亮起铁笼般的红灯，你们亲手为伊故海续上了新的地底供链。 |
| 95 | `ending_sealed_by_snow` | 暴雪封山断联 | `bad` | `task_blizzard_window` 暴雪窗口耗尽且未能及时携全员脱险 | 寒风压垮木屋东檐，七号林道彻底封死，手台仅剩白噪，黑暗从四米破洞缓缓涌回室内。 |
| 96 | `ending_entombed_below` | 永埋三十米之下 | `bad` | `task_tunnel_collapse` 25 分钟塌方倒计时归零未及逃出竖井 | 穹顶巨石砸断绳梯与光线，呼吸与电筒微芒一同被吞进三十米深的无尽冷尘。 |
| 97 | `ending_comrade_consumed` | 失控王血反噬 | `bad` | 抢救乔断臂失败或撤退中抛弃重伤队友，王血彻底夺舍 | 失血与王血毒素撕毁乔最后的人性，他如另一尊苍白暴君扼断退路，惨剧在幽廊重演。 |
| 98 | `ending_buried_dossier` | 数据删除 | `bad` | 在安全屋空手交差且得罪德克特/凯恩又无反制底牌 | “数据删除”印章落下，你们的调查报告被永久封存涂黑，调令将各自发往无人知晓的边缘哨站。 |
| 99 | `ending_ko_fallen` | 力竭倒毙冻原（`ko_scene`） | `bad` | 任意战斗或地形灾害导致 `hp <= 0` | 寒意渗入防寒衣裂缝，血泊迅速冻成暗冰，雪夜与地底一同吞下最后一口白雾。 |
| 100 | `ending_mad_crawl` | 爬回地洞深处（`mad_scene`） | `bad` | 接连 SAN 检定崩盘导致 `sanity <= 0` | 耳膜嗡鸣里突然听懂了黑暗底下的整齐呼吸，你卸下武器笑了一声，独自解开安全绳走回四米黑洞。 |

---

## 九、CoC 7e 战斗敌手参数与核心机制分布汇总

### 9.1 四场对抗战斗数值设计（`combat`）
1. **Combat 1 — 苍白潜行食尸鬼（`altar_ghoul_combat`）**
   - `enemy`: `{"name": "苍白潜行食尸鬼", "hp": 12, "brawl": 48, "dodge": 30, "damage": "1d6", "armor": 0}`
   - `flee_skills`: `["climb", "stealth", "dodge", "agility"]`（逃往 3 米通风管）
2. **Combat 2 — 黑液驱动古铁甲胄（`altar_armor_combat`）**
   - `enemy`: `{"name": "黑液驱动铁甲", "hp": 16, "brawl": 50, "dodge": 20, "damage": "1d8+1", "armor": 3}`
   - `flee_skills`: `["climb", "dodge", "agility", "stealth"]`
   - 机制亮点：穿刺枪械 (`heavy_revolver` / `sawed_shotgun`) 或燃烧瓶投掷能有效击穿其 3 点铁甲。
3. **Combat 3 — 冷库三米无毛屠夫（`butcher_combat`）**
   - `enemy`: `{"name": "三米重斧屠夫", "hp": 19, "brawl": 56, "dodge": 32, "damage": "1d8+2", "armor": 1}`
   - `flee_skills`: `["dodge", "stealth", "fast_talk", "climb"]`
   - 机制亮点：若前期成功靠 `listen` + `stealth` 刺杀即可一刀割喉完全跳过此硬仗！
4. **Combat 4 — 食尸鬼之王（`king_boss_combat`）**
   - 若直接硬攻：`{"name": "地底食尸鬼之王", "hp": 32, "brawl": 65, "dodge": 35, "damage": "1d10+2", "armor": 3}`
   - 若事前完成“乔潜行偷袭 + 烈酒燃烧瓶 / 灼光真言奇袭”（通过 `requires` 分支跳转削弱版战斗参数！）：`{"name": "重创狂怒的食尸鬼之王", "hp": 21, "brawl": 60, "dodge": 25, "damage": "1d8+2", "armor": 1}`，给予玩家事前深度探索与收集资源极高的战术正反馈！

### 9.2 四处插画现场勘验热点（`inspection`，每处 3 个精确坐标观察点）
1. **`cabin_hub`（`bg_cabin_interior`）**：`壁炉凉透番薯与草木灰` `[0.18, 0.56]`、`武器柜平滑截断猎枪` `[0.82, 0.45]`、`中央破洞与粗麻绳梯` `[0.52, 0.72]`。
2. **`altar_hall_hub`（`bg_altar_hall`）**：`干涸血槽刻纹祭坛` `[0.48, 0.74]`、`角落拍立得遗物包` `[0.28, 0.80]`、`高处积灰三米通风口` `[0.84, 0.22]`。
3. **`bunker_hub`（`bg_rebel_bunker`）**：`《王的背叛》古铭石板` `[0.45, 0.58]`、`无锈异质铜锭与青铜血鼎` `[0.66, 0.64]`、`绿锈残甲古人骸骨` `[0.22, 0.70]`。
4. **`throne_peek`（`bg_ghoul_throne`）**：`白骨王座六米黑影` `[0.50, 0.48]`、`王座后错位金砖暗门缝` `[0.76, 0.40]`、`破败探险绳与干涸血阶` `[0.30, 0.78]`。

---

## 十、视听演出指令清单与防套话创作规范

### 10.1 演出指令节奏（参考 `presentation.md` 6 段 Beat）
全案规划约 **68 处 `[[...]]` 指令**，均严格采用 `validate_cases.py` 白名单：
- **音乐 `[[bgm:...]]`**：
  - `beneath_ground_theme`（新增：冷冽雪夜大提琴+低频金属弦底噪主题曲，主线探索使用）
  - `task_timer`（新增：急促冷冻钟表脉冲+低鼓心跳节奏，用于 25 分钟塌方倒计时及暴雪窗口警报）
  - `eerie` / `danger` / `investigation_tense` / `ending_good` / `ending_bad` / `none`（复用现有库曲目，里篇转场前必先 `[[bgm:none]]` 留白）。
- **环境音 `[[amb:...]]`**：
  - 复用 `bell_wind`（木屋雪暴风啸）、`bell_cave`（三十米地底水滴与空腔回响）、`dread`（低频恐惧压迫）、`none`；
  - 建议新增 `freezer_hum`（冷库压缩机低嗡与冰霜细裂声），或退化兼容时先留标准命名由 P-A 合成。
- **音效与特效 `[[sfx:...]]` / `[[cg:...]]` / `[[show:...]]` / `[[flash:...]]` / `[[shake...]]` / `[[wait:...]]` / `[[fade:black]]` / `[[title:...]]`**：
  - 显式调用已就绪或规划的音效：`[[sfx:gunshot]]`（王殿强袭、击碎铜锁、祭坛开火）、`[[sfx:revolver_cock]]`（养殖场囚笼前推弹上膛威慑卡尔、王殿拔枪定调）、`[[sfx:sanity_drop]]`（拍立得相片、冷库惨状、王血吸食）、`[[sfx:heartbeat]]`（伊伦崩溃按压、塌方倒计时）、`[[sfx:hurt]]`、`[[sfx:heal]]`、`[[sfx:clock_warning]]`、`[[sfx:chapter_card]]`、`[[sfx:trust_up]]`、`[[sfx:trust_down]]`；建议视 P-A 排期追加 `[[sfx:collapse_crash]]`（若暂未新增则复用现有重响/震屏组合）。
  - 3 张关键 CG 登场一律执行“先声后画、震屏红闪克制使用”法则（如 `[[amb:freezer_hum]] [[wait:0.5]] [[flash:red]] [[shake:strong]] [[cg:bg_cg_butcher_freezer]]`）。

### 10.2 Phase 2 正文写作硬性合规底线
1. **禁用套话红线（`SLOP_RE` 零容忍）**：严禁出现 `仿佛、似乎、不由得、莫名、空气中弥漫、空气里飘着、一股……气息/气味、脊背发凉、心头一紧、某种说不清、无法言喻、深邃、诡异的、令人不安、低语着、死一般的寂静、不禁`。全部以冷冽可感知动作、温差、声学细节与物理材质替代。
2. **手机端排版规范**：每段 `\n\n` 分隔的纯文本严格控制 `≤ 140` 字符（去掉 `[[...]]` 标签后计算），单场景 `3–4` 短段（约 300–360 字），兼顾节奏呼吸感与 `validate_cases.py` 零 Warning。
3. **拓扑与校验闭环**：Phase 2 完成后使用 `python tools/validate_cases.py cases/beneath_ground.json` 进行零 Error 验证（确保图可达性、无死锁消费选项、所有线索与推论字符串逐字全等）。
