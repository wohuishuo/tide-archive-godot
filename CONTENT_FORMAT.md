# 潮痕档案内容格式

TXT、Markdown 和 JSON 请保存为 UTF-8。每个纯文本文件最大 2 MiB，普通小说最多 30 万字符。Word DOCX 和 Excel XLSX 文件上限为 16 MiB。

## 普通小说

用 `# 书名` 和 `## 章节标题` 标记书名及章节。导入器也识别「第一章 章节标题」和 `Chapter 1 Title`。段落之间留空行，正文会按阅读顺序自动分页。示例见 [manuscript.txt](examples/manuscript.txt)。

DOCX 按顺序导入正文中的段落与标题。嵌入图片和排版样式保留在原始 Word 文件里。

## 分支剧本 JSON

完整可导入示例见 [episode_template.json](examples/episode_template.json)。

| 对象 | 字段及用途 |
| --- | --- |
| 剧本 | `id` 为剧本编号，`title` 为标题，`entry` 为起始场景编号，`scenes` 为场景数组。可附上 `subtitle`、`description`、调查员数组 `characters`、事件数组 `events` 和 `starting_sanity`（1 至 100）。 |
| 场景 | `id` 为场景编号，`title` 为标题，`place` 为地点，`speaker` 为发言人，`text` 为正文。用 `art` 选择 `station`（候潮站）、`archive`（档案室）、`coast`（海岸）或 `lighthouse`（灯塔）。 |
| 场景互动 | `choices` 为选项数组。用 `clue` 给予一条线索，用 `event: true` 启用随机事件抽取。`event_pool` 可限定可抽取的事件编号。用 `sanity_loss: [最小值, 最大值]` 为首次进入设置随机理智损失，用 `ending` 命名结局。结局的 `choices` 是空数组。`cue` 可指定随包音效编号。 |
| 选项 | `label` 为按钮文字，`to` 为目标场景编号。可用 `requires`、`requires_all`（同时要求列表中的全部线索）或 `min_sanity` 设置前置条件，并用 `check` 添加检定。 |
| 检定 | `skill` 取 `observe`（观察）、`reason`（推理）、`resolve`（意志）、`sanity`（当前理智）、`fight`（斗殴）或 `agility`（敏捷）。`difficulty` 取 `regular`、`hard` 或 `extreme`。旧格式也支持 0 至 99 的整数 `dc`。`dice` 可取 −2 至 2，正数为奖励骰，负数为惩罚骰。`fail` 为失败场景编号，成功时进入 `to`。 |
| 伤势与装备 | 剧本设 `field_rules: true` 显示生命和装备。用 `equipment` 定义项目，每项含 `id`、`name`、可选 `description`、`fight_bonus`、`guard` 或 `heal`。场景 `damage: [最小值, 最大值]` 在首次进入时扣生命。可在选项设置 `equip`、`requires_gear`、`min_hp` 和 `treat`。治疗需要携带可用的医疗装备，使用后消耗该件装备。 |
| 事件 | `id` 为事件编号，`title` 为标题，`text` 为事件内容。可通过 `sanity` 改变理智值，通过 `clue` 给予一条线索。 |
| 调查用时 | 剧本的 `time_limit` 指总分钟数。选项的 `minutes` 默认为 0，`max_elapsed` 以行动完成时刻为限。在耗尽时间后仍应保留一条免费出口。 |
| 证人 | 剧本的 `contacts` 列出含 `id`、`name` 的证人。选项的 `trust` 对指定证人的信任加减分，`requires_trust` 设置最低分。重复选择同一地点的同一选项只记一次变化。 |
| 推论 | 在剧本的 `deductions` 数组定义 `id`、`title`、`text`、两个以上前置线索 `requires_all` 和一条独立的结论 `clue`。在选项上写 `deduce` 及对应编号。获得的结论也可以解锁其他行动。 |
| 随身物品 | `pack_slots` 设为 1 至 5。选项可用 `take` 领取、`wear` 使用一件已携带物品、`stow: true` 收回当前装备。携带和使用中的前置条件分别为 `requires_item` 与 `requires_gear`。治疗物品可设 `charges` 1 至 9。多格布包的完整例子见《病区熄灯以后》。 |
| 插画勘验 | 场景的 `inspection` 接受 2 至 4 个观察点。每项用 `title`、`text` 和 `at: [横坐标, 纵坐标]` 描述，以原图左上角为原点，坐标在 0 至 1 之间。可选 `choice` 从 0 开始索引本场景选项，按原条件执行。 |

场景和事件的编号应在各自数组中唯一。确保 `entry`、`to` 和 `fail` 指向已定义的对象。`requires` 必须与线索文字完全一致。三种难度的成功阈值依次为技能值的全部、一半和五分之一，均向下取整。理智检定使用当前理智值。旧格式的阈值为「技能值 + 50 − dc」，限制在 5 至 95。百分骰结果小于或等于阈值时成功。

## 自定义调查员

JSON 使用单个对象。`name` 为姓名，可附上 `id`、`role`（职业）、`bio`（简介）、`hp`（最大生命，1 至 100）和 `skills`（技能对象）。技能值为 1 至 99 的整数。剧本内嵌的 `characters` 使用同样的字段。示例见 [investigator.json](examples/investigator.json)。

TXT 或 DOCX 每行填写一个字段，可用全角或半角冒号。字段包括「姓名」「职业」「简介」「观察」「推理」「意志」「斗殴」「敏捷」「生命值」。也可以直接在首个非空行写姓名，后面写简介。示例见 [investigator.txt](examples/investigator.txt)。

XLSX 支持参考提交里的两个「人物卡」布局，也支持 A 列填字段名称、B 列填值的简单表。公式格使用表格中已保存的结果。编辑公式后，请在电子表格应用中重新计算并保存。

场景可用 `"personalize": true` 允许正文里的 `{{name}}` 与 `{{role}}` 在游玩时显示当前调查员的姓名与职业。PDF、TXT 和 Markdown 的原文不会执行这些替换。

PDF 从主菜单导入，选择阅读器中的物理页码。应用使用系统 Poppler 提取文字，再按页整理为可游玩的阅读流程。每次选择最多 60 页。页码应从 1 开始。
