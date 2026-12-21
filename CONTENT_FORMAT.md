# 潮痕档案内容格式（v5.0）

TXT、Markdown 和 JSON 请保存为 UTF-8。每个纯文本文件最大 2 MiB，普通小说最多 30 万字符。Word DOCX 和 Excel XLSX 文件上限为 16 MiB。

## 普通小说

用 `# 书名` 和 `## 章节标题` 标记书名及章节。导入器也识别「第一章 章节标题」和 `Chapter 1 Title`。段落之间留空行，正文会按阅读顺序自动分页。示例见 [manuscript.txt](examples/manuscript.txt)。

DOCX 按顺序导入正文中的段落与标题。嵌入图片和排版样式保留在原始 Word 文件里。

## 分支剧本 JSON

完整可导入示例见 [episode_template.json](examples/episode_template.json)。

| 对象 | 字段及用途 |
| --- | --- |
| 剧本 | `id` 为剧本编号，`title` 为标题，`entry` 为起始场景编号，`scenes` 为场景数组。可附上 `subtitle`、`description`、`briefing`、`portraits`、调查员数组 `characters`、事件数组 `events`、`starting_sanity`（1 至 100）、`clock_start`（`"HH:MM"`）、`default_minutes`、`timeline`、`timed_tasks`、`chapter_recaps`、`loadout: true`，v5.0 新增 `objectives_checklist`（明确目标清单）与 `evacuation_options`（多路线撤离方案），以及可选 `ko_scene`（生命归零时跳转场景编号）和 `mad_scene`（理智归零时跳转场景编号）。导入剧本不可占用内置案件或演练的保留编号。 |
| 场景 | `id` 为场景编号，`title` 为标题，`place` 为地点，`speaker` 为发言人，`text` 为正文。可选 `chapter`（章节标识，配合 `chapter_recaps` 生成回顾）、`cg`（全屏事件插图编号，对应 `art/<id>.jpg`）、`time_text`（按时段追加的正文列表 `[{"before"?, "after"?, "text"}]`）、`vo`（场景配音编号，对应 `audio/vo/<id>.ogg`）、`required_tool_tag`（推荐/警示专用工具标签，支持单串或数组）、`psychology`（主动心理学审视定义）、`shop`（场景商店）与 `bribe`（场景打点）。用 `art` 选择背景插图编号（对应 `art/<id>.jpg`）。 |
| 场景互动 | `choices` 为选项数组。用 `clue` 给予一条线索，用 `event: true` 启用随机事件抽取。`event_pool` 可限定可抽取的事件编号。用 `sanity_loss: [最小值, 最大值]` 为首次进入设置随机理智损失（v5.0 建议保持克制，仅用于关键神话冲击），用 `ending` 命名非空结局（不可为空白串；可选 `tone`：`good` / `neutral` / `bad` 供结案评价参考）。结局的 `choices` 是空数组。`cue` 可指定随包音效编号。 |
| 选项 | `label` 为按钮文字，`to` 为目标场景编号。可用 `requires`、`requires_all`（同时要求列表中的全部线索）、`requires_tool_tag`（要求携带指定 `scene_tag` 专用工具，支持单串或数组）、`min_sanity`、`min_hp`、`before`、`after` 设置前置条件；可用 `time_routes`（`[{"before"?, "after"?, "to"}]`）按当前时刻覆盖去向；可用 `clue` 在选项完成时给予一条线索（无 `check` 选项执行即得，有 `check` 选项仅在检定成功时获得，失败不给，且不重复授予）；可用 `check` 添加检定、`combat` 发起对抗战斗、`shop` 打开交易清单或 `bribe` 执行现金打点；可用 `start_task`、`complete_task` 触发或完成 `timed_tasks`，用 `repeat_text` 定制重复调查提示。含 `check`、`deduce`、`take`、`trust`、`treat`、`combat`、`clue`、`bribe` 或 `once: true` 的行动在首次执行后记为已调查：在 `visible_choices()` 中仍保留于原位并附带 `"investigated": true`、`"repeat_hint"` 与 `"missing_tool_tags"`；玩家可通过 `repeat_choice(index)` 按同一选项下标再次查看（不重骰、按上次实际去向进入并消耗时间，不重复给予奖惩）。设 `repeatable: true` 则可完整重新执行；若非结局场景可用行动全部耗尽，将自动重置以防死锁。 |
| 检定 | `skill` 支持核心 5 项（`observe`、`reason`、`resolve`、`fight`、`agility`）、`sanity`、`luck`、8 项属性（`str`、`con`、`siz`、`dex`、`app`、`int`、`pow`、`edu`）与 37 项 CoC 7e 扩展技能（原 25 项 + v5.0 新增 `credit_rating`、`archaeology`、`anthropology`、`natural_world`、`science`、`electrical_repair`、`drive_auto`、`pilot`、`disguise`、`sleight_of_hand`、`appraisal`、`law`）。`difficulty` 取 `regular`、`hard` 或 `extreme`；旧格式也支持 0 至 99 的整数 `dc`。`dice` 可取 −2 至 2。`fail` 为失败场景编号，成功时进入 `to`。可选 `pushable`、`push_fail`、`great: {to?, clue?, text?}`（成品级达到 `hard` 及以上时触发：覆盖去向、给予线索并追加正文），以及最多 4 项 `alternatives`（`[{skill, difficulty?/dc?, fail?, to?, minutes?, label?, great?}]`）。任何普通技能检定成功后会自动在 `ticked_skills` 打勾，供结案成长检定使用。 |
| 装备、武器与个人行囊 | 剧本设 `field_rules: true` 显示生命与装备；所有案件均启用武器/护甲/背包栏位（`loadout_enabled() == true`，未设 `loadout: true` 的旧案件保留单手装备兼容规则）。`equipment` 每项含 `id`、`name`、可选 `slot`（`weapon` / `armor` / `tool` / `medical`）、`guard`、`heal`、`charges`、`scene_tag`。武器支持 `damage`、`skill`（`brawl` / `throw` / `firearms`）、`db` 和 `impale: true`。工具支持 `skill_tags`、`scene_tag` 与 `minutes_saved`。人物自带 `inventory`（缺失时按 `Occupations.starting_kit` 生成）与局内通过 `buy_item()` 购入的物品均进入独立「个人行囊」`personal_pack`，不占用剧本 `pack_slots`，并由 `ItemCatalog.lookup(name)` 自动补全属性与 `scene_tag`。 |
| 购买力、商店与打点（v5.0） | 调查员开局依 `investigator.cash` 或 `ItemCatalog.credit_to_budget(credit_rating).cash` 初始化现金钱包 `wallet_cash`。场景或选项可配 `shop: {title?, items?, max_tier?, price_mult?}`（`max_tier` 取 `basic` / `restricted` / `black_market`），玩家通过 `buy_item(item_name, qty, price_mult)` 自由组合选购任意武器、护甲、专用工具或医疗品。场景或选项可配 `bribe: {contact, cost, trust?, clue?, to?, difficulty?}`，或主动调用 `bribe_npc(contact_id, amount, difficulty, bonus_trust)`：高信用评级（`>=50` / `>=70`）自动享有费用折扣与奖励骰，花费现金换取证人信任、通行豁免标记与线索。 |
| 主动心理学审视（v5.0） | 场景可定义 `psychology: {speaker?, truth?, lie_tell?, difficulty?, clue?}`；即使未专门撰写，只要场景包含 `speaker`，玩家也可每场景主动触发一次 `psychology_check(speaker)` 进行微表情与真伪辨识。检定成功会揭示破绽/真意（并授予可选 `clue`），同时将 `psychology` 记入 `ticked_skills`。 |
| 专用工具标签门控（v5.0） | 选项可通过 `requires_tool_tag`（如 `"diving"`、`"gas_mask"`、`"light"`、`"radio"`、`"climbing"`、`"lockpick"`、`"occult_ward"`、`"emf"` 等，支持单串或数组）校验调查员是否持有对应专用工具；场景可通过 `required_tool_tag` 输出风险预警。引擎同时检索 `personal_inventory()` 与案件行囊/装备栏，并结合 `ItemCatalog.lookup` 的 `scene_tag`（激活的「旧印」护盾亦可满足 `occult_ward`）。提供 `has_tool_tag(tag)`、`missing_tool_tags(choice_or_scene)` 与 `scene_tool_warnings()`。 |
| 目标清单与多路线撤离（v5.0） | 顶层 `objectives_checklist: [{id, title, required_clues?, required_scene?, optional?}]` 供 `objective_progress()` 实时汇总通关目标与进度。顶层 `evacuation_options: [{id, title, method, scene_id, requires_tool_tag?, min_credit?, requires_clue?, description?}]` 提供直升机接应、偷渡快艇、暗道撤离、仪式封印等多路线预案；引擎提供 `evacuation_status()` 查询各路线解锁状态与缺失条件，并支持 `evacuate(evac_id)` 一键执行已解锁撤离并进入目标结局场景。 |
| 怪物图鉴、战斗与法术（v5.0） | `combat: {enemy: {monster_id?, name?, hp?, brawl?, dodge?, damage?, armor?}, win, lose, flee, flee_skills?}`：填写 `monster_id`（如 `deep_one`、`deep_one_priest`、`ghoul`、`byakhee`、`migo`、`shoggoth`、`hound_of_tindalos`、`dark_young` 等 `Bestiary` 条目）即自动装载标准 CoC 7e 神话生物数值、常规武器抗性 `resist_mundane`、弱点 `weakness`、理智冲击 `san_loss`、立绘 `portrait` 与档案 `lore`，同时允许 JSON 显式字段覆写。战斗中可通过 `CombatEngine.cast_spell` / `session.cast_combat_spell(spell_id)`（或 `apply_combat_action` 法术动作码 `20+`）消耗 MP/SAN 施放法术，伤害无视常规武器抗性并对弱点造成加成，或施加护甲（`flesh_ward`）/治疗（`staunch_rite`）/眩晕（`soul_shock`）。非战斗场景下，持有法术的调查员可调用 `known_spells()` 与 `cast_field_spell(spell_id)` 执行医疗、护盾、旧印庇护或 `reveal_illusion`/`astral_sense` 洞察提示。 |
| 结案技能成长（v5.0） | 局内每次成功通过普通技能检定（不含理智、幸运、基础属性与克苏鲁神话）都会记入 `ticked_skills`。调查结束时调用 `run_skill_growth()`，对每项打勾技能调用 `Occupations.roll_skill_growth` 执行标准 CoC 7e 成长检定（掷 `1d100`，若 `> 当前值` 或 `>= 96` 则提升 `1d10`，上限 99），返回完整掷骰明细。 |
| 事件与时间线 | 随机事件 `events` 含 `id`、`title`、`text`，可通过 `sanity` 改变理智值、`clue` 给予线索。时间线 `timeline` 含 `[{"at": "HH:MM", "title", "text", "clue"?, "sanity"?}]`，在跨过目标时刻后触发一次（支持跨午夜）。 |
| 限时任务与调查用时 | `timed_tasks: [{id, title, minutes?, deadline?, start_scene?, expire_scene, warn_minutes?}]`（`deadline` 为 `"HH:MM"`，`warn_minutes` 默认 `15`）。引擎提供 `active_tasks()`，到期且不在结局场景时自动跳转至 `expire_scene`。 |
| 证人 | 剧本的 `contacts` 列出含 `id`、`name` 的证人。选项的 `trust` 对指定证人的信任加减分，`requires_trust` 设置最低分。重复选择同一地点的同一选项只记一次变化。 |
| 推论 | 在剧本的 `deductions` 数组定义 `id`、`title`、`text`、两个以上前置线索 `requires_all` 和一条独立的结论 `clue`。在选项上写 `deduce` 及对应编号。 |
| 随身物品 | `pack_slots` 设为 1 至 5。选项可用 `take` 领取、`wear` 使用一件已携带物品、`stow: true` 收回当前装备。携带和使用中的前置条件分别为 `requires_item` 与 `requires_gear`。治疗物品可设 `charges` 1 至 9。 |
| 插画勘验 | 场景的 `inspection` 接受 2 至 4 个观察点。每项用 `title`、`text` 和 `at: [横坐标, 纵坐标]` 描述，坐标在 0 至 1 之间。可选 `choice` 从 0 开始索引本场景选项。 |

## 演出指令（v5.0）

场景正文 `text`、`time_text[].text` 与选项 `repeat_text` 支持内联演出标记 `[[cmd:args]]`（字数统计与敏感词检测会自动剔除标记本体）：

| 指令 | 参数说明 |
| --- | --- |
| `[[bgm:track]]` | 切换背景音乐曲目（支持 `stop` / `none` / `clear` 停止）。 |
| `[[sfx:id]]` | 触发一次性音效。 |
| `[[amb:id]]` | 切换环境底噪（支持 `stop` / `none` / `clear` 停止）。 |
| `[[vo:id]]` | 播放角色或旁白配音 `audio/vo/<id>.ogg`（缺失文件在校验中仅提示警告）。 |
| `[[expr:char_id:state]]` | 切换指定角色立绘表情：`neutral` / `tense` / `shock` / `smirk` / `mad` / `whisper`。 |
| `[[shake]]` / `[[shake:strong]]` | 画面轻微或强烈震动。 |
| `[[flash:red\|white\|black]]` | 短促闪白、闪红或闪黑。 |
| `[[cg:id]]` | 展示全屏 CG 插图 `art/<id>.jpg`（支持 `none` / `clear` / `hide` 收起）。 |
| `[[show:id:left\|center\|right]]` | 在左/中/右位置展示角色立绘 `art/<id>.jpg`。 |
| `[[hide:id\|all]]` | 收起指定立绘或全部立绘。 |
| `[[wait:seconds]]` | 正数秒停顿节奏。 |
| `[[fade:black]]` | 黑场转场。 |
| `[[title:text]]` | 展示章节或场次横幅标题。 |

## 存档快照键名（`serialize` / `restore` / `deserialize`）

快照维持 `version: 2`（向后兼容全部 v1–v4 存档），保留 `version`、`story_id`、`scene_id`、`investigator`、`seed`、`choices`、`investigated`、`timed_tasks`、`personal_pack`、`last_repeat_text`，并新增非冲突 v5.0 附加键：

- `wallet_cash`：当前剩余现金（整数）。
- `mp` / `max_mp`：当前与最大魔法值。
- `ticked_skills`：`{skill_key: true}`，记录本局所有成功检定并获得成长打勾的技能。
- `v5_actions`：按 `at_step` 与 `choices` 对齐记录的 v5 局内动作（`buy`、`bribe`、`psych`、`field_spell`、`combat_spell`、`evacuate`），确保 `restore()` 精确复现全部金钱、行囊、法术、心理学审视与撤离状态。

## 自定义调查员

JSON 使用单个对象。`name` 为姓名，可附上 `id`、`role`（职业）或 `occupation`、`portrait`（立绘编号）、`bio`（简介）、`hp`（最大生命，1 至 100）、`san`（1 至 99）、`mp`（0 至 99）、`luck`（幸运值，1 至 99）、`credit_rating`（信用评级，0 至 99，亦支持写在 `skills_ext.credit_rating`）、`spells`（起始法术编号列表，缺失时按 `Occupations.starting_spells` 推导）、`attributes`（8 项 1 至 100 的基础属性）、`skills`（核心 5 项技能，1 至 99）、`skills_ext`（37 项扩展技能，0 至 99）、`cash`（整数、文字或对象）、`backstory`（字符串或对象）以及 `inventory`（随身物品数组）。剧本内嵌的 `characters` 使用同样的字段。示例见 [investigator.json](examples/investigator.json)。

TXT、DOCX、XLSX 与 PDF 导入规则与旧版保持兼容。场景可用 `"personalize": true` 允许正文里的 `{{name}}` 与 `{{role}}` 在游玩时替换为当前调查员姓名与职业。
