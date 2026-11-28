# 潮痕档案内容格式

将文件保存为 UTF-8。在游戏的剧本导入入口选择普通小说文本或分支剧本 JSON。调查员文件通过调查员导入入口加载。每个导入文件最大 2 MiB，普通小说最多 30 万字符。

## 普通小说

用 `# 书名` 和 `## 章节标题` 标记书名及章节。导入器也识别「第一章 章节标题」和 `Chapter 1 Title`。段落之间留空行，正文会按阅读顺序自动分页。示例见 [manuscript.txt](examples/manuscript.txt)。

## 分支剧本 JSON

完整可导入示例见 [episode_template.json](examples/episode_template.json)。

| 对象 | 字段及用途 |
| --- | --- |
| 剧本 | `id` 为剧本编号，`title` 为标题，`entry` 为起始场景编号，`scenes` 为场景数组。可附上 `subtitle`、`description`、调查员数组 `characters` 和事件数组 `events`。 |
| 场景 | `id` 为场景编号，`title` 为标题，`place` 为地点，`speaker` 为发言人，`text` 为正文。用 `art` 选择 `station`（候潮站）、`archive`（档案室）、`coast`（海岸）或 `lighthouse`（灯塔）。 |
| 场景互动 | `choices` 为选项数组。用 `clue` 给予一条线索，用 `event: true` 启用随机事件抽取，用 `ending` 命名结局。结局示例中的 `choices` 是空数组。 |
| 选项 | `label` 为按钮文字，`to` 为目标场景编号。可附上 `requires` 或 `check`。 |
| 检定 | `skill` 取 `observe`（观察）、`reason`（推理）或 `resolve`（意志），`dc` 为 0 至 99 的整数，`fail` 为失败时进入的场景编号。成功时进入该选项的 `to` 场景。 |
| 事件 | `id` 为事件编号，`title` 为标题，`text` 为事件内容。可通过 `sanity` 改变理智值，通过 `clue` 给予一条线索。 |

场景和事件的编号应在各自数组中唯一。确保 `entry`、`to` 和 `fail` 指向已定义的对象。`requires` 必须与已取得的线索文字完全一致。检定掷出 1 至 100 的整数，结果小于或等于「技能值 + 50 − 难度」时成功，成功阈值最低 5、最高 95。

## 自定义调查员

JSON 使用单个对象。`name` 为姓名，可附上 `id`、`role`（职业）、`bio`（简介）和 `skills`（技能对象）。技能值为 1 至 99 的整数。剧本内嵌的 `characters` 使用同样的字段。示例见 [investigator.json](examples/investigator.json)。

TXT 每行填写一个字段，可用全角或半角冒号。字段包括「姓名」「职业」「简介」「观察」「推理」「意志」。也可以直接在首个非空行写姓名，后面写简介。示例见 [investigator.txt](examples/investigator.txt)。

场景可用 `"personalize": true` 允许正文里的 `{{name}}` 与 `{{role}}` 在游玩时显示当前调查员的姓名与职业。PDF、TXT 和 Markdown 的原文不会执行这些替换。

PDF 从主菜单导入，选择阅读器中的物理页码。应用使用系统 Poppler 提取文字，再按页整理为可游玩的阅读流程。每次选择最多 60 页。页码应从 1 开始。
