class_name MonsterStage
extends Control
## Full-Stage Mythos Monster Live2D Arena Controller (Tide Archive v5.3).
## Hosts any of the 13 continuous-mesh 1040x1388 Skeleton2D Mythos monster puppets
## with bioluminescent eye/orb pulse, eldritch distortion, attack lunge, hit flash-white recoil,
## and organic ink-dissolve death animation. Ready to drop straight into UiCombatView's open top stage!

const MONSTER_SHADER := preload("res://art/monster_live2d.gdshader")
const FALLBACK_CACHE_MAX := 6

static var _fallback_cache: Dictionary = {} # String -> Texture2D
static var _fallback_order: Array[String] = []

const MONSTER_ID_ALIASES := {
	"deep_one": "mon_deep_one",
	"deep_one_priest": "mon_deep_one_priest",
	"ghoul": "mon_ghoul",
	"byakhee": "mon_byakhee",
	"hunting_horror": "mon_byakhee",
	"migo": "mon_migo",
	"mi_go": "mon_migo",
	"elder_thing": "mon_migo",
	"shoggoth": "mon_shoggoth",
	"formless_spawn": "mon_shoggoth",
	"chthonian": "mon_shoggoth",
	"hound": "mon_hound",
	"hound_of_tindalos": "mon_hound",
	"dark_young": "mon_dark_young",
	"colour": "mon_colour",
	"colour_out_of_space": "mon_colour",
	"fire_vampire": "mon_colour",
	"nightgaunt": "mon_nightgaunt",
	"serpent": "mon_serpent",
	"serpent_person": "mon_serpent",
	"king_in_yellow": "mon_king_in_yellow",
	"star_spawn": "mon_deep_one_priest",
	"ghoul_king": "npc_bg_ghoul_king",
}

var _display: TextureRect
var _mat: ShaderMaterial
var _puppet: Live2DPuppet
var _fallback_tex: Texture2D
var _monster_id: String = ""
var _using_puppet: bool = false

var _quality: String = "high"
var _motion: bool = true
var _intensity: float = 1.0
var _time_sec: float = 0.0
var _hit_flash: float = 0.0
var _chroma_split: float = 0.0
var _dissolve: float = 0.0
var _glow_pulse: float = 1.0
var _base_pos: Vector2 = Vector2.ZERO
var _anim_tween: Tween
var _dissolve_tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	_ensure_nodes()


func _ready() -> void:
	_ensure_nodes()
	if not resized.is_connected(_layout_display):
		resized.connect(_layout_display)
	if not visibility_changed.is_connected(_sync_process):
		visibility_changed.connect(_sync_process)
	_layout_display()
	_sync_process()


func _exit_tree() -> void:
	_kill_tweens()
	if is_instance_valid(_puppet):
		_puppet.set_viewport_active(false)
		_puppet.clear()


func load_monster(monster_portrait_id: String, play_enter: bool = true) -> bool:
	_ensure_nodes()
	_kill_tweens()
	var resolved := _resolve_monster_id(monster_portrait_id)
	if resolved.is_empty():
		clear_monster()
		return false

	_monster_id = resolved
	_dissolve = 0.0
	_hit_flash = 0.0
	_chroma_split = 0.0
	_glow_pulse = 1.0
	_display.modulate = Color.WHITE
	_display.scale = Vector2.ONE
	_display.position = _base_pos

	var want_puppet := _quality != "low" and DisplayServer.get_name() != "headless" and Live2DPuppet.has_puppet(resolved)
	if want_puppet and _using_puppet and is_instance_valid(_puppet) and _puppet.get_puppet_id() == resolved and _puppet.is_loaded():
		_display.texture = _puppet.get_viewport_texture()
		_puppet.set_viewport_active(visible)
		_layout_display()
		_display.visible = true
		visible = true
		_upload_shader_state()
		_sync_process()
		if play_enter:
			play_entrance()
		return true

	if want_puppet:
		if not is_instance_valid(_puppet):
			_puppet = Live2DPuppet.new()
			_puppet.name = "MonsterPuppet"
			add_child(_puppet)
		_using_puppet = _puppet.load_puppet(resolved)
		if _using_puppet:
			_display.texture = _puppet.get_viewport_texture()
			_puppet.set_viewport_active(visible)
			_apply_meta_to_shader(_puppet.get_meta_dict())
			_puppet.step(0.016, 0.0, 0.0, 0.0, 0.5, 0.0, Vector2.ZERO, 0.0, 0.0, "neutral", _quality)
			_layout_display()
			_display.visible = true
			visible = true
			_sync_process()
			if play_enter:
				play_entrance()
			return true

	# Headless or low-tier fallback to cached monster painting JPG
	_teardown_puppet()
	_fallback_tex = _load_monster_jpg(resolved)
	if _fallback_tex == null:
		clear_monster()
		return false
	_display.texture = _fallback_tex
	_layout_display()
	_display.visible = true
	visible = true
	_upload_shader_state()
	_sync_process()
	if play_enter:
		play_entrance()
	return true


func clear_monster() -> void:
	_kill_tweens()
	_teardown_puppet()
	_monster_id = ""
	_fallback_tex = null
	if is_instance_valid(_display):
		_display.texture = null
		_display.visible = false
		_display.modulate = Color.WHITE
		_display.scale = Vector2.ONE
		_display.position = _base_pos
	_dissolve = 0.0
	_hit_flash = 0.0
	_chroma_split = 0.0
	_glow_pulse = 1.0
	_upload_shader_state()
	_sync_process()


func play_entrance() -> void:
	if not is_instance_valid(_display) or _monster_id.is_empty():
		return
	_kill_tweens()
	_dissolve = 0.0
	_display.position = _base_pos
	if not _motion or _quality == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		_display.scale = Vector2.ONE
		_display.modulate = Color.WHITE
		_hit_flash = 0.0
		_chroma_split = 0.0
		_glow_pulse = 1.0
		_upload_shader_state()
		return

	_chroma_split = 0.62
	_hit_flash = 0.22
	_glow_pulse = 1.55
	_upload_shader_state()
	if _using_puppet and is_instance_valid(_puppet):
		_puppet.apply_impulse(Vector2(randf_range(-1.4, 1.4), -1.8))
	_display.scale = Vector2(1.18, 1.18)
	_display.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_anim_tween = create_tween().bind_node(_display).set_parallel(true)
	_anim_tween.tween_property(_display, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(_display, "scale", Vector2(0.97, 0.97), 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_anim_tween.chain().tween_property(_display, "scale", Vector2(1.025, 1.025), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.chain().tween_property(_display, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func play_attack_lunge() -> void:
	if not is_instance_valid(_display) or _monster_id.is_empty():
		return
	if not _motion or _quality == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	_kill_tweens()
	_display.modulate = Color.WHITE
	_display.position = _base_pos
	_display.scale = Vector2.ONE
	_glow_pulse = 1.65
	_chroma_split = maxf(_chroma_split, 0.36)
	_upload_shader_state()
	if _using_puppet and is_instance_valid(_puppet):
		_puppet.apply_impulse(Vector2(0.0, -2.0))
	_anim_tween = create_tween().bind_node(_display)
	# Anticipation pull-back -> ferocious forward slam -> smooth recovery (bounded clear of Boss frame!)
	_anim_tween.tween_property(_display, "scale", Vector2(0.93, 0.93), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(_display, "position:y", _base_pos.y - 10.0, 0.10).set_trans(Tween.TRANS_QUAD)
	_anim_tween.tween_property(_display, "scale", Vector2(1.12, 1.12), 0.11).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_anim_tween.parallel().tween_property(_display, "position:y", _base_pos.y + 20.0, 0.11).set_trans(Tween.TRANS_EXPO)
	_anim_tween.tween_property(_display, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(_display, "position:y", _base_pos.y, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func play_hit_recoil(is_crit: bool = false) -> void:
	if not is_instance_valid(_display) or _monster_id.is_empty():
		return
	_hit_flash = 0.95 if is_crit else 0.72
	_chroma_split = 0.78 if is_crit else 0.44
	if not _motion or _quality == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		_display.modulate = Color.WHITE
		_display.position = _base_pos
		_display.scale = Vector2.ONE
		_upload_shader_state()
		return
	_kill_tweens()
	_display.modulate = Color.WHITE
	_display.position = _base_pos
	_display.scale = Vector2.ONE
	_upload_shader_state()
	if _using_puppet and is_instance_valid(_puppet):
		_puppet.apply_impulse(Vector2(2.2 if is_crit else 1.5, 1.2))
	var kick_x := 20.0 if is_crit else 12.0
	var kick_s := 0.92 if is_crit else 0.95
	_anim_tween = create_tween().bind_node(_display)
	_anim_tween.tween_property(_display, "position:x", _base_pos.x - kick_x, 0.05).set_trans(Tween.TRANS_QUAD)
	_anim_tween.parallel().tween_property(_display, "scale", Vector2(kick_s, kick_s), 0.05)
	_anim_tween.tween_property(_display, "position:x", _base_pos.x + kick_x * 0.65, 0.06)
	_anim_tween.tween_property(_display, "position:x", _base_pos.x - kick_x * 0.30, 0.06)
	_anim_tween.tween_property(_display, "position:x", _base_pos.x, 0.14).set_trans(Tween.TRANS_SINE)
	_anim_tween.parallel().tween_property(_display, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_death_dissolve(duration: float = 0.72) -> void:
	if not is_instance_valid(_display) or _monster_id.is_empty():
		return
	_kill_tweens()
	if not _motion or _quality == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		clear_monster()
		return
	_display.modulate = Color.WHITE
	_display.position = _base_pos
	_display.scale = Vector2.ONE
	_chroma_split = 0.65
	_upload_shader_state()
	_dissolve_tween = create_tween().bind_node(self)
	_dissolve_tween.tween_method(_set_dissolve_val, 0.0, 1.0, clampf(duration, 0.25, 2.0)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_dissolve_tween.tween_callback(_on_dissolve_done)


func _set_dissolve_val(v: float) -> void:
	_dissolve = v
	if _mat != null:
		_mat.set_shader_parameter("dissolve_amount", _dissolve)


func _on_dissolve_done() -> void:
	clear_monster()


func set_dissolve_preview(value_01: float) -> void:
	_dissolve = clampf(value_01, 0.0, 1.0)
	if _mat != null:
		_mat.set_shader_parameter("dissolve_amount", _dissolve)


func set_hit_flash_preview(flash_01: float) -> void:
	_hit_flash = clampf(flash_01, 0.0, 1.0)
	_chroma_split = clampf(flash_01 * 0.8, 0.0, 1.0)
	_upload_shader_state()


func set_quality(tier: String) -> void:
	var norm := tier.strip_edges().to_lower()
	if norm not in ["high", "medium", "low"]:
		norm = "high"
	_quality = norm
	if _mat != null:
		_mat.set_shader_parameter("quality_level", 2.0 if _quality == "high" else (1.0 if _quality == "medium" else 0.0))
	if not _monster_id.is_empty():
		var cur := _monster_id
		if _quality == "low" and _using_puppet:
			load_monster(cur, false)
		elif _quality != "low" and not _using_puppet and DisplayServer.get_name() != "headless":
			load_monster(cur, false)
	_sync_process()


func set_motion(enabled: bool) -> void:
	_motion = enabled
	_sync_process()


func set_intensity(val: float) -> void:
	_intensity = clampf(val, 0.2, 2.0)
	if _mat != null:
		_mat.set_shader_parameter("intensity", _intensity)


func get_monster_id() -> String:
	return _monster_id


func get_stats() -> Dictionary:
	if _using_puppet and is_instance_valid(_puppet):
		return _puppet.get_stats()
	return {"id": _monster_id, "mode": "static_fallback", "bones": 0, "parts": 0, "triangles": 0, "loaded": not _monster_id.is_empty()}


func get_center_global() -> Vector2:
	if is_instance_valid(_display):
		return _display.get_global_transform() * (_display.size * Vector2(0.5, 0.44))
	return global_position + size * 0.5


func _process(delta: float) -> void:
	if not visible or _monster_id.is_empty() or not _motion or _quality == "low" or DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var dt := minf(delta, 0.05)
	_time_sec += dt
	_hit_flash = maxf(0.0, _hit_flash - dt * 5.2)
	_chroma_split = maxf(0.0, _chroma_split - dt * 3.1)
	_glow_pulse = lerpf(_glow_pulse, 1.0, 1.0 - exp(-dt * 4.5))
	if _using_puppet and is_instance_valid(_puppet):
		var ax := sin(_time_sec * 0.85) * 8.0
		var ay := cos(_time_sec * 0.65) * 5.0
		var breath := 0.5 + 0.5 * sin(_time_sec * 2.0)
		_puppet.step(dt, ax, ay, sin(_time_sec * 0.55) * 4.0, breath, 0.0, Vector2.ZERO, 0.0, sin(_time_sec * 2.1) * 0.3, "neutral", _quality)
	_upload_shader_state()


func _ensure_nodes() -> void:
	if is_instance_valid(_display):
		return
	_mat = ShaderMaterial.new()
	_mat.shader = MONSTER_SHADER
	_display = TextureRect.new()
	_display.name = "MonsterDisplay"
	_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display.material = _mat
	_display.visible = false
	add_child(_display)


func _layout_display() -> void:
	if not is_instance_valid(_display):
		return
	var w := size.x if size.x > 10.0 else 720.0
	var h := size.y if size.y > 10.0 else 560.0
	var max_w := w * 0.96
	var target_h := h * 1.04
	var target_w := minf(max_w, target_h * (1040.0 / 1388.0))
	target_h = target_w * (1388.0 / 1040.0)
	_display.size = Vector2(target_w, target_h)
	_display.pivot_offset = Vector2(target_w * 0.5, target_h * 0.62)
	_base_pos = Vector2((w - target_w) * 0.5, (h - target_h) * 0.50)
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
		_anim_tween = null
		_display.scale = Vector2.ONE
		_display.modulate = Color.WHITE
	_display.position = _base_pos


func _apply_meta_to_shader(meta: Dictionary) -> void:
	if _mat == null:
		return
	var gc: Variant = meta.get("glow_color", [0.34, 0.90, 0.80])
	if gc is Array and (gc as Array).size() >= 3:
		_mat.set_shader_parameter("glow_color", Vector3(float(gc[0]), float(gc[1]), float(gc[2])))
	var rc: Variant = meta.get("rim_color", [0.88, 0.22, 0.26])
	if rc is Array and (rc as Array).size() >= 3:
		_mat.set_shader_parameter("rim_color", Vector3(float(rc[0]), float(rc[1]), float(rc[2])))
	_mat.set_shader_parameter("glow_thresh", clampf(float(meta.get("glow_thresh", 0.52)), 0.42, 0.90))
	_mat.set_shader_parameter("distortion_amp", clampf(float(meta.get("distortion", 0.22)), 0.0, 0.65))
	_upload_shader_state()


func _upload_shader_state() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("quality_level", 2.0 if _quality == "high" else (1.0 if _quality == "medium" else 0.0))
	_mat.set_shader_parameter("time_sec", _time_sec)
	_mat.set_shader_parameter("intensity", _intensity)
	_mat.set_shader_parameter("glow_pulse", _glow_pulse)
	_mat.set_shader_parameter("hit_flash", _hit_flash)
	_mat.set_shader_parameter("chroma_split", _chroma_split)
	_mat.set_shader_parameter("dissolve_amount", _dissolve)


func _resolve_monster_id(raw: String) -> String:
	var s := raw.strip_edges()
	if s.begins_with("res://art/"):
		s = s.trim_prefix("res://art/").get_basename()
	var low := s.to_lower()
	if MONSTER_ID_ALIASES.has(low):
		return str(MONSTER_ID_ALIASES[low])
	if Live2DPuppet.has_puppet(s):
		return s
	if not low.begins_with("mon_") and Live2DPuppet.has_puppet("mon_" + low):
		return "mon_" + low
	for cand: String in [s, "mon_" + low]:
		if FileAccess.file_exists("res://art/%s.jpg" % cand):
			return cand
	return s


func _load_monster_jpg(art_id: String) -> Texture2D:
	if _fallback_cache.has(art_id):
		var cached: Variant = _fallback_cache[art_id]
		if cached is Texture2D:
			_fallback_order.erase(art_id)
			_fallback_order.append(art_id)
			return cached as Texture2D
		_fallback_cache.erase(art_id)
		_fallback_order.erase(art_id)
	for ext: String in [".jpg", ".png", ".webp"]:
		var path := "res://art/%s%s" % [art_id, ext]
		if FileAccess.file_exists(path):
			var bytes := FileAccess.get_file_as_bytes(path)
			if not bytes.is_empty():
				var img := Image.new()
				var err := img.load_jpg_from_buffer(bytes) if ext == ".jpg" else (img.load_png_from_buffer(bytes) if ext == ".png" else img.load_webp_from_buffer(bytes))
				if err == OK and not img.is_empty():
					var tex := ImageTexture.create_from_image(img)
					_fallback_cache[art_id] = tex
					_fallback_order.append(art_id)
					while _fallback_order.size() > FALLBACK_CACHE_MAX:
						var evict := _fallback_order.pop_front() as String
						_fallback_cache.erase(evict)
					return tex
	return null


static func clear_fallback_cache() -> void:
	_fallback_cache.clear()
	_fallback_order.clear()


func _teardown_puppet() -> void:
	_using_puppet = false
	if is_instance_valid(_puppet):
		_puppet.set_viewport_active(false)
		_puppet.clear()
		_puppet.queue_free()
	_puppet = null


func _kill_tweens() -> void:
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = null
	if _dissolve_tween != null and _dissolve_tween.is_valid():
		_dissolve_tween.kill()
	_dissolve_tween = null


func _sync_process() -> void:
	var active := visible and not _monster_id.is_empty() and _motion and _quality != "low" and DisplayServer.get_name() != "headless"
	set_process(active)
	if is_instance_valid(_puppet):
		_puppet.set_viewport_active(visible and _using_puppet and _quality != "low" and DisplayServer.get_name() != "headless")
