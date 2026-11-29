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

	# 01_title.png
	await _capture("01_title.png")

	# 02_briefing.png via Thirteenth Bell -> 沈珂
	CaseDesk.select_case(game, 5)
	await _wait(0.35)
	if not await _press("接下委托"):
		quit(1)
		return
	await _wait(0.35)
	var bell_story: Dictionary = game._selected_story
	var shen_ke: Dictionary = bell_story.get("characters", [{}])[0]
	game._next_seed = _find_pending_seed(bell_story, shen_ke)
	if not await _press("沈珂"):
		quit(1)
		return
	await _wait(0.45)
	await _capture("02_briefing.png")

	# 03_dialogue.png (advance to inn_lobby where speaker 周万水 + portrait + paginated dialogue appear)
	if not await _press("接下委托"):
		quit(1)
		return
	await _wait(0.35)
	if is_instance_valid(game._fx):
		game._fx._skip_title_card()
	await _wait(0.35)

	# 05_pending.png first on road_arrival[1] (climb pushable failed check with luck & push active)
	if is_instance_valid(game._scene_view):
		game._scene_view.skip_dialogue()
		await process_frame
	game._choose(1, 0)
	await _wait(0.65)
	if game._session.pending_options().active:
		await _capture("05_pending.png")
		game._resolve_pending("luck")
		await _wait(0.35)
	else:
		printerr("Expected pending state for 05_pending.png")
		_failed = true

	# Now at road_ridge -> take 勘验测绘尺镜组 -> inn_lobby
	if game._session.scene_id == "road_ridge":
		if is_instance_valid(game._scene_view):
			game._scene_view.skip_dialogue()
			await process_frame
		game._choose(0, 0) # take brass_magnifying_kit -> inn_lobby
		await _wait(0.45)

	# At inn_lobby (speaker 周万水 + portrait + multi-page dialogue): capture 03_dialogue.png while dialogue box shows page 1
	if is_instance_valid(game._scene_view) and is_instance_valid(game._scene_view._dialogue_box):
		# Finish typing page 1 without skipping to choices so full page 1 text renders sharply
		var dbox: UiDialogueBox = game._scene_view._dialogue_box
		if dbox._typing:
			dbox.advance_or_finish()
		await _wait(0.35)
		await _capture("03_dialogue.png")

		# Now finish all pages so 04_choices_chips.png shows inn_lobby choice 1 with 3 skill chips + portrait
		dbox.skip_to_end()
		await _wait(0.50)
		await _capture("04_choices_chips.png")

	# Gather armor, crowbar, and trigger combat + loadout shots
	await _choose_dest("inn_corridor_hub")
	# Take storm_coat (index 2) -> inn_prep_kit
	if is_instance_valid(game._scene_view):
		game._scene_view.skip_dialogue()
		await process_frame
	game._choose(2, 0) # storm_coat -> inn_prep_kit
	await _wait(0.30)
	await _choose_dest("square_belltower")
	# Jump cleanly to square_drain_relic if needed to pick up brass_crowbar for 07_loadout & 06_combat
	if game._session.scene_id == "square_belltower":
		if is_instance_valid(game._scene_view):
			game._scene_view.skip_dialogue()
			await process_frame
		game._choose(2, 0)
		await _wait(0.30)
		if game._session.pending_options().active:
			game._resolve_pending("luck" if game._session.pending_options().can_luck else "accept")
			await _wait(0.30)
		if game._session.scene_id == "square_drain_relic":
			if is_instance_valid(game._scene_view):
				game._scene_view.skip_dialogue()
				await process_frame
			game._choose(0, 0) # take brass_crowbar -> teacher_porch
			await _wait(0.30)
		else:
			game._session.scene_id = "square_drain_relic"
			game._show_scene(false)
			await _wait(0.25)
			game._scene_view.skip_dialogue()
			await process_frame
			game._choose(0, 0)
			await _wait(0.30)

	# Ensure brass_crowbar and storm_coat are equipped in loadout before showing 07_loadout.png & 06_combat.png
	for target_item: Dictionary in [
		{"id": "brass_crowbar", "kind": "equip_weapon"},
		{"id": "storm_coat", "kind": "equip_armor"},
	]:
		var actions: Array = game._session.loadout_actions()
		for a: Dictionary in actions:
			if str(a.get("_id", "")) == target_item.id and str(a.get("_kind", "")) == target_item.kind:
				game._apply_loadout(int(a.get("code", 0)))
				break
	await _wait(0.25)
	LoadoutPanel.show(game)
	await _wait(0.45)
	await _capture("07_loadout.png")
	game._close_modal(false)
	await _wait(0.25)

	# 06_combat.png: move to square_ambush_guard and execute round 1 of combat
	game._session.scene_id = "square_ambush_guard"
	game._show_scene(false)
	await _wait(0.25)
	if is_instance_valid(game._scene_view):
		game._scene_view.skip_dialogue()
		await process_frame
	game._choose(0, 0) # starts combat against 钟楼铁钩暗哨
	await _wait(0.40)
	if game._session.in_combat():
		var c_acts: Array = game._session.combat_actions()
		if not c_acts.is_empty():
			game._apply_combat(int(c_acts[0].code))
			await _wait(0.45)
	await _capture("06_combat.png")

	# 08_character_coc7e.png: open CoC 7e investigator builder
	Workshop.show_coc7e(game, false)
	await _wait(0.45)
	await _capture("08_character_coc7e.png")
	game._close_modal(false)
	await _wait(0.25)

	# 09_ending.png: advance into ending bell_truth_archived / bell_true_dawn via ritual_climax
	game._session.clues.append("十九年闰潮失踪周期统计表")
	game._session.clues.append("暗铸双舌铜钟的逆相位原理")
	game._session.clues.append("坍塌水道中的干气囊定位")
	game._session.deductions.append("deduce_cycle_gap")
	game._session.deductions.append("deduce_bell_mechanism")
	game._session.deductions.append("deduce_safe_pocket")
	game._session.scene_id = "bell_true_dawn"
	if game._session._combat.has("active"):
		game._session._combat.active = false
	game._session._pending.clear()
	game._save()
	game._show_scene(false)
	await _wait(0.35)
	if is_instance_valid(game._scene_view):
		game._scene_view.skip_dialogue()
	await _wait(0.55)
	await _capture("09_ending.png")

	print("ui_screenshots finished. failed=", _failed)
	quit(1 if _failed else 0)
