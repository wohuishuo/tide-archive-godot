class_name UiTitleScreen
extends Control
## Galgame title screen with Ken Burns backdrop animation, <=42 dust motes, masthead reveal, 8-case access, Gallery & Save load.

const CaseDesk = preload("res://scripts/case_desk.gd")
const RulesReference = preload("res://scripts/rules_reference.gd")

var _left_wing: PanelContainer
var _right_wing: PanelContainer
var _column_frame: PanelContainer
var _bg_rect: TextureRect
var _bg_tween: Tween
var _dust: CPUParticles2D
var _dust_tex: Texture2D


static func build(ui: Object, has_save: bool, works_count: int) -> Control:
	var screen := UiTitleScreen.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen._setup(ui, has_save, works_count)
	return screen


func _exit_tree() -> void:
	if _bg_tween != null and _bg_tween.is_valid():
		_bg_tween.kill()


func _setup(ui: Object, has_save: bool, works_count: int) -> void:
	resized.connect(_update_layout)

	var is_port: bool = ui == null or bool(ui.get("_portrait"))
	var motion := UiThemeBuilder.motion_enabled(ui)
	var fx_tier := UiThemeBuilder.fx_quality(ui)

	var stage := Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.clip_contents = true
	add_child(stage)

	var bg_base := ColorRect.new()
	bg_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_base.color = UiThemeBuilder.INK_BLACK
	bg_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(bg_base)

	var bg_tex := _resolve_title_bg(ui)
	if bg_tex != null:
		_bg_rect = TextureRect.new()
		_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bg_rect.texture = bg_tex
		_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(_bg_rect)

	var scrim := TextureRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.68, 1.0])
	grad.colors = PackedColorArray([
		Color("#0b0a0c99"),
		Color("#0b0a0c38"),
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

	if motion and fx_tier != "low" and DisplayServer.get_name() != "headless":
		_dust = CPUParticles2D.new()
		_dust.texture = _build_dust_tex()
		_dust.amount = 38 if fx_tier == "high" else 22
		_dust.lifetime = 6.0
		_dust.preprocess = 2.0
		_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_dust.direction = Vector2(0.2, -0.8)
		_dust.spread = 35.0
		_dust.gravity = Vector2(0.0, -4.0)
		_dust.initial_velocity_min = 8.0
		_dust.initial_velocity_max = 22.0
		_dust.scale_amount_min = 0.16
		_dust.scale_amount_max = 0.36
		_dust.color = Color(0.88, 0.78, 0.56, 0.28)
		stage.add_child(_dust)

	var theater_row := HBoxContainer.new()
	theater_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theater_row.add_theme_constant_override("separation", 0)
	add_child(theater_row)

	var wing_style := UiThemeBuilder.flat_box(Color("#05040888"), Color.TRANSPARENT, 0, 0, 0, 0)
	_left_wing = PanelContainer.new()
	_left_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_wing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_wing.add_theme_stylebox_override("panel", wing_style)
	theater_row.add_child(_left_wing)

	_column_frame = PanelContainer.new()
	_column_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column_frame.clip_contents = true
	_column_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0))
	theater_row.add_child(_column_frame)

	_right_wing = PanelContainer.new()
	_right_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_wing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_wing.add_theme_stylebox_override("panel", wing_style)
	theater_row.add_child(_right_wing)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 24 if not is_port else 48)
	margin.add_theme_constant_override("margin_bottom", 18 if not is_port else 34)
	_column_frame.add_child(margin)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 14 if is_port else 10)
	margin.add_child(col)

	var top_spacer := Control.new()
	top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top_spacer)

	var masthead := VBoxContainer.new()
	masthead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	masthead.alignment = BoxContainer.ALIGNMENT_CENTER
	masthead.add_theme_constant_override("separation", 8)
	col.add_child(masthead)

	var emblem := Label.new()
	emblem.text = "◈  雾港卷宗  ·  互动怪谈  ◈"
	emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emblem.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	emblem.add_theme_font_size_override("font_size", 18 if is_port else 16)
	masthead.add_child(emblem)

	var title_lbl := Label.new()
	title_lbl.text = "潮痕档案"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	title_lbl.add_theme_font_size_override("font_size", 70 if is_port else 58)
	title_lbl.add_theme_color_override("font_shadow_color", Color("#000000cc"))
	title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	var serif := UiThemeBuilder.ui_font(ui, true)
	if serif != null:
		title_lbl.add_theme_font_override("font", serif)
	masthead.add_child(title_lbl)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(200, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.color = UiThemeBuilder.CRIMSON_BRIGHT
	masthead.add_child(rule)

	var tag_lbl := Label.new()
	tag_lbl.text = "八宗封存委托正在待查。在时钟走尽前，带回真实证言。"
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	tag_lbl.add_theme_font_size_override("font_size", 24 if is_port else 19)
	masthead.add_child(tag_lbl)

	var menu_panel := PanelContainer.new()
	menu_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_panel.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("panel"))
	col.add_child(menu_panel)

	var actions := VBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation", 10 if is_port else 7)
	menu_panel.add_child(actions)

	var btn_h := 88.0 if is_port else 48.0
	var btn_font := 24 if is_port else 18

	if has_save:
		var cont_btn := _make_menu_button("继续调查", "primary", btn_h, btn_font, func() -> void:
			UiThemeBuilder.play_ui_sfx(ui, "ui_click")
			if ui != null and ui.has_method("_continue"):
				ui.call("_continue")
		)
		actions.add_child(cont_btn)

	var case_btn := _make_menu_button("选择委托（8 宗）", "normal" if has_save else "primary", btn_h, btn_font, func() -> void:
		UiThemeBuilder.play_ui_sfx(ui, "ui_open")
		if ui != null:
			CaseDesk.select_case(ui)
	)
	actions.add_child(case_btn)

	var sub_row := HBoxContainer.new()
	sub_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.add_theme_constant_override("separation", 8)
	actions.add_child(sub_row)

	var load_btn := _make_menu_button("读取存档", "chip", btn_h, btn_font, func() -> void:
		UiThemeBuilder.play_ui_sfx(ui, "ui_open")
		if ui != null:
			UiSaveLoadScreen.show(ui, "load")
	)
	sub_row.add_child(load_btn)

	var gal_btn := _make_menu_button("CG 与结案柜", "chip", btn_h, btn_font, func() -> void:
		UiThemeBuilder.play_ui_sfx(ui, "ui_open")
		if ui != null:
			UiGallery.show(ui)
	)
	sub_row.add_child(gal_btn)

	var drill_btn := _make_menu_button("新手演练", "normal", btn_h, btn_font, func() -> void:
		UiThemeBuilder.play_ui_sfx(ui, "ui_open")
		if ui != null and ui.has_method("_training_menu"):
			ui.call("_training_menu")
	)
	actions.add_child(drill_btn)

	var rules_caption := "规则与导入" if works_count <= 0 else "规则与导入（已收录 %d 份）" % works_count
	var rules_btn := _make_menu_button(rules_caption, "normal", btn_h, btn_font, func() -> void:
		UiThemeBuilder.play_ui_sfx(ui, "ui_open")
		_open_rules_and_import(ui, works_count)
	)
	actions.add_child(rules_btn)

	var settings_btn := _make_menu_button("声音与设置", "normal", btn_h, btn_font, func() -> void:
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
	foot.text = feedback_text if not feedback_text.is_empty() else "Tide Archive v4.0  ·  CoC 7e 离线互动调查"
	foot.add_theme_color_override("font_color", UiThemeBuilder.BRASS if not feedback_text.is_empty() else UiThemeBuilder.MUTED)
	foot.add_theme_font_size_override("font_size", 16)
	col.add_child(foot)

	if motion and DisplayServer.get_name() != "headless":
		masthead.modulate.a = 0.0
		menu_panel.modulate.a = 0.0
		tree_entered.connect(func() -> void:
			var tw := create_tween().bind_node(self).set_parallel(true)
			tw.tween_property(masthead, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
			tw.tween_property(menu_panel, "modulate:a", 1.0, 0.45).set_delay(0.18).set_trans(Tween.TRANS_SINE)
			if is_instance_valid(_bg_rect) and fx_tier != "low":
				_start_ken_burns()
		, CONNECT_ONE_SHOT)
	_update_layout()


func _start_ken_burns() -> void:
	if not is_instance_valid(_bg_rect) or not is_inside_tree():
		return
	if _bg_tween != null and _bg_tween.is_valid():
		_bg_tween.kill()
	_bg_rect.pivot_offset = _bg_rect.size * 0.5
	_bg_rect.scale = Vector2(1.02, 1.02)
	_bg_tween = create_tween().bind_node(_bg_rect).set_loops()
	_bg_tween.tween_property(_bg_rect, "scale", Vector2(1.08, 1.08), 11.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bg_tween.tween_property(_bg_rect, "scale", Vector2(1.02, 1.02), 11.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _update_layout() -> void:
	if not is_instance_valid(_column_frame):
		return
	var view_size := size
	if view_size.x <= 0.0 and is_inside_tree() and get_viewport() != null:
		view_size = get_viewport().get_visible_rect().size
	if view_size.x <= 0.0:
		view_size = Vector2(720.0, 1280.0)
	if is_instance_valid(_bg_rect):
		_bg_rect.pivot_offset = view_size * 0.5
	if is_instance_valid(_dust):
		_dust.position = view_size * 0.5
		_dust.emission_rect_extents = view_size * 0.52

	var desktop := view_size.x > view_size.y and view_size.x > 760.0
	_left_wing.visible = desktop
	_right_wing.visible = desktop
	if desktop:
		var col_w := clampf(view_size.y * (720.0 / 1280.0), 540.0, 620.0)
		col_w = minf(col_w, maxf(320.0, view_size.x - 32.0))
		_column_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_column_frame.custom_minimum_size.x = col_w
	else:
		_column_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_column_frame.custom_minimum_size.x = 0.0


func _make_menu_button(label_text: String, variant: String, height: float, font_sz: int, action: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size.y = height
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", font_sz)
	UiThemeBuilder.style_button(btn, variant, 16, 8)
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


func _build_dust_tex() -> Texture2D:
	if _dust_tex != null:
		return _dust_tex
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var center := Vector2(7.5, 7.5)
	for y in 16:
		for x in 16:
			var d := Vector2(x, y).distance_to(center) / 7.5
			var a := clampf(1.0 - d * d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	_dust_tex = ImageTexture.create_from_image(img)
	return _dust_tex


func _open_rules_and_import(ui: Object, works_count: int) -> void:
	if ui == null:
		return
	if not ui.has_method("_open_modal"):
		if ui.has_method("_show_builtin_library"):
			ui.call("_show_builtin_library")
		return
	var is_port: bool = bool(ui.get("_portrait"))
	var btn_h := 88.0 if is_port else 52.0
	var btn_font := 24 if is_port else 18
	var body: VBoxContainer = ui.call("_open_modal", "规则与导入", "查看第七版核心规则，或载入内置原件与本地文档。")
	if body == null:
		return

	body.add_child(_make_menu_button("第七版规则速查", "primary", btn_h, btn_font, func() -> void:
		RulesReference.show(ui)
	))
	body.add_child(_make_menu_button("内置资料与文件导入", "normal", btn_h, btn_font, func() -> void:
		if ui.has_method("_show_builtin_library"):
			ui.call("_show_builtin_library")
	))
	var lib_label := "打开档案库" if works_count <= 0 else "打开档案库（%d 份作品）" % works_count
	body.add_child(_make_menu_button(lib_label, "normal", btn_h, btn_font, func() -> void:
		if ui.has_method("_show_library"):
			ui.call("_show_library")
	))
	if ui.has_method("_open_case") and FileAccess.file_exists("res://cases/keeper_practice.json"):
		var practice_path := "res://cases/keeper_practice.json"
		body.add_child(_make_menu_button("守秘人研习（交互演练）", "normal", btn_h, btn_font, func() -> void:
			ui.call("_open_case", practice_path)
		))
