extends SceneTree

const Followup = preload("res://scripts/followup_case.gd")
const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")
var failures: Array[String] = []
var checks := 0
var combinations := 0
var combination_limit := 0
var expected_combinations := 0
var combination_started := 0


func expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)


func report(case_id: String, ending_id: String, name: String) -> Dictionary:
	var source := Importer.from_path("res://cases/%s.json" % case_id)
	for scene: Dictionary in source.story.scenes:
		if scene.id == ending_id:
			return {"case_id":case_id,"case_title":source.story.title,"ending_id":ending_id,"ending_title":scene.ending,"investigator":name}
	return {}


func scene(story: Dictionary, id: String) -> Dictionary:
	for item: Dictionary in story.scenes:
		if item.id == id:
			return item
	return {}


func go(session: Object, destination: String) -> bool:
	for index in session.current().choices.size():
		if session.current().choices[index].to == destination:
			var done: bool = session.choose(index)
			expect(done, "Execute route to " + destination)
			return done
	expect(false, "Route exists to " + destination)
	return false


func prepare(story: Dictionary, reports: Array, authorize: bool) -> Object:
	var s := Session.new()
	s.start(story, story.characters[0], 654321)
	go(s,"desk")
	for item in reports:
		go(s,"witness_" + item.case_id)
		go(s,"desk")
	go(s,"registry")
	go(s,"desk")
	go(s,"scope")
	go(s,"desk")
	for deduction in ["provenance","permission"]:
		for index in s.current().choices.size():
			if s.current().choices[index].get("deduce", "") == deduction:
				expect(s.choose(index), "Explicit source deduction " + deduction)
				break
		go(s,"desk")
	if authorize:
		for item in reports:
			go(s,"witness_" + item.case_id)
			go(s,"response_" + item.case_id)
			go(s,"desk")
	return s


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("--all-combinations"):
		_all_combinations()
		return
	var records := [report("zero_echo","ending_signal","沈荻"), report("glass_negative","ending_archive","温予")]
	var made := Followup.build(records)
	expect(made.ok, "Two earned distinct core reports generate validated epilogue")
	if not made.ok:
		printerr(made)
		quit(1)
		return
	var story: Dictionary = made.story
	expect(Importer.validate(story).ok and story.scenes.size() >= 14 and story.scenes.size() <= 22, "Normal schema and bounded authored scenes")
	expect(Followup.build([records[1],records[0]]).story == story, "Report order does not change canonical content/ID")
	var altered := records.duplicate(true)
	altered[1] = report("glass_negative","ending_anonymous","温予")
	var direct := Followup.build(altered)
	expect(direct.ok and direct.story.id != story.id, "Changed earned ending changes deterministic generated ID")
	expect(scene(story,"witness_glass_negative").choices[0].has("requires") and not scene(direct.story,"witness_glass_negative").choices[0].has("requires"), "Recorded ending changes actionable forwarding gate")
	var same_names := records.duplicate(true)
	same_names[1].investigator = same_names[0].investigator
	var same := Followup.build(same_names)
	expect(same.ok and same.story.contacts.size() == 1 and story.contacts.size() == 2, "Investigator identity materially changes consent contacts")
	expect(scene(same.story,"consent").choices[0].requires_trust.size() == 1 and scene(story,"consent").choices[0].requires_trust.size() == 2, "One investigator cannot consent for another")
	expect(same.story.id != story.id, "Identity changes deterministic ID")
	var serialized := JSON.stringify(story)
	for record in records:
		var source := Importer.from_path("res://cases/%s.json" % record.case_id)
		for item: Dictionary in source.story.scenes:
			if item.has("ending") and item.id != record.ending_id:
				expect(not serialized.contains(item.ending), "Generated epilogue never discloses another core ending")
	var s := prepare(story, records, false)
	go(s,"copies")
	go(s,"consent")
	expect(not s.available(s.current().choices[0]), "Named correction locked before fresh consent")
	expect(s.lock_reasons(s.current().choices[0]).size() == 2, "Each unconsenting author independently explained")
	go(s,"decision")
	go(s,"ending_anonymous")
	expect(s.current().ending == "匿名更正", "Anonymous outcome reachable without named consent")
	var named := prepare(story, records, true)
	go(named,"copies")
	go(named,"consent")
	expect(named.available(named.current().choices[0]), "Fresh individual author consent opens named correction")
	var snapshot: Dictionary = named.serialize()
	var restored := Session.new()
	expect(restored.restore(story,snapshot), "Generated epilogue replays through standard snapshots")
	expect(restored.history == named.history and restored.clues == named.clues and restored.trust == named.trust and restored.deductions == named.deductions, "Replay preserves source evidence and fresh consent")
	go(named,"ending_named")
	go(restored,"ending_named")
	expect(named.history == restored.history, "Replay continues identically")
	var suspended := Session.new()
	suspended.start(story,story.characters[0],42)
	go(suspended,"desk")
	go(suspended,"ending_suspend")
	expect(suspended.current().ending == "带着问题暂停", "Suspend route always accessible without unsupported claims")
	for bad in [[],[records[0]],[records[0],records[0]],[records[0],{}],[records[0],{"case_id":"../../secret"}],records + records + records]:
		expect(not Followup.build(bad).ok, "Malformed, insufficient, duplicate or overfull records rejected")
	for patch in [{"investigator":"x".repeat(61)},{"investigator":"name\nforged"},{"case_id":"keeper_practice"},{"ending_id":"missing"},{"ending_title":"伪造结果"},{"case_title":"伪造标题"},{"investigator":123}]:
		var invalid := records.duplicate(true)
		invalid[0].merge(patch,true)
		expect(not Followup.build(invalid).ok, "Report authenticity/length/type checked")
	var all_reports := [records[0],records[1],report("last_signal","rescue","顾青"),report("night_ferry","ending_record","沈宁"),report("quiet_ward","end_amend","温予")]
	var all := Followup.build(all_reports)
	expect(all.ok and all.story.scenes.size() <= 22, "All five selected core cases fit bounded full epilogue")
	if all.ok:
		var complete := prepare(all.story,all_reports,true)
		go(complete,"copies")
		go(complete,"consent")
		go(complete,"ending_named")
		expect(complete.current().has("ending"), "Five-case consent and source deductions remain playable")
	if failures.is_empty():
		print("Followup passed %d checks: validated reports, outcome/identity-dependent routes, no unearned-ending disclosure, all epilogue endings and replay." % checks)
	else:
		for failure in failures:
			printerr("FAIL: ",failure)
	quit(0 if failures.is_empty() else 1)


func _all_combinations() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--sample-combinations="):
			var requested := argument.get_slice("=", 1)
			if not requested.is_valid_int() or requested.to_int() <= 0:
				printerr("--sample-combinations must be a positive integer")
				quit(1)
				return
			combination_limit = requested.to_int()
	var catalogue: Array = []
	var product := 1
	var singles := 0
	for case_id in Followup.CASE_IDS:
		var source := Importer.from_path("res://cases/%s.json" % case_id)
		expect(source.ok, "Load actual core case " + case_id)
		if not source.ok:
			_finish_combinations()
			return
		var rows: Array = []
		for item: Dictionary in source.story.scenes:
			if not str(item.get("ending", "")).is_empty():
				rows.append({"case_id":case_id,"case_title":source.story.title,"ending_id":item.id,"ending_title":item.ending,"investigator":"待填写"})
		expect(not rows.is_empty(), "Actual core case has endings")
		catalogue.append(rows)
		product *= rows.size() + 1
		singles += rows.size()
	expected_combinations = product - singles - 1
	combination_started = Time.get_ticks_msec()
	print("Followup combinations start: expected %d fixtures; three endings each; sample limit %d." % [expected_combinations, combination_limit])
	_walk_combinations(catalogue, 0, [])
	if failures.is_empty() and combination_limit == 0:
		expect(combinations == expected_combinations, "Every 2–5-case ending combination visited exactly once")
	_finish_combinations()


func _walk_combinations(catalogue: Array, position: int, selected: Array) -> bool:
	if not failures.is_empty() or (combination_limit > 0 and combinations >= combination_limit):
		return false
	if position == catalogue.size():
		if selected.size() >= 2:
			return _verify_combination(selected)
		return true
	# Exactly one branch omits this case; each remaining branch chooses one earned ending.
	if not _walk_combinations(catalogue, position + 1, selected):
		return false
	for row: Dictionary in catalogue[position]:
		selected.append(row)
		var continuing := _walk_combinations(catalogue, position + 1, selected)
		selected.pop_back()
		if not continuing:
			return false
	return true


func _verify_combination(selected: Array) -> bool:
	combinations += 1
	var records := selected.duplicate(true)
	# Deterministic fixtures exercise all-shared, all-distinct and partially shared authors.
	for index in records.size():
		var author := 0 if combinations % 3 == 0 else (index if combinations % 3 == 1 else index % 2)
		records[index].investigator = "复查员%d" % author
	var built := Followup.build(records)
	expect(built.ok, "Fixture %d builds actual selected ending rows" % combinations)
	if not built.ok:
		printerr("BUILD FIXTURE: ", JSON.stringify(records), " ", built)
		return false
	var story: Dictionary = built.story
	var selected_ids := {}
	var authors := {}
	for record: Dictionary in records:
		selected_ids[record.case_id] = true
		authors[record.investigator] = true
		var witness := scene(story, "witness_" + record.case_id)
		expect(not witness.is_empty() and str(witness.get("text", "")).contains("本人抵达的结果是「%s」" % record.ending_title), "Fixture selects actual outcome text")
		expect(str(witness.get("clue", "")) == "已核对《%s》本人结案：%s／%s" % [record.case_title,record.ending_title,record.investigator], "Fixture offers selected outcome and investigator as actionable evidence")
	var witness_count := 0
	for page: Dictionary in story.scenes:
		if page.id.begins_with("witness_"):
			witness_count += 1
			expect(selected_ids.has(page.id.trim_prefix("witness_")), "No unsubmitted core case page generated")
	expect(witness_count == records.size(), "One witness page per selected distinct case")
	expect(story.contacts.size() == authors.size(), "Consent contacts match deterministic repeated/distinct identities")
	if not failures.is_empty():
		return false
	var anonymous := prepare(story,records,false)
	go(anonymous,"copies")
	go(anonymous,"consent")
	if not failures.is_empty():
		return false
	expect(not anonymous.available(anonymous.current().choices[0]), "Every fixture requires new consent before named correction")
	expect(anonymous.lock_reasons(anonymous.current().choices[0]).size() == authors.size(), "Every distinct author has an active pre-consent gate")
	var consent_gate_replay := Session.new()
	expect(consent_gate_replay.restore(story,anonymous.serialize()) and not consent_gate_replay.available(consent_gate_replay.current().choices[0]), "Pre-consent lock survives real replay")
	go(anonymous,"decision")
	go(anonymous,"ending_anonymous")
	_replay_ending(story,anonymous,"ending_anonymous")
	if not failures.is_empty():
		return false
	var named := prepare(story,records,true)
	go(named,"copies")
	go(named,"consent")
	if not failures.is_empty():
		return false
	expect(named.available(named.current().choices[0]), "Every fixture opens named correction after individual fresh consent")
	go(named,"ending_named")
	_replay_ending(story,named,"ending_named")
	var suspended := Session.new()
	suspended.start(story,story.characters[0],654321)
	go(suspended,"desk")
	go(suspended,"ending_suspend")
	_replay_ending(story,suspended,"ending_suspend")
	if combinations % 1000 == 0:
		print("Followup combinations %d/%d; endings replayed %d; checks %d; failures %d; %.1fs." % [combinations,expected_combinations,combinations * 3,checks,failures.size(),(Time.get_ticks_msec() - combination_started) / 1000.0])
	if not failures.is_empty():
		printerr("FAILED FIXTURE: ", JSON.stringify(records))
		return false
	return true


func _replay_ending(story: Dictionary, original: Object, ending_id: String) -> void:
	expect(original.scene_id == ending_id and original.current().has("ending"), "Real choices reach " + ending_id)
	var replay := Session.new()
	var restored := replay.restore(story,original.serialize())
	expect(restored, "Ending snapshot replays: " + ending_id)
	if restored:
		expect(replay.scene_id == ending_id and replay.history == original.history and replay.clues == original.clues and replay.trust == original.trust and replay.deductions == original.deductions and replay.elapsed_minutes == original.elapsed_minutes and replay.hp == original.hp and replay.sanity == original.sanity, "Ending replay preserves actual evidence, consent, history and resources")


func _finish_combinations() -> void:
	var scope := "SAMPLE" if combination_limit > 0 else "EXHAUSTIVE"
	print("Followup %s complete: %d/%d combinations; %d ending-route attempts; %d checks; %d failures; %.1fs." % [scope,combinations,expected_combinations,combinations * 3,checks,failures.size(),(Time.get_ticks_msec() - combination_started) / 1000.0])
	for failure in failures:
		printerr("FAIL: ",failure)
	quit(0 if failures.is_empty() else 1)
