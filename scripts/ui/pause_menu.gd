class_name UiPauseMenu
extends RefCounted
## Tactile dark-gothic archival pause menu over ui_pause_bg.jpg with corner filigree,
## 100% unified 3D forged metallic medallions (zero flat SVGs), sectioned ornate divider,
## UiMotion cascade/recoil, and >=64px mobile touch targets.

const CaseDesk = preload("res://scripts/case_desk.gd")
const CharacterPanel = preload("res://scripts/character_panel.gd")
const LoadoutPanel = preload("res://scripts/loadout_panel.gd")
const TimelinePanel = preload("res://scripts/timeline_panel.gd")
const RulesReference = preload("res://scripts/rules_reference.gd")

static var _last_thumb_key := ""
static var _medallion_cache: Dictionary = {}
static var _grid_btn_states_cache: Dictionary = {}
static var _obj_card_sb_cache: Dictionary = {}
static var _grid_btn_focus_sb: StyleBoxFlat = null


static func show(ui: Object) -> void:
	if ui == null:
		return
	var session: StorySession = ui.get("_session") as StorySession
	if ui.has_method("_capture_save_thumbnail") and str(ui.get("_view")) == "story":
		var thumb_key := _thumb_state_key(ui, session)
		var cached_thumb: Variant = ui.get("_cached_stage_thumb")
		if cached_thumb == null or thumb_key != _last_thumb_key:
			_last_thumb_key = thumb_key
			ui.call("_capture_save_thumbnail")
	var audio: Variant = ui.get("_audio")
	if audio is Object and (audio as Object).has_method("sfx"):
		(audio as Object).call("sfx", "menu_open")

	var story_title := "潮痕档案"
	var place_text := ""
	var objective_text := ""
	if session != null:
		story_title = str(session.story.get("title", "潮痕档案"))
		var cur := session.current()
		place_text = str(cur.get("place", "")).strip_edges()
		objective_text = str(cur.get("objective", "")).strip_edges()

	var body: VBoxContainer = ui.call("_open_modal", "调查菜单 · " + story_title, place_text, true, "res://art/ui_pause_bg.jpg")
	if body == null:
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var motion_ok := UiThemeBuilder.motion_enabled(ui)
	var vp_w := 720.0
	if ui is Control and (ui as Control).is_inside_tree():
		vp_w = (ui as Control).get_viewport_rect().size.x
	var narrow := is_port and vp_w > 0.0 and vp_w < 620.0

	var shell := _find_modal_shell(ui, body)
	if shell != null:
		UiAaaAssets.attach_corner_filigree(shell, 42.0 if not narrow else 34.0, 8.0, Color(1.0, 1.0, 1.0, 0.78))

	body.add_theme_constant_override("separation", 14 if is_port else 10)

	if not objective_text.is_empty():
		var obj_card := PanelContainer.new()
		obj_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var obj_pad := Vector4(28.0 if narrow else 36.0, 16.0, 28.0 if narrow else 36.0, 16.0)
		obj_card.add_theme_stylebox_override("panel", _cached_obj_card_sb(narrow, obj_pad))
		body.add_child(obj_card)

		var obj_row := HBoxContainer.new()
		obj_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		obj_row.add_theme_constant_override("separation", 12)
		obj_card.add_child(obj_row)

		var obj_icon := UiAaaAssets.medallion("nav_notebook")
		if obj_icon != null:
			var ic := TextureRect.new()
			ic.texture = obj_icon
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.custom_minimum_size = Vector2(36.0, 36.0)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			obj_row.add_child(ic)

		var obj_col := VBoxContainer.new()
		obj_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		obj_col.add_theme_constant_override("separation", 2)
		obj_row.add_child(obj_col)

		var obj_kicker: Label = ui.call("_label", "当前调查目标", 18, UiThemeBuilder.BRASS_BRIGHT, true)
		obj_col.add_child(obj_kicker)
		var obj_lbl: Label = ui.call("_wrap", objective_text, UiThemeBuilder.PARCHMENT, 21 if is_port else 18)
		obj_col.add_child(obj_lbl)

	# Primary Resume CTA using sculpted crimson-lacquer ribbon with antique_foil sheen
	var resume_btn := UiThemeBuilder.make_primary_btn("继续调查", "back", true)
	resume_btn.custom_minimum_size.y = 88.0 if is_port else 64.0
	resume_btn.pressed.connect(_close_modal_safe.bind(ui.get_instance_id()))
	body.add_child(resume_btn)

	body.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.85)))

	# Section 1: Investigation & Case Tools (10 entries, 100% 3D forged metallic medallions)
	var invest_entries := [
		{"label": "任务目标与撤离方案", "icon": "act_evac", "fn": func() -> void: UiObjectiveDrawer.show(ui)},
		{"label": "军械与秘仪补给站", "icon": "act_attack", "fn": func() -> void: UiArmoryShop.show(ui)},
		{"label": "随身秘术与法术书", "icon": "act_spell", "fn": func() -> void: UiSpellbook.show(ui, "field")},
		{"label": "调查笔记", "icon": "nav_notebook", "fn": func() -> void: ui.call("_show_journal")},
		{"label": "线索证据桌", "icon": "nav_deduce", "fn": func() -> void: CaseDesk.evidence(ui)},
		{"label": "人物档案", "icon": "nav_cases", "fn": func() -> void: CharacterPanel.show(ui, {}, session)},
		{"label": "装备与个人行囊", "icon": "nav_bag", "fn": func() -> void: LoadoutPanel.show(ui)},
		{"label": "时间线与限时任务", "icon": "res://art/ui_items/item_valuable.png", "fn": func() -> void: TimelinePanel.show(ui)},
		{"label": "规则与技能速查", "icon": "res://art/ui_items/item_occult.png", "fn": func() -> void: RulesReference.show(ui)},
		{"label": "CG 与结局鉴赏", "icon": "nav_gallery", "fn": func() -> void: UiGallery.show(ui)},
	]

	# Section 2: Archive & System Controls (4 entries, separated by ornate brass divider)
	var sys_entries := [
		{"label": "保存进度", "icon": "nav_save", "fn": func() -> void: UiSaveLoadScreen.show(ui, "save")},
		{"label": "读取进度", "icon": "nav_map", "fn": func() -> void: UiSaveLoadScreen.show(ui, "load")},
		{"label": "声音与画面设置", "icon": "nav_settings", "fn": func() -> void: ui.call("_show_settings")},
		{"label": "返回标题", "icon": "res://art/ui_items/item_lantern.png", "fn": func() -> void: ui.call("_return_home")},
	]

	# Extra left clearance so medallions sit comfortably inside angled brass diamond clasps
	var btn_pad := Vector4(22.0 if narrow else 28.0, 10.0, 16.0 if narrow else 20.0, 10.0)
	var btn_h := 72.0 if is_port else 64.0
	var font_sz := 19 if narrow else (20 if is_port else 18)

	var invest_grid := _make_command_grid(invest_entries, btn_h, font_sz, btn_pad, narrow, motion_ok)
	body.add_child(invest_grid)

	body.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.78)))

	var sys_grid := _make_command_grid(sys_entries, btn_h, font_sz, btn_pad, narrow, motion_ok)
	body.add_child(sys_grid)

	UiMotion.cascade_children(invest_grid, 0.012, 0.16, 0.0, motion_ok, 6)
	UiMotion.cascade_children(sys_grid, 0.014, 0.16, 0.0, motion_ok, 4)

	var safe := UiAaaAssets.safe_insets(body, 28.0 if is_port else 12.0, 0.0)
	var foot_pad := Control.new()
	foot_pad.custom_minimum_size.y = maxf(16.0, float(safe.get("bottom", 24.0)))
	foot_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(foot_pad)


static func _make_command_grid(entries: Array, btn_h: float, font_sz: int, btn_pad: Vector4, narrow: bool, motion_ok: bool) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12 if not narrow else 8)
	grid.add_theme_constant_override("v_separation", 12 if not narrow else 8)
	for entry: Dictionary in entries:
		var btn := _make_grid_btn(str(entry["label"]), str(entry["icon"]), btn_h, font_sz, btn_pad, motion_ok)
		var cb: Callable = entry["fn"]
		btn.pressed.connect(cb)
		grid.add_child(btn)
	return grid


static func _resolve_medallion(icon_name: String) -> Texture2D:
	if _medallion_cache.has(icon_name):
		return _medallion_cache[icon_name] as Texture2D
	var tex: Texture2D = null
	if icon_name.begins_with("res://"):
		if ResourceLoader.exists(icon_name):
			tex = UiAaaAssets.load_mipmapped_texture(icon_name)
	else:
		tex = UiThemeBuilder.icon_texture(icon_name)
	_medallion_cache[icon_name] = tex
	return tex


static func _cached_grid_btn_states(pad: Vector4) -> Dictionary:
	if _grid_btn_states_cache.has(pad):
		return _grid_btn_states_cache[pad] as Dictionary
	var raw_states := UiAaaAssets.plate_button_states("title_sub_plaque", pad)
	var states := {}
	for st_key: String in ["normal", "hover", "pressed", "disabled"]:
		var st := (raw_states[st_key] as StyleBoxTexture).duplicate() as StyleBoxTexture
		st.modulate_color = st.modulate_color * Color(1.0, 1.0, 1.0, 0.94)
		states[st_key] = st
	_grid_btn_states_cache[pad] = states
	return states


static func _cached_obj_card_sb(narrow: bool, obj_pad: Vector4) -> StyleBoxTexture:
	if _obj_card_sb_cache.has(narrow):
		return _obj_card_sb_cache[narrow] as StyleBoxTexture
	var sb := UiAaaAssets.plate_stylebox("choice_tarot_plate", Color(1.0, 1.0, 1.0, 0.96), obj_pad)
	_obj_card_sb_cache[narrow] = sb
	return sb


static func _cached_focus_sb() -> StyleBoxFlat:
	if _grid_btn_focus_sb == null:
		_grid_btn_focus_sb = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c77"), 1, 6, 12, 8)
	return _grid_btn_focus_sb


static func _thumb_state_key(ui: Object, session: StorySession) -> String:
	var story_id := ""
	var scene_id := ""
	var action_count := 0
	if session != null:
		story_id = str(session.story.get("id", ""))
		scene_id = str(session.scene_id)
		var choices: Variant = session.get("choices")
		if choices is Array:
			action_count = (choices as Array).size()
	return "%d|%s|%s|%d" % [ui.get_instance_id(), story_id, scene_id, action_count]


static func clear_caches() -> void:
	_last_thumb_key = ""
	_medallion_cache.clear()
	_grid_btn_states_cache.clear()
	_obj_card_sb_cache.clear()
	_grid_btn_focus_sb = null


static func _make_grid_btn(label_text: String, icon_name: String, min_h: float, font_sz: int, pad: Vector4, motion_ok: bool) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.tooltip_text = label_text
	btn.custom_minimum_size.y = min_h
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_constant_override("h_separation", 10)
	btn.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	btn.add_theme_color_override("font_hover_color", UiThemeBuilder.BRASS_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", UiThemeBuilder.PARCHMENT)
	btn.add_theme_color_override("font_disabled_color", Color("#766e66"))
	btn.add_theme_color_override("font_outline_color", Color("#0d0c12d0"))
	btn.add_theme_constant_override("outline_size", 1)

	var states := _cached_grid_btn_states(pad)
	btn.add_theme_stylebox_override("normal", states["normal"])
	btn.add_theme_stylebox_override("hover", states["hover"])
	btn.add_theme_stylebox_override("pressed", states["pressed"])
	btn.add_theme_stylebox_override("disabled", states["disabled"])
	btn.add_theme_stylebox_override("focus", _cached_focus_sb())

	var tex := _resolve_medallion(icon_name)
	if tex != null:
		btn.icon = tex
		btn.expand_icon = true
		var is_med := icon_name.begins_with("res://") or UiThemeBuilder.is_color_medallion(icon_name)
		btn.add_theme_constant_override("icon_max_width", 30 if is_med else 22)
		if not is_med:
			btn.add_theme_color_override("icon_normal_color", UiThemeBuilder.BRASS_BRIGHT)
			btn.add_theme_color_override("icon_hover_color", Color("#fff2d4"))
			btn.add_theme_color_override("icon_pressed_color", UiThemeBuilder.PARCHMENT)

	UiMotion.attach_press_juice(btn, 0.968, 1.015, false, motion_ok)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


static func _close_modal_safe(ui_id: int) -> void:
	var ui_obj := instance_from_id(ui_id)
	if ui_obj != null and ui_obj.has_method("_close_modal"):
		ui_obj.call("_close_modal")


static func _find_modal_shell(ui: Object, body: Control) -> PanelContainer:
	var modal: Variant = ui.get("_modal")
	if not (modal is Node):
		return null
	var cur: Node = body
	var found: PanelContainer = null
	while cur != null and cur != modal:
		if cur is PanelContainer:
			found = cur as PanelContainer
		cur = cur.get_parent()
	return found
