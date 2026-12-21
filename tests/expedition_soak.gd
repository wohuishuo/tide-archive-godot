extends SceneTree
## APPDATA must point to .work/expedition-soak-profile. Optional: -- --seconds=14400
const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")
const Store = preload("res://scripts/save_store.gd")
const CASES := [
	"glass_negative",
	"night_ferry",
	"quiet_ward",
	"zero_echo",
	"last_signal",
	"thirteenth_bell",
	"bulltown_revolver",
	"beneath_ground",
	"reef_oath",
	"black_goat_sanatorium",
]
const CORE_CASES := [
	"glass_negative",
	"night_ferry",
	"quiet_ward",
	"zero_echo",
	"last_signal",
	"thirteenth_bell",
	"bulltown_revolver",
	"beneath_ground",
]
const MAX_ACTIONS := 240
const ROUTE_TIMEOUT_MS := 2000
var active_cases: Array[String] = []
var totals := {"routes": 0, "actions": 0, "endings": 0, "replay_checks": 0, "repeat_checks": 0, "failures": 0, "persist_checks": 0}
var per_case := {}
var stories := {}
var seconds := 0
var seeds := 40
var started := 0
var last_report := 0
var last_disk := -60000
var next_seed := 1


func _initialize() -> void:
	Engine.max_fps = 10
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seconds="):
			seconds = clampi(argument.trim_prefix("--seconds=").to_int(), 0, 86400)
		if argument.begins_with("--seeds="):
			seeds = clampi(argument.trim_prefix("--seeds=").to_int(), 1, 100)
	call_deferred("run")


func run() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\", "/").contains("/expedition-soak-profile/"):
		printerr("Use an isolated APPDATA directory named expedition-soak-profile.")
		quit(2)
		return
	started = Time.get_ticks_msec()
	last_report = started
	active_cases.clear()
	for id: String in CASES:
		var path := "res://cases/%s.json" % id
		if not FileAccess.file_exists(path) and not CORE_CASES.has(id):
			continue
		var imported := Importer.from_path(path)
		if not imported.ok:
			printerr("INVALID CASE %s: %s" % [id, imported.get("error", "")])
			quit(1)
			return
		active_cases.append(id)
		stories[id] = imported.story
		per_case[id] = {"routes": 0, "actions": 0, "endings": 0, "failures": 0, "scenes": {}, "ending_ids": {}}
	for seed_value in range(1, seeds + 1):
		for id: String in active_cases:
			play(id, seed_value)
		if totals.failures > 0:
			report()
			quit(1)
			return
		await process_frame
	next_seed = seeds + 1
	report()
	while seconds > 0 and Time.get_ticks_msec() - started < seconds * 1000:
		# Four routes every 20 seconds: bounded CPU and at most one disk sample per minute.
		for id: String in active_cases:
			play(id, next_seed)
		next_seed += 1
		if totals.failures > 0:
			report()
			quit(1)
			return
		if Time.get_ticks_msec() - last_report >= 60000:
			report()
		var remaining := seconds - (Time.get_ticks_msec() - started) / 1000.0
		if remaining > 0:
			await create_timer(minf(20.0, remaining)).timeout
	if seconds > 0:
		report()
	quit(0 if totals.failures == 0 else 1)


func state(session: RefCounted) -> Array:
	return JSON.parse_string(JSON.stringify([session.serialize(), session.sanity, session.scene_sanity_loss, session.hp, session.equipment_id,
		session.clues, session.deductions, session.trust, session.elapsed_minutes, session.history,
		session.last_result, session.last_wound, session.active_event, session.encounters,
		session.active_tasks(), session.personal_inventory(), session.last_repeat_text,
		session.active_weapon(), session.armor_guard(),
		session.wallet_cash, session.mp, session.ticked_skills]))


func _choice_target(choice: Dictionary) -> String:
	var dest := str(choice.get("to", ""))
	if not dest.is_empty():
		return dest
	var cmb: Variant = choice.get("combat")
	if cmb is Dictionary:
		return str((cmb as Dictionary).get("win", ""))
	return ""


func fail_route(id: String, seed_value: int, route: Array, message: String) -> void:
	totals.failures += 1
	per_case[id].failures += 1
	printerr("FAIL case=%s seed=%d choices=%s reason=%s" % [id, seed_value, JSON.stringify(route), message])


func distances(story: Dictionary, ending_target: String = "") -> Dictionary:
	var result := {}
	for scene: Dictionary in story.scenes:
		if not scene.get("ending", "").is_empty() and (ending_target.is_empty() or scene.id == ending_target):
			result[scene.id] = 0
	for iteration in story.scenes.size():
		var changed := false
		for scene: Dictionary in story.scenes:
			for choice: Dictionary in scene.choices:
				var targets: Array = []
				var primary_to := _choice_target(choice)
				if not primary_to.is_empty():
					targets.append(primary_to)
				var chk: Variant = choice.get("check")
				if chk is Dictionary:
					var cd: Dictionary = chk
					for ck in ["fail", "push_fail"]:
						if cd.has(ck):
							targets.append(str(cd[ck]))
					if cd.get("great") is Dictionary and (cd.great as Dictionary).has("to"):
						targets.append(str(cd.great.to))
				for tr in choice.get("time_routes", []):
					if tr is Dictionary and tr.has("to"):
						targets.append(tr.to)
				var cmb: Variant = choice.get("combat")
				if cmb is Dictionary:
					for k in ["win", "lose", "flee"]:
						if cmb.has(k):
							targets.append(cmb[k])
				var brb: Variant = choice.get("bribe")
				if brb is Dictionary and (brb as Dictionary).has("to"):
					targets.append(str((brb as Dictionary)["to"]))
				for target: String in targets:
					if result.has(target) and int(result.get(scene.id, 100000)) > int(result[target]) + 1:
						result[scene.id] = int(result[target]) + 1
						changed = true
		if not changed:
			break
	return result


func play(id: String, seed_value: int) -> void:
	var story: Dictionary = stories[id]
	var characters: Array = story.get("characters", [])
	var person: Dictionary = characters[(seed_value - 1) % characters.size()] if not characters.is_empty() else {"name": "测试调查员"}
	var session := Session.new()
	session.start(story, person, seed_value)
	var policy := RandomNumberGenerator.new()
	policy.seed = seed_value * 7919 + CASES.find(id)
	var checkpoint := policy.randi_range(0, 15)
	var replayed := false
	var repeat_tested := false
	var route: Array = []
	var visits := {}
	var edges := {}
	var ending_ids: Array[String] = []
	for scene: Dictionary in story.scenes:
		if not scene.get("ending", "").is_empty():
			ending_ids.append(scene.id)
	var any_distance := distances(story)
	var distance := distances(story, ending_ids[(seed_value - 1) % ending_ids.size()])
	var route_started := Time.get_ticks_msec()
	totals.routes += 1
	per_case[id].routes += 1
	for step in MAX_ACTIONS:
		var scene: Dictionary = session.current()
		per_case[id].scenes[session.scene_id] = true
		if not scene.get("ending", "").is_empty():
			totals.endings += 1
			per_case[id].endings += 1
			per_case[id].ending_ids[session.scene_id] = true
			return
		if Time.get_ticks_msec() - route_started > ROUTE_TIMEOUT_MS:
			fail_route(id, seed_value, route, "route wall timeout")
			return
		visits[session.scene_id] = int(visits.get(session.scene_id, 0)) + 1
		var available: Array[int] = []
		var repeatable_investigated: Array[int] = []
		for entry in session.visible_choices():
			if entry.available and not entry.consumed:
				available.append(int(entry.index))
			elif bool(entry.get("investigated", false)) and bool(entry.get("available", false)):
				repeatable_investigated.append(int(entry.index))
		if not repeat_tested and not repeatable_investigated.is_empty():
			repeat_tested = true
			var rep_idx := repeatable_investigated[0]
			var rep := Session.new()
			var rep_snap: Dictionary = JSON.parse_string(JSON.stringify(session.serialize()))
			if not rep.deserialize(story, rep_snap) or not rep.repeat_choice(rep_idx) or not rep.last_result.is_empty():
				fail_route(id, seed_value, route, "repeat_choice probe failed at %s[%d]" % [session.scene_id, rep_idx])
				return
			var rep_reload := Session.new()
			var rep_after: Dictionary = JSON.parse_string(JSON.stringify(rep.serialize()))
			if not rep_reload.deserialize(story, rep_after) or state(rep_reload) != state(rep):
				fail_route(id, seed_value, route, "repeat_choice replay mismatch at %s[%d]" % [session.scene_id, rep_idx])
				return
			totals.repeat_checks += 1
		if available.is_empty():
			fail_route(id, seed_value, route, "nonterminal has no available exit at " + session.scene_id)
			return
		var selected := available[0]
		var best := -1.0e20
		for index in available:
			var choice: Dictionary = scene.choices[index]
			var dest := _choice_target(choice)
			var key := "%s:%d" % [session.scene_id, index]
			var score := policy.randf_range(0.0, 8.0) - float(edges.get(key, 0)) * 12.0
			score -= float(visits.get(dest, 0)) * 3.0
			if not visits.has(dest):
				score += 12.0
			if choice.has("deduce"):
				score += 8.0
			if step > 100:
				score -= float(any_distance.get(dest, 1000)) * 7.0
			elif seed_value % 4 == 0 or step > 30:
				score -= float(distance.get(dest, 1000)) * 7.0
			elif int(any_distance.get(dest, 1000)) <= 1:
				score -= 35.0
			if score > best:
				best = score
				selected = index
		var key := "%s:%d" % [session.scene_id, selected]
		edges[key] = int(edges.get(key, 0)) + 1
		var clone: RefCounted = null
		if not replayed and (step >= checkpoint or int(any_distance.get(_choice_target(scene.choices[selected]), 1000)) == 0):
			replayed = true
			clone = Session.new()
			var snapshot: Dictionary = JSON.parse_string(JSON.stringify(session.serialize()))
			if not clone.restore(story, snapshot) or state(clone) != state(session):
				fail_route(id, seed_value, route, "snapshot replay state mismatch")
				return
			if Time.get_ticks_msec() - last_disk >= 60000:
				last_disk = Time.get_ticks_msec()
				if Store.write_slot(story, snapshot, 3) != OK:
					fail_route(id, seed_value, route, "isolated slot write failed")
					return
				var stored: Dictionary = Store.read_slot(3)
				if stored.is_empty() or not clone.restore(stored.story, stored.snapshot) or state(clone) != state(session):
					fail_route(id, seed_value, route, "persisted restore mismatch")
					return
				totals.persist_checks += 1
		if not session.choose(selected):
			fail_route(id, seed_value, route, "available choice rejected")
			return
		route.append(selected)
		if session.pending_options().active:
			if not session.resolve_pending("accept"):
				fail_route(id, seed_value, route, "pending resolve failed")
				return
			route.append(-1)
		var combat_moves: Array[int] = []
		var combat_guard := 0
		while session.in_combat() and combat_guard < 40:
			combat_guard += 1
			var picked_code := -1
			for act in session.combat_actions():
				if act.enabled:
					picked_code = int(act.code)
					break
			if picked_code < 0 or not session.apply_combat_action(picked_code):
				fail_route(id, seed_value, route, "combat action failed")
				return
			combat_moves.append(picked_code)
			route.append(-200 - picked_code)
		totals.actions += 1
		per_case[id].actions += 1
		if clone != null:
			if not clone.choose(selected):
				fail_route(id, seed_value, route, "next action/roll replay mismatch")
				return
			if clone.pending_options().active and not clone.resolve_pending("accept"):
				fail_route(id, seed_value, route, "next pending replay mismatch")
				return
			for code in combat_moves:
				if not clone.apply_combat_action(code):
					fail_route(id, seed_value, route, "combat replay mismatch")
					return
			if state(clone) != state(session):
				fail_route(id, seed_value, route, "next action/roll replay mismatch")
				return
			totals.replay_checks += 1
	fail_route(id, seed_value, route, "route exceeded %d actions" % MAX_ACTIONS)


func report() -> void:
	last_report = Time.get_ticks_msec()
	var counts := {}
	for id: String in active_cases:
		var item: Dictionary = per_case[id]
		counts[id] = {"routes": item.routes, "actions": item.actions, "endings": item.endings, "failures": item.failures, "scenes_seen": item.scenes.size(), "endings_seen": item.ending_ids.size()}
	print("SOAK elapsed_seconds=%d cases=%d totals=%s by_case=%s" % [(last_report - started) / 1000, stories.size(), JSON.stringify(totals), JSON.stringify(counts)])
