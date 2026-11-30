class_name SpriteStage
extends Control
## Galgame character stage: max 2 simultaneous portraits (left/center/right) with feather mask shader, speaker highlight, and smooth slide/fade.

const FEATHER_SHADER := preload("res://art/sprite_feather.gdshader")
const SLOTS := ["left", "center", "right"]

var _ui: Object
var _built := false
var _slot_nodes: Dictionary = {}
var _slot_char_ids: Dictionary = {}
var _slot_order: Array[String] = []
var _slot_tweens: Dictionary = {}
var _current_speaker_id := ""


func _ready() -> void:
	_ensure_built()


func setup(ui: Object) -> void:
	_ui = ui
	_ensure_built()


func clear_immediate() -> void:
	_ensure_built()
	for pos: String in SLOTS:
		_kill_slot_tween(pos)
		var rect := _slot_nodes[pos] as TextureRect
		rect.visible = false
		rect.texture = null
		rect.modulate = Color.WHITE
		rect.scale = Vector2.ONE
		_slot_char_ids[pos] = ""
	_slot_order.clear()
	_current_speaker_id = ""


func has_active_sprites() -> bool:
	for pos: String in SLOTS:
		if not str(_slot_char_ids.get(pos, "")).is_empty():
			return true
	return false


func show_character(char_id: String, pos: String = "center", motion: bool = true) -> void:
	_ensure_built()
	var clean_id := _normalize_char_id(char_id)
	if clean_id.is_empty():
		return
	var target_pos := pos.strip_edges().to_lower()
	if target_pos not in SLOTS:
		target_pos = "center"

	var tex := _load_sprite_texture(clean_id)
	if tex == null:
		return

	# If this character is already displayed in another slot, vacate that old slot first.
	for old_pos: String in SLOTS:
		if old_pos != target_pos and str(_slot_char_ids.get(old_pos, "")) == clean_id:
			_vacate_slot(old_pos, false)

	# Enforce max 2 visible characters simultaneously.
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
			_vacate_slot(evict_pos, motion)

	var already_same := str(_slot_char_ids.get(target_pos, "")) == clean_id and (_slot_nodes[target_pos] as TextureRect).visible
	_slot_char_ids[target_pos] = clean_id
	_slot_order.erase(target_pos)
	_slot_order.append(target_pos)

	var rect := _slot_nodes[target_pos] as TextureRect
	rect.texture = tex
	_layout_slot(target_pos)
	rect.visible = true

	if not already_same and motion and DisplayServer.get_name() != "headless" and is_inside_tree():
		_kill_slot_tween(target_pos)
		var base_pos := _slot_target_position(target_pos)
		var slide_dx := -32.0 if target_pos == "left" else (32.0 if target_pos == "right" else 0.0)
		var slide_dy := 18.0 if target_pos == "center" else 0.0
		rect.position = base_pos + Vector2(slide_dx, slide_dy)
		rect.modulate.a = 0.0
		var tw := create_tween().bind_node(rect).set_parallel(true)
		_slot_tweens[target_pos] = tw
		tw.tween_property(rect, "position", base_pos, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(rect, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)
	else:
		rect.modulate.a = 1.0
		rect.position = _slot_target_position(target_pos)

	_refresh_speaker_emphasis(motion)


func hide_character(target: String = "all", motion: bool = true) -> void:
	_ensure_built()
	var clean := target.strip_edges()
	if clean.is_empty() or clean.to_lower() == "all":
		for pos: String in SLOTS:
			if not str(_slot_char_ids.get(pos, "")).is_empty():
				_vacate_slot(pos, motion)
		return
	var norm := _normalize_char_id(clean)
	for pos: String in SLOTS:
		var cid := str(_slot_char_ids.get(pos, ""))
		if cid == norm or cid == clean or pos == clean.to_lower():
			_vacate_slot(pos, motion)


func set_speaker(speaker_name: String, story: Dictionary, session: Object, motion: bool = true) -> void:
	_ensure_built()
	_current_speaker_id = _resolve_speaker_char_id(speaker_name, story, session)
	_refresh_speaker_emphasis(motion)


func resolve_speaker_id(speaker_name: String, story: Dictionary, session: Object) -> String:
	return _resolve_speaker_char_id(speaker_name, story, session)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	resized.connect(_layout_all)

	for pos: String in SLOTS:
		var rect := TextureRect.new()
		rect.name = "Sprite_" + pos
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.visible = false
		var mat := ShaderMaterial.new()
		mat.shader = FEATHER_SHADER
		mat.set_shader_parameter("feather_x", 0.22)
		mat.set_shader_parameter("feather_top", 0.20)
		mat.set_shader_parameter("feather_bottom", 0.26)
		mat.set_shader_parameter("dim", 0.0)
		mat.set_shader_parameter("tint", Color.WHITE)
		rect.material = mat
		add_child(rect)
		_slot_nodes[pos] = rect
		_slot_char_ids[pos] = ""


func _layout_all() -> void:
	for pos: String in SLOTS:
		if not str(_slot_char_ids.get(pos, "")).is_empty():
			_layout_slot(pos)


func _layout_slot(pos: String) -> void:
	var rect := _slot_nodes[pos] as TextureRect
	if rect == null:
		return
	var sz := _slot_target_size()
	rect.size = sz
	rect.pivot_offset = Vector2(sz.x * 0.5, sz.y * 0.85)
	rect.position = _slot_target_position(pos)


func _slot_target_size() -> Vector2:
	var w := size.x if size.x > 10.0 else 720.0
	var h := size.y if size.y > 10.0 else 760.0
	var active_count := _active_slot_names().size()
	var max_w := w * (0.64 if active_count <= 1 else 0.52)
	var target_h := clampf(h * 0.88, 260.0, 560.0)
	var target_w := minf(max_w, target_h * (512.0 / 686.0))
	target_h = target_w * (686.0 / 512.0)
	return Vector2(target_w, target_h)


func _slot_target_position(pos: String) -> Vector2:
	var w := size.x if size.x > 10.0 else 720.0
	var h := size.y if size.y > 10.0 else 760.0
	var sz := _slot_target_size()
	var anchor_x := 0.50
	if pos == "left":
		anchor_x = 0.27
	elif pos == "right":
		anchor_x = 0.73
	var x := clampf(w * anchor_x - sz.x * 0.5, 4.0, maxf(4.0, w - sz.x - 4.0))
	var y := maxf(8.0, h - sz.y + 18.0)
	return Vector2(x, y)


func _vacate_slot(pos: String, motion: bool) -> void:
	_slot_char_ids[pos] = ""
	_slot_order.erase(pos)
	var rect := _slot_nodes[pos] as TextureRect
	if rect == null or not rect.visible:
		return
	_kill_slot_tween(pos)
	if motion and DisplayServer.get_name() != "headless" and is_inside_tree():
		var tw := create_tween().bind_node(rect)
		_slot_tweens[pos] = tw
		tw.tween_property(rect, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			if str(_slot_char_ids.get(pos, "")).is_empty():
				rect.visible = false
				rect.texture = null
				rect.modulate.a = 1.0
		)
	else:
		rect.visible = false
		rect.texture = null
		rect.modulate.a = 1.0


func _refresh_speaker_emphasis(motion: bool) -> void:
	var active := _active_slot_names()
	for pos: String in active:
		var rect := _slot_nodes[pos] as TextureRect
		var mat := rect.material as ShaderMaterial
		var cid := str(_slot_char_ids.get(pos, ""))
		var is_speaker := _current_speaker_id.is_empty() or cid == _current_speaker_id or active.size() == 1
		var target_dim := 0.0 if is_speaker else 0.44
		var target_scale := Vector2(1.02, 1.02) if (is_speaker and active.size() > 1) else (Vector2(0.96, 0.96) if not is_speaker else Vector2.ONE)
		rect.z_index = 0
		if is_speaker and active.size() > 1:
			move_child(rect, get_child_count() - 1)
		if mat != null:
			if motion and DisplayServer.get_name() != "headless" and is_inside_tree():
				var cur_dim := float(mat.get_shader_parameter("dim"))
				var tw := create_tween().bind_node(rect).set_parallel(true)
				tw.tween_method(func(v: float) -> void:
					if is_instance_valid(mat):
						mat.set_shader_parameter("dim", v)
				, cur_dim, target_dim, 0.18)
				tw.tween_property(rect, "scale", target_scale, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				mat.set_shader_parameter("dim", target_dim)
				rect.scale = target_scale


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
	var direct_path := "res://art/%s.jpg" % char_id
	if ResourceLoader.exists(direct_path):
		return load(direct_path) as Texture2D
	return null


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


func _kill_slot_tween(pos: String) -> void:
	var tw: Variant = _slot_tweens.get(pos)
	if tw is Tween and (tw as Tween).is_valid():
		(tw as Tween).kill()
	_slot_tweens.erase(pos)
