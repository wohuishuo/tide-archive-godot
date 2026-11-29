extends SceneTree

const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")
var failures: Array[String] = []
var checks := 0


func expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)


func fixture() -> Dictionary:
	return {
		"id": "case_test", "title": "证据测试", "entry": "desk", "time_limit": 12,
		"contacts": [{"id": "witness", "name": "证人"}],
		"deductions": [{"id": "timeline", "title": "时间线", "requires_all": ["钟表", "车票"], "clue": "矛盾", "text": "两个时间不符。"}],
		"equipment": [{"id": "kit", "name": "急救包", "heal": 3}],
		"scenes": [
			{"id": "desk", "title": "案头", "text": "调查", "clue": "钟表", "choices": [
				{"label": "取证", "to": "ticket", "minutes": 3, "trust": {"witness": 20}},
				{"label": "推理", "to": "desk", "minutes": 2, "deduce": "timeline"},
				{"label": "询问", "to": "desk", "minutes": 1, "max_elapsed": 5, "requires_trust": {"witness": 20}},
				{"label": "等候", "to": "desk", "minutes": 7, "trust": {"witness": -30}},
				{"label": "结案", "to": "end", "requires": "矛盾"}]},
			{"id": "ticket", "title": "车站", "text": "调查", "clue": "车票", "choices": [{"label": "返回", "to": "desk"}]},
			{"id": "end", "title": "结案", "text": "完成", "ending": "结案", "choices": []}
		]
	}


func _initialize() -> void:
	var story := fixture()
	expect(Importer.validate(story).ok, "valid optional mechanics")
	var s := Session.new()
	s.start(story, {"name": "调查员"}, 42)
	expect(s.elapsed_minutes == 0 and s.trust.witness == 0, "zero initial resources")
	expect(not s.available(s.current().choices[1]), "deduction requires two clues")
	expect(not s.available(s.current().choices[2]), "trust gate starts locked")
	expect(s.deduction_info(s.current().choices[1]).missing == PackedStringArray(["车票"]), "deduction exposes missing premises")
	var before := s.serialize()
	expect(not s.choose(1) and s.serialize() == before, "locked action has no effect")
	expect(s.choose(0) and s.choose(0), "collect evidence and return")
	expect(s.elapsed_minutes == 3 and s.trust.witness == 20, "time and trust applied")
	expect(s.available(s.current().choices[2]), "trust and time gate opens")
	expect(s.choose(1), "explicit deduction succeeds")
	expect(s.clues.has("矛盾") and s.deductions == ["timeline"], "deduction grants clue once")
	expect(not s.choose(1) and s.deductions.size() == 1, "completed deduction locked")
	expect(not s.available(s.current().choices[2]), "deadline includes action duration")
	var replay := Session.new()
	expect(replay.restore(story, s.serialize()), "new mechanics replay")
	expect(replay.elapsed_minutes == s.elapsed_minutes and replay.trust == s.trust and replay.clues == s.clues and replay.deductions == s.deductions and replay.history == s.history, "replay restores resources and journal")
	expect(s.choose(3) and s.elapsed_minutes == 12 and s.trust.witness == -10, "exact time limit allowed and negative trust applied")
	expect(not s.choose(0) and s.elapsed_minutes == 12, "time overrun rejected")
	expect(s.choose(4), "zero minute ending allowed at limit")
	replay.sanity = 99
	var reasons := replay.lock_reasons({"min_sanity": 100, "min_hp": 100, "requires_gear": "kit", "treat": true, "requires": "missing", "minutes": 99, "max_elapsed": 0, "requires_trust": {"witness": 99}, "deduce": "timeline"})
	expect(reasons.size() == 9, "all simultaneous lock reasons reported")
	# Trust saturates deterministically at both bounds.
	var caps := Session.new()
	caps.start(story, {"name": "调查员"}, 42)
	caps.trust.witness = 95
	caps.choose(0)
	expect(caps.trust.witness == 100 and caps.history[-1].trust == {"witness": 5}, "trust upper bound and actual applied delta")
	caps.choose(0)
	caps.trust.witness = -95
	caps.choose(3)
	expect(caps.trust.witness == -100 and caps.history[-1].trust == {"witness": -5}, "trust lower bound and actual applied delta")
	var looping := fixture()
	looping.erase("time_limit")
	looping.scenes[0].choices[0]["repeatable"] = true
	looping.scenes[0].choices[3]["repeatable"] = true
	looping.scenes[1].choices[0]["trust"] = {"witness": 3}
	looping.scenes[0].choices[2].erase("max_elapsed")
	var once := Session.new()
	once.start(looping, {"name": "调查员"}, 42)
	once.choose(0)
	once.choose(0)
	expect(once.trust.witness == 23, "same choice index in different scenes applies separately")
	once.choose(0)
	once.choose(0)
	expect(once.trust.witness == 23 and not once.history[-1].has("trust") and not once.history[-2].has("trust"), "repeated trust choices grant nothing and record no delta")
	var once_copy := Session.new()
	expect(once_copy.restore(looping, once.serialize()) and once_copy.history == once.history and once_copy.trust == once.trust, "once-only trust replay is deterministic")
	once_copy.choose(0)
	once_copy.choose(0)
	expect(once_copy.trust.witness == 23, "replay retains consumed trust actions")
	once.choose(3)
	once.choose(3)
	expect(once.trust.witness == -7 and not once.history[-1].has("trust"), "negative trust applies only once too")
	once.start(looping, {"name": "调查员"}, 42)
	once.choose(0)
	expect(once.trust.witness == 20, "new run resets consumed trust actions")
	var saturated := Session.new()
	saturated.start(looping, {"name": "调查员"}, 42)
	saturated.trust.witness = 100
	saturated.choose(0)
	expect(not saturated.history[-1].has("trust"), "saturated trust does not record an unapplied delta")
	saturated.choose(0)
	saturated.trust.witness = 0
	saturated.choose(0)
	expect(saturated.trust.witness == 0, "saturated first use still consumes trust action")
	for field in ["time_limit", "contacts", "deductions"]:
		var bad := fixture()
		bad[field] = "invalid"
		expect(not Importer.validate(bad).ok, "reject malformed " + field)
	for patch in [{"minutes": -1}, {"minutes": 1.5}, {"max_elapsed": true}, {"deduce": "missing"}, {"trust": []}, {"trust": {"missing": 1}}, {"trust": {"witness": 101}}, {"requires_trust": {"witness": 1.5}}]:
		var bad := fixture()
		bad.scenes[0].choices[0].merge(patch, true)
		expect(not Importer.validate(bad).ok, "reject invalid action " + str(patch))
	for premises in [["钟表"], ["钟表", "钟表"], ["钟表", "矛盾"], ["钟表", "undefined"]]:
		var bad := fixture()
		bad.deductions[0].requires_all = premises
		expect(not Importer.validate(bad).ok, "reject invalid deduction premises " + str(premises))
	for field in ["contacts", "deductions"]:
		var bad := fixture()
		bad[field].append(bad[field][0].duplicate(true))
		expect(not Importer.validate(bad).ok, "reject duplicate " + field)
	var chain := fixture()
	chain.deductions.append({"id": "motive", "title": "动机", "requires_all": ["矛盾", "钟表"], "clue": "真相", "text": "归纳。"})
	expect(Importer.validate(chain).ok, "accept deduction chains")
	chain.deductions[0].requires_all = ["真相", "车票"]
	expect(not Importer.validate(chain).ok, "reject circular deduction chain")
	var direct := fixture()
	direct.deductions[0].clue = "钟表"
	expect(not Importer.validate(direct).ok, "deduction output cannot also be physical clue")
	var old := fixture()
	old.erase("time_limit")
	old.erase("contacts")
	old.erase("deductions")
	old.scenes[0].choices = [{"label": "取证", "to": "ticket"}]
	expect(Importer.validate(old).ok, "legacy story accepted")
	var legacy := Session.new()
	legacy.start(old, {"name": "调查员"}, 42)
	legacy.choose(0)
	var legacy_copy := Session.new()
	expect(legacy_copy.restore(old, legacy.serialize()) and legacy_copy.elapsed_minutes == 0 and legacy_copy.trust.is_empty(), "legacy snapshot replay unchanged")
	for failure: String in failures:
		printerr("FAIL: ", failure)
	print("Case mechanics: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
