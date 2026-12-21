class_name UiTransition
extends ColorRect
## Full-screen ink-dissolve & crimson-eclipse scene wipe overlay. Stays hidden (zero GPU cost) when idle.
## Supports smooth interruption on rapid page switches without bright flashes or stuck curtains.

signal covered
signal transition_finished

const TRANSITION_SHADER := preload("res://art/transition_ink.gdshader")

var _mat: ShaderMaterial
var _tween: Tween
var _last_progress := 0.0
var _last_style := ""
var _last_aspect := -1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	_ensure_material()
	visible = false
	_last_progress = 0.0
	if not resized.is_connected(_sync_aspect):
		resized.connect(_sync_aspect)
	_sync_aspect()


func _exit_tree() -> void:
	stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_kill_tween()
		material = null
		_mat = null


func is_active() -> bool:
	return visible and _last_progress > 0.001


func get_progress() -> float:
	return _last_progress


static func warm_shader() -> Shader:
	return TRANSITION_SHADER


func play_reveal(motion: bool = true, fx_tier: String = "high", dur: float = 0.42, style: String = "ink") -> void:
	_ensure_material()
	_kill_tween()
	if not motion or fx_tier == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		_set_progress(0.0)
		visible = false
		transition_finished.emit()
		return
	_apply_style(style)
	_sync_aspect()
	# Keep curtain opaque at reveal start so swapped UI text never flashes before parting.
	_set_progress(1.0)
	visible = true
	_tween = create_tween().bind_node(self)
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_method(_set_progress, 1.0, 0.0, maxf(dur, 0.08)).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_on_transition_done)


func fade_black(motion: bool = true, dur: float = 0.45, style: String = "ink") -> void:
	_ensure_material()
	var start_p := _last_progress if (visible and _last_progress > 0.001) else 0.0
	_kill_tween()
	if not motion or DisplayServer.get_name() == "headless" or not is_inside_tree():
		_set_progress(0.0)
		visible = false
		covered.emit()
		transition_finished.emit()
		return
	_apply_style(style)
	_sync_aspect()
	_set_progress(start_p)
	visible = true
	var safe_dur := maxf(dur, 0.12)
	var cover_frac := clampf(1.0 - start_p, 0.0, 1.0)
	var cover_dur := safe_dur * 0.44 * cover_frac
	var reveal_dur := safe_dur * 0.56
	_tween = create_tween().bind_node(self)
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if cover_dur > 0.01:
		_tween.tween_method(_set_progress, start_p, 1.0, cover_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	else:
		_set_progress(1.0)
	_tween.tween_callback(_on_fade_covered)
	_tween.tween_method(_set_progress, 1.0, 0.0, reveal_dur).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_on_transition_done)


func play_wipe(style: String = "ink", motion: bool = true, fx_tier: String = "high", dur: float = 0.52) -> void:
	if fx_tier == "low":
		stop()
		transition_finished.emit()
		return
	fade_black(motion, dur, style)


func play_eclipse(motion: bool = true, fx_tier: String = "high", dur: float = 0.62) -> void:
	if fx_tier == "low":
		stop()
		transition_finished.emit()
		return
	fade_black(motion, dur, "eclipse")


func play_eclipse_reveal(motion: bool = true, fx_tier: String = "high", dur: float = 0.50) -> void:
	play_reveal(motion, fx_tier, dur, "eclipse")


func stop() -> void:
	_kill_tween()
	_set_progress(0.0)
	visible = false


func _on_fade_covered() -> void:
	_set_progress(1.0)
	covered.emit()


func _on_transition_done() -> void:
	_set_progress(0.0)
	visible = false
	_tween = null
	transition_finished.emit()


func _ensure_material() -> void:
	if _mat != null:
		return
	_mat = ShaderMaterial.new()
	_mat.shader = TRANSITION_SHADER
	_mat.set_shader_parameter("progress", 0.0)
	_mat.set_shader_parameter("softness", 0.18)
	_mat.set_shader_parameter("ink_color", Color(0.030, 0.026, 0.038, 1.0))
	_mat.set_shader_parameter("edge_color", Color(0.78, 0.56, 0.28, 1.0))
	_mat.set_shader_parameter("eclipse_corona", Color(0.88, 0.16, 0.20, 1.0))
	_mat.set_shader_parameter("mode", 0)
	_mat.set_shader_parameter("aspect", 0.5625)
	_last_progress = 0.0
	_last_style = "ink"
	_last_aspect = 0.5625
	material = _mat


func _apply_style(style: String) -> void:
	var raw := style.strip_edges().to_lower()
	var key := "eclipse" if (raw in ["eclipse", "crimson", "crimson_eclipse", "blood"]) else "ink"
	if key == _last_style:
		return
	_last_style = key
	if key == "eclipse":
		_mat.set_shader_parameter("mode", 1)
		_mat.set_shader_parameter("softness", 0.16)
		_mat.set_shader_parameter("eclipse_corona", Color(0.90, 0.16, 0.20, 1.0))
	else:
		_mat.set_shader_parameter("mode", 0)
		_mat.set_shader_parameter("softness", 0.18)
		_mat.set_shader_parameter("ink_color", Color(0.030, 0.026, 0.038, 1.0))
		_mat.set_shader_parameter("edge_color", Color(0.78, 0.56, 0.28, 1.0))


func _sync_aspect() -> void:
	if _mat == null:
		return
	var sz := size
	if sz.x <= 1.0 or sz.y <= 1.0:
		if is_inside_tree() and get_viewport() != null:
			sz = get_viewport().get_visible_rect().size
		else:
			sz = Vector2(720.0, 1280.0)
	var aspect_val := clampf(sz.x / maxf(sz.y, 1.0), 0.3, 3.0)
	if absf(aspect_val - _last_aspect) > 0.005:
		_last_aspect = aspect_val
		_mat.set_shader_parameter("aspect", aspect_val)


func _set_progress(v: float) -> void:
	var cv := clampf(v, 0.0, 1.0)
	if absf(cv - _last_progress) <= 0.0005:
		return
	_last_progress = cv
	if _mat != null:
		_mat.set_shader_parameter("progress", cv)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
