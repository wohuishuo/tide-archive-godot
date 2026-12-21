class_name UiProbArc
extends Control
## Engraved antique-brass radial probability arc dial (CoC 7e 0..100% odds gauge).
## Sculpted multi-ring bezel, obsidian-enamel recessed face, smooth animated fill sweep,
## tier colors (emerald >=70%, antique-gold 45-69%, crimson <45%), and crisp centered numeral.
## Zero lambdas (safe against freed-object errors) and instant no-op animation in headless mode.

signal settled(pct: float)

const EMERALD_CORE := Color("#3d8f72")
const EMERALD_BRIGHT := Color("#5cd4a6")
const GOLD_CORE := Color("#b89149")
const GOLD_BRIGHT := Color("#e8c982")
const CRIMSON_CORE := Color("#9c1b2e")
const CRIMSON_BRIGHT := Color("#e3465b")

const BRASS_HI := Color("#ebd094")
const BRASS_MID := Color("#c8a566")
const BRASS_PATINA := Color("#6e5935")
const BRASS_DARK := Color("#352815")
const IRON_RECESS := Color("#0a090e")
const FACE_OBSIDIAN := Color("#121017")
const FACE_DISABLED := Color("#141318")
const PEWTER_CORE := Color("#4c4854")
const PEWTER_BRIGHT := Color("#746f7d")
const VELLUM_WARM := Color("#f2eadc")

static var _cached_display_font: Font = null
static var _font_lookup_done: bool = false

var _target_pct: float = 0.0
var _display_pct: float = 0.0
var _velocity_pct: float = 0.0
var _enabled: bool = true
var _motion: bool = true
var _show_percent_sign: bool = true
var _label_override: String = ""
var _accent_override: Color = Color.TRANSPARENT
var _custom_font: Font = null
var _animate_from_zero: bool = false
var _entered_once: bool = false
var _pulse_active: bool = false
var _pulse_phase: float = 0.0
var _settled_emitted: bool = true
var _dial_diameter: float = 52.0


static func tier_name(pct: float) -> String:
	if pct >= 70.0:
		return "high"
	if pct >= 45.0:
		return "mid"
	return "low"


static func tier_color(pct: float, bright: bool = true) -> Color:
	if pct >= 70.0:
		return EMERALD_BRIGHT if bright else EMERALD_CORE
	if pct >= 45.0:
		return GOLD_BRIGHT if bright else GOLD_CORE
	return CRIMSON_BRIGHT if bright else CRIMSON_CORE


static func create(pct: float = 0.0, diameter: float = 52.0, enabled: bool = true, animate: bool = false) -> UiProbArc:
	var dial := UiProbArc.new()
	dial.set_dial_size(diameter)
	dial.set_enabled(enabled)
	dial.set_percent(pct, animate)
	return dial


static func _get_display_font() -> Font:
	if not _font_lookup_done:
		_font_lookup_done = true
		if ResourceLoader.exists("res://art/display.otf"):
			_cached_display_font = load("res://art/display.otf") as Font
	if _cached_display_font != null:
		return _cached_display_font
	return ThemeDB.fallback_font


func _init() -> void:
	custom_minimum_size = Vector2(_dial_diameter, _dial_diameter)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _ready() -> void:
	if _animate_from_zero and not _entered_once:
		_entered_once = true
		if _can_animate():
			_display_pct = 0.0
			_velocity_pct = 0.0
			_settled_emitted = false
	_sync_process()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_sync_process()
	elif what == NOTIFICATION_RESIZED:
		queue_redraw()


func set_dial_size(diameter: float) -> void:
	_dial_diameter = maxf(28.0, diameter)
	custom_minimum_size = Vector2(_dial_diameter, _dial_diameter)
	queue_redraw()


func set_percent(pct: float, animate: bool = true, start_from: float = -1.0) -> void:
	var clamped := clampf(pct, 0.0, 100.0)
	_target_pct = clamped
	if start_from >= 0.0:
		_display_pct = clampf(start_from, 0.0, 100.0)
		_velocity_pct = 0.0
	if animate and _can_animate() and is_inside_tree():
		if absf(_target_pct - _display_pct) > 0.08:
			_settled_emitted = false
		else:
			_display_pct = _target_pct
			_velocity_pct = 0.0
			_settled_emitted = true
	else:
		_display_pct = _target_pct
		_velocity_pct = 0.0
		_settled_emitted = true
	_sync_process()
	queue_redraw()


func set_value(ratio_01: float, animate: bool = true) -> void:
	set_percent(clampf(ratio_01, 0.0, 1.0) * 100.0, animate)


func get_percent() -> float:
	return _target_pct


func get_display_percent() -> float:
	return _display_pct


func set_enabled(enabled: bool) -> void:
	if _enabled == enabled:
		return
	_enabled = enabled
	queue_redraw()


func is_enabled() -> bool:
	return _enabled


func set_motion(enabled: bool) -> void:
	_motion = enabled
	if not _motion:
		_display_pct = _target_pct
		_velocity_pct = 0.0
		_settled_emitted = true
	_sync_process()
	queue_redraw()


func set_show_percent_sign(show_sign: bool) -> void:
	if _show_percent_sign == show_sign:
		return
	_show_percent_sign = show_sign
	queue_redraw()


func set_label_override(text: String) -> void:
	if _label_override == text:
		return
	_label_override = text
	queue_redraw()


func set_accent_override(col: Color) -> void:
	_accent_override = col
	queue_redraw()


func set_font(font: Font) -> void:
	_custom_font = font
	queue_redraw()


func set_animate_from_zero(enabled: bool) -> void:
	_animate_from_zero = enabled


func set_pulse(active: bool) -> void:
	_pulse_active = active
	if not active:
		_pulse_phase = 0.0
	_sync_process()
	queue_redraw()


func skip_to_end() -> void:
	_display_pct = _target_pct
	_velocity_pct = 0.0
	if not _settled_emitted:
		_settled_emitted = true
		settled.emit(_target_pct)
	_sync_process()
	queue_redraw()


func _can_animate() -> bool:
	return _motion and DisplayServer.get_name() != "headless"


func _needs_process() -> bool:
	if not _can_animate() or not visible or not is_inside_tree():
		return false
	if _pulse_active and _enabled:
		return true
	return absf(_target_pct - _display_pct) > 0.05 or absf(_velocity_pct) > 0.08


func _sync_process() -> void:
	set_process(_needs_process())


func _process(delta: float) -> void:
	if not _can_animate() or not visible:
		_display_pct = _target_pct
		_velocity_pct = 0.0
		set_process(false)
		queue_redraw()
		return
	var dt := minf(delta, 0.05)
	if _pulse_active and _enabled:
		_pulse_phase = fmod(_pulse_phase + dt * 3.8, TAU)
	# Critically-damped spring sweep for weighty mechanical clockwork feel
	var stiffness := 115.0
	var damping := 17.5
	var err := _target_pct - _display_pct
	if absf(err) > 0.05 or absf(_velocity_pct) > 0.08:
		_velocity_pct += (err * stiffness - _velocity_pct * damping) * dt
		_display_pct = clampf(_display_pct + _velocity_pct * dt, 0.0, 100.0)
	else:
		_display_pct = _target_pct
		_velocity_pct = 0.0
		if not _settled_emitted:
			_settled_emitted = true
			settled.emit(_target_pct)
	queue_redraw()
	if not _needs_process():
		set_process(false)


func _active_colors() -> Dictionary:
	if not _enabled:
		return {
			"core": PEWTER_CORE,
			"bright": PEWTER_BRIGHT,
			"bezel_hi": Color("#7c7365"),
			"bezel_mid": Color("#544d43"),
			"bezel_patina": Color("#2f2a24"),
			"text": Color("#8b8590"),
			"face": FACE_DISABLED,
		}
	var use_override := _accent_override.a > 0.02
	var core := _accent_override.darkened(0.24) if use_override else tier_color(_display_pct, false)
	var bright := _accent_override if use_override else tier_color(_display_pct, true)
	return {
		"core": core,
		"bright": bright,
		"bezel_hi": BRASS_HI,
		"bezel_mid": BRASS_MID,
		"bezel_patina": BRASS_PATINA,
		"text": VELLUM_WARM,
		"face": FACE_OBSIDIAN,
	}


func _draw() -> void:
	var w := size.x if size.x > 4.0 else _dial_diameter
	var h := size.y if size.y > 4.0 else _dial_diameter
	var s := minf(w, h)
	var center := Vector2(w * 0.5, h * 0.5)

	var pal := _active_colors()
	var col_core: Color = pal["core"]
	var col_bright: Color = pal["bright"]
	var bezel_hi: Color = pal["bezel_hi"]
	var bezel_mid: Color = pal["bezel_mid"]
	var bezel_patina: Color = pal["bezel_patina"]
	var text_col: Color = pal["text"]
	var face_col: Color = pal["face"]

	var seg_hi := clampi(int(roundf(s * 0.95)), 48, 108)
	var r_outer := s * 0.478
	var r_bezel_mid := s * 0.456
	var r_groove_outer := s * 0.424
	var track_w := maxf(3.4, s * 0.076)
	var r_track := r_groove_outer - track_w * 0.5 - s * 0.008
	var r_inner_rim := r_track - track_w * 0.5 - s * 0.008
	var r_face := r_inner_rim - maxf(1.0, s * 0.018)

	var pulse := (0.5 + 0.5 * sin(_pulse_phase)) if (_pulse_active and _enabled) else 0.0

	# 1. Grounded soft contact drop shadow beneath dial housing
	draw_circle(center + Vector2(0.0, maxf(1.0, s * 0.024)), r_outer * 1.02, Color(0.0, 0.0, 0.0, 0.54))

	# 2. Multi-stepped sculpted antique-brass outer bezel (NW 135° key lighting)
	draw_circle(center, r_outer, BRASS_DARK)
	draw_circle(center, r_bezel_mid, bezel_patina)
	# Brushed brass bevel band
	draw_arc(center, r_bezel_mid * 0.972, 0.0, TAU, seg_hi, bezel_mid, maxf(1.2, s * 0.030), true)
	# Directional upper-left specular crescent on outer bevel
	draw_arc(center, r_bezel_mid * 0.985, PI * 0.88, PI * 1.72, 28, Color(bezel_hi.r, bezel_hi.g, bezel_hi.b, 0.94), maxf(1.0, s * 0.020), true)
	# Warm lower-right subtle bounce glint
	draw_arc(center, r_bezel_mid * 0.985, PI * 0.08, PI * 0.52, 16, Color(bezel_mid.r, bezel_mid.g, bezel_mid.b, 0.36), maxf(0.8, s * 0.014), true)
	# Dark recessed bezel lip
	draw_circle(center, r_groove_outer, Color("#15110e"))

	# 3. Engraved dark-iron radial gauge channel
	draw_arc(center, r_track, 0.0, TAU, seg_hi, IRON_RECESS, track_w + maxf(1.0, s * 0.016), true)
	# Subtle bottom-right inner wall catchlight inside the channel
	draw_arc(center, r_groove_outer - maxf(0.6, s * 0.008), PI * 0.05, PI * 0.80, 20, Color(bezel_patina.r, bezel_patina.g, bezel_patina.b, 0.55), maxf(0.7, s * 0.010), true)

	# Faint unlit scale notches inside the empty track (every 10%)
	for i in 10:
		var t_ang := -PI * 0.5 + (float(i) / 10.0) * TAU
		var is_major := (i == 0 or i == 5)
		var p0 := center + Vector2(cos(t_ang), sin(t_ang)) * (r_track - track_w * (0.36 if is_major else 0.24))
		var p1 := center + Vector2(cos(t_ang), sin(t_ang)) * (r_track + track_w * (0.36 if is_major else 0.24))
		draw_line(p0, p1, Color(bezel_mid.r, bezel_mid.g, bezel_mid.b, 0.28 if is_major else 0.14), maxf(0.8, s * 0.013), true)

	# 4. Inner sculpted brass fillet ring & deep obsidian-enamel face
	draw_circle(center, r_inner_rim, bezel_patina)
	draw_arc(center, r_inner_rim - maxf(0.5, s * 0.008), PI * 0.90, PI * 1.75, 24, Color(bezel_hi.r, bezel_hi.g, bezel_hi.b, 0.52), maxf(0.8, s * 0.012), true)
	draw_circle(center, r_face, face_col)

	# Subtle engraved concentric astrolabe ring on the dial face
	draw_arc(center, r_face * 0.91, 0.0, TAU, seg_hi, Color(bezel_mid.r, bezel_mid.g, bezel_mid.b, 0.18 if _enabled else 0.10), maxf(0.65, s * 0.009), true)

	# Fine inner dial tick marks at 12/3/6/9 o'clock
	for q in 4:
		var q_ang := -PI * 0.5 + float(q) * PI * 0.5
		var q_dir := Vector2(cos(q_ang), sin(q_ang))
		var qp0 := center + q_dir * (r_face * 0.85)
		var qp1 := center + q_dir * (r_face * 0.97)
		draw_line(qp0, qp1, Color(bezel_mid.r, bezel_mid.g, bezel_mid.b, 0.44 if _enabled else 0.22), maxf(0.85, s * 0.014), true)

	# 5. Active probability fill sweep (clamped from 12 o'clock clockwise)
	var ratio := clampf(_display_pct / 100.0, 0.0, 1.0)
	if ratio > 0.004:
		var start_ang := -PI * 0.5
		var sweep := ratio * TAU
		var end_ang := start_ang + sweep
		var seg_arc := maxi(8, int(ceilf(float(seg_hi) * ratio)))

		if ratio >= 0.992:
			# Full 100% seamless enamel ring — no awkward 12 o'clock color seam
			if _enabled:
				draw_arc(center, r_track, 0.0, TAU, seg_hi, Color(col_bright.r, col_bright.g, col_bright.b, 0.18 + 0.12 * pulse), track_w * 1.42, true)
			draw_arc(center, r_track, 0.0, TAU, seg_hi, col_core.lerp(col_bright, 0.62), track_w, true)
			draw_arc(center, r_track, PI * 0.92, PI * 1.78, 32, col_bright.lightened(0.08), track_w * 0.82, true)
			draw_arc(center, r_track + track_w * 0.16, 0.0, TAU, seg_hi, Color(1.0, 0.97, 0.90, 0.28 if _enabled else 0.12), maxf(0.8, track_w * 0.18), true)
			if _enabled:
				draw_arc(center, r_face * 0.985, 0.0, TAU, seg_hi, Color(col_bright.r, col_bright.g, col_bright.b, 0.34 + 0.20 * pulse), maxf(0.85, s * 0.015), true)
			var top_pos := center + Vector2(0.0, -r_track)
			draw_circle(top_pos, track_w * 0.54, BRASS_DARK)
			draw_circle(top_pos, track_w * 0.42, bezel_hi if _enabled else PEWTER_BRIGHT)
			draw_circle(top_pos, track_w * 0.22, col_bright.lightened(0.32) if _enabled else PEWTER_CORE)
		else:
			# Subtle colored recess halo inside channel (zero laser blow-out)
			var aura_a := (0.18 + 0.12 * pulse) if _enabled else 0.0
			if aura_a > 0.01:
				draw_arc(center, r_track, start_ang, end_ang, seg_arc, Color(col_bright.r, col_bright.g, col_bright.b, aura_a), track_w * 1.40, true)

			# Rich sculpted base enamel fill
			draw_arc(center, r_track, start_ang, end_ang, seg_arc, col_core, track_w, true)

			# Smooth 3-stop brightness gradient leading up to the indicator head
			var grad_start := start_ang + sweep * 0.22
			if sweep > 0.08:
				draw_arc(center, r_track, grad_start, end_ang, maxi(6, int(seg_arc * 0.78)), col_core.lerp(col_bright, 0.50), track_w * 0.88, true)
			var tip_start := start_ang + sweep * 0.66
			if sweep > 0.12:
				draw_arc(center, r_track, tip_start, end_ang, maxi(4, int(seg_arc * 0.36)), col_bright, track_w * 0.78, true)

			# Fine specular liquid-enamel ridge along centerline of the active arc
			draw_arc(center, r_track + track_w * 0.16, start_ang, end_ang, seg_arc, Color(1.0, 0.97, 0.90, 0.28 if _enabled else 0.12), maxf(0.8, track_w * 0.18), true)

			# Engraved inner rim tying fill energy to the center numeral
			if _enabled:
				draw_arc(center, r_face * 0.985, start_ang, end_ang, seg_arc, Color(col_bright.r, col_bright.g, col_bright.b, 0.34 + 0.20 * pulse), maxf(0.85, s * 0.015), true)

			# Sculpted brass/jewel leading-edge indicator pip
			var tip_pos := center + Vector2(cos(end_ang), sin(end_ang)) * r_track
			draw_circle(tip_pos, track_w * 0.60, Color("#0a0808c8"))
			draw_circle(tip_pos, track_w * 0.48, bezel_hi if _enabled else PEWTER_BRIGHT)
			draw_circle(tip_pos, track_w * 0.25, col_bright.lightened(0.32) if _enabled else PEWTER_CORE)

	# 6. Four cardinal forged antique-brass bezel rivets (N / E / S / W)
	var r_rivet_ring := (r_outer + r_groove_outer) * 0.5
	var rivet_r := maxf(1.0, s * 0.020)
	for q in 4:
		var q_ang := -PI * 0.5 + float(q) * PI * 0.5
		var rp := center + Vector2(cos(q_ang), sin(q_ang)) * r_rivet_ring
		draw_circle(rp + Vector2(0.0, 0.35), rivet_r * 1.15, BRASS_DARK)
		draw_circle(rp, rivet_r, bezel_hi if (q == 0 or q == 3) else bezel_mid)

	# 7. Crisp centered percentage numeral (digits in display serif + petite legible %)
	_draw_centered_numeral(center, r_face, s, text_col, col_bright)

	# 8. Restrained curved watch-crystal specular arc (upper-left only, zero white glare stripe)
	if _enabled:
		draw_arc(center, r_face * 0.78, PI * 1.08, PI * 1.54, 16, Color(1.0, 0.98, 0.92, 0.10), maxf(1.0, s * 0.028), true)

	# 9. Optional critical pulse halo hugging outer bevel
	if pulse > 0.01:
		draw_arc(center, r_outer + maxf(1.0, s * 0.016), 0.0, TAU, seg_hi, Color(col_bright.r, col_bright.g, col_bright.b, 0.30 * pulse), maxf(1.2, s * 0.020), true)


func _draw_centered_numeral(center: Vector2, r_face: float, s: float, text_col: Color, tier_col: Color) -> void:
	var font := _custom_font if _custom_font != null else _get_display_font()
	if font == null:
		return

	var main_text := _label_override if not _label_override.is_empty() else ("%d" % roundi(_display_pct))
	var show_pct := _label_override.is_empty() and _show_percent_sign

	var base_sz := maxi(10, int(roundf(s * 0.31)))
	var pct_sz := maxi(8, int(roundf(float(base_sz) * 0.56)))
	# Reserve clean radial padding inside the circular enamel ring (stronger margin for 3-digit "100%")
	var max_w := r_face * (1.42 if main_text.length() >= 3 else 1.48)
	var gap := maxf(1.0, s * 0.018) if show_pct else 0.0

	var main_sz_vec := font.get_string_size(main_text, HORIZONTAL_ALIGNMENT_LEFT, -1, base_sz)
	var pct_sz_vec := font.get_string_size("%", HORIZONTAL_ALIGNMENT_LEFT, -1, pct_sz) if show_pct else Vector2.ZERO
	var total_w := main_sz_vec.x + (pct_sz_vec.x + gap if show_pct else 0.0)
	while base_sz > 9 and total_w > max_w:
		base_sz -= 1
		pct_sz = maxi(7, int(roundf(float(base_sz) * 0.56)))
		main_sz_vec = font.get_string_size(main_text, HORIZONTAL_ALIGNMENT_LEFT, -1, base_sz)
		pct_sz_vec = font.get_string_size("%", HORIZONTAL_ALIGNMENT_LEFT, -1, pct_sz) if show_pct else Vector2.ZERO
		total_w = main_sz_vec.x + (pct_sz_vec.x + gap if show_pct else 0.0)

	var start_x := center.x - total_w * 0.5
	# Optical cap-height centering so Latin numerals sit dead-center inside CJK/serif metrics
	var cap_h := float(base_sz) * 0.70
	var baseline_y := center.y + cap_h * 0.48
	var shadow_off := Vector2(0.0, maxf(1.0, s * 0.020))

	# Soft ink drop shadow for crisp figure-ground contrast
	var shadow_col := Color(0.0, 0.0, 0.0, 0.88)
	draw_string(font, Vector2(start_x, baseline_y) + shadow_off, main_text, HORIZONTAL_ALIGNMENT_LEFT, -1, base_sz, shadow_col)
	var num_tint := text_col.lerp(tier_col.lightened(0.45), 0.14 if _enabled else 0.0)
	draw_string(font, Vector2(start_x, baseline_y), main_text, HORIZONTAL_ALIGNMENT_LEFT, -1, base_sz, num_tint)

	if show_pct:
		var pct_x := start_x + main_sz_vec.x + gap
		var pct_y := baseline_y - float(base_sz - pct_sz) * 0.08
		draw_string(font, Vector2(pct_x, pct_y) + shadow_off, "%", HORIZONTAL_ALIGNMENT_LEFT, -1, pct_sz, shadow_col)
		var pct_tint := text_col.lerp(tier_col.lightened(0.32), 0.36) if _enabled else Color(text_col.r, text_col.g, text_col.b, 0.72)
		pct_tint.a = 0.86 if _enabled else 0.72
		draw_string(font, Vector2(pct_x, pct_y), "%", HORIZONTAL_ALIGNMENT_LEFT, -1, pct_sz, pct_tint)
