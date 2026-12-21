class_name UiTitleScreen
extends Control
## Full-bleed theatrical dark-gothic anime mobile title screen (Reverse: 1999 / Mahoyo feel).
## - Unobstructed 2K heroine, cathedral spire, crescent moon & lantern in true color.
## - Top-right floating ornate title_icon_bezel brass rings cradling 3D metallic nav_* medallions.
## - Bottom Android 15 safe-area thumb arc: sculpted title_cta_ribbon primary CTA (antique_foil
##   sheen + UiMotion press juice) + 2 asymmetric title_sub_plaque secondary plaques.
## - Zero flat login boxes, zero wireframe corner dots, zero freed-lambda errors.

const CaseDesk = preload("res://scripts/case_desk.gd")
const RulesReference = preload("res://scripts/rules_reference.gd")
const PARALLAX_25D_SHADER := preload("res://art/scene_parallax_25d.gdshader")

static var _bg_parallax_mat_cache: ShaderMaterial = null
static var _bg_dn_tex_cache: Texture2D = null
static var _bg_dn_checked := false
static var _scrim_ramp_cache: GradientTexture2D = null
static var _wing_sb_cache: StyleBoxFlat = null
static var _trans_sb_cache: StyleBoxFlat = null
static var _bezel_well_sb_cache: Dictionary = {}
static var _bezel_focus_sb_cache: Dictionary = {}
static var _cta_seat_sb_cache: Dictionary = {}
static var _title_bg_fallback_cache: Texture2D = null
static var _title_bg_fallback_checked := false

var _ui_ref: Object
var _left_wing: PanelContainer
var _right_wing: PanelContainer
var _column_frame: PanelContainer
var _margin: MarginContainer
var _bg_rect: TextureRect
var _bg_parallax_mat: ShaderMaterial
var _logo_rect: TextureRect
var _title_lbl: Label
var _rule_rect: Control
var _top_spacer: Control
var _bg_tween: Tween
var _entrance_tween: Tween
var _logo_base_mod := Color.WHITE
var _is_port := true
var _fx_tier := "high"
var _motion_on := true
var _last_layout_size := Vector2(-1.0, -1.0)
var _last_music_bass := -1.0
var _last_music_pulse := -1.0


static func build(ui: Object, has_save: bool, works_count: int) -> Control:
	var screen := UiTitleScreen.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen._setup(ui, has_save, works_count)
	return screen


func _exit_tree() -> void:
	set_process(false)
	_ui_ref = null
	_kill_tweens()
	UiMotion.kill_motion(self)


func _kill_tweens() -> void:
	if _bg_tween != null and _bg_tween.is_valid():
		_bg_tween.kill()
	_bg_tween = null
	if _entrance_tween != null and _entrance_tween.is_valid():
		_entrance_tween.kill()
	_entrance_tween = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if not is_visible_in_tree():
			if _bg_tween != null and _bg_tween.is_valid():
				_bg_tween.kill()
			_bg_tween = null
		elif _motion_on and _fx_tier != "low" and DisplayServer.get_name() != "headless" and is_instance_valid(_bg_rect):
			if _bg_tween == null or not _bg_tween.is_valid():
				_start_ken_burns()


func _process(_delta: float) -> void:
	if DisplayServer.get_name() == "headless" or _ui_ref == null or not is_visible_in_tree():
		return
	if not _motion_on or _fx_tier == "low":
		return
	var audio: Variant = _ui_ref.get("_audio")
	if not audio is Object or not (audio as Object).has_method("get_music_energy"):
		return
	var e_var: Variant = (audio as Object).call("get_music_energy")
	if not e_var is Dictionary:
		return
	var ed := e_var as Dictionary
	var bass := clampf(float(ed.get("bass", 0.0)), 0.0, 1.0)
	var pulse := clampf(float(ed.get("pulse", 0.0)), 0.0, 1.0)
	if absf(bass - _last_music_bass) < 0.004 and absf(pulse - _last_music_pulse) < 0.004:
		return
	_last_music_bass = bass
	_last_music_pulse = pulse
	var glow := 1.0 + bass * 0.10 + pulse * 0.08
	if is_instance_valid(_logo_rect):
		_logo_rect.modulate = Color(glow, 1.0 + bass * 0.06, 1.0 + bass * 0.03, _logo_base_mod.a)
	if is_instance_valid(_title_lbl):
		_title_lbl.modulate = Color(glow, 1.0 + bass * 0.07, 1.0 + bass * 0.04, 1.0)
	if is_instance_valid(_rule_rect):
		_rule_rect.modulate = Color(1.0 + pulse * 0.28, 1.0 + pulse * 0.12, 1.0 + pulse * 0.10, 0.72 + pulse * 0.22)
	if _bg_parallax_mat != null and is_instance_valid(_bg_rect) and _bg_rect.material == _bg_parallax_mat:
		_bg_parallax_mat.set_shader_parameter("music_bass", bass)


func _setup(ui: Object, has_save: bool, works_count: int) -> void:
	_ui_ref = ui
	_is_port = ui == null or bool(ui.get("_portrait"))
	var motion := UiThemeBuilder.motion_enabled(ui)
	var fx_tier := UiThemeBuilder.fx_quality(ui)
	_motion_on = motion
	_fx_tier = fx_tier
	resized.connect(_update_layout)

	# Full-bleed theatrical stage
	var stage := Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.clip_contents = true
	add_child(stage)

	var bg_base := ColorRect.new()
	bg_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_base.color = UiThemeBuilder.SURFACE_BASE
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
		if motion and fx_tier != "low" and DisplayServer.get_name() != "headless":
			_bg_parallax_mat = _get_parallax_mat(fx_tier)
			_bg_rect.material = _bg_parallax_mat
		stage.add_child(_bg_rect)

	# Ultra-clean edge scrim: keeps center 22%..78% 100% pure vivid true-color artwork.
	var scrim := TextureRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.texture = _get_scrim_ramp()
	stage.add_child(scrim)

	# Subtle floating golden dust motes (+ sparse ember drift on high tier) via UiMotion
	if motion and fx_tier != "low":
		var dust_count := 28 if fx_tier == "high" else 16
		UiMotion.attach_ambient_motes(stage, "dust", dust_count, motion)
		if fx_tier == "high":
			var ember_host := Control.new()
			ember_host.name = "_LanternEmberHost"
			ember_host.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			ember_host.offset_top = -360.0
			ember_host.offset_bottom = 0.0
			ember_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stage.add_child(ember_host)
			UiMotion.attach_ambient_motes(ember_host, "ember", 10, motion)

	# Responsive column layout (full-width portrait, centered theater frame on desktop)
	var theater_row := HBoxContainer.new()
	theater_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theater_row.add_theme_constant_override("separation", 0)
	add_child(theater_row)

	var wing_style := _get_wing_style()
	_left_wing = PanelContainer.new()
	_left_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_wing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_wing.add_theme_stylebox_override("panel", wing_style)
	theater_row.add_child(_left_wing)

	_column_frame = PanelContainer.new()
	_column_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column_frame.clip_contents = false
	_column_frame.add_theme_stylebox_override("panel", _get_trans_style())
	theater_row.add_child(_column_frame)

	_right_wing = PanelContainer.new()
	_right_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_wing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_wing.add_theme_stylebox_override("panel", wing_style)
	theater_row.add_child(_right_wing)

	_margin = MarginContainer.new()
	_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_apply_safe_margins()
	_column_frame.add_child(_margin)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.add_theme_constant_override("separation", 0)
	_margin.add_child(col)

	# 1. Top-right floating ornate title_icon_bezel brass rings w/ forged nav_* medallions
	var top_util := HBoxContainer.new()
	top_util.name = "TopUtilityRings"
	top_util.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_util.alignment = BoxContainer.ALIGNMENT_END
	top_util.add_theme_constant_override("separation", UiThemeBuilder.GRID_SM)
	col.add_child(top_util)

	var ui_id := ui.get_instance_id() if ui != null else 0
	if has_save:
		top_util.add_child(_make_bezel_medallion_btn("nav_gallery", "画廊图鉴", func() -> void:
			var u: Object = _resolve_ui(ui_id)
			UiThemeBuilder.play_ui_sfx(u, "ui_open")
			if u != null:
				UiGallery.show(u, "cg")
		, motion))

	top_util.add_child(_make_bezel_medallion_btn("nav_deduce", "新手演练", func() -> void:
		var u: Object = _resolve_ui(ui_id)
		UiThemeBuilder.play_ui_sfx(u, "ui_open")
		if u != null and u.has_method("_training_menu"):
			u.call("_training_menu")
	, motion))

	top_util.add_child(_make_bezel_medallion_btn("nav_notebook", "规则与导入", func() -> void:
		var u: Object = _resolve_ui(ui_id)
		UiThemeBuilder.play_ui_sfx(u, "ui_open")
		_open_rules_and_import(u, works_count)
	, motion))

	top_util.add_child(_make_bezel_medallion_btn("nav_settings", "声音与设置", func() -> void:
		var u: Object = _resolve_ui(ui_id)
		UiThemeBuilder.play_ui_sfx(u, "ui_open")
		if u != null and u.has_method("_show_settings"):
			u.call("_show_settings")
	, motion))

	# Sky breathing spacer so the crescent moon gleams unobstructed ABOVE the masthead
	_top_spacer = Control.new()
	_top_spacer.custom_minimum_size.y = 40.0 if _is_port else 16.0
	_top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_top_spacer)

	# 2. Masthead (bespoke calligraphic logo or wide-tracked serif fallback + ornate hairline)
	var masthead := VBoxContainer.new()
	masthead.name = "Masthead"
	masthead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	masthead.alignment = BoxContainer.ALIGNMENT_CENTER
	masthead.add_theme_constant_override("separation", 4)
	masthead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(masthead)

	var logo_path := "res://art/ui_title_logo.png"
	if ResourceLoader.exists(logo_path):
		var logo_tex := load(logo_path) as Texture2D
		if logo_tex != null:
			_logo_rect = TextureRect.new()
			_logo_rect.texture = logo_tex
			_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_logo_rect.custom_minimum_size = Vector2(0.0, 140.0 if _is_port else 108.0)
			_logo_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			masthead.add_child(_logo_rect)
	else:
		var title_row := HBoxContainer.new()
		title_row.alignment = BoxContainer.ALIGNMENT_CENTER
		title_row.add_theme_constant_override("separation", 16)
		title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		masthead.add_child(title_row)

		_title_lbl = Label.new()
		_title_lbl.text = "潮痕档案"
		_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
		_title_lbl.add_theme_font_size_override("font_size", 68 if _is_port else 56)
		_title_lbl.add_theme_color_override("font_shadow_color", Color("#0d0c12e8"))
		_title_lbl.add_theme_constant_override("shadow_offset_y", 5)
		var serif_fb := UiThemeBuilder.ui_font(ui, true)
		if serif_fb != null:
			_title_lbl.add_theme_font_override("font", serif_fb)
		title_row.add_child(_title_lbl)

		var seal_tex := UiAaaAssets.ornament("wax_seal_crimson")
		if seal_tex != null:
			var seal_rect := TextureRect.new()
			seal_rect.texture = seal_tex
			seal_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			seal_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			seal_rect.custom_minimum_size = Vector2(48.0, 48.0)
			seal_rect.rotation_degrees = -6.0
			seal_rect.pivot_offset = Vector2(24.0, 24.0)
			seal_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			title_row.add_child(seal_rect)

		_rule_rect = UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.80))
		masthead.add_child(_rule_rect)

		var sub_en := Label.new()
		sub_en.text = "T I D E   A R C H I V E"
		sub_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_en.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
		sub_en.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
		masthead.add_child(sub_en)

	# Open theatrical stage framing the gothic abbey, heroine & lantern completely unobstructed
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(mid_spacer)

	# 3. Bottom natural one-hand thumb arc (NO box wrapper — floating sculpted game-art plates)
	var menu_panel := VBoxContainer.new()
	menu_panel.name = "ThumbCtaArc"
	menu_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_panel.add_theme_constant_override("separation", UiThemeBuilder.GRID_SM if _is_port else UiThemeBuilder.GRID_XS)
	col.add_child(menu_panel)

	var display_font := UiThemeBuilder.ui_font(ui, true)
	var body_font := UiThemeBuilder.ui_font(ui, false)

	# Primary hero CTA: sculpted swallow-tail crimson-lacquer & antique-brass ribbon + foil sheen
	var cta_text := "继续调查" if has_save else "选择委托"
	var cta_btn := UiThemeBuilder.make_primary_btn(cta_text, "nav_cases", true)
	cta_btn.name = "PrimaryCtaRibbon"
	cta_btn.tooltip_text = cta_text
	cta_btn.custom_minimum_size.y = 88.0 if _is_port else 64.0
	UiThemeBuilder.set_centered_icon_label(
		cta_btn,
		"nav_cases",
		cta_text,
		30 if _is_port else 22,
		44 if _is_port else 32,
		Color("#f8f1e4")
	)
	_apply_font_to_centered_label(cta_btn, display_font, 1)
	_frame_cta_medallion_badge(cta_btn, 48.0 if _is_port else 34.0)
	UiAaaAssets.apply_foil(cta_btn, {
		"plate_key": "title_cta_ribbon",
		"idle_breath": 0.28,
		"foil_strength": 0.58,
		"sheen_radius": 0.50,
		"rim_lift": 0.92,
	})
	UiMotion.attach_press_juice(cta_btn, 0.962, 1.018, true, motion)
	if has_save:
		cta_btn.pressed.connect(func() -> void:
			var u: Object = _resolve_ui(ui_id)
			UiThemeBuilder.play_ui_sfx(u, "ui_click")
			if u != null and u.has_method("_continue"):
				u.call("_continue")
		)
	else:
		cta_btn.pressed.connect(func() -> void:
			var u: Object = _resolve_ui(ui_id)
			UiThemeBuilder.play_ui_sfx(u, "ui_open")
			if u != null:
				CaseDesk.select_case(u)
		)
	menu_panel.add_child(cta_btn)

	# Asymmetric secondary obsidian-leather & brushed-brass plaques (1.22 : 0.88 visual rhythm)
	var sub_row := HBoxContainer.new()
	sub_row.name = "SecondaryPlaqueRow"
	sub_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.add_theme_constant_override("separation", UiThemeBuilder.GRID_SM if _is_port else 12)
	menu_panel.add_child(sub_row)

	var tile_h := 70.0 if _is_port else 52.0
	var tile_font := 23 if _is_port else 18
	var tile_icon := 34 if _is_port else 26

	if has_save:
		var pick_btn := _make_sub_plaque_btn("选择委托", "nav_cases", tile_h, tile_font, tile_icon, 1.22, body_font, motion, func() -> void:
			var u: Object = _resolve_ui(ui_id)
			UiThemeBuilder.play_ui_sfx(u, "ui_open")
			if u != null:
				CaseDesk.select_case(u)
		)
		sub_row.add_child(pick_btn)

		var load_btn := _make_sub_plaque_btn("读取存档", "nav_save", tile_h, tile_font, tile_icon, 0.88, body_font, motion, func() -> void:
			var u: Object = _resolve_ui(ui_id)
			UiThemeBuilder.play_ui_sfx(u, "ui_open")
			if u != null:
				UiSaveLoadScreen.show(u, "load")
		)
		sub_row.add_child(load_btn)
	else:
		var load_btn := _make_sub_plaque_btn("读取存档", "nav_save", tile_h, tile_font, tile_icon, 1.22, body_font, motion, func() -> void:
			var u: Object = _resolve_ui(ui_id)
			UiThemeBuilder.play_ui_sfx(u, "ui_open")
			if u != null:
				UiSaveLoadScreen.show(u, "load")
		)
		sub_row.add_child(load_btn)

		var gal_btn := _make_sub_plaque_btn("画廊图鉴", "nav_gallery", tile_h, tile_font, tile_icon, 0.88, body_font, motion, func() -> void:
			var u: Object = _resolve_ui(ui_id)
			UiThemeBuilder.play_ui_sfx(u, "ui_open")
			if u != null:
				UiGallery.show(u, "cg")
		)
		sub_row.add_child(gal_btn)

	# Transient status feedback line (only when non-empty)
	var feedback_text := ""
	if ui != null and ui.get("_feedback") is String:
		feedback_text = str(ui.get("_feedback")).strip_edges()
	if not feedback_text.is_empty():
		var foot := Label.new()
		foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		foot.text = feedback_text
		foot.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
		foot.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
		menu_panel.add_child(foot)

	# Theatrical entrance (instant / untouched in headless mode)
	if motion and DisplayServer.get_name() != "headless":
		masthead.modulate.a = 0.0
		top_util.modulate.a = 0.0
		var self_id := get_instance_id()
		var mast_id := masthead.get_instance_id()
		var util_id := top_util.get_instance_id()
		var menu_id := menu_panel.get_instance_id()
		tree_entered.connect(func() -> void:
			var s_obj: Object = instance_from_id(self_id)
			if not (s_obj is UiTitleScreen):
				return
			var screen_node := s_obj as UiTitleScreen
			if screen_node._entrance_tween != null and screen_node._entrance_tween.is_valid():
				screen_node._entrance_tween.kill()
			var tw := screen_node.create_tween().bind_node(screen_node).set_parallel(true)
			screen_node._entrance_tween = tw
			var m_obj: Object = instance_from_id(mast_id)
			if m_obj is Control:
				tw.tween_property(m_obj, "modulate:a", 1.0, 0.56).set_trans(Tween.TRANS_SINE)
			var u_obj: Object = instance_from_id(util_id)
			if u_obj is Control:
				tw.tween_property(u_obj, "modulate:a", 1.0, 0.42).set_delay(0.10).set_trans(Tween.TRANS_SINE)
			var mp_obj: Object = instance_from_id(menu_id)
			if mp_obj is Node:
				UiMotion.cascade_children(mp_obj as Node, 0.075, 0.34, 16.0, true)
			if is_instance_valid(screen_node._bg_rect) and screen_node._fx_tier != "low" and screen_node.is_visible_in_tree():
				screen_node._start_ken_burns()
		, CONNECT_ONE_SHOT)

	_update_layout()


func _make_sub_plaque_btn(
	label_text: String,
	medallion_name: String,
	height_px: float,
	font_sz: int,
	icon_px: int,
	stretch_ratio: float,
	font_override: Font,
	motion: bool,
	action: Callable
) -> Button:
	var btn := UiThemeBuilder.make_secondary_btn(label_text, medallion_name)
	btn.tooltip_text = label_text
	btn.custom_minimum_size.y = height_px
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_stretch_ratio = stretch_ratio
	UiThemeBuilder.set_centered_icon_label(btn, medallion_name, label_text, font_sz, icon_px, UiThemeBuilder.PARCHMENT)
	_apply_font_to_centered_label(btn, font_override, 0)
	UiAaaAssets.apply_foil(btn, {
		"plate_key": "title_sub_plaque",
		"idle_breath": 0.12,
		"foil_strength": 0.42,
		"sheen_radius": 0.44,
		"rim_lift": 0.78,
	})
	UiMotion.attach_press_juice(btn, 0.966, 1.015, false, motion)
	btn.pressed.connect(action)
	return btn


func _make_bezel_medallion_btn(medallion_name: String, tip: String, action: Callable, motion: bool) -> Button:
	var d := float(UiThemeBuilder.TOUCH_TARGET_MIN) if _is_port else 56.0
	var btn := Button.new()
	btn.text = ""
	btn.tooltip_text = tip
	btn.custom_minimum_size = Vector2(d, d)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var trans := _get_trans_style()
	btn.add_theme_stylebox_override("normal", trans)
	btn.add_theme_stylebox_override("hover", trans)
	btn.add_theme_stylebox_override("pressed", trans)
	btn.add_theme_stylebox_override("disabled", trans)
	var focus_r := int(d * 0.5)
	if not _bezel_focus_sb_cache.has(focus_r):
		_bezel_focus_sb_cache[focus_r] = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c88"), 1, focus_r, 0, 0)
	btn.add_theme_stylebox_override("focus", _bezel_focus_sb_cache[focus_r])

	# Recessed obsidian enamel backing so the hollow bezel always pops cleanly over moonlit clouds
	var cavity_px := roundf(d * 0.76)
	var well_center := CenterContainer.new()
	well_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	well_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(well_center)
	var well := Panel.new()
	well.custom_minimum_size = Vector2(cavity_px, cavity_px)
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var well_r := int(cavity_px * 0.5)
	if not _bezel_well_sb_cache.has(well_r):
		_bezel_well_sb_cache[well_r] = UiThemeBuilder.flat_box(Color("#0d0c12c8"), Color.TRANSPARENT, 0, well_r, 0, 0)
	well.add_theme_stylebox_override("panel", _bezel_well_sb_cache[well_r])
	well_center.add_child(well)

	# 3D forged metallic nav_* medallion sized so its brass rim seats flush inside the bezel cavity
	var med_tex := UiAaaAssets.medallion(medallion_name)
	if med_tex != null:
		var med_px := roundf(d * 0.88)
		var med_center := CenterContainer.new()
		med_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		med_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(med_center)
		var med := TextureRect.new()
		med.texture = med_tex
		med.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		med.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		med.custom_minimum_size = Vector2(med_px, med_px)
		med.mouse_filter = Control.MOUSE_FILTER_IGNORE
		med_center.add_child(med)

	# Ornate hollow dark-iron & gadrooned antique-brass ring bezel layered over the medallion edge
	var bezel_tex := UiAaaAssets.ornament("title_icon_bezel")
	if bezel_tex != null:
		var bezel := TextureRect.new()
		bezel.name = "_IconBezel"
		bezel.texture = bezel_tex
		bezel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bezel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bezel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(bezel)
		UiAaaAssets.apply_foil(bezel, {
			"idle_breath": 0.08,
			"foil_strength": 0.36,
			"sheen_radius": 0.62,
			"rim_lift": 0.70,
			"plate_aspect": 1.0,
		})

	UiMotion.attach_press_juice(btn, 0.915, 1.06, false, motion)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(action)
	return btn


func _apply_font_to_centered_label(btn: Button, font_override: Font, letter_shadow_y: int) -> void:
	# Clear button outline overrides so hidden btn.text never leaves a ghost outline behind the icon/label.
	btn.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	btn.add_theme_constant_override("outline_size", 0)
	var holder := btn.get_node_or_null("_CenteredIconLabel")
	if holder == null:
		return
	for found: Node in holder.find_children("*", "Label", true, false):
		var lbl := found as Label
		if lbl == null:
			continue
		if font_override != null:
			lbl.add_theme_font_override("font", font_override)
		if letter_shadow_y > 0:
			lbl.add_theme_color_override("font_shadow_color", Color("#0d0c12dc"))
			lbl.add_theme_constant_override("shadow_offset_y", letter_shadow_y)


func _frame_cta_medallion_badge(btn: Button, badge_px: float) -> void:
	# Seat the dark-leather nav_cases medallion inside a crisp antique-brass & obsidian enamel clasp
	# so it reads with high contrast against the crimson lacquer swallow-tail ribbon.
	var holder := btn.get_node_or_null("_CenteredIconLabel")
	if holder == null:
		return
	var icons := holder.find_children("*", "TextureRect", true, false)
	if icons.is_empty():
		return
	var ic := icons[0] as TextureRect
	var row := ic.get_parent()
	if row == null:
		return
	var idx := ic.get_index()
	var seat := Panel.new()
	seat.name = "_CtaMedallionSeat"
	seat.custom_minimum_size = Vector2(badge_px, badge_px)
	seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seat_r := int(roundf(badge_px * 0.5))
	if not _cta_seat_sb_cache.has(seat_r):
		var sb := UiThemeBuilder.flat_box(Color("#0e0c14f2"), Color("#e2c68ce6"), 2, seat_r, 0, 0)
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_size = 3
		sb.shadow_offset = Vector2(0.0, 1.0)
		_cta_seat_sb_cache[seat_r] = sb
	seat.add_theme_stylebox_override("panel", _cta_seat_sb_cache[seat_r])
	row.add_child(seat)
	row.move_child(seat, idx)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.add_child(center)
	row.remove_child(ic)
	var inner_px := roundf(badge_px * 0.96)
	ic.custom_minimum_size = Vector2(inner_px, inner_px)
	ic.modulate = Color(1.16, 1.10, 0.98, 1.0)
	center.add_child(ic)


func _apply_safe_margins() -> void:
	if not is_instance_valid(_margin):
		return
	var min_side := float(UiThemeBuilder.SAFE_OUTER_X) if _is_port else float(UiThemeBuilder.GRID_MD)
	var min_bot := float(UiThemeBuilder.SAFE_BOTTOM_MIN) if _is_port else 24.0
	var insets := UiThemeBuilder.safe_insets(self, min_bot, min_side)
	var top_pad := maxf(float(insets["top"]), 40.0 if _is_port else 18.0)
	_margin.add_theme_constant_override("margin_left", int(roundf(float(insets["left"]))))
	_margin.add_theme_constant_override("margin_right", int(roundf(float(insets["right"]))))
	_margin.add_theme_constant_override("margin_top", int(roundf(top_pad)))
	_margin.add_theme_constant_override("margin_bottom", int(roundf(float(insets["bottom"]))))


func _start_ken_burns() -> void:
	if not is_instance_valid(_bg_rect) or not is_inside_tree():
		return
	if _bg_tween != null and _bg_tween.is_valid():
		_bg_tween.kill()
	_bg_rect.pivot_offset = Vector2(_bg_rect.size.x * 0.5, _bg_rect.size.y * 0.36)
	_bg_rect.scale = Vector2(1.015, 1.015)
	_bg_tween = create_tween().bind_node(_bg_rect).set_loops()
	_bg_tween.tween_property(_bg_rect, "scale", Vector2(1.06, 1.06), 12.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bg_tween.tween_property(_bg_rect, "scale", Vector2(1.015, 1.015), 12.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _update_layout() -> void:
	if not is_instance_valid(_column_frame):
		return
	var view_size := size
	if view_size.x <= 0.0 and is_inside_tree() and get_viewport() != null:
		view_size = get_viewport().get_visible_rect().size
	if view_size.x <= 0.0:
		view_size = Vector2(720.0, 1280.0)
	if view_size.is_equal_approx(_last_layout_size):
		return
	_last_layout_size = view_size

	_apply_safe_margins()

	var aspect_h_over_w := view_size.y / maxf(view_size.x, 1.0)
	var tall_screen := aspect_h_over_w >= 1.92
	if is_instance_valid(_bg_rect):
		# On 9:16 portrait, gently lift art so the heroine's glowing brass lantern clears the CTA ribbon
		# while keeping the crescent moon cleanly inside the top edge. Tall 9:20 needs zero lift.
		var lift := 0.0
		if not tall_screen and aspect_h_over_w >= 1.35:
			lift = clampf(view_size.y * 0.036, 0.0, 48.0)
		var pad_x := lift * 0.28
		_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bg_rect.offset_left = -pad_x
		_bg_rect.offset_right = pad_x
		_bg_rect.offset_top = -lift
		_bg_rect.offset_bottom = 0.0
		_bg_rect.pivot_offset = Vector2((view_size.x + pad_x * 2.0) * 0.5, (view_size.y + lift) * 0.36)

	if is_instance_valid(_top_spacer):
		if not _is_port:
			_top_spacer.custom_minimum_size.y = 16.0
		elif tall_screen:
			_top_spacer.custom_minimum_size.y = 132.0
		else:
			_top_spacer.custom_minimum_size.y = 40.0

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


static func clear_caches() -> void:
	_bg_parallax_mat_cache = null
	_bg_dn_tex_cache = null
	_bg_dn_checked = false
	_scrim_ramp_cache = null
	_wing_sb_cache = null
	_trans_sb_cache = null
	_bezel_well_sb_cache.clear()
	_bezel_focus_sb_cache.clear()
	_cta_seat_sb_cache.clear()
	_title_bg_fallback_cache = null
	_title_bg_fallback_checked = false


static func _get_parallax_mat(fx_tier: String) -> ShaderMaterial:
	if _bg_parallax_mat_cache == null:
		_bg_parallax_mat_cache = ShaderMaterial.new()
		_bg_parallax_mat_cache.shader = PARALLAX_25D_SHADER
		_bg_parallax_mat_cache.set_shader_parameter("active", 1.0)
		_bg_parallax_mat_cache.set_shader_parameter("parallax_strength", 0.016)
		if not _bg_dn_checked:
			_bg_dn_checked = true
			if ResourceLoader.exists("res://art/maps/ui_title_bg_dn.png"):
				_bg_dn_tex_cache = load("res://art/maps/ui_title_bg_dn.png") as Texture2D
		if _bg_dn_tex_cache != null:
			_bg_parallax_mat_cache.set_shader_parameter("aux_map", _bg_dn_tex_cache)
			_bg_parallax_mat_cache.set_shader_parameter("has_aux_map", 1.0)
		else:
			_bg_parallax_mat_cache.set_shader_parameter("has_aux_map", 0.0)
	_bg_parallax_mat_cache.set_shader_parameter("quality_level", 2.0 if fx_tier == "high" else 1.0)
	_bg_parallax_mat_cache.set_shader_parameter("music_bass", 0.0)
	return _bg_parallax_mat_cache


static func _get_scrim_ramp() -> GradientTexture2D:
	if _scrim_ramp_cache != null:
		return _scrim_ramp_cache
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.14, 0.24, 0.78, 0.90, 1.0])
	grad.colors = PackedColorArray([
		Color("#0d0c1298"),
		Color("#0d0c1222"),
		Color("#0d0c1200"),
		Color("#0d0c1200"),
		Color("#0d0c126e"),
		Color("#0d0c12d8"),
	])
	var ramp := GradientTexture2D.new()
	ramp.gradient = grad
	ramp.width = 4
	ramp.height = 512
	ramp.fill_to = Vector2(0.0, 1.0)
	_scrim_ramp_cache = ramp
	return _scrim_ramp_cache


static func _get_wing_style() -> StyleBoxFlat:
	if _wing_sb_cache == null:
		_wing_sb_cache = UiThemeBuilder.flat_box(Color("#0d0c12aa"), Color.TRANSPARENT, 0, 0, 0, 0)
	return _wing_sb_cache


static func _get_trans_style() -> StyleBoxFlat:
	if _trans_sb_cache == null:
		_trans_sb_cache = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0)
	return _trans_sb_cache


func _resolve_title_bg(ui: Object) -> Texture2D:
	if ui != null and ui.has_method("_texture"):
		var cached := ui.call("_texture", "ui_title_bg") as Texture2D
		if cached != null:
			return cached
	if not _title_bg_fallback_checked:
		_title_bg_fallback_checked = true
		var title_path := "res://art/ui_title_bg.jpg"
		if FileAccess.file_exists(title_path):
			var bytes := FileAccess.get_file_as_bytes(title_path)
			if not bytes.is_empty():
				var img := Image.new()
				if img.load_jpg_from_buffer(bytes) == OK and not img.is_empty():
					_title_bg_fallback_cache = ImageTexture.create_from_image(img)
	if _title_bg_fallback_cache != null:
		return _title_bg_fallback_cache
	if ui != null and ui.has_method("_texture"):
		var fallback := ui.call("_texture", "ferry_pier") as Texture2D
		if fallback != null:
			return fallback
	return null


static func _resolve_ui(ui_id: int) -> Object:
	if ui_id == 0:
		return null
	return instance_from_id(ui_id)


func _open_rules_and_import(ui: Object, works_count: int) -> void:
	if ui == null:
		return
	if not ui.has_method("_open_modal"):
		if ui.has_method("_show_builtin_library"):
			ui.call("_show_builtin_library")
		return
	var is_port := bool(ui.get("_portrait"))
	var btn_h := 80.0 if is_port else 56.0
	var btn_font := 23 if is_port else 18
	var body: VBoxContainer = ui.call("_open_modal", "规则与导入", "查看第七版核心规则，或载入内置原件与本地文档。")
	if body == null:
		return
	var ui_id := ui.get_instance_id()

	if ui.has_method("_training_menu"):
		var drill_btn := UiThemeBuilder.make_secondary_btn("新手演练", "nav_deduce")
		drill_btn.custom_minimum_size.y = btn_h
		UiThemeBuilder.set_centered_icon_label(drill_btn, "nav_deduce", "新手演练", btn_font, 30)
		_apply_font_to_centered_label(drill_btn, null, 0)
		drill_btn.pressed.connect(func() -> void:
			var u: Object = _resolve_ui(ui_id)
			if u != null and u.has_method("_training_menu"):
				u.call("_training_menu")
		)
		body.add_child(drill_btn)

	var rules_btn := UiThemeBuilder.make_primary_btn("第七版规则速查", "nav_notebook", false)
	rules_btn.custom_minimum_size.y = btn_h
	UiThemeBuilder.set_centered_icon_label(rules_btn, "nav_notebook", "第七版规则速查", btn_font, 30)
	_apply_font_to_centered_label(rules_btn, null, 0)
	rules_btn.pressed.connect(func() -> void:
		var u: Object = _resolve_ui(ui_id)
		if u != null:
			RulesReference.show(u)
	)
	body.add_child(rules_btn)

	body.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.78)))

	var builtin_btn := UiThemeBuilder.make_secondary_btn("内置资料与文件导入", "nav_cases")
	builtin_btn.custom_minimum_size.y = btn_h
	UiThemeBuilder.set_centered_icon_label(builtin_btn, "nav_cases", "内置资料与文件导入", btn_font, 30)
	_apply_font_to_centered_label(builtin_btn, null, 0)
	builtin_btn.pressed.connect(func() -> void:
		var u: Object = _resolve_ui(ui_id)
		if u != null and u.has_method("_show_builtin_library"):
			u.call("_show_builtin_library")
	)
	body.add_child(builtin_btn)

	var lib_label := "打开档案库" if works_count <= 0 else "打开档案库（%d 份作品）" % works_count
	var lib_btn := UiThemeBuilder.make_secondary_btn(lib_label, "nav_gallery")
	lib_btn.custom_minimum_size.y = btn_h
	UiThemeBuilder.set_centered_icon_label(lib_btn, "nav_gallery", lib_label, btn_font, 30)
	_apply_font_to_centered_label(lib_btn, null, 0)
	lib_btn.pressed.connect(func() -> void:
		var u: Object = _resolve_ui(ui_id)
		if u != null and u.has_method("_show_library"):
			u.call("_show_library")
	)
	body.add_child(lib_btn)

	if ui.has_method("_open_case") and FileAccess.file_exists("res://cases/keeper_practice.json"):
		var practice_path := "res://cases/keeper_practice.json"
		var practice_btn := UiThemeBuilder.make_secondary_btn("守秘人研习（交互演练）", "nav_save")
		practice_btn.custom_minimum_size.y = btn_h
		UiThemeBuilder.set_centered_icon_label(practice_btn, "nav_save", "守秘人研习（交互演练）", btn_font, 30)
		_apply_font_to_centered_label(practice_btn, null, 0)
		practice_btn.pressed.connect(func() -> void:
			var u: Object = _resolve_ui(ui_id)
			if u != null and u.has_method("_open_case"):
				u.call("_open_case", practice_path)
		)
		body.add_child(practice_btn)

	UiMotion.cascade_children(body, 0.045, 0.24, 12.0, UiThemeBuilder.motion_enabled(ui))
