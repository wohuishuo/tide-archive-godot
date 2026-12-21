class_name UiHud
extends PanelContainer
## Diegetic 2-row antique-brass top hardware bar: hud_top_hardware.png sumi-ink filigree wash,
## GothicPocketWatch dial, animated liquid HP/SAN vials, ornate circular title_icon_bezel nav
## medallions (nav_bag / nav_notebook / nav_settings), Android 15 safe-area insets, zero clipping.

const LoadoutPanel = preload("res://scripts/loadout_panel.gd")
const Coach = preload("res://scripts/keeper_coach.gd")
const SceneInspection = preload("res://scripts/scene_inspection.gd")
const TimelinePanel = preload("res://scripts/timeline_panel.gd")


class _GemDot extends Control:
	var gem_color: Color = Color("#c4283e")
	var ring_color: Color = Color("#c8a566")

	func _init() -> void:
		custom_minimum_size = Vector2(12.0, 12.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_gem_color(col: Color) -> void:
		if gem_color.is_equal_approx(col):
			return
		gem_color = col
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		draw_circle(c, r + 1.8, Color(0.05, 0.04, 0.07, 0.92))
		draw_circle(c, r + 0.9, ring_color)
		draw_circle(c, r * 0.80, gem_color.darkened(0.18))
		draw_circle(c - Vector2(r * 0.14, r * 0.16), r * 0.56, gem_color)
		draw_circle(c - Vector2(r * 0.24, r * 0.26), r * 0.20, Color(1.0, 0.97, 0.92, 0.78))


var _ui: Object
var _built := false

var _top_row: HBoxContainer
var _menu_btn: Button
var _back_btn: Button
var _gear_btn: Button
var _obj_btn: Button
var _obj_dot: _GemDot
var _title_box: Control
var _title_btn: Button
var _title_normal_sb: StyleBoxFlat
var _title_hover_sb: StyleBoxFlat
var _title_pressed_sb: StyleBoxFlat

var _hp_bar: ColorRect
var _hp_mat: ShaderMaterial
var _hp_ratio := 1.0
var _hp_trail := -1.0
var _last_hp_trail_sent := -1.0
var _hp_val: Label
var _hp_tag: Label
var _san_bar: ColorRect
var _san_mat: ShaderMaterial
var _san_ratio := 1.0
var _san_trail := -1.0
var _last_san_trail_sent := -1.0
var _san_val: Label
var _san_tag: Label
var _san_box: HBoxContainer
var _mp_val: Label
var _cash_val: Label
var _stage_btn: Button
var _stage_icon_key := ""
var _stage_lbl_text := ""
var _last_stage_sig := ""
var _last_layout_sig := ""
var _last_title_urgent := -1
var _last_hp_low := -1
var _last_san_low := -1
var _task_row: HBoxContainer
var _task_label: Label
var _task_rem_label: Label
var _stat_row: HBoxContainer
var _watch: Control
var _hud_bg_sb: StyleBoxTexture
var _gauge_time := 0.0

var _warned_tasks: Dictionary = {}
var _last_objective := ""
var _last_objective_msec := 0
var _san_pulse_t := 0.0
var _san_low := false
var _hp_low := false
var _hp_box: HBoxContainer


func _ready() -> void:
	_ensure_built()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		if is_instance_valid(_san_box):
			_san_box.modulate = Color.WHITE
		if is_instance_valid(_hp_box):
			_hp_box.modulate = Color.WHITE


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" or not is_visible_in_tree():
		return
	var dt := minf(delta, 0.05)
	_gauge_time += dt
	if is_instance_valid(_hp_mat):
		_hp_mat.set_shader_parameter("time_sec", _gauge_time)
		if _hp_trail >= 0.0:
			var next_hp_trail := move_toward(_hp_trail, _hp_ratio, dt * 0.25)
			if absf(next_hp_trail - _last_hp_trail_sent) > 0.001 or next_hp_trail != _hp_trail:
				_hp_trail = next_hp_trail
				var sent_hp := maxf(_hp_trail, _hp_ratio)
				_last_hp_trail_sent = sent_hp
				_hp_mat.set_shader_parameter("trail_ratio", sent_hp)
	if is_instance_valid(_san_mat):
		_san_mat.set_shader_parameter("time_sec", _gauge_time)
		if _san_trail >= 0.0:
			var next_san_trail := move_toward(_san_trail, _san_ratio, dt * 0.25)
			if absf(next_san_trail - _last_san_trail_sent) > 0.001 or next_san_trail != _san_trail:
				_san_trail = next_san_trail
				var sent_san := maxf(_san_trail, _san_ratio)
				_last_san_trail_sent = sent_san
				_san_mat.set_shader_parameter("trail_ratio", sent_san)
	if (not _san_low and not _hp_low) or not UiThemeBuilder.motion_enabled(_ui):
		return
	_san_pulse_t += dt * 4.5
	var p := 0.5 + 0.5 * sin(_san_pulse_t)
	if _san_low and is_instance_valid(_san_box):
		_san_box.modulate = Color(1.0 + p * 0.25, 0.86, 1.0 + p * 0.10, 1.0)
	if _hp_low and is_instance_valid(_hp_box):
		_hp_box.modulate = Color(1.0 + p * 0.30, 0.82, 0.82, 1.0)


func build(ui: Object) -> void:
	_ui = ui
	_last_layout_sig = ""
	_last_stage_sig = ""
	_ensure_built()
	refresh_layout()


func refresh_layout() -> void:
	_ensure_built()
	var vp_w := get_viewport_rect().size.x if is_inside_tree() else 720.0
	var narrow := vp_w > 0.0 and vp_w < 640.0
	var side_min := 16.0 if narrow else 24.0
	var insets := UiThemeBuilder.safe_insets(self, 0.0, side_min)
	var pad_top := maxf(8.0, float(insets.get("top", 0.0)) + 4.0)
	var in_left := float(insets.get("left", side_min))
	var in_right := float(insets.get("right", side_min))
	var stage_vis := is_instance_valid(_stage_btn) and _stage_btn.visible
	var has_task := is_instance_valid(_task_row) and _task_row.visible

	var layout_sig := "%d|%d|%d|%d|%d|%d|%s|%s" % [
		1 if narrow else 0,
		1 if stage_vis else 0,
		1 if has_task else 0,
		int(roundf(pad_top)),
		int(roundf(in_left)),
		int(roundf(in_right)),
		_stage_icon_key,
		_stage_lbl_text,
	]
	if layout_sig == _last_layout_sig:
		return
	_last_layout_sig = layout_sig

	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null and is_instance_valid(_title_btn):
		_title_btn.add_theme_font_override("font", serif)
	var body_font := UiThemeBuilder.ui_font(_ui, false)
	if body_font != null:
		if is_instance_valid(_task_label):
			_task_label.add_theme_font_override("font", body_font)
		if is_instance_valid(_task_rem_label):
			_task_rem_label.add_theme_font_override("font", body_font)

	var pad_bot := 10.0 if not stage_vis else 8.0
	if _hud_bg_sb != null:
		_hud_bg_sb.content_margin_left = in_left
		_hud_bg_sb.content_margin_right = in_right
		_hud_bg_sb.content_margin_top = pad_top
		_hud_bg_sb.content_margin_bottom = pad_bot
		# Shift the unstretched 92px filigree band cleanly BELOW Row 2 (zero scroll overlap on HP/SAN).
		_hud_bg_sb.expand_margin_bottom = 84.0 if not stage_vis else 78.0

	var btn_sz := 50.0 if narrow else 58.0
	var title_box_h := (54.0 if has_task else btn_sz) if narrow else btn_sz
	var med_px := 34 if narrow else 40
	var svg_px := 22 if narrow else 26
	for btn: Button in [_back_btn, _gear_btn, _obj_btn, _menu_btn]:
		if not is_instance_valid(btn):
			continue
		btn.custom_minimum_size = Vector2(btn_sz, btn_sz)
		btn.add_theme_constant_override("icon_max_width", svg_px if btn == _back_btn else med_px)
		UiMotion.sync_center_pivot(btn)

	if is_instance_valid(_top_row):
		_top_row.custom_minimum_size.y = title_box_h
		_top_row.add_theme_constant_override("separation", 5 if narrow else 8)
	if is_instance_valid(_title_box):
		_title_box.custom_minimum_size.y = title_box_h
	if is_instance_valid(_watch):
		var w_sz := 46.0 if narrow else 54.0
		_watch.custom_minimum_size = Vector2(w_sz, w_sz)

	if is_instance_valid(_title_btn):
		_title_btn.add_theme_font_size_override("font_size", (17 if has_task else 18) if narrow else 21)
	_apply_title_margins(has_task, narrow)
	if is_instance_valid(_task_row):
		_task_row.offset_top = -22.0 if narrow else -24.0
		_task_row.offset_bottom = -1.0
		_task_row.add_theme_constant_override("separation", 6 if narrow else 8)
	if is_instance_valid(_task_label):
		_task_label.add_theme_font_size_override("font_size", 15 if narrow else 17)
	if is_instance_valid(_task_rem_label):
		_task_rem_label.add_theme_font_size_override("font_size", 15 if narrow else 17)

	var bar_w := (34.0 if stage_vis else 54.0) if narrow else (62.0 if stage_vis else 92.0)
	var bar_h := 12.0 if narrow else 14.0
	if is_instance_valid(_hp_bar):
		_hp_bar.custom_minimum_size = Vector2(bar_w, bar_h)
	if is_instance_valid(_san_bar):
		_san_bar.custom_minimum_size = Vector2(bar_w, bar_h)
	if is_instance_valid(_stat_row):
		_stat_row.custom_minimum_size.y = 48.0 if stage_vis else (28.0 if narrow else 30.0)
		_stat_row.add_theme_constant_override("separation", (5 if stage_vis else 10) if narrow else (10 if stage_vis else 14))
	for box: HBoxContainer in [_hp_box, _san_box]:
		if is_instance_valid(box):
			box.add_theme_constant_override("separation", (6 if stage_vis else 8) if narrow else 10)

	var tag_font := 15 if (narrow and stage_vis) else (16 if narrow else 18)
	for tag: Label in [_hp_tag, _san_tag]:
		if is_instance_valid(tag):
			tag.add_theme_font_size_override("font_size", tag_font)
	var meter_font := 18 if not narrow else (16 if stage_vis else 18)
	for lbl: Label in [_hp_val, _san_val, _mp_val, _cash_val]:
		if is_instance_valid(lbl):
			lbl.add_theme_font_size_override("font_size", meter_font)

	if is_instance_valid(_stage_btn) and stage_vis:
		var lbl_len := maxi(2, _stage_lbl_text.length())
		var sb_w := clampf((76.0 if narrow else 88.0) + float(lbl_len) * (18.0 if narrow else 22.0), 108.0 if narrow else 132.0, 152.0 if narrow else 182.0)
		_stage_btn.custom_minimum_size = Vector2(sb_w, 48.0)
		var fsz := 18 if narrow else 20
		var ipx := 22 if narrow else 26
		var stage_sig := "%s|%s|%d|%d" % [_stage_icon_key, _stage_lbl_text, fsz, ipx]
		if stage_sig != _last_stage_sig:
			_last_stage_sig = stage_sig
			UiThemeBuilder.set_centered_icon_label(_stage_btn, _stage_icon_key, _stage_lbl_text, fsz, ipx, UiThemeBuilder.PARCHMENT)


func reset_scene_tracking() -> void:
	_warned_tasks.clear()
	_last_objective = ""
	_last_objective_msec = 0
	_san_low = false
	_hp_low = false
	_hp_trail = -1.0
	_san_trail = -1.0
	_last_hp_trail_sent = -1.0
	_last_san_trail_sent = -1.0
	_san_pulse_t = 0.0
	_last_title_urgent = -1
	_last_hp_low = -1
	_last_san_low = -1
	_last_layout_sig = ""
	_last_stage_sig = ""
	if is_instance_valid(_san_box):
		_san_box.modulate = Color.WHITE
	if is_instance_valid(_hp_box):
		_hp_box.modulate = Color.WHITE


func refresh(session: StorySession) -> void:
	_ensure_built()
	if session == null:
		return

	var story: Dictionary = session.story if session.story is Dictionary else {}
	var scene: Dictionary = session.current()
	var vp_w := get_viewport_rect().size.x if is_inside_tree() else 720.0
	var narrow := vp_w > 0.0 and vp_w < 640.0

	# Row 1: antique brass pocket watch + serif place/clock (+ inline deadline sub-line inside Row 1!)
	var place_text := str(scene.get("place", "")).strip_edges()
	var short_title := place_text if not place_text.is_empty() else str(story.get("title", "潮痕档案"))
	var tasks: Array[Dictionary] = session.active_tasks() if session.has_method("active_tasks") else []
	var has_clock := session.has_method("clock_enabled") and bool(session.call("clock_enabled"))
	var clk_txt := str(session.call("clock_text")) if has_clock else ""
	var urgent := false
	var newly_warned := false
	for t: Dictionary in tasks:
		var tid := str(t.get("id", ""))
		var rem := int(t.get("remaining", 999))
		if rem < 60 or bool(t.get("warning", false)):
			urgent = true
			if not _warned_tasks.has(tid):
				_warned_tasks[tid] = true
				newly_warned = true
		else:
			_warned_tasks.erase(tid)

	var head_parts := PackedStringArray([short_title])
	if not clk_txt.is_empty() and not short_title.contains(clk_txt):
		head_parts.append(clk_txt)
	_title_btn.text = " · ".join(head_parts)
	var urgent_i := 1 if urgent else 0
	if urgent_i != _last_title_urgent:
		_last_title_urgent = urgent_i
		_title_btn.add_theme_color_override("font_color", Color("#ff8894") if urgent else UiThemeBuilder.PARCHMENT)
	if is_instance_valid(_watch):
		_watch.visible = has_clock and not clk_txt.is_empty()
		if _watch.visible and _watch.has_method("set_time_text"):
			var rem_m := int(tasks[0].get("remaining", -1)) if not tasks.is_empty() else -1
			_watch.call("set_time_text", clk_txt, rem_m)
		if _watch.has_method("set_urgent"):
			_watch.call("set_urgent", urgent)
		if _watch.has_method("set_motion"):
			_watch.call("set_motion", UiThemeBuilder.motion_enabled(_ui))
	var tip := str(story.get("title", ""))
	if not tasks.is_empty():
		var t0 := tasks[0]
		var t_title := str(t0.get("title", ""))
		var t_rem := int(t0.get("remaining", 0))
		tip += " · %s（余%d分）" % [t_title, t_rem]
		if is_instance_valid(_task_row) and is_instance_valid(_task_label) and is_instance_valid(_task_rem_label):
			var task_col := Color("#ff8894") if urgent else Color("#e2c68cd8")
			var rem_col := Color("#ff9aa4") if urgent else Color("#f0d494ee")
			_task_label.text = t_title
			_task_label.clip_text = true
			_task_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_task_label.add_theme_color_override("font_color", task_col)
			_task_rem_label.text = ("余%d分" if narrow else "余 %d 分") % t_rem
			_task_rem_label.add_theme_color_override("font_color", rem_col)
			_task_row.visible = true
	elif is_instance_valid(_task_row):
		_task_row.visible = false
	_title_btn.tooltip_text = tip

	if newly_warned and DisplayServer.get_name() != "headless" and _ui != null:
		var audio: Variant = _ui.get("_audio")
		if audio is Object and (audio as Object).has_method("sfx"):
			(audio as Object).call("sfx", "clock_warning")

	# Diegetic liquid-vial HP & SAN gauges (with delayed white-gold damage drain trail!)
	var hp_max := maxi(1, session.max_hp)
	var hp_ratio := clampf(float(session.hp) / float(hp_max), 0.0, 1.0)
	_hp_ratio = hp_ratio
	_hp_low = hp_ratio <= 0.35
	if is_instance_valid(_hp_mat):
		if _hp_trail < 0.0 or hp_ratio > _hp_trail:
			_hp_trail = hp_ratio
		var sent_hp := maxf(_hp_trail, hp_ratio)
		_last_hp_trail_sent = sent_hp
		_hp_mat.set_shader_parameter("fill_ratio", hp_ratio)
		_hp_mat.set_shader_parameter("trail_ratio", sent_hp)
		_hp_mat.set_shader_parameter("pulse_danger", 0.85 if _hp_low else 0.0)
	_hp_val.text = "%d/%d" % [session.hp, session.max_hp]
	var hp_low_i := 1 if _hp_low else 0
	if hp_low_i != _last_hp_low:
		_last_hp_low = hp_low_i
		_hp_val.add_theme_color_override("font_color", Color("#ff8894") if _hp_low else UiThemeBuilder.PARCHMENT)
	if not _hp_low and is_instance_valid(_hp_box):
		_hp_box.modulate = Color.WHITE

	var san_max := maxi(1, session.max_sanity())
	var san_ratio := clampf(float(session.sanity) / float(san_max), 0.0, 1.0)
	_san_ratio = san_ratio
	_san_low = session.sanity <= 40
	if is_instance_valid(_san_mat):
		if _san_trail < 0.0 or san_ratio > _san_trail:
			_san_trail = san_ratio
		var sent_san := maxf(_san_trail, san_ratio)
		_last_san_trail_sent = sent_san
		_san_mat.set_shader_parameter("fill_ratio", san_ratio)
		_san_mat.set_shader_parameter("trail_ratio", sent_san)
		_san_mat.set_shader_parameter("pulse_danger", 0.85 if _san_low else 0.0)
	var san_suffix := "!" if int(session.active_madness.get("remaining_checks", 0)) > 0 else ""
	_san_val.text = "%d%s" % [session.sanity, san_suffix]
	var san_low_i := 1 if _san_low else 0
	if san_low_i != _last_san_low:
		_last_san_low = san_low_i
		_san_val.add_theme_color_override("font_color", Color("#ff8894") if _san_low else UiThemeBuilder.PARCHMENT)
	if not _san_low and is_instance_valid(_san_box):
		_san_box.modulate = Color.WHITE
	if _ui != null:
		var fx: Variant = _ui.get("_fx")
		if is_instance_valid(fx) and (fx as Object).has_method("set_sanity_ratio"):
			(fx as Object).call("set_sanity_ratio", clampf(float(session.sanity) / 100.0, 0.0, 1.0))

	# Optional inspect / coach plate (checked before stat spacing so narrow 540px stays collision-free)
	var show_stage := false
	if scene.has("inspection") and SceneInspection.validate(scene).is_empty():
		_stage_lbl_text = "勘验现场"
		_stage_icon_key = "nav_deduce"
		_stage_btn.text = _stage_lbl_text
		_stage_btn.set_meta("action", "inspect")
		show_stage = true
	elif _ui != null and _ui.get("TRAINING_IDS") is Array and story.get("id", "") in _ui.get("TRAINING_IDS"):
		_stage_lbl_text = "教练"
		_stage_icon_key = "nav_notebook"
		_stage_btn.text = _stage_lbl_text
		_stage_btn.set_meta("action", "coach")
		show_stage = true
	_stage_btn.visible = show_stage

	# Inline MP & Credit Cash readouts (frameless, compact format on narrow + stage button)
	var mp_cur := int(session.get("mp")) if session.get("mp") != null else maxi(0, int(session.investigator.get("attributes", {}).get("pow", 50)) / 5)
	_mp_val.text = ("MP%d" if (narrow and show_stage) else "MP %d") % mp_cur
	_mp_val.visible = not UiSpellbook.resolve_known_spells(session).is_empty() or session.get("mp") != null

	var cash := int(session.get("wallet_cash")) if session.get("wallet_cash") != null else 0
	if cash <= 0:
		var raw_cash: Variant = session.investigator.get("cash")
		if raw_cash is int or raw_cash is float:
			cash = int(raw_cash)
		elif raw_cash is Dictionary:
			cash = int((raw_cash as Dictionary).get("cash", 0))
	_cash_val.text = "$%d" % cash
	var cr_val := int(session.call("skill_value", "credit_rating")) if session.has_method("skill_value") else 30
	_cash_val.add_theme_color_override("font_color", Color("#f2d07e") if cr_val >= 70 else UiThemeBuilder.BRASS)
	_cash_val.visible = cash > 0

	# Objective progress jewel cabochon inlaid on the ornate nav_notebook brass bezel
	var done_cnt := 0
	var total_cnt := 0
	if session.has_method("objective_progress"):
		var raw_objs: Variant = session.call("objective_progress")
		if raw_objs is Array:
			for o: Variant in (raw_objs as Array):
				if o is Dictionary:
					total_cnt += 1
					if bool((o as Dictionary).get("done", false)):
						done_cnt += 1
	_obj_btn.tooltip_text = ("目标 %d/%d" % [done_cnt, total_cnt]) if total_cnt > 0 else "目标"
	if is_instance_valid(_obj_dot):
		_obj_dot.visible = total_cnt > 0
		_obj_dot.set_gem_color(UiThemeBuilder.ABYSS_TEAL if (total_cnt > 0 and done_cnt >= total_cnt) else UiThemeBuilder.CRIMSON_BRIGHT)

	refresh_layout()

	var objective := str(scene.get("objective", "")).strip_edges()
	if not objective.is_empty() and objective != _last_objective:
		var now_msec := Time.get_ticks_msec()
		_last_objective = objective
		if now_msec - _last_objective_msec >= 350 and _ui != null and is_instance_valid(_ui.get("_fx")):
			_last_objective_msec = now_msec
			var fx_obj: Object = _ui.get("_fx")
			if fx_obj.has_method("toast"):
				fx_obj.call("toast", "目标：" + objective, "info")
	elif objective.is_empty():
		_last_objective = ""


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_bg_sb = _build_hardware_style()
	add_theme_stylebox_override("panel", _hud_bg_sb)

	var root_col := VBoxContainer.new()
	root_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_col.add_theme_constant_override("separation", 8)
	root_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_col)

	# Row 1 (58px std / 50px narrow): Back bezel | PocketWatch | Title·Clock (+inline deadline) | nav_bag | nav_notebook | nav_settings
	_top_row = HBoxContainer.new()
	_top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_row.custom_minimum_size.y = 58.0
	_top_row.add_theme_constant_override("separation", 8)
	_top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(_top_row)

	_back_btn = UiThemeBuilder.make_icon_btn("back")
	_back_btn.tooltip_text = "返回"
	_back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back_btn.add_theme_color_override("icon_normal_color", UiThemeBuilder.PARCHMENT)
	_back_btn.add_theme_color_override("icon_hover_color", UiThemeBuilder.BRASS_BRIGHT)
	_back_btn.add_theme_color_override("icon_pressed_color", UiThemeBuilder.BRASS)
	_back_btn.pressed.connect(_on_back_pressed)
	_top_row.add_child(_back_btn)

	if ResourceLoader.exists("res://scripts/ui/pocket_watch.gd"):
		var pw_script := load("res://scripts/ui/pocket_watch.gd")
		if pw_script != null and pw_script.can_instantiate():
			_watch = pw_script.new() as Control
			_watch.custom_minimum_size = Vector2(54.0, 54.0)
			_watch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_watch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_watch.visible = false
			_top_row.add_child(_watch)

	# Stacked single-row slot keeping full 58px touch target AND inline Row-1 timed-task label (strict 2-row max!)
	_title_box = Control.new()
	_title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title_box.custom_minimum_size.y = 58.0
	_title_box.clip_contents = true
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_child(_title_box)

	_title_btn = Button.new()
	_title_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_btn.clip_text = true
	_title_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_btn.add_theme_font_size_override("font_size", 21)
	_title_btn.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_title_btn.add_theme_color_override("font_hover_color", UiThemeBuilder.BRASS_BRIGHT)
	_title_btn.add_theme_color_override("font_pressed_color", UiThemeBuilder.BRASS)
	_title_btn.add_theme_color_override("font_shadow_color", Color("#000000e0"))
	_title_btn.add_theme_constant_override("shadow_offset_y", 1)
	_title_normal_sb = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, 4, 2)
	_title_hover_sb = UiThemeBuilder.flat_box(Color("#c8a56618"), Color.TRANSPARENT, 0, 6, 4, 2)
	_title_pressed_sb = UiThemeBuilder.flat_box(Color("#9c1b2e33"), Color.TRANSPARENT, 0, 6, 4, 2)
	_title_btn.add_theme_stylebox_override("normal", _title_normal_sb)
	_title_btn.add_theme_stylebox_override("hover", _title_hover_sb)
	_title_btn.add_theme_stylebox_override("pressed", _title_pressed_sb)
	_title_btn.add_theme_stylebox_override("disabled", _title_normal_sb)
	_title_btn.add_theme_stylebox_override("focus", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c66"), 1, 6, 4, 2))
	_title_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_title_btn.pressed.connect(_on_clock_pressed)
	_title_box.add_child(_title_btn)

	_task_row = HBoxContainer.new()
	_task_row.anchor_left = 0.0
	_task_row.anchor_right = 1.0
	_task_row.anchor_top = 1.0
	_task_row.anchor_bottom = 1.0
	_task_row.offset_left = 4.0
	_task_row.offset_right = -2.0
	_task_row.offset_top = -24.0
	_task_row.offset_bottom = -1.0
	_task_row.add_theme_constant_override("separation", 8)
	_task_row.clip_contents = true
	_task_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_task_row.visible = false
	_title_box.add_child(_task_row)

	_task_label = Label.new()
	_task_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_task_label.custom_minimum_size.x = 0.0
	_task_label.clip_text = true
	_task_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_task_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_task_label.add_theme_font_size_override("font_size", 17)
	_task_label.add_theme_color_override("font_color", Color("#e2c68cd8"))
	_task_label.add_theme_color_override("font_shadow_color", Color("#000000ee"))
	_task_label.add_theme_constant_override("shadow_offset_y", 1)
	_task_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_task_row.add_child(_task_label)

	_task_rem_label = Label.new()
	_task_rem_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	_task_rem_label.clip_text = false
	_task_rem_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_task_rem_label.add_theme_font_size_override("font_size", 17)
	_task_rem_label.add_theme_color_override("font_color", Color("#f0d494ee"))
	_task_rem_label.add_theme_color_override("font_shadow_color", Color("#000000ee"))
	_task_rem_label.add_theme_constant_override("shadow_offset_y", 1)
	_task_rem_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_task_row.add_child(_task_rem_label)

	# Ornate circular title_icon_bezel rings hosting forged 3D metallic nav medallions
	_gear_btn = UiThemeBuilder.make_icon_btn("nav_bag")
	_gear_btn.tooltip_text = "装备与行囊"
	_gear_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gear_btn.pressed.connect(_on_gear_pressed)
	_top_row.add_child(_gear_btn)

	_obj_btn = UiThemeBuilder.make_icon_btn("nav_notebook")
	_obj_btn.tooltip_text = "目标"
	_obj_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_obj_btn.pressed.connect(_on_objective_pressed)
	_obj_dot = _GemDot.new()
	_obj_dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_obj_dot.offset_left = -14.0
	_obj_dot.offset_right = -2.0
	_obj_dot.offset_top = 2.0
	_obj_dot.offset_bottom = 14.0
	_obj_dot.visible = false
	_obj_btn.add_child(_obj_dot)
	_top_row.add_child(_obj_btn)

	_menu_btn = UiThemeBuilder.make_icon_btn("nav_settings")
	_menu_btn.tooltip_text = "菜单"
	_menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_menu_btn.pressed.connect(_on_menu_pressed)
	_top_row.add_child(_menu_btn)

	# Row 2 (30px): Animated liquid-vial HP/SAN gauges framed in antique brass + frameless MP/Cash (+ optional inspect/coach plate)
	_stat_row = HBoxContainer.new()
	_stat_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stat_row.custom_minimum_size.y = 30.0
	_stat_row.add_theme_constant_override("separation", 12)
	_stat_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(_stat_row)

	var pad_left := Control.new()
	pad_left.custom_minimum_size.x = 4.0
	pad_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stat_row.add_child(pad_left)

	var hp_pair := _make_slim_meter("HP", Color("#b82438"), Color("#ff6e7c"), 92.0)
	_hp_box = hp_pair["box"]
	_hp_tag = hp_pair["tag"]
	_hp_bar = hp_pair["bar"]
	_hp_mat = hp_pair["mat"]
	_hp_val = hp_pair["val"]
	_stat_row.add_child(_hp_box)

	var san_pair := _make_slim_meter("SAN", Color("#7d5ba6"), Color("#cca4ff"), 92.0)
	_san_box = san_pair["box"]
	_san_tag = san_pair["tag"]
	_san_bar = san_pair["bar"]
	_san_mat = san_pair["mat"]
	_san_val = san_pair["val"]
	_stat_row.add_child(_san_box)

	_mp_val = Label.new()
	_mp_val.text = "MP 0"
	_mp_val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mp_val.add_theme_color_override("font_color", Color("#6dd6b0"))
	_mp_val.add_theme_font_size_override("font_size", 20)
	_mp_val.add_theme_color_override("font_shadow_color", Color("#000000e6"))
	_mp_val.add_theme_constant_override("shadow_offset_y", 1)
	_mp_val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mp_val.visible = false
	_stat_row.add_child(_mp_val)

	_cash_val = Label.new()
	_cash_val.text = ""
	_cash_val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cash_val.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
	_cash_val.add_theme_font_size_override("font_size", 20)
	_cash_val.add_theme_color_override("font_shadow_color", Color("#000000e6"))
	_cash_val.add_theme_constant_override("shadow_offset_y", 1)
	_cash_val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cash_val.visible = false
	_stat_row.add_child(_cash_val)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stat_row.add_child(spacer)

	_stage_btn = UiThemeBuilder.make_icon_btn("nav_deduce", "勘验现场", true)
	_stage_btn.custom_minimum_size = Vector2(150.0, 48.0)
	_stage_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stage_btn.visible = false
	_stage_btn.pressed.connect(_on_stage_btn_pressed)
	_stat_row.add_child(_stage_btn)


func _apply_title_margins(has_task: bool, narrow: bool) -> void:
	var b_pad := (24.0 if narrow else 26.0) if has_task else 2.0
	var t_pad := 0.0 if has_task else 2.0
	for sb: StyleBoxFlat in [_title_normal_sb, _title_hover_sb, _title_pressed_sb]:
		if sb != null:
			sb.content_margin_top = t_pad
			sb.content_margin_bottom = b_pad


func _make_slim_meter(label_txt: String, fill_col: Color, glow_col: Color, bar_w: float) -> Dictionary:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tag := Label.new()
	tag.text = label_txt
	tag.add_theme_color_override("font_color", Color("#c8a566d8"))
	tag.add_theme_font_size_override("font_size", 18)
	tag.add_theme_color_override("font_shadow_color", Color("#000000e6"))
	tag.add_theme_constant_override("shadow_offset_y", 1)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tag)

	var gauge := UiThemeBuilder.make_liquid_gauge(fill_col, glow_col, Vector2(bar_w, 14.0), 4.5)
	var mat := gauge["mat"] as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("frame_color", Color(0.784, 0.647, 0.400, 0.72))
		mat.set_shader_parameter("empty_color", Color(0.055, 0.047, 0.075, 0.94))
	var bar := gauge["rect"] as ColorRect
	box.add_child(bar)

	var val := Label.new()
	val.text = "--"
	val.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	val.add_theme_font_size_override("font_size", 20)
	val.add_theme_color_override("font_shadow_color", Color("#000000e6"))
	val.add_theme_constant_override("shadow_offset_y", 1)
	val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(val)
	return {"box": box, "tag": tag, "bar": bar, "mat": mat, "val": val}


func _build_hardware_style() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	var tex := UiAaaAssets.ornament("hud_top_hardware")
	if tex != null:
		sb.texture = tex
		sb.modulate_color = Color(1.0, 1.0, 1.0, 0.96)
		# Keep the entire filigree band (y=68..160: scrolls, brass hairline, compass pendant & ink feather) unstretched!
		sb.texture_margin_left = 160.0
		sb.texture_margin_right = 160.0
		sb.texture_margin_top = 16.0
		sb.texture_margin_bottom = 92.0
		sb.expand_margin_bottom = 84.0
	else:
		var img := Image.create(4, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			var t := float(y) / 63.0
			var a := lerpf(0.88, 0.0, smoothstep(0.0, 1.0, t))
			for x in 4:
				img.set_pixel(x, y, Color(0.051, 0.047, 0.071, a))
		sb.texture = ImageTexture.create_from_image(img)
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 10.0
	return sb


func _on_back_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_click")
	if _ui != null and _ui.has_method("_return_home"):
		_ui.call("_return_home")


func _on_clock_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui != null:
		TimelinePanel.show(_ui)


func _on_gear_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui != null:
		LoadoutPanel.show(_ui)


func _on_menu_pressed() -> void:
	if _ui != null:
		UiPauseMenu.show(_ui)


func _on_objective_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui != null:
		UiObjectiveDrawer.show(_ui)


func _on_stage_btn_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui == null:
		return
	var act := str(_stage_btn.get_meta("action", ""))
	if act == "inspect" and _ui.has_method("_inspect_scene"):
		_ui.call("_inspect_scene")
	elif act == "coach":
		Coach.show(_ui)
