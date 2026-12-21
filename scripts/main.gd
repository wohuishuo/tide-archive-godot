extends Control

const INK := UiThemeBuilder.PARCHMENT
const ACCENT := UiThemeBuilder.BRASS_BRIGHT
const MUTED := UiThemeBuilder.MUTED
const EDGE := UiThemeBuilder.BRASS_DIM
const DARK := UiThemeBuilder.INK_BLACK
const DANGER := Color("#ffa992")
const GOOD := Color("#a2d9bd")
const SETTINGS := "user://settings.cfg"
const WORKS := "user://works.json"
const RULES_PRACTICE := "res://cases/keeper_practice.json"
const FIELD_TRAINING := "res://cases/field_training.json"
const FIELD_TRAINING_ID := "field_training"
const TRAINING_IDS := [FIELD_TRAINING_ID, "rain_drill"]
const RAIN_DRILL := "res://cases/rain_drill.json"
const ART_CACHE_LIMIT := 24
const BACKLOG_LIMIT := 200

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
const CharacterPanel = preload("res://scripts/character_panel.gd")
const LoadoutPanel = preload("res://scripts/loadout_panel.gd")
const RecapPanel = preload("res://scripts/recap_panel.gd")
const TimelinePanel = preload("res://scripts/timeline_panel.gd")
const RulesReference = preload("res://scripts/rules_reference.gd")

const PORTRAITS := ["lin_chao","yu_shan","he_zhou","lu_mian","tao_yan","wen_yu","shen_ke","gu_ye"]
const SKILLS := {"observe": "观察", "reason": "推理", "resolve": "意志", "fight": "斗殴", "agility": "敏捷"}
const ARTWORK := [
	"station", "archive", "coast", "lighthouse", "rules_entry", "rules_dice", "rules_clue", "rules_dread",
	"echo_arrival", "echo_relay", "echo_bunks", "echo_tunnel", "echo_basin", "echo_dawn",
	"ferry_pier", "ferry_cabin", "ferry_bell", "ferry_morning",
	"glass_shop", "glass_darkroom", "glass_courtyard", "glass_print",
	"ward_lobby", "ward_corridor", "ward_records", "ward_roof",
	"epilogue_hall", "epilogue_table",
	"bell_road", "bell_inn", "bell_square", "bell_teacher_house", "bell_harbor",
	"bell_records", "bell_forest_edge", "bell_ancient_trees", "bell_saltworks", "bell_chapel",
	"bell_cave", "bell_tower_inside", "bell_ritual", "bell_dawn", "bell_fog",
	"bt_town_board", "bt_saloon_street", "bt_saloon_interior", "bt_sheriff_office", "bt_town_dusk",
	"bt_wasteland_camp", "bt_quarantine_cabin", "bt_mine_entrance", "bt_mine_fork", "bt_main_haulage",
	"bt_mine_quarters", "bt_rehearsal_rooms", "bt_cg_campfire_shadows", "bt_cg_bone_regrowth", "bt_cg_climax_rift",
	"bg_blizzard_trail", "bg_cabin_interior", "bg_altar_hall", "bg_air_duct", "bg_rebel_bunker",
	"bg_armor_corridor", "bg_human_pens", "bg_ghoul_throne", "bg_tunnel_collapse",
	"bg_safehouse_interrogation", "bg_dossier_flashback", "bg_lakeside_epilogue",
	"bg_cg_cabin_hole", "bg_cg_butcher_freezer", "bg_cg_king_ambush",
	"rf_harbor_fog", "rf_boarding_house", "rf_smuggler_dock", "rf_harbor_office", "rf_cannery",
	"rf_church_dagon", "rf_lighthouse_exterior", "rf_lighthouse_crypt", "rf_tidal_tunnel",
	"rf_sunken_vault", "rf_tidal_shrine", "rf_evac_dawn",
	"rf_cg_deep_one_rising", "rf_cg_shoggoth_tunnel", "rf_cg_elder_seal",
	"bg2_mountain_gate", "bg2_foyer_hall", "bg2_ward_corridor", "bg2_apothecary_armory",
	"bg2_archive_library", "bg2_angled_room", "bg2_cliff_path", "bg2_helipad_storm",
	"bg2_garage_courtyard", "bg2_blackwood_altar", "bg2_migo_lab", "bg2_yellow_amphitheater",
	"bg2_cg_hound_angles", "bg2_cg_dark_young", "bg2_cg_carcosa_eclipse",
]
const AMBIENCE_BY_ART := {
	"echo_arrival": "echo_rain", "echo_bunks": "echo_rain", "echo_relay": "echo_carrier",
	"echo_tunnel": "echo_water", "echo_basin": "echo_water", "echo_dawn": "echo_morning",
	"ferry_pier":"ferry_fog", "ferry_cabin":"ferry_fog", "ferry_bell":"ferry_fog", "ferry_morning":"echo_morning",
	"glass_shop":"glass_room", "glass_darkroom":"glass_room", "glass_courtyard":"echo_rain", "glass_print":"glass_room",
	"ward_lobby":"ward_pipes", "ward_corridor":"ward_pipes", "ward_records":"glass_room", "ward_roof":"echo_morning",
	"epilogue_hall":"echo_rain", "epilogue_table":"glass_room",
	"bell_road": "bell_wind", "bell_square": "bell_wind", "bell_harbor": "bell_wind",
	"bell_chapel": "bell_wind", "bell_dawn": "bell_wind", "bell_fog": "bell_wind",
	"bell_forest_edge": "bell_forest", "bell_ancient_trees": "bell_forest",
	"bell_cave": "bell_cave", "bell_tower_inside": "bell_cave", "bell_ritual": "bell_cave",
	"bell_inn": "glass_room", "bell_teacher_house": "glass_room", "bell_records": "glass_room",
	"bell_saltworks": "echo_rain",
	"bt_town_board": "bell_wind", "bt_saloon_street": "bell_wind", "bt_town_dusk": "bell_wind",
	"bt_wasteland_camp": "bell_wind", "bt_saloon_interior": "glass_room", "bt_sheriff_office": "glass_room",
	"bt_quarantine_cabin": "glass_room", "bt_mine_entrance": "bell_cave", "bt_mine_fork": "bell_cave",
	"bt_main_haulage": "bell_cave", "bt_mine_quarters": "bell_cave", "bt_rehearsal_rooms": "bell_cave",
	"bg_blizzard_trail": "bell_wind", "bg_cabin_interior": "glass_room", "bg_altar_hall": "bell_cave",
	"bg_air_duct": "ward_pipes", "bg_rebel_bunker": "bell_cave", "bg_armor_corridor": "bell_cave",
	"bg_human_pens": "bell_cave", "bg_ghoul_throne": "bell_cave", "bg_tunnel_collapse": "bell_cave",
	"bg_safehouse_interrogation": "glass_room", "bg_dossier_flashback": "glass_room", "bg_lakeside_epilogue": "echo_morning",
	"rf_harbor_fog": "ferry_fog", "rf_boarding_house": "glass_room", "rf_smuggler_dock": "ferry_fog",
	"rf_harbor_office": "glass_room", "rf_cannery": "echo_water", "rf_church_dagon": "bell_cave",
	"rf_lighthouse_exterior": "bell_wind", "rf_lighthouse_crypt": "bell_cave", "rf_tidal_tunnel": "echo_water",
	"rf_sunken_vault": "echo_water", "rf_tidal_shrine": "bell_wind", "rf_evac_dawn": "echo_morning",
	"bg2_mountain_gate": "bell_wind", "bg2_foyer_hall": "glass_room", "bg2_ward_corridor": "ward_pipes",
	"bg2_apothecary_armory": "glass_room", "bg2_archive_library": "glass_room", "bg2_angled_room": "ward_pipes",
	"bg2_cliff_path": "echo_rain", "bg2_helipad_storm": "echo_rain", "bg2_garage_courtyard": "echo_rain",
	"bg2_blackwood_altar": "bell_cave", "bg2_migo_lab": "ward_pipes", "bg2_yellow_amphitheater": "bell_cave",
}
const CASE_DEFAULT_MUSIC := {
	"night_ferry": "investigation_tense",
	"glass_negative": "eerie",
	"quiet_ward": "eerie",
	"zero_echo": "investigation_tense",
	"last_signal": "investigation_calm",
	"thirteenth_bell": "bell_theme",
	"bulltown_revolver": "western_theme",
	"beneath_ground": "beneath_ground_theme",
	"reef_oath": "deep_sea_oath",
	"black_goat_sanatorium": "yellow_sanatorium",
	"field_training": "investigation_calm",
	"rain_drill": "investigation_calm",
	"keeper_practice_v1": "investigation_calm",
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
var _art_cache: Dictionary = {}
var _predecode_mutex := Mutex.new()
var _predecoded_images: Dictionary = {}
var _predecode_tasks: Dictionary = {}
var _sans: Font
var _serif: Font
var _root: Control
var _layer: Control
var _frame: VBoxContainer
var _scene_view: UiSceneView
var _portrait := true
var _android := false
var _modal: Control
var _focus_before_modal: Control
var _backdrop: TextureRect
var _atmosphere: Control
var _legacy_grain: ColorRect
var _fade: ColorRect
var _fade_tween: Tween
var _audio: AudioDirector
var _fx: FxLayer
var _sfx_tween: Tween
var _file_dialog: FileDialog
var _view := "home"
var _file_kind := ""
var _photo_target: Dictionary = {}
var _photo_for_cast := false
var _return_to_cast := false
var _art_id := ""
var _last_chapter := ""
var _ending_stinger_scene := ""
var _last_scene_key := ""
var _scene_gen: int = 0
var _modal_reopening := false
var _feedback := ""
var _next_seed: int = 0
var _resize_queued := false
var _pdf_thread := Thread.new()
var _pdf_poll: Timer
var _pdf_callback: Callable
var _backlog_entries: Array[Dictionary] = []
var _cached_stage_thumb: Image = null
var _modal_callable_dicts: Array[Dictionary] = []


func _ready() -> void:
	_android = OS.has_feature("android")
	_portrait = _compute_portrait()
	if not _android and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 60
	if _android:
		get_tree().set_quit_on_go_back(false)
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_sans = _load_font("res://art/interface.otf", ["Noto Sans CJK SC", "Microsoft YaHei", "PingFang SC"])
	_serif = _load_font("res://art/display.otf", ["Noto Serif CJK SC", "Songti SC", "SimSun"])
	theme = UiThemeBuilder.build(_serif, _sans)
	ConfigStore.read(_config, SETTINGS)
	_settings_timer.one_shot = true
	_settings_timer.wait_time = 0.45
	_settings_timer.timeout.connect(_flush_settings)
	add_child(_settings_timer)
	_load_works()
	_setup_sound()
	_setup_file_dialog()
	_build_backdrop()
	_setup_fx()
	_pdf_poll = Timer.new()
	_pdf_poll.wait_time = 0.1
	_pdf_poll.timeout.connect(_poll_pdf)
	add_child(_pdf_poll)
	get_window().files_dropped.connect(_files_dropped)
	if DisplayServer.get_name() != "headless" and FileAccess.file_exists("res://art/ui_pause_bg.jpg") and not _has_predecoded_or_pending("ui_pause_bg"):
		var bg_task := WorkerThreadPool.add_task(_decode_art_worker.bind("ui_pause_bg", "res://art/ui_pause_bg.jpg"))
		_predecode_mutex.lock()
		_predecode_tasks["ui_pause_bg"] = bg_task
		_predecode_mutex.unlock()
	_show_home()


func _compute_portrait() -> bool:
	var vp := get_viewport_rect().size
	return _android or vp.x < 900.0 or vp.x <= vp.y


func _on_viewport_size_changed() -> void:
	if _resize_queued:
		return
	_resize_queued = true
	call_deferred("_handle_viewport_resized")


func _handle_viewport_resized() -> void:
	_resize_queued = false
	if not is_inside_tree():
		return
	var next_portrait := _compute_portrait()
	var changed := next_portrait != _portrait
	_portrait = next_portrait
	_apply_screen_insets()
	if _view == "story" and is_instance_valid(_scene_view):
		_scene_view._update_layout()
		_scene_view.refresh_dialogue_style()
	elif changed:
		_show_home()


func _motion_enabled() -> bool:
	return bool(_config.get_value("accessibility", "motion", true))


func _fx_quality() -> String:
	return UiThemeBuilder.fx_quality(self)


func _sync_low_processor_mode() -> void:
	OS.low_processor_usage_mode = not (_view == "story" and _motion_enabled())


func _exit_tree() -> void:
	_flush_settings()
	OS.low_processor_usage_mode = true
	_wait_predecode_tasks()
	_release_modal_closures()
	shutdown_audio()
	_art_cache.clear()
	_backlog_entries.clear()
	_cached_stage_thumb = null
	_sans = null
	_serif = null
	_pdf_callback = Callable()
	StageDirector.clear_cache()
	UiThemeBuilder.clear_caches()
	_clear_optional_static_caches()
	if _pdf_thread.is_started():
		_pdf_thread.wait_to_finish()


func _clear_optional_static_caches() -> void:
	for spec: Array in [
		["res://scripts/case_desk.gd", &"clear_caches"],
		["res://scripts/character_panel.gd", &"clear_caches"],
		["res://scripts/custom_illustration.gd", &"clear_cache"],
		["res://scripts/investigator_workshop.gd", &"clear_caches"],
		["res://scripts/ui/armory_shop.gd", &"clear_caches"],
		["res://scripts/ui/briefing_card.gd", &"clear_caches"],
		["res://scripts/ui/case_map.gd", &"clear_map_cache"],
		["res://scripts/ui/combat_view.gd", &"clear_caches"],
		["res://scripts/ui/deduction_board.gd", &"clear_procedural_caches"],
		["res://scripts/ui/evidence_inspector.gd", &"clear_procedural_caches"],
		["res://scripts/ui/gallery.gd", &"clear_caches"],
		["res://scripts/ui/growth_screen.gd", &"clear_caches"],
		["res://scripts/ui/live2d_puppet.gd", &"clear_caches"],
		["res://scripts/ui/live2d_rig.gd", &"clear_static_caches"],
		["res://scripts/ui/monster_stage.gd", &"clear_fallback_cache"],
		["res://scripts/ui/objective_drawer.gd", &"clear_caches"],
		["res://scripts/ui/pause_menu.gd", &"clear_caches"],
		["res://scripts/ui/save_load_screen.gd", &"clear_caches"],
		["res://scripts/ui/spellbook_modal.gd", &"clear_caches"],
		["res://scripts/ui/title_screen.gd", &"clear_caches"],
		["res://scripts/ui/ui_aaa_assets.gd", &"clear_caches"],
		["res://scripts/ui/ui_motion.gd", &"clear_caches"],
		["res://scripts/loadout_panel.gd", &"clear_caches"],
		["res://scripts/dice_panel.gd", &"clear_caches"],
	]:
		var p: String = spec[0]
		var fn: StringName = spec[1]
		if ResourceLoader.has_cached(p):
			var scr: Script = ResourceLoader.get_cached_ref(p) as Script
			if scr != null and scr.has_method(fn):
				scr.call(fn)


func shutdown_audio() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
	if _sfx_tween != null and _sfx_tween.is_valid():
		_sfx_tween.kill()
	_sfx_tween = null
	if not is_instance_valid(_audio):
		return
	if _audio.has_method("stop_vo"):
		_audio.call("stop_vo")
	if _audio.has_method("shutdown"):
		_audio.call("shutdown")
	for tween_prop: String in ["_music_tween", "_ambience_tween", "_duck_tween", "_heartbeat_tween"]:
		var tw: Variant = _audio.get(tween_prop)
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
		_audio.set(tween_prop, null)
	for child: Node in _audio.get_children():
		if child is AudioStreamPlayer:
			var player := child as AudioStreamPlayer
			player.stop()
			player.stream = null
	var stream_cache: Variant = _audio.get("_stream_cache")
	if stream_cache is Dictionary:
		(stream_cache as Dictionary).clear()


func _release_modal_closures() -> void:
	for d: Dictionary in _modal_callable_dicts:
		for k: Variant in d.keys():
			if d[k] is Callable:
				d.erase(k)
	_modal_callable_dicts.clear()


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
	_audio = AudioDirector.new()
	add_child(_audio)
	_audio.setup()
	_apply_volume()


func _setup_fx() -> void:
	_fx = FxLayer.new()
	add_child(_fx)
	_fx.setup(_layer, _motion_enabled(), _fx_quality())
	if _fx.has_method("bind_audio") and is_instance_valid(_audio):
		_fx.call("bind_audio", _audio)
		if is_instance_valid(_legacy_grain):
			_legacy_grain.visible = false


func _setup_file_dialog() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = _android
	_file_dialog.size = _file_dialog_size()
	_file_dialog.file_selected.connect(_file_selected)
	add_child(_file_dialog)


func _file_dialog_size() -> Vector2i:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(720.0, 1280.0)
	return Vector2i(mini(855, maxi(320, int(vp.x * 0.92))), mini(560, maxi(320, int(vp.y * 0.65))))


func _load_font(path: String, fallback_names: Array[String]) -> Font:
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(fallback_names)
	var symbol_font := SystemFont.new()
	symbol_font.font_names = PackedStringArray(["Segoe UI Symbol", "Noto Sans Symbols", "Apple Symbols"])
	if ResourceLoader.exists(path):
		var font := load(path) as Font
		font.fallbacks = [system_font, symbol_font, ThemeDB.fallback_font]
		return font
	system_font.fallbacks = [symbol_font, ThemeDB.fallback_font]
	return system_font


func _build_frame(art_id: String, ambient_art: String = "") -> VBoxContainer:
	_scene_gen += 1
	_close_modal(false)
	_finish_typewriter()
	if is_instance_valid(_fx):
		if _fx.has_method("detach_stage_vfx"):
			_fx.call("detach_stage_vfx")
		if _view != "story":
			if _fx.has_method("flush_all_overlays"):
				_fx.call("flush_all_overlays")
			elif _fx.has_method("clear_scene_prompts"):
				_fx.call("clear_scene_prompts")
	if _view != "story":
		_last_scene_key = ""
		_kill_sfx_tween()
	if not is_instance_valid(_root):
		_build_backdrop()
	if is_instance_valid(_frame):
		_layer.remove_child(_frame)
		_frame.queue_free()
	if _view == "story":
		var amb_key := str(AMBIENCE_BY_ART.get(ambient_art if not ambient_art.is_empty() else art_id, "ambience"))
		_audio.set_ambience(amb_key)
	else:
		_audio.set_ambience("")
	_update_backdrop_art(art_id)
	_frame = _column(0)
	_frame.size_flags_horizontal = SIZE_EXPAND_FILL
	_frame.size_flags_vertical = SIZE_EXPAND_FILL
	_layer.add_child(_frame)
	return _frame


func _update_backdrop_art(art_id: String) -> void:
	if art_id == _art_id:
		return
	_set_art(art_id)
	_atmosphere.enter(art_id, _motion_enabled(), _fx_quality())
	if is_instance_valid(_fade_tween):
		_fade_tween.kill()
	_fade_tween = null
	_backdrop.scale = Vector2.ONE
	# Inside an active story SceneView, UiTransition handles the ink wipe so avoid double-fading / scaling 2K art.
	var use_backdrop_fade := _motion_enabled() and _fx_quality() != "low" and DisplayServer.get_name() != "headless" and not (_view == "story" and is_instance_valid(_scene_view))
	_fade.visible = use_backdrop_fade
	if use_backdrop_fade:
		_fade.modulate.a = 0.52
		_fade_tween = create_tween().bind_node(_fade)
		_fade_tween.tween_property(_fade, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_fade_tween.tween_callback(_fade.hide)
	_art_id = art_id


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
	if is_instance_valid(_audio) and _atmosphere.has_method("bind_audio"):
		_atmosphere.call("bind_audio", _audio)

	var wing_dim := ColorRect.new()
	wing_dim.color = Color(0.025, 0.02, 0.032, 0.56)
	_full(_root, wing_dim)

	_legacy_grain = ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/grain.gdshader")
	_legacy_grain.material = material
	_full(_root, _legacy_grain)

	_fade = ColorRect.new()
	_fade.color = DARK
	_fade.hide()
	_full(_root, _fade)

	_layer = MarginContainer.new()
	_full(_root, _layer)
	_apply_screen_insets()


func _apply_screen_insets() -> void:
	if not is_instance_valid(_layer):
		return
	var top := 0
	var bottom := 0
	if _android:
		var safe := DisplayServer.get_display_safe_area()
		var pixels := DisplayServer.window_get_size()
		if safe.has_area() and pixels.y > 0:
			var ratio := get_viewport_rect().size.y / float(pixels.y)
			top = maxi(top, ceili(safe.position.y * ratio))
			bottom = maxi(bottom, ceili((pixels.y - safe.end.y) * ratio))
	_layer.add_theme_constant_override("margin_left", 0)
	_layer.add_theme_constant_override("margin_right", 0)
	_layer.add_theme_constant_override("margin_top", top)
	_layer.add_theme_constant_override("margin_bottom", bottom)


func _set_art(art_id: String) -> void:
	_backdrop.texture = _texture(art_id)


func _resolve_art_path(art_id: String) -> String:
	var clean := art_id.strip_edges()
	if clean.is_empty():
		return "res://art/rules_entry.jpg"
	if clean.begins_with("res://art/"):
		if ResourceLoader.exists(clean) or FileAccess.file_exists(clean):
			return clean
		return "res://art/rules_entry.jpg"
	for ext: String in ["jpg", "png"]:
		var candidate := "res://art/%s.%s" % [clean, ext]
		if ResourceLoader.exists(candidate) or FileAccess.file_exists(candidate):
			return candidate
	return "res://art/rules_entry.jpg"


func _texture(art_id: String) -> Texture2D:
	if art_id.begins_with("photo_") and not _session.story.is_empty() and art_id == "photo_" + str(_session.story.id).sha256_text():
		if not _art_cache.has(art_id):
			var photo := CustomIllustration.texture(_session.story.id)
			if photo == null:
				return _texture(str(_session.current().get("art","station")))
			_cache_put(art_id, photo)
		else:
			var hit_photo: Texture2D = _art_cache[art_id]
			_cache_put(art_id, hit_photo)
			return hit_photo
		return _art_cache[art_id]

	var path := _resolve_art_path(art_id)
	var key := path.get_file().get_basename()
	var texture: Texture2D = _art_cache.get(key)
	if texture != null:
		_cache_put(key, texture)
		return texture

	# Check background-decoded Image buffer first.
	var pre_img: Image = _take_predecoded_image(key)
	if pre_img != null and not pre_img.is_empty():
		texture = ImageTexture.create_from_image(pre_img)
		texture.resource_path = path
		_cache_put(key, texture)
		return texture

	if ResourceLoader.has_cached(path):
		texture = ResourceLoader.get_cached_ref(path) as Texture2D
	else:
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			var decoded := Image.new()
			var ok := (decoded.load_png_from_buffer(bytes) == OK) if path.ends_with(".png") else (decoded.load_jpg_from_buffer(bytes) == OK)
			if ok and not decoded.is_empty():
				texture = ImageTexture.create_from_image(decoded)
				texture.resource_path = path
		if texture == null and ResourceLoader.exists(path):
			texture = load(path) as Texture2D

	if texture != null:
		_cache_put(key, texture)
	return texture


func _cache_put(key: String, texture: Texture2D) -> void:
	if _art_cache.has(key):
		_art_cache.erase(key)
	elif _art_cache.size() >= ART_CACHE_LIMIT:
		_art_cache.erase(_art_cache.keys().front())
	_art_cache[key] = texture


func _preload_next_scene_arts(scene: Dictionary) -> void:
	var candidates: Array[String] = []
	var scene_map: Dictionary = _session._scenes if _session.get("_scenes") is Dictionary else {}
	var story: Dictionary = _session.story if _session.story is Dictionary else {}
	for ch: Variant in scene.get("choices", []):
		if not ch is Dictionary:
			continue
		var cd := ch as Dictionary
		for dest_key: String in [str(cd.get("to", "")), str((cd.get("check", {}) if cd.get("check") is Dictionary else {}).get("fail", ""))]:
			if not dest_key.is_empty() and scene_map.has(dest_key):
				var target_art := VisualSettings.art_key(story, scene_map[dest_key])
				if not target_art.is_empty() and not candidates.has(target_art):
					candidates.append(target_art)
	var queued := 0
	for art_key: String in candidates:
		if queued >= 4:
			break
		var path := _resolve_art_path(art_key)
		var key := path.get_file().get_basename()
		if _art_cache.has(key) or _has_predecoded_or_pending(key):
			continue
		if (path.ends_with(".jpg") or path.ends_with(".png")) and FileAccess.file_exists(path):
			var task_id := WorkerThreadPool.add_task(_decode_art_worker.bind(key, path))
			_predecode_mutex.lock()
			_predecode_tasks[key] = task_id
			_predecode_mutex.unlock()
			queued += 1
		elif ResourceLoader.exists(path):
			ResourceLoader.load_threaded_request(path, "Texture2D")
			queued += 1


func _decode_art_worker(key: String, path: String) -> void:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return
	var img := Image.new()
	var ok := (img.load_png_from_buffer(bytes) == OK) if path.ends_with(".png") else (img.load_jpg_from_buffer(bytes) == OK)
	if ok and not img.is_empty():
		_predecode_mutex.lock()
		_predecoded_images[key] = img
		_predecode_mutex.unlock()


func _has_predecoded_or_pending(key: String) -> bool:
	_predecode_mutex.lock()
	var has_it := _predecoded_images.has(key) or _predecode_tasks.has(key)
	_predecode_mutex.unlock()
	return has_it


func _take_predecoded_image(key: String) -> Image:
	var task_id := -1
	_predecode_mutex.lock()
	if _predecode_tasks.has(key):
		task_id = int(_predecode_tasks[key])
		_predecode_tasks.erase(key)
	_predecode_mutex.unlock()
	if task_id >= 0 and not WorkerThreadPool.is_task_completed(task_id):
		WorkerThreadPool.wait_for_task_completion(task_id)
	_predecode_mutex.lock()
	var img: Image = _predecoded_images.get(key)
	if img != null:
		_predecoded_images.erase(key)
	_predecode_mutex.unlock()
	return img


func _wait_predecode_tasks() -> void:
	_predecode_mutex.lock()
	var task_ids := _predecode_tasks.values()
	_predecode_tasks.clear()
	_predecoded_images.clear()
	_predecode_mutex.unlock()
	for tid: Variant in task_ids:
		WorkerThreadPool.wait_for_task_completion(int(tid))


func _show_home() -> void:
	_view = "home"
	_last_chapter = ""
	_ending_stinger_scene = ""
	_last_scene_key = ""
	_scene_gen += 1
	_kill_sfx_tween()
	_scene_view = null
	_cached_stage_thumb = null
	var frame := _build_frame("ui_title_bg", "ferry_pier")
	if is_instance_valid(_fx):
		if _fx.has_method("set_modal_open"):
			_fx.call("set_modal_open", false)
		if _fx.has_method("flush_all_overlays"):
			_fx.call("flush_all_overlays")
		_fx.set_low_hp(1.0)
		_fx.set_sanity(1.0)
		_fx.set_weather("none")
	if is_instance_valid(_audio) and _audio.has_method("stop_vo"):
		_audio.call("stop_vo")
	_audio.heartbeat(false)
	_audio.play_music("title")
	_sync_low_processor_mode()
	var title_screen := UiTitleScreen.build(self, SaveStore.exists(), _works.size())
	frame.add_child(title_screen)


func _open_case(path: String) -> void:
	_next_seed = 0
	var result := StoryImport.from_path(path)
	if result.ok:
		if path.begins_with("res://cases/"):
			result.story["bundled_case"] = true
		_feedback = ""
		_show_investigators(result.story)
	else:
		_feedback = result.error
		_show_home()


func _training_menu() -> void:
	var btn_h := 88.0 if _portrait else 48.0
	var body := _open_modal("新手演练", "演练可以随时退出，正式调查的存档会保留。")
	var b1 := _button("交手与撤离", _open_case.bind(FIELD_TRAINING), "primary")
	b1.custom_minimum_size.y = btn_h
	body.add_child(b1)
	body.add_child(_wrap("先选调查员与一件装备，看看受伤怎样改变斗殴和逃跑的机会。", MUTED, 24))
	var b2 := _button("夜雨交班", _open_case.bind(RAIN_DRILL))
	b2.custom_minimum_size.y = btn_h
	body.add_child(b2)
	body.add_child(_wrap("在一次值班中练习看时间、取得信任、核对证据和照顾伤势。", MUTED, 24))


func _show_investigators(story: Dictionary) -> void:
	if story.is_empty():
		return
	if _selected_story.get("id","") != story.id:
		_next_seed = 0
	_selected_story = story
	var btn_h := 88.0 if _portrait else 46.0
	var panel := _open_modal("选择调查员", str(story.get("title", "")))
	if _works.has(story.id):
		var ill_btn := _button("卷内插画", VisualSettings.show.bind(self,story,true), "quiet")
		ill_btn.custom_minimum_size.y = btn_h
		panel.add_child(ill_btn)
	var seed_btn := _button("本局随机设置 · %s" % ("每局变化" if _next_seed == 0 else str(_next_seed)), _seed_settings, "quiet")
	seed_btn.custom_minimum_size.y = btn_h
	panel.add_child(seed_btn)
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
			photo.custom_minimum_size = Vector2(92, 106) if _portrait else Vector2(74, 82)
			photo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(photo)
		var card := _column(6)
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(card)
		var caption := "%s   ·   %s" % [person["name"], person.get("role", "调查员")]
		var select := _button(caption, _confirm_start.bind(person), "primary")
		select.custom_minimum_size.y = btn_h
		select.clip_text = true
		select.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		card.add_child(select)
		card.add_child(_wrap(str(person.get("bio", "")), MUTED, 24))
		card.add_child(_label("观察 %d   /   推理 %d   /   意志 %d" % [
			int(skills.get("observe", 50)), int(skills.get("reason", 50)), int(skills.get("resolve", 50))
		], 20, ACCENT))
		if story.get("field_rules", false):
			card.add_child(_label("斗殴 %d   /   敏捷 %d   /   生命 %d" % [
				int(skills.get("fight", StorySession.BASE_FIGHT)), int(skills.get("agility", StorySession.BASE_AGILITY)),
				int(person.get("hp", StorySession.BASE_HP))
			], 20, ACCENT))
		var btn_row := _row(8)
		btn_row.size_flags_horizontal = SIZE_EXPAND_FILL
		card.add_child(btn_row)
		var preview := _button("预览人物卡", CharacterPanel.show.bind(self, person, null, _confirm_start.bind(person), "选用此调查员"), "quiet")
		preview.custom_minimum_size.y = 76.0 if _portrait else 42.0
		preview.size_flags_horizontal = SIZE_EXPAND_FILL
		btn_row.add_child(preview)
		var armory_btn := _button("军械配装", UiArmoryShop.show_prerun.bind(self, person.duplicate(true), _confirm_start), "quiet")
		armory_btn.custom_minimum_size.y = 76.0 if _portrait else 42.0
		armory_btn.size_flags_horizontal = SIZE_EXPAND_FILL
		var shop_ic := UiThemeBuilder.icon_texture("shop")
		if shop_ic != null:
			armory_btn.icon = shop_ic
		btn_row.add_child(armory_btn)
		panel.add_child(_line())
	for extra_item: Dictionary in [
		{"label": "内置 Excel 人物卡", "fn": _show_builtin_library.bind(true), "mode": "quiet"},
		{"label": "按第七版规则创建", "fn": Workshop.show_coc7e.bind(self, true), "mode": "primary"},
		{"label": "创建自己的调查员", "fn": Workshop.show.bind(self, true), "mode": "secondary"},
		{"label": "导入调查员…", "fn": _open_file.bind("character", true), "mode": "quiet"},
	]:
		var eb := _button(str(extra_item["label"]), extra_item["fn"], str(extra_item["mode"]))
		eb.custom_minimum_size.y = btn_h
		panel.add_child(eb)
	if not _feedback.is_empty():
		panel.add_child(_wrap(_feedback, ACCENT, 24))


func _confirm_start(person: Dictionary) -> void:
	var begin := func() -> void:
		if not str(_selected_story.get("briefing", "")).strip_edges().is_empty():
			UiBriefingCard.show(self, _selected_story, _start.bind(person))
		else:
			_start(person)
	if _selected_story.get("id", "") in TRAINING_IDS or not SaveStore.exists():
		begin.call()
		return
	var btn_h := 88.0 if _portrait else 48.0
	var body := _open_modal("开始新的调查？", str(_selected_story.get("title", "")), false, "", true)
	body.add_child(_wrap("新的调查会替换当前自动存档。", INK, 24))
	var b1 := _button("开始新调查", begin, "primary")
	b1.custom_minimum_size.y = btn_h
	body.add_child(b1)
	var b2 := _button("返回调查员列表", _show_investigators.bind(_selected_story))
	b2.custom_minimum_size.y = btn_h
	body.add_child(b2)


func _start(person: Dictionary) -> void:
	_last_chapter = ""
	_ending_stinger_scene = ""
	_last_scene_key = ""
	_scene_gen += 1
	_kill_sfx_tween()
	_backlog_entries.clear()
	_cached_stage_thumb = null
	_session.start(_selected_story, person, _next_seed)
	if is_instance_valid(_fx) and _fx.has_method("flush_all_overlays"):
		_fx.call("flush_all_overlays")
	if is_instance_valid(_scene_view):
		_scene_view.reset_for_new_session()
	_save()
	_audio.ui("ui_click")
	_show_scene(false)
	_maybe_show_chapter_card()


func _replay_case() -> void:
	if _session.story.is_empty():
		_show_home()
		return
	_next_seed = 0
	_show_investigators(_session.story)


func _continue() -> void:
	_load_slot(0)


func _load_slot(slot: int) -> void:
	var saved := SaveStore.read_slot(slot)
	if not saved.is_empty() and _session.restore(saved["story"], saved["snapshot"]):
		_feedback = ""
		_last_chapter = str(_session.current().get("chapter", "")).strip_edges()
		_ending_stinger_scene = ""
		_last_scene_key = ""
		_scene_gen += 1
		_kill_sfx_tween()
		_backlog_entries.clear()
		_cached_stage_thumb = null
		if is_instance_valid(_fx) and _fx.has_method("flush_all_overlays"):
			_fx.call("flush_all_overlays")
		if is_instance_valid(_scene_view):
			_scene_view.reset_for_new_session()
		if slot != 0:
			_save()
		_show_scene(false)
		var rc: Dictionary = _session.recap()
		if not _session.history.is_empty() or not str(rc.get("authored", "")).is_empty():
			RecapPanel.show(self)
	else:
		_feedback = "无法读取当前存档。"
		_show_home()


func _seed_settings() -> void:
	var btn_h := 88.0 if _portrait else 48.0
	var panel := _open_modal("本局随机设置", "相同调查员、编号和行动顺序，将遇到相同的遭遇和骰点。")
	var input := LineEdit.new()
	input.custom_minimum_size.y = 64 if _portrait else 40
	input.placeholder_text = "输入非零整数编号"
	input.max_length = 20
	input.text = str(_next_seed) if _next_seed != 0 else ""
	panel.add_child(input)
	var notice := _wrap("", DANGER, 24)
	panel.add_child(notice)
	var b1 := _button("使用这个编号", func():
		var value := input.text.strip_edges()
		if not value.is_valid_int() or str(value.to_int()) != value or value.to_int() == 0:
			notice.text = "请输入有效的非零整数。"
			return
		_next_seed = value.to_int()
		_show_investigators(_selected_story)
	, "primary")
	b1.custom_minimum_size.y = btn_h
	panel.add_child(b1)
	var b2 := _button("每日同案 · 使用今天的编号", func():
		_next_seed = (str(_selected_story.id) + Time.get_date_string_from_system()).sha256_text().left(12).hex_to_int() + 1
		_show_investigators(_selected_story)
	)
	b2.custom_minimum_size.y = btn_h
	panel.add_child(b2)
	var b3 := _button("每局重新随机", func():
		_next_seed = 0
		_show_investigators(_selected_story)
	)
	b3.custom_minimum_size.y = btn_h
	panel.add_child(b3)


func _show_scene(animate_roll: bool = false, preserve_pending_toasts: bool = false) -> void:
	var prev_view := _view
	_view = "story"
	var scene := _session.current()
	if scene.is_empty():
		_show_home()
		return
	var scene_key := "%s:%s" % [str(_session.story.get("id", "")), _session.scene_id]
	var scene_changed := scene_key != _last_scene_key
	if scene_changed:
		_scene_gen += 1
		_last_scene_key = scene_key
		if not preserve_pending_toasts and is_instance_valid(_fx) and _fx.has_method("clear_scene_prompts"):
			_fx.call("clear_scene_prompts")
	var art_key := VisualSettings.art_key(_session.story, scene)
	var ambient_art := str(scene.get("art", "station"))

	var need_build := prev_view != "story" or not is_instance_valid(_scene_view) or not is_instance_valid(_frame) or _scene_view.get_parent() != _frame
	if need_build:
		var frame := _build_frame(art_key, ambient_art)
		_scene_view = UiSceneView.new()
		_scene_view.size_flags_horizontal = SIZE_EXPAND_FILL
		_scene_view.size_flags_vertical = SIZE_EXPAND_FILL
		frame.add_child(_scene_view)
		_scene_view.build(self)
		_scene_view.reset_for_new_session()
	else:
		_close_modal(false)
		_update_backdrop_art(art_key)

	_sync_scene_atmosphere_and_audio(scene, art_key)
	_scene_view.refresh(animate_roll)
	if is_instance_valid(_fx):
		if _fx.has_method("reconcile_after_scene_refresh"):
			_fx.call("reconcile_after_scene_refresh")
		elif is_instance_valid(_scene_view) and _scene_view.has_method("has_active_intertitle") and bool(_scene_view.call("has_active_intertitle")):
			if _fx.has_method("defer_notifications_for_intertitle"):
				_fx.call("defer_notifications_for_intertitle")
	_preload_next_scene_arts(scene)
	_sync_low_processor_mode()


func _sync_scene_atmosphere_and_audio(scene: Dictionary, art_key: String) -> void:
	var raw_text := str(scene.get("text", ""))
	var has_bgm_cmd := false
	var has_amb_cmd := false
	if raw_text.contains("[["):
		var pages := StageDirector.parse_pages(raw_text, 120)
		var p0_cmds: Array = pages[0].get("commands", []) if not pages.is_empty() else []
		for cmd_var: Variant in p0_cmds:
			if cmd_var is Dictionary:
				var k := str((cmd_var as Dictionary).get("cmd", ""))
				if k == "bgm":
					has_bgm_cmd = true
				elif k == "amb":
					has_amb_cmd = true

	if not has_bgm_cmd:
		var music_id := _resolve_scene_music(_session.story, scene)
		_audio.play_music(music_id)

	if not has_amb_cmd:
		var amb_key := str(AMBIENCE_BY_ART.get(str(scene.get("art", art_key)), "ambience"))
		_audio.set_ambience(amb_key)

	var ending_text := str(scene.get("ending", "")).strip_edges()
	var is_ending := not ending_text.is_empty()
	if is_ending and _ending_stinger_scene != _session.scene_id:
		_ending_stinger_scene = _session.scene_id
		var tone := str(scene.get("tone", ""))
		_audio.stinger("game_over" if (tone == "bad" or bool(scene.get("synthetic", false))) else "ending")

	_sync_fx_vitals()
	_sync_fx_weather(art_key)


func _resolve_scene_music(story: Dictionary, scene: Dictionary) -> String:
	var ending_text := str(scene.get("ending", "")).strip_edges()
	if not ending_text.is_empty():
		var tone := str(scene.get("tone", ""))
		return "ending_bad" if (tone == "bad" or bool(scene.get("synthetic", false))) else "ending_good"
	if _session.in_combat():
		return "danger"
	var mood := str(scene.get("mood", "")).strip_edges()
	match mood:
		"calm":
			return "investigation_calm"
		"tense":
			return "investigation_tense"
		"danger":
			return "danger"
		"eerie":
			return "eerie"
	var explicit := str(story.get("music", "")).strip_edges()
	if not explicit.is_empty():
		return explicit
	return str(CASE_DEFAULT_MUSIC.get(str(story.get("id", "")), "investigation_calm"))


func _sync_fx_vitals() -> void:
	if not is_instance_valid(_fx):
		return
	var hp_ratio := float(_session.hp) / float(maxi(1, _session.max_hp))
	var san_ratio := float(_session.sanity) / 100.0
	var is_ending := not str(_session.current().get("ending", "")).strip_edges().is_empty()
	_fx.set_low_hp(hp_ratio if not is_ending else 1.0)
	_fx.set_sanity(san_ratio if not is_ending else 1.0)
	_audio.heartbeat(_view == "story" and not is_ending and hp_ratio > 0.0 and hp_ratio <= 0.3)


func _sync_fx_weather(art_key: String) -> void:
	if not is_instance_valid(_fx):
		return
	var weather := "none"
	if art_key.begins_with("bell_ritual") or art_key.begins_with("bt_cg_campfire"):
		weather = "embers"
	elif art_key.begins_with("bg_blizzard"):
		weather = "snow"
	elif art_key.begins_with("ferry_") or art_key.begins_with("coast") or art_key.begins_with("lighthouse") or art_key.begins_with("bell_forest") or art_key.begins_with("bell_ancient") or art_key.begins_with("bell_chapel") or art_key.begins_with("rf_harbor") or art_key.begins_with("rf_smuggler") or art_key.begins_with("rf_tidal") or art_key.begins_with("rf_sunken"):
		weather = "fog"
	elif art_key.begins_with("echo_") or art_key.begins_with("rf_lighthouse") or art_key.begins_with("bg2_mountain") or art_key.begins_with("bg2_cliff") or art_key.begins_with("bg2_helipad") or art_key.begins_with("bg2_garage"):
		weather = "rain"
	elif art_key.begins_with("bg2_blackwood") or art_key.begins_with("bg2_yellow"):
		weather = "embers"
	elif art_key.begins_with("glass_") or art_key.begins_with("ward_") or art_key.begins_with("bt_mine") or art_key.begins_with("bg_") or art_key.begins_with("bg2_") or art_key.begins_with("rf_"):
		weather = "dust"
	_fx.set_weather(weather)


func _maybe_show_chapter_card() -> void:
	if _view != "story" or is_instance_valid(_modal) or _session.in_combat():
		return
	if is_instance_valid(_scene_view) and _scene_view.has_method("has_active_intertitle") and bool(_scene_view.call("has_active_intertitle")):
		return
	var scene := _session.current()
	var chapter := str(scene.get("chapter", "")).strip_edges()
	if chapter.is_empty() or chapter == _last_chapter:
		return
	_last_chapter = chapter
	if DisplayServer.get_name() == "headless":
		return
	var raw_text := str(scene.get("text", ""))
	if raw_text.contains("[[title:"):
		return
	if is_instance_valid(_fx):
		_fx.title_card(chapter, str(scene.get("place", "")))
	_audio.sfx("chapter_card")


func _choose_evidence(index: int) -> void:
	_close_modal(false)
	_finish_typewriter()
	_choose(index)


func _inspect_scene() -> void:
	var scene := _session.current()
	if scene.has("inspection") and Inspection.validate(scene).is_empty():
		if str(scene.get("art","")).begins_with("glass_"):
			_audio.sfx("glass_shutter")
		Inspection.show(self)
		return
	var body := _open_modal("现场插画", scene.title)
	var picture := TextureRect.new()
	picture.texture = _texture(VisualSettings.art_key(_session.story, scene))
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = 320 if _portrait else 280
	body.add_child(picture)
	var witness: String = scene.get("clue", "")
	if not witness.is_empty():
		body.add_child(_wrap("现场记录 · " + witness, ACCENT, 24))
	var reveal := false
	if scene.get("art","").begins_with("glass_"):
		_audio.sfx("glass_shutter")
		reveal = true
	elif scene.get("art","") == "ferry_bell":
		_audio.sfx("ferry_bell")
	if _motion_enabled():
		picture.modulate = Color(0.35, 0.07, 0.05) if reveal else Color(0.55, 0.62, 0.68)
		var tween := picture.create_tween()
		tween.tween_property(picture, "modulate", Color.WHITE, 1.15 if reveal else 0.48).set_trans(Tween.TRANS_SINE)
	var ret_btn := _button("返回笔记", _show_journal)
	ret_btn.custom_minimum_size.y = 88.0 if _portrait else 48.0
	body.add_child(ret_btn)


func _choose(index: int, slot: int = 0) -> void:
	if is_instance_valid(_scene_view) and is_instance_valid(_scene_view._dialogue_box) and not _scene_view._dialogue_box.is_finished():
		_finish_typewriter()
		return
	var scene := _session.current()
	if scene.is_empty() or not str(scene.get("ending", "")).strip_edges().is_empty():
		return
	if bool(_session.pending_options().get("active", false)) or _session.in_combat():
		return
	var choices: Array = scene.get("choices", [])
	if index < 0 or index >= choices.size():
		return
	if not _session.available(choices[index]) or _session.is_consumed(_session.scene_id, index):
		return

	var before := _capture_action_state()
	var deduction := bool(choices[index].has("deduce"))
	if not _session.choose(index, slot):
		return
	var rolled := not _session.last_result.is_empty()
	_handle_action_feedback(before, "choose", rolled, deduction, "")


func _repeat_choice(index: int) -> void:
	var scene := _session.current()
	if scene.is_empty() or not str(scene.get("ending", "")).strip_edges().is_empty():
		return
	if bool(_session.pending_options().get("active", false)) or _session.in_combat():
		return
	var before := _capture_action_state()
	if not _session.repeat_choice(index):
		return
	if DisplayServer.get_name() != "headless" and is_instance_valid(_audio):
		_audio.sfx("page_flip_big")
	_handle_action_feedback(before, "repeat", false, false, "")


func _resolve_pending(action: String) -> void:
	if not bool(_session.pending_options().get("active", false)):
		return
	var before := _capture_action_state()
	if not _session.resolve_pending(action):
		return
	_handle_action_feedback(before, "pending", action == "push", false, action)


func _apply_combat(code: int) -> void:
	if not _session.in_combat():
		return
	var before := _capture_action_state()
	if not _session.apply_combat_action(code):
		return
	_handle_action_feedback(before, "combat", true, false, "")


func _apply_loadout(code: int) -> void:
	var before_hp := _session.hp
	if not _session.apply_loadout_action(code):
		return
	if _session.hp > before_hp:
		_audio.sfx("heal")
		if is_instance_valid(_fx):
			_fx.toast("使用治疗恢复生命 +%d" % (_session.hp - before_hp), "good")
	else:
		_audio.ui("ui_click")
	_sync_fx_vitals()
	_save()
	if is_instance_valid(_scene_view):
		_scene_view.refresh(false)


func _capture_action_state() -> Dictionary:
	var pack_ids := {}
	for entry: Dictionary in _session.inventory_summary():
		pack_ids[str(entry.get("id", ""))] = true
	return {
		"clues": _session.clues.duplicate(),
		"hp": _session.hp,
		"sanity": _session.sanity,
		"luck": _session.luck,
		"trust": _session.trust.duplicate(),
		"pack_ids": pack_ids,
	}


func _handle_action_feedback(before: Dictionary, source: String, rolled: bool, deduction: bool, pending_action: String) -> void:
	if is_instance_valid(_fx) and _fx.has_method("clear_scene_prompts"):
		_fx.call("clear_scene_prompts")
	var sfx_queue: Array[String] = []
	var new_scene := _session.current()
	var cue := str(new_scene.get("cue", "")).strip_edges()

	if pending_action == "luck":
		sfx_queue.append("luck_spend")
		if is_instance_valid(_fx):
			_fx.toast("消耗 %d 点幸运改判成功" % maxi(0, int(before["luck"]) - _session.luck), "info")
	elif pending_action == "push":
		sfx_queue.append("push_roll")

	if rolled and not _session.last_result.is_empty():
		var level := str(_session.last_result.get("level", ""))
		match level:
			"critical":
				sfx_queue.append("roll_critical")
			"extreme", "hard", "regular":
				sfx_queue.append("roll_success")
			"fumble":
				sfx_queue.append("roll_fumble")
			_:
				sfx_queue.append("roll_fail")
		if _android and bool(_config.get_value("accessibility", "vibration", true)):
			Input.vibrate_handheld(35)
		if _session.last_result.has("tools") and is_instance_valid(_fx):
			var tools_list: Array = _session.last_result.get("tools", [])
			var names := PackedStringArray()
			for t: Variant in tools_list:
				names.append(str(t))
			_fx.toast("工具协同 · %s（检定提档）" % "、".join(names), "good")

	if deduction:
		sfx_queue.append("inference")

	if not cue.is_empty() and not (source == "choose" and (_session.in_combat() or bool(_session.pending_options().get("active", false)))):
		sfx_queue.append(cue)

	var before_clues: Array = before["clues"]
	var got_new_clue := false
	for clue_var: Variant in _session.clues:
		var clue_str := str(clue_var)
		if not before_clues.has(clue_str):
			got_new_clue = true
			if is_instance_valid(_fx):
				_fx.toast("获得线索 · " + clue_str, "clue")
	if got_new_clue:
		sfx_queue.append("clue")

	if not _session.active_event.is_empty():
		sfx_queue.append("dread")

	var hurt_applied := _session.hp < int(before["hp"]) or int(_session.last_wound.get("applied", 0)) > 0
	if hurt_applied:
		sfx_queue.append("hurt")
		if is_instance_valid(_fx):
			_fx.shake(9.0, 0.35)
			_fx.flash(UiThemeBuilder.CRIMSON, 0.30, 0.45)
			if _fx.has_method("trigger_impact"):
				_fx.call("trigger_impact", 0.75, UiThemeBuilder.CRIMSON_BRIGHT)
		if _android and bool(_config.get_value("accessibility", "vibration", true)):
			Input.vibrate_handheld(50)
	elif _session.hp > int(before["hp"]):
		sfx_queue.append("heal")
		if is_instance_valid(_fx):
			_fx.toast("治疗恢复生命 +%d" % (_session.hp - int(before["hp"])), "good")

	if _session.scene_sanity_loss > 0 or _session.sanity < int(before["sanity"]):
		sfx_queue.append("sanity_drop")
		if is_instance_valid(_fx) and _fx.has_method("trigger_impact"):
			_fx.call("trigger_impact", 0.85, UiThemeBuilder.SAN_PURPLE)
		if is_instance_valid(_scene_view) and is_instance_valid(_scene_view._sprite_stage) and _scene_view._sprite_stage.has_method("trigger_shock"):
			_scene_view._sprite_stage.call("trigger_shock", 0.9)

	var before_trust: Dictionary = before["trust"]
	var trust_pos := false
	var trust_neg := false
	for cid_var: Variant in _session.trust:
		var cid := str(cid_var)
		var delta := int(_session.trust[cid]) - int(before_trust.get(cid, 0))
		if delta != 0:
			if delta > 0:
				trust_pos = true
			else:
				trust_neg = true
			if is_instance_valid(_fx):
				_fx.toast("%s 信任 %+d" % [_session._contact_name(cid), delta], "trust")
	if trust_pos:
		sfx_queue.append("trust_up")
	if trust_neg:
		sfx_queue.append("trust_down")

	var before_pack: Dictionary = before["pack_ids"]
	for entry: Dictionary in _session.inventory_summary():
		var eid := str(entry.get("id", ""))
		if not eid.is_empty() and not before_pack.has(eid) and is_instance_valid(_fx):
			_fx.toast("获得物品 · " + str(entry.get("name", eid)), "item")

	var tl_events := _session.take_new_timeline_events()
	if not tl_events.is_empty():
		sfx_queue.append("clock_warning")
		if is_instance_valid(_fx):
			for ev: Variant in tl_events:
				if ev is Dictionary:
					_fx.toast("[%s] %s" % [str(ev.get("at", "")), str(ev.get("title", ""))], "warn")

	if sfx_queue.is_empty() and str(new_scene.get("ending", "")).is_empty() and source != "repeat":
		sfx_queue.append("choose")

	_play_sfx_sequence(sfx_queue)
	_save()
	_show_scene(rolled or source == "combat", true)
	_maybe_show_chapter_card()


func _kill_sfx_tween() -> void:
	if _sfx_tween != null and _sfx_tween.is_valid():
		_sfx_tween.kill()
	_sfx_tween = null


func _play_sfx_sequence(ids: Array[String]) -> void:
	_kill_sfx_tween()
	var cleaned: Array[String] = []
	for id: String in ids:
		if not id.is_empty() and (cleaned.is_empty() or cleaned[-1] != id):
			cleaned.append(id)
	if cleaned.is_empty() or not is_instance_valid(_audio):
		return
	_audio.sfx(cleaned[0])
	if cleaned.size() == 1 or not is_inside_tree():
		return
	_sfx_tween = create_tween().bind_node(self)
	for i in range(1, cleaned.size()):
		_sfx_tween.tween_interval(0.12)
		_sfx_tween.tween_callback(_audio.sfx.bind(cleaned[i]))


func _save() -> void:
	if _session.story.get("id", "") in TRAINING_IDS:
		_feedback = ""
		return
	var error := SaveStore.write_slot(_session.story, _session.serialize())
	_feedback = "" if error == OK else "无法保存进度。"


func _capture_save_thumbnail() -> Image:
	if DisplayServer.get_name() == "headless" or not is_inside_tree() or get_viewport() == null:
		return null
	if is_instance_valid(_modal) and _cached_stage_thumb != null:
		return _cached_stage_thumb
	if is_instance_valid(_layer) and not _layer.visible:
		return _cached_stage_thumb
	var tex := get_viewport().get_texture()
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	# Crop a clean 5:3 stage region covering backdrop & sprites instead of squashing full 9:16 viewport.
	var w := img.get_width()
	var h := img.get_height()
	if w > 0 and h > 0:
		var target_aspect := float(SaveStore.THUMB_WIDTH) / float(SaveStore.THUMB_HEIGHT)
		var crop_w := w
		var crop_h := int(round(float(crop_w) / target_aspect))
		if crop_h > h:
			crop_h = h
			crop_w = int(round(float(crop_h) * target_aspect))
		var crop_x := maxi(0, (w - crop_w) / 2)
		var crop_y := maxi(0, mini(h - crop_h, int(float(h) * 0.26)))
		img = img.get_region(Rect2i(crop_x, crop_y, clampi(crop_w, 1, w - crop_x), clampi(crop_h, 1, h - crop_y)))
	img.resize(SaveStore.THUMB_WIDTH, SaveStore.THUMB_HEIGHT, Image.INTERPOLATE_BILINEAR)
	_cached_stage_thumb = img
	return img


func _unlock_cg(cg_id: String) -> void:
	UiGallery.unlock_cg(self, cg_id)


func _page_key(page_idx: int) -> String:
	var sid := str(_session.story.get("id", ""))
	return "%s:%s:%d" % [sid, _session.scene_id, page_idx]


func _is_page_read(page_idx: int) -> bool:
	return _config.has_section_key("read_pages", _page_key(page_idx))


func _mark_page_read(page_idx: int) -> void:
	var k := _page_key(page_idx)
	if not _config.has_section_key("read_pages", k):
		_config.set_value("read_pages", k, true)
		_settings_pending()


func _record_backlog(speaker: String, text: String, scene_title: String, clock: String) -> void:
	if not _backlog_entries.is_empty():
		var last := _backlog_entries[-1]
		if str(last.get("text", "")) == text and str(last.get("scene_title", "")) == scene_title:
			return
	_backlog_entries.append({
		"speaker": speaker,
		"text": text,
		"scene_title": scene_title,
		"clock": clock,
	})
	if _backlog_entries.size() > BACKLOG_LIMIT:
		_backlog_entries.remove_at(0)


func _return_home() -> void:
	_selected_story = {}
	_show_home()


func _show_journal() -> void:
	var person := _session.investigator
	var btn_h := 88.0 if _portrait else 46.0
	var body := _open_modal("调查笔记", "%s   /   %s" % [person.get("name", ""), person.get("role", "")])
	for nav_item: Dictionary in [
		{"label": "任务目标与撤离方案", "fn": UiObjectiveDrawer.show.bind(self), "mode": "primary"},
		{"label": "证据桌 · 证人与推论", "fn": Desk.evidence.bind(self), "mode": "secondary"},
		{"label": "军械与秘仪补给站", "fn": UiArmoryShop.show.bind(self), "mode": "secondary"},
		{"label": "我的手帐 · 标星与判断", "fn": FieldNotes.show.bind(self), "mode": "secondary"},
		{"label": "查看现场插画", "fn": _inspect_scene, "mode": "secondary"},
		{"label": "调查存档 · 岔路手记", "fn": Desk.show_slots.bind(self), "mode": "secondary"},
		{"label": "行动教练 · 比较检定机会", "fn": Coach.show.bind(self), "mode": "secondary"},
		{"label": "时间线与大事记", "fn": TimelinePanel.show.bind(self), "mode": "quiet"},
	]:
		var btn := _button(str(nav_item["label"]), nav_item["fn"], str(nav_item["mode"]))
		btn.custom_minimum_size.y = btn_h
		body.add_child(btn)
	body.add_child(_wrap("本局编号 " + str(_session.serialize().seed), MUTED, 18))
	body.add_child(_label("理智 %d / 100   ·   幸运 %d" % [_session.sanity, _session.luck], 24, ACCENT))
	body.add_child(_wrap(str(person.get("bio", "")), MUTED, 24))
	var skills: Dictionary = person.get("skills", {})
	body.add_child(_label("观察 %d   /   推理 %d   /   意志 %d" % [
		int(skills.get("observe", 50)), int(skills.get("reason", 50)), int(skills.get("resolve", 50))
	], 22, MUTED))
	if _session.story.get("field_rules", false):
		body.add_child(_label("生命 %d/%d   /   斗殴 %d   /   敏捷 %d" % [
			_session.hp, _session.max_hp, _session.check_threshold({"skill": "fight", "difficulty": "regular"}),
			_session.check_threshold({"skill": "agility", "difficulty": "regular"})
		], 22, ACCENT))
		var gear := _session.equipment()
		body.add_child(_wrap("装备 · %s  %s" % [gear.get("name", "空手"), gear.get("description", "")], MUTED, 24))
		if _session.story.has("pack_slots"):
			body.add_child(_label("随身布包  %d / %d" % [_session.inventory_summary().size(),int(_session.story.pack_slots)], 24, ACCENT))
			for item: Dictionary in _session.inventory_summary():
				var line := "%s · %s" % [item.name, "使用中" if item.active else "在包中"]
				if int(item.charges) > 0:
					line += " · 剩 %d 次" % int(item.charges)
				body.add_child(_wrap(line, INK, 24))
	body.add_child(_line())
	body.add_child(_label("线索", 24, INK, true))
	if _session.clues.is_empty():
		body.add_child(_label("尚无记录", 24, MUTED))
	for clue: String in _session.clues:
		body.add_child(_wrap("▸  " + clue, ACCENT, 24))
	if not _session.encounters.is_empty():
		body.add_child(_line())
		body.add_child(_label("遭遇", 24, INK, true))
		for item: Dictionary in _session.encounters:
			var event: Dictionary = item["event"]
			var delta := int(event.get("sanity_applied", 0))
			var impact := " · 理智 %+d" % delta if delta != 0 else ""
			body.add_child(_wrap("%s · %s%s" % [item["scene"], event["title"], impact], MUTED, 24))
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
	body.add_child(_wrap("\n\n".join(history) if not history.is_empty() else "尚未选择调查行动", MUTED, 24))


func _show_library() -> void:
	var btn_h := 88.0 if _portrait else 46.0
	var body := _open_modal("档案库", "已导入的作品与调查员")
	for act_cfg: Dictionary in [
		{"label": "内置资料", "fn": _show_builtin_library, "mode": "secondary"},
		{"label": "调查存档", "fn": Desk.show_slots.bind(self), "mode": "secondary"},
		{"label": "结案柜", "fn": Desk.endings.bind(self), "mode": "secondary"},
		{"label": "CG 与结局鉴赏", "fn": UiGallery.show.bind(self), "mode": "secondary"},
	]:
		var ab := _button(str(act_cfg["label"]), act_cfg["fn"], str(act_cfg["mode"]))
		ab.custom_minimum_size.y = btn_h
		body.add_child(ab)
	for story: Dictionary in _works.values():
		_work_card(body, story)
	if _works.is_empty():
		var formats := "Word DOCX、TXT 和 Markdown" if _android else "PDF、Word DOCX、TXT 和 Markdown"
		body.add_child(_wrap("小说支持%s。JSON 可载入分支剧本，XLSX 可导入调查员。" % formats, MUTED, 24))
	for lib_act: Dictionary in [
		{"label": "导入文档或剧本…", "fn": _open_file.bind("story"), "mode": "primary"},
		{"label": "导入调查员…", "fn": _open_file.bind("character"), "mode": "quiet"},
		{"label": "按第七版规则创建", "fn": Workshop.show_coc7e.bind(self, false), "mode": "secondary"},
		{"label": "创建自己的调查员", "fn": Workshop.show.bind(self, false), "mode": "quiet"},
		{"label": "守秘人研习", "fn": _open_case.bind(RULES_PRACTICE), "mode": "quiet"},
	]:
		var lb := _button(str(lib_act["label"]), lib_act["fn"], str(lib_act["mode"]))
		lb.custom_minimum_size.y = btn_h
		body.add_child(lb)
	for person: Dictionary in _custom_investigators.values():
		var preview_btn := _button("调查员 · %s（预览）" % person["name"], CharacterPanel.show.bind(self, person), "quiet")
		preview_btn.custom_minimum_size.y = btn_h
		preview_btn.clip_text = true
		preview_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		body.add_child(preview_btn)
	if not _feedback.is_empty():
		body.add_child(_wrap(_feedback, ACCENT, 24))


func _show_builtin_library(for_cast: bool = false) -> void:
	var btn_h := 88.0 if _portrait else 46.0
	var heading := "内置人物卡" if for_cast else "内置资料与导入"
	var subtitle := "选择一份预设调查员" if for_cast else "PDF 原件和 Excel 人物卡随游戏提供"
	var body := _open_modal(heading, subtitle)
	if not for_cast:
		body.add_child(_label("PDF 原件", 24, ACCENT, true))
		for entry: Dictionary in BuiltinLibrary.DOCUMENTS:
			var db := _button(entry["title"], _show_builtin_file.bind(entry, false))
			db.custom_minimum_size.y = btn_h
			body.add_child(db)
		body.add_child(_label("Excel 人物卡", 24, ACCENT, true))
	for entry: Dictionary in BuiltinLibrary.CHARACTER_SHEETS:
		var cb := _button(entry["title"], _show_builtin_file.bind(entry, for_cast), "primary" if for_cast else "secondary")
		cb.custom_minimum_size.y = btn_h
		body.add_child(cb)
	var kind := "character" if for_cast else "story"
	var imp := _button("从本机导入文件…", _open_file.bind(kind, for_cast), "quiet")
	imp.custom_minimum_size.y = btn_h
	body.add_child(imp)


func _show_builtin_file(entry: Dictionary, for_cast: bool, notice: String = "") -> void:
	var btn_h := 88.0 if _portrait else 46.0
	var path: String = entry["path"]
	var pdf := path.get_extension() == "pdf"
	var subtitle := "随包 PDF 原件" if pdf else "随包 XLSX 人物卡"
	var body := _open_modal(str(entry["title"]), subtitle)
	if not FileAccess.file_exists(path):
		body.add_child(_wrap("该原件没有包含在当前安装包。", DANGER, 24))
	else:
		if pdf:
			var r_btn := _button("离线阅读 · 搜索或选页导入", ReferenceReader.show.bind(self, entry), "primary")
			r_btn.custom_minimum_size.y = btn_h
			body.add_child(r_btn)
			var sys_btn := _button("用系统阅读器打开原版 PDF", _open_builtin_pdf.bind(entry))
			sys_btn.custom_minimum_size.y = btn_h
			body.add_child(sys_btn)
			if not _android:
				var p_btn := _button("按页导入调查…", _import_builtin_pdf.bind(entry))
				p_btn.custom_minimum_size.y = btn_h
				body.add_child(p_btn)
		else:
			var role_action := "使用这份人物卡开始调查" if for_cast else "加入调查员档案"
			var u_btn := _button(role_action, _use_builtin_character.bind(entry, for_cast), "primary")
			u_btn.custom_minimum_size.y = btn_h
			body.add_child(u_btn)
		var s_btn := _button("保存原件…", _save_builtin_copy.bind(entry, for_cast))
		s_btn.custom_minimum_size.y = btn_h
		body.add_child(s_btn)
	if not notice.is_empty():
		body.add_child(_wrap(notice, ACCENT, 24))
	var ret := _button("返回内置资料", _show_builtin_library.bind(for_cast), "quiet")
	ret.custom_minimum_size.y = btn_h
	body.add_child(ret)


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
		CharacterPanel.show(self, result.character, null, _confirm_start.bind(result.character), "选用此调查员")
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
	var btn_h := 88.0 if _portrait else 46.0
	var launch := _button(str(story.get("title", "")) + "   →", _show_investigators.bind(story))
	launch.custom_minimum_size.y = btn_h
	launch.clip_text = true
	launch.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(launch)
	var vis := _button("设置本作插画", VisualSettings.show.bind(self,story,false), "quiet")
	vis.custom_minimum_size.y = btn_h
	parent.add_child(vis)
	var description := str(story.get("description", ""))
	if not description.is_empty():
		parent.add_child(_wrap(description, MUTED, 24))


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
	_file_dialog.popup_centered(_file_dialog_size())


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
	_file_dialog.popup_centered(_file_dialog_size())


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
	body.add_child(_wrap(path.get_file(), ACCENT, 24))
	body.add_child(_wrap("正在读取 PDF 页数…", MUTED, 24))
	var dialog := _modal
	_run_pdf(StoryImport.pdf_page_count.bind(path), func(page_count: int):
		if is_instance_valid(dialog) and _modal == dialog:
			_show_pdf_pages(path, page_count)
	)


func _show_pdf_pages(path: String, page_count: int) -> void:
	var body := _open_modal("导入 PDF", "")
	body.add_child(_wrap(path.get_file(), ACCENT, 24))
	var hint := "页码按 PDF 阅读器显示的物理页计算。每次最多导入 60 页。"
	if page_count > 0:
		hint = "该 PDF 共 %d 页。%s" % [page_count, hint]
	else:
		hint = "未能读取总页数。%s" % hint
	body.add_child(_wrap(hint, MUTED, 24))
	var maximum := page_count if page_count > 0 else 2147483647
	var start_page := _page_picker(body, "起始页", maximum, 1)
	var end_page := _page_picker(body, "结束页", maximum, mini(maximum, 8))
	var notice := _wrap("", DANGER, 24)
	body.add_child(notice)
	var submit := _button("提取所选页并导入", func():
		_extract_pdf(path, start_page, end_page, notice)
	, "primary")
	submit.custom_minimum_size.y = 88.0 if _portrait else 48.0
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
	row.add_child(_label(title, 24, INK))
	var input := SpinBox.new()
	input.custom_minimum_size.y = 64 if _portrait else 40
	input.min_value = 1
	input.max_value = maximum
	input.value = value
	input.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(input)
	return input


func _finish_import(result: Dictionary) -> void:
	if result.get("ok", false) and _file_kind == "story" and str(result.story.id).begins_with("novel_") and result.story.entry == "page_0":
		var btn_h := 88.0 if _portrait else 48.0
		var body := _open_modal("选择游玩方式", result.story.title)
		body.add_child(_wrap("调查员可以带着这份原文进入两种原创案情。文中摘录会成为可核对的证物。", INK, 24))
		for way: Dictionary in [
			{"label": "封库之前 · 在沿江档案馆追查", "fn": _adapt_import.bind(result.story,"archive"), "mode": "primary"},
			{"label": "停播前的信号 · 去转播站核实录音", "fn": _adapt_import.bind(result.story,"broadcast"), "mode": "secondary"},
			{"label": "逐页阅读 · 保留原有复核流程", "fn": _store_import.bind(result), "mode": "quiet"},
		]:
			var b := _button(str(way["label"]), way["fn"], str(way["mode"]))
			b.custom_minimum_size.y = btn_h
			body.add_child(b)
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
	var data: Variant = null
	for candidate: String in [WORKS, WORKS + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if parsed is Dictionary:
			data = parsed
			break
	if not data is Dictionary:
		return
	for story: Variant in data.get("stories", []):
		if story is Dictionary and StoryImport.validate(story).get("ok", false):
			_works[story["id"]] = story
	for person: Variant in data.get("characters", []):
		if person is Dictionary:
			var result := StoryImport._character(person)
			if result.get("ok", false):
				var ch: Dictionary = result["character"]
				if person.has("weapon") and person["weapon"] is Dictionary:
					ch["weapon"] = (person["weapon"] as Dictionary).duplicate(true)
				_custom_investigators[ch["id"]] = ch


func _save_works() -> bool:
	var pending := WORKS + ".tmp"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"stories": _works.values(), "characters": _custom_investigators.values()}))
	file.flush()
	var status := file.get_error()
	file.close()
	if status != OK:
		return false
	var pending_abs := ProjectSettings.globalize_path(pending)
	var target_abs := ProjectSettings.globalize_path(WORKS)
	var backup_abs := ProjectSettings.globalize_path(WORKS + ".bak")
	if FileAccess.file_exists(WORKS):
		var existing: Variant = JSON.parse_string(FileAccess.get_file_as_string(WORKS))
		if existing is Dictionary:
			if DirAccess.rename_absolute(target_abs, backup_abs) != OK:
				return false
	return DirAccess.rename_absolute(pending_abs, target_abs) == OK


func _show_settings() -> void:
	var body := _open_modal("声音与画面设置", "字体、阅读速度、对话窗透明度与特效档位")
	var btn_h := 88.0 if _portrait else 44.0

	_volume_slider(body, "总音量", "volume", 65)
	_volume_slider(body, "音乐", "music", 70)
	_volume_slider(body, "环境声", "ambience", 100)
	_volume_slider(body, "行动与骰点音效", "effects", 100)
	_volume_slider(body, "角色配音", "voice", 90)
	var voice_toggle := CheckButton.new()
	voice_toggle.custom_minimum_size.y = 64 if _portrait else 42
	voice_toggle.text = "启用角色语音配音"
	voice_toggle.add_theme_font_size_override("font_size", 24 if _portrait else 20)
	voice_toggle.button_pressed = bool(_config.get_value("audio", "voice_enabled", true))
	voice_toggle.toggled.connect(func(enabled: bool):
		_config.set_value("audio", "voice_enabled", enabled)
		if not enabled and is_instance_valid(_audio) and _audio.has_method("stop_vo"):
			_audio.call("stop_vo")
		_apply_volume()
		_settings_pending(true)
	)
	body.add_child(voice_toggle)

	body.add_child(_line())
	body.add_child(_label("正文字号（三档）", 24, INK))
	var sizes := HFlowContainer.new()
	sizes.add_theme_constant_override("h_separation", 8)
	sizes.add_theme_constant_override("v_separation", 8)
	body.add_child(sizes)
	var cur_sz := clampi(int(_config.get_value("accessibility", "text_size", 1)), 0, 2)
	var sz_labels: PackedStringArray = ["标准 (26px)", "较大 (28px)", "超大 (30px)"]
	for step in 3:
		var lbl: String = sz_labels[step]
		var button := _button(lbl, func():
			_config.set_value("accessibility", "text_size", step)
			_settings_pending(true)
			if is_instance_valid(_scene_view):
				_scene_view.refresh_dialogue_style()
			_show_settings()
		, "primary" if cur_sz == step else "quiet")
		button.custom_minimum_size.y = btn_h
		sizes.add_child(button)

	body.add_child(_label("文字显示速度", 24, INK))
	var speeds := HFlowContainer.new()
	speeds.add_theme_constant_override("h_separation", 8)
	speeds.add_theme_constant_override("v_separation", 8)
	body.add_child(speeds)
	var cur_spd := clampi(int(_config.get_value("accessibility", "text_speed", 1)), 0, 3)
	var spd_labels: PackedStringArray = ["慢速", "标准", "快速", "瞬间"]
	for step in 4:
		var lbl: String = spd_labels[step]
		var button := _button(lbl, func():
			_config.set_value("accessibility", "text_speed", step)
			_settings_pending(true)
			_show_settings()
		, "primary" if cur_spd == step else "quiet")
		button.custom_minimum_size.y = btn_h
		speeds.add_child(button)

	body.add_child(_label("自动播放速度", 24, INK))
	var autos := HFlowContainer.new()
	autos.add_theme_constant_override("h_separation", 8)
	autos.add_theme_constant_override("v_separation", 8)
	body.add_child(autos)
	var cur_auto := clampi(int(_config.get_value("accessibility", "auto_speed", 1)), 0, 2)
	var auto_labels: PackedStringArray = ["慢速", "标准", "快速"]
	for step in 3:
		var lbl: String = auto_labels[step]
		var button := _button(lbl, func():
			_config.set_value("accessibility", "auto_speed", step)
			_settings_pending(true)
			_show_settings()
		, "primary" if cur_auto == step else "quiet")
		button.custom_minimum_size.y = btn_h
		autos.add_child(button)

	body.add_child(_label("对话窗不透明度", 24, INK))
	var op_slider := HSlider.new()
	op_slider.custom_minimum_size.y = 56 if _portrait else 30
	op_slider.min_value = 60
	op_slider.max_value = 100
	op_slider.step = 2
	op_slider.value = int(_config.get_value("accessibility", "dialog_opacity", 92))
	op_slider.value_changed.connect(func(value: float):
		_config.set_value("accessibility", "dialog_opacity", int(value))
		if is_instance_valid(_scene_view):
			_scene_view.refresh_dialogue_style()
		_settings_pending()
	)
	body.add_child(op_slider)

	body.add_child(_label("特效档位（Android 默认中）", 24, INK))
	var fx_flow := HFlowContainer.new()
	fx_flow.add_theme_constant_override("h_separation", 8)
	fx_flow.add_theme_constant_override("v_separation", 8)
	body.add_child(fx_flow)
	var cur_fx := _fx_quality()
	for tier_def: Dictionary in [
		{"key": "high", "label": "高"},
		{"key": "medium", "label": "中"},
		{"key": "low", "label": "低"},
	]:
		var tk := str(tier_def["key"])
		var btn := _button(str(tier_def["label"]), func():
			_config.set_value("accessibility", "fx_quality", tk)
			if is_instance_valid(_fx):
				_fx.set_fx_quality(tk)
			_atmosphere.enter(_art_id, _motion_enabled(), tk)
			_settings_pending(true)
			_show_settings()
		, "primary" if cur_fx == tk else "quiet")
		btn.custom_minimum_size.y = btn_h
		fx_flow.add_child(btn)

	body.add_child(_toggle("逐字显示正文", "typewriter", true))
	body.add_child(_toggle("画面动效", "motion", true))
	if _android:
		body.add_child(_toggle("检定震动", "vibration", true))
	var hint := "点击画面或对话框继续翻页；快捷栏可自动、快进已读与隐藏界面。" if _portrait else "空格键完成或翻页，数字键 1–9 选择分支，J 键查看笔记，ESC 打开暂停菜单。"
	body.add_child(_wrap(hint, MUTED, 20))


func _reading_size() -> int:
	var scale := clampi(int(_config.get_value("accessibility", "text_size", 1)), 0, 2)
	return [26, 28, 30][scale]


func _volume_slider(body: VBoxContainer, title: String, key: String, default: int) -> void:
	body.add_child(_label(title, 24, INK))
	var slider := HSlider.new()
	slider.custom_minimum_size.y = 56 if _portrait else 30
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
	toggle.custom_minimum_size.y = 64 if _portrait else 42
	toggle.text = title
	toggle.add_theme_font_size_override("font_size", 24 if _portrait else 20)
	toggle.button_pressed = _config.get_value("accessibility", key, default)
	toggle.toggled.connect(func(enabled: bool):
		_config.set_value("accessibility", key, enabled)
		if key == "motion":
			if is_instance_valid(_fx):
				_fx.set_motion(enabled)
			_sync_low_processor_mode()
			if not enabled:
				_atmosphere.stop()
				if _fade_tween and _fade_tween.is_valid():
					_fade_tween.kill()
				_fade.hide()
				_backdrop.scale = Vector2.ONE
		_settings_pending(true)
	)
	return toggle


func _apply_volume() -> void:
	var master_val := clampi(int(_config.get_value("audio", "volume", 65)), 0, 100)
	var master_idx := AudioServer.get_bus_index(&"Master")
	if master_idx != -1:
		AudioServer.set_bus_mute(master_idx, master_val <= 0)
		AudioServer.set_bus_volume_db(master_idx, -80.0 if master_val <= 0 else linear_to_db(float(master_val) / 100.0))
	if is_instance_valid(_audio):
		var music_val := int(_config.get_value("audio", "music", 70))
		var amb_val := int(_config.get_value("audio", "ambience", 100))
		var sfx_val := int(_config.get_value("audio", "effects", 100))
		var voice_on := bool(_config.get_value("audio", "voice_enabled", true))
		var voice_val := int(_config.get_value("audio", "voice", 90)) if voice_on else 0
		_audio.apply_volumes(music_val, amb_val, sfx_val)
		if _audio.has_method("apply_voice_volume"):
			_audio.call("apply_voice_volume", voice_val)


func _open_modal(title: String, subtitle: String, fullscreen: bool = false, bg_image: String = "", compact: bool = false) -> VBoxContainer:
	var previous := _focus_before_modal if is_instance_valid(_modal) else get_viewport().gui_get_focus_owner()
	_modal_reopening = is_instance_valid(_modal)
	_close_modal(false)
	_modal_reopening = false
	if is_instance_valid(_fx):
		if _fx.has_method("set_modal_open"):
			_fx.call("set_modal_open", true)
		else:
			if _fx.has_method("_skip_title_card"):
				_fx.call("_skip_title_card")
			if _fx.has_method("set_weather_paused"):
				_fx.call("set_weather_paused", true)
			elif _fx.has_method("set_weather"):
				_fx.call("set_weather", "none")
	if is_instance_valid(_atmosphere):
		if _atmosphere.has_method("set_paused"):
			_atmosphere.call("set_paused", true)
		else:
			_atmosphere.visible = false
	_focus_before_modal = previous
	if is_instance_valid(_layer):
		_layer.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		# Fully opaque fullscreen modals (e.g. Pause Menu) completely cover the stage; hide _layer/_backdrop to stop hidden shader/particle draw calls.
		var hide_behind := fullscreen and not bg_image.is_empty()
		_layer.visible = not hide_behind
		if is_instance_valid(_backdrop):
			_backdrop.visible = not hide_behind
	if is_instance_valid(_audio) and bg_image.is_empty():
		_audio.ui("ui_open")

	_modal = Control.new()
	_modal.z_index = 20
	add_child(_modal)
	_modal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP

	var shade := ColorRect.new()
	shade.color = Color("#040306ea")
	_full(_modal, shade)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(ev: InputEvent) -> void:
		var tapped: bool = (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed)
		if tapped:
			_close_modal()
			shade.accept_event()
	)

	var vp := get_viewport_rect().size
	if vp.x <= 0.0:
		vp = Vector2(720.0, 1280.0) if _portrait else Vector2(1366.0, 768.0)
	var desktop := vp.x > vp.y and vp.x > 760.0
	var sheet_w := clampf(vp.y * (720.0 / 1280.0), 540.0, 620.0) if desktop else vp.x
	sheet_w = minf(sheet_w, maxf(320.0, vp.x - (24.0 if desktop else (36.0 if compact else 0.0))))
	var max_h := vp.y if fullscreen else vp.y * (0.88 if desktop else 0.86)
	var scroll_h := clampf(vp.y * 0.62, 260.0, maxf(260.0, max_h - 165.0))
	if fullscreen:
		scroll_h = maxf(320.0, max_h - 170.0)

	var sheet_wrap := VBoxContainer.new()
	sheet_wrap.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sheet_wrap.alignment = BoxContainer.ALIGNMENT_CENTER if (fullscreen or compact) else BoxContainer.ALIGNMENT_END
	sheet_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal.add_child(sheet_wrap)

	var center_row := HBoxContainer.new()
	center_row.alignment = BoxContainer.ALIGNMENT_CENTER
	center_row.size_flags_horizontal = SIZE_EXPAND_FILL
	center_row.size_flags_vertical = SIZE_EXPAND_FILL if fullscreen else (SIZE_SHRINK_CENTER if compact else SIZE_SHRINK_END)
	center_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet_wrap.add_child(center_row)

	var shell := PanelContainer.new()
	if desktop:
		shell.custom_minimum_size = Vector2(sheet_w, max_h if fullscreen else 0.0)
		shell.size_flags_horizontal = SIZE_SHRINK_CENTER
	else:
		shell.custom_minimum_size = Vector2(0.0, max_h if fullscreen else 0.0)
		shell.size_flags_horizontal = SIZE_EXPAND_FILL
	shell.size_flags_vertical = SIZE_EXPAND_FILL if fullscreen else (SIZE_SHRINK_CENTER if compact else SIZE_SHRINK_END)
	shell.mouse_filter = Control.MOUSE_FILTER_STOP
	shell.clip_contents = true
	if not bg_image.is_empty():
		shell.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#09070e8c"), UiThemeBuilder.BRASS, 1, 0, 0, 0))
	else:
		var sheet_box := UiThemeBuilder.flat_box(Color("#0b0910f2"), Color("#c29e6288"), 1, 2, 16, 14)
		sheet_box.border_width_top = 2
		shell.add_theme_stylebox_override("panel", sheet_box)
	center_row.add_child(shell)

	if not bg_image.is_empty() and (ResourceLoader.exists(bg_image) or FileAccess.file_exists(bg_image)):
		var bg_tex := _texture(bg_image)
		if bg_tex != null:
			var bg_rect := TextureRect.new()
			bg_rect.texture = bg_tex
			bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			bg_rect.modulate = Color(1.0, 1.0, 1.0, 0.96)
			_full(shell, bg_rect)
			var bg_dim := ColorRect.new()
			bg_dim.color = Color("#06050a52")
			_full(shell, bg_dim)

	var inner_margin := MarginContainer.new()
	inner_margin.size_flags_horizontal = SIZE_EXPAND_FILL
	inner_margin.size_flags_vertical = SIZE_EXPAND_FILL
	var pad := 18 if not bg_image.is_empty() else 0
	inner_margin.add_theme_constant_override("margin_left", pad)
	inner_margin.add_theme_constant_override("margin_right", pad)
	inner_margin.add_theme_constant_override("margin_top", pad)
	inner_margin.add_theme_constant_override("margin_bottom", pad)
	shell.add_child(inner_margin)

	var stack := _column(10)
	stack.size_flags_horizontal = SIZE_EXPAND_FILL
	stack.size_flags_vertical = SIZE_EXPAND_FILL
	inner_margin.add_child(stack)

	var headline := _row(10)
	stack.add_child(headline)
	var modal_title := _label(title, 26, INK, true)
	modal_title.size_flags_horizontal = SIZE_EXPAND_FILL
	modal_title.clip_text = true
	modal_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	modal_title.tooltip_text = title
	headline.add_child(modal_title)
	var close := _button("关闭   ×", _close_modal, "quiet")
	close.custom_minimum_size.y = 64.0 if _portrait else 44.0
	UiThemeBuilder.attach_gothic_plate(close, "secondary", 8.0, Color.TRANSPARENT, 0.0, false)
	headline.add_child(close)
	if not _android:
		close.grab_focus()
	if not subtitle.is_empty():
		stack.add_child(_wrap(subtitle, ACCENT, 20 if _portrait else 17))
	stack.add_child(UiThemeBuilder.make_ornament_divider(UiThemeBuilder.BRASS))
	var body: VBoxContainer
	if compact:
		body = _column(12)
		body.size_flags_horizontal = SIZE_EXPAND_FILL
		stack.add_child(body)
	else:
		var scroll := SmoothScroll.new()
		scroll.custom_minimum_size = Vector2(0, scroll_h)
		scroll.size_flags_horizontal = SIZE_EXPAND_FILL
		scroll.size_flags_vertical = SIZE_EXPAND_FILL
		stack.add_child(scroll)
		# Prevent unusually wide modal children (e.g. workshop tables) from pushing shell past 540px viewports.
		if not desktop:
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		body = _column(10)
		body.size_flags_horizontal = SIZE_EXPAND_FILL
		scroll.add_child(body)

	if _motion_enabled() and DisplayServer.get_name() != "headless":
		shade.modulate.a = 0.0
		shell.modulate.a = 0.0
		var tw := create_tween().bind_node(_modal).set_parallel(true)
		tw.tween_property(shade, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)
		tw.tween_property(shell, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if not fullscreen and not compact:
			sheet_wrap.position.y = 32.0
			tw.tween_property(sheet_wrap, "position:y", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	return body


func _close_modal(restore_focus: bool = true) -> void:
	if not is_instance_valid(_modal):
		_release_modal_closures()
		return
	if restore_focus and is_instance_valid(_audio):
		_audio.ui("ui_close")
	_release_modal_closures()
	remove_child(_modal)
	_modal.queue_free()
	_modal = null
	if is_instance_valid(_layer):
		_layer.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		_layer.visible = true
	if is_instance_valid(_backdrop):
		_backdrop.visible = true
	if restore_focus and is_instance_valid(_focus_before_modal) and _focus_before_modal.is_inside_tree():
		_focus_before_modal.grab_focus()
	_focus_before_modal = null
	if _modal_reopening:
		return
	if is_instance_valid(_atmosphere):
		if _atmosphere.has_method("set_paused"):
			_atmosphere.call("set_paused", false)
		else:
			_atmosphere.visible = true
	if is_instance_valid(_fx):
		if _fx.has_method("set_modal_open"):
			_fx.call("set_modal_open", false)
		elif _fx.has_method("set_weather_paused"):
			_fx.call("set_weather_paused", false)
		elif _view == "story" and _fx.has_method("set_weather"):
			_sync_fx_weather(_art_id)


func _finish_typewriter() -> void:
	if is_instance_valid(_scene_view):
		_scene_view.skip_dialogue()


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
	if is_instance_valid(_scene_view) and _scene_view.is_cg_visible():
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_scene_view.hide_cg(_motion_enabled())
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_J:
		_show_journal()
	elif event.keycode == KEY_SPACE and is_instance_valid(_scene_view) and is_instance_valid(_scene_view._dialogue_box) and not _scene_view._dialogue_box.is_finished():
		_scene_view._dialogue_box.advance_or_finish()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9 and is_instance_valid(_scene_view):
		var index: int = event.keycode - KEY_1
		var buttons := _scene_view.get_choice_buttons()
		if index < buttons.size() and buttons[index].is_visible_in_tree() and not buttons[index].disabled:
			buttons[index].pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _navigate_back() -> bool:
	if is_instance_valid(_file_dialog) and _file_dialog.visible:
		_file_dialog.hide()
	elif is_instance_valid(_modal):
		_close_modal()
	elif is_instance_valid(_scene_view) and _scene_view.is_cg_visible():
		_scene_view.hide_cg(_motion_enabled())
	elif _view == "story":
		UiPauseMenu.show(self)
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
	bar.add_child(_label(left, 16, MUTED))
	if not right.is_empty():
		_space(bar)
		bar.add_child(_label(right, 16, MUTED))


func _label(value: String, font_size: int, color: Color, serif: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	if serif and _serif != null:
		label.add_theme_font_override("font", _serif)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _wrap(value: String, color: Color, size: int = 24) -> Label:
	var label := _label(value, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _compact_text(parent: VBoxContainer, value: String, color: Color, font_size: int, height: int) -> void:
	var text := RichTextLabel.new()
	text.fit_content = true
	text.scroll_active = false
	text.custom_minimum_size.y = height
	text.add_theme_color_override("default_color", color)
	text.add_theme_font_size_override("normal_font_size", font_size)
	text.text = value
	parent.add_child(text)


func _button(value: String, action: Callable, mode: String = "secondary") -> Button:
	if is_instance_valid(_modal) and action.is_valid():
		for arg: Variant in action.get_bound_arguments():
			if arg is Dictionary:
				var arg_dict := arg as Dictionary
				var seen := false
				for existing: Dictionary in _modal_callable_dicts:
					if is_same(existing, arg_dict):
						seen = true
						break
				if not seen:
					_modal_callable_dicts.append(arg_dict)
	var button := Button.new()
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var font_size := 24 if _portrait else (17 if mode == "choice" else 19)
	button.add_theme_font_size_override("font_size", font_size)
	var height := 46
	if mode == "quiet":
		height = 42
	elif mode == "choice":
		height = 40
	button.custom_minimum_size.y = 64 if _portrait else height
	UiThemeBuilder.style_button(button, "primary" if mode == "primary" else ("quiet" if mode == "quiet" else "normal"), 14, 8)
	button.button_down.connect(func() -> void:
		if _motion_enabled() and DisplayServer.get_name() != "headless":
			button.pivot_offset = button.size * 0.5
			button.scale = Vector2(0.97, 0.97)
	)
	button.button_up.connect(func() -> void:
		if is_instance_valid(button):
			button.scale = Vector2.ONE
	)
	button.pressed.connect(func() -> void:
		if is_instance_valid(_audio):
			_audio.ui("ui_click")
		if is_instance_valid(_fx):
			_fx.pop(button)
		action.call()
	)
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
