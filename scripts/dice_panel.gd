class_name DicePanel
extends PanelContainer
## Velvet-and-Brass 3D PBR Dice Altar for CoC 7e d100 checks.
## Frames PolyDiceWidget inside modal_folio_frame.png with a procedural dark-velvet
## rolling tray, antique-brass inlaid compass markings, ornate dividers, radial
## backdrop scrim, and sculpted title_cta_ribbon / title_sub_plaque fate buttons.

signal finished

const PolyDiceScript = preload("res://scripts/ui/poly_dice_widget.gd")

const INK := UiThemeBuilder.PARCHMENT
const ACCENT := UiThemeBuilder.BRASS
const ACCENT_BRIGHT := UiThemeBuilder.BRASS_BRIGHT
const MUTED := UiThemeBuilder.MUTED

const OUTCOME_COLORS := {
	"crit": Color("#f5d06a"),
	"extreme": Color("#5cc0b6"),
	"hard": Color("#8ab8d8"),
	"success": Color("#7fd1a8"),
	"fail": Color("#e88c86"),
	"fumble": Color("#cf3442"),
}

const VELVET_CORE_COLORS := {
	"crit": Color("#382817"),
	"extreme": Color("#142a28"),
	"hard": Color("#162130"),
	"success": Color("#142821"),
	"fail": Color("#2a131c"),
	"fumble": Color("#330d16"),
}

const OUTCOME_SHORT := {
	"crit": "大成功",
	"extreme": "极难成功",
	"hard": "困难成功",
	"success": "成功",
	"fail": "失败",
	"fumble": "大失败",
}

const DIFFICULTY_LABELS := {
	"regular": "常规",
	"hard": "困难",
	"extreme": "极难",
}

static var _velvet_tex_cache: Texture2D = null
static var _diff_box_cache: Dictionary = {}


static func clear_caches() -> void:
	_velvet_tex_cache = null
	_diff_box_cache.clear()

var _ui_built := false
var _backdrop_layer: Control
var _skill_icon: TextureRect
var _skill_label: Label
var _diff_badge: PanelContainer
var _diff_label: Label
var _target_label: Label
var _header_divider: Control
var _velvet_stage: Control
var _velvet_drawer: Control
var _poly_dice: Control
var _detail_label: Label
var _pending_row: VBoxContainer
var _pending_divider: Control
var _pending_hint_label: Label
var _luck_btn: Button
var _push_btn: Button
var _accept_btn: Button
var _cb_luck: Callable
var _cb_push: Callable
var _cb_accept: Callable
var _active_result: Dictionary = {}
var _current_tier: String = "success"
const RESULT_HOLD_SEC := 0.55

var _rolling := false
var _holding_result := false
var _has_pending_choices := false
var _hold_timer: Timer
var _motion_enabled := true
var _pending_shown_once := false
var _roll_gen := 0
var _last_mote_preset := ""


func _ready() -> void:
	_ensure_ui()
	_ensure_hold_timer()
	gui_input.connect(_on_panel_gui_input)
	visibility_changed.connect(_on_visibility_changed)
	_sync_poly_viewport_mode(visible)


func _exit_tree() -> void:
	_cancel_hold()
	if is_instance_valid(_poly_dice) and _poly_dice.has_method("restore_low_proc_guard"):
		_poly_dice.call("restore_low_proc_guard")


func _ensure_hold_timer() -> void:
	if is_instance_valid(_hold_timer):
		return
	_hold_timer = Timer.new()
	_hold_timer.name = "ResultHoldTimer"
	_hold_timer.one_shot = true
	_hold_timer.wait_time = RESULT_HOLD_SEC
	_hold_timer.timeout.connect(_on_hold_timeout)
	add_child(_hold_timer)


func _cancel_hold() -> void:
	_holding_result = false
	if is_instance_valid(_hold_timer):
		_hold_timer.stop()


func _on_hold_timeout() -> void:
	if not _holding_result:
		return
	_holding_result = false
	if _has_pending_choices or (is_instance_valid(_pending_row) and _pending_row.visible):
		return
	visible = false


func _on_panel_gui_input(event: InputEvent) -> void:
	if not _holding_result or _has_pending_choices:
		return
	if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
		dismiss_now()
		accept_event()


func is_holding() -> bool:
	return _holding_result


func is_active() -> bool:
	return _rolling or _holding_result


func dismiss_now() -> void:
	_cancel_hold()
	if is_instance_valid(_poly_dice) and _poly_dice.has_method("restore_low_proc_guard"):
		_poly_dice.call("restore_low_proc_guard")
	visible = false


func show_roll(result: Dictionary, skill_name: String, motion: bool) -> void:
	_ensure_ui()
	_ensure_hold_timer()
	_cancel_hold()
	_has_pending_choices = false
	UiMotion.kill_motion(self)
	_roll_gen += 1
	var cur_gen := _roll_gen
	_active_result = result.duplicate(true)
	_motion_enabled = motion

	var roll := clampi(int(_active_result.get("roll", 100)), 1, 100)
	var tens := 0 if roll == 100 else (roll / 10) * 10
	var units := 0 if roll == 100 else roll % 10
	var threshold := int(result.get("threshold", 50))
	var success: bool = bool(result.get("success", roll <= threshold))
	var tier := _outcome_tier(roll, threshold, success)
	_current_tier = tier
	var label_txt := str(OUTCOME_SHORT.get(tier, "成功" if success else "失败"))

	_skill_label.text = skill_name if not skill_name.is_empty() else str(result.get("skill", "检定"))
	_target_label.text = "目标 ≤ %02d" % threshold

	var diff_key := str(result.get("difficulty", ""))
	if DIFFICULTY_LABELS.has(diff_key):
		_diff_label.text = DIFFICULTY_LABELS[diff_key]
	else:
		var dc := int(result.get("dc", 50))
		_diff_label.text = "常规" if dc == 50 else "难度 %d" % dc

	var col: Color = OUTCOME_COLORS.get(tier, ACCENT)
	if is_instance_valid(_skill_icon):
		var med := _skill_medallion_for(str(result.get("skill", "")), _skill_label.text)
		if med != null:
			_skill_icon.texture = med
	_diff_badge.add_theme_stylebox_override("panel", _make_embossed_diff_box(col))
	_diff_label.add_theme_color_override("font_color", col.lightened(0.32) if tier in ["crit", "extreme", "fumble"] else Color("#dfd5c2"))
	_target_label.add_theme_color_override("font_color", col.lightened(0.24) if tier in ["crit", "extreme", "fumble"] else ACCENT_BRIGHT)
	if is_instance_valid(_header_divider):
		_header_divider.modulate = Color(1.0, 0.96, 0.88, 0.92) if tier == "crit" else Color(1.0, 1.0, 1.0, 0.86)
	if is_instance_valid(_velvet_drawer):
		_velvet_drawer.queue_redraw()
	if is_instance_valid(_backdrop_layer):
		_backdrop_layer.queue_redraw()

	var candidates: Array = result.get("candidates", [])
	if candidates.size() > 1:
		var parts := PackedStringArray()
		for c: Variant in candidates:
			parts.append("%02d" % int(c))
		var hint := "候选：" + " / ".join(parts)
		if motion and DisplayServer.get_name() != "headless":
			hint += "  ·  轻触骰盘跳过动画"
		_detail_label.text = hint
		_detail_label.show()
	else:
		_detail_label.text = "轻触骰盘跳过动画"
		_detail_label.visible = motion and DisplayServer.get_name() != "headless"

	var instant := (not motion) or DisplayServer.get_name() == "headless" or (not is_inside_tree())
	_rolling = not instant
	if is_instance_valid(_pending_row):
		_pending_row.visible = false
	_pending_shown_once = false

	_sync_poly_viewport_mode(true)
	if is_instance_valid(_poly_dice):
		if _poly_dice.has_method("set_motion"):
			_poly_dice.call("set_motion", motion)
		if _poly_dice.has_method("roll_to"):
			_poly_dice.call("roll_to", tens, units, tier, label_txt, threshold, instant)
	_sync_seal_margin_label(roll, threshold, success, tier)
	_sync_seal_margin_label_gen.bind(cur_gen, roll, threshold, success, tier).call_deferred()
	_sync_host_centering(true)

	if instant:
		scale = Vector2.ONE
		modulate = Color.WHITE
		UiMotion.set_foil_param(self, &"reveal_01", 1.0)
		if not is_instance_valid(_poly_dice):
			finished.emit.call_deferred()
	elif not visible:
		UiMotion.animate_modal_in(self, 0.22, true)
	else:
		UiMotion.set_foil_param(self, &"reveal_01", 1.0)
		scale = Vector2.ONE
		modulate = Color.WHITE

	if is_instance_valid(_velvet_stage):
		var want_preset := "ember" if tier == "fumble" else "dust"
		if want_preset != _last_mote_preset or _velvet_stage.get_node_or_null(NodePath(String(UiMotion.MOTES_NODE_NAME))) == null:
			_last_mote_preset = want_preset
			UiMotion.attach_ambient_motes(_velvet_stage, want_preset, 14, motion)
		_set_ambient_motes_active(motion and visible)


func bind_pending_luck_push(pending: Dictionary, on_luck: Callable, on_push: Callable, on_accept: Callable) -> void:
	_ensure_ui()
	_cb_luck = on_luck
	_cb_push = on_push
	_cb_accept = on_accept
	if not is_instance_valid(_pending_row):
		return
	var can_luck := bool(pending.get("can_spend_luck", pending.get("can_luck", false)))
	var can_push := bool(pending.get("can_push", false))
	var luck_cost := int(pending.get("luck_cost", 0))
	var luck_cur := int(pending.get("luck", -1))
	if not can_luck and not can_push:
		_has_pending_choices = false
		_pending_row.visible = false
		return

	_has_pending_choices = true
	_cancel_hold()

	if luck_cur >= 0:
		_pending_hint_label.text = "命运待决 · 当前幸运 %d" % luck_cur
	else:
		_pending_hint_label.text = "检定未通过 · 命运待决"

	_luck_btn.visible = can_luck
	if can_luck:
		var luck_txt := "燃运改命 · 消耗 %d 幸运" % luck_cost
		var seal_gold := UiAaaAssets.ornament("wax_seal_gold")
		_set_btn_medallion_label(_luck_btn, seal_gold, luck_txt, 22, 32, Color("#fff2d2"))

	_push_btn.visible = can_push
	if can_push:
		var push_txt := "孤注一掷 · 赌命重掷"
		var spell_med := UiAaaAssets.medallion("act_spell")
		_set_btn_medallion_label(_push_btn, spell_med, push_txt, 23, 32, Color("#fff5e6"))

	_accept_btn.visible = true
	_pending_row.visible = true
	if not _pending_shown_once:
		_pending_shown_once = true
		UiMotion.cascade_children(_pending_row, 0.045, 0.24, 10.0, _motion_enabled)


func is_rolling() -> bool:
	return _rolling


func _on_visibility_changed() -> void:
	if not visible:
		_roll_gen += 1
		_rolling = false
		_cancel_hold()
		_has_pending_choices = false
		UiMotion.kill_motion(self)
		scale = Vector2.ONE
		modulate = Color.WHITE
		if is_instance_valid(_pending_row):
			_pending_row.visible = false
		if is_instance_valid(_detail_label):
			_detail_label.hide()
		_set_ambient_motes_active(false)
	else:
		_set_ambient_motes_active(_motion_enabled)
	_sync_poly_viewport_mode(visible)
	_sync_host_centering(visible)
	if is_instance_valid(_backdrop_layer):
		_backdrop_layer.queue_redraw()
	if is_instance_valid(_velvet_drawer):
		_velvet_drawer.queue_redraw()


func _sync_poly_viewport_mode(active: bool) -> void:
	if not is_instance_valid(_poly_dice):
		return
	var vp_var: Variant = _poly_dice.get("_vp")
	var vp: SubViewport = vp_var as SubViewport if is_instance_valid(vp_var) and vp_var is SubViewport else (_poly_dice.find_child("Dice3DViewport", true, false) as SubViewport)
	if active:
		if vp != null:
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _rolling else SubViewport.UPDATE_ONCE
	else:
		# Kill residual 3D SubViewport GPU rendering and rolling _process() completely when hidden.
		# Keep _tens_atlas_vp/_units_atlas_vp at UPDATE_ONCE (they self-stop after 1 draw at 0 cost;
		# forcing UPDATE_DISABLED before their first draw leaves the 3D dice faces blank!).
		if vp != null:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_poly_dice.set_process(false)
		_poly_dice.set("_rolling", false)
		_poly_dice.set("_first_frame_pending", false)
		if _poly_dice.has_method("restore_low_proc_guard"):
			_poly_dice.call("restore_low_proc_guard")


func _set_ambient_motes_active(active: bool) -> void:
	if not is_instance_valid(_velvet_stage):
		return
	var motes := _velvet_stage.get_node_or_null(NodePath(String(UiMotion.MOTES_NODE_NAME)))
	if motes == null:
		return
	if motes is CanvasItem:
		(motes as CanvasItem).visible = active
	motes.set_process(active)
	if motes is GPUParticles2D:
		(motes as GPUParticles2D).emitting = active
	elif motes is CPUParticles2D:
		(motes as CPUParticles2D).emitting = active


func _sync_seal_margin_label_gen(gen: int, roll: int, threshold: int, success: bool, tier: String) -> void:
	if gen != _roll_gen or not visible:
		return
	_sync_seal_margin_label(roll, threshold, success, tier)


func _on_poly_finished() -> void:
	_rolling = false
	var roll := clampi(int(_active_result.get("roll", 100)), 1, 100)
	var threshold := int(_active_result.get("threshold", 50))
	var success: bool = bool(_active_result.get("success", roll <= threshold))
	var tier := _outcome_tier(roll, threshold, success)
	_sync_seal_margin_label(roll, threshold, success, tier)
	if _detail_label.text == "轻触骰盘跳过动画":
		_detail_label.hide()
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		var root_game := get_tree().current_scene
		if root_game != null:
			var audio: Variant = root_game.get("_audio")
			if is_instance_valid(audio) and (audio as Object).has_method("sfx"):
				if tier == "crit":
					(audio as Object).call("sfx", "crit_gong")
				elif tier == "fumble":
					(audio as Object).call("sfx", "fumble_shatter")
				else:
					(audio as Object).call("sfx", "dice_lock_units", 0.05, -3.0)
			var fx: Variant = root_game.get("_fx")
			if is_instance_valid(fx):
				if tier == "fumble" and (fx as Object).has_method("shake"):
					(fx as Object).call("shake", 10.0, 0.35)
				if tier in ["crit", "fumble"] and (fx as Object).has_method("flash"):
					(fx as Object).call("flash", OUTCOME_COLORS[tier], 0.24 if tier == "crit" else 0.30, 0.32)
	if DisplayServer.get_name() != "headless" and is_inside_tree() and visible and not _has_pending_choices:
		_ensure_hold_timer()
		_holding_result = true
		_hold_timer.start(RESULT_HOLD_SEC)
	elif DisplayServer.get_name() == "headless" and is_inside_tree() and visible and not _has_pending_choices:
		_headless_auto_hide_if_idle.bind(_roll_gen).call_deferred()
	finished.emit()


func _headless_auto_hide_if_idle(gen: int) -> void:
	if gen != _roll_gen:
		return
	if _rolling or _holding_result or _has_pending_choices:
		return
	if is_instance_valid(_pending_row) and _pending_row.visible:
		return
	visible = false


func _on_luck_pressed() -> void:
	_play_ui_sfx("luck_burn_chime")
	_has_pending_choices = false
	_cancel_hold()
	if is_instance_valid(_pending_row):
		_pending_row.visible = false
	if _cb_luck.is_valid():
		_cb_luck.call()


func _on_push_pressed() -> void:
	_play_ui_sfx("push_roll_tension")
	_has_pending_choices = false
	_cancel_hold()
	if is_instance_valid(_pending_row):
		_pending_row.visible = false
	if _cb_push.is_valid():
		_cb_push.call()


func _on_accept_pressed() -> void:
	_play_ui_sfx("ui_click")
	_has_pending_choices = false
	_cancel_hold()
	if is_instance_valid(_pending_row):
		_pending_row.visible = false
	if _cb_accept.is_valid():
		_cb_accept.call()


func _play_ui_sfx(sfx_name: String) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var rg := get_tree().current_scene
	if rg != null and is_instance_valid(rg.get("_audio")):
		(rg.get("_audio") as Object).call("sfx", sfx_name)


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	# Frame the entire altar in modal_folio_frame.png (4 sculpted 3D brass corner clasps included).
	# Avoid applying modal_bloom directly to a non-CanvasGroup PanelContainer (prevents per-glyph UV bloom flicker on open!).
	UiAaaAssets.attach_folio_frame(self, false, false, Vector4(44.0, 42.0, 44.0, 42.0))

	# Backdrop scrim + grounded folio drop shadow (drawn strictly behind the altar).
	_backdrop_layer = Control.new()
	_backdrop_layer.name = "_AltarBackdropScrim"
	_backdrop_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop_layer.show_behind_parent = true
	_backdrop_layer.draw.connect(_draw_backdrop_scrim)
	add_child(_backdrop_layer)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 12)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)

	# --- Header: sculpted astrolabe medallion + serif skill title + difficulty plaque + brass target ---
	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 12)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(header)

	var med_tex := UiAaaAssets.medallion("nav_deduce")
	if med_tex == null:
		med_tex = UiAaaAssets.medallion("act_spell")
	if med_tex != null:
		_skill_icon = TextureRect.new()
		_skill_icon.texture = med_tex
		_skill_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_skill_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_skill_icon.custom_minimum_size = Vector2(40.0, 40.0)
		_skill_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_skill_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(_skill_icon)

	_skill_label = Label.new()
	_skill_label.add_theme_color_override("font_color", INK)
	_skill_label.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.05, 0.90))
	_skill_label.add_theme_constant_override("shadow_offset_y", 2)
	_skill_label.add_theme_font_size_override("font_size", 28)
	var serif := UiThemeBuilder.load_font("res://art/display.otf")
	if serif != null:
		_skill_label.add_theme_font_override("font", serif)
	_skill_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_skill_label)

	_diff_badge = PanelContainer.new()
	_diff_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_diff_badge.add_theme_stylebox_override("panel", _make_embossed_diff_box(ACCENT))
	_diff_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_diff_badge)

	_diff_label = Label.new()
	_diff_label.add_theme_color_override("font_color", Color("#dfd5c2"))
	_diff_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.04, 0.90))
	_diff_label.add_theme_constant_override("shadow_offset_y", 1)
	_diff_label.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
	_diff_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_diff_badge.add_child(_diff_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)

	_target_label = Label.new()
	_target_label.add_theme_color_override("font_color", ACCENT_BRIGHT)
	_target_label.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.05, 0.88))
	_target_label.add_theme_constant_override("shadow_offset_y", 2)
	_target_label.add_theme_font_size_override("font_size", 22)
	if serif != null:
		_target_label.add_theme_font_override("font", serif)
	_target_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_target_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_target_label)

	# --- Ornate antique-brass divider ---
	_header_divider = UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.86))
	stack.add_child(_header_divider)

	# --- Dark-velvet & inlaid-brass 3D PBR dice rolling stage ---
	_velvet_stage = Control.new()
	_velvet_stage.name = "VelvetDiceStage"
	_velvet_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_velvet_stage.custom_minimum_size = Vector2(360.0, 224.0)
	_velvet_stage.clip_contents = true
	_velvet_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_velvet_stage)

	var velvet_tex := TextureRect.new()
	velvet_tex.name = "_VelvetNapTex"
	velvet_tex.texture = _get_velvet_texture()
	velvet_tex.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	velvet_tex.stretch_mode = TextureRect.STRETCH_TILE
	velvet_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velvet_tex.modulate = Color(1.0, 1.0, 1.0, 0.96)
	velvet_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velvet_stage.add_child(velvet_tex)

	_velvet_drawer = Control.new()
	_velvet_drawer.name = "_VelvetInlayDrawer"
	_velvet_drawer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velvet_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velvet_drawer.draw.connect(_draw_velvet_well)
	_velvet_stage.add_child(_velvet_drawer)

	_poly_dice = PolyDiceScript.new() as Control
	if is_instance_valid(_poly_dice):
		_poly_dice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_poly_dice.offset_left = 8.0
		_poly_dice.offset_top = 8.0
		_poly_dice.offset_right = -8.0
		_poly_dice.offset_bottom = -8.0
		_poly_dice.custom_minimum_size = Vector2(344.0, 208.0)
		if _poly_dice.has_signal("finished"):
			_poly_dice.connect("finished", _on_poly_finished)
		_velvet_stage.add_child(_poly_dice)

	_detail_label = Label.new()
	_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_label.add_theme_color_override("font_color", MUTED)
	_detail_label.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
	_detail_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_label.hide()
	stack.add_child(_detail_label)

	# --- CoC 7e Fate-Defying Action Altar: 燃运改命 & 孤注一掷 & 接受失败 ---
	_pending_row = VBoxContainer.new()
	_pending_row.name = "FateActionRow"
	_pending_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pending_row.add_theme_constant_override("separation", 12)
	_pending_row.visible = false
	stack.add_child(_pending_row)

	_pending_divider = UiAaaAssets.make_divider(18.0, Color(1.0, 1.0, 1.0, 0.78))
	_pending_row.add_child(_pending_divider)

	_pending_hint_label = Label.new()
	_pending_hint_label.text = "检定未通过 · 命运待决"
	_pending_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pending_hint_label.add_theme_color_override("font_color", ACCENT)
	_pending_hint_label.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
	_pending_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pending_row.add_child(_pending_hint_label)

	# 燃运改命: antique-gold burnished title_sub_plaque + localized foil sheen + 3D wax_seal_gold
	_luck_btn = _make_sculpted_btn(
		"燃运改命",
		"title_sub_plaque",
		Color(1.24, 1.08, 0.80, 1.0),
		Vector4(32.0, 14.0, 32.0, 14.0),
		80.0,
		22,
		Color("#fff2d2")
	)
	UiAaaAssets.apply_foil(_luck_btn, {
		"plate_key": "title_sub_plaque",
		"brass_color": Color("#f0cf80"),
		"lacquer_sheen_color": Color("#fff0c6"),
		"rim_color": Color("#f7d88a"),
		"idle_breath": 0.26,
		"foil_strength": 0.58,
	})
	_luck_btn.pressed.connect(_on_luck_pressed)
	_pending_row.add_child(_luck_btn)

	# 孤注一掷: sculpted crimson-lacquer swallowtail title_cta_ribbon + antique_foil + act_spell medallion
	_push_btn = _make_sculpted_btn(
		"孤注一掷 · 赌命重掷",
		"title_cta_ribbon",
		Color.WHITE,
		Vector4(76.0, 16.0, 76.0, 16.0),
		86.0,
		22,
		Color("#fff5e6")
	)
	UiAaaAssets.apply_foil(_push_btn, {
		"plate_key": "title_cta_ribbon",
		"idle_breath": 0.24,
		"foil_strength": 0.60,
	})
	_push_btn.pressed.connect(_on_push_pressed)
	_pending_row.add_child(_push_btn)

	# 接受失败: quiet smoked-obsidian title_sub_plaque
	_accept_btn = _make_sculpted_btn(
		"接受失败",
		"title_sub_plaque",
		Color(0.84, 0.80, 0.86, 0.96),
		Vector4(32.0, 14.0, 32.0, 14.0),
		80.0,
		22,
		Color("#c4bcb2")
	)
	_accept_btn.pressed.connect(_on_accept_pressed)
	_pending_row.add_child(_accept_btn)


func _make_sculpted_btn(
	text: String,
	plate_key: String,
	tint: Color,
	content_pad: Vector4,
	min_h: float,
	font_sz: int,
	text_col: Color
) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = min_h
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color("#fff8eb"))
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#766e66"))
	btn.add_theme_color_override("font_outline_color", Color("#0d0c12d8"))
	btn.add_theme_constant_override("outline_size", 1)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var states := UiAaaAssets.plate_button_states(plate_key, content_pad)
	for sk: String in ["normal", "hover", "pressed", "disabled"]:
		var st := states[sk] as StyleBoxTexture
		if tint != Color.WHITE:
			st.modulate_color = st.modulate_color * tint
		btn.add_theme_stylebox_override(sk, st)
	btn.add_theme_stylebox_override("focus", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c66"), 1, 6, 16, 10))
	UiMotion.attach_press_juice(btn, 0.962, 1.016, plate_key == "title_cta_ribbon", true)
	return btn


func _set_btn_medallion_label(
	btn: Button,
	icon_tex: Texture2D,
	label_text: String,
	font_sz: int,
	icon_px: int,
	text_col: Color
) -> void:
	# Preserves btn.text for automated selectors while rendering full-color 3D icon + crisp serif label.
	btn.text = label_text
	btn.icon = null
	btn.add_theme_color_override("font_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_focus_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_disabled_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	btn.add_theme_constant_override("outline_size", 0)
	btn.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	var old := btn.get_node_or_null("_CenteredIconLabel")
	if old != null:
		btn.remove_child(old)
		old.queue_free()

	var center := CenterContainer.new()
	center.name = "_CenteredIconLabel"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)

	if icon_tex != null:
		var tr := TextureRect.new()
		tr.texture = icon_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(float(icon_px), float(icon_px))
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", font_sz)
	var serif := UiThemeBuilder.load_font("res://art/display.otf")
	if serif != null:
		lbl.add_theme_font_override("font", serif)
	lbl.add_theme_color_override("font_color", text_col)
	lbl.add_theme_color_override("font_outline_color", Color("#0d0c12d8"))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.05, 0.88))
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)


func _draw_backdrop_scrim() -> void:
	if not is_instance_valid(_backdrop_layer) or not visible:
		return
	if size.x < 10.0 or size.y < 10.0:
		return

	# Full-viewport cool obsidian-indigo scrim (no pure #000000 mud) when host lacks _dice_scrim
	# AND no ancestor clips us (e.g. ScrollContainer would leave visible scrim edges).
	if is_inside_tree() and not _is_inside_clipping_ancestor():
		var vp := get_viewport_rect().size
		if vp.x > 10.0 and vp.y > 10.0:
			var orig := -_backdrop_layer.global_position
			if not _host_has_visible_scrim():
				_backdrop_layer.draw_rect(Rect2(orig, vp), Color(0.051, 0.047, 0.078, 0.64), true)
			else:
				# Gentle nocturnal slate-indigo lift so crushed host scrims never read as dead black.
				_backdrop_layer.draw_rect(Rect2(orig, vp), Color(0.095, 0.082, 0.140, 0.22), true)
			var center := Vector2(-_backdrop_layer.position.x + size.x * 0.5, -_backdrop_layer.position.y + size.y * 0.45)
			var halo_r := maxf(size.x * 0.85, size.y * 0.72)
			for s in 3:
				var rad := lerpf(halo_r, halo_r * 0.45, float(s) / 2.0)
				_backdrop_layer.draw_circle(center, rad, Color(0.14, 0.11, 0.18, 0.09))

	# Heavy grounded drop-shadow halo aligned to the outer modal_folio_frame bounds
	# (PanelContainer insets child controls by content_margin, so offset by -_backdrop_layer.position).
	var base := Rect2(-_backdrop_layer.position, size)
	for i in 4:
		var pad := float(4 + i * 8)
		var alpha := 0.24 - float(i) * 0.05
		_backdrop_layer.draw_rect(base.grow(pad), Color(0.032, 0.024, 0.048, alpha), true)


func _is_inside_clipping_ancestor() -> bool:
	var n: Node = get_parent()
	for _i in 6:
		if n == null:
			break
		if n is Control and (n as Control).clip_contents:
			return true
		n = n.get_parent()
	return false


func _sync_seal_margin_label(roll: int, threshold: int, success: bool, tier: String) -> void:
	if not is_instance_valid(_poly_dice):
		return
	var seal_tgt := _poly_dice.get_node_or_null("DiceOverlay/WaxSealStamp/SealTarget") as Label
	if seal_tgt == null:
		return
	var delta := (threshold - roll) if success else (roll - threshold)
	if tier == "crit":
		seal_tgt.text = "余 %d 点" % maxi(0, delta)
		seal_tgt.add_theme_color_override("font_color", Color("#f2dc9c"))
	elif tier == "fumble":
		seal_tgt.text = "超 %d 点" % maxi(0, delta)
		seal_tgt.add_theme_color_override("font_color", Color("#f09898"))
	elif success:
		seal_tgt.text = "余 %d 点" % maxi(0, delta)
		seal_tgt.add_theme_color_override("font_color", Color("#a8dfd0"))
	else:
		seal_tgt.text = "差 %d 点" % maxi(0, delta)
		seal_tgt.add_theme_color_override("font_color", Color("#e8b0a8"))


func _skill_medallion_for(skill_key: String, skill_name: String) -> Texture2D:
	var k := skill_key.strip_edges().to_lower()
	var n := skill_name.strip_edges()
	var icon_name := "nav_deduce"
	if k in ["brawl", "fight", "firearms", "throw", "intimidate"] or n.contains("斗殴") or n.contains("射击") or n.contains("投掷") or n.contains("恐吓"):
		icon_name = "act_attack"
	elif k in ["dodge", "stealth", "climb", "jump", "swim", "agility"] or n.contains("闪避") or n.contains("潜行") or n.contains("攀爬") or n.contains("跳跃") or n.contains("游泳") or n.contains("敏捷"):
		icon_name = "act_dodge"
	elif k in ["first_aid", "medicine"] or n.contains("急救") or n.contains("医学"):
		icon_name = "act_heal"
	elif k in ["navigate", "drive_auto", "pilot"] or n.contains("导航") or n.contains("驾驶") or n.contains("领航"):
		icon_name = "nav_map"
	elif k in ["occult", "cthulhu_mythos", "sanity", "san"] or n.contains("神秘") or n.contains("神话") or n.contains("理智"):
		icon_name = "act_spell"
	elif k in ["persuade", "charm", "fast_talk", "credit_rating", "law", "history", "reason"] or n.contains("说服") or n.contains("取悦") or n.contains("话术") or n.contains("信用") or n.contains("法律") or n.contains("历史"):
		icon_name = "nav_notebook"
	var tex := UiAaaAssets.medallion(icon_name)
	return tex if tex != null else UiAaaAssets.medallion("act_spell")


func _make_embossed_diff_box(accent: Color) -> StyleBoxFlat:
	var key := accent.to_html(true)
	if _diff_box_cache.has(key):
		return _diff_box_cache[key] as StyleBoxFlat
	# Tactile beveled antique-brass & smoked-leather embossed plaque (no flat wireframe border).
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#241f2e")
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.56).lerp(Color("#d8b672"), 0.45)
	sb.border_width_top = 1
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.shadow_color = Color(0.03, 0.02, 0.05, 0.65)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0.0, 1.0)
	_diff_box_cache[key] = sb
	return sb


func _sync_host_centering(active: bool) -> void:
	var p := get_parent()
	if not (p is VBoxContainer):
		return
	var vb := p as VBoxContainer
	if active:
		var other_visible := false
		for ch: Node in vb.get_children():
			if ch != self and ch is CanvasItem and (ch as CanvasItem).visible:
				other_visible = true
				break
		if not other_visible and vb.alignment != BoxContainer.ALIGNMENT_CENTER:
			if not has_meta(&"_saved_host_align"):
				set_meta(&"_saved_host_align", vb.alignment)
			vb.alignment = BoxContainer.ALIGNMENT_CENTER
			vb.set_meta(&"_dice_forced_center", true)
	elif has_meta(&"_saved_host_align") and bool(vb.get_meta(&"_dice_forced_center", false)):
		vb.alignment = int(get_meta(&"_saved_host_align"))
		vb.remove_meta(&"_dice_forced_center")
		remove_meta(&"_saved_host_align")


func _host_has_visible_scrim() -> bool:
	var n: Node = get_parent()
	for _i in 6:
		if n == null:
			break
		var scrim: Variant = n.get("_dice_scrim")
		if scrim is CanvasItem and is_instance_valid(scrim) and (scrim as CanvasItem).visible:
			return true
		n = n.get_parent()
	return false


func _draw_velvet_well() -> void:
	if not is_instance_valid(_velvet_drawer):
		return
	var w := _velvet_drawer.size.x
	var h := _velvet_drawer.size.y
	if w < 24.0 or h < 24.0:
		return

	var core_col: Color = VELVET_CORE_COLORS.get(_current_tier, Color("#24151e"))
	var rim_accent: Color = OUTCOME_COLORS.get(_current_tier, ACCENT)
	var center_pt := Vector2(w * 0.39, h * 0.50)

	# Soft layered outcome-tinted velvet light pool beneath the tumbling 3D dice.
	var max_r := maxf(w * 0.72, h * 1.15)
	for i in 6:
		var t := float(i) / 5.0
		var rad := lerpf(max_r, max_r * 0.22, t)
		var col := core_col
		col.a = lerpf(0.24, 0.52, t)
		_velvet_drawer.draw_circle(center_pt, rad, col)

	# Dark recessed edge vignette grounding the tray physically into the leather folio.
	var edge_col := Color(0.032, 0.025, 0.044, 0.62)
	for step in 5:
		var thick := float(6 + step * 7)
		var ea := 0.26 - float(step) * 0.042
		var ec := Color(edge_col.r, edge_col.g, edge_col.b, ea)
		_velvet_drawer.draw_rect(Rect2(0.0, 0.0, w, thick), ec, true)
		_velvet_drawer.draw_rect(Rect2(0.0, h - thick, w, thick), ec, true)
		_velvet_drawer.draw_rect(Rect2(0.0, 0.0, thick, h), ec, true)
		_velvet_drawer.draw_rect(Rect2(w - thick, 0.0, thick, h), ec, true)

	# Ultra-subtle engraved occult compass rings etched into the velvet floor behind the dice.
	var sigil_col := Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.11)
	var sigil_r := minf(w * 0.28, h * 0.42)
	_velvet_drawer.draw_arc(center_pt, sigil_r, 0.0, TAU, 48, sigil_col, 1.2, true)
	_velvet_drawer.draw_arc(center_pt, sigil_r * 0.74, 0.0, TAU, 40, Color(sigil_col.r, sigil_col.g, sigil_col.b, 0.07), 1.0, true)
	for k in 8:
		var ang := float(k) * (TAU / 8.0)
		var r_in := sigil_r * (0.76 if k % 2 == 0 else 0.86)
		var r_out := sigil_r * (1.12 if k % 2 == 0 else 1.02)
		var dir := Vector2(cos(ang), sin(ang))
		_velvet_drawer.draw_line(center_pt + dir * r_in, center_pt + dir * r_out, sigil_col, 1.0, true)

	# Subtle carved outer dark trench + double antique-brass inlaid tray border.
	var outer_rect := Rect2(1.0, 1.0, w - 2.0, h - 2.0)
	var brass_outer := Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.48)
	var brass_inner := Color(rim_accent.r, rim_accent.g, rim_accent.b, 0.22)
	_velvet_drawer.draw_rect(outer_rect, Color(0.02, 0.015, 0.03, 0.90), false, 3.0)
	_velvet_drawer.draw_rect(outer_rect.grow(-2.5), brass_outer, false, 1.2)
	_velvet_drawer.draw_rect(outer_rect.grow(-7.0), brass_inner, false, 1.0)

	# 4 antique-brass domed corner rivets + miter diagonals.
	var corners := [
		Vector2(10.0, 10.0),
		Vector2(w - 10.0, 10.0),
		Vector2(10.0, h - 10.0),
		Vector2(w - 10.0, h - 10.0),
	]
	for cp: Vector2 in corners:
		_velvet_drawer.draw_circle(cp + Vector2(0.8, 1.0), 3.4, Color(0.02, 0.01, 0.02, 0.85))
		_velvet_drawer.draw_circle(cp, 3.0, Color("#a5844b"))
		_velvet_drawer.draw_circle(cp + Vector2(-0.8, -0.8), 1.3, Color("#f2dcab"))


static func _get_velvet_texture() -> Texture2D:
	if _velvet_tex_cache != null:
		return _velvet_tex_cache
	const DIM := 128
	var img := Image.create(DIM, DIM, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71925
	var base := Color("#161018")
	for y in DIM:
		for x in DIM:
			# Subtle diagonal velvet twill + fine organic cloth-nap grain (seamless modulo).
			var twill := sin(float((x + y) % 8) * (TAU / 8.0)) * 0.010
			var nap := sin(float(y) * (TAU / 32.0) + sin(float(x) * (TAU / 64.0)) * 1.4) * 0.012
			var grit := rng.randf_range(-0.016, 0.018)
			var d := twill + nap + grit
			img.set_pixel(x, y, Color(
				clampf(base.r + d * 1.15, 0.0, 1.0),
				clampf(base.g + d * 0.82, 0.0, 1.0),
				clampf(base.b + d * 1.08, 0.0, 1.0),
				1.0
			))
	_velvet_tex_cache = ImageTexture.create_from_image(img)
	return _velvet_tex_cache


func _outcome_tier(roll: int, threshold: int, success: bool) -> String:
	if roll == 1:
		return "crit"
	if roll == 100 or (roll >= 96 and threshold < 50):
		return "fumble"
	if success:
		if roll <= maxi(1, threshold / 5):
			return "extreme"
		if roll <= maxi(1, threshold / 2):
			return "hard"
		return "success"
	return "fail"
