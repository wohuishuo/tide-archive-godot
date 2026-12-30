# ADR-001：案件数据驱动（era_profile / carry_rules / supply_zones / companions）

状态：proposed
决策者与接受依据：尚无（待用户评审接受）
日期：2026-12-30
取代 / 被取代：无
实现状态：未实施
验证状态：未验证

## 背景
潮痕档案现有 10 个主案件 JSON 与 3 个演练案（`cases/*.json`，`scenes` 为 list），但缺少年代、禁带装备、正式补给区与可招伙伴定义，导致“古代/民国拿现代装备”、“无处限制商店购买”、“伙伴无法按案件声明”。关联特征：`C-003`、`C-004`；假设：`A-001`；风险：`R-005`；验证：`V-001`、`V-004`。

## 决策与理由
将 `era_profile`、`carry_rules`、`supply_zones`、`companions`（以及地图 `is_shop` 标记）统一声明在案件 JSON 顶层或场景节点中，配合 `tools/validate_cases.py` 白名单校验，并新增独立模块 `scripts/era_rules.gd` 与 `scripts/item_catalog.gd` 元数据（`era_min`/`era_max`/`weight_class`）。禁带物品绝不删除，只移入存档字段 `_vaulted_items` 封存并支持切换年代后还原。这样新增案件只需编辑 JSON + 资产，无需改引擎代码。

明确不在此决策范围：不改变 `scenes` 为 list 的既有结构；不重写现有剧情文本或破坏 v4.1 存档兼容。

## 替代方案
- **硬编码在 GDScript 字典**：实现最快，但每次加案或改年代规矩都要改脚本、极易产生合并冲突。放弃。
- **迁移到 SQLite/二进制剧本格式**：查询强，但丧失 Git diff 可审阅性与 `validate_cases.py` 轻量校验优势，属于过度设计。放弃。

## 后果
- **正面**：新案件扩展成本低；年代逻辑与商店逻辑单一事实来源；老存档缺字段可平滑补全。
- **负面**：`validate_cases.py` 与 `StorySession` 需扩充 schema 校验与默认回退；10 个历史 JSON 需补齐新字段。
- **残余风险**：JSON 手写错误可能导致死链或年代错配，须由 `validate_cases.py` 与 `v42_systems.gd` 兜底。

## 合规性与验证
通过 `python tools/validate_cases.py` 检查白名单/引用合法性；通过 `V-001`（CASES 前 5 为旗舰）、`V-004`（跨年代封存/还原零丢件、无非补给区后门）验收。当前状态：`planned`，尚无实测结果。

## 重评条件与备注
当单案 JSON 体积或加载耗时造成明显切场卡顿（>50ms），或需运行时脚本表达式超越 JSON 描述能力时重评。相关模型节点：`story_session`、`era_rules`、`item_catalog`、`case_json_store`。
