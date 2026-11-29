extends Control
## Short, scene-specific overlays stop drawing after their entrance animation.

var _layers: Array[TextureRect] = []
var _tween: Tween
var _spec: Dictionary = {}
var _active := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(_on_resized)
	for i in 2:
		var rect := TextureRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0,0.28,0.52,0.8,1.0])
		gradient.colors = PackedColorArray([Color.TRANSPARENT,Color(1,1,1,0.32),Color.WHITE,Color(1,1,1,0.22),Color.TRANSPARENT])
		var band := GradientTexture2D.new()
		band.gradient = gradient
		band.fill = GradientTexture2D.FILL_RADIAL
		band.fill_from = Vector2(0.5,0.5)
		band.fill_to = Vector2(1.0,0.66)
		band.width = 180
		band.height = 72
		rect.texture = band
		add_child(rect)
		_layers.append(rect)
	hide()


func stop() -> void:
	_active = false
	_spec = {}
	if _tween and _tween.is_valid():
		_tween.kill()
	hide()


func enter(art_id: String, enabled: bool) -> void:
	stop()
	if not enabled or _layers.is_empty():
		return
	if art_id.begins_with("ferry_") or art_id == "echo_basin" or art_id in ["bell_fog", "bell_road", "bell_harbor", "bell_square", "bell_forest_edge", "bell_ancient_trees"]:
		_spec = {"color": Color("#a4c3bf"), "extent": Vector2(1.55,0.22), "start": Vector2(-0.58,0.32), "end": Vector2(0.19,0.27)}
	elif art_id in ["glass_darkroom", "glass_print", "bell_ritual", "bell_chapel", "bell_tower_inside"]:
		_spec = {"color": Color("#d17c54"), "extent": Vector2(0.84,0.48), "start": Vector2(0.12,0.12), "end": Vector2(0.23,0.19)}
	elif art_id.begins_with("ward_") or art_id == "epilogue_hall" or art_id in ["bell_dawn", "bell_inn", "bell_teacher_house", "bell_records", "bell_saltworks", "bell_cave"]:
		_spec = {"color": Color("#e6cc98"), "extent": Vector2(0.75,0.29), "start": Vector2(0.35,0.08), "end": Vector2(0.46,0.13)}
	else:
		return
	_active = true
	_apply_bands()


func _on_resized() -> void:
	if _active and not _spec.is_empty():
		_apply_bands()


func _apply_bands() -> void:
	if size.x <= 0.0 or size.y <= 0.0 or _spec.is_empty() or _layers.is_empty():
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	var color: Color = _spec["color"]
	var extent: Vector2 = _spec["extent"]
	var start: Vector2 = _spec["start"]
	var end: Vector2 = _spec["end"]
	show()
	_tween = create_tween().set_parallel(true)
	for i in _layers.size():
		var band := _layers[i]
		var offset := Vector2(-0.14,0.07) * i
		var duration := 2.1 + 0.38 * i
		band.size = size * extent
		band.position = size * (start + offset)
		band.modulate = Color(color,0.0)
		_tween.tween_property(band,"position",size * (end + offset),duration).set_trans(Tween.TRANS_SINE)
		_tween.tween_property(band,"modulate:a",0.16 - 0.04 * i,0.5).set_delay(0.18)
		_tween.tween_property(band,"modulate:a",0.0,1.08).set_delay(duration - 1.08)
	_tween.chain().tween_callback(func() -> void:
		_active = false
		hide()
	)
