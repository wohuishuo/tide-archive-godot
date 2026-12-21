class_name CinemaDirector
extends Control
## Arthouse / cult-cinema directing engine (GL Compatibility safe).
## Provides:
##  1. Silent-era / Monogatari intertitle flash cards (play_intertitle)
##  2. Argento / Eggers / Kurosawa theatrical color-gel grading (set_color_gel)
##  3. Satoshi Kon match-cut double-exposure bleed (play_match_cut)
##  4. Unreliable-narrator / gaslight archive text helpers (resolve_unreliable_text, mutate_backlog_line)

signal intertitle_finished
signal match_cut_finished

const GRADE_SHADER_PATH := "res://art/cinema_grade.gdshader"
const DISPLAY_FONT_PATH := "res://art/display.otf"
const INTERFACE_FONT_PATH := "res://art/interface.otf"

const GEL_MODES := {
	"none": 0,
	"off": 0,
	"crimson_ritual": 1,
	"crimson": 1,
	"suspiria": 1,
	"abyss_emerald": 2,
	"emerald": 2,
	"lighthouse": 2,
	"carcosa_ochre": 3,
	"ochre": 3,
	"yellow": 3,
	"noir_mono": 4,
	"noir": 4,
	"mono": 4,
	"cold_fluorescent": 5,
	"fluorescent": 5,
	"cure": 5,
}

const UNRELIABLE_SAN_THRESHOLD := 45
const WHISPER_MUTATION_SAN := 35
const _FALLBACK_WHISPERS: PackedStringArray = [
	"（纸页边缘多出了一道你未曾写下的划痕。）",
	"（你总觉得这段记录刚才不是这样写的。）",
	"（墨迹比记忆里更深，像刚被人重新描过。）",
]

var test_instant_skip := false
var motion_enabled := true

var _gel_name := "none"
var _gel_strength := 0.0
var _gel_gen := 0
var _gel_rect: ColorRect
var _gel_mat: ShaderMaterial
var _gel_tween: Tween

var _match_gen := 0
var _match_root: Control
var _match_ghost: TextureRect
var _match_echo: TextureRect
var _match_tween: Tween

var _intertitle_gen := 0
var _intertitle_root: Control
var _intertitle_bg: ColorRect
var _intertitle_content: Control
var _intertitle_bar: ColorRect
var _intertitle_sub: Label
var _intertitle_head: Label
var _intertitle_rule_top: ColorRect
var _intertitle_rule_bot: ColorRect
var _intertitle_grain: ColorRect
var _intertitle_tween: Tween
var _intertitle_active := false
var _flicker_acc := 0.0

var _display_font: Font
var _interface_font: Font


func _init() -> void:
	name = "CinemaDirector"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(DISPLAY_FONT_PATH):
		_display_font = load(DISPLAY_FONT_PATH) as Font
	if ResourceLoader.exists(INTERFACE_FONT_PATH):
		_interface_font = load(INTERFACE_FONT_PATH) as Font
	_build_layers()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout_intertitle)
	_layout_intertitle()
	set_process(false)


func _exit_tree() -> void:
	clear_all_overlays(false, false)


func _process(delta: float) -> void:
	if not _intertitle_active or not motion_enabled:
		set_process(false)
		return
	_flicker_acc += delta
	if _flicker_acc >= 0.11:
		_flicker_acc = 0.0
		if _intertitle_head != null:
			_intertitle_head.self_modulate.a = randf_range(0.96, 1.0)
		if _intertitle_grain != null:
			_intertitle_grain.color.a = randf_range(0.02, 0.045)


func _on_intertitle_gui_input(event: InputEvent) -> void:
	if not _intertitle_active:
		return
	var tapped := (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if tapped:
		skip_intertitle()
		if _intertitle_root != null:
			_intertitle_root.accept_event()


func _layout_intertitle() -> void:
	if _intertitle_head == null or _intertitle_sub == null:
		return
	var w := size.x if size.x > 10.0 else 720.0
	var narrow := w < 600.0
	_intertitle_head.add_theme_font_size_override("font_size", 36 if narrow else 42)
	_intertitle_sub.add_theme_font_size_override("font_size", 17 if narrow else 19)


func _build_layers() -> void:
	# 1. Color-gel / Noir / Film-grain grading overlay (1 screen tap; hidden when idle)
	_gel_rect = ColorRect.new()
	_gel_rect.name = "ColorGelOverlay"
	_gel_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gel_rect.visible = false
	_gel_rect.color = Color.WHITE
	if ResourceLoader.exists(GRADE_SHADER_PATH):
		var sh := load(GRADE_SHADER_PATH) as Shader
		if sh != null:
			_gel_mat = ShaderMaterial.new()
			_gel_mat.shader = sh
			_gel_mat.set_shader_parameter("gel_mode", 0)
			_gel_mat.set_shader_parameter("strength", 0.0)
			_gel_rect.material = _gel_mat
	add_child(_gel_rect)

	# 2. Satoshi Kon double-exposure match-cut layer
	_match_root = Control.new()
	_match_root.name = "MatchCutLayer"
	_match_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_match_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_match_root.clip_contents = true
	_match_root.visible = false
	add_child(_match_root)

	_match_echo = TextureRect.new()
	_match_echo.name = "MatchCutCrimsonEcho"
	_match_echo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_match_echo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_match_echo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_match_echo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var echo_mat := CanvasItemMaterial.new()
	echo_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_match_echo.material = echo_mat
	_match_root.add_child(_match_echo)

	_match_ghost = TextureRect.new()
	_match_ghost.name = "MatchCutGhost"
	_match_ghost.set_anchors_preset(Control.PRESET_FULL_RECT)
	_match_ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_match_ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_match_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_match_root.add_child(_match_ghost)

	# 3. Silent-era / Monogatari intertitle matte card (dedicated z_index=18 above UI/CG/Cut-in, below modals; tap-to-skip)
	_intertitle_root = Control.new()
	_intertitle_root.name = "IntertitleCard"
	_intertitle_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intertitle_root.z_index = 18
	_intertitle_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intertitle_root.visible = false
	_intertitle_root.modulate.a = 1.0
	_intertitle_root.gui_input.connect(_on_intertitle_gui_input)
	add_child(_intertitle_root)

	_intertitle_bg = ColorRect.new()
	_intertitle_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intertitle_bg.color = Color("#060609")
	_intertitle_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intertitle_root.add_child(_intertitle_bg)

	_intertitle_grain = ColorRect.new()
	_intertitle_grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intertitle_grain.color = Color(0.92, 0.89, 0.82, 0.03)
	_intertitle_grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intertitle_bg.add_child(_intertitle_grain)

	_intertitle_content = Control.new()
	_intertitle_content.name = "IntertitleContent"
	_intertitle_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intertitle_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intertitle_root.add_child(_intertitle_content)

	# Subtle silent-cinema projection-frame hairlines
	_intertitle_rule_top = ColorRect.new()
	_intertitle_rule_top.anchor_left = 0.09
	_intertitle_rule_top.anchor_right = 0.91
	_intertitle_rule_top.anchor_top = 0.35
	_intertitle_rule_top.anchor_bottom = 0.35
	_intertitle_rule_top.offset_left = 0.0
	_intertitle_rule_top.offset_right = 0.0
	_intertitle_rule_top.offset_top = 0.0
	_intertitle_rule_top.offset_bottom = 1.5
	_intertitle_rule_top.color = Color(0.90, 0.87, 0.80, 0.30)
	_intertitle_rule_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intertitle_content.add_child(_intertitle_rule_top)

	_intertitle_rule_bot = ColorRect.new()
	_intertitle_rule_bot.anchor_left = 0.09
	_intertitle_rule_bot.anchor_right = 0.91
	_intertitle_rule_bot.anchor_top = 0.65
	_intertitle_rule_bot.anchor_bottom = 0.65
	_intertitle_rule_bot.offset_left = 0.0
	_intertitle_rule_bot.offset_right = 0.0
	_intertitle_rule_bot.offset_top = -1.5
	_intertitle_rule_bot.offset_bottom = 0.0
	_intertitle_rule_bot.color = Color(0.90, 0.87, 0.80, 0.30)
	_intertitle_rule_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intertitle_content.add_child(_intertitle_rule_bot)

	var center_box := HBoxContainer.new()
	center_box.anchor_left = 0.11
	center_box.anchor_right = 0.89
	center_box.anchor_top = 0.37
	center_box.anchor_bottom = 0.63
	center_box.offset_left = 0.0
	center_box.offset_right = 0.0
	center_box.offset_top = 0.0
	center_box.offset_bottom = 0.0
	center_box.add_theme_constant_override("separation", 22)
	center_box.alignment = BoxContainer.ALIGNMENT_CENTER
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intertitle_content.add_child(center_box)

	# Signature stark vertical crimson bar
	_intertitle_bar = ColorRect.new()
	_intertitle_bar.custom_minimum_size = Vector2(5, 118)
	_intertitle_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_intertitle_bar.color = Color("#c42236")
	_intertitle_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_box.add_child(_intertitle_bar)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 14)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_box.add_child(text_col)

	_intertitle_sub = Label.new()
	_intertitle_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_intertitle_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intertitle_sub.add_theme_font_size_override("font_size", 19)
	_intertitle_sub.add_theme_color_override("font_color", Color("#d2b06c"))
	if _interface_font != null:
		_intertitle_sub.add_theme_font_override("font", _interface_font)
	_intertitle_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_intertitle_sub)

	_intertitle_head = Label.new()
	_intertitle_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_intertitle_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intertitle_head.add_theme_font_size_override("font_size", 42)
	_intertitle_head.add_theme_color_override("font_color", Color("#f4f0e8"))
	if _display_font != null:
		_intertitle_head.add_theme_font_override("font", _display_font)
	_intertitle_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_intertitle_head)


func set_color_gel(gel_name: String, strength: float = 0.38, transition_dur: float = 0.35) -> void:
	var key := gel_name.strip_edges().to_lower()
	var mode_id := int(GEL_MODES.get(key, 0))
	var target_strength := 0.0 if mode_id == 0 else clampf(strength, 0.0, 1.0)
	_gel_name = key if GEL_MODES.has(key) else "none"
	_gel_gen += 1
	var gen := _gel_gen

	if _gel_tween != null and _gel_tween.is_valid():
		_gel_tween.kill()
		_gel_tween = null

	if _gel_mat == null:
		_gel_strength = target_strength
		if _gel_rect != null:
			_gel_rect.visible = false
		return

	if mode_id != 0:
		_gel_mat.set_shader_parameter("gel_mode", mode_id)
		_gel_rect.visible = true

	var instant := transition_dur <= 0.0 or not motion_enabled or DisplayServer.get_name() == "headless" or test_instant_skip or not is_inside_tree()
	if instant:
		_gel_strength = target_strength
		_gel_mat.set_shader_parameter("strength", target_strength)
		if target_strength <= 0.001:
			_gel_mat.set_shader_parameter("gel_mode", 0)
			_gel_rect.visible = false
		return

	if is_equal_approx(_gel_strength, target_strength) and ((target_strength > 0.001 and _gel_rect.visible) or (target_strength <= 0.001 and not _gel_rect.visible)):
		return

	var start_val := _gel_strength
	_gel_tween = create_tween()
	_gel_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_gel_tween.tween_method(_apply_gel_strength.bind(gen), start_val, target_strength, transition_dur)
	if target_strength <= 0.001:
		_gel_tween.tween_callback(_on_gel_fade_done.bind(gen))


func _apply_gel_strength(v: float, gen: int) -> void:
	if gen != _gel_gen or _gel_mat == null:
		return
	_gel_strength = v
	_gel_mat.set_shader_parameter("strength", v)


func _on_gel_fade_done(gen: int) -> void:
	if gen != _gel_gen:
		return
	if _gel_mat != null:
		_gel_mat.set_shader_parameter("gel_mode", 0)
		_gel_mat.set_shader_parameter("strength", 0.0)
	if _gel_rect != null:
		_gel_rect.visible = false
	_gel_strength = 0.0


func get_color_gel() -> String:
	return _gel_name


func get_gel_strength() -> float:
	return _gel_strength


func is_intertitle_active() -> bool:
	return _intertitle_active


func has_active_overlay() -> bool:
	return _intertitle_active or (is_instance_valid(_match_root) and _match_root.visible)


func clear_all_overlays(reset_gel: bool = true, emit_signals: bool = false) -> void:
	clear_intertitle(emit_signals)
	clear_match_cut(emit_signals)
	if reset_gel:
		_gel_gen += 1
		if _gel_tween != null and _gel_tween.is_valid():
			_gel_tween.kill()
		_gel_tween = null
		_gel_name = "none"
		_gel_strength = 0.0
		if _gel_mat != null:
			_gel_mat.set_shader_parameter("gel_mode", 0)
			_gel_mat.set_shader_parameter("strength", 0.0)
		if _gel_rect != null:
			_gel_rect.visible = false


func clear_transient_overlays(emit_signals: bool = false) -> void:
	clear_intertitle(emit_signals)
	clear_match_cut(emit_signals)


func clear_intertitle(emit_signals: bool = false) -> void:
	var was_active := _intertitle_active
	_intertitle_gen += 1
	if _intertitle_tween != null and _intertitle_tween.is_valid():
		_intertitle_tween.kill()
	_intertitle_tween = null
	_intertitle_active = false
	_flicker_acc = 0.0
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _intertitle_root != null:
		_intertitle_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_intertitle_root.visible = false
		_intertitle_root.modulate.a = 1.0
	if _intertitle_bg != null:
		_intertitle_bg.modulate.a = 1.0
	if _intertitle_content != null:
		_intertitle_content.modulate.a = 1.0
	if _intertitle_head != null:
		_intertitle_head.self_modulate.a = 1.0
	if _intertitle_grain != null:
		_intertitle_grain.color.a = 0.03
	if emit_signals and was_active:
		intertitle_finished.emit()


func clear_match_cut(emit_signals: bool = false) -> void:
	var was_active := is_instance_valid(_match_root) and _match_root.visible
	_match_gen += 1
	if _match_tween != null and _match_tween.is_valid():
		_match_tween.kill()
	_match_tween = null
	if _match_root != null:
		_match_root.visible = false
	if _match_ghost != null:
		_match_ghost.texture = null
		_match_ghost.scale = Vector2.ONE
		_match_ghost.position = Vector2.ZERO
	if _match_echo != null:
		_match_echo.texture = null
		_match_echo.scale = Vector2.ONE
		_match_echo.position = Vector2.ZERO
	if emit_signals and was_active:
		match_cut_finished.emit()


func play_intertitle(headline: String, sub_label: String = "", duration: float = 0.95) -> void:
	var clean_head := headline.strip_edges()
	clear_intertitle(false)
	if clean_head.is_empty():
		intertitle_finished.emit()
		return
	if DisplayServer.get_name() == "headless" or test_instant_skip or not is_inside_tree():
		intertitle_finished.emit()
		return

	# Ensure hidden match-cut doesn't waste GPU draw behind opaque matte card.
	clear_match_cut(false)
	_layout_intertitle()
	_populate_intertitle(clean_head, sub_label)
	_intertitle_root.visible = true
	_intertitle_root.modulate.a = 1.0
	_intertitle_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_intertitle_bg.modulate.a = 1.0 if not motion_enabled else 0.0
	_intertitle_content.modulate.a = 1.0 if not motion_enabled else 0.0
	_intertitle_head.self_modulate.a = 1.0
	_intertitle_active = true
	_intertitle_gen += 1
	var gen := _intertitle_gen
	set_process(motion_enabled)

	var total := maxf(0.42, duration)
	if not motion_enabled:
		_intertitle_tween = create_tween()
		_intertitle_tween.tween_interval(minf(0.85, total))
		_intertitle_tween.tween_callback(_on_intertitle_done.bind(gen))
		return

	# Fade solid #060609 backing FIRST (0.05s), fade typography ONLY while backing is 100% opaque,
	# then fade typography OUT before fading backing OUT -> ZERO frames of bleeding double-text!
	var bg_in := 0.05
	var text_in := minf(0.12, total * 0.16)
	var text_out := minf(0.12, total * 0.16)
	var bg_out := minf(0.14, total * 0.18)
	var hold := maxf(0.14, total - bg_in - text_in - text_out - bg_out)

	_intertitle_tween = create_tween()
	_intertitle_tween.tween_property(_intertitle_bg, "modulate:a", 1.0, bg_in).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intertitle_tween.tween_property(_intertitle_content, "modulate:a", 1.0, text_in).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intertitle_tween.tween_interval(hold)
	_intertitle_tween.tween_property(_intertitle_content, "modulate:a", 0.0, text_out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_intertitle_tween.tween_property(_intertitle_bg, "modulate:a", 0.0, bg_out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_intertitle_tween.tween_callback(_on_intertitle_done.bind(gen))


func show_intertitle_static(headline: String, sub_label: String = "") -> void:
	## Deterministic static hold helper for screenshot / showcase capture.
	clear_intertitle(false)
	clear_match_cut(false)
	_layout_intertitle()
	_populate_intertitle(headline.strip_edges(), sub_label)
	_intertitle_root.visible = true
	_intertitle_root.modulate.a = 1.0
	_intertitle_bg.modulate.a = 1.0
	_intertitle_content.modulate.a = 1.0
	_intertitle_head.self_modulate.a = 1.0
	_intertitle_active = true
	_intertitle_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func skip_intertitle() -> void:
	clear_intertitle(true)


func _on_intertitle_done(gen: int) -> void:
	if gen != _intertitle_gen:
		return
	clear_intertitle(true)


func _populate_intertitle(headline: String, sub_label: String) -> void:
	# Wide-track characters slightly with thin hair spaces for stark serif drama
	_intertitle_head.text = _wide_track(headline)
	var clean_sub := sub_label.strip_edges()
	_intertitle_sub.visible = not clean_sub.is_empty()
	_intertitle_sub.text = _wide_track(clean_sub.to_upper())


func play_match_cut(ghost_tex: Texture2D, duration: float = 0.45, tint: Color = Color(0.95, 0.92, 0.88, 1.0)) -> void:
	clear_match_cut(false)
	if ghost_tex == null or not motion_enabled or DisplayServer.get_name() == "headless" or test_instant_skip or not is_inside_tree():
		match_cut_finished.emit()
		return

	_match_gen += 1
	var gen := _match_gen
	_match_ghost.texture = ghost_tex
	_match_echo.texture = ghost_tex
	_match_ghost.modulate = Color(tint.r, tint.g, tint.b, 0.62)
	_match_echo.modulate = Color(0.88, 0.16, 0.24, 0.26)
	_match_ghost.pivot_offset = size * 0.5
	_match_echo.pivot_offset = size * 0.5
	_match_ghost.scale = Vector2(1.045, 1.045)
	_match_echo.scale = Vector2(1.07, 1.07)
	_match_ghost.position = Vector2(14.0, -4.0)
	_match_echo.position = Vector2(-18.0, 5.0)
	_match_root.visible = true

	var dur := maxf(0.18, duration)
	_match_tween = create_tween().set_parallel(true)
	_match_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_match_tween.tween_property(_match_ghost, "modulate:a", 0.0, dur)
	_match_tween.tween_property(_match_echo, "modulate:a", 0.0, dur * 0.85)
	_match_tween.tween_property(_match_ghost, "scale", Vector2.ONE, dur)
	_match_tween.tween_property(_match_echo, "scale", Vector2(1.02, 1.02), dur)
	_match_tween.tween_property(_match_ghost, "position", Vector2.ZERO, dur)
	_match_tween.tween_property(_match_echo, "position", Vector2.ZERO, dur)
	_match_tween.chain().tween_callback(_on_match_cut_done.bind(gen))


func _on_match_cut_done(gen: int) -> void:
	if gen != _match_gen:
		return
	clear_match_cut(true)


func show_match_cut_preview(ghost_tex: Texture2D, alpha: float = 0.48, echo_alpha: float = 0.24) -> void:
	## Deterministic double-exposure hold helper for screenshot / showcase capture.
	clear_match_cut(false)
	if ghost_tex == null:
		return
	_match_ghost.texture = ghost_tex
	_match_echo.texture = ghost_tex
	_match_ghost.pivot_offset = size * 0.5
	_match_echo.pivot_offset = size * 0.5
	_match_ghost.scale = Vector2(1.03, 1.03)
	_match_echo.scale = Vector2(1.06, 1.06)
	_match_ghost.position = Vector2(12.0, -3.0)
	_match_echo.position = Vector2(-18.0, 4.0)
	_match_ghost.modulate = Color(0.96, 0.93, 0.88, clampf(alpha, 0.0, 1.0))
	_match_echo.modulate = Color(0.90, 0.16, 0.26, clampf(echo_alpha, 0.0, 1.0))
	_match_root.visible = true


func apply_scene_cue(cue: Dictionary, prev_tex: Texture2D = null) -> void:
	if cue.is_empty():
		clear_transient_overlays(false)
		set_color_gel("none", 0.0, 0.2)
		return
	if cue.has("color_gel"):
		var gel_id := str(cue.get("color_gel", "none"))
		var gel_str := float(cue.get("gel_strength", 0.38))
		set_color_gel(gel_id, gel_str)
	else:
		set_color_gel("none", 0.0, 0.2)
	var inter := str(cue.get("intertitle", "")).strip_edges()
	if not inter.is_empty():
		var sub := str(cue.get("intertitle_sub", cue.get("act_label", "")))
		var dur := float(cue.get("duration", 0.95))
		play_intertitle(inter, sub, dur)
	else:
		clear_intertitle(false)
		if bool(cue.get("match_cut", false)) and prev_tex != null:
			play_match_cut(prev_tex)
		else:
			clear_match_cut(false)


static func resolve_unreliable_text(scene: Dictionary, san: int, default_text: String = "") -> String:
	var base_text := default_text if not default_text.is_empty() else str(scene.get("text", ""))
	if san >= UNRELIABLE_SAN_THRESHOLD:
		return base_text

	var out := base_text
	if scene.has("low_san_alt"):
		var alt: Variant = scene["low_san_alt"]
		if alt is String:
			var alt_str := str(alt).strip_edges()
			if not alt_str.is_empty():
				out = alt_str
		elif alt is Dictionary:
			var alt_d: Dictionary = alt
			var thresh := int(alt_d.get("threshold", UNRELIABLE_SAN_THRESHOLD))
			if san < thresh:
				var alt_txt := str(alt_d.get("text", "")).strip_edges()
				if not alt_txt.is_empty():
					if bool(alt_d.get("replace", true)):
						out = alt_txt
					else:
						out = out + "\n\n" + alt_txt

	var whisper := str(scene.get("unreliable_whisper", "")).strip_edges()
	if not whisper.is_empty() and san < UNRELIABLE_SAN_THRESHOLD:
		out = out + "\n\n" + whisper
	return out


static func mutate_backlog_line(entry: Dictionary, san: int) -> String:
	var base_line := str(entry.get("text", entry.get("line", "")))
	if san >= UNRELIABLE_SAN_THRESHOLD:
		return base_line

	var alt := str(entry.get("low_san_alt", "")).strip_edges()
	if not alt.is_empty():
		return alt
	var whisper := str(entry.get("unreliable_whisper", "")).strip_edges()
	if not whisper.is_empty():
		return "%s\n%s" % [base_line, whisper]

	# Restrained gaslight mutation only when SAN drops severely (< 35)
	if san < WHISPER_MUTATION_SAN and not base_line.is_empty():
		var idx := absi(base_line.hash()) % _FALLBACK_WHISPERS.size()
		if idx == 0 or san < 20:
			return "%s %s" % [base_line.strip_edges(), _FALLBACK_WHISPERS[idx]]
	return base_line


static func _wide_track(text: String) -> String:
	if text.is_empty():
		return ""
	# Insert subtle hair-space tracking between CJK/ASCII glyphs for editorial serif poise
	var out := ""
	for i in text.length():
		var ch := text[i]
		out += ch
		if i + 1 < text.length() and ch != " " and ch != "\n" and text[i + 1] != " " and text[i + 1] != "\n":
			out += "\u200A"
	return out


func _kill_tweens() -> void:
	_gel_gen += 1
	_match_gen += 1
	_intertitle_gen += 1
	for tw: Tween in [_gel_tween, _match_tween, _intertitle_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	_gel_tween = null
	_match_tween = null
	_intertitle_tween = null
