class_name UiDialogueBox
extends PanelContainer
## Bottom tactile sumi-ink dialogue dock using dialogue_ink_dock.png + ink_wash_dock.gdshader,
## asymmetric speaker_banner_lacquer.png nameplate, custom glowing feather/diamond advance cursor,
## live VO waveform strictly while speaking, compact 2-line ellipsis quote in choice mode,
## and Android 15 edge-to-edge safe-area padding. Zero freed-lambda closures.

signal finished
signal page_changed(page: int, total: int, commands: Array, instant: bool)

const TICK_MIN_INTERVAL_MSEC := 68
const SPEED_CPS := [30.0, 58.0, 105.0, 10000.0]
const DOCK_NATIVE_ASPECT := 420.0 / 1080.0
const ADVANCE_CURSOR_SCENE_SIZE := Vector2(30.0, 30.0)


class AdvanceCursor extends Control:
	var _phase := 0.0
	var _animating := false

	func _init() -> void:
		custom_minimum_size = ADVANCE_CURSOR_SCENE_SIZE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)

	func set_animating(active: bool) -> void:
		_animating = active and not UiMotion.is_headless()
		set_process(_animating and is_visible_in_tree())
		if not _animating:
			_phase = 0.0
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				set_process(false)
			elif _animating and not UiMotion.is_headless():
				set_process(true)

	func _process(delta: float) -> void:
		_phase += minf(delta, 0.05) * 3.1
		queue_redraw()

	func _draw() -> void:
		var cx := size.x * 0.5
		var bob := sin(_phase) * 2.8 if _animating else 0.0
		var pulse := 0.5 + 0.5 * sin(_phase * 1.15) if _animating else 0.72
		var cy := size.y * 0.44 + bob

		# Soft warm antique-amber ambient halo (zero harsh glare).
		draw_circle(Vector2(cx, cy), 12.5, Color(0.886, 0.776, 0.549, 0.06 + 0.06 * pulse))
		draw_circle(Vector2(cx, cy), 8.5, Color(0.886, 0.776, 0.549, 0.11 + 0.09 * pulse))

		# Delicate calligraphic quill/diamond crest (NW lit facet + SE tarnished brass).
		var top_pt := Vector2(cx, cy - 8.5)
		var left_pt := Vector2(cx - 6.8, cy - 0.8)
		var right_pt := Vector2(cx + 6.8, cy - 0.8)
		var bot_pt := Vector2(cx, cy + 9.2)
		var mid_pt := Vector2(cx, cy - 0.8)

		# Ink outline shadow for crisp readability over any grain.
		var shadow_poly := PackedVector2Array([
			top_pt + Vector2(0.0, 1.4),
			right_pt + Vector2(0.8, 1.4),
			bot_pt + Vector2(0.0, 1.4),
			left_pt + Vector2(-0.8, 1.4),
		])
		draw_colored_polygon(shadow_poly, Color(0.051, 0.047, 0.071, 0.75))

		# Split diamond facets (antique gold highlight vs patina brass).
		draw_colored_polygon(PackedVector2Array([top_pt, mid_pt, left_pt]), Color("#f0dba8"))
		draw_colored_polygon(PackedVector2Array([top_pt, right_pt, mid_pt]), Color("#c8a566"))
		draw_colored_polygon(PackedVector2Array([left_pt, mid_pt, bot_pt]), Color("#b89151"))
		draw_colored_polygon(PackedVector2Array([mid_pt, right_pt, bot_pt]), Color("#7f6439"))

		# Glowing crimson-lacquer core ember gem.
		draw_circle(Vector2(cx, cy - 0.5), 2.1, Color(0.769, 0.157, 0.243, 0.88 + 0.12 * pulse))
		draw_circle(Vector2(cx - 0.5, cy - 1.0), 0.9, Color(1.0, 0.84, 0.72, 0.78))

		# Paired delicate feather-quill chevron tail drifting below.
		var tail_alpha := 0.55 + 0.35 * pulse
		var tail_col := Color(0.886, 0.776, 0.549, tail_alpha)
		var tail_y := bot_pt.y + 3.2
		draw_line(Vector2(cx - 5.5, tail_y - 2.6), Vector2(cx, tail_y + 1.4), tail_col, 1.5, true)
		draw_line(Vector2(cx + 5.5, tail_y - 2.6), Vector2(cx, tail_y + 1.4), tail_col, 1.5, true)


var _ui: Object
var _built := false
var _compact := false
var _compact_initialized := false

var _backdrop_root: Control
var _ink_wash_cloud: ColorRect
var _ink_cloud_mat: ShaderMaterial
var _dock_plate: TextureRect
var _dock_plate_mat: ShaderMaterial
var _content_margin: MarginContainer

var _header_row: HBoxContainer
var _nameplate: PanelContainer
var _header_spacer: Control
var _speaker_label: Label
var _vo_bars: Array[ColorRect] = []
var _eq_box: HBoxContainer
var _vo_wave_was_active := false
var _madness_level := 0.0
var _last_banner_key := ""
var _banner_style_cache: Dictionary = {}
var _last_layout_key := ""
var _last_nameplate_key := ""
var _last_font_sz := -1
var _last_opacity := -1.0
var _vo_btn: Button
var _vo_id := ""
var _body: RichTextLabel
var _compact_lbl: Label
var _footer_row: HBoxContainer
var _page_label: Label
var _next_indicator: AdvanceCursor

var _pages: Array[Dictionary] = [{"text": "", "commands": []}]
var _page_idx := 0
var _full_text := ""
var _speaker := ""
var _typewriter := true
var _motion := true
var _typing := false
var _done := false
var _text_speed_tier := 1
var _last_tick_msec := 0
var _type_total_chars := 0
var _last_vis_chars := -1
var _scene_ctx: Dictionary = {}

var _type_tween: Tween
var _wait_tween: Tween
var _press_pos := Vector2.ZERO


func _ready() -> void:
	_ensure_built()


func _exit_tree() -> void:
	_kill_tweens()
	_stop_blink()
	_banner_style_cache.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_stop_blink()
		if _vo_wave_was_active:
			_reset_voice_visuals()


func build(ui: Object) -> void:
	_ui = ui
	_ensure_built()
	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null and is_instance_valid(_speaker_label):
		_speaker_label.add_theme_font_override("font", serif)
	var sans := UiThemeBuilder.ui_font(_ui, false)
	if sans != null:
		if is_instance_valid(_body):
			_body.add_theme_font_override("normal_font", sans)
		if is_instance_valid(_compact_lbl):
			_compact_lbl.add_theme_font_override("font", sans)
	_apply_layout_metrics()


func display(text: String, speaker: String = "", typewriter: bool = true, font_size: int = 28, motion: bool = true, text_speed: int = 1, opacity: float = 0.92, scene_ctx: Dictionary = {}) -> void:
	_ensure_built()
	_kill_tweens()
	_stop_blink()

	_full_text = StageDirector.strip_commands(text)
	_speaker = speaker.strip_edges()
	_typewriter = typewriter
	_motion = motion
	_text_speed_tier = clampi(text_speed, 0, SPEED_CPS.size() - 1)
	_scene_ctx = scene_ctx
	_done = false
	_typing = false
	_last_vis_chars = -1

	_speaker_label.text = _speaker
	_nameplate.visible = not _speaker.is_empty()
	_nameplate.modulate = Color.WHITE
	if is_instance_valid(_header_spacer):
		_header_spacer.visible = true
	if is_instance_valid(_page_label):
		_page_label.text = ""
	if is_instance_valid(_compact_lbl):
		_compact_lbl.text = ""
	if is_instance_valid(_next_indicator):
		_next_indicator.visible = false
	_reset_voice_visuals()
	_vo_id = ""
	_stop_active_vo()
	_sync_header_visibility()
	set_font_size(font_size)
	set_opacity(opacity)
	_apply_layout_metrics()
	_fit_nameplate_width()

	var vp_w := size.x if size.x > 160.0 else (get_viewport_rect().size.x if is_inside_tree() else 720.0)
	var is_narrow := vp_w < 600.0
	var max_chars := (72 if is_narrow else 90) if font_size <= 26 else ((60 if is_narrow else 78) if font_size <= 28 else (50 if is_narrow else 66))
	_pages = StageDirector.parse_pages(text, max_chars)
	_page_idx = 0
	_show_page(0)


func set_font_size(sz: int) -> void:
	_ensure_built()
	var safe_sz := maxi(22, sz)
	if safe_sz == _last_font_sz:
		return
	_last_font_sz = safe_sz
	_body.add_theme_font_size_override("normal_font_size", safe_sz)


func set_opacity(alpha: float) -> void:
	_ensure_built()
	var a := clampf(alpha, 0.55, 1.0)
	if absf(a - _last_opacity) < 0.002:
		return
	_last_opacity = a
	if is_instance_valid(_backdrop_root):
		_backdrop_root.modulate.a = a
	else:
		self_modulate = Color(1.0, 1.0, 1.0, a)


func set_vo_id(vo_id: String) -> void:
	_ensure_built()
	var clean := vo_id.strip_edges()
	if clean == _vo_id:
		return
	_vo_id = clean
	_sync_header_visibility()
	_fit_nameplate_width()


func set_sanity_accent(madness_level: float) -> void:
	var clamped := clampf(madness_level, 0.0, 1.0)
	var bucket := roundi(clamped * 20.0)
	var prev_bucket := roundi(_madness_level * 20.0)
	_madness_level = clamped
	if not is_instance_valid(_nameplate):
		return
	var b_key := "%d|%d" % [bucket, 1 if _compact else 0]
	if b_key != _last_banner_key:
		_last_banner_key = b_key
		_nameplate.add_theme_stylebox_override("panel", _build_speaker_banner_style(_madness_level))
	if _ink_cloud_mat != null and bucket != prev_bucket:
		var base_mist := Color(0.118, 0.102, 0.155, 0.50)
		var mad_mist := Color(0.245, 0.098, 0.290, 0.62)
		_ink_cloud_mat.set_shader_parameter("mist_color", base_mist.lerp(mad_mist, _madness_level * 0.72))


func _reset_voice_visuals() -> void:
	_vo_wave_was_active = false
	if is_instance_valid(_eq_box):
		_eq_box.visible = false
	if is_instance_valid(_nameplate):
		_nameplate.modulate = Color.WHITE
	if is_instance_valid(_vo_btn):
		_vo_btn.modulate = Color.WHITE
	for bar: ColorRect in _vo_bars:
		if is_instance_valid(bar):
			bar.scale.y = 0.22


func set_voice_glow(amp: float, is_vo: bool = false) -> void:
	if not _built:
		return
	var clamped := clampf(amp, 0.0, 1.0)
	var wave_active := is_vo or clamped > 0.04
	if not wave_active:
		if _vo_wave_was_active:
			_reset_voice_visuals()
		return
	_vo_wave_was_active = true
	if is_instance_valid(_eq_box) and not _eq_box.visible:
		_eq_box.visible = true
	if is_instance_valid(_nameplate) and _nameplate.visible:
		var boost := 1.0 + clamped * (0.20 if is_vo else 0.10)
		_nameplate.modulate = Color(boost, 1.0 + clamped * 0.09, 1.0 + clamped * 0.05, 1.0)
	if is_instance_valid(_vo_btn) and _vo_btn.visible:
		if is_vo:
			var pulse := 1.0 + clamped * 0.24
			_vo_btn.modulate = Color(pulse, 1.0 + clamped * 0.14, 1.0, 1.0)
		else:
			_vo_btn.modulate = Color.WHITE
	var ticks := float(Time.get_ticks_msec()) * 0.017
	var bar_col := UiThemeBuilder.BRASS_BRIGHT if is_vo else Color("#dca06e")
	for i in _vo_bars.size():
		var bar := _vo_bars[i]
		if is_instance_valid(bar):
			var phase := 0.5 + 0.5 * sin(ticks + float(i) * 1.15)
			var bell := 1.0 - absf(float(i) - 2.0) * 0.22
			var h := 4.0 + clamped * (16.0 if is_vo else 11.0) * bell * (0.45 + 0.55 * phase)
			# Animate scale.y instead of custom_minimum_size.y to eliminate per-frame layout invalidation!
			bar.scale.y = clampf(h / 18.0, 0.22, 1.0)
			bar.color = bar_col


func set_compact_mode(compact: bool) -> void:
	_ensure_built()
	if _compact_initialized and _compact == compact:
		return
	_compact_initialized = true
	_compact = compact
	if not is_instance_valid(_body):
		return
	_body.visible = not compact
	if is_instance_valid(_compact_lbl):
		_compact_lbl.visible = compact
		if compact:
			_compact_lbl.text = _format_compact_quote(_body.text)
	_body.add_theme_constant_override("line_separation", 4 if compact else 10)
	var base_sz := maxi(22, int(_ui.call("_reading_size")) if (_ui != null and _ui.has_method("_reading_size")) else 28)
	_last_font_sz = 20 if compact else base_sz
	_body.add_theme_font_size_override("normal_font_size", _last_font_sz)
	if is_instance_valid(_footer_row):
		_footer_row.visible = not compact
	if compact:
		_stop_blink()
		if is_instance_valid(_next_indicator):
			_next_indicator.visible = false
	elif not _typing and is_instance_valid(_next_indicator):
		_next_indicator.visible = not _done
		if _next_indicator.visible:
			_start_blink()
	if is_instance_valid(_nameplate):
		var b_key := "%d|%d" % [roundi(_madness_level * 20.0), 1 if _compact else 0]
		if b_key != _last_banner_key:
			_last_banner_key = b_key
			_nameplate.add_theme_stylebox_override("panel", _build_speaker_banner_style(_madness_level))
	if is_instance_valid(_dock_plate):
		_dock_plate.modulate.a = 0.88 if compact else 0.98
	_last_layout_key = ""
	_last_nameplate_key = ""
	_sync_header_visibility()
	_apply_layout_metrics()
	_fit_nameplate_width()


func skip_to_end() -> void:
	_ensure_built()
	_kill_tweens()
	_stop_active_vo()
	_typing = false
	if _pages.is_empty():
		_pages = [{"text": "", "commands": []}]
	for idx in range(_page_idx + 1, _pages.size()):
		var page_dict: Dictionary = _pages[idx]
		page_changed.emit(idx + 1, _pages.size(), page_dict.get("commands", []), true)
		_mark_current_page_read(idx)
	_page_idx = _pages.size() - 1
	_body.text = str(_pages[_page_idx].get("text", ""))
	if is_instance_valid(_compact_lbl):
		_compact_lbl.text = _format_compact_quote(_body.text)
	_body.visible_characters = -1
	_body.visible_ratio = 1.0
	_last_vis_chars = -1
	_mark_current_page_read(_page_idx)
	_update_footer()
	if not _done:
		_done = true
		_stop_blink()
		_next_indicator.visible = false
		finished.emit()


func is_finished() -> bool:
	return _done


func current_page_index() -> int:
	return _page_idx


func page_count() -> int:
	return _pages.size()


func current_page_is_read() -> bool:
	if _ui != null and _ui.has_method("_is_page_read"):
		return bool(_ui.call("_is_page_read", _page_idx))
	return false


func advance_or_finish() -> void:
	if _typing:
		_finish_current_page()
		return
	if _page_idx < _pages.size() - 1:
		_stop_active_vo()
		set_vo_id("")
		if DisplayServer.get_name() != "headless":
			UiThemeBuilder.play_ui_sfx(_ui, "page_turn")
		_page_idx += 1
		_show_page(_page_idx)
	elif not _done:
		_stop_active_vo()
		_done = true
		_stop_blink()
		_next_indicator.visible = false
		finished.emit()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Transparent outer container so backdrop spans edge-to-edge while inner MarginContainer enforces safe insets.
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	gui_input.connect(_on_box_gui_input)
	resized.connect(_on_resized)

	_backdrop_root = Control.new()
	_backdrop_root.name = "_BackdropRoot"
	_backdrop_root.clip_contents = true
	_backdrop_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop_root)

	# Layer 1: Organic breathing Japanese sumi-ink atmospheric wash (zero hard top cutoff!).
	_ink_wash_cloud = ColorRect.new()
	_ink_wash_cloud.name = "_InkWashCloud"
	_ink_wash_cloud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ink_wash_cloud.color = Color.WHITE
	_ink_wash_cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink_cloud_mat = UiAaaAssets.apply_ink_dock(_ink_wash_cloud, {
		"texture_mix": 0.0,
		"ink_color": Color(0.051, 0.047, 0.071, 0.94),
		"mist_color": Color(0.118, 0.102, 0.155, 0.50),
		"edge_rim_color": Color(0.784, 0.647, 0.400, 0.0),
		"breath_speed": 0.34,
		"breath_amp": 0.032,
		"feather_height": 0.38,
		"grain_amount": 0.064,
		"bottom_density": 0.97,
		"active": 1.0,
	})
	if _ink_cloud_mat != null:
		_ink_cloud_mat.set_shader_parameter("cloud_warp", 0.15)
		_ink_cloud_mat.set_shader_parameter("cloud_scale", 3.1)
	_backdrop_root.add_child(_ink_wash_cloud)

	# Layer 2: Painted feathered sumi-ink & antique-brass compass horizon dock texture.
	var dock_tex := UiAaaAssets.plate_texture("dialogue_ink_dock")
	if dock_tex != null:
		_dock_plate = TextureRect.new()
		_dock_plate.name = "_DialogueInkPlate"
		_dock_plate.texture = dock_tex
		_dock_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_dock_plate.stretch_mode = TextureRect.STRETCH_SCALE
		_dock_plate.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_dock_plate.offset_left = 0.0
		_dock_plate.offset_top = 0.0
		_dock_plate.offset_right = 0.0
		_dock_plate.offset_bottom = 280.0
		_dock_plate.modulate = Color(1.0, 1.0, 1.0, 0.98)
		_dock_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dock_plate_mat = UiAaaAssets.apply_ink_dock(_dock_plate, {
			"texture_mix": 1.0,
			"breath_speed": 0.30,
			"breath_amp": 0.022,
			"feather_height": 0.42,
			"grain_amount": 0.048,
			"active": 0.50,
		})
		_backdrop_root.add_child(_dock_plate)

	# Inner safe-area padded layout stack.
	_content_margin = MarginContainer.new()
	_content_margin.name = "_ContentMargin"
	_content_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content_margin)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 8)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_margin.add_child(stack)

	_header_row = HBoxContainer.new()
	_header_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_row.add_theme_constant_override("separation", 8)
	_header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_header_row)

	# Asymmetric tapered oxblood-lacquer & antique-brass speaker plaque.
	_nameplate = PanelContainer.new()
	_nameplate.name = "_SpeakerBanner"
	_nameplate.add_theme_stylebox_override("panel", _build_speaker_banner_style(_madness_level))
	_nameplate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_nameplate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nameplate.visible = false
	_header_row.add_child(_nameplate)

	var np_row := HBoxContainer.new()
	np_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	np_row.alignment = BoxContainer.ALIGNMENT_CENTER
	np_row.add_theme_constant_override("separation", 10)
	np_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nameplate.add_child(np_row)

	_speaker_label = Label.new()
	_speaker_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_speaker_label.clip_text = false
	_speaker_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_speaker_label.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_speaker_label.add_theme_font_size_override("font_size", 24)
	_speaker_label.add_theme_color_override("font_shadow_color", Color("#0d0c12dc"))
	_speaker_label.add_theme_constant_override("shadow_offset_x", 0)
	_speaker_label.add_theme_constant_override("shadow_offset_y", 2)
	_speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null:
		_speaker_label.add_theme_font_override("font", serif)
	np_row.add_child(_speaker_label)

	# 5-bar live VO waveform indicator (strictly hidden whenever idle so zero stray dots appear!).
	_eq_box = HBoxContainer.new()
	_eq_box.name = "_VoiceWaveform"
	_eq_box.visible = false
	_eq_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_eq_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_eq_box.custom_minimum_size = Vector2(28.0, 20.0)
	_eq_box.add_theme_constant_override("separation", 3)
	_eq_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np_row.add_child(_eq_box)
	_vo_bars.clear()
	for _b in 5:
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(3.0, 18.0)
		bar.pivot_offset = Vector2(1.5, 9.0)
		bar.scale = Vector2(1.0, 0.22)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.color = UiThemeBuilder.BRASS_BRIGHT
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_eq_box.add_child(bar)
		_vo_bars.append(bar)

	_header_spacer = Control.new()
	_header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_row.add_child(_header_spacer)

	_vo_btn = Button.new()
	_vo_btn.text = "重播语音"
	_vo_btn.tooltip_text = "重播当前台词配音"
	_vo_btn.visible = false
	_vo_btn.custom_minimum_size = Vector2(132.0, 48.0)
	_vo_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vo_btn.add_theme_font_size_override("font_size", 18)
	_style_vo_btn()
	_vo_btn.pressed.connect(_on_replay_vo)
	_header_row.add_child(_vo_btn)

	_body = RichTextLabel.new()
	_body.fit_content = false
	_body.scroll_active = false
	_body.clip_contents = true
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_color_override("default_color", Color("#f4ede0"))
	_body.add_theme_color_override("font_shadow_color", Color("#0d0c12ea"))
	_body.add_theme_constant_override("shadow_offset_x", 0)
	_body.add_theme_constant_override("shadow_offset_y", 2)
	_body.add_theme_constant_override("line_separation", 10)
	_body.add_theme_font_size_override("normal_font_size", 28)
	stack.add_child(_body)

	_compact_lbl = Label.new()
	_compact_lbl.visible = false
	_compact_lbl.custom_minimum_size.y = 56.0
	_compact_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_compact_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_compact_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_compact_lbl.max_lines_visible = 2
	_compact_lbl.clip_text = true
	_compact_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_compact_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_compact_lbl.add_theme_color_override("font_color", Color("#efe6d5"))
	_compact_lbl.add_theme_color_override("font_shadow_color", Color("#0d0c12e8"))
	_compact_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_compact_lbl.add_theme_constant_override("line_spacing", 2)
	_compact_lbl.add_theme_font_size_override("font_size", 20)
	_compact_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_compact_lbl)

	_footer_row = HBoxContainer.new()
	_footer_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_row.custom_minimum_size.y = 30.0
	_footer_row.add_theme_constant_override("separation", 8)
	_footer_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_footer_row)

	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_row.add_child(foot_spacer)

	_page_label = Label.new()
	_page_label.add_theme_color_override("font_color", Color("#b8ab96"))
	_page_label.add_theme_color_override("font_shadow_color", Color("#0d0c12cc"))
	_page_label.add_theme_constant_override("shadow_offset_y", 1)
	_page_label.add_theme_font_size_override("font_size", 18)
	_page_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_page_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_row.add_child(_page_label)

	_next_indicator = AdvanceCursor.new()
	_next_indicator.name = "_AdvanceCursor"
	_next_indicator.visible = false
	_footer_row.add_child(_next_indicator)

	_apply_layout_metrics()


func _style_vo_btn() -> void:
	if not is_instance_valid(_vo_btn):
		return
	if UiAaaAssets.has_plate("combat_deck_steel"):
		var pad := Vector4(24.0, 6.0, 24.0, 6.0)
		_vo_btn.add_theme_stylebox_override("normal", UiAaaAssets.plate_stylebox("combat_deck_steel", Color(0.88, 0.86, 0.84, 0.80), pad))
		_vo_btn.add_theme_stylebox_override("hover", UiAaaAssets.plate_stylebox("combat_deck_steel", Color(1.06, 1.03, 0.98, 0.96), pad))
		_vo_btn.add_theme_stylebox_override("pressed", UiAaaAssets.plate_stylebox("combat_deck_steel", Color(0.80, 0.75, 0.72, 0.92), pad))
		_vo_btn.add_theme_stylebox_override("disabled", UiAaaAssets.plate_stylebox("combat_deck_steel", Color(0.56, 0.54, 0.58, 0.62), pad))
		_vo_btn.add_theme_stylebox_override("focus", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c66"), 1, 6, 16, 6))
		_vo_btn.add_theme_color_override("font_color", Color("#dfd4c0"))
		_vo_btn.add_theme_color_override("font_hover_color", Color("#fff6e4"))
		_vo_btn.add_theme_color_override("font_focus_color", Color("#fff6e4"))
		_vo_btn.add_theme_color_override("font_pressed_color", UiThemeBuilder.PARCHMENT)
		UiThemeBuilder.attach_press_juice(_vo_btn, 0.968, 1.015, false, true)
	else:
		UiThemeBuilder.style_button(_vo_btn, "steel", 12, 4)


func _build_speaker_banner_style(madness_level: float) -> StyleBox:
	var key := "%d|%d" % [roundi(madness_level * 20.0), 1 if _compact else 0]
	if _banner_style_cache.has(key):
		return _banner_style_cache[key] as StyleBox
	var sb: StyleBox
	if UiAaaAssets.has_plate("speaker_banner_lacquer"):
		var tint := Color.WHITE.lerp(Color(0.86, 0.66, 1.14, 1.0), madness_level * 0.65)
		var pad := Vector4(72.0, 6.0 if _compact else 8.0, 90.0, 6.0 if _compact else 8.0)
		var st := UiAaaAssets.plate_stylebox("speaker_banner_lacquer", tint, pad)
		st.expand_margin_left = 8.0
		st.expand_margin_right = 8.0
		st.expand_margin_top = 6.0 if _compact else 8.0
		st.expand_margin_bottom = 6.0 if _compact else 8.0
		sb = st
	else:
		var accent := UiThemeBuilder.CRIMSON_BRIGHT.lerp(Color("#9e42d4"), madness_level * 0.65)
		var fallback := UiThemeBuilder.flat_box(Color("#15131de8"), accent, 0, 2, 16, 6)
		fallback.border_width_left = 3
		sb = fallback
	_banner_style_cache[key] = sb
	return sb


func _on_resized() -> void:
	_apply_layout_metrics()
	_fit_nameplate_width()


func _sync_header_visibility() -> void:
	if is_instance_valid(_vo_btn):
		# Hide Replay VO in compact choice mode so 2 full quote lines + safe inset always fit inside 164px.
		_vo_btn.visible = (not _vo_id.is_empty()) and (not _compact)
	if not is_instance_valid(_header_row):
		return
	var show_hdr := (is_instance_valid(_nameplate) and _nameplate.visible) or (is_instance_valid(_vo_btn) and _vo_btn.visible)
	_header_row.visible = show_hdr


func _apply_layout_metrics() -> void:
	if not _built:
		return
	var box_w := size.x if size.x > 160.0 else (get_viewport_rect().size.x if is_inside_tree() else 720.0)
	var box_h := size.y if size.y > 80.0 else (164.0 if _compact else 306.0)
	var is_desktop := _ui != null and not bool(_ui.get("_portrait"))
	var min_side := 24.0 if box_w < 680.0 else 32.0
	var min_bottom := 16.0 if is_desktop else 40.0
	var insets := UiThemeBuilder.safe_insets(self, min_bottom, min_side)
	var has_hdr := is_instance_valid(_header_row) and _header_row.visible
	var layout_key := "%d|%d|%d|%d|%d|%d|%d|%d" % [
		int(roundf(box_w)),
		int(roundf(box_h)),
		1 if _compact else 0,
		1 if has_hdr else 0,
		int(roundf(float(insets["left"]))),
		int(roundf(float(insets["right"]))),
		int(roundf(float(insets["bottom"]))),
		1 if is_desktop else 0,
	]
	if layout_key == _last_layout_key:
		return
	_last_layout_key = layout_key
	var top_pad := 8.0 if _compact else 14.0
	if not has_hdr:
		top_pad = clampf(box_w * 0.092, 48.0, 70.0) if not _compact else clampf(box_w * 0.078, 38.0, 56.0)
	if is_instance_valid(_content_margin) and _content_margin.get_child_count() > 0:
		var stack_node := _content_margin.get_child(0) as VBoxContainer
		if stack_node != null:
			stack_node.add_theme_constant_override("separation", 4 if _compact else 8)
	if is_instance_valid(_nameplate):
		_nameplate.custom_minimum_size.x = 212.0 if _compact else 224.0

	if is_instance_valid(_content_margin):
		_content_margin.add_theme_constant_override("margin_left", int(roundf(float(insets["left"]))))
		_content_margin.add_theme_constant_override("margin_right", int(roundf(float(insets["right"]))))
		_content_margin.add_theme_constant_override("margin_top", int(roundf(top_pad)))
		_content_margin.add_theme_constant_override("margin_bottom", int(roundf(float(insets["bottom"]))))

	if is_instance_valid(_dock_plate):
		var aspect_h := box_w * DOCK_NATIVE_ASPECT
		var target_h := aspect_h if _compact else maxf(box_h, aspect_h)
		_dock_plate.offset_left = 0.0
		_dock_plate.offset_top = 0.0
		_dock_plate.offset_right = 0.0
		_dock_plate.offset_bottom = target_h
		if _dock_plate_mat != null and target_h > 2.0:
			_dock_plate_mat.set_shader_parameter("rect_aspect", Vector2(maxf(box_w, 2.0), target_h))


func _format_compact_quote(raw: String) -> String:
	var flat := raw.replace("\r", "").replace("\n", " ").strip_edges()
	while flat.contains("  "):
		flat = flat.replace("  ", " ")
	# If pagination sliced the final line mid-quote (unmatched closing ”), recover the full last quote when compact enough.
	if flat.count("”") > flat.count("“") and not _full_text.is_empty():
		var full_flat := _full_text.replace("\r", "").replace("\n", " ").strip_edges()
		while full_flat.contains("  "):
			full_flat = full_flat.replace("  ", " ")
		var close_idx := full_flat.rfind("”")
		var open_idx := full_flat.rfind("“", close_idx) if close_idx > 0 else -1
		if open_idx >= 0 and close_idx > open_idx:
			var recovered := full_flat.substr(open_idx, close_idx - open_idx + 1).strip_edges()
			if recovered.length() <= 66:
				return recovered
		if not flat.begins_with("…"):
			return "…" + flat
	# Let Label max_lines_visible=2 + OVERRUN_TRIM_ELLIPSIS fill both lines cleanly at any viewport width.
	return flat


func _show_page(idx: int) -> void:
	_kill_tweens()
	_page_idx = clampi(idx, 0, maxi(0, _pages.size() - 1))
	var page_dict: Dictionary = _pages[_page_idx]
	var page_text := str(page_dict.get("text", ""))
	var cmds: Array = page_dict.get("commands", [])

	_body.text = page_text
	if is_instance_valid(_compact_lbl):
		_compact_lbl.text = _format_compact_quote(page_text)
	_update_footer()

	page_changed.emit(_page_idx + 1, _pages.size(), cmds, false)
	_mark_current_page_read(_page_idx)

	var instant_speed := _text_speed_tier >= 3
	if _typewriter and not instant_speed and not page_text.is_empty() and is_inside_tree():
		_typing = true
		_type_total_chars = maxi(1, _body.get_total_character_count())
		if _type_total_chars <= 1 and page_text.length() > 1:
			_type_total_chars = page_text.length()
		_last_vis_chars = 0
		_body.visible_characters = 0
		_next_indicator.visible = false
		_stop_blink()
		var cps: float = SPEED_CPS[_text_speed_tier]
		var char_count := maxi(1, _type_total_chars)
		var dur := clampf(float(char_count) / cps, 0.14, 4.2)
		_type_tween = create_tween().bind_node(_body)
		_type_tween.tween_method(_on_type_progress, 0.0, 1.0, dur)
		_type_tween.tween_callback(_on_reveal_complete)
	else:
		_last_vis_chars = -1
		_body.visible_characters = -1
		_body.visible_ratio = 1.0
		_on_reveal_complete()


func _on_type_progress(ratio: float) -> void:
	var vis := mini(_type_total_chars, int(floor(ratio * float(_type_total_chars))))
	if vis != _last_vis_chars:
		_last_vis_chars = vis
		_body.visible_characters = vis
		if ratio < 0.98 and DisplayServer.get_name() != "headless" and _ui != null:
			var now := Time.get_ticks_msec()
			if now - _last_tick_msec >= TICK_MIN_INTERVAL_MSEC:
				_last_tick_msec = now
				var audio: Variant = _ui.get("_audio")
				if audio is Object and (audio as Object).has_method("sfx"):
					(audio as Object).call("sfx", "type_tick", 0.06, -12.0)


func _finish_current_page() -> void:
	_kill_tweens()
	_last_vis_chars = -1
	_body.visible_characters = -1
	_body.visible_ratio = 1.0
	_on_reveal_complete()


func _on_reveal_complete() -> void:
	_typing = false
	_last_vis_chars = -1
	_body.visible_characters = -1
	_body.visible_ratio = 1.0
	_next_indicator.visible = not _compact
	if _next_indicator.visible and is_visible_in_tree():
		_start_blink()
	else:
		_stop_blink()
	if _page_idx >= _pages.size() - 1 and not _done:
		_done = true
		finished.emit()


func _fit_nameplate_width() -> void:
	if not _built or not is_instance_valid(_speaker_label) or not is_instance_valid(_nameplate):
		return
	var box_w := size.x if size.x > 160.0 else (minf(get_viewport_rect().size.x, 720.0) if is_inside_tree() else 540.0)
	var vo_vis := is_instance_valid(_vo_btn) and _vo_btn.visible
	var np_key := "%s|%d|%d|%d" % [_speaker, int(roundf(box_w)), 1 if _compact else 0, 1 if vo_vis else 0]
	if np_key == _last_nameplate_key:
		return
	_last_nameplate_key = np_key
	if _speaker.is_empty():
		_speaker_label.clip_text = false
		_speaker_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		_speaker_label.custom_minimum_size.x = 0.0
		return
	var spk_sz := 21 if _compact else (22 if box_w < 600.0 else 25)
	_speaker_label.add_theme_font_size_override("font_size", spk_sz)
	var side_pad := 48.0 if box_w < 680.0 else 64.0
	var vo_reserve := 146.0 if vo_vis else 12.0
	# Account for speaker_banner_lacquer left ruby cap (72px) + right brass lance taper (90px) + waveform (38px).
	var max_label_w := maxf(108.0, box_w - side_pad - vo_reserve - 212.0)
	var fnt := _speaker_label.get_theme_font("font")
	var str_w := fnt.get_string_size(_speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, spk_sz).x if fnt != null else float(_speaker.length()) * float(spk_sz)
	if str_w > max_label_w:
		_speaker_label.clip_text = true
		_speaker_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_speaker_label.custom_minimum_size.x = max_label_w
	else:
		_speaker_label.clip_text = false
		_speaker_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		_speaker_label.custom_minimum_size.x = 0.0


func _update_footer() -> void:
	var total := _pages.size()
	_page_label.text = "%d / %d" % [_page_idx + 1, total] if total > 1 else ""
	_footer_row.visible = not _compact


func _mark_current_page_read(idx: int) -> void:
	if _ui != null and _ui.has_method("_mark_page_read"):
		_ui.call("_mark_page_read", idx)


func _start_blink() -> void:
	if not is_instance_valid(_next_indicator):
		return
	_next_indicator.set_animating(_motion and is_inside_tree())


func _stop_blink() -> void:
	if is_instance_valid(_next_indicator):
		_next_indicator.set_animating(false)


func _kill_tweens() -> void:
	if _type_tween != null and _type_tween.is_valid():
		_type_tween.kill()
	if _wait_tween != null and _wait_tween.is_valid():
		_wait_tween.kill()


func _stop_active_vo() -> void:
	if _ui == null:
		return
	var audio: Variant = _ui.get("_audio")
	if audio is Object and (audio as Object).has_method("stop_vo"):
		(audio as Object).call("stop_vo")


func _on_replay_vo() -> void:
	if _vo_id.is_empty() or _ui == null or DisplayServer.get_name() == "headless":
		return
	var audio: Variant = _ui.get("_audio")
	if audio is Object and (audio as Object).has_method("play_vo"):
		(audio as Object).call("play_vo", _vo_id)


func _on_box_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press_pos = mb.position
			elif mb.position.distance_to(_press_pos) < 18.0:
				advance_or_finish()
				accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_press_pos = st.position
		elif st.position.distance_to(_press_pos) < 24.0:
			advance_or_finish()
			accept_event()
