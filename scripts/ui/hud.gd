class_name UiHud
extends PanelContainer
## Top ~96px portrait HUD bar with back button, chapter, rolling clock, HP/SAN/Luck meters, quick-gear, and objective banner.

const LoadoutPanel = preload("res://scripts/loadout_panel.gd")

var _ui: Object
var _built := false

var _back_btn: Button
var _title_label: Label
var _chapter_label: Label
var _clock_pill: PanelContainer
var _clock_label: Label
var _gear_btn: Button

var _hp_bar: ProgressBar
var _hp_val: Label
var _san_bar: ProgressBar
var _san_val: Label
var _luck_bar: ProgressBar
var _luck_val: Label

var _objective_bar: PanelContainer
var _objective_label: Label

var _last_clock_text := ""
var _clock_tween: Tween
var _meter_tweens: Dictionary = {}


func _ready() -> void:
	_ensure_built()


func build(ui: Object) -> void:
	_ui = ui
	_ensure_built()
	var is_port: bool = _ui != null and _ui.get("_portrait") == true
	if is_instance_valid(_back_btn):
		_back_btn.custom_minimum_size = Vector2(48, 48) if is_port else Vector2(42, 38)
	if is_instance_valid(_gear_btn):
		_gear_btn.custom_minimum_size = Vector2(48, 48) if is_port else Vector2(40, 38)
	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null and is_instance_valid(_title_label):
		_title_label.add_theme_font_override("font", serif)


func refresh(session: StorySession) -> void:
	_ensure_built()
	if session == null:
		return

	var story: Dictionary = session.story if session.story is Dictionary else {}
	var scene: Dictionary = session.current()
	var title_text := str(story.get("title", "潮痕档案"))
	var chapter_text := str(scene.get("chapter", "")).strip_edges()

	_title_label.text = title_text
	_title_label.tooltip_text = title_text
	_chapter_label.text = chapter_text
	_chapter_label.visible = not chapter_text.is_empty()

	var clock_on := session.has_method("clock_enabled") and bool(session.call("clock_enabled"))
	if clock_on:
		var new_clock := str(session.call("clock_text")) if session.has_method("clock_text") else ""
		_clock_pill.visible = not new_clock.is_empty()
		_update_clock(new_clock)
	elif story.has("time_limit"):
		var remaining := maxi(0, int(story.get("time_limit", 0)) - session.elapsed_minutes)
		_clock_pill.visible = true
		_update_clock("余 %d分" % remaining)
	else:
		_clock_pill.visible = false
		_last_clock_text = ""

	var has_loadout := session.has_method("loadout_enabled") and bool(session.call("loadout_enabled"))
	_gear_btn.visible = has_loadout

	var hp_max := maxi(1, session.max_hp)
	_animate_meter("hp", _hp_bar, float(hp_max), float(session.hp))
	_hp_val.text = "%d/%d" % [session.hp, session.max_hp]
	var injury := session.injury_penalty()
	_hp_bar.tooltip_text = "生命值 %d / %d%s" % [session.hp, session.max_hp, "（伤势惩罚 -%d）" % injury if injury > 0 else ""]

	_animate_meter("san", _san_bar, 100.0, float(session.sanity))
	var san_suffix := " · 狂" if int(session.active_madness.get("remaining_checks", 0)) > 0 else ""
	_san_val.text = "%d%s" % [session.sanity, san_suffix]

	var luck_max := maxi(1, session.max_luck)
	_animate_meter("luck", _luck_bar, float(luck_max), float(session.luck))
	_luck_val.text = "%d" % session.luck
	_luck_bar.tooltip_text = "幸运 %d / %d" % [session.luck, session.max_luck]

	var objective := str(scene.get("objective", "")).strip_edges()
	_objective_bar.visible = not objective.is_empty()
	if not objective.is_empty():
		_objective_label.text = "目标：" + objective


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0))

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	var top_bar := PanelContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.custom_minimum_size.y = 96
	top_bar.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("hud"))
	root.add_child(top_bar)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 6)
	top_bar.add_child(stack)

	var row_top := HBoxContainer.new()
	row_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_top.add_theme_constant_override("separation", 8)
	stack.add_child(row_top)

	_back_btn = Button.new()
	var is_port: bool = _ui != null and _ui.get("_portrait") == true
	_back_btn.custom_minimum_size = Vector2(48, 48) if is_port else Vector2(42, 38)
	_back_btn.tooltip_text = "返回标题"
	var back_icon := UiThemeBuilder.icon_texture("back")
	if back_icon != null:
		_back_btn.icon = back_icon
		_back_btn.expand_icon = true
	else:
		_back_btn.text = "‹"
	UiThemeBuilder.style_button(_back_btn, "chip", 6, 4)
	_back_btn.pressed.connect(_on_back_pressed)
	row_top.add_child(_back_btn)

	var heading_col := VBoxContainer.new()
	heading_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_col.add_theme_constant_override("separation", 1)
	row_top.add_child(heading_col)

	_title_label = Label.new()
	_title_label.text = "潮痕档案"
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_label.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_title_label.add_theme_font_size_override("font_size", 17)
	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null:
		_title_label.add_theme_font_override("font", serif)
	heading_col.add_child(_title_label)

	_chapter_label = Label.new()
	_chapter_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_chapter_label.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
	_chapter_label.add_theme_font_size_override("font_size", 12)
	_chapter_label.visible = false
	heading_col.add_child(_chapter_label)

	_clock_pill = PanelContainer.new()
	_clock_pill.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#151117"), UiThemeBuilder.BRASS, 1, 4, 8, 4))
	_clock_pill.visible = false
	row_top.add_child(_clock_pill)

	var clock_row := HBoxContainer.new()
	clock_row.add_theme_constant_override("separation", 4)
	_clock_pill.add_child(clock_row)

	var clock_tex := UiThemeBuilder.icon_texture("clock")
	if clock_tex != null:
		var clock_icon := TextureRect.new()
		clock_icon.texture = clock_tex
		clock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		clock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		clock_icon.custom_minimum_size = Vector2(16, 16)
		clock_row.add_child(clock_icon)

	_clock_label = Label.new()
	_clock_label.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	_clock_label.add_theme_font_size_override("font_size", 15)
	clock_row.add_child(_clock_label)

	_gear_btn = Button.new()
	var port_gear: bool = _ui != null and _ui.get("_portrait") == true
	_gear_btn.custom_minimum_size = Vector2(48, 48) if port_gear else Vector2(40, 38)
	_gear_btn.tooltip_text = "快速查看装备"
	var gear_icon := UiThemeBuilder.icon_texture("gear")
	if gear_icon != null:
		_gear_btn.icon = gear_icon
		_gear_btn.expand_icon = true
	else:
		_gear_btn.text = "装"
	UiThemeBuilder.style_button(_gear_btn, "chip", 6, 4)
	_gear_btn.visible = false
	_gear_btn.pressed.connect(_on_gear_pressed)
	row_top.add_child(_gear_btn)

	var meters_row := HBoxContainer.new()
	meters_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meters_row.add_theme_constant_override("separation", 8)
	stack.add_child(meters_row)

	var hp_pair := _create_meter(meters_row, "hp", "生命", UiThemeBuilder.CRIMSON, "生命值")
	_hp_bar = hp_pair["bar"]
	_hp_val = hp_pair["val"]

	var san_pair := _create_meter(meters_row, "san", "理智", UiThemeBuilder.SAN_PURPLE, "理智(意志/POW)")
	_san_bar = san_pair["bar"]
	_san_val = san_pair["val"]

	var luck_pair := _create_meter(meters_row, "luck", "幸运", UiThemeBuilder.BRASS, "幸运值")
	_luck_bar = luck_pair["bar"]
	_luck_val = luck_pair["val"]

	_objective_bar = PanelContainer.new()
	_objective_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var obj_style := UiThemeBuilder.flat_box(Color("#0f1517ee"), UiThemeBuilder.TEAL, 1, 3, 12, 5)
	obj_style.border_width_left = 3
	_objective_bar.add_theme_stylebox_override("panel", obj_style)
	_objective_bar.visible = false
	root.add_child(_objective_bar)

	_objective_label = Label.new()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_objective_label.add_theme_font_size_override("font_size", 14)
	_objective_bar.add_child(_objective_label)


func _create_meter(parent: HBoxContainer, icon_name: String, caption: String, bar_color: Color, tip: String) -> Dictionary:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.tooltip_text = tip
	box.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#121015d8"), Color("#2c2520"), 1, 3, 6, 4))
	parent.add_child(box)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	box.add_child(col)

	var top := HBoxContainer.new()
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_theme_constant_override("separation", 4)
	col.add_child(top)

	var tex := UiThemeBuilder.icon_texture(icon_name)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(14, 14)
		top.add_child(icon)

	var name_lbl := Label.new()
	name_lbl.text = caption
	name_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if icon_name == "san":
		name_lbl.text = "理智(意志/POW)"
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(name_lbl)

	var val_lbl := Label.new()
	val_lbl.text = "--"
	val_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	val_lbl.add_theme_font_size_override("font_size", 12)
	top.add_child(val_lbl)

	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 6
	bar.show_percentage = false
	bar.tooltip_text = tip
	bar.add_theme_stylebox_override("background", UiThemeBuilder.flat_box(UiThemeBuilder.INK_BLACK, Color("#2b2320"), 1, 2, 0, 0))
	bar.add_theme_stylebox_override("fill", UiThemeBuilder.flat_box(bar_color, bar_color.lightened(0.2), 0, 2, 0, 0))
	col.add_child(bar)

	return {"bar": bar, "val": val_lbl}


func _animate_meter(key: String, bar: ProgressBar, max_val: float, target_val: float) -> void:
	bar.max_value = max_val
	var clamped := clampf(target_val, 0.0, max_val)
	if not UiThemeBuilder.motion_enabled(_ui) or not is_inside_tree():
		bar.value = clamped
		return
	var prev: Variant = _meter_tweens.get(key)
	if prev is Tween and (prev as Tween).is_valid():
		(prev as Tween).kill()
	var tw := create_tween().bind_node(bar)
	_meter_tweens[key] = tw
	tw.tween_property(bar, "value", clamped, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _update_clock(new_text: String) -> void:
	if new_text == _last_clock_text:
		_clock_label.text = new_text
		return
	var prev_text := _last_clock_text
	_last_clock_text = new_text
	if prev_text.is_empty() or not UiThemeBuilder.motion_enabled(_ui) or not is_inside_tree():
		_clock_label.text = new_text
		return
	if _clock_tween != null and _clock_tween.is_valid():
		_clock_tween.kill()
	_clock_pill.pivot_offset = _clock_pill.size * 0.5
	_clock_tween = create_tween().bind_node(_clock_pill)
	var old_mins := _parse_hhmm(prev_text)
	var new_mins := _parse_hhmm(new_text)
	if old_mins >= 0 and new_mins >= 0 and new_mins != old_mins:
		var delta := new_mins - old_mins
		if delta < 0:
			delta += 1440
		if delta > 0 and delta <= 240:
			_clock_tween.tween_method(func(t: float) -> void:
				var cur := (old_mins + roundi(delta * t)) % 1440
				_clock_label.text = "%02d:%02d" % [cur / 60, cur % 60]
			, 0.0, 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_clock_tween.parallel().tween_property(_clock_pill, "scale", Vector2(1.06, 1.06), 0.16)
			_clock_tween.tween_property(_clock_pill, "scale", Vector2.ONE, 0.18)
			_clock_tween.tween_callback(func() -> void: _clock_label.text = new_text)
			return
	_clock_label.text = new_text
	_clock_pill.scale = Vector2(1.07, 1.07)
	_clock_tween.tween_property(_clock_pill, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _parse_hhmm(text: String) -> int:
	if text.length() != 5 or text.substr(2, 1) != ":":
		return -1
	var h_str := text.substr(0, 2)
	var m_str := text.substr(3, 2)
	if not h_str.is_valid_int() or not m_str.is_valid_int():
		return -1
	var h := h_str.to_int()
	var m := m_str.to_int()
	if h < 0 or h > 23 or m < 0 or m > 59:
		return -1
	return h * 60 + m


func _on_back_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_click")
	if _ui != null and _ui.has_method("_return_home"):
		_ui.call("_return_home")


func _on_gear_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui != null:
		LoadoutPanel.show(_ui)
