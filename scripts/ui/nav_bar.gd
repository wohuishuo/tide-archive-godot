class_name UiNavBar
extends PanelContainer
## Compatibility tactile bottom 5-button navigation bar with forged 3D metallic medallions,
## ornate top divider line, safe-area bottom inset, and >=64px mobile touch targets.

const LoadoutPanel = preload("res://scripts/loadout_panel.gd")
const CharacterPanel = preload("res://scripts/character_panel.gd")
const TimelinePanel = preload("res://scripts/timeline_panel.gd")

var _ui: Object
var _built := false


func _ready() -> void:
	_ensure_built()


func build(ui: Object) -> void:
	_ui = ui
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var safe := UiAaaAssets.safe_insets(self, 8.0, 8.0)
	var bot_pad := clampf(float(safe.get("bottom", 8.0)), 6.0, 24.0)
	custom_minimum_size.y = 76.0 + bot_pad

	var bar_box := UiThemeBuilder.flat_box(Color("#0d0c12ec"), UiThemeBuilder.BRASS_PATINA, 0, 0, 8, 4)
	bar_box.border_width_top = 1
	bar_box.content_margin_bottom = bot_pad
	add_theme_stylebox_override("panel", bar_box)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 2)
	add_child(stack)

	stack.add_child(UiAaaAssets.make_divider(8.0, Color(1.0, 1.0, 1.0, 0.55)))

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	stack.add_child(row)

	var items := [
		{"id": "journal", "icon": "nav_notebook", "label": "笔记"},
		{"id": "loadout", "icon": "nav_bag", "label": "装备"},
		{"id": "character", "icon": "nav_cases", "label": "人物"},
		{"id": "timeline", "icon": "nav_map", "label": "时间线"},
		{"id": "settings", "icon": "nav_settings", "label": "设置"},
	]
	var motion_ok := UiThemeBuilder.motion_enabled(_ui)
	for item: Dictionary in items:
		row.add_child(_make_nav_button(str(item["id"]), str(item["icon"]), str(item["label"]), motion_ok))


func _make_nav_button(action_id: String, icon_name: String, label_text: String, motion_ok: bool) -> Button:
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = 68.0
	btn.tooltip_text = label_text
	btn.add_theme_stylebox_override("normal", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, 4, 4))
	btn.add_theme_stylebox_override("hover", UiThemeBuilder.flat_box(Color("#c8a5661a"), UiThemeBuilder.BRASS_DIM, 1, 6, 4, 4))
	btn.add_theme_stylebox_override("pressed", UiThemeBuilder.flat_box(Color("#9c1b2e44"), UiThemeBuilder.BRASS, 1, 6, 4, 4))
	btn.add_theme_stylebox_override("disabled", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, 4, 4))
	btn.add_theme_stylebox_override("focus", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c77"), 1, 6, 4, 4))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(col)

	var tex := UiThemeBuilder.icon_texture(icon_name)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(30, 30)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(icon)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(lbl)

	UiMotion.attach_press_juice(btn, 0.94, 1.03, false, motion_ok)
	btn.pressed.connect(_on_nav_pressed.bind(action_id))
	return btn


func _on_nav_pressed(action_id: String) -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui == null:
		return
	match action_id:
		"journal":
			if _ui.has_method("_show_journal"):
				_ui.call("_show_journal")
		"loadout":
			LoadoutPanel.show(_ui)
		"character":
			CharacterPanel.show(_ui, {}, _ui.get("_session"))
		"timeline":
			TimelinePanel.show(_ui)
		"settings":
			if _ui.has_method("_show_settings"):
				_ui.call("_show_settings")
