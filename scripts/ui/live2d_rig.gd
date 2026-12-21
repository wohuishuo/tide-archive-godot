class_name Live2DRig
extends TextureRect
## VTuber-grade GPU Live2D 2.5D character rig for pure 2D anime standing sprites & Mythos monsters.
## Reads per-character anchors from res://art/maps/rig_anchors.json (left_eye, right_eye, mouth,
## head_center, neck_y, shoulder_y) and packed rembg cutout/normal/depth from res://art/maps/<id>_dn.png.
## Drives anime upper-eyelid blink sweep, iris gaze tracking, VO mouth lip-sync aperture,
## neck-pivot head roll/parallax, hair-strand pendulum physics, chest breathing, and 6 anime expressions.

const LIVE2D_SHADER := preload("res://art/live2d_portrait.gdshader")
const PUPPET_COMPOSITE_SHADER := preload("res://art/live2d_composite.gdshader")
const RIG_ANCHORS_PATH := "res://art/maps/rig_anchors.json"

const MOOD_RIMS := {
	"lantern": Color(0.95, 0.68, 0.34, 1.0),
	"amber": Color(0.95, 0.68, 0.34, 1.0),
	"warm": Color(0.94, 0.66, 0.34, 1.0),
	"danger": Color(0.88, 0.22, 0.26, 1.0),
	"crimson": Color(0.88, 0.22, 0.26, 1.0),
	"combat": Color(0.90, 0.20, 0.24, 1.0),
	"abyss": Color(0.28, 0.72, 0.78, 1.0),
	"teal": Color(0.28, 0.72, 0.78, 1.0),
	"fog": Color(0.46, 0.74, 0.76, 1.0),
	"rain": Color(0.44, 0.68, 0.80, 1.0),
	"eldritch": Color(0.88, 0.74, 0.36, 1.0),
	"gold": Color(0.88, 0.74, 0.36, 1.0),
	"occult": Color(0.76, 0.54, 0.92, 1.0),
	"neutral": Color(0.82, 0.78, 0.70, 1.0),
}

const EXPRESSION_PRESETS := {
	"neutral": {
		"breath_speed": 1.0,
		"breath_amp": 0.55,
		"posture": 0.0,
		"eye_glow": 0.0,
		"eye_sparkle": 0.15,
		"blush": 0.0,
		"brow_shadow": 0.0,
		"gloom": 0.0,
		"iris_glint": 0.0,
		"brow_dip": 0.0,
		"head_roll": 0.0,
		"tremor": 0.0,
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"contrast": 1.0,
		"sat": 1.0,
		"vignette": 0.0,
		"tilt_bias": Vector2.ZERO,
		"rim_boost": 0.0,
		"blink_min": 2.8,
		"blink_max": 5.2,
		"chroma_base": 0.0,
	},
	"tense": {
		"breath_speed": 1.38,
		"breath_amp": 0.68,
		"posture": 0.18,
		"eye_glow": 0.14,
		"eye_sparkle": 0.24,
		"blush": 0.0,
		"brow_shadow": 0.30,
		"gloom": 0.32,
		"iris_glint": -0.20,
		"brow_dip": -0.46,
		"head_roll": -0.025,
		"tremor": 0.12,
		"tint": Color(0.97, 0.98, 1.02, 1.0),
		"contrast": 1.08,
		"sat": 0.94,
		"vignette": 0.12,
		"tilt_bias": Vector2(0.0, -0.06),
		"rim_boost": 0.14,
		"blink_min": 2.0,
		"blink_max": 3.8,
		"chroma_base": 0.0,
	},
	"shock": {
		"breath_speed": 1.85,
		"breath_amp": 0.85,
		"posture": -0.26,
		"eye_glow": 0.28,
		"eye_sparkle": 0.0,
		"blush": 0.0,
		"brow_shadow": 0.26,
		"gloom": 0.18,
		"iris_glint": 0.82,
		"brow_dip": 0.90,
		"head_roll": 0.035,
		"tremor": 0.44,
		"tint": Color(0.94, 0.98, 1.05, 1.0),
		"contrast": 1.15,
		"sat": 0.85,
		"vignette": 0.22,
		"tilt_bias": Vector2(0.0, -0.14),
		"rim_boost": 0.24,
		"blink_min": 4.2,
		"blink_max": 6.8,
		"chroma_base": 0.08,
	},
	"smirk": {
		"breath_speed": 0.88,
		"breath_amp": 0.48,
		"posture": 0.14,
		"eye_glow": 0.18,
		"eye_sparkle": 0.52,
		"blush": 0.42,
		"brow_shadow": 0.0,
		"gloom": 0.0,
		"iris_glint": 0.68,
		"brow_dip": 0.18,
		"head_roll": 0.055,
		"tremor": 0.0,
		"tint": Color(1.03, 0.99, 0.95, 1.0),
		"contrast": 1.05,
		"sat": 1.06,
		"vignette": 0.02,
		"tilt_bias": Vector2(0.20, -0.04),
		"rim_boost": 0.12,
		"blink_min": 3.4,
		"blink_max": 6.0,
		"chroma_base": 0.0,
	},
	"mad": {
		"breath_speed": 2.05,
		"breath_amp": 0.92,
		"posture": 0.26,
		"eye_glow": 0.38,
		"eye_sparkle": 0.35,
		"blush": 0.03,
		"brow_shadow": 0.52,
		"gloom": 0.62,
		"iris_glint": -0.78,
		"brow_dip": -0.72,
		"head_roll": -0.068,
		"tremor": 0.38,
		"tint": Color(0.94, 0.94, 0.99, 1.0),
		"contrast": 1.13,
		"sat": 0.83,
		"vignette": 0.36,
		"tilt_bias": Vector2(-0.14, 0.10),
		"rim_boost": 0.28,
		"blink_min": 1.4,
		"blink_max": 5.5,
		"chroma_base": 0.24,
	},
	"whisper": {
		"breath_speed": 0.72,
		"breath_amp": 0.38,
		"posture": -0.20,
		"eye_glow": 0.05,
		"eye_sparkle": 0.22,
		"blush": 0.42,
		"brow_shadow": 0.14,
		"gloom": 0.08,
		"iris_glint": 0.24,
		"brow_dip": 0.18,
		"head_roll": 0.042,
		"tremor": 0.04,
		"tint": Color(0.94, 0.96, 1.00, 1.0),
		"contrast": 1.04,
		"sat": 0.90,
		"vignette": 0.26,
		"tilt_bias": Vector2(0.08, 0.14),
		"rim_boost": -0.08,
		"blink_min": 3.8,
		"blink_max": 6.4,
		"chroma_base": 0.0,
	},
}

const EXPRESSION_ALIASES := {
	"calm": "neutral",
	"normal": "neutral",
	"default": "neutral",
	"serious": "tense",
	"angry": "tense",
	"alert": "tense",
	"suspicious": "tense",
	"fear": "shock",
	"afraid": "shock",
	"surprised": "shock",
	"panic": "shock",
	"smile": "smirk",
	"confident": "smirk",
	"sly": "smirk",
	"blush": "whisper",
	"insane": "mad",
	"crazy": "mad",
	"eldritch": "mad",
	"corrupted": "mad",
	"quiet": "whisper",
	"sad": "whisper",
	"secret": "whisper",
	"hush": "whisper",
}

const MAX_AUX_CACHE := 8
static var _rig_anchors_loaded := false
static var _rig_anchors_db: Dictionary = {}
static var _aux_tex_cache: Dictionary = {}
static var _aux_tex_lru: Array[String] = []

var _ui: Object
var _audio_source: Object
var _mat: ShaderMaterial
var _puppet_mat: ShaderMaterial
var _puppet: Live2DPuppet
var _using_puppet: bool = false
var _source_tex: Texture2D
var _char_id: String = ""
var _quality: String = "high"
var _motion: bool = true
var _monster_mode: bool = false

# Per-character VTuber anchors (normalized UV [0, 1])
var _left_eye: Vector2 = Vector2(0.415, 0.255)
var _right_eye: Vector2 = Vector2(0.585, 0.255)
var _eye_size: Vector2 = Vector2(0.056, 0.036)
var _mouth_pos: Vector2 = Vector2(0.50, 0.345)
var _mouth_size: Vector2 = Vector2(0.038, 0.022)
var _head_center: Vector2 = Vector2(0.50, 0.255)
var _neck_y: float = 0.40
var _shoulder_y: float = 0.46

# Expression & smooth state interpolation
var _expression: String = "neutral"
var _cur_breath_amp: float = 0.55
var _cur_posture: float = 0.0
var _cur_eye_glow: float = 0.0
var _cur_eye_sparkle: float = 0.15
var _cur_blush: float = 0.08
var _cur_brow_shadow: float = 0.0
var _cur_gloom: float = 0.0
var _cur_iris_glint: float = 0.0
var _cur_brow_dip: float = 0.0
var _wound_level: float = 0.0
var _cur_head_roll: float = 0.0
var _cur_tremor: float = 0.0
var _cur_contrast: float = 1.0
var _cur_sat: float = 1.0
var _cur_vignette: float = 0.0
var _cur_expr_tint: Color = Color.WHITE
var _cur_tilt_bias: Vector2 = Vector2.ZERO
var _cur_rim_boost: float = 0.0

# Breathing & ambient time
var _breath_time: float = 0.0
var _sway_time: float = 0.0
var _phase_seed: float = 0.0

# Pointer / touch 2.5D head parallax tilt & iris gaze tracking (damped springs)
var _pointer_target: Vector2 = Vector2.ZERO
var _pointer_idle_sec: float = 10.0
var _tilt_cur: Vector2 = Vector2.ZERO
var _tilt_vel: Vector2 = Vector2.ZERO
var _gaze_bias: Vector2 = Vector2.ZERO
var _gaze_cur: Vector2 = Vector2.ZERO

# Secondary hair / coat pendulum spring physics
var _sway_pos: Vector2 = Vector2.ZERO
var _sway_vel: Vector2 = Vector2.ZERO

# Natural double-blink cadence
var _blink_timer: float = 3.0
var _blink_phase: float = -1.0 # < 0 means eyes open
var _blink_double: bool = false
var _blink_val: float = 0.0

# Speaking lip-sync / VO amplitude
var _speaking_active: bool = false
var _manual_speak_amp: float = -1.0
var _speak_cur: float = 0.0
var _speak_clock: float = 0.0

# Rim light, dim, base tint & impact effects
var _rim_target_color: Color = Color(0.95, 0.68, 0.34, 1.0)
var _rim_cur_color: Color = Color(0.95, 0.68, 0.34, 1.0)
var _rim_base_strength: float = 0.42
var _rim_side: float = 0.65
var _dim_target: float = 0.0
var _dim_cur: float = 0.0
var _base_tint: Color = Color.WHITE

var _chroma_burst: float = 0.0
var _aura_target: float = 0.0
var _aura_cur: float = 0.0
var _medium_accum: float = 0.0
var _monster_tween: Tween

# Atmospheric dark-scene lighting & micro-anim state (live2d_composite.gdshader)
var _ambient_color: Color = Color(0.62, 0.72, 0.84, 1.0)
var _ambient_strength: float = 0.34
var _rim_dir: Vector2 = Vector2(-0.72, -0.58)
var _ground_fog_color: Color = Color(0.10, 0.18, 0.24, 1.0)
var _ground_fog_start: float = 0.74
var _san_glitch: float = 0.0
var _glasses_pinch_enabled: bool = true
var _blink_override: float = -1.0
var _mouth_override: float = -1.0

# Cached calibrated landmark boxes (UV 0..1)
var _eye_l_box: Vector4 = Vector4(0.424, 0.218, 0.480, 0.242)
var _eye_r_box: Vector4 = Vector4(0.518, 0.218, 0.574, 0.242)
var _mouth_box: Vector4 = Vector4(0.478, 0.278, 0.522, 0.290)
var _face_center_uv: Vector2 = Vector2(0.50, 0.248)
var _skin_color: Vector3 = Vector3(0.92, 0.84, 0.80)
var _lash_color: Vector3 = Vector3(0.16, 0.13, 0.14)
var _has_glasses: bool = false
var _has_mask: bool = false
var _has_beard: bool = false
var _static_uniforms_dirty: bool = true


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_seed = randf_range(0.0, TAU)
	_blink_timer = randf_range(2.0, 4.4)
	_ensure_material()


func _ready() -> void:
	_ensure_material()
	if not visibility_changed.is_connected(_sync_process_state):
		visibility_changed.connect(_sync_process_state)
	_apply_all_uniforms()
	_sync_process_state()


func _exit_tree() -> void:
	_kill_monster_tween()
	if is_instance_valid(_puppet):
		_puppet.set_viewport_active(false)
		_puppet.clear(true)


static func clear_static_caches() -> void:
	_aux_tex_cache.clear()
	_aux_tex_lru.clear()
	_rig_anchors_loaded = false
	_rig_anchors_db.clear()


static func reload_rig_anchors() -> void:
	_rig_anchors_loaded = false
	_rig_anchors_db.clear()
	_ensure_rig_anchors_loaded()


static func _ensure_rig_anchors_loaded() -> void:
	if _rig_anchors_loaded:
		return
	_rig_anchors_loaded = true
	if not FileAccess.file_exists(RIG_ANCHORS_PATH):
		return
	var raw := FileAccess.get_file_as_string(RIG_ANCHORS_PATH)
	if raw.is_empty():
		return
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		var root_dict := parsed as Dictionary
		if root_dict.has("characters") and root_dict["characters"] is Dictionary:
			_rig_anchors_db = (root_dict["characters"] as Dictionary).duplicate(true)
		else:
			_rig_anchors_db = root_dict.duplicate(true)


func setup(ui: Object = null) -> void:
	_ui = ui
	_ensure_material()
	if _ui != null:
		var a: Variant = _ui.get("_audio")
		if a is Object:
			_audio_source = a as Object
	_sync_process_state()


func set_portrait(tex: Texture2D, char_id: String = "") -> void:
	_ensure_material()
	_source_tex = tex
	_char_id = char_id
	_phase_seed = float(abs(char_id.hash()) % 628) * 0.01 if not char_id.is_empty() else randf_range(0.0, TAU)
	_try_apply_rig_anchors(char_id)
	_has_glasses = false
	_has_mask = false
	_has_beard = false
	_static_uniforms_dirty = true

	# Prefer native Godot Skeleton2D + Polygon2D multi-part Live2DPuppet when art/puppets/<id>_puppet.json exists!
	var resolved_pid := ""
	if not _monster_mode and _quality != "low" and DisplayServer.get_name() != "headless" and not char_id.is_empty():
		resolved_pid = Live2DPuppet._resolve_puppet_id(char_id)
	if not resolved_pid.is_empty():
		if not is_instance_valid(_puppet):
			_puppet = Live2DPuppet.new()
			_puppet.name = "Live2DPuppet"
			add_child(_puppet)
		if _puppet.get_puppet_id() == resolved_pid and _puppet.is_loaded():
			_using_puppet = true
		else:
			_using_puppet = _puppet.load_puppet(resolved_pid)
		if _using_puppet:
			_ensure_puppet_material()
			_apply_puppet_landmarks(_puppet.get_landmarks())
			_static_uniforms_dirty = true
			material = _puppet_mat
			texture = _puppet.get_viewport_texture()
			_puppet.set_viewport_active(visible)
			_puppet.step(0.016, 0.0, 0.0, 0.0, 0.5, 0.0, Vector2.ZERO, 0.0, 0.0, _expression, _quality)
			_apply_all_uniforms()
			_sync_process_state()
			return

	# Clean fallback to single-layer live2d_portrait.gdshader (used by Mythos monsters & non-puppet NPCs).
	_teardown_puppet()
	_using_puppet = false
	material = _mat
	texture = tex
	_try_bind_auxiliary_maps(char_id)
	_apply_all_uniforms()
	_sync_process_state()


func is_using_puppet() -> bool:
	return _using_puppet and is_instance_valid(_puppet) and _puppet.is_loaded()


func get_puppet() -> Live2DPuppet:
	return _puppet if is_instance_valid(_puppet) else null


func get_puppet_stats() -> Dictionary:
	if is_using_puppet():
		return _puppet.get_stats()
	return {"id": _char_id, "bones": 0, "parts": 0, "triangles": 0, "loaded": false}


func _teardown_puppet() -> void:
	_using_puppet = false
	if is_instance_valid(_puppet):
		_puppet.set_viewport_active(false)
		_puppet.clear(true)
		_puppet.queue_free()
	_puppet = null


func set_rig_anchors(anchors: Dictionary) -> void:
	_ensure_material()
	if anchors.is_empty():
		_reset_default_anchors()
	else:
		_left_eye = _parse_vec2(anchors.get("left_eye"), Vector2(0.415, 0.255))
		_right_eye = _parse_vec2(anchors.get("right_eye"), Vector2(0.585, 0.255))
		if _left_eye.x > _right_eye.x:
			var tmp := _left_eye
			_left_eye = _right_eye
			_right_eye = tmp
		var iod := maxf(0.08, _right_eye.x - _left_eye.x)
		var def_eye_sz := Vector2(clampf(iod * 0.34, 0.036, 0.088), clampf(iod * 0.22, 0.022, 0.056))
		if anchors.has("eye_size"):
			_eye_size = _parse_vec2(anchors.get("eye_size"), def_eye_sz)
		elif anchors.has("eye_radius"):
			var er: Variant = anchors.get("eye_radius")
			if er is float or er is int:
				_eye_size = Vector2(float(er), float(er) * 0.65)
			else:
				_eye_size = _parse_vec2(er, def_eye_sz)
		else:
			_eye_size = def_eye_sz

		var eye_mid := (_left_eye + _right_eye) * 0.5
		_head_center = _parse_vec2(anchors.get("head_center"), eye_mid)
		_mouth_pos = _parse_vec2(anchors.get("mouth", anchors.get("mouth_pos")), Vector2(eye_mid.x, clampf(eye_mid.y + iod * 0.54, 0.20, 0.65)))
		var def_mouth_sz := Vector2(clampf(iod * 0.24, 0.022, 0.055), clampf(iod * 0.14, 0.013, 0.034))
		if anchors.has("mouth_size"):
			_mouth_size = _parse_vec2(anchors.get("mouth_size"), def_mouth_sz)
		elif anchors.has("mouth_radius"):
			var mr: Variant = anchors.get("mouth_radius")
			if mr is float or mr is int:
				_mouth_size = Vector2(float(mr), float(mr) * 0.62)
			else:
				_mouth_size = _parse_vec2(mr, def_mouth_sz)
		else:
			_mouth_size = def_mouth_sz
		_neck_y = clampf(float(anchors.get("neck_y", _mouth_pos.y + 0.055)), 0.15, 0.70)
		_shoulder_y = clampf(float(anchors.get("shoulder_y", _neck_y + 0.065)), 0.20, 0.80)
	_upload_anchor_uniforms()


func set_gaze_bias(norm_dir: Vector2) -> void:
	_gaze_bias = Vector2(clampf(norm_dir.x, -1.0, 1.0), clampf(norm_dir.y, -1.0, 1.0))


func set_aux_map(aux_tex: Texture2D) -> void:
	_ensure_material()
	if aux_tex != null:
		_mat.set_shader_parameter("aux_map", aux_tex)
		_mat.set_shader_parameter("has_aux_map", 1.0)
	else:
		_mat.set_shader_parameter("aux_map", null)
		_mat.set_shader_parameter("has_aux_map", 0.0)


func clear_portrait() -> void:
	_kill_monster_tween()
	_teardown_puppet()
	_source_tex = null
	texture = null
	material = _mat
	_char_id = ""
	_speaking_active = false
	_manual_speak_amp = -1.0
	_speak_cur = 0.0
	_monster_mode = false
	_aura_target = 0.0
	_aura_cur = 0.0
	_chroma_burst = 0.0
	_sway_pos = Vector2.ZERO
	_sway_vel = Vector2.ZERO
	_tilt_cur = Vector2.ZERO
	_tilt_vel = Vector2.ZERO
	_gaze_bias = Vector2.ZERO
	_gaze_cur = Vector2.ZERO
	visible = false
	_sync_process_state()


func set_expression(expr: String, immediate: bool = false) -> void:
	_ensure_material()
	var norm := normalize_expression(expr)
	var changed := norm != _expression
	_expression = norm
	var p: Dictionary = EXPRESSION_PRESETS[_expression]

	if immediate or not _motion or _quality == "low":
		_cur_breath_amp = float(p["breath_amp"])
		_cur_posture = float(p["posture"])
		_cur_eye_glow = float(p["eye_glow"])
		_cur_eye_sparkle = float(p["eye_sparkle"])
		_cur_blush = float(p["blush"])
		_cur_brow_shadow = float(p["brow_shadow"])
		_cur_gloom = float(p.get("gloom", 0.0))
		_cur_iris_glint = float(p.get("iris_glint", 0.0))
		_cur_brow_dip = float(p.get("brow_dip", 0.0))
		_cur_head_roll = float(p["head_roll"])
		_cur_tremor = float(p["tremor"])
		_cur_contrast = float(p["contrast"])
		_cur_sat = float(p["sat"])
		_cur_vignette = float(p["vignette"])
		_cur_expr_tint = p["tint"] as Color
		_cur_tilt_bias = p["tilt_bias"] as Vector2
		_cur_rim_boost = float(p["rim_boost"])
		_apply_all_uniforms()
	elif changed:
		if _expression == "shock":
			apply_impulse(Vector2(randf_range(-0.65, 0.65), -0.85))
			_chroma_burst = maxf(_chroma_burst, 0.42)
			_blink_phase = -1.0
			_blink_val = 0.0
			_blink_timer = randf_range(3.8, 5.5)
		elif _expression == "mad":
			apply_impulse(Vector2(0.55, 0.35))
			_chroma_burst = maxf(_chroma_burst, 0.30)
		elif _expression == "tense":
			apply_impulse(Vector2(0.25, -0.25))
		elif _expression == "smirk":
			apply_impulse(Vector2(-0.22, 0.12))
	_sync_process_state()


func get_expression() -> String:
	return _expression


func set_speaking_pulse(active: bool, amp: float = -1.0) -> void:
	_speaking_active = active
	_manual_speak_amp = clampf(amp, 0.0, 1.0) if amp >= 0.0 else -1.0
	if not active and _manual_speak_amp <= 0.0:
		if _quality == "low" or not _motion:
			_speak_cur = 0.0
			_ensure_material()
			_mat.set_shader_parameter("speak_amp", 0.0)
			if _puppet_mat != null:
				_puppet_mat.set_shader_parameter("speak_amp", 0.0)
				_puppet_mat.set_shader_parameter("mouth_open", 0.0)
			if is_instance_valid(_puppet):
				_puppet.set_param("ParamMouthOpenY", 0.0)


func set_rim_color(color: Color, strength: float = -1.0) -> void:
	_ensure_material()
	_rim_target_color = color
	if strength >= 0.0:
		_rim_base_strength = clampf(strength, 0.0, 1.5)
	if not _motion or _quality == "low" or not is_inside_tree():
		_rim_cur_color = color
		_mat.set_shader_parameter("rim_color", _rim_cur_color)
		_mat.set_shader_parameter("rim_strength", _rim_base_strength)


func set_mood_rim(mood: String) -> void:
	var key := mood.strip_edges().to_lower()
	var col: Color = MOOD_RIMS.get(key, MOOD_RIMS["lantern"])
	var str_val := 0.56 if key in ["danger", "crimson", "combat", "eldritch", "occult"] else 0.42
	set_rim_color(col, str_val)


func set_rim_side(side: float) -> void:
	_ensure_material()
	_rim_side = clampf(side, -1.0, 1.0)
	_rim_dir = Vector2(-0.72 if _rim_side < 0.0 else 0.72, -0.58).normalized()
	_mat.set_shader_parameter("rim_side", _rim_side)
	if _puppet_mat != null:
		_puppet_mat.set_shader_parameter("rim_dir", _rim_dir)


func set_scene_lighting(ambient_color: Color, ambient_strength: float, rim_color: Color, rim_intensity: float, rim_dir: Vector2, ground_fog_color: Color, ground_fog_start: float = 0.74) -> void:
	_ambient_color = ambient_color
	_ambient_strength = clampf(ambient_strength, 0.0, 0.85)
	_rim_target_color = rim_color
	_rim_cur_color = rim_color
	_rim_base_strength = clampf(rim_intensity, 0.0, 1.5)
	_rim_dir = rim_dir.normalized() if rim_dir.length_squared() > 0.0001 else Vector2(-0.72, -0.58)
	_ground_fog_color = ground_fog_color
	_ground_fog_start = clampf(ground_fog_start, 0.40, 0.98)
	if _mat != null:
		_mat.set_shader_parameter("rim_color", _rim_cur_color)
		_mat.set_shader_parameter("rim_strength", _rim_base_strength)
		_mat.set_shader_parameter("rim_side", _rim_dir.x)
	_static_uniforms_dirty = true
	_upload_lighting_uniforms()


func _effective_gloom() -> float:
	return clampf(maxf(_cur_gloom, maxf(_wound_level * 0.34, smoothstep(0.32, 0.85, _san_glitch) * 0.72)), 0.0, 1.0)


func _effective_glint() -> float:
	return clampf(_cur_iris_glint - _san_glitch * 0.75 - _wound_level * 0.22, -1.0, 1.0)


func set_san_glitch(value: float) -> void:
	_san_glitch = clampf(value, 0.0, 1.0)
	if _puppet_mat != null:
		_puppet_mat.set_shader_parameter("san_glitch", _san_glitch)
		_puppet_mat.set_shader_parameter("expr_gloom", _effective_gloom())
		_puppet_mat.set_shader_parameter("expr_iris_glint", _effective_glint())


func set_wound_state(value: float) -> void:
	_wound_level = clampf(value, 0.0, 1.0)
	if _puppet_mat != null:
		_puppet_mat.set_shader_parameter("brow_shadow", maxf(_cur_brow_shadow, _wound_level * 0.26))
		_puppet_mat.set_shader_parameter("expr_gloom", _effective_gloom())
		_puppet_mat.set_shader_parameter("expr_iris_glint", _effective_glint())


func set_glasses_pinch_enabled(enabled: bool) -> void:
	_glasses_pinch_enabled = enabled
	if _puppet_mat != null:
		_puppet_mat.set_shader_parameter("glasses_pinch_enabled", 1.0 if enabled else 0.0)


func set_blink_override(value_01: float) -> void:
	_blink_override = clampf(value_01, 0.0, 1.0) if value_01 >= 0.0 else -1.0
	if _blink_override >= 0.0 and _puppet_mat != null:
		var blk := 0.0 if (is_using_puppet() and _puppet.has_blink_overlay()) else _blink_override
		_puppet_mat.set_shader_parameter("blink_amount", blk)


func set_mouth_override(value_01: float) -> void:
	_mouth_override = clampf(value_01, 0.0, 1.0) if value_01 >= 0.0 else -1.0
	if _mouth_override >= 0.0 and _puppet_mat != null:
		var mo := 0.0 if (is_using_puppet() and _puppet.has_mouth_overlay()) else _mouth_override
		_puppet_mat.set_shader_parameter("mouth_open", mo)


func force_face_state(blink_01: float, mouth_01: float) -> void:
	set_blink_override(blink_01)
	set_mouth_override(mouth_01)
	if is_using_puppet():
		var b := _blink_override if _blink_override >= 0.0 else _blink_val
		var m := _mouth_override if _mouth_override >= 0.0 else _speak_cur
		_puppet.step(0.016, 0.0, 0.0, 0.0, 0.5, b, Vector2.ZERO, m, 0.0, _expression, _quality)
		_upload_puppet_frame_uniforms(0.0, _rim_base_strength, _chroma_burst)


func has_glasses() -> bool:
	return _has_glasses


func get_head_rect_global() -> Rect2:
	# Exact world-space bounding rect of head/eyes/face (crown to chin) for zero-occlusion checks.
	var sz := size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return Rect2()
	var tex_sz := Vector2(512.0, 686.0)
	if texture != null and texture.get_size().x > 1.0 and texture.get_size().y > 1.0:
		tex_sz = texture.get_size()
	var draw_scale := minf(sz.x / tex_sz.x, sz.y / tex_sz.y)
	var drawn_sz := tex_sz * draw_scale
	var drawn_off := (sz - drawn_sz) * 0.5
	var uv_x0 := minf(_eye_l_box.x, _face_center_uv.x - 0.11) - 0.03
	var uv_x1 := maxf(_eye_r_box.z, _face_center_uv.x + 0.11) + 0.03
	var uv_y0 := maxf(0.02, _eye_l_box.y - 0.13)
	var uv_y1 := minf(0.95, _mouth_box.w + 0.05)
	var p0 := drawn_off + Vector2(drawn_sz.x * uv_x0, drawn_sz.y * uv_y0)
	var p1 := drawn_off + Vector2(drawn_sz.x * uv_x1, drawn_sz.y * uv_y1)
	var xf := get_global_transform()
	var gp0 := xf * p0
	var gp1 := xf * Vector2(p1.x, p0.y)
	var gp2 := xf * p1
	var gp3 := xf * Vector2(p0.x, p1.y)
	var min_x := minf(minf(gp0.x, gp1.x), minf(gp2.x, gp3.x))
	var max_x := maxf(maxf(gp0.x, gp1.x), maxf(gp2.x, gp3.x))
	var min_y := minf(minf(gp0.y, gp1.y), minf(gp2.y, gp3.y))
	var max_y := maxf(maxf(gp0.y, gp1.y), maxf(gp2.y, gp3.y))
	return Rect2(Vector2(min_x, min_y), Vector2(maxf(0.0, max_x - min_x), maxf(0.0, max_y - min_y)))


func set_quality(tier: String) -> void:
	var norm := tier.strip_edges().to_lower()
	if norm not in ["high", "medium", "low"]:
		norm = "high"
	_quality = norm
	_ensure_material()
	var q_val := 2.0 if _quality == "high" else (1.0 if _quality == "medium" else 0.0)
	_mat.set_shader_parameter("quality_level", q_val)
	if _puppet_mat != null:
		_puppet_mat.set_shader_parameter("quality_level", q_val)
	if _quality == "low":
		if is_instance_valid(_puppet):
			_puppet.set_viewport_active(false)
		if _using_puppet and _source_tex != null:
			_using_puppet = false
			material = _mat
			texture = _source_tex
		_tilt_cur = Vector2.ZERO
		_gaze_cur = Vector2.ZERO
		_sway_pos = Vector2.ZERO
		_speak_cur = 0.0
		_blink_val = 0.0
		_chroma_burst = 0.0
		_apply_all_uniforms()
	elif not _using_puppet and _source_tex != null and not _char_id.is_empty() and not _monster_mode and Live2DPuppet.has_puppet(_char_id):
		set_portrait(_source_tex, _char_id)
	_sync_process_state()


func set_motion(enabled: bool) -> void:
	_motion = enabled
	if not _motion:
		_tilt_cur = Vector2.ZERO
		_gaze_cur = Vector2.ZERO
		_sway_pos = Vector2.ZERO
		_speak_cur = 0.0
		_blink_val = 0.0
		_chroma_burst = 0.0
		_apply_all_uniforms()
	_sync_process_state()


func set_pointer_focus(norm_pos: Vector2) -> void:
	var clamped := Vector2(clampf(norm_pos.x, -1.0, 1.0), clampf(norm_pos.y, -1.0, 1.0))
	var delta_p := clamped - _pointer_target
	_pointer_target = clamped
	_pointer_idle_sec = 0.0
	if _motion and _quality != "low" and delta_p.length_squared() > 0.0004:
		_sway_vel += Vector2(-delta_p.x * 2.4, -delta_p.y * 1.1)


func set_dim(value: float, immediate: bool = false) -> void:
	_ensure_material()
	_dim_target = clampf(value, 0.0, 1.0)
	if immediate or not _motion or _quality == "low" or not is_inside_tree():
		_dim_cur = _dim_target
		_mat.set_shader_parameter("dim", _dim_cur)
		if _puppet_mat != null:
			_puppet_mat.set_shader_parameter("focus_dim", _dim_cur)


func set_tint(color: Color) -> void:
	_ensure_material()
	_base_tint = color
	_mat.set_shader_parameter("tint", _base_tint)
	if _puppet_mat != null:
		_puppet_mat.set_shader_parameter("tint", _base_tint)


func set_audio_source(audio: Object) -> void:
	_audio_source = audio


func bind_audio(audio: Object) -> void:
	set_audio_source(audio)


func apply_impulse(impulse: Vector2) -> void:
	if not _motion or _quality == "low":
		return
	var imp := impulse.limit_length(3.5)
	_sway_vel += imp
	if is_using_puppet():
		_puppet.apply_impulse(imp)


func trigger_blink() -> void:
	if not _motion or _quality == "low" or _monster_mode:
		return
	_blink_phase = 0.0
	_blink_double = false


func set_monster_mode(enabled: bool) -> void:
	_ensure_material()
	_monster_mode = enabled
	_aura_target = 0.72 if enabled else 0.0
	_mat.set_shader_parameter("is_monster", 1.0 if enabled else 0.0)
	if enabled:
		set_rim_color(Color(0.92, 0.18, 0.24, 1.0), 0.78)
		_mat.set_shader_parameter("feather_x", 0.16)
		_mat.set_shader_parameter("feather_top", 0.12)
		_mat.set_shader_parameter("feather_bottom", 0.20)
	else:
		_mat.set_shader_parameter("feather_x", 0.18)
		_mat.set_shader_parameter("feather_top", 0.12)
		_mat.set_shader_parameter("feather_bottom", 0.20)
	if not _motion or _quality == "low":
		_aura_cur = _aura_target
		_mat.set_shader_parameter("aura_wobble", _aura_cur)
	_sync_process_state()


func trigger_monster_entrance(motion: bool = true) -> void:
	set_monster_mode(true)
	_kill_monster_tween()
	if not motion or not _motion or _quality == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		scale = Vector2.ONE
		modulate.a = 1.0
		_chroma_burst = 0.0
		_aura_cur = 0.72 if _quality != "low" else 0.0
		_apply_all_uniforms()
		return

	_chroma_burst = 1.0
	_aura_cur = 1.0
	apply_impulse(Vector2(randf_range(-1.6, 1.6), -1.8))
	scale = Vector2(1.28, 1.28)
	modulate.a = 0.0
	_monster_tween = create_tween().bind_node(self).set_parallel(true)
	_monster_tween.tween_property(self, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_monster_tween.tween_property(self, "scale", Vector2(0.97, 0.97), 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_monster_tween.chain().tween_property(self, "scale", Vector2(1.03, 1.03), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_monster_tween.chain().tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func normalize_expression(raw: String) -> String:
	var key := raw.strip_edges().to_lower()
	if EXPRESSION_PRESETS.has(key):
		return key
	if EXPRESSION_ALIASES.has(key):
		return str(EXPRESSION_ALIASES[key])
	return "neutral"


func _process(delta: float) -> void:
	if not visible or texture == null or not _motion or _quality == "low" or DisplayServer.get_name() == "headless":
		set_process(false)
		return

	var dt := minf(delta, 0.05)
	if _quality == "medium":
		_medium_accum += dt
		if _medium_accum < 0.033:
			return
		dt = minf(_medium_accum, 0.066)
		_medium_accum = 0.0

	var p: Dictionary = EXPRESSION_PRESETS.get(_expression, EXPRESSION_PRESETS["neutral"])
	var lerp_rate := 1.0 - exp(-dt * 6.5)

	# 1. Smooth expression interpolation
	_cur_breath_amp = lerpf(_cur_breath_amp, float(p["breath_amp"]), lerp_rate)
	_cur_posture = lerpf(_cur_posture, float(p["posture"]), lerp_rate)
	_cur_eye_glow = lerpf(_cur_eye_glow, float(p["eye_glow"]), lerp_rate)
	_cur_eye_sparkle = lerpf(_cur_eye_sparkle, float(p["eye_sparkle"]), lerp_rate)
	_cur_blush = lerpf(_cur_blush, float(p["blush"]), lerp_rate)
	_cur_brow_shadow = lerpf(_cur_brow_shadow, float(p["brow_shadow"]), lerp_rate)
	_cur_gloom = lerpf(_cur_gloom, float(p.get("gloom", 0.0)), lerp_rate)
	_cur_iris_glint = lerpf(_cur_iris_glint, float(p.get("iris_glint", 0.0)), lerp_rate)
	_cur_brow_dip = lerpf(_cur_brow_dip, float(p.get("brow_dip", 0.0)), lerp_rate)
	_cur_head_roll = lerpf(_cur_head_roll, float(p["head_roll"]), lerp_rate)
	_cur_tremor = lerpf(_cur_tremor, float(p["tremor"]), lerp_rate)
	_cur_contrast = lerpf(_cur_contrast, float(p["contrast"]), lerp_rate)
	_cur_sat = lerpf(_cur_sat, float(p["sat"]), lerp_rate)
	_cur_vignette = lerpf(_cur_vignette, float(p["vignette"]), lerp_rate)
	_cur_expr_tint = _cur_expr_tint.lerp(p["tint"] as Color, lerp_rate)
	_cur_tilt_bias = _cur_tilt_bias.lerp(p["tilt_bias"] as Vector2, lerp_rate)
	_cur_rim_boost = lerpf(_cur_rim_boost, float(p["rim_boost"]), lerp_rate)

	_rim_cur_color = _rim_cur_color.lerp(_rim_target_color, lerp_rate)
	_dim_cur = lerpf(_dim_cur, _dim_target, 1.0 - exp(-dt * 9.0))
	_aura_cur = lerpf(_aura_cur, _aura_target, 1.0 - exp(-dt * 4.0))
	_chroma_burst = maxf(0.0, _chroma_burst - dt * 1.85)

	# 2. Multi-frequency breathing phase
	var breath_speed := float(p["breath_speed"]) * (1.28 if _monster_mode else 1.0)
	_breath_time += dt * breath_speed
	_sway_time += dt
	var bt := _breath_time + _phase_seed
	var breath_wave := sin(bt * 1.65) * 0.68 + sin(bt * 0.72 + 1.15) * 0.24 + cos(bt * 2.85) * 0.08

	# 3. Pointer / touch 2.5D head tilt + iris gaze tracking with smooth spring return & idle glance
	_pointer_idle_sec += dt
	var target_tilt := _pointer_target
	var target_gaze := _pointer_target
	if _pointer_idle_sec > 2.4:
		var return_t := clampf((_pointer_idle_sec - 2.4) * 0.75, 0.0, 1.0)
		var idle_gaze := Vector2(sin(_sway_time * 0.45 + _phase_seed) * 0.16, cos(_sway_time * 0.33 + _phase_seed * 0.7) * 0.09)
		target_tilt = target_tilt.lerp(idle_gaze, return_t)
		target_gaze = target_gaze.lerp(idle_gaze * 1.45 + _gaze_bias, return_t)
	else:
		target_gaze = (target_gaze * 0.85 + _gaze_bias * 0.35).clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))

	target_tilt = (target_tilt + _cur_tilt_bias + _gaze_bias * 0.25).clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	var tilt_acc := (target_tilt - _tilt_cur) * 28.0 - _tilt_vel * 8.4
	_tilt_vel += tilt_acc * dt
	_tilt_cur = (_tilt_cur + _tilt_vel * dt).clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	_gaze_cur = _gaze_cur.lerp(target_gaze.clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0)), 1.0 - exp(-dt * 10.5))

	# 4. Hair-strand & coat pendulum physics responding to tilt velocity, breath & impacts
	var ambient_breeze := Vector2(sin(_sway_time * 1.18 + _phase_seed) * 0.18, cos(_sway_time * 0.85) * 0.06)
	var sway_target := ambient_breeze - _tilt_vel * 0.22 - Vector2(_tilt_cur.x * 0.12, 0.0)
	var sway_acc := (sway_target - _sway_pos) * 34.0 - _sway_vel * 5.0
	_sway_vel += sway_acc * dt
	_sway_pos = (_sway_pos + _sway_vel * dt).clamp(Vector2(-1.5, -1.5), Vector2(1.5, 1.5))

	# 5. Periodic natural double-blink cadence
	_update_blink(dt, float(p["blink_min"]), float(p["blink_max"]))

	# 6. Audio-reactive telemetry: VO lip-sync (strictly gated on _speaking_active so silent listeners never move lips!)
	var audio := _resolve_audio()
	var vo_amp := 0.0
	if _speaking_active and audio != null and audio.has_method("get_vo_amplitude"):
		vo_amp = clampf(float(audio.call("get_vo_amplitude")), 0.0, 1.0)

	var target_speak := 0.0
	if _speaking_active:
		if vo_amp > 0.015:
			target_speak = clampf(vo_amp * 1.28, 0.0, 1.0)
		elif _manual_speak_amp >= 0.0:
			target_speak = _manual_speak_amp
		else:
			_speak_clock += dt
			var syll := 0.5 + 0.5 * sin(_speak_clock * 17.5) * cos(_speak_clock * 7.2 + 0.6)
			var pause_env := smoothstep(0.12, 0.42, 0.5 + 0.5 * sin(_speak_clock * 3.1 + _phase_seed))
			target_speak = clampf(syll * pause_env * 0.85, 0.0, 0.94)

	var speak_rate := 28.0 if target_speak > _speak_cur else 26.0
	_speak_cur = lerpf(_speak_cur, target_speak, 1.0 - exp(-dt * speak_rate))
	if not _speaking_active and _speak_cur < 0.008:
		_speak_cur = 0.0

	var music_bass := 0.0
	var music_pulse := 0.0
	if audio != null and audio.has_method("get_music_energy"):
		var energy_var: Variant = audio.call("get_music_energy")
		if energy_var is Dictionary:
			var energy := energy_var as Dictionary
			music_bass = clampf(float(energy.get("bass", 0.0)), 0.0, 1.0)
			music_pulse = clampf(float(energy.get("pulse", 0.0)), 0.0, 1.0)

	# 7. Drive native Live2DPuppet (Skeleton2D + Polygon2D) OR fallback live2d_portrait.gdshader
	var eff_rim := clampf(_rim_base_strength + _cur_rim_boost + music_bass * 0.22 + music_pulse * 0.20 + _speak_cur * 0.14, 0.0, 1.5)
	var base_chroma := float(p["chroma_base"]) + (0.16 if _monster_mode else 0.0)
	var eff_chroma := clampf(maxf(base_chroma, _chroma_burst), 0.0, 1.0)
	var eff_roll := _cur_head_roll + sin(_sway_time * 0.55 + _phase_seed) * 0.012

	if is_using_puppet():
		var eff_blink := _blink_override if _blink_override >= 0.0 else _blink_val
		var eff_mouth := _mouth_override if _mouth_override >= 0.0 else _speak_cur
		var breath_01 := clampf(breath_wave * 0.5 * _cur_breath_amp + 0.5, 0.0, 1.0)
		var angle_x_deg := clampf(_tilt_cur.x * 24.0, -30.0, 30.0)
		var angle_y_deg := clampf(_tilt_cur.y * 18.0, -30.0, 30.0)
		var angle_z_deg := clampf(rad_to_deg(eff_roll) * 2.4 + _tilt_cur.x * 5.0, -30.0, 30.0)
		_puppet.step(dt, angle_x_deg, angle_y_deg, angle_z_deg, breath_01, eff_blink, _gaze_cur, eff_mouth, music_pulse, _expression, _quality)
		_ensure_puppet_material()
		_upload_puppet_frame_uniforms(_sway_time, eff_rim, eff_chroma)
		return

	_ensure_material()
	_mat.set_shader_parameter("breath_phase", breath_wave)
	_mat.set_shader_parameter("breath_amp", _cur_breath_amp)
	_mat.set_shader_parameter("posture_shift", _cur_posture)
	_mat.set_shader_parameter("tilt", _tilt_cur)
	_mat.set_shader_parameter("head_roll", eff_roll)
	_mat.set_shader_parameter("gaze", _gaze_cur)
	_mat.set_shader_parameter("sway", _sway_pos + Vector2(music_pulse * 0.08, 0.0))
	_mat.set_shader_parameter("sway_time", _sway_time)
	_mat.set_shader_parameter("blink", 0.0 if _monster_mode else _blink_val)
	_mat.set_shader_parameter("eye_glow", _cur_eye_glow + (0.28 if _monster_mode else 0.0))
	_mat.set_shader_parameter("eye_sparkle", 0.0 if _monster_mode else _cur_eye_sparkle)
	_mat.set_shader_parameter("blush_amt", 0.0 if _monster_mode else _cur_blush)
	_mat.set_shader_parameter("brow_shadow", 0.0 if _monster_mode else _cur_brow_shadow)
	_mat.set_shader_parameter("tremor", _cur_tremor + (0.14 if _monster_mode else 0.0))
	_mat.set_shader_parameter("speak_amp", 0.0 if _monster_mode else _speak_cur)
	_mat.set_shader_parameter("expr_tint", _cur_expr_tint)
	_mat.set_shader_parameter("expr_contrast", _cur_contrast)
	_mat.set_shader_parameter("expr_sat", _cur_sat)
	_mat.set_shader_parameter("expr_vignette", _cur_vignette)
	_mat.set_shader_parameter("rim_color", _rim_cur_color)
	_mat.set_shader_parameter("rim_strength", eff_rim)
	_mat.set_shader_parameter("rim_side", _rim_side)
	_mat.set_shader_parameter("dim", _dim_cur)
	_mat.set_shader_parameter("chroma_split", eff_chroma)
	_mat.set_shader_parameter("aura_wobble", _aura_cur)


func _update_blink(dt: float, b_min: float, b_max: float) -> void:
	if _monster_mode:
		_blink_val = 0.0
		return
	if _blink_phase < 0.0:
		_blink_timer -= dt
		if _blink_timer <= 0.0:
			_blink_phase = 0.0
			_blink_double = randf() < 0.22
	else:
		_blink_phase += dt
		var close_dur := 0.055
		var hold_dur := 0.028
		var open_dur := 0.115
		var total := close_dur + hold_dur + open_dur
		if _blink_phase < close_dur:
			_blink_val = smoothstep(0.0, close_dur, _blink_phase)
		elif _blink_phase < close_dur + hold_dur:
			_blink_val = 1.0
		elif _blink_phase < total:
			_blink_val = 1.0 - smoothstep(close_dur + hold_dur, total, _blink_phase)
		else:
			_blink_val = 0.0
			_blink_phase = -1.0
			if _blink_double:
				_blink_double = false
				_blink_timer = randf_range(0.11, 0.19)
			else:
				_blink_timer = randf_range(b_min, b_max)


func _try_apply_rig_anchors(char_id: String) -> void:
	_ensure_rig_anchors_loaded()
	if char_id.is_empty() or _rig_anchors_db.is_empty():
		_reset_default_anchors()
		_upload_anchor_uniforms()
		return
	var base := char_id.strip_edges()
	if base.begins_with("res://art/"):
		base = base.trim_prefix("res://art/").get_basename()
	var candidates: Array[String] = [base]
	if not base.begins_with("cast_"):
		candidates.append("cast_" + base)
	if not base.begins_with("npc_"):
		candidates.append("npc_" + base)
	if not base.begins_with("mon_"):
		candidates.append("mon_" + base)
	for cid: String in candidates:
		if _rig_anchors_db.has(cid) and _rig_anchors_db[cid] is Dictionary:
			set_rig_anchors(_rig_anchors_db[cid] as Dictionary)
			return
	_reset_default_anchors()
	_upload_anchor_uniforms()


func _reset_default_anchors() -> void:
	_left_eye = Vector2(0.415, 0.255)
	_right_eye = Vector2(0.585, 0.255)
	_eye_size = Vector2(0.056, 0.036)
	_mouth_pos = Vector2(0.50, 0.345)
	_mouth_size = Vector2(0.038, 0.022)
	_head_center = Vector2(0.50, 0.255)
	_neck_y = 0.40
	_shoulder_y = 0.46


func _upload_anchor_uniforms() -> void:
	if _mat != null:
		_mat.set_shader_parameter("left_eye", _left_eye)
		_mat.set_shader_parameter("right_eye", _right_eye)
		_mat.set_shader_parameter("eye_size", _eye_size)
		_mat.set_shader_parameter("mouth_pos", _mouth_pos)
		_mat.set_shader_parameter("mouth_size", _mouth_size)
		_mat.set_shader_parameter("head_center", _head_center)
		_mat.set_shader_parameter("neck_y", _neck_y)
		_mat.set_shader_parameter("shoulder_y", _shoulder_y)
	if _puppet_mat != null:
		_puppet_mat.set_shader_parameter("face_center", _face_center_uv)
		_puppet_mat.set_shader_parameter("eye_l_box", _eye_l_box)
		_puppet_mat.set_shader_parameter("eye_r_box", _eye_r_box)
		_puppet_mat.set_shader_parameter("mouth_box", _mouth_box)


func _parse_vec2(val: Variant, fallback: Vector2) -> Vector2:
	if val is Vector2:
		return val as Vector2
	if val is Array and (val as Array).size() >= 2:
		var arr := val as Array
		return Vector2(clampf(float(arr[0]), 0.02, 0.98), clampf(float(arr[1]), 0.02, 0.98))
	if val is Dictionary:
		var d := val as Dictionary
		if d.has("x") and d.has("y"):
			return Vector2(clampf(float(d["x"]), 0.02, 0.98), clampf(float(d["y"]), 0.02, 0.98))
	return fallback


func _try_bind_auxiliary_maps(char_id: String) -> void:
	if char_id.is_empty():
		set_aux_map(null)
		return
	var base := char_id.strip_edges()
	if base.begins_with("res://art/"):
		base = base.trim_prefix("res://art/").get_basename()
	var candidates: Array[String] = [base]
	if not base.begins_with("mon_"):
		candidates.append("mon_" + base)
	if not base.begins_with("npc_"):
		candidates.append("npc_" + base)
	if not base.begins_with("cast_"):
		candidates.append("cast_" + base)
	for cid: String in candidates:
		if _aux_tex_cache.has(cid):
			_aux_tex_lru.erase(cid)
			_aux_tex_lru.append(cid)
			set_aux_map(_aux_tex_cache[cid] as Texture2D)
			return
		var dn_path := "res://art/maps/%s_dn.png" % cid
		if FileAccess.file_exists(dn_path):
			var bytes := FileAccess.get_file_as_bytes(dn_path)
			if not bytes.is_empty():
				var img := Image.new()
				if img.load_png_from_buffer(bytes) == OK and not img.is_empty():
					var itex := ImageTexture.create_from_image(img)
					_aux_tex_cache[cid] = itex
					_aux_tex_lru.append(cid)
					while _aux_tex_lru.size() > MAX_AUX_CACHE:
						_aux_tex_cache.erase(_aux_tex_lru.pop_front())
					set_aux_map(itex)
					return
		elif ResourceLoader.exists(dn_path):
			var res_tex := load(dn_path) as Texture2D
			if res_tex != null:
				_aux_tex_cache[cid] = res_tex
				_aux_tex_lru.append(cid)
				while _aux_tex_lru.size() > MAX_AUX_CACHE:
					_aux_tex_cache.erase(_aux_tex_lru.pop_front())
				set_aux_map(res_tex)
				return
	set_aux_map(null)


func _ensure_material() -> void:
	if _mat != null:
		return
	_mat = ShaderMaterial.new()
	_mat.shader = LIVE2D_SHADER
	material = _mat
	_apply_all_uniforms()


func _ensure_puppet_material() -> void:
	if _puppet_mat != null:
		return
	_puppet_mat = ShaderMaterial.new()
	_puppet_mat.shader = PUPPET_COMPOSITE_SHADER
	_apply_puppet_uniforms()


func _apply_puppet_landmarks(lm: Dictionary) -> void:
	if lm.is_empty():
		return
	_eye_l_box = _parse_vec4(lm.get("eye_l"), _eye_l_box)
	_eye_r_box = _parse_vec4(lm.get("eye_r"), _eye_r_box)
	_mouth_box = _parse_vec4(lm.get("mouth"), _mouth_box)
	_face_center_uv = _parse_vec2(lm.get("face_center"), _face_center_uv)
	_skin_color = _parse_vec3(lm.get("skin_color"), _skin_color)
	_lash_color = _parse_vec3(lm.get("lash_color"), _lash_color)
	_has_glasses = bool(lm.get("has_glasses", false))
	_has_mask = bool(lm.get("has_mask", false))
	_has_beard = bool(lm.get("has_beard", false))
	_static_uniforms_dirty = true


func _parse_vec4(val: Variant, fallback: Vector4) -> Vector4:
	if val is Array and (val as Array).size() >= 4:
		var a := val as Array
		return Vector4(float(a[0]), float(a[1]), float(a[2]), float(a[3]))
	return fallback


func _parse_vec3(val: Variant, fallback: Vector3) -> Vector3:
	if val is Array and (val as Array).size() >= 3:
		var a := val as Array
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback


func _upload_lighting_uniforms() -> void:
	if _puppet_mat == null:
		return
	_puppet_mat.set_shader_parameter("scene_ambient_color", Vector3(_ambient_color.r, _ambient_color.g, _ambient_color.b))
	_puppet_mat.set_shader_parameter("ambient_strength", _ambient_strength)
	_puppet_mat.set_shader_parameter("rim_color", Vector3(_rim_cur_color.r, _rim_cur_color.g, _rim_cur_color.b))
	_puppet_mat.set_shader_parameter("rim_intensity", _rim_base_strength)
	_puppet_mat.set_shader_parameter("rim_dir", _rim_dir)
	_puppet_mat.set_shader_parameter("ground_fog_color", Vector3(_ground_fog_color.r, _ground_fog_color.g, _ground_fog_color.b))
	_puppet_mat.set_shader_parameter("ground_fog_start", _ground_fog_start)


func _upload_puppet_frame_uniforms(time_sec: float, eff_rim: float, eff_chroma: float) -> void:
	if _puppet_mat == null:
		return
	var blk_raw := _blink_override if _blink_override >= 0.0 else _blink_val
	var mo_raw := _mouth_override if _mouth_override >= 0.0 else _speak_cur
	var blk_shader := 0.0 if (is_using_puppet() and _puppet.has_blink_overlay()) else blk_raw
	var mo_shader := 0.0 if (is_using_puppet() and _puppet.has_mouth_overlay()) else mo_raw
	if _static_uniforms_dirty:
		_static_uniforms_dirty = false
		_puppet_mat.set_shader_parameter("scene_ambient_color", Vector3(_ambient_color.r, _ambient_color.g, _ambient_color.b))
		_puppet_mat.set_shader_parameter("ambient_strength", _ambient_strength)
		_puppet_mat.set_shader_parameter("rim_dir", _rim_dir)
		_puppet_mat.set_shader_parameter("ground_fog_color", Vector3(_ground_fog_color.r, _ground_fog_color.g, _ground_fog_color.b))
		_puppet_mat.set_shader_parameter("ground_fog_start", _ground_fog_start)
		_puppet_mat.set_shader_parameter("eye_l_box", _eye_l_box)
		_puppet_mat.set_shader_parameter("eye_r_box", _eye_r_box)
		_puppet_mat.set_shader_parameter("mouth_box", _mouth_box)
		_puppet_mat.set_shader_parameter("face_center", _face_center_uv)
		_puppet_mat.set_shader_parameter("skin_color", _skin_color)
		_puppet_mat.set_shader_parameter("lash_color", _lash_color)
		_puppet_mat.set_shader_parameter("has_glasses", 1.0 if _has_glasses else 0.0)
		_puppet_mat.set_shader_parameter("has_mask", 1.0 if _has_mask else 0.0)
		_puppet_mat.set_shader_parameter("has_beard", 1.0 if _has_beard else 0.0)
		_puppet_mat.set_shader_parameter("glasses_pinch_enabled", 1.0 if _glasses_pinch_enabled else 0.0)
	_puppet_mat.set_shader_parameter("rim_color", Vector3(_rim_cur_color.r, _rim_cur_color.g, _rim_cur_color.b))
	_puppet_mat.set_shader_parameter("rim_intensity", eff_rim)
	_puppet_mat.set_shader_parameter("focus_dim", _dim_cur)
	_puppet_mat.set_shader_parameter("san_glitch", _san_glitch)
	_puppet_mat.set_shader_parameter("tint", _base_tint)
	_puppet_mat.set_shader_parameter("expr_tint", _cur_expr_tint)
	_puppet_mat.set_shader_parameter("expr_contrast", _cur_contrast)
	_puppet_mat.set_shader_parameter("expr_sat", _cur_sat)
	_puppet_mat.set_shader_parameter("expr_vignette", _cur_vignette)
	_puppet_mat.set_shader_parameter("blush_amt", _cur_blush)
	_puppet_mat.set_shader_parameter("expr_blush", _cur_blush)
	_puppet_mat.set_shader_parameter("brow_shadow", maxf(_cur_brow_shadow, _wound_level * 0.26))
	_puppet_mat.set_shader_parameter("expr_gloom", _effective_gloom())
	_puppet_mat.set_shader_parameter("expr_iris_glint", _effective_glint())
	_puppet_mat.set_shader_parameter("expr_brow_dip", _cur_brow_dip)
	_puppet_mat.set_shader_parameter("speak_amp", _speak_cur)
	_puppet_mat.set_shader_parameter("chroma_split", eff_chroma)
	_puppet_mat.set_shader_parameter("time_sec", time_sec)
	_puppet_mat.set_shader_parameter("blink_amount", blk_shader)
	_puppet_mat.set_shader_parameter("mouth_open", mo_shader)
	if is_using_puppet():
		var ft := _puppet.get_face_transform_uv()
		_puppet_mat.set_shader_parameter("head_pivot_uv", ft.get("pivot_uv", Vector2(0.50, 0.30)))
		_puppet_mat.set_shader_parameter("face_shift_uv", ft.get("shift_uv", Vector2.ZERO))
		_puppet_mat.set_shader_parameter("face_rot_rad", float(ft.get("rot_rad", 0.0)))
		_puppet_mat.set_shader_parameter("face_scale", float(ft.get("scale", 1.0)))


func _apply_puppet_uniforms() -> void:
	if _puppet_mat == null:
		return
	var q_val := 2.0 if _quality == "high" else (1.0 if _quality == "medium" else 0.0)
	_puppet_mat.set_shader_parameter("quality_level", q_val)
	_static_uniforms_dirty = true
	_upload_puppet_frame_uniforms(_sway_time, _rim_base_strength, _chroma_burst)


func _apply_all_uniforms() -> void:
	if _mat == null:
		return
	var q_val := 2.0 if _quality == "high" else (1.0 if _quality == "medium" else 0.0)
	_mat.set_shader_parameter("quality_level", q_val)
	_mat.set_shader_parameter("feather_x", 0.16 if _monster_mode else 0.18)
	_mat.set_shader_parameter("feather_top", 0.12)
	_mat.set_shader_parameter("feather_bottom", 0.20)
	_mat.set_shader_parameter("dim", _dim_cur)
	_mat.set_shader_parameter("tint", _base_tint)
	_upload_anchor_uniforms()
	_mat.set_shader_parameter("breath_phase", 0.0)
	_mat.set_shader_parameter("breath_amp", _cur_breath_amp)
	_mat.set_shader_parameter("posture_shift", _cur_posture)
	_mat.set_shader_parameter("tilt", _tilt_cur)
	_mat.set_shader_parameter("head_roll", _cur_head_roll)
	_mat.set_shader_parameter("gaze", _gaze_cur)
	_mat.set_shader_parameter("sway", _sway_pos)
	_mat.set_shader_parameter("sway_time", _sway_time)
	_mat.set_shader_parameter("blink", _blink_val)
	_mat.set_shader_parameter("eye_glow", _cur_eye_glow)
	_mat.set_shader_parameter("eye_sparkle", 0.0 if _monster_mode else _cur_eye_sparkle)
	_mat.set_shader_parameter("blush_amt", 0.0 if _monster_mode else _cur_blush)
	_mat.set_shader_parameter("brow_shadow", 0.0 if _monster_mode else _cur_brow_shadow)
	_mat.set_shader_parameter("tremor", _cur_tremor)
	_mat.set_shader_parameter("speak_amp", _speak_cur)
	_mat.set_shader_parameter("expr_tint", _cur_expr_tint)
	_mat.set_shader_parameter("expr_contrast", _cur_contrast)
	_mat.set_shader_parameter("expr_sat", _cur_sat)
	_mat.set_shader_parameter("expr_vignette", _cur_vignette)
	_mat.set_shader_parameter("rim_color", _rim_cur_color)
	_mat.set_shader_parameter("rim_strength", _rim_base_strength)
	_mat.set_shader_parameter("rim_side", _rim_side)
	_mat.set_shader_parameter("chroma_split", _chroma_burst)
	_mat.set_shader_parameter("aura_wobble", _aura_cur)
	_mat.set_shader_parameter("is_monster", 1.0 if _monster_mode else 0.0)
	_apply_puppet_uniforms()


func _sync_process_state() -> void:
	var should_run := visible and texture != null and _motion and _quality != "low" and DisplayServer.get_name() != "headless"
	set_process(should_run)
	if is_instance_valid(_puppet):
		_puppet.set_viewport_active(visible and _using_puppet and _quality != "low" and DisplayServer.get_name() != "headless")


func _resolve_audio() -> Object:
	if is_instance_valid(_audio_source):
		return _audio_source
	if _ui != null:
		var a: Variant = _ui.get("_audio")
		if a is Object and is_instance_valid(a as Object):
			_audio_source = a as Object
			return _audio_source
	if is_inside_tree():
		var node := get_node_or_null("/root/AudioDirector")
		if is_instance_valid(node):
			_audio_source = node
			return _audio_source
	return null


func _kill_monster_tween() -> void:
	if _monster_tween != null and _monster_tween.is_valid():
		_monster_tween.kill()
	_monster_tween = null
