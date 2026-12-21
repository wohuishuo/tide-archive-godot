class_name SpriteStage
extends Control
## Galgame character stage hosting up to 2 Live2DRig actors (left/center/right) + optional Mythos monster rig.
## Preserves existing show/hide/speaker highlight APIs and adds expressions, VO/typewriter lip-sync,
## dynamic rim lighting, quality tiers, pointer 2.5D focus, and intimidating monster entrances.

const SLOTS := ["left", "center", "right"]

const MONSTER_PORTRAIT_FALLBACKS := {
	"hound_of_tindalos": "mon_hound",
	"colour_out_of_space": "mon_colour",
	"serpent_person": "mon_serpent",
	"formless_spawn": "mon_shoggoth",
	"star_spawn": "mon_deep_one_priest",
	"chthonian": "mon_shoggoth",
	"elder_thing": "mon_migo",
	"fire_vampire": "mon_colour",
	"hunting_horror": "mon_byakhee",
}

const SCENE_PALETTES := {
	"harbor": {
		"ambient": Color(0.62, 0.72, 0.84, 1.0),
		"ambient_strength": 0.36,
		"rim": Color(0.42, 0.80, 0.90, 1.0),
		"rim_intensity": 0.56,
		"rim_dir": Vector2(-0.72, -0.58),
		"fog": Color(0.09, 0.16, 0.22, 1.0),
		"fog_start": 0.68,
	},
	"rain": {
		"ambient": Color(0.62, 0.72, 0.85, 1.0),
		"ambient_strength": 0.36,
		"rim": Color(0.44, 0.78, 0.90, 1.0),
		"rim_intensity": 0.55,
		"rim_dir": Vector2(-0.70, -0.60),
		"fog": Color(0.10, 0.17, 0.24, 1.0),
		"fog_start": 0.68,
	},
	"candlelight": {
		"ambient": Color(0.92, 0.78, 0.62, 1.0),
		"ambient_strength": 0.30,
		"rim": Color(1.00, 0.70, 0.34, 1.0),
		"rim_intensity": 0.54,
		"rim_dir": Vector2(0.76, -0.50),
		"fog": Color(0.18, 0.13, 0.09, 1.0),
		"fog_start": 0.72,
	},
	"sanatorium": {
		"ambient": Color(0.66, 0.74, 0.68, 1.0),
		"ambient_strength": 0.38,
		"rim": Color(0.78, 0.84, 0.58, 1.0),
		"rim_intensity": 0.54,
		"rim_dir": Vector2(-0.56, -0.72),
		"fog": Color(0.11, 0.15, 0.13, 1.0),
		"fog_start": 0.68,
	},
	"abyss": {
		"ambient": Color(0.52, 0.66, 0.76, 1.0),
		"ambient_strength": 0.40,
		"rim": Color(0.28, 0.84, 0.82, 1.0),
		"rim_intensity": 0.60,
		"rim_dir": Vector2(0.60, -0.68),
		"fog": Color(0.06, 0.14, 0.18, 1.0),
		"fog_start": 0.66,
	},
	"blood_moon": {
		"ambient": Color(0.76, 0.54, 0.58, 1.0),
		"ambient_strength": 0.36,
		"rim": Color(0.96, 0.24, 0.28, 1.0),
		"rim_intensity": 0.64,
		"rim_dir": Vector2(0.0, -0.88),
		"fog": Color(0.20, 0.08, 0.10, 1.0),
		"fog_start": 0.68,
	},
	"eldritch": {
		"ambient": Color(0.80, 0.75, 0.64, 1.0),
		"ambient_strength": 0.34,
		"rim": Color(0.96, 0.80, 0.36, 1.0),
		"rim_intensity": 0.58,
		"rim_dir": Vector2(-0.64, -0.62),
		"fog": Color(0.15, 0.13, 0.09, 1.0),
		"fog_start": 0.70,
	},
	"neutral": {
		"ambient": Color(0.78, 0.81, 0.86, 1.0),
		"ambient_strength": 0.29,
		"rim": Color(0.94, 0.88, 0.76, 1.0),
		"rim_intensity": 0.40,
		"rim_dir": Vector2(-0.66, -0.58),
		"fog": Color(0.13, 0.15, 0.19, 1.0),
		"fog_start": 0.72,
	},
}

const MAX_FALLBACK_TEX_CACHE := 12

var _ui: Object
var _audio_source: Object
var _fallback_tex_cache: Dictionary = {}
var _fallback_tex_lru: Array[String] = []
var _built := false
var _slot_nodes: Dictionary = {}
var _slot_char_ids: Dictionary = {}
var _slot_order: Array[String] = []
# Independent tween channels so expression hops/recoil/emphasis NEVER kill fade-in/out alpha tweens!
var _slot_alpha_tweens: Dictionary = {}
var _slot_pos_tweens: Dictionary = {}
var _slot_scale_tweens: Dictionary = {}
var _slot_size_tweens: Dictionary = {}
var _slot_gen: Dictionary = {}
var _char_expressions: Dictionary = {}
var _current_speaker_id := ""
var _last_story: Dictionary = {}
var _last_session: Object

var _monster_rig: Live2DRig
var _monster_id := ""
var _monster_tween: Tween

var _quality := "high"
var _motion := true
var _ambient_color := Color(0.62, 0.72, 0.84, 1.0)
var _ambient_strength := 0.36
var _rim_color := Color(0.42, 0.80, 0.90, 1.0)
var _rim_strength := 0.56
var _rim_dir := Vector2(-0.72, -0.58)
var _ground_fog_color := Color(0.09, 0.16, 0.22, 1.0)
var _ground_fog_start := 0.68
var _san_glitch := 0.0
var _wound_level := 0.0
var _light_boost := 0.0
var _choice_mode := false
var _choice_offset_y := 0.0
var _choice_tween: Tween
var _pointer_focus := Vector2.ZERO
var _speaking_active := false
var _speaking_amp := -1.0


func _ready() -> void:
	_ensure_built()


func _exit_tree() -> void:
	for pos: String in SLOTS:
		_kill_slot_all_tweens(pos)
	_kill_monster_tween()
	if _choice_tween != null and _choice_tween.is_valid():
		_choice_tween.kill()
	_choice_tween = null
	_fallback_tex_cache.clear()
	_fallback_tex_lru.clear()


func bind_audio(audio: Object) -> void:
	_audio_source = audio
	if not _built:
		return
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null:
			rig.bind_audio(audio)
	if is_instance_valid(_monster_rig):
		_monster_rig.bind_audio(audio)


func setup(ui: Object) -> void:
	_ui = ui
	_ensure_built()
	if _ui != null:
		if _ui.has_method("_fx_quality"):
			_quality = str(_ui.call("_fx_quality"))
		if _ui.has_method("_motion_enabled"):
			_motion = bool(_ui.call("_motion_enabled"))
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null:
			rig.setup(_ui)
			rig.set_quality(_quality)
			rig.set_motion(_motion)
			_apply_lighting_to_rig(rig)
			rig.set_san_glitch(_san_glitch)
	if is_instance_valid(_monster_rig):
		_monster_rig.setup(_ui)
		_monster_rig.set_quality(_quality)
		_monster_rig.set_motion(_motion)
	_auto_sync_scene_context()


func clear_immediate() -> void:
	_ensure_built()
	for pos: String in SLOTS:
		_slot_gen[pos] = int(_slot_gen.get(pos, 0)) + 1
		_kill_slot_all_tweens(pos)
		var rig := _slot_nodes[pos] as Live2DRig
		rig.clear_portrait()
		rig.modulate = Color.WHITE
		rig.scale = Vector2.ONE
		rig.set_expression("neutral", true)
		_slot_char_ids[pos] = ""
	_slot_order.clear()
	_char_expressions.clear()
	_current_speaker_id = ""
	_speaking_active = false
	_speaking_amp = -1.0
	_choice_mode = false
	_choice_offset_y = 0.0
	if _choice_tween != null and _choice_tween.is_valid():
		_choice_tween.kill()
	_choice_tween = null
	hide_monster(false)


func has_active_sprites() -> bool:
	if not _monster_id.is_empty():
		return true
	for pos: String in SLOTS:
		if not str(_slot_char_ids.get(pos, "")).is_empty():
			return true
	return false


func has_active_monster() -> bool:
	return not _monster_id.is_empty() and is_instance_valid(_monster_rig) and _monster_rig.visible


func show_character(char_id: String, pos: String = "center", motion: bool = true) -> void:
	_ensure_built()
	var clean_id := _normalize_char_id(char_id)
	if clean_id.is_empty():
		return
	var target_pos := pos.strip_edges().to_lower()
	if target_pos == "monster" or clean_id.begins_with("mon_") or clean_id.begins_with("monster_"):
		show_monster(clean_id, motion)
		return
	if target_pos not in SLOTS:
		target_pos = "center"

	var use_puppet_fast := _quality != "low" and DisplayServer.get_name() != "headless" and Live2DPuppet.has_puppet(clean_id)
	var tex: Texture2D = null
	if not use_puppet_fast:
		tex = _load_sprite_texture(clean_id)
		if tex == null:
			return

	# If this character is already displayed in another slot, vacate that old slot first.
	for old_pos: String in SLOTS:
		if old_pos != target_pos and str(_slot_char_ids.get(old_pos, "")) == clean_id:
			_vacate_slot(old_pos, false)

	# Enforce max 2 visible characters simultaneously.
	var prev_active_count := _active_slot_names().size()
	var active_slots := _active_slot_names()
	if not active_slots.has(target_pos) and active_slots.size() >= 2:
		var evict_pos := ""
		for cand: String in _slot_order:
			if cand != target_pos and not str(_slot_char_ids.get(cand, "")).is_empty() and str(_slot_char_ids.get(cand, "")) != _current_speaker_id:
				evict_pos = cand
				break
		if evict_pos.is_empty() and not _slot_order.is_empty():
			evict_pos = _slot_order[0]
		if not evict_pos.is_empty():
			_vacate_slot(evict_pos, motion, true)

	var rig := _slot_nodes[target_pos] as Live2DRig
	var already_same := str(_slot_char_ids.get(target_pos, "")) == clean_id and rig.visible
	_slot_gen[target_pos] = int(_slot_gen.get(target_pos, 0)) + 1
	_slot_char_ids[target_pos] = clean_id
	_slot_order.erase(target_pos)
	_slot_order.append(target_pos)

	_auto_sync_scene_context()
	if not already_same:
		rig.set_portrait(tex, clean_id)
		if not rig.is_using_puppet() and tex == null:
			tex = _load_sprite_texture(clean_id)
			if tex == null:
				_slot_char_ids[target_pos] = ""
				_slot_order.erase(target_pos)
				return
			rig.set_portrait(tex, clean_id)
	rig.set_quality(_quality)
	# Keep Live2D ambient breathing/blink/lip-sync alive even on instant page-skip shows!
	rig.set_motion(_motion)
	_apply_lighting_to_rig(rig)
	rig.set_san_glitch(_san_glitch)
	rig.set_pointer_focus(_pointer_focus)
	var cached_expr := str(_char_expressions.get(clean_id, "neutral"))
	rig.set_expression(cached_expr, not motion or already_same)

	var use_stage_motion := motion and _motion and DisplayServer.get_name() != "headless" and is_inside_tree()
	var count_changed := _active_slot_names().size() != prev_active_count

	# Smoothly re-layout existing actors on 1->2 / 2->1 transitions instead of popping!
	var new_sz := _slot_target_size()
	for other_pos: String in _active_slot_names():
		if other_pos != target_pos:
			_layout_slot_target(other_pos, use_stage_motion and count_changed)
	rig.size = new_sz
	rig.pivot_offset = Vector2(new_sz.x * 0.5, new_sz.y * 0.76)
	rig.visible = true

	var base_pos := _slot_target_position(target_pos)
	if not already_same and use_stage_motion:
		_kill_tween_dict(_slot_alpha_tweens, target_pos)
		_kill_tween_dict(_slot_pos_tweens, target_pos)
		var slide_dx := -34.0 if target_pos == "left" else (34.0 if target_pos == "right" else 0.0)
		var slide_dy := 20.0 if target_pos == "center" else 0.0
		rig.position = base_pos + Vector2(slide_dx, slide_dy)
		rig.modulate.a = 0.0
		rig.apply_impulse(Vector2(-slide_dx * 0.032, -0.35))
		var tw_a := create_tween().bind_node(rig)
		_slot_alpha_tweens[target_pos] = tw_a
		tw_a.tween_property(rig, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)
		var tw_p := create_tween().bind_node(rig)
		_slot_pos_tweens[target_pos] = tw_p
		tw_p.tween_property(rig, "position", base_pos, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_kill_tween_dict(_slot_alpha_tweens, target_pos)
		_kill_tween_dict(_slot_pos_tweens, target_pos)
		rig.modulate.a = 1.0
		rig.position = base_pos

	_refresh_speaker_emphasis(motion)


func show_monster(monster_id: String, motion: bool = true) -> void:
	_ensure_built()
	var clean_id := _normalize_char_id(monster_id)
	if clean_id.is_empty():
		hide_monster(motion)
		return
	var resolved_id := _resolve_monster_portrait_id(clean_id)
	var tex := _load_monster_texture(clean_id)
	if tex == null:
		return

	var already_same := _monster_id == clean_id and _monster_rig.visible
	_monster_id = clean_id
	_monster_rig.set_portrait(tex, resolved_id)
	_monster_rig.set_quality(_quality)
	_monster_rig.set_motion(_motion)
	_monster_rig.set_pointer_focus(_pointer_focus)
	_layout_monster()
	_monster_rig.visible = true
	move_child(_monster_rig, get_child_count() - 1)

	if not already_same:
		_monster_rig.trigger_monster_entrance(motion and _motion)
		# Kick secondary spring sway on human actors when a Mythos terror slams onto stage.
		for pos: String in _active_slot_names():
			var rig := _slot_nodes[pos] as Live2DRig
			if rig != null:
				rig.apply_impulse(Vector2(randf_range(-1.1, 1.1), -0.75))
	else:
		_monster_rig.set_monster_mode(true)
		_monster_rig.modulate.a = 1.0
		_monster_rig.scale = Vector2.ONE

	_refresh_speaker_emphasis(motion)


func hide_monster(motion: bool = true) -> void:
	if not is_instance_valid(_monster_rig):
		_monster_id = ""
		return
	_monster_id = ""
	if not _monster_rig.visible:
		_monster_rig.clear_portrait()
		return
	_kill_monster_tween()
	if motion and _motion and DisplayServer.get_name() != "headless" and is_inside_tree():
		_monster_tween = create_tween().bind_node(_monster_rig).set_parallel(true)
		_monster_tween.tween_property(_monster_rig, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
		_monster_tween.tween_property(_monster_rig, "scale", Vector2(1.08, 1.08), 0.22).set_trans(Tween.TRANS_QUAD)
		_monster_tween.chain().tween_callback(func() -> void:
			if _monster_id.is_empty() and is_instance_valid(_monster_rig):
				_monster_rig.clear_portrait()
				_monster_rig.modulate.a = 1.0
				_monster_rig.scale = Vector2.ONE
		)
	else:
		_monster_rig.clear_portrait()
		_monster_rig.modulate.a = 1.0
		_monster_rig.scale = Vector2.ONE
	_refresh_speaker_emphasis(motion)


func hide_character(target: String = "all", motion: bool = true) -> void:
	_ensure_built()
	var clean := target.strip_edges()
	if clean.is_empty() or clean.to_lower() == "all":
		for pos: String in SLOTS:
			if not str(_slot_char_ids.get(pos, "")).is_empty():
				_vacate_slot(pos, motion)
		hide_monster(motion)
		return
	if clean.to_lower() == "monster" or clean == _monster_id or _normalize_char_id(clean) == _monster_id:
		hide_monster(motion)
		return
	var norm := _normalize_char_id(clean)
	for pos: String in SLOTS:
		var cid := str(_slot_char_ids.get(pos, ""))
		if cid == norm or cid == clean or pos == clean.to_lower():
			_vacate_slot(pos, motion)


func set_speaker(speaker_name: String, story: Dictionary, session: Object, motion: bool = true) -> void:
	_ensure_built()
	_last_story = story
	_last_session = session
	_current_speaker_id = _resolve_speaker_char_id(speaker_name, story, session)
	if session != null and session.has_method("current"):
		var cur_scene: Variant = session.call("current")
		if cur_scene is Dictionary:
			set_scene_palette(cur_scene as Dictionary)
		var san_var: Variant = session.get("sanity")
		if san_var is int or san_var is float:
			var san_ratio := clampf(float(san_var) / 100.0, 0.0, 1.0)
			set_san_glitch(clampf((0.42 - san_ratio) / 0.42, 0.0, 1.0) if san_ratio < 0.42 else 0.0)
	_refresh_speaker_emphasis(motion)
	_apply_speaking_state()


func resolve_speaker_id(speaker_name: String, story: Dictionary, session: Object) -> String:
	return _resolve_speaker_char_id(speaker_name, story, session)


func set_expression(char_id: String, expr: String) -> void:
	_ensure_built()
	var norm_expr := Live2DRig.normalize_expression(expr)
	var clean := char_id.strip_edges()
	var low := clean.to_lower()

	if low == "all":
		for pos: String in _active_slot_names():
			var cid := str(_slot_char_ids.get(pos, ""))
			if not cid.is_empty():
				_char_expressions[cid] = norm_expr
			(_slot_nodes[pos] as Live2DRig).set_expression(norm_expr)
			_play_expression_hop(pos, norm_expr)
		return

	if low == "monster":
		if is_instance_valid(_monster_rig) and _monster_rig.visible:
			_monster_rig.set_expression(norm_expr)
		return

	# Empty / "speaker" / "current" targets the active speaker (or sole visible actor).
	if low.is_empty() or low == "speaker" or low == "current":
		var target_pos := _resolve_speaking_slot()
		if not target_pos.is_empty():
			var cid := str(_slot_char_ids.get(target_pos, ""))
			if not cid.is_empty():
				_char_expressions[cid] = norm_expr
			(_slot_nodes[target_pos] as Live2DRig).set_expression(norm_expr)
			_play_expression_hop(target_pos, norm_expr)
		return

	# Slot name match ("left", "center", "right")
	if low in SLOTS:
		var cid := str(_slot_char_ids.get(low, ""))
		if not cid.is_empty():
			_char_expressions[cid] = norm_expr
		var rig := _slot_nodes[low] as Live2DRig
		if rig != null and rig.visible:
			rig.set_expression(norm_expr)
			_play_expression_hop(low, norm_expr)
		return

	# Character ID or localized display name match (also caches for upcoming show_character!)
	var norm_id := _normalize_char_id(clean)
	if not _last_story.is_empty():
		var resolved_from_name := _resolve_speaker_char_id(clean, _last_story, _last_session)
		if not resolved_from_name.is_empty():
			norm_id = resolved_from_name
	_char_expressions[norm_id] = norm_expr
	var matched := false
	for pos: String in _active_slot_names():
		var cid := str(_slot_char_ids.get(pos, ""))
		if cid == norm_id or cid == clean or cid == "npc_" + norm_id or cid == "cast_" + norm_id or cid.trim_prefix("npc_") == norm_id or cid.trim_prefix("cast_") == norm_id:
			(_slot_nodes[pos] as Live2DRig).set_expression(norm_expr)
			_play_expression_hop(pos, norm_expr)
			matched = true
	if not matched and not _active_slot_names().is_empty() and _active_slot_names().size() == 1:
		# Graceful fallback if stage directive uses shorthand name while single actor is visible.
		var sole_pos := _active_slot_names()[0]
		(_slot_nodes[sole_pos] as Live2DRig).set_expression(norm_expr)
		_play_expression_hop(sole_pos, norm_expr)


func set_speaking_pulse(active: bool, amp: float = -1.0) -> void:
	_ensure_built()
	_speaking_active = active
	_speaking_amp = amp
	_apply_speaking_state()


func set_rim_color(color: Color, strength: float = -1.0) -> void:
	_ensure_built()
	_rim_color = color
	if strength >= 0.0:
		_rim_strength = clampf(strength, 0.0, 1.5)
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null:
			_apply_lighting_to_rig(rig)


func set_mood_rim(mood: String) -> void:
	var key := mood.strip_edges().to_lower()
	var pal_key := _resolve_palette_key(key)
	set_scene_palette(pal_key)


func set_scene_palette(key_or_scene: Variant, ambient_override: Color = Color(0.0, 0.0, 0.0, 0.0), rim_override: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	_ensure_built()
	var lookup_raw := ""
	if key_or_scene is Dictionary:
		var sd := key_or_scene as Dictionary
		lookup_raw = "%s %s %s" % [str(sd.get("mood", "")), str(sd.get("art", "")), str(sd.get("place", ""))]
	else:
		lookup_raw = str(key_or_scene)
	var pal_key := _resolve_palette_key(lookup_raw)
	var pal: Dictionary = SCENE_PALETTES.get(pal_key, SCENE_PALETTES["neutral"])
	_ambient_color = ambient_override if ambient_override.a > 0.01 else (pal["ambient"] as Color)
	_ambient_strength = float(pal["ambient_strength"])
	_rim_color = rim_override if rim_override.a > 0.01 else (pal["rim"] as Color)
	_rim_strength = float(pal["rim_intensity"])
	_rim_dir = pal["rim_dir"] as Vector2
	_ground_fog_color = pal["fog"] as Color
	_ground_fog_start = float(pal["fog_start"])
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null:
			_apply_lighting_to_rig(rig)


func set_san_glitch(value: float) -> void:
	_ensure_built()
	_san_glitch = clampf(value, 0.0, 1.0)
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null:
			rig.set_san_glitch(_san_glitch)


func set_wound_state(value: float) -> void:
	_ensure_built()
	_wound_level = clampf(value, 0.0, 1.0)
	var wound_tint := Color(1.0, 1.0 - _wound_level * 0.14, 1.0 - _wound_level * 0.12, 1.0)
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null:
			rig.set_tint(wound_tint)
			if rig.has_method("set_wound_state"):
				rig.set_wound_state(_wound_level)
			if _wound_level > 0.35 and rig.get_expression() == "neutral":
				rig.set_expression("tense")


func set_light_boost(value: float) -> void:
	_ensure_built()
	_light_boost = clampf(value, 0.0, 1.0)
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null:
			_apply_lighting_to_rig(rig)


func set_choice_mode(active: bool) -> void:
	_ensure_built()
	if _choice_mode == active:
		return
	_choice_mode = active
	var target_shift := -34.0 if active else 0.0
	if _choice_tween != null and _choice_tween.is_valid():
		_choice_tween.kill()
	if _motion and DisplayServer.get_name() != "headless" and is_inside_tree():
		_choice_tween = create_tween().bind_node(self)
		_choice_tween.tween_method(func(val: float) -> void:
			_choice_offset_y = val
			for pos: String in _active_slot_names():
				(_slot_nodes[pos] as Live2DRig).position = _slot_target_position(pos)
		, _choice_offset_y, target_shift, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_choice_offset_y = target_shift
		for pos: String in _active_slot_names():
			(_slot_nodes[pos] as Live2DRig).position = _slot_target_position(pos)


func get_head_rect_global(char_id: String = "") -> Rect2:
	_ensure_built()
	var clean := char_id.strip_edges().to_lower()
	var active := _active_slot_names()
	if active.is_empty():
		return Rect2()
	if clean == "speaker" or clean == "current":
		var spk_pos := _resolve_speaking_slot()
		if not spk_pos.is_empty():
			return (_slot_nodes[spk_pos] as Live2DRig).get_head_rect_global()
		return Rect2()
	if clean in SLOTS:
		var rig := _slot_nodes[clean] as Live2DRig
		return rig.get_head_rect_global() if rig.visible else Rect2()
	if not clean.is_empty():
		var norm := _normalize_char_id(char_id)
		for pos: String in active:
			if str(_slot_char_ids.get(pos, "")) == norm:
				return (_slot_nodes[pos] as Live2DRig).get_head_rect_global()
		return Rect2()
	var merged := Rect2()
	var has_any := false
	for pos: String in active:
		var r := (_slot_nodes[pos] as Live2DRig).get_head_rect_global()
		if r.size.x > 0.0 and r.size.y > 0.0:
			merged = merged.merge(r) if has_any else r
			has_any = true
	return merged


func set_quality(tier: String) -> void:
	_ensure_built()
	var norm := tier.strip_edges().to_lower()
	if norm not in ["high", "medium", "low"]:
		norm = "high"
	_quality = norm
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null:
			rig.set_quality(_quality)
	if is_instance_valid(_monster_rig):
		_monster_rig.set_quality(_quality)


func set_motion(enabled: bool) -> void:
	_ensure_built()
	_motion = enabled
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null:
			rig.set_motion(_motion)
	if is_instance_valid(_monster_rig):
		_monster_rig.set_motion(_motion)


func set_pointer_focus(norm_pos: Vector2) -> void:
	_pointer_focus = Vector2(clampf(norm_pos.x, -1.0, 1.0), clampf(norm_pos.y, -1.0, 1.0))
	if not _built:
		return
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null and rig.visible:
			rig.set_pointer_focus(_pointer_focus)
	if is_instance_valid(_monster_rig) and _monster_rig.visible:
		_monster_rig.set_pointer_focus(_pointer_focus)


func trigger_shock(strength: float = 1.0) -> void:
	if not _built or not _motion or _quality == "low":
		return
	var s := clampf(strength, 0.2, 2.0)
	for pos: String in _active_slot_names():
		var rig := _slot_nodes[pos] as Live2DRig
		if rig != null:
			rig.apply_impulse(Vector2(randf_range(-1.2, 1.2) * s, -0.8 * s))
			_play_recoil(pos, (-12.0 if pos == "left" else 12.0) * s)
	if is_instance_valid(_monster_rig) and _monster_rig.visible:
		_monster_rig.apply_impulse(Vector2(randf_range(-0.9, 0.9) * s, -0.6 * s))


func _input(event: InputEvent) -> void:
	if not _built or not visible or not _motion or _quality == "low" or DisplayServer.get_name() == "headless":
		return
	if not has_active_sprites():
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var p := Vector2.ZERO
	var has_pos := false
	if event is InputEventMouseMotion:
		p = (event as InputEventMouseMotion).position
		has_pos = true
	elif event is InputEventScreenDrag:
		p = (event as InputEventScreenDrag).position
		has_pos = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		p = (event as InputEventScreenTouch).position
		has_pos = true
	if has_pos:
		var norm := Vector2((p.x / vp_size.x) * 2.0 - 1.0, (p.y / vp_size.y) * 2.0 - 1.0)
		set_pointer_focus(norm)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	resized.connect(_layout_all)

	for pos: String in SLOTS:
		var rig := Live2DRig.new()
		rig.name = "Sprite_" + pos
		rig.visible = false
		rig.setup(_ui)
		if is_instance_valid(_audio_source):
			rig.bind_audio(_audio_source)
		rig.set_quality(_quality)
		rig.set_motion(_motion)
		_apply_lighting_to_rig(rig)
		rig.set_san_glitch(_san_glitch)
		add_child(rig)
		_slot_nodes[pos] = rig
		_slot_char_ids[pos] = ""

	_monster_rig = Live2DRig.new()
	_monster_rig.name = "Sprite_monster"
	_monster_rig.visible = false
	_monster_rig.setup(_ui)
	if is_instance_valid(_audio_source):
		_monster_rig.bind_audio(_audio_source)
	_monster_rig.set_quality(_quality)
	_monster_rig.set_motion(_motion)
	add_child(_monster_rig)


func _layout_all() -> void:
	for pos: String in SLOTS:
		if not str(_slot_char_ids.get(pos, "")).is_empty():
			_layout_slot(pos)
	if not _monster_id.is_empty():
		_layout_monster()


func _layout_slot(pos: String) -> void:
	var rig := _slot_nodes[pos] as Live2DRig
	if rig == null:
		return
	var sz := _slot_target_size()
	rig.size = sz
	rig.pivot_offset = Vector2(sz.x * 0.5, sz.y * 0.76)
	rig.position = _slot_target_position(pos)


func _layout_slot_target(pos: String, animated: bool) -> void:
	var rig := _slot_nodes[pos] as Live2DRig
	if rig == null:
		return
	var sz := _slot_target_size()
	var piv := Vector2(sz.x * 0.5, sz.y * 0.76)
	var dst := _slot_target_position(pos)
	if animated and is_inside_tree() and rig.visible:
		_kill_tween_dict(_slot_pos_tweens, pos)
		_kill_tween_dict(_slot_size_tweens, pos)
		var tw_p := create_tween().bind_node(rig)
		_slot_pos_tweens[pos] = tw_p
		tw_p.tween_property(rig, "position", dst, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var tw_s := create_tween().bind_node(rig).set_parallel(true)
		_slot_size_tweens[pos] = tw_s
		tw_s.tween_property(rig, "size", sz, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_s.tween_property(rig, "pivot_offset", piv, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_kill_tween_dict(_slot_pos_tweens, pos)
		_kill_tween_dict(_slot_size_tweens, pos)
		rig.size = sz
		rig.pivot_offset = piv
		rig.position = dst


func _layout_monster() -> void:
	if not is_instance_valid(_monster_rig):
		return
	var w := size.x if size.x > 10.0 else 720.0
	var h := size.y if size.y > 10.0 else 760.0
	var max_w := w * 0.86
	var target_h := clampf(h * 0.98, 320.0, 680.0)
	var target_w := minf(max_w, target_h * (512.0 / 686.0))
	target_h = target_w * (686.0 / 512.0)
	var sz := Vector2(target_w, target_h)
	_monster_rig.size = sz
	_monster_rig.pivot_offset = Vector2(sz.x * 0.5, sz.y * 0.65)
	_monster_rig.position = Vector2(clampf(w * 0.5 - sz.x * 0.5, 4.0, maxf(4.0, w - sz.x - 4.0)), maxf(4.0, h - sz.y + 12.0))


func _slot_target_size() -> Vector2:
	var w := size.x if size.x > 10.0 else 720.0
	var h := size.y if size.y > 10.0 else 760.0
	var vp_h := _viewport_height(h)
	var active_count := _active_slot_names().size()
	# Hero waist-up commercial VN framing (~1.23x single / ~1.28x dual, slightly tighter on narrow 540px phones).
	var dual_h_mul := 0.68 if w <= 600.0 else 0.72
	var dual_w_mul := 0.88 if w <= 600.0 else 0.92
	var desired_h := clampf(vp_h * (0.86 if active_count <= 1 else dual_h_mul), 430.0, 1140.0)
	var max_w := w * (1.15 if active_count <= 1 else dual_w_mul)
	var target_w := minf(max_w, desired_h * (512.0 / 686.0))
	var target_h := target_w * (686.0 / 512.0)
	return Vector2(target_w, target_h)


func _slot_target_position(pos: String) -> Vector2:
	var w := size.x if size.x > 10.0 else 720.0
	var h := size.y if size.y > 10.0 else 760.0
	var sz := _slot_target_size()
	var active_count := _active_slot_names().size()
	var anchor_x := 0.50
	if pos == "left":
		anchor_x = (0.215 if w <= 600.0 else 0.235) if active_count > 1 else 0.27
	elif pos == "right":
		anchor_x = (0.785 if w <= 600.0 else 0.765) if active_count > 1 else 0.73
	# Allow subtle symmetric shoulder overhang on tight portrait phones while keeping faces 100% framed & separated.
	var margin_x := -sz.x * 0.28 if active_count > 1 else -sz.x * 0.08
	var x := clampf(w * anchor_x - sz.x * 0.5, margin_x, maxf(margin_x, w - sz.x - margin_x))
	# Anchor waist/hands behind bottom dock while keeping tall crowns (top y ~0.05) clear of top HUD bar.
	var crown_floor_y := clampf(h * 0.025, 6.0, 22.0) - sz.y * 0.048
	var base_y := h - sz.y * 0.74
	var y := clampf(base_y + _choice_offset_y, crown_floor_y, maxf(crown_floor_y, h * 0.14))
	return Vector2(x, y)


func _viewport_height(fallback_h: float) -> float:
	if is_inside_tree() and get_viewport() != null:
		var vh := get_viewport().get_visible_rect().size.y
		if vh > 100.0:
			return vh
	return maxf(fallback_h * 1.45, 768.0)


func _vacate_slot(pos: String, motion: bool, skip_relayout: bool = false) -> void:
	_slot_gen[pos] = int(_slot_gen.get(pos, 0)) + 1
	var my_gen := int(_slot_gen[pos])
	_slot_char_ids[pos] = ""
	_slot_order.erase(pos)
	var rig := _slot_nodes[pos] as Live2DRig
	if rig == null or not rig.visible:
		if not skip_relayout:
			_layout_all_target(motion and _motion and DisplayServer.get_name() != "headless" and is_inside_tree())
		return
	rig.set_speaking_pulse(false, 0.0)
	_kill_tween_dict(_slot_alpha_tweens, pos)
	if motion and _motion and DisplayServer.get_name() != "headless" and is_inside_tree():
		var tw := create_tween().bind_node(rig)
		_slot_alpha_tweens[pos] = tw
		tw.tween_property(rig, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			if int(_slot_gen.get(pos, 0)) == my_gen and str(_slot_char_ids.get(pos, "")).is_empty() and is_instance_valid(rig):
				rig.clear_portrait()
				rig.modulate.a = 1.0
		)
	else:
		_kill_slot_all_tweens(pos)
		rig.clear_portrait()
		rig.modulate.a = 1.0
	if not skip_relayout:
		_layout_all_target(motion and _motion and DisplayServer.get_name() != "headless" and is_inside_tree())


func _layout_all_target(animated: bool) -> void:
	for pos: String in SLOTS:
		if not str(_slot_char_ids.get(pos, "")).is_empty():
			_layout_slot_target(pos, animated)
	if not _monster_id.is_empty():
		_layout_monster()


func _refresh_speaker_emphasis(motion: bool) -> void:
	var active := _active_slot_names()
	var monster_on := has_active_monster()
	for pos: String in active:
		var rig := _slot_nodes[pos] as Live2DRig
		var cid := str(_slot_char_ids.get(pos, ""))
		var is_speaker := (not monster_on) and (_current_speaker_id.is_empty() or cid == _current_speaker_id or active.size() == 1)
		var target_dim := 0.58 if monster_on else (0.0 if is_speaker else 0.34)
		var target_scale := Vector2(0.90, 0.90) if monster_on else (Vector2(1.04, 1.04) if (is_speaker and active.size() > 1) else (Vector2(0.94, 0.94) if not is_speaker else Vector2.ONE))
		# Keep z_index=0 so active speakers NEVER draw above DialogueBox/ChoiceOverlay siblings!
		# Depth layering among actors uses sibling order (move_child) strictly inside SpriteStage.
		rig.z_index = 0
		if is_speaker and active.size() > 1 and not monster_on:
			move_child(rig, maxi(0, get_child_count() - 2))
		var use_motion := motion and _motion and DisplayServer.get_name() != "headless" and is_inside_tree()
		rig.set_dim(target_dim, not use_motion)
		# Subtle social gaze tracking: non-speaker glances gently toward the speaker when 2 actors share the stage.
		if active.size() > 1 and not monster_on and not is_speaker:
			var gaze_x := 0.45 if pos == "left" else (-0.45 if pos == "right" else 0.0)
			rig.set_gaze_bias(Vector2(gaze_x, 0.0))
		else:
			rig.set_gaze_bias(Vector2.ZERO)
		_kill_tween_dict(_slot_scale_tweens, pos)
		if use_motion:
			var tw := create_tween().bind_node(rig)
			_slot_scale_tweens[pos] = tw
			tw.tween_property(rig, "scale", target_scale, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			rig.scale = target_scale
	if monster_on and is_instance_valid(_monster_rig):
		move_child(_monster_rig, get_child_count() - 1)


func _apply_speaking_state() -> void:
	var spk_slot := _resolve_speaking_slot()
	for pos: String in SLOTS:
		var rig := _slot_nodes[pos] as Live2DRig
		if rig == null:
			continue
		if pos == spk_slot and rig.visible:
			rig.set_speaking_pulse(_speaking_active, _speaking_amp)
		else:
			rig.set_speaking_pulse(false, 0.0)


func _resolve_speaking_slot() -> String:
	var active := _active_slot_names()
	if active.is_empty():
		return ""
	if not _current_speaker_id.is_empty():
		for pos: String in active:
			if str(_slot_char_ids.get(pos, "")) == _current_speaker_id:
				return pos
	if active.size() == 1:
		return active[0]
	return _slot_order[-1] if not _slot_order.is_empty() else active[0]


func _active_slot_names() -> Array[String]:
	var out: Array[String] = []
	for pos: String in SLOTS:
		if not str(_slot_char_ids.get(pos, "")).is_empty():
			out.append(pos)
	return out


func _normalize_char_id(raw: String) -> String:
	var s := raw.strip_edges()
	if s.begins_with("res://art/"):
		s = s.trim_prefix("res://art/").get_basename()
	return s


func _load_sprite_texture(char_id: String) -> Texture2D:
	if _ui != null and _ui.has_method("_texture"):
		var tex := _ui.call("_texture", char_id) as Texture2D
		if tex != null:
			return tex
		if not char_id.begins_with("npc_") and not char_id.begins_with("cast_"):
			var npc_tex := _ui.call("_texture", "npc_" + char_id) as Texture2D
			if npc_tex != null:
				return npc_tex
			var cast_tex := _ui.call("_texture", "cast_" + char_id) as Texture2D
			if cast_tex != null:
				return cast_tex
	var candidates: Array[String] = [char_id]
	if not char_id.begins_with("npc_") and not char_id.begins_with("cast_"):
		candidates.append("npc_" + char_id)
		candidates.append("cast_" + char_id)
	for cid: String in candidates:
		var fb := _load_art_texture_fallback(cid)
		if fb != null:
			return fb
	return null


func _resolve_monster_portrait_id(monster_id: String) -> String:
	if MONSTER_PORTRAIT_FALLBACKS.has(monster_id):
		return str(MONSTER_PORTRAIT_FALLBACKS[monster_id])
	if monster_id.begins_with("mon_") or monster_id.begins_with("monster_"):
		return monster_id
	return "mon_" + monster_id


func _load_monster_texture(monster_id: String) -> Texture2D:
	var candidates: Array[String] = [monster_id]
	if MONSTER_PORTRAIT_FALLBACKS.has(monster_id):
		candidates.append(str(MONSTER_PORTRAIT_FALLBACKS[monster_id]))
	if not monster_id.begins_with("mon_"):
		candidates.append("mon_" + monster_id)
	if not monster_id.begins_with("monster_"):
		candidates.append("monster_" + monster_id)
	for cid: String in candidates:
		if _ui != null and _ui.has_method("_texture"):
			var tex := _ui.call("_texture", cid) as Texture2D
			if tex != null:
				return tex
		var fb := _load_art_texture_fallback(cid)
		if fb != null:
			return fb
	return null


func _load_art_texture_fallback(art_id: String) -> Texture2D:
	if _fallback_tex_cache.has(art_id):
		return _fallback_tex_cache[art_id] as Texture2D
	for ext: String in [".jpg", ".png", ".webp"]:
		var path := "res://art/%s%s" % [art_id, ext]
		if FileAccess.file_exists(path):
			var bytes := FileAccess.get_file_as_bytes(path)
			if not bytes.is_empty():
				var img := Image.new()
				var err := ERR_CANT_OPEN
				if ext == ".png":
					err = img.load_png_from_buffer(bytes)
				elif ext == ".webp":
					err = img.load_webp_from_buffer(bytes)
				else:
					err = img.load_jpg_from_buffer(bytes)
				if err == OK and not img.is_empty():
					var itex := ImageTexture.create_from_image(img)
					_cache_fallback_tex(art_id, itex)
					return itex
		elif ResourceLoader.exists(path):
			var rtex := load(path) as Texture2D
			if rtex != null:
				_cache_fallback_tex(art_id, rtex)
				return rtex
	return null


func _cache_fallback_tex(art_id: String, tex: Texture2D) -> void:
	_fallback_tex_cache[art_id] = tex
	_fallback_tex_lru.erase(art_id)
	_fallback_tex_lru.append(art_id)
	while _fallback_tex_lru.size() > MAX_FALLBACK_TEX_CACHE:
		_fallback_tex_cache.erase(_fallback_tex_lru.pop_front())


func _resolve_speaker_char_id(speaker: String, story: Dictionary, session: Object) -> String:
	var spk := speaker.strip_edges()
	if spk.is_empty():
		return ""
	var portraits_var: Variant = story.get("portraits", {})
	if portraits_var is Dictionary and (portraits_var as Dictionary).has(spk):
		return _normalize_char_id(str((portraits_var as Dictionary)[spk]))
	for ch_var: Variant in story.get("characters", []):
		if ch_var is Dictionary and str((ch_var as Dictionary).get("name", "")) == spk:
			var ch := ch_var as Dictionary
			var pid := str(ch.get("portrait", ch.get("id", "")))
			if not pid.is_empty():
				return pid if (pid.begins_with("npc_") or pid.begins_with("cast_")) else ("cast_" + pid)
	if session != null and session.get("investigator") is Dictionary:
		var inv: Dictionary = session.get("investigator")
		if str(inv.get("name", "")) == spk:
			var pid := str(inv.get("portrait", inv.get("id", "")))
			if not pid.is_empty():
				return pid if (pid.begins_with("npc_") or pid.begins_with("cast_")) else ("cast_" + pid)
	return ""


func _kill_tween_dict(dict: Dictionary, pos: String) -> void:
	var tw: Variant = dict.get(pos)
	if tw is Tween and (tw as Tween).is_valid():
		(tw as Tween).kill()
	dict.erase(pos)


func _kill_slot_all_tweens(pos: String) -> void:
	_kill_tween_dict(_slot_alpha_tweens, pos)
	_kill_tween_dict(_slot_pos_tweens, pos)
	_kill_tween_dict(_slot_scale_tweens, pos)
	_kill_tween_dict(_slot_size_tweens, pos)


func _kill_monster_tween() -> void:
	if _monster_tween != null and _monster_tween.is_valid():
		_monster_tween.kill()
	_monster_tween = null


func _apply_lighting_to_rig(rig: Live2DRig) -> void:
	if rig == null:
		return
	var eff_amb := maxf(0.18, _ambient_strength - _light_boost * 0.14)
	var eff_rim := _rim_color.lerp(Color(1.0, 0.78, 0.42, 1.0), _light_boost * 0.45)
	var eff_rim_str := clampf(_rim_strength + _light_boost * 0.24, 0.0, 1.35)
	rig.set_scene_lighting(_ambient_color, eff_amb, eff_rim, eff_rim_str, _rim_dir, _ground_fog_color, _ground_fog_start)


func _resolve_palette_key(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	if SCENE_PALETTES.has(s):
		return s
	if s.contains("blood") or s.contains("danger") or s.contains("crimson") or s.contains("combat") or s.contains("ritual"):
		return "blood_moon"
	if s.contains("sanatorium") or s.contains("bg2_") or s.contains("asylum") or s.contains("hospital") or s.contains("ward") or s.contains("fog"):
		return "sanatorium"
	if s.contains("abyss") or s.contains("beneath") or s.contains("bg_") or s.contains("deep") or s.contains("crypt") or s.contains("teal") or s.contains("cellar"):
		return "abyss"
	if s.contains("candle") or s.contains("lantern") or s.contains("amber") or s.contains("warm") or s.contains("tavern") or s.contains("inn") or s.contains("bt_") or s.contains("bulltown"):
		return "candlelight"
	if s.contains("eldritch") or s.contains("yellow") or s.contains("gold") or s.contains("occult") or s.contains("bell"):
		return "eldritch"
	if s.contains("harbor") or s.contains("dock") or s.contains("pier") or s.contains("reef") or s.contains("rf_") or s.contains("sea") or s.contains("tide") or s.contains("echo_") or s.contains("rain"):
		return "rain"
	return "neutral"


func _auto_sync_scene_context() -> void:
	if _ui == null:
		return
	var sess: Variant = _ui.get("_session")
	if sess == null or not (sess is Object):
		return
	var so := sess as Object
	if so.has_method("current"):
		var cur_v: Variant = so.call("current")
		if cur_v is Dictionary:
			set_scene_palette(cur_v as Dictionary)
	var san_v: Variant = so.get("sanity")
	if san_v is int or san_v is float:
		var ratio := clampf(float(san_v) / 100.0, 0.0, 1.0)
		_san_glitch = clampf((0.42 - ratio) / 0.42, 0.0, 1.0) if ratio < 0.42 else 0.0


func _play_expression_hop(pos: String, expr: String) -> void:
	if not _motion or _quality == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var rig := _slot_nodes.get(pos) as Live2DRig
	if rig == null or not rig.visible:
		return
	var hop_y := 0.0
	if expr == "shock":
		hop_y = -14.0
	elif expr == "smirk":
		hop_y = -6.5
	elif expr == "mad":
		hop_y = 6.0
	else:
		return
	# If an entrance slide/relayout tween is currently moving this rig, add spring impulse without killing fade-in or slide!
	var active_pos_tw: Variant = _slot_pos_tweens.get(pos)
	if active_pos_tw is Tween and (active_pos_tw as Tween).is_valid():
		rig.apply_impulse(Vector2(0.0, hop_y * 0.08))
		return
	var base := _slot_target_position(pos)
	var tw := create_tween().bind_node(rig)
	_slot_pos_tweens[pos] = tw
	tw.tween_property(rig, "position:y", base.y + hop_y, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rig, "position:y", base.y, 0.19).set_trans(Tween.TRANS_BOUNCE if expr == "smirk" else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _play_recoil(pos: String, dx: float) -> void:
	if not _motion or _quality == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var rig := _slot_nodes.get(pos) as Live2DRig
	if rig == null or not rig.visible:
		return
	_kill_tween_dict(_slot_pos_tweens, pos)
	var base := _slot_target_position(pos)
	var tw := create_tween().bind_node(rig)
	_slot_pos_tweens[pos] = tw
	tw.tween_property(rig, "position:x", base.x + dx, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rig, "position:x", base.x, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
