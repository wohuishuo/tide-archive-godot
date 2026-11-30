class_name UiHud
extends PanelContainer
## Minimal translucent top HUD bar: Pause menu trigger, HP/SAN/Luck icon+num, conditional clock, and timed-task countdown chips.

const LoadoutPanel = preload("res://scripts/loadout_panel.gd")
const Coach = preload("res://scripts/keeper_coach.gd")
const SceneInspection = preload("res://scripts/scene_inspection.gd")

var _ui: Object
var _built := false

var _menu_btn: Button
var _back_btn: Button
var _title_label: Label
var _chapter_label: Label

var _hp_val: Label
var _san_val: Label
var _luck_val: Label
var _hp_pill: PanelContainer
var _san_pill: PanelContainer
var _luck_pill: PanelContainer

var _clock_pill: PanelContainer
var _clock_label: Label
var _stage_btn: Button
var _gear_btn: Button

var _tasks_flow: HFlowContainer
var _warned_tasks: Dictionary = {}
var _last_objective := ""


func _ready() -> void:
	_ensure_built()


func build(ui: Object) -> void:
	_ui = ui
	_ensure_built()
	refresh_layout()


func refresh_layout() -> void:
	_ensure_built()
	var is_port: bool = _ui == null or bool(_ui.get("_portrait"))
	var top_btn_sz := Vector2(88, 60) if is_port else Vector2(46, 40)
	if is_instance_valid(_menu_btn):
		_menu_btn.custom_minimum_size = Vector2(88, 60) if is_port else Vector2(46, 40)
	if is_instance_valid(_back_btn):
		_back_btn.custom_minimum_size = Vector2(56, 60) if is_port else Vector2(40, 40)
	if is_instance_valid(_gear_btn):
		_gear_btn.custom_minimum_size = top_btn_sz
	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null and is_instance_valid(_title_label):
		_title_label.add_theme_font_override("font", serif)


func reset_scene_tracking() -> void:
	_warned_tasks.clear()
	_last_objective = ""


func refresh(session: StorySession) -> void:
	_ensure_built()
	if session == null:
		return

	var story: Dictionary = session.story if session.story is Dictionary else {}
	var scene: Dictionary = session.current()
	var is_port: bool = _ui == null or bool(_ui.get("_portrait"))

	var title_text := str(story.get("title", "潮痕档案"))
	var chapter_text := str(scene.get("chapter", "")).strip_edges()
	var place_text := str(scene.get("place", "")).strip_edges()
	_title_label.text = title_text
	_title_label.tooltip_text = title_text
	var sub_parts := PackedStringArray()
	if not chapter_text.is_empty():
		sub_parts.append(chapter_text)
	if not place_text.is_empty():
		sub_parts.append(place_text)
	_chapter_label.text = " · ".join(sub_parts)
	_chapter_label.visible = not sub_parts.is_empty()

	# Vitals: icon + number
	_hp_val.text = "%d/%d" % [session.hp, session.max_hp]
	var hp_ratio := float(session.hp) / float(maxi(1, session.max_hp))
	_hp_val.add_theme_color_override("font_color", Color("#ff8f86") if hp_ratio <= 0.35 else UiThemeBuilder.PARCHMENT)
	var injury := session.injury_penalty()
	_hp_pill.tooltip_text = "生命值 %d / %d%s" % [session.hp, session.max_hp, "（伤势惩罚 -%d）" % injury if injury > 0 else ""]

	var san_suffix := "!" if int(session.active_madness.get("remaining_checks", 0)) > 0 else ""
	_san_val.text = "%d%s" % [session.sanity, san_suffix]
	_san_val.add_theme_color_override("font_color", Color("#d3a8ff") if session.sanity <= 40 else UiThemeBuilder.PARCHMENT)
	_san_pill.tooltip_text = "理智值 %d / %d" % [session.sanity, session.max_sanity()]

	_luck_val.text = "%d" % session.luck
	_luck_pill.tooltip_text = "幸运值 %d / %d" % [session.luck, session.max_luck]

	# Timed tasks & conditional clock visibility
	var tasks: Array[Dictionary] = session.active_tasks() if session.has_method("active_tasks") else []
	var has_clock := session.has_method("clock_enabled") and bool(session.call("clock_enabled"))
	var show_clock := has_clock or not tasks.is_empty()
	if show_clock:
		var clk_txt := str(session.call("clock_text")) if has_clock else ""
		if clk_txt.is_empty() and not tasks.is_empty():
			clk_txt = "余%d分" % int(tasks[0].get("remaining", 0))
		_clock_label.text = clk_txt
		_clock_pill.visible = not clk_txt.is_empty()
	else:
		_clock_pill.visible = false

	_refresh_tasks_row(tasks, is_port)

	# Quick stage inspection or coach chip
	var btn_h := 56.0 if is_port else 36.0
	if scene.has("inspection") and SceneInspection.validate(scene).is_empty():
		_stage_btn.text = "勘验现场"
		_stage_btn.set_meta("action", "inspect")
		_stage_btn.custom_minimum_size = Vector2(108.0 if is_port else 88.0, btn_h)
		_stage_btn.visible = true
	elif _ui != null and _ui.get("TRAINING_IDS") is Array and story.get("id", "") in _ui.get("TRAINING_IDS"):
		_stage_btn.text = "教练"
		_stage_btn.set_meta("action", "coach")
		_stage_btn.custom_minimum_size = Vector2(88.0 if is_port else 68.0, btn_h)
		_stage_btn.visible = true
	else:
		_stage_btn.visible = false

	# Objective toast upon entering scene with new objective
	var objective := str(scene.get("objective", "")).strip_edges()
	if not objective.is_empty() and objective != _last_objective:
		_last_objective = objective
		if _ui != null and is_instance_valid(_ui.get("_fx")):
			var fx: Object = _ui.get("_fx")
			if fx.has_method("toast"):
				fx.call("toast", "目标：" + objective, "info")
	elif objective.is_empty():
		_last_objective = ""


func _refresh_tasks_row(tasks: Array[Dictionary], is_port: bool) -> void:
	for child: Node in _tasks_flow.get_children():
		_tasks_flow.remove_child(child)
		child.queue_free()

	if tasks.is_empty():
		_tasks_flow.visible = false
		return

	_tasks_flow.visible = true
	var newly_warned := false
	for t: Dictionary in tasks:
		var tid := str(t.get("id", ""))
		var title := str(t.get("title", tid))
		var remaining := int(t.get("remaining", 0))
		var deadline := str(t.get("deadline_text", ""))
		var warning := bool(t.get("warning", false))

		if warning and not _warned_tasks.has(tid):
			_warned_tasks[tid] = true
			newly_warned = true
		elif not warning:
			_warned_tasks.erase(tid)

		var chip := PanelContainer.new()
		var border_col := Color("#e05252") if warning else UiThemeBuilder.BRASS
		var fill_col := Color("#2c0f14e0") if warning else Color("#121017d8")
		chip.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(fill_col, border_col, 1, 4, 10, 5))
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(row)

		var icon_tex := UiThemeBuilder.icon_texture("task")
		if icon_tex != null:
			var icon := TextureRect.new()
			icon.texture = icon_tex
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(18, 18)
			icon.modulate = Color("#ff8f86") if warning else UiThemeBuilder.BRASS_BRIGHT
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)

		var lbl := Label.new()
		var suffix := "余%d分" % remaining
		if not deadline.is_empty() and not deadline.begins_with("限时"):
			suffix += " (%s)" % deadline
		lbl.text = "%s · %s" % [title, suffix]
		lbl.add_theme_color_override("font_color", Color("#ff9c94") if warning else UiThemeBuilder.PARCHMENT)
		lbl.add_theme_font_size_override("font_size", 16 if is_port else 14)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lbl)

		_tasks_flow.add_child(chip)

	if newly_warned and DisplayServer.get_name() != "headless" and _ui != null:
		var audio: Variant = _ui.get("_audio")
		if audio is Object and (audio as Object).has_method("sfx"):
			(audio as Object).call("sfx", "clock_warning")


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0))

	var root_col := VBoxContainer.new()
	root_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_col.add_theme_constant_override("separation", 4)
	root_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_col)

	var bar := PanelContainer.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#09080cb8"), Color("#5c4a2e88"), 1, 0, 8, 6))
	root_col.add_child(bar)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 4)
	bar.add_child(stack)

	var top_row := HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 6)
	stack.add_child(top_row)

	_back_btn = Button.new()
	_back_btn.tooltip_text = "返回"
	_back_btn.custom_minimum_size = Vector2(56, 60)
	_back_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back_tex := UiThemeBuilder.icon_texture("back")
	if back_tex != null:
		_back_btn.icon = back_tex
		_back_btn.expand_icon = true
	else:
		_back_btn.text = "返回"
	UiThemeBuilder.style_button(_back_btn, "chip", 6, 4)
	_back_btn.pressed.connect(_on_back_pressed)
	top_row.add_child(_back_btn)

	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_constant_override("separation", 0)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(heading)

	_title_label = Label.new()
	_title_label.text = "潮痕档案"
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_label.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(_title_label)

	_chapter_label = Label.new()
	_chapter_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_chapter_label.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
	_chapter_label.add_theme_font_size_override("font_size", 13)
	_chapter_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapter_label.visible = false
	heading.add_child(_chapter_label)

	_clock_pill = PanelContainer.new()
	_clock_pill.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#151117cc"), UiThemeBuilder.BRASS, 1, 4, 8, 4))
	_clock_pill.visible = false
	_clock_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(_clock_pill)

	var clock_row := HBoxContainer.new()
	clock_row.add_theme_constant_override("separation", 4)
	clock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_pill.add_child(clock_row)
	var clk_tex := UiThemeBuilder.icon_texture("clock")
	if clk_tex != null:
		var clk_icon := TextureRect.new()
		clk_icon.texture = clk_tex
		clk_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		clk_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		clk_icon.custom_minimum_size = Vector2(18, 18)
		clk_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clock_row.add_child(clk_icon)
	_clock_label = Label.new()
	_clock_label.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	_clock_label.add_theme_font_size_override("font_size", 16)
	_clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_row.add_child(_clock_label)

	_gear_btn = Button.new()
	_gear_btn.tooltip_text = "装备与行囊"
	_gear_btn.custom_minimum_size = Vector2(56, 60)
	_gear_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gear_tex := UiThemeBuilder.icon_texture("gear")
	if gear_tex != null:
		_gear_btn.icon = gear_tex
		_gear_btn.expand_icon = true
	else:
		_gear_btn.text = "装"
	UiThemeBuilder.style_button(_gear_btn, "chip", 6, 4)
	_gear_btn.pressed.connect(_on_gear_pressed)
	top_row.add_child(_gear_btn)

	_menu_btn = Button.new()
	_menu_btn.text = "菜单"
	_menu_btn.tooltip_text = "暂停菜单"
	_menu_btn.custom_minimum_size = Vector2(88, 60)
	_menu_btn.add_theme_font_size_override("font_size", 16)
	var menu_tex := UiThemeBuilder.icon_texture("menu")
	if menu_tex != null:
		_menu_btn.icon = menu_tex
	UiThemeBuilder.style_button(_menu_btn, "chip", 8, 4)
	_menu_btn.pressed.connect(_on_menu_pressed)
	top_row.add_child(_menu_btn)

	# Second compact row: HP / SAN / Luck icon+num + optional Inspect/Coach action
	var vitals_row := HBoxContainer.new()
	vitals_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vitals_row.add_theme_constant_override("separation", 6)
	stack.add_child(vitals_row)

	var hp_pair := _make_vital_pill("hp", Color("#a82c32"))
	_hp_pill = hp_pair["pill"]
	_hp_val = hp_pair["val"]
	vitals_row.add_child(_hp_pill)

	var san_pair := _make_vital_pill("san", Color("#8d66a3"))
	_san_pill = san_pair["pill"]
	_san_val = san_pair["val"]
	vitals_row.add_child(_san_pill)

	var luck_pair := _make_vital_pill("luck", UiThemeBuilder.BRASS)
	_luck_pill = luck_pair["pill"]
	_luck_val = luck_pair["val"]
	vitals_row.add_child(_luck_pill)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_row.add_child(spacer)

	_stage_btn = Button.new()
	_stage_btn.visible = false
	_stage_btn.add_theme_font_size_override("font_size", 15)
	UiThemeBuilder.style_button(_stage_btn, "primary", 10, 4)
	_stage_btn.pressed.connect(_on_stage_btn_pressed)
	vitals_row.add_child(_stage_btn)

	_tasks_flow = HFlowContainer.new()
	_tasks_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tasks_flow.add_theme_constant_override("h_separation", 6)
	_tasks_flow.add_theme_constant_override("v_separation", 4)
	_tasks_flow.visible = false
	_tasks_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(_tasks_flow)


func _make_vital_pill(icon_name: String, border_col: Color) -> Dictionary:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#121015cc"), border_col, 1, 4, 8, 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)

	var tex := UiThemeBuilder.icon_texture(icon_name)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(18, 18)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)

	var val := Label.new()
	val.text = "--"
	val.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	val.add_theme_font_size_override("font_size", 17)
	val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(val)
	return {"pill": pill, "val": val}


func _on_back_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_click")
	if _ui != null and _ui.has_method("_return_home"):
		_ui.call("_return_home")


func _on_gear_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui != null:
		LoadoutPanel.show(_ui)


func _on_menu_pressed() -> void:
	if _ui != null:
		UiPauseMenu.show(_ui)


func _on_stage_btn_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui == null:
		return
	var act := str(_stage_btn.get_meta("action", ""))
	if act == "inspect" and _ui.has_method("_inspect_scene"):
		_ui.call("_inspect_scene")
	elif act == "coach":
		Coach.show(_ui)
