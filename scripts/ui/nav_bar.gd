class_name UiNavBar
extends PanelContainer
## Compatibility bottom 5-button navigation bar (replaced in primary layout by UiQuickMenu + UiPauseMenu).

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
	custom_minimum_size.y = 88
	var bar_box := UiThemeBuilder.panel_box("hud")
	if bar_box is StyleBoxFlat:
		var flat := bar_box as StyleBoxFlat
		flat.border_width_bottom = 0
		flat.border_width_top = 2
	add_theme_stylebox_override("panel", bar_box)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	add_child(row)

	var items := [
		{"id": "journal", "icon": "journal", "label": "笔记"},
		{"id": "loadout", "icon": "gear", "label": "装备"},
		{"id": "character", "icon": "person", "label": "人物"},
		{"id": "timeline", "icon": "timeline", "label": "时间线"},
		{"id": "settings", "icon": "settings", "label": "设置"},
	]
	for item: Dictionary in items:
		row.add_child(_make_nav_button(str(item["id"]), str(item["icon"]), str(item["label"])))


func _make_nav_button(action_id: String, icon_name: String, label_text: String) -> Button:
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = 88
	btn.tooltip_text = label_text
	UiThemeBuilder.style_button(btn, "chip", 6, 4)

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
		icon.custom_minimum_size = Vector2(22, 22)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(icon)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(lbl)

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
