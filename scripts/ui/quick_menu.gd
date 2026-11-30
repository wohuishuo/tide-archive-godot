class_name UiQuickMenu
extends PanelContainer
## Galgame quick-access bar positioned above the dialogue box: 自动, 快进(已读), 记录, 存档, 读档, 设置, 隐藏UI.

signal action_triggered(action_id: String)

const ITEMS := [
	{"id": "auto", "icon": "auto", "label": "自动"},
	{"id": "skip", "icon": "skip", "label": "快进"},
	{"id": "log", "icon": "log", "label": "记录"},
	{"id": "save", "icon": "save", "label": "存档"},
	{"id": "load", "icon": "load", "label": "读档"},
	{"id": "settings", "icon": "settings", "label": "设置"},
	{"id": "hide", "icon": "hide", "label": "隐藏"},
]

var _ui: Object
var _built := false
var _row: HBoxContainer
var _buttons: Dictionary = {}
var _labels: Dictionary = {}
var _auto_active := false
var _skip_active := false


func _ready() -> void:
	_ensure_built()


func build(ui: Object) -> void:
	_ui = ui
	_ensure_built()
	refresh_layout()


func refresh_layout() -> void:
	_ensure_built()
	var is_port: bool = _ui == null or bool(_ui.get("_portrait"))
	var btn_h := 88.0 if is_port else 52.0
	custom_minimum_size.y = btn_h + 6.0
	for id: String in _buttons:
		var btn := _buttons[id] as Button
		if is_instance_valid(btn):
			btn.custom_minimum_size.y = btn_h
	for id: String in _labels:
		var lbl := _labels[id] as Label
		if is_instance_valid(lbl):
			lbl.add_theme_font_size_override("font_size", 16 if is_port else 13)


func set_auto_active(active: bool) -> void:
	_auto_active = active
	_update_toggle_style("auto", active)


func set_skip_active(active: bool) -> void:
	_skip_active = active
	_update_toggle_style("skip", active)


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#09080bcc"), UiThemeBuilder.BRASS_DIM, 1, 4, 4, 3))

	_row = HBoxContainer.new()
	_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 4)
	add_child(_row)

	for item: Dictionary in ITEMS:
		var id := str(item["id"])
		var btn := _make_quick_btn(id, str(item["icon"]), str(item["label"]))
		_buttons[id] = btn
		_row.add_child(btn)


func _make_quick_btn(action_id: String, icon_name: String, label_text: String) -> Button:
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(72, 88)
	btn.tooltip_text = label_text
	UiThemeBuilder.style_button(btn, "chip", 4, 4)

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
		icon.custom_minimum_size = Vector2(24, 24)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(icon)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(lbl)
	_labels[action_id] = lbl

	btn.pressed.connect(func() -> void:
		UiThemeBuilder.play_ui_sfx(_ui, "ui_click")
		action_triggered.emit(action_id)
	)
	return btn


func _update_toggle_style(id: String, active: bool) -> void:
	var btn: Button = _buttons.get(id) as Button
	if is_instance_valid(btn):
		UiThemeBuilder.style_button(btn, "primary" if active else "chip", 4, 4)
	var lbl: Label = _labels.get(id) as Label
	if is_instance_valid(lbl):
		lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if active else UiThemeBuilder.PARCHMENT)
