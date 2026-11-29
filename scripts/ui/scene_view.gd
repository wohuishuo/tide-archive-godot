class_name UiSceneView
extends VBoxContainer
## Main portrait-first gothic scene layout: HUD, 42% art stage + hotspots + speaker portrait, dialogue, choices/combat/pending/ending, and nav bar.

const CaseDesk = preload("res://scripts/case_desk.gd")
const Coach = preload("res://scripts/keeper_coach.gd")
const SceneInspection = preload("res://scripts/scene_inspection.gd")
const VisualSettings = preload("res://scripts/visual_settings.gd")

var _ui: Object
var _built := false

var _left_wing: PanelContainer
var _right_wing: PanelContainer
var _column_frame: PanelContainer
var _column: VBoxContainer

var _hud: UiHud
var _art_frame: PanelContainer
var _art_stage: Control
var _art_rect: TextureRect
var _vignette_rect: TextureRect
var _weather: CPUParticles2D
var _weather_soft_tex: Texture2D
var _weather_rain_tex: Texture2D
var _hotspot_layer: Control
var _hotspot_buttons: Array[Dictionary] = []
var _place_badge: PanelContainer
var _place_label: Label
var _stage_action_btn: Button
var _portrait_frame: PanelContainer
var _portrait_rect: TextureRect

var _middle_scroll: ScrollContainer
var _middle_col: VBoxContainer
var _dialogue_box: UiDialogueBox
var _status_strip: VBoxContainer
var _dice_holder: VBoxContainer
var _pending_panel: PanelContainer
var _ending_panel: PanelContainer
var _combat_view: UiCombatView
var _choice_list: UiChoiceList
var _nav_bar: UiNavBar

var _awaiting_dialogue := false
var _last_art_key := ""


func _ready() -> void:
	_ensure_built()


func build(ui: Object) -> void:
	_ui = ui
	_ensure_built()
	_hud.build(ui)
	_dialogue_box.build(ui)
	_nav_bar.build(ui)


func skip_dialogue() -> void:
	_ensure_built()
	_dialogue_box.skip_to_end()


func get_choice_buttons() -> Array[Button]:
	_ensure_built()
	return _choice_list.get_choice_buttons()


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

	_hud.refresh(session)
	_refresh_art_stage(story, scene, session, motion)
	_refresh_dialogue(story, scene, session, motion)
	_refresh_status_strip(session, scene)
	_refresh_dice(session, animate_roll, motion)
	_refresh_action_area(session, scene, motion)
	_update_layout()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 0)
	resized.connect(_update_layout)

	var theater_row := HBoxContainer.new()
	theater_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theater_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	theater_row.add_theme_constant_override("separation", 0)
	add_child(theater_row)

	var wing_style := UiThemeBuilder.flat_box(Color("#060508c8"), Color.TRANSPARENT, 0, 0, 0, 0)
	_left_wing = PanelContainer.new()
	_left_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_wing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_wing.add_theme_stylebox_override("panel", wing_style)
	theater_row.add_child(_left_wing)

	_column_frame = PanelContainer.new()
	_column_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0b0a0ce8"), UiThemeBuilder.BRASS_DIM, 1, 0, 0, 0))
	theater_row.add_child(_column_frame)

	_column = VBoxContainer.new()
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_theme_constant_override("separation", 6)
	_column_frame.add_child(_column)

	_right_wing = PanelContainer.new()
	_right_wing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_wing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_wing.add_theme_stylebox_override("panel", wing_style)
	theater_row.add_child(_right_wing)

	_hud = UiHud.new()
	_column.add_child(_hud)

	# 42% height clipped scene art container
	_art_frame = PanelContainer.new()
	_art_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art_frame.clip_contents = true
	_art_frame.custom_minimum_size.y = 260
	_art_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(UiThemeBuilder.INK_BLACK, UiThemeBuilder.BRASS, 1, 2, 1, 1))
	_column.add_child(_art_frame)

	_art_stage = Control.new()
	_art_stage.clip_contents = true
	_art_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_art_stage.resized.connect(_reposition_hotspots)
	_art_frame.add_child(_art_stage)

	_art_rect = TextureRect.new()
	_art_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_stage.add_child(_art_rect)

	_vignette_rect = TextureRect.new()
	_vignette_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette_rect.texture = _build_vignette_texture()
	_art_stage.add_child(_vignette_rect)

	_ensure_particle_textures()
	_weather = CPUParticles2D.new()
	_weather.emitting = false
	_weather.visible = false
	_art_stage.add_child(_weather)

	_hotspot_layer = Control.new()
	_hotspot_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hotspot_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_stage.add_child(_hotspot_layer)

	_place_badge = PanelContainer.new()
	_place_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_badge.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0b0a0cd9"), UiThemeBuilder.BRASS, 1, 3, 10, 4))
	_place_badge.position = Vector2(10, 10)
	_art_stage.add_child(_place_badge)

	_place_label = Label.new()
	_place_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_label.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_place_label.add_theme_font_size_override("font_size", 13)
	_place_badge.add_child(_place_label)

	_stage_action_btn = Button.new()
	_stage_action_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_stage_action_btn.offset_left = -106
	_stage_action_btn.offset_top = 8
	_stage_action_btn.offset_right = -10
	_stage_action_btn.offset_bottom = 44
	_stage_action_btn.add_theme_font_size_override("font_size", 13)
	_stage_action_btn.visible = false
	UiThemeBuilder.style_button(_stage_action_btn, "chip", 10, 4)
	_stage_action_btn.pressed.connect(_on_stage_action_pressed)
	_art_stage.add_child(_stage_action_btn)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_portrait_frame.offset_left = 10
	_portrait_frame.offset_top = -114
	_portrait_frame.offset_right = 94
	_portrait_frame.offset_bottom = -10
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(UiThemeBuilder.INK_BLACK, UiThemeBuilder.BRASS, 2, 3, 2, 2))
	_portrait_frame.visible = false
	_art_stage.add_child(_portrait_frame)

	_portrait_rect = TextureRect.new()
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait_rect)

	# Middle scrollable narrative + action container
	_middle_scroll = ScrollContainer.new()
	_middle_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_middle_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_middle_scroll.follow_focus = true
	_column.add_child(_middle_scroll)

	_middle_col = VBoxContainer.new()
	_middle_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle_col.add_theme_constant_override("separation", 8)
	_middle_scroll.add_child(_middle_col)

	_dialogue_box = UiDialogueBox.new()
	_dialogue_box.finished.connect(_on_dialogue_finished)
	_middle_col.add_child(_dialogue_box)

	_status_strip = VBoxContainer.new()
	_status_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_strip.add_theme_constant_override("separation", 4)
	_middle_col.add_child(_status_strip)

	_dice_holder = VBoxContainer.new()
	_dice_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dice_holder.visible = false
	_middle_col.add_child(_dice_holder)

	_pending_panel = PanelContainer.new()
	_pending_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pending_panel.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#190d11f2"), UiThemeBuilder.CRIMSON, 2, 4, 12, 10))
	_pending_panel.visible = false
	_middle_col.add_child(_pending_panel)

	_ending_panel = PanelContainer.new()
	_ending_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ending_panel.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("paper"))
	_ending_panel.visible = false
	_middle_col.add_child(_ending_panel)

	_combat_view = UiCombatView.new()
	_combat_view.visible = false
	_middle_col.add_child(_combat_view)

	_choice_list = UiChoiceList.new()
	_middle_col.add_child(_choice_list)

	_nav_bar = UiNavBar.new()
	_column.add_child(_nav_bar)

	_update_layout()


func _update_layout() -> void:
	if not _built:
		return
	var view_size := _get_view_size()
	var desktop := view_size.x > view_size.y and view_size.x > 760.0
	_left_wing.visible = desktop
	_right_wing.visible = desktop

	if desktop:
		var col_w := clampf(view_size.y * (720.0 / 1280.0), 540.0, 620.0)
		col_w = minf(col_w, maxf(320.0, view_size.x - 32.0))
		_column_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_column_frame.custom_minimum_size.x = col_w
		_column_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0b0a0ce8"), UiThemeBuilder.BRASS_DIM, 1, 0, 0, 0))
	else:
		_column_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_column_frame.custom_minimum_size.x = 0.0
		_column_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0))

	var stage_h := clampf(view_size.y * 0.35, 190.0, 440.0)
	_art_frame.custom_minimum_size.y = stage_h
	_update_weather_bounds()
	_reposition_hotspots()


func _refresh_art_stage(story: Dictionary, scene: Dictionary, session: StorySession, motion: bool) -> void:
	var art_key := VisualSettings.art_key(story, scene)
	if _ui.has_method("_texture"):
		_art_rect.texture = _ui.call("_texture", art_key) as Texture2D

	if art_key != _last_art_key and motion and is_inside_tree():
		_last_art_key = art_key
		_art_rect.modulate.a = 0.72
		var tw := create_tween().bind_node(_art_rect)
		tw.tween_property(_art_rect, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	else:
		_last_art_key = art_key

	# "地点 · 时间" badge
	var place := str(scene.get("place", "")).strip_edges()
	var clock_str := ""
	if session.has_method("clock_enabled") and bool(session.call("clock_enabled")) and session.has_method("clock_text"):
		clock_str = str(session.call("clock_text"))
	var badge_text := place
	if not clock_str.is_empty():
		if badge_text.is_empty():
			badge_text = clock_str
		elif not badge_text.contains(clock_str):
			badge_text = "%s · %s" % [badge_text, clock_str]
	_place_label.text = badge_text
	_place_badge.visible = not badge_text.is_empty()

	# Speaker portrait bottom-left
	var speaker := str(scene.get("speaker", "")).strip_edges()
	var portrait_tex := _resolve_portrait_texture(story, session, speaker)
	if not speaker.is_empty() and portrait_tex != null:
		_portrait_rect.texture = portrait_tex
		_portrait_frame.visible = true
	else:
		_portrait_rect.texture = null
		_portrait_frame.visible = false

	# Inspection hotspots & top-right quick button
	_rebuild_hotspots(scene)
	var is_port: bool = _ui != null and _ui.get("_portrait") == true
	var btn_h := 48.0 if is_port else 34.0
	if scene.has("inspection") and SceneInspection.validate(scene).is_empty():
		_stage_action_btn.text = "勘验现场"
		_stage_action_btn.set_meta("action", "inspect")
		_stage_action_btn.custom_minimum_size = Vector2(98.0, btn_h)
		_stage_action_btn.offset_left = -114
		_stage_action_btn.offset_bottom = 8.0 + btn_h
		_stage_action_btn.visible = true
	elif _ui != null and _ui.get("TRAINING_IDS") is Array and story.get("id", "") in _ui.get("TRAINING_IDS"):
		_stage_action_btn.text = "教练"
		_stage_action_btn.set_meta("action", "coach")
		_stage_action_btn.custom_minimum_size = Vector2(84.0, btn_h)
		_stage_action_btn.offset_left = -98
		_stage_action_btn.offset_bottom = 8.0 + btn_h
		_stage_action_btn.visible = true
	else:
		_stage_action_btn.visible = false

	# Weather particles overlay
	_configure_weather(art_key, str(scene.get("mood", "")), motion)


func _resolve_portrait_texture(story: Dictionary, session: StorySession, speaker: String) -> Texture2D:
	if speaker.is_empty():
		return null
	var candidate_ids: PackedStringArray = []
	var portraits_var: Variant = story.get("portraits", {})
	if portraits_var is Dictionary and (portraits_var as Dictionary).has(speaker):
		candidate_ids.append(str((portraits_var as Dictionary)[speaker]))
	for ch_var: Variant in story.get("characters", []):
		if ch_var is Dictionary and str((ch_var as Dictionary).get("name", "")) == speaker:
			var ch := ch_var as Dictionary
			var pid := str(ch.get("portrait", ch.get("id", "")))
			if not pid.is_empty():
				candidate_ids.append(pid)
	if str(session.investigator.get("name", "")) == speaker:
		var inv_pid := str(session.investigator.get("portrait", session.investigator.get("id", "")))
		if not inv_pid.is_empty():
			candidate_ids.append(inv_pid)

	for raw_pid: String in candidate_ids:
		if raw_pid.is_empty():
			continue
		var candidates := PackedStringArray([raw_pid])
		if not raw_pid.begins_with("cast_"):
			candidates.append("cast_" + raw_pid)
		for pid: String in candidates:
			var path := "res://art/%s.jpg" % pid
			if ResourceLoader.exists(path):
				var res := load(path) as Texture2D
				if res != null:
					return res
			if FileAccess.file_exists(path):
				var img := Image.new()
				var bytes := FileAccess.get_file_as_bytes(path)
				if not bytes.is_empty() and img.load_jpg_from_buffer(bytes) == OK:
					return ImageTexture.create_from_image(img)
		if _ui != null and _ui.has_method("_texture"):
			var tex := _ui.call("_texture", raw_pid) as Texture2D
			if tex != null:
				return tex
	return null


func _rebuild_hotspots(scene: Dictionary) -> void:
	for child: Node in _hotspot_layer.get_children():
		_hotspot_layer.remove_child(child)
		child.queue_free()
	_hotspot_buttons.clear()

	if not scene.has("inspection") or not SceneInspection.validate(scene).is_empty():
		return
	var points: Array = scene.get("inspection", [])
	var scene_id := str(scene.get("id", ""))
	for i in points.size():
		var pt_var: Variant = points[i]
		if not pt_var is Dictionary:
			continue
		var pt: Dictionary = pt_var
		var at_arr: Variant = pt.get("at", [0.5, 0.5])
		if not at_arr is Array or (at_arr as Array).size() < 2:
			continue
		var pin := Button.new()
		var pin_sz := 48.0 if (_ui != null and _ui.get("_portrait") == true) else 38.0
		pin.text = str(i + 1)
		pin.tooltip_text = str(pt.get("title", "勘验点"))
		pin.custom_minimum_size = Vector2(pin_sz, pin_sz)
		pin.add_theme_font_size_override("font_size", 15)
		UiThemeBuilder.style_button(pin, "primary", 6, 4)
		pin.pressed.connect(_on_hotspot_pressed.bind(scene_id, i))
		_hotspot_layer.add_child(pin)
		_hotspot_buttons.append({
			"btn": pin,
			"at": Vector2(float(at_arr[0]), float(at_arr[1])),
			"size": pin_sz,
		})
	_reposition_hotspots()


func _reposition_hotspots() -> void:
	if _hotspot_buttons.is_empty() or not is_instance_valid(_art_stage):
		return
	var box := _art_stage.size
	if box.x <= 0.0 or box.y <= 0.0:
		return
	for item: Dictionary in _hotspot_buttons:
		var btn := item["btn"] as Button
		if not is_instance_valid(btn):
			continue
		var at: Vector2 = item["at"]
		var sz := float(item.get("size", 38.0))
		var pin_size := Vector2(sz, sz)
		var pos := Vector2(at.x * box.x, at.y * box.y) - pin_size * 0.5
		pos.x = clampf(pos.x, 6.0, maxf(6.0, box.x - pin_size.x - 6.0))
		pos.y = clampf(pos.y, 44.0, maxf(44.0, box.y - pin_size.y - 6.0))
		btn.position = pos
		btn.size = pin_size


func _on_stage_action_pressed() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui == null:
		return
	var act := str(_stage_action_btn.get_meta("action", ""))
	if act == "inspect" and _ui.has_method("_inspect_scene"):
		_ui.call("_inspect_scene")
	elif act == "coach":
		Coach.show(_ui)


func _on_hotspot_pressed(scene_id: String, index: int) -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui != null:
		SceneInspection.closeup(_ui, scene_id, index)


func _refresh_dialogue(story: Dictionary, scene: Dictionary, session: StorySession, motion: bool) -> void:
	var prose := ""
	if session.has_method("scene_text"):
		prose = str(session.call("scene_text"))
	else:
		prose = str(scene.get("text", ""))
	if bool(scene.get("personalize", false)):
		prose = prose.replace("{{name}}", str(session.investigator.get("name", ""))).replace("{{role}}", str(session.investigator.get("role", "")))

	var typewriter := true
	var font_size := 18
	var cfg: Variant = _ui.get("_config")
	if cfg is ConfigFile:
		typewriter = bool((cfg as ConfigFile).get_value("accessibility", "typewriter", true))
	if _ui.has_method("_reading_size"):
		font_size = int(_ui.call("_reading_size"))

	var speaker := str(scene.get("speaker", "")).strip_edges()
	if speaker.is_empty():
		speaker = str(scene.get("ending", "")).strip_edges()

	_awaiting_dialogue = true
	_dialogue_box.display(prose, speaker, typewriter, font_size, motion)
	if _dialogue_box.is_finished():
		_awaiting_dialogue = false


func _refresh_status_strip(session: StorySession, scene: Dictionary) -> void:
	_clear_container(_status_strip)

	if session.scene_sanity_loss > 0:
		_add_status_banner("理智动摇：理智 −%d" % session.scene_sanity_loss, UiThemeBuilder.SAN_PURPLE.lightened(0.35), Color("#1b1322"))

	if int(session.active_madness.get("remaining_checks", 0)) > 0:
		_add_status_banner(
			"临时疯狂 · %s（未来 %d 次检定附加惩罚骰）" % [str(session.active_madness.get("title", "")), int(session.active_madness.get("remaining_checks", 0))],
			UiThemeBuilder.CRIMSON_BRIGHT,
			Color("#220e14")
		)

	var wound := session.last_wound
	if not wound.is_empty():
		var applied := int(wound.get("applied", 0))
		var blocked := int(wound.get("blocked", 0))
		var txt := "受伤：生命 −%d%s" % [applied, "（护具抵消 %d）" % blocked if blocked > 0 else ""] if applied > 0 else "护具挡住了全部伤害"
		_add_status_banner(txt, UiThemeBuilder.CRIMSON_BRIGHT if applied > 0 else UiThemeBuilder.TEAL.lightened(0.4), Color("#1e1013"))

	if not session.history.is_empty():
		var action: Variant = session.history.back()
		if action is Dictionary:
			if action.has("deduction"):
				var detail: Variant = action["deduction"]
				var ded_title := str(detail.get("title", "")) if detail is Dictionary else str(detail)
				_add_status_banner("推论成立 · " + ded_title, UiThemeBuilder.BRASS_BRIGHT, Color("#1a1711"))
			var trust_var: Variant = action.get("trust", {})
			if trust_var is Dictionary and not (trust_var as Dictionary).is_empty():
				for contact: Variant in session.story.get("contacts", []):
					if contact is Dictionary and (trust_var as Dictionary).has(contact["id"]):
						_add_status_banner("%s · 信任 %+d" % [str(contact.get("name", "")), int(trust_var[contact["id"]])], UiThemeBuilder.BRASS, Color("#181512"))
			var healed := int(action.get("healed", 0))
			if healed > 0:
				_add_status_banner("治疗恢复 · 生命 +%d" % healed, UiThemeBuilder.TEAL.lightened(0.45), Color("#101b1d"))

	var ev := session.active_event
	if not ev.is_empty():
		var delta := int(ev.get("sanity_applied", 0))
		var suffix := "（理智 %+d）" % delta if delta != 0 else ""
		_add_status_banner("随机事件 · %s：%s%s" % [str(ev.get("title", "")), str(ev.get("text", "")), suffix], UiThemeBuilder.CRIMSON_BRIGHT, Color("#201014"))

	var clue := str(scene.get("clue", "")).strip_edges()
	if not clue.is_empty():
		_add_status_banner("获得线索 · " + clue, UiThemeBuilder.BRASS_BRIGHT, Color("#1a1610"))

	var ev_clue := str(ev.get("clue", "")).strip_edges()
	if not ev_clue.is_empty() and ev_clue != clue:
		_add_status_banner("获得线索 · " + ev_clue, UiThemeBuilder.BRASS_BRIGHT, Color("#1a1610"))


func _add_status_banner(text: String, fg: Color, bg: Color) -> void:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := UiThemeBuilder.flat_box(bg, fg.darkened(0.25), 1, 3, 10, 5)
	style.border_width_left = 3
	box.add_theme_stylebox_override("panel", style)
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_color", fg)
	lbl.add_theme_font_size_override("font_size", 14)
	box.add_child(lbl)
	_status_strip.add_child(box)


func _refresh_dice(session: StorySession, animate_roll: bool, motion: bool) -> void:
	_clear_container(_dice_holder)
	var res := session.last_result
	if res.is_empty():
		_dice_holder.visible = false
		return
	var pending := session.pending_options()
	if not animate_roll and not bool(pending.get("active", false)):
		_dice_holder.visible = false
		return

	_dice_holder.visible = true
	var dice := DicePanel.new()
	dice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dice_holder.add_child(dice)
	var skill_key := str(res.get("skill", ""))
	dice.show_roll(res, UiThemeBuilder.skill_label(session, skill_key), animate_roll and motion)


func _refresh_action_area(session: StorySession, scene: Dictionary, motion: bool) -> void:
	var pending := session.pending_options()
	var is_ending := not str(scene.get("ending", "")).strip_edges().is_empty()
	var in_combat := session.has_method("in_combat") and bool(session.call("in_combat"))

	_pending_panel.visible = false
	_ending_panel.visible = false
	_combat_view.visible = false
	_choice_list.visible = false

	if bool(pending.get("active", false)):
		_build_pending_panel(session, pending)
		_pending_panel.visible = true
		return

	if is_ending:
		if _ui != null:
			CaseDesk.record_ending(_ui)
		_build_ending_panel(session, scene)
		_ending_panel.visible = true
		return

	if in_combat:
		_combat_view.render(_ui, session)
		return

	_choice_list.render(_ui, session, motion)
	_choice_list.visible = not _awaiting_dialogue


func _on_dialogue_finished() -> void:
	_awaiting_dialogue = false
	if _ui == null:
		return
	var session_var: Variant = _ui.get("_session")
	if not session_var is StorySession:
		return
	var session := session_var as StorySession
	var pending := session.pending_options()
	var is_ending := not str(session.current().get("ending", "")).strip_edges().is_empty()
	var in_combat := session.has_method("in_combat") and bool(session.call("in_combat"))
	if not bool(pending.get("active", false)) and not is_ending and not in_combat:
		_choice_list.visible = true


func _build_pending_panel(session: StorySession, pending: Dictionary) -> void:
	_clear_container(_pending_panel)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	_pending_panel.add_child(col)

	var title := Label.new()
	title.text = "检定未通过 · 待决抉择"
	title.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	title.add_theme_font_size_override("font_size", 16)
	col.add_child(title)

	var hint := Label.new()
	var luck_cost := int(pending.get("luck_cost", 0))
	hint.text = "当前幸运 %d（改判需 %d 点）。孤注一掷可重掷一次，但再次失败将承受更重代价。" % [int(pending.get("luck", session.luck)), luck_cost]
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	hint.add_theme_font_size_override("font_size", 13)
	col.add_child(hint)

	var btn_accept := Button.new()
	btn_accept.text = "接受失败"
	btn_accept.custom_minimum_size.y = 48
	btn_accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeBuilder.style_button(btn_accept, "normal", 12, 8)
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
	btn_luck.custom_minimum_size.y = 48
	btn_luck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeBuilder.style_button(btn_luck, "primary" if not btn_luck.disabled else "normal", 12, 8)
	btn_luck.pressed.connect(_resolve_pending.bind("luck"))
	col.add_child(btn_luck)

	var btn_push := Button.new()
	btn_push.text = "孤注一掷"
	btn_push.disabled = not bool(pending.get("can_push", false))
	btn_push.custom_minimum_size.y = 48
	btn_push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeBuilder.style_button(btn_push, "normal", 12, 8)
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
	var eval := session.evaluation()

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	_ending_panel.add_child(col)

	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_constant_override("separation", 12)
	col.add_child(header)

	var rank := str(eval.get("rank", "C"))
	var rank_box := PanelContainer.new()
	rank_box.custom_minimum_size = Vector2(62, 62)
	var rank_col := UiThemeBuilder.BRASS_BRIGHT if rank in ["S", "A"] else (UiThemeBuilder.TEAL.lightened(0.4) if rank == "B" else UiThemeBuilder.CRIMSON_BRIGHT)
	rank_box.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0b0a0c"), rank_col, 2, 6, 8, 6))
	header.add_child(rank_box)

	var rank_lbl := Label.new()
	rank_lbl.text = rank
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rank_lbl.add_theme_color_override("font_color", rank_col)
	rank_lbl.add_theme_font_size_override("font_size", 32)
	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null:
		rank_lbl.add_theme_font_override("font", serif)
	rank_box.add_child(rank_lbl)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 3)
	header.add_child(info_col)

	var end_title := Label.new()
	end_title.text = "结案结局 · " + str(scene.get("ending", "终局"))
	end_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_title.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	end_title.add_theme_font_size_override("font_size", 20)
	if serif != null:
		end_title.add_theme_font_override("font", serif)
	info_col.add_child(end_title)

	var stats_lbl := Label.new()
	stats_lbl.text = "线索 %d/%d  ·  推论 %d  ·  理智 %d  ·  生命 %d  ·  行动 %d 步" % [
		int(eval.get("clues", 0)),
		int(eval.get("clue_total", 0)),
		int(eval.get("deductions", 0)),
		int(eval.get("sanity", 0)),
		int(eval.get("hp", 0)),
		int(eval.get("steps", 0)),
	]
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	stats_lbl.add_theme_font_size_override("font_size", 14)
	info_col.add_child(stats_lbl)

	var weapon_lbl := Label.new()
	var w_info := _ending_weapon_summary(session)
	weapon_lbl.text = w_info
	weapon_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	weapon_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
	weapon_lbl.add_theme_font_size_override("font_size", 13)
	info_col.add_child(weapon_lbl)

	var btn_grid := GridContainer.new()
	btn_grid.columns = 2
	btn_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_grid.add_theme_constant_override("h_separation", 8)
	btn_grid.add_theme_constant_override("v_separation", 8)
	col.add_child(btn_grid)

	var btn_replay := Button.new()
	btn_replay.text = "再来一局"
	btn_replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_replay.custom_minimum_size.y = 48
	UiThemeBuilder.style_button(btn_replay, "primary", 10, 6)
	btn_replay.pressed.connect(func() -> void:
		UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
		if _ui != null and _ui.has_method("_replay_case"):
			_ui.call("_replay_case")
	)
	btn_grid.add_child(btn_replay)

	var btn_desk := Button.new()
	btn_desk.text = "结案柜"
	btn_desk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_desk.custom_minimum_size.y = 48
	UiThemeBuilder.style_button(btn_desk, "normal", 10, 6)
	btn_desk.pressed.connect(func() -> void:
		UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
		if _ui != null:
			CaseDesk.endings(_ui)
	)
	btn_grid.add_child(btn_desk)

	var btn_journal := Button.new()
	btn_journal.text = "调查笔记"
	btn_journal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_journal.custom_minimum_size.y = 48
	UiThemeBuilder.style_button(btn_journal, "normal", 10, 6)
	btn_journal.pressed.connect(func() -> void:
		UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
		if _ui != null and _ui.has_method("_show_journal"):
			_ui.call("_show_journal")
	)
	btn_grid.add_child(btn_journal)

	var btn_home := Button.new()
	btn_home.text = "返回标题"
	btn_home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_home.custom_minimum_size.y = 48
	UiThemeBuilder.style_button(btn_home, "normal", 10, 6)
	btn_home.pressed.connect(func() -> void:
		UiThemeBuilder.play_ui_sfx(_ui, "ui_click")
		if _ui != null and _ui.has_method("_return_home"):
			_ui.call("_return_home")
	)
	btn_grid.add_child(btn_home)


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


func _configure_weather(art_key: String, mood: String, motion: bool) -> void:
	if not is_instance_valid(_weather):
		return
	if _ui != null and _ui.get("_fx") != null:
		_weather.emitting = false
		_weather.visible = false
		return
	if not motion:
		_weather.emitting = false
		_weather.visible = false
		return

	var kind := "none"
	if art_key in ["echo_arrival", "echo_bunks", "glass_courtyard", "epilogue_hall"] or mood == "tense":
		kind = "rain"
	elif art_key.begins_with("ferry_") or art_key.begins_with("bell_fog") or mood == "eerie":
		kind = "fog"
	elif art_key.begins_with("archive") or art_key.begins_with("glass_") or art_key.begins_with("ward_"):
		kind = "dust"

	if kind == "none":
		_weather.emitting = false
		_weather.visible = false
		return

	_weather.visible = true
	_weather.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_weather.local_coords = true
	match kind:
		"rain":
			_weather.texture = _weather_rain_tex
			_weather.amount = 36
			_weather.lifetime = 0.75
			_weather.direction = Vector2(-0.14, 1.0)
			_weather.spread = 4.0
			_weather.gravity = Vector2(0.0, 90.0)
			_weather.initial_velocity_min = 460.0
			_weather.initial_velocity_max = 620.0
			_weather.scale_amount_min = 0.7
			_weather.scale_amount_max = 1.1
			_weather.color = Color(0.68, 0.78, 0.82, 0.25)
		"fog":
			_weather.texture = _weather_soft_tex
			_weather.amount = 10
			_weather.lifetime = 5.0
			_weather.direction = Vector2(1.0, 0.04)
			_weather.spread = 15.0
			_weather.gravity = Vector2.ZERO
			_weather.initial_velocity_min = 14.0
			_weather.initial_velocity_max = 28.0
			_weather.scale_amount_min = 4.5
			_weather.scale_amount_max = 8.5
			_weather.color = Color(0.75, 0.82, 0.82, 0.08)
		"dust":
			_weather.texture = _weather_soft_tex
			_weather.amount = 16
			_weather.lifetime = 4.5
			_weather.direction = Vector2(0.2, -0.4)
			_weather.spread = 180.0
			_weather.gravity = Vector2(0.0, -4.0)
			_weather.initial_velocity_min = 5.0
			_weather.initial_velocity_max = 14.0
			_weather.scale_amount_min = 0.16
			_weather.scale_amount_max = 0.34
			_weather.color = Color(0.88, 0.78, 0.56, 0.22)
	_update_weather_bounds()
	_weather.emitting = true


func _update_weather_bounds() -> void:
	if not is_instance_valid(_weather) or not is_instance_valid(_art_stage):
		return
	var s := _art_stage.size
	if s.x <= 0.0 or s.y <= 0.0:
		s = Vector2(540.0, 320.0)
	_weather.position = Vector2(s.x * 0.5, s.y * 0.35)
	_weather.emission_rect_extents = Vector2(s.x * 0.55, s.y * 0.45)


func _ensure_particle_textures() -> void:
	if _weather_soft_tex == null:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		var c := Vector2(7.5, 7.5)
		for y in 16:
			for x in 16:
				var d := Vector2(x, y).distance_to(c) / 7.5
				var a := clampf(1.0 - d * d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
		_weather_soft_tex = ImageTexture.create_from_image(img)
	if _weather_rain_tex == null:
		var rimg := Image.create(3, 20, false, Image.FORMAT_RGBA8)
		for y in 20:
			var a := sin((float(y) / 19.0) * PI)
			for x in 3:
				rimg.set_pixel(x, y, Color(1.0, 1.0, 1.0, a if x == 1 else a * 0.4))
		_weather_rain_tex = ImageTexture.create_from_image(rimg)


func _build_vignette_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.42, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(0.043, 0.039, 0.047, 0.0),
		Color(0.043, 0.039, 0.047, 0.05),
		Color(0.043, 0.039, 0.047, 0.48),
		Color(0.043, 0.039, 0.047, 0.88),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.46)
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
