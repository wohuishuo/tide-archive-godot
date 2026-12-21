class_name GothicPocketWatch
extends Control
## Diegetic antique dark-brass pocket watch dial replacing flat HTML [ 20:00 ] text pills.
## Features outer metallic bezel, crown lug & bow ring, engraved 12-hour Roman/tick dial,
## live rotating hour/minute/seconds hands, crimson deadline wedge, and curved glass sheen.

var _hours: int = 20
var _minutes: int = 0
var _time_text: String = "20:00"
var _remaining_min: int = -1
var _deadline_min_total: int = -1
var _urgent: bool = false
var _motion: bool = true
var _sec_phase: float = 0.0
var _disp_angle_min: float = 0.0
var _disp_angle_hr: float = 0.0
var _target_angle_min: float = 0.0
var _target_angle_hr: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(68.0, 68.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recompute_targets(true)


func _ready() -> void:
	_sync_process()
	queue_redraw()


func set_time_text(hhmm: String, remaining_min: int = -1) -> void:
	_time_text = hhmm.strip_edges()
	_remaining_min = remaining_min
	var parts := _time_text.split(":", false)
	if parts.size() >= 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		_hours = posmod(parts[0].to_int(), 24)
		_minutes = clampi(parts[1].to_int(), 0, 59)
	if remaining_min >= 0:
		_urgent = remaining_min <= 60
		_deadline_min_total = posmod(_hours * 60 + _minutes + remaining_min, 1440)
	_recompute_targets(not _motion or not is_inside_tree())
	queue_redraw()


func set_deadline_text(hhmm: String) -> void:
	var parts := hhmm.strip_edges().split(":", false)
	if parts.size() >= 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		_deadline_min_total = posmod(parts[0].to_int() * 60 + parts[1].to_int(), 1440)
		var cur := _hours * 60 + _minutes
		var diff := posmod(_deadline_min_total - cur, 1440)
		_remaining_min = diff
		_urgent = diff <= 60
	queue_redraw()


func set_urgent(urgent: bool) -> void:
	_urgent = urgent
	queue_redraw()


func set_motion(enabled: bool) -> void:
	_motion = enabled
	_sync_process()
	queue_redraw()


func get_time_text() -> String:
	return _time_text


func _recompute_targets(immediate: bool) -> void:
	_target_angle_min = (float(_minutes) / 60.0) * TAU - PI * 0.5
	_target_angle_hr = (float(posmod(_hours, 12)) + float(_minutes) / 60.0) / 12.0 * TAU - PI * 0.5
	if immediate:
		_disp_angle_min = _target_angle_min
		_disp_angle_hr = _target_angle_hr


func _process(delta: float) -> void:
	if not visible or not _motion or DisplayServer.get_name() == "headless":
		return
	var dt := minf(delta, 0.05)
	_sec_phase = fmod(_sec_phase + dt, 60.0)
	_disp_angle_min = lerp_angle(_disp_angle_min, _target_angle_min, 1.0 - exp(-dt * 8.0))
	_disp_angle_hr = lerp_angle(_disp_angle_hr, _target_angle_hr, 1.0 - exp(-dt * 8.0))
	queue_redraw()


func _draw() -> void:
	var w := size.x if size.x > 4.0 else 68.0
	var h := size.y if size.y > 4.0 else 68.0
	var s := minf(w, h)
	var r := s * 0.405
	var center := Vector2(w * 0.5, h * 0.545)

	var brass_hi := Color("#e2c27e")
	var brass_mid := Color("#a88446")
	var brass_dk := Color("#46351c")
	var iron_dk := Color("#0c0b10")
	var urgent_col := Color("#c82636")
	var pulse := 0.5 + 0.5 * sin(_sec_phase * 5.2) if _urgent else 0.0

	# 1. Soft drop shadow beneath watch body
	draw_circle(center + Vector2(0.0, s * 0.03), r * 1.08, Color(0.0, 0.0, 0.0, 0.48))

	# 2. Ornate top bow ring & fluted crown lug
	var lug_c := center + Vector2(0.0, -r * 1.04)
	draw_arc(lug_c + Vector2(0.0, -r * 0.14), r * 0.22, 0.0, TAU, 24, brass_mid, maxf(1.8, s * 0.032), true)
	draw_arc(lug_c + Vector2(0.0, -r * 0.15), r * 0.22, PI * 1.08, PI * 1.88, 12, brass_hi, maxf(1.0, s * 0.015), true)
	var crown_rect := Rect2(lug_c - Vector2(r * 0.17, r * 0.09), Vector2(r * 0.34, r * 0.18))
	draw_rect(crown_rect, brass_mid, true)
	draw_rect(crown_rect, brass_dk, false, maxf(1.0, s * 0.016))

	# 3. Multi-ring antique brass bezel (directional highlight NW -> SE)
	draw_circle(center, r * 1.07, brass_dk)
	draw_circle(center, r * 1.03, brass_mid)
	draw_arc(center, r * 1.03, PI * 0.85, PI * 1.75, 24, brass_hi, maxf(1.4, s * 0.025), true)
	draw_circle(center, r * 0.94, Color("#1d1712"))
	draw_circle(center, r * 0.89, iron_dk)

	# 4. Aged obsidian-parchment recessed enamel dial
	var dial_base := Color("#16141b") if not _urgent else Color("#1c1116")
	draw_circle(center, r * 0.86, dial_base)
	draw_arc(center, r * 0.80, 0.0, TAU, 36, Color(brass_mid.r, brass_mid.g, brass_mid.b, 0.38), maxf(0.9, s * 0.012), true)
	draw_arc(center, r * 0.56, 0.0, TAU, 32, Color(brass_mid.r, brass_mid.g, brass_mid.b, 0.20), maxf(0.8, s * 0.010), true)

	# 5. Subtle crimson deadline wedge arc when remaining <= 120m
	if _remaining_min >= 0 and _remaining_min <= 120:
		var rem_ratio := clampf(float(_remaining_min) / 60.0, 0.04, 1.0)
		var a0 := _disp_angle_min
		var a1 := a0 + rem_ratio * TAU
		var arc_col := Color(urgent_col.r, urgent_col.g, urgent_col.b, (0.34 + 0.34 * pulse) if _urgent else 0.26)
		draw_arc(center, r * 0.72, a0, a1, 28, arc_col, maxf(3.0, r * 0.16), true)
		if _urgent:
			draw_arc(center, r * 0.86, 0.0, TAU, 36, Color(urgent_col.r, urgent_col.g, urgent_col.b, 0.45 + 0.45 * pulse), maxf(1.6, s * 0.024), true)

	# 6. Engraved 12-hour ticks (cardinals XII/III/VI/IX accented in bright gold)
	for i in 12:
		var ang := (float(i) / 12.0) * TAU - PI * 0.5
		var is_card := (i % 3 == 0)
		var p_in := center + Vector2(cos(ang), sin(ang)) * (r * (0.64 if is_card else 0.72))
		var p_out := center + Vector2(cos(ang), sin(ang)) * (r * 0.84)
		var t_col := brass_hi if is_card else Color(brass_mid.r, brass_mid.g, brass_mid.b, 0.72)
		draw_line(p_in, p_out, t_col, maxf(1.0, s * (0.032 if is_card else 0.016)), true)

	# 7. Filigree hour & tapered minute hands
	var hr_col := Color("#f0e6d2") if not _urgent else Color("#ffd2cc")
	var hr_dir := Vector2(cos(_disp_angle_hr), sin(_disp_angle_hr))
	var hr_perp := Vector2(-hr_dir.y, hr_dir.x)
	var hr_pts := PackedVector2Array([
		center - hr_dir * (r * 0.12),
		center + hr_perp * (r * 0.068) + hr_dir * (r * 0.18),
		center + hr_dir * (r * 0.50),
		center - hr_perp * (r * 0.068) + hr_dir * (r * 0.18),
	])
	draw_colored_polygon(hr_pts, hr_col)

	var mn_dir := Vector2(cos(_disp_angle_min), sin(_disp_angle_min))
	var mn_perp := Vector2(-mn_dir.y, mn_dir.x)
	var mn_pts := PackedVector2Array([
		center - mn_dir * (r * 0.16),
		center + mn_perp * (r * 0.048) + mn_dir * (r * 0.22),
		center + mn_dir * (r * 0.74),
		center - mn_perp * (r * 0.048) + mn_dir * (r * 0.22),
	])
	draw_colored_polygon(mn_pts, brass_hi)

	# 8. Sweeping brass/crimson seconds hand
	var sec_ang := (floorf(_sec_phase) if not _urgent else _sec_phase) / 60.0 * TAU - PI * 0.5
	var sec_dir := Vector2(cos(sec_ang), sin(sec_ang))
	var sec_col := urgent_col if _urgent else Color(0.84, 0.28, 0.30, 0.90)
	draw_line(center - sec_dir * (r * 0.22), center + sec_dir * (r * 0.78), sec_col, maxf(1.0, s * 0.014), true)

	# 9. Central jewel boss
	draw_circle(center, r * 0.095, brass_dk)
	draw_circle(center, r * 0.062, brass_hi)

	# 10. Diagonal curved watch-crystal glass specular gleam
	draw_arc(center, r * 0.78, PI * 1.05, PI * 1.58, 16, Color(1.0, 0.99, 0.96, 0.20), maxf(1.4, r * 0.10), true)


func _sync_process() -> void:
	set_process(visible and _motion and DisplayServer.get_name() != "headless")
