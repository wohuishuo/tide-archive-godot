# 《爱与左轮诗篇·公牛镇》剧本大纲与技术设计（第一阶段交付物）

> **案件编号**：`bulltown_revolver` ｜ **目标文件**：`cases/bulltown_revolver.json`  
> **年代背景**：1926 年深秋 · 美国西部荒漠矿镇「公牛镇」  
> **原著蓝本**：用户原作《爱与左轮诗篇 第一章·公牛镇》（`E:\tide-learn\media_1795974980472_84099051.txt`）

---

## 一、核心指标与校验合规预算

| 指标 | 硬要求 | 本案规划 | 说明 |
| --- | --- | --- | --- |
| 场景总数 | ≥ 80 | **94 个场景** | 主线五幕 82 + 里篇碎片 4 + 结局 8（含 `ko_scene`/`mad_scene`），100% 连通可达 |
| 总字数（纯文本） | ≥ 25,000 字 | **~32,000 字** | 非结局场景均长 330–400 字，结局均长 360–450 字；每段严格 ≤ 140 字（零超长段落警告） |
| 结局数 | ≥ 6 | **8 个结局** | 3 个 `good`、2 个 `neutral`、3 个 `bad`（含 `bt_end_ko` 与 `bt_end_mad`） |
| 限时任务 `timed_tasks` | ≥ 1 | **2 个限时任务** | ① 日落封锁前抢入矿工木屋（`task_wasteland_lockdown`）；② 矿车引信烧尽前截停（`task_minecart_fuse`） |
| 多技能 `alternatives` | ≥ 4 | **12 处** | 每处配 2–4 个 CoC 7e 扩展技能/属性替代方案 |
| 战斗 `combat` | ≥ 2 | **3 场** | ① 酒馆公司打手围堵（可选/分支）；② 矿区安保巡逻；③ 矿底缝合女怪+无面拟态使者 |
| 极难/困难额外收益 `great` | ≥ 3 | **10 处** | 触发条件为 `hard` 及以上（含工具升阶），给隐藏线索/支线入口与追加文本 |
| 孤注一掷失败 `push_fail` | ≥ 8 | **14 处** | 覆盖交涉翻车、撬锁断丝、卡壳反伤、涉险坠伤、直视异象掉 SAN 等高张力分歧 |
| 演出指令 `[[...]]` | 平均 ≥ 1/3 场景（≥31） | **48+ 处** | 严格在 `validate_cases.py` 白名单内，含 `bgm:western_theme`、`sfx:gunshot`、`sfx:revolver_cock`、`cg`、`show`、`hide`、`shake`、`flash`、`wait`、`fade`、`title` |
| `SLOP_RE` 零命中 | 0 命中 | **0 命中** | 第二阶段全文避开 `仿佛`/`似乎`/`不由得`/`莫名`/`空气中弥漫`/`死一般的寂静`/`不禁` 等词 |

---

## 二、原著灵魂保留与年代洗炼规范

### 2.1 原著骨肉与金句直接沿用清单
保留用户特有的**冷硬西部短句、微动作代心理、通感恐怖、粗粝黑色幽默**，以下原著核心语句将在对应场景中原文级直接嵌入或微调保留：
1. 「那一年秋天，公牛镇的人均收入是全州最高的。这话不是镇公所的宣传，是矿业公司的账房先生拿着笔，一笔一笔算出来的。」
2. 「来的时候带一个箱子，走的时候连带着自己一起装进去。」
3. 「那只手在指警局的时候抖了一下。抖得很有控制，像一个人端着满杯的水走路。」
4. 「不是一声。是连续的一串，中间几乎没有间隔，像有人在撕一块很厚的布。」
5. 「这不叫落魄。这叫上瘾。」
6. 「他瘸了一条腿，走不快，但站着不动的时候，他的手比谁都稳。」
7. 「真正杀人的，从来不需要开那么多枪。」
8. 「它不是要杀你。它是在等你回答。」
9. 「这些不是摆设。这些是排练。有人在练习怎么当一个正常人。」
10. 「那个笑，玛莎后来一直记得。不是痛苦的笑。不是疯狂的笑。」
11. 「好了。钱我会给。但是不是给那么多。」
12. 对话神韵全保留：玛莎与怀表/香烟的江湖腔、卢卡斯“大老婆与小老婆”枪械冷幽默、埃莉诺拎包捏湿手帕的胆小与软语话术、老警员喝汤憋笑的损友互损、警长「贯穿伤起码痛快」、德的士「我叫德的士」。

### 2.2 年代调整与 `SLOP_RE` 净化对照表
针对第二版前两节中过于现代的出戏梗及校验器 `SLOP_RE` 禁用词，作如下精准衔接调整：

| 原文表达 | 位置 | 调整方式 | 调整后示范 |
| --- | --- | --- | --- |
| 航空炸弹 | 第1节 | 西部 1920s 工业化比喻 | **重磅炸药筒 / 整箱雷管炸进了街心** |
| 刀乐 | 第1节 | 年代货币统一 | **美元 / 美钞（$）** |
| 变成抹布了（吐槽） | 第1节 | 改用动作冷描写 | **身上的泥水擦过旁人衣角，动作熟稔得像那本来就是给她留的擦手布** |
| 不是哥们……真去撩啊 | 第2节 | 1920s 老警官口语 | **“老兄，咱们俩私下打个赌，你还真凑上去搭话啊？”** |
| 是不是有点中二病 | 第2节 | 1920s 侦探视角吐槽 | **“这女人要么疯得体面，要么就是从戏剧班子里逃出来的。”** |
| 我靠，我要拿枪蹦了这把锁 | 第6节 | 硬派西部口吻 | **“见鬼，真想直接一枪崩掉这把铁锁。”** |
| 玩吃鸡呢 / 文艺复兴穿越 | 第4节 | 保留时空违和核心，去现代网游词 | 亚托兰斯嘲讽 C柯：**“披张破斗篷蹲在荒草里打伏击，你还真当自己在演游侠？”** C柯回怼：**“穿着上个世纪的礼服满街走，不知情的还当你是从老油画里撕下来的古董。”**（保留「摩托」「版权」「未来的时间线」「灰飞烟灭」作核心时空违和暗线！） |
| 亚特兰斯 / 埃莉（偶发笔误） | 第1–2节 | 全案人名统一 | 统一为 **亚托兰斯**、**埃莉诺** |
| `仿佛` / `不禁` / `死一般的寂静` | 全文多处 | 规避 `SLOP_RE` 报错 | 改写为 **简直像 / 活像**、**暗自 / 差点笑出声**、**门后半点活气都透不出来 / 静得连呼吸都落空** |

---

## 三、全局设定与系统机制设计

### 3.1 顶层 JSON 结构
- `id`: `"bulltown_revolver"`
- `title`: `"爱与左轮诗篇·公牛镇"`
- `subtitle`: `"公牛镇 · 一九二六年深秋"`
- `entry`: `"bt_01_bounty_crowd"`
- `starting_sanity`: `75`
- `field_rules`: `true`、`loadout`: `true`、`pack_slots`: `5`
- `clock_start`: `"08:30"`（单日高密度时间轴：08:30 清晨悬赏 → 10:00 酒馆黑车 → 12:30–17:30 荒原猎人赛与固定靶 → 18:30 篝火错影 → 20:00 矿区木屋 → 21:30–23:55 矿底排练场与矿车死斗，单调递增不跨零点，确保所有 `before`/`after` 时刻精准触发）
- `default_minutes`: `5`、`time_limit`: `930`（至 `24:00` 矿脉全面封锁/大崩塌倒计时）
- `music`: `"western_theme"`
- `ko_scene`: `"bt_end_ko"`、`mad_scene`: `"bt_end_mad"`

### 3.2 装备与物品库 (`equipment`，严格对齐 `ItemCatalog` 与 `validate_cases.py`)
1. `colt_45`：`".45(11.43mm) 左轮手枪"`（`slot: "weapon"`, `skill: "firearms"`, `damage: "1d10+2"`, `impale: true`）
2. `double_shotgun`：`"12 号霰弹枪(双管)"`（`slot: "weapon"`, `skill: "firearms"`, `damage: "4d6"`, `impale: false`）
3. `hardwood_cane`：`"硬木手杖"`（`slot: "weapon"`, `skill: "brawl"`, `damage: "1d6"`, `impale: false`）
4. `trench_coat`：`"厚呢侦探风衣"`（`slot: "armor"`, `guard: 1`）
5. `concealed_vest`：`"夹层暗衬防弹马甲"`（`slot: "armor"`, `guard: 4`——对应卢卡斯外套底下那层“厚东西”）
6. `pocket_watch_notes`：`"怀表与调查笔记本"`（`slot: "tool"`, `skill_tags: ["spot_hidden", "psychology", "navigate"]`, `minutes_saved: 5`）
7. `lockpick_wires`：`"开锁铁丝套件"`（`slot: "tool"`, `skill_tags: ["locksmith"]`, `minutes_saved: 5`）
8. `gunsmith_toolkit`：`"枪械机械维修箱"`（`slot: "tool"`, `skill_tags: ["mechanical_repair", "firearms"]`, `minutes_saved: 5`）
9. `kerosene_lantern`：`"防风煤油提灯"`（`slot: "tool"`, `skill_tags: ["spot_hidden", "track"]`, `minutes_saved: 5`——可于枪店或矿屋取得）
10. `field_first_aid`：`"随身急救纱布包"`（`slot: "medical"`, `heal: 3`, `charges: 2`）

### 3.3 预设调查员（2 名）与同伴/控场 NPC

#### 预设调查员 1：玛莎（`id: "martha"`，`portrait: "npc_bt_martha"`）
- **定位**：硬派私家侦探（主视角感官敏锐、善于察言观色、信用 20 穷到快当怀表）
- **数值**：`hp: 11`, `san: 65`, `mp: 13`, `luck: 55`
- **8 属性**：`str: 50, con: 55, siz: 55, dex: 60, app: 55, int: 70, pow: 65, edu: 65`
- **核心 5 技能**：`observe: 60, reason: 55, resolve: 55, fight: 50, agility: 60`
- **25 项 `skills_ext`**：`spot_hidden: 60`, `listen: 50`, `library_use: 50`, `occult: 60`, `cthulhu_mythos: 5`, `history: 40`, `psychology: 50`, `persuade: 50`, `fast_talk: 45`, `intimidate: 45`, `charm: 35`, `stealth: 55`, `dodge: 50`, `climb: 40`, `jump: 45`, `swim: 30`, `brawl: 50`, `throw: 35`, `firearms: 50`, `first_aid: 45`, `medicine: 15`, `locksmith: 31`, `mechanical_repair: 25`, `navigate: 45`, `track: 50`
- **初始 `inventory`**：`.45(11.43mm) 左轮手枪`、`厚呢侦探风衣`、`怀表与调查笔记本`、`开锁铁丝套件`、`随身急救纱布包`

#### 预设调查员 2：卢卡斯（`id: "lucas"`，`portrait: "npc_bt_lucas"`）
- **定位**：富家跛脚旅人兼枪械迷（橙发黑眼圈、混搭条纹格纹装、自带暗衬护甲与双枪）
- **数值**：`hp: 13`, `san: 70`, `mp: 14`, `luck: 65`
- **8 属性**：`str: 55, con: 70, siz: 60, dex: 40, app: 55, int: 80, pow: 70, edu: 75`
- **核心 5 技能**：`observe: 60, reason: 72, resolve: 70, fight: 75, agility: 40`
- **25 项 `skills_ext`**：`spot_hidden: 60`, `listen: 60`, `library_use: 55`, `occult: 25`, `cthulhu_mythos: 0`, `history: 50`, `psychology: 70`, `persuade: 55`, `fast_talk: 40`, `intimidate: 35`, `charm: 45`, `stealth: 40`, `dodge: 35`, `climb: 25`, `jump: 25`, `swim: 35`, `brawl: 45`, `throw: 35`, `firearms: 75`, `first_aid: 50`, `medicine: 20`, `locksmith: 25`, `mechanical_repair: 70`, `navigate: 60`, `track: 45`
- **初始 `inventory`**：`12 号霰弹枪(双管)`、`.45(11.43mm) 左轮手枪`、`夹层暗衬防弹马甲`、`枪械机械维修箱`、`随身急救纱布包`

> **双调查员视角切换说明**：所有场景开启 `"personalize": true` 并用 `{{name}}` 配合同行搭档机制——选玛莎时，卢卡斯携双枪与手杖作为火力/机械搭档随行；选卢卡斯时，玛莎作为老练侦探搭档随行；埃莉诺恒定担任第三名同行文书同伴。

#### 关键 NPC 弧光卡（`contacts` + `portraits`）
| 角色 | ID/立绘 | 表层身份 | 隐藏利益与秘密 | 情感/时空锚点 | 结局分岐影响 |
| --- | --- | --- | --- | --- | --- |
| **埃莉诺** | `eleanor` / `npc_bt_eleanor` | 怯懦温和的随行女伴 | 手心冒汗却擅长软语套话，帮队员分装三明治与记笔记 | 把所有人当活人看待而非筹码的「普通人尺度」 | 高信任可助说服德的士与老警、稳住 SAN、走「州报揭黑」结局 |
| **亚托兰斯** | `atalans` / `npc_bt_atalans` | 被赌场扔出来的落魄女赌徒 | 并非缺钱，而是沉迷生死博弈的贵族旧族后裔，追猎 C柯 家族时间线恩怨 | 从小练就的真骑士礼、像从旧画里走出的异质感 | 高信任并在里线对质时选择联手，解锁「时空账单/完全之地」里线结局 |
| **C柯** | `cke` / `npc_bt_cke` | 荒原怪人（紫眼斗篷） | 跨时间/位面旅行者，握有消音黑纹死生弹、蓝弧熔轨重枪与无头空间裂隙 | 对「摩托车与版权」执着，将德的士视为可送往「完全之地」的棋子/同伴 | 决战以蓝光熔断铁轨拦车；决定德的士与玩家能否跨越裂隙 |
| **警长** | `sheriff` / `npc_bt_sheriff` | 无徽素衣的铁血执法官 | 矿业公司白手套：为保银矿产量纵容献祭、严禁尸检与发防具（贯穿伤痛快）、拟事后杀价封口 | 叠纸永远不抖的指尖、腰间骨柄左轮 | 集齐黑幕证言可当面逼其履约；证据不足则被强行压价 |
| **德的士** | `detaxis`（无单独立绘，立绘空缺时由场景表现） | 隔离木屋等死的痨病罢工矿工 | 亲历黑色福特车扫射威慑，知道矿区封锁暗门与猪圈小道 | 被白骨生肉治愈后提灯持镐引路，称「愿你安息」 | 存活与信任影响能否打通猪圈撤离道与揭露公司偷猪黑幕 |

### 3.4 推论系统（`deductions`，4 组）
1. `ded_loudspeaker`（**枪声不是屠杀，是全镇的喇叭**）
   - `requires_all`: `["警局听见连串纯正的汤姆逊扫射", "矿工德的士证实车队对着半空扫射威慑"]`
   - `clue`: `"推论：黑车与汤姆逊枪声是公司控制矿工与镇民的公开喇叭"`
2. `ded_pigpen_supply`（**猪圈暗道与黑车补给线**）
   - `requires_all`: `["酒馆门口丢猪汉遭矿业白领挑衅反被扔出", "矿洞左岔凿穿后直通堆满黑车胎痕的猪圈"]`
   - `clue`: `"推论：矿业公司暗中盗运牲畜与孤身女性送入矿道充作活祭"`
3. `ded_rehearsal_purpose`（**无寿星的生日与练习做人**）
   - `requires_all`: `["四门房间内摆设生日器官蛋糕却无寿星座位", "七具倒吊尸体的油脂正润滑着矿洞主轨道"]`
   - `clue`: `"推论：井底存在正在利用活体器官排练人类日常的异常存在"`
4. `ded_three_line_rift`（**圆内三线与拟态斗篷的真相**）
   - `requires_all`: `["篝火火光下C柯与亚托兰斯的影子短暂错位", "无论怎么画都歪斜的三线圆环与骨粉阵型"]`
   - `clue`: `"推论：矿底裂隙扭曲了时空并正在模仿C柯的轮廓制造使者"`

### 3.5 限时任务（`timed_tasks`，2 组）
1. `task_wasteland_lockdown`
   - `"title"`: `"日落封锁前潜入隔离木屋"`
   - `"start_scene"`: `"bt_41_camp_night_watch"`（或由营地出发选项 `start_task` 激活）
   - `"deadline"`: `"21:30"`、`"warn_minutes"`: `20`
   - `"expire_scene"`: `"bt_53_lockdown_breach"`
   - **机制说明**：从荒原进入矿区后，玩家需在 21:30 公司换岗黑车合围前，搞定安保、拆开木屋并配合 C柯救出德的士（完成 `complete_task: "task_wasteland_lockdown"`）。超时则触发黑车队围剿，被迫硬杀出重围且失去从容搜屋的机会。
2. `task_minecart_fuse`
   - `"title"`: `"引信烧尽前截停载人矿车"`
   - `"start_scene"`: `"bt_80_stitched_choir_reveal"`（由揭露场景选项 `start_task` 激活）
   - `"minutes"`: `15`、`"warn_minutes"`: `5`
   - `"expire_scene"`: `"bt_85_mine_fuse_detonation"`
   - **机制说明**：无面斗篷使者点着雷管踢下矿车后进入 15 分钟死线（每轮射击、换弹、逼退缝合女体或掩护 C柯架枪耗 5 分钟，恰好 2–3 轮生死竞速）。截停矿车进入 `bt_83_cke_rail_shot` 时触发 `complete_task: "task_minecart_fuse"`。超时则雷管在主巷底炸毁，人质丧命并落入惨烈结局支线。

### 3.6 镇内时钟线（`timeline`，7 个时刻）与随机事件（`events`，14 条）
- `timeline`（时钟氛围驱动）：
  - `09:30`：赌场后门争吵平息，两辆无泥黑车滑出街口停到酒馆前。
  - `11:00`：街尾传来短促的福特引擎轰鸣与清一色汤姆逊扫射，无人敢拉窗帘。
  - `14:00`：西郊荒原放出第一批染红羽翼的猎鸟，枪声在土坡间炸开。
  - `17:30`：秋日斜阳沉进矿山背后，西北矿洞方向浮起一层灰白不动的热雾。
  - `19:30`：酒馆拉下厚帘，矿业公司的夜间卡车开始往猪圈围栏倒卸麻袋。
  - `21:15`：黑车巡逻队提着提灯清查矿工木屋区（`task_wasteland_lockdown` 逼近提示）。
  - `23:15`：警长调集制服警员列队集结于矿洞北坡，随时准备收尾与压价。
- `events`（14 条无废词微事件，分配至警局/酒馆/荒原/矿洞）：涵盖《矿工指缝洗不掉的黑灰》《怀表指针轻跳一格》《半张发霉红圈旧矿图》《酒保柜底沾血碎币》《猎狗对着空地低吠》《篝火余烬发紫》《地面弹壳还带余温》《墙板指甲抓痕》《一长两短金属回声》《生锈矿车号牌 07》《水滴在铁轨上发出不同音高》《白瓷碎杯片》《被踩平的烟头》《洞壁泛出冰凉湿汗》。

---

## 四、表里双线与伏笔回收总表

### 4.1 表里双线结构
- **表线（公牛镇赏金调查）**：从警局天价悬赏与矿工抖手入局，查明警局失踪女性打字机名单、酒馆黑车白领欺压与“喇叭式枪声威慑”、矿区带血痰迹的罢工幸存者，顺着矿洞三岔与四门现场追索凶案，最终面对缝合怪物与警长撕破脸压价的冷酷现实。
- **里线（活人排练献祭 × 时空三线裂隙）**：
  1. **社会暗黑底色**：矿业公司三年前深掘银脉时凿穿“三线之环”裂隙腔室，为保高产与警长合谋，借“瓦斯泄露”封矿，实则窃猪并劫掠单身女性投喂给洞底存在；对外悬赏则是把外乡人当作不用赔抚恤、穿不了防具（“贯穿伤起码痛快”）的消耗品清道夫。
  2. **克苏鲁拟态恐怖**：洞底存在通过裂隙观察人类，却理解不了生命意义，只用剥离器官拼蛋糕（**没有寿星位置**）、摆死人切牛排（**钥匙藏在贪吃鬼腹中**）、摆合唱与听众、让七具吊尸滴脂润滑铁轨——它在**排练如何成为一个正常人**。
  3. **C柯与亚托兰斯时空暗线**：两人跨越不同时间线聚于公牛镇节点（故有篝火双影错位 1–2 秒、紫眸镜面高光、白骨生肉黑纹弹、无头空间撕裂、蓝光熔轨长枪）。最深层的反转在于：那条走了 240 步仍不变大的洞口光线、永远画不圆的三线圆环，说明裂隙已把 C柯 的**跨界剪影（斗篷+面罩）**映刻下来，在洞底“排练”出了一个中枪不流血、只会微笑鞠躬的**无面斗篷使者**！

### 4.2 伏笔回收表（12 项全回收）
| 编号 | 埋点场景与形式 | 表层误导 | 终局/高潮回收 |
| --- | --- | --- | --- |
| 1 | `bt_02` 矿工指警局时「像端着满杯水一样控抖」 | 以为只是抱怨苛刻警长 | 揭露警长与黑车体系对全镇的绝对恐惧统治 |
| 2 | `bt_04` 玛莎在笔记本写 `3. 警长、亚托兰斯、矿工` | 随手记下当天的怪人 | 对应洞底“三线符号”与三股纠缠势力（地方黑幕/旧日世家/劳工见证） |
| 3 | `bt_06` 只闻一种汤姆逊连续扫射、毫无还击 | 误以为警匪交火或屠杀 | 矿屋得证：根本不是屠杀，是对着天鸣枪吓唬矿工的“喇叭” |
| 4 | `bt_12` 警长拒借防具：「贯穿伤起码痛快」 | 误以为警长冷血省钱 | 实为不让赏金猎人穿着甲活下来掀翻他的案底 |
| 5 | `bt_16` 丢猪汉遭白领嘲讽却反被扔出酒馆 | 普通的治安不公 | 左岔矿洞凿通外边正是满是猪粪与黑车胎痕的猪圈——公司偷猪喂养/掩盖矿底 |
| 6 | `bt_25/27` 「摩托与版权」「在天上开一枪…未来的时间线」 | 以为是胡言乱语的怪人吵架 | 实为 C柯与亚托兰斯真身跨时空交锋的暗语线索 |
| 7 | `bt_39` 篝火旁两人影子短暂左右颠倒、抬手对应缩影 | 喝醉/火光晃眼错觉 | 确认两人均非本时间线原住民，也印证空间节点正在松动 |
| 8 | `bt_56` 洞口「一长两短」低语 + 挠玻璃声 | 普通的矿井回风或怪兽 | `bt_57` 顿悟「它是在等你回答」，最终在 `bt_84` 爆炸白光中它真回了一个「词」 |
| 9 | `bt_58/59` 走了 240 步洞口光不变小 + 画不圆的三线圆环 | 矿工迷路或眼睛疲劳 | 证明矿洞深处已被“圆内三线”时空裂隙折叠 |
| 10 | `bt_67` 七具倒吊干尸渗脂润轨，第 7 具死捂双耳 | 杀手纯粹恶趣味 | 第 7 具矿工在死前拼命想隔绝「一长两短」的问答污染 |
| 11 | `bt_69–72` 骨粉三线 + 生日无寿星 + 吞钥 + 唱歌 | 仪式猎奇现场 | 整套场景不是祭坛，而是非人存在笨拙的**“人类生活排练场”** |
| 12 | `bt_80–81` 巷道尽头也穿着斗篷戴面罩、中枪只笑不流血的人 | 以为是同伙或普通邪教徒 | 它正模仿着 C柯 的样子“向警长问好”，直到 C柯 用蓝光长枪熔断铁轨才将排练砸碎 |

---

## 五、演出指令（Stage Commands）编排策略

遵循 `presentation.md` 的**「先声后画、动静克制、金句停顿」**原则及 `validate_cases.py` 白名单：
- **音乐调度**：城镇日常使用 `[[bgm:western_theme]]`，进警局/暗巷切 `[[bgm:investigation_tense]]`，荒原篝火异变切 `[[bgm:eerie]]`，矿底与决战切 `[[bgm:dread]]` / `[[bgm:danger]]`，死斗后或真结局切 `[[bgm:ending_good]]` / `[[bgm:ending_bad]]`。
- **核心音效**：`[[sfx:gunshot]]`（左轮/霰弹射击）、`[[sfx:revolver_cock]]`（拨开击锤对峙）、`[[sfx:thompson_burst]]`（警局窗外连串撕布枪响）、`[[sfx:explosion]]`（雷管爆炸）、`[[sfx:cough]]`（德的士咳血）、`[[sfx:door]]`（踹门/开锁）、`[[sfx:heartbeat]]` / `[[sfx:sanity_drop]]`。
- **环境音铺底**：`[[amb:desert_wind]]`、`[[amb:campfire]]`、`[[amb:mine_drip]]`、`[[amb:tinnitus]]`（贴合原著“脑子里放了一只蝉”的耳鸣通感！）。
- **立绘与 CG 节奏**：NPC 关键对话用 `[[show:npc_bt_xxx:left|center|right]]` 与 `[[hide:all]]`；3 处核心奇观配 `[[fade:black]]` + `[[wait:0.6]]` + `[[cg:bt_cg_xxx]]` + `[[flash:white|red]]` + `[[shake:strong]]`；4 处里篇碎片配 `[[fade:black]]` + `[[title:里篇·……]]`。

---

## 六、94 个场景完整拓扑与节点规划

> 注：所有编号均唯一，所有 `to`、`fail`、`push_fail`、`great.to`、`combat.{win,lose,flee}`、`expire_scene` 均严格闭合指向表中已定义场景。

### 序幕与第一幕：悬赏与两辆黑车（`bt_01`–`bt_22`，共 22 场景）

| # | 场景 ID | 标题与核心剧情（含原著衔接） | 底图 / 演出 | 检定 / 替代 / 机制 | 出口拓扑 |
| --- | --- | --- | --- | --- | --- |
| 1 | `bt_01_bounty_crowd` | **公牛镇告示板**：原著开篇「全州人均收入最高」「带箱子来装自己走」；告示板天价美钞无人敢揭 | `bt_town_board` / `[[bgm:western_theme]][[amb:desert_wind]][[show:npc_bt_martha:left]]` | 入口场景；开启随机事件池 | `bt_02_miner_hand`（侦查找矿工）, `bt_03_atalans_entrance`（直接观望街口） |
| 2 | `bt_02_miner_hand` | **洗不掉黑灰的手**：原著递烟搭话，“以铁血和没人性闻名”；看矿工指警局的手 | `bt_town_board` / `[[show:npc_bt_martha:left]]` | `spot_hidden`（替：`observe`），`great` 追加察觉鞋底磨穿与低肩劳损；接 `psychology`（替：`resolve`/`fast_talk`） | 成功→`bt_03_atalans_entrance`（获线索「矿工对警长控抖的真切恐惧」）；失败→`bt_03_atalans_entrance`（只觉矿工抱怨） |
| 3 | `bt_03_atalans_entrance` | **我来接**：亚托兰斯被赌场扔出，蹭破手背、圆顶帽配黑皮衣踩泥穿过人群进警局；玛莎按灭烟头「该死」 | `bt_town_board` / `[[show:npc_bt_atalans:right]][[wait:0.5]]` | 推进叙事，`[[hide:all]]` | `bt_04_party_pact` |
| 4 | `bt_04_party_pact` | **街头结伴**：遇橙发柱拐混搭装卢卡斯与捏湿手帕埃莉诺；接委托结伙；玛莎笔记写下 `3. 警长、亚托兰斯、矿工` | `bt_town_board` / `[[show:npc_bt_lucas:left]][[show:npc_bt_eleanor:right]]` | 信任微调（`eleanor +1`） | `bt_05_station_threshold` |
| 5 | `bt_05_station_threshold` | **战时指挥室的气压**：双开木门铜把手发亮，踏入警局空气一沉 | `bt_sheriff_office` / `[[bgm:investigation_tense]][[sfx:door]]` | `listen`（替：`observe` / `spot_hidden`），`pushable: true`, `push_fail: bt_08_deputies_slip`, `great` 直接解锁两层声音 | 成功→`bt_06_ford_gunfire`；失败→`bt_07_old_deputies` |
| 6 | `bt_06_ford_gunfire` | **撕开厚布的声音**：先是福特发动机，随后清一色汤姆逊连续扫射；埃莉诺紧抱皮包听见惊恐短叫与金属落地声 | `bt_sheriff_office` / `[[sfx:thompson_burst]][[shake]]` | 自动收线索「警局听见连串纯正的汤姆逊扫射」；`sanity_loss: [1,2]` | `bt_07_old_deputies` |
| 7 | `bt_07_old_deputies` | **铁皮饭盒与旧左轮**：两个白发老警扣着磨损警服吃午饭调侃美女；埃莉诺软语套话，玛莎顺手扫桌与地图 | `bt_sheriff_office` / `[[show:npc_bt_eleanor:left]]` | 选项A：`fast_talk`（替：`persuade`/`charm`/`intimidate`），`push_fail: bt_08_deputies_slip`；选项B：`spot_hidden` 扫视地图与桌面 | A成功→`bt_09_station_desk`；B成功→`bt_09_station_desk`；失败→`bt_11_atalans_bow` |
| 8 | `bt_08_deputies_slip` | **老滑头的冷嘲**（`push_fail`）：强套话失手，老警合上饭盒装聋作哑，耗掉 15 分钟并降信任 | `bt_sheriff_office` / `[[sfx:ui_close]]` | `sanity_loss: [1,2]`，浪费 15 分钟 | `bt_11_atalans_bow` |
| 9 | `bt_09_station_desk` | **红圈与打字机名单**：发现西北废弃矿区红圈、一叠女性死亡打字机名单、有裂纹的玻璃与一铁一木双门 | `bt_sheriff_office` / `[[sfx:clue]]` | 获线索「警局红圈矿图与全女性死亡打字机名单」；选项可潜窥半扇铁门缝（开启里线碎片1） | `bt_10_inner_ledger`（侦查铁门缝）或 `bt_11_atalans_bow` |
| 10 | `bt_10_inner_ledger` | **【里线碎片 1 · 禁止尸检条】**：趁老警回头，从木门边废纸篓抽出一张揉皱的便条——矿业公司印章写着「严禁入殓前剖验，余款走夜间账」 | `bt_sheriff_office` / `[[fade:black]][[title:里篇·未寄出的禁令]][[wait:0.8]]` | 获里线线索「公司严禁对女性死者作尸检的密条」 | `bt_11_atalans_bow` |
| 11 | `bt_11_atalans_bow` | **骑士礼**：木门开，亚托兰斯摘圆顶帽行熟练骑士礼；玛莎暗忖她从戏剧班跑出来；`psychology` 识破她纯粹来找乐子 | `bt_sheriff_office` / `[[show:npc_bt_atalans:right]]` | `psychology`（替：`resolve` / `insight(int)`），`great` 看穿其袖口暗藏的高阶裁缝纹样 | `bt_12_sheriff_office` |
| 12 | `bt_12_sheriff_office` | **那位大人**：素色无徽外套、整齐胡须、低悬左轮的警长。「活要见人死要见尸」「瓦斯泄露三四年」「统一剥离器官」；拒借防弹衣与头盔：「贯穿伤起码痛快」 | `bt_sheriff_office` / `[[show:npc_bt_sheriff:center]][[sfx:revolver_cock]][[wait:0.5]]` | `psychology`（替：`spot_hidden`），`fail: bt_13_sheriff_read_fail`；`intimidate`/`persuade` 索要路费预支 | `bt_14_gunshop_side`（去枪店看看）或 `bt_15_saloon_outside`（直接去酒馆） |
| 13 | `bt_13_sheriff_read_fail` | **折纸不抖的手**：警长把名单折得棱角分明，指尖纹丝不动，你反而被他的冷视线逼退半步 | `bt_sheriff_office` / `[[show:npc_bt_sheriff:center]]` | 失先机，`sheriff` 警惕上升 | `bt_14_gunshop_side` 或 `bt_15_saloon_outside` |
| 14 | `bt_14_gunshop_side` | **镇口枪店补给**：花点小钱或凭口径眼力讨价还价，可拿下 `kerosene_lantern`（防风煤油提灯）或检视 `.45` 弹药（时间限定 `before: "11:00"`） | `bt_town_board` / `[[sfx:revolver_cock]]` | `fast_talk` / `mechanical_repair` 免费或折价拿提灯（`take: kerosene_lantern`） | `bt_15_saloon_outside` |
| 15 | `bt_15_saloon_outside` | **上午十点·两辆黑车**：雾散半边，酒吧门口停着两辆漆面崭新、轮胎连泥都没有的黑轿车；壮汉被打得鼻下通红滚在泥里 | `bt_saloon_street` / `[[bgm:western_theme]][[show:npc_bt_lucas:left]]` | `spot_hidden`（替：`observe`）判别镇上只有矿业公司养得起两辆同款新车 | `bt_16_pig_farmer_talk` |
| 16 | `bt_16_pig_farmer_talk` | **偷猪与白领**：扶起鞋头开裂的壮汉，得知他抱怨猪被人偷了，反被嘲讽打架遭酒保单方面扔出 | `bt_saloon_street` / `[[sfx:clue]]` | `psychology`（替：`persuade` / `intimidate`）看出是他先动手但公司白领根本不用还手；获线索「酒馆门口丢猪汉遭矿业白领挑衅反被扔出」 | `bt_17_black_car_gunmen` |
| 17 | `bt_17_black_car_gunmen` | **像下班一样的枪手**：三名黑衣帽男子走出来，两人端着汤姆逊，脸上不是凶相，而是连轴转十二小时般的疲惫；乘两辆黑车离开 | `bt_saloon_street` / `[[amb:desert_wind]]` | 获线索「汤姆逊黑车枪手神情疲惫如轮班工人」 | `bt_18_saloon_inside` |
| 18 | `bt_18_saloon_inside` | **小丑与同情**：亚托兰斯径直推门；屋里同时投来「看小丑」与「同情」两种眼神。点四份三明治和水，埃莉诺油纸包好贴笔记本放好 | `bt_saloon_interior` / `[[show:npc_bt_atalans:right]][[show:npc_bt_eleanor:left]]` | `psychology`（替：`observe`）：**「这不叫落魄。这叫上瘾。」** | `bt_19_bartender_whisper`（追听酒保低语）或 `bt_20_saloon_brawl_risk`（逼问白领桌） |
| 19 | `bt_19_bartender_whisper` | **酒保的半句话**：端餐时酒保压低嗓音提醒；捕捉「西北铁轨夜里运货，别撞上白领车队」 | `bt_saloon_interior` / `[[sfx:clue]]` | `listen`（替：`fast_talk`/`charm`），`pushable: true`, `push_fail: bt_20_saloon_brawl_risk`, `great` 拿酒保塞来的矿区捷径草图 | `bt_21_saloon_aftermath` |
| 20 | `bt_20_saloon_brawl_risk` | **酒馆擦枪走火**（`combat 1`）：公司白领带的醉醺醺打手借酒劲掀桌 | `bt_saloon_interior` / `[[bgm:danger]][[shake]]` | **Combat 1**：`矿业公司醉酒帮闲` (`hp: 9, brawl: 40, dodge: 25, damage: "1d4"`)，或 `intimidate` / 鸣枪威慑脱身 | `win/flee`→`bt_21_saloon_aftermath`；`lose`→受伤扣血后被亚托兰斯拖出→`bt_21_saloon_aftermath` |
| 21 | `bt_21_saloon_aftermath` | **干粮入包与赌局传闻**：整理三明治与笔记本，众人商议去镇西荒原的猎人比赛打探线索 | `bt_saloon_interior` / `[[hide:all]]` | 检查携带，转场西部荒原 | `bt_22_town_exit_road` |
| 22 | `bt_22_town_exit_road` | **出镇向西的风**：穿过贫瘠灰土与铁路道岔，路边出现指向西郊荒原猎场的木牌 | `bt_town_dusk` / `[[amb:desert_wind]][[fade:black]][[wait:0.4]]` | 随机事件节点（`event: true`） | `bt_23_wasteland_sign` |

### 第二幕：荒原猎人赛与篝火错影（`bt_23`–`bt_41`，共 19 场景）

| # | 场景 ID | 标题与核心剧情（含原著衔接） | 底图 / 演出 | 检定 / 替代 / 机制 | 出口拓扑 |
| --- | --- | --- | --- | --- | --- |
| 23 | `bt_23_wasteland_sign` | **猎人比赛营地**：大帐篷、十几匹马、两辆卡车、一群猎犬。所有人都在忙，唯有角落一人仰头看天 | `bt_wasteland_camp` / `[[bgm:western_theme]][[amb:desert_wind]]` | `spot_hidden`（替：`observe`）锁定紫眼神秘人 | 成功→`bt_24_stranger_sighting`；失败→`bt_29_contest_register`（先去报名后再撞见） |
| 24 | `bt_24_stranger_sighting` | **仰望天空的紫眼人**：斗篷面罩、非制式长枪，哼着 `Only you~` 和外语短调；玛莎递烟过去 | `bt_wasteland_camp` / `[[show:npc_bt_cke:right]]` | 触发神秘人初次交涉 | `bt_25_stranger_smoke` |
| 25 | `bt_25_stranger_smoke` | **摩托与版权**：面罩后露出反光紫眸：「去寻找属于我的摩托…写摩托日记还不会被追讨版权」 | `bt_wasteland_camp` / `[[show:npc_bt_cke:right]]` | `psychology`（替：`occult`/`reason`）——像两面镜子什么也读不出；笔记记下 `摩托。版权。？` | `bt_26_atalans_clash` |
| 26 | `bt_26_atalans_clash` | **老油画与游侠互撕**：亚托兰斯走来表情瞬间裂开，两人用夹枪带棒的暗语互呛，随后凑近耳语 | `bt_wasteland_camp` / `[[show:npc_bt_atalans:left]][[show:npc_bt_cke:right]]` | `listen`（替：`stealth`/`spot_hidden` 读唇），`pushable: true`, `push_fail: bt_28_eavesdrop_caught` | 成功→`bt_27_secret_whisper`；失败→`bt_28_eavesdrop_caught` |
| 27 | `bt_27_secret_whisper` | **未来的时间线**：偷听到「只要用枪在天上开一枪你和家人都灰飞烟灭」「你的儿女在未来时间线霸占了我家人的东西」；神秘人正式入队 | `bt_wasteland_camp` / `[[sfx:clue]][[sanity_loss: [1,2]]]` | 获里线核心线索「C柯与亚托兰斯存在跨越时间线的家族宿怨」 | `bt_29_contest_register` |
| 28 | `bt_28_eavesdrop_caught` | **镜面冷视**（`push_fail`）：风向突转被神秘人察觉，紫眼高光直刺耳膜带来短暂眩晕；仅知两人旧识但失细节 | `bt_wasteland_camp` / `[[flash:white]][[sfx:sanity_drop]]` | `sanity_loss: [2,3]` | `bt_29_contest_register` |
| 29 | `bt_29_contest_register` | **遮阳伞报名处**：体面登记员解释赛制——猎红鸟、固定靶（紧接午后赛程以赶在日落前猎郊狼）、猎郊狼；奖品牛马猪，打的猎物全做今晚晚餐 | `bt_wasteland_camp` / `[[hide:all]]` | `persuade`/`fast_talk` 获准女士与外乡人同场参赛并套出矿区贫瘠生计 | `bt_30_bird_hunt` |
| 30 | `bt_30_bird_hunt` | **笼中的鲜红之鸟**：哨响五分钟后枪声四起；站定不动的稳健枪法与观察神秘人开火 | `bt_wasteland_camp` / `[[sfx:gunshot]][[wait:0.3]][[sfx:gunshot]]` | 选项A：`firearms` 猎鸟（`great: bt_31_bird_hit_great`）；选项B：`spot_hidden` 专盯神秘人瞄准（替：`observe`） | 成功→`bt_31_bird_hit_great`；失败→`bt_32_bird_miss` |
| 31 | `bt_31_bird_hit_great` | **通向另一个世界的眼睛**：看清神秘人瞄准时紫眼持续规律闪烁、枪口极微调、后坐力大得离谱；卢卡斯低问「这是当代枪支能做的吗」 | `bt_wasteland_camp` / `[[sfx:clue]]` | 获线索「神秘人的异界机械眼与超时代后坐力步枪」；`eleanor`/`lucas` 声望微升 | `bt_33_target_duel` |
| 32 | `bt_32_bird_miss` | **偏飞的红羽**：铅弹擦过羽毛没能入围前列，众人略带懊恼转向固定靶项目扳回一城 | `bt_wasteland_camp` / `[[sfx:roll_fail]]` | 无线索直接顺延 | `bt_33_target_duel` |
| 33 | `bt_33_target_duel` | **下午固定靶与卡壳排障**：霰弹干净利落，轮到手枪却突然卡壳！拐杖/脚下打滑 | `bt_wasteland_camp` / `[[sfx:revolver_cock]][[shake]]` | `mechanical_repair`（替：`int` 灵感 / `agility` / `firearms`），`pushable: true`, `push_fail: bt_35_target_mishap` | 成功→`bt_34_gun_wives`；失败→`bt_35_target_mishap` |
| 34 | `bt_34_gun_wives` | **大老婆与小老婆**：三下五除二卸弹匣拨动枪机打完拿第三名！收获牛与香肠；卢卡斯淡定解释「每一把枪都是老婆，新买的是小老婆」 | `bt_wasteland_camp` / `[[sfx:gunshot]]` | 获好感/士气回升（`sanity +1`），香肠充作口粮 | `bt_36_coyote_dusk` |
| 35 | `bt_35_target_mishap` | **枪膛炸烟**（`push_fail`）：强抠卡住的套筒夹伤指节，成绩落空 | `bt_wasteland_camp` / `[[sfx:hurt]]` | `damage: [1,2]` | `bt_36_coyote_dusk` |
| 36 | `bt_36_coyote_dusk` | **傍晚草丛猎郊狼**：天色很快暗透，汽灯在远处帐篷晃动；耐住露水冰冷伏草判断狼径 | `bt_wasteland_camp` / `[[amb:desert_wind]][[bgm:eerie]]` | `con` 耐寒（替：`track`/`int`/`firearms`），`great` 一枪毙狼赢得猎手圈敬畏 | 成功→`bt_38_campfire_feast`；失败→`bt_37_coyote_cold_fail` |
| 37 | `bt_37_coyote_cold_fail` | **寒露蚀骨**：没摸清狼道被暗草割伤并冻透腿脚，空手回营 | `bt_wasteland_camp` / `[[sfx:hurt]]` | `damage: [1,2]` | `bt_38_campfire_feast` |
| 38 | `bt_38_campfire_feast` | **篝火与叉菜大战**：狼皮摊木架风吹微晃；「感谢主的恩赐，也感谢小卢的好枪法」。对面亚托兰斯和神秘人客气叉菜到滚进草丛互踹，最后一只扬起的手停在半空落下 | `bt_wasteland_camp` / `[[amb:campfire]][[show:npc_bt_atalans:left]][[show:npc_bt_cke:right]]` | `occult` 观察异常（替：`spot_hidden`/`psychology`） | 成功→`bt_39_shadow_mismatch`；失败→`bt_41_camp_night_watch` |
| 39 | `bt_39_shadow_mismatch` | **火光里对不上的双影**：**关键CG**——人往左影子往右，人抬手影子在缩，错位一两秒才重新合上！玛莎点烟记下 `火。影子。对不上。` | `bt_cg_campfire_shadows` / `[[cg:bt_cg_campfire_shadows]][[flash:white]][[sfx:sanity_drop]]` | `sanity_loss: [2,3]`；获关键线索「篝火火光下C柯与亚托兰斯的影子短暂错位」；可选择趁夜深单独追问亚托兰斯 | `bt_40_inner_shadow`（追问里线）或 `bt_41_camp_night_watch` |
| 40 | `bt_40_inner_shadow` | **【里线碎片 2 · 节点警示】**：篝火余烬边，亚托兰斯与C柯半分钟私语被破译：公牛镇西北矿底正开着一个不该属于此世的“节点”，他们彼此牵制却都盯着它 | `bt_cg_campfire_shadows` / `[[fade:black]][[title:里篇·错位之影]][[wait:0.8]][[bgm:eerie]]` | `atalans +1`, `cke +1`；加深时空暗线理解 | `bt_41_camp_night_watch` |
| 41 | `bt_41_camp_night_watch` | **入夜动身赴矿区**：整好枪械与干粮，黑车换防风声正逼近矿工居所——必须在日落后的夜间封锁彻底收紧前潜入木屋区 | `bt_wasteland_camp` / `[[hide:all]][[bgm:investigation_tense]]` | 选项 **触发 `start_task: "task_wasteland_lockdown"`**（deadline 21:30） | `bt_42_mine_surface` |

### 第三幕：矿区血沫与白骨生肉（`bt_42`–`bt_55`，共 14 场景）

| # | 场景 ID | 标题与核心剧情（含原著衔接） | 底图 / 演出 | 检定 / 替代 / 机制 | 出口拓扑 |
| --- | --- | --- | --- | --- | --- |
| 42 | `bt_42_mine_surface` | **无声合唱的矿车**：工人灰头土脸一言不发整齐推车；铁轨边全是踩进土里的弹壳与带泡沫的内伤血迹 | `bt_mine_quarters` / `[[amb:mine_drip]][[sfx:clue]]` | `spot_hidden`（替：`medicine` 辨内伤血沫），获线索「矿区铁轨旁的大量弹壳与咳血泡沫」 | `bt_43_company_guard` |
| 43 | `bt_43_company_guard` | **公司安保与大脑过载**：制服安保提警棍要证件；卢卡斯体面衣服在此无用（信用失败），或由神秘人上前吐出极快极轻的异星音节让安保瞳孔散开倒地晕厥 | `bt_mine_quarters` / `[[show:npc_bt_cke:right]]` | 选项A：`fast_talk` / `persuade` / `stealth` 过关；选项B：请神秘人出手（零冲突但消耗信任/引动异感）；失败→`bt_44_guard_clash` | A/B成功→`bt_45_quarters_row`；失败→`bt_44_guard_clash` |
| 44 | `bt_44_guard_clash` | **铁轨边的警棍冲突**（`combat 2`）：安保吹响铜哨抡棍扑来 | `bt_mine_quarters` / `[[bgm:danger]][[shake]]` | **Combat 2**：`矿业公司安保` (`hp: 11, brawl: 50, dodge: 35, damage: "1d6"`)，可用 `stealth`/`dodge` 甩脱 | `win/flee`→`bt_45_quarters_row`（多耗 15 分钟）；`lose`→受伤拖延进 `bt_45_quarters_row` |
| 45 | `bt_45_quarters_row` | **木板房里的深咳**：逐间排查工人窝棚，其中一间窗外钉死木板条，门挂着锁，门缝里传出弓起脊背掏心肺般的咳声 | `bt_mine_quarters` / `[[sfx:cough]]` | `listen`（替：`observe`）锁定木屋 | `bt_46_cabin_lock` |
| 46 | `bt_46_cabin_lock` | **两根断铁丝与四颗螺栓**：玛莎撬锁铁丝可能当场崩断；卢卡斯亮出机械维修，掏靴筒小刀悄无声息卸掉四颗螺栓；亚托兰斯低声提醒当心传染 | `bt_mine_quarters` / `[[sfx:door]]` | `mechanical_repair`（替：`locksmith` / `str` 强撬），`pushable: true`, `push_fail: bt_47_lock_jam_fail`, `great` 零声响秒拆门锁省 5 分钟 | 成功→`bt_48_cabin_inside`；失败→`bt_47_lock_jam_fail` |
| 47 | `bt_47_lock_jam_fail` | **门锁崩断**（`push_fail`）：铁丝卡死锁芯不得不硬撞木框，惊动外围巡哨耽搁宝贵时间 | `bt_mine_quarters` / `[[sfx:hurt]]` | `damage: [1,2]`，额外耗时 15 分钟 | `bt_48_cabin_inside` |
| 48 | `bt_48_cabin_inside` | **发甜的干布味**：门开无药，只有床板、铁皮桶、干糊碗底、烧完灯芯的煤油灯和满玻璃手印；灰脸红眼矿工咳血道「你真以为我看得起病？」 | `bt_quarantine_cabin` / `[[sfx:cough]][[show:npc_bt_eleanor:left]]` | 搜屋得空药瓶；递 5 美元或用 `first_aid`/`medicine` 缓咳问话 | `bt_49_miner_testimony` |
| 49 | `bt_49_miner_testimony` | **枪声不是屠杀，是喇叭**：得知罢工讨薪时车队端汤姆逊“哒哒哒”朝天连扫吓散所有人；玛莎霎时贯通警局听见的单调连射真相！问出西北路牌矿坑 | `bt_quarantine_cabin` / `[[sfx:clue]]` | 获线索「矿工德的士证实车队对着半空扫射威慑」+ 可立即执行推论 `ded_loudspeaker` | `bt_50_cke_miracle` |
| 50 | `bt_50_cke_miracle` | **白骨生肉与「叫姐妹」**：**关键CG**——神秘人抽出装黑消音器的 1911 压入黑纹子弹抵胸清空弹匣；矿工瞬化白骨再重长血管肌肤痊愈！摘下面罩露出女人面孔：**「我叫 C柯。」** | `bt_cg_bone_regrowth` / `[[cg:bt_cg_bone_regrowth]][[sfx:gunshot]][[flash:white]][[shake:strong]][[show:npc_bt_cke:center]]` | `sanity_loss: [3,5]`；获线索「C柯的黑纹消音弹能让死者白骨生肉」；`pow` 稳住心神 | `bt_51_spatial_tear` |
| 51 | `bt_51_spatial_tear` | **无头裂隙**：「完事之后，我会把你送去一个完全的地方。」C柯抬手像在布上抠了个洞把头伸进去，众目睽睽看见无头完整身躯，无血 | `bt_quarantine_cabin` / `[[show:npc_bt_cke:center]][[sfx:sanity_drop]]` | `sanity_loss: [1,3]`；获线索「C柯能在空中抠开无血的异空间孔洞」 | `bt_52_detaxis_joins` |
| 52 | `bt_52_detaxis_joins` | **向导德的士入伙**：**完成 `task_wasteland_lockdown`**。矿工拿起煤油灯和矿镐，说「我叫德的士」，答应领路进西北废弃矿坑 | `bt_quarantine_cabin` / `[[hide:all]]` | `complete_task: "task_wasteland_lockdown"`；可拿取屋内备用提灯或工具 | `bt_54_inner_rehearsal`（切入里线）或 `bt_55_mine_trail_prep` |
| 53 | `bt_53_lockdown_breach` | **限时到期·黑车合围**（`expire_scene`）：21:30 公司黑车队杀到封锁木屋！C柯强行拔枪压制扫射掩护，众人抢救出带伤矿工逃向西北坡道 | `bt_mine_quarters` / `[[bgm:danger]][[sfx:thompson_burst]][[shake]]` | `damage: [2,3]`；虽保住德的士但惊动公司，警长末端埋伏更严密 | `bt_55_mine_trail_prep` |
| 54 | `bt_54_inner_rehearsal` | **【里线碎片 3 · 黑车换班账】**：封锁线外，矿业会计对黑衣枪手低声吩咐「今夜猪圈那批货送完，把第四号门外新锁芯再紧一圈——长官说明天要收网」 | `bt_saloon_street` / `[[fade:black]][[title:里篇·封锁线外]][[wait:0.8]]` | 强化公司与警长合谋证据链 | `bt_55_mine_trail_prep` |
| 55 | `bt_55_mine_trail_prep` | **西北路牌与新加固木柱**：入洞前整理三明治干粮、武器、护甲与提灯；注意到废矿口竟用没泡黑的新粗木和铁丝临时加固过 | `bt_mine_entrance` / `[[bgm:dread]][[amb:mine_drip]]` | 战备整装节点（可用随身装备/医疗） | `bt_56_mine_mouth` |

### 第四幕：越走越深与七尸排练场（`bt_56`–`bt_76`，共 21 场景）

| # | 场景 ID | 标题与核心剧情（含原著衔接） | 底图 / 演出 | 检定 / 替代 / 机制 | 出口拓扑 |
| --- | --- | --- | --- | --- | --- |
| 56 | `bt_56_mine_mouth` | **「先听。」** 洞口风带潮湿铁锈味，底下叠着无数人极低语声——「一长，两短。停。」七遍分毫不差，然后突然变近，指甲挠玻璃声响起 | `bt_mine_entrance` / `[[amb:tinnitus]][[sfx:sanity_drop]]` | `listen`（替：`observe`），接 `occult`（替：`reason`） | `bt_57_first_echo_san` |
| 57 | `bt_57_first_echo_san` | **「它不是要杀你。它是在等你回答。」** 耳里响起蝉鸣，洞口形状塌成既非圆也非方的异形；强闭眼才恢复，手却插进口袋握紧左轮枪柄 | `bt_mine_entrance` / `[[flash:red]][[shake:strong]][[amb:tinnitus]]` | `sanity`（失败 `SAN -5`）+ `pow` 强撑（替：`resolve`），`push_fail: bt_58_tunnel_240_steps`（带临时眩晕） | `bt_58_tunnel_240_steps` |
| 58 | `bt_58_tunnel_240_steps` | **永远不变小的洞口光**：生锈铁轨、像皮肤淤青的黑霉斑；玛莎数完一百二十步再数一百二十步，德的士仍在前面五步，洞口亮光寸步未缩 | `bt_mine_entrance` / `[[amb:mine_drip]][[sfx:sanity_drop]]` | `sanity_loss: [1,2]`；获空间异常体验 | `bt_59_blood_miner_cap` |
| 59 | `bt_59_blood_miner_cap` | **浸透暗红的矿工帽**：拐角拾起半圆血帽，背面不是交叉镐锤，而是**一个圆，里面有三条线从一点向外**；埃莉诺干呕，众人硬辨不出古籍出处 | `bt_mine_entrance` / `[[sfx:clue]]` | `spot_hidden` 找帽；`history`/`occult`（替：`library_use`/`int`，`great` 认出非地球矿区符号） | `bt_60_sketch_distort` |
| 60 | `bt_60_sketch_distort` | **画不圆的印记**：掏出笔记本临摹圆内三线——画了两遍全是椭圆，三条线怎么都对不上角度；强行合上本子 | `bt_mine_entrance` / `[[sfx:sanity_drop]]` | `sanity_loss: [1,2]`；获核心线索「无论怎么画都歪斜的三线圆环与骨粉阵型」（与骨粉共振） | `bt_61_three_way_fork` |
| 61 | `bt_61_three_way_fork` | **三岔路口**：左有水声清新气与极轻小动静；中路是没有任何东西能发声的死寂；右路岩壁有火烧印、挂着一盏有手印的熄灭油灯 | `bt_mine_fork` / `[[amb:mine_drip]]` | `listen`（替：`spot_hidden`/`track`，`great` 同时听出左边微响与右边火痕） | `bt_62_cave_in_collapse` |
| 62 | `bt_62_cave_in_collapse` | **轰隆断后路**：一声巨响碎石砸落，来路彻底封死；埃莉诺颤声「我害怕了」 | `bt_mine_fork` / `[[sfx:explosion]][[shake:strong]]` | 强迫单向前探，三岔口枢纽（左探猪圈/中探虚空/右点油灯） | `bt_63_left_pigpen_tunnel` / `bt_65_middle_void_trap` / `bt_66_right_lantern_light` |
| 63 | `bt_63_left_pigpen_tunnel` | **凿出猪圈亮光**：德的士挥矿镐凿大窄口 20 分钟；扑面迎来粪便味与猪叫，木栅栏外正是一群猪！玛莎立刻想起酒馆门口那个丢猪汉 | `bt_mine_fork` / `[[sfx:clue]]` | 解锁猪圈逃生口知识 | `bt_64_pigpen_evidence` |
| 64 | `bt_64_pigpen_evidence` | **猪圈边的轮胎印与麻袋**：在洞口边缘细查，找到黑车轮胎压印与染血粗麻袋——矿业公司偷猪并借暗道掩护往矿里送活物！可先回岔口探索或记下逃生暗路 | `bt_mine_fork` / `[[sfx:clue]]` | `track`（替：`spot_hidden`），获线索「矿洞左岔凿穿后直通堆满黑车胎痕的猪圈」；可直接触发 `ded_pigpen_supply` 推论 | 回主线→`bt_66_right_lantern_light` |
| 65 | `bt_65_middle_void_trap` | **吞声的中路**：贸然踏入「没有任何东西能发声」的死路，手电光仿佛被吸干、耳膜剧痛差点失声（可选试探支线） | `bt_mine_fork` / `[[bgm:none]][[amb:tinnitus]][[flash:black]]` | `pow`（替：`dodge`/`navigate`）退回岔口，`push_fail` 跌伤掉 SAN | 返回→`bt_66_right_lantern_light` |
| 66 | `bt_66_right_lantern_light` | **点亮逃命的油灯**：玛莎划火柴点亮挂在右岔口的旧油灯「方便一会儿跑路」；脚下铁轨突然滑得不像机油 | `bt_mine_fork` / `[[bgm:dread]][[amb:mine_drip]]` | 进入吊尸区 | `bt_67_seven_corpses` |
| 67 | `bt_67_seven_corpses` | **七具倒吊的羊皮纸**：抬头照见七具抽干血、倒吊横梁的尸体，脂肪滴落铁轨；七种姿势——最后第七具双手死死捂住耳朵！C柯冷言「越恶心，就越接近他」 | `bt_mine_fork` / `[[flash:red]][[sfx:heartbeat]][[sfx:sanity_drop]]` | `sanity_loss: [2,4]`；获线索「七具倒吊尸体的油脂正润滑着矿洞主轨道」 | `bt_68_four_doors_hall` |
| 68 | `bt_68_four_doors_hall` | **四扇门前**：三扇弥漫浓血味，一扇半点活气也不透；「让 C柯去踹门，她不怕死」；C柯一脚把门踢断成两半 | `bt_rehearsal_rooms` / `[[sfx:door]][[shake]]` | `listen` 辨室门；推动入室清剿 | `bt_69_door4_skull_powder` |
| 69 | `bt_69_door4_skull_powder` | **骨粉三线与贪吃鬼**：亚托兰斯贴墙压低枪口进屋，天花板掉下一具骷髅嘴对嘴砸她脸上！她一拳震成白粉落地竟排成「圆内三线」；血字：`钥匙被贪吃鬼吃了` | `bt_rehearsal_rooms` / `[[show:npc_bt_atalans:right]][[sfx:clue]]` | `spot_hidden` 碰触骨粉即散落袖口；获线索「骨粉落地自动聚成三线圆环与血字提示」 | `bt_70_room1_birthday` |
| 70 | `bt_70_room1_birthday` | **没有寿星的生日派对**：五具尸体围坐桌旁，中央堆着由五具尸体缺失器官拼成的蛋糕；玛莎毛骨悚然：谁是寿星？ | `bt_rehearsal_rooms` / `[[sfx:sanity_drop]]` | `medicine`（替：`reason`/`spot_hidden`）核验切口手法一致，获线索「四门房间内摆设生日器官蛋糕却无寿星座位」 | `bt_71_room2_steak_key` |
| 71 | `bt_71_room2_steak_key` | **丝绸礼服与腹中钥匙**：腐烂女尸戴戒指举刀叉作切牛排状；C柯走近伸手从她肚腹里掏出油纸包着的钥匙！ | `bt_rehearsal_rooms` / `[[show:npc_bt_cke:left]]` | 获得道具/线索「从切牛排女尸腹中掏出的油纸钥匙」 | `bt_72_room3_singer` |
| 72 | `bt_72_room3_singer` | **「有人在练习怎么当一个正常人。」** 唱歌的女尸与听歌的老妇人旁观；玛莎豁然开朗又恨不得自己没看懂——这些不是摆设，是排练！ | `bt_rehearsal_rooms` / `[[flash:red]][[sfx:sanity_drop]]` | `sanity_loss: [2,4]`；解锁 `ded_rehearsal_purpose` 推论 | `bt_73_rehearsal_deduce` |
| 73 | `bt_73_rehearsal_deduce` | **排练场汇总与深呼吸**：整理线索与进行推论（可在此完成 `ded_rehearsal_purpose` / `ded_pigpen_supply` / `ded_three_line_rift`），稳定队伍直面新锁芯厚重大门 | `bt_rehearsal_rooms` / `[[hide:all]]` | 推理与休整点（可使用急救包） | `bt_74_heavy_lock_door` |
| 74 | `bt_74_heavy_lock_door` | **三颗弹子的厚重大门**：用油纸钥匙直接开门，或强手艺凭听音手感拨起弹子锁芯——「一颗，两颗，三颗。开了。」 | `bt_rehearsal_rooms` / `[[sfx:door]]` | 选项A：用钥匙直开；选项B：`locksmith`（替：`mechanical_repair` / `brawl`），`pushable: true`, `push_fail: bt_75_door_breach_hurt`, `great` 不惊动巷底哨影 | 成功→`bt_76_inner_rift_echo` 或 `bt_77_runaway_cart_dodge`；失败→`bt_75_door_breach_hurt` |
| 75 | `bt_75_door_breach_hurt` | **锁簧反震**（`push_fail`）：强撬崩断金属片割伤手掌且响声震透主巷，巷底早有准备 | `bt_rehearsal_rooms` / `[[sfx:hurt]]` | `damage: [1,2]` | `bt_77_runaway_cart_dodge` |
| 76 | `bt_76_inner_rift_echo` | **【里线碎片 4 · 镜中学习者】**：门后粉尘飘浮的一瞬，从三线缺口透出令人齿冷的回放——黑暗中的模仿者正笨拙地对着空洞穿上斗篷、戴上面罩、学着人弯腰鞠躬 | `bt_rehearsal_rooms` / `[[fade:black]][[title:里篇·无面学徒]][[wait:0.8]][[sfx:sanity_drop]]` | 提前看穿「第二个斗篷人」乃时空拟态造物；`sanity_loss: [1,2]` | `bt_77_runaway_cart_dodge` |

### 第五幕：主巷道矿车死斗与终局（`bt_77`–`bt_94`，共 18 场景含 8 大结局）

| # | 场景 ID | 标题与核心剧情（含原著衔接） | 底图 / 演出 | 检定 / 替代 / 机制 | 出口拓扑 |
| --- | --- | --- | --- | --- | --- |
| 77 | `bt_77_runaway_cart_dodge` | **失控空矿车**：走出三十步，斜坡高处传来嘎吱滚响！「矿车。躲！」扑向大门后，金属撞金属震落碎石十秒才歇 | `bt_main_haulage` / `[[bgm:danger]][[shake:strong]]` | `agility`（替：`dodge`/`jump`/`str` 护住同伴），`pushable: true`, `push_fail: bt_78_cart_scrape_hurt` | 成功→`bt_79_chase_lantern_fire`；失败→`bt_78_cart_scrape_hurt` |
| 78 | `bt_78_cart_scrape_hurt` | **飞石擦骨**（`push_fail`）：慢了半拍被弹飞碎木碎石砸伤腰腿 | `bt_main_haulage` / `[[sfx:hurt]]` | `damage: [2,4]` | `bt_79_chase_lantern_fire` |
| 79 | `bt_79_chase_lantern_fire` | **打碎油灯点亮巷道**：黑影闪过挥拳扑空；看清斗篷人抓着雷管往高坡跑；举灯冲刺同时头顶子弹呼啸，击碎巷壁油灯泼油燃亮全道！ | `bt_main_haulage` / `[[sfx:gunshot]][[wait:0.2]][[sfx:gunshot]][[flash:white]]` | `spot_hidden`（替：`firearms` 射灯引燃/`track`），`great` 提前瞄准油桶压制 | `bt_80_stitched_choir_reveal` |
| 80 | `bt_80_stitched_choir_reveal` | **「向警长问好，赏金猎人们。」** 火光下站着由数条缝合手臂持步枪、半张脸更年轻而诡笑的**缝合女体**！身旁第二个**斗篷面罩人**将点燃引信的雷管塞入载有被堵嘴活女人的矿车一脚踢下，两人齐齐鞠躬！ | `bt_main_haulage` / `[[bgm:danger]][[shake]][[sfx:revolver_cock]]` | `sanity_loss: [2,4]`；选项 **触发 `start_task: "task_minecart_fuse"`**（15 分钟 3 轮极限截停） | `bt_81_climax_round1` |
| 81 | `bt_81_climax_round1` | **生死第一轮·中枪的微笑与缝合战阵**（`combat 3`）：玛莎 `.45` 命中斗篷人——**没有流血，没有踉跄，只站在原地露出「看一件有趣事情」般的笑**！卢卡斯跛腿一滑开枪偏出；必须强攻缝合女体或掩护 C柯架枪！ | `bt_main_haulage` / `[[sfx:gunshot]][[flash:red]]` | **Combat 3**：`缝合排练女体` (`hp: 16, brawl: 58, dodge: 35, damage: "1d6+2", armor: 1`)；或选 `firearms`（精准击断矿车导轮/扳道器，耗时 5 分钟）与 `brawl`/`throw` 炸燃墙边油灯逼退怪物 | `win/flee`→`bt_82_stitched_combat_win`；`lose`→被震退仍由 C柯强行补射进 `bt_83_cke_rail_shot` |
| 82 | `bt_82_stitched_combat_win` | **火墙阻敌与空出射界**：轰碎或逼退多臂缝合女体，抢回高坡射界！矿车已滑行过半，雷管引信嘶嘶作响逼近最后几寸 | `bt_main_haulage` / `[[sfx:gunshot]][[shake]]` | 完成护卫窗口，进入 C柯终结一枪（可顺手拖离伤员） | `bt_83_cke_rail_shot` |
| 83 | `bt_83_cke_rail_shot` | **蓝光熔轨**：**关键CG**——C柯架起粗得不像步枪、机匣带金属环与蓝电光的武器开出一枪！声音晚于结果到达：斜坡尽头铁轨瞬间被熔断发红，随后闷响如远钟！矿车卡轮翻出轨道撞墙停稳！ | `bt_cg_climax_rift` / `[[cg:bt_cg_climax_rift]][[flash:white]][[wait:0.4]][[sfx:explosion]]` | **`complete_task: "task_minecart_fuse"`**；获救被绑女人仍有呼吸！选择扑护同伴或直视爆光 | `bt_84_blast_three_lines` |
| 84 | `bt_84_blast_three_lines` | **没有温度的力量与那个「词」**：引信燃尽炸开！硬实冰冷的冲击波掀飞众人；半空中爆炸火光照出岩壁上巨大的**圆内三线**——贴着耳朵响起「一长，两短」，说出**一个有开头、中间、结尾的词**，正回答着你先前那句「里面有什么东西」！ | `bt_cg_climax_rift` / `[[flash:white]][[shake:strong]][[amb:tinnitus]][[sfx:sanity_drop]]` | `sanity_loss: [2,4]`；获终极线索「爆炸火光中三线符号回答了洞底之问」；支持立即完成 `ded_three_line_rift` | `bt_86_sheriff_arrival` |
| 85 | `bt_85_mine_fuse_detonation` | **限时超时·引信炸穿巷道**（`expire_scene`）：未能及时清开射界，载人矿车冲底炸响，人质遇难、碎石封堵主道，众人重伤窒息；C柯勉强拉起屏障护住半数人生路 | `bt_main_haulage` / `[[sfx:explosion]][[shake:strong]][[flash:red]]` | `damage: [4,6]`, `sanity_loss: [3,5]` | 若存活，进入绝望收尾 `bt_86_sheriff_arrival` 或直接通往败局结局 `bt_end_silence_buried` / `bt_end_rehearsal_cast` |
| 86 | `bt_86_sheriff_arrival` | **向警长算账**：耳鸣如蝉、满脸黑灰睁眼时，刺目白灯照下一群制服警员，当中的男人素衣无徽、胡须整齐——警长低头看躺在地上的众人：**「好了。钱我会给。但是不是给那么多。」**（终局抉择分水岭） | `bt_main_haulage` / `[[bgm:ending_bad]][[show:npc_bt_sheriff:center]][[wait:0.5]]` | 根据已集齐的 `deductions`、人质存活、C柯/亚托兰斯时空线与 `trust` 分流至 6 大通关结局（另 2 个为 KO/Mad 结局） | `bt_end_true_revolver` / `bt_end_novel_canon` / `bt_end_rift_departure` / `bt_end_expose_press` / `bt_end_rehearsal_cast` / `bt_end_silence_buried` |
| 87 | `bt_end_true_revolver` | **结局 1（Good）· 铁血算账与左轮诗篇**：集齐「喇叭威慑+猪圈暗道+排练场」三推论并救下人质与德的士！全员亮枪顶住局面并交出暗账名单与血衣人证，逼退警长黑枪保住足额赏金，次日州报头条撕开公牛镇矿血黑幕 | `bt_town_dusk` / `[[bgm:ending_good]][[show:npc_bt_martha:left]][[show:npc_bt_lucas:right]]` | `ending: "铁血算账与左轮诗篇"`, `tone: "good"`, `requires_all` 三项推论 + 救出人质；`choices: []` | — |
| 88 | `bt_end_novel_canon` | **结局 2（Neutral）· 少给的那半笔赏金（原著正史线）**：如原作尾声，在警长枪口下带着耳鸣灰尘起身接过被克扣一半的钞票；玛莎保住了那只差点送进当铺的怀表，离开灰土镇时仍记得那个笑着中弹的影子 | `bt_town_dusk` / `[[bgm:western_theme]][[hide:all]]` | `ending: "少给的那半笔赏金"`, `tone: "neutral"`, 默认存活可选；`choices: []` | — |
| 89 | `bt_end_rift_departure` | **结局 3（Good）· 完全之地与时空账单（里线真结局）**：集齐里线时空真相（`ded_three_line_rift` + 高信任亚托兰斯/C柯），在警长收网前随 C柯 撕开无血裂隙，携德的士与亚托兰斯踏入「完全的地方」；警长提灯赶到空洞只剩熔断红铁轨 | `bt_cg_climax_rift` / `[[bgm:ending_good]][[show:npc_bt_cke:left]][[show:npc_bt_atalans:right]]` | `ending: "完全之地与时空账单"`, `tone: "good"`, `requires` `ded_three_line_rift` + `trust`；`choices: []` | — |
| 90 | `bt_end_expose_press` | **结局 4（Good）· 穿过猪圈逃往州府**：拒收警长的封口费，趁爆炸浓烟未散携埃莉诺、德的士与获救女性从左岔猪圈暗道钻出荒原，连夜乘货车直奔州治安官公署揭发矿业公司 | `bt_town_dusk` / `[[bgm:ending_good]]` | `ending: "穿过猪圈逃往州府"`, `tone: "good"`, `requires` 猪圈暗道线索 + 救出人质；`choices: []` | — |
| 91 | `bt_end_rehearsal_cast` | **结局 5（Bad）· 新的一场排练**：巷底溃败或超时重伤被生擒；三周后，四号室亮起新油灯，餐桌旁多出两张熟悉面孔正举着银刀叉僵硬地练习切牛排、练习怎么笑 | `bt_rehearsal_rooms` / `[[bgm:ending_bad]][[fade:black]]` | `ending: "新的一场排练"`, `tone: "bad"`；`choices: []` | — |
| 92 | `bt_end_silence_buried` | **结局 6（Bad）· 封井绝音**：爆破塌方彻底掩埋主巷，侥幸逃出的人只见两辆黑车碾过灰土绝尘而去；警局告示板重新挂上空白悬赏，地底一长两短仍在敲击 | `bt_mine_entrance` / `[[bgm:ending_bad]][[amb:tinnitus]]` | `ending: "封井绝音"`, `tone: "bad"`；`choices: []` | — |
| 93 | `bt_end_ko` | **结局 7（Bad · `ko_scene`）· 贯穿伤痛快**：HP 归零；倒在被人体脂肪润得打滑的生锈铁轨上，昏迷前最后一丝念头竟然印证了警长的话——贯穿伤确实比慢慢烂在木屋里痛快些 | `bt_main_haulage` / `[[bgm:ending_bad]][[flash:red]]` | `ending: "贯穿伤痛快"`, `tone: "bad"`；`choices: []` | — |
| 94 | `bt_end_mad` | **结局 8（Bad · `mad_scene`）· 一长两短的回音**：SAN 归零；终于听懂三线圆环吐出的那个词，被水警抬出时仍在笔记最后一页一遍遍画着永远合不圆的椭圈，嘴里哼着「一长、两短」 | `bt_rehearsal_rooms` / `[[bgm:ending_bad]][[amb:tinnitus]]` | `ending: "一长两短的回音"`, `tone: "bad"`；`choices: []` | — |

---

## 七、第二阶段编写校验清单（进入 `cases/bulltown_revolver.json` 时逐项复核）

1. 运行 `python tools/validate_cases.py cases/bulltown_revolver.json`，确保 **0 ERRORS**、`SLOP_RE` **0 命中**、所有段落 `len <= 140` 消除超长段警告。
2. 复核 `bulltown_art.json` 中的 15 张场景图与 6 张 NPC 立绘均由 P-A 生成至 `art/<id>.jpg` 后，场景 `art`/`cg` 与 `portraits` 引用无缺失告警。
3. 核查音频资产：`western_theme.ogg`（`audio/music/`）与 `gunshot.ogg`、`revolver_cock.ogg`、`thompson_burst.ogg`、`explosion.ogg`、`cough.ogg`、`door.ogg`、`desert_wind.ogg`、`campfire.ogg`、`mine_drip.ogg`、`tinnitus.ogg`（`audio/sfx/`）若尚未入库，需同步补全或告知音频组生成。
4. 运行无头通关测试路径覆盖：确保玛莎与卢卡斯两位调查员均能打通 `good`/`neutral`/`bad` 与超时触发路线，绝无死锁或不可达节点。
