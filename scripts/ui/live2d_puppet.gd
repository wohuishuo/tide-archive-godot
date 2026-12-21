class_name Live2DPuppet
extends Node
## Native Godot 4.7.2 Pristine Continuous-Mesh Skeleton2D Live2D Engine.
## Preserves 100% untouched, razor-sharp original anime artwork packed inside art/puppets/<id>_atlas.png,
## meshed into a dense continuous Delaunay-triangulated Polygon2D mesh (400–550+ smooth triangles)
## skinned with continuous Gaussian/harmonic weights across a hierarchical Skeleton2D / Bone2D rig.
## Supports silky dignified VN motion (chest breathing, pointer head tilt/nod, 2nd-order hair/coat spring sway,
## speaking cadence bounce synced to VO amplitude) + optional REAL artist-drawn blink/mouth overlay crossfades
## (zero synthetic OpenCV mouth ovals, zero blurry eyelid smears over glasses).

const PUPPETS_DIR := "res://art/puppets"
const MAX_CACHED_MANIFESTS := 24
const MAX_CACHED_ATLASES := 10

# Shared static LRU caches across all Live2DPuppet instances (zero main-thread PNG/JSON stalls on swaps).
static var _resolved_id_cache: Dictionary = {} # raw_id -> resolved cid ("" cached too)
static var _manifest_cache: Dictionary = {} # cid -> parsed Dictionary (human weights pre-sanitized!)
static var _manifest_lru: Array[String] = []
static var _atlas_tex_cache: Dictionary = {} # cid -> ImageTexture
static var _atlas_lru: Array[String] = []
static var _overlay_tex_cache: Dictionary = {} # cid -> {blink: Texture2D/null, mouth: Texture2D/null}

var _puppet_id: String = ""
var _canvas_size: Vector2i = Vector2i(512, 686)
var _atlas_tex: Texture2D
var _viewport: SubViewport
var _stage_root: Node2D
var _skeleton: Skeleton2D
var _work_verts: PackedVector2Array = PackedVector2Array()

var _bones: Dictionary = {} # String -> Bone2D
var _bone_rest_pos: Dictionary = {} # String -> Vector2
var _bone_rest_rot: Dictionary = {} # String -> float
var _bone_rest_scale: Dictionary = {} # String -> Vector2

var _parts: Dictionary = {} # String -> Dictionary {node, rest_verts, pivot, bone, z, kind}
var _part_count: int = 0
var _triangle_count: int = 0
var _meta: Dictionary = {}
var _landmarks: Dictionary = {}
var _head_rest_canvas_pos: Vector2 = Vector2(256.0, 200.0)
var _loaded: bool = false
var _continuous_mode: bool = true
var _monster_mode: bool = false
var _archetype: String = "humanoid_brute"

# Optional real artist-drawn diff overlays (ONLY mounted if real PNGs exist — NEVER synthetic!)
var _blink_overlay_node: Sprite2D
var _mouth_overlay_node: Sprite2D

# Live2D parameter bank (silky commercial VN ranges)
var params: Dictionary = {
	"ParamAngleX": 0.0, # -30..+30 deg yaw
	"ParamAngleY": 0.0, # -30..+30 deg pitch
	"ParamAngleZ": 0.0, # -30..+30 deg roll
	"ParamBodyAngleX": 0.0, # -10..+10 deg torso sway
	"ParamBreath": 0.0, # 0..1 breathing cycle
	"ParamEyeLOpen": 1.0, # 0 closed .. 1 open (drives real artist overlay only if present)
	"ParamEyeROpen": 1.0,
	"ParamEyeBallX": 0.0,
	"ParamEyeBallY": 0.0,
	"ParamMouthOpenY": 0.0, # 0 closed .. 1 open (drives real artist overlay + gentle speaking bounce)
	"ParamHairFront": 0.0,
	"ParamHairSide": 0.0,
	"ParamHairBack": 0.0,
	"ParamArmL": 0.0,
	"ParamArmR": 0.0,
	"ParamSpeakBounce": 0.0,
}

# 2nd-order damped pendulum spring states (pos, vel)
var _spr_hair_top: Vector2 = Vector2.ZERO
var _spr_hair_l: Vector2 = Vector2.ZERO
var _spr_hair_r: Vector2 = Vector2.ZERO
var _spr_arm_l: Vector2 = Vector2.ZERO
var _spr_arm_r: Vector2 = Vector2.ZERO
var _spr_speak: Vector2 = Vector2.ZERO
var _prev_angle_x: float = 0.0
var _prev_angle_z: float = 0.0
var _time: float = 0.0
var _deform_enabled: bool = true
var _last_viewport_active: bool = false


static func clear_caches() -> void:
	_resolved_id_cache.clear()
	_manifest_cache.clear()
	_manifest_lru.clear()
	_atlas_tex_cache.clear()
	_atlas_lru.clear()
	_overlay_tex_cache.clear()


static func has_puppet(char_id: String) -> bool:
	var cid := _resolve_puppet_id(char_id)
	return not cid.is_empty()


static func _touch_lru(lru: Array[String], key: String, cap: int, cache: Dictionary) -> void:
	lru.erase(key)
	lru.append(key)
	while lru.size() > cap:
		var evict: String = lru.pop_front()
		cache.erase(evict)


static func _resolve_puppet_id(raw_id: String) -> String:
	var base := raw_id.strip_edges()
	if base.is_empty():
		return ""
	if base.begins_with("res://art/"):
		base = base.trim_prefix("res://art/").get_basename()
	if _resolved_id_cache.has(base):
		return str(_resolved_id_cache[base])
	var cands: Array[String] = [base]
	if not base.begins_with("cast_"):
		cands.append("cast_" + base)
	if not base.begins_with("npc_"):
		cands.append("npc_" + base)
	for cid: String in cands:
		var json_p := "%s/%s_puppet.json" % [PUPPETS_DIR, cid]
		var atlas_p := "%s/%s_atlas.png" % [PUPPETS_DIR, cid]
		if (FileAccess.file_exists(json_p) and FileAccess.file_exists(atlas_p)) or (ResourceLoader.exists(json_p) and ResourceLoader.exists(atlas_p)):
			_resolved_id_cache[base] = cid
			return cid
	_resolved_id_cache[base] = ""
	return ""


static func _load_manifest_cached(cid: String) -> Dictionary:
	if _manifest_cache.has(cid):
		_touch_lru(_manifest_lru, cid, MAX_CACHED_MANIFESTS, _manifest_cache)
		return _manifest_cache[cid] as Dictionary
	var json_path := "%s/%s_puppet.json" % [PUPPETS_DIR, cid]
	var raw_json := FileAccess.get_file_as_string(json_path)
	if raw_json.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(raw_json)
	if not (parsed is Dictionary):
		return {}
	var data := parsed as Dictionary
	var mode_str := str(data.get("mode", "")).strip_edges().to_lower()
	if mode_str != "monster_continuous":
		_sanitize_human_face_weights(data)
	_manifest_cache[cid] = data
	_touch_lru(_manifest_lru, cid, MAX_CACHED_MANIFESTS, _manifest_cache)
	return data


static func _load_atlas_cached(cid: String) -> Texture2D:
	if _atlas_tex_cache.has(cid):
		_touch_lru(_atlas_lru, cid, MAX_CACHED_ATLASES, _atlas_tex_cache)
		return _atlas_tex_cache[cid] as Texture2D
	var atlas_path := "%s/%s_atlas.png" % [PUPPETS_DIR, cid]
	var tex: Texture2D = null
	var atlas_bytes := FileAccess.get_file_as_bytes(atlas_path)
	if not atlas_bytes.is_empty():
		var atlas_img := Image.new()
		if atlas_img.load_png_from_buffer(atlas_bytes) == OK and not atlas_img.is_empty():
			tex = ImageTexture.create_from_image(atlas_img)
	elif ResourceLoader.exists(atlas_path):
		tex = load(atlas_path) as Texture2D
	if tex != null:
		_atlas_tex_cache[cid] = tex
		_touch_lru(_atlas_lru, cid, MAX_CACHED_ATLASES, _atlas_tex_cache)
	return tex


static func _sanitize_human_face_weights(data: Dictionary) -> void:
	# Lock core facial ellipse (eyes, brows, nose, mouth, glasses frames) cleanly to Head bone
	# so Head/Neck/Chest/HairSide spring motion never stretches jaws, wobbles wire rims, or drifts shaders.
	var meta_v: Variant = data.get("meta", {})
	if not (meta_v is Dictionary):
		return
	var meta := meta_v as Dictionary
	var lm: Dictionary = (meta["landmarks"] as Dictionary) if (meta.has("landmarks") and meta["landmarks"] is Dictionary) else meta
	var el_v: Variant = lm.get("eye_l", [])
	var er_v: Variant = lm.get("eye_r", [])
	var mo_v: Variant = lm.get("mouth", [])
	if not (el_v is Array and (el_v as Array).size() >= 4 and er_v is Array and (er_v as Array).size() >= 4 and mo_v is Array and (mo_v as Array).size() >= 4):
		return
	var csz: Variant = data.get("canvas_size", [1024, 1372])
	var cw := maxf(float(csz[0]), 64.0) if (csz is Array and (csz as Array).size() >= 2) else 1024.0
	var ch := maxf(float(csz[1]), 64.0) if (csz is Array and (csz as Array).size() >= 2) else 1372.0
	var el := el_v as Array
	var er := er_v as Array
	var mo := mo_v as Array
	var has_glasses := bool(lm.get("has_glasses", false))

	var x0 := minf(float(el[0]), float(er[0])) * cw
	var x1 := maxf(float(el[2]), float(er[2])) * cw
	var cx := (x0 + x1) * 0.5
	var rx := maxf((x1 - x0) * 0.5 + (0.036 if has_glasses else 0.022) * cw, cw * 0.085)
	var y_top := minf(float(el[1]), float(er[1])) * ch - 0.034 * ch
	var y_bot := float(mo[3]) * ch + 0.028 * ch
	var cy := (y_top + y_bot) * 0.5
	var ry := maxf((y_bot - y_top) * 0.5, ch * 0.055)
	var shoulder_y_px := float(meta.get("shoulder_y", 0.38)) * ch
	var neck_y_px := float(meta.get("neck_y", 0.33)) * ch

	var parts_v: Variant = data.get("parts", [])
	if not (parts_v is Array):
		return
	for part_v: Variant in parts_v as Array:
		if not (part_v is Dictionary):
			continue
		var part := part_v as Dictionary
		var verts_v: Variant = part.get("vertices", [])
		var w_v: Variant = part.get("weights", {})
		if not (verts_v is Array and w_v is Dictionary):
			continue
		var verts := verts_v as Array
		var w_dict := w_v as Dictionary
		if not w_dict.has("Head") or not (w_dict["Head"] is Array):
			continue
		var bnames: Array[String] = []
		for k_v: Variant in w_dict.keys():
			if w_dict[k_v] is Array and (w_dict[k_v] as Array).size() == verts.size():
				bnames.append(str(k_v))
		if bnames.is_empty():
			continue

		for i in verts.size():
			var vv: Variant = verts[i]
			if not (vv is Array and (vv as Array).size() >= 2):
				continue
			var vx := float((vv as Array)[0])
			var vy := float((vv as Array)[1])

			# 1. Strip stray Hip/Spine influence strictly above shoulders so breathing never warps face/neck.
			if vy < shoulder_y_px:
				var leaked := 0.0
				for low_b: String in ["Hip", "Spine"]:
					if w_dict.has(low_b) and bnames.has(low_b):
						var arr_l := w_dict[low_b] as Array
						var lv := float(arr_l[i])
						if lv > 0.0:
							var atten := clampf((vy - (shoulder_y_px - 0.14 * ch)) / maxf(0.14 * ch, 1.0), 0.0, 1.0)
							var keep := lv * atten * atten
							leaked += lv - keep
							arr_l[i] = keep
				if leaked > 0.0:
					var recv := "Head" if vy < neck_y_px else "Chest"
					if not bnames.has(recv):
						recv = "Head"
					var arr_r := w_dict[recv] as Array
					arr_r[i] = float(arr_r[i]) + leaked

			# 2. Blend inner face + glasses core smoothly to pure Head=1.0 (zero jaw shear, zero rim wobble!).
			var dx := (vx - cx) / rx
			var dy := (vy - cy) / ry
			var d := sqrt(dx * dx + dy * dy)
			if d < 1.38:
				var lock := 1.0 - smoothstep(0.76, 1.38, d)
				for bn: String in bnames:
					var arr := w_dict[bn] as Array
					var cur_w := float(arr[i])
					if bn == "Head":
						arr[i] = lerpf(cur_w, 1.0, lock)
					else:
						arr[i] = cur_w * (1.0 - lock)

			# 3. Re-normalize vertex weights cleanly to 1.000.
			var w_sum := 0.0
			for bn: String in bnames:
				w_sum += float((w_dict[bn] as Array)[i])
			if w_sum > 0.0001:
				var inv := 1.0 / w_sum
				for bn: String in bnames:
					var arr := w_dict[bn] as Array
					arr[i] = float(arr[i]) * inv


func load_puppet(char_id: String) -> bool:
	var cid := _resolve_puppet_id(char_id)
	if cid.is_empty():
		clear(false)
		return false

	var data := _load_manifest_cached(cid)
	if data.is_empty():
		clear(false)
		return false
	var atlas := _load_atlas_cached(cid)
	if atlas == null:
		clear(false)
		return false

	# Reuse existing SubViewport & Skeleton2D when swapping characters to avoid GPU FBO thrashing!
	clear(false)
	_atlas_tex = atlas

	var csz: Variant = data.get("canvas_size", [512, 686])
	if csz is Array and (csz as Array).size() >= 2:
		_canvas_size = Vector2i(maxi(64, int(csz[0])), maxi(64, int(csz[1])))
	else:
		_canvas_size = Vector2i(512, 686)

	_puppet_id = cid
	_meta = (data.get("meta", {}) as Dictionary).duplicate(true) if data.get("meta") is Dictionary else {}
	_landmarks = _extract_landmarks(_meta)
	var mode_str := str(data.get("mode", "")).strip_edges().to_lower()
	_monster_mode = (mode_str == "monster_continuous")
	_archetype = str(_meta.get("archetype", "humanoid_brute")).strip_edges().to_lower()
	var raw_parts: Variant = data.get("parts", [])
	_continuous_mode = (mode_str == "continuous") or _monster_mode or (raw_parts is Array and (raw_parts as Array).size() <= 3)

	if not is_instance_valid(_viewport):
		_viewport = SubViewport.new()
		_viewport.name = "PuppetViewport_" + cid
		_viewport.transparent_bg = true
		_viewport.disable_3d = true
		_viewport.handle_input_locally = false
		_viewport.gui_disable_input = true
		_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_viewport)
	else:
		_viewport.name = "PuppetViewport_" + cid
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _viewport.size != _canvas_size:
		_viewport.size = _canvas_size

	if not is_instance_valid(_stage_root):
		_stage_root = Node2D.new()
		_stage_root.name = "PuppetRoot"
		_viewport.add_child(_stage_root)
	if not is_instance_valid(_skeleton):
		_skeleton = Skeleton2D.new()
		_skeleton.name = "Skeleton2D"
		_stage_root.add_child(_skeleton)

	_build_bones(data.get("bones", []))
	_build_parts(raw_parts)
	_try_mount_artist_overlays(cid, data)

	_loaded = _part_count > 0
	_last_viewport_active = true
	return _loaded


func clear(free_viewport: bool = true) -> void:
	_bones.clear()
	_bone_rest_pos.clear()
	_bone_rest_rot.clear()
	_bone_rest_scale.clear()
	_parts.clear()
	_part_count = 0
	_triangle_count = 0
	_meta.clear()
	_landmarks.clear()
	_head_rest_canvas_pos = Vector2(256.0, 200.0)
	_atlas_tex = null
	_puppet_id = ""
	_loaded = false
	_monster_mode = false
	_archetype = "humanoid_brute"
	_blink_overlay_node = null
	_mouth_overlay_node = null
	# Reset spring momenta & params so new characters never inherit prior character's sway!
	_spr_hair_top = Vector2.ZERO
	_spr_hair_l = Vector2.ZERO
	_spr_hair_r = Vector2.ZERO
	_spr_arm_l = Vector2.ZERO
	_spr_arm_r = Vector2.ZERO
	_spr_speak = Vector2.ZERO
	_prev_angle_x = 0.0
	_prev_angle_z = 0.0
	_time = 0.0
	params["ParamAngleX"] = 0.0
	params["ParamAngleY"] = 0.0
	params["ParamAngleZ"] = 0.0
	params["ParamBodyAngleX"] = 0.0
	params["ParamBreath"] = 0.5
	params["ParamEyeLOpen"] = 1.0
	params["ParamEyeROpen"] = 1.0
	params["ParamEyeBallX"] = 0.0
	params["ParamEyeBallY"] = 0.0
	params["ParamMouthOpenY"] = 0.0
	params["ParamHairFront"] = 0.0
	params["ParamHairSide"] = 0.0
	params["ParamHairBack"] = 0.0
	params["ParamArmL"] = 0.0
	params["ParamArmR"] = 0.0
	params["ParamSpeakBounce"] = 0.0

	if free_viewport:
		if is_instance_valid(_viewport):
			_viewport.queue_free()
		_viewport = null
		_stage_root = null
		_skeleton = null
		_last_viewport_active = false
	else:
		if is_instance_valid(_skeleton):
			for ch_node: Node in _skeleton.get_children():
				_skeleton.remove_child(ch_node)
				ch_node.free()
		if is_instance_valid(_stage_root):
			for ch_node: Node in _stage_root.get_children():
				if ch_node == _skeleton:
					continue
				_stage_root.remove_child(ch_node)
				ch_node.free()
		if is_instance_valid(_viewport):
			_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_last_viewport_active = false


func is_loaded() -> bool:
	return _loaded and is_instance_valid(_viewport)


func is_continuous() -> bool:
	return _continuous_mode


func is_monster_puppet() -> bool:
	return _monster_mode


func get_meta_dict() -> Dictionary:
	return _meta


func get_puppet_id() -> String:
	return _puppet_id


func get_viewport_texture() -> Texture2D:
	if is_instance_valid(_viewport):
		return _viewport.get_texture()
	return null


func set_viewport_active(active: bool) -> void:
	if not is_instance_valid(_viewport):
		return
	if active == _last_viewport_active:
		return
	_last_viewport_active = active
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED


func get_stats() -> Dictionary:
	return {
		"id": _puppet_id,
		"mode": "monster_continuous" if _monster_mode else ("continuous" if _continuous_mode else "layered"),
		"archetype": _archetype if _monster_mode else "human",
		"bones": _bones.size(),
		"parts": _part_count,
		"triangles": _triangle_count,
		"loaded": _loaded,
	}


func get_bone_names() -> PackedStringArray:
	var out := PackedStringArray()
	for k: Variant in _bones.keys():
		out.append(str(k))
	return out


func get_landmarks() -> Dictionary:
	return _landmarks


func has_blink_overlay() -> bool:
	return is_instance_valid(_blink_overlay_node)


func has_mouth_overlay() -> bool:
	return is_instance_valid(_mouth_overlay_node)


func get_canvas_size() -> Vector2i:
	return _canvas_size


func get_face_transform_uv() -> Dictionary:
	var cw := maxf(float(_canvas_size.x), 1.0)
	var ch := maxf(float(_canvas_size.y), 1.0)
	var pivot_uv := Vector2(_head_rest_canvas_pos.x / cw, _head_rest_canvas_pos.y / ch)
	if not _loaded or not _bones.has("Head"):
		return {"pivot_uv": pivot_uv, "shift_uv": Vector2.ZERO, "rot_rad": 0.0, "scale": 1.0}
	var chain: Array[String] = ["Root", "Hip", "Spine", "Chest", "Neck", "Head"]
	var xf := Transform2D.IDENTITY
	var rest_xf := Transform2D.IDENTITY
	for bn: String in chain:
		if not _bones.has(bn):
			continue
		var bone := _bones[bn] as Bone2D
		if not is_instance_valid(bone):
			continue
		var live_local := Transform2D(bone.rotation, bone.scale, 0.0, bone.position)
		var rest_local := Transform2D(float(_bone_rest_rot[bn]), _bone_rest_scale[bn] as Vector2, 0.0, _bone_rest_pos[bn] as Vector2)
		xf = xf * live_local
		rest_xf = rest_xf * rest_local
	var delta_px := xf.origin - rest_xf.origin
	# Human face-core vertices are locked cleanly to Head=1.0 -> exact 1.00 tracking!
	var weight_gain := 0.92 if _monster_mode else 1.0
	var shift_uv := Vector2((delta_px.x * weight_gain) / cw, (delta_px.y * weight_gain) / ch)
	var rot_rad := wrapf(xf.get_rotation() - rest_xf.get_rotation(), -PI, PI) * weight_gain
	var sc := maxf((xf.get_scale().x + xf.get_scale().y) * 0.5, 0.25)
	return {"pivot_uv": pivot_uv, "shift_uv": shift_uv, "rot_rad": rot_rad, "scale": sc}


func _extract_landmarks(meta: Dictionary) -> Dictionary:
	var lm: Dictionary = {}
	if meta.has("landmarks") and meta["landmarks"] is Dictionary:
		lm = (meta["landmarks"] as Dictionary).duplicate(true)
	for key: String in ["eye_l", "eye_r", "mouth", "face_center", "has_glasses", "has_mask", "has_beard", "skin_color", "lash_color"]:
		if not lm.has(key) and meta.has(key):
			lm[key] = meta[key]
	if lm.is_empty():
		var hc := _to_vec2(meta.get("head_center"), Vector2(0.50, 0.22))
		lm = {
			"eye_l": [hc.x - 0.075, hc.y + 0.025, hc.x - 0.022, hc.y + 0.048],
			"eye_r": [hc.x + 0.022, hc.y + 0.025, hc.x + 0.075, hc.y + 0.048],
			"mouth": [hc.x - 0.024, hc.y + 0.095, hc.x + 0.024, hc.y + 0.107],
			"face_center": [hc.x, hc.y + 0.055],
			"has_glasses": false,
			"has_mask": false,
			"has_beard": false,
			"skin_color": [0.92, 0.84, 0.80],
			"lash_color": [0.16, 0.13, 0.14],
		}
	return lm


func set_deform_enabled(enabled: bool) -> void:
	_deform_enabled = enabled


func apply_impulse(impulse: Vector2) -> void:
	_spr_hair_top.y += clampf(impulse.x * 1.4, -2.5, 2.5)
	_spr_hair_l.y += clampf(impulse.x * 1.8, -3.0, 3.0)
	_spr_hair_r.y += clampf(impulse.x * 1.8, -3.0, 3.0)
	_spr_arm_l.y += clampf(impulse.y * 1.1, -2.0, 2.0)
	_spr_arm_r.y += clampf(impulse.y * 1.1, -2.0, 2.0)
	_spr_speak.y += clampf(impulse.y * 0.9, -1.8, 1.8)


func set_param(param_name: String, value: float) -> void:
	params[param_name] = value


func step(dt: float, angle_x_deg: float, angle_y_deg: float, angle_z_deg: float, breath_01: float, blink_closed_01: float, gaze_xy: Vector2, mouth_open_01: float, music_pulse: float, expr: String, quality: String) -> void:
	if not _loaded or not is_instance_valid(_skeleton):
		return
	var safe_dt := clampf(dt, 0.001, 0.05)
	_time += safe_dt

	# 1. Smooth dignified commercial VN parameters
	var r_fast := 1.0 - exp(-safe_dt * 14.0)
	var r_med := 1.0 - exp(-safe_dt * 7.5)
	params["ParamAngleX"] = lerpf(float(params["ParamAngleX"]), clampf(angle_x_deg, -24.0, 24.0), r_med)
	params["ParamAngleY"] = lerpf(float(params["ParamAngleY"]), clampf(angle_y_deg, -18.0, 18.0), r_med)
	params["ParamAngleZ"] = lerpf(float(params["ParamAngleZ"]), clampf(angle_z_deg, -16.0, 16.0), r_med)
	params["ParamBodyAngleX"] = lerpf(float(params["ParamBodyAngleX"]), clampf(angle_x_deg * 0.25, -8.0, 8.0), 1.0 - exp(-safe_dt * 5.5))
	params["ParamBreath"] = clampf(breath_01, 0.0, 1.0)
	params["ParamEyeLOpen"] = clampf(1.0 - blink_closed_01, 0.0, 1.0)
	params["ParamEyeROpen"] = clampf(1.0 - blink_closed_01, 0.0, 1.0)
	params["ParamEyeBallX"] = lerpf(float(params["ParamEyeBallX"]), clampf(gaze_xy.x, -1.0, 1.0), r_fast)
	params["ParamEyeBallY"] = lerpf(float(params["ParamEyeBallY"]), clampf(gaze_xy.y, -1.0, 1.0), r_fast)
	params["ParamMouthOpenY"] = lerpf(float(params["ParamMouthOpenY"]), clampf(mouth_open_01, 0.0, 1.0), r_fast)

	# 2. Gentle 2nd-order pendulum spring physics for hair locks, arms & conversational speaking bounce
	var ang_vx := (float(params["ParamAngleX"]) - _prev_angle_x) / safe_dt
	var ang_vz := (float(params["ParamAngleZ"]) - _prev_angle_z) / safe_dt
	_prev_angle_x = float(params["ParamAngleX"])
	_prev_angle_z = float(params["ParamAngleZ"])

	var breeze := sin(_time * 1.35) * 0.16 + sin(_time * 0.57 + 1.2) * 0.08 + music_pulse * 0.10
	var head_drive := clampf(-(ang_vx * 0.014 + ang_vz * 0.022), -1.4, 1.4)
	_spr_hair_top = _step_spring(_spr_hair_top, breeze * 0.55 + head_drive * 0.45, 86.0, 10.5, safe_dt)
	_spr_hair_l = _step_spring(_spr_hair_l, breeze * 0.90 + head_drive * 0.72, 64.0, 8.0, safe_dt)
	_spr_hair_r = _step_spring(_spr_hair_r, breeze * 0.85 + head_drive * 0.72 + 0.04 * cos(_time * 1.7), 66.0, 8.2, safe_dt)
	_spr_arm_l = _step_spring(_spr_arm_l, (breath_01 - 0.5) * 0.42 - float(params["ParamBodyAngleX"]) * 0.03, 52.0, 9.0, safe_dt)
	_spr_arm_r = _step_spring(_spr_arm_r, -(breath_01 - 0.5) * 0.42 - float(params["ParamBodyAngleX"]) * 0.03, 52.0, 9.0, safe_dt)

	# Alive conversational speaking bounce & micro-nod synced to VO amplitude
	var speak_target := float(params["ParamMouthOpenY"]) * (0.65 + 0.35 * sin(_time * 14.0))
	if expr == "shock":
		speak_target += 0.25
	_spr_speak = _step_spring(_spr_speak, speak_target, 110.0, 12.0, safe_dt)

	params["ParamHairFront"] = clampf(_spr_hair_top.x, -1.2, 1.2)
	params["ParamHairSide"] = clampf((_spr_hair_l.x + _spr_hair_r.x) * 0.5, -1.2, 1.2)
	params["ParamHairBack"] = clampf(_spr_hair_l.x * 0.8, -1.2, 1.2)
	params["ParamArmL"] = clampf(_spr_arm_l.x, -1.0, 1.0)
	params["ParamArmR"] = clampf(_spr_arm_r.x, -1.0, 1.0)
	params["ParamSpeakBounce"] = clampf(_spr_speak.x, -0.5, 1.2)

	# 3. Apply silky continuous Skeleton2D / Bone2D pose (ZERO face tearing!)
	_apply_skeleton_pose(expr)

	# 4. Subtle continuous ArtMesh breathing & coat-hem/hair-tip traveling wave (pristine zero-seam motion!)
	if _deform_enabled and quality == "high":
		_apply_continuous_wave_deform()

	# 5. Crossfade optional REAL artist-drawn overlays ONLY when genuine artist PNGs exist
	if is_instance_valid(_blink_overlay_node):
		_blink_overlay_node.modulate.a = clampf(1.0 - float(params["ParamEyeLOpen"]), 0.0, 1.0)
	if is_instance_valid(_mouth_overlay_node):
		_mouth_overlay_node.modulate.a = clampf(float(params["ParamMouthOpenY"]), 0.0, 1.0)


func _step_spring(state: Vector2, target: float, stiffness: float, damping: float, dt: float) -> Vector2:
	var pos := state.x
	var vel := state.y
	var acc := (target - pos) * stiffness - vel * damping
	vel += acc * dt
	pos = clampf(pos + vel * dt, -1.4, 1.4)
	return Vector2(pos, vel)


func _apply_skeleton_pose(expr: String) -> void:
	var ax := float(params["ParamAngleX"]) / 24.0
	var ay := float(params["ParamAngleY"]) / 18.0
	var az := deg_to_rad(float(params["ParamAngleZ"]) * 0.24)
	var bx := float(params["ParamBodyAngleX"]) / 8.0
	var br := float(params["ParamBreath"]) # 0..1
	var b_centered := (br - 0.5) * 2.0 # -1..+1
	var sb := float(params["ParamSpeakBounce"])
	var h_top := float(params["ParamHairFront"])
	var h_l := _spr_hair_l.x
	var h_r := _spr_hair_r.x
	var arm_l := float(params["ParamArmL"])
	var arm_r := float(params["ParamArmR"])

	# Subtle dignified expression lean/tilt (never distorts face features!)
	var expr_y := 0.0
	var expr_roll := 0.0
	match expr:
		"shock":
			expr_y = -3.8
			expr_roll = deg_to_rad(1.4)
		"tense":
			expr_y = 1.0
			expr_roll = deg_to_rad(-1.0)
		"smirk":
			expr_roll = deg_to_rad(1.8)
		"mad":
			expr_y = -1.6
			expr_roll = deg_to_rad(-2.2)
		"whisper":
			expr_y = 2.4
			expr_roll = deg_to_rad(1.2)

	# Keep thighs/hem firmly anchored at Root/Hip! Scale pixel deltas cleanly with canvas_size (512x686 -> 1.0, 1040x1388 -> ~2.02).
	var sc := maxf(float(_canvas_size.y) / 686.0, 0.5)
	if _monster_mode:
		_apply_monster_skeleton_pose(sc, b_centered, h_top, h_l, h_r, ax, ay)
		return

	_set_bone("Root", Vector2.ZERO, 0.0, Vector2.ONE)
	_set_bone("Hip", Vector2(bx * 0.8 * sc, 0.0), deg_to_rad(bx * 0.45), Vector2.ONE)
	# Keep Spine/Chest scale at (1,1) so child Head/eyes/glasses never stretch non-uniformly on inhale!
	# Ribcage volume expansion happens cleanly inside torso vertices in _apply_continuous_wave_deform().
	_set_bone("Spine", Vector2(bx * 1.1 * sc, -b_centered * 1.4 * sc), deg_to_rad(bx * 0.65), Vector2.ONE)
	_set_bone("Chest", Vector2(ax * 1.1 * sc, (-b_centered * 2.8 - sb * 1.5 + expr_y * 0.35) * sc), deg_to_rad(bx * 0.80), Vector2.ONE)

	_set_bone("ArmL_U", Vector2(-b_centered * 0.8 * sc, -b_centered * 0.7 * sc), deg_to_rad(-1.2 * arm_l - b_centered * 0.70), Vector2.ONE)
	_set_bone("ArmL_L", Vector2.ZERO, deg_to_rad(-0.9 * arm_l), Vector2.ONE)
	_set_bone("ArmR_U", Vector2(b_centered * 0.8 * sc, -b_centered * 0.7 * sc), deg_to_rad(1.2 * arm_r + b_centered * 0.70), Vector2.ONE)
	_set_bone("ArmR_L", Vector2.ZERO, deg_to_rad(0.9 * arm_r), Vector2.ONE)

	_set_bone("Neck", Vector2(ax * 1.1 * sc, (ay * 0.85 - b_centered * 0.5 - sb * 0.85 + expr_y * 0.3) * sc), az * 0.32 + expr_roll * 0.32, Vector2.ONE)
	_set_bone("Head", Vector2(ax * 2.6 * sc, (ay * 2.0 - sb * 1.4 + expr_y * 0.6) * sc), az * 0.70 + expr_roll * 0.65, Vector2.ONE)

	# Pristine continuous hair-tip & ribbon spring bones (smooth Gaussian weights prevent ANY tearing!)
	_set_bone("HairTop", Vector2((h_top * 2.4 + ax * 1.2) * sc, ay * 0.6 * sc), deg_to_rad(h_top * 1.4), Vector2.ONE)
	_set_bone("HairSideL", Vector2((h_l * 3.0 - ax * 0.8) * sc, 0.0), deg_to_rad(h_l * 2.2), Vector2.ONE)
	_set_bone("HairSideR", Vector2((h_r * 3.0 - ax * 0.8) * sc, 0.0), deg_to_rad(h_r * 2.2), Vector2.ONE)
	# Legacy optional bone names safely supported if present
	_set_bone("Ribbon", Vector2(h_top * 1.2 * sc, -b_centered * 0.9 * sc), deg_to_rad(h_top * 2.5), Vector2.ONE)


func _apply_monster_skeleton_pose(sc: float, b_centered: float, h_top: float, h_l: float, h_r: float, ax: float, ay: float) -> void:
	var t := _time
	var heave := sin(t * 2.1) * 0.65 + b_centered * 0.45
	var flap := sin(t * 3.4)
	var writhe := sin(t * 2.7 + 0.8)
	var writhe_r := cos(t * 2.3 + 1.6)
	var hover := sin(t * 1.45) * 6.5 * sc

	_set_bone("Root", Vector2.ZERO, 0.0, Vector2.ONE)
	if _archetype == "winged_horror":
		_set_bone("Hip", Vector2(sin(t * 1.1) * 2.5 * sc, hover * 0.35), deg_to_rad(sin(t * 1.0) * 1.2), Vector2.ONE)
		_set_bone("Spine", Vector2(0.0, -heave * 3.8 * sc + hover * 0.45), deg_to_rad(ax * 2.0), Vector2(1.0 + heave * 0.025, 1.0 + heave * 0.020))
		_set_bone("Chest", Vector2(ax * 2.2 * sc, -heave * 5.2 * sc), deg_to_rad(sin(t * 1.7) * 2.2), Vector2(1.0 + heave * 0.036, 1.0 + heave * 0.026))
		_set_bone("Neck", Vector2(ax * 2.5 * sc, (-heave * 2.2 + ay * 2.0) * sc), deg_to_rad(sin(t * 1.9) * 3.0), Vector2.ONE)
		_set_bone("Head", Vector2(ax * 4.0 * sc, (sin(t * 2.4) * 3.2 + ay * 2.5) * sc), deg_to_rad(sin(t * 1.6) * 3.8 + h_top * 2.4), Vector2.ONE)
		_set_bone("Jaw", Vector2(0.0, (0.5 + 0.5 * sin(t * 2.9)) * 4.5 * sc), deg_to_rad(1.8 * sin(t * 2.9)), Vector2(1.0, 1.0 + maxf(0.0, sin(t * 2.9)) * 0.06))
		_set_bone("WingL", Vector2(-flap * 8.5 * sc, -flap * 6.5 * sc), deg_to_rad(-flap * 6.8 + h_l * 3.5), Vector2(1.0 + flap * 0.055, 1.0 + flap * 0.030))
		_set_bone("WingR", Vector2(flap * 8.5 * sc, -flap * 6.5 * sc), deg_to_rad(flap * 6.8 + h_r * 3.5), Vector2(1.0 + flap * 0.055, 1.0 + flap * 0.030))
		_set_bone("ArmL_U", Vector2(-writhe * 3.5 * sc, -heave * 2.5 * sc), deg_to_rad(-4.0 * writhe), Vector2.ONE)
		_set_bone("ArmR_U", Vector2(writhe_r * 3.5 * sc, -heave * 2.5 * sc), deg_to_rad(4.0 * writhe_r), Vector2.ONE)
		_set_bone("TendrilL", Vector2(writhe * 6.5 * sc, 0.0), deg_to_rad(writhe * 5.0), Vector2.ONE)
		_set_bone("TendrilR", Vector2(writhe_r * 6.5 * sc, 0.0), deg_to_rad(-writhe_r * 5.0), Vector2.ONE)
	elif _archetype == "tentacle_mass":
		_set_bone("Hip", Vector2(writhe * 3.0 * sc, 0.0), deg_to_rad(writhe * 1.5), Vector2(1.0 + heave * 0.025, 1.0))
		_set_bone("Spine", Vector2(writhe_r * 4.5 * sc, -heave * 4.5 * sc), deg_to_rad(writhe * 2.6), Vector2(1.0 + heave * 0.042, 1.0 - heave * 0.018))
		_set_bone("Chest", Vector2(writhe * 5.0 * sc, -heave * 6.0 * sc), deg_to_rad(-writhe_r * 3.2), Vector2(1.0 + heave * 0.055, 1.0 + heave * 0.032))
		_set_bone("Neck", Vector2(ax * 2.8 * sc, -heave * 3.0 * sc), deg_to_rad(writhe * 4.0), Vector2.ONE)
		_set_bone("Head", Vector2((writhe_r * 4.2 + ax * 3.5) * sc, (sin(t * 3.1) * 4.5) * sc), deg_to_rad(sin(t * 2.8) * 5.2 + h_top * 3.5), Vector2(1.0 + 0.025 * sin(t * 3.7), 1.0))
		_set_bone("Jaw", Vector2(0.0, (0.5 + 0.5 * sin(t * 3.8)) * 7.5 * sc), deg_to_rad(sin(t * 3.5) * 3.6), Vector2(1.0 + 0.04 * sin(t * 3.8), 1.0 + maxf(0.0, sin(t * 3.8)) * 0.08))
		_set_bone("TendrilL", Vector2((writhe * 11.0 + h_l * 4.0) * sc, cos(t * 2.6) * 5.5 * sc), deg_to_rad(writhe * 8.2), Vector2(1.0 + 0.04 * writhe, 1.0))
		_set_bone("TendrilR", Vector2((writhe_r * 11.0 + h_r * 4.0) * sc, sin(t * 2.4) * 5.5 * sc), deg_to_rad(-writhe_r * 8.2), Vector2(1.0 + 0.04 * writhe_r, 1.0))
		_set_bone("ArmL_U", Vector2(writhe_r * 8.5 * sc, -cos(t * 2.1) * 4.5 * sc), deg_to_rad(-6.5 * writhe_r), Vector2.ONE)
		_set_bone("ArmR_U", Vector2(-writhe * 8.5 * sc, -sin(t * 2.5) * 4.5 * sc), deg_to_rad(6.5 * writhe), Vector2.ONE)
		_set_bone("WingL", Vector2(-sin(t * 2.9) * 7.0 * sc, -cos(t * 2.2) * 5.0 * sc), deg_to_rad(sin(t * 2.9) * 6.0), Vector2.ONE)
		_set_bone("WingR", Vector2(cos(t * 2.7) * 7.0 * sc, -sin(t * 2.3) * 5.0 * sc), deg_to_rad(-cos(t * 2.7) * 6.0), Vector2.ONE)
	elif _archetype == "eldritch_entity":
		_set_bone("Hip", Vector2(sin(t * 0.9) * 3.5 * sc, hover * 0.6), deg_to_rad(sin(t * 0.8) * 1.4), Vector2.ONE)
		_set_bone("Spine", Vector2(0.0, hover * 0.7 - heave * 2.5 * sc), deg_to_rad(sin(t * 1.1) * 1.8), Vector2(1.0 + heave * 0.024, 1.0 + heave * 0.024))
		_set_bone("Chest", Vector2(ax * 2.0 * sc, hover * 0.5), deg_to_rad(sin(t * 1.3) * 2.0), Vector2(1.0 + sin(t * 1.8) * 0.032, 1.0 + cos(t * 1.5) * 0.028))
		_set_bone("Neck", Vector2(ax * 1.6 * sc, hover * 0.2), deg_to_rad(sin(t * 0.9) * 1.5), Vector2.ONE)
		_set_bone("Head", Vector2(ax * 2.6 * sc, sin(t * 1.6) * 3.0 * sc), deg_to_rad(sin(t * 1.1) * 2.5), Vector2.ONE)
		_set_bone("Crown", Vector2(sin(t * 1.7) * 3.0 * sc, -sin(t * 2.1) * 4.0 * sc), deg_to_rad(sin(t * 1.4) * 3.2), Vector2(1.0 + 0.045 * sin(t * 2.3), 1.0 + 0.045 * sin(t * 2.3)))
		_set_bone("Aura", Vector2(sin(t * 2.2) * 5.0 * sc, cos(t * 1.8) * 5.0 * sc), deg_to_rad(sin(t * 1.2) * 4.5), Vector2(1.0 + 0.075 * sin(t * 2.4), 1.0 + 0.075 * cos(t * 2.0)))
		_set_bone("TendrilL", Vector2((writhe * 9.0 + h_l * 3.5) * sc, sin(t * 1.9) * 5.0 * sc), deg_to_rad(writhe * 6.5), Vector2.ONE)
		_set_bone("TendrilR", Vector2((writhe_r * 9.0 + h_r * 3.5) * sc, cos(t * 1.7) * 5.0 * sc), deg_to_rad(-writhe_r * 6.5), Vector2.ONE)
		_set_bone("ArmL_U", Vector2(writhe * 4.5 * sc, hover * 0.3), deg_to_rad(writhe * 3.8), Vector2.ONE)
		_set_bone("ArmR_U", Vector2(writhe_r * 4.5 * sc, hover * 0.3), deg_to_rad(-writhe_r * 3.8), Vector2.ONE)
		_set_bone("Jaw", Vector2.ZERO, 0.0, Vector2.ONE)
	else: # humanoid_brute
		_set_bone("Hip", Vector2(sin(t * 1.2) * 2.0 * sc, 0.0), deg_to_rad(sin(t * 1.1) * 1.0), Vector2.ONE)
		_set_bone("Spine", Vector2(0.0, -heave * 3.8 * sc), deg_to_rad(ax * 1.5), Vector2(1.0 + heave * 0.022, 1.0 + heave * 0.020))
		_set_bone("Chest", Vector2(ax * 2.0 * sc, -heave * 6.2 * sc), deg_to_rad(sin(t * 1.3) * 1.8), Vector2(1.0 + heave * 0.042, 1.0 + heave * 0.028))
		_set_bone("Neck", Vector2(ax * 2.2 * sc, -heave * 2.4 * sc), deg_to_rad(sin(t * 1.5) * 2.2), Vector2.ONE)
		_set_bone("Head", Vector2(ax * 3.6 * sc, (ay * 2.2 + sin(t * 1.8) * 3.2) * sc), deg_to_rad(sin(t * 1.4) * 3.2 + h_top * 2.0), Vector2.ONE)
		_set_bone("Jaw", Vector2(0.0, (0.5 + 0.5 * sin(t * 2.5)) * 5.8 * sc), deg_to_rad(sin(t * 2.5) * 2.4), Vector2(1.0, 1.0 + maxf(0.0, sin(t * 2.5)) * 0.07))
		_set_bone("Crown", Vector2(h_top * 2.0 * sc, -heave * 1.5 * sc), deg_to_rad(h_top * 1.6), Vector2.ONE)
		_set_bone("ArmL_U", Vector2(-heave * 2.5 * sc, -heave * 3.2 * sc), deg_to_rad(-3.2 * heave + h_l * 2.4), Vector2.ONE)
		_set_bone("ArmR_U", Vector2(heave * 2.5 * sc, -heave * 3.2 * sc), deg_to_rad(3.2 * heave + h_r * 2.4), Vector2.ONE)
		_set_bone("TendrilL", Vector2(writhe * 4.5 * sc, 0.0), deg_to_rad(writhe * 3.2), Vector2.ONE)
		_set_bone("TendrilR", Vector2(writhe_r * 4.5 * sc, 0.0), deg_to_rad(-writhe_r * 3.2), Vector2.ONE)
		_set_bone("Aura", Vector2.ZERO, deg_to_rad(sin(t * 1.0) * 1.5), Vector2(1.0 + 0.03 * heave, 1.0 + 0.03 * heave))


func _apply_continuous_wave_deform() -> void:
	# Gentle, seamless traveling-wave breathe across the single continuous triangulated mesh
	# (pure horizontal micro-drift on outer skirt/hair tips + zero facial distortion!).
	var h_side := float(params["ParamHairSide"])
	var br := (float(params["ParamBreath"]) - 0.5) * 2.0
	var ch := float(_canvas_size.y)
	var cw := float(_canvas_size.x)
	var cx := cw * 0.5
	var sc := maxf(ch / 686.0, 0.5)

	for name_key: Variant in _parts.keys():
		var info: Dictionary = _parts[name_key]
		if str(info["kind"]) != "continuous":
			continue
		var poly := info["node"] as Polygon2D
		if not is_instance_valid(poly):
			continue
		var rest_verts: PackedVector2Array = info["rest_verts"]
		if rest_verts.is_empty():
			continue
		if _work_verts.size() != rest_verts.size():
			_work_verts.resize(rest_verts.size())
		for i in rest_verts.size():
			var rv := rest_verts[i]
			var v_norm := clampf(rv.y / maxf(ch, 1.0), 0.0, 1.0)
			var dx_abs := clampf(absf(rv.x - cx) / maxf(cw * 0.42, 1.0), 0.0, 1.0)
			if _monster_mode:
				var m_amp := (4.8 if _archetype == "tentacle_mass" else (6.0 if _archetype == "eldritch_entity" else 3.2)) * sc
				var m_sway := sin(_time * 2.4 + v_norm * 7.5 + rv.x * 0.008) * m_amp * dx_abs
				var m_vert := cos(_time * 1.9 + dx_abs * 4.5) * (m_amp * 0.35) * (1.0 - smoothstep(0.84, 1.0, v_norm))
				_work_verts[i] = Vector2(rv.x + m_sway, rv.y + m_vert)
			else:
				# Smoothly feather face protection into torso (eliminates hard seam shear at v_norm==0.38!)
				var face_protect := lerpf(smoothstep(0.24, 0.56, dx_abs), 1.0, smoothstep(0.35, 0.48, v_norm))
				var hem_anchor := 1.0 - smoothstep(0.86, 1.0, v_norm)
				var sway_px := (h_side * 2.4 + sin(_time * 1.9 + v_norm * 5.2) * 0.78) * sc * dx_abs * face_protect * hem_anchor
				var breath_dx := ((rv.x - cx) / maxf(cw * 0.5, 1.0)) * br * 2.2 * sc * smoothstep(0.34, 0.56, v_norm) * (1.0 - smoothstep(0.70, 0.92, v_norm))
				_work_verts[i] = Vector2(rv.x + sway_px + breath_dx, rv.y)
		poly.polygon = _work_verts


func _set_bone(bname: String, pos_delta: Vector2, rot_delta: float, scale_mul: Vector2) -> void:
	if not _bones.has(bname):
		return
	var bone := _bones[bname] as Bone2D
	if not is_instance_valid(bone):
		return
	bone.position = (_bone_rest_pos[bname] as Vector2) + pos_delta
	bone.rotation = float(_bone_rest_rot[bname]) + rot_delta
	bone.scale = (_bone_rest_scale[bname] as Vector2) * scale_mul


func _build_bones(bone_defs: Variant) -> void:
	if not (bone_defs is Array):
		return
	var pos_map: Dictionary = {}
	var def_list: Array = bone_defs as Array
	for entry_v: Variant in def_list:
		if entry_v is Dictionary:
			var d := entry_v as Dictionary
			var bname := str(d.get("name", ""))
			if not bname.is_empty():
				pos_map[bname] = _to_vec2(d.get("pos"), Vector2.ZERO)

	for entry_v: Variant in def_list:
		if not (entry_v is Dictionary):
			continue
		var d := entry_v as Dictionary
		var bname := str(d.get("name", ""))
		if bname.is_empty():
			continue
		var bone := Bone2D.new()
		bone.name = bname
		bone.set_autocalculate_length_and_angle(false)
		bone.set_length(24.0)
		_bones[bname] = bone

	for entry_v: Variant in def_list:
		if not (entry_v is Dictionary):
			continue
		var d := entry_v as Dictionary
		var bname := str(d.get("name", ""))
		if bname.is_empty() or not _bones.has(bname):
			continue
		var parent_name := str(d.get("parent", ""))
		var bone := _bones[bname] as Bone2D
		var abs_pos: Vector2 = pos_map.get(bname, Vector2.ZERO)
		var local_pos := abs_pos
		if not parent_name.is_empty() and _bones.has(parent_name):
			(_bones[parent_name] as Bone2D).add_child(bone)
			local_pos = abs_pos - (pos_map.get(parent_name, Vector2.ZERO) as Vector2)
		else:
			_skeleton.add_child(bone)
		var rot := float(d.get("rot", 0.0))
		bone.position = local_pos
		bone.rotation = rot
		bone.scale = Vector2.ONE
		bone.rest = Transform2D(rot, local_pos)
		_bone_rest_pos[bname] = local_pos
		_bone_rest_rot[bname] = rot
		_bone_rest_scale[bname] = Vector2.ONE
	if pos_map.has("Head"):
		_head_rest_canvas_pos = pos_map["Head"] as Vector2
	else:
		_head_rest_canvas_pos = Vector2(float(_canvas_size.x) * 0.5, float(_canvas_size.y) * 0.30)


func _build_parts(part_defs: Variant) -> void:
	if not (part_defs is Array):
		return
	var defs: Array = part_defs as Array
	var created: Dictionary = {}

	for entry_v: Variant in defs:
		if not (entry_v is Dictionary):
			continue
		var d := entry_v as Dictionary
		var pname := str(d.get("name", ""))
		if pname.is_empty():
			continue

		var raw_verts: Variant = d.get("vertices", [])
		var raw_uvs: Variant = d.get("uvs", [])
		var raw_tris: Variant = d.get("triangles", [])
		if not (raw_verts is Array) or not (raw_uvs is Array) or (raw_verts as Array).is_empty():
			continue

		var verts := PackedVector2Array()
		for vv: Variant in raw_verts as Array:
			verts.append(_to_vec2(vv, Vector2.ZERO))
		var uvs := PackedVector2Array()
		for uv_v: Variant in raw_uvs as Array:
			uvs.append(_to_vec2(uv_v, Vector2.ZERO))
		if verts.size() != uvs.size():
			continue

		var poly := Polygon2D.new()
		poly.name = pname
		poly.texture = _atlas_tex
		poly.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		poly.polygon = verts
		poly.uv = uvs
		poly.z_index = int(d.get("z", 0))
		poly.z_as_relative = false

		var polys: Array[PackedInt32Array] = []
		if raw_tris is Array:
			for tri_v: Variant in raw_tris as Array:
				if tri_v is Array and (tri_v as Array).size() >= 3:
					var ta := tri_v as Array
					polys.append(PackedInt32Array([int(ta[0]), int(ta[1]), int(ta[2])]))
		if not polys.is_empty():
			poly.polygons = polys
			_triangle_count += polys.size()

		var pivot := _to_vec2(d.get("pivot"), Vector2(_canvas_size) * 0.5)
		created[pname] = {
			"node": poly,
			"weights": d.get("weights", {}),
			"bone": str(d.get("bone", "")),
			"rest_verts": verts,
			"pivot": pivot,
			"z": int(d.get("z", 0)),
			"kind": "continuous" if _continuous_mode else "layered",
		}

	var ordered: Array[Dictionary] = []
	for key_v: Variant in created.keys():
		ordered.append(created[key_v] as Dictionary)
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["z"]) < int(b["z"])
	)

	for info: Dictionary in ordered:
		var poly := info["node"] as Polygon2D
		_stage_root.add_child(poly)
		poly.skeleton = poly.get_path_to(_skeleton)

		var w_dict: Variant = info["weights"]
		var bound_any := false
		if w_dict is Dictionary and not (w_dict as Dictionary).is_empty():
			for bname_v: Variant in (w_dict as Dictionary).keys():
				var bname := str(bname_v)
				if not _bones.has(bname):
					continue
				var raw_w: Variant = (w_dict as Dictionary)[bname_v]
				if raw_w is Array and (raw_w as Array).size() == (info["rest_verts"] as PackedVector2Array).size():
					var w_arr := PackedFloat32Array()
					for wv: Variant in raw_w as Array:
						w_arr.append(float(wv))
					poly.add_bone(_skeleton.get_path_to(_bones[bname] as Bone2D), w_arr)
					bound_any = true
		if not bound_any:
			var fallback_bone := str(info["bone"])
			if _bones.has(fallback_bone):
				var ones := PackedFloat32Array()
				ones.resize((info["rest_verts"] as PackedVector2Array).size())
				ones.fill(1.0)
				poly.add_bone(_skeleton.get_path_to(_bones[fallback_bone] as Bone2D), ones)

		_parts[poly.name] = info
		_part_count += 1


func _try_mount_artist_overlays(cid: String, data: Dictionary) -> void:
	# Strictly optional hooks for genuine artist-drawn blink/mouth diff PNGs (NEVER synthetic!), cached to avoid FS churn.
	var cached: Dictionary = {}
	if _overlay_tex_cache.has(cid):
		cached = _overlay_tex_cache[cid] as Dictionary
	else:
		var blink_rel := str(data.get("blink_overlay", "")).strip_edges()
		var mouth_rel := str(data.get("mouth_overlay", "")).strip_edges()
		var b_tex: Texture2D = null
		var m_tex: Texture2D = null
		if not blink_rel.is_empty():
			b_tex = _load_optional_overlay("%s/%s" % [PUPPETS_DIR, blink_rel])
		if b_tex == null:
			b_tex = _load_optional_overlay("%s/%s_blink.png" % [PUPPETS_DIR, cid])
		if not mouth_rel.is_empty():
			m_tex = _load_optional_overlay("%s/%s" % [PUPPETS_DIR, mouth_rel])
		if m_tex == null:
			m_tex = _load_optional_overlay("%s/%s_mouth.png" % [PUPPETS_DIR, cid])
		cached = {"blink": b_tex, "mouth": m_tex}
		_overlay_tex_cache[cid] = cached

	var b_found: Variant = cached.get("blink")
	if b_found is Texture2D:
		_blink_overlay_node = Sprite2D.new()
		_blink_overlay_node.name = "ArtistBlinkOverlay"
		_blink_overlay_node.centered = false
		_blink_overlay_node.texture = b_found as Texture2D
		_blink_overlay_node.z_index = 20
		_blink_overlay_node.modulate.a = 0.0
		_stage_root.add_child(_blink_overlay_node)
	var m_found: Variant = cached.get("mouth")
	if m_found is Texture2D:
		_mouth_overlay_node = Sprite2D.new()
		_mouth_overlay_node.name = "ArtistMouthOverlay"
		_mouth_overlay_node.centered = false
		_mouth_overlay_node.texture = m_found as Texture2D
		_mouth_overlay_node.z_index = 21
		_mouth_overlay_node.modulate.a = 0.0
		_stage_root.add_child(_mouth_overlay_node)


func _load_optional_overlay(path: String) -> Texture2D:
	if FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			var img := Image.new()
			if img.load_png_from_buffer(bytes) == OK and not img.is_empty():
				return ImageTexture.create_from_image(img)
	return null


func _to_vec2(val: Variant, fallback: Vector2) -> Vector2:
	if val is Vector2:
		return val as Vector2
	if val is Array and (val as Array).size() >= 2:
		var a := val as Array
		return Vector2(float(a[0]), float(a[1]))
	if val is Dictionary:
		var d := val as Dictionary
		if d.has("x") and d.has("y"):
			return Vector2(float(d["x"]), float(d["y"]))
	return fallback
