# 潮痕档案内容格式

TXT、Markdown 和 JSON 请保存为 UTF-8。每个纯文本文件最大 2 MiB，普通小说最多 30 万字符。Word DOCX 和 Excel XLSX 文件上限为 16 MiB。

## 普通小说

用 `# 书名` 和 `## 章节标题` 标记书名及章节。导入器也识别「第一章 章节标题」和 `Chapter 1 Title`。段落之间留空行，正文会按阅读顺序自动分页。示例见 [manuscript.txt](examples/manuscript.txt)。

DOCX 按顺序导入正文中的段落与标题。嵌入图片和排版样式保留在原始 Word 文件里。

## 分支剧本 JSON

完整可导入示例见 [episode_template.json](examples/episode_template.json)。

| 对象 | 字段及用途 |
| --- | --- |
| 剧本 | `id` 为剧本编号，`title` 为标题，`entry` 为起始场景编号，`scenes` 为场景数组。可附上 `subtitle`、`description`、`briefing`、`portraits`、调查员数组 `characters`、事件数组 `events`、`starting_sanity`（1 至 100）、`clock_start`（`"HH:MM"`）、`default_minutes`、`timeline`、`timed_tasks`、`chapter_recaps`、`loadout: true`，以及可选 `ko_scene`（生命归零时跳转场景编号）和 `mad_scene`（理智归零时跳转场景编号）。导入剧本不可占用内置案件或演练的保留编号。 |
| 场景 | `id` 为场景编号，`title` 为标题，`place` 为地点，`speaker` 为发言人，`text` 为正文。可选 `chapter`（章节标识，配合 `chapter_recaps` 生成回顾）、`cg`（全屏事件插图编号，对应 `art/<id>.jpg`）和 `time_text`（按时段追加的正文列表 `[{"before"?, "after"?, "text"}]`）。用 `art` 选择 `station`（候潮站）、`archive`（档案室）、`coast`（海岸）或 `lighthouse`（灯塔）。 |
| 场景互动 | `choices` 为选项数组。用 `clue` 给予一条线索，用 `event: true` 启用随机事件抽取。`event_pool` 可限定可抽取的事件编号。用 `sanity_loss: [最小值, 最大值]` 为首次进入设置随机理智损失，用 `ending` 命名非空结局（不可为空白串；可选 `tone`：`good` / `neutral` / `bad` 供结案评价参考）。结局的 `choices` 是空数组。`cue` 可指定随包音效编号。 |
| 选项 | `label` 为按钮文字，`to` 为目标场景编号。可用 `requires`、`requires_all`（同时要求列表中的全部线索）、`min_sanity`、`before`、`after` 设置前置条件；可用 `time_routes`（`[{"before"?, "after"?, "to"}]`）按当前时刻覆盖去向；可用 `clue` 在选项完成时给予一条线索（无 `check` 选项执行即得，有 `check` 选项仅在检定成功时获得，失败不给，且不重复授予）；可用 `check` 添加检定或 `combat` 发起对抗战斗；可用 `start_task`、`complete_task` 触发或完成 `timed_tasks`，用 `repeat_text` 定制重复调查提示。含 `check`、`deduce`、`take`、`trust`、`treat`、`combat`、`clue` 或 `once: true` 的行动在首次执行后记为已调查：在 `visible_choices()` 中仍保留于原位并附带 `"investigated": true` 与 `"repeat_hint"`（前提条件仍照常校验）；玩家可通过 `repeat_choice(index)` 按同一选项下标再次查看（不重骰、按上次实际去向进入并消耗时间，不重复给予线索/物品/信任/推论/属性奖惩，并将 `repeat_text` 或默认 `"你又仔细看了一遍，没有新的发现。"` 写入 `last_repeat_text` 与场景显示文本）。设 `repeatable: true` 则可完整重新执行；若非结局场景可用行动全部耗尽，将自动重置以防死锁。 |
| 检定 | `skill` 支持核心 5 项（`observe`、`reason`、`resolve`、`fight`、`agility`）、`sanity`、`luck`、8 项属性（`str`、`con`、`siz`、`dex`、`app`、`int`、`pow`、`edu`）与 25 项 CoC 7e 扩展技能（如 `spot_hidden`、`listen`、`library_use`、`occult`、`cthulhu_mythos`、`psychology`、`stealth`、`dodge`、`brawl`、`throw`、`firearms`、`first_aid`、`locksmith` 等）。`difficulty` 取 `regular`、`hard` 或 `extreme`；旧格式也支持 0 至 99 的整数 `dc`。`dice` 可取 −2 至 2。`fail` 为失败场景编号，成功时进入 `to`。可选 `pushable`、`push_fail`、`great: {to?, clue?, text?}`（成品级达到 `hard` 及以上时触发：覆盖去向、给予线索并追加正文），以及最多 4 项 `alternatives`（`[{skill, difficulty?/dc?, fail?, to?, minutes?, label?, great?}]`）。 |
| 装备、武器与个人行囊 | 剧本设 `field_rules: true` 显示生命与装备；自 v4.0 起所有案件均启用武器/护甲/背包栏位（`loadout_enabled() == true`，其中未设 `loadout: true` 的旧案件仍保留单手装备与 `fight_bonus` 兼容规则）。`equipment` 每项含 `id`、`name`、可选 `slot`（`weapon` / `armor` / `tool` / `medical`）、`guard`、`heal`、`charges`。武器支持 `damage`（如 `"1d4"`、`"1d6+1"`、`"1d10"`，未填时按 `fight_bonus` 推断 `0→1d3`、`≤10→1d4`、`≤20→1d6`、`>20→1d8`，徒手为 `"1d3"+DB`）、`skill`（`brawl` / `throw` / `firearms`）、`db`（默认 `true`，设 `false` 则不加伤害加值）和 `impale: true`（极难/大成功时满伤加骰）。**武器只影响伤害不影响命中**：在 `combat` 与 `loadout: true` 剧本中，`fight_bonus` 不再加入命中阈值。调查工具支持 `skill_tags`（匹配技能键列表）与 `minutes_saved`：**工具只提升结果品质与节省时间，不提高命中率**。人物自带的 `inventory`（未提供时按 `Occupations.starting_kit(occupation)` 自动生成）于开局放入独立「个人行囊」`personal_pack`，不占用剧本 `pack_slots`，并由 `ItemCatalog.lookup(name)` 自动补全属性；其中的武器可装入武器槽、护甲可穿戴、工具参与 `matching_tools(skill)`、医疗品可在 `loadout_actions()` 与战斗急救中使用。 |
| 战斗 | 选项设 `combat: {enemy: {name, hp, brawl?, dodge?, damage?, armor?}, win, lose, flee, flee_skills?}` 进入对抗战斗。玩家按武器 `skill` 对抗敌人闪避（枪械直接对命中阈值判定），并可在回合中攻击、闪避、反击、急救或用 `flee_skills` 撤离。单次受伤 `≥ floor(max_hp / 2)` 时触发重伤体质检定，失败即昏迷并进入 `lose`。 |
| 事件与时间线 | 随机事件 `events` 含 `id`、`title`、`text`，可通过 `sanity` 改变理智值、`clue` 给予线索。时间线 `timeline` 含 `[{"at": "HH:MM", "title", "text", "clue"?, "sanity"?}]`，在跨过目标时刻后触发一次（支持跨午夜）。 |
| 限时任务与调查用时 | v4.0 引入 `timed_tasks: [{id, title, minutes?, deadline?, start_scene?, expire_scene, warn_minutes?}]`（`deadline` 为 `"HH:MM"`，`warn_minutes` 默认 `15`）。无 `start_scene` 且无任何选项 `start_task` 指向该任务时开局即激活；设 `start_scene` 则进入该场景时激活；设 `start_task` 则执行该选项时激活。引擎提供 `active_tasks() -> Array[Dictionary]`（每项含 `id`、`title`、`remaining`、`deadline_text`、`warning`）。在 `remaining <= 0` 且当前不在结局场景时自动跳转至 `expire_scene`（同刻由 `complete_task` 成功完成的任务先结算完成）。含自定义 `timed_tasks` 时解除全局 `time_limit` 选项锁死；不含 `timed_tasks` 的旧剧本若设 `time_limit`，则自动合成为展示用限时任务并保留旧锁定行为。`default_minutes` 为未写 `minutes` 时的默认耗时；`max_elapsed`、`before`、`after` 与 `time_routes` 继续按时钟生效。 |
| 证人 | 剧本的 `contacts` 列出含 `id`、`name` 的证人。选项的 `trust` 对指定证人的信任加减分，`requires_trust` 设置最低分。重复选择同一地点的同一选项只记一次变化。 |
| 推论 | 在剧本的 `deductions` 数组定义 `id`、`title`、`text`、两个以上前置线索 `requires_all` 和一条独立的结论 `clue`。在选项上写 `deduce` 及对应编号。获得的结论也可以解锁其他行动。 |
| 随身物品 | `pack_slots` 设为 1 至 5。选项可用 `take` 领取、`wear` 使用一件已携带物品、`stow: true` 收回当前装备。携带和使用中的前置条件分别为 `requires_item` 与 `requires_gear`。治疗物品可设 `charges` 1 至 9。多格布包的完整例子见《病区熄灯以后》。 |
| 插画勘验 | 场景的 `inspection` 接受 2 至 4 个观察点。每项用 `title`、`text` 和 `at: [横坐标, 纵坐标]` 描述，以原图左上角为原点，坐标在 0 至 1 之间。可选 `choice` 从 0 开始索引本场景选项，按原条件执行。 |

场景和事件的编号应在各自数组中唯一。确保 `entry`、`to`、`fail`、`push_fail`、`great.to`、`ko_scene`、`mad_scene` 和 `combat` 去向均指向已定义的场景。`requires` 必须与线索文字完全一致。三种难度的成功阈值依次为基准值的全部、一半和五分之一，均向下取整。理智检定以当前理智值为基准，并同样套用 `difficulty` 或 `dc`。旧格式的阈值为「基准值 + 50 − dc」，限制在 5 至 95。百分骰结果小于或等于阈值时成功，并按规则划分成功与失败等级：大成功（01）、极难成功（≤ 阈值/5）、困难成功（≤ 阈值/2）、常规成功（≤ 阈值）、失败、大失败（100，或阈值低于 50 时 96–100）。

开局理智依 `investigator.san` → `attributes.pow` → `skills.resolve` 选取（常规剧本下限 15），并受 `min(starting_sanity, 99 - cthulhu_mythos)` 封顶。扩展技能读取顺序为 `skills_ext[key]` → `skills[fallback]` → 基础值（`dodge` 在缺少 `agility` 时取 `floor(DEX / 2)`）。非战斗、非理智、非幸运的可推动检定在普通失败后（非大失败）进入待决状态：可选择接受失败、消耗 `掷骰结果 − 阈值` 点幸运改判成功，或孤注一掷重掷一次（仅消耗随机骰一次；若再次失败则进入 `push_fail` 或 `fail`，身体技能额外承受 1–3 点防具减伤后的伤害，其余技能额外损失 1–4 点理智）。单场景或孤注一掷累计失去至少 5 点理智且理智仍大于 0 时，将按 `pow` / `resolve` 进行一次确定性意志检定：检定通过维持 1 次检定的临时疯狂，未通过则持续 2 次检定（每次检定附加 1 个惩罚骰，总修正不低于 −2）。若生命或理智降至 0 及以下，将跳转至 `ko_scene` / `mad_scene`，未设置时进入内置失败结局。

## 演出指令（v4.0）

场景正文 `text`、`time_text[].text` 与选项 `repeat_text` 支持内联演出标记 `[[cmd:args]]`（字数统计与敏感词检测会自动剔除标记本体）：

| 指令 | 参数说明 |
| --- | --- |
| `[[bgm:track]]` | 切换背景音乐曲目（支持 `stop` / `none` / `clear` 停止）。 |
| `[[sfx:id]]` | 触发一次性音效。 |
| `[[amb:id]]` | 切换环境底噪（支持 `stop` / `none` / `clear` 停止）。 |
| `[[shake]]` / `[[shake:strong]]` | 画面轻微或强烈震动。 |
| `[[flash:red\|white\|black]]` | 短促闪白、闪红或闪黑。 |
| `[[cg:id]]` | 展示全屏 CG 插图 `art/<id>.jpg`（支持 `none` / `clear` / `hide` 收起）。 |
| `[[show:id:left\|center\|right]]` | 在左/中/右位置展示角色立绘 `art/<id>.jpg`。 |
| `[[hide:id\|all]]` | 收起指定立绘或全部立绘。 |
| `[[wait:seconds]]` | 正数秒停顿节奏。 |
| `[[fade:black]]` | 黑场转场。 |
| `[[title:text]]` | 展示章节或场次横幅标题。 |

## 存档快照键名（`serialize` / `restore` / `deserialize`）

快照维持 `version: 2`（向后兼容旧版存档），保留原有键 `version`、`story_id`、`scene_id`、`investigator`、`seed`、`choices`（其中 `-1`/`-2`/`-3` 为待决处理，`-100 - code` 为装备栏操作，`-200 - code` 为战斗行动，`-1000 - index` 为 `repeat_choice` 重访），并新增非冲突 v4.0 附加键：

- `investigated`：`{scene_id: {str(index): {index, choice_id, label, destination, clues}}}`，记录已调查选项的来源索引、实际进入的结果场景与已获线索。
- `timed_tasks`：`{active, completed, expired}`，记录已激活、已完成与已超时限时任务的状态。
- `personal_pack`：`{pack, order, weapon_id, armor_id}`，记录个人行囊物品顺序、余量及当前已装入槽位的个人武器/护甲 ID。
- `last_repeat_text`：最近一次 `repeat_choice()` 写入的重复调查反馈文本。

## 自定义调查员

JSON 使用单个对象。`name` 为姓名，可附上 `id`、`role`（职业）或 `occupation`、`portrait`（立绘编号）、`bio`（简介）、`hp`（最大生命，1 至 100）、`san`（1 至 99）、`mp`（0 至 99）、`luck`（幸运值，1 至 99；未提供时按局内随机种子确定性生成 15 至 90 的 5 倍数）、`attributes`（8 项 1 至 100 的基础属性）、`skills`（核心 5 项技能，1 至 99）、`skills_ext`（25 项扩展技能，0 至 99）、`cash`（现金与资产说明，字符串或对象）、`backstory`（人物背景故事，字符串或对象）以及 `inventory`（随身物品数组：`[{name, qty?, slot?, damage?, skill?, impale?, db?, skill_tags?, heal?, charges?, guard?, minutes_saved?, notes?, description?}]`，缺失属性会由 `ItemCatalog.lookup(name)` 自动补全；若完全未提供 `inventory`，开局时按 `Occupations.starting_kit` 自动配发）。剧本内嵌的 `characters` 使用同样的字段。示例见 [investigator.json](examples/investigator.json)。

TXT 或 DOCX 每行填写一个字段，可用全角或半角冒号。字段包括「姓名」「职业」「简介」「观察」「推理」「意志」「斗殴」「敏捷」「生命值」「幸运」。也可以直接在首个非空行写姓名，后面写简介。示例见 [investigator.txt](examples/investigator.txt)。

XLSX 支持参考提交里的两个「人物卡」布局，也支持 A 列填字段名称、B 列填值的简单表。公式格使用表格中已保存的结果。编辑公式后，请在电子表格应用中重新计算并保存。

场景可用 `"personalize": true` 允许正文里的 `{{name}}` 与 `{{role}}` 在游玩时显示当前调查员的姓名与职业。PDF、TXT 和 Markdown 的原文不会执行这些替换。

PDF 从主菜单导入，选择阅读器中的物理页码。应用使用系统 Poppler 提取文字，再按页整理为可游玩的阅读流程。每次选择最多 60 页。页码应从 1 开始。
