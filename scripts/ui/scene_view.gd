class_name UiSceneView
extends Control
## Persistent full-screen portrait Galgame stage: Ken Burns cover backdrop, ink transition, rain-glass shader, 2-slot feathered sprites, HUD, QuickMenu, 30% DialogueBox, centered Choices/Combat/Pending/Ending, and CG overlay.

const RAIN_GLASS_SHADER := preload("res://art/rain_glass.gdshader")
const CaseDesk = preload("res://scripts/case_desk.gd")
const VisualSettings = preload("res://scripts/visual_settings.gd")

var _ui: Object
var _built := false

var _bg_stage: Control
var _art_rect: TextureRect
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
var _stage_tap_catcher: Control
var _ui_column: VBoxContainer

var _hud: UiHud
var _middle_stage: Control
var _status_strip: VBoxContainer
var _onboarding_bar: PanelContainer
var _onboarding_label: Label

var _choice_overlay: PanelContainer
var _choice_scroll: SmoothScroll
var _choice_center: VBoxContainer
var _choice_list: UiChoiceList

var _action_overlay: PanelContainer
var _action_scroll: SmoothScroll
var _action_col: VBoxContainer
var _dice_panel: DicePanel
var _pending_panel: PanelContainer
var _ending_panel: PanelContainer
var _combat_view: UiCombatView

var _quick_menu: UiQuickMenu
var _dialogue_box: UiDialogueBox

var _cg_overlay: Control
var _cg_rect: TextureRect
var _cg_caption: Label
var _cg_visible := false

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


func build(ui: Object) -> void:
	_ui = ui
	_ensure_built()
	_hud.build(ui)
	_quick_menu.build(ui)
	_dialogue_box.build(ui)
	_sprite_stage.setup(ui)
	_update_layout()


func reset_for_new_session() -> void:
	_ensure_built()
	_last_art_key = ""
	_last_scene_id = ""
	_last_scene_sig = ""
	_last_cg_id = ""
	_set_auto_mode(false)
	_set_skip_mode(false)
	_set_ui_hidden(false)
	hide_cg(false)
	_sprite_stage.clear_immediate()
	_hud.reset_scene_tracking()
	_transition.stop()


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
	_last_cg_id = clean
	_cg_rect.texture = tex
	_cg_visible = true
	_cg_overlay.visible = true
	_cg_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_set_auto_mode(false)
	_set_skip_mode(false)
	if motion and DisplayServer.get_name() != "headless" and is_inside_tree():
		_cg_overlay.modulate.a = 0.0
		var tw := create_tween().bind_node(_cg_overlay)
		tw.tween_property(_cg_overlay, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	else:
		_cg_overlay.modulate.a = 1.0


func hide_cg(motion: bool = true) -> void:
	_ensure_built()
	if not _cg_visible and not _cg_overlay.visible:
		return
	_cg_visible = false
	_last_cg_id = ""
	_cg_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if motion and DisplayServer.get_name() != "headless" and is_inside_tree():
		var tw := create_tween().bind_node(_cg_overlay)
		tw.tween_property(_cg_overlay, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			if not _cg_visible:
				_cg_overlay.visible = false
				_cg_rect.texture = null
		)
	else:
		_cg_overlay.visible = false
		_cg_rect.texture = null
		_cg_overlay.modulate.a = 1.0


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
	_last_scene_sig = scene_sig
	_last_scene_id = session.scene_id

	_hud.refresh(session)
	_refresh_art_stage(story, scene, session, motion, fx_tier, is_new_beat, scene_changed)

	if is_new_beat:
		_refresh_dialogue(story, scene, session, motion, scene_changed)
	else:
		refresh_dialogue_style()

	_refresh_status_strip(session, scene)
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

	# Tap anywhere on open stage to advance/skip dialogue
	_stage_tap_catcher = Control.new()
	_stage_tap_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_tap_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage_tap_catcher.gui_input.connect(_on_stage_gui_input)
	_stage_root.add_child(_stage_tap_catcher)

	_ui_column = VBoxContainer.new()
	_ui_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_column.add_theme_constant_override("separation", 4)
	_ui_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_root.add_child(_ui_column)

	_hud = UiHud.new()
	_ui_column.add_child(_hud)

	_middle_stage = Control.new()
	_middle_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_middle_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_column.add_child(_middle_stage)

	_status_strip = VBoxContainer.new()
	_status_strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_status_strip.offset_left = 10
	_status_strip.offset_right = -10
	_status_strip.offset_top = 6
	_status_strip.add_theme_constant_override("separation", 4)
	_status_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_middle_stage.add_child(_status_strip)

	# First-time onboarding tip floating above QuickMenu without obstructing sprites
	_onboarding_bar = PanelContainer.new()
	_onboarding_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_onboarding_bar.offset_left = 12
	_onboarding_bar.offset_right = -12
	_onboarding_bar.offset_top = -90
	_onboarding_bar.offset_bottom = -6
	_onboarding_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_onboarding_bar.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0c0a0fe6"), UiThemeBuilder.BRASS, 1, 8, 14, 10))
	_onboarding_bar.visible = false
	_onboarding_bar.gui_input.connect(_on_onboarding_gui_input)
	_middle_stage.add_child(_onboarding_bar)

	var onb_row := HBoxContainer.new()
	onb_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	onb_row.add_theme_constant_override("separation", 10)
	onb_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_onboarding_bar.add_child(onb_row)

	_onboarding_label = Label.new()
	_onboarding_label.text = "轻触屏幕推进对话 · 快进只跳过已读 · 右上角菜单可看线索与行囊"
	_onboarding_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_onboarding_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_onboarding_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_onboarding_label.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_onboarding_label.add_theme_font_size_override("font_size", 24)
	_onboarding_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	onb_row.add_child(_onboarding_label)

	var onb_btn := Button.new()
	onb_btn.text = "知道了"
	onb_btn.custom_minimum_size = Vector2(104, 60)
	onb_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	onb_btn.add_theme_font_size_override("font_size", 20)
	UiThemeBuilder.style_button(onb_btn, "primary", 14, 6)
	onb_btn.pressed.connect(_dismiss_onboarding_hint)
	onb_row.add_child(onb_btn)

	# Centered floating choices overlay
	_choice_overlay = PanelContainer.new()
	_choice_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_choice_overlay.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#05040888"), Color.TRANSPARENT, 0, 0, 14, 12))
	_choice_overlay.visible = false
	_middle_stage.add_child(_choice_overlay)

	_choice_scroll = SmoothScroll.new()
	_choice_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_choice_overlay.add_child(_choice_scroll)

	_choice_center = VBoxContainer.new()
	_choice_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_choice_center.alignment = BoxContainer.ALIGNMENT_CENTER
	_choice_center.add_theme_constant_override("separation", 10)
	_choice_scroll.add_child(_choice_center)

	_choice_list = UiChoiceList.new()
	_choice_center.add_child(_choice_list)

	# Centered pending/dice/combat/ending overlay
	_action_overlay = PanelContainer.new()
	_action_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_action_overlay.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0504089e"), Color.TRANSPARENT, 0, 0, 14, 12))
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

	_dice_panel = DicePanel.new()
	_dice_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dice_panel.visible = false
	_action_col.add_child(_dice_panel)

	_pending_panel = PanelContainer.new()
	_pending_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pending_panel.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#190d11f5"), UiThemeBuilder.CRIMSON, 2, 6, 16, 14))
	_pending_panel.visible = false
	_action_col.add_child(_pending_panel)

	_ending_panel = PanelContainer.new()
	_ending_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ending_panel.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("paper"))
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

	var cg_bg := ColorRect.new()
	cg_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cg_bg.color = Color("#040307f2")
	cg_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_overlay.add_child(cg_bg)

	_cg_rect = TextureRect.new()
	_cg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_overlay.add_child(_cg_rect)

	var cg_hint_wrap := MarginContainer.new()
	cg_hint_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	cg_hint_wrap.offset_top = -72
	cg_hint_wrap.add_theme_constant_override("margin_bottom", 20)
	cg_hint_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_overlay.add_child(cg_hint_wrap)

	var cg_hint_center := CenterContainer.new()
	cg_hint_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cg_hint_wrap.add_child(cg_hint_center)

	var cg_pill := PanelContainer.new()
	cg_pill.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#09080ccc"), UiThemeBuilder.BRASS, 1, 6, 18, 8))
	cg_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cg_hint_center.add_child(cg_pill)

	_cg_caption = Label.new()
	_cg_caption.text = "点击画面继续"
	_cg_caption.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_cg_caption.add_theme_font_size_override("font_size", 24)
	_cg_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cg_pill.add_child(_cg_caption)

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

	var dlg_h := clampf(view_size.y * 0.285, 210.0, 260.0) if desktop else clampf(view_size.y * 0.275, 310.0, 384.0)
	_dialogue_box.custom_minimum_size.y = dlg_h
	_quick_menu.refresh_layout()

	# Position SpriteStage cleanly above QuickMenu + DialogueBox, below top HUD
	var top_offset := 96.0 if desktop else 112.0
	var bottom_offset := dlg_h + _quick_menu.custom_minimum_size.y
	_sprite_stage.position = Vector2(0.0, top_offset)
	_sprite_stage.size = Vector2(col_w, maxf(240.0, view_size.y - top_offset - bottom_offset + 28.0))

	if is_instance_valid(_art_rect):
		_art_rect.pivot_offset = view_size * 0.5
	if is_instance_valid(_onboarding_label):
		_onboarding_label.add_theme_font_size_override("font_size", 18 if desktop else 24)


func _refresh_art_stage(story: Dictionary, scene: Dictionary, session: StorySession, motion: bool, fx_tier: String, is_new_beat: bool, scene_changed: bool) -> void:
	var art_key := VisualSettings.art_key(story, scene)
	if _ui.has_method("_texture"):
		_art_rect.texture = _ui.call("_texture", art_key) as Texture2D

	var art_changed := art_key != _last_art_key
	_last_art_key = art_key

	if art_changed:
		_transition.play_reveal(motion, fx_tier, 0.42)
		_start_ken_burns(motion, fx_tier)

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
			_sprite_stage.clear_immediate()
			var spk := str(scene.get("speaker", "")).strip_edges()
			var spk_id := _sprite_stage.resolve_speaker_id(spk, story, session)
			if not spk_id.is_empty() and scene_cg.is_empty():
				_sprite_stage.show_character(spk_id, "center", motion)

	var speaker := str(scene.get("speaker", "")).strip_edges()
	_sprite_stage.set_speaker(speaker, story, session, motion)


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
	if _dialogue_box.is_finished():
		_awaiting_dialogue = false


func _on_dialogue_page_changed(_page: int, _total: int, commands: Array, instant: bool = false) -> void:
	if _ui == null:
		return
	var session_var: Variant = _ui.get("_session")
	if not session_var is StorySession:
		return
	var session := session_var as StorySession
	var scene := session.current()
	var story: Dictionary = session.story if session.story is Dictionary else {}
	StageDirector.execute_commands(commands, _ui, self, _sprite_stage, scene, instant)
	_sprite_stage.set_speaker(str(scene.get("speaker", "")), story, session, UiThemeBuilder.motion_enabled(_ui) and not instant)
	if not instant:
		_schedule_auto_or_skip()


func _on_dialogue_finished() -> void:
	_awaiting_dialogue = false
	_schedule_auto_or_skip()
	_sync_overlay_visibility()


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
	_clear_container(_status_strip)

	if session.scene_sanity_loss > 0:
		_add_status_banner("理智动摇：理智 −%d" % session.scene_sanity_loss, UiThemeBuilder.SAN_PURPLE.lightened(0.35), Color("#1b1322e0"))

	if int(session.active_madness.get("remaining_checks", 0)) > 0:
		_add_status_banner(
			"临时疯狂 · %s（未来 %d 次检定附加惩罚骰）" % [str(session.active_madness.get("title", "")), int(session.active_madness.get("remaining_checks", 0))],
			UiThemeBuilder.CRIMSON_BRIGHT,
			Color("#220e14e0")
		)

	var wound := session.last_wound
	if not wound.is_empty():
		var applied := int(wound.get("applied", 0))
		var blocked := int(wound.get("blocked", 0))
		var txt := "受伤：生命 −%d%s" % [applied, "（护具抵消 %d）" % blocked if blocked > 0 else ""] if applied > 0 else "护具挡住了全部伤害"
		_add_status_banner(txt, UiThemeBuilder.CRIMSON_BRIGHT if applied > 0 else UiThemeBuilder.TEAL.lightened(0.4), Color("#1e1013e0"))

	if not session.history.is_empty():
		var action: Variant = session.history.back()
		if action is Dictionary:
			if action.has("deduction"):
				var detail: Variant = action["deduction"]
				var ded_title := str(detail.get("title", "")) if detail is Dictionary else str(detail)
				_add_status_banner("推论成立 · " + ded_title, UiThemeBuilder.BRASS_BRIGHT, Color("#1a1711e0"))
			var healed := int(action.get("healed", 0))
			if healed > 0:
				_add_status_banner("治疗恢复 · 生命 +%d" % healed, UiThemeBuilder.TEAL.lightened(0.45), Color("#101b1de0"))

	var ev := session.active_event
	if not ev.is_empty():
		var delta := int(ev.get("sanity_applied", 0))
		var suffix := "（理智 %+d）" % delta if delta != 0 else ""
		_add_status_banner("随机事件 · %s：%s%s" % [str(ev.get("title", "")), str(ev.get("text", "")), suffix], UiThemeBuilder.CRIMSON_BRIGHT, Color("#201014e0"))

	var clue := str(scene.get("clue", "")).strip_edges()
	if not clue.is_empty():
		_add_status_banner("获得线索 · " + clue, UiThemeBuilder.BRASS_BRIGHT, Color("#1a1610e0"))

	var ev_clue := str(ev.get("clue", "")).strip_edges()
	if not ev_clue.is_empty() and ev_clue != clue:
		_add_status_banner("获得线索 · " + ev_clue, UiThemeBuilder.BRASS_BRIGHT, Color("#1a1610e0"))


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
	_onboarding_bar.visible = not seen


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
	var style := UiThemeBuilder.flat_box(bg, fg.darkened(0.25), 1, 4, 12, 6)
	style.border_width_left = 3
	box.add_theme_stylebox_override("panel", style)
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_color", fg)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lbl)
	_status_strip.add_child(box)


func _refresh_dice(session: StorySession, animate_roll: bool, motion: bool) -> void:
	var res := session.last_result
	if res.is_empty():
		_dice_panel.visible = false
		return
	var pending := session.pending_options()
	if not animate_roll and not bool(pending.get("active", false)):
		_dice_panel.visible = false
		return

	_dice_panel.visible = true
	var skill_key := str(res.get("skill", ""))
	_dice_panel.show_roll(res, UiThemeBuilder.skill_label(session, skill_key), animate_roll and motion)


func _refresh_action_area(session: StorySession, scene: Dictionary, motion: bool) -> void:
	var pending := session.pending_options()
	var is_ending := not str(scene.get("ending", "")).strip_edges().is_empty()
	var in_combat := session.has_method("in_combat") and bool(session.call("in_combat"))

	_pending_panel.visible = false
	_ending_panel.visible = false
	_combat_view.visible = false

	if bool(pending.get("active", false)):
		_place_dice_panel(true)
		_build_pending_panel(session, pending)
		_pending_panel.visible = true
		_choice_overlay.visible = false
		_action_overlay.visible = true
		return

	if is_ending:
		_place_dice_panel(true)
		if _ui != null:
			CaseDesk.record_ending(_ui)
		_build_ending_panel(session, scene)
		_ending_panel.visible = true
		_choice_overlay.visible = false
		_action_overlay.visible = true
		return

	if in_combat:
		_place_dice_panel(true)
		_combat_view.render(_ui, session)
		_choice_overlay.visible = false
		_action_overlay.visible = true
		return

	_place_dice_panel(false)
	_choice_list.render(_ui, session, motion)
	_choice_scroll.scroll_to_top()
	_sync_overlay_visibility()


func _place_dice_panel(in_action: bool) -> void:
	if not is_instance_valid(_dice_panel):
		return
	var target: Control = _action_col if in_action else _choice_center
	if not is_instance_valid(target):
		return
	if _dice_panel.get_parent() != target:
		if _dice_panel.get_parent() != null:
			_dice_panel.get_parent().remove_child(_dice_panel)
		target.add_child(_dice_panel)
	target.move_child(_dice_panel, 0)


func _sync_overlay_visibility() -> void:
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
	_action_overlay.visible = has_special
	_choice_overlay.visible = (not has_special) and (not _awaiting_dialogue)
	if (has_special or not _awaiting_dialogue) and is_instance_valid(_onboarding_bar):
		var cfg: Variant = _ui.get("_config")
		var seen := cfg is ConfigFile and bool((cfg as ConfigFile).get_value("onboarding", "onboarding_hint_seen", false))
		_onboarding_bar.visible = (not seen) and (not has_special) and _awaiting_dialogue


func _build_pending_panel(session: StorySession, pending: Dictionary) -> void:
	_clear_container(_pending_panel)
	var is_port: bool = _ui == null or bool(_ui.get("_portrait"))
	var btn_h := 88.0 if is_port else 50.0
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	_pending_panel.add_child(col)

	var title := Label.new()
	title.text = "检定未通过 · 待决抉择"
	title.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	title.add_theme_font_size_override("font_size", 24)
	col.add_child(title)

	var hint := Label.new()
	var luck_cost := int(pending.get("luck_cost", 0))
	hint.text = "当前幸运 %d（改判需 %d 点）。孤注一掷可重掷一次，但再次失败将承受更重代价。" % [int(pending.get("luck", session.luck)), luck_cost]
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	hint.add_theme_font_size_override("font_size", 24 if is_port else 18)
	col.add_child(hint)

	var btn_accept := Button.new()
	btn_accept.text = "接受失败"
	btn_accept.custom_minimum_size.y = btn_h
	btn_accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_accept.add_theme_font_size_override("font_size", 24 if is_port else 18)
	UiThemeBuilder.style_button(btn_accept, "normal", 14, 8)
	btn_accept.pressed.connect(_resolve_pending.bind("accept"))
	col.add_child(btn_accept)

	var luck_rem := int(pending.get("luck", session.luck))
	var btn_luck := Button.new()
	if bool(pending.get("can_luck", false)):
		btn_luck.text = "花费幸运 %d 点（剩余 %d）" % [luck_cost, luck_rem]
	elif luck_cost > 0:
		btn_luck.text = "花费幸运 %d 点（剩余 %d · 不足）" % [luck_cost, luck_rem]
	else:
		btn_luck.text = "幸运改判不可用"
	btn_luck.disabled = not bool(pending.get("can_luck", false))
	btn_luck.custom_minimum_size.y = btn_h
	btn_luck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_luck.add_theme_font_size_override("font_size", 24 if is_port else 18)
	UiThemeBuilder.style_button(btn_luck, "primary" if not btn_luck.disabled else "normal", 14, 8)
	btn_luck.pressed.connect(_resolve_pending.bind("luck"))
	col.add_child(btn_luck)

	var btn_push := Button.new()
	btn_push.text = "孤注一掷"
	btn_push.disabled = not bool(pending.get("can_push", false))
	btn_push.custom_minimum_size.y = btn_h
	btn_push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_push.add_theme_font_size_override("font_size", 24 if is_port else 18)
	UiThemeBuilder.style_button(btn_push, "normal", 14, 8)
	btn_push.pressed.connect(_resolve_pending.bind("push"))
	col.add_child(btn_push)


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
	var btn_h := 88.0 if is_port else 50.0
	var eval := session.evaluation()

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	_ending_panel.add_child(col)

	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_constant_override("separation", 12)
	col.add_child(header)

	var rank := str(eval.get("rank", "C"))
	var rank_box := PanelContainer.new()
	rank_box.custom_minimum_size = Vector2(72, 72)
	var rank_col := UiThemeBuilder.BRASS_BRIGHT if rank in ["S", "A"] else (UiThemeBuilder.TEAL.lightened(0.4) if rank == "B" else UiThemeBuilder.CRIMSON_BRIGHT)
	rank_box.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0b0a0c"), rank_col, 2, 6, 8, 6))
	header.add_child(rank_box)

	var rank_lbl := Label.new()
	rank_lbl.text = rank
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rank_lbl.add_theme_color_override("font_color", rank_col)
	rank_lbl.add_theme_font_size_override("font_size", 36)
	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null:
		rank_lbl.add_theme_font_override("font", serif)
	rank_box.add_child(rank_lbl)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 4)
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
	stats_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	stats_lbl.add_theme_font_size_override("font_size", 24 if is_port else 18)
	info_col.add_child(stats_lbl)

	var weapon_lbl := Label.new()
	weapon_lbl.text = _ending_weapon_summary(session)
	weapon_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	weapon_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
	weapon_lbl.add_theme_font_size_override("font_size", 18)
	info_col.add_child(weapon_lbl)

	var btn_grid := GridContainer.new()
	btn_grid.columns = 2
	btn_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_grid.add_theme_constant_override("h_separation", 8)
	btn_grid.add_theme_constant_override("v_separation", 8)
	col.add_child(btn_grid)

	var btn_replay := _ending_btn("再来一局", "primary", btn_h, is_port, func() -> void:
		UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
		if _ui != null and _ui.has_method("_replay_case"):
			_ui.call("_replay_case")
	)
	btn_grid.add_child(btn_replay)

	var btn_desk := _ending_btn("结案柜", "normal", btn_h, is_port, func() -> void:
		UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
		if _ui != null:
			CaseDesk.endings(_ui)
	)
	btn_grid.add_child(btn_desk)

	var btn_journal := _ending_btn("调查笔记", "normal", btn_h, is_port, func() -> void:
		UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
		if _ui != null and _ui.has_method("_show_journal"):
			_ui.call("_show_journal")
	)
	btn_grid.add_child(btn_journal)

	var btn_home := _ending_btn("返回标题", "normal", btn_h, is_port, func() -> void:
		UiThemeBuilder.play_ui_sfx(_ui, "ui_click")
		if _ui != null and _ui.has_method("_return_home"):
			_ui.call("_return_home")
	)
	btn_grid.add_child(btn_home)


func _ending_btn(caption: String, variant: String, height: float, is_port: bool, action: Callable) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = height
	btn.add_theme_font_size_override("font_size", 24 if is_port else 18)
	UiThemeBuilder.style_button(btn, variant, 10, 6)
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


func _get_view_size() -> Vector2:
	if is_inside_tree() and get_viewport() != null:
		var r := get_viewport().get_visible_rect().size
		if r.x > 0.0 and r.y > 0.0:
			return r
	return size if size.x > 0.0 else Vector2(720.0, 1280.0)


func _clear_container(target: Node) -> void:
	for child: Node in target.get_children():
		target.remove_child(child)
		child.queue_free()
