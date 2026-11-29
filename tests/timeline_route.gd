extends SceneTree
## Plays thirteenth_bell headlessly with fixed seed from 16:00 to an ending, tracking clock, timeline events, consumed choices, and proving time_routes divergence.

var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: ", msg)


func _consumed_count(session: StorySession) -> int:
	var total := 0
	for sid: Variant in session._consumed_actions:
		var bucket: Variant = session._consumed_actions[sid]
		if bucket is Dictionary:
			total += (bucket as Dictionary).size()
	return total


func _pick_thorough_index(session: StorySession, avoid_loops: Dictionary) -> int:
	var choices: Array = session.current().get("choices", [])
	var check_pick := -1
	var non_repeat_pick := -1
	var fallback := -1
	for i in choices.size():
		if session.is_consumed(session.scene_id, i) or not session.available(choices[i]):
			continue
		var c: Dictionary = choices[i]
		var to_id := str(c.get("to", ""))
		if int(avoid_loops.get(to_id, 0)) >= 2 and bool(c.get("repeatable", false)):
			continue
		if c.has("deduce"):
			return i
		if c.has("take") and not str(c.get("take", "")).is_empty():
			return i
		if c.has("check") and check_pick < 0 and to_id != session.scene_id:
			check_pick = i
		if not bool(c.get("repeatable", false)) and non_repeat_pick < 0 and to_id != session.scene_id:
			non_repeat_pick = i
		if fallback < 0:
			fallback = i
	if check_pick >= 0:
		return check_pick
	if non_repeat_pick >= 0:
		return non_repeat_pick
	if fallback >= 0:
		return fallback
	for i in choices.size():
		if session.available(choices[i]) and not session.is_consumed(session.scene_id, i):
			return i
	return -1


func _advance_to_inn_lobby(story: Dictionary, person: Dictionary, seed_val: int) -> StorySession:
	var s := StorySession.new()
	s.start(story, person, seed_val)
	var safety := 0
	while s.scene_id != "inn_lobby" and str(s.current().get("ending", "")).is_empty() and safety < 16:
		safety += 1
		if s.pending_options().active:
			s.resolve_pending("accept")
			continue
		var choices: Array = s.current().get("choices", [])
		var idx := 0
		if s.scene_id == "road_arrival" and not s.available(choices[0]):
			idx = choices.size() - 1
		elif not s.available(choices[0]):
			idx = choices.size() - 1
		s.choose(idx, 0)
	return s


func _run() -> void:
	var parsed := StoryImport.from_path("res://cases/thirteenth_bell.json")
	_check(parsed.ok, "Import thirteenth_bell.json: " + str(parsed.get("error", "")))
	if not parsed.ok:
		quit(1)
		return

	var story: Dictionary = parsed.story
	var shen_ke: Dictionary = story.get("characters", [{}])[0]
	var session := StorySession.new()
	session.start(story, shen_ke, 2026)

	_check(session.clock_enabled(), "Clock must be enabled for thirteenth_bell")
	_check(session.clock_text() == "16:00", "Start clock expected 16:00, got " + session.clock_text())

	var visited_counts := {}
	var clock_log: Array[String] = [session.clock_text()]
	var triggered_events: Array[Dictionary] = []
	var chamber_snapshot: Dictionary = {}

	var guard := 0
	while str(session.current().get("ending", "")).is_empty() and guard < 120:
		guard += 1
		if session.scene_id == "tower_bell_chamber" and chamber_snapshot.is_empty():
			chamber_snapshot = session.serialize()
		if session.in_combat():
			var acts: Array = session.combat_actions()
			_check(not acts.is_empty(), "Combat must expose actions")
			if not acts.is_empty():
				session.apply_combat_action(int(acts[0].code))
		elif session.pending_options().active:
			session.resolve_pending("accept")
		else:
			var sid := session.scene_id
			visited_counts[sid] = int(visited_counts.get(sid, 0)) + 1
			var idx := _pick_thorough_index(session, visited_counts)
			_check(idx >= 0, "Available choice expected at " + sid)
			if idx < 0:
				break
			var prev_clock := session.clock_text()
			var ok := session.choose(idx, 0)
			_check(ok, "choose(%d) failed at %s" % [idx, sid])
			if session.clock_text() != prev_clock:
				clock_log.append(session.clock_text())

		for ev: Variant in session.take_new_timeline_events():
			if ev is Dictionary:
				triggered_events.append(ev)

	var ending_text := str(session.current().get("ending", ""))
	_check(not ending_text.is_empty(), "Run A must reach a genuine ending, stopped at " + session.scene_id)
	_check(clock_log.size() >= 10, "Clock must progress across thorough playthrough (>=10 jumps): " + str(clock_log))
	_check(triggered_events.size() >= 2, "Multiple timeline events must trigger during thorough playthrough, got %d" % triggered_events.size())
	var consumed_total := _consumed_count(session)
	_check(consumed_total >= 10, "Consumed choices must accumulate: got %d" % consumed_total)

	print("=== Run A (thirteenth_bell, seed=2026) ===")
	print("Ending reached: %s (%s)" % [session.scene_id, ending_text])
	print("Clock progression (%d transitions): %s" % [clock_log.size(), " -> ".join(clock_log)])
	print("Triggered timeline events (%d):" % triggered_events.size())
	for ev: Dictionary in triggered_events:
		print("  [%s] %s: %s" % [str(ev.get("at", "")), str(ev.get("title", "")), str(ev.get("text", ""))])
	print("Consumed non-repeatable choices count: ", consumed_total)

	# Run B: Prove time_routes + before/after divergence on the exact same scene & choice index (inn_lobby[4] & inn_lobby[0])
	var early_probe := _advance_to_inn_lobby(story, shen_ke, 2026)
	_check(early_probe.scene_id == "inn_lobby", "Early probe reached inn_lobby, got " + early_probe.scene_id)
	var early_clock := early_probe.clock_text()
	_check(early_probe.available(early_probe.current().choices[0]), "Before 19:30 inn_lobby[0] must be unlocked at " + early_clock)
	early_probe.choose(4, 0)
	var early_dest := early_probe.scene_id

	var late_probe := _advance_to_inn_lobby(story, shen_ke, 2026)
	_check(late_probe.scene_id == "inn_lobby", "Late probe reached inn_lobby")
	# Advance session clock past 19:30 cutoff to exercise after-19:30 route divergence on identical choice 4
	late_probe.elapsed_minutes = 215 # 16:00 + 215m = 19:35
	_check(late_probe.clock_text() == "19:35", "Late probe clock expected 19:35, got " + late_probe.clock_text())
	_check(not late_probe.available(late_probe.current().choices[0]), "After 19:30 inn_lobby[0] ('before: 19:30') must lock")
	var late_reasons := late_probe.lock_reasons(late_probe.current().choices[0])
	_check(not late_reasons.is_empty() and str(late_reasons[0]).contains("19:30"), "Expected 19:30 expiry reason, got " + str(late_reasons))
	late_probe.choose(4, 0)
	var late_dest := late_probe.scene_id

	_check(early_dest == "square_belltower" and late_dest == "square_ambush_guard" and early_dest != late_dest,
		"inn_lobby[4] time_routes divergence failed: early=%s late=%s" % [early_dest, late_dest])
	print("=== Time-Route Divergence Verified ===")
	print("inn_lobby[4] @ %s (<19:30) -> %s | @ 19:35 (>=19:30) -> %s (lock[0]=%s)" % [early_clock, early_dest, late_dest, ", ".join(late_reasons)])

	if not chamber_snapshot.is_empty():
		var bell_early := StorySession.new()
		_check(bell_early.restore(story, chamber_snapshot), "Restore tower_bell_chamber snapshot (early)")
		bell_early.elapsed_minutes = 450 # 23:30
		var bell_early_clock := bell_early.clock_text()
		bell_early.choose(4, 0)
		var bell_early_dest := bell_early.scene_id

		var bell_late := StorySession.new()
		_check(bell_late.restore(story, chamber_snapshot), "Restore tower_bell_chamber snapshot (late)")
		bell_late.elapsed_minutes = 470 # 23:50
		var bell_late_clock := bell_late.clock_text()
		bell_late.choose(4, 0)
		var bell_late_dest := bell_late.scene_id

		_check(bell_early_dest == "ritual_shen_help" and bell_late_dest == "tower_guardian_fight" and bell_early_dest != bell_late_dest,
			"tower_bell_chamber[4] time_routes divergence failed: early=%s late=%s" % [bell_early_dest, bell_late_dest])
		print("tower_bell_chamber[4] @ %s (<23:45) -> %s | @ %s (>=23:45) -> %s" % [bell_early_clock, bell_early_dest, bell_late_clock, bell_late_dest])

	print("timeline_route PASS=", not _failed)
	quit(1 if _failed else 0)
