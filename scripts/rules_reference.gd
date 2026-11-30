extends RefCounted
## Quick reference for CoC 7e core rules + 25 extended skill Chinese tooltips + physical page jumps into the bundled Keeper Rulebook.

const ReferenceReader = preload("res://scripts/reference_reader.gd")
const BuiltinLibrary = preload("res://scripts/builtin_library.gd")

const CARD_BG := Color("#121017eb")

const PAGE_SUCCESS_LEVELS := 78
const PAGE_BONUS_PENALTY := 79
const PAGE_PUSHED_ROLL := 74
const PAGE_SPEND_LUCK := 85
const PAGE_SANITY_CHECK := 130
const PAGE_MADNESS := 132
const PAGE_DAMAGE_FIRST_AID := 101
const PAGE_COMBAT := 87

const RULES := [
	{
		"title": "1. 成功等级（常规 / 困难 / 极难 / 大成功 / 大失败）",
		"page": PAGE_SUCCESS_LEVELS,
		"summary": "潮痕档案按第七版比例判定阈值：常规取全部基准值、困难取 1/2、极难取 1/5（均向下取整），投出 ≤ 阈值即成功。01 为大成功，≤ 阈值/5 为极难成功，≤ 阈值/2 为困难成功；失败时掷出 100（或阈值 < 50 且掷出 96–100）为大失败。",
	},
	{
		"title": "2. 奖励骰与惩罚骰",
		"page": PAGE_BONUS_PENALTY,
		"summary": "额外投出 1–2 个十位骰并与同一个个位骰组合（00 与 0 计作 100）。奖励骰取组合中的最小值，惩罚骰取最大值；正负奖惩骰相互抵消，总修正限制在 −2 至 +2 之间。",
	},
	{
		"title": "3. 孤注一掷（Pushed Rolls）",
		"page": PAGE_PUSHED_ROLL,
		"summary": "非斗殴、非理智且允许推动的检定在普通失败（非大失败）后进入待决，可选择孤注一掷重掷一次。若再次失败会进入代价更重的分支：敏捷类额外承受 1–3 点防具减伤后伤害，其余技能额外损失 1–4 点理智。",
	},
	{
		"title": "4. 花费幸运（Spending Luck）",
		"page": PAGE_SPEND_LUCK,
		"summary": "普通失败待决时，若剩余幸运值足够，可消耗「掷骰结果 − 阈值」点幸运直接改判为常规成功。大失败、斗殴、理智检定以及孤注一掷的结果不可再花费幸运。",
	},
	{
		"title": "5. 理智检定（Sanity）",
		"page": PAGE_SANITY_CHECK,
		"summary": "理智检定以当前理智值为基准，同样适用常规、困难与极难折算。理智检定不能孤注一掷或花费幸运改判；理智降至 0 及以下将直接触发理智崩塌结局。",
	},
	{
		"title": "6. 疯狂发作（Insanity / Madness）",
		"page": PAGE_MADNESS,
		"summary": "单场景或孤注一掷累计损失至少 5 点理智且当前仍大于 0 时，会触发一次持续 2 次检定的临时疯狂症状，接下来两次检定各自附加 1 个惩罚骰（总修正不低于 −2）。",
	},
	{
		"title": "7. 伤害与急救治疗（Damage & First Aid）",
		"page": PAGE_DAMAGE_FIRST_AID,
		"summary": "所受伤害会先扣除已装备护具的减伤值再扣生命；每失去 2 点生命（向上取整）会使斗殴与敏捷承受 −5 伤势惩罚（上限 −25）。使用急救或医疗用品可恢复生命并消耗 1 次使用次数；生命归零将触发倒下结局。",
	},
	{
		"title": "8. 战斗与闪避 / 反击（Combat）",
		"page": PAGE_COMBAT,
		"summary": "近身交锋与撤离主要依据「斗殴」与「敏捷 / 闪避」，并计入武器斗殴加值与伤势惩罚。斗殴检定失败后会直接结算后果，不提供孤注一掷或花费幸运改判。",
	},
]

const SKILL_GLOSSARY_KEYS := [
	"luck", "sanity", "hp", "mp",
	"spot_hidden", "listen", "library_use", "occult", "cthulhu_mythos",
	"history", "psychology", "persuade", "fast_talk", "intimidate",
	"charm", "stealth", "dodge", "climb", "jump",
	"swim", "brawl", "throw", "firearms", "first_aid",
	"medicine", "locksmith", "mechanical_repair", "navigate", "track",
]


static func show(ui: Object) -> void:
	var body: VBoxContainer = ui._open_modal("第七版规则与技能速查", "潮痕档案核心检定机制、25 项扩展技能说明与《守秘人规则书》物理页码")
	var is_port: bool = ui._portrait == true
	var btn_h := 88.0 if is_port else 46.0

	for entry: Dictionary in RULES:
		var page := int(entry["page"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", ui._box(CARD_BG, ui.EDGE, 1, 6, 14, 12))
		body.add_child(card)

		var col: VBoxContainer = ui._column(6)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_child(col)

		var header: HBoxContainer = ui._row(8)
		header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(header)
		var title_label: Label = ui._wrap(str(entry["title"]), ui.ACCENT, 24)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(title_label)
		header.add_child(ui._label("P.%d" % page, 18, ui.MUTED))

		col.add_child(ui._wrap(str(entry["summary"]), ui.INK, 24))

		var jump_btn: Button = ui._button("打开规则书第 %d 页" % page, _open_rulebook_page.bind(ui, page), "quiet")
		jump_btn.custom_minimum_size.y = btn_h
		jump_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		jump_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(jump_btn)

	body.add_child(ui._line())
	body.add_child(ui._label("CoC 7e 扩展技能与核心数值释义", 24, ui.ACCENT, true))
	for sk_key: String in SKILL_GLOSSARY_KEYS:
		var sk_label := UiThemeBuilder.skill_label(null, sk_key)
		var sk_tip := UiThemeBuilder.skill_tooltip(sk_key)
		if sk_tip.is_empty():
			continue
		var sk_card := PanelContainer.new()
		sk_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sk_card.add_theme_stylebox_override("panel", ui._box(CARD_BG, ui.EDGE, 1, 4, 12, 8))
		body.add_child(sk_card)
		sk_card.add_child(ui._wrap("%s（%s）：%s" % [sk_label, sk_key, sk_tip], ui.INK, 24))


static func _open_rulebook_page(ui: Object, page: int) -> void:
	ReferenceReader.show_page(ui, BuiltinLibrary.DOCUMENTS[0], page)
