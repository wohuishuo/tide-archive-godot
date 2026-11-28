extends Control

const INK := Color("#e9e7db")
const ACCENT := Color("#d8b978")
const MUTED := Color("#a6bbc0")
const EDGE := Color("#486064")
const DARK := Color("#081619")
const DANGER := Color("#ffa992")
const GOOD := Color("#a2d9bd")
const SETTINGS := "user://settings.cfg"
const WORKS := "user://works.json"
const SKILLS := {"observe": "观察", "reason": "推理", "resolve": "意志"}
const DEFAULT_INVESTIGATORS := [
	{"id":"observe", "name":"观察员", "role":"档案整理", "bio":"擅长观察细节。", "skills":{"observe":72, "reason":64, "resolve":43}},
	{"id":"reason", "name":"分析员", "role":"材料复核", "bio":"擅长分析线索。", "skills":{"observe":54, "reason":73, "resolve":52}},
	{"id":"resolve", "name":"记录员", "role":"现场记录", "bio":"擅长保持专注。", "skills":{"observe":60, "reason":47, "resolve":76}},
]

var _session := StorySession.new()
var _selected_story: Dictionary
var _works: Dictionary
var _custom_investigators: Dictionary
var _config := ConfigFile.new()
var _art_cache: Dictionary
var _sans: Font
var _serif: Font
var _root: Control
var _layer: Control
var _modal: Control
var _focus_before_modal: Control
var _backdrop: TextureRect
var _fade: ColorRect
var _ambience: AudioStreamPlayer
var _effects: AudioStreamPlayer
var _file_dialog: FileDialog
var _scene_body: RichTextLabel
var _type_tween: Tween
var _choice_buttons: Array[Button]
var _view := "home"
var _file_kind := ""
var _return_to_cast := false
var _art_id := ""
var _feedback := ""


func _ready() -> void:
	_sans = _load_font("res://art/interface.otf", ["Noto Sans CJK SC", "Microsoft YaHei", "PingFang SC"])
	_serif = _load_font("res://art/display.otf", ["Noto Serif CJK SC", "Songti SC", "SimSun"])
	theme = Theme.new()
	theme.default_font = _sans
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "RichTextLabel", INK)
	theme.set_color("default_color", "RichTextLabel", INK)
	theme.set_stylebox("panel", "FileDialog", _box(DARK, EDGE, 1))
	_config.load(SETTINGS)
	_load_works()
	_setup_sound()
	_setup_file_dialog()
	get_window().files_dropped.connect(_files_dropped)
	_show_home()


func _setup_sound() -> void:
	_ambience = AudioStreamPlayer.new()
	_effects = AudioStreamPlayer.new()
	add_child(_ambience)
	add_child(_effects)
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists("res://audio/ambience.ogg"):
		var stream := load("res://audio/ambience.ogg") as AudioStreamOggVorbis
		stream.loop = true
		_ambience.stream = stream
		_apply_volume()
		_ambience.play()


func _setup_file_dialog() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.size = Vector2i(855, 560)
	_file_dialog.file_selected.connect(_file_selected)
	add_child(_file_dialog)


func _load_font(path: String, fallback_names: Array[String]) -> Font:
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(fallback_names)
	if ResourceLoader.exists(path):
		var font := load(path) as Font
		font.fallbacks = [system_font]
		return font
	system_font.fallbacks = [ThemeDB.fallback_font]
	return system_font


func _build_frame(art_id: String) -> VBoxContainer:
	_close_modal(false)
	_scene_body = null
	_choice_buttons.clear()
	if is_instance_valid(_root):
		remove_child(_root)
		_root.queue_free()

	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	move_child(_root, 0)

	var ground := ColorRect.new()
	ground.color = DARK
	_full(_root, ground)

	_backdrop = TextureRect.new()
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_full(_root, _backdrop)
	_set_art(art_id)

	var wash := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.48, 0.8, 1.0])
	gradient.colors = PackedColorArray([Color("#071214ef"), Color("#071214ba"), Color("#07121425"), Color("#07121412")])
	var ramp := GradientTexture2D.new()
	ramp.gradient = gradient
	ramp.width = 1024
	ramp.height = 4
	wash.texture = ramp
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_full(_root, wash)

	var grain := ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/grain.gdshader")
	grain.material = material
	_full(_root, grain)

	_fade = ColorRect.new()
	_fade.color = DARK
	_full(_root, _fade)
	if art_id != _art_id and _config.get_value("accessibility", "motion", true):
		create_tween().bind_node(_fade).tween_property(_fade, "modulate:a", 0.0, 0.55)
	else:
		_fade.modulate.a = 0.0
	_art_id = art_id

	_layer = MarginContainer.new()
	_layer.add_theme_constant_override("margin_left", 64)
	_layer.add_theme_constant_override("margin_right", 64)
	_layer.add_theme_constant_override("margin_top", 32)
	_layer.add_theme_constant_override("margin_bottom", 31)
	_full(_root, _layer)
	var frame := _column(12)
	_layer.add_child(frame)
	return frame


func _set_art(art_id: String) -> void:
	var key := art_id if ["station", "archive", "coast", "lighthouse"].has(art_id) else "station"
	var path := "res://art/%s.jpg" % key
	if not _art_cache.has(key) and ResourceLoader.exists(path):
		_art_cache[key] = load(path)
	_backdrop.texture = _art_cache.get(key)


func _show_home() -> void:
	_view = "home"
	var frame := _build_frame("station")
	var top := _row(18)
	frame.add_child(top)
	_brand(top)
	_space(top)
	top.add_child(_button("声音与阅读", _show_settings, "quiet"))

	_space(frame, true)
	var masthead := _column(6)
	frame.add_child(masthead)
	masthead.add_child(_label("PDF   /   TXT   /   MD   /   JSON", 15, ACCENT))
	masthead.add_child(_label("潮痕档案", 104, INK, true))
	masthead.add_child(_label("T I D E   A R C H I V E", 21, MUTED))
	_gap(masthead, 12)
	masthead.add_child(_label("从本地文档开启调查。", 23, INK, true))
	_gap(frame, 15)

	var actions := _column(10)
	actions.custom_minimum_size.x = 285
	actions.size_flags_horizontal = SIZE_SHRINK_BEGIN
	frame.add_child(actions)
	var start := _button("导入文档或剧本…", _open_file.bind("story"), "primary")
	actions.add_child(start)
	if SaveStore.exists():
		actions.add_child(_button("继续调查", _continue))
	actions.add_child(_button("打开档案库", _show_library))
	_space(frame, true)
	_footer(frame, _feedback if not _feedback.is_empty() else "可拖入文件开始", "简体中文   /   1.0")
	start.grab_focus()


func _show_investigators(story: Dictionary) -> void:
	if story.is_empty():
		return
	_selected_story = story
	var panel := _open_modal("选择调查员", str(story.get("title", "")))
	var cast: Array = story.get("characters", []).duplicate(true)
	if cast.is_empty():
		cast = DEFAULT_INVESTIGATORS.duplicate(true)
	for person: Dictionary in _custom_investigators.values():
		cast.push_front(person)
	for person: Dictionary in cast:
		var skills: Dictionary = person.get("skills", {})
		var card := _column(5)
		var caption := "%s   ·   %s" % [person["name"], person.get("role", "调查员")]
		var select := _button(caption, _start.bind(person), "primary")
		select.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		card.add_child(select)
		card.add_child(_wrap(str(person.get("bio", "")), MUTED, 16))
		card.add_child(_label("观察 %d   /   推理 %d   /   意志 %d" % [
			int(skills.get("observe", 50)), int(skills.get("reason", 50)), int(skills.get("resolve", 50))
		], 14, ACCENT))
		panel.add_child(card)
	panel.add_child(_button("导入调查员…", _open_file.bind("character", true), "quiet"))
	if not _feedback.is_empty():
		panel.add_child(_wrap(_feedback, ACCENT, 16))


func _start(person: Dictionary) -> void:
	_session.start(_selected_story, person)
	_save()
	_play_sound("choose")
	_show_scene()


func _continue() -> void:
	var saved := SaveStore.read_slot()
	if not saved.is_empty() and _session.restore(saved["story"], saved["snapshot"]):
		_feedback = ""
		_show_scene()
	else:
		_feedback = "无法读取当前存档。"
		_show_home()


func _show_scene() -> void:
	_view = "story"
	var scene := _session.current()
	var frame := _build_frame(str(scene.get("art", "station")))
	var top := _row(11)
	frame.add_child(top)
	_brand(top)
	_space(top)
	top.add_child(_button("调查笔记   J", _show_journal))
	top.add_child(_button("声音与阅读", _show_settings, "quiet"))
	top.add_child(_button("返回标题", _return_home, "quiet"))
	frame.add_child(_line())

	var route := _row(10)
	frame.add_child(route)
	var work_title := _label(str(_session.story.get("title", "")), 15, ACCENT)
	work_title.custom_minimum_size.x = minf(_sans.get_string_size(work_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 6.0, 455.0)
	work_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	route.add_child(work_title)
	route.add_child(_label(" / ", 15, EDGE))
	var place := _label(str(scene.get("place", "")), 15, MUTED)
	place.custom_minimum_size.x = minf(_sans.get_string_size(place.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 6.0, 270.0)
	place.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	route.add_child(place)
	_space(route)
	route.add_child(_label("理智 %03d   ·   线索 %02d" % [_session.sanity, _session.clues.size()], 15, MUTED))
	_space(frame, true)

	var row := _row(20)
	frame.add_child(row)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 845
	panel.add_theme_stylebox_override("panel", _box(Color("#081619f3"), EDGE, 1, 0, 26, 14))
	row.add_child(panel)
	_space(row)

	var card := _column(7)
	panel.add_child(card)
	var titlebar := _row(10)
	card.add_child(titlebar)
	var scene_title := _label(str(scene.get("title", "")), 34, INK, true)
	scene_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	scene_title.custom_minimum_size.x = 105
	scene_title.size_flags_horizontal = SIZE_EXPAND_FILL
	titlebar.add_child(scene_title)
	var tag: String = scene.get("ending", "")
	if tag.is_empty():
		tag = scene.get("speaker", "")
	var speaker := _label(tag, 14, ACCENT)
	speaker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	speaker.custom_minimum_size.x = 126
	speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	titlebar.add_child(speaker)

	_scene_body = RichTextLabel.new()
	_scene_body.custom_minimum_size.y = 149
	_scene_body.selection_enabled = true
	_scene_body.add_theme_font_size_override("normal_font_size", 20)
	_scene_body.add_theme_constant_override("line_separation", 5)
	var prose: String = scene.get("text", "")
	if scene.get("personalize", false):
		var person := _session.investigator
		prose = prose.replace("{{name}}", person.get("name", "")).replace("{{role}}", person.get("role", ""))
	_scene_body.text = prose
	card.add_child(_scene_body)
	if _config.get_value("accessibility", "typewriter", false):
		_scene_body.visible_ratio = 0.0
		var duration := clampf(_scene_body.get_total_character_count() / 85.0, 0.22, 5.0)
		_type_tween = create_tween().bind_node(_scene_body)
		_type_tween.tween_property(_scene_body, "visible_ratio", 1.0, duration)

	_fill_status(card, scene)
	card.add_child(_line())
	if scene.has("ending"):
		var outro := _row(10)
		card.add_child(outro)
		outro.add_child(_button("调查笔记", _show_journal))
		outro.add_child(_button("返回标题", _return_home, "primary"))
	else:
		var options: Array = scene.get("choices", [])
		var choice_scroll := ScrollContainer.new()
		choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		choice_scroll.custom_minimum_size.y = mini(options.size(), 4) * 37 - 3
		card.add_child(choice_scroll)
		var choice_list := _column(3)
		choice_list.size_flags_horizontal = SIZE_EXPAND_FILL
		choice_scroll.add_child(choice_list)
		for index in options.size():
			_add_choice(choice_list, options[index], index)
	_footer(frame, _feedback if not _feedback.is_empty() else "进度已保存", "1–9  选项    ·    J  笔记    ·    Esc  标题")


func _fill_status(card: VBoxContainer, scene: Dictionary) -> void:
	var result := _session.last_result
	if not result.is_empty():
		var success: bool = result["success"]
		var words := "%s检定  %02d / %02d  ·  %s" % [
			SKILLS.get(result["skill"], ""), int(result["roll"]),
			int(result["threshold"]), "成功" if success else "失败"
		]
		card.add_child(_label(words, 14, GOOD if success else DANGER))
	var event := _session.active_event
	if not event.is_empty():
		var delta := int(event.get("sanity_applied", 0))
		var suffix := "   理智 %+d" % delta if delta != 0 else ""
		var text := "随机事件 · %s   %s%s" % [event.get("title", ""), event.get("text", ""), suffix]
		_compact_text(card, text, DANGER, 16, 48)
	var clue: String = scene.get("clue", "")
	if not clue.is_empty():
		_compact_text(card, "线索 · " + clue, ACCENT, 15, 27)
	var event_clue: String = event.get("clue", "")
	if not event_clue.is_empty() and event_clue != clue:
		_compact_text(card, "线索 · " + event_clue, ACCENT, 15, 27)


func _add_choice(parent: VBoxContainer, choice: Dictionary, index: int) -> void:
	var unlocked := _session.available(choice)
	var check: Dictionary = choice.get("check", {})
	var requirement: String = choice.get("requires", "")
	var hint := ""
	if not check.is_empty():
		hint = "  [%s]" % SKILLS.get(check.get("skill", ""), "")
	if not unlocked:
		hint = "  [缺少线索]"
	var shortcut := "%02d" % (index + 1)
	var button := _button("%s   %s%s" % [shortcut, choice["label"], hint], _choose.bind(index), "choice")
	button.disabled = not unlocked
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = "需要线索：" + requirement if not unlocked else str(choice["label"])
	parent.add_child(button)
	_choice_buttons.append(button)


func _choose(index: int) -> void:
	if is_instance_valid(_scene_body) and _scene_body.visible_ratio < 1.0:
		_finish_typewriter()
		return
	if _session.choose(index):
		_play_sound("roll" if not _session.last_result.is_empty() else "choose")
		_save()
		_show_scene()


func _save() -> void:
	var error := SaveStore.write_slot(_session.story, _session.serialize())
	_feedback = "" if error == OK else "无法保存进度。"


func _return_home() -> void:
	_show_home()


func _show_journal() -> void:
	var person := _session.investigator
	var body := _open_modal("调查笔记", "%s   /   %s" % [person.get("name", ""), person.get("role", "")])
	body.add_child(_label("理智 %d / 100" % _session.sanity, 20, ACCENT))
	body.add_child(_wrap(str(person.get("bio", "")), MUTED))
	var skills: Dictionary = person.get("skills", {})
	body.add_child(_label("观察 %d   /   推理 %d   /   意志 %d" % [
		int(skills.get("observe", 50)), int(skills.get("reason", 50)), int(skills.get("resolve", 50))
	], 17, MUTED))
	body.add_child(_line())
	body.add_child(_label("线索", 24, INK, true))
	if _session.clues.is_empty():
		body.add_child(_label("尚无记录", 17, MUTED))
	for clue: String in _session.clues:
		body.add_child(_wrap("▸  " + clue, ACCENT))
	body.add_child(_line())
	body.add_child(_label("调查回顾", 24, INK, true))
	var history := _session.history.duplicate()
	history.reverse()
	for entry: Dictionary in history:
		var item := "%s  /  %s" % [entry.get("title", ""), entry.get("choice", "")]
		var roll: Dictionary = entry.get("roll", {})
		if not roll.is_empty():
			item += "   (%02d / %02d)" % [int(roll["roll"]), int(roll["threshold"])]
		body.add_child(_wrap(item, MUTED, 16))


func _show_library() -> void:
	var body := _open_modal("档案库", "已导入的作品与调查员")
	for story: Dictionary in _works.values():
		_work_card(body, story)
	if _works.is_empty():
		body.add_child(_wrap("导入 PDF、TXT 或 Markdown 开始阅读调查。JSON 可载入已编排的分支剧本。", MUTED, 17))
	body.add_child(_button("导入文档或剧本…", _open_file.bind("story"), "primary"))
	body.add_child(_button("导入调查员…", _open_file.bind("character"), "quiet"))
	for person: Dictionary in _custom_investigators.values():
		body.add_child(_wrap("调查员  ·  %s" % person["name"], GOOD, 16))
	if not _feedback.is_empty():
		body.add_child(_wrap(_feedback, ACCENT, 16))


func _work_card(parent: VBoxContainer, story: Dictionary) -> void:
	var launch := _button(str(story.get("title", "")) + "   →", _show_investigators.bind(story))
	launch.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(launch)
	var description := str(story.get("description", ""))
	if not description.is_empty():
		parent.add_child(_wrap(description, MUTED, 16))


func _open_file(kind: String, return_to_cast: bool = false) -> void:
	_file_kind = kind
	_return_to_cast = return_to_cast
	_file_dialog.title = "导入文档或剧本" if kind == "story" else "导入调查员"
	var filters := ["*.pdf, *.txt, *.md, *.json ; 本地文档与剧本"] if kind == "story" else ["*.json, *.txt, *.md ; 调查员档案"]
	_file_dialog.filters = PackedStringArray(filters)
	_file_dialog.popup_centered(Vector2i(855, 560))


func _files_dropped(paths: PackedStringArray) -> void:
	if paths.size() != 1 or _view != "home" or _file_dialog.visible:
		return
	_file_kind = "story"
	_return_to_cast = false
	_file_selected(paths[0])


func _file_selected(path: String) -> void:
	if _file_kind == "story" and path.get_extension().to_lower() == "pdf":
		_show_pdf_import(path)
		return
	var result := StoryImport.from_path(path) if _file_kind == "story" else StoryImport.character_from_path(path)
	_finish_import(result)


func _show_pdf_import(path: String) -> void:
	var page_count := StoryImport.pdf_page_count(path)
	var body := _open_modal("导入 PDF", "")
	body.add_child(_wrap(path.get_file(), ACCENT, 16))
	var hint := "页码按 PDF 阅读器显示的物理页计算。每次最多导入 60 页。"
	if page_count > 0:
		hint = "该 PDF 共 %d 页。%s" % [page_count, hint]
	body.add_child(_wrap(hint, MUTED, 17))
	var maximum := page_count if page_count > 0 else 10000
	var start_page := _page_picker(body, "起始页", maximum, 1)
	var end_page := _page_picker(body, "结束页", maximum, mini(maximum, 8))
	var notice := _wrap("", DANGER, 16)
	body.add_child(notice)
	body.add_child(_button("提取所选页并导入", func():
		var result := StoryImport.from_pdf(path, int(start_page.value), int(end_page.value))
		if result.get("ok", false):
			_finish_import(result)
		else:
			notice.text = str(result.get("error", "无法导入。"))
	, "primary"))


func _page_picker(body: VBoxContainer, title: String, maximum: int, value: int) -> SpinBox:
	var row := _row(14)
	body.add_child(row)
	row.add_child(_label(title, 18, INK))
	var input := SpinBox.new()
	input.min_value = 1
	input.max_value = maximum
	input.value = value
	input.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(input)
	return input


func _finish_import(result: Dictionary) -> void:
	if not result.get("ok", false):
		_feedback = str(result.get("error", "无法读取该文件。"))
	elif _file_kind == "story":
		var story: Dictionary = result["story"]
		_works[story["id"]] = story
		_feedback = "作品已导入。"
	else:
		var person: Dictionary = result["character"]
		_custom_investigators[person["id"]] = person
		_feedback = "调查员已导入。"
	if result.get("ok", false) and not _save_works():
		_feedback += " 本次导入未能写入本地档案库。"
	if _return_to_cast and not _selected_story.is_empty():
		_show_investigators(_selected_story)
	elif result.get("ok", false) and _file_kind == "story":
		_show_investigators(result["story"])
	else:
		_show_library()


func _load_works() -> void:
	if not FileAccess.file_exists(WORKS):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(WORKS))
	if not data is Dictionary:
		return
	for story: Variant in data.get("stories", []):
		if story is Dictionary and StoryImport.validate(story).get("ok", false):
			_works[story["id"]] = story
	for person: Variant in data.get("characters", []):
		if person is Dictionary:
			var result := StoryImport.character_from_text(JSON.stringify(person))
			if result.get("ok", false):
				_custom_investigators[result["character"]["id"]] = result["character"]


func _save_works() -> bool:
	var file := FileAccess.open(WORKS + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"stories": _works.values(), "characters": _custom_investigators.values()}))
	var status := file.get_error()
	file.close()
	if status != OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(WORKS + ".tmp"), ProjectSettings.globalize_path(WORKS)) == OK


func _show_settings() -> void:
	var body := _open_modal("声音与阅读", "")
	body.add_child(_label("环境与界面音量", 19, INK))
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.value = _config.get_value("audio", "volume", 65)
	slider.value_changed.connect(func(value: float):
		_config.set_value("audio", "volume", value)
		_apply_volume()
		_config.save(SETTINGS)
	)
	body.add_child(slider)
	body.add_child(_toggle("逐字显示正文", "typewriter", false))
	body.add_child(_toggle("场景淡入", "motion", true))
	body.add_child(_wrap("正文可滚动。空格可显示当前整段文字，数字键 1–9 选择分支。", MUTED, 16))


func _toggle(title: String, key: String, default: bool) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = title
	toggle.button_pressed = _config.get_value("accessibility", key, default)
	toggle.toggled.connect(func(enabled: bool):
		_config.set_value("accessibility", key, enabled)
		_config.save(SETTINGS)
	)
	return toggle


func _apply_volume() -> void:
	var linear := float(_config.get_value("audio", "volume", 65)) / 100.0
	_ambience.volume_db = linear_to_db(maxf(linear, 0.0001))
	_effects.volume_db = _ambience.volume_db - 3.0


func _play_sound(id: String) -> void:
	var path := "res://audio/%s.ogg" % id
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(path):
		_effects.stream = load(path)
		_effects.play()


func _open_modal(title: String, subtitle: String) -> VBoxContainer:
	var previous := _focus_before_modal if is_instance_valid(_modal) else get_viewport().gui_get_focus_owner()
	_close_modal(false)
	_focus_before_modal = previous
	_modal = Control.new()
	add_child(_modal)
	_modal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color("#030b10c9")
	_full(_modal, shade)

	var center := CenterContainer.new()
	_full(_modal, center)
	var shell := PanelContainer.new()
	shell.custom_minimum_size = Vector2(660, 560)
	shell.add_theme_stylebox_override("panel", _box(Color("#0a1a1f"), EDGE, 1, 0, 28, 22))
	center.add_child(shell)
	var stack := _column(11)
	shell.add_child(stack)
	var headline := _row(10)
	stack.add_child(headline)
	headline.add_child(_label(title, 39, INK, true))
	_space(headline)
	var close := _button("关闭   ×", _close_modal, "quiet")
	headline.add_child(close)
	close.grab_focus()
	if not subtitle.is_empty():
		stack.add_child(_wrap(subtitle, ACCENT, 15))
	stack.add_child(_line())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(602, 420)
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	var body := _column(12)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(body)
	return body


func _close_modal(restore_focus: bool = true) -> void:
	if not is_instance_valid(_modal):
		return
	remove_child(_modal)
	_modal.queue_free()
	_modal = null
	if restore_focus and is_instance_valid(_focus_before_modal) and _focus_before_modal.is_inside_tree():
		_focus_before_modal.grab_focus()
	_focus_before_modal = null


func _finish_typewriter() -> void:
	if is_instance_valid(_type_tween):
		_type_tween.kill()
	if is_instance_valid(_scene_body):
		_scene_body.visible_ratio = 1.0


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or not is_instance_valid(_root):
		return
	if _file_dialog.visible:
		return
	if event.keycode == KEY_ESCAPE:
		if is_instance_valid(_modal):
			_close_modal()
		elif _view == "story":
			_return_home()
		get_viewport().set_input_as_handled()
		return
	if _view != "story" or is_instance_valid(_modal):
		return
	if event.keycode == KEY_J:
		_show_journal()
	elif event.keycode == KEY_SPACE and is_instance_valid(_scene_body) and _scene_body.visible_ratio < 1.0:
		_finish_typewriter()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
		var index: int = event.keycode - KEY_1
		if index < _choice_buttons.size() and not _choice_buttons[index].disabled:
			_choose(index)
	else:
		return
	get_viewport().set_input_as_handled()


func _brand(parent: HBoxContainer) -> void:
	parent.add_child(_label("◈", 26, ACCENT))
	parent.add_child(_label("潮痕档案", 17, INK))
	parent.add_child(_label(" / ", 17, EDGE))
	parent.add_child(_label("本地调查", 15, MUTED))


func _footer(parent: VBoxContainer, left: String, right: String) -> void:
	parent.add_child(_line())
	var bar := _row(10)
	parent.add_child(bar)
	bar.add_child(_label(left, 14, MUTED))
	_space(bar)
	bar.add_child(_label(right, 14, MUTED))


func _label(value: String, font_size: int, color: Color, serif: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	if serif:
		label.add_theme_font_override("font", _serif)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _wrap(value: String, color: Color, size: int = 18) -> Label:
	var label := _label(value, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _compact_text(parent: VBoxContainer, value: String, color: Color, font_size: int, height: int) -> void:
	var text := RichTextLabel.new()
	text.custom_minimum_size.y = height
	text.add_theme_color_override("default_color", color)
	text.add_theme_font_size_override("normal_font_size", font_size)
	text.text = value
	parent.add_child(text)


func _button(value: String, action: Callable, mode: String = "secondary") -> Button:
	var button := Button.new()
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 16 if mode == "choice" else 18)
	var bg := Color("#13272bdd")
	var border := EDGE
	var fg := INK
	var height := 44
	if mode == "primary":
		bg = ACCENT
		border = ACCENT
		fg = Color("#161d1b")
	elif mode == "quiet":
		bg = Color("#0c1b1dc0")
		border = Color("#324448")
		height = 38
	elif mode == "choice":
		bg = Color("#122529")
		border = Color("#2d4547")
		height = 34
	button.custom_minimum_size.y = height
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_focus_color", fg)
	button.add_theme_color_override("font_pressed_color", fg)
	button.add_theme_color_override("font_disabled_color", Color("#849293"))
	button.add_theme_stylebox_override("normal", _box(bg, border, 1, 1, 14))
	button.add_theme_stylebox_override("hover", _box(bg.lightened(0.12), ACCENT, 1, 1, 14))
	button.add_theme_stylebox_override("pressed", _box(bg.darkened(0.13), ACCENT, 1, 1, 14))
	button.add_theme_stylebox_override("disabled", _box(Color("#152225"), border.darkened(0.2), 1, 1, 14))
	button.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, Color("#ffde9f"), 2, 1, 14))
	button.pressed.connect(action)
	return button


func _box(fill: Color, border: Color, weight: int, radius: int = 0, inset_x: int = 0, inset_y: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(weight)
	style.set_corner_radius_all(radius)
	style.content_margin_left = inset_x
	style.content_margin_right = inset_x
	style.content_margin_top = inset_y
	style.content_margin_bottom = inset_y
	return style


func _full(parent: Control, item: Control) -> void:
	parent.add_child(item)
	item.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _line() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color("#738f9070")
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _gap(parent: Control, amount: int) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = amount
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(gap)


func _space(parent: Control, vertical: bool = false) -> void:
	var spacer := Control.new()
	if vertical:
		spacer.size_flags_vertical = SIZE_EXPAND_FILL
	else:
		spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(spacer)


func _row(gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", gap)
	return row


func _column(gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	return column
