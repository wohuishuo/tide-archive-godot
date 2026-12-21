extends SceneTree
## Headless UI lifecycle exercise. Run with -- --cycles=16 or -- --seconds=3600.

const CORE := ["zero_echo", "night_ferry", "glass_negative", "quiet_ward", "last_signal", "thirteenth_bell", "bulltown_revolver", "beneath_ground", "reef_oath", "black_goat_sanatorium"]
const TUTORIALS := ["field_training", "rain_drill"]
var _game: Control
var _cycles := 16
var _duration := 0
var _started_msec := 0
var _last_report_msec := 0
var _peak_nodes := 0
var _window_nodes: Array[int] = []
var _baseline_nodes := 0
var _baseline_orphans := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cycles="):
			_cycles = maxi(1, arg.trim_prefix("--cycles=").to_int())
		elif arg.begins_with("--seconds="):
			_duration = maxi(1, arg.trim_prefix("--seconds=").to_int())
	call_deferred("_run")


func _run() -> void:
	_started_msec = Time.get_ticks_msec()
	if not _validate_fresh_profile():
		return
	if not await _create_game():
		_fail("Could not instantiate main.tscn")
		return
	_sample(true)
	var index := 0
	while index < _cycles or (_duration > 0 and Time.get_ticks_msec() - _started_msec < _duration * 1000):
		var total_modules := CORE.size() + TUTORIALS.size()
		var slot := index % total_modules
		var module: String = CORE[slot] if slot < CORE.size() else TUTORIALS[slot - CORE.size()]
		if not await _exercise_cycle(index, module):
			return
		index += 1
		if index % 12 == 0:
			await _drain()
			_sample(false)
			var persisted := SaveStore.read_slot()
			if persisted.is_empty():
				_fail("Regular story save missing before recreation at cycle %d" % index)
				return
			await _cleanup_game()
			if not await _create_game():
				_fail("Could not recreate main.tscn at cycle %d" % index)
				return
			await _drain()
			_game._continue()
			await _drain()
			if is_instance_valid(_game._modal):
				_game._close_modal(false)
				await _drain()
			var restored: Dictionary = _game._session.serialize()
			if restored.get("story_id", "") != persisted.story.get("id", "") or restored.get("scene_id", "") != persisted.snapshot.get("scene_id", "") or restored.get("choices", []) != persisted.snapshot.get("choices", []):
				_fail("Persisted restore mismatch at cycle %d" % index)
				return
			_sample(false)
		if _duration > 0:
			await create_timer(35.0).timeout
		if Time.get_ticks_msec() - _last_report_msec >= 600_000:
			_last_report_msec = Time.get_ticks_msec()
			print("UI endurance: cycles=%d nodes=%d orphans=%d static_mem=%d" % [index, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC)])
	await _drain()
	_sample(false)
	print("UI endurance passed: cycles=%d nodes=%d orphans=%d static_mem=%d" % [index, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC)])
	await _cleanup_game()
	quit(0)


func _cleanup_game() -> void:
	if is_instance_valid(_game):
		if _game.has_method("shutdown_audio"):
			_game.shutdown_audio()
		for _i in 6:
			await process_frame
		if is_instance_valid(_game):
			if _game.get_parent() == root:
				root.remove_child(_game)
			_game.free()
		_game = null
	for _i in 2:
		await process_frame


func _create_game() -> bool:
	var packed := load("res://main.tscn") as PackedScene
	if packed == null:
		return false
	_game = packed.instantiate()
	root.add_child(_game)
	await process_frame
	await process_frame
	return is_instance_valid(_game)


func _exercise_cycle(cycle: int, id: String) -> bool:
	var source := "res://cases/%s.json" % id
	var file := FileAccess.open(source, FileAccess.READ)
	if file == null:
		_fail("Missing story fixture: " + source)
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or parsed.get("scenes", []).is_empty():
		_fail("Invalid story fixture: " + source)
		return false
	var story: Dictionary = parsed
	_game._selected_story = story
	var cast: Array = story.get("characters", [])
	var person: Dictionary = cast[cycle % cast.size()] if not cast.is_empty() else _game.DEFAULT_INVESTIGATORS[cycle % _game.DEFAULT_INVESTIGATORS.size()]
	_game._next_seed = cycle + 113
	_game._start(person)
	await _drain()
	if _game._session.story.is_empty():
		_fail("Story start failed for %s at cycle %d" % [id, cycle])
		return false
	_game._show_journal()
	await process_frame
	_game.Desk.evidence(_game)
	await process_frame
	_game._close_modal(false)
	_game._show_settings()
	await process_frame
	_game._close_modal(false)
	if _game._session.current().has("inspection"):
		_game._inspect_scene()
		await process_frame
		_game._close_modal(false)
	var actions := 4 + cycle % 11
	var chosen_count := 0
	for step in actions:
		if _game._session.in_combat():
			var c_actions: Array = _game._session.combat_actions()
			if not c_actions.is_empty():
				_game._apply_combat(int(c_actions[0].code))
				await _drain()
				continue
		if _game._session.pending_options().active:
			_game._resolve_pending("accept")
			await _drain()
			continue
		var choices: Array = _game._session.current().get("choices", [])
		if choices.is_empty():
			if chosen_count < 4:
				_game._start(person)
				await _drain()
				choices = _game._session.current().get("choices", [])
			else:
				break
		var pick := -1
		for offset in choices.size():
			var candidate := (cycle + step + offset) % choices.size()
			if _game._session.available(choices[candidate]) and not _game._session.is_consumed(_game._session.scene_id, candidate):
				pick = candidate
				break
		if pick < 0:
			_fail("No valid choices for %s cycle %d" % [id, cycle])
			return false
		_game._finish_typewriter()
		if is_instance_valid(_game._scene_view) and _game._scene_view.is_cg_visible():
			_game._scene_view.hide_cg(false)
		_game._choose(pick)
		chosen_count += 1
		await _drain()
		if _game._session.pending_options().active:
			_game._resolve_pending("accept")
			await _drain()
		if is_instance_valid(_game._scene_view) and _game._scene_view.is_cg_visible():
			_game._scene_view.hide_cg(false)
		if _game._session.current().has("inspection"):
			_game._inspect_scene()
			await process_frame
			if is_instance_valid(_game._modal):
				_game._close_modal(false)
	if _game._session.story.get("id", "") in _game.TRAINING_IDS:
		_game._show_home()
	else:
		var saved: Dictionary = _game._session.serialize()
		UiPauseMenu.show(_game)
		await process_frame
		_game._close_modal(false)
		UiBacklog.show(_game)
		await process_frame
		_game._close_modal(false)
		UiGallery.show(_game)
		await process_frame
		_game._close_modal(false)
		_game._show_journal()
		await process_frame
		_game._close_modal(false)
		await _drain()
		_game._continue()
		await _drain()
		if is_instance_valid(_game._modal):
			_game._close_modal(false)
			await _drain()
		var resumed: Dictionary = _game._session.serialize()
		if saved.get("story_id", "") != _game._session.story.get("id", "") or saved.get("scene_id", "") != resumed.get("scene_id", "") or saved.get("choices", []) != resumed.get("choices", []):
			_fail("Resume mismatch for %s cycle %d (before=%s after=%s)" % [id, cycle, str(saved), str(resumed)])
			return false
	await _drain()
	_sample(false)
	return true


func _drain() -> void:
	for i in 3:
		await process_frame
		await process_frame
	if is_instance_valid(_game) and _game.has_method("_flush_settings"):
		_game._flush_settings()
	await process_frame


func _sample(initial: bool) -> void:
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var memory := int(Performance.get_monitor(Performance.MEMORY_STATIC))
	_peak_nodes = maxi(_peak_nodes, nodes)
	if initial:
		_baseline_nodes = nodes
		_baseline_orphans = orphans
		_window_nodes.clear()
	else:
		_window_nodes.append(nodes)
		if _window_nodes.size() >= 4:
			var low: int = _window_nodes.min()
			var high: int = _window_nodes.max()
			if high - low > 350 or high > _baseline_nodes + 500:
				_fail("Node growth detected: baseline=%d window=%s peak=%d" % [_baseline_nodes, str(_window_nodes), _peak_nodes])
			_window_nodes.clear()
		if orphans > _baseline_orphans + 100:
			_fail("Orphan node growth detected: baseline=%d current=%d" % [_baseline_orphans, orphans])
		if memory > 2_000_000_000:
			_fail("Static memory exceeded 2 GB: %d bytes" % memory)


func _validate_fresh_profile() -> bool:
	var appdata := OS.get_environment("APPDATA").replace("\\", "/").trim_suffix("/").to_lower()
	var user_root := ProjectSettings.globalize_path("user://").replace("\\", "/").trim_suffix("/").to_lower()
	if appdata.is_empty() or not appdata.contains("/.work/ui-endurance-profile") or not user_root.begins_with(appdata + "/"):
		_fail("APPDATA must point to a fresh workspace-local .work/ui-endurance-profile<unique-suffix> directory; resolved user:// is " + user_root)
		return false
	if SaveStore.exists() or FileAccess.file_exists("user://investigation.save.bak") or FileAccess.file_exists("user://investigation.save.tmp"):
		_fail("Profile is not fresh: a regular save or save transaction exists at " + user_root + ". Start with a new unique ui-endurance-profile subdirectory; existing files were left untouched.")
		return false
	return true


func _fail(message: String) -> void:
	printerr("UI ENDURANCE FAILURE: %s" % message)
	printerr("Repro: APPDATA=<workspace>/.work/ui-endurance-profile; Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_endurance.gd")
	quit(1)
