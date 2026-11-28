extends SceneTree

# Run from the project root: XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/smoke.gd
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
				var sanity_change := int(next.active_event.get("sanity", 0))
				expect(next.sanity == clampi(session.sanity + sanity_change, 0, 100), "A scene applies its encounter's sanity change")
				var check: Dictionary = choice.get("check", {})
				if not check.is_empty():
					var roll := next.last_result
					if not expect(roll.has_all(["skill", "roll", "dc", "threshold", "success"]), "The check reports its roll, threshold and result"):
						return
					var skill: String = check["skill"]
					var threshold := clampi(int(INVESTIGATOR["skills"][skill]) + 50 - int(check["dc"]), 5, 95)
					expect(roll["skill"] == skill and roll["dc"] == check["dc"] and roll["threshold"] == threshold, "The check uses the declared skill and difficulty")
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
		if not expect(uninterrupted.choose(index), "An uninterrupted run follows the checkpoint route"):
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

	var data_home := OS.get_environment("XDG_DATA_HOME").simplify_path()
	var save_directory := ProjectSettings.globalize_path("user://").simplify_path()
	var fresh_slot := not FileAccess.file_exists(Store.SLOT) and not Store.exists()
	if not expect(data_home.is_absolute_path() and save_directory.begins_with(data_home + "/") and fresh_slot, "Run the smoke test with a fresh XDG_DATA_HOME directory to isolate the real save slot"):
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
		expect(profile["skills"] == {"observe": 62, "reason": 71, "resolve": 58}, "Character import preserves all three skill values")
	var json_character: Dictionary = Importer.character_from_path("res://examples/investigator.json")
	if expect(json_character.get("ok", false), "A JSON investigator profile can be imported"):
		expect(json_character["character"]["name"] == "调查员乙", "JSON import preserves the investigator's name")
	expect(not Importer.from_text("  \n").get("ok", false), "Blank story text is rejected")
	expect(not Importer.character_from_text("  \n").get("ok", false), "Blank character text is rejected")
