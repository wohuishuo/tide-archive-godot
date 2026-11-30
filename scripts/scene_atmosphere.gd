extends Control
## Multi-layer fog parallax + warm lantern flicker atmospheric overlay (low overhead, tier-gated).

var _layers: Array[TextureRect] = []
var _lantern: TextureRect
var _tween: Tween
var _lantern_tween: Tween
var _spec: Dictionary = {}
var _active := false
var _lantern_active := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(_on_resized)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.28, 0.52, 0.8, 1.0])
	grad.colors = PackedColorArray([Color.TRANSPARENT, Color(1, 1, 1, 0.30), Color.WHITE, Color(1, 1, 1, 0.20), Color.TRANSPARENT])
	var band_tex := GradientTexture2D.new()
	band_tex.gradient = grad
	band_tex.fill = GradientTexture2D.FILL_RADIAL
	band_tex.fill_from = Vector2(0.5, 0.5)
	band_tex.fill_to = Vector2(1.0, 0.66)
	band_tex.width = 180
	band_tex.height = 72

	for i in 3:
		var rect := TextureRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.texture = band_tex
		add_child(rect)
		_layers.append(rect)

	var l_grad := Gradient.new()
	l_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	l_grad.colors = PackedColorArray([Color(1.0, 0.78, 0.44, 0.34), Color(0.95, 0.58, 0.22, 0.14), Color(0.9, 0.45, 0.15, 0.0)])
	var l_tex := GradientTexture2D.new()
	l_tex.gradient = l_grad
	l_tex.fill = GradientTexture2D.FILL_RADIAL
	l_tex.fill_from = Vector2(0.5, 0.5)
	l_tex.fill_to = Vector2(1.0, 0.5)
	l_tex.width = 160
	l_tex.height = 160
	_lantern = TextureRect.new()
	_lantern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lantern.texture = l_tex
	_lantern.visible = false
	add_child(_lantern)
	hide()


func stop() -> void:
	_active = false
	_lantern_active = false
	_spec = {}
	if _tween and _tween.is_valid():
		_tween.kill()
	if _lantern_tween and _lantern_tween.is_valid():
		_lantern_tween.kill()
	if is_instance_valid(_lantern):
		_lantern.hide()
	hide()


func enter(art_id: String, enabled: bool, fx_tier: String = "high") -> void:
	stop()
	if not enabled or fx_tier == "low" or _layers.is_empty():
		return

	var has_fog := false
	var has_lantern := false

	if art_id.begins_with("ferry_") or art_id == "echo_basin" or art_id.begins_with("bg_blizzard") or art_id in ["bell_fog", "bell_road", "bell_harbor", "bell_square", "bell_forest_edge", "bell_ancient_trees"]:
		_spec = {"color": Color("#a4c3bf"), "extent": Vector2(1.55, 0.24), "start": Vector2(-0.55, 0.30), "end": Vector2(0.22, 0.24)}
		has_fog = true
	elif art_id in ["glass_darkroom", "glass_print", "bell_ritual", "bell_chapel", "bell_tower_inside"] or art_id.begins_with("bt_mine") or art_id.begins_with("bt_quarantine") or art_id.begins_with("bg_cabin") or art_id.begins_with("bg_altar"):
		_spec = {"color": Color("#d18454"), "extent": Vector2(0.90, 0.44), "start": Vector2(0.10, 0.14), "end": Vector2(0.24, 0.20)}
		has_fog = true
		has_lantern = true
	elif art_id.begins_with("ward_") or art_id == "epilogue_hall" or art_id.begins_with("bt_") or art_id.begins_with("bg_") or art_id in ["bell_dawn", "bell_inn", "bell_teacher_house", "bell_records", "bell_saltworks", "bell_cave"]:
		_spec = {"color": Color("#e6cc98"), "extent": Vector2(0.78, 0.28), "start": Vector2(0.30, 0.10), "end": Vector2(0.45, 0.15)}
		has_fog = true
		has_lantern = art_id.begins_with("bt_") or art_id.begins_with("bell_inn") or art_id.begins_with("bell_cave")
	else:
		return

	_active = has_fog
	_lantern_active = has_lantern and fx_tier == "high"
	_apply_bands(fx_tier)


func _on_resized() -> void:
	if _active and not _spec.is_empty():
		_apply_bands("high")


func _apply_bands(fx_tier: String) -> void:
	if size.x <= 0.0 or size.y <= 0.0 or _spec.is_empty() or _layers.is_empty():
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	if _lantern_tween and _lantern_tween.is_valid():
		_lantern_tween.kill()

	var color: Color = _spec["color"]
	var extent: Vector2 = _spec["extent"]
	var start: Vector2 = _spec["start"]
	var end: Vector2 = _spec["end"]
	var active_layers := 3 if fx_tier == "high" else 2
	show()

	_tween = create_tween().set_parallel(true)
	for i in _layers.size():
		var band := _layers[i]
		if i >= active_layers:
			band.visible = false
			continue
		band.visible = true
		var offset := Vector2(-0.14, 0.08) * i
		var duration := 2.4 + 0.55 * i
		band.size = size * extent * (1.0 + 0.12 * i)
		band.position = size * (start + offset)
		band.modulate = Color(color, 0.0)
		_tween.tween_property(band, "position", size * (end + offset), duration).set_trans(Tween.TRANS_SINE)
		_tween.tween_property(band, "modulate:a", 0.16 - 0.035 * i, 0.55).set_delay(0.16)
		_tween.tween_property(band, "modulate:a", 0.0, 1.15).set_delay(duration - 1.15)
	_tween.chain().tween_callback(func() -> void:
		_active = false
		if not _lantern_active:
			hide()
	)

	if _lantern_active and is_instance_valid(_lantern) and is_inside_tree():
		_lantern.visible = true
		var l_sz := Vector2(size.x * 0.72, size.x * 0.72)
		_lantern.size = l_sz
		_lantern.position = Vector2(size.x * 0.5 - l_sz.x * 0.5, size.y * 0.36 - l_sz.y * 0.5)
		_lantern.modulate.a = 0.35
		_lantern_tween = create_tween().bind_node(_lantern).set_loops()
		_lantern_tween.tween_property(_lantern, "modulate:a", 0.58, 0.75).set_trans(Tween.TRANS_SINE)
		_lantern_tween.tween_property(_lantern, "modulate:a", 0.32, 0.85).set_trans(Tween.TRANS_SINE)
	elif is_instance_valid(_lantern):
		_lantern.visible = false
