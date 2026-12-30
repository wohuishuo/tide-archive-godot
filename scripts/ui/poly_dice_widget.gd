class_name PolyDiceWidget
extends Control
## Real-time 3D PBR CoC d100 + d10 Dice Roll Engine (Tide Archive v5.5).
## Renders two beveled pentagonal trapezohedron MeshInstance3Ds inside an own_world_3d SubViewport
## with dynamic engraved numeral atlases, metallic gold/silver bevels, lacquered crimson/obsidian
## faces, key+rim+tier 3D lighting, real quaternion tumble/bounce physics, exact rolled-face
## orientation toward the camera, contact shadows, sparks, and embossed 3D-lit wax seal stamps.

signal finished

const ROLL_DURATION := 0.88
const TENS_SETTLE_T := 0.54
const UNITS_SETTLE_T := 0.65
const SEAL_SLAM_T := 0.62
const ATLAS_COLS := 5
const ATLAS_ROWS := 2
const CELL_PX := 256

const WAX_GOLD_PATH := "res://art/ui_materials/wax_seal_gold.png"
const WAX_CRIMSON_PATH := "res://art/ui_materials/wax_seal_crimson.png"

const DIE_H := 0.68
const DIE_R := 0.74
const DIE_BEVEL_INSET := 0.84
const DIE_BEVEL_LIFT := 0.022

var _tens_final: int = 0
var _units_final: int = 1
var _tier: String = "success"
var _label_text: String = "成功"
var _target: int = 55
var _motion: bool = true

var _rolling: bool = false
var _first_frame_pending: bool = false
var _lp_saved: bool = false
var _saved_low_proc: bool = false
var _elapsed: float = 0.0
var _tens_bounced1: bool = false
var _tens_settled: bool = true
var _units_bounced1: bool = false
var _units_settled: bool = true
var _stamp_shown: bool = false
var _stamp_progress: float = 1.0
var _cam_kick: float = 0.0
var _cam_base_pos := Vector3(0.32, 3.20, 4.78)
var _cam_look_target := Vector3(0.32, 0.34, 0.08)

var _sparks: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _font_display: Font
var _font_body: Font
var _wax_gold_tex: Texture2D
var _wax_crimson_tex: Texture2D

var _scene_built: bool = false
var _headless_mode: bool = false
var _vp_container: SubViewportContainer
var _vp: SubViewport
var _cam: Camera3D
var _tier_light: OmniLight3D
var _tens_die: MeshInstance3D
var _units_die: MeshInstance3D
var _tens_shadow: MeshInstance3D
var _units_shadow: MeshInstance3D
var _tens_atlas_vp: SubViewport
var _units_atlas_vp: SubViewport

var _overlay: Control
var _seal_root: Control
var _seal_tex_rect: TextureRect
var _seal_num_lbl: Label
var _seal_tier_lbl: Label
var _seal_tgt_lbl: Label

var _face_normals: Array[Vector3] = []
var _face_ups: Array[Vector3] = []
var _face_rights: Array[Vector3] = []
var _die_verts_local: Array[Vector3] = []

var _tens_start_pos := Vector3(-2.60, 0.92, -0.22)
var _tens_rest_pos := Vector3(-1.28, 0.50, 0.06)
var _units_start_pos := Vector3(-1.82, 1.08, 0.44)
var _units_rest_pos := Vector3(0.36, 0.50, 0.16)
var _tens_spin_q0 := Quaternion.IDENTITY
var _units_spin_q0 := Quaternion.IDENTITY
var _tens_spin_axis := Vector3(0.68, 0.55, 0.48).normalized()
var _units_spin_axis := Vector3(-0.58, 0.64, -0.50).normalized()
var _tens_final_basis := Basis.IDENTITY
var _units_final_basis := Basis.IDENTITY
var _tens_final_y := 0.50
var _units_final_y := 0.50


func _init() -> void:
	_rng.randomize()
	_headless_mode = DisplayServer.get_name() == "headless"
	custom_minimum_size = Vector2(540.0, 206.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_assets()


func _ready() -> void:
	_load_assets()
	_ensure_ui()
	gui_input.connect(_on_gui_input)
	resized.connect(_layout_overlay)
	_layout_overlay()
	if not _headless_mode and _scene_built:
		_apply_settled_pose(true)
	set_process(false)


func _load_assets() -> void:
	if _font_display == null and ResourceLoader.exists("res://art/display.otf"):
		_font_display = load("res://art/display.otf") as Font
	if _font_body == null and ResourceLoader.exists("res://art/interface.otf"):
		_font_body = load("res://art/interface.otf") as Font
	if _wax_gold_tex == null:
		_wax_gold_tex = _load_ui_tex(WAX_GOLD_PATH)
	if _wax_crimson_tex == null:
		_wax_crimson_tex = _load_ui_tex(WAX_CRIMSON_PATH)


func _load_ui_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		if t != null:
			return t
	if FileAccess.file_exists(path):
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func roll_to(tens: int, units: int, tier: String, label_text: String, target: int, instant: bool = false) -> void:
	_load_assets()
	_ensure_ui()
	_tens_final = clampi(tens, 0, 90)
	if _tens_final < 10 and tens >= 1 and tens <= 9:
		_tens_final = tens * 10
	_tens_final = (_tens_final / 10) * 10
	_units_final = clampi(units, 0, 9)
	_tier = tier.strip_edges().to_lower()
	_label_text = label_text.strip_edges()
	_target = clampi(target, 0, 100)
	_sparks.clear()

	_sync_stamp_content()
	if _scene_built:
		_prepare_roll_targets()
		_update_tier_light()

	if instant or not _motion or _headless_mode or not is_inside_tree():
		skip_to_end()
		return

	_rolling = true
	_first_frame_pending = true
	_elapsed = 0.0
	_tens_bounced1 = false
	_tens_settled = false
	_units_bounced1 = false
	_units_settled = false
	_stamp_shown = false
	_stamp_progress = 0.0
	_cam_kick = 0.0
	_seal_root.visible = false
	_seal_root.modulate.a = 0.0

	_begin_low_proc_guard()
	_set_vp_active(true)
	_evaluate_animation(0.0)
	set_process(true)
	_overlay.queue_redraw()


func skip_to_end() -> void:
	_rolling = false
	_first_frame_pending = false
	_elapsed = ROLL_DURATION
	_tens_bounced1 = true
	_tens_settled = true
	_units_bounced1 = true
	_units_settled = true
	_stamp_shown = true
	_stamp_progress = 1.0
	_cam_kick = 0.0
	_sparks.clear()
	_sync_stamp_content()
	_apply_settled_pose(true)
	restore_low_proc_guard()
	set_process(false)
	if is_instance_valid(_overlay):
		_overlay.queue_redraw()
	finished.emit()


func _begin_low_proc_guard() -> void:
	if not _lp_saved:
		_saved_low_proc = OS.low_processor_usage_mode
		_lp_saved = true
	OS.low_processor_usage_mode = false


func restore_low_proc_guard() -> void:
	if _lp_saved:
		OS.low_processor_usage_mode = _saved_low_proc
		_lp_saved = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if not is_visible_in_tree():
			_first_frame_pending = false
			restore_low_proc_guard()
			if is_instance_valid(_vp):
				_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		elif is_instance_valid(_vp):
			_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _rolling else SubViewport.UPDATE_ONCE
	elif what == NOTIFICATION_EXIT_TREE:
		_first_frame_pending = false
		restore_low_proc_guard()


func set_motion(enabled: bool) -> void:
	_motion = enabled
	if not enabled and _rolling:
		skip_to_end()


func is_rolling() -> bool:
	return _rolling


func set_preview_state(tens: int, units: int, tier: String, label_text: String, target: int, show_stamp: bool = true, rot_l: Vector3 = Vector3.ZERO, rot_r: Vector3 = Vector3.ZERO) -> void:
	_load_assets()
	_ensure_ui()
	_tens_final = (clampi(tens, 0, 90) / 10) * 10
	_units_final = clampi(units, 0, 9)
	_tier = tier.strip_edges().to_lower()
	_label_text = label_text.strip_edges()
	_target = clampi(target, 0, 100)
	_rolling = false
	_first_frame_pending = false
	restore_low_proc_guard()
	_tens_settled = true
	_units_settled = true
	_sparks.clear()
	_sync_stamp_content()
	if _scene_built:
		_prepare_roll_targets()
		_update_tier_light()
		_tens_die.position = _tens_rest_pos
		_tens_die.basis = _tens_final_basis if rot_l == Vector3.ZERO else Basis.from_euler(rot_l)
		_units_die.position = _units_rest_pos
		_units_die.basis = _units_final_basis if rot_r == Vector3.ZERO else Basis.from_euler(rot_r)
		_update_shadow(_tens_shadow, _tens_die.position)
		_update_shadow(_units_shadow, _units_die.position)
		_set_vp_once()
	_stamp_shown = show_stamp
	_stamp_progress = 1.0
	_layout_overlay()
	_seal_root.visible = show_stamp
	_seal_root.scale = Vector2.ONE
	_seal_root.modulate.a = 1.0 if show_stamp else 0.0
	if show_stamp:
		_spawn_sparks(_world_to_screen(Vector3(_units_rest_pos.x, 0.05, _units_rest_pos.z + 0.46)), 10, _accent_color())
	_overlay.queue_redraw()


## Deterministic frame scrubber for live animated filmstrip capture & QA verification.
func set_anim_time(t: float) -> void:
	_ensure_ui()
	_rolling = false
	_first_frame_pending = false
	restore_low_proc_guard()
	set_process(false)
	_elapsed = clampf(t, 0.0, ROLL_DURATION)
	_sparks.clear()
	if _elapsed >= TENS_SETTLE_T - 0.04 and _elapsed < TENS_SETTLE_T + 0.16:
		_spawn_sparks(_world_to_screen(Vector3(_tens_rest_pos.x, 0.06, _tens_rest_pos.z + 0.42)), 10, Color("#f2d07b"))
	if _elapsed >= UNITS_SETTLE_T - 0.04:
		_spawn_sparks(_world_to_screen(Vector3(_units_rest_pos.x, 0.06, _units_rest_pos.z + 0.42)), 14, _accent_color())
	_evaluate_animation(_elapsed)
	if _scene_built:
		_set_vp_once()
	_overlay.queue_redraw()


func _on_gui_input(event: InputEvent) -> void:
	if _rolling and ((event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)):
		skip_to_end()
		accept_event()


func _process(delta: float) -> void:
	var dt: float
	if _first_frame_pending:
		_first_frame_pending = false
		dt = 0.0
	else:
		dt = minf(delta, 0.05)
	_elapsed += dt
	_update_sparks(dt)
	_evaluate_animation(_elapsed)
	_overlay.queue_redraw()

	if _elapsed >= ROLL_DURATION and _sparks.is_empty():
		_rolling = false
		_apply_settled_pose(true)
		restore_low_proc_guard()
		set_process(false)
		_overlay.queue_redraw()
		finished.emit()


func _evaluate_animation(t: float) -> void:
	# 1. Tens die (0..TENS_SETTLE_T) — parabolic toss, 2 damped bounces, quaternion tumble -> exact rolled face
	var u_t := clampf(t / TENS_SETTLE_T, 0.0, 1.0)
	if _scene_built:
		var t_pos := _sample_die_arc(_tens_start_pos, _tens_rest_pos, _tens_final_y, u_t, 0.62, 0.22)
		_tens_die.position = t_pos
		var t_rot := _sample_die_basis(_tens_spin_q0, _tens_spin_axis, _tens_final_basis, u_t, 11.5)
		_tens_die.basis = t_rot
		_update_shadow(_tens_shadow, t_pos)

	if u_t >= 0.44 and not _tens_bounced1:
		_tens_bounced1 = true
		_cam_kick = maxf(_cam_kick, 0.032)
		_spawn_sparks(_world_to_screen(Vector3(_tens_start_pos.lerp(_tens_rest_pos, 0.56).x, 0.05, _tens_rest_pos.z + 0.35)), 8, Color("#e8c87a"))
	if u_t >= 1.0 and not _tens_settled:
		_tens_settled = true
		_cam_kick = maxf(_cam_kick, 0.042)
		_spawn_sparks(_world_to_screen(Vector3(_tens_rest_pos.x, 0.05, _tens_rest_pos.z + 0.44)), 12, Color("#f2d07b"))

	# 2. Units die (0.05..UNITS_SETTLE_T) — slightly higher staggered toss across in front
	var u_u := clampf((t - 0.05) / (UNITS_SETTLE_T - 0.05), 0.0, 1.0)
	if _scene_built:
		var p_u := _sample_die_arc(_units_start_pos, _units_rest_pos, _units_final_y, u_u, 0.72, 0.26)
		_units_die.position = p_u
		var r_u := _sample_die_basis(_units_spin_q0, _units_spin_axis, _units_final_basis, u_u, -14.2)
		_units_die.basis = r_u
		_update_shadow(_units_shadow, p_u)

	if u_u >= 0.44 and not _units_bounced1:
		_units_bounced1 = true
		_cam_kick = maxf(_cam_kick, 0.030)
		_spawn_sparks(_world_to_screen(Vector3(_units_start_pos.lerp(_units_rest_pos, 0.55).x, 0.05, _units_rest_pos.z + 0.35)), 8, Color("#d4e4f7"))
	if u_u >= 1.0 and not _units_settled:
		_units_settled = true
		_cam_kick = maxf(_cam_kick, 0.056)
		_spawn_sparks(_world_to_screen(Vector3(_units_rest_pos.x, 0.05, _units_rest_pos.z + 0.44)), 16, _accent_color())

	# 3. Subtle damped camera impact kick
	if _scene_built:
		_cam_kick *= exp(-12.0 * (1.0 / 60.0))
		if t >= ROLL_DURATION - 0.02:
			_cam_kick = 0.0
		var kick_off := Vector3(sin(t * 95.0) * _cam_kick * 0.45, -absf(cos(t * 82.0)) * _cam_kick * 0.55, 0.0)
		_cam.position = _cam_base_pos + kick_off
		_cam.look_at(_cam_look_target, Vector3.UP)

	# 4. Embossed 3D-lit wax seal slam (SEAL_SLAM_T..ROLL_DURATION)
	if t >= SEAL_SLAM_T:
		_stamp_shown = true
		var sp := clampf((t - SEAL_SLAM_T) / maxf(ROLL_DURATION - SEAL_SLAM_T, 0.08), 0.0, 1.0)
		_stamp_progress = sp
		# Tactile overshoot slam: 1.65 -> 0.93 -> 1.0
		var sc: float
		if sp < 0.52:
			var k := sp / 0.52
			sc = lerpf(1.65, 0.93, k * k)
		else:
			var k2 := (sp - 0.52) / 0.48
			sc = lerpf(0.93, 1.0, 1.0 - pow(1.0 - k2, 2.0))
		_seal_root.visible = true
		_seal_root.scale = Vector2(sc, sc)
		_seal_root.modulate.a = clampf(sp * 3.2, 0.0, 1.0)
	else:
		_stamp_shown = false
		_seal_root.visible = false
		_seal_root.modulate.a = 0.0


func _sample_die_arc(start_p: Vector3, rest_p: Vector3, floor_y: float, u: float, h1: float, h2: float) -> Vector3:
	if u <= 0.0:
		return Vector3(start_p.x, start_p.y, start_p.z)
	if u >= 1.0:
		return Vector3(rest_p.x, floor_y, rest_p.z)
	# Smooth ease-out horizontal slide so dice arrive fast and roll gently to rest
	var hx := 1.0 - pow(1.0 - u, 2.35)
	var x := lerpf(start_p.x, rest_p.x, hx)
	var z := lerpf(start_p.z, rest_p.z, hx)
	var y := floor_y
	if u < 0.44:
		var k := u / 0.44
		# Parabolic drop from start_p.y arcing over h1 down onto floor_y
		var base_y := lerpf(start_p.y, floor_y, k * k)
		var arc := 4.0 * k * (1.0 - k) * (h1 * 0.45)
		y = base_y + arc
	elif u < 0.74:
		var k := (u - 0.44) / 0.30
		y = floor_y + 4.0 * k * (1.0 - k) * (h1 * 0.56)
	else:
		var k := (u - 0.74) / 0.26
		y = floor_y + 4.0 * k * (1.0 - k) * (h2 * 0.52)
	return Vector3(x, maxf(floor_y, y), z)


func _sample_die_basis(q0: Quaternion, spin_axis: Vector3, final_basis: Basis, u: float, total_spin_rad: float) -> Basis:
	if u >= 1.0:
		return final_basis
	var target_q := final_basis.get_rotation_quaternion().normalized()
	# Fast spin in air, smoothly damping into exact target_q across final bounce
	var spin_rem := pow(1.0 - u, 2.1) * total_spin_rad
	var spin_q := Quaternion(spin_axis, spin_rem)
	var air_q := (spin_q * q0).normalized()
	var settle_w := smoothstep(0.35, 0.96, u)
	return Basis(air_q.slerp(target_q, settle_w).normalized())


func _apply_settled_pose(show_stamp: bool) -> void:
	if _scene_built:
		_prepare_roll_targets()
		_update_tier_light()
		_tens_die.position = Vector3(_tens_rest_pos.x, _tens_final_y, _tens_rest_pos.z)
		_tens_die.basis = _tens_final_basis
		_units_die.position = Vector3(_units_rest_pos.x, _units_final_y, _units_rest_pos.z)
		_units_die.basis = _units_final_basis
		_update_shadow(_tens_shadow, _tens_die.position)
		_update_shadow(_units_shadow, _units_die.position)
		_cam.position = _cam_base_pos
		_cam.look_at(_cam_look_target, Vector3.UP)
		_set_vp_once()
	_layout_overlay()
	_stamp_shown = show_stamp
	_stamp_progress = 1.0
	if is_instance_valid(_seal_root):
		_seal_root.visible = show_stamp
		_seal_root.scale = Vector2.ONE
		_seal_root.modulate.a = 1.0 if show_stamp else 0.0


func _prepare_roll_targets() -> void:
	var tens_face_idx := _value_to_face_index(_tens_final / 10)
	var units_face_idx := _value_to_face_index(_units_final)

	# Aim winning faces directly into the elevated tabletop camera (~37° elevation) with natural slight yaw variance!
	var aim_tens := Vector3(0.18, 0.64, 0.75).normalized()
	var aim_units := Vector3(-0.08, 0.64, 0.76).normalized()
	_tens_final_basis = _basis_orient_face_to(tens_face_idx, aim_tens, deg_to_rad(-8.0))
	_units_final_basis = _basis_orient_face_to(units_face_idx, aim_units, deg_to_rad(6.0))

	_tens_final_y = _compute_floor_y(_tens_final_basis)
	_units_final_y = _compute_floor_y(_units_final_basis)
	_tens_rest_pos.y = _tens_final_y
	_units_rest_pos.y = _units_final_y

	_tens_spin_q0 = Quaternion(Vector3(0.7, 0.5, 0.3).normalized(), _rng.randf_range(0.0, TAU)).normalized()
	_units_spin_q0 = Quaternion(Vector3(-0.5, 0.7, 0.4).normalized(), _rng.randf_range(0.0, TAU)).normalized()
	_tens_spin_axis = Vector3(_rng.randf_range(0.45, 0.9), _rng.randf_range(0.35, 0.8), _rng.randf_range(-0.5, 0.6)).normalized()
	_units_spin_axis = Vector3(_rng.randf_range(-0.9, -0.4), _rng.randf_range(0.4, 0.85), _rng.randf_range(-0.6, 0.5)).normalized()


func _value_to_face_index(val_0_to_9: int) -> int:
	var v := clampi(val_0_to_9, 0, 9)
	# Even values (0,2,4,6,8) live on upper kites 0..4; odd values (1,3,5,7,9) on lower kites 5..9
	if v % 2 == 0:
		return v / 2
	return 5 + (v / 2)


func _basis_orient_face_to(face_idx: int, target_n: Vector3, roll_rad: float) -> Basis:
	var fi := clampi(face_idx, 0, 9)
	var b_local := Basis(_face_rights[fi], _face_ups[fi], _face_normals[fi])
	var t_n := target_n.normalized()
	var t_u := (Vector3.UP - t_n * Vector3.UP.dot(t_n)).normalized()
	var t_r := t_u.cross(t_n).normalized()
	if absf(roll_rad) > 0.0001:
		var q_roll := Quaternion(t_n, roll_rad)
		t_u = (q_roll * t_u).normalized()
		t_r = (q_roll * t_r).normalized()
	var b_target := Basis(t_r, t_u, t_n)
	return (b_target * b_local.transposed()).orthonormalized()


func _compute_floor_y(b: Basis) -> float:
	var min_y := 0.0
	for v: Vector3 in _die_verts_local:
		var wy := (b * v).y
		if wy < min_y:
			min_y = wy
	return -min_y


func _set_vp_active(active: bool) -> void:
	if is_instance_valid(_vp):
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_ONCE


func _set_vp_once() -> void:
	if is_instance_valid(_vp):
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _ensure_ui() -> void:
	if is_instance_valid(_overlay):
		return

	if not _headless_mode:
		_build_3d_stage()

	_overlay = Control.new()
	_overlay.name = "DiceOverlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_sparks)
	add_child(_overlay)

	# Embossed 3D-lit wax seal stamp container (ZERO flat 2D blob!)
	_seal_root = Control.new()
	_seal_root.name = "WaxSealStamp"
	_seal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal_root.visible = false
	_overlay.add_child(_seal_root)

	_seal_tex_rect = TextureRect.new()
	_seal_tex_rect.name = "SealTexture"
	_seal_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_seal_root.add_child(_seal_tex_rect)

	_seal_num_lbl = Label.new()
	_seal_num_lbl.name = "SealNumber"
	_seal_num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seal_num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seal_num_lbl.add_theme_font_override("font", _font_display if _font_display != null else ThemeDB.fallback_font)
	_seal_num_lbl.add_theme_color_override("font_color", Color("#fff9ef"))
	_seal_num_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.03, 0.02, 0.94))
	_seal_num_lbl.add_theme_constant_override("outline_size", 7)
	_seal_num_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_seal_num_lbl.add_theme_constant_override("shadow_offset_x", 0)
	_seal_num_lbl.add_theme_constant_override("shadow_offset_y", 3)
	_seal_root.add_child(_seal_num_lbl)

	_seal_tier_lbl = Label.new()
	_seal_tier_lbl.name = "SealTier"
	_seal_tier_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal_tier_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seal_tier_lbl.add_theme_font_override("font", _font_display if _font_display != null else ThemeDB.fallback_font)
	_seal_tier_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_seal_tier_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_seal_root.add_child(_seal_tier_lbl)

	_seal_tgt_lbl = Label.new()
	_seal_tgt_lbl.name = "SealTarget"
	_seal_tgt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal_tgt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seal_tgt_lbl.add_theme_font_override("font", _font_body if _font_body != null else ThemeDB.fallback_font)
	_seal_tgt_lbl.add_theme_color_override("font_color", Color("#d2c8b8"))
	_seal_tgt_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.90))
	_seal_tgt_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_seal_root.add_child(_seal_tgt_lbl)

	_layout_overlay()
	_sync_stamp_content()


func _layout_overlay() -> void:
	if not is_instance_valid(_seal_root):
		return
	var w := size.x if size.x > 40.0 else custom_minimum_size.x
	var h := size.y if size.y > 40.0 else custom_minimum_size.y

	var seal_d := clampf(minf(w * 0.25, h * 0.58), 86.0, 124.0)
	var seal_cx := w * 0.82
	var seal_cy := h * 0.36

	_seal_root.size = Vector2(seal_d + 46.0, h)
	_seal_root.position = Vector2(seal_cx - _seal_root.size.x * 0.5, 0.0)
	_seal_root.pivot_offset = Vector2(_seal_root.size.x * 0.5, seal_cy)

	var rw := _seal_root.size.x
	_seal_tex_rect.size = Vector2(seal_d, seal_d)
	_seal_tex_rect.position = Vector2((rw - seal_d) * 0.5, seal_cy - seal_d * 0.5)
	_seal_tex_rect.pivot_offset = _seal_tex_rect.size * 0.5
	_seal_tex_rect.rotation_degrees = -4.0

	var num_fsz := maxi(28, int(round(seal_d * 0.39)))
	_seal_num_lbl.add_theme_font_size_override("font_size", num_fsz)
	_seal_num_lbl.size = Vector2(seal_d, seal_d * 0.68)
	_seal_num_lbl.position = Vector2((rw - seal_d) * 0.5 + 1.0, seal_cy - seal_d * 0.35)

	var tier_fsz := maxi(17, int(round(clampf(h * 0.115, 17.0, 23.0))))
	_seal_tier_lbl.add_theme_font_size_override("font_size", tier_fsz)
	_seal_tier_lbl.size = Vector2(rw, tier_fsz + 8.0)
	_seal_tier_lbl.position = Vector2(0.0, seal_cy + seal_d * 0.50 + 6.0)

	var tgt_fsz := maxi(14, int(round(clampf(h * 0.09, 14.0, 18.0))))
	_seal_tgt_lbl.add_theme_font_size_override("font_size", tgt_fsz)
	_seal_tgt_lbl.size = Vector2(rw, tgt_fsz + 6.0)
	_seal_tgt_lbl.position = Vector2(0.0, _seal_tier_lbl.position.y + tier_fsz + 5.0)

	if is_instance_valid(_vp) and _vp.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _sync_stamp_content() -> void:
	if not is_instance_valid(_seal_num_lbl):
		return
	var total := _tens_final + _units_final
	if total == 0:
		total = 100
	_seal_num_lbl.text = "%02d" % total if total < 100 else "100"
	var short_lbl := _label_text if not _label_text.is_empty() else _tier.to_upper()
	_seal_tier_lbl.text = short_lbl
	_seal_tgt_lbl.text = "目标 ≤ %d" % _target if _target > 0 else ""

	var use_gold := _tier in ["critical", "crit", "extreme", "hard", "success"]
	_seal_tex_rect.texture = _wax_gold_tex if use_gold else _wax_crimson_tex
	if _tier == "success":
		_seal_tex_rect.self_modulate = Color(0.86, 0.96, 0.92, 1.0)
	elif _tier == "fumble":
		_seal_tex_rect.self_modulate = Color(1.0, 0.72, 0.72, 1.0)
	else:
		_seal_tex_rect.self_modulate = Color.WHITE

	var acc := _accent_color()
	_seal_tier_lbl.add_theme_color_override("font_color", acc.lightened(0.28))


func _build_3d_stage() -> void:
	if _scene_built:
		return
	_scene_built = true

	_vp_container = SubViewportContainer.new()
	_vp_container.name = "Dice3DContainer"
	_vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_vp = SubViewport.new()
	_vp.name = "Dice3DViewport"
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.handle_input_locally = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_vp.size = Vector2i(540, 206)
	_vp_container.add_child(_vp)

	# Dedicated procedural sky IBL for crisp metallic bevel reflections (keeps transparent_bg clear!)
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#d8ccb4")
	sky_mat.sky_horizon_color = Color("#4d4454")
	sky_mat.ground_horizon_color = Color("#261a24")
	sky_mat.ground_bottom_color = Color("#0c0910")
	sky.sky_material = sky_mat
	env.sky = sky
	world_env.environment = env
	_vp.add_child(world_env)

	# 3-Point Gothic Studio Lighting (raking key + cool rim + side-rear tier accent so faces stay deep!)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-52.0, -52.0, 0.0)
	key_light.light_color = Color("#fff1d6")
	key_light.light_energy = 2.05
	_vp.add_child(key_light)

	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(-2.8, 2.2, -2.0)
	rim_light.light_color = Color("#8fb8e6")
	rim_light.light_energy = 3.6
	rim_light.omni_range = 10.0
	_vp.add_child(rim_light)

	_tier_light = OmniLight3D.new()
	_tier_light.position = Vector3(2.8, 2.0, -1.4)
	_tier_light.light_color = Color("#f0c86e")
	_tier_light.light_energy = 2.2
	_tier_light.omni_range = 9.0
	_vp.add_child(_tier_light)

	# Tabletop camera angled cleanly at ~34° elevation looking slightly right to reserve seal zone
	_cam = Camera3D.new()
	_cam.fov = 33.0
	_cam.near = 0.2
	_cam.far = 30.0
	_cam.position = _cam_base_pos
	_vp.add_child(_cam)
	_cam.look_at(_cam_look_target, Vector3.UP)

	# Build engraved numeral atlas SubViewports (cached per widget, UPDATE_ONCE!)
	_tens_atlas_vp = _create_numeral_atlas_vp(true)
	_units_atlas_vp = _create_numeral_atlas_vp(false)
	_vp.add_child(_tens_atlas_vp)
	_vp.add_child(_units_atlas_vp)

	# Build planar beveled pentagonal trapezohedron d10 mesh + face basis lookup
	var d10_mesh := _build_beveled_d10_mesh()

	# Tens Die (d100): lacquered blood-crimson obsidian + burnished antique-gold metallic bevels
	var tens_bevel_mat := StandardMaterial3D.new()
	tens_bevel_mat.albedo_color = Color("#d8b263")
	tens_bevel_mat.metallic = 0.90
	tens_bevel_mat.roughness = 0.22
	var tens_face_mat := StandardMaterial3D.new()
	tens_face_mat.albedo_texture = _tens_atlas_vp.get_texture()
	tens_face_mat.metallic = 0.06
	tens_face_mat.roughness = 0.56
	tens_face_mat.clearcoat_enabled = false
	tens_face_mat.emission_enabled = true
	tens_face_mat.emission_texture = _tens_atlas_vp.get_texture()
	tens_face_mat.emission_energy_multiplier = 0.50

	_tens_die = MeshInstance3D.new()
	_tens_die.name = "TensDie3D"
	_tens_die.mesh = d10_mesh
	_tens_die.set_surface_override_material(0, tens_bevel_mat)
	_tens_die.set_surface_override_material(1, tens_face_mat)
	_vp.add_child(_tens_die)

	# Units Die (d10): burnished gunmetal-obsidian + brushed silver-ivory metallic bevels
	var units_bevel_mat := StandardMaterial3D.new()
	units_bevel_mat.albedo_color = Color("#cad0db")
	units_bevel_mat.metallic = 0.92
	units_bevel_mat.roughness = 0.16
	var units_face_mat := StandardMaterial3D.new()
	units_face_mat.albedo_texture = _units_atlas_vp.get_texture()
	units_face_mat.metallic = 0.02
	units_face_mat.roughness = 0.62
	units_face_mat.clearcoat_enabled = false
	units_face_mat.emission_enabled = true
	units_face_mat.emission_texture = _units_atlas_vp.get_texture()
	units_face_mat.emission_energy_multiplier = 0.54

	_units_die = MeshInstance3D.new()
	_units_die.name = "UnitsDie3D"
	_units_die.mesh = d10_mesh
	_units_die.set_surface_override_material(0, units_bevel_mat)
	_units_die.set_surface_override_material(1, units_face_mat)
	_vp.add_child(_units_die)

	# Grounded soft elliptical radial contact shadow planes (alpha-blended cleanly on transparent_bg!)
	_tens_shadow = _make_shadow_plane()
	_units_shadow = _make_shadow_plane()
	_vp.add_child(_tens_shadow)
	_vp.add_child(_units_shadow)

	_prepare_roll_targets()
	_update_tier_light()


func _make_shadow_plane() -> MeshInstance3D:
	var quad := PlaneMesh.new()
	quad.size = Vector2(1.72, 1.50)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float alpha_mul : hint_range(0.0, 1.0) = 0.65;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p * vec2(0.95, 1.12));
	float a = smoothstep(1.0, 0.12, r) * alpha_mul;
	ALBEDO = vec3(0.01, 0.008, 0.015);
	ALPHA = a;
}
"""
	mat.shader = sh
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.004, 0.0)
	return mi


func _update_shadow(shadow_mi: MeshInstance3D, die_pos: Vector3) -> void:
	if not is_instance_valid(shadow_mi):
		return
	var h_above := maxf(die_pos.y - 0.50, 0.0)
	var sc := lerpf(1.0, 1.38, clampf(h_above / 1.4, 0.0, 1.0))
	shadow_mi.position = Vector3(die_pos.x + 0.06, 0.004, die_pos.z + 0.08)
	shadow_mi.scale = Vector3(sc, 1.0, sc)
	var sm := shadow_mi.material_override as ShaderMaterial
	if sm != null:
		sm.set_shader_parameter("alpha_mul", lerpf(0.68, 0.22, clampf(h_above / 1.35, 0.0, 1.0)))


func _update_tier_light() -> void:
	if not is_instance_valid(_tier_light):
		return
	_tier_light.light_color = _accent_color().lightened(0.22)
	_tier_light.light_energy = 2.8 if _tier in ["crit", "critical", "fumble"] else 1.9


func _create_numeral_atlas_vp(is_tens: bool) -> SubViewport:
	var avp := SubViewport.new()
	avp.size = Vector2i(ATLAS_COLS * CELL_PX, ATLAS_ROWS * CELL_PX)
	avp.transparent_bg = false
	avp.render_target_update_mode = SubViewport.UPDATE_ONCE
	avp.disable_3d = true

	var drawer := Control.new()
	drawer.size = Vector2(avp.size)
	var font := _font_display if _font_display != null else ThemeDB.fallback_font
	drawer.draw.connect(func() -> void:
		for fi in 10:
			var col := fi % ATLAS_COLS
			var row := fi / ATLAS_COLS
			var ox := float(col * CELL_PX)
			var oy := float(row * CELL_PX)
			var rect := Rect2(ox, oy, CELL_PX, CELL_PX)
			# Deep lacquered obsidian-crimson (tens) or midnight navy-gunmetal (units) face enamel
			var base_c := Color("#2a0910") if is_tens else Color("#0d121c")
			var core_c := Color("#561220") if is_tens else Color("#1c2638")
			var gold_c := Color("#f5d484") if is_tens else Color("#f0f4fa")
			drawer.draw_rect(rect, base_c, true)
			# Soft inner radial enamel sheen
			var cx := ox + CELL_PX * 0.5
			var cy := oy + CELL_PX * 0.52
			for step: float in [0.92, 0.72, 0.52, 0.34]:
				var mix_t: float = 1.0 - step
				drawer.draw_circle(Vector2(cx, cy), CELL_PX * 0.54 * step, base_c.lerp(core_c, mix_t * 0.92))
			# Subtle engraved kite-border inlay matching mesh UVs
			var inlay_col := Color(gold_c.r, gold_c.g, gold_c.b, 0.36)
			var pts := PackedVector2Array([
				Vector2(cx, oy + 20.0),
				Vector2(ox + CELL_PX - 22.0, cy + 28.0),
				Vector2(cx, oy + CELL_PX - 20.0),
				Vector2(ox + 22.0, cy + 28.0),
			])
			for k in 4:
				drawer.draw_line(pts[k], pts[(k + 1) % 4], inlay_col, 2.5, true)

			# Exact numeral value mapped to face fi (even -> 0,2,4,6,8 upper; odd -> 1,3,5,7,9 lower)
			var d_val := (fi * 2) if fi < 5 else ((fi - 5) * 2 + 1)
			var txt := ("%02d" % (d_val * 10)) if is_tens else str(d_val)
			var fsz := 94 if is_tens else 118
			var tsz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
			var tp := Vector2(cx - tsz.x * 0.5, cy + tsz.y * 0.30 + (8.0 if is_tens else 10.0))
			# Engraved recess shadow + crisp metallic gold/ivory inlaid numeral
			drawer.draw_string(font, tp + Vector2(0.0, 5.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.0, 0.0, 0.0, 0.85))
			drawer.draw_string(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, gold_c)
			# Real tabletop d10 dot mark below 6 and 9 so orientation is unambiguous!
			if (not is_tens) and (d_val == 6 or d_val == 9):
				drawer.draw_circle(Vector2(cx, tp.y + 18.0), 6.5, gold_c)
	)
	avp.add_child(drawer)
	return avp


func _build_beveled_d10_mesh() -> ArrayMesh:
	# Mathematically planar pentagonal trapezohedron: y_e = H * (1 - cos 36°) / (1 + cos 36°)
	var n := 5
	var cos36 := cos(PI / 5.0)
	var ye := DIE_H * (1.0 - cos36) / (1.0 + cos36)
	var top_a := Vector3(0.0, DIE_H, 0.0)
	var bot_a := Vector3(0.0, -DIE_H, 0.0)

	var eq_hi: Array[Vector3] = []
	var eq_lo: Array[Vector3] = []
	_die_verts_local.clear()
	_die_verts_local.append(top_a)
	_die_verts_local.append(bot_a)
	for i in n:
		var ah := (float(i) / float(n)) * TAU
		var al := ah + PI / float(n)
		var vh := Vector3(sin(ah) * DIE_R, ye, cos(ah) * DIE_R)
		var vl := Vector3(sin(al) * DIE_R, -ye, cos(al) * DIE_R)
		eq_hi.append(vh)
		eq_lo.append(vl)
		_die_verts_local.append(vh)
		_die_verts_local.append(vl)

	var st_bevel := SurfaceTool.new()
	st_bevel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_face := SurfaceTool.new()
	st_face.begin(Mesh.PRIMITIVE_TRIANGLES)

	_face_normals.clear()
	_face_ups.clear()
	_face_rights.clear()

	# Collect 10 planar kites in [apex, right, opposite_eq, left] winding so outward normal faces outside
	var kites: Array[Array] = []
	for i in n:
		var inxt := (i + 1) % n
		# Upper kite: apex = top_a, opp = eq_lo[i]
		kites.append([top_a, eq_hi[inxt], eq_lo[i], eq_hi[i]])
	for i in n:
		var inxt := (i + 1) % n
		# Lower kite: apex = bot_a, opp = eq_hi[inxt]
		kites.append([bot_a, eq_lo[i], eq_hi[inxt], eq_lo[inxt]])

	for fi in 10:
		var k: Array = kites[fi]
		var v0 := k[0] as Vector3 # apex
		var v1 := k[1] as Vector3
		var v2 := k[2] as Vector3 # opposite equatorial vertex (widest bottom of numeral!)
		var v3 := k[3] as Vector3
		var center := (v0 + v1 + v2 + v3) * 0.25
		var n_out := (v1 - v0).cross(v2 - v0).normalized()
		if n_out.dot(center) < 0.0:
			n_out = -n_out
			# Swap v1 and v3 to keep counter-clockwise front-face winding!
			var tmp := v1
			v1 = v3
			v3 = tmp

		# Ensure upright text orientation: apex at TOP of texture UV (v_min), wide equator toward BOTTOM (v_max)!
		var up_dir := (v0 - center).normalized()
		up_dir = (up_dir - n_out * up_dir.dot(n_out)).normalized()
		var right_dir := up_dir.cross(n_out).normalized()
		# Check right_dir matches v1 (right side when viewed from outside)
		if (v1 - center).dot(right_dir) < 0.0:
			var t2 := v1
			v1 = v3
			v3 = t2

		_face_normals.append(n_out)
		_face_ups.append(up_dir)
		_face_rights.append(right_dir)

		# Inset planar face raised slightly outward along n_out -> crisp 4-sided beveled specular rim!
		var iv0 := center + (v0 - center) * DIE_BEVEL_INSET + n_out * DIE_BEVEL_LIFT
		var iv1 := center + (v1 - center) * DIE_BEVEL_INSET + n_out * DIE_BEVEL_LIFT
		var iv2 := center + (v2 - center) * DIE_BEVEL_INSET + n_out * DIE_BEVEL_LIFT
		var iv3 := center + (v3 - center) * DIE_BEVEL_INSET + n_out * DIE_BEVEL_LIFT

		# Surface 0: 4 chamfered metallic bevel quads around the kite (CW outward winding for Godot 4)
		var outer := [v0, v1, v2, v3]
		var inner := [iv0, iv1, iv2, iv3]
		for e in 4:
			var en := (e + 1) % 4
			var oa := outer[e] as Vector3
			var ob := outer[en] as Vector3
			var ib := inner[en] as Vector3
			var ia := inner[e] as Vector3
			var bn := (ia - oa).cross(ob - oa).normalized()
			var b_mid := (oa + ob + ia + ib) * 0.25
			if bn.dot(b_mid) < 0.0:
				bn = -bn
			_push_tri_checked(st_bevel, oa, ob, ib, bn, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
			_push_tri_checked(st_bevel, oa, ib, ia, bn, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)

		# Surface 1: Inner engraved kite face mapped strictly to atlas cell fi
		var col := fi % ATLAS_COLS
		var row := fi / ATLAS_COLS
		var u0 := float(col) / float(ATLAS_COLS)
		var v_0 := float(row) / float(ATLAS_ROWS)
		var uw := 1.0 / float(ATLAS_COLS)
		var vh := 1.0 / float(ATLAS_ROWS)
		var uv_top := Vector2(u0 + uw * 0.50, v_0 + vh * 0.08)
		var uv_r := Vector2(u0 + uw * 0.90, v_0 + vh * 0.62)
		var uv_bot := Vector2(u0 + uw * 0.50, v_0 + vh * 0.92)
		var uv_l := Vector2(u0 + uw * 0.10, v_0 + vh * 0.62)
		# Verify winding matches n_out so culling keeps every front face visible
		_push_tri_checked(st_face, iv0, iv1, iv2, n_out, uv_top, uv_r, uv_bot)
		_push_tri_checked(st_face, iv0, iv2, iv3, n_out, uv_top, uv_bot, uv_l)

	var mesh := ArrayMesh.new()
	st_bevel.commit(mesh)
	st_face.commit(mesh)
	return mesh


func _push_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, uva: Vector2, uvb: Vector2, uvc: Vector2) -> void:
	st.set_normal(n); st.set_uv(uva); st.add_vertex(a)
	st.set_normal(n); st.set_uv(uvb); st.add_vertex(b)
	st.set_normal(n); st.set_uv(uvc); st.add_vertex(c)


func _push_tri_checked(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, uva: Vector2, uvb: Vector2, uvc: Vector2) -> void:
	# Godot 4 uses clockwise front-face winding in right-handed space: (b-a)x(c-a) points inward for front faces.
	if (b - a).cross(c - a).dot(n) > 0.0:
		_push_tri(st, a, c, b, n, uva, uvc, uvb)
	else:
		_push_tri(st, a, b, c, n, uva, uvb, uvc)


func _world_to_screen(world_p: Vector3) -> Vector2:
	if _scene_built and is_instance_valid(_cam) and is_instance_valid(_vp):
		var p2 := _cam.unproject_position(world_p)
		var sx := size.x / maxf(float(_vp.size.x), 1.0)
		var sy := size.y / maxf(float(_vp.size.y), 1.0)
		return Vector2(p2.x * sx, p2.y * sy)
	var w := size.x if size.x > 10.0 else custom_minimum_size.x
	var h := size.y if size.y > 10.0 else custom_minimum_size.y
	return Vector2(w * 0.34, h * 0.56)


func _accent_color() -> Color:
	match _tier:
		"critical", "crit":
			return Color("#f0c862")
		"extreme", "hard":
			return Color("#d8b468")
		"success":
			return Color("#5bc4aa")
		"fumble":
			return Color("#e03848")
		_:
			return Color("#c43e4c")


func _spawn_sparks(origin: Vector2, count: int, col: Color) -> void:
	var cap := mini(count, maxi(0, 28 - _sparks.size()))
	for _i in cap:
		var ang := _rng.randf_range(0.0, TAU)
		var spd := _rng.randf_range(65.0, 210.0)
		_sparks.append({
			"pos": origin,
			"vel": Vector2(cos(ang), sin(ang)) * spd - Vector2(0.0, 55.0),
			"life": _rng.randf_range(0.55, 1.0),
			"sz": _rng.randf_range(2.0, 4.4),
			"col": col.lightened(_rng.randf_range(0.15, 0.45)),
		})


func _update_sparks(dt: float) -> void:
	var alive: Array[Dictionary] = []
	for sp: Dictionary in _sparks:
		sp["life"] = float(sp["life"]) - dt * 2.4
		if float(sp["life"]) > 0.0:
			sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * dt
			sp["vel"] = (sp["vel"] as Vector2) * (1.0 - dt * 2.6) + Vector2(0.0, 120.0 * dt)
			alive.append(sp)
	_sparks = alive


func _draw_sparks() -> void:
	for sp: Dictionary in _sparks:
		var lf := clampf(float(sp["life"]), 0.0, 1.0)
		var c: Color = sp["col"] as Color
		var p := sp["pos"] as Vector2
		var r := float(sp["sz"]) * lf
		_overlay.draw_circle(p, r * 2.2, Color(c.r, c.g, c.b, lf * 0.25))
		_overlay.draw_circle(p, r, Color(c.r, c.g, c.b, lf))
