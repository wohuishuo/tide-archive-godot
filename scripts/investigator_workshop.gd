class_name InvestigatorWorkshop
extends RefCounted

const Catalog = preload("res://scripts/item_catalog.gd")
const Spells = preload("res://scripts/spell_catalog.gd")

const SKILLS := ["observe", "reason", "resolve", "fight", "agility"]
const NAMES := ["观察", "推理", "意志", "斗殴", "敏捷"]
const EXT_SKILLS := [
	"spot_hidden", "listen", "library_use", "occult",
	"psychology", "persuade", "stealth", "first_aid",
]
const EXT_NAMES := [
	"侦查", "聆听", "图书馆使用", "神秘学",
	"心理学", "说服", "潜行", "急救",
]
const PROFILES := [
	{"label": "急脚信使", "hp": 9, "luck": 55, "san": 55, "skills": [68, 49, 53, 25, 85], "ext": [68, 55, 40, 20, 45, 50, 70, 35]},
	{"label": "卷宗校对", "hp": 10, "luck": 50, "san": 60, "skills": [72, 82, 53, 30, 43], "ext": [72, 50, 82, 55, 53, 45, 30, 30]},
	{"label": "值班领队", "hp": 12, "luck": 60, "san": 65, "skills": [46, 49, 66, 72, 47], "ext": [46, 50, 40, 25, 66, 60, 35, 55]},
]
const ATTR_DEFS := [
	["str", "力量", "STR"],
	["con", "体质", "CON"],
	["siz", "体型", "SIZ"],
	["dex", "敏捷", "DEX"],
	["app", "外貌", "APP"],
	["int", "智力", "INT"],
	["pow", "意志", "POW"],
	["edu", "教育", "EDU"],
]
const DERIVED_DEFS := [
	["hp", "生命", "HP", Color("#c4283e")],
	["san", "理智", "SAN", Color("#7d5ba6")],
	["luck", "幸运", "LUCK", Color("#c8a566")],
	["mp", "魔法", "MP", Color("#3d8f72")],
]
const EDITABLE_EXT_ORDER := [
	"credit_rating",
	"spot_hidden", "listen", "library_use", "occult",
	"psychology", "persuade", "fast_talk", "intimidate",
	"charm", "stealth", "dodge", "brawl",
	"firearms", "first_aid", "medicine", "history",
	"locksmith", "mechanical_repair", "navigate", "track",
	"climb", "jump", "swim", "throw",
	"archaeology", "anthropology", "natural_world", "science",
	"electrical_repair", "drive_auto", "pilot", "disguise",
	"sleight_of_hand", "appraisal", "law",
]
const SKILL_FILTER_GROUPS := {
	"all": [],
	"occ": [],
	"investigate": ["spot_hidden", "listen", "library_use", "occult", "history", "archaeology", "anthropology", "natural_world", "science", "appraisal"],
	"social": ["credit_rating", "psychology", "persuade", "fast_talk", "intimidate", "charm", "disguise", "law"],
	"action": ["stealth", "dodge", "brawl", "firearms", "throw", "climb", "jump", "swim", "drive_auto", "pilot", "track", "navigate"],
	"craft": ["first_aid", "medicine", "locksmith", "mechanical_repair", "electrical_repair", "sleight_of_hand"],
}
const OCCUPATION_GEAR_KITS := {
	"journalist": ["相机", "笔记本", "打火机"],
	"doctor": ["手术包", "医用绷带", "手电筒"],
	"police_detective": ["手电筒", "笔记本", "急救包"],
	"professor": ["典籍参考书", "放大镜", "怀表"],
	"antiquarian": ["放大镜", "笔记本", "护身符"],
	"private_investigator": ["开锁工具", "相机", "手电筒"],
	"author": ["笔记本", "打火机", "怀表"],
	"veteran": ["急救包", "手电筒", "厚重皮夹克"],
	"occultist": ["护身符", "典籍参考书", "打火机"],
	"archaeologist": ["手电筒", "指南针", "攀岩绳索"],
}
const STARTER_GEAR_POOL := [
	"手电筒", "急救包", "手术包", "医用绷带",
	"相机", "放大镜", "笔记本", "开锁工具",
	"攀岩绳索", "指南针", "打火机", "厚重皮夹克",
	"防刺服", "护身符", "典籍参考书", "怀表", "双肩背包",
]
const ALTERNATIVE_WEAPONS := [
	{"name": "小型棍状物(警棍等)", "damage": "1d6", "skill": "brawl"},
	{"name": ".32(7.65mm)自动手枪", "damage": "1d8", "skill": "firearms"},
	{"name": ".38(9mm)左轮手枪", "damage": "1d10", "skill": "firearms"},
]
const TARGET_LABELS := {
	"combat": "战斗",
	"investigate": "调查",
	"ward": "防护",
}


class Coc7eController extends Node:
	var ui
	var for_cast := false
	var rng := RandomNumberGenerator.new()
	var occupations: Array[Dictionary] = []
	var attributes: Dictionary = {}
	var luck_val := 50
	var occupation: Dictionary = {}
	var weapon: Dictionary = {}
	var weapon_free := true
	var cart_items: Array[Dictionary] = []
	var updating := false
	var armory_slot_filter := "featured"
	var skill_filter := "all"

	var name_box: LineEdit
	var bio: TextEdit
	var stats_label: Label
	var derived_label: Label
	var occ_summary: Label
	var spells_label: Label
	var credit_label: Label
	var credit_tier_title: Label
	var weapon_label: Label
	var weapon_emblem_rect: TextureRect
	var weapon_flow: HFlowContainer
	var armory_budget_label: Label
	var armory_budget_bar: ProgressBar
	var armory_tabs_flow: HFlowContainer
	var armory_catalog_box: VBoxContainer
	var gear_summary: Label
	var gear_rows_box: VBoxContainer
	var budget_label: Label
	var occ_budget_bar: ProgressBar
	var int_budget_bar: ProgressBar
	var core_label: Label
	var notice: Label
	var prev_btn: Button
	var next_btn: Button
	var save_btn: Button

	var attr_cards: Dictionary = {}
	var derived_values: Dictionary = {}
	var skill_boxes: Dictionary = {}
	var skill_labels: Dictionary = {}
	var skill_bars: Dictionary = {}
	var skill_rows: Dictionary = {}
	var skill_filter_buttons: Dictionary = {}
	var occ_buttons: Dictionary = {}
	var occ_name_labels: Dictionary = {}
	var occ_credit_labels: Dictionary = {}
	var weapon_entries: Array[Dictionary] = []
	var armory_tab_buttons: Dictionary = {}
	var wizard_steps: Array[VBoxContainer] = []
	var wizard_tab_buttons: Array[Button] = []
	var wizard_step_idx := 0
	var _parent_scroll: ScrollContainer = null
	var _armory_dirty := true
	var _last_armory_tab := ""
	var _last_armory_tier := ""
	var _last_weapon_name := "__unset__"
	var _last_occ_id := "__unset__"
	var _wizard_ready := false
	var _skill_filter_ready := false
	var _armory_tab_ready := false
	var _step_skills_built := false
	var _step_gear_built := false
	var _ext_values: Dictionary = {}
	var _step_fade_tween: Tween = null


	func _exit_tree() -> void:
		if _step_fade_tween != null and _step_fade_tween.is_valid():
			_step_fade_tween.kill()
		_step_fade_tween = null
		for step: VBoxContainer in wizard_steps:
			if is_instance_valid(step):
				UiMotion.kill_motion(step)
				for child: Node in step.get_children():
					if child is Node:
						UiMotion.kill_motion(child)
		_parent_scroll = null
		occupations.clear()
		attributes.clear()
		occupation.clear()
		weapon.clear()
		cart_items.clear()
		attr_cards.clear()
		derived_values.clear()
		skill_boxes.clear()
		skill_labels.clear()
		skill_bars.clear()
		skill_rows.clear()
		skill_filter_buttons.clear()
		occ_buttons.clear()
		occ_name_labels.clear()
		occ_credit_labels.clear()
		weapon_entries.clear()
		armory_tab_buttons.clear()
		wizard_steps.clear()
		wizard_tab_buttons.clear()
		ui = null


	func setup(p_ui, p_for_cast: bool, body: VBoxContainer) -> void:
		ui = p_ui
		for_cast = p_for_cast
		if body != null and body.get_parent() is ScrollContainer:
			_parent_scroll = body.get_parent() as ScrollContainer
			_parent_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			# Reserve scrollbar lane permanently so switching Steps 1/2/3 or skill filters never jumps horizontally.
			_parent_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
		rng.randomize()
		occupations = Occupations.all()
		attributes = Occupations.roll_attributes(rng)
		luck_val = Occupations.roll_luck(rng)
		occupation = occupations[0]
		_reset_occ_loadout(false)

		# Classified Archival Dossier Header (armory_ledger_bg + stamp_classified.png)
		var banner := InvestigatorWorkshop._make_dossier_banner(
			ui,
			"DOSSIER · FORM 7E-1928",
			"调查员建档卷宗 · 三步核验"
		)
		body.add_child(banner)

		# Top Quick Action Strip (equal-width 3-column 8px-grid bar, generous bevel clearance)
		var top_bar := HBoxContainer.new()
		top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_bar.add_theme_constant_override("separation", 8)
		body.add_child(top_bar)
		var back_btn: Button = InvestigatorWorkshop._make_utility_plaque_btn(ui, "返回自定义创建", _on_back_custom)
		var reroll_btn: Button = InvestigatorWorkshop._make_utility_plaque_btn(ui, "重新掷骰", reroll)
		var alloc_btn: Button = InvestigatorWorkshop._make_utility_plaque_btn(ui, "自动分配技能点", apply_allocation)
		top_bar.add_child(back_btn)
		top_bar.add_child(reroll_btn)
		top_bar.add_child(alloc_btn)

		# Tactile 3-Tab Crimson-Velvet Bookmark Stepper (tab_ribbon_active.png)
		var step_bar := HBoxContainer.new()
		step_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		step_bar.add_theme_constant_override("separation", 6)
		body.add_child(step_bar)
		wizard_steps.clear()
		wizard_tab_buttons.clear()
		var step_titles := ["1. 职业", "2. 属性技能", "3. 信用配装"]
		for si in 3:
			var s_btn := Button.new()
			s_btn.text = step_titles[si]
			s_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			s_btn.custom_minimum_size.y = 60.0
			s_btn.add_theme_font_size_override("font_size", 19)
			var serif_font := InvestigatorWorkshop._display_font(ui)
			if serif_font != null:
				s_btn.add_theme_font_override("font", serif_font)
			s_btn.pressed.connect(set_wizard_step.bind(si))
			step_bar.add_child(s_btn)
			wizard_tab_buttons.append(s_btn)

			var s_box := VBoxContainer.new()
			s_box.add_theme_constant_override("separation", 12)
			s_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			body.add_child(s_box)
			wizard_steps.append(s_box)

		var step_occ := wizard_steps[0]

		name_box = InvestigatorWorkshop._make_line_edit(ui, "姓名", 60)
		bio = InvestigatorWorkshop._make_bio_edit("背景故事或调查契机（可选）", 66)
		occ_summary = ui._wrap("", UiThemeBuilder.PARCHMENT, 18)
		spells_label = ui._wrap("", UiThemeBuilder.BRASS_BRIGHT, 18)
		notice = ui._wrap("", UiThemeBuilder.CRIMSON_BRIGHT, 18)

		# ===== STEP 1: 职业 & 身份 =====
		step_occ.add_child(InvestigatorWorkshop._make_section_heading(ui, "调查员档案", "nav_notebook"))
		var id_card := InvestigatorWorkshop._make_ledger_card(UiThemeBuilder.SURFACE_CONTAINER, Color("#c8a56630"), 14, 10)
		var id_col := VBoxContainer.new()
		id_col.add_theme_constant_override("separation", 6)
		id_card.add_child(id_col)
		id_col.add_child(ui._label("姓名（必填）", 18, UiThemeBuilder.BRASS))
		id_col.add_child(name_box)
		id_col.add_child(ui._label("背景故事与契机（可选）", 18, UiThemeBuilder.MUTED))
		id_col.add_child(bio)
		step_occ.add_child(id_card)

		step_occ.add_child(InvestigatorWorkshop._make_section_heading(ui, "选择经典职业（点选职业铭牌）", "nav_cases"))
		var occ_grid := GridContainer.new()
		occ_grid.columns = 2
		occ_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		occ_grid.add_theme_constant_override("h_separation", 10)
		occ_grid.add_theme_constant_override("v_separation", 10)
		step_occ.add_child(occ_grid)
		for item: Dictionary in occupations:
			var oid := str(item["id"])
			var plaque := _build_occupation_plaque(item)
			occ_buttons[oid] = plaque
			occ_grid.add_child(plaque)

		# Selected Occupation Dossier Preview Card (with tilted gold wax seal)
		var occ_card := InvestigatorWorkshop._make_ledger_card(UiThemeBuilder.SURFACE_ELEVATED, UiThemeBuilder.BRASS, 16, 14, true)
		var occ_card_col := VBoxContainer.new()
		occ_card_col.add_theme_constant_override("separation", 8)
		occ_card.add_child(occ_card_col)
		var seal_row := HBoxContainer.new()
		seal_row.add_theme_constant_override("separation", 10)
		occ_card_col.add_child(seal_row)
		var seal_title: Label = ui._label("已选职业简档", 19, UiThemeBuilder.BRASS_BRIGHT)
		var credit_font := InvestigatorWorkshop._display_font(ui)
		if credit_font != null:
			seal_title.add_theme_font_override("font", credit_font)
		seal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seal_row.add_child(seal_title)
		var gold_seal := UiAaaAssets.ornament("wax_seal_gold")
		if gold_seal != null:
			var seal_rect := TextureRect.new()
			seal_rect.texture = gold_seal
			seal_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			seal_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			seal_rect.custom_minimum_size = Vector2(44.0, 44.0)
			seal_rect.pivot_offset = Vector2(22.0, 22.0)
			seal_rect.rotation = deg_to_rad(6.0)
			seal_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			seal_row.add_child(seal_rect)
		occ_card_col.add_child(occ_summary)
		occ_card_col.add_child(UiAaaAssets.make_divider(14.0, Color(1.0, 1.0, 1.0, 0.7)))
		var spell_hdr := HBoxContainer.new()
		spell_hdr.add_theme_constant_override("separation", 8)
		var spell_tex := UiAaaAssets.medallion("act_spell")
		if spell_tex != null:
			var s_ic := TextureRect.new()
			s_ic.texture = spell_tex
			s_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			s_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			s_ic.custom_minimum_size = Vector2(28.0, 28.0)
			s_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			spell_hdr.add_child(s_ic)
		spell_hdr.add_child(ui._label("初始神话法术", 18, UiThemeBuilder.BRASS))
		occ_card_col.add_child(spell_hdr)
		occ_card_col.add_child(spells_label)
		step_occ.add_child(occ_card)

		# ===== STEP 2 & STEP 3 are lazily built on first visit (cuts Workshop7e open cost ~70%!) =====

		# ===== Sticky Bottom Wizard Footer (Android M3 safe bottom clearance) =====
		body.add_child(UiAaaAssets.make_divider(18.0))
		body.add_child(notice)

		var step_nav := HBoxContainer.new()
		step_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		step_nav.add_theme_constant_override("separation", 10)
		body.add_child(step_nav)

		prev_btn = InvestigatorWorkshop._make_compact_action_btn(ui, "‹ 上一步", _on_prev_step, "steel")
		prev_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prev_btn.custom_minimum_size.y = 60.0
		step_nav.add_child(prev_btn)

		next_btn = InvestigatorWorkshop._make_compact_action_btn(ui, "下一步 ›", _on_next_step, "secondary")
		next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		next_btn.custom_minimum_size.y = 60.0
		step_nav.add_child(next_btn)

		save_btn = UiThemeBuilder.make_primary_btn("保存人物卡", "nav_save", false)
		save_btn.custom_minimum_size.y = 74.0 if ui._portrait else 58.0
		save_btn.pressed.connect(save_character)
		body.add_child(save_btn)

		var insets := UiThemeBuilder.safe_insets(body, 28.0, 0.0)
		var bot_pad := Control.new()
		bot_pad.custom_minimum_size.y = clampf(float(insets.get("bottom", 28.0)), 16.0, 48.0)
		bot_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(bot_pad)

		_armory_dirty = true
		apply_allocation(false)
		set_wizard_step(0)
		_wizard_ready = true


	func _ensure_step_skills_built() -> void:
		if _step_skills_built or wizard_steps.size() < 2:
			return
		_step_skills_built = true
		var step_skills := wizard_steps[1]
		stats_label = ui._wrap("", UiThemeBuilder.PARCHMENT, 18)
		stats_label.visible = false
		derived_label = ui._wrap("", UiThemeBuilder.BRASS, 18)
		derived_label.visible = false
		budget_label = ui._wrap("", UiThemeBuilder.BRASS_BRIGHT, 18)
		core_label = ui._wrap("", UiThemeBuilder.ABYSS_TEAL, 18)
		step_skills.add_child(InvestigatorWorkshop._make_section_heading(ui, "基础属性（3d6×5 / (2d6+6)×5）", "act_counter"))
		var attr_grid := GridContainer.new()
		attr_grid.columns = 2
		attr_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		attr_grid.add_theme_constant_override("h_separation", 10)
		attr_grid.add_theme_constant_override("v_separation", 10)
		step_skills.add_child(attr_grid)
		for def: Array in ATTR_DEFS:
			var a_key := str(def[0])
			var info := InvestigatorWorkshop._make_attr_bar_card(ui, str(def[1]), str(def[2]))
			attr_cards[a_key] = info
			attr_grid.add_child(info["card"])

		var derived_row := HBoxContainer.new()
		derived_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		derived_row.add_theme_constant_override("separation", 8)
		step_skills.add_child(derived_row)
		for d_def: Array in DERIVED_DEFS:
			var d_key := str(d_def[0])
			var d_card := InvestigatorWorkshop._make_derived_chip(ui, str(d_def[1]), str(d_def[2]), d_def[3])
			derived_values[d_key] = d_card["val"]
			derived_row.add_child(d_card["card"])

		step_skills.add_child(stats_label)
		step_skills.add_child(derived_label)
		step_skills.add_child(UiAaaAssets.make_divider(18.0))

		step_skills.add_child(InvestigatorWorkshop._make_section_heading(ui, "技能点分配（37 项 CoC 7e）", "nav_deduce"))
		var budget_card := InvestigatorWorkshop._make_ledger_card(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.BRASS_DIM, 14, 12)
		var b_col := VBoxContainer.new()
		b_col.add_theme_constant_override("separation", 8)
		budget_card.add_child(b_col)
		b_col.add_child(budget_label)
		occ_budget_bar = InvestigatorWorkshop._make_slim_bar(UiThemeBuilder.BRASS, 10.0)
		int_budget_bar = InvestigatorWorkshop._make_slim_bar(UiThemeBuilder.EMERALD, 10.0)
		b_col.add_child(occ_budget_bar)
		b_col.add_child(int_budget_bar)
		b_col.add_child(core_label)
		step_skills.add_child(budget_card)

		var sk_filter_flow := HFlowContainer.new()
		sk_filter_flow.add_theme_constant_override("h_separation", 6)
		sk_filter_flow.add_theme_constant_override("v_separation", 6)
		step_skills.add_child(sk_filter_flow)
		for tab_def: Array in [
			["all", "全部(36)"],
			["occ", "本职与信用"],
			["investigate", "侦查与学识"],
			["social", "交涉与心理"],
			["action", "战斗与行动"],
			["craft", "医疗与工艺"],
		]:
			var fid := str(tab_def[0])
			var fbtn := Button.new()
			fbtn.text = str(tab_def[1])
			fbtn.custom_minimum_size.y = 48.0
			fbtn.add_theme_font_size_override("font_size", 18)
			fbtn.pressed.connect(set_skill_filter.bind(fid))
			skill_filter_buttons[fid] = fbtn
			sk_filter_flow.add_child(fbtn)

		var skill_list_box := VBoxContainer.new()
		skill_list_box.add_theme_constant_override("separation", 4)
		skill_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		step_skills.add_child(skill_list_box)

		var row_idx := 0
		var bases := Occupations.base_skills(int(attributes.get("dex", 0)))
		updating = true
		for key: String in EDITABLE_EXT_ORDER:
			var row_panel := PanelContainer.new()
			row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_panel.add_theme_stylebox_override("panel", InvestigatorWorkshop._get_row_sb(row_idx % 2 == 0))
			skill_list_box.add_child(row_panel)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_panel.add_child(row)

			var left_col := VBoxContainer.new()
			left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			left_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			left_col.add_theme_constant_override("separation", 5)
			row.add_child(left_col)

			var lbl: Label = ui._label(Occupations.SKILL_NAMES.get(key, key), 18, UiThemeBuilder.PARCHMENT)
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			left_col.add_child(lbl)
			skill_labels[key] = lbl

			var sk_bar := InvestigatorWorkshop._make_slim_bar(UiThemeBuilder.BRASS, 6.0)
			left_col.add_child(sk_bar)
			skill_bars[key] = sk_bar

			var spin: SpinBox = InvestigatorWorkshop._make_spinbox(ui, 0, 99)
			spin.custom_minimum_size = Vector2(124.0, 56.0 if ui._portrait else 44.0)
			spin.size_flags_horizontal = Control.SIZE_SHRINK_END
			spin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			spin.min_value = int(bases[key])
			spin.max_value = 99
			spin.value = int(_ext_values.get(key, bases[key]))
			spin.value_changed.connect(_on_skill_value_changed.bind(key))
			row.add_child(spin)
			skill_boxes[key] = spin
			skill_rows[key] = row_panel
			row_idx += 1
		updating = false
		_skill_filter_ready = false
		set_skill_filter(skill_filter)
		_skill_filter_ready = true
		refresh_summary()


	func _ensure_step_gear_built() -> void:
		if _step_gear_built or wizard_steps.size() < 3:
			return
		_step_gear_built = true
		var step_gear := wizard_steps[2]
		credit_tier_title = ui._label("", 22, UiThemeBuilder.BRASS_BRIGHT)
		var credit_font := InvestigatorWorkshop._display_font(ui)
		if credit_font != null:
			credit_tier_title.add_theme_font_override("font", credit_font)
		credit_label = ui._wrap("", UiThemeBuilder.PARCHMENT, 18)
		weapon_label = ui._wrap("", UiThemeBuilder.PARCHMENT, 18)
		weapon_flow = HFlowContainer.new()
		weapon_flow.add_theme_constant_override("h_separation", 8)
		weapon_flow.add_theme_constant_override("v_separation", 8)
		armory_budget_label = ui._wrap("", UiThemeBuilder.BRASS_BRIGHT, 18)
		armory_tabs_flow = HFlowContainer.new()
		armory_tabs_flow.add_theme_constant_override("h_separation", 6)
		armory_tabs_flow.add_theme_constant_override("v_separation", 6)
		armory_catalog_box = VBoxContainer.new()
		armory_catalog_box.add_theme_constant_override("separation", 6)
		gear_summary = ui._wrap("", UiThemeBuilder.BRASS, 18)
		gear_rows_box = VBoxContainer.new()
		gear_rows_box.add_theme_constant_override("separation", 6)
		step_gear.add_child(InvestigatorWorkshop._make_section_heading(ui, "信用评级与购买力预算", "nav_cases"))
		var credit_card := InvestigatorWorkshop._make_ledger_card(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.BRASS, 0, 0, false, "armory_ledger_bg")
		var c_pad := MarginContainer.new()
		c_pad.add_theme_constant_override("margin_left", 16)
		c_pad.add_theme_constant_override("margin_right", 16)
		c_pad.add_theme_constant_override("margin_top", 12)
		c_pad.add_theme_constant_override("margin_bottom", 12)
		credit_card.add_child(c_pad)
		var c_col := VBoxContainer.new()
		c_col.add_theme_constant_override("separation", 8)
		c_pad.add_child(c_col)
		c_col.add_child(credit_tier_title)
		c_col.add_child(credit_label)
		var credit_bar := HFlowContainer.new()
		c_col.add_child(credit_bar)
		credit_bar.add_child(InvestigatorWorkshop._make_compact_action_btn(ui, "套用职业推荐信用", apply_recommended_credit, "secondary", "act_evac"))
		step_gear.add_child(credit_card)

		step_gear.add_child(InvestigatorWorkshop._make_section_heading(ui, "主手武器槽位", "act_attack"))
		var weapon_card := InvestigatorWorkshop._make_ledger_card(UiThemeBuilder.SURFACE_ELEVATED, UiThemeBuilder.BRASS_DIM, 14, 12)
		var w_top := HBoxContainer.new()
		w_top.add_theme_constant_override("separation", 12)
		weapon_card.add_child(w_top)
		var socket := PanelContainer.new()
		socket.custom_minimum_size = Vector2(88.0, 88.0)
		socket.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		socket.add_theme_stylebox_override("panel", UiAaaAssets.shared_plate_stylebox("slot_socket_frame", Color.WHITE, Vector4(12, 12, 12, 12)))
		weapon_emblem_rect = TextureRect.new()
		weapon_emblem_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		weapon_emblem_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		weapon_emblem_rect.custom_minimum_size = Vector2(56.0, 56.0)
		weapon_emblem_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		socket.add_child(weapon_emblem_rect)
		w_top.add_child(socket)
		var w_info_col := VBoxContainer.new()
		w_info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w_info_col.alignment = BoxContainer.ALIGNMENT_CENTER
		w_info_col.add_theme_constant_override("separation", 6)
		w_info_col.add_child(weapon_label)
		w_top.add_child(w_info_col)
		step_gear.add_child(weapon_card)
		step_gear.add_child(weapon_flow)

		step_gear.add_child(UiAaaAssets.make_divider(18.0))
		step_gear.add_child(InvestigatorWorkshop._make_section_heading(ui, "自由配装军械库", "nav_bag"))
		var ab_card := InvestigatorWorkshop._make_ledger_card(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.BRASS_DIM, 14, 10)
		var ab_col := VBoxContainer.new()
		ab_col.add_theme_constant_override("separation", 6)
		ab_col.add_child(armory_budget_label)
		armory_budget_bar = InvestigatorWorkshop._make_slim_bar(UiThemeBuilder.EMERALD, 10.0)
		ab_col.add_child(armory_budget_bar)
		ab_card.add_child(ab_col)
		step_gear.add_child(ab_card)

		step_gear.add_child(armory_tabs_flow)
		for tab_def: Array in [
			["featured", "常用精选"],
			["weapon", "武器"],
			["armor", "护甲"],
			["tool", "调查工具"],
			["medical", "医疗物资"],
		]:
			var tid := str(tab_def[0])
			var tbtn := Button.new()
			tbtn.text = str(tab_def[1])
			tbtn.custom_minimum_size.y = 50.0
			tbtn.add_theme_font_size_override("font_size", 18)
			tbtn.pressed.connect(set_armory_tab.bind(tid))
			armory_tab_buttons[tid] = tbtn
			armory_tabs_flow.add_child(tbtn)
		armory_tabs_flow.add_child(InvestigatorWorkshop._make_compact_action_btn(ui, "恢复职业套装", _on_reset_occ_kit, "steel"))
		armory_tabs_flow.add_child(InvestigatorWorkshop._make_compact_action_btn(ui, "清空购物车", _on_clear_cart, "danger"))

		step_gear.add_child(armory_catalog_box)
		step_gear.add_child(UiAaaAssets.make_divider(16.0))
		step_gear.add_child(gear_summary)
		step_gear.add_child(gear_rows_box)

		rebuild_weapon_buttons()
		_armory_tab_ready = false
		set_armory_tab(armory_slot_filter)
		_armory_tab_ready = true
		_last_weapon_name = "__unset__"
		refresh_summary()
		refresh_weapon_card()
		refresh_budget_and_cart()
		rebuild_armory_catalog(true)


	func _build_occupation_plaque(item: Dictionary) -> Button:
		var oid := str(item["id"])
		var btn := Button.new()
		btn.text = str(item["name"])
		btn.custom_minimum_size.y = 84.0
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Hide default single-line text so clean 2-line plaque overlay renders while preserving btn.text.
		btn.add_theme_color_override("font_color", Color.TRANSPARENT)
		btn.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
		btn.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
		btn.add_theme_color_override("font_focus_color", Color.TRANSPARENT)
		btn.add_theme_color_override("font_disabled_color", Color.TRANSPARENT)
		btn.pressed.connect(select_occupation.bind(item))
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.add_theme_constant_override("margin_left", 44)
		margin.add_theme_constant_override("margin_right", 44)
		margin.add_theme_constant_override("margin_top", 14)
		margin.add_theme_constant_override("margin_bottom", 14)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(margin)

		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 2)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_child(col)

		var name_lbl := Label.new()
		name_lbl.text = str(item["name"])
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 21)
		name_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sf := InvestigatorWorkshop._display_font(ui)
		if sf != null:
			name_lbl.add_theme_font_override("font", sf)
		col.add_child(name_lbl)
		occ_name_labels[oid] = name_lbl

		var cr_lbl := Label.new()
		cr_lbl.text = "信用 %s" % str(item.get("credit", "0"))
		cr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cr_lbl.add_theme_font_size_override("font_size", 18)
		cr_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
		cr_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(cr_lbl)
		occ_credit_labels[oid] = cr_lbl

		UiMotion.attach_press_juice(btn, 0.97, 1.015, false, UiThemeBuilder.motion_enabled(ui))
		return btn


	func _style_occupation_plaques() -> void:
		var active_id := str(occupation.get("id", ""))
		if active_id == _last_occ_id:
			return
		var prev_id := _last_occ_id
		_last_occ_id = active_id
		var targets: Array = occ_buttons.keys() if prev_id == "__unset__" else [prev_id, active_id]
		for raw_id: Variant in targets:
			var occ_id := str(raw_id)
			if not occ_buttons.has(occ_id):
				continue
			var btn: Button = occ_buttons[occ_id]
			var is_sel := (occ_id == active_id)
			btn.disabled = is_sel
			var st := InvestigatorWorkshop._get_occ_states(is_sel)
			btn.add_theme_stylebox_override("normal", st["normal"])
			btn.add_theme_stylebox_override("hover", st["hover"])
			btn.add_theme_stylebox_override("pressed", st["pressed"])
			btn.add_theme_stylebox_override("disabled", st["disabled"])
			var n_lbl: Label = occ_name_labels.get(occ_id)
			var c_lbl: Label = occ_credit_labels.get(occ_id)
			if n_lbl != null:
				n_lbl.add_theme_color_override("font_color", Color("#fff6e4") if is_sel else UiThemeBuilder.PARCHMENT)
			if c_lbl != null:
				c_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if is_sel else UiThemeBuilder.BRASS)


	func _on_prev_step() -> void:
		set_wizard_step(wizard_step_idx - 1)


	func _on_next_step() -> void:
		set_wizard_step(wizard_step_idx + 1)


	func set_wizard_step(idx: int) -> void:
		var next_idx := clampi(idx, 0, maxi(0, wizard_steps.size() - 1))
		if _wizard_ready and next_idx == wizard_step_idx:
			return
		var prev_idx := wizard_step_idx
		wizard_step_idx = next_idx
		if _step_fade_tween != null and _step_fade_tween.is_valid():
			_step_fade_tween.kill()
		_step_fade_tween = null
		if prev_idx >= 0 and prev_idx < wizard_steps.size():
			var prev_step := wizard_steps[prev_idx]
			UiMotion.kill_motion(prev_step)
			prev_step.modulate.a = 1.0
			for child: Node in prev_step.get_children():
				if child is Control and not str(child.name).begins_with("_"):
					var cc := child as Control
					cc.scale = Vector2.ONE
					cc.modulate.a = 1.0
		for i in wizard_steps.size():
			wizard_steps[i].visible = (i == wizard_step_idx)
		for i in wizard_tab_buttons.size():
			var active := (i == wizard_step_idx)
			InvestigatorWorkshop._style_bookmark_tab(wizard_tab_buttons[i], active, 10, 8)
		if prev_btn != null:
			prev_btn.visible = (wizard_step_idx > 0)
		if next_btn != null:
			next_btn.visible = (wizard_step_idx < wizard_steps.size() - 1)
		if _wizard_ready and is_instance_valid(_parent_scroll):
			if _parent_scroll.has_method("scroll_to_top"):
				_parent_scroll.call("scroll_to_top")
			else:
				_parent_scroll.scroll_vertical = 0
		if wizard_step_idx == 1:
			_ensure_step_skills_built()
		elif wizard_step_idx == 2:
			_ensure_step_gear_built()
			refresh_weapon_card()
			refresh_budget_and_cart()
			if _armory_dirty:
				rebuild_armory_catalog(false)
		if _wizard_ready and wizard_steps.size() > wizard_step_idx:
			var cur_step := wizard_steps[wizard_step_idx]
			if UiThemeBuilder.motion_enabled(ui) and DisplayServer.get_name() != "headless":
				# Subtle non-blank settle fade (never drops to alpha=0.0, eliminates 1-frame blank body flash!).
				cur_step.modulate.a = 0.86
				_step_fade_tween = create_tween().bind_node(cur_step)
				_step_fade_tween.tween_property(cur_step, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			else:
				cur_step.modulate.a = 1.0


	func _on_back_custom() -> void:
		var target_ui = ui
		var target_cast := for_cast
		if target_ui != null:
			InvestigatorWorkshop.show(target_ui, target_cast)


	func _on_skill_value_changed(val: float, key: String = "") -> void:
		if updating:
			return
		if not key.is_empty():
			_ext_values[key] = int(val)
		refresh_summary()
		if key == "credit_rating":
			var cur_tier := str(_current_budget()["max_shop_tier"])
			if cur_tier != _last_armory_tier:
				_armory_dirty = true
			if _step_gear_built and wizard_step_idx == 2:
				refresh_budget_and_cart()
				if _armory_dirty:
					rebuild_armory_catalog(false)


	func _on_reset_occ_kit() -> void:
		_reset_occ_loadout(true)


	func _on_clear_cart() -> void:
		weapon = {}
		weapon_free = true
		cart_items.clear()
		refresh_weapon_card()
		refresh_budget_and_cart()


	func _reset_occ_loadout(do_refresh: bool) -> void:
		weapon = occupation.get("weapon", {}).duplicate(true)
		weapon_free = true
		cart_items.clear()
		var occ_id := str(occupation.get("id", ""))
		for starter: Dictionary in InvestigatorWorkshop.default_gear_for_occupation(occ_id):
			cart_items.append({"name": starter["name"], "qty": int(starter.get("qty", 1)), "free": true})
		if do_refresh:
			refresh_weapon_card()
			refresh_budget_and_cart()


	func reroll() -> void:
		attributes = Occupations.roll_attributes(rng)
		luck_val = Occupations.roll_luck(rng)
		apply_allocation(true)


	func select_occupation(chosen: Dictionary) -> void:
		occupation = chosen.duplicate(true)
		_reset_occ_loadout(false)
		_last_weapon_name = "__unset__"
		if _step_gear_built:
			rebuild_weapon_buttons()
		apply_allocation(_step_gear_built)


	func set_skill_filter(group_id: String) -> void:
		if not _step_skills_built:
			skill_filter = group_id
			_ensure_step_skills_built()
			return
		if _skill_filter_ready and group_id == skill_filter:
			return
		skill_filter = group_id
		for fid: String in skill_filter_buttons:
			var btn: Button = skill_filter_buttons[fid]
			var active := (fid == skill_filter)
			btn.disabled = active
			InvestigatorWorkshop._style_bookmark_tab(btn, active, 12, 8)
			if active:
				btn.add_theme_stylebox_override("disabled", InvestigatorWorkshop._get_tab_active_disabled_sb())
			btn.add_theme_color_override("font_disabled_color", Color("#fff6e4"))
		var occ_skills: Array = occupation.get("skills", [])
		var allowed_list: Array = SKILL_FILTER_GROUPS.get(group_id, [])
		for key: String in EDITABLE_EXT_ORDER:
			var row: Control = skill_rows.get(key)
			if row == null:
				continue
			if group_id == "all":
				row.visible = true
			elif group_id == "occ":
				row.visible = (key == "credit_rating") or (key in occ_skills)
			else:
				row.visible = key in allowed_list


	func set_armory_tab(tab_id: String) -> void:
		if not _step_gear_built:
			armory_slot_filter = tab_id
			_armory_dirty = true
			_ensure_step_gear_built()
			return
		if _armory_tab_ready and tab_id == armory_slot_filter:
			return
		armory_slot_filter = tab_id
		_armory_dirty = true
		for tid: String in armory_tab_buttons:
			var btn: Button = armory_tab_buttons[tid]
			var active := (tid == armory_slot_filter)
			btn.disabled = active
			InvestigatorWorkshop._style_bookmark_tab(btn, active, 12, 8)
			if active:
				btn.add_theme_stylebox_override("disabled", InvestigatorWorkshop._get_tab_active_disabled_sb())
			btn.add_theme_color_override("font_disabled_color", Color("#fff6e4"))
		if _wizard_ready and wizard_step_idx == 2:
			rebuild_armory_catalog(false)


	func apply_recommended_credit() -> void:
		var rng_bounds := Occupations.credit_range(occupation)
		var target_cr := int(round((rng_bounds[0] + rng_bounds[1]) / 2.0))
		var cur_cr := int(_ext_values.get("credit_rating", 0))
		var delta := target_cr - cur_cr
		if delta == 0:
			return
		updating = true
		if delta > 0:
			var occ_skills: Array = occupation.get("skills", [])
			var bases := Occupations.base_skills(int(attributes.get("dex", 0)))
			var current_ext := _collect_skills()
			var check := Occupations.validate_point_allocation(attributes, occupation, current_ext)
			var free_pts := int(check.get("remaining", 0)) if check.get("ok", false) else 0
			var need := maxi(0, delta - free_pts)
			if need > 0:
				for i in range(occ_skills.size() - 1, -1, -1):
					var sk := str(occ_skills[i])
					var cur_v := int(_ext_values.get(sk, bases.get(sk, 0)))
					var can_drop := cur_v - int(bases.get(sk, 0))
					var drop := mini(can_drop, need)
					if drop > 0:
						var nv := cur_v - drop
						_ext_values[sk] = nv
						var sp: SpinBox = skill_boxes.get(sk)
						if sp != null:
							sp.value = nv
						need -= drop
					if need <= 0:
						break
		var final_cr := clampi(target_cr, 0, 99)
		_ext_values["credit_rating"] = final_cr
		var cr_spin: SpinBox = skill_boxes.get("credit_rating")
		if cr_spin != null:
			cr_spin.value = final_cr
		updating = false
		refresh_summary()
		if _step_gear_built:
			refresh_loadout()


	func apply_allocation(do_refresh_loadout: bool = true) -> void:
		updating = true
		var bases := Occupations.base_skills(int(attributes.get("dex", 0)))
		var allocated := Occupations.allocate_skills(attributes, occupation)
		var ext: Dictionary = allocated["skills_ext"]
		var cr_bounds := Occupations.credit_range(occupation)
		var seed_cr := mini(cr_bounds[0], int(allocated.get("occ_budget", 0)))
		if seed_cr > 0:
			var need := seed_cr
			var occ_skills: Array = occupation.get("skills", [])
			for i in range(occ_skills.size() - 1, -1, -1):
				var sk := str(occ_skills[i])
				var can_drop := int(ext.get(sk, 0)) - int(bases.get(sk, 0))
				var drop := mini(can_drop, need)
				if drop > 0:
					ext[sk] = int(ext[sk]) - drop
					need -= drop
				if need <= 0:
					break
			ext["credit_rating"] = seed_cr - need
		_ext_values = ext.duplicate(true)
		if _step_skills_built:
			for key: String in EDITABLE_EXT_ORDER:
				var spin: SpinBox = skill_boxes[key]
				spin.min_value = int(bases[key])
				spin.max_value = 99
				spin.value = int(_ext_values.get(key, bases[key]))
		_style_occupation_plaques()
		updating = false
		if _step_skills_built and _skill_filter_ready:
			var prev_f := skill_filter
			_skill_filter_ready = false
			set_skill_filter(prev_f)
			_skill_filter_ready = true
		refresh_summary()
		if str(_current_budget()["max_shop_tier"]) != _last_armory_tier:
			_armory_dirty = true
		if do_refresh_loadout and _step_gear_built:
			refresh_weapon_card()
			refresh_budget_and_cart()
			if wizard_step_idx == 2 and _armory_dirty:
				rebuild_armory_catalog(false)


	func _collect_skills() -> Dictionary:
		var ext := Occupations.base_skills(int(attributes.get("dex", 0)))
		for key: String in _ext_values:
			ext[key] = int(_ext_values[key])
		if _step_skills_built:
			for key: String in skill_boxes:
				ext[key] = int((skill_boxes[key] as SpinBox).value)
				_ext_values[key] = ext[key]
		return ext


	func _current_budget() -> Dictionary:
		var cr := int(_ext_values.get("credit_rating", 0))
		if _step_skills_built:
			var cr_spin: SpinBox = skill_boxes.get("credit_rating")
			if cr_spin != null:
				cr = int(cr_spin.value)
		return Catalog.credit_to_budget(cr)


	func _cart_total_cost() -> int:
		var total := 0
		var w_name := str(weapon.get("name", "")).strip_edges()
		if not w_name.is_empty() and not weapon_free:
			total += int(Catalog.lookup(w_name).get("cost", 0))
		for entry: Dictionary in cart_items:
			if bool(entry.get("free", false)):
				continue
			var item_name := str(entry.get("name", ""))
			var qty := int(entry.get("qty", 1))
			total += int(Catalog.lookup(item_name).get("cost", 0)) * qty
		return total


	func refresh_summary() -> void:
		var derived := Occupations.derived_stats(attributes, luck_val)
		if stats_label != null:
			stats_label.text = "力量 %d   体质 %d   体型 %d   敏捷 %d\n外貌 %d   智力 %d   意志 %d   教育 %d" % [
				attributes["str"], attributes["con"], attributes["siz"], attributes["dex"],
				attributes["app"], attributes["int"], attributes["pow"], attributes["edu"],
			]
		if derived_label != null:
			derived_label.text = "生命 %d   /   初始理智 %d   /   幸运 %d   /   魔法 %d" % [
				derived["hp"], derived["san"], derived["luck"], derived["mp"],
			]

		# Update visual attribute progress bars
		for def: Array in ATTR_DEFS:
			var a_key := str(def[0])
			var info: Dictionary = attr_cards.get(a_key, {})
			if info.is_empty():
				continue
			var val := int(attributes.get(a_key, 0))
			var val_lbl: Label = info["val"]
			var bar: ProgressBar = info["bar"]
			var tier_col := UiThemeBuilder.EMERALD if val >= 70 else (UiThemeBuilder.BRASS if val >= 45 else UiThemeBuilder.CRIMSON_BRIGHT)
			val_lbl.text = str(val)
			val_lbl.add_theme_color_override("font_color", tier_col.lightened(0.22))
			bar.value = clampf(float(val), 0.0, 100.0)
			InvestigatorWorkshop._set_bar_fill(bar, tier_col)

		for d_def: Array in DERIVED_DEFS:
			var d_key := str(d_def[0])
			var d_lbl: Label = derived_values.get(d_key)
			if d_lbl != null:
				d_lbl.text = str(derived.get(d_key, 0))

		occ_summary.text = "%s（推荐信用 %s）· %s" % [occupation["name"], occupation["credit"], occupation["summary"]]

		var start_spells := Occupations.starting_spells(str(occupation.get("id", "")))
		if start_spells.is_empty():
			spells_label.text = "无初始法术（可在调查中研读残卷习得）"
			spells_label.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
		else:
			var parts := PackedStringArray()
			for sid: String in start_spells:
				var sp := Spells.get_spell(sid)
				if not sp.is_empty():
					var t_lbl := str(TARGET_LABELS.get(str(sp.get("target", "")), "秘仪"))
					parts.append("【%s】%s · MP%d / SAN%d\n%s" % [
						str(sp.get("name", sid)),
						t_lbl,
						int(sp.get("mp_cost", 0)),
						int(sp.get("san_cost", 0)),
						str(sp.get("description", "")),
					])
			spells_label.text = "\n".join(parts)
			spells_label.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)

		var current_ext := _collect_skills()
		var split := Occupations.split_point_allocation(attributes, occupation, current_ext)
		var breakdown: Dictionary = split["breakdown"]
		if _step_skills_built:
			for key: String in EDITABLE_EXT_ORDER:
				var lbl: Label = skill_labels[key]
				var info: Dictionary = breakdown.get(key, {})
				var is_occ := bool(info.get("is_occ", false))
				var prefix := "★ " if is_occ else ""
				var sk_name := str(Occupations.SKILL_NAMES.get(key, key))
				var total_val := int(info.get("total", 0))
				lbl.text = "%s%s  %d  （基%d + 职%d + 兴%d）" % [
					prefix, sk_name, total_val,
					int(info.get("base", 0)),
					int(info.get("occ", 0)),
					int(info.get("interest", 0)),
				]
				lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if is_occ else UiThemeBuilder.PARCHMENT)
				var sk_bar: ProgressBar = skill_bars.get(key)
				if sk_bar != null:
					sk_bar.value = clampf(float(total_val), 0.0, 99.0)
					var b_col := UiThemeBuilder.EMERALD if total_val >= 70 else (UiThemeBuilder.BRASS if is_occ else Color("#6e5935"))
					InvestigatorWorkshop._set_bar_fill(sk_bar, b_col)

		var occ_spent := int(split["occ_spent"])
		var occ_bud := maxi(1, int(split["occ_budget"]))
		var int_spent := int(split["int_spent"])
		var int_bud := maxi(1, int(split["int_budget"]))
		if occ_budget_bar != null:
			occ_budget_bar.max_value = float(occ_bud)
			occ_budget_bar.value = clampf(float(occ_spent), 0.0, float(occ_bud))
			var o_col := UiThemeBuilder.CRIMSON_BRIGHT if occ_spent > int(split["occ_budget"]) else UiThemeBuilder.BRASS
			InvestigatorWorkshop._set_bar_fill(occ_budget_bar, o_col)
		if int_budget_bar != null:
			int_budget_bar.max_value = float(int_bud)
			int_budget_bar.value = clampf(float(int_spent), 0.0, float(int_bud))
			var i_col := UiThemeBuilder.CRIMSON_BRIGHT if int_spent > int(split["int_budget"]) else UiThemeBuilder.EMERALD
			InvestigatorWorkshop._set_bar_fill(int_budget_bar, i_col)

		var check := Occupations.validate_point_allocation(attributes, occupation, current_ext)
		if check.ok:
			if budget_label != null:
				budget_label.text = "职业点 %d/%d（剩 %d） · 兴趣点 %d/%d（剩 %d）" % [
					occ_spent, int(split["occ_budget"]), int(split["occ_remaining"]),
					int_spent, int(split["int_budget"]), int(split["int_remaining"]),
				]
				budget_label.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
			notice.text = ""
		else:
			if budget_label != null:
				budget_label.text = "职业点 %d / 兴趣点 %d · %s" % [
					int(split["occ_budget"]), int(split["int_budget"]), str(check.error),
				]
				budget_label.add_theme_color_override("font_color", UiThemeBuilder.CRIMSON_BRIGHT)

		if credit_tier_title != null and credit_label != null:
			var budget := _current_budget()
			credit_tier_title.text = "信用评级 %d · %s" % [int(budget["credit_rating"]), str(budget["level_name"])]
			credit_label.text = "消费 $%d  ·  初始现金 $%d  ·  资产 $%d\n商店权限：%s  ·  贿赂层级 Lv.%d" % [
				int(budget["spending"]),
				int(budget["cash"]),
				int(budget["assets"]),
				Catalog.tier_label(str(budget["max_shop_tier"])),
				int(budget["bribe_tier"]),
			]

		if core_label != null:
			var core := Occupations.derive_core_skills(current_ext, attributes)
			core_label.text = "核心能力：观察 %d · 推理 %d · 意志 %d · 斗殴 %d · 敏捷 %d" % [
				core["observe"], core["reason"], core["resolve"], core["fight"], core["agility"],
			]


	func rebuild_weapon_buttons() -> void:
		InvestigatorWorkshop._clear_node_children(weapon_flow)
		weapon_entries.clear()
		var occ_weapon: Dictionary = occupation.get("weapon", {})
		var options: Array[Dictionary] = []
		if not occ_weapon.is_empty():
			options.append({"label": "职业武器：%s（配发）" % str(occ_weapon.get("name", "")), "weapon": occ_weapon.duplicate(true), "free": true})
		for alt: Dictionary in ALTERNATIVE_WEAPONS:
			if str(alt.get("name", "")) != str(occ_weapon.get("name", "")):
				var cost := int(Catalog.lookup(str(alt["name"])).get("cost", 0))
				options.append({"label": "%s ($%d)" % [str(alt["name"]), cost], "weapon": alt.duplicate(true), "free": false})
		options.append({"label": "徒手（不携武器）", "weapon": {}, "free": true})
		for opt: Dictionary in options:
			var w_opt: Dictionary = opt["weapon"]
			var is_free := bool(opt["free"])
			var btn := Button.new()
			btn.text = str(opt["label"])
			btn.custom_minimum_size.y = 52.0
			btn.add_theme_font_size_override("font_size", 18)
			btn.pressed.connect(select_weapon.bind(w_opt, is_free))
			UiMotion.attach_press_juice(btn, 0.968, 1.012, false, UiThemeBuilder.motion_enabled(ui))
			weapon_flow.add_child(btn)
			weapon_entries.append({"button": btn, "weapon": w_opt})


	func select_weapon(w_opt: Dictionary, is_free: bool) -> void:
		weapon = w_opt.duplicate(true)
		weapon_free = is_free
		refresh_weapon_card()
		refresh_budget_and_cart()


	func add_cart_item(item_name: String) -> void:
		for entry: Dictionary in cart_items:
			if str(entry.get("name", "")) == item_name and not bool(entry.get("free", false)):
				entry["qty"] = mini(9, int(entry.get("qty", 1)) + 1)
				refresh_budget_and_cart()
				return
		cart_items.append({"name": item_name, "qty": 1, "free": false})
		refresh_budget_and_cart()


	func adjust_cart_qty(idx: int, delta: int) -> void:
		if idx >= 0 and idx < cart_items.size():
			var next := int((cart_items[idx] as Dictionary).get("qty", 1)) + delta
			if next <= 0:
				cart_items.remove_at(idx)
			else:
				(cart_items[idx] as Dictionary)["qty"] = mini(9, next)
		refresh_budget_and_cart()


	func refresh_loadout() -> void:
		if not _step_gear_built:
			return
		refresh_weapon_card()
		refresh_budget_and_cart()
		rebuild_armory_catalog(true)


	func refresh_weapon_card() -> void:
		if not _step_gear_built:
			return
		var w_name := str(weapon.get("name", "")).strip_edges()
		if w_name.is_empty():
			weapon_label.text = "徒手 · 未携主手武器\n可在下方切换或从军械库选购"
			if weapon_emblem_rect != null:
				weapon_emblem_rect.texture = UiAaaAssets.medallion("act_attack")
				weapon_emblem_rect.modulate = Color(0.65, 0.62, 0.58, 0.55)
		else:
			var w_skill := str(Occupations.SKILL_NAMES.get(weapon.get("skill", ""), weapon.get("skill", "")))
			var cost_tag := "职业配发" if weapon_free else "$%d" % int(Catalog.lookup(w_name).get("cost", 0))
			weapon_label.text = "%s\n伤害 %s · 技能 %s · %s" % [
				w_name, weapon.get("damage", ""), w_skill, cost_tag,
			]
			if weapon_emblem_rect != null:
				var w_entry := Catalog.lookup(w_name)
				w_entry["name"] = w_name
				w_entry["slot"] = "weapon"
				weapon_emblem_rect.texture = UiThemeBuilder.item_emblem_texture(w_entry)
				weapon_emblem_rect.modulate = Color.WHITE

		if w_name != _last_weapon_name:
			_last_weapon_name = w_name
			for entry: Dictionary in weapon_entries:
				var btn: Button = entry["button"]
				var candidate: Dictionary = entry["weapon"]
				var is_sel := (str(candidate.get("name", "")) == w_name)
				btn.disabled = is_sel
				var w_st := InvestigatorWorkshop._get_weapon_states(is_sel)
				btn.add_theme_stylebox_override("normal", w_st["normal"])
				btn.add_theme_stylebox_override("hover", w_st["hover"])
				btn.add_theme_stylebox_override("pressed", w_st["pressed"])
				btn.add_theme_stylebox_override("disabled", w_st["disabled"])
				btn.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
				btn.add_theme_color_override("font_disabled_color", Color("#fff6e4"))


	func refresh_budget_and_cart() -> void:
		if not _step_gear_built:
			return
		var w_name := str(weapon.get("name", "")).strip_edges()
		var budget := _current_budget()
		var max_cash := int(budget["cash"])
		var spent := _cart_total_cost()
		var remaining := max_cash - spent
		var max_tier := str(budget["max_shop_tier"])
		if remaining >= 0:
			armory_budget_label.text = "预算 $%d · 已选购 $%d · 结余 $%d · 权限：%s" % [
				max_cash, spent, remaining, Catalog.tier_label(max_tier),
			]
			armory_budget_label.add_theme_color_override("font_color", UiThemeBuilder.ABYSS_TEAL)
		else:
			armory_budget_label.text = "预算超支 $%d！（预算 $%d / 已选 $%d）" % [
				-remaining, max_cash, spent,
			]
			armory_budget_label.add_theme_color_override("font_color", UiThemeBuilder.CRIMSON_BRIGHT)

		if armory_budget_bar != null:
			armory_budget_bar.max_value = float(maxi(1, max_cash))
			armory_budget_bar.value = clampf(float(spent), 0.0, float(maxi(1, max_cash)))
			var ab_col := UiThemeBuilder.CRIMSON_BRIGHT if remaining < 0 else UiThemeBuilder.EMERALD
			InvestigatorWorkshop._set_bar_fill(armory_budget_bar, ab_col)

		var total_count := 0
		for item: Dictionary in cart_items:
			total_count += int(item.get("qty", 1))
		gear_summary.text = "随身装备购物车（%d 件 · 含主手共 %d 项）" % [
			total_count,
			total_count + (0 if w_name.is_empty() else 1),
		]
		InvestigatorWorkshop._clear_node_children(gear_rows_box)
		for idx in cart_items.size():
			var item: Dictionary = cart_items[idx]
			var item_name := str(item.get("name", ""))
			var qty := int(item.get("qty", 1))
			var is_free := bool(item.get("free", false))
			var entry_info := Catalog.lookup(item_name)
			entry_info["name"] = item_name
			var unit_cost := 0 if is_free else int(entry_info.get("cost", 0))
			var price_str := "配发" if is_free else "$%d" % (unit_cost * qty)

			var c_panel := PanelContainer.new()
			c_panel.add_theme_stylebox_override("panel", InvestigatorWorkshop._get_cart_row_sb())
			gear_rows_box.add_child(c_panel)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			c_panel.add_child(row)

			var c_tex := UiThemeBuilder.item_emblem_texture(entry_info)
			if c_tex != null:
				var c_ic := TextureRect.new()
				c_ic.texture = c_tex
				c_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				c_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				c_ic.custom_minimum_size = Vector2(36.0, 36.0)
				c_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				c_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(c_ic)

			var info_lbl: Label = ui._wrap("%s · %s ×%d\n%s" % [
				item_name, price_str, qty, InvestigatorWorkshop._gear_tag_short(item_name),
			], UiThemeBuilder.PARCHMENT, 18)
			info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info_lbl)

			var minus_btn := Button.new()
			minus_btn.text = "−"
			minus_btn.custom_minimum_size = Vector2(52.0, 52.0)
			minus_btn.add_theme_font_size_override("font_size", 22)
			UiThemeBuilder.style_button(minus_btn, "steel", 6, 6)
			minus_btn.pressed.connect(adjust_cart_qty.bind(idx, -1))
			row.add_child(minus_btn)

			var plus_btn := Button.new()
			plus_btn.text = "+"
			plus_btn.custom_minimum_size = Vector2(52.0, 52.0)
			plus_btn.add_theme_font_size_override("font_size", 22)
			UiThemeBuilder.style_button(plus_btn, "secondary", 6, 6)
			plus_btn.pressed.connect(adjust_cart_qty.bind(idx, 1))
			row.add_child(plus_btn)


	func rebuild_armory_catalog(force: bool = false) -> void:
		if not _step_gear_built:
			return
		var max_tier := str(_current_budget()["max_shop_tier"])
		if not force and not _armory_dirty and _last_armory_tab == armory_slot_filter and _last_armory_tier == max_tier:
			return
		_armory_dirty = false
		_last_armory_tab = armory_slot_filter
		_last_armory_tier = max_tier

		# Armory catalog rendered as sleek hairline ledger rows (forged 3D item medallion + cached crimson price button)
		InvestigatorWorkshop._clear_node_children(armory_catalog_box)
		var shelf_items: Array[Dictionary] = []
		if armory_slot_filter == "featured":
			for feat_name: String in [
				".38(9mm)左轮手枪", "12 号霰弹枪(双管)", "厚重皮夹克", "防刺服",
				"手电筒", "防毒面具", "精密开锁套装", "短波无线电台",
				"全套攀岩装具", "旧印银质护符", "法医勘验箱", "急救包", "野战外科手术箱", "高空求救信号弹",
			]:
				var info := Catalog.lookup(feat_name)
				if Catalog.tier_rank(str(info.get("tier", "basic"))) <= Catalog.tier_rank(max_tier):
					info["name"] = feat_name
					shelf_items.append(info)
		else:
			var all_for_slot := Catalog.shop_catalog(armory_slot_filter, max_tier)
			for i in mini(all_for_slot.size(), 28):
				shelf_items.append(all_for_slot[i])

		var a_st := InvestigatorWorkshop._get_add_btn_states()
		for si in shelf_items.size():
			var s_item: Dictionary = shelf_items[si]
			var s_name := str(s_item.get("name", ""))
			var s_cost := int(s_item.get("cost", 0))
			var s_tier := Catalog.tier_label(str(s_item.get("tier", "basic")))
			var tag_short: String = InvestigatorWorkshop._gear_tag_short(s_name)
			var row_panel := PanelContainer.new()
			row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_panel.add_theme_stylebox_override("panel", InvestigatorWorkshop._get_row_sb(si % 2 == 0))
			armory_catalog_box.add_child(row_panel)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_panel.add_child(row)

			var ic_tex := UiThemeBuilder.item_emblem_texture(s_item)
			if ic_tex != null:
				var ic := TextureRect.new()
				ic.texture = ic_tex
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.custom_minimum_size = Vector2(40.0, 40.0)
				ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(ic)

			var txt_col := VBoxContainer.new()
			txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			txt_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			txt_col.add_theme_constant_override("separation", 2)
			var n_lbl: Label = ui._label(s_name, 18, UiThemeBuilder.PARCHMENT)
			n_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			txt_col.add_child(n_lbl)
			txt_col.add_child(ui._label("%s · %s" % [tag_short, s_tier], 18, UiThemeBuilder.MUTED))
			row.add_child(txt_col)

			var add_btn := Button.new()
			add_btn.text = "+ $%d" % s_cost
			add_btn.custom_minimum_size = Vector2(138.0, 56.0)
			add_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			add_btn.add_theme_font_size_override("font_size", 18)
			add_btn.tooltip_text = "[%s] %s" % [s_tier, str(s_item.get("purpose", s_item.get("description", s_name)))]
			add_btn.add_theme_stylebox_override("normal", a_st["normal"])
			add_btn.add_theme_stylebox_override("hover", a_st["hover"])
			add_btn.add_theme_stylebox_override("pressed", a_st["pressed"])
			add_btn.add_theme_color_override("font_color", Color("#fff6e4"))
			add_btn.pressed.connect(add_cart_item.bind(s_name))
			UiMotion.attach_press_juice(add_btn, 0.965, 1.0, false, UiThemeBuilder.motion_enabled(ui))
			row.add_child(add_btn)


	func save_character() -> void:
		var current_ext := _collect_skills()
		var check := Occupations.validate_point_allocation(attributes, occupation, current_ext)
		if not check.ok:
			notice.text = str(check.error)
			return
		var budget := _current_budget()
		var spent := _cart_total_cost()
		var remaining_cash := int(budget["cash"]) - spent
		if remaining_cash < 0:
			notice.text = "装备总价 $%d 超过了当前信用评级现金预算 $%d，请调整购物车或提高信用评级。" % [spent, int(budget["cash"])]
			return
		var built := Occupations.build_investigator(name_box.text, occupation["id"], attributes, luck_val, current_ext, bio.text)
		if weapon.is_empty():
			built.erase("weapon")
		else:
			built["weapon"] = weapon.duplicate(true)
		built["inventory"] = InvestigatorWorkshop.build_starting_inventory(weapon, cart_items)
		var cr := int(current_ext.get("credit_rating", 0))
		built["cash"] = {
			"credit_rating": str(cr),
			"living_standard": str(budget["level_name"]),
			"spending": "$%d" % int(budget["spending"]),
			"cash": remaining_cash,
			"assets": "$%d" % int(budget["assets"]),
			"assets_total": int(budget["assets"]),
		}
		var start_spells := Occupations.starting_spells(str(occupation.get("id", "")))
		if not start_spells.is_empty():
			built["spells"] = start_spells
		InvestigatorWorkshop._commit_saved_character(ui, for_cast, built, notice)


static func default_gear_for_occupation(occ_id: String) -> Array[Dictionary]:
	return _default_gear_entries(occ_id)


static func _default_gear_entries(occ_id: String) -> Array[Dictionary]:
	var names: Array = OCCUPATION_GEAR_KITS.get(occ_id, ["手电筒", "笔记本"])
	var result: Array[Dictionary] = []
	for item_name: Variant in names:
		var cleaned := str(item_name).strip_edges()
		if not cleaned.is_empty():
			result.append({"name": cleaned, "qty": 1})
	return result


static func build_starting_inventory(weapon: Dictionary, gear_entries: Array) -> Array[Dictionary]:
	return _build_inventory_from_loadout(weapon, gear_entries)


static func _build_inventory_from_loadout(weapon: Dictionary, gear_entries: Array) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var w_name := str(weapon.get("name", "")).strip_edges()
	if not w_name.is_empty():
		var w_entry: Dictionary = Catalog.lookup(w_name)
		for key: Variant in weapon:
			var k := str(key)
			if not w_entry.has(k) or k in ["name", "damage", "skill"]:
				var val: Variant = weapon[key]
				w_entry[k] = val.duplicate(true) if (val is Dictionary or val is Array) else val
		w_entry["name"] = w_name
		w_entry["qty"] = 1
		w_entry["slot"] = "weapon"
		w_entry["source"] = "starting_weapon"
		items.append(w_entry)

	for raw_entry: Variant in gear_entries:
		var item_name := ""
		var qty := 1
		if raw_entry is String:
			item_name = str(raw_entry).strip_edges()
		elif raw_entry is Dictionary:
			item_name = str(raw_entry.get("name", "")).strip_edges()
			qty = int(raw_entry.get("qty", 1))
		if item_name.is_empty() or qty < 1:
			continue
		var entry: Dictionary = Catalog.lookup(item_name)
		entry["name"] = item_name
		entry["qty"] = qty
		if str(entry.get("slot", "")).strip_edges().is_empty():
			entry["slot"] = "tool"
		entry["source"] = "starting_gear"
		items.append(entry)
	return items


static func show(ui, for_cast: bool) -> void:
	_show_custom_entry(ui, for_cast)


static func _show_custom_entry(ui, for_cast: bool) -> void:
	var body: VBoxContainer = ui._open_modal("创建调查员", "可从一种职业起步，再填写自己的名字、经历和能力。")
	_upgrade_modal_folio(body)

	body.add_child(_make_dossier_banner(ui, "ARCHIVE · CUSTOM PROFILE", "自定义调查员建档卡"))

	var coc_btn := _make_compact_action_btn(ui, "按第七版规则创建", show_coc7e.bind(ui, for_cast), "secondary", "nav_notebook")
	coc_btn.custom_minimum_size.y = 66.0
	coc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeBuilder.set_centered_icon_label(coc_btn, "nav_notebook", "按第七版规则创建", 20, 28, UiThemeBuilder.PARCHMENT)
	body.add_child(coc_btn)

	var id_card := _make_ledger_card(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.BRASS_DIM, 14, 12)
	var id_col := VBoxContainer.new()
	id_col.add_theme_constant_override("separation", 8)
	id_card.add_child(id_col)
	var name_box := _make_line_edit(ui, "姓名", 60)
	id_col.add_child(name_box)
	var role := _make_line_edit(ui, "职业", 70)
	id_col.add_child(role)
	var bio := _make_bio_edit("这次调查为何与你有关？", 82)
	id_col.add_child(bio)
	body.add_child(id_card)

	body.add_child(_make_section_heading(ui, "快速职业模板", "nav_cases"))
	var presets := HFlowContainer.new()
	presets.add_theme_constant_override("h_separation", 8)
	presets.add_theme_constant_override("v_separation", 8)
	body.add_child(presets)

	body.add_child(_make_section_heading(ui, "核心能力与状态", "act_counter"))
	var controls: Array[SpinBox] = []
	for i in SKILLS.size():
		controls.append(_number(ui, body, NAMES[i], 99))
	var health := _number(ui, body, "生命", 100)
	var luck_box := _number(ui, body, "幸运", 99)
	var san_box := _number(ui, body, "初始理智", 99)

	body.add_child(UiAaaAssets.make_divider(18.0))
	body.add_child(_make_section_heading(ui, "常用扩展技能", "nav_deduce"))
	var ext_controls: Array[SpinBox] = []
	for i in EXT_SKILLS.size():
		ext_controls.append(_number(ui, body, EXT_NAMES[i], 99))

	for preset: Dictionary in PROFILES:
		var p_btn := _make_compact_action_btn(ui, str(preset.label), _apply.bind(preset, role, controls, health, luck_box, san_box, ext_controls), "steel")
		p_btn.custom_minimum_size.y = 56.0
		presets.add_child(p_btn)
	_apply(PROFILES[0], role, controls, health, luck_box, san_box, ext_controls)

	body.add_child(UiAaaAssets.make_divider(18.0))
	var notice: Label = ui._wrap("", UiThemeBuilder.CRIMSON_BRIGHT, 18)
	body.add_child(notice)

	var save_btn := UiThemeBuilder.make_primary_btn("保存人物卡", "nav_save", false)
	save_btn.custom_minimum_size.y = 74.0 if ui._portrait else 58.0
	save_btn.pressed.connect(func() -> void:
		if not is_instance_valid(name_box) or not is_instance_valid(role):
			return
		var skills := {}
		for i in SKILLS.size():
			skills[SKILLS[i]] = int(controls[i].value)
		var skills_ext := {}
		for i in EXT_SKILLS.size():
			skills_ext[EXT_SKILLS[i]] = int(ext_controls[i].value)
		var role_text := role.text.strip_edges()
		var data := {
			"name": name_box.text,
			"role": role.text,
			"bio": bio.text,
			"hp": int(health.value),
			"luck": int(luck_box.value),
			"san": int(san_box.value),
			"skills": skills,
			"skills_ext": skills_ext,
		}
		if not role_text.is_empty():
			data["occupation"] = role_text
		_commit_saved_character(ui, for_cast, data, notice)
	)
	body.add_child(save_btn)

	var insets := UiThemeBuilder.safe_insets(body, 28.0, 0.0)
	var bot_pad := Control.new()
	bot_pad.custom_minimum_size.y = clampf(float(insets.get("bottom", 28.0)), 16.0, 48.0)
	bot_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(bot_pad)


static func show_coc7e(ui, for_cast: bool) -> void:
	var body: VBoxContainer = ui._open_modal("按第七版规则创建", "按 CoC 7e 规则掷出属性、分配基础/职业/兴趣技能点，并凭信用预算自由配装。")
	_upgrade_modal_folio(body)
	var ctrl := Coc7eController.new()
	ctrl.name = "Coc7eWorkshopController"
	body.add_child(ctrl)
	ctrl.setup(ui, for_cast, body)


static func _upgrade_modal_folio(body: Control) -> void:
	# Climbs body -> SmoothScroll -> stack -> inner_margin -> shell(PanelContainer)
	if body == null or not is_instance_valid(body):
		return
	var cur: Node = body
	for _i in 6:
		cur = cur.get_parent()
		if cur == null:
			break
		if cur is PanelContainer:
			var shell := cur as PanelContainer
			UiAaaAssets.attach_folio_frame(shell, false, false, Vector4(36.0, 34.0, 36.0, 34.0))
			break


static func _display_font(ui) -> Font:
	if ui != null:
		var f: Variant = ui.get("_serif")
		if f is Font:
			return f as Font
	return UiThemeBuilder.load_font("res://art/display.otf")


static func _make_dossier_banner(ui, serial_text: String, headline_text: String) -> Control:
	var wrap := PanelContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.clip_contents = true
	var sb := UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_ELEVATED, UiThemeBuilder.BRASS_DIM, 1, 4, 0, 0)
	wrap.add_theme_stylebox_override("panel", sb)

	var bg_tex := UiAaaAssets.ornament("armory_ledger_bg")
	if bg_tex != null:
		var bg := TextureRect.new()
		bg.texture = bg_tex
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.modulate = Color(0.92, 0.88, 0.82, 0.42)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(bg)

	var scrim := ColorRect.new()
	scrim.color = Color(0.08, 0.07, 0.11, 0.56)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(scrim)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 0)
	wrap.add_child(hbox)
	var left_rail := ColorRect.new()
	left_rail.color = UiThemeBuilder.BRASS
	left_rail.custom_minimum_size.x = 4.0
	left_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(left_rail)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	hbox.add_child(pad)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(row)

	var txt_col := VBoxContainer.new()
	txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_col.alignment = BoxContainer.ALIGNMENT_CENTER
	txt_col.add_theme_constant_override("separation", 2)
	var ser_lbl := Label.new()
	ser_lbl.text = serial_text
	ser_lbl.add_theme_font_size_override("font_size", 18)
	ser_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
	var sf := _display_font(ui)
	if sf != null:
		ser_lbl.add_theme_font_override("font", sf)
	txt_col.add_child(ser_lbl)

	var hd_lbl := Label.new()
	hd_lbl.text = headline_text
	hd_lbl.add_theme_font_size_override("font_size", 20)
	hd_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	hd_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt_col.add_child(hd_lbl)
	row.add_child(txt_col)

	var stamp_tex := UiAaaAssets.ornament("stamp_classified")
	if stamp_tex != null:
		var stamp := TextureRect.new()
		stamp.texture = stamp_tex
		stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stamp.custom_minimum_size = Vector2(148.0, 52.0)
		stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stamp.pivot_offset = Vector2(74.0, 26.0)
		stamp.rotation = deg_to_rad(-4.5)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(stamp)
		UiMotion.slam_stamp(stamp, 0.30, -4.5, 1.75, UiThemeBuilder.motion_enabled(ui))
	return wrap


static func _make_section_heading(ui, title_text: String, icon_name: String = "") -> Control:
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_right", 4)
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(row)
	if not icon_name.is_empty():
		var tex := UiAaaAssets.medallion(icon_name)
		if tex != null:
			var ic := TextureRect.new()
			ic.texture = tex
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.custom_minimum_size = Vector2(28.0, 28.0)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(ic)
	var lbl := Label.new()
	lbl.text = title_text
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	var sf := _display_font(ui)
	if sf != null:
		lbl.add_theme_font_override("font", sf)
	row.add_child(lbl)
	var line := ColorRect.new()
	line.color = Color("#c8a56644")
	line.custom_minimum_size.y = 1.0
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	return pad


static var _bar_bg_sb: StyleBoxFlat = null
static var _bar_fill_sbs: Dictionary = {}
static var _occ_states_sel: Dictionary = {}
static var _occ_states_unsel: Dictionary = {}
static var _weapon_states_sel: Dictionary = {}
static var _weapon_states_unsel: Dictionary = {}
static var _tab_active_disabled_sb: StyleBoxTexture = null
static var _tab_idle_sbs: Dictionary = {}
static var _input_sbs: Dictionary = {}
static var _row_sb_even: StyleBoxFlat = null
static var _row_sb_odd: StyleBoxFlat = null
static var _cart_row_sb: StyleBoxFlat = null
static var _compact_btn_states: Dictionary = {}
static var _utility_plaque_states: Dictionary = {}
static var _add_btn_states: Dictionary = {}
static var _spin_ed_normal_sb: StyleBoxFlat = null
static var _spin_ed_focus_sb: StyleBoxFlat = null


static func _get_spin_ed_sb(focused: bool) -> StyleBoxFlat:
	if focused:
		if _spin_ed_focus_sb == null:
			_spin_ed_focus_sb = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, UiThemeBuilder.BRASS_BRIGHT, 1, 4, 10, 8)
		return _spin_ed_focus_sb
	if _spin_ed_normal_sb == null:
		_spin_ed_normal_sb = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, UiThemeBuilder.BRASS_DIM, 1, 4, 10, 8)
	return _spin_ed_normal_sb


static func _get_bar_bg_sb() -> StyleBoxFlat:
	if _bar_bg_sb == null:
		_bar_bg_sb = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, Color("#c8a56628"), 1, 2, 0, 0)
	return _bar_bg_sb


static func clear_caches() -> void:
	_bar_bg_sb = null
	_bar_fill_sbs.clear()
	_occ_states_sel.clear()
	_occ_states_unsel.clear()
	_weapon_states_sel.clear()
	_weapon_states_unsel.clear()
	_tab_active_disabled_sb = null
	_tab_idle_sbs.clear()
	_input_sbs.clear()
	_row_sb_even = null
	_row_sb_odd = null
	_cart_row_sb = null
	_compact_btn_states.clear()
	_utility_plaque_states.clear()
	_add_btn_states.clear()
	_spin_ed_normal_sb = null
	_spin_ed_focus_sb = null


static func _get_bar_fill_sb(col: Color) -> StyleBoxFlat:
	var key := col.to_html(true)
	if not _bar_fill_sbs.has(key):
		_bar_fill_sbs[key] = UiThemeBuilder.flat_box(col, Color.TRANSPARENT, 0, 2, 0, 0)
	return _bar_fill_sbs[key] as StyleBoxFlat


static func _set_bar_fill(bar: ProgressBar, col: Color) -> void:
	if bar == null:
		return
	var key := col.to_html(true)
	if str(bar.get_meta(&"_tier_col_key", "")) == key:
		return
	bar.set_meta(&"_tier_col_key", key)
	bar.add_theme_stylebox_override("fill", _get_bar_fill_sb(col))


static func _get_occ_states(is_sel: bool) -> Dictionary:
	var pad := Vector4(44.0, 14.0, 44.0, 14.0)
	if is_sel:
		if _occ_states_sel.is_empty():
			var st := UiAaaAssets.plate_button_states("combat_attack_plate", pad)
			st["disabled"] = UiAaaAssets.plate_stylebox("combat_attack_plate", Color(1.06, 1.02, 0.98, 1.0), pad)
			_occ_states_sel = st
		return _occ_states_sel
	if _occ_states_unsel.is_empty():
		_occ_states_unsel = UiAaaAssets.plate_button_states("title_sub_plaque", pad)
	return _occ_states_unsel


static func _get_weapon_states(is_sel: bool) -> Dictionary:
	var w_pad := Vector4(38.0, 10.0, 38.0, 10.0)
	if is_sel:
		if _weapon_states_sel.is_empty():
			var st := UiAaaAssets.plate_button_states("combat_attack_plate", w_pad)
			st["disabled"] = UiAaaAssets.plate_stylebox("combat_attack_plate", Color(1.05, 1.0, 0.96, 1.0), w_pad)
			_weapon_states_sel = st
		return _weapon_states_sel
	if _weapon_states_unsel.is_empty():
		_weapon_states_unsel = UiAaaAssets.plate_button_states("title_sub_plaque", w_pad)
	return _weapon_states_unsel


static func _get_tab_active_disabled_sb() -> StyleBoxTexture:
	if _tab_active_disabled_sb == null:
		_tab_active_disabled_sb = UiAaaAssets.plate_stylebox("tab_ribbon_active", Color(1.04, 1.0, 0.98, 1.0), Vector4(12, 8, 12, 10))
	return _tab_active_disabled_sb


static func _get_row_sb(is_even: bool) -> StyleBoxFlat:
	if is_even:
		if _row_sb_even == null:
			var sb := UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_CONTAINER, Color("#c8a56622"), 0, 4, 10, 8)
			sb.border_width_bottom = 1
			_row_sb_even = sb
		return _row_sb_even
	if _row_sb_odd == null:
		var sb := UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_ELEVATED, Color("#c8a56622"), 0, 4, 10, 8)
		sb.border_width_bottom = 1
		_row_sb_odd = sb
	return _row_sb_odd


static func _get_cart_row_sb() -> StyleBoxFlat:
	if _cart_row_sb == null:
		var sb := UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_ELEVATED, Color("#c8a56628"), 0, 4, 10, 8)
		sb.border_width_bottom = 1
		_cart_row_sb = sb
	return _cart_row_sb


static func _get_utility_plaque_states() -> Dictionary:
	if _utility_plaque_states.is_empty():
		_utility_plaque_states = UiAaaAssets.plate_button_states("title_sub_plaque", Vector4(26.0, 10.0, 26.0, 10.0))
	return _utility_plaque_states


static func _get_add_btn_states() -> Dictionary:
	if _add_btn_states.is_empty():
		_add_btn_states = UiAaaAssets.plate_button_states("combat_attack_plate", Vector4(34, 8, 34, 8))
	return _add_btn_states


static func _get_compact_btn_states(variant: String) -> Dictionary:
	if not _compact_btn_states.has(variant):
		var plate_key := "title_sub_plaque"
		var pad := Vector4(30.0, 10.0, 30.0, 10.0)
		if variant == "steel":
			plate_key = "combat_deck_steel"
			pad = Vector4(26.0, 10.0, 26.0, 10.0)
		elif variant == "danger":
			plate_key = "choice_danger_plate"
			pad = Vector4(38.0, 10.0, 38.0, 10.0)
		elif variant == "primary":
			plate_key = "combat_attack_plate"
			pad = Vector4(38.0, 10.0, 38.0, 10.0)
		_compact_btn_states[variant] = UiAaaAssets.plate_button_states(plate_key, pad)
	return _compact_btn_states[variant] as Dictionary


static func _make_utility_plaque_btn(ui, text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = 54.0
	btn.add_theme_font_size_override("font_size", 18)
	var st := _get_utility_plaque_states()
	btn.add_theme_stylebox_override("normal", st["normal"])
	btn.add_theme_stylebox_override("hover", st["hover"])
	btn.add_theme_stylebox_override("pressed", st["pressed"])
	btn.add_theme_stylebox_override("disabled", st["disabled"])
	btn.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	btn.add_theme_color_override("font_hover_color", UiThemeBuilder.BRASS_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color("#766e66"))
	btn.pressed.connect(callback)
	UiMotion.attach_press_juice(btn, 0.968, 1.015, false, UiThemeBuilder.motion_enabled(ui))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


static func _style_bookmark_tab(btn: Button, active: bool, pad_x: int = 10, pad_y: int = 8) -> void:
	if active:
		UiThemeBuilder.style_button(btn, "tab_active", pad_x, pad_y)
		btn.add_theme_color_override("font_color", Color("#fff6e4"))
		btn.add_theme_color_override("font_hover_color", Color("#fff6e4"))
		return
	var cache_key := "%d,%d" % [pad_x, pad_y]
	if not _tab_idle_sbs.has(cache_key):
		var idle := StyleBoxFlat.new()
		idle.bg_color = Color("#1a1723ee")
		idle.border_color = Color("#c8a56658")
		idle.border_width_left = 1
		idle.border_width_right = 1
		idle.border_width_top = 1
		idle.border_width_bottom = 2
		idle.corner_radius_top_left = 4
		idle.corner_radius_top_right = 4
		idle.content_margin_left = float(pad_x)
		idle.content_margin_right = float(pad_x)
		idle.content_margin_top = float(pad_y)
		idle.content_margin_bottom = float(pad_y)
		var hov := idle.duplicate() as StyleBoxFlat
		hov.bg_color = Color("#241f30f4")
		hov.border_color = Color("#e2c68c99")
		_tab_idle_sbs[cache_key] = {"idle": idle, "hov": hov}
	var pair: Dictionary = _tab_idle_sbs[cache_key]
	btn.add_theme_stylebox_override("normal", pair["idle"])
	btn.add_theme_stylebox_override("hover", pair["hov"])
	btn.add_theme_stylebox_override("pressed", pair["hov"])
	btn.add_theme_stylebox_override("disabled", pair["idle"])
	btn.add_theme_stylebox_override("focus", pair["hov"])
	btn.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	btn.add_theme_color_override("font_hover_color", UiThemeBuilder.BRASS_BRIGHT)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func _make_ledger_card(fill_col: Color, border_col: Color, pad_x: int = 14, pad_y: int = 12, accent_left: bool = false, bg_ornament: String = "") -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = not bg_ornament.is_empty()
	var sb := UiThemeBuilder.flat_box(fill_col, border_col, 1, 4, pad_x, pad_y)
	if accent_left:
		sb.border_width_left = 3
		sb.border_color = UiThemeBuilder.BRASS
	card.add_theme_stylebox_override("panel", sb)
	if not bg_ornament.is_empty():
		var tex := UiAaaAssets.ornament(bg_ornament)
		if tex != null:
			var bg := TextureRect.new()
			bg.texture = tex
			bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			bg.modulate = Color(0.95, 0.90, 0.84, 0.24)
			bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(bg)
	return card


static func _make_slim_bar(fill_col: Color, height_px: float = 8.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 0.0
	bar.custom_minimum_size.y = height_px
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_theme_stylebox_override("background", _get_bar_bg_sb())
	_set_bar_fill(bar, fill_col)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


static func _make_attr_bar_card(ui, zh_name: String, en_tag: String) -> Dictionary:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_CONTAINER, Color("#c8a56630"), 1, 4, 12, 8)
	card.add_theme_stylebox_override("panel", sb)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)

	var top := HBoxContainer.new()
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(top)
	var name_lbl := Label.new()
	name_lbl.text = "%s %s" % [zh_name, en_tag]
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_lbl)

	var val_lbl := Label.new()
	val_lbl.text = "50"
	val_lbl.add_theme_font_size_override("font_size", 24)
	val_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	var sf := _display_font(ui)
	if sf != null:
		val_lbl.add_theme_font_override("font", sf)
	top.add_child(val_lbl)

	var bar := _make_slim_bar(UiThemeBuilder.BRASS, 8.0)
	col.add_child(bar)
	return {"card": card, "val": val_lbl, "bar": bar}


static func _make_derived_chip(ui, zh_name: String, en_tag: String, accent: Color) -> Dictionary:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_ELEVATED, Color("#c8a56628"), 1, 4, 0, 0)
	card.add_theme_stylebox_override("panel", sb)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	card.add_child(outer)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 6)
	outer.add_child(pad)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	pad.add_child(col)

	var lbl := Label.new()
	lbl.text = zh_name
	lbl.tooltip_text = en_tag
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	col.add_child(lbl)

	var val := Label.new()
	val.text = "0"
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_size_override("font_size", 24)
	val.add_theme_color_override("font_color", accent.lightened(0.28))
	var sf := _display_font(ui)
	if sf != null:
		val.add_theme_font_override("font", sf)
	col.add_child(val)

	var accent_rail := ColorRect.new()
	accent_rail.color = accent
	accent_rail.custom_minimum_size.y = 3.0
	accent_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(accent_rail)
	return {"card": card, "val": val}


static func _make_compact_action_btn(ui, text: String, callback: Callable, variant: String = "secondary", icon_name: String = "") -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.y = 56.0
	btn.add_theme_font_size_override("font_size", 18)
	var st := _get_compact_btn_states(variant)
	btn.add_theme_stylebox_override("normal", st["normal"])
	btn.add_theme_stylebox_override("hover", st["hover"])
	btn.add_theme_stylebox_override("pressed", st["pressed"])
	btn.add_theme_stylebox_override("disabled", st["disabled"])
	btn.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	btn.add_theme_color_override("font_hover_color", UiThemeBuilder.BRASS_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color("#766e66"))
	if not icon_name.is_empty():
		var tex := UiAaaAssets.medallion(icon_name)
		if tex != null:
			btn.icon = tex
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 26)
			btn.add_theme_constant_override("h_separation", 8)
	btn.pressed.connect(callback)
	UiMotion.attach_press_juice(btn, 0.965, 1.015, false, UiThemeBuilder.motion_enabled(ui))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


static func _clear_node_children(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


static func _gear_tag_short(item_name: String) -> String:
	var info: Dictionary = Catalog.lookup(item_name)
	var slot := str(info.get("slot", "tool"))
	if slot == "medical":
		return "医疗+%d·%d次" % [int(info.get("heal", 0)), int(info.get("charges", 1))]
	if slot == "armor":
		return "护甲%d" % int(info.get("guard", 0))
	if slot == "weapon":
		return "武器%s" % str(info.get("damage", ""))
	var saved := int(info.get("minutes_saved", 0))
	if saved > 0:
		return "工具·省%d分" % saved
	return "调查工具"


static func _commit_saved_character(ui, for_cast: bool, data: Dictionary, notice: Label) -> void:
	var checked := StoryImport.character_from_text(JSON.stringify(data))
	if not checked.ok:
		notice.text = checked.error
		return
	var character: Dictionary = checked.character
	for extra_key in ["luck", "san", "mp", "occupation", "attributes", "skills_ext", "weapon", "inventory", "cash", "backstory", "spells"]:
		if data.has(extra_key) and not character.has(extra_key):
			var value: Variant = data[extra_key]
			character[extra_key] = value.duplicate(true) if (value is Dictionary or value is Array) else value
	ui._file_kind = "character"
	ui._return_to_cast = for_cast
	ui._finish_import(checked)


static func _make_ledger_input_style(focused: bool) -> StyleBoxFlat:
	var key := 1 if focused else 0
	if not _input_sbs.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#1e1b28e8") if focused else Color("#15131dc8")
		sb.border_color = UiThemeBuilder.BRASS_BRIGHT if focused else Color("#c8a56670")
		sb.border_width_left = 0
		sb.border_width_right = 0
		sb.border_width_top = 0
		sb.border_width_bottom = 2
		sb.corner_radius_top_left = 2
		sb.corner_radius_top_right = 2
		sb.content_margin_left = 12.0
		sb.content_margin_right = 12.0
		sb.content_margin_top = 8.0
		sb.content_margin_bottom = 8.0
		_input_sbs[key] = sb
	return _input_sbs[key] as StyleBoxFlat


static func _make_line_edit(ui, placeholder: String, max_len: int) -> LineEdit:
	var input := LineEdit.new()
	input.custom_minimum_size.y = 56 if ui._portrait else 42
	input.placeholder_text = placeholder
	input.max_length = max_len
	input.add_theme_font_size_override("font_size", 19)
	input.add_theme_stylebox_override("normal", _make_ledger_input_style(false))
	input.add_theme_stylebox_override("focus", _make_ledger_input_style(true))
	input.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	input.add_theme_color_override("font_placeholder_color", Color("#9c907f"))
	return input


static func _make_bio_edit(placeholder: String, height: int) -> TextEdit:
	var bio := TextEdit.new()
	bio.placeholder_text = placeholder
	bio.custom_minimum_size.y = height
	bio.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	bio.add_theme_font_size_override("font_size", 18)
	bio.add_theme_stylebox_override("normal", _make_ledger_input_style(false))
	bio.add_theme_stylebox_override("focus", _make_ledger_input_style(true))
	bio.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	bio.add_theme_color_override("font_placeholder_color", Color("#9c907f"))
	return bio


static func _make_spinbox(ui, minimum: int, maximum: int) -> SpinBox:
	var spin := SpinBox.new()
	spin.custom_minimum_size.y = 64 if ui._portrait else 44
	spin.min_value = minimum
	spin.max_value = maximum
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line_ed := spin.get_line_edit()
	if line_ed != null:
		if _spin_ed_normal_sb == null:
			_spin_ed_normal_sb = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, UiThemeBuilder.BRASS_DIM, 1, 4, 10, 8)
		if _spin_ed_focus_sb == null:
			_spin_ed_focus_sb = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, UiThemeBuilder.BRASS_BRIGHT, 1, 4, 10, 8)
		line_ed.add_theme_font_size_override("font_size", 19)
		line_ed.add_theme_stylebox_override("normal", _spin_ed_normal_sb)
		line_ed.add_theme_stylebox_override("focus", _spin_ed_focus_sb)
		line_ed.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	return spin


static func _number(ui, body: VBoxContainer, title: String, maximum: int, minimum: int = 1) -> SpinBox:
	var row_panel := PanelContainer.new()
	var rsb := UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_CONTAINER, Color("#c8a56624"), 0, 4, 12, 6)
	rsb.border_width_bottom = 1
	row_panel.add_theme_stylebox_override("panel", rsb)
	body.add_child(row_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row_panel.add_child(row)
	var lbl: Label = ui._label(title, 19, UiThemeBuilder.PARCHMENT)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	var spin := _make_spinbox(ui, minimum, maximum)
	spin.custom_minimum_size.x = 132.0
	spin.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(spin)
	return spin


static func _apply(preset: Dictionary, role: LineEdit, controls: Array[SpinBox], health: SpinBox,
		luck_box: SpinBox, san_box: SpinBox, ext_controls: Array[SpinBox]) -> void:
	role.text = preset.label
	health.value = preset.hp
	luck_box.value = preset.luck
	san_box.value = preset.san
	for i in controls.size():
		controls[i].value = preset.skills[i]
	for i in ext_controls.size():
		ext_controls[i].value = preset.ext[i]
