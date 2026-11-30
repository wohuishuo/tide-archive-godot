class_name FxLayer
extends CanvasLayer
## Full-screen visual effects layer with strict <=60 particle cap, FX quality tiers (high/medium/low), and zero-cost idle shader gating.

const SANITY_SHADER := preload("res://art/sanity_warp.gdshader")

const TOAST_STYLES := {
	"clue": {"color": Color("#d8b978"), "tag": "线索"},
	"trust": {"color": Color("#7cc4c8"), "tag": "关系"},
	"item": {"color": Color("#cfa463"), "tag": "物品"},
	"warn": {"color": Color("#ffa992"), "tag": "警示"},
	"good": {"color": Color("#a2d9bd"), "tag": "达成"},
	"info": {"color": Color("#a6bbc0"), "tag": "档案"},
}

var _target: Control
var _target_base_pos: Vector2 = Vector2.ZERO
var _shaking: bool = false
var _motion: bool = true
var _fx_tier: String = "high"
var _setup_done: bool = false

var _overlay_root: Control
var _sanity_rect: ColorRect
var _sanity_material: ShaderMaterial
var _sanity_intensity: float = 0.0

var _weather: CPUParticles2D
var _weather_kind: String = "none"
var _soft_tex: Texture2D
var _rain_tex: Texture2D

var _low_hp_rect: TextureRect
var _low_hp_ratio: float = 1.0
var _low_hp_tween: Tween

var _flash_rect: ColorRect
var _flash_tween: Tween
var _shake_tween: Tween

var _toast_anchor: Control
var _toast_panel: PanelContainer
var _toast_tag: Label
var _toast_label: Label
var _toast_tween: Tween

var _title_overlay: Control
var _title_top_bar: ColorRect
var _title_bottom_bar: ColorRect
var _title_center: VBoxContainer
var _title_label: Label
var _subtitle_label: Label
var _title_tween: Tween


func _init() -> void:
	layer = 20


func _ready() -> void:
	_connect_viewport()
	if _setup_done:
		_apply_weather()
		_update_sanity_visual()
		_update_low_hp()


func setup(target: Control, motion: bool, fx_tier: String = "high") -> void:
	_clear_overlays()
	_target = target
	_target_base_pos = target.position if is_instance_valid(target) else Vector2.ZERO
	_shaking = false
	_motion = motion
	_fx_tier = fx_tier if fx_tier in ["high", "medium", "low"] else "high"

	_overlay_root = Control.new()
	_overlay_root.name = "FxOverlayRoot"
	_overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_root)

	_sanity_material = ShaderMaterial.new()
	_sanity_material.shader = SANITY_SHADER
	_sanity_material.set_shader_parameter("intensity", _sanity_intensity)
	_sanity_rect = ColorRect.new()
	_sanity_rect.name = "SanityWarp"
	_sanity_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sanity_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sanity_rect.material = _sanity_material
	_sanity_rect.visible = false
	_overlay_root.add_child(_sanity_rect)

	_ensure_particle_textures()
	_weather = CPUParticles2D.new()
	_weather.name = "WeatherParticles"
	_weather.emitting = false
	_weather.visible = false
	add_child(_weather)

	_low_hp_rect = TextureRect.new()
	_low_hp_rect.name = "LowHpVignette"
	_low_hp_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_low_hp_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_low_hp_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_hp_rect.texture = _build_vignette_texture()
	_low_hp_rect.visible = false
	_overlay_root.add_child(_low_hp_rect)

	_flash_rect = ColorRect.new()
	_flash_rect.name = "ScreenFlash"
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color.WHITE
	_flash_rect.visible = false
	_overlay_root.add_child(_flash_rect)

	_build_toast_ui()
	_build_title_card_ui()

	_setup_done = true
	_connect_viewport()
	_apply_weather()
	_update_sanity_visual()
	_update_low_hp()


func set_motion(enabled: bool) -> void:
	_motion = enabled
	if not _motion:
		_stop_shake()
	_update_sanity_visual()
	_apply_weather()
	_update_low_hp()


func set_fx_quality(tier: String) -> void:
	var norm := tier.strip_edges().to_lower()
	if norm not in ["high", "medium", "low"]:
		norm = "high"
	_fx_tier = norm
	_update_sanity_visual()
	_apply_weather()
	_update_low_hp()


func shake(strength: float = 8.0, dur: float = 0.35) -> void:
	if not _motion or _fx_tier == "low" or not is_instance_valid(_target) or not is_inside_tree():
		return
	if strength <= 0.0 or dur <= 0.0:
		return
	if not _shaking:
		_target_base_pos = _target.position
	_shaking = true
	_kill_tween(_shake_tween)
	_shake_tween = create_tween().bind_node(self)
	_shake_tween.tween_method(func(progress: float) -> void:
		if not is_instance_valid(_target):
			_kill_tween(_shake_tween)
			_shaking = false
			return
		var amp := strength * (1.0 - progress)
		_target.position = _target_base_pos + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amp
	, 0.0, 1.0, dur)
	_shake_tween.tween_callback(_stop_shake)


func flash(color: Color, peak: float = 0.28, dur: float = 0.5) -> void:
	if not is_instance_valid(_flash_rect) or not is_inside_tree():
		return
	var safe_dur := maxf(dur, 0.05)
	var safe_peak := clampf(peak, 0.0, 1.0)
	_kill_tween(_flash_tween)
	_flash_rect.color = Color(color.r, color.g, color.b, 1.0)
	_flash_rect.modulate.a = 0.0
	_flash_rect.show()
	_flash_tween = create_tween().bind_node(_flash_rect)
	_flash_tween.tween_property(_flash_rect, "modulate:a", safe_peak, safe_dur * 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(_flash_rect, "modulate:a", 0.0, safe_dur * 0.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_flash_tween.tween_callback(func() -> void:
		if is_instance_valid(_flash_rect):
			_flash_rect.hide()
	)


func set_low_hp(ratio: float) -> void:
	_low_hp_ratio = ratio
	_update_low_hp()


func set_sanity(ratio: float) -> void:
	if ratio < 0.4:
		_sanity_intensity = clampf((0.4 - ratio) / 0.4, 0.0, 1.0)
	else:
		_sanity_intensity = 0.0
	_update_sanity_visual()


func set_weather(kind: String) -> void:
	var normalized := kind.strip_edges().to_lower()
	if not normalized in ["fog", "rain", "dust", "embers", "snow", "none"]:
		normalized = "none"
	_weather_kind = normalized
	_apply_weather()


func toast(text: String, kind: String = "info") -> void:
	if not is_instance_valid(_toast_panel) or not is_instance_valid(_toast_anchor) or not is_inside_tree():
		return
	var cfg: Dictionary = TOAST_STYLES.get(kind, TOAST_STYLES["info"])
	var accent: Color = cfg["color"]
	_toast_tag.text = cfg["tag"]
	_toast_tag.add_theme_color_override("font_color", accent)
	_toast_label.text = text

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0c0b10f0")
	style.border_color = Color(accent.r, accent.g, accent.b, 0.78)
	style.set_border_width_all(1)
	style.border_width_left = 4
	style.set_corner_radius_all(4)
	style.content_margin_left = 14
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_toast_panel.add_theme_stylebox_override("panel", style)

	_kill_tween(_toast_tween)
	_toast_anchor.show()
	_toast_anchor.modulate.a = 1.0
	var rest_y := 86.0
	if not _motion:
		_toast_anchor.position.y = rest_y
		_toast_tween = create_tween().bind_node(_toast_anchor)
		_toast_tween.tween_interval(2.2)
		_toast_tween.tween_callback(_hide_toast)
		return

	_toast_anchor.position.y = -58.0
	_toast_anchor.modulate.a = 0.0
	_toast_tween = create_tween().bind_node(_toast_anchor)
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(_toast_anchor, "position:y", rest_y, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_property(_toast_anchor, "modulate:a", 1.0, 0.18)
	_toast_tween.chain().tween_interval(1.76)
	_toast_tween.chain().set_parallel(true)
	_toast_tween.tween_property(_toast_anchor, "position:y", -48.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_toast_tween.tween_property(_toast_anchor, "modulate:a", 0.0, 0.22)
	_toast_tween.chain().tween_callback(_hide_toast)


func title_card(chapter: String, subtitle: String = "") -> void:
	if not is_instance_valid(_title_overlay) or not is_inside_tree():
		return
	_kill_tween(_title_tween)
	_title_label.text = chapter
	_subtitle_label.text = subtitle
	_subtitle_label.visible = not subtitle.is_empty()

	var view := _viewport_size()
	var view_h := view.y
	var bar_h := clampf(view_h * 0.13, 64.0, 120.0)
	_title_top_bar.custom_minimum_size.y = bar_h
	_title_top_bar.offset_left = 0.0
	_title_top_bar.offset_right = 0.0
	_title_top_bar.offset_top = 0.0
	_title_top_bar.offset_bottom = bar_h
	_title_bottom_bar.custom_minimum_size.y = bar_h
	_title_bottom_bar.offset_left = 0.0
	_title_bottom_bar.offset_right = 0.0
	_title_bottom_bar.offset_top = -bar_h
	_title_bottom_bar.offset_bottom = 0.0

	_title_overlay.show()
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	if not _motion:
		_title_overlay.modulate.a = 1.0
		_title_top_bar.position.y = 0.0
		_title_bottom_bar.position.y = view_h - bar_h
		_title_center.modulate.a = 1.0
		_subtitle_label.modulate.a = 1.0
		_title_tween = create_tween().bind_node(_title_overlay)
		_title_tween.tween_interval(2.0)
		_title_tween.tween_callback(_skip_title_card)
		return

	_title_overlay.modulate.a = 0.0
	_title_top_bar.position.y = -bar_h
	_title_bottom_bar.position.y = view_h
	_title_center.modulate.a = 0.0
	_subtitle_label.modulate.a = 0.0

	_title_tween = create_tween().bind_node(_title_overlay)
	_title_tween.set_parallel(true)
	_title_tween.tween_property(_title_overlay, "modulate:a", 1.0, 0.36).set_trans(Tween.TRANS_SINE)
	_title_tween.tween_property(_title_top_bar, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_title_tween.tween_property(_title_bottom_bar, "position:y", view_h - bar_h, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_title_tween.tween_property(_title_center, "modulate:a", 1.0, 0.42).set_delay(0.10)
	_title_tween.tween_property(_subtitle_label, "modulate:a", 1.0, 0.38).set_delay(0.25)
	_title_tween.chain().tween_interval(1.25)
	_title_tween.chain().tween_property(_title_overlay, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	_title_tween.chain().tween_callback(_skip_title_card)


func pop(ctrl: Control) -> void:
	if not _motion or _fx_tier == "low" or not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	if ctrl.has_meta("_fx_pop_tween"):
		var prev: Variant = ctrl.get_meta("_fx_pop_tween")
		if prev is Tween and prev.is_valid():
			prev.kill()
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(0.96, 0.96)
	var tw := ctrl.create_tween()
	ctrl.set_meta("_fx_pop_tween", tw)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _clear_overlays() -> void:
	_kill_tween(_shake_tween)
	_kill_tween(_flash_tween)
	_kill_tween(_low_hp_tween)
	_kill_tween(_toast_tween)
	_kill_tween(_title_tween)
	_shaking = false
	if is_instance_valid(_overlay_root):
		_overlay_root.queue_free()
	if is_instance_valid(_weather):
		_weather.queue_free()
	_overlay_root = null
	_sanity_rect = null
	_weather = null
	_low_hp_rect = null
	_flash_rect = null
	_toast_anchor = null
	_toast_panel = null
	_title_overlay = null


func _stop_shake() -> void:
	_kill_tween(_shake_tween)
	if _shaking and is_instance_valid(_target):
		_target.position = _target_base_pos
	_shaking = false


func _update_sanity_visual() -> void:
	if not is_instance_valid(_sanity_rect) or _sanity_material == null:
		return
	_sanity_material.set_shader_parameter("intensity", _sanity_intensity)
	_sanity_rect.visible = _motion and _fx_tier == "high" and _sanity_intensity > 0.0


func _update_low_hp() -> void:
	if not is_instance_valid(_low_hp_rect):
		return
	var active := _low_hp_ratio > 0.0 and _low_hp_ratio <= 0.3
	if not active:
		_kill_tween(_low_hp_tween)
		_low_hp_rect.hide()
		return
	var severity := 1.0 - clampf(_low_hp_ratio / 0.3, 0.0, 1.0)
	var min_a := lerpf(0.24, 0.42, severity)
	var max_a := lerpf(0.46, 0.78, severity)
	_low_hp_rect.show()
	if not _motion or _fx_tier == "low" or not is_inside_tree():
		_kill_tween(_low_hp_tween)
		_low_hp_rect.modulate.a = (min_a + max_a) * 0.5
		return
	if is_instance_valid(_low_hp_tween) and _low_hp_tween.is_running():
		return
	_kill_tween(_low_hp_tween)
	_low_hp_rect.modulate.a = min_a
	_low_hp_tween = create_tween().bind_node(_low_hp_rect).set_loops()
	_low_hp_tween.tween_property(_low_hp_rect, "modulate:a", max_a, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_low_hp_tween.tween_property(_low_hp_rect, "modulate:a", min_a, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _apply_weather() -> void:
	if not is_instance_valid(_weather):
		return
	if not _motion or _fx_tier == "low" or _weather_kind == "none" or not is_inside_tree():
		_weather.emitting = false
		_weather.hide()
		return

	var view := _viewport_size()
	var scale_amt := 1.0 if _fx_tier == "high" else 0.58
	_weather.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_weather.local_coords = false
	_weather.direction = Vector2.ZERO
	_weather.spread = 25.0
	_weather.gravity = Vector2.ZERO
	_weather.scale_amount_min = 1.0
	_weather.scale_amount_max = 1.0
	_weather.angle_min = 0.0
	_weather.angle_max = 0.0

	match _weather_kind:
		"fog":
			_weather.texture = _soft_tex
			_weather.position = view * Vector2(0.5, 0.55)
			_weather.emission_rect_extents = Vector2(view.x * 0.65, view.y * 0.42)
			_weather.amount = mini(56, maxi(6, roundi(18 * scale_amt)))
			_weather.lifetime = 6.5
			_weather.preprocess = 2.0
			_weather.direction = Vector2(1.0, 0.05)
			_weather.spread = 14.0
			_weather.initial_velocity_min = 16.0
			_weather.initial_velocity_max = 38.0
			_weather.scale_amount_min = 5.5
			_weather.scale_amount_max = 11.0
			_weather.color = Color(0.72, 0.84, 0.86, 0.08)
		"rain":
			_weather.texture = _rain_tex
			_weather.position = Vector2(view.x * 0.54, -12.0)
			_weather.emission_rect_extents = Vector2(view.x * 0.62, 6.0)
			_weather.amount = mini(54, maxi(12, roundi(48 * scale_amt)))
			_weather.lifetime = clampf((view.y + 40.0) / 760.0, 0.8, 2.2)
			_weather.preprocess = 1.0
			_weather.direction = Vector2(-0.16, 1.0)
			_weather.spread = 4.0
			_weather.gravity = Vector2(0.0, 120.0)
			_weather.initial_velocity_min = 700.0
			_weather.initial_velocity_max = 920.0
			_weather.scale_amount_min = 0.8
			_weather.scale_amount_max = 1.3
			_weather.angle_min = 8.0
			_weather.angle_max = 10.0
			_weather.color = Color(0.68, 0.81, 0.88, 0.28)
		"snow":
			_weather.texture = _soft_tex
			_weather.position = Vector2(view.x * 0.5, -10.0)
			_weather.emission_rect_extents = Vector2(view.x * 0.62, 8.0)
			_weather.amount = mini(54, maxi(12, roundi(42 * scale_amt)))
			_weather.lifetime = 4.5
			_weather.preprocess = 1.5
			_weather.direction = Vector2(-0.22, 1.0)
			_weather.spread = 18.0
			_weather.gravity = Vector2(0.0, 18.0)
			_weather.initial_velocity_min = 90.0
			_weather.initial_velocity_max = 180.0
			_weather.scale_amount_min = 0.22
			_weather.scale_amount_max = 0.45
			_weather.color = Color(0.88, 0.92, 0.98, 0.42)
		"dust":
			_weather.texture = _soft_tex
			_weather.position = view * 0.5
			_weather.emission_rect_extents = view * 0.52
			_weather.amount = mini(48, maxi(8, roundi(26 * scale_amt)))
			_weather.lifetime = 5.5
			_weather.preprocess = 1.5
			_weather.direction = Vector2(0.3, -0.4)
			_weather.spread = 180.0
			_weather.gravity = Vector2(0.0, -3.0)
			_weather.initial_velocity_min = 6.0
			_weather.initial_velocity_max = 18.0
			_weather.scale_amount_min = 0.16
			_weather.scale_amount_max = 0.36
			_weather.color = Color(0.88, 0.79, 0.56, 0.24)
		"embers":
			_weather.texture = _soft_tex
			_weather.position = Vector2(view.x * 0.5, view.y + 10.0)
			_weather.emission_rect_extents = Vector2(view.x * 0.52, 8.0)
			_weather.amount = mini(48, maxi(8, roundi(28 * scale_amt)))
			_weather.lifetime = 3.2
			_weather.preprocess = 1.0
			_weather.direction = Vector2(0.08, -1.0)
			_weather.spread = 24.0
			_weather.gravity = Vector2(0.0, -24.0)
			_weather.initial_velocity_min = 60.0
			_weather.initial_velocity_max = 140.0
			_weather.scale_amount_min = 0.18
			_weather.scale_amount_max = 0.42
			_weather.color = Color(0.96, 0.50, 0.24, 0.58)

	_weather.show()
	_weather.emitting = true


func _build_toast_ui() -> void:
	_toast_anchor = Control.new()
	_toast_anchor.name = "ToastAnchor"
	_toast_anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_anchor.custom_minimum_size.y = 56
	_toast_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_anchor.visible = false
	_overlay_root.add_child(_toast_anchor)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_anchor.add_child(center)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_toast_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(row)

	_toast_tag = Label.new()
	_toast_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_tag.add_theme_font_size_override("font_size", 18)
	row.add_child(_toast_tag)

	var sep := Label.new()
	sep.text = "·"
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep.add_theme_color_override("font_color", Color("#6a5a44"))
	sep.add_theme_font_size_override("font_size", 18)
	row.add_child(sep)

	_toast_label = Label.new()
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.add_theme_color_override("font_color", Color("#e9e7db"))
	_toast_label.add_theme_font_size_override("font_size", 20)
	row.add_child(_toast_label)


func _hide_toast() -> void:
	if is_instance_valid(_toast_anchor):
		_toast_anchor.hide()


func _build_title_card_ui() -> void:
	_title_overlay = Control.new()
	_title_overlay.name = "ChapterTitleCard"
	_title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.visible = false
	_title_overlay.gui_input.connect(_on_title_gui_input)
	_overlay_root.add_child(_title_overlay)

	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.012, 0.020, 0.028, 0.72)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(scrim)

	_title_top_bar = ColorRect.new()
	_title_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title_top_bar.color = Color(0.008, 0.012, 0.018, 0.96)
	_title_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(_title_top_bar)

	_title_bottom_bar = ColorRect.new()
	_title_bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_title_bottom_bar.color = Color(0.008, 0.012, 0.018, 0.96)
	_title_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(_title_bottom_bar)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(center)

	_title_center = VBoxContainer.new()
	_title_center.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_center.add_theme_constant_override("separation", 10)
	_title_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_title_center)

	var ornament := Label.new()
	ornament.text = "◈"
	ornament.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ornament.add_theme_color_override("font_color", Color("#d8b978"))
	ornament.add_theme_font_size_override("font_size", 22)
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_center.add_child(ornament)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override("font_color", Color("#e9e7db"))
	_title_label.add_theme_font_size_override("font_size", 38)
	var serif := _load_serif_font()
	if serif != null:
		_title_label.add_theme_font_override("font", serif)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_center.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_color_override("font_color", Color("#a6bbc0"))
	_subtitle_label.add_theme_font_size_override("font_size", 20)
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_center.add_child(_subtitle_label)


func _on_title_gui_input(event: InputEvent) -> void:
	if not is_instance_valid(_title_overlay) or not _title_overlay.visible:
		return
	var clicked: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if clicked:
		_skip_title_card()
		_title_overlay.accept_event()


func _skip_title_card() -> void:
	_kill_tween(_title_tween)
	if is_instance_valid(_title_overlay):
		_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title_overlay.hide()


func _build_vignette_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(0.65, 0.08, 0.07, 0.0),
		Color(0.65, 0.08, 0.07, 0.0),
		Color(0.58, 0.06, 0.05, 0.45),
		Color(0.45, 0.04, 0.04, 0.85),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex


func _ensure_particle_textures() -> void:
	if _soft_tex == null:
		var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
		var center := Vector2(11.5, 11.5)
		for y in 24:
			for x in 24:
				var d := Vector2(x, y).distance_to(center) / 11.5
				var a := clampf(1.0 - d * d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
		_soft_tex = ImageTexture.create_from_image(img)
	if _rain_tex == null:
		var rimg := Image.create(4, 28, false, Image.FORMAT_RGBA8)
		for y in 28:
			var t := float(y) / 27.0
			var va := sin(t * PI)
			for x in 4:
				var ha := 1.0 if (x == 1 or x == 2) else 0.45
				rimg.set_pixel(x, y, Color(1.0, 1.0, 1.0, va * ha))
		_rain_tex = ImageTexture.create_from_image(rimg)


func _load_serif_font() -> Font:
	var path := "res://art/display.otf"
	if ResourceLoader.exists(path):
		return load(path) as Font
	return null


func _viewport_size() -> Vector2:
	if is_inside_tree() and get_viewport() != null:
		return get_viewport().get_visible_rect().size
	return Vector2(720.0, 1280.0)


func _connect_viewport() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	if not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)


func _on_viewport_resized() -> void:
	_apply_weather()


func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()
