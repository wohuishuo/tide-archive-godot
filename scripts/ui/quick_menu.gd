class_name UiQuickMenu
extends PanelContainer
## Sleek discreet translucent QuickMenu icon bar above the sumi-ink dialogue dock
## (hidden by scene_view.gd during choices!). Soft feathered ink mist backdrop, warm antique-brass
## monoline glyphs, subtle active indicator bar for auto/skip, >=64px mobile touch targets,
## Android edge-to-edge horizontal safe margins, and zero freed-lambda closures.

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

const ICON_IDLE := Color("#d8cbb2")
const ICON_ACTIVE := Color("#f0d394")
const LABEL_IDLE := Color("#c8bca8")
const LABEL_ACTIVE := Color("#f0d394")

var _ui: Object
var _built := false
var _mist_bg: ColorRect
var _margin: MarginContainer
var _row: HBoxContainer
var _buttons: Dictionary = {}
var _icons: Dictionary = {}
var _labels: Dictionary = {}
var _indicators: Dictionary = {}
var _auto_active := false
var _skip_active := false
var _last_layout_key := ""
var _toggle_idle_sb: StyleBoxFlat
var _toggle_active_sb: StyleBoxFlat
var _toggle_state_init: Dictionary = {}


func _ready() -> void:
	_ensure_built()


func _exit_tree() -> void:
	_kill_button_motions()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_kill_button_motions()


func _kill_button_motions() -> void:
	for id: String in _buttons:
		var btn := _buttons[id] as Button
		if is_instance_valid(btn):
			UiMotion.reset_press_state(btn)


func build(ui: Object) -> void:
	_ui = ui
	_last_layout_key = ""
	_ensure_built()
	refresh_layout()


func refresh_layout() -> void:
	_ensure_built()
	var is_port: bool = _ui == null or bool(_ui.get("_portrait"))
	var vp_w := size.x if size.x > 160.0 else (get_viewport_rect().size.x if is_inside_tree() else 720.0)
	var min_side := 8.0 if vp_w < 600.0 else 16.0
	var insets := UiThemeBuilder.safe_insets(self, 0.0, min_side)
	var in_left := int(roundf(float(insets["left"])))
	var in_right := int(roundf(float(insets["right"])))
	var layout_key := "%d|%d|%d|%d" % [1 if is_port else 0, int(roundf(vp_w)), in_left, in_right]
	if layout_key == _last_layout_key:
		return
	_last_layout_key = layout_key

	var btn_h := 64.0 if is_port else 48.0
	var icon_px := 24.0 if (is_port and vp_w >= 600.0) else (22.0 if is_port else 18.0)
	var font_sz := 18 if is_port else 13
	custom_minimum_size.y = btn_h + 4.0

	if is_instance_valid(_margin):
		_margin.add_theme_constant_override("margin_left", in_left)
		_margin.add_theme_constant_override("margin_right", in_right)
		_margin.add_theme_constant_override("margin_top", 4)
		_margin.add_theme_constant_override("margin_bottom", 0)

	for id: String in _buttons:
		var btn := _buttons[id] as Button
		if is_instance_valid(btn):
			btn.custom_minimum_size = Vector2(48.0, btn_h)
	for id: String in _icons:
		var icon := _icons[id] as TextureRect
		if is_instance_valid(icon):
			icon.custom_minimum_size = Vector2(icon_px, icon_px)
	for id: String in _labels:
		var lbl := _labels[id] as Label
		if is_instance_valid(lbl):
			lbl.add_theme_font_size_override("font_size", font_sz)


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
	custom_minimum_size.y = 68.0
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	# Whisper-light feathered sumi-ink mist melting seamlessly into the dialogue dock below (zero hard box edge).
	_mist_bg = ColorRect.new()
	_mist_bg.name = "_MistBackdrop"
	_mist_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mist_bg.color = Color.WHITE
	var mist_mat := UiAaaAssets.apply_ink_dock(_mist_bg, {
		"texture_mix": 0.0,
		"ink_color": Color(0.051, 0.047, 0.071, 0.56),
		"mist_color": Color(0.105, 0.092, 0.145, 0.24),
		"edge_rim_color": Color(0.784, 0.647, 0.400, 0.0),
		"breath_speed": 0.26,
		"breath_amp": 0.018,
		"feather_height": 0.85,
		"grain_amount": 0.025,
		"bottom_density": 0.54,
		"active": 1.0,
	})
	if mist_mat != null:
		mist_mat.set_shader_parameter("cloud_warp", 0.08)
	add_child(_mist_bg)

	_margin = MarginContainer.new()
	_margin.name = "_SafeMargin"
	_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)

	_row = HBoxContainer.new()
	_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 4)
	_margin.add_child(_row)

	for item: Dictionary in ITEMS:
		var id := str(item["id"])
		var btn := _make_quick_btn(id, str(item["icon"]), str(item["label"]))
		_buttons[id] = btn
		_row.add_child(btn)

	resized.connect(refresh_layout)


func _make_quick_btn(action_id: String, icon_name: String, label_text: String) -> Button:
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(48.0, 64.0)
	btn.tooltip_text = label_text
	UiThemeBuilder.style_button(btn, "ghost", 2, 2)
	btn.add_theme_stylebox_override("hover", UiThemeBuilder.flat_box(Color("#c8a5661c"), Color.TRANSPARENT, 0, 8, 2, 2))
	btn.add_theme_stylebox_override("pressed", UiThemeBuilder.flat_box(Color("#9c1b2e44"), Color.TRANSPARENT, 0, 8, 2, 2))

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(col)

	var tex := UiThemeBuilder.icon_texture(icon_name)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(24.0, 24.0)
		icon.modulate = ICON_IDLE
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(icon)
		_icons[action_id] = icon

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", LABEL_IDLE)
	lbl.add_theme_color_override("font_shadow_color", Color("#0d0c12ee"))
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(lbl)
	_labels[action_id] = lbl

	# Delicate 2px glowing antique-brass / crimson underline shown ONLY when toggle is active.
	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(26.0, 2.0)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.color = Color("#e2c68c")
	bar.visible = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar)
	_indicators[action_id] = bar

	btn.pressed.connect(_on_action_btn_pressed.bind(action_id))
	UiMotion.attach_press_juice(btn, 0.93, 1.04, false, UiThemeBuilder.motion_enabled(_ui))
	return btn


func _on_action_btn_pressed(action_id: String) -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_click")
	action_triggered.emit(action_id)


func _update_toggle_style(id: String, active: bool) -> void:
	if _toggle_state_init.has(id) and bool(_toggle_state_init[id]) == active:
		return
	_toggle_state_init[id] = active
	if _toggle_idle_sb == null:
		_toggle_idle_sb = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 8, 2, 2)
	if _toggle_active_sb == null:
		_toggle_active_sb = UiThemeBuilder.flat_box(Color("#9c1b2e44"), Color("#e2c68c55"), 1, 8, 2, 2)
	var btn: Button = _buttons.get(id) as Button
	if is_instance_valid(btn):
		btn.add_theme_stylebox_override("normal", _toggle_active_sb if active else _toggle_idle_sb)
	var icon: TextureRect = _icons.get(id) as TextureRect
	if is_instance_valid(icon):
		icon.modulate = ICON_ACTIVE if active else ICON_IDLE
	var lbl: Label = _labels.get(id) as Label
	if is_instance_valid(lbl):
		lbl.add_theme_color_override("font_color", LABEL_ACTIVE if active else LABEL_IDLE)
	var bar: ColorRect = _indicators.get(id) as ColorRect
	if is_instance_valid(bar):
		bar.visible = active
