extends SceneTree
## Runs WITHOUT --headless at 720x1280 (9:16) AND 540x1200 (20:9 tall phone)
## to capture all Tide Archive v5.0 verification PNGs under E:/tide-tmp/shots/.

const SHOTS_DIR := "E:/tide-tmp/shots"
const CaseDesk = preload("res://scripts/case_desk.gd")

var game: Control
var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _wait(seconds: float = 0.45) -> void:
	if seconds > 0.0:
		await create_timer(seconds).timeout
	await process_frame
	await process_frame


func _capture(filename: String) -> void:
	if is_instance_valid(game) and is_instance_valid(game._fx):
		game._fx._skip_title_card()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("FAIL screenshot empty for ", filename)
		_failed = true
		return
	var path := SHOTS_DIR + "/" + filename
	var err := img.save_png(path)
	if err != OK:
		printerr("FAIL save_png %s err=%d" % [path, err])
		_failed = true
	else:
		print("Captured: %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _skip_text() -> void:
	if is_instance_valid(game) and is_instance_valid(game._scene_view):
		if game._scene_view.has_method("_dismiss_onboarding_hint"):
			game._scene_view._dismiss_onboarding_hint()
		game._scene_view.skip_dialogue()


func _hide_choices_show_dialogue() -> void:
	if is_instance_valid(game) and is_instance_valid(game._scene_view):
		var c_ov := game._scene_view.get("_choice_overlay") as Control
		if c_ov != null:
			c_ov.visible = false
		var n_row := game._scene_view.get("_npc_action_strip") as Control
		if n_row != null:
			n_row.visible = false


func _jump_scene(scene_id: String) -> void:
	if is_instance_valid(game) and game._session != null:
		game._session.scene_id = scene_id
		game._show_scene(false)
		await _wait(0.35)
		_skip_text()
		await _wait(0.25)


func _start_case(case_path: String, char_index: int = 0) -> bool:
	if not FileAccess.file_exists(case_path):
		printerr("Missing case file: ", case_path)
		_failed = true
		return false
	game._open_case(case_path)
	var chars: Variant = game._selected_story.get("characters", [])
	var starter: Dictionary = chars[mini(char_index, (chars as Array).size() - 1)] if chars is Array and not (chars as Array).is_empty() else {"name": "调查员"}
	game._start(starter)
	await _wait(0.45)
	if is_instance_valid(game._fx):
		game._fx._skip_title_card()
		game._fx.set_fx_quality("high")
		game._fx.set_motion(true)
	_skip_text()
	await _wait(0.30)
	return not game._session.story.is_empty()


func _set_viewport(sz: Vector2i) -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = sz
	if is_instance_valid(game):
		game.size = Vector2(sz)
	await _wait(0.45)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("ui_screenshots.gd must run WITHOUT --headless")
		quit(1)
		return

	var mk := DirAccess.make_dir_recursive_absolute(SHOTS_DIR)
	if mk != OK and not DirAccess.dir_exists_absolute(SHOTS_DIR):
		printerr("Failed to create shots dir: ", SHOTS_DIR)
		quit(1)
		return
	for existing: String in DirAccess.get_files_at(SHOTS_DIR):
		if existing.ends_with(".png"):
			DirAccess.remove_absolute(SHOTS_DIR.path_join(existing))

	var watchdog := create_timer(120.0)
	watchdog.timeout.connect(func() -> void:
		printerr("ui_screenshots timeout")
		quit(1)
	)

	await _set_viewport(Vector2i(720, 1280))

	game = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	await _wait(0.85)

	# 01_title_720x1280.png: Dark-gothic Title screen with unobstructed investigator & smoked-glass menu
	await _capture("01_title_720x1280.png")

	# 02_case_desk.png: 10-case selector including reef_oath & black_goat_sanatorium
	CaseDesk.select_case(game)
	await _wait(0.45)
	await _capture("02_case_desk.png")
	game._close_modal(false)
	await _wait(0.25)

	# 03_reef_oath_live2d.png: Reef Oath dual Live2DPuppet VTuber dialogue (choices hidden for clean portrait!)
	if await _start_case("res://cases/reef_oath.json", 1):
		var st := game._scene_view.get("_sprite_stage") as SpriteStage
		if st != null:
			st.show_character("cast_wen_yu", "left", false)
			st.show_character("cast_gu_ye", "right", false)
			st.set_expression("cast_gu_ye", "tense")
			st.set_speaking_pulse(true, 0.72)
		_hide_choices_show_dialogue()
		await _wait(0.45)
		await _capture("03_reef_oath_live2d.png")

		# 05_armory_shop.png: Armory free-pick shop with credit-rating budget
		UiArmoryShop.show(game, game._session.scene_shop({"title": "走私码头军械与潜航补给", "max_tier": "black_market"}))
		await _wait(0.45)
		await _capture("05_armory_shop.png")
		game._close_modal(false)
		await _wait(0.25)

		# 08_objective_evac_drawer.png: Objective checklist & multi-route evacuation drawer
		UiObjectiveDrawer.show(game)
		await _wait(0.45)
		await _capture("08_objective_evac_drawer.png")
		game._close_modal(false)
		await _wait(0.25)

		# 07_monster_combat_spell.png: Mythos Monster Combat (Deep One) + live Elder Sign spell FX
		await _jump_scene("cannery_deep_one_ambush")
		var c_choices: Array = game._session.current().get("choices", [])
		for ci in c_choices.size():
			if c_choices[ci] is Dictionary and (c_choices[ci] as Dictionary).get("combat") is Dictionary:
				game._choose(ci, 0)
				break
		await _wait(0.45)
		if is_instance_valid(game._fx) and game._fx.has_method("play_spell_fx"):
			game._fx.call("play_spell_fx", "elder_sign", Color("#e5c687"), Vector2(0.5, 0.36), 1.2)
		await _wait(0.32)
		await _capture("07_monster_combat_spell.png")
		await _wait(0.95)

	# 04_black_goat_intro.png: Black Goat Sanatorium intro + Flow pure-anime Live2D sprites (nurse + director)
	if await _start_case("res://cases/black_goat_sanatorium.json", 1):
		var st2 := game._scene_view.get("_sprite_stage") as SpriteStage
		if st2 != null:
			st2.clear_immediate()
			st2.show_character("npc_bg2_nurse", "left", false)
			st2.show_character("npc_bg2_director", "right", false)
			st2.set_expression("npc_bg2_nurse", "whisper")
		_hide_choices_show_dialogue()
		await _wait(0.45)
		await _capture("04_black_goat_intro.png")

		# 06_npc_bribe_psych.png: Scene with NPC Bribe + Active Psychology Verification banner (Flow pilot)
		await _jump_scene("garage_pilot_crow")
		if is_instance_valid(game._scene_view):
			var st3 := game._scene_view.get("_sprite_stage") as SpriteStage
			if st3 != null:
				st3.clear_immediate()
				st3.show_character("npc_bg2_pilot", "center", false)
		game._session.psychology_check("雷诺兹·克劳")
		game._show_scene(false)
		await _wait(0.35)
		_skip_text()
		await _wait(0.35)
		await _capture("06_npc_bribe_psych.png")

		# 09_skill_growth.png: Post-case Skill Improvement Growth screen (rolled 1d100 -> +1d10 flash)
		game._session.mark_skill_ticked("spot_hidden")
		game._session.mark_skill_ticked("psychology")
		game._session.mark_skill_ticked("occult")
		game._session.mark_skill_ticked("firearms")
		var growth_results: Array = game._session.run_skill_growth()
		UiGrowthScreen.show(game, growth_results)
		await _wait(0.55)
		await _capture("09_skill_growth.png")
		game._close_modal(false)
		await _wait(0.25)

		# 10_pause_menu.png: Full-screen Pause Menu over ui_pause_bg.jpg
		UiPauseMenu.show(game)
		await _wait(0.45)
		await _capture("10_pause_menu.png")
		game._close_modal(false)
		await _wait(0.25)

	# --- Tall Phone 540x1200 (20:9) Multi-Aspect Comfort Verification (#30/#33) ---
	await _set_viewport(Vector2i(540, 1200))
	game._show_home()
	await _wait(0.55)
	await _capture("11_title_540x1200.png")

	if await _start_case("res://cases/reef_oath.json", 1):
		var st4 := game._scene_view.get("_sprite_stage") as SpriteStage
		if st4 != null:
			st4.show_character("cast_wen_yu", "center", false)
		await _wait(0.40)
		await _capture("12_dialogue_choices_540x1200.png")

		UiArmoryShop.show(game)
		await _wait(0.45)
		await _capture("13_armory_540x1200.png")
		game._close_modal(false)
		await _wait(0.20)

	print("ui_screenshots finished. failed=", _failed)
	if is_instance_valid(game):
		if game.has_method("shutdown_audio"):
			game.shutdown_audio()
		for _i in 6:
			await process_frame
		if game.get_parent() == root:
			root.remove_child(game)
		game.free()
		game = null
	await process_frame
	await process_frame
	quit(1 if _failed else 0)
