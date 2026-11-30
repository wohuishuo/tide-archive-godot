extends SceneTree
## Runs WITHOUT --headless at 720x1280 to capture verification PNGs under E:/tide-tmp/shots/.

const SHOTS_DIR := "E:/tide-tmp/shots"
const CaseDesk = preload("res://scripts/case_desk.gd")
const LoadoutPanel = preload("res://scripts/loadout_panel.gd")
const Workshop = preload("res://scripts/investigator_workshop.gd")

var game: Control
var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _wait(seconds: float = 0.55) -> void:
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


func _find_button(root_node: Node, prefix: String) -> Button:
	for item: Node in root_node.find_children("*", "Button", true, false):
		if item is Button and item.is_visible_in_tree():
			var btn := item as Button
			if btn.text.begins_with(prefix) or btn.tooltip_text.begins_with(prefix):
				return btn
	return null


func _press(prefix: String, scope_node: Node = null) -> bool:
	var target_scope: Node = scope_node if scope_node != null else (game._modal if is_instance_valid(game._modal) else game._frame)
	var btn := _find_button(target_scope, prefix)
	if btn == null:
		printerr("Missing button '%s'" % prefix)
		_failed = true
		return false
	btn.emit_signal("pressed")
	await process_frame
	await process_frame
	return true


func _find_pending_seed(story: Dictionary, person: Dictionary) -> int:
	for s in range(1, 200):
		var probe := StorySession.new()
		probe.start(story, person, s)
		if probe.choose(1) and probe.pending_options().active:
			var opt: Dictionary = probe.pending_options()
			if bool(opt.get("can_luck", false)) and bool(opt.get("can_push", false)):
				return s
	return 42


func _choose_dest(dest: String) -> bool:
	if is_instance_valid(game._scene_view):
		game._scene_view.skip_dialogue()
		await process_frame
	var choices: Array = game._session.current().get("choices", [])
	for i in choices.size():
		if str(choices[i].get("to", "")) == dest and game._session.available(choices[i]):
			game._choose(i, 0)
			if is_instance_valid(game._fx):
				game._fx._skip_title_card()
			await _wait(0.25)
			return true
	return false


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

	var watchdog := create_timer(90.0)
	watchdog.timeout.connect(func() -> void:
		printerr("ui_screenshots timeout")
		quit(1)
	)

	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(720, 1280)
	await _wait(0.35)

	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _wait(0.85)

	# 01_title.png: Title screen with Ken Burns & dust motes
	await _capture("01_title.png")

	# 02_case_desk.png: 8-case desk including bulltown_revolver & beneath_ground
	CaseDesk.select_case(game)
	await _wait(0.45)
	await _capture("02_case_desk.png")
	game._close_modal(false)
	await _wait(0.25)

	# 03_dialogue_sprite.png: bulltown_revolver with dual sprites + ornate dialogue box + QuickMenu
	CaseDesk.select_case(game, 6)
	await _wait(0.30)
	if not await _press("接下委托"):
		quit(1)
		return
	await _wait(0.30)
	if not await _press("玛莎"):
		quit(1)
		return
	await _wait(0.25)
	if not await _press("接下委托"):
		quit(1)
		return
	await _wait(0.35)
	await _choose_dest("bt_03_atalans_entrance")
	await _choose_dest("bt_04_party_pact")
	if is_instance_valid(game._scene_view) and is_instance_valid(game._scene_view._dialogue_box):
		var bt_dbox: UiDialogueBox = game._scene_view._dialogue_box
		if bt_dbox._typing:
			bt_dbox.advance_or_finish()
		await _wait(0.45)
	await _capture("03_dialogue_sprite.png")
	if is_instance_valid(game._scene_view) and game._scene_view.has_method("_dismiss_onboarding_hint"):
		game._scene_view._dismiss_onboarding_hint()
		await _wait(0.15)
	var stage_thumb: Image = game._capture_save_thumbnail()

	# 11_fullscreen_cg.png: Full-screen CG overlay on bulltown_revolver
	if is_instance_valid(game._scene_view):
		game._unlock_cg("bt_cg_bone_regrowth")
		game._scene_view.show_cg("bt_cg_bone_regrowth", false)
		await _wait(0.40)
		await _capture("11_fullscreen_cg.png")
		game._scene_view.hide_cg(false)
		await _wait(0.25)

	# 04_choices_overlay.png: bulltown_revolver station threshold with multi-skill chip row
	await _choose_dest("bt_05_station_threshold")
	if is_instance_valid(game._scene_view) and is_instance_valid(game._scene_view._dialogue_box):
		game._scene_view.skip_dialogue()
		await _wait(0.45)
	await _capture("04_choices_overlay.png")

	# 09_loadout_personal.png: Loadout & personal pack on bulltown_revolver (Martha's inventory)
	LoadoutPanel.show(game)
	await _wait(0.45)
	await _capture("09_loadout_personal.png")
	game._close_modal(false)
	await _wait(0.25)

	# 06_pause_menu.png: Full-screen Pause Menu with ui_pause_bg.jpg
	UiPauseMenu.show(game)
	await _wait(0.45)
	await _capture("06_pause_menu.png")
	game._close_modal(false)
	await _wait(0.25)

	# 07_save_load.png: Save slot 1 with live thumbnail, then show UiSaveLoadScreen
	var thumb: Image = stage_thumb if stage_thumb != null else game._capture_save_thumbnail()
	SaveStore.write_slot(game._session.story, game._session.serialize(), 1)
	SaveStore.write_slot_extras(1, thumb, {
		"chapter": str(game._session.current().get("chapter", "")),
		"clock": game._session.clock_text() if game._session.clock_enabled() else "",
		"hp": game._session.hp,
		"sanity": game._session.sanity,
	})
	UiSaveLoadScreen.show(game, "both")
	await _wait(0.45)
	await _capture("07_save_load.png")
	game._close_modal(false)
	await _wait(0.25)

	# 08_backlog.png: Full-screen Backlog
	UiBacklog.show(game)
	await _wait(0.45)
	await _capture("08_backlog.png")
	game._close_modal(false)
	await _wait(0.25)

	# 10_timed_task.png: Thirteenth Bell timed task countdown chip warning
	game._show_home()
	await _wait(0.25)
	CaseDesk.select_case(game, 5)
	await _wait(0.25)
	if not await _press("接下委托") or not await _start_cast("沈珂"):
		quit(1)
		return
	await _wait(0.35)
	await _choose_dest("inn_lobby")
	if game._session._task_active.has("task_reach_belltower_midnight"):
		var dl := int(game._session._task_active["task_reach_belltower_midnight"].get("deadline_elapsed", 385))
		game._session.elapsed_minutes = maxi(0, dl - 15)
		game._show_scene(false)
		await _wait(0.35)
		if is_instance_valid(game._scene_view) and is_instance_valid(game._scene_view._dialogue_box):
			if game._scene_view._dialogue_box._typing:
				game._scene_view._dialogue_box.advance_or_finish()
			await _wait(0.40)
	await _capture("10_timed_task.png")

	# 05_repeat_confirm.png: Quiet Ward supply repeat investigation confirmation modal
	game._show_home()
	await _wait(0.25)
	CaseDesk.select_case(game, 2)
	await _wait(0.25)
	if not await _press("接下委托") or not await _start_cast("余雯"):
		quit(1)
		return
	await _wait(0.35)
	await _choose_dest("supply")
	if is_instance_valid(game._scene_view):
		game._scene_view.skip_dialogue()
		await process_frame
	game._choose(0, 0) # 收起皮外衣 (marks choice 0 investigated=true with repeat_text)
	await _wait(0.35)
	if is_instance_valid(game._scene_view):
		game._scene_view.skip_dialogue()
		await _wait(0.35)
		for btn: Button in game._scene_view.get_choice_buttons():
			if bool(btn.get_meta("investigated", false)):
				btn.pressed.emit()
				break
		await _wait(0.45)
	await _capture("05_repeat_confirm.png")
	game._close_modal(false)
	await _wait(0.25)

	# 12_gallery_endings.png: CG & Ending Gallery
	UiGallery.show(game)
	await _wait(0.45)
	await _capture("12_gallery_endings.png")
	game._close_modal(false)

	print("ui_screenshots finished. failed=", _failed)
	if is_instance_valid(game) and game.has_method("shutdown_audio"):
		game.shutdown_audio()
	for _i in 6:
		await process_frame
	if is_instance_valid(game):
		game.queue_free()
	await process_frame
	await process_frame
	quit(1 if _failed else 0)


func _start_cast(cast_prefix: String) -> bool:
	if not await _press(cast_prefix):
		return false
	await _wait(0.20)
	if is_instance_valid(game._modal) and _find_button(game._modal, "开始新调查") != null:
		if not await _press("开始新调查"):
			return false
		await _wait(0.20)
	if is_instance_valid(game._modal) and _find_button(game._modal, "接下委托") != null:
		return await _press("接下委托")
	return true
