extends SceneTree

const Coach = preload("res://scripts/keeper_coach.gd")
const Session = preload("res://scripts/story_session.gd")
const Importer = preload("res://scripts/story_import.gd")
var failures: Array[String] = []
var checks := 0


func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func brute_histogram(dice: int) -> Array[int]:
	var histogram: Array[int] = []
	histogram.resize(101)
	histogram.fill(0)
	var combinations := int(pow(10, 1 + absi(dice)))
	for ones in 10:
		for encoded in combinations:
			var rest := encoded
			var selected := 0 if dice < 0 else 101
			for digit in 1 + absi(dice):
				var candidate := (rest % 10) * 10 + ones
				if candidate == 0:
					candidate = 100
				selected = maxi(selected, candidate) if dice < 0 else mini(selected, candidate)
				rest /= 10
			histogram[selected] += 1
	return histogram


func _initialize() -> void:
	for dice in range(-2, 3):
		var histogram := brute_histogram(dice)
		var total := 0
		var numerator := 0
		for count in histogram:
			total += count
		for threshold in 101:
			numerator += histogram[threshold]
			var odds := Coach.exact_odds(threshold, dice)
			expect(odds.numerator * total == numerator * odds.denominator, "Exact shared-ones count T=%d dice=%d" % [threshold, dice])
	expect(is_equal_approx(Coach.exact_odds(1, 1).probability, 0.019), "One bonus at threshold1 is 1.9%, not independent percentile 1.99%")
	expect(Coach.exact_odds(0, 2).numerator == 0, "00 never counts as zero success")
	expect(Coach.exact_odds(100, -2).probability == 1.0, "Threshold100 always succeeds including00")
	var loaded := Importer.from_path("res://cases/rain_drill.json")
	expect(loaded.ok, "Rain drill validates")
	if not loaded.ok:
		printerr(loaded)
		quit(1)
		return
	var story: Dictionary = loaded.story
	var s := Session.new()
	s.start(story, story.characters[0], 42)
	s.hp = s.max_hp - 2
	s.equipment_id = "baton"
	var hard := Coach.breakdown(s, {"skill": "fight", "difficulty": "hard"})
	expect(hard.base == 25 and hard.equipment == 15 and hard.injury == 5 and hard.threshold == 17, "Base, equipment, rounded injury then difficulty")
	expect(Coach.breakdown(s, {"skill": "agility", "difficulty": "regular"}).threshold == 80, "Short stick does not boost agility")
	expect(Coach.breakdown(s, {"skill": "fight", "dc":99}).threshold == 5, "Legacy difficulty lower clamp")
	s.sanity = 67
	expect(Coach.breakdown(s, {"skill": "sanity", "difficulty": "extreme"}).threshold == 13, "Sanity applies skill divisor matching CoC 7e session threshold")
	s.hp = 0
	expect(Coach.breakdown(s, {"skill":"fight","dc":0}).threshold == 65, "Zero HP applies bounded injury penalty")
	s.start(story, story.characters[0], 42)
	s.choose(2)
	s.choose(0)
	s.choose(0)
	s.choose(0)
	s.choose(0)
	s.choose(0)
	expect(s.scene_id == "barrier", "Prepared novice reaches comparison")
	var before := s.serialize()
	var rows := Coach.actions(s)
	expect(rows[0].check.threshold == 25 and rows[1].check.threshold == 85, "Actual novice actions compare fight25 and escape85")
	expect(Coach.comparison(rows).contains("敏捷更有把握"), "Coach explains weaker fighter stronger escape")
	expect(s.serialize() == before and s.history.size() == before.choices.size(), "Coaching does not advance RNG/history/time")
	s.choose(3)
	expect(s.scene_id == "wounded" and s.hp == 6, "Deterministic injury lesson")
	rows = Coach.actions(s)
	expect(rows[0].available and rows[1].check.threshold == 75, "Treatment available and injured escape recalculated")
	s.choose(0)
	expect(s.hp == 9 and s.equipment_id == "", "Treatment consumes single gear and restores3")
	expect(Coach.actions(s)[0].check.threshold == 80, "Coaching updates after treatment")
	var restored := Session.new()
	expect(restored.restore(story, s.serialize()), "Training replay restores")
	expect(restored.history == s.history and restored.hp == s.hp and restored.equipment_id == s.equipment_id and restored.trust == s.trust and restored.clues == s.clues and restored.elapsed_minutes == s.elapsed_minutes, "Replay includes damage treatment trust time clues")
	verify_routes(story)
	if failures.is_empty():
		print("Keeper coach passed %d checks: exact odds vs brute force, thresholds, all drill scenes/outcomes, no stranded routes, replay." % checks)
	else:
		for message in failures:
			printerr("FAIL: ", message)
	quit(0 if failures.is_empty() else 1)


func verify_routes(story: Dictionary) -> void:
	var reached := {}
	var endings := {}
	var outcomes := {}
	for character in story.characters:
		for seed_value in range(1, 17):
			var initial := Session.new()
			initial.start(story, character, seed_value)
			var pending: Array = [initial.serialize()]
			var seen := {}
			while not pending.is_empty():
				var snapshot: Dictionary = pending.pop_back()
				var session := Session.new()
				if not session.restore(story, snapshot):
					expect(false, "Every visited route replays")
					continue
				var key := str([session.scene_id, session.hp, session.equipment_id, session.clues, session.trust, session.elapsed_minutes, session.deductions])
				if seen.has(key):
					continue
				seen[key] = true
				reached[session.scene_id] = true
				if session.current().has("ending"):
					endings[session.scene_id] = true
					continue
				var available := 0
				for index in session.current().choices.size():
					var choice: Dictionary = session.current().choices[index]
					if not session.available(choice):
						continue
					available += 1
					var branch := Session.new()
					branch.restore(story, snapshot)
					expect(branch.choose(index), "Available drill action executes")
					if branch.pending_options().active:
						expect(branch.resolve_pending("accept"), "Pending drill action resolves")
					if not branch.last_result.is_empty():
						outcomes["%s:%s:%s" % [session.scene_id, index, branch.last_result.success]] = true
					pending.append(branch.serialize())
				expect(available > 0, "No stranded drill state at " + session.scene_id)
	for scene: Dictionary in story.scenes:
		expect(reached.has(scene.id), "Authored drill scene reached: " + scene.id)
		for index in scene.choices.size():
			if scene.choices[index].has("check"):
				expect(outcomes.has("%s:%s:true" % [scene.id,index]) and outcomes.has("%s:%s:false" % [scene.id,index]), "Both check outcomes observed: %s:%s" % [scene.id,index])
	expect(endings.size() == 3, "All three drill endings reachable")
