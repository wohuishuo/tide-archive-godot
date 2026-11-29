extends RefCounted

const SKILLS := ["observe","reason","resolve","fight","agility"]
const NAMES := ["观察","推理","意志","斗殴","敏捷"]
const PROFILES := [
	{"label":"急脚信使","hp":9,"skills":[68,49,53,25,85]},
	{"label":"卷宗校对","hp":10,"skills":[72,82,53,30,43]},
	{"label":"值班领队","hp":12,"skills":[46,49,66,72,47]},
]


static func show(ui, for_cast: bool) -> void:
	var body: VBoxContainer = ui._open_modal("创建调查员", "可从一种职业起步，再填写自己的名字、经历和能力。")
	var name_box := LineEdit.new()
	name_box.custom_minimum_size.y = 58 if ui._portrait else 36
	name_box.placeholder_text = "姓名"
	name_box.max_length = 60
	body.add_child(name_box)
	var role := LineEdit.new()
	role.custom_minimum_size.y = name_box.custom_minimum_size.y
	role.placeholder_text = "职业"
	role.max_length = 70
	body.add_child(role)
	var bio := TextEdit.new()
	bio.placeholder_text = "这次调查为何与你有关？"
	bio.custom_minimum_size.y = 78
	bio.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	body.add_child(bio)
	var presets := HFlowContainer.new()
	body.add_child(presets)
	var controls: Array[SpinBox] = []
	for i in SKILLS.size():
		controls.append(_number(ui, body, NAMES[i], 99))
	var health := _number(ui, body, "生命", 100)
	for preset: Dictionary in PROFILES:
		presets.add_child(ui._button(preset.label, _apply.bind(preset, role, controls, health), "quiet"))
	_apply(PROFILES[0], role, controls, health)
	var notice: Label = ui._wrap("", ui.DANGER, 17)
	body.add_child(notice)
	body.add_child(ui._button("保存人物卡", func():
		var skills := {}
		for i in SKILLS.size():
			skills[SKILLS[i]] = int(controls[i].value)
		var data := {"name":name_box.text, "role":role.text, "bio":bio.text, "hp":int(health.value), "skills":skills}
		var checked := StoryImport.character_from_text(JSON.stringify(data))
		if not checked.ok:
			notice.text = checked.error
			return
		ui._file_kind = "character"
		ui._return_to_cast = for_cast
		ui._finish_import(checked)
	, "primary"))


static func _number(ui, body: VBoxContainer, title: String, maximum: int) -> SpinBox:
	var row: HBoxContainer = ui._row(14)
	body.add_child(row)
	row.add_child(ui._label(title, 18, ui.INK))
	var spin := SpinBox.new()
	spin.custom_minimum_size.y = 58 if ui._portrait else 36
	spin.min_value = 1
	spin.max_value = maximum
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spin)
	return spin


static func _apply(preset: Dictionary, role: LineEdit, controls: Array[SpinBox], health: SpinBox) -> void:
	role.text = preset.label
	health.value = preset.hp
	for i in controls.size():
		controls[i].value = preset.skills[i]
