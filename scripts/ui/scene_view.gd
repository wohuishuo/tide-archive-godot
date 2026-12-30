class_name UiSceneView
extends Control
## Persistent full-screen portrait Galgame stage: Ken Burns cover backdrop, ink transition, rain-glass shader, 2-slot feathered sprites, HUD, QuickMenu, 30% DialogueBox, centered Choices/Combat/Pending/Ending, and CG overlay.

const RAIN_GLASS_SHADER := preload("res://art/rain_glass.gdshader")
const PARALLAX_25D_SHADER := preload("res://art/scene_parallax_25d.gdshader")
const CaseDesk = preload("res://scripts/case_desk.gd")
const VisualSettings = preload("res://scripts/visual_settings.gd")
const HotspotLayerScript = preload("res://scripts/ui/hotspot_layer.gd")
const DeductionBoardScript = preload("res://scripts/ui/deduction_board.gd")

const MAX_STATUS_BANNERS := 3
const ITEM_FX_REGISTRY_PATH := "res://scripts/item_fx_registry.gd"

var _ui: Object
var _built := false
var _item_fx_reg: Script

var _bg_stage: Control
var _art_rect: TextureRect
var _parallax_mat: ShaderMaterial
var _parallax_target := Vector2.ZERO
var _parallax_cur := Vector2.ZERO
var _rain_glass: ColorRect
var _rain_mat: ShaderMaterial
var _vignette_rect: TextureRect
var _transition: UiTransition
var _ken_burns_tween: Tween
var _heartbeat_tween: Tween

var _left_wing: PanelContainer
var _right_wing: PanelContainer
var _column_frame: PanelContainer
var _stage_root: Control
var _sprite_stage: SpriteStage
var _monster_stage: Control
var _hotspot_layer: Control
var _deduction_board: Control
var _case_map: Control
var _evidence_inspector: Control
var _cinema_director: Control
var _stage_tap_catcher: Control
var _ui_column: VBoxContainer

var _hud: UiHud
var _middle_stage: Control
var _top_banner_stack: VBoxContainer
var _status_strip: VBoxContainer
var _onboarding_bar: PanelContainer
var _onboarding_label: Label

var _choice_overlay: PanelContainer
var _choice_scroll: SmoothScroll
var _choice_center: VBoxContainer
var _npc_action_bar: HFlowContainer
var _choice_list: UiChoiceList
var _last_psych_result: Dictionary = {}
var _last_psych_scene := ""
var _last_madness_title := ""
var _audio_fusion_acc := 0.0
var _last_speaking_sent := false
var _last_vo_amp_sent := -1.0

var _action_overlay: PanelContainer
var _action_scroll: SmoothScroll
var _action_col: VBoxContainer
var _action_panel_style_combat: StyleBoxFlat
var _action_panel_style_modal: StyleBoxFlat
var _last_action_overlay_mode := -1
var _last_action_mode := ""
var _last_compact_mode := -1
var _last_status_sig := ""
var _last_pending_sig := ""
var _last_ending_sig := ""
var _was_in_combat := false
var _last_sprite_rect := Rect2()
var _last_monster_rect := Rect2()
var _dice_theatre_overlay: Control
var _dice_slot: VBoxContainer
var _dice_panel: DicePanel
var _dice_scrim: ColorRect
var _roll_seq := 0
var _active_roll_sig := ""
var _last_story_id := ""
var _pending_panel: PanelContainer
var _ending_panel: PanelContainer
var _combat_view: UiCombatView

var _quick_menu: UiQuickMenu
var _dialogue_box: UiDialogueBox

var _cg_overlay: Control
var _cg_bg: ColorRect
var _cg_rect: TextureRect
var _cg_hint_wrap: MarginContainer
var _onb_btn: Button
var _cg_visible := false
var _cg_tween: Tween
var _cg_gen := 0

var _psych_cutin_node: Control
var _psych_cutin_tween: Tween
var _psych_cutin_gen := 0
var _psych_vig_tex_crimson: Texture2D
var _psych_vig_tex_madness: Texture2D

var _hide_catcher: Control
var _ui_hidden := false

var _auto_mode := false
var _skip_mode := false
var _auto_timer: Timer
var _skip_timer: Timer

var _awaiting_dialogue := false
var _last_art_key := ""
var _last_scene_id := ""
var _last_scene_sig := ""
var _last_cg_id := ""
var _tap_press_pos := Vector2.ZERO


func _ready() -> void:
	_ensure_built()


func _exit_tree() -> void:
	_kill_bg_tweens()
	_kill_cg_tween()
	_dismiss_psych_cutin()
	set_process(false)


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" or not _built or _ui == null or not is_visible_in_tree():
		return
	if _has_stage_modal_open() or _cg_visible or has_active_intertitle():
		return
	if not UiThemeBuilder.motion_enabled(_ui) or UiThemeBuilder.fx_quality(_ui) == "low":
		return
	var audio: Variant = _ui.get("_audio")
	if not audio is Object:
		return
	var ao := audio as Object
	# Music energy subtle vignette breathing & Pass-1 2.5D parallax bass/pointer update
	var bass_val := 0.0
	if ao.has_method("get_music_energy"):
		var e_var: Variant = ao.call("get_music_energy")
		if e_var is Dictionary:
			var ed := e_var as Dictionary
			bass_val = clampf(float(ed.get("bass", 0.0)), 0.0, 1.0)
			var pulse := clampf(float(ed.get("pulse", 0.0)), 0.0, 1.0)
			if is_instance_valid(_vignette_rect):
				var vig_a := clampf(0.86 + bass_val * 0.10 + pulse * 0.06, 0.78, 1.0)
				_vignette_rect.modulate = Color(1.0 + pulse * 0.04, 1.0, 1.0, vig_a)
	if _parallax_mat != null and is_instance_valid(_art_rect) and _art_rect.material == _parallax_mat:
		_parallax_cur = _parallax_cur.lerp(_parallax_target, 1.0 - exp(-minf(delta, 0.05) * 6.0))
		_parallax_mat.set_shader_parameter("pointer_offset", _parallax_cur)
		_parallax_mat.set_shader_parameter("music_bass", bass_val)
	# Voice envelope / typewriter fallback -> nameplate glow + Live2D lip-sync
	var vo_playing := ao.has_method("is_vo_playing") and bool(ao.call("is_vo_playing"))
	var amp := 0.0
	if vo_playing and ao.has_method("get_vo_amplitude"):
		amp = clampf(float(ao.call("get_vo_amplitude")), 0.0, 1.0)
	elif is_instance_valid(_dialogue_box) and _dialogue_box._typing:
		_audio_fusion_acc += delta * 14.0
		amp = 0.25 + 0.35 * (0.5 + 0.5 * sin(_audio_fusion_acc))
	else:
		_audio_fusion_acc = 0.0
	var speaking := vo_playing or (is_instance_valid(_dialogue_box) and _dialogue_box._typing)
	if speaking or _last_speaking_sent or absf(amp - _last_vo_amp_sent) > 0.005:
		_last_speaking_sent = speaking
		_last_vo_amp_sent = amp
		if is_instance_valid(_dialogue_box):
			_dialogue_box.set_voice_glow(amp, vo_playing)
		if is_instance_valid(_sprite_stage) and _sprite_stage.has_method("set_speaking_pulse"):
			_sprite_stage.call("set_speaking_pulse", speaking, amp)


func set_current_vo(vo_id: String) -> void:
	if is_instance_valid(_dialogue_box):
		_dialogue_box.set_vo_id(vo_id)


func build(ui: Object) -> void:
	_ui = ui
	_ensure_built()
	_hud.build(ui)
	_quick_menu.build(ui)
	_dialogue_box.build(ui)
	_sprite_stage.setup(ui)
	if ui != null and _sprite_stage.has_method("bind_audio"):
		var audio: Variant = ui.get("_audio")
		if audio is Object:
			_sprite_stage.call("bind_audio", audio)
	_update_layout()


func reset_for_new_session() -> void:
	_ensure_built()
	_last_art_key = ""
	_last_scene_id = ""
	_last_scene_sig = ""
	_last_cg_id = ""
	_last_psych_result = {}
	_last_psych_scene = ""
	_last_madness_title = ""
	_last_status_sig = ""
	_last_pending_sig = ""
	_last_ending_sig = ""
	_last_action_mode = ""
	_last_action_overlay_mode = -1
	_last_compact_mode = -1
	_roll_seq = 0
	_active_roll_sig = ""
	_last_story_id = ""
	_was_in_combat = false
	_last_speaking_sent = false
	_last_vo_amp_sent = -1.0
	_last_sprite_rect = Rect2()
	_last_monster_rect = Rect2()
	_set_auto_mode(false)
	_set_skip_mode(false)
	_set_ui_hidden(false)
	clear_scene()
	_kill_bg_tweens()
	if is_instance_valid(_art_rect):
		_art_rect.scale = Vector2.ONE
	if is_instance_valid(_bg_stage):
		_bg_stage.scale = Vector2.ONE
	if is_instance_valid(_sprite_stage) and _sprite_stage.has_method("set_choice_mode"):
		_sprite_stage.call("set_choice_mode", false)
	if _sprite_stage.has_method("clear_immediate"):
		_sprite_stage.clear_immediate()
	if is_instance_valid(_monster_stage) and _monster_stage.has_method("clear_monster"):
		_monster_stage.call("clear_monster")
	_hud.reset_scene_tracking()
	_transition.stop()


func clear_scene() -> void:
	## Immediately tears down all transient scene prompts, cut-ins, overlays, and timers
	## so nothing from Scene A can linger or overlap Scene B.
	if not _built:
		return
	if is_instance_valid(_auto_timer):
		_auto_timer.stop()
	if is_instance_valid(_skip_timer):
		_skip_timer.stop()
	_dismiss_psych_cutin()
	_close_stage_overlays()
	if is_instance_valid(_cinema_director):
		if _cinema_director.has_method("clear_all_overlays"):
			_cinema_director.call("clear_all_overlays", true, false)
	hide_cg(false, false)
	if is_instance_valid(_hotspot_layer):
		if _hotspot_layer.has_method("hide_card"):
			_hotspot_layer.call("hide_card")
		if _hotspot_layer.has_method("clear_hotspots"):
			_hotspot_layer.call("clear_hotspots")
		_hotspot_layer.visible = false
	if is_instance_valid(_status_strip):
		_clear_container(_status_strip)
	_last_status_sig = ""
	if is_instance_valid(_onboarding_bar):
		_onboarding_bar.visible = false
	if is_instance_valid(_top_banner_stack):
		_top_banner_stack.visible = false
	if is_instance_valid(_dice_panel):
		_dice_panel.visible = false
	_active_roll_sig = ""
	_sync_dice_scrim()
	if is_instance_valid(_pending_panel):
		_pending_panel.visible = false
		_clear_container(_pending_panel)
	_last_pending_sig = ""
	if is_instance_valid(_ending_panel):
		_ending_panel.visible = false
		_clear_container(_ending_panel)
	_last_ending_sig = ""
	if is_instance_valid(_combat_view):
		_combat_view.visible = false
	if is_instance_valid(_choice_overlay):
		_choice_overlay.visible = false
	if is_instance_valid(_action_overlay):
		_action_overlay.visible = false


func has_active_intertitle() -> bool:
	return is_instance_valid(_cinema_director) and _cinema_director.has_method("is_intertitle_active") and bool(_cinema_director.call("is_intertitle_active"))


func _teardown_transient_scene_overlays(hide_dice: bool = true) -> void:
	if is_instance_valid(_auto_timer):
		_auto_timer.stop()
	if is_instance_valid(_skip_timer):
		_skip_timer.stop()
	_dismiss_psych_cutin()
	_close_stage_overlays()
	if is_instance_valid(_cinema_director) and _cinema_director.has_method("clear_transient_overlays"):
		_cinema_director.call("clear_transient_overlays", false)
	hide_cg(false, false)
	if is_instance_valid(_hotspot_layer) and _hotspot_layer.has_method("hide_card"):
		_hotspot_layer.call("hide_card")
	if hide_dice:
		if is_instance_valid(_dice_panel):
			_dice_panel.visible = false
		_active_roll_sig = ""
		_sync_dice_scrim()


func _close_stage_overlays() -> void:
	if is_instance_valid(_deduction_board):
		_deduction_board.visible = false
	if is_instance_valid(_case_map):
		_case_map.visible = false
	if is_instance_valid(_evidence_inspector):
		_evidence_inspector.visible = false


func _has_stage_modal_open() -> bool:
	return (is_instance_valid(_deduction_board) and _deduction_board.visible) or (is_instance_valid(_case_map) and _case_map.visible) or (is_instance_valid(_evidence_inspector) and _evidence_inspector.visible)


func _kill_cg_tween() -> void:
	_cg_gen += 1
	if _cg_tween != null and _cg_tween.is_valid():
		_cg_tween.kill()
	_cg_tween = null


func _skip_fx_title_card() -> void:
	if _ui == null:
		return
	var fx: Variant = _ui.get("_fx")
	if is_instance_valid(fx) and (fx as Object).has_method("_skip_title_card"):
		(fx as Object).call("_skip_title_card")


func skip_dialogue() -> void:
	_ensure_built()
	_dialogue_box.skip_to_end()


func is_cg_visible() -> bool:
	return _cg_visible


func show_cg(art_id: String, motion: bool = true) -> void:
	_ensure_built()
	var clean := art_id.strip_edges()
	if clean.is_empty() or clean == "clear":
		hide_cg(motion)
		return
	var tex: Texture2D = null
	if _ui != null and _ui.has_method("_texture"):
		tex = _ui.call("_texture", clean) as Texture2D
	if tex == null:
		return
	_kill_cg_tween()
	var gen := _cg_gen
	_skip_fx_title_card()
	_dismiss_psych_cutin()
	_close_stage_overlays()
	if is_instance_valid(_cinema_director) and _cinema_director.has_method("clear_transient_overlays"):
		_cinema_director.call("clear_transient_overlays", false)
	if is_instance_valid(_hotspot_layer) and _hotspot_layer.has_method("hide_card"):
		_hotspot_layer.call("hide_card")
	if is_instance_valid(_hotspot_layer):
		_hotspot_layer.visible = false
	if is_instance_valid(_top_banner_stack):
		_top_banner_stack.visible = false
	_last_cg_id = clean
	_cg_rect.texture = tex
	_cg_visible = true
	_cg_overlay.visible = true
	_cg_overlay.modulate.a = 1.0
	_cg_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_set_auto_mode(false)
	_set_skip_mode(false)
	if motion and DisplayServer.get_name() != "headless" and is_inside_tree() and is_instance_valid(_cg_bg):
		_cg_bg.modulate.a = 0.0
		_cg_rect.modulate.a = 0.0
		if is_instance_valid(_cg_hint_wrap):
			_cg_hint_wrap.modulate.a = 0.0
		_cg_tween = create_tween().bind_node(_cg_overlay)
		_cg_tween.tween_property(_cg_bg, "modulate:a", 1.0, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_cg_tween.set_parallel(true)
		_cg_tween.tween_property(_cg_rect, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_SINE)
		if is_instance_valid(_cg_hint_wrap):
			_cg_tween.tween_property(_cg_hint_wrap, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_SINE)
		_cg_tween.set_parallel(false)
		_cg_tween.tween_callback(_on_cg_shown.bind(gen))
	else:
		if is_instance_valid(_cg_bg):
			_cg_bg.modulate.a = 1.0
		_cg_rect.modulate.a = 1.0
		if is_instance_valid(_cg_hint_wrap):
			_cg_hint_wrap.modulate.a = 1.0


func _on_cg_shown(gen: int) -> void:
	if gen != _cg_gen:
		return
	if is_instance_valid(_cg_overlay):
		_cg_overlay.modulate.a = 1.0
	if is_instance_valid(_cg_bg):
		_cg_bg.modulate.a = 1.0
	if is_instance_valid(_cg_rect):
		_cg_rect.modulate.a = 1.0
	if is_instance_valid(_cg_hint_wrap):
		_cg_hint_wrap.modulate.a = 1.0


func hide_cg(motion: bool = true, sync_visibility: bool = true) -> void:
	_ensure_built()
	if not _cg_visible and not _cg_overlay.visible:
		return
	_kill_cg_tween()
	var gen := _cg_gen
	_cg_visible = false
	_last_cg_id = ""
	_cg_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if motion and DisplayServer.get_name() != "headless" and is_inside_tree() and is_instance_valid(_cg_bg):
		_cg_tween = create_tween().bind_node(_cg_overlay)
		_cg_tween.set_parallel(true)
		_cg_tween.tween_property(_cg_rect, "modulate:a", 0.0, 0.10).set_trans(Tween.TRANS_SINE)
		if is_instance_valid(_cg_hint_wrap):
			_cg_tween.tween_property(_cg_hint_wrap, "modulate:a", 0.0, 0.10).set_trans(Tween.TRANS_SINE)
		_cg_tween.set_parallel(false)
		_cg_tween.tween_property(_cg_bg, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_SINE)
		_cg_tween.tween_callback(_on_cg_hidden.bind(gen))
	else:
		_cg_overlay.visible = false
		_cg_rect.texture = null
		_cg_overlay.modulate.a = 1.0
		if is_instance_valid(_cg_bg):
			_cg_bg.modulate.a = 1.0
		_cg_rect.modulate.a = 1.0
		if is_instance_valid(_cg_hint_wrap):
			_cg_hint_wrap.modulate.a = 1.0
	if sync_visibility:
		_sync_overlay_visibility(false)


func _on_cg_hidden(gen: int) -> void:
	if gen != _cg_gen or _cg_visible:
		return
	if is_instance_valid(_cg_overlay):
		_cg_overlay.visible = false
		_cg_overlay.modulate.a = 1.0
	if is_instance_valid(_cg_bg):
		_cg_bg.modulate.a = 1.0
	if is_instance_valid(_cg_rect):
		_cg_rect.texture = null
		_cg_rect.modulate.a = 1.0
	if is_instance_valid(_cg_hint_wrap):
		_cg_hint_wrap.modulate.a = 1.0


func play_fade_black(motion: bool = true) -> void:
	_ensure_built()
	_transition.fade_black(motion)


func get_choice_buttons() -> Array[Button]:
	_ensure_built()
	return _choice_list.get_choice_buttons()


func refresh_dialogue_style() -> void:
	if not _built or _ui == null:
		return
	var font_sz := int(_ui.call("_reading_size")) if _ui.has_method("_reading_size") else 28
	var opacity := _read_dialog_opacity()
	_dialogue_box.set_font_size(font_sz)
	_dialogue_box.set_opacity(opacity)


func refresh(animate_roll: bool = false) -> void:
	_ensure_built()
	if _ui == null:
		return
	var session_var: Variant = _ui.get("_session")
	if not session_var is StorySession:
		return
	var session := session_var as StorySession
	var story: Dictionary = session.story if session.story is Dictionary else {}
	var scene: Dictionary = session.current()
	var motion := UiThemeBuilder.motion_enabled(_ui)
	var fx_tier := UiThemeBuilder.fx_quality(_ui)

	var scene_sig := "%s|%d|%s|%s|%s" % [
		session.scene_id,
		session.history.size(),
		str(session.last_result.get("roll", "")),
		str(session.last_repeat_text),
		"combat" if session.in_combat() else ("pending" if bool(session.pending_options().get("active", false)) else "normal"),
	]
	var is_new_beat := scene_sig != _last_scene_sig
	var scene_changed := session.scene_id != _last_scene_id
	var story_id := str(story.get("id", ""))
	var story_changed := (not _last_story_id.is_empty()) and story_id != _last_story_id
	_last_scene_sig = scene_sig
	_last_scene_id = session.scene_id
	_last_story_id = story_id

	if scene_changed:
		var keep_dice_for_new_roll := animate_roll and (not story_changed) and (not session.last_result.is_empty())
		_teardown_transient_scene_overlays(not keep_dice_for_new_roll)

	_hud.refresh(session)
	_refresh_art_stage(story, scene, session, motion, fx_tier, is_new_beat, scene_changed)

	if is_new_beat:
		_refresh_dialogue(story, scene, session, motion, scene_changed)
		if has_active_intertitle():
			_skip_fx_title_card()
	else:
		refresh_dialogue_style()

	_refresh_status_strip(session, scene)
	_refresh_hotspots(session)
	_refresh_onboarding_hint(scene)
	_refresh_dice(session, animate_roll, motion)
	_refresh_action_area(session, scene, motion)
	_update_layout()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	resized.connect(_update_layout)

	# Layer 0: Full-screen background stage
	_bg_stage = Control.new()
	_bg_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_stage.clip_contents = true
	_bg_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_stage)

	_art_rect = TextureRect.new()
	_art_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_parallax_mat = ShaderMaterial.new()
	_parallax_mat.shader = PARALLAX_25D_SHADER
	_parallax_mat.set_shader_parameter("active", 1.0)
	_parallax_mat.set_shader_parameter("quality_level", 2.0)
	_art_rect.material = _parallax_mat
	_bg_stage.add_child(_art_rect)

	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = RAIN_GLASS_SHADER
	_rain_mat.set_shader_parameter("intensity", 0.65)
	_rain_mat.set_shader_parameter("speed", 1.0)
	_rain_glass = ColorRect.new()
	_rain_glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rain_glass.material = _rain_mat
	_rain_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain_glass.visible = false
	_bg_stage.add_child(_rain_glass)

	_vignette_rect = TextureRect.new()
	_vignette_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette_rect.texture = _build_vignette_texture()
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_stage.add_child(_vignette_rect)

	_transition = UiTransition.new()
	_bg_stage.add_child(_transition)

	# Layer 1: Desktop wings + centered 9:16 column (full-width on portrait)
	var theater_row := HBoxContainer.new()
	theater_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theater_row.add_theme_constant_override("separation", 0)
	theater_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(theater_row)

	var wing_style := UiThemeBuilder.flat_box(Color("#04030770"), Color.TRANSPARENT, 0, 0, 0, 0)
	_left_wing = PanelContainer.new()
	_left_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_wing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_wing.add_theme_stylebox_override("panel", wing_style)
	theater_row.add_child(_left_wing)

	_column_frame = PanelContainer.new()
	_column_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0))
	theater_row.add_child(_column_frame)

	_right_wing = PanelContainer.new()
	_right_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_wing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_wing.add_theme_stylebox_override("panel", wing_style)
	theater_row.add_child(_right_wing)

	_stage_root = Control.new()
	_stage_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_root.clip_contents = true
	_stage_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column_frame.add_child(_stage_root)

	# Feathered character sprites stand behind HUD/Dialogue/Choices
	_sprite_stage = SpriteStage.new()
	_stage_root.add_child(_sprite_stage)

	# Full-stage 1040x1388 Mythos Monster Live2D controller (guarded dynamic load!)
	if ResourceLoader.exists("res://scripts/ui/monster_stage.gd"):
		var ms_script := load("res://scripts/ui/monster_stage.gd")
		if ms_script != null and ms_script.can_instantiate():
			_monster_stage = ms_script.new() as Control
			_monster_stage.visible = false
			_stage_root.add_child(_monster_stage)

	# Tap anywhere on open stage to advance/skip dialogue
	_stage_tap_catcher = Control.new()
	_stage_tap_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_tap_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage_tap_catcher.gui_input.connect(_on_stage_gui_input)
	_stage_root.add_child(_stage_tap_catcher)

	# Interactive Phase 3 Scene Investigation Hotspots (mouse_filter=PASS above tap catcher, strictly BELOW _ui_column!)
	_hotspot_layer = HotspotLayerScript.new() as Control
	if is_instance_valid(_hotspot_layer):
		_hotspot_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_hotspot_layer.visible = false
		if _hotspot_layer.has_signal("hotspot_inspected"):
			_hotspot_layer.connect("hotspot_inspected", _on_hotspot_inspected)
		_stage_root.add_child(_hotspot_layer)

	# Arthouse CinemaDirector (z_index=0 so color-gel & match-cut affect ONLY stage art/sprites,
	# while its IntertitleCard sits at z_index=18 above UI/CG/cut-in and below modals!)
	if ResourceLoader.exists("res://scripts/ui/cinema_director.gd"):
		var cd_script := load("res://scripts/ui/cinema_director.gd")
		if cd_script != null and cd_script.can_instantiate():
			_cinema_director = cd_script.new() as Control
			if is_instance_valid(_cinema_director):
				_cinema_director.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				_cinema_director.z_index = 0
				_stage_root.add_child(_cinema_director)

	_ui_column = VBoxContainer.new()
	_ui_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_column.add_theme_constant_override("separation", 0)
	_ui_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_root.add_child(_ui_column)

	_hud = UiHud.new()
	_ui_column.add_child(_hud)

	_middle_stage = Control.new()
	_middle_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_middle_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_column.add_child(_middle_stage)

	# Unified top banner stack guarantees zero overlap between onboarding hint & status alerts.
	_top_banner_stack = VBoxContainer.new()
	_top_banner_stack.name = "TopBannerStack"
	_top_banner_stack.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_banner_stack.offset_left = 24
	_top_banner_stack.offset_right = -24
	_top_banner_stack.offset_top = 8
	_top_banner_stack.add_theme_constant_override("separation", 6)
	_top_banner_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_middle_stage.add_child(_top_banner_stack)

	# First-time onboarding tip floating as sleek tactile obsidian-brass plaque (never covers portrait chest)
	_onboarding_bar = PanelContainer.new()
	_onboarding_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if UiAaaAssets.has_plate("title_sub_plaque"):
		_onboarding_bar.add_theme_stylebox_override("panel", UiAaaAssets.plate_stylebox("title_sub_plaque", Color(1.0, 1.0, 1.0, 0.96), Vector4(28, 12, 24, 12)))
	else:
		_onboarding_bar.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#15131df0"), UiThemeBuilder.BRASS_DIM, 1, 6, 16, 12))
	_onboarding_bar.visible = false
	_onboarding_bar.gui_input.connect(_on_onboarding_gui_input)
	_top_banner_stack.add_child(_onboarding_bar)

	var onb_row := HBoxContainer.new()
	onb_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	onb_row.add_theme_constant_override("separation", 12)
	onb_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_onboarding_bar.add_child(onb_row)

	_onboarding_label = Label.new()
	_onboarding_label.text = "轻触屏幕推进对话 · 快进只跳过已读 · 右上角菜单可看线索与行囊"
	_onboarding_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_onboarding_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_onboarding_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_onboarding_label.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_onboarding_label.add_theme_font_size_override("font_size", 22)
	_onboarding_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	onb_row.add_child(_onboarding_label)

	_onb_btn = UiThemeBuilder.make_secondary_btn("知道了")
	_onb_btn.custom_minimum_size = Vector2(124.0, float(UiThemeBuilder.TOUCH_TARGET_MIN))
	_onb_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_onb_btn.add_theme_font_size_override("font_size", 20)
	_onb_btn.pressed.connect(_dismiss_onboarding_hint)
	onb_row.add_child(_onb_btn)

	_status_strip = VBoxContainer.new()
	_status_strip.name = "StatusStrip"
	_status_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_strip.add_theme_constant_override("separation", 4)
	_status_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_banner_stack.add_child(_status_strip)

	# Lower-anchored choices overlay (leaves standing VTuber faces, eyes & upper bust completely unobstructed!)
	_choice_overlay = PanelContainer.new()
	_choice_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_choice_overlay.add_theme_stylebox_override("panel", _build_choice_scrim_style())
	_choice_overlay.visible = false
	_middle_stage.add_child(_choice_overlay)

	var choice_stack := VBoxContainer.new()
	choice_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	choice_stack.alignment = BoxContainer.ALIGNMENT_END
	choice_stack.add_theme_constant_override("separation", UiThemeBuilder.GRID_XS)
	_choice_overlay.add_child(choice_stack)

	var choice_top_open := Control.new()
	choice_top_open.size_flags_vertical = Control.SIZE_EXPAND_FILL
	choice_top_open.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice_stack.add_child(choice_top_open)

	_choice_scroll = SmoothScroll.new()
	_choice_scroll.clip_contents = true
	_choice_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_scroll.size_flags_vertical = Control.SIZE_SHRINK_END
	_choice_scroll.custom_minimum_size.y = 148.0
	var vbar := _choice_scroll.get_v_scroll_bar()
	if vbar != null:
		vbar.custom_minimum_size.x = 4.0
		vbar.add_theme_stylebox_override("scroll", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 2, 0, 0))
		vbar.add_theme_stylebox_override("grabber", UiThemeBuilder.flat_box(Color(0.784, 0.647, 0.400, 0.38), Color.TRANSPARENT, 0, 2, 0, 0))
		vbar.add_theme_stylebox_override("grabber_highlight", UiThemeBuilder.flat_box(Color(0.886, 0.776, 0.549, 0.62), Color.TRANSPARENT, 0, 2, 0, 0))
		vbar.add_theme_stylebox_override("grabber_pressed", UiThemeBuilder.flat_box(UiThemeBuilder.CRIMSON_BRIGHT, Color.TRANSPARENT, 0, 2, 0, 0))
	choice_stack.add_child(_choice_scroll)

	var choice_pad := MarginContainer.new()
	choice_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_pad.add_theme_constant_override("margin_left", 6)
	choice_pad.add_theme_constant_override("margin_right", 10)
	choice_pad.add_theme_constant_override("margin_top", 8)
	choice_pad.add_theme_constant_override("margin_bottom", 8)
	_choice_scroll.add_child(choice_pad)

	_choice_center = VBoxContainer.new()
	_choice_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_center.alignment = BoxContainer.ALIGNMENT_END
	_choice_center.add_theme_constant_override("separation", UiThemeBuilder.GRID_XS)
	choice_pad.add_child(_choice_center)

	_choice_list = UiChoiceList.new()
	_choice_center.add_child(_choice_list)

	# Ergonomic thumb-zone NPC action ribbon pinned directly below choices (never clipped by scroll!)
	_npc_action_bar = HFlowContainer.new()
	_npc_action_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_npc_action_bar.alignment = FlowContainer.ALIGNMENT_CENTER
	_npc_action_bar.add_theme_constant_override("h_separation", UiThemeBuilder.GRID_XS)
	_npc_action_bar.add_theme_constant_override("v_separation", UiThemeBuilder.GRID_XS)
	_npc_action_bar.visible = false
	choice_stack.add_child(_npc_action_bar)

	# Centered pending/dice/combat/ending overlay (cached panel StyleBoxes to avoid per-refresh rebuilds)
	_action_panel_style_combat = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0)
	_action_panel_style_modal = StyleBoxFlat.new()
	_action_panel_style_modal.bg_color = Color(0.051, 0.047, 0.071, 0.72)
	_action_panel_style_modal.content_margin_left = 24.0
	_action_panel_style_modal.content_margin_right = 24.0
	_action_panel_style_modal.content_margin_top = 16.0
	_action_panel_style_modal.content_margin_bottom = float(UiThemeBuilder.SAFE_BOTTOM_MIN)

	_action_overlay = PanelContainer.new()
	_action_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_action_overlay.add_theme_stylebox_override("panel", _action_panel_style_modal)
	_action_overlay.visible = false
	_middle_stage.add_child(_action_overlay)

	_action_scroll = SmoothScroll.new()
	_action_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_action_overlay.add_child(_action_scroll)

	_action_col = VBoxContainer.new()
	_action_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_action_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_col.add_theme_constant_override("separation", 10)
	_action_scroll.add_child(_action_col)

	# Standalone top-level DiceTheatreOverlay (z=16, never reparented, never hidden by _choice_overlay).
	_dice_theatre_overlay = Control.new()
	_dice_theatre_overlay.name = "DiceTheatreOverlay"
	_dice_theatre_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dice_theatre_overlay.z_index = 16
	_dice_theatre_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dice_theatre_overlay.visible = false
	_dice_theatre_overlay.gui_input.connect(_on_dice_overlay_gui_input)
	add_child(_dice_theatre_overlay)

	_dice_scrim = ColorRect.new()
	_dice_scrim.name = "DiceTheatreScrim"
	_dice_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dice_scrim.color = Color(0.051, 0.047, 0.078, 0.64)
	_dice_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dice_scrim.visible = false
	_dice_theatre_overlay.add_child(_dice_scrim)

	var dice_margin := MarginContainer.new()
	dice_margin.name = "DiceTheatreMargin"
	dice_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dice_margin.add_theme_constant_override("margin_left", 24)
	dice_margin.add_theme_constant_override("margin_right", 24)
	dice_margin.add_theme_constant_override("margin_top", 16)
	dice_margin.add_theme_constant_override("margin_bottom", 16)
	dice_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dice_theatre_overlay.add_child(dice_margin)

	var dice_center := CenterContainer.new()
	dice_center.name = "DiceTheatreCenter"
	dice_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dice_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dice_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dice_margin.add_child(dice_center)

	_dice_slot = VBoxContainer.new()
	_dice_slot.name = "DiceTheatreSlot"
	_dice_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	_dice_slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dice_slot.custom_minimum_size.x = 560.0
	_dice_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dice_center.add_child(_dice_slot)

	_dice_panel = DicePanel.new()
	_dice_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dice_panel.visible = false
	_dice_panel.visibility_changed.connect(_sync_dice_scrim)
	_dice_slot.add_child(_dice_panel)

	_pending_panel = PanelContainer.new()
	_pending_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiAaaAssets.attach_folio_frame(_pending_panel, false, false, Vector4(36, 36, 36, 36))
	_pending_panel.visible = false
	_action_col.add_child(_pending_panel)

	_ending_panel = PanelContainer.new()
	_ending_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiAaaAssets.attach_folio_frame(_ending_panel, false, false, Vector4(36, 36, 36, 36))
	_ending_panel.visible = false
	_action_col.add_child(_ending_panel)

	_combat_view = UiCombatView.new()
	_combat_view.visible = false
	_action_col.add_child(_combat_view)

	_quick_menu = UiQuickMenu.new()
	_quick_menu.action_triggered.connect(_on_quick_action)
	_ui_column.add_child(_quick_menu)

	_dialogue_box = UiDialogueBox.new()
	_dialogue_box.finished.connect(_on_dialogue_finished)
	_dialogue_box.page_changed.connect(_on_dialogue_page_changed)
	_ui_column.add_child(_dialogue_box)

	# Layer 2: Full-screen CG overlay
	_cg_overlay = Control.new()
	_cg_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cg_overlay.z_index = 5
	_cg_overlay.visible = false
	_cg_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_overlay.gui_input.connect(_on_cg_gui_input)
	add_child(_cg_overlay)

	_cg_bg = ColorRect.new()
	_cg_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cg_bg.color = Color("#040307")
	_cg_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_overlay.add_child(_cg_bg)

	_cg_rect = TextureRect.new()
	_cg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_overlay.add_child(_cg_rect)

	_cg_hint_wrap = MarginContainer.new()
	_cg_hint_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_cg_hint_wrap.offset_top = -104
	_cg_hint_wrap.add_theme_constant_override("margin_bottom", UiThemeBuilder.SAFE_BOTTOM_MIN)
	_cg_hint_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_overlay.add_child(_cg_hint_wrap)

	var cg_hint_center := CenterContainer.new()
	cg_hint_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_hint_wrap.add_child(cg_hint_center)

	var cg_plate := PanelContainer.new()
	if UiAaaAssets.has_plate("title_sub_plaque"):
		cg_plate.add_theme_stylebox_override("panel", UiAaaAssets.plate_stylebox("title_sub_plaque", Color(1.0, 1.0, 1.0, 0.88), Vector4(28, 10, 28, 10)))
	else:
		cg_plate.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0d0c12cc"), UiThemeBuilder.BRASS_DIM, 1, 6, 20, 10))
	cg_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cg_hint_center.add_child(cg_plate)

	var cg_caption := Label.new()
	cg_caption.text = "点击画面继续"
	cg_caption.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	cg_caption.add_theme_font_size_override("font_size", 22)
	cg_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cg_plate.add_child(cg_caption)

	# Layer 3: Hide-UI tap catcher
	_hide_catcher = Control.new()
	_hide_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hide_catcher.visible = false
	_hide_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hide_catcher.gui_input.connect(_on_hide_catcher_input)
	add_child(_hide_catcher)

	# Auto & Skip timers
	_auto_timer = Timer.new()
	_auto_timer.one_shot = true
	_auto_timer.timeout.connect(_on_auto_timeout)
	add_child(_auto_timer)

	_skip_timer = Timer.new()
	_skip_timer.one_shot = true
	_skip_timer.timeout.connect(_on_skip_timeout)
	add_child(_skip_timer)

	_update_layout()


func _update_layout() -> void:
	if not _built:
		return
	var view_size := _get_view_size()
	var desktop := view_size.x > view_size.y and view_size.x > 760.0
	_left_wing.visible = desktop
	_right_wing.visible = desktop

	var col_w := view_size.x
	if desktop:
		col_w = clampf(view_size.y * (720.0 / 1280.0), 540.0, 620.0)
		col_w = minf(col_w, maxf(320.0, view_size.x - 32.0))
		_column_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_column_frame.custom_minimum_size.x = col_w
	else:
		_column_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_column_frame.custom_minimum_size.x = 0.0

	var insets := UiThemeBuilder.safe_insets(self, float(UiThemeBuilder.SAFE_BOTTOM_MIN), 24.0)
	var side_m := clampf(roundf(col_w * 0.044), 24.0, float(UiThemeBuilder.SAFE_OUTER_X))
	side_m = maxf(side_m, maxf(float(insets["left"]), float(insets["right"])))
	var safe_bottom := maxf(float(UiThemeBuilder.SAFE_BOTTOM_MIN), float(insets["bottom"]))

	if is_instance_valid(_choice_overlay):
		var c_sb := _choice_overlay.get_theme_stylebox("panel")
		if c_sb is StyleBoxTexture:
			c_sb.content_margin_left = side_m
			c_sb.content_margin_right = side_m
			c_sb.content_margin_bottom = float(UiThemeBuilder.GRID_XS)
	if is_instance_valid(_top_banner_stack):
		if not is_equal_approx(_top_banner_stack.offset_left, side_m):
			_top_banner_stack.offset_left = side_m
		if not is_equal_approx(_top_banner_stack.offset_right, -side_m):
			_top_banner_stack.offset_right = -side_m
	if is_instance_valid(_cg_hint_wrap):
		_cg_hint_wrap.add_theme_constant_override("margin_bottom", int(roundf(safe_bottom)))
		_cg_hint_wrap.offset_top = -(safe_bottom + 72.0)

	var dlg_h := clampf(view_size.y * 0.285, 210.0, 260.0) if desktop else clampf(view_size.y * 0.255, 276.0, 340.0)
	var in_choice_sheet := is_instance_valid(_choice_overlay) and _choice_overlay.visible
	var in_combat_arena := false
	if _ui != null and _ui.get("_session") is StorySession:
		var s_cur := _ui.get("_session") as StorySession
		in_combat_arena = s_cur.has_method("in_combat") and bool(s_cur.call("in_combat"))
	if in_combat_arena:
		_dialogue_box.visible = false
		_quick_menu.visible = false
		_last_compact_mode = -1
	else:
		_dialogue_box.visible = true
		# Hide the 7-icon QuickMenu strip whenever choices are displayed (kills 4-layer pileup!)
		_quick_menu.visible = not in_choice_sheet
		var compact_flag := 1 if in_choice_sheet else 0
		if compact_flag != _last_compact_mode:
			_last_compact_mode = compact_flag
			_dialogue_box.set_compact_mode(in_choice_sheet)
		var target_dlg_h := 164.0 if in_choice_sheet else dlg_h
		if not is_equal_approx(_dialogue_box.custom_minimum_size.y, target_dlg_h):
			_dialogue_box.custom_minimum_size.y = target_dlg_h
	_quick_menu.refresh_layout()

	# Keep ENTIRE upper 54% unobstructed during choice mode!
	# Clamp _choice_scroll height strictly above _npc_action_bar with clean bottom clipping (zero peeking!).
	if is_instance_valid(_choice_scroll):
		var npc_h := 84.0 if (is_instance_valid(_npc_action_bar) and _npc_action_bar.visible) else 0.0
		var qm_h := _quick_menu.custom_minimum_size.y if _quick_menu.visible else 0.0
		var sheet_cap := maxf(160.0, view_size.y * 0.45 - 164.0 - qm_h - npc_h)
		var target_choice_h := clampf(sheet_cap, 152.0, view_size.y * 0.36)
		if absf(_choice_scroll.custom_minimum_size.y - target_choice_h) > 0.5:
			_choice_scroll.custom_minimum_size.y = target_choice_h

	# Position SpriteStage cleanly across upper open stage (MonsterStage strictly BELOW winged Boss HP bar during combat!)
	# Clamp _hud height so unwrapped autowrap labels can NEVER push MonsterStage off-screen.
	var measured_hud := maxf(_hud.size.y, _hud.get_combined_minimum_size().y)
	var hud_h := clampf(measured_hud, 84.0 if desktop else 108.0, 148.0 if desktop else 176.0)
	var qm_vis_h := _quick_menu.custom_minimum_size.y if _quick_menu.visible else 0.0
	var bottom_offset := (0.0 if in_combat_arena else (_dialogue_box.custom_minimum_size.y + qm_vis_h))
	var next_sprite_rect := Rect2()
	var next_monster_rect := Rect2()
	if in_combat_arena:
		var boss_h := 0.0
		if is_instance_valid(_combat_view) and _combat_view.has_method("boss_header_height"):
			boss_h = float(_combat_view.call("boss_header_height"))
		var safe_boss_h := clampf(boss_h, 118.0 if desktop else 156.0, 212.0)
		var monster_top := hud_h + safe_boss_h + float(UiThemeBuilder.GRID_SM)
		var monster_h := maxf(280.0, view_size.y * 0.62 - monster_top)
		next_sprite_rect = Rect2(0.0, hud_h, col_w, maxf(280.0, view_size.y * 0.56 - hud_h))
		next_monster_rect = Rect2(0.0, monster_top, col_w, monster_h)
	else:
		next_sprite_rect = Rect2(0.0, hud_h, col_w, maxf(260.0, view_size.y - hud_h - bottom_offset + 28.0))
		next_monster_rect = next_sprite_rect
	if not _last_sprite_rect.is_equal_approx(next_sprite_rect):
		_last_sprite_rect = next_sprite_rect
		_sprite_stage.position = next_sprite_rect.position
		_sprite_stage.size = next_sprite_rect.size
	if is_instance_valid(_monster_stage) and not _last_monster_rect.is_equal_approx(next_monster_rect):
		_last_monster_rect = next_monster_rect
		_monster_stage.position = next_monster_rect.position
		_monster_stage.size = next_monster_rect.size

	if is_instance_valid(_dice_slot):
		var target_dice_w := clampf(col_w - side_m * 2.0, 320.0, minf(640.0, view_size.x - side_m * 2.0))
		if not is_equal_approx(_dice_slot.custom_minimum_size.x, target_dice_w):
			_dice_slot.custom_minimum_size.x = target_dice_w
	if is_instance_valid(_art_rect):
		_art_rect.pivot_offset = view_size * 0.5
	if is_instance_valid(_onboarding_label):
		_onboarding_label.add_theme_font_size_override("font_size", 18 if desktop else 19)
	if is_instance_valid(_onb_btn):
		_onb_btn.custom_minimum_size.y = 48.0 if desktop else float(UiThemeBuilder.TOUCH_TARGET_MIN)


func _refresh_art_stage(story: Dictionary, scene: Dictionary, session: StorySession, motion: bool, fx_tier: String, is_new_beat: bool, scene_changed: bool) -> void:
	var art_key := VisualSettings.art_key(story, scene)
	# Preserve previous scene texture BEFORE overwriting _art_rect.texture so match-cut blends A -> B!
	var prev_art_tex: Texture2D = _art_rect.texture if is_instance_valid(_art_rect) else null
	if _ui.has_method("_texture"):
		_art_rect.texture = _ui.call("_texture", art_key) as Texture2D

	var art_changed := art_key != _last_art_key
	_last_art_key = art_key

	if art_changed:
		var use_eclipse := session.in_combat() or str(scene.get("mood", "")) == "danger"
		if use_eclipse and _transition.has_method("play_eclipse_reveal"):
			_transition.call("play_eclipse_reveal", motion, fx_tier, 0.48)
		else:
			_transition.play_reveal(motion, fx_tier, 0.42)
		_start_ken_burns(motion, fx_tier)

	# Sync Pass-1 2.5D depth parallax shader + optional packed depth map (art/maps/<id>_dn.png)
	if _parallax_mat != null and is_instance_valid(_art_rect):
		var use_parallax := motion and fx_tier != "low" and DisplayServer.get_name() != "headless"
		_art_rect.material = _parallax_mat if use_parallax else null
		if use_parallax:
			_parallax_mat.set_shader_parameter("quality_level", 2.0 if fx_tier == "high" else 1.0)
			_parallax_mat.set_shader_parameter("active", 1.0)
			if art_changed:
				var map_path := "res://art/maps/%s_dn.png" % art_key
				if ResourceLoader.exists(map_path):
					var map_tex := load(map_path) as Texture2D
					_parallax_mat.set_shader_parameter("aux_map", map_tex)
					_parallax_mat.set_shader_parameter("has_aux_map", 1.0 if map_tex != null else 0.0)
				else:
					_parallax_mat.set_shader_parameter("has_aux_map", 0.0)

	if not session.in_combat():
		if _sprite_stage.has_method("hide_monster"):
			_sprite_stage.call("hide_monster", motion)
		if is_instance_valid(_monster_stage) and _monster_stage.visible and _monster_stage.has_method("clear_monster"):
			_monster_stage.call("clear_monster")

	# Attribute-driven reactive appearance, sanity/wound/light/occult sync (#196)
	_sync_reactive_appearance(session)

	# CinemaDirector explicit per-scene cues ONLY (leaves artwork 100% pure RGB when cue absent!)
	if is_instance_valid(_cinema_director):
		_cinema_director.set("motion_enabled", motion)
		var cue_var: Variant = scene.get("cinema_cue", {})
		if cue_var is Dictionary and not (cue_var as Dictionary).is_empty():
			var cue_d := cue_var as Dictionary
			if is_new_beat:
				if session.in_combat():
					# Never cover the Combat Arena with an intertitle or match-cut; allow color gel only.
					if _cinema_director.has_method("clear_transient_overlays"):
						_cinema_director.call("clear_transient_overlays", false)
					if _cinema_director.has_method("set_color_gel"):
						if cue_d.has("color_gel"):
							_cinema_director.call("set_color_gel", str(cue_d.get("color_gel", "none")), float(cue_d.get("gel_strength", 0.38)))
						else:
							_cinema_director.call("set_color_gel", "none", 0.0, 0.2)
				elif _cinema_director.has_method("apply_scene_cue"):
					if not str(cue_d.get("intertitle", "")).strip_edges().is_empty():
						_skip_fx_title_card()
						_dismiss_psych_cutin()
					_cinema_director.call("apply_scene_cue", cue_d, prev_art_tex)
		else:
			if scene_changed and _cinema_director.has_method("clear_transient_overlays"):
				_cinema_director.call("clear_transient_overlays", false)
			if _cinema_director.has_method("set_color_gel"):
				_cinema_director.call("set_color_gel", "none", 0.0, 0.2)

	# Rain glass shader ONLY on echo_ scenes or rain mood/weather when FX >= medium
	var use_rain_glass := motion and fx_tier != "low" and (art_key.begins_with("echo_") or art_key in ["glass_courtyard", "epilogue_hall"] or str(scene.get("mood", "")) == "rain")
	_rain_glass.visible = use_rain_glass

	# Low SAN / Low HP crisis heartbeat zoom
	var is_ending := not str(scene.get("ending", "")).strip_edges().is_empty()
	var hp_ratio := float(session.hp) / float(maxi(1, session.max_hp))
	var san_ratio := float(session.sanity) / 100.0
	var in_crisis := not is_ending and (hp_ratio <= 0.30 or san_ratio <= 0.30)
	_sync_heartbeat_zoom(in_crisis and motion and fx_tier != "low")

	# Unlock scene-level CG field (e.g. thirteenth_bell endings) without blocking UI
	var scene_cg := str(scene.get("cg", "")).strip_edges()
	if is_new_beat and not scene_cg.is_empty() and _ui.has_method("_unlock_cg"):
		_ui.call("_unlock_cg", scene_cg)

	if scene_changed and is_new_beat:
		var pages := StageDirector.parse_pages(str(scene.get("text", "")), 120)
		var first_cmds: Array = pages[0].get("commands", []) if not pages.is_empty() else []
		if not StageDirector.page_has_sprite_directive(first_cmds):
			if is_instance_valid(_sprite_stage) and _sprite_stage.has_method("set_choice_mode"):
				_sprite_stage.call("set_choice_mode", false)
			if _sprite_stage.has_method("clear_immediate"):
				_sprite_stage.clear_immediate()
			if is_instance_valid(_monster_stage) and _monster_stage.has_method("clear_monster"):
				_monster_stage.call("clear_monster")
			var spk := str(scene.get("speaker", "")).strip_edges()
			var spk_id := _sprite_stage.resolve_speaker_id(spk, story, session)
			if not spk_id.is_empty() and scene_cg.is_empty():
				_sprite_stage.show_character(spk_id, "center", motion)

	var speaker := str(scene.get("speaker", "")).strip_edges()
	_sprite_stage.set_speaker(speaker, story, session, motion)
	if _sprite_stage.has_method("set_quality"):
		_sprite_stage.call("set_quality", fx_tier)
	if _sprite_stage.has_method("set_mood_rim"):
		_sprite_stage.call("set_mood_rim", "danger" if session.in_combat() else str(scene.get("mood", "calm")))
	elif _sprite_stage.has_method("set_rim_color"):
		_sprite_stage.call("set_rim_color", _scene_rim_color(scene, session))


func _refresh_dialogue(story: Dictionary, scene: Dictionary, session: StorySession, motion: bool, _scene_changed: bool) -> void:
	var prose := ""
	if session.has_method("scene_text"):
		prose = str(session.call("scene_text"))
	else:
		prose = str(scene.get("text", ""))
	if bool(scene.get("personalize", false)):
		prose = prose.replace("{{name}}", str(session.investigator.get("name", ""))).replace("{{role}}", str(session.investigator.get("role", "")))

	var typewriter := true
	var font_size := 28
	var text_speed := 1
	var cfg: Variant = _ui.get("_config")
	if cfg is ConfigFile:
		var cf := cfg as ConfigFile
		typewriter = bool(cf.get_value("accessibility", "typewriter", true))
		text_speed = int(cf.get_value("accessibility", "text_speed", 1))
	if _ui.has_method("_reading_size"):
		font_size = int(_ui.call("_reading_size"))

	var speaker := str(scene.get("speaker", "")).strip_edges()
	if speaker.is_empty():
		speaker = str(scene.get("ending", "")).strip_edges()

	var clean_prose := StageDirector.strip_commands(prose)
	if _ui != null and _ui.has_method("_record_backlog") and not clean_prose.is_empty():
		var clk := session.clock_text() if session.clock_enabled() else ""
		_ui.call("_record_backlog", speaker, clean_prose, str(scene.get("title", "")), clk)

	_awaiting_dialogue = true
	_dialogue_box.display(prose, speaker, typewriter, font_size, motion, text_speed, _read_dialog_opacity(), scene)
	var scene_vo := str(scene.get("vo", "")).strip_edges()
	if not scene_vo.is_empty() and _dialogue_box._vo_id.is_empty():
		set_current_vo(scene_vo)
		if DisplayServer.get_name() != "headless" and _ui != null:
			var voice_on := true
			if _ui.get("_config") is ConfigFile:
				voice_on = bool((_ui.get("_config") as ConfigFile).get_value("audio", "voice_enabled", true))
			var audio: Variant = _ui.get("_audio")
			if voice_on and audio is Object and (audio as Object).has_method("play_vo"):
				(audio as Object).call("play_vo", scene_vo)
	if _dialogue_box.is_finished():
		_awaiting_dialogue = false


func _on_dialogue_page_changed(page: int, _total: int, commands: Array, instant: bool = false) -> void:
	if _ui == null:
		return
	var session_var: Variant = _ui.get("_session")
	if not session_var is StorySession:
		return
	var session := session_var as StorySession
	var scene := session.current()
	var story: Dictionary = session.story if session.story is Dictionary else {}
	StageDirector.execute_commands(commands, _ui, self, _sprite_stage, scene, instant)
	# Auto-discover per-page neural VO assets (audio/vo/<case_id>/<scene_id>_p<n>.ogg) if no explicit [[vo:...]] ran.
	if is_instance_valid(_dialogue_box) and _dialogue_box._vo_id.is_empty():
		var sid := str(story.get("id", "")).strip_edges()
		if not sid.is_empty() and not session.scene_id.is_empty():
			var auto_vo := "%s/%s_p%d" % [sid, session.scene_id, maxi(0, page - 1)]
			var vo_path := "res://audio/vo/%s.ogg" % auto_vo
			if ResourceLoader.exists(vo_path):
				set_current_vo(auto_vo)
				if not instant and DisplayServer.get_name() != "headless":
					var voice_on := true
					if _ui.get("_config") is ConfigFile:
						voice_on = bool((_ui.get("_config") as ConfigFile).get_value("audio", "voice_enabled", true))
					var audio: Variant = _ui.get("_audio")
					if voice_on and audio is Object and (audio as Object).has_method("play_vo"):
						(audio as Object).call("play_vo", auto_vo)
	_sprite_stage.set_speaker(str(scene.get("speaker", "")), story, session, UiThemeBuilder.motion_enabled(_ui) and not instant)
	if not instant:
		_schedule_auto_or_skip()


func _on_dialogue_finished() -> void:
	_awaiting_dialogue = false
	_schedule_auto_or_skip()
	_sync_overlay_visibility(true)


func _schedule_auto_or_skip() -> void:
	if not is_inside_tree():
		return
	_auto_timer.stop()
	_skip_timer.stop()
	if _cg_visible:
		return
	if _skip_mode:
		if not _dialogue_box.current_page_is_read():
			_set_skip_mode(false)
			if _ui != null and is_instance_valid(_ui.get("_fx")):
				var fx: Object = _ui.get("_fx")
				if fx.has_method("toast"):
					fx.call("toast", "仅可快进已读页面", "info")
			return
		if not _dialogue_box.is_finished():
			_skip_timer.start(0.05)
			return
		# Finished all pages on this scene -> stop skip at choices/ending
		_set_skip_mode(false)
		return
	if _auto_mode and not _dialogue_box.is_finished():
		var speed_idx := 1
		var cfg: Variant = _ui.get("_config") if _ui != null else null
		if cfg is ConfigFile:
			speed_idx = clampi(int((cfg as ConfigFile).get_value("accessibility", "auto_speed", 1)), 0, 2)
		var wait_s: float = [3.2, 2.0, 1.1][speed_idx]
		_auto_timer.start(wait_s)
	elif _auto_mode and _dialogue_box.is_finished():
		_set_auto_mode(false)


func _on_auto_timeout() -> void:
	if not _auto_mode or _cg_visible or (_ui != null and is_instance_valid(_ui.get("_modal"))):
		return
	if not _dialogue_box.is_finished():
		_dialogue_box.advance_or_finish()


func _on_skip_timeout() -> void:
	if not _skip_mode or _cg_visible or (_ui != null and is_instance_valid(_ui.get("_modal"))):
		return
	if not _dialogue_box.current_page_is_read():
		_set_skip_mode(false)
		return
	if _dialogue_box._typing:
		_dialogue_box.advance_or_finish()
		_skip_timer.start(0.04)
	elif not _dialogue_box.is_finished():
		_dialogue_box.advance_or_finish()
	else:
		_set_skip_mode(false)


func _refresh_status_strip(session: StorySession, scene: Dictionary) -> void:
	var items: Array[Dictionary] = []

	if session.scene_sanity_loss > 0:
		items.append({"text": "理智动摇：理智 −%d" % session.scene_sanity_loss, "fg": UiThemeBuilder.SAN_PURPLE.lightened(0.35), "bg": Color("#1b1322e0")})

	if int(session.active_madness.get("remaining_checks", session.active_madness.get("turns_left", 0))) > 0:
		var mad_title := str(session.active_madness.get("title", "未知狂澜"))
		if mad_title != _last_madness_title:
			_last_madness_title = mad_title
			_play_madness_onset_banner(mad_title)
		items.append({
			"text": "临时疯狂 · %s（未来 %d 次检定附加惩罚骰）" % [mad_title, int(session.active_madness.get("remaining_checks", session.active_madness.get("turns_left", 0)))],
			"fg": UiThemeBuilder.CRIMSON_BRIGHT,
			"bg": Color("#220e14e0"),
		})
	else:
		_last_madness_title = ""

	var wound := session.last_wound
	if not wound.is_empty():
		var applied := int(wound.get("applied", 0))
		var blocked := int(wound.get("blocked", 0))
		var txt := "受伤：生命 −%d%s" % [applied, "（护具抵消 %d）" % blocked if blocked > 0 else ""] if applied > 0 else "护具挡住了全部伤害"
		items.append({"text": txt, "fg": UiThemeBuilder.CRIMSON_BRIGHT if applied > 0 else UiThemeBuilder.TEAL.lightened(0.4), "bg": Color("#1e1013e0")})

	if not session.history.is_empty():
		var action: Variant = session.history.back()
		if action is Dictionary:
			if action.has("deduction"):
				var detail: Variant = action["deduction"]
				var ded_title := str(detail.get("title", "")) if detail is Dictionary else str(detail)
				items.append({"text": "推论成立 · " + ded_title, "fg": UiThemeBuilder.BRASS_BRIGHT, "bg": Color("#1a1711e0")})
			var healed := int(action.get("healed", 0))
			if healed > 0:
				items.append({"text": "治疗恢复 · 生命 +%d" % healed, "fg": UiThemeBuilder.TEAL.lightened(0.45), "bg": Color("#101b1de0")})

	var ev := session.active_event
	if not ev.is_empty():
		var delta := int(ev.get("sanity_applied", 0))
		var suffix := "（理智 %+d）" % delta if delta != 0 else ""
		items.append({"text": "随机事件 · %s：%s%s" % [str(ev.get("title", "")), str(ev.get("text", "")), suffix], "fg": UiThemeBuilder.CRIMSON_BRIGHT, "bg": Color("#201014e0")})

	var clue := str(scene.get("clue", "")).strip_edges()
	if not clue.is_empty():
		items.append({"text": "获得线索 · " + clue, "fg": UiThemeBuilder.BRASS_BRIGHT, "bg": Color("#1a1610e0")})

	var ev_clue := str(ev.get("clue", "")).strip_edges()
	if not ev_clue.is_empty() and ev_clue != clue:
		items.append({"text": "获得线索 · " + ev_clue, "fg": UiThemeBuilder.BRASS_BRIGHT, "bg": Color("#1a1610e0")})

	# Special scene required_tool_tag warning (supports PackedStringArray & Array)
	if session.has_method("missing_tool_tags"):
		var missing_raw: Variant = session.call("missing_tool_tags", scene)
		var miss_names := PackedStringArray()
		if missing_raw is PackedStringArray:
			for tag: String in (missing_raw as PackedStringArray):
				miss_names.append(str(UiArmoryShop.SCENE_TAG_LABELS.get(tag, tag)))
		elif missing_raw is Array:
			for tag: Variant in (missing_raw as Array):
				var ts := str(tag)
				miss_names.append(str(UiArmoryShop.SCENE_TAG_LABELS.get(ts, ts)))
		if not miss_names.is_empty():
			items.append({"text": "环境警示 · 缺少专场工具：%s（可在补给站购置或另寻路径）" % "、".join(miss_names), "fg": Color("#f09b8e"), "bg": Color("#241014e8")})

	# Active Psychology Verification banner for current scene
	if _last_psych_scene == session.scene_id and not _last_psych_result.is_empty():
		var p_ok := bool(_last_psych_result.get("success", false))
		var p_txt := str(_last_psych_result.get("message", _last_psych_result.get("tell", _last_psych_result.get("hint", "")))).strip_edges()
		if not p_txt.is_empty():
			var p_fg := UiThemeBuilder.TEAL.lightened(0.45) if p_ok else UiThemeBuilder.BRASS_BRIGHT
			var p_bg := Color("#0f1e22ea") if p_ok else Color("#1c1412ea")
			items.append({"text": "心理学洞察 · " + p_txt, "fg": p_fg, "bg": p_bg})

	var sig_parts := PackedStringArray()
	for it: Dictionary in items:
		sig_parts.append(str(it["text"]))
	var new_sig := "\n".join(sig_parts)
	if new_sig == _last_status_sig:
		return
	_last_status_sig = new_sig
	_clear_container(_status_strip)

	# Cap visible banners to MAX_STATUS_BANNERS so stacked alerts never march into portraits/choices!
	var total := items.size()
	var show_limit := total if total <= MAX_STATUS_BANNERS else (MAX_STATUS_BANNERS - 1)
	for i in show_limit:
		var it := items[i]
		_add_status_banner(str(it["text"]), it["fg"] as Color, it["bg"] as Color)
	if total > MAX_STATUS_BANNERS:
		_add_status_banner("另有 %d 项状态变动（可在调查笔记查看）" % (total - show_limit), UiThemeBuilder.MUTED, Color("#15131de8"))


func _refresh_onboarding_hint(scene: Dictionary) -> void:
	if not is_instance_valid(_onboarding_bar) or _ui == null:
		return
	var is_ending := not str(scene.get("ending", "")).strip_edges().is_empty()
	if is_ending:
		_onboarding_bar.visible = false
		return
	var cfg: Variant = _ui.get("_config")
	var seen := false
	if cfg is ConfigFile:
		seen = bool((cfg as ConfigFile).get_value("onboarding", "onboarding_hint_seen", false))
	_onboarding_bar.visible = (not seen) and _awaiting_dialogue and (not _cg_visible) and (not _ui_hidden)


func _dismiss_onboarding_hint() -> void:
	if is_instance_valid(_onboarding_bar):
		_onboarding_bar.visible = false
	if _ui != null:
		var cfg: Variant = _ui.get("_config")
		if cfg is ConfigFile:
			(cfg as ConfigFile).set_value("onboarding", "onboarding_hint_seen", true)
		if _ui.has_method("_settings_pending"):
			_ui.call("_settings_pending", true)


func _on_onboarding_gui_input(event: InputEvent) -> void:
	var tapped := (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if tapped:
		_dismiss_onboarding_hint()
		_onboarding_bar.accept_event()


func _add_status_banner(text: String, fg: Color, bg: Color) -> void:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(bg.r, bg.g, bg.b, maxf(bg.a, 0.88))
	style.border_color = Color(fg.r, fg.g, fg.b, 0.88)
	style.border_width_left = 3
	style.border_width_bottom = 1
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	box.add_theme_stylebox_override("panel", style)
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_color", fg)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lbl)
	_status_strip.add_child(box)


func _on_dice_overlay_gui_input(event: InputEvent) -> void:
	if not is_instance_valid(_dice_panel) or not _dice_panel.visible:
		return
	var is_press := (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if not is_press:
		return
	if _dice_panel.is_rolling():
		var poly: Variant = _dice_panel.get("_poly_dice")
		if is_instance_valid(poly) and (poly as Object).has_method("skip_to_end"):
			(poly as Object).call("skip_to_end")
		accept_event()
	elif _dice_panel.has_method("is_holding") and bool(_dice_panel.call("is_holding")):
		_dice_panel.call("dismiss_now")
		accept_event()


func _refresh_dice(session: StorySession, animate_roll: bool, motion: bool) -> void:
	var res := session.last_result
	if res.is_empty():
		_active_roll_sig = ""
		_dice_panel.visible = false
		_sync_dice_scrim()
		return
	var pending := session.pending_options()
	var has_pending := bool(pending.get("active", false))
	var panel_active := is_instance_valid(_dice_panel) and _dice_panel.visible and _dice_panel.has_method("is_active") and bool(_dice_panel.call("is_active"))
	if not animate_roll and not has_pending:
		# Active-roll guard: never cut off a live roll animation or 0.55s result hold on refresh(false).
		if panel_active:
			_sync_dice_scrim()
			return
		_active_roll_sig = ""
		_dice_panel.visible = false
		_sync_dice_scrim()
		return

	var roll_sig := "%s|%d|%s|%s|%s|%s" % [
		_last_story_id,
		session.history.size(),
		str(res.get("skill", "")),
		str(res.get("roll", "")),
		str(res.get("threshold", "")),
		str(res.get("pending", false)),
	]
	var should_start := (not _dice_panel.visible) or (roll_sig != _active_roll_sig) or (animate_roll and not _dice_panel.is_rolling())
	_dice_panel.visible = true
	_sync_dice_scrim()
	if should_start:
		_roll_seq += 1
		_active_roll_sig = roll_sig
		var skill_key := str(res.get("skill", ""))
		_dice_panel.show_roll(res, UiThemeBuilder.skill_label(session, skill_key), animate_roll and motion)
	var lp_pending: Dictionary = {}
	var raw_lp: Variant = session.get("pending_luck_or_push")
	if raw_lp is Dictionary and not (raw_lp as Dictionary).is_empty():
		lp_pending = raw_lp as Dictionary
	elif bool(pending.get("active", false)):
		lp_pending = pending
	if not lp_pending.is_empty() and _dice_panel.has_method("bind_pending_luck_push") and not bool(res.get("success", true)):
		var self_id := get_instance_id()
		var sess_id := session.get_instance_id()
		var on_luck := func() -> void:
			var sv := instance_from_id(self_id) as UiSceneView
			var s := instance_from_id(sess_id) as StorySession
			if s != null:
				if s.has_method("spend_luck_to_succeed"):
					s.call("spend_luck_to_succeed")
				elif s.has_method("resolve_pending"):
					s.resolve_pending("luck")
			if sv != null:
				if sv._ui != null and sv._ui.has_method("_save"):
					sv._ui.call("_save")
				sv.refresh(false)
		var on_push := func() -> void:
			var sv := instance_from_id(self_id) as UiSceneView
			var s := instance_from_id(sess_id) as StorySession
			if s != null:
				if s.has_method("push_failed_roll"):
					s.call("push_failed_roll")
				elif s.has_method("resolve_pending"):
					s.resolve_pending("push")
			if sv != null:
				if sv._ui != null and sv._ui.has_method("_save"):
					sv._ui.call("_save")
				sv.refresh(true)
		var on_accept := func() -> void:
			var sv := instance_from_id(self_id) as UiSceneView
			var s := instance_from_id(sess_id) as StorySession
			if s != null and s.has_method("resolve_pending"):
				s.resolve_pending("accept")
			if sv != null:
				if sv._ui != null and sv._ui.has_method("_save"):
					sv._ui.call("_save")
				sv.refresh(false)
		_dice_panel.call("bind_pending_luck_push", lp_pending, on_luck, on_push, on_accept)


func _refresh_action_area(session: StorySession, scene: Dictionary, motion: bool) -> void:
	var pending := session.pending_options()
	var is_ending := not str(scene.get("ending", "")).strip_edges().is_empty()
	var in_combat := session.has_method("in_combat") and bool(session.call("in_combat"))

	if in_combat and not _was_in_combat:
		_skip_fx_title_card()
		_dismiss_psych_cutin()
		_close_stage_overlays()
		hide_cg(false, false)
		if is_instance_valid(_cinema_director) and _cinema_director.has_method("clear_transient_overlays"):
			_cinema_director.call("clear_transient_overlays", false)
		if is_instance_valid(_hotspot_layer) and _hotspot_layer.has_method("hide_card"):
			_hotspot_layer.call("hide_card")
	_was_in_combat = in_combat

	var next_mode := "pending" if bool(pending.get("active", false)) else ("ending" if is_ending else ("combat" if in_combat else "choices"))
	var mode_changed := next_mode != _last_action_mode
	_last_action_mode = next_mode

	_pending_panel.visible = false
	_ending_panel.visible = false
	_combat_view.visible = false

	if next_mode == "pending":
		_last_ending_sig = ""
		_place_dice_panel(true)
		var p_sig := "%s|%d|%d|%s|%s" % [session.scene_id, int(pending.get("luck_cost", 0)), int(pending.get("luck", session.luck)), str(pending.get("can_luck", false)), str(pending.get("can_push", false))]
		if p_sig != _last_pending_sig or _pending_panel.get_child_count() == 0:
			_last_pending_sig = p_sig
			_build_pending_panel(session, pending)
		_pending_panel.visible = true
		_choice_overlay.visible = false
		if mode_changed and is_instance_valid(_action_scroll):
			_action_scroll.scroll_to_top()
		_sync_overlay_visibility(false)
		return

	if next_mode == "ending":
		_last_pending_sig = ""
		_place_dice_panel(true)
		if _ui != null:
			CaseDesk.record_ending(_ui)
		var e_sig := "%s|%s|%d|%d" % [session.scene_id, str(scene.get("ending", "")), session.clues.size(), session.history.size()]
		if e_sig != _last_ending_sig or _ending_panel.get_child_count() == 0:
			_last_ending_sig = e_sig
			_build_ending_panel(session, scene)
		_ending_panel.visible = true
		_choice_overlay.visible = false
		if mode_changed and is_instance_valid(_action_scroll):
			_action_scroll.scroll_to_top()
		_sync_overlay_visibility(false)
		return

	if next_mode == "combat":
		_last_pending_sig = ""
		_last_ending_sig = ""
		_place_dice_panel(true)
		_combat_view.render(_ui, session)
		_choice_overlay.visible = false
		if mode_changed and is_instance_valid(_action_scroll):
			_action_scroll.scroll_to_top()
		_sync_overlay_visibility(false)
		return

	_last_pending_sig = ""
	_last_ending_sig = ""
	_place_dice_panel(false)
	_refresh_npc_action_strip(session, scene)
	_choice_list.render(_ui, session, motion)
	_choice_scroll.scroll_to_top()
	_sync_overlay_visibility(false)


func _place_dice_panel(_in_action: bool) -> void:
	# DicePanel permanently lives inside top-level DiceTheatreOverlay (never reparented).
	_sync_dice_scrim()


func _sync_dice_scrim() -> void:
	if not is_instance_valid(_dice_panel):
		return
	var active := _dice_panel.visible
	if is_instance_valid(_dice_theatre_overlay):
		_dice_theatre_overlay.visible = active
		_dice_theatre_overlay.mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_dice_scrim):
		_dice_scrim.visible = active


func _sync_overlay_visibility(do_layout: bool = true) -> void:
	if _ui == null:
		return
	var session_var: Variant = _ui.get("_session")
	if not session_var is StorySession:
		return
	var session := session_var as StorySession
	var pending := session.pending_options()
	var is_ending := not str(session.current().get("ending", "")).strip_edges().is_empty()
	var in_combat := session.has_method("in_combat") and bool(session.call("in_combat"))
	var has_special := bool(pending.get("active", false)) or is_ending or in_combat
	var stage_modal_open := _has_stage_modal_open()
	if not in_combat and is_instance_valid(_combat_view):
		_combat_view.visible = false
	_action_overlay.visible = has_special
	if is_instance_valid(_action_overlay):
		# Open zero-veil stage during combat so the giant Mythos monster shines dramatically!
		var want_mode := 1 if in_combat else 0
		if in_combat:
			if _last_action_overlay_mode != want_mode:
				_last_action_overlay_mode = want_mode
				_action_overlay.add_theme_stylebox_override("panel", _action_panel_style_combat)
				_action_col.alignment = BoxContainer.ALIGNMENT_BEGIN
		else:
			var a_insets := UiThemeBuilder.safe_insets(self, float(UiThemeBuilder.SAFE_BOTTOM_MIN), 24.0)
			var ml := maxf(24.0, float(a_insets["left"]))
			var mr := maxf(24.0, float(a_insets["right"]))
			var mb := maxf(float(UiThemeBuilder.SAFE_BOTTOM_MIN), float(a_insets["bottom"]))
			if _last_action_overlay_mode != want_mode or not is_equal_approx(_action_panel_style_modal.content_margin_left, ml) or not is_equal_approx(_action_panel_style_modal.content_margin_right, mr) or not is_equal_approx(_action_panel_style_modal.content_margin_bottom, mb):
				_last_action_overlay_mode = want_mode
				_action_panel_style_modal.content_margin_left = ml
				_action_panel_style_modal.content_margin_right = mr
				_action_panel_style_modal.content_margin_top = 16.0
				_action_panel_style_modal.content_margin_bottom = mb
				_action_overlay.add_theme_stylebox_override("panel", _action_panel_style_modal)
				_action_col.alignment = BoxContainer.ALIGNMENT_CENTER
	var show_choices := (not has_special) and (not _awaiting_dialogue)
	_choice_overlay.visible = show_choices
	var show_hotspots := (not has_special) and (not show_choices) and (not _cg_visible) and (not _ui_hidden) and (not stage_modal_open)
	if is_instance_valid(_hotspot_layer):
		_hotspot_layer.visible = show_hotspots
		if not show_hotspots and _hotspot_layer.has_method("hide_card"):
			_hotspot_layer.call("hide_card")
	if is_instance_valid(_sprite_stage) and _sprite_stage.has_method("set_choice_mode"):
		_sprite_stage.call("set_choice_mode", show_choices)
	if has_special or show_choices:
		_skip_fx_title_card()
	if is_instance_valid(_onboarding_bar):
		var cfg: Variant = _ui.get("_config")
		var seen := cfg is ConfigFile and bool((cfg as ConfigFile).get_value("onboarding", "onboarding_hint_seen", false))
		_onboarding_bar.visible = (not seen) and (not has_special) and _awaiting_dialogue and (not _cg_visible) and (not _ui_hidden) and (not stage_modal_open)
	if is_instance_valid(_top_banner_stack):
		_top_banner_stack.visible = (not has_special) and (not _cg_visible) and (not _ui_hidden) and (not stage_modal_open)
	_sync_dice_scrim()
	if do_layout:
		_update_layout()


func _build_pending_panel(session: StorySession, pending: Dictionary) -> void:
	_clear_container(_pending_panel)
	var is_port: bool = _ui == null or bool(_ui.get("_portrait"))
	var btn_h := 84.0 if is_port else 52.0
	var motion := UiThemeBuilder.motion_enabled(_ui)
	var serif := UiThemeBuilder.ui_font(_ui, true)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", UiThemeBuilder.GRID_SM)
	_pending_panel.add_child(col)

	var title := Label.new()
	title.text = "检定未通过 · 待决抉择"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	title.add_theme_font_size_override("font_size", 28 if is_port else 24)
	if serif != null:
		title.add_theme_font_override("font", serif)
	col.add_child(title)
	col.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.85)))

	var hint := Label.new()
	var luck_cost := int(pending.get("luck_cost", 0))
	var luck_rem := int(pending.get("luck", session.luck))
	hint.text = "当前幸运 %d（改判需 %d 点）。孤注一掷可重掷一次，但再次失败将承受更重代价。" % [luck_rem, luck_cost]
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	hint.add_theme_font_size_override("font_size", 22 if is_port else 18)
	col.add_child(hint)

	var btn_luck := UiThemeBuilder.make_primary_btn(
		("花费幸运 %d 点（剩余 %d）" % [luck_cost, luck_rem]) if bool(pending.get("can_luck", false)) else (("花费幸运 %d 点（剩余 %d · 不足）" % [luck_cost, luck_rem]) if luck_cost > 0 else "幸运改判不可用"),
		"act_spell"
	)
	btn_luck.disabled = not bool(pending.get("can_luck", false))
	btn_luck.custom_minimum_size.y = btn_h
	btn_luck.pressed.connect(_resolve_pending.bind("luck"))
	col.add_child(btn_luck)

	var btn_push := UiThemeBuilder.make_secondary_btn("孤注一掷", "act_attack")
	btn_push.disabled = not bool(pending.get("can_push", false))
	btn_push.custom_minimum_size.y = btn_h
	btn_push.pressed.connect(_resolve_pending.bind("push"))
	col.add_child(btn_push)

	var btn_accept := UiThemeBuilder.make_secondary_btn("接受失败")
	btn_accept.custom_minimum_size.y = btn_h
	btn_accept.pressed.connect(_resolve_pending.bind("accept"))
	col.add_child(btn_accept)

	UiMotion.animate_modal_in(_pending_panel, 0.24, motion)


func _resolve_pending(action: String) -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_click")
	if _ui != null and _ui.has_method("_resolve_pending"):
		_ui.call("_resolve_pending", action)
		return
	var session_var: Variant = _ui.get("_session") if _ui != null else null
	if session_var is StorySession:
		var session := session_var as StorySession
		if session.resolve_pending(action):
			if _ui.has_method("_save"):
				_ui.call("_save")
			if _ui.has_method("_show_scene"):
				_ui.call("_show_scene", action == "push")
			else:
				refresh(action == "push")


func _build_ending_panel(session: StorySession, scene: Dictionary) -> void:
	_clear_container(_ending_panel)
	var is_port: bool = _ui == null or bool(_ui.get("_portrait"))
	var btn_h := 84.0 if is_port else 52.0
	var eval := session.evaluation()
	var motion := UiThemeBuilder.motion_enabled(_ui)
	var serif := UiThemeBuilder.ui_font(_ui, true)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", UiThemeBuilder.GRID_SM)
	_ending_panel.add_child(col)

	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_constant_override("separation", UiThemeBuilder.GRID_SM)
	col.add_child(header)

	var rank := str(eval.get("rank", "C"))
	var rank_col := UiThemeBuilder.BRASS_BRIGHT if rank in ["S", "A"] else (Color("#8fe0c2") if rank == "B" else UiThemeBuilder.CRIMSON_BRIGHT)
	var seal_wrap := Control.new()
	seal_wrap.custom_minimum_size = Vector2(96.0, 96.0)
	seal_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(seal_wrap)

	var seal_tex := UiAaaAssets.ornament("wax_seal_gold" if rank in ["S", "A"] else "wax_seal_crimson")
	if seal_tex != null:
		var seal_pic := TextureRect.new()
		seal_pic.texture = seal_tex
		seal_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal_pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		seal_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal_wrap.add_child(seal_pic)
	else:
		var rank_box := PanelContainer.new()
		rank_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rank_box.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, rank_col, 2, 6, 8, 6))
		seal_wrap.add_child(rank_box)

	var rank_lbl := Label.new()
	rank_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rank_lbl.text = rank
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rank_lbl.add_theme_color_override("font_color", Color("#fff6e4"))
	rank_lbl.add_theme_color_override("font_shadow_color", Color("#0d0c12ee"))
	rank_lbl.add_theme_constant_override("shadow_offset_y", 2)
	rank_lbl.add_theme_font_size_override("font_size", 42)
	if serif != null:
		rank_lbl.add_theme_font_override("font", serif)
	seal_wrap.add_child(rank_lbl)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_col.add_theme_constant_override("separation", 6)
	header.add_child(info_col)

	var end_title := Label.new()
	end_title.text = "结案结局 · " + str(scene.get("ending", "终局"))
	end_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_title.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	end_title.add_theme_font_size_override("font_size", 26 if is_port else 22)
	if serif != null:
		end_title.add_theme_font_override("font", serif)
	info_col.add_child(end_title)

	var stats_lbl := Label.new()
	stats_lbl.text = "线索 %d/%d · 推论 %d · 理智 %d · 生命 %d · %d 步" % [
		int(eval.get("clues", 0)),
		int(eval.get("clue_total", 0)),
		int(eval.get("deductions", 0)),
		int(eval.get("sanity", 0)),
		int(eval.get("hp", 0)),
		int(eval.get("steps", 0)),
	]
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	stats_lbl.add_theme_font_size_override("font_size", 20 if is_port else 18)
	info_col.add_child(stats_lbl)

	var weapon_lbl := Label.new()
	weapon_lbl.text = _ending_weapon_summary(session)
	weapon_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	weapon_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
	weapon_lbl.add_theme_font_size_override("font_size", 18)
	info_col.add_child(weapon_lbl)

	col.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.85)))

	# Post-case CoC 7e Skill Improvement Growth Ceremony CTA
	var ticked_cnt := 0
	var ticked_raw: Variant = session.get("ticked_skills")
	if ticked_raw is Dictionary:
		for tk: Variant in (ticked_raw as Dictionary).keys():
			if bool((ticked_raw as Dictionary)[tk]):
				ticked_cnt += 1
	var growth_caption := ("技能成长仪式（%d 项）" % ticked_cnt) if ticked_cnt > 0 else "查看技能成长结算"
	var ui_id := _ui.get_instance_id() if _ui != null else 0
	var growth_btn := _ending_btn(growth_caption, "primary" if ticked_cnt > 0 else "normal", btn_h, is_port, func() -> void:
		var u := instance_from_id(ui_id)
		UiThemeBuilder.play_ui_sfx(u, "ui_open")
		if u != null:
			UiGrowthScreen.show(u)
	, "nav_notebook")
	col.add_child(growth_btn)

	var btn_grid := GridContainer.new()
	btn_grid.columns = 2
	btn_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_grid.add_theme_constant_override("h_separation", UiThemeBuilder.GRID_SM)
	btn_grid.add_theme_constant_override("v_separation", UiThemeBuilder.GRID_XS)
	col.add_child(btn_grid)

	btn_grid.add_child(_ending_btn("再来一局", "primary", btn_h, is_port, func() -> void:
		var u := instance_from_id(ui_id)
		UiThemeBuilder.play_ui_sfx(u, "ui_open")
		if u != null and u.has_method("_replay_case"):
			u.call("_replay_case")
	))

	btn_grid.add_child(_ending_btn("结案柜", "normal", btn_h, is_port, func() -> void:
		var u := instance_from_id(ui_id)
		UiThemeBuilder.play_ui_sfx(u, "ui_open")
		if u != null:
			CaseDesk.endings(u)
	))

	btn_grid.add_child(_ending_btn("调查笔记", "normal", btn_h, is_port, func() -> void:
		var u := instance_from_id(ui_id)
		UiThemeBuilder.play_ui_sfx(u, "ui_open")
		if u != null and u.has_method("_show_journal"):
			u.call("_show_journal")
	))

	btn_grid.add_child(_ending_btn("返回标题", "normal", btn_h, is_port, func() -> void:
		var u := instance_from_id(ui_id)
		UiThemeBuilder.play_ui_sfx(u, "ui_click")
		if u != null and u.has_method("_return_home"):
			u.call("_return_home")
	))

	UiMotion.animate_modal_in(_ending_panel, 0.28, motion)
	UiMotion.slam_stamp(seal_wrap, 0.34, -6.0, 2.0, motion)


func _ending_btn(caption: String, variant: String, height: float, is_port: bool, action: Callable, icon_name: String = "") -> Button:
	var btn: Button
	if variant == "primary":
		btn = UiThemeBuilder.make_primary_btn(caption, icon_name, false)
	else:
		btn = UiThemeBuilder.make_secondary_btn(caption, icon_name)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, height)
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.add_theme_font_size_override("font_size", 22 if is_port else 18)
	btn.pressed.connect(action)
	return btn


func _ending_weapon_summary(session: StorySession) -> String:
	var weapon: Dictionary = session.active_weapon() if session.has_method("active_weapon") else {}
	if weapon.is_empty() and session.has_method("equipment"):
		var eq := session.equipment()
		if not eq.is_empty() and (str(eq.get("slot", "")) == "weapon" or int(eq.get("fight_bonus", 0)) > 0 or eq.has("damage")):
			weapon = eq
	var w_name := str(weapon.get("name", "徒手")) if not weapon.is_empty() else "徒手"
	var w_skill := str(weapon.get("skill", "brawl"))
	var dmg := str(weapon.get("damage", "")).strip_edges()
	if dmg.is_empty():
		dmg = CombatEngine.infer_weapon_damage(weapon)
	if w_skill != "firearms":
		var db := CombatEngine.damage_bonus_expr(session.investigator)
		if not db.is_empty():
			dmg += "+" + db if not db.begins_with("-") else db
	var text := "装备武器：%s（%s · 伤害 %s）" % [w_name, UiThemeBuilder.skill_label(session, w_skill), dmg]
	var guard := session.armor_guard() if session.has_method("armor_guard") else 0
	if guard > 0:
		text += "  ·  护甲减伤 %d" % guard
	return text


func _on_quick_action(action_id: String) -> void:
	match action_id:
		"auto":
			_set_auto_mode(not _auto_mode)
		"skip":
			if not _skip_mode and not _dialogue_box.current_page_is_read():
				if _ui != null and is_instance_valid(_ui.get("_fx")):
					var fx: Object = _ui.get("_fx")
					if fx.has_method("toast"):
						fx.call("toast", "当前页面尚未阅读，无法快进", "info")
				return
			_set_skip_mode(not _skip_mode)
		"log":
			if _ui != null:
				UiBacklog.show(_ui)
		"save":
			if _ui != null:
				if _ui.has_method("_capture_save_thumbnail"):
					_ui.call("_capture_save_thumbnail")
				UiSaveLoadScreen.show(_ui, "save")
		"load":
			if _ui != null:
				UiSaveLoadScreen.show(_ui, "load")
		"settings":
			if _ui != null and _ui.has_method("_show_settings"):
				_ui.call("_show_settings")
		"hide":
			_set_ui_hidden(not _ui_hidden)


func _set_auto_mode(enabled: bool) -> void:
	_auto_mode = enabled
	if enabled:
		_skip_mode = false
		_quick_menu.set_skip_active(false)
	_quick_menu.set_auto_active(enabled)
	if enabled:
		_schedule_auto_or_skip()
	else:
		_auto_timer.stop()


func _set_skip_mode(enabled: bool) -> void:
	_skip_mode = enabled
	if enabled:
		_auto_mode = false
		_quick_menu.set_auto_active(false)
	_quick_menu.set_skip_active(enabled)
	if enabled:
		_schedule_auto_or_skip()
	else:
		_skip_timer.stop()


func _set_ui_hidden(hidden: bool) -> void:
	_ui_hidden = hidden
	_ui_column.visible = not hidden
	_hide_catcher.visible = hidden
	_hide_catcher.mouse_filter = Control.MOUSE_FILTER_STOP if hidden else Control.MOUSE_FILTER_IGNORE


func _on_hide_catcher_input(event: InputEvent) -> void:
	var tapped := (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if tapped:
		_set_ui_hidden(false)
		_hide_catcher.accept_event()


func _on_cg_gui_input(event: InputEvent) -> void:
	if not _cg_visible:
		return
	var tapped := (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if tapped:
		hide_cg(UiThemeBuilder.motion_enabled(_ui))
		_cg_overlay.accept_event()
		_schedule_auto_or_skip()


func _on_stage_gui_input(event: InputEvent) -> void:
	if _cg_visible or _ui_hidden:
		return
	if (event is InputEventMouseMotion or event is InputEventScreenDrag):
		var pos := (event as InputEventMouseMotion).position if event is InputEventMouseMotion else (event as InputEventScreenDrag).position
		var sz := _stage_tap_catcher.size
		if sz.x > 10.0 and sz.y > 10.0:
			var norm := Vector2((pos.x / sz.x) * 2.0 - 1.0, (pos.y / sz.y) * 2.0 - 1.0)
			_parallax_target = norm
			if is_instance_valid(_sprite_stage) and _sprite_stage.has_method("set_pointer_focus"):
				_sprite_stage.call("set_pointer_focus", norm)
			if _ui != null:
				var atm: Variant = _ui.get("_atmosphere")
				if is_instance_valid(atm) and atm.has_method("set_pointer_focus"):
					atm.call("set_pointer_focus", norm)
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_tap_press_pos = mb.position
			elif mb.position.distance_to(_tap_press_pos) < 18.0:
				if not _dialogue_box.is_finished():
					_dialogue_box.advance_or_finish()
					_stage_tap_catcher.accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_tap_press_pos = st.position
		elif st.position.distance_to(_tap_press_pos) < 24.0:
			if not _dialogue_box.is_finished():
				_dialogue_box.advance_or_finish()
				_stage_tap_catcher.accept_event()


func _start_ken_burns(motion: bool, fx_tier: String) -> void:
	if _ken_burns_tween != null and _ken_burns_tween.is_valid():
		_ken_burns_tween.kill()
	if not is_instance_valid(_art_rect):
		return
	_art_rect.pivot_offset = _get_view_size() * 0.5
	if not motion or fx_tier == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		_art_rect.scale = Vector2.ONE
		return
	_art_rect.scale = Vector2(1.01, 1.01)
	_ken_burns_tween = create_tween().bind_node(_art_rect).set_loops()
	_ken_burns_tween.tween_property(_art_rect, "scale", Vector2(1.06, 1.06), 12.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ken_burns_tween.tween_property(_art_rect, "scale", Vector2(1.01, 1.01), 12.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _sync_heartbeat_zoom(active: bool) -> void:
	if not is_instance_valid(_bg_stage):
		return
	if not active or not is_inside_tree() or DisplayServer.get_name() == "headless":
		if _heartbeat_tween != null and _heartbeat_tween.is_valid():
			_heartbeat_tween.kill()
		_bg_stage.scale = Vector2.ONE
		return
	if _heartbeat_tween != null and _heartbeat_tween.is_valid() and _heartbeat_tween.is_running():
		return
	_bg_stage.pivot_offset = _get_view_size() * 0.5
	_bg_stage.scale = Vector2.ONE
	_heartbeat_tween = create_tween().bind_node(_bg_stage).set_loops()
	_heartbeat_tween.tween_property(_bg_stage, "scale", Vector2(1.018, 1.018), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_heartbeat_tween.tween_property(_bg_stage, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE)
	_heartbeat_tween.tween_interval(0.75)


func _kill_bg_tweens() -> void:
	if _ken_burns_tween != null and _ken_burns_tween.is_valid():
		_ken_burns_tween.kill()
	if _heartbeat_tween != null and _heartbeat_tween.is_valid():
		_heartbeat_tween.kill()


func _read_dialog_opacity() -> float:
	var cfg: Variant = _ui.get("_config") if _ui != null else null
	if cfg is ConfigFile:
		var pct := float((cfg as ConfigFile).get_value("accessibility", "dialog_opacity", 92))
		return clampf(pct / 100.0, 0.55, 1.0)
	return 0.92


func _build_choice_scrim_style() -> StyleBoxTexture:
	# Pure upper 54% crystal clear; gentle bottom sumi-ink (#0d0c12) feather strictly behind choice ribbons.
	var img := Image.create(4, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		var t := float(y) / 127.0
		var a := 0.0 if t < 0.54 else smoothstep(0.54, 0.98, t) * 0.50
		var col := Color(0.051, 0.047, 0.071, a)
		for x in 4:
			img.set_pixel(x, y, col)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.content_margin_left = float(UiThemeBuilder.GRID_MD)
	sb.content_margin_right = float(UiThemeBuilder.GRID_MD)
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = float(UiThemeBuilder.GRID_XS)
	return sb


func _build_vignette_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.42, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(0.03, 0.025, 0.035, 0.0),
		Color(0.03, 0.025, 0.035, 0.06),
		Color(0.03, 0.025, 0.035, 0.36),
		Color(0.03, 0.025, 0.035, 0.72),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.45)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex


class _PsychSlashCanvas extends Control:
	var slash_deg := -5.8
	var accent_col := Color("#dc2e45")

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 10.0 or h < 10.0:
			return
		var cy := h * 0.50
		var dy := tan(deg_to_rad(slash_deg)) * (w * 0.56)
		var y_l := cy - dy
		var y_r := cy + dy
		var half_l := 54.0
		var half_r := 64.0

		# Outer soft crimson ink glow bloom (zero harsh rectangular edges)
		for pass_i in [3, 2, 1]:
			var pad := float(pass_i) * 14.0
			var glow_a := 0.10 if pass_i == 3 else (0.16 if pass_i == 2 else 0.26)
			var g_poly := PackedVector2Array([
				Vector2(-48.0, y_l - half_l - pad),
				Vector2(w + 48.0, y_r - half_r - pad),
				Vector2(w + 48.0, y_r + half_r + pad),
				Vector2(-48.0, y_l + half_l + pad),
			])
			draw_colored_polygon(g_poly, Color(accent_col.r, accent_col.g * 0.65, accent_col.b * 0.72, glow_a))

		# Fully opaque obsidian-oxblood blade slash body (ZERO bleed-through of background choice text!)
		var body_poly := PackedVector2Array([
			Vector2(-48.0, y_l - half_l),
			Vector2(w * 0.42, cy - 64.0),
			Vector2(w + 48.0, y_r - half_r),
			Vector2(w + 48.0, y_r + half_r),
			Vector2(w * 0.58, cy + 68.0),
			Vector2(-48.0, y_l + half_l),
		])
		draw_colored_polygon(body_poly, Color(0.062, 0.028, 0.046, 1.0))

		# Inner crimson-lacquer mid-core swoosh (dynamic diagonal blade depth!)
		var mid_poly := PackedVector2Array([
			Vector2(-48.0, y_l - half_l * 0.52),
			Vector2(w * 0.50, cy - 36.0),
			Vector2(w + 48.0, y_r - half_r * 0.80),
			Vector2(w + 48.0, y_r + half_r * 0.16),
			Vector2(w * 0.46, cy + 28.0),
			Vector2(-48.0, y_l + half_l * 0.10),
		])
		draw_colored_polygon(mid_poly, Color(accent_col.r * 0.52, accent_col.g * 0.18, accent_col.b * 0.24, 0.55))

		# High-speed diagonal anime blade streaks (subtle brass/crimson, NO white glare wash)
		var streak_specs := [
			[-28.0, 0.42, 0.78, 1.8, Color(0.886, 0.776, 0.549, 0.34)],
			[34.0, 0.04, 0.48, 2.2, Color(accent_col.r, accent_col.g * 0.9, accent_col.b * 0.9, 0.55)],
			[-18.0, 0.58, 0.98, 1.6, Color(0.95, 0.86, 0.68, 0.28)],
			[44.0, 0.62, 1.02, 1.4, Color(accent_col.r, accent_col.g, accent_col.b, 0.46)],
		]
		for spec: Array in streak_specs:
			var y_off := float(spec[0])
			var t0 := float(spec[1])
			var t1 := float(spec[2])
			var lw := float(spec[3])
			var scol: Color = spec[4]
			var p0 := Vector2(lerpf(-30.0, w + 30.0, t0), lerpf(y_l, y_r, t0) + y_off)
			var p1 := Vector2(lerpf(-30.0, w + 30.0, t1), lerpf(y_l, y_r, t1) + y_off)
			draw_line(p0, p1, scol, lw, true)

		# Sculpted razor crimson lacquer rails + antique-gold filigree inner echoes
		var tl := Vector2(-48.0, y_l - half_l)
		var tm := Vector2(w * 0.42, cy - 64.0)
		var tr := Vector2(w + 48.0, y_r - half_r)
		var bl := Vector2(-48.0, y_l + half_l)
		var bm := Vector2(w * 0.58, cy + 68.0)
		var br := Vector2(w + 48.0, y_r + half_r)
		draw_polyline(PackedVector2Array([tl, tm, tr]), accent_col, 3.5, true)
		draw_polyline(PackedVector2Array([bl, bm, br]), accent_col, 3.5, true)
		draw_polyline(PackedVector2Array([tl + Vector2(0, 7), tm + Vector2(0, 6), tr + Vector2(0, 7)]), Color(0.886, 0.776, 0.549, 0.72), 1.4, true)
		draw_polyline(PackedVector2Array([bl + Vector2(0, -7), bm + Vector2(0, -6), br + Vector2(0, -7)]), Color(0.886, 0.776, 0.549, 0.72), 1.4, true)

		# Flanking antique-brass & ruby diamond sigils framing headline
		for side: float in [-1.0, 1.0]:
			var sx := w * 0.5 + side * 176.0
			var sy := lerpf(y_l, y_r, sx / w) - 8.0
			var d_pts := PackedVector2Array([
				Vector2(sx, sy - 9.0),
				Vector2(sx + 10.0, sy),
				Vector2(sx, sy + 9.0),
				Vector2(sx - 10.0, sy),
			])
			draw_colored_polygon(d_pts, Color("#e2c68c"))
			var in_pts := PackedVector2Array([
				Vector2(sx, sy - 4.5),
				Vector2(sx + 5.0, sy),
				Vector2(sx, sy + 4.5),
				Vector2(sx - 5.0, sy),
			])
			draw_colored_polygon(in_pts, accent_col)


func _refresh_npc_action_strip(session: StorySession, scene: Dictionary) -> void:
	if not is_instance_valid(_npc_action_bar):
		return
	_clear_container(_npc_action_bar)
	var is_port: bool = _ui == null or bool(_ui.get("_portrait"))
	var btn_h := 64.0 if is_port else 46.0
	var font_sz := 20 if is_port else 16

	var speaker := str(scene.get("speaker", "")).strip_edges()
	var has_shop := scene.has("shop") and scene["shop"] is Dictionary
	var has_bribe := scene.has("bribe") and scene["bribe"] is Dictionary
	var has_psych := (scene.has("psychology") and scene["psychology"] is Dictionary) or not speaker.is_empty()
	var field_spells := _count_field_spells(session)

	var ui_id := _ui.get_instance_id() if _ui != null else 0
	if has_shop:
		var shop_cfg: Dictionary = scene["shop"]
		var s_btn := _make_strip_btn("商店购买", "nav_bag", btn_h, font_sz, "primary")
		s_btn.pressed.connect(func() -> void:
			var u := instance_from_id(ui_id)
			UiThemeBuilder.play_ui_sfx(u, "ui_open")
			if u != null:
				UiArmoryShop.show(u, shop_cfg)
		)
		_npc_action_bar.add_child(s_btn)

	if has_bribe:
		var bribe_info: Dictionary = session.call("scene_bribe") if session.has_method("scene_bribe") else scene["bribe"]
		var already_bribed := bool(bribe_info.get("already_bribed", false))
		var cost := int(bribe_info.get("cost", (scene["bribe"] as Dictionary).get("cost", 20)))
		var b_label := "已打点 ✓" if already_bribed else ("信用贿赂 $%d" % cost)
		var b_btn := _make_strip_btn(b_label, "nav_cases", btn_h, font_sz, "chip")
		b_btn.disabled = already_bribed
		b_btn.pressed.connect(_open_bribe_modal.bind(session, bribe_info))
		_npc_action_bar.add_child(b_btn)

	if has_psych and session.has_method("psychology_check"):
		var checked_here := _last_psych_scene == session.scene_id and not _last_psych_result.is_empty()
		var p_label := "心理学洞察（已验）" if checked_here else "心理学验证"
		var p_btn := _make_strip_btn(p_label, "nav_deduce", btn_h, font_sz, "chip" if checked_here else "primary")
		p_btn.pressed.connect(_run_psychology_verify.bind(session, scene, speaker))
		_npc_action_bar.add_child(p_btn)

	if field_spells > 0:
		var sp_btn := _make_strip_btn("施放秘术", "act_spell", btn_h, font_sz, "chip")
		sp_btn.pressed.connect(func() -> void:
			var u := instance_from_id(ui_id)
			UiThemeBuilder.play_ui_sfx(u, "ui_open")
			if u != null:
				UiSpellbook.show(u, "field")
		)
		_npc_action_bar.add_child(sp_btn)

	_npc_action_bar.visible = _npc_action_bar.get_child_count() > 0


func _make_strip_btn(caption: String, icon_name: String, height: float, font_sz: int, variant: String) -> Button:
	var is_port: bool = _ui == null or bool(_ui.get("_portrait"))
	var is_primary := variant == "primary"
	var btn := Button.new()
	btn.text = caption
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var target_h := maxf(height, 68.0 if is_port else 48.0)
	var plate_key := "combat_attack_plate" if is_primary else "title_sub_plaque"
	var side_pad := 24.0 if is_primary else 20.0
	var v_pad := 12.0 if is_port else 8.0
	var lbl_px := 18 if is_port else maxi(15, font_sz - 1)
	var ipx := 28.0 if is_port else 22.0
	# Fit 3 chips cleanly on ONE horizontal row inside 656px while keeping generous chamfer clearance!
	var est_w := 0.0
	for ch_i in caption.length():
		var code := caption.unicode_at(ch_i)
		est_w += float(lbl_px) if code > 127 else float(lbl_px) * 0.56
	var min_w := clampf(est_w + side_pad * 2.0 + ipx + 12.0, 148.0 if is_port else 120.0, 218.0 if is_port else 188.0)
	btn.custom_minimum_size = Vector2(min_w, target_h)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if UiAaaAssets.has_plate(plate_key):
		var pad := Vector4(side_pad, v_pad, side_pad, v_pad)
		var states := UiAaaAssets.plate_button_states(plate_key, pad)
		btn.add_theme_stylebox_override("normal", states["normal"])
		btn.add_theme_stylebox_override("hover", states["hover"])
		btn.add_theme_stylebox_override("pressed", states["pressed"])
		btn.add_theme_stylebox_override("disabled", states["disabled"])
		btn.add_theme_stylebox_override("focus", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c77"), 1, 6, 12, 8))
		if is_primary:
			UiAaaAssets.apply_foil(btn, {"plate_key": plate_key, "idle_breath": 0.16, "foil_strength": 0.44})
	else:
		UiThemeBuilder.style_button(btn, "primary" if is_primary else "normal", int(side_pad), int(v_pad))
	btn.add_theme_color_override("font_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_focus_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_disabled_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	btn.add_theme_constant_override("outline_size", 0)
	var center := CenterContainer.new()
	center.name = "_StripContent"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)
	var tex := UiAaaAssets.medallion(icon_name)
	if tex != null:
		var ic := TextureRect.new()
		ic.texture = tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(ipx, ipx)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
	var lbl := Label.new()
	lbl.text = caption
	lbl.add_theme_font_size_override("font_size", lbl_px)
	lbl.add_theme_color_override("font_color", Color("#fff6e4") if is_primary else UiThemeBuilder.PARCHMENT)
	lbl.add_theme_color_override("font_shadow_color", Color("#0d0c12ee"))
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)
	UiMotion.attach_press_juice(btn, 0.955, 1.022, false, UiThemeBuilder.motion_enabled(_ui))
	return btn


func _run_psychology_verify(session: StorySession, scene: Dictionary, speaker: String) -> void:
	if session == null or not session.has_method("psychology_check"):
		return
	var target_speaker := speaker
	if target_speaker.is_empty() and scene.get("psychology") is Dictionary:
		target_speaker = str((scene["psychology"] as Dictionary).get("speaker", ""))
	var res_var: Variant = session.call("psychology_check", target_speaker)
	if not res_var is Dictionary:
		return
	var res := res_var as Dictionary
	if bool(res.get("already_checked", false)) and res.get("previous") is Dictionary:
		res = (res["previous"] as Dictionary).duplicate(true)
	_last_psych_scene = session.scene_id
	_last_psych_result = res
	var ok := bool(res.get("success", false))
	var lie_caught := bool(res.get("lie_caught", ok))
	var msg := str(res.get("hint", res.get("message", res.get("lie_tell", res.get("truth", "你仔细审视了对方的微表情。"))))).strip_edges()
	var trust_delta := int(res.get("trust_delta", 1 if ok else 0))
	if DisplayServer.get_name() != "headless" and _ui != null:
		var audio: Variant = _ui.get("_audio")
		if audio is Object and (audio as Object).has_method("sfx"):
			(audio as Object).call("sfx", "psych_catch_sting" if ok else "psych_insight")
			if trust_delta > 0:
				(audio as Object).call("sfx", "trust_up", 0.05, -6.0)
			elif trust_delta < 0:
				(audio as Object).call("sfx", "trust_down", 0.05, -6.0)
		var fx: Variant = _ui.get("_fx")
		if fx is Object and (fx as Object).has_method("toast"):
			var t_note := (" · 信任 +%d" % trust_delta) if trust_delta > 0 else ((" · 戒备上升 %d" % trust_delta) if trust_delta < 0 else "")
			(fx as Object).call("toast", ("心理学洞察破绽" if ok else "心理学：难以看透") + t_note, "good" if ok else "info")
	if is_instance_valid(_sprite_stage) and _sprite_stage.has_method("set_expression") and ok:
		var spk_id := _sprite_stage.resolve_speaker_id(target_speaker, session.story, session)
		if not spk_id.is_empty():
			_sprite_stage.call("set_expression", spk_id, "tense")
	if _ui != null and _ui.has_method("_save"):
		_ui.call("_save")
	_refresh_status_strip(session, scene)
	_refresh_npc_action_strip(session, scene)
	_hud.refresh(session)
	# Sequence feedback modal cleanly AFTER the dramatic slash cut-in on live GPU so they never collide!
	var expected_scene_id := session.scene_id
	var should_sequence := DisplayServer.get_name() != "headless" and is_inside_tree() and UiThemeBuilder.motion_enabled(_ui) and (lie_caught or ok) and (not bool(res.get("already_checked", false)))
	if lie_caught:
		_play_psych_cutin("识破谎言！", "CONTRADICTION", _open_psych_result_modal.bind(res, target_speaker, msg, ok, expected_scene_id) if should_sequence else Callable())
	elif ok:
		_play_psych_cutin("洞察微表情", "INSIGHT", _open_psych_result_modal.bind(res, target_speaker, msg, ok, expected_scene_id) if should_sequence else Callable())
	if not should_sequence:
		_open_psych_result_modal(res, target_speaker, msg, ok, expected_scene_id)


func _open_psych_result_modal(res: Dictionary, target_speaker: String, msg: String, ok: bool, expected_scene_id: String) -> void:
	if _ui == null or not _ui.has_method("_open_modal") or msg.is_empty():
		return
	var sess_var: Variant = _ui.get("_session")
	if sess_var is StorySession and not expected_scene_id.is_empty() and (sess_var as StorySession).scene_id != expected_scene_id:
		return
	var body: VBoxContainer = _ui.call("_open_modal", "心理学微表情洞察", target_speaker if not target_speaker.is_empty() else "现场对象", false, "", true)
	if body != null:
		var roll_var: Variant = res.get("roll", {})
		var roll_val := int((roll_var as Dictionary).get("roll", 0)) if roll_var is Dictionary else int(roll_var)
		var threshold := int((roll_var as Dictionary).get("threshold", 0)) if roll_var is Dictionary else int(res.get("threshold", 0))
		if roll_val > 0 and threshold > 0:
			body.add_child(_ui.call("_wrap", "心理学检定 %02d / %02d · %s" % [roll_val, threshold, "洞察成功" if ok else "未能看穿"], UiThemeBuilder.TEAL.lightened(0.45) if ok else UiThemeBuilder.CRIMSON_BRIGHT, 24))
		body.add_child(_ui.call("_wrap", msg, UiThemeBuilder.PARCHMENT, 24))
		var clue := str(res.get("clue", "")).strip_edges()
		if not clue.is_empty():
			body.add_child(_ui.call("_wrap", "获得线索：" + clue, UiThemeBuilder.BRASS_BRIGHT, 24))
		var ui_id := _ui.get_instance_id()
		var ok_btn: Button = _ui.call("_button", "记入笔记", func() -> void:
			var u := instance_from_id(ui_id)
			if u != null and u.has_method("_close_modal"):
				u.call("_close_modal")
		, "primary")
		ok_btn.custom_minimum_size.y = 84.0 if bool(_ui.get("_portrait")) else 48.0
		body.add_child(ok_btn)


func _open_bribe_modal(session: StorySession, bribe_cfg: Dictionary) -> void:
	if _ui == null or not _ui.has_method("_open_modal"):
		return
	var contact_id := str(bribe_cfg.get("contact", "")).strip_edges()
	var base_amount := maxi(0, int(bribe_cfg.get("base_cost", bribe_cfg.get("cost", 20))))
	var amount := maxi(0, int(bribe_cfg.get("cost", base_amount)))
	var discount := int(bribe_cfg.get("discount", 0))
	var diff := str(bribe_cfg.get("difficulty", "regular"))
	var trust_gain := int(bribe_cfg.get("trust", 2))
	var cash := int(session.get("wallet_cash")) if session.get("wallet_cash") != null else 0
	var is_port: bool = bool(_ui.get("_portrait"))
	var btn_h := 88.0 if is_port else 48.0

	var contact_name := str(bribe_cfg.get("contact_name", contact_id))
	if contact_name == contact_id and session.has_method("_contact_name") and not contact_id.is_empty():
		contact_name = str(session.call("_contact_name", contact_id))

	var body: VBoxContainer = _ui.call("_open_modal", "信用贿赂交涉", "%s · 当前可用现金 $%d" % [contact_name, cash], false, "", true)
	if body == null:
		return
	var disc_note := "（信用评级减免 -$%d，原价 $%d）" % [discount, base_amount] if discount > 0 else "（高信用评级可享减免与奖励骰）"
	body.add_child(_ui.call("_wrap", "支付 $%d 打点对方%s，以换取信任（+%d）、线索或通行机会。" % [amount, disc_note, trust_gain], UiThemeBuilder.PARCHMENT, 24))

	var can_pay := cash >= amount
	var ui_id := _ui.get_instance_id()
	var sess_id := session.get_instance_id()
	var pay_btn: Button = _ui.call("_button", ("支付 $%d 进行贿赂" % amount) if can_pay else ("现金不足（需 $%d）" % amount), func() -> void:
		var u := instance_from_id(ui_id)
		var s := instance_from_id(sess_id) as StorySession
		if u != null and u.has_method("_close_modal"):
			u.call("_close_modal", false)
		if s != null and s.has_method("bribe_npc"):
			var b_res: Variant = s.call("bribe_npc", contact_id, base_amount, diff, trust_gain)
			if b_res is Dictionary:
				var bok := bool((b_res as Dictionary).get("ok", false))
				var bmsg := str((b_res as Dictionary).get("message", (b_res as Dictionary).get("error", "交涉已完成。")))
				if DisplayServer.get_name() != "headless" and u != null:
					var audio: Variant = u.get("_audio")
					if audio is Object and (audio as Object).has_method("sfx"):
						(audio as Object).call("sfx", "coin_bribe" if bok else "roll_fail")
					var fx: Variant = u.get("_fx")
					if fx is Object and (fx as Object).has_method("toast"):
						(fx as Object).call("toast", bmsg, "good" if bok else "warn")
				if u != null:
					if u.has_method("_save"):
						u.call("_save")
					if u.has_method("_show_scene"):
						u.call("_show_scene", false)
	, "primary" if can_pay else "quiet")
	pay_btn.disabled = not can_pay
	pay_btn.custom_minimum_size.y = btn_h
	body.add_child(pay_btn)

	var cancel_btn: Button = _ui.call("_button", "暂不打点", func() -> void:
		var u := instance_from_id(ui_id)
		if u != null and u.has_method("_close_modal"):
			u.call("_close_modal")
	, "quiet")
	cancel_btn.custom_minimum_size.y = btn_h
	body.add_child(cancel_btn)


func _count_field_spells(session: StorySession) -> int:
	var count := 0
	for sp: Dictionary in UiSpellbook.resolve_known_spells(session):
		if str(sp.get("target", "combat")) in ["investigate", "ward", "field", "all", ""]:
			count += 1
	return count


func _scene_rim_color(scene: Dictionary, session: StorySession) -> Color:
	if session != null and session.in_combat():
		return Color(0.85, 0.22, 0.26, 1.0)
	var mood := str(scene.get("mood", "")).strip_edges().to_lower()
	match mood:
		"danger":
			return Color(0.88, 0.24, 0.28, 1.0)
		"eerie":
			return Color(0.32, 0.68, 0.72, 1.0)
		"tense":
			return Color(0.84, 0.62, 0.34, 1.0)
		_:
			return Color(0.76, 0.60, 0.38, 1.0)


func _get_view_size() -> Vector2:
	if is_inside_tree() and get_viewport() != null:
		var r := get_viewport().get_visible_rect().size
		if r.x > 0.0 and r.y > 0.0:
			return r
	return size if size.x > 0.0 else Vector2(720.0, 1280.0)


func _sync_reactive_appearance(session: StorySession) -> void:
	if session == null:
		return
	var hp_ratio := clampf(float(session.hp) / float(maxi(1, session.max_hp)), 0.0, 1.0)
	var san_ratio := clampf(float(session.sanity) / 100.0, 0.0, 1.0)
	var wound_level := clampf((0.40 - hp_ratio) / 0.40, 0.0, 1.0)
	var madness_level := clampf((0.65 - san_ratio) / 0.65, 0.0, 1.0)
	var light_boost := 0.0
	if _item_fx_reg == null and ResourceLoader.exists(ITEM_FX_REGISTRY_PATH):
		_item_fx_reg = load(ITEM_FX_REGISTRY_PATH) as Script
	if _item_fx_reg != null and _item_fx_reg.has_method("compute_character_appearance_state"):
		var raw_st: Variant = _item_fx_reg.call("compute_character_appearance_state", session)
		if raw_st is Dictionary:
			var st := raw_st as Dictionary
			wound_level = clampf(float(st.get("wound_level", wound_level)), 0.0, 1.0)
			madness_level = clampf(float(st.get("madness_level", madness_level)), 0.0, 1.0)
			light_boost = clampf(float(st.get("light_boost", 0.0)), 0.0, 1.0)
	if is_instance_valid(_dialogue_box) and _dialogue_box.has_method("set_sanity_accent"):
		_dialogue_box.call("set_sanity_accent", madness_level)
	if is_instance_valid(_sprite_stage):
		if _sprite_stage.has_method("set_wound_state"):
			_sprite_stage.call("set_wound_state", wound_level)
		if _sprite_stage.has_method("set_san_glitch"):
			_sprite_stage.call("set_san_glitch", madness_level if san_ratio < 0.45 else 0.0)
		if _sprite_stage.has_method("set_light_boost"):
			_sprite_stage.call("set_light_boost", light_boost)
	if _ui != null:
		var fx: Variant = _ui.get("_fx")
		if is_instance_valid(fx):
			if (fx as Object).has_method("set_sanity_ratio"):
				(fx as Object).call("set_sanity_ratio", san_ratio)
			if (fx as Object).has_method("set_hp_critical_ratio"):
				(fx as Object).call("set_hp_critical_ratio", hp_ratio)
			if (fx as Object).has_method("set_lantern_glow"):
				(fx as Object).call("set_lantern_glow", light_boost)
		var audio: Variant = _ui.get("_audio")
		if is_instance_valid(audio) and (audio as Object).has_method("set_sanity_ratio"):
			(audio as Object).call("set_sanity_ratio", san_ratio)


func _refresh_hotspots(session: StorySession) -> void:
	if not is_instance_valid(_hotspot_layer) or session == null:
		return
	if _ui != null and _hotspot_layer.has_method("bind_fx_audio"):
		_hotspot_layer.call("bind_fx_audio", _ui.get("_fx"), _ui.get("_audio"))
	var hs_arr: Array = session.call("current_hotspots") if session.has_method("current_hotspots") else (session.current().get("hotspots", []) if session.current().get("hotspots") is Array else [])
	var inspected: Array = session.get("inspected_hotspots") if session.get("inspected_hotspots") is Array else []
	var owned_tags: Array = session.call("owned_tool_tags") if session.has_method("owned_tool_tags") else []
	if _hotspot_layer.has_method("load_hotspots"):
		_hotspot_layer.call("load_hotspots", hs_arr, inspected, owned_tags)


func _on_hotspot_inspected(hs: Dictionary) -> void:
	if _ui == null:
		return
	var session: StorySession = _ui.get("_session") as StorySession
	if session == null:
		return
	var clue_added := false
	var clue_name := str(hs.get("clue", "")).strip_edges()
	if session.has_method("inspect_hotspot"):
		var res: Variant = session.call("inspect_hotspot", hs)
		if res is Dictionary:
			clue_added = bool((res as Dictionary).get("clue_added", false))
			clue_name = str((res as Dictionary).get("clue", clue_name))
	elif not clue_name.is_empty() and not session.clues.has(clue_name):
		session.clues.append(clue_name)
		clue_added = true
	if DisplayServer.get_name() != "headless":
		var audio: Variant = _ui.get("_audio")
		if is_instance_valid(audio) and (audio as Object).has_method("sfx"):
			(audio as Object).call("sfx", "clue_stamp")
		var fx: Variant = _ui.get("_fx")
		if is_instance_valid(fx):
			if (fx as Object).has_method("play_clue_flash"):
				(fx as Object).call("play_clue_flash")
			if clue_added and not clue_name.is_empty() and (fx as Object).has_method("toast"):
				(fx as Object).call("toast", "勘验获得线索：" + clue_name, "good")
	if _ui.has_method("_save"):
		_ui.call("_save")
	_hud.refresh(session)
	_refresh_status_strip(session, session.current())


func _on_stage_overlay_closed() -> void:
	_close_stage_overlays()
	_sync_overlay_visibility(false)


func _on_case_map_node_selected(target_id: String) -> void:
	if is_instance_valid(_case_map):
		_case_map.visible = false
	_sync_overlay_visibility(false)
	if _ui != null and _ui.get("_fx") is Object and (_ui.get("_fx") as Object).has_method("toast"):
		(_ui.get("_fx") as Object).call("toast", "已标定地点：" + target_id, "info")


func _on_evidence_hidden_note(_doc_id: String, note_txt: String) -> void:
	if _ui != null and _ui.get("_fx") is Object and (_ui.get("_fx") as Object).has_method("toast"):
		(_ui.get("_fx") as Object).call("toast", "紫外显影发现：" + note_txt, "good")


func open_deduction_board() -> void:
	_ensure_built()
	if _ui == null:
		return
	var session: StorySession = _ui.get("_session") as StorySession
	if session == null:
		return
	_close_stage_overlays()
	_dismiss_psych_cutin()
	if is_instance_valid(_cinema_director) and _cinema_director.has_method("clear_intertitle"):
		_cinema_director.call("clear_intertitle", false)
	if not is_instance_valid(_deduction_board):
		_deduction_board = DeductionBoardScript.new() as Control
		_deduction_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_deduction_board.z_index = 20
		if _deduction_board.has_signal("deduction_solved"):
			_deduction_board.connect("deduction_solved", _on_deduction_solved)
		if _deduction_board.has_signal("close_requested"):
			_deduction_board.connect("close_requested", _on_stage_overlay_closed)
		add_child(_deduction_board)
	if _deduction_board.has_method("bind_fx_audio"):
		_deduction_board.call("bind_fx_audio", _ui.get("_fx"), _ui.get("_audio"))
	var deds: Array = session.call("story_deductions") if session.has_method("story_deductions") else (session.story.get("deductions", []) if session.story.get("deductions") is Array else [])
	var solved: Array = session.get("solved_deductions") if session.get("solved_deductions") is Array else []
	if _deduction_board.has_method("setup"):
		_deduction_board.call("setup", session.clues, deds, solved)
	_deduction_board.visible = true
	_sync_overlay_visibility(false)
	UiMotion.animate_modal_in(_deduction_board, 0.24, UiThemeBuilder.motion_enabled(_ui))


func _on_deduction_solved(ded: Dictionary) -> void:
	if _ui == null:
		return
	var session: StorySession = _ui.get("_session") as StorySession
	if session == null:
		return
	var reward := str(ded.get("reward_clue", ded.get("clue", ""))).strip_edges()
	if session.has_method("solve_deduction"):
		var res: Variant = session.call("solve_deduction", ded)
		if res is Dictionary:
			reward = str((res as Dictionary).get("reward_clue", reward))
	elif not reward.is_empty() and not session.clues.has(reward):
		session.clues.append(reward)
	if DisplayServer.get_name() != "headless":
		var audio: Variant = _ui.get("_audio")
		if is_instance_valid(audio) and (audio as Object).has_method("sfx"):
			(audio as Object).call("sfx", "psych_insight")
		var fx: Variant = _ui.get("_fx")
		if is_instance_valid(fx):
			if (fx as Object).has_method("play_clue_flash"):
				(fx as Object).call("play_clue_flash")
			if not reward.is_empty() and (fx as Object).has_method("toast"):
				(fx as Object).call("toast", "推理突破：" + reward, "good")
	if _ui.has_method("_save"):
		_ui.call("_save")
	_hud.refresh(session)
	_refresh_status_strip(session, session.current())


func open_case_map() -> void:
	_ensure_built()
	if _ui == null:
		return
	var session: StorySession = _ui.get("_session") as StorySession
	if session == null:
		return
	_close_stage_overlays()
	_dismiss_psych_cutin()
	if is_instance_valid(_cinema_director) and _cinema_director.has_method("clear_intertitle"):
		_cinema_director.call("clear_intertitle", false)
	if not is_instance_valid(_case_map) and ResourceLoader.exists("res://scripts/ui/case_map.gd"):
		var cm_script := load("res://scripts/ui/case_map.gd")
		if cm_script != null and cm_script.can_instantiate():
			_case_map = cm_script.new() as Control
			_case_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_case_map.z_index = 21
			if _case_map.has_signal("close_requested"):
				_case_map.connect("close_requested", _on_stage_overlay_closed)
			if _case_map.has_signal("node_selected"):
				_case_map.connect("node_selected", _on_case_map_node_selected)
			add_child(_case_map)
	if not is_instance_valid(_case_map):
		return
	var story: Dictionary = session.story if session.story is Dictionary else {}
	var nodes: Array = story.get("map_nodes", []) if story.get("map_nodes") is Array else []
	var evacs: Array = session.call("evacuation_status") if session.has_method("evacuation_status") else []
	if _case_map.has_method("setup_map"):
		_case_map.call("setup_map", str(story.get("id", "")), nodes, session.scene_id, evacs)
	_case_map.visible = true
	_sync_overlay_visibility(false)
	UiMotion.animate_modal_in(_case_map, 0.24, UiThemeBuilder.motion_enabled(_ui))


func open_evidence_inspector(doc: Dictionary = {}) -> void:
	_ensure_built()
	if _ui == null:
		return
	var session: StorySession = _ui.get("_session") as StorySession
	if session == null:
		return
	var target_doc := doc
	if target_doc.is_empty():
		var story: Dictionary = session.story if session.story is Dictionary else {}
		var docs: Variant = story.get("evidence_docs", [])
		if docs is Array and not (docs as Array).is_empty() and (docs as Array)[0] is Dictionary:
			target_doc = (docs as Array)[0]
	if target_doc.is_empty():
		return
	_close_stage_overlays()
	_dismiss_psych_cutin()
	if is_instance_valid(_cinema_director) and _cinema_director.has_method("clear_intertitle"):
		_cinema_director.call("clear_intertitle", false)
	if not is_instance_valid(_evidence_inspector) and ResourceLoader.exists("res://scripts/ui/evidence_inspector.gd"):
		var ei_script := load("res://scripts/ui/evidence_inspector.gd")
		if ei_script != null and ei_script.can_instantiate():
			_evidence_inspector = ei_script.new() as Control
			_evidence_inspector.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_evidence_inspector.z_index = 21
			if _evidence_inspector.has_signal("close_requested"):
				_evidence_inspector.connect("close_requested", _on_stage_overlay_closed)
			if _evidence_inspector.has_signal("hidden_note_revealed"):
				# Fixed 2-arg signal contract: hidden_note_revealed(doc_id: String, note: String)
				_evidence_inspector.connect("hidden_note_revealed", _on_evidence_hidden_note)
			add_child(_evidence_inspector)
	if is_instance_valid(_evidence_inspector) and _evidence_inspector.has_method("open_evidence"):
		_evidence_inspector.call("open_evidence", target_doc)
		_evidence_inspector.visible = true
		_sync_overlay_visibility(false)
		UiMotion.animate_modal_in(_evidence_inspector, 0.24, UiThemeBuilder.motion_enabled(_ui))


func _dismiss_psych_cutin() -> void:
	_psych_cutin_gen += 1
	if _psych_cutin_tween != null and _psych_cutin_tween.is_valid():
		_psych_cutin_tween.kill()
	_psych_cutin_tween = null
	if is_instance_valid(_psych_cutin_node):
		if _psych_cutin_node.get_parent() != null:
			_psych_cutin_node.get_parent().remove_child(_psych_cutin_node)
		_psych_cutin_node.queue_free()
	_psych_cutin_node = null
	var orphan := get_node_or_null("_PsychCutin")
	if orphan != null:
		remove_child(orphan)
		orphan.queue_free()


func _get_psych_vignette_tex(is_mad: bool, accent: Color) -> Texture2D:
	if is_mad and _psych_vig_tex_madness != null:
		return _psych_vig_tex_madness
	if (not is_mad) and _psych_vig_tex_crimson != null:
		return _psych_vig_tex_crimson
	var vig_img := Image.create(4, 128, false, Image.FORMAT_RGBA8)
	for vy in 128:
		var t := float(vy) / 127.0
		var d_edge := absf(t - 0.36)
		var va := clampf(smoothstep(0.32, 0.72, d_edge) * 0.42, 0.0, 0.42)
		var vc := Color(accent.r * 0.38, accent.g * 0.08, accent.b * 0.14, va)
		for vx in 4:
			vig_img.set_pixel(vx, vy, vc)
	var tex := ImageTexture.create_from_image(vig_img)
	if is_mad:
		_psych_vig_tex_madness = tex
	else:
		_psych_vig_tex_crimson = tex
	return tex


func _play_psych_cutin(title_txt: String, sub_txt: String, on_done: Callable = Callable()) -> void:
	# Persona 5 / Limbus / Reverse: 1999 angled -5.8° full-bleed crimson-obsidian eye-slash cut-in.
	# Sweeps cleanly across collarbone/upper-chest (51.5% down) so standing NPC's eyes remain 100% vivid & unobstructed!
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		if on_done.is_valid():
			on_done.call()
		return
	var view_sz := _get_view_size()
	_dismiss_psych_cutin()
	var gen := _psych_cutin_gen

	var is_mad := title_txt.contains("疯狂")
	var accent := Color("#b04cd8") if is_mad else Color("#dc2e45")

	var banner := Control.new()
	banner.name = "_PsychCutin"
	banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner.z_index = 15
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_psych_cutin_node = banner

	# Subtle top/bottom atmospheric vignette (center face stays 100% vivid; cached texture!)
	var edge_vig := TextureRect.new()
	edge_vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge_vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edge_vig.texture = _get_psych_vignette_tex(is_mad, accent)
	edge_vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(edge_vig)

	# Full-bleed angled -5.8° slash ribbon anchored BELOW NPC eyes (51.5% down stage!)
	var band_h := 200.0
	var band_cy := clampf(view_sz.y * 0.515, 560.0, view_sz.y * 0.56)
	var slash_wrap := Control.new()
	slash_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	slash_wrap.offset_left = 0.0
	slash_wrap.offset_right = 0.0
	slash_wrap.offset_top = band_cy - band_h * 0.5
	slash_wrap.offset_bottom = band_cy + band_h * 0.5
	slash_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(slash_wrap)

	var canvas := _PsychSlashCanvas.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.slash_deg = -5.8
	canvas.accent_col = accent
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slash_wrap.add_child(canvas)

	# Tilted display.otf headline & tracked English sub-label aligned with -5.8° slash axis
	var text_pivot := Control.new()
	text_pivot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text_pivot.pivot_offset = Vector2(view_sz.x * 0.5, band_h * 0.5)
	text_pivot.rotation_degrees = -5.8
	text_pivot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slash_wrap.add_child(text_pivot)

	var text_col := VBoxContainer.new()
	text_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.add_theme_constant_override("separation", 2)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_pivot.add_child(text_col)

	var serif := UiThemeBuilder.ui_font(_ui, true)
	var main_lbl := Label.new()
	main_lbl.text = title_txt.trim_suffix("！")
	main_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_lbl.add_theme_font_size_override("font_size", 52)
	main_lbl.add_theme_color_override("font_color", Color("#fff5e6"))
	main_lbl.add_theme_color_override("font_outline_color", Color(accent.r * 0.65, accent.g * 0.14, accent.b * 0.18, 0.96))
	main_lbl.add_theme_constant_override("outline_size", 6)
	main_lbl.add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.05, 0.95))
	main_lbl.add_theme_constant_override("shadow_offset_x", 0)
	main_lbl.add_theme_constant_override("shadow_offset_y", 4)
	if serif != null:
		main_lbl.add_theme_font_override("font", serif)
	main_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(main_lbl)

	if not sub_txt.is_empty():
		var spaced := " ".join(sub_txt.split(""))
		var sub_row := HBoxContainer.new()
		sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
		sub_row.add_theme_constant_override("separation", 12)
		sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.add_child(sub_row)

		for _side in 2:
			if _side == 1:
				var sub_lbl := Label.new()
				sub_lbl.text = spaced
				sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				sub_lbl.add_theme_font_size_override("font_size", 18)
				sub_lbl.add_theme_color_override("font_color", Color("#e2c68c"))
				sub_lbl.add_theme_color_override("font_shadow_color", Color("#0d0c12f4"))
				sub_lbl.add_theme_constant_override("shadow_offset_y", 2)
				sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				sub_row.add_child(sub_lbl)
			var dash := ColorRect.new()
			dash.custom_minimum_size = Vector2(40.0, 2.0)
			dash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dash.color = Color("#e2c68cc8")
			dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sub_row.add_child(dash)

	add_child(banner)
	slash_wrap.pivot_offset = Vector2(view_sz.x * 0.5, band_h * 0.5)
	slash_wrap.scale = Vector2(1.0, 0.28)
	slash_wrap.offset_left = -84.0
	slash_wrap.offset_right = -84.0
	banner.modulate.a = 1.0

	var tw := create_tween().bind_node(banner)
	_psych_cutin_tween = tw
	tw.set_parallel(true)
	tw.tween_property(slash_wrap, "scale:y", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(slash_wrap, "offset_left", 0.0, 0.16).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(slash_wrap, "offset_right", 0.0, 0.16).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)
	tw.tween_interval(0.76)
	tw.set_parallel(true)
	tw.tween_property(banner, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_property(slash_wrap, "scale:y", 0.08, 0.22).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	tw.set_parallel(false)
	tw.tween_callback(_on_psych_cutin_done.bind(gen, on_done))


func _on_psych_cutin_done(gen: int, on_done: Callable) -> void:
	if gen != _psych_cutin_gen:
		return
	_psych_cutin_tween = null
	if is_instance_valid(_psych_cutin_node):
		if _psych_cutin_node.get_parent() != null:
			_psych_cutin_node.get_parent().remove_child(_psych_cutin_node)
		_psych_cutin_node.queue_free()
	_psych_cutin_node = null
	if on_done.is_valid():
		on_done.call()


func _play_madness_onset_banner(mad_title: String) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	if _ui != null:
		var ao: Variant = _ui.get("_audio")
		if is_instance_valid(ao) and (ao as Object).has_method("sfx"):
			(ao as Object).call("sfx", "madness_onset")
		var fx: Variant = _ui.get("_fx")
		if is_instance_valid(fx) and (fx as Object).has_method("shake"):
			(fx as Object).call("shake", 10.0, 0.42)
	_play_psych_cutin("临时疯狂发作", mad_title)


func _clear_container(target: Node) -> void:
	for child: Node in target.get_children():
		target.remove_child(child)
		child.queue_free()
