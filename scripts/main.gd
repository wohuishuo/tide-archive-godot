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
const FIRST_CASE := "res://cases/zero_echo.json"
const RULES_PRACTICE := "res://cases/keeper_practice.json"
const FIELD_TRAINING := "res://cases/field_training.json"
const FIELD_TRAINING_ID := "field_training"
const TRAINING_IDS := [FIELD_TRAINING_ID, "rain_drill"]
const RAIN_DRILL := "res://cases/rain_drill.json"
const BuiltinLibrary = preload("res://scripts/builtin_library.gd")
const Desk = preload("res://scripts/case_desk.gd")
const ReferenceReader = preload("res://scripts/reference_reader.gd")
const Adaptation = preload("res://scripts/manuscript_adaptation.gd")
const Inspection = preload("res://scripts/scene_inspection.gd")
const Coach = preload("res://scripts/keeper_coach.gd")
const Workshop = preload("res://scripts/investigator_workshop.gd")
const FieldNotes = preload("res://scripts/field_notes.gd")
const ConfigStore = preload("res://scripts/config_store.gd")
const CustomIllustration = preload("res://scripts/custom_illustration.gd")
const VisualSettings = preload("res://scripts/visual_settings.gd")
const SceneAtmosphere = preload("res://scripts/scene_atmosphere.gd")
const PORTRAITS := ["lin_chao","yu_shan","he_zhou","lu_mian","tao_yan","wen_yu"]
const SKILLS := {"observe": "观察", "reason": "推理", "resolve": "意志", "sanity": "理智", "fight": "斗殴", "agility": "敏捷"}
const ARTWORK := [
	"station", "archive", "coast", "lighthouse", "rules_entry", "rules_dice", "rules_clue", "rules_dread",
	"echo_arrival", "echo_relay", "echo_bunks", "echo_tunnel", "echo_basin", "echo_dawn",
	"ferry_pier", "ferry_cabin", "ferry_bell", "ferry_morning",
	"glass_shop", "glass_darkroom", "glass_courtyard", "glass_print",
	"ward_lobby", "ward_corridor", "ward_records", "ward_roof",
	"epilogue_hall", "epilogue_table",
]
const AMBIENCE_BY_ART := {
	"echo_arrival": "echo_rain", "echo_bunks": "echo_rain", "echo_relay": "echo_carrier",
	"echo_tunnel": "echo_water", "echo_basin": "echo_water", "echo_dawn": "echo_morning",
	"ferry_pier":"ferry_fog", "ferry_cabin":"ferry_fog", "ferry_bell":"ferry_fog", "ferry_morning":"echo_morning",
	"glass_shop":"glass_room", "glass_darkroom":"glass_room", "glass_courtyard":"echo_rain", "glass_print":"glass_room",
	"ward_lobby":"ward_pipes", "ward_corridor":"ward_pipes", "ward_records":"glass_room", "ward_roof":"echo_morning",
	"epilogue_hall":"echo_rain", "epilogue_table":"glass_room",
}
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
var _settings_timer := Timer.new()
var _settings_changed := false
var _art_cache: Dictionary
var _sans: Font
var _serif: Font
var _root: Control
var _layer: Control
var _frame: VBoxContainer
var _portrait := false
var _android := false
var _modal: Control
var _focus_before_modal: Control
var _backdrop: TextureRect
var _atmosphere: Control
var _fade: ColorRect
var _fade_tween: Tween
var _pulse: ColorRect
var _pulse_tween: Tween
var _ambience: AudioStreamPlayer
var _ambience_id := ""
var _effects: AudioStreamPlayer
var _file_dialog: FileDialog
var _scene_body: RichTextLabel
var _type_tween: Tween
var _choice_buttons: Array[Button]
var _view := "home"
var _file_kind := ""
var _photo_target: Dictionary = {}
var _photo_for_cast := false
var _return_to_cast := false
var _art_id := ""
var _feedback := ""
var _next_seed: int = 0
var _pdf_thread := Thread.new()
var _pdf_poll: Timer
var _pdf_callback: Callable


func _ready() -> void:
	_android = OS.has_feature("android")
	_portrait = _android or get_viewport_rect().size.x < 900
	if _android:
		get_tree().set_quit_on_go_back(false)
		get_window().size_changed.connect(_apply_screen_insets)
	_sans = _load_font("res://art/interface.otf", ["Noto Sans CJK SC", "Microsoft YaHei", "PingFang SC"])
	_serif = _load_font("res://art/display.otf", ["Noto Serif CJK SC", "Songti SC", "SimSun"])
	theme = Theme.new()
	theme.default_font = _sans
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "RichTextLabel", INK)
	theme.set_color("default_color", "RichTextLabel", INK)
	theme.set_stylebox("panel", "FileDialog", _box(DARK, EDGE, 1))
	ConfigStore.read(_config, SETTINGS)
	_settings_timer.one_shot = true
	_settings_timer.wait_time = 0.45
	_settings_timer.timeout.connect(_flush_settings)
	add_child(_settings_timer)
	_load_works()
	_setup_sound()
	_setup_file_dialog()
	_pdf_poll = Timer.new()
	_pdf_poll.wait_time = 0.1
	_pdf_poll.timeout.connect(_poll_pdf)
	add_child(_pdf_poll)
	get_window().files_dropped.connect(_files_dropped)
	_show_home()


func _exit_tree() -> void:
	_flush_settings()
	if _pdf_thread.is_started():
		_pdf_thread.wait_to_finish()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and is_node_ready():
		_flush_settings()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if not _navigate_back():
			get_tree().quit()


func _settings_pending(immediate: bool = false) -> void:
	_settings_changed = true
	if immediate:
		_flush_settings()
	else:
		_settings_timer.start()


func _flush_settings() -> void:
	if _settings_changed:
		_settings_changed = ConfigStore.write(_config, SETTINGS) != OK
		if _settings_changed:
			_feedback = "本次设置或结案记录尚未写入设备。"


func _setup_sound() -> void:
	_ambience = AudioStreamPlayer.new()
	_effects = AudioStreamPlayer.new()
	add_child(_ambience)
	add_child(_effects)


func _set_ambience(id: String) -> void:
	var path := "res://audio/%s.ogg" % id
	if id == _ambience_id or DisplayServer.get_name() == "headless" or not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStreamOggVorbis
	stream.loop = true
	_ambience_id = id
	_ambience.stream = stream
	_apply_volume()
	_ambience.play()


func _setup_file_dialog() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = _android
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


func _build_frame(art_id: String, ambient_art: String = "") -> VBoxContainer:
	_close_modal(false)
	_finish_typewriter()
	_scene_body = null
	_choice_buttons.clear()
	if not is_instance_valid(_root):
		_build_backdrop()
	if is_instance_valid(_frame):
		_layer.remove_child(_frame)
		_frame.queue_free()
	_set_ambience(AMBIENCE_BY_ART.get(ambient_art if not ambient_art.is_empty() else art_id, "ambience"))
	if art_id != _art_id:
		_set_art(art_id)
		_atmosphere.enter(art_id, _config.get_value("accessibility","motion",true))
		if is_instance_valid(_fade_tween):
			_fade_tween.kill()
		_fade.visible = _config.get_value("accessibility", "motion", true)
		_backdrop.scale = Vector2.ONE
		if _fade.visible:
			_fade.modulate.a = 1.0
			_backdrop.pivot_offset = _backdrop.size / 2.0
			_backdrop.scale = Vector2.ONE * 1.04
			_fade_tween = create_tween().bind_node(_fade).set_parallel(true)
			_fade_tween.tween_property(_fade, "modulate:a", 0.0, 0.40)
			_fade_tween.tween_property(_backdrop, "scale", Vector2.ONE, 0.74).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_fade_tween.chain().tween_callback(_fade.hide)
		_art_id = art_id
	_frame = _column(12)
	_layer.add_child(_frame)
	return _frame


func _build_backdrop() -> void:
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
	_atmosphere = SceneAtmosphere.new()
	_full(_root, _atmosphere)

	var wash := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.48, 0.8, 1.0])
	gradient.colors = PackedColorArray([Color("#071214ef"), Color("#071214ba"), Color("#07121425"), Color("#07121412")])
	var ramp := GradientTexture2D.new()
	ramp.gradient = gradient
	ramp.width = 1024
	ramp.height = 4
	if _portrait:
		gradient.offsets = PackedFloat32Array([0.0, 0.36, 0.72, 1.0])
		gradient.colors = PackedColorArray([Color("#07121435"), Color("#07121419"), Color("#071214de"), Color("#071214fa")])
		ramp.width = 4
		ramp.height = 1024
		ramp.fill_to = Vector2(0.0, 1.0)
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

	_pulse = ColorRect.new()
	_pulse.color = Color("#b74525")
	_pulse.hide()
	_full(_root, _pulse)

	_layer = MarginContainer.new()
	_full(_root, _layer)
	_apply_screen_insets()


func _apply_screen_insets() -> void:
	if not is_instance_valid(_layer):
		return
	var horizontal := 28 if _portrait else 64
	var top := 30
	var bottom := 30
	if _android:
		var safe := DisplayServer.get_display_safe_area()
		var pixels := DisplayServer.window_get_size()
		if safe.has_area() and pixels.y > 0:
			var ratio := get_viewport_rect().size.y / float(pixels.y)
			top = maxi(top, ceili(safe.position.y * ratio) + 12)
			bottom = maxi(bottom, ceili((pixels.y - safe.end.y) * ratio) + 12)
	_layer.add_theme_constant_override("margin_left", horizontal)
	_layer.add_theme_constant_override("margin_right", horizontal)
	_layer.add_theme_constant_override("margin_top", top)
	_layer.add_theme_constant_override("margin_bottom", bottom)


func _set_art(art_id: String) -> void:
	_backdrop.texture = _texture(art_id)


func _texture(art_id: String) -> Texture2D:
	if art_id.begins_with("photo_") and not _session.story.is_empty() and art_id == "photo_" + str(_session.story.id).sha256_text():
		if not _art_cache.has(art_id):
			var photo := CustomIllustration.texture(_session.story.id)
			if photo == null:
				return _texture(str(_session.current().get("art","station")) if _session.current().get("art","") in ARTWORK else "station")
			if _art_cache.size() >= 4:
				_art_cache.erase(_art_cache.keys().front())
			_art_cache[art_id] = photo
		return _art_cache[art_id]
	var portrait_id := art_id.begins_with("cast_") and art_id.trim_prefix("cast_") in PORTRAITS
	var key := art_id if art_id in ARTWORK or portrait_id else "rules_entry"
	var path := "res://art/%s.jpg" % key
	var texture: Texture2D = _art_cache.get(key)
	if texture != null:
		_art_cache.erase(key)
	elif ResourceLoader.has_cached(path):
		texture = ResourceLoader.get_cached_ref(path) as Texture2D
	else:
		var decoded := Image.new()
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.is_empty() or decoded.load_jpg_from_buffer(bytes) != OK:
			return null
		texture = ImageTexture.create_from_image(decoded)
		texture.resource_path = path
	if texture != null:
		if _art_cache.size() >= 4:
			_art_cache.erase(_art_cache.keys().front())
		_art_cache[key] = texture
	return texture


func _show_home() -> void:
	_view = "home"
	var frame := _build_frame("ferry_pier")
	var top := _row(18)
	frame.add_child(top)
	_brand(top)
	_space(top)
	top.add_child(_button("声音与阅读", _show_settings, "quiet"))

	_space(frame, true)
	var masthead := _column(6)
	frame.add_child(masthead)
	masthead.add_child(_label("潮痕档案", 94, INK, true))
	masthead.add_child(_label("雾港卷宗", 26, ACCENT))
	_gap(masthead, 12)
	masthead.add_child(_wrap("渡口的末班船回来了，乘客名单上却少了一行。", INK, 23))
	_gap(frame, 15)

	var actions := _column(10)
	actions.custom_minimum_size.x = 285
	actions.size_flags_horizontal = SIZE_EXPAND_FILL if _portrait else SIZE_SHRINK_BEGIN
	frame.add_child(actions)
	var start := _button("选择调查委托", Desk.select_case.bind(self), "primary")
	actions.add_child(start)
	var initial_focus: Button = start
	if SaveStore.exists():
		initial_focus = _button("继续上次调查", _continue)
		actions.add_child(initial_focus)
		actions.move_child(initial_focus, 0)
	actions.add_child(_button("新手演练", _training_menu))
	actions.add_child(_button("内置资料与文件导入", _show_builtin_library))
	actions.add_child(_button("打开档案库", _show_library))
	if not _portrait:
		_space(frame, true)
	var import_hint := "支持 Word DOCX 和 XLSX 人物卡"
	_footer(frame, _feedback if not _feedback.is_empty() else import_hint, "v" + str(ProjectSettings.get_setting("application/config/version")))
	if not _android:
		initial_focus.grab_focus()


func _open_case(path: String) -> void:
	_next_seed = 0
	var result := StoryImport.from_path(path)
	if result.ok:
		_feedback = ""
		_show_investigators(result.story)
	else:
		_feedback = result.error
		_show_home()


func _training_menu() -> void:
	var panel := _open_modal("新手演练", "演练可以随时退出，正式调查的存档会保留。")
	panel.add_child(_button("交手与撤离", _open_case.bind(FIELD_TRAINING), "primary"))
	panel.add_child(_wrap("先选调查员与一件装备，看看受伤怎样改变斗殴和逃跑的机会。", MUTED, 18))
	panel.add_child(_button("夜雨交班", _open_case.bind(RAIN_DRILL)))
	panel.add_child(_wrap("在一次值班中练习看时间、取得信任、核对证据和照顾伤势。", MUTED, 18))


func _show_investigators(story: Dictionary) -> void:
	if story.is_empty():
		return
	if _selected_story.get("id","") != story.id:
		_next_seed = 0
	_selected_story = story
	var panel := _open_modal("选择调查员", str(story.get("title", "")))
	if _works.has(story.id):
		panel.add_child(_button("卷内插画", VisualSettings.show.bind(self,story,true), "quiet"))
	panel.add_child(_button("本局随机设置 · %s" % ("每局变化" if _next_seed == 0 else str(_next_seed)), _seed_settings, "quiet"))
	var cast: Array = story.get("characters", []).duplicate(true)
	if cast.is_empty():
		cast = DEFAULT_INVESTIGATORS.duplicate(true)
	for person: Dictionary in _custom_investigators.values():
		cast.push_front(person)
	for person: Dictionary in cast:
		var skills: Dictionary = person.get("skills", {})
		var row := _row(12)
		panel.add_child(row)
		var id: String = person.get("id","")
		if id in PORTRAITS:
			var photo := TextureRect.new()
			photo.texture = _texture("cast_%s" % id)
			photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			photo.custom_minimum_size = Vector2(92,102) if _portrait else Vector2(76,82)
			photo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(photo)
		var card := _column(5)
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(card)
		var caption := "%s   ·   %s" % [person["name"], person.get("role", "调查员")]
		var select := _button(caption, _confirm_start.bind(person), "primary")
		select.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		card.add_child(select)
		card.add_child(_wrap(str(person.get("bio", "")), MUTED, 16))
		card.add_child(_label("观察 %d   /   推理 %d   /   意志 %d" % [
			int(skills.get("observe", 50)), int(skills.get("reason", 50)), int(skills.get("resolve", 50))
		], 14, ACCENT))
		if story.get("field_rules", false):
			card.add_child(_label("斗殴 %d   /   敏捷 %d   /   生命 %d" % [
				int(skills.get("fight", StorySession.BASE_FIGHT)), int(skills.get("agility", StorySession.BASE_AGILITY)),
				int(person.get("hp", StorySession.BASE_HP))
			], 14, ACCENT))
		panel.add_child(_line())
	panel.add_child(_button("内置 Excel 人物卡", _show_builtin_library.bind(true), "quiet"))
	panel.add_child(_button("创建自己的调查员", Workshop.show.bind(self, true)))
	panel.add_child(_button("导入调查员…", _open_file.bind("character", true), "quiet"))
	if not _feedback.is_empty():
		panel.add_child(_wrap(_feedback, ACCENT, 16))


func _confirm_start(person: Dictionary) -> void:
	if _selected_story.get("id", "") in TRAINING_IDS or not SaveStore.exists():
		_start(person)
		return
	var body := _open_modal("开始新的调查？", str(_selected_story.get("title", "")))
	body.add_child(_wrap("新的调查会替换当前自动存档。", INK))
	body.add_child(_button("开始新调查", _start.bind(person), "primary"))
	body.add_child(_button("返回调查员列表", _show_investigators.bind(_selected_story)))


func _start(person: Dictionary) -> void:
	_session.start(_selected_story, person, _next_seed)
	_save()
	_play_sound("choose")
	_show_scene()


func _continue() -> void:
	_load_slot(0)


func _load_slot(slot: int) -> void:
	var saved := SaveStore.read_slot(slot)
	if not saved.is_empty() and _session.restore(saved["story"], saved["snapshot"]):
		_feedback = ""
		if slot != 0:
			_save()
		_show_scene()
	else:
		_feedback = "无法读取当前存档。"
		_show_home()


func _seed_settings() -> void:
	var panel := _open_modal("本局随机设置", "相同调查员、编号和行动顺序，将遇到相同的遭遇和骰点。")
	var input := LineEdit.new()
	input.custom_minimum_size.y = 58 if _portrait else 36
	input.placeholder_text = "输入非零整数编号"
	input.max_length = 20
	input.text = str(_next_seed) if _next_seed != 0 else ""
	panel.add_child(input)
	var notice := _wrap("", DANGER, 16)
	panel.add_child(notice)
	panel.add_child(_button("使用这个编号", func():
		var value := input.text.strip_edges()
		if not value.is_valid_int() or str(value.to_int()) != value or value.to_int() == 0:
			notice.text = "请输入有效的非零整数。"
			return
		_next_seed = value.to_int()
		_show_investigators(_selected_story)
	, "primary"))
	panel.add_child(_button("每日同案 · 使用今天的编号", func():
		_next_seed = (str(_selected_story.id) + Time.get_date_string_from_system()).sha256_text().left(12).hex_to_int() + 1
		_show_investigators(_selected_story)
	))
	panel.add_child(_button("每局重新随机", func():
		_next_seed = 0
		_show_investigators(_selected_story)
	))


func _show_scene(animate_roll: bool = false) -> void:
	_view = "story"
	var scene := _session.current()
	var frame := _build_frame(VisualSettings.art_key(_session.story, scene), str(scene.get("art","station")))
	var top := _row(11)
	frame.add_child(top)
	if not _portrait:
		_brand(top)
	top.add_child(_button("返回" if _portrait else "返回标题", _return_home, "quiet"))
	_space(top)
	if scene.has("inspection"):
		top.add_child(_button("勘验现场", _inspect_scene))
	elif _session.story.id in TRAINING_IDS:
		top.add_child(_button("教练", Coach.show.bind(self)))
	top.add_child(_button("笔记" if _portrait else "调查笔记   J", _show_journal))
	top.add_child(_button("设置" if _portrait else "声音与阅读", _show_settings, "quiet"))
	frame.add_child(_line())

	var route := _row(10)
	frame.add_child(route)
	var work_title := _label(str(_session.story.get("title", "")), 15, ACCENT)
	work_title.custom_minimum_size.x = minf(_sans.get_string_size(work_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, work_title.get_theme_font_size("font_size")).x + 6.0, 195.0 if _portrait else 455.0)
	work_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	route.add_child(work_title)
	route.add_child(_label(" / ", 15, EDGE))
	var place := _label(str(scene.get("place", "")), 15, MUTED)
	place.custom_minimum_size.x = minf(_sans.get_string_size(place.text, HORIZONTAL_ALIGNMENT_LEFT, -1, place.get_theme_font_size("font_size")).x + 6.0, 170.0 if _portrait else 270.0)
	place.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	route.add_child(place)
	_space(route)
	route.add_child(_label("理智 %03d   ·   线索 %02d" % [_session.sanity, _session.clues.size()], 15, MUTED))
	if _portrait:
		var extra_height := clampi(int((get_viewport_rect().size.y - 1280.0) * 0.55), 0, 165)
		_gap(frame, 195 + extra_height)
	var row := _row(20)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	frame.add_child(row)
	var panel := PanelContainer.new()
	if _portrait:
		panel.size_flags_horizontal = SIZE_EXPAND_FILL
	else:
		panel.custom_minimum_size.x = 845
	panel.add_theme_stylebox_override("panel", _box(Color("#081619f3"), EDGE, 1, 0, 26, 14))
	row.add_child(panel)
	if not _portrait:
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
	if _session.story.has("time_limit"):
		var remaining := int(_session.story.time_limit) - _session.elapsed_minutes
		card.add_child(_wrap("潮汐窗口 · 剩 %d 分钟 / 共 %d 分钟" % [remaining, int(_session.story.time_limit)], DANGER if remaining <= 10 else ACCENT, 14))
	if _session.story.get("field_rules", false):
		var field_status := "生命 %d/%d  ·  %s" % [
			_session.hp, _session.max_hp, str(_session.equipment().get("name", "空手")).left(25)
		]
		if _session.story.has("pack_slots"):
			field_status += "  ·  布包 %d/%d" % [_session.inventory_summary().size(), int(_session.story.pack_slots)]
		if _session.injury_penalty() > 0:
			field_status += "  ·  斗殴/敏捷 −%d" % _session.injury_penalty()
		card.add_child(_wrap(field_status, DANGER if _session.hp < _session.max_hp else MUTED, 14))

	_scene_body = RichTextLabel.new()
	_scene_body.custom_minimum_size.y = 160
	_scene_body.size_flags_vertical = SIZE_EXPAND_FILL
	_scene_body.focus_mode = Control.FOCUS_ALL
	_scene_body.selection_enabled = not _portrait
	_scene_body.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, EDGE, 1, 2))
	_scene_body.add_theme_font_size_override("normal_font_size", _reading_size())
	_scene_body.add_theme_constant_override("line_separation", 5)
	if _portrait:
		_scene_body.gui_input.connect(_read_touch)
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

	_fill_status(card, scene, animate_roll)
	card.add_child(_line())
	if not str(scene.get("ending", "")).is_empty():
		Desk.record_ending(self)
		var outro := _row(10)
		card.add_child(outro)
		outro.add_child(_button("调查笔记", _show_journal))
		outro.add_child(_button("结案柜", Desk.endings.bind(self)))
		outro.add_child(_button("返回标题", _return_home, "primary"))
	else:
		var options: Array = scene.get("choices", [])
		var choice_scroll := ScrollContainer.new()
		choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		choice_scroll.follow_focus = true
		choice_scroll.scroll_deadzone = 12 if _portrait else 0
		var choice_height := 88 if _portrait else 34
		var spacing := 8 if _portrait else 3
		var visible_choices := mini(options.size(), 3 if _portrait else 4)
		choice_scroll.custom_minimum_size.y = visible_choices * (choice_height + spacing) - spacing
		card.add_child(choice_scroll)
		var choice_list := _column(spacing)
		choice_list.size_flags_horizontal = SIZE_EXPAND_FILL
		choice_scroll.add_child(choice_list)
		for index in options.size():
			_add_choice(choice_list, options[index], index)
	var shortcuts := "1–9  选项    ·    J  笔记    ·    Esc  标题"
	if _portrait:
		shortcuts = "上滑选项查看更多行动" if _choice_buttons.size() > 3 else ""
	var status := "正在演练" if _session.story.get("id", "") in TRAINING_IDS else "进度已保存"
	_footer(frame, _feedback if not _feedback.is_empty() else status, shortcuts)
	if not _android:
		_scene_body.grab_focus()


func _read_touch(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_scene_body.get_v_scroll_bar().value -= event.relative.y
		_scene_body.accept_event()
	elif event is InputEventScreenTouch and event.pressed and _scene_body.visible_ratio < 1.0:
		_finish_typewriter()
		_scene_body.accept_event()


func _choose_evidence(index: int) -> void:
	_close_modal(false)
	_finish_typewriter()
	_choose(index)


func _inspect_scene() -> void:
	var scene := _session.current()
	if scene.has("inspection") and Inspection.validate(scene).is_empty():
		if str(scene.get("art","")).begins_with("glass_"):
			_play_sound("glass_shutter")
		Inspection.show(self)
		return
	var body := _open_modal("现场插画", scene.title)
	var picture := TextureRect.new()
	picture.texture = _texture(VisualSettings.art_key(_session.story, scene))
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = 390 if _portrait else 325
	body.add_child(picture)
	var witness: String = scene.get("clue", "")
	if not witness.is_empty():
		body.add_child(_wrap("现场记录 · " + witness, ACCENT, 18))
	var reveal := false
	if scene.get("art","").begins_with("glass_"):
		_play_sound("glass_shutter")
		reveal = true
	elif scene.get("art","") == "ferry_bell":
		_play_sound("ferry_bell")
	if _config.get_value("accessibility", "motion", true):
		picture.modulate = Color(0.35, 0.07, 0.05) if reveal else Color(0.55, 0.62, 0.68)
		var tween := picture.create_tween()
		tween.tween_property(picture, "modulate", Color.WHITE, 1.15 if reveal else 0.48).set_trans(Tween.TRANS_SINE)
	body.add_child(_button("返回笔记", _show_journal))


func _fill_status(card: VBoxContainer, scene: Dictionary, animate_roll: bool) -> void:
	var result := _session.last_result
	if not result.is_empty():
		var success: bool = result["success"]
		var numbers := PackedStringArray()
		for candidate: int in result.get("candidates", []):
			numbers.append("%02d" % candidate)
		var detail := "   ·  " + " / ".join(numbers) if numbers.size() > 1 else ""
		var summary := "目标 %02d   ·   %s%s" % [int(result["threshold"]), "成功" if success else "失败", detail]
		var final_text := "%s %02d   ·   %s" % [SKILLS[result["skill"]], int(result["roll"]), summary]
		var roll := _label(final_text, 17, GOOD if success else DANGER)
		card.add_child(roll)
		if animate_roll and _config.get_value("accessibility", "motion", true):
			var tween := create_tween().bind_node(roll)
			tween.tween_method(func(step: float):
				var display_value := (int(step * 9.0) * 37 + int(result["roll"])) % 100 + 1
				roll.text = "%s %02d" % [SKILLS[result["skill"]], display_value]
			, 0.0, 1.0, 0.42)
			tween.tween_callback(func(): roll.text = final_text)
	if _session.scene_sanity_loss > 0:
		card.add_child(_label("理智下降 %d" % _session.scene_sanity_loss, 15, DANGER))
	var wound := _session.last_wound
	if not wound.is_empty():
		var blocked := " · 防具抵消 %d" % int(wound["blocked"]) if wound["blocked"] > 0 else ""
		var line := "受伤 · 生命 −%d%s" % [int(wound["applied"]), blocked] if wound["applied"] > 0 else "防具挡住了全部伤害"
		card.add_child(_label(line, 15, DANGER if wound["applied"] > 0 else GOOD))
	if not _session.history.is_empty():
		var action: Dictionary = _session.history.back()
		if action.has("deduction"):
			var detail: Variant = action.deduction
			var label := str(detail.get("title", "")) if detail is Dictionary else str(detail)
			card.add_child(_wrap("推论成立 · " + label, GOOD, 16))
		for contact: Dictionary in _session.story.get("contacts", []):
			if action.get("trust", {}).has(contact.id):
				card.add_child(_wrap("%s · 信任 %+d" % [contact.name, int(action.trust[contact.id])], ACCENT, 15))
		var healed := int(_session.history.back().get("healed", 0))
		if healed > 0:
			var remaining := int(_session.history.back().get("charges_left", 0))
			for item: Dictionary in _session.inventory_summary():
				if item.active:
					remaining = int(item.charges)
			var supplies := "还可使用 %d 次" % remaining if remaining > 0 else "用品已用完"
			card.add_child(_label("治疗 · 生命 +%d · %s" % [healed, supplies], 15, GOOD))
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
	var hint := ""
	if not check.is_empty():
		hint = "  [%s ≤ %d]" % [SKILLS[check["skill"]], _session.check_threshold(check)]
		if int(check.get("dice", 0)) != 0:
			hint += " 奖励骰" if int(check["dice"]) > 0 else " 惩罚骰"
	if choice.has("minutes"):
		hint += "  · %d 分钟" % int(choice.minutes)
	var reasons := _session.lock_reasons(choice)
	if not unlocked:
		hint = "  · " + reasons[0].get_slice("：", 0)
	var shortcut := "" if _portrait else "%02d   " % (index + 1)
	var button := _button("%s%s%s" % [shortcut, choice["label"], hint], _choose.bind(index), "choice")
	button.disabled = not unlocked
	if _portrait:
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = "\n".join(reasons) if not unlocked else str(choice["label"])
	parent.add_child(button)
	_choice_buttons.append(button)


func _choose(index: int) -> void:
	if is_instance_valid(_scene_body) and _scene_body.visible_ratio < 1.0:
		_finish_typewriter()
		return
	var old_clue_count := _session.clues.size()
	var deduction: bool = _session.current().choices[index].has("deduce")
	if _session.choose(index):
		var rolled := not _session.last_result.is_empty()
		var cue: String = _session.current().get("cue", "")
		if deduction:
			_play_sound("inference")
		elif rolled and _session.current().get("ending", "").is_empty():
			_play_sound("roll")
		elif not cue.is_empty():
			_play_sound(cue)
		elif not _session.current().get("ending", "").is_empty():
			_play_sound("ending")
		elif _session.clues.size() > old_clue_count:
			_play_sound("clue")
		elif not _session.active_event.is_empty():
			_play_sound("dread")
		else:
			_play_sound("choose")
		if _android and rolled and _config.get_value("accessibility", "vibration", true):
			Input.vibrate_handheld(35)
		_save()
		_show_scene(rolled)
		if _session.scene_sanity_loss > 0 or int(_session.active_event.get("sanity_applied", 0)) < 0 or int(_session.last_wound.get("applied", 0)) > 0:
			_show_impact()


func _show_impact() -> void:
	if not _config.get_value("accessibility", "motion", true):
		return
	if is_instance_valid(_pulse_tween):
		_pulse_tween.kill()
	_pulse.modulate.a = 0.0
	_pulse.show()
	_pulse_tween = create_tween().bind_node(_pulse)
	_pulse_tween.tween_property(_pulse, "modulate:a", 0.23, 0.16)
	_pulse_tween.tween_property(_pulse, "modulate:a", 0.0, 0.47)
	_pulse_tween.tween_callback(_pulse.hide)


func _save() -> void:
	if _session.story.get("id", "") in TRAINING_IDS:
		_feedback = ""
		return
	var error := SaveStore.write_slot(_session.story, _session.serialize())
	_feedback = "" if error == OK else "无法保存进度。"


func _return_home() -> void:
	_selected_story = {}
	_show_home()


func _show_journal() -> void:
	var person := _session.investigator
	var body := _open_modal("调查笔记", "%s   /   %s" % [person.get("name", ""), person.get("role", "")])
	body.add_child(_button("证据桌 · 证人与推论", Desk.evidence.bind(self), "primary"))
	body.add_child(_button("我的手帐 · 标星与判断", FieldNotes.show.bind(self)))
	body.add_child(_button("查看现场插画", _inspect_scene))
	body.add_child(_button("调查存档 · 岔路手记", Desk.show_slots.bind(self)))
	body.add_child(_button("行动教练 · 比较检定机会", Coach.show.bind(self)))
	body.add_child(_wrap("本局编号 " + str(_session.serialize().seed), MUTED, 15))
	body.add_child(_label("理智 %d / 100" % _session.sanity, 20, ACCENT))
	body.add_child(_wrap(str(person.get("bio", "")), MUTED))
	var skills: Dictionary = person.get("skills", {})
	body.add_child(_label("观察 %d   /   推理 %d   /   意志 %d" % [
		int(skills.get("observe", 50)), int(skills.get("reason", 50)), int(skills.get("resolve", 50))
	], 17, MUTED))
	if _session.story.get("field_rules", false):
		body.add_child(_label("生命 %d/%d   /   斗殴 %d   /   敏捷 %d" % [
			_session.hp, _session.max_hp, _session.check_threshold({"skill": "fight", "difficulty": "regular"}),
			_session.check_threshold({"skill": "agility", "difficulty": "regular"})
		], 17, ACCENT))
		var gear := _session.equipment()
		body.add_child(_wrap("装备 · %s  %s" % [gear.get("name", "空手"), gear.get("description", "")], MUTED, 16))
		if _session.story.has("pack_slots"):
			body.add_child(_label("随身布包  %d / %d" % [_session.inventory_summary().size(),int(_session.story.pack_slots)], 20, ACCENT))
			for item: Dictionary in _session.inventory_summary():
				var line := "%s · %s" % [item.name, "使用中" if item.active else "在包中"]
				if int(item.charges) > 0:
					line += " · 剩 %d 次" % int(item.charges)
				body.add_child(_wrap(line, INK, 16))
	body.add_child(_line())
	body.add_child(_label("线索", 24, INK, true))
	if _session.clues.is_empty():
		body.add_child(_label("尚无记录", 17, MUTED))
	for clue: String in _session.clues:
		body.add_child(_wrap("▸  " + clue, ACCENT))
	if not _session.encounters.is_empty():
		body.add_child(_line())
		body.add_child(_label("遭遇", 24, INK, true))
		for item: Dictionary in _session.encounters:
			var event: Dictionary = item["event"]
			var delta := int(event.get("sanity_applied", 0))
			var impact := " · 理智 %+d" % delta if delta != 0 else ""
			body.add_child(_wrap("%s · %s%s" % [item["scene"], event["title"], impact], MUTED, 16))
	body.add_child(_line())
	body.add_child(_label("调查回顾", 24, INK, true))
	var history := PackedStringArray()
	for index in range(_session.history.size() - 1, -1, -1):
		var entry: Dictionary = _session.history[index]
		var item := "%s  /  %s" % [entry.get("title", ""), entry.get("choice", "")]
		var roll: Dictionary = entry.get("roll", {})
		if not roll.is_empty():
			item += "   (%02d / %02d)" % [int(roll["roll"]), int(roll["threshold"])]
		if entry.has("equipment"):
			item += "   装备 " + str(entry["equipment"])
		var damage: Dictionary = entry.get("damage", {})
		if not damage.is_empty():
			item += "   生命 −%d" % int(damage["applied"])
			if int(damage["blocked"]) > 0:
				item += " · 防具抵消 %d" % int(damage["blocked"])
		if entry.has("healed"):
			item += "   治疗 +%d" % int(entry["healed"])
		history.append(item)
	body.add_child(_wrap("\n\n".join(history) if not history.is_empty() else "尚未选择调查行动", MUTED, 16))


func _show_library() -> void:
	var body := _open_modal("档案库", "已导入的作品与调查员")
	body.add_child(_button("内置资料", _show_builtin_library))
	body.add_child(_button("调查存档", Desk.show_slots.bind(self)))
	body.add_child(_button("结案柜", Desk.endings.bind(self)))
	for story: Dictionary in _works.values():
		_work_card(body, story)
	if _works.is_empty():
		var formats := "Word DOCX、TXT 和 Markdown" if _android else "PDF、Word DOCX、TXT 和 Markdown"
		body.add_child(_wrap("小说支持%s。JSON 可载入分支剧本，XLSX 可导入调查员。" % formats, MUTED, 17))
	body.add_child(_button("导入文档或剧本…", _open_file.bind("story"), "primary"))
	body.add_child(_button("导入调查员…", _open_file.bind("character"), "quiet"))
	body.add_child(_button("创建自己的调查员", Workshop.show.bind(self, false), "quiet"))
	body.add_child(_button("守秘人研习", _open_case.bind(RULES_PRACTICE), "quiet"))
	for person: Dictionary in _custom_investigators.values():
		body.add_child(_wrap("调查员  ·  %s" % person["name"], GOOD, 16))
	if not _feedback.is_empty():
		body.add_child(_wrap(_feedback, ACCENT, 16))


func _show_builtin_library(for_cast: bool = false) -> void:
	var heading := "内置人物卡" if for_cast else "内置资料与导入"
	var subtitle := "选择一份预设调查员" if for_cast else "PDF 原件和 Excel 人物卡随游戏提供"
	var body := _open_modal(heading, subtitle)
	if not for_cast:
		body.add_child(_label("PDF 原件", 20, ACCENT, true))
		for entry: Dictionary in BuiltinLibrary.DOCUMENTS:
			body.add_child(_button(entry["title"], _show_builtin_file.bind(entry, false)))
		body.add_child(_label("Excel 人物卡", 20, ACCENT, true))
	for entry: Dictionary in BuiltinLibrary.CHARACTER_SHEETS:
		body.add_child(_button(entry["title"], _show_builtin_file.bind(entry, for_cast), "primary" if for_cast else "secondary"))
	var kind := "character" if for_cast else "story"
	body.add_child(_button("从本机导入文件…", _open_file.bind(kind, for_cast), "quiet"))


func _show_builtin_file(entry: Dictionary, for_cast: bool, notice: String = "") -> void:
	var path: String = entry["path"]
	var pdf := path.get_extension() == "pdf"
	var subtitle := "随包 PDF 原件" if pdf else "随包 XLSX 人物卡"
	var body := _open_modal(str(entry["title"]), subtitle)
	if not FileAccess.file_exists(path):
		body.add_child(_wrap("该原件没有包含在当前安装包。", DANGER, 17))
	else:
		if pdf:
			body.add_child(_button("离线阅读 · 搜索或选页导入", ReferenceReader.show.bind(self, entry), "primary"))
			body.add_child(_button("用系统阅读器打开原版 PDF", _open_builtin_pdf.bind(entry)))
			if not _android:
				body.add_child(_button("按页导入调查…", _import_builtin_pdf.bind(entry)))
		else:
			var role_action := "使用这份人物卡开始调查" if for_cast else "加入调查员档案"
			body.add_child(_button(role_action, _use_builtin_character.bind(entry, for_cast), "primary"))
		body.add_child(_button("保存原件…", _save_builtin_copy.bind(entry, for_cast)))
	if not notice.is_empty():
		body.add_child(_wrap(notice, ACCENT, 16))
	body.add_child(_button("返回内置资料", _show_builtin_library.bind(for_cast), "quiet"))


func _open_builtin_pdf(entry: Dictionary) -> void:
	var preview := BuiltinLibrary.prepare_preview(entry["path"])
	if preview.is_empty():
		_show_builtin_file(entry, false, "无法准备 PDF 原件。")
	elif OS.shell_open(preview) != OK:
		_show_builtin_file(entry, false, "系统没有打开 PDF。可用「保存原件」将文件另存后阅读。")


func _import_builtin_pdf(entry: Dictionary) -> void:
	if _pdf_thread.is_started():
		return
	var preview := BuiltinLibrary.prepare_preview(entry["path"])
	if preview.is_empty():
		_show_builtin_file(entry, false, "无法准备 PDF 原件。")
		return
	_file_kind = "story"
	_return_to_cast = false
	_show_pdf_import(preview)


func _use_builtin_character(entry: Dictionary, for_cast: bool) -> void:
	var result := StoryImport.character_from_xlsx(entry["path"], entry["name"])
	if not result.ok:
		_show_builtin_file(entry, for_cast, result.error)
		return
	_feedback = ""
	if for_cast:
		_confirm_start(result.character)
	else:
		_file_kind = "character"
		_return_to_cast = false
		_finish_import(result)


func _save_builtin_copy(entry: Dictionary, for_cast: bool) -> void:
	var path: String = entry["path"]
	var pdf := path.get_extension() == "pdf"
	var filter := "*.pdf ; PDF ; application/pdf" if pdf else "*.xlsx ; Excel ; application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
	var source_modal := _modal
	var status := DisplayServer.file_dialog_show("保存原件", "", path.get_file(), false,
		DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray([filter]),
		func(selected: bool, files: PackedStringArray, _index: int):
			if not selected or files.is_empty():
				return
			var result := BuiltinLibrary.copy_document(path, files[0])
			if is_instance_valid(source_modal) and _modal == source_modal:
				_show_builtin_file(entry, for_cast, "已保存原件。" if result == OK else "无法保存原件。")
	)
	if status != OK:
		_show_builtin_file(entry, for_cast, "无法打开系统保存对话框。")


func _work_card(parent: VBoxContainer, story: Dictionary) -> void:
	var launch := _button(str(story.get("title", "")) + "   →", _show_investigators.bind(story))
	launch.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(launch)
	parent.add_child(_button("设置本作插画", VisualSettings.show.bind(self,story,false), "quiet"))
	var description := str(story.get("description", ""))
	if not description.is_empty():
		parent.add_child(_wrap(description, MUTED, 16))


func _open_file(kind: String, return_to_cast: bool = false) -> void:
	if _pdf_thread.is_started():
		return
	_file_kind = kind
	_return_to_cast = return_to_cast
	_file_dialog.title = "导入文档或剧本" if kind == "story" else "导入调查员"
	var filters := ["*.pdf, *.docx, *.txt, *.md, *.json ; 本地文档与剧本"] if kind == "story" else ["*.xlsx, *.docx, *.json, *.txt, *.md ; 调查员档案"]
	if _android:
		filters = [
			"*.docx ; Word 文档 ; application/vnd.openxmlformats-officedocument.wordprocessingml.document",
			"*.txt ; 纯文本 ; text/plain", "*.md ; Markdown ; text/markdown", "*.json ; 分支剧本或人物卡 ; application/json"
		]
		if kind == "character":
			filters.push_front("*.xlsx ; Excel 人物卡 ; application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
	_file_dialog.filters = PackedStringArray(filters)
	_file_dialog.popup_centered(Vector2i(855, 560))


func _files_dropped(paths: PackedStringArray) -> void:
	if paths.size() != 1 or _view != "home" or _file_dialog.visible or is_instance_valid(_modal) or _pdf_thread.is_started():
		return
	_file_kind = "character" if paths[0].get_extension().to_lower() == "xlsx" else "story"
	_return_to_cast = false
	_file_selected(paths[0])


func _file_selected(path: String) -> void:
	if _file_kind == "illustration":
		if not _photo_target.is_empty():
			var result := CustomIllustration.install(str(_photo_target.id),path)
			_art_cache.erase("photo_" + str(_photo_target.id).sha256_text())
			if result.ok:
				_save_visual(_photo_target,"photo",_photo_for_cast)
			else:
				VisualSettings.show(self,_photo_target,_photo_for_cast,result.error)
		_photo_target = {}
		return
	if _file_kind == "story" and path.get_extension().to_lower() == "pdf":
		if _android:
			_finish_import({"ok": false, "error": "请在电脑端把 PDF 提取为 UTF-8 文本，再导入手机。"})
			return
		_show_pdf_import(path)
		return
	var result := StoryImport.from_path(path) if _file_kind == "story" else StoryImport.character_from_path(path)
	_finish_import(result)


func _has_illustration(story: Dictionary) -> bool:
	return CustomIllustration.exists(str(story.id))


func _open_illustration(story: Dictionary, for_cast: bool) -> void:
	_photo_target = story
	_photo_for_cast = for_cast
	_file_kind = "illustration"
	_file_dialog.title = "选择卷内画面"
	_file_dialog.filters = PackedStringArray(["*.jpg, *.jpeg ; JPEG ; image/jpeg","*.png ; PNG ; image/png"])
	_file_dialog.popup_centered(Vector2i(855,560))


func _remove_illustration(story: Dictionary, for_cast: bool) -> void:
	var result := CustomIllustration.remove(str(story.id))
	if result != OK:
		VisualSettings.show(self,story,for_cast,"未能移除副本。")
		return
	_art_cache.erase("photo_" + str(story.id).sha256_text())
	var mode := str(story.get("visual_theme","authored"))
	_save_visual(story,"authored" if mode == "photo" else mode,for_cast)


func _save_visual(story: Dictionary, mode: String, for_cast: bool) -> void:
	if not _works.has(story.id):
		return
	var updated := story.duplicate(true)
	updated.visual_theme = mode
	_works[story.id] = updated
	if not _save_works():
		_works[story.id] = story
		VisualSettings.show(self,story,for_cast,"本次选择写入失败。")
		return
	if for_cast:
		_selected_story = updated
	VisualSettings.show(self,updated,for_cast,"已保存。")


func _show_pdf_import(path: String) -> void:
	var body := _open_modal("导入 PDF", "")
	body.add_child(_wrap(path.get_file(), ACCENT, 16))
	body.add_child(_wrap("正在读取 PDF 页数…", MUTED, 17))
	var dialog := _modal
	_run_pdf(StoryImport.pdf_page_count.bind(path), func(page_count: int):
		if is_instance_valid(dialog) and _modal == dialog:
			_show_pdf_pages(path, page_count)
	)


func _show_pdf_pages(path: String, page_count: int) -> void:
	var body := _open_modal("导入 PDF", "")
	body.add_child(_wrap(path.get_file(), ACCENT, 16))
	var hint := "页码按 PDF 阅读器显示的物理页计算。每次最多导入 60 页。"
	if page_count > 0:
		hint = "该 PDF 共 %d 页。%s" % [page_count, hint]
	else:
		hint = "未能读取总页数。%s" % hint
	body.add_child(_wrap(hint, MUTED, 17))
	var maximum := page_count if page_count > 0 else 2147483647
	var start_page := _page_picker(body, "起始页", maximum, 1)
	var end_page := _page_picker(body, "结束页", maximum, mini(maximum, 8))
	var notice := _wrap("", DANGER, 16)
	body.add_child(notice)
	var submit := _button("提取所选页并导入", func():
		_extract_pdf(path, start_page, end_page, notice)
	, "primary")
	body.add_child(submit)


func _extract_pdf(path: String, first: SpinBox, last: SpinBox, notice: Label) -> void:
	if _pdf_thread.is_started():
		return
	notice.text = "正在提取所选页…"
	var dialog := _modal
	_run_pdf(StoryImport.from_pdf.bind(path, int(first.value), int(last.value)), func(result: Dictionary):
		if not is_instance_valid(dialog) or _modal != dialog:
			return
		if result.ok:
			_finish_import(result)
		else:
			notice.text = result.error
	)


func _run_pdf(work: Callable, complete: Callable) -> void:
	_pdf_callback = complete
	if _pdf_thread.start(work) == OK:
		_pdf_poll.start()
		return
	_pdf_callback = Callable()
	_feedback = "无法启动 PDF 读取，请重试。"
	_show_library()


func _poll_pdf() -> void:
	if _pdf_thread.is_alive():
		return
	_pdf_poll.stop()
	var result: Variant = _pdf_thread.wait_to_finish()
	var complete := _pdf_callback
	_pdf_callback = Callable()
	complete.call(result)


func _page_picker(body: VBoxContainer, title: String, maximum: int, value: int) -> SpinBox:
	var row := _row(14)
	body.add_child(row)
	row.add_child(_label(title, 18, INK))
	var input := SpinBox.new()
	input.custom_minimum_size.y = 58 if _portrait else 36
	input.min_value = 1
	input.max_value = maximum
	input.value = value
	input.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(input)
	return input


func _finish_import(result: Dictionary) -> void:
	if result.get("ok", false) and _file_kind == "story" and str(result.story.id).begins_with("novel_") and result.story.entry == "page_0":
		var body := _open_modal("选择游玩方式", result.story.title)
		body.add_child(_wrap("调查员可以带着这份原文进入两种原创案情。文中摘录会成为可核对的证物。", INK, 18))
		body.add_child(_button("封库之前 · 在沿江档案馆追查", _adapt_import.bind(result.story,"archive"), "primary"))
		body.add_child(_button("停播前的信号 · 去转播站核实录音", _adapt_import.bind(result.story,"broadcast")))
		body.add_child(_button("逐页阅读 · 保留原有复核流程", _store_import.bind(result), "quiet"))
		return
	_store_import(result)


func _adapt_import(source: Dictionary, style: String) -> void:
	_store_import(Adaptation.adapt(source, style))


func _store_import(result: Dictionary) -> void:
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
		_next_seed = 0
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
	_volume_slider(body, "总音量", "volume", 65)
	_volume_slider(body, "环境声", "ambience", 100)
	_volume_slider(body, "行动与骰点音效", "effects", 100)
	body.add_child(_label("正文字号", 19, INK))
	var sizes := HFlowContainer.new()
	body.add_child(sizes)
	for step in 3:
		var selected := int(_config.get_value("accessibility","text_size",1)) == step
		var button := _button(["紧凑","标准","大字"][step], func():
			_config.set_value("accessibility", "text_size", step)
			_settings_pending(true)
			if is_instance_valid(_scene_body):
				_scene_body.add_theme_font_size_override("normal_font_size", _reading_size())
			_show_settings()
		, "primary" if selected else "quiet")
		sizes.add_child(button)
	body.add_child(_toggle("逐字显示正文", "typewriter", false))
	body.add_child(_toggle("画面动效", "motion", true))
	if _android:
		body.add_child(_toggle("检定震动", "vibration", true))
	var hint := "上下滑动可阅读正文和更多选项。" if _portrait else "正文可滚动。空格可显示当前整段文字，数字键 1–9 选择分支。"
	body.add_child(_wrap(hint, MUTED, 16))


func _reading_size() -> int:
	var scale := clampi(int(_config.get_value("accessibility", "text_size", 1)), 0, 2)
	return (30 if _portrait else 20) + (scale - 1) * (5 if _portrait else 4)


func _volume_slider(body: VBoxContainer, title: String, key: String, default: int) -> void:
	body.add_child(_label(title, 19, INK))
	var slider := HSlider.new()
	slider.custom_minimum_size.y = 52 if _portrait else 28
	slider.min_value = 0
	slider.max_value = 100
	slider.value = _config.get_value("audio", key, default)
	slider.value_changed.connect(func(value: float):
		_config.set_value("audio", key, value)
		_apply_volume()
		_settings_pending()
	)
	body.add_child(slider)


func _toggle(title: String, key: String, default: bool) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.custom_minimum_size.y = 58 if _portrait else 38
	toggle.text = title
	toggle.button_pressed = _config.get_value("accessibility", key, default)
	toggle.toggled.connect(func(enabled: bool):
		_config.set_value("accessibility", key, enabled)
		if key == "motion" and not enabled:
			_atmosphere.stop()
			if _fade_tween and _fade_tween.is_valid():
				_fade_tween.kill()
			if _pulse_tween and _pulse_tween.is_valid():
				_pulse_tween.kill()
			_fade.hide()
			_pulse.hide()
			_backdrop.scale = Vector2.ONE
		_settings_pending(true)
	)
	return toggle


func _apply_volume() -> void:
	var linear := float(_config.get_value("audio", "volume", 65)) / 100.0
	_ambience.volume_db = linear_to_db(maxf(linear * float(_config.get_value("audio","ambience",100)) / 100, 0.0001))
	_effects.volume_db = linear_to_db(maxf(linear * float(_config.get_value("audio","effects",100)) / 100, 0.0001)) - 3.0


func _play_sound(id: String) -> void:
	var path := "res://audio/%s.ogg" % id
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(path):
		_effects.stream = load(path)
		_effects.play()


func _open_modal(title: String, subtitle: String) -> VBoxContainer:
	var previous := _focus_before_modal if is_instance_valid(_modal) else get_viewport().gui_get_focus_owner()
	_close_modal(false)
	_focus_before_modal = previous
	_layer.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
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
	shell.custom_minimum_size = Vector2(652, 790) if _portrait else Vector2(660, 560)
	shell.add_theme_stylebox_override("panel", _box(Color("#0a1a1f"), EDGE, 1, 0, 28, 22))
	center.add_child(shell)
	var stack := _column(11)
	shell.add_child(stack)
	var headline := _row(10)
	stack.add_child(headline)
	var modal_title := _label(title, 39, INK, true)
	modal_title.size_flags_horizontal = SIZE_EXPAND_FILL
	modal_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	modal_title.tooltip_text = title
	headline.add_child(modal_title)
	var close := _button("关闭   ×", _close_modal, "quiet")
	headline.add_child(close)
	if not _android:
		close.grab_focus()
	if not subtitle.is_empty():
		stack.add_child(_wrap(subtitle, ACCENT, 15))
	stack.add_child(_line())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 420) if _portrait else Vector2(602, 420)
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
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
	_layer.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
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
		_navigate_back()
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


func _navigate_back() -> bool:
	if is_instance_valid(_file_dialog) and _file_dialog.visible:
		_file_dialog.hide()
	elif is_instance_valid(_modal):
		_close_modal()
	elif _view == "story":
		_return_home()
	else:
		return false
	return true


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
	if not right.is_empty():
		_space(bar)
		bar.add_child(_label(right, 14, MUTED))


func _label(value: String, font_size: int, color: Color, serif: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", roundi(font_size * 1.32) if _portrait and font_size < 48 else font_size)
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
	text.custom_minimum_size.y = roundi(height * 1.32) if _portrait else height
	text.add_theme_color_override("default_color", color)
	text.add_theme_font_size_override("normal_font_size", roundi(font_size * 1.32) if _portrait else font_size)
	text.text = value
	parent.add_child(text)


func _button(value: String, action: Callable, mode: String = "secondary") -> Button:
	var button := Button.new()
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var font_size := 16 if mode == "choice" else 18
	button.add_theme_font_size_override("font_size", roundi(font_size * 1.5) if _portrait else font_size)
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
	button.custom_minimum_size.y = 88 if _portrait else height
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
