class_name UiTransition
extends ColorRect
## Full-screen ink/dissolve shader transition overlay. Stays hidden (zero GPU cost) when idle.

const TRANSITION_SHADER := preload("res://art/transition_ink.gdshader")

var _mat: ShaderMaterial
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	_mat = ShaderMaterial.new()
	_mat.shader = TRANSITION_SHADER
	_mat.set_shader_parameter("progress", 0.0)
	_mat.set_shader_parameter("softness", 0.18)
	_mat.set_shader_parameter("ink_color", Color(0.03, 0.028, 0.04, 1.0))
	material = _mat
	visible = false


func play_reveal(motion: bool = true, fx_tier: String = "high", dur: float = 0.42) -> void:
	_kill_tween()
	if not motion or fx_tier == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		_mat.set_shader_parameter("progress", 0.0)
		visible = false
		return
	_mat.set_shader_parameter("progress", 1.0)
	visible = true
	_tween = create_tween().bind_node(self)
	_tween.tween_method(_set_progress, 1.0, 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		_mat.set_shader_parameter("progress", 0.0)
		visible = false
	)


func fade_black(motion: bool = true, dur: float = 0.45) -> void:
	_kill_tween()
	if not motion or DisplayServer.get_name() == "headless" or not is_inside_tree():
		_mat.set_shader_parameter("progress", 0.0)
		visible = false
		return
	_mat.set_shader_parameter("progress", 0.0)
	visible = true
	_tween = create_tween().bind_node(self)
	_tween.tween_method(_set_progress, 0.0, 1.0, dur * 0.45).set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_set_progress, 1.0, 0.0, dur * 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		_mat.set_shader_parameter("progress", 0.0)
		visible = false
	)


func stop() -> void:
	_kill_tween()
	if _mat != null:
		_mat.set_shader_parameter("progress", 0.0)
	visible = false


func _set_progress(v: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("progress", v)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
