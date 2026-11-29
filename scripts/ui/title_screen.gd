class_name UiTitleScreen
extends Control
## Portrait-first gothic title screen using ui_title_bg.jpg (with fallback), centered 9:16 desktop column, and ornate action stack.

const CaseDesk = preload("res://scripts/case_desk.gd")
const RulesReference = preload("res://scripts/rules_reference.gd")

var _left_wing: PanelContainer
var _right_wing: PanelContainer
var _column_frame: PanelContainer


static func build(ui: Object, has_save: bool, works_count: int) -> Control:
	var screen := UiTitleScreen.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen._setup(ui, has_save, works_count)
	return screen


func _setup(ui: Object, has_save: bool, works_count: int) -> void:
	resized.connect(_update_layout)

	# 1. Atmospheric blurred/dimmed desktop backdrop + portrait-first column
	var theater_row := HBoxContainer.new()
	theater_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theater_row.add_theme_constant_override("separation", 0)
	add_child(theater_row)

	var wing_style := UiThemeBuilder.flat_box(Color("#060508cc"), Color.TRANSPARENT, 0, 0, 0, 0)
	_left_wing = PanelContainer.new()
	_left_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_wing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_wing.add_theme_stylebox_override("panel", wing_style)
	theater_row.add_child(_left_wing)

	_column_frame = PanelContainer.new()
	_column_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column_frame.clip_contents = true
	_column_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(UiThemeBuilder.INK_BLACK, UiThemeBuilder.BRASS_DIM, 1, 0, 0, 0))
	theater_row.add_child(_column_frame)

	_right_wing = PanelContainer.new()
	_right_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_wing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_wing.add_theme_stylebox_override("panel", wing_style)
	theater_row.add_child(_right_wing)

	var stage := Control.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	_column_frame.add_child(stage)

	var bg_base := ColorRect.new()
	bg_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_base.color = UiThemeBuilder.INK_BLACK
	bg_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(bg_base)

	var bg_tex := _resolve_title_bg(ui)
	if bg_tex != null:
		var bg_rect := TextureRect.new()
		bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg_rect.texture = bg_tex
		bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(bg_rect)

	var scrim := TextureRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.70, 1.0])
	grad.colors = PackedColorArray([
		Color("#0b0a0c99"),
		Color("#0b0a0c44"),
		Color("#0b0a0cd8"),
		Color("#0b0a0cfa"),
	])
	var ramp := GradientTexture2D.new()
	ramp.gradient = grad
	ramp.width = 4
	ramp.height = 512
	ramp.fill_to = Vector2(0.0, 1.0)
	scrim.texture = ramp
	stage.add_child(scrim)

	# 2. Centered content stack inside the 9:16 column
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(center)

	var shell := MarginContainer.new()
	shell.custom_minimum_size.x = 460
	shell.add_theme_constant_override("margin_left", 20)
	shell.add_theme_constant_override("margin_right", 20)
	shell.add_theme_constant_override("margin_top", 20)
	shell.add_theme_constant_override("margin_bottom", 20)
	center.add_child(shell)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 16)
	shell.add_child(col)

	# Masthead
	var masthead := VBoxContainer.new()
	masthead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	masthead.alignment = BoxContainer.ALIGNMENT_CENTER
	masthead.add_theme_constant_override("separation", 8)
	col.add_child(masthead)

	var emblem := Label.new()
	emblem.text = "◈  雾港卷宗  ·  本地调查  ◈"
	emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emblem.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
	emblem.add_theme_font_size_override("font_size", 15)
	masthead.add_child(emblem)

	var title_lbl := Label.new()
	title_lbl.text = "潮痕档案"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	title_lbl.add_theme_font_size_override("font_size", 62)
	title_lbl.add_theme_color_override("font_shadow_color", Color("#000000cc"))
	title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	var serif := UiThemeBuilder.ui_font(ui, true)
	if serif != null:
		title_lbl.add_theme_font_override("font", serif)
	masthead.add_child(title_lbl)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(180, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.color = UiThemeBuilder.CRIMSON
	masthead.add_child(rule)

	var tag_lbl := Label.new()
	tag_lbl.text = "渡口的末班船回来了，乘客名单上却少了一行。"
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	tag_lbl.add_theme_font_size_override("font_size", 17)
	masthead.add_child(tag_lbl)

	# Action menu card
	var menu_panel := PanelContainer.new()
	menu_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_panel.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("panel"))
	col.add_child(menu_panel)

	var actions := VBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation", 10)
	menu_panel.add_child(actions)

	if has_save:
		var cont_btn := _make_menu_button("继续调查", "primary", func() -> void:
			UiThemeBuilder.play_ui_sfx(ui, "ui_click")
			if ui != null and ui.has_method("_continue"):
				ui.call("_continue")
		)
		actions.add_child(cont_btn)

	var case_btn := _make_menu_button("选择委托", "normal" if has_save else "primary", func() -> void:
		UiThemeBuilder.play_ui_sfx(ui, "ui_open")
		if ui != null:
			CaseDesk.select_case(ui)
	)
	actions.add_child(case_btn)

	var drill_btn := _make_menu_button("新手演练", "normal", func() -> void:
		UiThemeBuilder.play_ui_sfx(ui, "ui_open")
		if ui != null and ui.has_method("_training_menu"):
			ui.call("_training_menu")
	)
	actions.add_child(drill_btn)

	var rules_caption := "规则与导入" if works_count <= 0 else "规则与导入（已收录 %d 份作品）" % works_count
	var rules_btn := _make_menu_button(rules_caption, "normal", func() -> void:
		UiThemeBuilder.play_ui_sfx(ui, "ui_open")
		_open_rules_and_import(ui, works_count)
	)
	actions.add_child(rules_btn)

	var settings_btn := _make_menu_button("声音与设置", "normal", func() -> void:
		UiThemeBuilder.play_ui_sfx(ui, "ui_open")
		if ui != null and ui.has_method("_show_settings"):
			ui.call("_show_settings")
	)
	actions.add_child(settings_btn)

	var feedback_text := ""
	if ui != null and ui.get("_feedback") is String:
		feedback_text = str(ui.get("_feedback")).strip_edges()
	var foot := Label.new()
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.text = feedback_text if not feedback_text.is_empty() else "支持 DOCX / XLSX / PDF / JSON  ·  v%s" % str(ProjectSettings.get_setting("application/config/version", "2.2"))
	foot.add_theme_color_override("font_color", UiThemeBuilder.BRASS if not feedback_text.is_empty() else UiThemeBuilder.MUTED)
	foot.add_theme_font_size_override("font_size", 13)
	col.add_child(foot)

	if UiThemeBuilder.motion_enabled(ui):
		masthead.modulate.a = 0.0
		menu_panel.modulate.a = 0.0
		tree_entered.connect(func() -> void:
			var tw := create_tween().bind_node(self).set_parallel(true)
			tw.tween_property(masthead, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
			tw.tween_property(menu_panel, "modulate:a", 1.0, 0.45).set_delay(0.18).set_trans(Tween.TRANS_SINE)
		, CONNECT_ONE_SHOT)
	_update_layout()


func _update_layout() -> void:
	if not is_instance_valid(_column_frame):
		return
	var view_size := size
	if view_size.x <= 0.0 and is_inside_tree() and get_viewport() != null:
		view_size = get_viewport().get_visible_rect().size
	if view_size.x <= 0.0:
		view_size = Vector2(720.0, 1280.0)
	var desktop := view_size.x > view_size.y and view_size.x > 760.0
	_left_wing.visible = desktop
	_right_wing.visible = desktop
	if desktop:
		var col_w := clampf(view_size.y * (720.0 / 1280.0), 540.0, 620.0)
		col_w = minf(col_w, maxf(320.0, view_size.x - 32.0))
		_column_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_column_frame.custom_minimum_size.x = col_w
		_column_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(UiThemeBuilder.INK_BLACK, UiThemeBuilder.BRASS_DIM, 1, 0, 0, 0))
	else:
		_column_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_column_frame.custom_minimum_size.x = 0.0
		_column_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0))


func _make_menu_button(label_text: String, variant: String, action: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size.y = 50
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 18)
	UiThemeBuilder.style_button(btn, variant, 16, 10)
	btn.pressed.connect(action)
	return btn


func _resolve_title_bg(ui: Object) -> Texture2D:
	var title_path := "res://art/ui_title_bg.jpg"
	if ResourceLoader.exists(title_path):
		var res := load(title_path) as Texture2D
		if res != null:
			return res
	if ui != null and ui.has_method("_texture"):
		var fallback := ui.call("_texture", "ferry_pier") as Texture2D
		if fallback != null:
			return fallback
	return null


func _open_rules_and_import(ui: Object, works_count: int) -> void:
	if ui == null:
		return
	if not ui.has_method("_open_modal"):
		if ui.has_method("_show_builtin_library"):
			ui.call("_show_builtin_library")
		return
	var body: VBoxContainer = ui.call("_open_modal", "规则与导入", "查看第七版核心规则，或载入内置原件与本地文档。")
	if body == null:
		return

	var btn_rules := _make_menu_button("第七版规则速查", "primary", func() -> void:
		RulesReference.show(ui)
	)
	body.add_child(btn_rules)

	var btn_builtin := _make_menu_button("内置资料与文件导入", "normal", func() -> void:
		if ui.has_method("_show_builtin_library"):
			ui.call("_show_builtin_library")
	)
	body.add_child(btn_builtin)

	var lib_label := "打开档案库" if works_count <= 0 else "打开档案库（%d 份作品）" % works_count
	var btn_lib := _make_menu_button(lib_label, "normal", func() -> void:
		if ui.has_method("_show_library"):
			ui.call("_show_library")
	)
	body.add_child(btn_lib)

	if ui.has_method("_open_case") and FileAccess.file_exists("res://cases/keeper_practice.json"):
		var practice_path := "res://cases/keeper_practice.json"
		var btn_practice := _make_menu_button("守秘人研习（交互演练）", "normal", func() -> void:
			ui.call("_open_case", practice_path)
		)
		body.add_child(btn_practice)
