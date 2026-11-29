extends SceneTree

# See README for running against a temporary user data directory.
const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")
const Store = preload("res://scripts/save_store.gd")

const INVESTIGATOR := {
	"name": "闻潮信",
	"role": "档案员",
	"bio": "记下涨潮的时刻。",
	"skills": {"observe": 55, "reason": 55, "resolve": 55},
}
const MAX_SEED := 64

var failures: Array[String] = []


func _initialize() -> void:
	var validation := Importer.from_path("res://examples/manuscript.txt")
	if expect(validation.get("ok", false), "The manuscript fixture validates: %s" % validation.get("error", "")):
		verify_story(validation["story"])
	verify_imports()
	verify_first_case()
	verify_keeper_practice()
	verify_zero_echo()
	verify_field_training()
	if failures.is_empty():
		print("Smoke tests passed.")
	else:
		for failure: String in failures:
			printerr("FAIL: ", failure)
	quit(0 if failures.is_empty() else 1)


func expect(condition: bool, description: String) -> bool:
	if not condition:
		failures.append(description)
	return condition


func verify_story(story: Dictionary) -> void:
	var endings := {}
	for scene: Dictionary in story["scenes"]:
		if not scene.get("ending", "").is_empty():
			endings[scene["id"]] = scene["ending"]
	expect(endings.has_all(["ending_record", "ending_seal", "ending_publish"]), "The generated story declares all three endings")
	var reached := {}
	var successes := {}
	var failures_by_skill := {}
	var gated := {"unavailable": false, "available": false}
	var checkpoint := {}
	var events_observed := {}
	var hints_observed := {}
	var sanity_loss := false
	for seed_value: int in range(1, MAX_SEED + 1):
		var start := Session.new()
		start.start(story, INVESTIGATOR, seed_value)
		var pending: Array[Dictionary] = [start.serialize()]
		while not pending.is_empty():
			var snapshot: Dictionary = pending.pop_back()
			var session := Session.new()
			if not expect(session.restore(story, snapshot), "An explored story path can be replayed"):
				return
			# Permit short detours without exploring a loop indefinitely.
			if session.history.size() > story["scenes"].size() + 4:
				continue
			if not session.active_event.is_empty():
				events_observed[session.active_event["id"]] = true
				var hint: String = session.active_event.get("clue", "")
				if not hint.is_empty():
					hints_observed[hint] = true
					expect(session.clues.has(hint), "An encounter adds its hint to the clue journal")
			sanity_loss = sanity_loss or session.sanity < 100
			if endings.has(session.scene_id):
				reached[session.scene_id] = true
				expect(not session.choose(0), "Ending %s has no playable choices" % session.scene_id)
				continue
			var scene := session.current()
			var choices: Array = scene["choices"]
			for index: int in range(choices.size()):
				var choice: Dictionary = choices[index]
				var gate: String = choice.get("requires", "")
				if not session.available(choice):
					gated["unavailable"] = true
					expect(not gate.is_empty() and not session.clues.has(gate), "A locked choice identifies its missing clue")
					expect(not session.choose(index), "A choice with a missing clue does not advance")
					continue
				if not gate.is_empty():
					gated["available"] = true
					expect(session.clues.has(gate), "A gated choice opens after its clue is collected")
				var next := Session.new()
				if not expect(next.restore(story, snapshot) and next.choose(index), "An available choice advances: %s" % choice["label"]):
					return
				if next.pending_options().active:
					expect(next.resolve_pending("accept"), "A pending check can be accepted: %s" % choice["label"])
				var sanity_change := int(next.active_event.get("sanity", 0))
				expect(next.sanity == clampi(session.sanity + sanity_change, 0, 100), "A scene applies its encounter's sanity change")
				var check: Dictionary = choice.get("check", {})
				if not check.is_empty():
					var roll := next.last_result
					if not expect(roll.has_all(["skill", "roll", "dc", "threshold", "success"]), "The check reports its roll, threshold and result"):
						return
					var skill: String = check["skill"]
					var fraction: float = {"regular": 1.0, "hard": 0.5, "extreme": 0.2}.get(check.difficulty, 0.0)
					var threshold := floori(int(INVESTIGATOR["skills"][skill]) * fraction)
					expect(roll.skill == skill and roll.threshold == threshold, "The check uses the declared skill and difficulty")
					expect(roll["roll"] >= 1 and roll["roll"] <= 100 and roll["success"] == (roll["roll"] <= threshold), "A d100 result determines success")
					if roll["success"]:
						successes[skill] = true
						expect(next.scene_id == choice["to"], "A successful check follows its declared destination")
					else:
						failures_by_skill[skill] = true
						expect(next.scene_id == check["fail"], "A failed check follows its declared destination")
					if checkpoint.is_empty() or session.history.size() > checkpoint["snapshot"]["choices"].size():
						checkpoint = {"snapshot": snapshot, "index": index}
				else:
					expect(next.scene_id == choice["to"], "An ordinary choice follows its declared destination")
				pending.append(next.serialize())
		var all_routes: bool = reached.size() == endings.size() and gated["available"] and gated["unavailable"]
		var all_checks := successes.size() == 3 and failures_by_skill.size() == 3
		if all_routes and all_checks and events_observed.size() > 1 and not hints_observed.is_empty() and sanity_loss:
			break

	expect(reached.size() == endings.size(), "All generated endings are reachable (reached %s, expected %s)" % [reached.keys(), endings.keys()])
	expect(successes.size() == 3 and failures_by_skill.size() == 3, "Seeded routes produce both successful and failed checks for all three skills")
	expect(gated["available"] and gated["unavailable"], "Seeded routes exercise locked and unlocked clue gates")
	expect(events_observed.size() > 1 and sanity_loss, "Seeded routes produce varied encounters and sanity loss")
	expect(not hints_observed.is_empty(), "Seeded routes find at least one encounter hint")
	if expect(not checkpoint.is_empty(), "A checkpoint precedes a randomized choice"):
		verify_save(story, checkpoint)
	var malformed := story.duplicate(true)
	malformed["scenes"][0]["choices"][0]["to"] = "missing_scene"
	expect(not Importer.validate(malformed).get("ok", false), "A package with a dangling destination is rejected")


func verify_save(story: Dictionary, checkpoint: Dictionary) -> void:
	var snapshot: Dictionary = checkpoint["snapshot"]
	var uninterrupted := Session.new()
	uninterrupted.start(story, INVESTIGATOR, int(snapshot["seed"]))
	for index: int in snapshot["choices"]:
		var step_ok: bool = uninterrupted.choose(index) if index >= 0 else uninterrupted.resolve_pending("accept" if index == -1 else ("luck" if index == -2 else "push"))
		if not expect(step_ok, "An uninterrupted run follows the checkpoint route"):
			return
	var restored := Session.new()
	var json_snapshot: Variant = JSON.parse_string(JSON.stringify(snapshot))
	if not expect(restored.restore(story, json_snapshot), "The snapshot survives JSON serialization"):
		return
	expect(restored.scene_id == uninterrupted.scene_id, "Resuming restores the saved scene")
	for field: String in ["name", "role", "bio"]:
		expect(restored.investigator[field] == uninterrupted.investigator[field], "Resuming restores investigator field %s" % field)
	for skill: String in INVESTIGATOR["skills"]:
		expect(int(restored.investigator["skills"][skill]) == uninterrupted.investigator["skills"][skill], "Resuming restores skill %s" % skill)
	expect(restored.active_event == uninterrupted.active_event and restored.sanity == uninterrupted.sanity, "Resuming restores the saved encounter and sanity")
	if not expect(uninterrupted.choose(checkpoint["index"]), "An uninterrupted run takes the randomized choice"):
		return
	checkpoint["expected"] = uninterrupted
	compare_continuation(restored, checkpoint)

	var data_home_env := "APPDATA" if OS.get_name() == "Windows" else "XDG_DATA_HOME"
	var data_home := OS.get_environment(data_home_env).replace("\\", "/").simplify_path()
	var save_directory := ProjectSettings.globalize_path("user://").simplify_path()
	var fresh_slot := not FileAccess.file_exists(Store.SLOT) and not Store.exists()
	if not expect(data_home.is_absolute_path() and save_directory.begins_with(data_home + "/") and fresh_slot,
			"Run the smoke test with a temporary %s directory to isolate the real save slot" % data_home_env):
		return
	if not expect(Store.write_slot(story, snapshot) == OK and Store.exists(), "The real save slot can be written"):
		return
	var payload: Dictionary = Store.read_slot()
	if not expect(payload.get("story") == story and payload.get("snapshot") == snapshot, "The real save slot preserves the story package and snapshot"):
		return
	var loaded := Session.new()
	if expect(loaded.restore(payload["story"], payload["snapshot"]), "A new session resumes the saved game"):
		compare_continuation(loaded, checkpoint)
	var tampered := snapshot.duplicate(true)
	tampered["scene_id"] = "missing_scene"
	expect(not loaded.restore(story, tampered), "A snapshot with an invalid final scene is rejected")


func compare_continuation(restored: Session, checkpoint: Dictionary) -> void:
	var expected: Session = checkpoint["expected"]
	if expect(restored.choose(checkpoint["index"]), "The restored checkpoint can take the same randomized choice"):
		expect(restored.scene_id == expected.scene_id, "Resuming preserves the next destination")
		expect(restored.last_result == expected.last_result, "Resuming preserves the next d100 roll")
		expect(restored.active_event == expected.active_event and restored.sanity == expected.sanity, "Resuming preserves encounters and sanity")
		expect(restored.history == expected.history and restored.clues == expected.clues, "Resuming preserves the choice journal and clues")


func verify_first_case() -> void:
	var result := Importer.from_path("res://cases/last_signal.json")
	if not expect(result.ok, "The bundled case loads without an imported document"):
		return
	var story: Dictionary = result.story
	var session := Session.new()
	var reached := {}
	for seed_value in range(1, MAX_SEED + 1):
		session.start(story, story.characters[0], seed_value)
		session.choose(2)
		var lantern: Array = session.current().choices
		expect(not session.available(lantern[0]), "The west-bay signal needs a clue")
		session.choose(1)
		reached[session.scene_id] = true

		session.start(story, story.characters[0], seed_value)
		if not session.choose(0) or not session.choose(0) or session.scene_id != "proof":
			continue
		if not session.choose(0) or not session.choose(0) or session.scene_id != "contact":
			continue
		if session.choose(0) and session.choose(0) and session.choose(0):
			reached[session.scene_id] = true
		if reached.has_all(["rescue", "held", "dark"]):
			break
	expect(reached.has_all(["rescue", "held", "dark"]), "All three endings in the bundled case can be played")


func verify_keeper_practice() -> void:
	var result := Importer.from_path("res://cases/keeper_practice.json")
	if not expect(result.ok, "The keeper practice validates"):
		return
	var story: Dictionary = result.story
	var session := Session.new()
	var push_failed := false
	var sanity_routes := {}
	var event_ids := {}
	for seed_value in range(1, MAX_SEED + 1):
		session.start(story, INVESTIGATOR, seed_value)
		var resolve_cap := INVESTIGATOR.duplicate(true)
		resolve_cap.skills.resolve = 65
		var capped := Session.new()
		capped.start(story, resolve_cap, seed_value)
		expect(session.sanity == 55 and capped.sanity == 65 and session.choose(1), "Practice ties starting sanity to resolve/POW up to case cap and opens dice practice")
		var choices: Array = session.current().choices
		expect(session.check_threshold(choices[0].check) == 55, "A regular check uses the full skill rating")
		var checkpoint := session.serialize()
		expect(session.choose(0), "Bonus-die check is playable")
		var bonus: Array = session.last_result.candidates
		expect(bonus.size() == 2 and bonus[0] % 10 == bonus[1] % 10 and session.last_result.roll == bonus.min(),
			"Bonus dice share the ones digit and take the better result")
		expect(session.restore(story, checkpoint) and session.choose(1), "The penalty check is playable from the same checkpoint")
		var penalty: Array = session.last_result.candidates
		expect(bonus == penalty and session.last_result.roll == penalty.max(), "Penalty dice take the worse result")

		session.start(story, INVESTIGATOR, seed_value)
		if session.choose(2) and session.choose(0):
			if session.pending_options().active:
				session.resolve_pending("accept")
			if session.scene_id == "push_offer" and session.choose(0):
				if session.pending_options().active:
					session.resolve_pending("accept")
				if session.scene_id == "push_cost":
					push_failed = true
					expect(session.scene_sanity_loss in range(3, 8), "A failed push has the stated consequence")
		session.start(story, INVESTIGATOR, seed_value)
		if not expect(session.choose(3), "The sanity practice opens"):
			return
		event_ids[session.active_event.id] = true
		var before := session.sanity
		expect(session.choose(0), "The sanity check is playable")
		sanity_routes[session.scene_id] = true
		expect(session.last_result.threshold == before and before - session.sanity == session.scene_sanity_loss,
			"Sanity checks use current sanity and apply the scene loss")
		var saved := session.serialize()
		var restored := Session.new()
		expect(restored.restore(story, saved) and restored.sanity == session.sanity and restored.last_result == session.last_result,
			"Replay restores the same event, dice, and sanity")
		if push_failed and sanity_routes.size() == 2 and event_ids.size() == 3:
			break
	expect(push_failed and sanity_routes.size() == 2 and event_ids.size() == 3, "All practice consequences and random events are reachable")


func verify_zero_echo() -> void:
	var result := Importer.from_path("res://cases/zero_echo.json")
	if not expect(result.ok, "Zero Echo loads: %s" % result.get("error", "")):
		return
	var story: Dictionary = result.story
	var all_endings := ["ending_signal", "ending_safe", "ending_record", "ending_sealed", "ending_mirror"]
	var random_routes := {
		"lamp": "highbridge", "battery": "battery_call", "borrowed_voice": "silent",
		"flares": "evac_flares", "county_line": "county", "stopped_watches": "phase_note",
	}
	var reached := {}
	var drawn := {}
	var checked_restore := false
	for seed_value in range(1, MAX_SEED + 1):
		var start := Session.new()
		start.start(story, story.characters[seed_value % story.characters.size()], seed_value)
		var pending: Array[Dictionary] = [start.serialize()]
		while not pending.is_empty():
			var snapshot: Dictionary = pending.pop_back()
			var run := Session.new()
			if not expect(run.restore(story, snapshot), "Zero Echo paths replay deterministically"):
				return
			reached[run.scene_id] = true
			var scene := run.current()
			if scene.has("ending"):
				if run.scene_id == "ending_signal":
					expect(run.clues.has("回声比原声早了十二秒") and run.clues.has("谢微约定先敲两下再开门"),
						"The complete ending needs both pieces of evidence")
				continue
			var options: Array = scene.choices
			var advanced := false
			if scene.get("event", false):
				var name: String = run.active_event.get("id", "")
				if not expect(scene.event_pool.has(name), "The draw uses the event pool for this location"):
					return
				drawn[name] = true
				var open_routes: Array = options.filter(func(choice: Dictionary):
					return random_routes.values().has(choice.to) and run.available(choice))
				expect(open_routes.size() == 1 and open_routes[0].to == random_routes[name],
					"Each draw unlocks a distinct playable story branch")
			if not checked_restore and run.encounters.size() == 2:
				var saved := Session.new()
				checked_restore = expect(saved.restore(story, snapshot) and saved.encounters == run.encounters,
					"Resuming preserves both encounter results and the journal")
			for index in options.size():
				if not run.available(options[index]) or run.is_consumed(run.scene_id, index):
					continue
				var next := Session.new()
				if not expect(next.restore(story, snapshot) and next.choose(index), "An unlocked Zero Echo choice advances"):
					return
				if next.pending_options().active and not expect(next.resolve_pending("accept"), "A pending Zero Echo check resolves"):
					return
				advanced = true
				pending.append(next.serialize())
			if not expect(advanced, "Every non-ending Zero Echo scene has an available route"):
				return
		if reached.size() == story.scenes.size() and drawn.size() == random_routes.size():
			break
	expect(reached.size() == story.scenes.size() and reached.has_all(all_endings),
		"All Zero Echo scenes and all five endings are reachable")
	expect(drawn.size() == random_routes.size() and checked_restore, "All six random branches and two-encounter saves are verified")


func verify_field_training() -> void:
	var result := Importer.from_path("res://cases/field_training.json")
	if not expect(result.ok, "Field training loads: %s" % result.get("error", "")):
		return
	var story: Dictionary = result.story
	var fighter := {"skill": "fight", "difficulty": "regular"}
	var retreat := {"skill": "agility", "difficulty": "regular"}
	var session := Session.new()
	var runner: Dictionary = story.characters[0]
	session.start(story, runner, 42)
	expect(session.check_threshold(fighter) == 25 and session.check_threshold(retreat) == 85,
		"The runner has a clear reason to choose retreat")
	expect(session.choose(0) and session.check_threshold(fighter) == 40, "The club improves the actual fight target")
	expect(session.choose(2) and session.hp == 6 and session.injury_penalty() == 10,
		"An unprotected wound reduces HP and physical targets")
	expect(session.check_threshold(fighter) == 30 and session.check_threshold(retreat) == 75,
		"Both fight and retreat checks use the wounded stats")
	expect(not session.available(session.current().choices[0]), "Treatment requires a carried aid kit")

	session.start(story, runner, 42)
	expect(session.choose(1) and session.choose(2) and session.hp == 8 and session.last_wound.blocked == 2,
		"Armor blocks damage before injury penalties are computed")
	expect(session.check_threshold(retreat) == 80, "Armor mitigates the retreat penalty")

	session.start(story, runner, 42)
	expect(session.choose(2) and session.choose(2), "The kit route enters the wounded scene")
	var wounded := session.serialize()
	expect(session.choose(0) and session.hp == 9 and session.equipment_id.is_empty() and not session.can_treat(),
		"Treatment restores health and consumes the kit")
	expect(session.check_threshold(retreat) == 80 and session.history.back().healed == 3,
		"The recovered threshold and reported healing agree")
	var healed := session.serialize()
	var replay := Session.new()
	expect(replay.restore(story, wounded) and replay.hp == 6 and replay.equipment_id == "kit",
		"Replay preserves wounds and unconsumed equipment")
	expect(replay.restore(story, healed) and replay.hp == 9 and replay.equipment_id.is_empty(),
		"Replay preserves healing and consumption")

	var fragile := runner.duplicate(true)
	fragile.hp = 3
	session.start(story, fragile, 42)
	expect(session.choose(0) and session.choose(2) and session.hp == 0 and session.scene_id == "__fallen"
		and session.current().get("ending", "") == "力竭倒下"
		and session.check_threshold(retreat) == 75
		and not session.available({"min_hp": 1}), "Severe wounds apply injury penalty, trigger fallen ending at 0 HP, and close physical options")


func verify_imports() -> void:
	var markdown := "# 雨夜车站\n\n## 渡口\n雾里响起一声铜铃。\n\n## 站台\n空车停在无人看守的轨道。\n\n## 暗室\n窗台上有一张旧船票。"
	var imported_inputs := [Importer.from_path("res://examples/manuscript.txt"), Importer.from_text(markdown, "雨夜车站")]
	var expected_prose := ["在这里填写最后一段原文。", "窗台上有一张旧船票。"]
	for fixture: int in range(imported_inputs.size()):
		var parsed: Dictionary = imported_inputs[fixture]
		if not expect(parsed.get("ok", false), "TXT and Markdown fragments import as stories: %s" % parsed.get("error", "")):
			continue
		var story: Dictionary = parsed["story"]
		expect(Importer.validate(story).get("ok", false), "The imported story package validates")
		var paths := {}
		for scene: Dictionary in story["scenes"]:
			if not scene.get("ending", "").is_empty():
				paths[scene["id"]] = true
		expect(paths.size() >= 2, "Text import creates distinct endings")
		var reached := {}
		var alternate_routes := false
		var prose_preserved := false
		for seed_value: int in range(1, 13):
			var session := Session.new()
			session.start(story, INVESTIGATOR, seed_value)
			var pending: Array[Dictionary] = [session.serialize()]
			while not pending.is_empty():
				var snapshot: Dictionary = pending.pop_back()
				if not session.restore(story, snapshot) or session.history.size() > story["scenes"].size():
					continue
				if paths.has(session.scene_id):
					reached[session.scene_id] = true
					continue
				prose_preserved = prose_preserved or expected_prose[fixture] in session.current()["text"]
				var choices: Array = session.current()["choices"]
				var routes := {}
				for index: int in range(choices.size()):
					session.restore(story, snapshot)
					if session.choose(index):
						routes[session.scene_id] = true
						pending.append(session.serialize())
				alternate_routes = alternate_routes or routes.size() > 1
			if reached.size() == paths.size() and alternate_routes:
				break
		expect(alternate_routes and reached.size() == paths.size(), "The imported story's branches can be played to all declared endings")
		expect(prose_preserved, "The final chapter's original prose is available during play")
	var alternate: Dictionary = Importer.from_path("res://examples/episode_template.json")
	expect(alternate.get("ok", false), "The example JSON package imports: %s" % alternate.get("error", ""))
	var character: Dictionary = Importer.character_from_path("res://examples/investigator.txt")
	if expect(character.get("ok", false), "A plaintext investigator profile can be imported"):
		var profile: Dictionary = character["character"]
		expect(profile["name"] == "调查员甲" and profile["role"] == "档案整理" and "调查动机" in profile["bio"], "Character import preserves name, role and biography")
		expect(profile["skills"] == {"observe": 62, "reason": 71, "resolve": 58, "fight": 35, "agility": 50}
			and profile.hp == 10, "Older character sheets preserve their skills and gain physical defaults")
	var json_character: Dictionary = Importer.character_from_path("res://examples/investigator.json")
	if expect(json_character.get("ok", false), "A JSON investigator profile can be imported"):
		expect(json_character["character"]["name"] == "调查员乙", "JSON import preserves the investigator's name")
	expect(not Importer.from_text("  \n").get("ok", false), "Blank story text is rejected")
	expect(not Importer.character_from_text("  \n").get("ok", false), "Blank character text is rejected")
