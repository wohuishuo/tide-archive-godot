class_name UiPauseMenu
extends RefCounted
## Full-screen pause menu using ui_pause_bg.jpg, SmoothScroll, and >=88px portrait touch rows.

const CaseDesk = preload("res://scripts/case_desk.gd")
const CharacterPanel = preload("res://scripts/character_panel.gd")
const LoadoutPanel = preload("res://scripts/loadout_panel.gd")
const TimelinePanel = preload("res://scripts/timeline_panel.gd")
const RulesReference = preload("res://scripts/rules_reference.gd")


static func show(ui: Object) -> void:
	if ui == null:
		return
	if ui.has_method("_capture_save_thumbnail"):
		ui.call("_capture_save_thumbnail")
	var audio: Variant = ui.get("_audio")
	if audio is Object and (audio as Object).has_method("sfx"):
		(audio as Object).call("sfx", "menu_open")

	var session: StorySession = ui.get("_session") as StorySession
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
	var row_h := 88.0 if is_port else 54.0

	if not objective_text.is_empty():
		var obj_card := PanelContainer.new()
		obj_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		obj_card.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0f171ae6"), UiThemeBuilder.TEAL, 1, 6, 16, 12))
		body.add_child(obj_card)
		var obj_lbl: Label = ui.call("_wrap", "当前目标：" + objective_text, UiThemeBuilder.PARCHMENT, 24)
		obj_card.add_child(obj_lbl)

	var entries := [
		{"label": "继续调查", "icon": "back", "mode": "primary", "fn": func() -> void: ui.call("_close_modal")},
		{"label": "调查笔记", "icon": "journal", "mode": "secondary", "fn": func() -> void: ui.call("_show_journal")},
		{"label": "线索证据桌", "icon": "clue", "mode": "secondary", "fn": func() -> void: CaseDesk.evidence(ui)},
		{"label": "人物档案", "icon": "person", "mode": "secondary", "fn": func() -> void: CharacterPanel.show(ui, {}, session)},
		{"label": "装备与个人行囊", "icon": "gear", "mode": "secondary", "fn": func() -> void: LoadoutPanel.show(ui)},
		{"label": "时间线与限时任务", "icon": "timeline", "mode": "secondary", "fn": func() -> void: TimelinePanel.show(ui)},
		{"label": "规则与技能速查", "icon": "check", "mode": "secondary", "fn": func() -> void: RulesReference.show(ui)},
		{"label": "保存进度", "icon": "save", "mode": "secondary", "fn": func() -> void: UiSaveLoadScreen.show(ui, "save")},
		{"label": "读取进度", "icon": "load", "mode": "secondary", "fn": func() -> void: UiSaveLoadScreen.show(ui, "load")},
		{"label": "CG 与结局鉴赏", "icon": "gallery", "mode": "secondary", "fn": func() -> void: UiGallery.show(ui)},
		{"label": "声音与画面设置", "icon": "settings", "mode": "secondary", "fn": func() -> void: ui.call("_show_settings")},
		{"label": "返回标题", "icon": "close", "mode": "quiet", "fn": func() -> void: ui.call("_return_home")},
	]

	for entry: Dictionary in entries:
		var btn: Button = ui.call("_button", str(entry["label"]), entry["fn"], str(entry["mode"]))
		btn.custom_minimum_size.y = row_h
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 26 if is_port else 20)
		var tex := UiThemeBuilder.icon_texture(str(entry["icon"]))
		if tex != null:
			btn.icon = tex
		body.add_child(btn)
