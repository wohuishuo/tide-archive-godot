extends RefCounted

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
const EDITABLE_EXT_ORDER := [
	"spot_hidden", "listen", "library_use", "occult",
	"psychology", "persuade", "fast_talk", "intimidate",
	"charm", "stealth", "dodge", "brawl",
	"firearms", "first_aid", "medicine", "history",
	"locksmith", "mechanical_repair", "navigate", "track",
	"climb", "jump", "swim", "throw",
]


static func show(ui, for_cast: bool) -> void:
	var body: VBoxContainer = ui._open_modal("创建调查员", "可从一种职业起步，再填写自己的名字、经历和能力。")
	body.add_child(ui._button("按第七版规则创建", show_coc7e.bind(ui, for_cast), "quiet"))
	var name_box := _line_edit(ui, "姓名", 60)
	body.add_child(name_box)
	var role := _line_edit(ui, "职业", 70)
	body.add_child(role)
	var bio := _bio_edit("这次调查为何与你有关？", 78)
	body.add_child(bio)
	var presets := HFlowContainer.new()
	body.add_child(presets)
	var controls: Array[SpinBox] = []
	for i in SKILLS.size():
		controls.append(_number(ui, body, NAMES[i], 99))
	var health := _number(ui, body, "生命", 100)
	var luck_box := _number(ui, body, "幸运", 99)
	var san_box := _number(ui, body, "初始理智", 99)
	body.add_child(ui._line())
	body.add_child(ui._label("常用扩展技能", 17, ui.MUTED))
	var ext_controls: Array[SpinBox] = []
	for i in EXT_SKILLS.size():
		ext_controls.append(_number(ui, body, EXT_NAMES[i], 99))
	for preset: Dictionary in PROFILES:
		presets.add_child(ui._button(preset.label, _apply.bind(preset, role, controls, health, luck_box, san_box, ext_controls), "quiet"))
	_apply(PROFILES[0], role, controls, health, luck_box, san_box, ext_controls)
	var notice: Label = ui._wrap("", ui.DANGER, 17)
	body.add_child(notice)
	body.add_child(ui._button("保存人物卡", func():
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
		_save_character(ui, for_cast, data, notice)
	, "primary"))


static func show_coc7e(ui, for_cast: bool) -> void:
	var body: VBoxContainer = ui._open_modal("按第七版规则创建", "按 CoC 7e 规则掷出属性、选择职业并分配职业与兴趣技能点。")
	var top_bar := HFlowContainer.new()
	body.add_child(top_bar)
	top_bar.add_child(ui._button("返回自定义创建", show.bind(ui, for_cast), "quiet"))

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var occupations := Occupations.all()
	var state := {
		"attributes": Occupations.roll_attributes(rng),
		"luck": Occupations.roll_luck(rng),
		"occupation": occupations[0],
		"updating": false,
	}

	var name_box := _line_edit(ui, "姓名", 60)
	var bio := _bio_edit("背景故事或调查契机（可选）", 66)
	var stats_label: Label = ui._wrap("", ui.INK, 16)
	var derived_label: Label = ui._wrap("", ui.ACCENT, 16)
	var occ_summary: Label = ui._wrap("", ui.MUTED, 16)
	var weapon_label: Label = ui._wrap("", ui.INK, 16)
	var budget_label: Label = ui._wrap("", ui.ACCENT, 16)
	var core_label: Label = ui._wrap("", ui.GOOD, 16)
	var notice: Label = ui._wrap("", ui.DANGER, 17)
	var skill_boxes := {}
	var skill_labels := {}
	var occ_buttons := {}

	var refresh_summary := func():
		var attrs: Dictionary = state["attributes"]
		var occ: Dictionary = state["occupation"]
		var derived := Occupations.derived_stats(attrs, int(state["luck"]))
		stats_label.text = "力量 %d   体质 %d   体型 %d   敏捷 %d\n外貌 %d   智力 %d   意志 %d   教育 %d" % [
			attrs["str"], attrs["con"], attrs["siz"], attrs["dex"],
			attrs["app"], attrs["int"], attrs["pow"], attrs["edu"],
		]
		derived_label.text = "生命 %d   /   初始理智 %d   /   幸运 %d   /   魔法 %d" % [
			derived["hp"], derived["san"], derived["luck"], derived["mp"],
		]
		occ_summary.text = "%s（信用 %s）· %s" % [occ["name"], occ["credit"], occ["summary"]]
		var weapon: Dictionary = occ.get("weapon", {})
		var weapon_skill := str(Occupations.SKILL_NAMES.get(weapon.get("skill", ""), weapon.get("skill", "")))
		weapon_label.text = "推荐随身武器：%s（伤害 %s · 技能 %s）" % [
			weapon.get("name", ""), weapon.get("damage", ""), weapon_skill,
		]
		var current_ext := _collect_coc7e_skills(skill_boxes, int(attrs["dex"]))
		var check := Occupations.validate_point_allocation(attrs, occ, current_ext)
		var occ_budget := int(attrs["edu"]) * 4
		var int_budget := int(attrs["int"]) * 2
		if check.ok:
			budget_label.text = "职业点数 %d / 兴趣点数 %d · 已用 %d（剩余 %d）" % [
				occ_budget, int_budget, int(check.spent_total), int(check.remaining),
			]
			notice.text = ""
		else:
			budget_label.text = "职业点数 %d / 兴趣点数 %d · %s" % [occ_budget, int_budget, check.error]
		var core := Occupations.derive_core_skills(current_ext, attrs)
		core_label.text = "核心能力：观察 %d  /  推理 %d  /  意志 %d  /  斗殴 %d  /  敏捷 %d" % [
			core["observe"], core["reason"], core["resolve"], core["fight"], core["agility"],
		]

	var apply_allocation := func():
		state["updating"] = true
		var attrs: Dictionary = state["attributes"]
		var occ: Dictionary = state["occupation"]
		var bases := Occupations.base_skills(int(attrs["dex"]))
		var allocated := Occupations.allocate_skills(attrs, occ)
		var ext: Dictionary = allocated["skills_ext"]
		var occ_skills: Array = occ.get("skills", [])
		for key: String in EDITABLE_EXT_ORDER:
			var spin: SpinBox = skill_boxes[key]
			spin.min_value = int(bases[key])
			spin.max_value = 99
			spin.value = int(ext[key])
			var lbl: Label = skill_labels[key]
			var prefix := "★ " if key in occ_skills else ""
			lbl.text = "%s%s (%d)" % [prefix, Occupations.SKILL_NAMES[key], int(bases[key])]
		for occ_id: String in occ_buttons:
			var btn: Button = occ_buttons[occ_id]
			btn.disabled = occ_id == occ["id"]
		state["updating"] = false
		refresh_summary.call()

	var reroll := func():
		state["attributes"] = Occupations.roll_attributes(rng)
		state["luck"] = Occupations.roll_luck(rng)
		apply_allocation.call()

	top_bar.add_child(ui._button("重新掷骰", reroll, "secondary"))
	top_bar.add_child(ui._button("自动分配技能点", apply_allocation, "quiet"))
	body.add_child(name_box)
	body.add_child(bio)
	body.add_child(ui._line())
	body.add_child(ui._label("基础属性（3d6×5 / (2d6+6)×5）", 17, ui.MUTED))
	body.add_child(stats_label)
	body.add_child(derived_label)
	body.add_child(ui._line())
	body.add_child(ui._label("选择经典职业", 17, ui.MUTED))
	var occ_flow := HFlowContainer.new()
	body.add_child(occ_flow)
	var select_occ := func(chosen: Dictionary):
		state["occupation"] = chosen
		apply_allocation.call()
	for item: Dictionary in occupations:
		var occ_btn: Button = ui._button(item["name"], select_occ.bind(item), "quiet")
		occ_buttons[item["id"]] = occ_btn
		occ_flow.add_child(occ_btn)
	body.add_child(occ_summary)
	body.add_child(weapon_label)
	body.add_child(ui._line())
	body.add_child(budget_label)
	body.add_child(core_label)
	for key: String in EDITABLE_EXT_ORDER:
		var row: HBoxContainer = ui._row(14)
		body.add_child(row)
		var lbl: Label = ui._label(Occupations.SKILL_NAMES[key], 17, ui.INK)
		row.add_child(lbl)
		skill_labels[key] = lbl
		var spin := _spinbox(ui, 0, 99)
		spin.value_changed.connect(func(_val: float):
			if not state["updating"]:
				refresh_summary.call()
		)
		row.add_child(spin)
		skill_boxes[key] = spin
	apply_allocation.call()
	body.add_child(notice)
	body.add_child(ui._button("保存人物卡", func():
		var attrs: Dictionary = state["attributes"]
		var occ: Dictionary = state["occupation"]
		var current_ext := _collect_coc7e_skills(skill_boxes, int(attrs["dex"]))
		var check := Occupations.validate_point_allocation(attrs, occ, current_ext)
		if not check.ok:
			notice.text = check.error
			return
		var built := Occupations.build_investigator(name_box.text, occ["id"], attrs, int(state["luck"]), current_ext, bio.text)
		_save_character(ui, for_cast, built, notice)
	, "primary"))


static func _collect_coc7e_skills(skill_boxes: Dictionary, dex: int) -> Dictionary:
	var ext := Occupations.base_skills(dex)
	for key: String in skill_boxes:
		ext[key] = int(skill_boxes[key].value)
	return ext


static func _save_character(ui, for_cast: bool, data: Dictionary, notice: Label) -> void:
	var checked := StoryImport.character_from_text(JSON.stringify(data))
	if not checked.ok:
		notice.text = checked.error
		return
	var character: Dictionary = checked.character
	for extra_key in ["luck", "san", "mp", "occupation", "attributes", "skills_ext", "weapon"]:
		if data.has(extra_key) and not character.has(extra_key):
			var value: Variant = data[extra_key]
			character[extra_key] = value.duplicate(true) if value is Dictionary else value
	ui._file_kind = "character"
	ui._return_to_cast = for_cast
	ui._finish_import(checked)


static func _line_edit(ui, placeholder: String, max_len: int) -> LineEdit:
	var input := LineEdit.new()
	input.custom_minimum_size.y = 58 if ui._portrait else 36
	input.placeholder_text = placeholder
	input.max_length = max_len
	return input


static func _bio_edit(placeholder: String, height: int) -> TextEdit:
	var bio := TextEdit.new()
	bio.placeholder_text = placeholder
	bio.custom_minimum_size.y = height
	bio.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	return bio


static func _spinbox(ui, minimum: int, maximum: int) -> SpinBox:
	var spin := SpinBox.new()
	spin.custom_minimum_size.y = 58 if ui._portrait else 36
	spin.min_value = minimum
	spin.max_value = maximum
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spin


static func _number(ui, body: VBoxContainer, title: String, maximum: int, minimum: int = 1) -> SpinBox:
	var row: HBoxContainer = ui._row(14)
	body.add_child(row)
	row.add_child(ui._label(title, 18, ui.INK))
	var spin := _spinbox(ui, minimum, maximum)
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
