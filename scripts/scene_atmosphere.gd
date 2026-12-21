extends Control
## Layered volumetric god-ray/dust-shaft fog + warm lantern atmospheric overlay.
## Audio-reactive via AudioDirector.get_music_energy(), 2.5D pointer-parallax aware,
## and strictly zero-cost (hidden & process disabled) when idle or on low quality tier.

const VOLUMETRIC_FOG_SHADER := preload("res://art/volumetric_fog.gdshader")
const WEATHER_FX_SHADER := preload("res://art/weather_fx.gdshader")

const WEATHER_MODE_IDS := {
	"none": 0,
	"harbor_storm": 1,
	"rain": 1,
	"storm": 1,
	"blizzard": 2,
	"snow": 2,
	"abyss": 3,
	"underwater": 3,
	"candle_ritual": 4,
	"embers": 4,
	"western_dust": 5,
	"dust": 5,
}

var _volumetric_rect: ColorRect
var _volumetric_mat: ShaderMaterial
var _weather_rect: ColorRect
var _weather_mat: ShaderMaterial
var _weather_mode: int = 0
var _weather_intensity: float = 0.0
var _lightning_val: float = 0.0
var _lightning_tween: Tween
var _lightning_timer_accum: float = 0.0
var _next_lightning_delay: float = 7.5
var _lantern: TextureRect
var _fade_tween: Tween
var _lantern_tween: Tween
var _audio_source: Object

var _spec: Dictionary = {}
var _active := false
var _paused := false
var _lantern_active := false
var _fx_tier := "high"
var _last_art_id := ""
var _base_fog_density := 0.45
var _base_ray_strength := 0.38
var _cur_intensity := 0.0
var _pointer_target := Vector2.ZERO
var _pointer_cur := Vector2.ZERO
var _last_parallax_sent := Vector2(999.0, 999.0)
var _last_bass_sent := -1.0
var _last_pulse_sent := -1.0
var _audio_accum := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(_on_resized)
	_ensure_built()
	set_process(false)
	hide()


func _exit_tree() -> void:
	_kill_tweens()


func set_audio_source(audio: Object) -> void:
	_audio_source = audio


func bind_audio(audio: Object) -> void:
	set_audio_source(audio)


func set_pointer_focus(norm_pos: Vector2) -> void:
	_pointer_target = Vector2(clampf(norm_pos.x, -1.0, 1.0), clampf(norm_pos.y, -1.0, 1.0))


func set_quality(fx_tier: String) -> void:
	var norm := fx_tier.strip_edges().to_lower()
	if norm not in ["high", "medium", "low"]:
		norm = "high"
	_fx_tier = norm
	if _fx_tier == "low":
		stop()
	elif _active and not _last_art_id.is_empty():
		enter(_last_art_id, true, _fx_tier)


func set_mood_palette(fog_col: Color, ray_col: Color, fog_density: float = 0.45, ray_strength: float = 0.38) -> void:
	_ensure_built()
	_base_fog_density = clampf(fog_density, 0.0, 1.0)
	_base_ray_strength = clampf(ray_strength, 0.0, 1.0)
	_volumetric_mat.set_shader_parameter("fog_color", fog_col)
	_volumetric_mat.set_shader_parameter("ray_color", ray_col)
	_volumetric_mat.set_shader_parameter("fog_density", _base_fog_density)
	_volumetric_mat.set_shader_parameter("ray_strength", _base_ray_strength)


func set_weather_preset(preset_name: String, intensity_val: float = 0.90) -> void:
	_ensure_built()
	var key := preset_name.strip_edges().to_lower()
	_weather_mode = int(WEATHER_MODE_IDS.get(key, 0))
	_weather_intensity = clampf(intensity_val, 0.0, 1.0)
	_apply_weather_shader()


func trigger_lightning_flash(strength: float = 0.78, play_sfx: bool = true) -> void:
	if _paused or not visible or _fx_tier == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	_ensure_built()
	if _weather_mode != 1:
		return
	if _lightning_tween != null and _lightning_tween.is_valid():
		_lightning_tween.kill()
	var peak := clampf(strength, 0.2, 0.78)
	_weather_rect.visible = true
	if play_sfx:
		var audio := _resolve_audio()
		if audio != null and audio.has_method("play_sfx"):
			audio.call("play_sfx", "thunder_crack")
	_lightning_tween = create_tween().bind_node(self)
	_lightning_tween.tween_method(func(v: float) -> void:
		_lightning_val = v
		if _weather_mat != null:
			_weather_mat.set_shader_parameter("lightning", v)
	, 0.0, peak, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_lightning_tween.tween_method(func(v: float) -> void:
		_lightning_val = v
		if _weather_mat != null:
			_weather_mat.set_shader_parameter("lightning", v)
	, peak, 0.0, 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_lightning_tween.tween_callback(func() -> void:
		_lightning_val = 0.0
		if _weather_mat != null:
			_weather_mat.set_shader_parameter("lightning", 0.0)
	)


func set_paused(paused: bool) -> void:
	if _paused == paused:
		return
	_paused = paused
	if _paused:
		if _lightning_tween != null and _lightning_tween.is_valid():
			_lightning_tween.kill()
		_lightning_tween = null
		_lightning_val = 0.0
		if _weather_mat != null:
			_weather_mat.set_shader_parameter("lightning", 0.0)
		set_process(false)
		hide()
		if _lantern_tween != null and _lantern_tween.is_valid():
			_lantern_tween.pause()
		if _fade_tween != null and _fade_tween.is_valid():
			_fade_tween.pause()
	else:
		var should_show := (_active or _weather_mode > 0) and _fx_tier != "low" and DisplayServer.get_name() != "headless"
		if should_show:
			show()
			set_process(true)
			if _lantern_tween != null and _lantern_tween.is_valid():
				_lantern_tween.play()
			if _fade_tween != null and _fade_tween.is_valid():
				_fade_tween.play()
		else:
			hide()
			set_process(false)


func _apply_weather_shader() -> void:
	if _weather_mat == null or not is_instance_valid(_weather_rect):
		return
	var show_w := _weather_mode > 0 and _weather_intensity > 0.004 and _fx_tier != "low" and DisplayServer.get_name() != "headless"
	var aspect := clampf(size.x / maxf(size.y, 1.0), 0.3, 3.0) if size.x > 8.0 and size.y > 8.0 else 0.5625
	_weather_mat.set_shader_parameter("weather_mode", _weather_mode)
	_weather_mat.set_shader_parameter("intensity", _weather_intensity)
	_weather_mat.set_shader_parameter("aspect", aspect)
	_weather_mat.set_shader_parameter("quality_level", 2.0 if _fx_tier == "high" else (1.0 if _fx_tier == "medium" else 0.0))
	_weather_mat.set_shader_parameter("lightning", _lightning_val)
	_weather_rect.visible = show_w
	if show_w and not _paused:
		show()
		set_process(true)


func stop() -> void:
	_active = false
	_lantern_active = false
	_spec = {}
	_cur_intensity = 0.0
	_weather_mode = 0
	_weather_intensity = 0.0
	_lightning_val = 0.0
	_lightning_timer_accum = 0.0
	_last_parallax_sent = Vector2(999.0, 999.0)
	_last_bass_sent = -1.0
	_last_pulse_sent = -1.0
	_kill_tweens()
	set_process(false)
	if _volumetric_mat != null:
		_volumetric_mat.set_shader_parameter("intensity", 0.0)
	if is_instance_valid(_volumetric_rect):
		_volumetric_rect.visible = false
	if _weather_mat != null:
		_weather_mat.set_shader_parameter("weather_mode", 0)
		_weather_mat.set_shader_parameter("intensity", 0.0)
		_weather_mat.set_shader_parameter("lightning", 0.0)
	if is_instance_valid(_weather_rect):
		_weather_rect.visible = false
	if is_instance_valid(_lantern):
		_lantern.hide()
	hide()


func enter(art_id: String, enabled: bool, fx_tier: String = "high") -> void:
	_ensure_built()
	var norm_tier := fx_tier if fx_tier in ["high", "medium", "low"] else "high"
	if not enabled or norm_tier == "low" or DisplayServer.get_name() == "headless":
		_last_art_id = art_id
		_fx_tier = norm_tier
		stop()
		return
	if art_id == _last_art_id and norm_tier == _fx_tier and _active and not _spec.is_empty():
		if not _paused:
			show()
			set_process(true)
		return
	var prev_intensity := _cur_intensity if _active else 0.0
	stop()
	_last_art_id = art_id
	_fx_tier = norm_tier

	_spec = _resolve_spec(art_id)
	if _spec.is_empty():
		return

	_active = true
	_lantern_active = bool(_spec.get("lantern", false)) and _fx_tier == "high"
	_cur_intensity = minf(prev_intensity, 0.25)
	_apply_atmosphere(_fx_tier)


func _process(delta: float) -> void:
	if _paused or (not _active and _weather_mode == 0) or not visible or _fx_tier == "low":
		set_process(false)
		return

	var dt := minf(delta, 0.05)
	_pointer_cur = _pointer_cur.lerp(_pointer_target, 1.0 - exp(-dt * 5.0))
	if _pointer_cur.distance_squared_to(_last_parallax_sent) > 0.000004:
		_last_parallax_sent = _pointer_cur
		if _volumetric_mat != null:
			_volumetric_mat.set_shader_parameter("parallax_offset", _pointer_cur)
		if _weather_mat != null and is_instance_valid(_weather_rect) and _weather_rect.visible:
			_weather_mat.set_shader_parameter("parallax_offset", _pointer_cur)

	# Rare atmospheric lightning flashes during harbor_storm on high tier.
	if _weather_mode == 1 and _fx_tier == "high" and is_inside_tree():
		_lightning_timer_accum += dt
		if _lightning_timer_accum >= _next_lightning_delay:
			_lightning_timer_accum = 0.0
			_next_lightning_delay = randf_range(10.0, 18.0)
			trigger_lightning_flash(randf_range(0.50, 0.76), true)

	# Throttle audio telemetry polling slightly on medium tier.
	_audio_accum += dt
	var step := 0.05 if _fx_tier == "medium" else 0.033
	if _audio_accum < step:
		return
	_audio_accum = 0.0

	var audio := _resolve_audio()
	if audio != null and audio.has_method("get_music_energy"):
		var energy_var: Variant = audio.call("get_music_energy")
		if energy_var is Dictionary and _volumetric_mat != null:
			var energy := energy_var as Dictionary
			var bass := clampf(float(energy.get("bass", 0.0)), 0.0, 1.0)
			var pulse := clampf(float(energy.get("pulse", 0.0)), 0.0, 1.0)
			if absf(bass - _last_bass_sent) > 0.008:
				_last_bass_sent = bass
				_volumetric_mat.set_shader_parameter("fog_density", clampf(_base_fog_density + bass * 0.14, 0.0, 1.0))
			if absf(pulse - _last_pulse_sent) > 0.008:
				_last_pulse_sent = pulse
				_volumetric_mat.set_shader_parameter("ray_strength", clampf(_base_ray_strength + pulse * 0.22, 0.0, 1.0))


func _on_resized() -> void:
	if _active and not _spec.is_empty():
		_layout_lantern()
	if _weather_mat != null and is_instance_valid(_weather_rect) and _weather_rect.visible:
		var aspect := clampf(size.x / maxf(size.y, 1.0), 0.3, 3.0) if size.x > 8.0 and size.y > 8.0 else 0.5625
		_weather_mat.set_shader_parameter("aspect", aspect)


func _ensure_built() -> void:
	if is_instance_valid(_volumetric_rect):
		return

	_volumetric_mat = ShaderMaterial.new()
	_volumetric_mat.shader = VOLUMETRIC_FOG_SHADER
	_volumetric_mat.set_shader_parameter("intensity", 0.0)
	_volumetric_mat.set_shader_parameter("quality_level", 2.0)

	_volumetric_rect = ColorRect.new()
	_volumetric_rect.name = "VolumetricFogOverlay"
	_volumetric_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_volumetric_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_volumetric_rect.color = Color.WHITE
	_volumetric_rect.material = _volumetric_mat
	_volumetric_rect.visible = false
	add_child(_volumetric_rect)

	_weather_mat = ShaderMaterial.new()
	_weather_mat.shader = WEATHER_FX_SHADER
	_weather_mat.set_shader_parameter("weather_mode", 0)
	_weather_mat.set_shader_parameter("intensity", 0.0)
	_weather_mat.set_shader_parameter("lightning", 0.0)
	_weather_mat.set_shader_parameter("quality_level", 2.0)

	_weather_rect = ColorRect.new()
	_weather_rect.name = "ProceduralWeatherFx"
	_weather_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_weather_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather_rect.color = Color.WHITE
	_weather_rect.material = _weather_mat
	_weather_rect.visible = false
	add_child(_weather_rect)

	var l_grad := Gradient.new()
	l_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	l_grad.colors = PackedColorArray([
		Color(1.0, 0.78, 0.44, 0.34),
		Color(0.95, 0.58, 0.22, 0.14),
		Color(0.90, 0.45, 0.15, 0.0),
	])
	var l_tex := GradientTexture2D.new()
	l_tex.gradient = l_grad
	l_tex.fill = GradientTexture2D.FILL_RADIAL
	l_tex.fill_from = Vector2(0.5, 0.5)
	l_tex.fill_to = Vector2(1.0, 0.5)
	l_tex.width = 160
	l_tex.height = 160

	_lantern = TextureRect.new()
	_lantern.name = "LanternGlow"
	_lantern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lantern.texture = l_tex
	_lantern.visible = false
	add_child(_lantern)


func _resolve_spec(art_id: String) -> Dictionary:
	# New v5 Case 1: Reef Oath (coastal Innsmouth verdigris fog & abyssal moonlight shafts)
	if art_id.begins_with("rf_"):
		var is_ritual := art_id in ["rf_church_dagon", "rf_lighthouse_crypt", "rf_tidal_shrine", "rf_sunken_vault", "rf_cg_elder_seal"]
		var is_warm := art_id in ["rf_boarding_house", "rf_harbor_office", "rf_smuggler_dock"]
		if is_ritual:
			return {
				"fog": Color("#4a787c"),
				"ray": Color("#d8b96a"),
				"density": 0.52,
				"ray_strength": 0.48,
				"origin": Vector2(0.50, -0.14),
				"angle": 0.14,
				"speed": 0.26,
				"intensity": 0.78,
				"lantern": true,
			}
		if is_warm:
			return {
				"fog": Color("#8aa4a0"),
				"ray": Color("#e8ae66"),
				"density": 0.36,
				"ray_strength": 0.36,
				"origin": Vector2(0.32, -0.10),
				"angle": 0.28,
				"speed": 0.20,
				"intensity": 0.68,
				"lantern": true,
			}
		return {
			"fog": Color("#7ba6a4"),
			"ray": Color("#86c8ce"),
			"density": 0.56,
			"ray_strength": 0.40,
			"origin": Vector2(0.62, -0.14),
			"angle": -0.22,
			"speed": 0.30,
			"intensity": 0.76,
			"lantern": false,
		}

	# New v5 Case 2: Black Goat Sanatorium (alpine crimson/ochre gothic god-rays)
	if art_id.begins_with("bg2_"):
		var is_altar := art_id in ["bg2_blackwood_altar", "bg2_yellow_amphitheater", "bg2_angled_room", "bg2_migo_lab", "bg2_cg_carcosa_eclipse", "bg2_cg_dark_young"]
		var is_interior := art_id in ["bg2_foyer_hall", "bg2_ward_corridor", "bg2_apothecary_armory", "bg2_archive_library"]
		if is_altar:
			return {
				"fog": Color("#6d4a58"),
				"ray": Color("#e2b454"),
				"density": 0.50,
				"ray_strength": 0.52,
				"origin": Vector2(0.50, -0.16),
				"angle": 0.08,
				"speed": 0.24,
				"intensity": 0.80,
				"lantern": true,
			}
		if is_interior:
			return {
				"fog": Color("#8c7c74"),
				"ray": Color("#e6b672"),
				"density": 0.34,
				"ray_strength": 0.42,
				"origin": Vector2(0.28, -0.12),
				"angle": 0.34,
				"speed": 0.18,
				"intensity": 0.66,
				"lantern": true,
			}
		return {
			"fog": Color("#8ea2b4"),
			"ray": Color("#c8d6e4"),
			"density": 0.54,
			"ray_strength": 0.34,
			"origin": Vector2(0.64, -0.14),
			"angle": -0.26,
			"speed": 0.32,
			"intensity": 0.74,
			"lantern": false,
		}

	# Legacy coastal / blizzard / forest fog scenes
	if art_id.begins_with("ferry_") or art_id == "echo_basin" or art_id.begins_with("bg_blizzard") or art_id in ["bell_fog", "bell_road", "bell_harbor", "bell_square", "bell_forest_edge", "bell_ancient_trees", "ui_title_bg"]:
		return {
			"fog": Color("#9ec0bc"),
			"ray": Color("#a8ced2"),
			"density": 0.52,
			"ray_strength": 0.36,
			"origin": Vector2(0.58, -0.14),
			"angle": -0.20,
			"speed": 0.26,
			"intensity": 0.72,
			"lantern": false,
		}

	# Legacy candlelit / ritual / darkroom / subterranean interiors
	if art_id in ["glass_darkroom", "glass_print", "bell_ritual", "bell_chapel", "bell_tower_inside"] or art_id.begins_with("bt_mine") or art_id.begins_with("bt_quarantine") or art_id.begins_with("bg_cabin") or art_id.begins_with("bg_altar"):
		return {
			"fog": Color("#b87c54"),
			"ray": Color("#f0aa5c"),
			"density": 0.42,
			"ray_strength": 0.46,
			"origin": Vector2(0.46, -0.12),
			"angle": 0.20,
			"speed": 0.22,
			"intensity": 0.74,
			"lantern": true,
		}

	# Legacy warm dust / ward / town / hall scenes
	if art_id.begins_with("ward_") or art_id == "epilogue_hall" or art_id.begins_with("bt_") or art_id.begins_with("bg_") or art_id in ["bell_dawn", "bell_inn", "bell_teacher_house", "bell_records", "bell_saltworks", "bell_cave"]:
		return {
			"fog": Color("#d4be92"),
			"ray": Color("#f2d498"),
			"density": 0.36,
			"ray_strength": 0.40,
			"origin": Vector2(0.34, -0.12),
			"angle": 0.30,
			"speed": 0.18,
			"intensity": 0.64,
			"lantern": art_id.begins_with("bt_") or art_id.begins_with("bell_inn") or art_id.begins_with("bell_cave"),
		}

	return {}


func _apply_atmosphere(fx_tier: String) -> void:
	if _spec.is_empty() or _volumetric_mat == null:
		return
	_kill_tweens()

	var q_val := 2.0 if fx_tier == "high" else 1.0
	_base_fog_density = float(_spec.get("density", 0.45))
	_base_ray_strength = float(_spec.get("ray_strength", 0.38))
	var target_intensity := float(_spec.get("intensity", 0.72)) * (1.0 if fx_tier == "high" else 0.75)

	_volumetric_mat.set_shader_parameter("quality_level", q_val)
	_volumetric_mat.set_shader_parameter("fog_color", _spec.get("fog", Color("#9ec0bc")))
	_volumetric_mat.set_shader_parameter("ray_color", _spec.get("ray", Color("#f0c478")))
	_volumetric_mat.set_shader_parameter("fog_density", _base_fog_density)
	_volumetric_mat.set_shader_parameter("ray_strength", _base_ray_strength)
	_volumetric_mat.set_shader_parameter("ray_origin", _spec.get("origin", Vector2(0.52, -0.14)))
	_volumetric_mat.set_shader_parameter("ray_angle", float(_spec.get("angle", 0.22)))
	_volumetric_mat.set_shader_parameter("drift_speed", float(_spec.get("speed", 0.24)))
	_volumetric_mat.set_shader_parameter("parallax_offset", _pointer_cur)

	# Auto-bind rich procedural weather preset matching the scene!
	var auto_weather := _resolve_weather_preset(_last_art_id)
	_weather_mode = int(WEATHER_MODE_IDS.get(auto_weather, 0))
	_weather_intensity = (0.85 if fx_tier == "high" else 0.62) if _weather_mode > 0 else 0.0
	_apply_weather_shader()

	_volumetric_rect.visible = true
	if not _paused:
		show()
		set_process(true)

	var start_intensity := clampf(_cur_intensity, 0.0, target_intensity)
	if is_inside_tree():
		_fade_tween = create_tween().bind_node(self)
		_fade_tween.tween_method(_set_volumetric_intensity, start_intensity, target_intensity, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if _paused:
			_fade_tween.pause()
	else:
		_set_volumetric_intensity(target_intensity)

	if _lantern_active and is_instance_valid(_lantern) and is_inside_tree():
		_layout_lantern()
		_lantern.visible = true
		_lantern.modulate.a = 0.34
		_lantern_tween = create_tween().bind_node(_lantern).set_loops()
		_lantern_tween.tween_property(_lantern, "modulate:a", 0.50, 0.95).set_trans(Tween.TRANS_SINE)
		_lantern_tween.tween_property(_lantern, "modulate:a", 0.30, 1.05).set_trans(Tween.TRANS_SINE)
		if _paused:
			_lantern_tween.pause()
	elif is_instance_valid(_lantern):
		_lantern.visible = false


func _layout_lantern() -> void:
	if not is_instance_valid(_lantern) or size.x <= 0.0 or size.y <= 0.0:
		return
	var l_sz := Vector2(size.x * 0.72, size.x * 0.72)
	_lantern.size = l_sz
	_lantern.position = Vector2(size.x * 0.5 - l_sz.x * 0.5, size.y * 0.36 - l_sz.y * 0.5)


func _set_volumetric_intensity(v: float) -> void:
	_cur_intensity = clampf(v, 0.0, 1.0)
	if _volumetric_mat != null:
		_volumetric_mat.set_shader_parameter("intensity", _cur_intensity)
	if is_instance_valid(_volumetric_rect):
		_volumetric_rect.visible = _cur_intensity > 0.002


func _resolve_audio() -> Object:
	if is_instance_valid(_audio_source):
		return _audio_source
	var p := get_parent()
	while p != null:
		var a: Variant = p.get("_audio")
		if a is Object and is_instance_valid(a as Object):
			_audio_source = a as Object
			return _audio_source
		p = p.get_parent()
	if is_inside_tree():
		var node := get_node_or_null("/root/AudioDirector")
		if is_instance_valid(node):
			_audio_source = node
			return _audio_source
	return null


func _resolve_weather_preset(art_id: String) -> String:
	if art_id in ["rf_sunken_vault", "rf_tidal_shrine", "rf_cg_deep_one_rising", "rf_cg_shoggoth_tunnel", "rf_lighthouse_crypt", "rf_tidal_tunnel"]:
		return "abyss"
	if art_id.begins_with("rf_") or art_id.begins_with("echo_") or art_id in ["ferry_pier", "ferry_bell", "glass_courtyard", "ui_title_bg", "bell_harbor", "bell_fog"]:
		return "harbor_storm"
	if art_id.begins_with("bg_blizzard") or art_id in ["bg2_mountain_gate", "bg2_cliff_path", "bg2_helipad_storm", "bg2_garage_courtyard"]:
		return "blizzard"
	if art_id in ["bell_ritual", "bell_chapel", "bell_tower_inside", "bg_altar_hall", "bg2_blackwood_altar", "bg2_yellow_amphitheater", "bg2_cg_dark_young", "bg2_cg_carcosa_eclipse"]:
		return "candle_ritual"
	if art_id.begins_with("bt_"):
		return "western_dust"
	return "none"


func _kill_tweens() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
	if _lantern_tween != null and _lantern_tween.is_valid():
		_lantern_tween.kill()
	_lantern_tween = null
	if _lightning_tween != null and _lightning_tween.is_valid():
		_lightning_tween.kill()
	_lightning_tween = null
