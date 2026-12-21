extends SceneTree
## Non-headless 720x1280 UI performance benchmark:
## 1) Flip 40 dialogue pages across scenes
## 2) Open & close Pause Menu 10 times
## 3) Inertial scroll in Backlog (5s) and Journal (5s) via SmoothScroll
## Asserts p95 frame time < 25.0 ms.

var _samples_ms: PackedFloat64Array = PackedFloat64Array()
var _phase_samples: Dictionary = {}


func _stats_line(name: String, buf: PackedFloat64Array) -> String:
	if buf.is_empty():
		return "%s: empty" % name
	var arr: Array[float] = []
	var sum := 0.0
	var mx := 0.0
	for v in buf:
		arr.append(v)
		sum += v
		mx = maxf(mx, v)
	arr.sort()
	var p95_idx := mini(arr.size() - 1, int(floor(float(arr.size() - 1) * 0.95)))
	return "%s(n=%d mean=%.2f p95=%.2f max=%.2f)" % [name, arr.size(), sum / float(arr.size()), arr[p95_idx], mx]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("perf_ui.gd must run WITHOUT --headless to measure real GPU/UI frame times.")
		quit(1)
		return

	var watchdog := create_timer(45.0)
	watchdog.timeout.connect(func() -> void:
		printerr("perf_ui timeout")
		quit(1)
	)

	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(720, 1280)
	root.size = Vector2i(1080, 1920)

	var game: Control = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	for _w in 12:
		await process_frame

	# Launch rich v4 case (bulltown_revolver) with investigator Martha
	var case_path := "res://cases/bulltown_revolver.json"
	game._open_case(case_path)
	var start_chars: Variant = game._selected_story.get("characters", [])
	var starter: Dictionary = start_chars[0] if start_chars is Array and not (start_chars as Array).is_empty() else {}
	game._start(starter)
	for _w in 18:
		await process_frame

	if game._session.story.is_empty():
		printerr("perf_ui failed to load story: ", case_path)
		quit(1)
		return

	# Warmup preload cache settle (not measured)
	if is_instance_valid(game._scene_view):
		game._scene_view.skip_dialogue()
		await process_frame
		await process_frame
		game._choose(1, 0)
		for _w in 8:
			await process_frame

	# 1. Flip 40 pages automatically (advancing dialogue pages & choosing next scenes)
	var p1_start := _samples_ms.size()
	var flips := 0
	var guard := 0
	while flips < 40 and guard < 240:
		guard += 1
		if not is_instance_valid(game._scene_view):
			break
		if game._scene_view.is_cg_visible():
			game._scene_view.hide_cg(false)
			await _measure_frames(2)
			continue
		if game._session.pending_options().active:
			game._resolve_pending("accept")
			await _measure_frames(2)
			continue
		if game._session.has_method("in_combat") and bool(game._session.call("in_combat")):
			var c_acts: Array = game._session.combat_actions()
			if not c_acts.is_empty():
				game._apply_combat(int(c_acts[0].code))
			await _measure_frames(2)
			continue
		var dbox: UiDialogueBox = game._scene_view._dialogue_box
		if dbox != null and not dbox.is_finished():
			dbox.advance_or_finish()
			flips += 1
			await _measure_frames(2)
		else:
			var choices: Array = game._session.current().get("choices", [])
			var picked := -1
			for i in choices.size():
				var ch: Dictionary = choices[i]
				if game._session.available(ch) and not game._session.is_consumed(game._session.scene_id, i):
					picked = i
					break
			if picked < 0:
				for i in choices.size():
					if game._session.available(choices[i]):
						picked = i
						break
			if picked >= 0:
				game._choose(picked, 0)
				flips += 1
				await _measure_frames(2)
			else:
				game._start(starter)
				await _measure_frames(2)

	_phase_samples["flips"] = _samples_ms.slice(p1_start)
	var p2_start := _samples_ms.size()
	# 2. Open and close Pause Menu 10 times
	for _i in 10:
		UiPauseMenu.show(game)
		await _measure_frames(4)
		game._close_modal(false)
		await _measure_frames(3)
	_phase_samples["pause"] = _samples_ms.slice(p2_start)

	var p3_start := _samples_ms.size()
	# 3. Inertial scroll in Backlog for 5.0s
	UiBacklog.show(game)
	await _measure_frames(2, "backlog_open")
	await _scroll_modal_for_seconds(game, 5.0, "backlog_scroll")
	game._close_modal(false)
	await _measure_frames(3, "backlog_close")
	_phase_samples["backlog"] = _samples_ms.slice(p3_start)

	var p4_start := _samples_ms.size()
	# 4. Inertial scroll in Journal for 5.0s
	game._show_journal()
	await _measure_frames(2, "journal_open")
	await _scroll_modal_for_seconds(game, 5.0, "journal_scroll")
	game._close_modal(false)
	await _measure_frames(4, "journal_close")
	_phase_samples["journal"] = _samples_ms.slice(p4_start)

	for pk: String in ["flips", "pause", "backlog", "journal"]:
		print("  ", _stats_line(pk, _phase_samples.get(pk, PackedFloat64Array())))
	print("  low_proc=", OS.low_processor_usage_mode, " vsync=", DisplayServer.window_get_vsync_mode())

	var arr: Array[float] = []
	var sum_ms := 0.0
	var max_ms := 0.0
	for v in _samples_ms:
		arr.append(v)
		sum_ms += v
		max_ms = maxf(max_ms, v)
	arr.sort()
	var mean_ms := sum_ms / maxf(1.0, float(arr.size()))
	var p95_idx := mini(arr.size() - 1, int(floor(float(arr.size() - 1) * 0.95))) if not arr.is_empty() else 0
	var p95_ms := arr[p95_idx] if not arr.is_empty() else 999.0

	print("Perf UI 720x1280: flips=%d samples=%d mean=%.2f ms p95=%.2f ms max=%.2f ms PASS=%s" % [
		flips, arr.size(), mean_ms, p95_ms, max_ms, str(p95_ms < 25.0)
	])
	if is_instance_valid(game) and game.has_method("shutdown_audio"):
		game.shutdown_audio()
	for _i in 6:
		await process_frame
	if is_instance_valid(game):
		game.queue_free()
	await process_frame
	await process_frame
	quit(0 if (not arr.is_empty() and p95_ms < 25.0) else 1)


func _measure_frames(count: int, _tag: String = "") -> void:
	for _i in count:
		var t0 := Time.get_ticks_usec()
		await process_frame
		_samples_ms.append(float(Time.get_ticks_usec() - t0) / 1000.0)


func _scroll_modal_for_seconds(game: Node, duration_sec: float, _tag: String = "scroll") -> void:
	var scroll: SmoothScroll = null
	if is_instance_valid(game.get("_modal")):
		var modal := game.get("_modal") as Node
		var found := modal.find_children("*", "SmoothScroll", true, false)
		if not found.is_empty() and found[0] is SmoothScroll:
			scroll = found[0] as SmoothScroll
	var start_us := Time.get_ticks_usec()
	var next_fling := 0.0
	var dir := 1.0
	while float(Time.get_ticks_usec() - start_us) / 1_000_000.0 < duration_sec:
		var elapsed := float(Time.get_ticks_usec() - start_us) / 1_000_000.0
		if scroll != null and elapsed >= next_fling:
			scroll.fling(1650.0 * dir)
			dir *= -1.0
			next_fling = elapsed + 0.85
		var t0 := Time.get_ticks_usec()
		await process_frame
		_samples_ms.append(float(Time.get_ticks_usec() - t0) / 1000.0)
