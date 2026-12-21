extends RefCounted
## Tactile archival folio quick reference for CoC 7e core rules + 37 extended skills + physical Keeper Rulebook jumps.

const ReferenceReader = preload("res://scripts/reference_reader.gd")
const BuiltinLibrary = preload("res://scripts/builtin_library.gd")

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
	{
		"title": "9. 信用购买力、心理学验证与多路线撤离（v5.0 实战拓展）",
		"page": PAGE_COMBAT,
		"summary": "信用评级决定初始现金与军械权限，可在补给站自由购置武器、护具与专场工具（附带防毒/潜航/照明/通讯/辟邪等标签）并用于信用贿赂；面对证人可随时点击「心理学验证」洞察破绽；在目标面板可查看通关目标与多路线撤离预案。",
	},
	{
		"title": "10. 神话造物、秘术施法与结案技能成长（v5.0 秘仪与成长）",
		"page": PAGE_SANITY_CHECK,
		"summary": "部分神话造物拥有常规物理抗性与特定弱点，施放秘术可消耗 MP 与理智造成无视凡俗抗性的伤害、护盾或洞察；每次常规技能检定成功会打钩标记，结案时在技能成长仪式中投掷 1d100 高于原值即可获得 +1d10 永久成长。",
	},
]

const SKILL_GLOSSARY_KEYS := [
	"luck", "sanity", "hp", "mp",
	"spot_hidden", "listen", "library_use", "occult", "cthulhu_mythos",
	"history", "psychology", "persuade", "fast_talk", "intimidate",
	"charm", "stealth", "dodge", "climb", "jump",
	"swim", "brawl", "throw", "firearms", "first_aid",
	"medicine", "locksmith", "mechanical_repair", "navigate", "track",
	"credit_rating", "archaeology", "anthropology", "natural_world", "science",
	"electrical_repair", "drive_auto", "pilot", "disguise", "sleight_of_hand",
	"appraisal", "law",
]


static func show(ui: Object) -> void:
	var body: VBoxContainer = ui._open_modal("第七版规则与技能速查", "潮痕档案核心检定机制、37 项扩展技能说明与《守秘人规则书》物理页码")
	if body == null:
		return
	var is_port: bool = ui._portrait == true
	var motion_ok := UiThemeBuilder.motion_enabled(ui)
	var vp_w := 720.0
	if ui is Control and (ui as Control).is_inside_tree():
		vp_w = (ui as Control).get_viewport_rect().size.x
	var narrow := is_port and vp_w > 0.0 and vp_w < 620.0

	_style_modal_folio(ui, body, narrow)
	_style_modal_scrollbar(ui)
	body.add_theme_constant_override("separation", 12)

	# Classified archival stamp header
	var stamp_row := HBoxContainer.new()
	stamp_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stamp_row.add_theme_constant_override("separation", 10)
	body.add_child(stamp_row)

	var nb_tex := UiAaaAssets.medallion("nav_notebook")
	if nb_tex != null:
		var ic := TextureRect.new()
		ic.texture = nb_tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(32.0, 32.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamp_row.add_child(ic)

	var kicker: Label = ui._label("守秘人核心速查 · CoC 7e", 18, UiThemeBuilder.BRASS, true)
	kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kicker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp_row.add_child(kicker)

	var stamp_tex := UiAaaAssets.ornament("stamp_classified")
	if stamp_tex != null:
		var stamp := TextureRect.new()
		stamp.texture = stamp_tex
		stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stamp.custom_minimum_size = Vector2(124.0, 42.0)
		stamp.modulate = Color(1.0, 1.0, 1.0, 0.72)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamp_row.add_child(stamp)

	var rules_list := VBoxContainer.new()
	rules_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules_list.add_theme_constant_override("separation", 12)
	body.add_child(rules_list)

	var serif := UiThemeBuilder.ui_font(ui, true)
	var btn_h := 72.0 if is_port else 52.0
	var card_pad := Vector4(36.0 if narrow else 44.0, 20.0, 36.0 if narrow else 44.0, 20.0)
	# Reuse single StyleBox instances across all 10 rule cards, seals, and jump buttons (zero per-row allocs & zero duplicate press-juice)
	var rule_card_sb := UiAaaAssets.plate_stylebox("choice_tarot_plate", Color.WHITE, card_pad)
	var page_seal_sb := UiThemeBuilder.flat_box(Color("#4f0d17cc"), UiThemeBuilder.BRASS, 1, 4, 10, 4)
	var jump_states := UiAaaAssets.plate_button_states("title_sub_plaque", Vector4(20.0, 8.0, 20.0, 8.0))
	var jump_focus := UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c77"), 1, 4, 20, 8)
	var nb_btn_tex := UiAaaAssets.medallion("nav_notebook")
	var btn_font_sz := 20 if is_port else 18

	for entry: Dictionary in RULES:
		var page := int(entry["page"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", rule_card_sb)
		rules_list.add_child(card)

		var col: VBoxContainer = ui._column(8)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_child(col)

		var header: HBoxContainer = ui._row(10)
		header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(header)

		var title_label: Label = ui._wrap(str(entry["title"]), UiThemeBuilder.BRASS_BRIGHT, 22 if is_port else 20)
		if serif != null:
			title_label.add_theme_font_override("font", serif)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(title_label)

		var page_seal := PanelContainer.new()
		page_seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		page_seal.add_theme_stylebox_override("panel", page_seal_sb)
		page_seal.add_child(ui._label("P.%d" % page, 18, UiThemeBuilder.BRASS_BRIGHT, true))
		header.add_child(page_seal)

		col.add_child(ui._wrap(str(entry["summary"]), UiThemeBuilder.PARCHMENT, 21 if is_port else 19))

		var jump_btn := Button.new()
		jump_btn.text = "打开规则书第 %d 页" % page
		jump_btn.custom_minimum_size.y = btn_h
		jump_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		jump_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		jump_btn.focus_mode = Control.FOCUS_NONE
		jump_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		jump_btn.add_theme_font_size_override("font_size", btn_font_sz)
		jump_btn.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
		jump_btn.add_theme_color_override("font_hover_color", UiThemeBuilder.BRASS_BRIGHT)
		jump_btn.add_theme_color_override("font_pressed_color", UiThemeBuilder.PARCHMENT)
		jump_btn.add_theme_color_override("font_outline_color", Color("#0d0c12c8"))
		jump_btn.add_theme_constant_override("outline_size", 1)
		jump_btn.add_theme_constant_override("h_separation", 10)
		for sk: String in ["normal", "hover", "pressed", "disabled"]:
			jump_btn.add_theme_stylebox_override(sk, jump_states[sk] as StyleBox)
		jump_btn.add_theme_stylebox_override("focus", jump_focus)
		if nb_btn_tex != null:
			jump_btn.icon = nb_btn_tex
			jump_btn.expand_icon = true
			jump_btn.add_theme_constant_override("icon_max_width", 28)
		UiMotion.attach_press_juice(jump_btn, 0.978, 1.0, false, motion_ok)
		jump_btn.pressed.connect(_open_rulebook_page.bind(ui.get_instance_id(), page))
		col.add_child(jump_btn)

	body.add_child(UiAaaAssets.make_divider(24.0, Color(1.0, 1.0, 1.0, 0.88)))
	var gl_hdr: Label = ui._label("CoC 7e 扩展技能与核心数值释义", 24 if is_port else 22, UiThemeBuilder.BRASS_BRIGHT, true)
	body.add_child(gl_hdr)

	# Single dark-vellum ledger card + BBCode RichTextLabel cuts 164 nodes & ~400 draw calls down to 2 nodes
	var gl_card := PanelContainer.new()
	gl_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gl_card.add_theme_stylebox_override("panel", _make_glossary_box(UiThemeBuilder.SURFACE_CONTAINER))
	body.add_child(gl_card)

	var gl_rich := RichTextLabel.new()
	gl_rich.bbcode_enabled = true
	gl_rich.fit_content = true
	gl_rich.scroll_active = false
	gl_rich.selection_enabled = false
	gl_rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gl_rich.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sans_f := UiThemeBuilder.ui_font(ui, false)
	if sans_f != null:
		gl_rich.add_theme_font_override("normal_font", sans_f)
	if serif != null:
		gl_rich.add_theme_font_override("bold_font", serif)
	gl_rich.add_theme_font_size_override("normal_font_size", 20 if is_port else 18)
	gl_rich.add_theme_font_size_override("bold_font_size", 19 if is_port else 18)
	gl_rich.add_theme_color_override("default_color", UiThemeBuilder.PARCHMENT)
	gl_rich.add_theme_constant_override("line_separation", 4)

	var brass_hex := UiThemeBuilder.BRASS_BRIGHT.to_html(false)
	var muted_hex := UiThemeBuilder.MUTED.to_html(false)
	var chunks := PackedStringArray()
	for sk_key: String in SKILL_GLOSSARY_KEYS:
		var sk_label := UiThemeBuilder.skill_label(null, sk_key)
		var sk_tip := UiThemeBuilder.skill_tooltip(sk_key)
		if sk_tip.is_empty():
			continue
		chunks.append("[b][color=#%s]%s[/color][/b] [color=#%s]· %s[/color]\n%s" % [brass_hex, sk_label, muted_hex, sk_key, sk_tip])
	gl_rich.text = "\n\n".join(chunks)
	gl_card.add_child(gl_rich)

	var safe := UiAaaAssets.safe_insets(body, 28.0 if is_port else 12.0, 0.0)
	var foot_pad := Control.new()
	foot_pad.custom_minimum_size.y = maxf(16.0, float(safe.get("bottom", 24.0)))
	foot_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(foot_pad)


static func _open_rulebook_page(ui_id: int, page: int) -> void:
	var ui := instance_from_id(ui_id)
	if ui != null:
		ReferenceReader.show_page(ui, BuiltinLibrary.DOCUMENTS[0], page)


static func _make_glossary_box(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg.r, bg.g, bg.b, 0.84)
	sb.border_color = UiThemeBuilder.HAIRLINE
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


static func _style_modal_scrollbar(ui: Object) -> void:
	var modal: Variant = ui.get("_modal")
	if not (modal is Control):
		return
	var scrolls := (modal as Control).find_children("*", "SmoothScroll", true, false)
	if scrolls.is_empty() or not (scrolls[0] is ScrollContainer):
		return
	var vbar := (scrolls[0] as ScrollContainer).get_v_scroll_bar()
	if not is_instance_valid(vbar):
		return
	vbar.custom_minimum_size.x = 5.0
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.78, 0.65, 0.40, 0.42)
	grab.set_corner_radius_all(2)
	var grab_h := StyleBoxFlat.new()
	grab_h.bg_color = Color(0.89, 0.77, 0.55, 0.72)
	grab_h.set_corner_radius_all(2)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	vbar.add_theme_stylebox_override("grabber", grab)
	vbar.add_theme_stylebox_override("grabber_highlight", grab_h)
	vbar.add_theme_stylebox_override("grabber_pressed", grab_h)
	vbar.add_theme_stylebox_override("scroll", track)


static func _style_modal_folio(ui: Object, body: Control, narrow: bool) -> void:
	var modal: Variant = ui.get("_modal")
	if not (modal is Node):
		return
	var cur: Node = body
	var shell: PanelContainer = null
	while cur != null and cur != modal:
		if cur is PanelContainer:
			shell = cur as PanelContainer
		cur = cur.get_parent()
	if shell != null:
		var pad := Vector4(24.0, 22.0, 24.0, 22.0) if narrow else Vector4(36.0, 28.0, 36.0, 28.0)
		UiAaaAssets.attach_folio_frame(shell, false, false, pad)
