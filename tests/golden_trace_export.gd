extends SceneTree
## Export deterministic Godot golden traces (10 flagship+classic cases x 8 seeded routes)
## into res://port/golden/<case>.jsonl for UE 5.9 TideRules (C++17) parity testing.
## Run headless:
##   godot --headless --path . --script res://tests/golden_trace_export.gd

const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")

const CASES := [
	"reef_oath",
	"black_goat_sanatorium",
	"thirteenth_bell",
	"beneath_ground",
	"bulltown_revolver",
	"night_ferry",
	"glass_negative",
	"quiet_ward",
	"zero_echo",
	"last_signal",
]
const SEEDS_PER_CASE := 8
const MAX_ACTIONS := 240
const OUT_DIR := "res://port/golden"


func _initialize() -> void:
	call_deferred("_run")


func _choice_target(choice: Dictionary) -> String:
	var dest := str(choice.get("to", ""))
	if not dest.is_empty():
		return dest
	var cmb: Variant = choice.get("combat")
	if cmb is Dictionary:
		return str((cmb as Dictionary).get("win", ""))
	return ""


func _distances(story: Dictionary, ending_target: String = "") -> Dictionary:
	var result := {}
	for scene: Dictionary in story.scenes:
		if not scene.get("ending", "").is_empty() and (ending_target.is_empty() or scene.id == ending_target):
			result[scene.id] = 0
	for _it in story.scenes.size():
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


func _sorted_strings(arr: Variant) -> Array:
	var out: Array[String] = []
	if arr is Array:
		for x: Variant in (arr as Array):
			out.append(str(x))
	out.sort()
	return out


func _inv_names(inv: Variant) -> Array:
	var out: Array[String] = []
	if inv is Array:
		for x: Variant in (inv as Array):
			if x is Dictionary:
				out.append(str((x as Dictionary).get("name", (x as Dictionary).get("id", ""))))
			else:
				out.append(str(x))
	out.sort()
	return out


func _run() -> void:
	var abs_out := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_out)
	var total_lines := 0
	var total_endings := 0
	var failures := 0

	for case_id: String in CASES:
		var path := "res://cases/%s.json" % case_id
		var imported := Importer.from_path(path)
		if not imported.ok:
			printerr("FAIL import %s: %s" % [case_id, imported.get("error", "")])
			failures += 1
			continue
		var story: Dictionary = imported.story
		var characters: Array = story.get("characters", [])
		var ending_ids: Array[String] = []
		for scene: Dictionary in story.scenes:
			if not scene.get("ending", "").is_empty():
				ending_ids.append(scene.id)
		var any_distance := _distances(story)

		var out_path := abs_out.path_join("%s.jsonl" % case_id)
		var fh := FileAccess.open(out_path, FileAccess.WRITE)
		if fh == null:
			printerr("FAIL open " + out_path)
			failures += 1
			continue

		var case_lines := 0
		for seed_value in range(1, SEEDS_PER_CASE + 1):
			var person: Dictionary = characters[(seed_value - 1) % characters.size()] if not characters.is_empty() else {"name": "测试调查员"}
			var session := Session.new()
			session.start(story, person, seed_value)
			var policy := RandomNumberGenerator.new()
			policy.seed = seed_value * 7919 + CASES.find(case_id)
			var target_ending := ending_ids[(seed_value - 1) % ending_ids.size()] if not ending_ids.is_empty() else ""
			var distance := _distances(story, target_ending)
			var visits := {}
			var edges := {}

			for step in MAX_ACTIONS:
				var scene: Dictionary = session.current()
				var ending_str := str(scene.get("ending", ""))
				if not ending_str.is_empty():
					fh.store_line(JSON.stringify({
						"case": case_id,
						"seed": seed_value,
						"step": step,
						"scene_id": session.scene_id,
						"choice_index": -1,
						"roll": null,
						"level": "",
						"hp": session.hp,
						"san": session.sanity,
						"mp": session.mp,
						"luck": session.luck,
						"clues": _sorted_strings(session.clues),
						"inventory": _inv_names(session.personal_inventory()),
						"clock": session.elapsed_minutes,
						"ending": ending_str,
					}))
					case_lines += 1
					total_endings += 1
					break

				visits[session.scene_id] = int(visits.get(session.scene_id, 0)) + 1
				var available: Array[int] = []
				for entry in session.visible_choices():
					if entry.available and not entry.consumed:
						available.append(int(entry.index))
				if available.is_empty():
					printerr("FAIL no exit case=%s seed=%d scene=%s" % [case_id, seed_value, session.scene_id])
					failures += 1
					break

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
				var ekey := "%s:%d" % [session.scene_id, selected]
				edges[ekey] = int(edges.get(ekey, 0)) + 1

				var before_scene := session.scene_id
				if not session.choose(selected):
					printerr("FAIL choose rejected case=%s seed=%d scene=%s idx=%d" % [case_id, seed_value, before_scene, selected])
					failures += 1
					break
				var pending_action := ""
				if session.pending_options().active:
					pending_action = "accept"
					session.resolve_pending("accept")
				var combat_moves: Array[int] = []
				var cguard := 0
				while session.in_combat() and cguard < 40:
					cguard += 1
					var code := -1
					for act in session.combat_actions():
						if act.enabled:
							code = int(act.code)
							break
					if code < 0 or not session.apply_combat_action(code):
						break
					combat_moves.append(code)

				var lr := session.last_result
				fh.store_line(JSON.stringify({
					"case": case_id,
					"seed": seed_value,
					"step": step,
					"scene_id": before_scene,
					"next_scene_id": session.scene_id,
					"choice_index": selected,
					"pending_action": pending_action,
					"combat_moves": combat_moves,
					"roll": int(lr.get("roll", -1)) if not lr.is_empty() and lr.has("roll") else null,
					"threshold": int(lr.get("threshold", -1)) if not lr.is_empty() and lr.has("threshold") else null,
					"level": str(lr.get("level", "")) if not lr.is_empty() else "",
					"hp": session.hp,
					"san": session.sanity,
					"mp": session.mp,
					"luck": session.luck,
					"clues": _sorted_strings(session.clues),
					"inventory": _inv_names(session.personal_inventory()),
					"clock": session.elapsed_minutes,
					"ending": "",
				}))
				case_lines += 1

		fh.close()
		total_lines += case_lines
		print("GOLDEN %s routes=%d lines=%d file=%s" % [case_id, SEEDS_PER_CASE, case_lines, out_path])

	print("GOLDEN_DONE cases=%d endings=%d lines=%d failures=%d" % [CASES.size(), total_endings, total_lines, failures])
	quit(0 if failures == 0 and total_endings == CASES.size() * SEEDS_PER_CASE else 1)
