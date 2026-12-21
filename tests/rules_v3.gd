extends SceneTree

const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")
const Followup = preload("res://scripts/followup_case.gd")
const Combat = preload("res://scripts/combat_engine.gd")

var checks := 0
var failures: Array[String] = []


func expect(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures.append(label)
	return condition


func _base_investigator(extra: Dictionary = {}) -> Dictionary:
	var inv := {
		"name": "陆微",
		"role": "档案员",
		"bio": "测试调查员。",
		"hp": 10,
		"skills": {"observe": 50, "reason": 50, "resolve": 50, "fight": 40, "agility": 50},
	}
	inv.merge(extra, true)
	return inv


func _test_roll_levels_and_sanity_threshold() -> void:
	expect(Session._roll_level(1, 60) == "critical", "roll 1 is critical")
	expect(Session._roll_level(12, 60) == "extreme", "roll <= floor(60/5) is extreme")
	expect(Session._roll_level(13, 60) == "hard", "roll 13..30 is hard")
	expect(Session._roll_level(30, 60) == "hard", "roll == floor(60/2) is hard")
	expect(Session._roll_level(31, 60) == "regular", "roll 31..60 is regular")
	expect(Session._roll_level(60, 60) == "regular", "roll == threshold is regular")
	expect(Session._roll_level(61, 60) == "fail", "roll 61..99 at threshold >= 50 is fail")
	expect(Session._roll_level(96, 50) == "fail", "roll 96 at threshold == 50 is fail, not fumble")
	expect(Session._roll_level(100, 80) == "fumble", "roll 100 at threshold < 100 is fumble")
	expect(Session._roll_level(96, 49) == "fumble", "roll 96 at threshold < 50 is fumble")
	expect(Session._roll_level(95, 49) == "fail", "roll 95 at threshold < 50 is fail")
	expect(Session._roll_level(100, 100) == "regular", "roll 100 at threshold 100 succeeds as regular")
	expect(Session._roll_level(1, 0) == "fail", "roll 1 at threshold 0 cannot succeed as critical")

	var story := {
		"id": "sanity_thresh_test",
		"title": "理智阈值测试",
		"entry": "start",
		"starting_sanity": 67,
		"scenes": [
			{"id": "start", "title": "起点", "text": "测试", "choices": [
				{"label": "常规", "to": "ok", "check": {"skill": "sanity", "difficulty": "regular", "fail": "bad"}},
				{"label": "困难", "to": "ok", "check": {"skill": "sanity", "difficulty": "hard", "fail": "bad"}},
				{"label": "极难", "to": "ok", "check": {"skill": "sanity", "difficulty": "extreme", "fail": "bad"}},
				{"label": "旧DC", "to": "ok", "check": {"skill": "sanity", "dc": 70, "fail": "bad"}},
			]},
			{"id": "ok", "title": "成功", "text": "稳住", "ending": "成功", "tone": "good", "choices": []},
			{"id": "bad", "title": "失败", "text": "动摇", "ending": "动摇", "tone": "bad", "choices": []},
		],
	}
	expect(Importer.validate(story).ok, "sanity test story validates")
	var s := Session.new()
	s.start(story, _base_investigator({"san": 67}), 101)
	var choices: Array = s.current().choices
	expect(s.check_threshold(choices[0].check) == 67, "sanity regular threshold == 67")
	expect(s.check_threshold(choices[1].check) == 33, "sanity hard threshold == floor(67/2)")
	expect(s.check_threshold(choices[2].check) == 13, "sanity extreme threshold == floor(67/5)")
	expect(s.check_threshold(choices[3].check) == 47, "sanity dc 70 threshold == 67 + 50 - 70")

	var seen_levels := {}
	for seed_val in range(1, 400):
		var r := Session.new()
		r.start(story, _base_investigator({"san": 67}), seed_val)
		expect(r.choose(1), "sanity hard check runs")
		expect(not r.pending_options().active, "sanity failure never enters pending")
		expect(r.last_result.has("level"), "roll result includes level")
		expect(r.last_result.threshold == 33, "sanity hard roll uses threshold 33")
		expect(r.last_result.success == (r.last_result.roll <= 33), "sanity success determined against hard threshold")
		seen_levels[r.last_result.level] = true
		if seen_levels.size() >= 6:
			break
	expect(seen_levels.has_all(["critical", "extreme", "hard", "regular", "fail", "fumble"]), "all six roll levels observed across seeds")


func _test_luck_and_rng_preservation() -> void:
	var story := {
		"id": "luck_rng_test",
		"title": "幸运与随机序列",
		"entry": "room",
		"equipment": [{"id": "baton", "name": "短棍", "fight_bonus": 10}],
		"scenes": [
			{"id": "room", "title": "房间", "text": "测试", "choices": [
				{"label": "战斗", "to": "win", "check": {"skill": "fight", "difficulty": "regular", "fail": "lose"}},
				{"label": "非推", "to": "win", "check": {"skill": "observe", "difficulty": "regular", "pushable": false, "fail": "lose"}},
			]},
			{"id": "win", "title": "胜", "text": "过", "ending": "过", "choices": []},
			{"id": "lose", "title": "败", "text": "未过", "ending": "未过", "choices": []},
		],
	}
	var s1 := Session.new()
	s1.start(story, _base_investigator({"luck": 72}), 888)
	expect(s1.luck == 72 and s1.max_luck == 72, "explicit luck preserved")

	var s_zh := Session.new()
	s_zh.start(story, _base_investigator({"幸运": 63}), 888)
	expect(s_zh.luck == 63 and s_zh.max_luck == 63, "Chinese 幸运 field preserved")

	var s2 := Session.new()
	s2.start(story, _base_investigator(), 888)
	expect(s2.luck >= 15 and s2.luck <= 90 and s2.luck % 5 == 0 and s2.luck == s2.max_luck, "derived luck is multiple of 5 in 15..90")

	var s3 := Session.new()
	s3.start(story, _base_investigator({"luck": -5}), 888)
	expect(s3.luck == s2.luck, "invalid luck derives identically for same seed")

	# Explicit vs derived luck must leave _rng state completely identical.
	expect(s1.choose(0) and s2.choose(0), "non-pending fight check executes")
	expect(s1.last_result.roll == s2.last_result.roll and s1.last_result.candidates == s2.last_result.candidates,
		"luck initialization does not consume _rng")
	var s4 := Session.new()
	s4.start(story, _base_investigator({"skills": {"observe": 1, "reason": 50, "resolve": 50, "fight": 40, "agility": 50}}), 888)
	expect(s4.choose(1) and not s4.last_result.success and not s4.pending_options().active and s4.scene_id == "lose",
		"pushable:false never enters pending on failure")


func _test_pending_luck_push_and_serialization() -> void:
	var story := {
		"id": "pending_v3",
		"title": "待决检定测试",
		"entry": "start",
		"starting_sanity": 80,
		"contacts": [{"id": "c1", "name": "证人甲"}],
		"equipment": [{"id": "vest", "name": "背心", "guard": 2}],
		"scenes": [
			{"id": "start", "title": "起", "text": "前室", "choices": [
				{"label": "观察", "to": "ok", "equip": "vest", "minutes": 4, "trust": {"c1": 15}, "check": {"skill": "observe", "difficulty": "regular", "fail": "fail_obs", "push_fail": "push_fail_obs"}},
				{"label": "闪避", "to": "ok", "equip": "vest", "check": {"skill": "agility", "difficulty": "regular", "fail": "fail_agl", "push_fail": "push_fail_agl"}},
				{"label": "禁推", "to": "ok", "check": {"skill": "reason", "difficulty": "regular", "pushable": false, "fail": "fail_obs"}},
				{"label": "斗殴", "to": "ok", "check": {"skill": "fight", "difficulty": "regular", "fail": "fail_obs"}},
			]},
			{"id": "ok", "title": "成功", "text": "通过", "clue": "线索一", "choices": [{"label": "结案", "to": "end_good"}]},
			{"id": "fail_obs", "title": "普通失败", "text": "未发现", "choices": [{"label": "重来", "to": "start"}]},
			{"id": "push_fail_obs", "title": "强推失败", "text": "惊扰", "sanity_loss": [2, 2], "choices": [{"label": "重来", "to": "start"}]},
			{"id": "fail_agl", "title": "滑倒", "text": "摔伤", "choices": [{"label": "重来", "to": "start"}]},
			{"id": "push_fail_agl", "title": "重摔", "text": "碰撞", "damage": [1, 1], "choices": [{"label": "重来", "to": "start"}]},
			{"id": "end_good", "title": "完结", "text": "结束", "ending": "完成", "tone": "good", "choices": []},
		],
	}
	expect(Importer.validate(story).ok, "pending test story validates")

	# Find a seed where observe (threshold 50) fails with a regular fail (51..95), not fumble.
	var fail_seed := 0
	var close_fail_seed := 0
	for sv in range(1, 500):
		var probe := Session.new()
		probe.start(story, _base_investigator({"luck": 80}), sv)
		probe.choose(0)
		if probe.pending_options().active:
			if fail_seed == 0:
				fail_seed = sv
			if probe.pending_options().luck_cost >= 2 and probe.pending_options().luck_cost <= 20 and close_fail_seed == 0:
				close_fail_seed = sv
		if fail_seed > 0 and close_fail_seed > 0:
			break
	expect(fail_seed > 0 and close_fail_seed > 0, "found deterministic seeds for pending tests")

	# 1. Pending state defers _enter and history, executes side effects, blocks choose().
	var s := Session.new()
	s.start(story, _base_investigator({"luck": 80}), close_fail_seed)
	expect(s.choose(0), "choice enters pending on non-fumble failure")
	expect(s.last_result.pending == true and s.pending_options().active, "pending_options active")
	expect(s.scene_id == "start" and s.history.is_empty(), "scene_id and history deferred while pending")
	expect(s.equipment_id == "vest" and s.elapsed_minutes == 4 and s.trust.c1 == 15, "choice side effects ran in choose()")
	expect(not s.choose(0) and not s.choose(2), "choose() blocked while pending")
	expect(not s.resolve_pending("bogus") and s.pending_options().active, "invalid pending action ignored")

	# Mid-pending serialize & JSON roundtrip.
	var mid_snap: Dictionary = JSON.parse_string(JSON.stringify(s.serialize()))
	expect(int(mid_snap.version) == 2 and mid_snap.scene_id == "start", "v2 snapshot saves mid-pending")
	var mid_restored := Session.new()
	expect(mid_restored.restore(story, mid_snap), "mid-pending snapshot restores")
	expect(mid_restored.pending_options() == s.pending_options() and mid_restored.last_result == s.last_result,
		"mid-pending restore preserves pending options and roll")

	# Accept path (-1)
	var s_accept := Session.new()
	s_accept.restore(story, mid_snap)
	expect(s_accept.resolve_pending("accept"), "accept resolves pending")
	expect(not s_accept.pending_options().active and s_accept.last_result.pending == false, "pending cleared after accept")
	expect(s_accept.scene_id == "fail_obs" and s_accept.history.size() == 1, "accept enters fail scene and records history")
	var accept_snap: Dictionary = s_accept.serialize()
	expect(accept_snap.choices == [0, -1], "accept recorded as -1 in choices")
	var accept_replay := Session.new()
	expect(accept_replay.restore(story, JSON.parse_string(JSON.stringify(accept_snap))) and accept_replay.scene_id == "fail_obs" and accept_replay.history == s_accept.history,
		"v2 accept snapshot roundtrips")

	# Luck path (-2) and insufficient luck check
	var cost: int = s.pending_options().luck_cost
	var s_poor := Session.new()
	s_poor.start(story, _base_investigator({"luck": maxi(1, cost - 1)}), close_fail_seed)
	s_poor.choose(0)
	expect(not s_poor.pending_options().can_luck and not s_poor.resolve_pending("luck"), "insufficient luck cannot buy success")

	expect(s.resolve_pending("luck"), "luck resolves pending when affordable")
	expect(s.luck == 80 - cost and s.max_luck == 80, "luck deducted by roll - threshold")
	expect(s.last_result.success == true and s.last_result.luck_spent == cost and s.last_result.pending == false, "luck updates last_result")
	expect(s.scene_id == "ok" and s.clues.has("线索一") and s.history.size() == 1, "luck enters success scene and grants clue")
	var luck_snap: Dictionary = s.serialize()
	expect(luck_snap.choices == [0, -2], "luck recorded as -2 in choices")
	var luck_replay := Session.new()
	expect(luck_replay.restore(story, JSON.parse_string(JSON.stringify(luck_snap))) and luck_replay.luck == s.luck and luck_replay.scene_id == "ok",
		"v2 luck snapshot roundtrips")

	# v1 backward compatibility: version 1 snapshot with failed check auto-accepts
	var v1_snap := {
		"version": 1,
		"story_id": "pending_v3",
		"scene_id": "fail_obs",
		"investigator": _base_investigator({"luck": 80}),
		"seed": str(close_fail_seed),
		"choices": [0],
	}
	var v1_restored := Session.new()
	expect(v1_restored.restore(story, v1_snap) and v1_restored.scene_id == "fail_obs" and not v1_restored.pending_options().active,
		"v1 snapshot auto-accepts failed check and matches v1 scene_id")
	var v1_mid_snap := v1_snap.duplicate(true)
	v1_mid_snap.scene_id = "start"
	v1_mid_snap.choices = [0, 0]
	var v1_mid_restored := Session.new()
	expect(v1_mid_restored.restore(story, v1_mid_snap) and v1_mid_restored.scene_id == "start" and v1_mid_restored.history.size() == 2,
		"v1 snapshot auto-accepts mid-sequence failed check before next choice")

	# Push path (-3): test both push success and push failure (observe sanity cost & agility guard damage)
	var found_push_ok := false
	var found_push_fail_obs := false
	var found_push_fail_agl := false
	for sv in range(1, 500):
		var p_obs := Session.new()
		p_obs.start(story, _base_investigator({"luck": 80, "san": 80}), sv)
		if p_obs.choose(0) and p_obs.pending_options().active:
			p_obs.resolve_pending("push")
			if p_obs.last_result.get("success", false) and p_obs.last_result.get("pushed", false):
				found_push_ok = true
				expect(p_obs.scene_id == "ok" and p_obs.serialize().choices == [0, -3], "push success reaches target and logs -3")
			elif p_obs.last_result.get("push_failed", false):
				found_push_fail_obs = true
				expect(p_obs.scene_id == "push_fail_obs", "push fail enters push_fail scene")
				expect(p_obs.scene_sanity_loss >= 3 and p_obs.scene_sanity_loss <= 6 and p_obs.sanity == 80 - p_obs.scene_sanity_loss,
					"observe push fail applies 1..4 sanity loss on top of push_fail scene")
				var p_replay := Session.new()
				expect(p_replay.restore(story, p_obs.serialize()) and p_replay.sanity == p_obs.sanity and p_replay.last_result == p_obs.last_result,
					"push fail snapshot replays deterministically")
		var p_agl := Session.new()
		p_agl.start(story, _base_investigator({"luck": 80, "san": 80}), sv)
		if p_agl.choose(1) and p_agl.pending_options().active:
			p_agl.resolve_pending("push")
			if p_agl.last_result.get("push_failed", false):
				found_push_fail_agl = true
				expect(p_agl.scene_id == "push_fail_agl", "agility push fail enters push_fail_agl")
				# Scene damage [1,1] blocked by vest(2) -> 0; push_dmg 1..3 blocked by vest(2) -> 0..1
				expect(p_agl.last_wound.blocked >= 2 and p_agl.hp >= 9 and p_agl.hp <= 10,
					"agility push fail damage reduced by guard and recorded in last_wound")
		if found_push_ok and found_push_fail_obs and found_push_fail_agl:
			break
	expect(found_push_ok and found_push_fail_obs and found_push_fail_agl, "observed push success, observe push fail, and agility push fail")

	# Non-pushable checks (fight, pushable:false, fumble) skip pending
	var found_fumble := false
	for sv in range(1, 500):
		var pf := Session.new()
		pf.start(story, _base_investigator({"skills": {"observe": 20, "reason": 20, "resolve": 20, "fight": 20, "agility": 20}}), sv)
		pf.choose(0)
		if pf.last_result.get("level", "") == "fumble":
			found_fumble = true
			expect(not pf.pending_options().active and pf.scene_id == "fail_obs", "fumble skips pending and goes straight to fail")
			break
	expect(found_fumble, "observed fumble skipping pending")

	var s_np := Session.new()
	s_np.start(story, _base_investigator({"skills": {"observe": 50, "reason": 1, "resolve": 50, "fight": 1, "agility": 50}}), 7)
	s_np.choose(2)
	if not s_np.last_result.success:
		expect(not s_np.pending_options().active and s_np.scene_id == "fail_obs", "pushable:false skips pending")
	s_np.start(story, _base_investigator({"skills": {"observe": 50, "reason": 50, "resolve": 50, "fight": 1, "agility": 50}}), 7)
	s_np.choose(3)
	if not s_np.last_result.success:
		expect(not s_np.pending_options().active and s_np.scene_id == "fail_obs", "fight check skips pending")


func _test_madness_and_defeat_and_evaluation() -> void:
	var story := {
		"id": "mad_defeat_eval",
		"title": "疯狂与败北评测",
		"entry": "start",
		"starting_sanity": 20,
		"events": [{"id": "ev1", "title": "微光", "text": "发现", "clue": "事件线索"}],
		"deductions": [{"id": "d1", "title": "汇总", "requires_all": ["线索A", "事件线索"], "clue": "推论线索", "text": "结论"}],
		"scenes": [
			{"id": "start", "title": "厅", "text": "起", "clue": "线索A", "choices": [
				{"label": "惊吓", "to": "shock"},
				{"label": "重伤", "to": "lethal_hurt"},
				{"label": "奔溃", "to": "lethal_mad"},
				{"label": "好结局", "to": "good_end"},
			]},
			{"id": "shock", "title": "惊变", "text": "受惊", "sanity_loss": [6, 6], "choices": [
				{"label": "强顶观察", "to": "shock", "check": {"skill": "observe", "difficulty": "regular", "pushable": false, "fail": "shock"}},
				{"label": "有惩罚骰观察", "to": "shock", "check": {"skill": "observe", "difficulty": "regular", "dice": -2, "pushable": false, "fail": "shock"}},
				{"label": "有奖励骰观察", "to": "shock", "check": {"skill": "observe", "difficulty": "regular", "dice": 1, "pushable": false, "fail": "shock"}},
				{"label": "好结局", "to": "good_end"},
			]},
			{"id": "lethal_hurt", "title": "重创", "text": "倒下", "damage": [12, 12], "choices": [{"label": "继续", "to": "good_end"}]},
			{"id": "lethal_mad", "title": "失智", "text": "崩塌", "sanity_loss": [25, 25], "choices": [{"label": "继续", "to": "good_end"}]},
			{"id": "good_end", "title": "水落石出", "text": "收尾", "ending": "完整结案", "tone": "good", "choices": []},
		],
	}
	expect(Importer.validate(story).ok, "madness/defeat/eval story validates")

	# 1. Temporary madness trigger & 2-check penalty die (unresisted) + 1-check (resisted) & clamp >= -2 & status_effects()
	var unresisted_seed := 0
	var resisted_seed := 0
	for sv in range(1, 200):
		var probe := Session.new()
		probe.start(story, _base_investigator(), sv)
		if probe.choose(0) and not probe.active_madness.is_empty():
			if not bool(probe.active_madness.get("resisted", true)) and unresisted_seed == 0:
				unresisted_seed = sv
			elif bool(probe.active_madness.get("resisted", false)) and resisted_seed == 0:
				resisted_seed = sv
		if unresisted_seed > 0 and resisted_seed > 0:
			break
	expect(unresisted_seed > 0 and resisted_seed > 0, "found both resisted and unresisted madness seeds")

	var s_res := Session.new()
	s_res.start(story, _base_investigator(), resisted_seed)
	expect(s_res.choose(0) and bool(s_res.active_madness.get("resisted", false)) and int(s_res.active_madness.get("remaining_checks", 0)) == 1,
		"resisted madness lasts 1 check")

	var s := Session.new()
	s.start(story, _base_investigator(), unresisted_seed)
	var before_mad_rng := s._rng.state
	expect(s.choose(0) and s.scene_id == "shock" and s.scene_sanity_loss == 6 and s.sanity == 14, "entered shock with 6 sanity loss")
	expect(s._rng.state == before_mad_rng, "deterministic madness selection does not consume _rng")
	expect(not s.active_madness.is_empty() and not s.active_madness.resisted and s.active_madness.remaining_checks == 2, "unresisted madness triggered with remaining_checks == 2")
	var fx := s.status_effects()
	expect(fx.madness_active == true and fx.penalty_dice == -1 and fx.madness.title == s.active_madness.title, "status_effects reports madness")

	# Check 1 with dice:-2 must stay clamped at -2 (3 candidates total), remaining_checks -> 1
	expect(s.choose(1) and s.last_result.candidates.size() == 3, "madness penalty die clamps total dice >= -2")
	expect(s.active_madness.remaining_checks == 1, "first check decrements remaining_checks to 1")
	# Check 2 with dice:1 gets net 0 dice (1 candidate total), remaining_checks -> 0 & clears
	expect(s.choose(2) and s.last_result.candidates.size() == 1, "madness penalty die cancels 1 bonus die to 0 dice")
	expect(s.active_madness.is_empty() and not s.status_effects().madness_active, "second check clears madness")
	# Check 3 normal dice:0 has 1 candidate
	expect(s.choose(0) and s.last_result.candidates.size() == 1, "third check has no madness penalty die")

	# Replay determinism across madness
	var s_replay := Session.new()
	expect(s_replay.restore(story, JSON.parse_string(JSON.stringify(s.serialize()))) and s_replay.last_result == s.last_result and s_replay.active_madness == s.active_madness,
		"madness state and checks replay deterministically")

	# 2. Synthetic defeat endings __fallen and __lost + zero-hp threshold deadlock deleted
	var s_ko := Session.new()
	s_ko.start(story, _base_investigator(), 42)
	expect(s_ko.choose(1) and s_ko.hp == 0 and s_ko.scene_id == "__fallen", "hp <= 0 redirects to __fallen")
	expect(s_ko.current().synthetic == true and s_ko.current().tone == "bad" and s_ko.current().ending == "力竭倒下", "synthetic __fallen has expected metadata")
	expect(s_ko.check_threshold({"skill": "fight", "difficulty": "regular"}) == 15, "hp == 0 uses injury penalty (40 - 25 = 15) instead of 0 deadlock")
	var ko_replay := Session.new()
	expect(ko_replay.restore(story, JSON.parse_string(JSON.stringify(s_ko.serialize()))) and ko_replay.scene_id == "__fallen", "__fallen replays cleanly")

	var s_mad := Session.new()
	s_mad.start(story, _base_investigator(), 42)
	expect(s_mad.choose(2) and s_mad.sanity == 0 and s_mad.scene_id == "__lost", "sanity <= 0 redirects to __lost")
	expect(s_mad.current().synthetic == true and s_mad.current().tone == "bad" and s_mad.current().ending == "理智崩塌", "synthetic __lost has expected metadata")
	expect(s_mad.active_madness.is_empty(), "sanity <= 0 does not trigger temporary madness")

	# 3. Custom ko_scene & mad_scene
	var custom := story.duplicate(true)
	custom["ko_scene"] = "custom_ko"
	custom["mad_scene"] = "custom_mad"
	custom["scenes"].append({"id": "custom_ko", "title": "送医", "text": "昏迷后醒来。", "ending": "昏迷退场", "tone": "bad", "choices": []})
	custom["scenes"].append({"id": "custom_mad", "title": "住院", "text": "陷入谵妄。", "ending": "精神受创", "tone": "bad", "choices": []})
	expect(Importer.validate(custom).ok, "custom ko_scene and mad_scene validate")
	var c_ko := Session.new()
	c_ko.start(custom, _base_investigator(), 42)
	expect(c_ko.choose(1) and c_ko.scene_id == "custom_ko", "hp <= 0 redirects to custom ko_scene")
	var c_mad := Session.new()
	c_mad.start(custom, _base_investigator(), 42)
	expect(c_mad.choose(2) and c_mad.scene_id == "custom_mad", "sanity <= 0 redirects to custom mad_scene")

	# Push-fail causing lethal damage -> __fallen, lethal sanity -> __lost, and >= 5 sanity_loss -> madness
	var lethal_push := {
		"id": "lethal_push", "title": "强推致命", "entry": "s0", "starting_sanity": 5,
		"scenes": [
			{"id": "s0", "title": "s0", "text": "t", "choices": [
				{"label": "推敏捷", "to": "end", "check": {"skill": "agility", "difficulty": "regular", "fail": "f_agl"}},
				{"label": "推观察", "to": "end", "check": {"skill": "observe", "difficulty": "regular", "fail": "f_obs"}},
				{"label": "狂乱推", "to": "end", "check": {"skill": "observe", "difficulty": "regular", "fail": "f_mad"}},
			]},
			{"id": "f_agl", "title": "f_agl", "text": "t", "choices": [{"label": "end", "to": "end"}]},
			{"id": "f_obs", "title": "f_obs", "text": "t", "sanity_loss": [2, 2], "choices": [{"label": "end", "to": "end"}]},
			{"id": "f_mad", "title": "f_mad", "text": "t", "sanity_loss": [3, 3], "choices": [{"label": "end", "to": "end"}]},
			{"id": "end", "title": "end", "text": "t", "ending": "end", "choices": []},
		],
	}
	var got_ko_push := false
	var got_mad_loss_push := false
	var got_madness_push := false
	for sv in range(1, 500):
		var a := Session.new()
		a.start(lethal_push, _base_investigator({"hp": 1, "skills": {"observe": 20, "reason": 20, "resolve": 20, "fight": 20, "agility": 20}}), sv)
		if a.choose(0) and a.pending_options().active:
			a.resolve_pending("push")
			if a.last_result.get("push_failed", false) and a.hp == 0:
				got_ko_push = a.scene_id == "__fallen"
		var b := Session.new()
		b.start(lethal_push, _base_investigator({"skills": {"observe": 20, "reason": 20, "resolve": 20, "fight": 20, "agility": 20}}), sv)
		if b.choose(1) and b.pending_options().active:
			b.resolve_pending("push")
			if b.last_result.get("push_failed", false) and b.sanity == 0:
				got_mad_loss_push = b.scene_id == "__lost"
		var c := Session.new()
		c.start(lethal_push, _base_investigator({"skills": {"observe": 20, "reason": 20, "resolve": 20, "fight": 20, "agility": 20}}), sv)
		c.sanity = 30
		if c.choose(2) and c.pending_options().active:
			c.resolve_pending("push")
			if c.last_result.get("push_failed", false) and c.scene_sanity_loss >= 5:
				got_madness_push = not c.active_madness.is_empty()
		if got_ko_push and got_mad_loss_push and got_madness_push:
			break
	expect(got_ko_push and got_mad_loss_push and got_madness_push, "push-fail triggers __fallen, __lost, and temporary madness when combined loss >= 5")

	# 10-item (1d10) madness table coverage across seeds
	var mad_titles := {}
	for sv in range(1, 120):
		var m := Session.new()
		m.start(story, _base_investigator(), sv)
		m.choose(0)
		if not m.active_madness.is_empty():
			mad_titles[m.active_madness.title] = true
	expect(mad_titles.size() == 10, "all 10 temporary madness items reachable via deterministic hash")

	# Non-pending sequence produces exact v2.2 RNG roll sequence (no extra _rng draws)
	var raw_rng := RandomNumberGenerator.new()
	raw_rng.seed = 42
	var expected_rolls: Array[int] = [raw_rng.randi_range(1, 100), raw_rng.randi_range(1, 100)]
	var np_story := {
		"id": "np_rng", "title": "RNG", "entry": "s0",
		"scenes": [
			{"id": "s0", "title": "s0", "text": "t", "choices": [
				{"label": "f", "to": "s0", "check": {"skill": "fight", "difficulty": "regular", "fail": "s0"}},
				{"label": "o", "to": "s0", "check": {"skill": "observe", "difficulty": "regular", "pushable": false, "fail": "s0"}},
			]},
		],
	}
	var np := Session.new()
	np.start(np_story, _base_investigator(), 42)
	expect(np.choose(0) and np.last_result.roll == expected_rolls[0], "first roll matches raw RNG seed 42")
	expect(np.choose(1) and np.last_result.roll == expected_rolls[1], "second roll matches raw RNG seed 42 without extra draws")

	# 4. Evaluation
	var eval_ko := s_ko.evaluation()
	expect(eval_ko.has_all(["rank", "clues", "clue_total", "deductions", "sanity", "hp", "steps"]), "evaluation has all required keys")
	expect(eval_ko.clue_total == 3 and eval_ko.clues == 1 and eval_ko.rank in ["C", "D"], "evaluation counts unique clues across scenes+events+deductions and ranks defeat low")

	var full_story := {
		"id": "eval_s", "title": "高分测试", "entry": "a", "starting_sanity": 95,
		"events": [{"id": "e1", "title": "事", "text": "t", "clue": "C1"}],
		"deductions": [{"id": "d1", "title": "推", "requires_all": ["C1", "C2"], "clue": "C3", "text": "t"}],
		"scenes": [
			{"id": "a", "title": "a", "text": "t", "clue": "C1", "choices": [{"label": "go", "to": "b"}]},
			{"id": "b", "title": "b", "text": "t", "clue": "C2", "choices": [{"label": "ded", "to": "c", "deduce": "d1"}]},
			{"id": "c", "title": "c", "text": "t", "ending": "圆满", "tone": "good", "choices": []},
		],
	}
	var s_high := Session.new()
	s_high.start(full_story, _base_investigator(), 1)
	s_high.choose(0)
	s_high.choose(0)
	var eval_high := s_high.evaluation()
	expect(eval_high.clue_total == 3 and eval_high.clues == 3 and eval_high.deductions == 1 and eval_high.rank == "S",
		"full clues + deduction + good ending + full health earns rank S")


func _test_import_and_followup_exclusions() -> void:
	var txt_char := Importer.character_from_text("姓名：顾寒\n职业：记者\n幸运：68\n观察：60\n推理：65\n意志：55")
	expect(txt_char.ok and txt_char.character.get("luck", -1) == 68, "character_from_text parses and preserves 幸运")
	var json_char := Importer.character_from_text('{"name":"周青","luck":77,"skills":{"observe":60,"reason":60,"resolve":60}}')
	expect(json_char.ok and json_char.character.get("luck", -1) == 77, "_character preserves luck from JSON")
	var bad_char := Importer.character_from_text('{"name":"周青","luck":0}')
	expect(not bad_char.ok, "invalid luck 0 rejected in character import")

	var bad_ko := {"id": "bk", "title": "t", "entry": "e", "ko_scene": "missing", "scenes": [{"id": "e", "title": "e", "text": "t", "ending": "e", "choices": []}]}
	expect(not Importer.validate(bad_ko).ok, "dangling ko_scene rejected")
	var bad_mad := {"id": "bm", "title": "t", "entry": "e", "mad_scene": "", "scenes": [{"id": "e", "title": "e", "text": "t", "ending": "e", "choices": []}]}
	expect(not Importer.validate(bad_mad).ok, "empty mad_scene rejected")
	var bad_push := {"id": "bp", "title": "t", "entry": "e", "scenes": [
		{"id": "e", "title": "e", "text": "t", "choices": [{"label": "x", "to": "end", "check": {"skill": "observe", "difficulty": "regular", "fail": "end", "push_fail": "nope"}}]},
		{"id": "end", "title": "end", "text": "t", "ending": "end", "choices": []},
	]}
	expect(not Importer.validate(bad_push).ok, "dangling check.push_fail rejected")
	var bad_pushable := bad_push.duplicate(true)
	bad_pushable.scenes[0].choices[0].check = {"skill": "observe", "difficulty": "regular", "fail": "end", "pushable": "no"}
	expect(not Importer.validate(bad_pushable).ok, "non-bool pushable rejected")

	# Followup exclusions: thirteenth_bell and synthetic endings __fallen / __lost
	var r_zero := {"case_id": "zero_echo", "case_title": "零点回声", "ending_id": "ending_signal", "ending_title": "原声入档", "investigator": "沈荻"}
	var r_ferry := {"case_id": "night_ferry", "case_title": "无人到站", "ending_id": "ending_record", "ending_title": "以记录证言收卷", "investigator": "温予"}
	var ferry_src: Dictionary = Importer.from_path("res://cases/night_ferry.json").story
	for sc: Dictionary in ferry_src.scenes:
		if sc.id == "ending_record":
			r_ferry.ending_title = sc.ending
	expect(Followup.build([r_zero, r_ferry]).ok, "valid core pair passes followup")
	var r_bell := {"case_id": "thirteenth_bell", "case_title": "第十三声钟", "ending_id": "end", "ending_title": "结案", "investigator": "温予"}
	expect(not Followup.build([r_zero, r_bell]).ok, "thirteenth_bell excluded from followup_case")
	var r_fallen := {"case_id": "night_ferry", "case_title": ferry_src.title, "ending_id": "__fallen", "ending_title": "力竭倒下", "investigator": "温予"}
	expect(not Followup.build([r_zero, r_fallen]).ok, "__fallen excluded from followup_case")
	var r_lost := {"case_id": "night_ferry", "case_title": ferry_src.title, "ending_id": "__lost", "ending_title": "理智崩塌", "investigator": "温予"}
	expect(not Followup.build([r_zero, r_lost]).ok, "__lost excluded from followup_case")


func _test_ext_skills_attrs_and_sanity_pow() -> void:
	expect(Session.EXT_SKILLS.size() >= 35, "at least 35 extended CoC 7e skills defined")
	expect(Session.ATTR_NAMES.size() == 8, "all 8 CoC 7e attributes defined")
	var story := {
		"id": "ext_skills_test", "title": "技能测试", "entry": "s0", "starting_sanity": 90,
		"scenes": [
			{"id": "s0", "title": "s0", "text": "t", "choices": [{"label": "end", "to": "end"}]},
			{"id": "end", "title": "end", "text": "t", "ending": "结束", "choices": []},
		],
	}
	var inv_no_agl := {
		"name": "陆微",
		"attributes": {"str": 60, "con": 55, "siz": 65, "dex": 75, "app": 50, "int": 80, "pow": 72, "edu": 70},
		"skills": {"observe": 64, "reason": 58, "resolve": 44, "fight": 52},
		"skills_ext": {"spot_hidden": 78, "cthulhu_mythos": 14},
	}
	var s := Session.new()
	s.start(story, inv_no_agl, 10)
	for k: String in Session.EXT_SKILLS:
		expect(s.skill_label(k) != k and not s.skill_label(k).is_empty(), "ext skill has Chinese label: " + k)
		expect(s.skill_value(k) >= 0, "ext skill value valid: " + k)
	for k: String in Session.ATTR_NAMES:
		expect(s.skill_label(k) != k and s.skill_value(k) == int(inv_no_agl.attributes[k]), "attribute lookup matches: " + k)
	expect(s.skill_value("spot_hidden") == 78, "skills_ext overrides fallback skill")
	expect(s.skill_value("listen") == 64, "extended skill falls back to core skills.observe")
	expect(s.skill_value("library_use") == 58, "extended skill falls back to core skills.reason")
	expect(s.skill_value("psychology") == 44, "extended skill falls back to core skills.resolve")
	expect(s.skill_value("brawl") == 52, "extended skill falls back to core skills.fight")
	expect(s.skill_value("cthulhu_mythos") == 14, "cthulhu_mythos reads skills_ext directly")
	expect(s.skill_value("dodge") == 37, "dodge uses floor(DEX/2) when agility omitted from skills")
	var base_only := Session.new()
	base_only.start(story, {"name": "白纸", "attributes": {"dex": 50}, "skills": {}}, 10)
	expect(base_only.skill_value("cthulhu_mythos") == 0, "cthulhu_mythos defaults to 0 with no fallback")
	expect(base_only.skill_value("occult") == 5, "without explicit skills, fallback resolves to CoC base value 5")
	expect(s.max_sanity() == 85, "max_sanity equals 99 - cthulhu_mythos")
	expect(s.sanity == 72, "starting sanity follows attributes.pow when san omitted")

	var s_explicit := Session.new()
	s_explicit.start(story, {"name": "明理", "san": 88, "attributes": {"pow": 70}, "skills": {"resolve": 50}, "skills_ext": {"cthulhu_mythos": 14}}, 10)
	expect(s_explicit.sanity == 85, "explicit san caps against max_sanity (99 - mythos)")
	var s_low := Session.new()
	s_low.start(story, {"name": "怯懦", "skills": {"resolve": 8}}, 10)
	expect(s_low.sanity == 15, "low resolve clamps starting sanity up to 15 on normal stories")


func _test_consumed_actions_and_anti_deadlock() -> void:
	var story := {
		"id": "consumed_test", "title": "消耗行动", "entry": "hub", "pack_slots": 2,
		"contacts": [{"id": "c1", "name": "证人"}],
		"equipment": [{"id": "med", "name": "药", "heal": 2, "charges": 2}],
		"deductions": [{"id": "d1", "title": "推论", "requires_all": ["A"], "clue": "B", "text": "B"}],
		"scenes": [
			{"id": "hub", "title": "大厅", "text": "大厅", "clue": "A", "damage": [2, 2], "choices": [
				{"label": "一次检查", "to": "hub", "check": {"skill": "observe", "difficulty": "regular", "pushable": false, "fail": "hub"}},
				{"label": "拿药", "to": "hub", "take": "med"},
				{"label": "手持药", "to": "hub", "wear": "med"},
				{"label": "推论", "to": "hub", "deduce": "d1"},
				{"label": "信任", "to": "hub", "trust": {"c1": 5}},
				{"label": "治疗", "to": "hub", "treat": true},
				{"label": "一次性移动", "to": "side", "once": true},
				{"label": "可重复检查", "to": "hub", "repeatable": true, "check": {"skill": "observe", "difficulty": "regular", "pushable": false, "fail": "hub"}},
				{"label": "纯移动", "to": "side"},
			]},
			{"id": "side", "title": "侧室", "text": "侧", "choices": [
				{"label": "回厅", "to": "hub"},
				{"label": "结局", "to": "end"},
			]},
			{"id": "end", "title": "终", "text": "终", "ending": "完", "choices": []},
		],
	}
	var s := Session.new()
	s.start(story, _base_investigator(), 3)
	expect(s.choose(0) and s.is_consumed("hub", 0) and not s.choose(0), "non-repeatable check consumed and blocked")
	expect(s.choose(1) and s.is_consumed("hub", 1) and not s.choose(1), "take choice consumed")
	expect(s.choose(2) and not s.is_consumed("hub", 2), "wear choice stays unconsumed")
	expect(s.choose(3) and s.is_consumed("hub", 3) and not s.choose(3), "deduce choice consumed")
	expect(s.choose(4) and s.is_consumed("hub", 4) and not s.choose(4), "trust choice consumed")
	expect(s.choose(5) and s.is_consumed("hub", 5) and not s.choose(5), "treat choice consumed")
	expect(s.choose(6) and s.scene_id == "side" and s.is_consumed("hub", 6), "once choice consumed")
	expect(s.choose(0) and s.scene_id == "hub" and not s.choose(6), "consumed once choice blocked on return")
	expect(s.choose(7) and not s.is_consumed("hub", 7) and s.choose(7), "repeatable check stays unconsumed")
	expect(s.choose(8) and not s.is_consumed("hub", 8) and s.scene_id == "side", "pure navigation stays unconsumed")
	expect(s.choose(0) and s.scene_id == "hub", "return to hub for visible_choices check")
	var vis := s.visible_choices()
	expect(vis.size() == 9 and vis[0].consumed == true and vis[7].consumed == false, "visible_choices reports consumed state accurately")

	# Anti-deadlock resets consumed actions when all available actions in a non-ending scene are consumed
	var dl_story := {
		"id": "deadlock_test", "title": "防死锁", "entry": "a",
		"scenes": [
			{"id": "a", "title": "a", "text": "a", "choices": [
				{"label": "一次甲", "to": "a", "once": true},
				{"label": "一次乙", "to": "a", "once": true},
			]},
		],
	}
	var dl := Session.new()
	dl.start(dl_story, _base_investigator(), 1)
	expect(dl.choose(0) and dl.choose(1), "both once actions execute")
	var dl_vis := dl.visible_choices()
	expect(not dl_vis[0].consumed and not dl_vis[1].consumed and dl.choose(0), "anti-deadlock un-consumes scene when all available choices spent")

	# v1 replay ignores consumed state so old saves stay compatible
	var v1_snap := {
		"version": 1, "story_id": "consumed_test", "scene_id": "hub",
		"investigator": _base_investigator(), "seed": "3", "choices": [4, 4],
	}
	var v1 := Session.new()
	expect(v1.restore(story, v1_snap) and v1.history.size() == 2 and v1.trust.c1 == 5, "v1 snapshot bypasses consumed block for legacy replay")


func _test_clock_timeline_routes_and_recap() -> void:
	var story := {
		"id": "clock_test", "title": "钟表与时间线", "entry": "start",
		"clock_start": "23:45", "default_minutes": 10,
		"chapter_recaps": {"c1": "第一章核心脉络：钟声与暗道。"},
		"timeline": [
			{"at": "00:05", "title": "午夜钟声", "text": "塔楼钟鸣", "clue": "午夜线索", "sanity": -2},
		],
		"scenes": [
			{"id": "start", "chapter": "c1", "title": "起点", "text": "基础描述",
				"time_text": [{"before": "00:00", "text": "午夜尚未来临。"}, {"after": "00:00", "text": "已过零点。"}],
				"choices": [
					{"label": "默认耗时停留", "to": "start"},
					{"label": "零点前封锁", "after": "00:00", "to": "after_room"},
					{"label": "按时段分流", "minutes": 10, "to": "day_room", "time_routes": [
						{"before": "00:00", "to": "early_room"},
						{"after": "00:00", "to": "late_room"},
					]},
				],
			},
			{"id": "after_room", "chapter": "c1", "title": "零点后", "text": "后", "choices": [{"label": "回", "to": "start"}]},
			{"id": "early_room", "chapter": "c1", "title": "早", "text": "早", "choices": [{"label": "回", "to": "start"}]},
			{"id": "late_room", "chapter": "c1", "title": "晚", "text": "晚", "choices": [{"label": "终", "to": "end"}]},
			{"id": "day_room", "chapter": "c1", "title": "常", "text": "常", "choices": [{"label": "终", "to": "end"}]},
			{"id": "end", "chapter": "c1", "title": "终", "text": "终", "ending": "完", "choices": []},
		],
	}
	expect(Importer.validate(story).ok, "clock/timeline/recap story validates")
	var s := Session.new()
	s.start(story, _base_investigator({"san": 80}), 11)
	expect(s.clock_enabled() and s.clock_text() == "23:45" and s.clock_minutes() == 23 * 60 + 45, "clock starts at 23:45")
	expect(s.current().text.contains("午夜尚未来临") and not s.current().text.contains("已过零点"), "time_text matches before midnight")
	expect(not s.available(s.current().choices[1]), "after 00:00 choice locked at 23:45")
	expect(s.choose(0) and s.clock_text() == "23:55" and s.history.back().clock == "23:55", "default_minutes advances clock to 23:55")
	expect(s.choose(2) and s.scene_id == "early_room" and s.clock_text() == "00:05", "time_routes checks pre-action clock and wraps past midnight to 00:05")
	expect(s.clues.has("午夜线索") and s.sanity == 78 and s.timeline_log.size() == 1, "timeline fires at 00:05 with clue and sanity change")
	var new_tl := s.take_new_timeline_events()
	expect(new_tl.size() == 1 and new_tl[0].title == "午夜钟声" and s.take_new_timeline_events().is_empty(), "take_new_timeline_events returns once and drains")
	expect(s.choose(0) and s.scene_id == "start" and s.current().text.contains("已过零点"), "time_text reflects post-midnight time")
	expect(s.available(s.current().choices[1]) and s.choose(2) and s.scene_id == "late_room", "after unlocked and time_routes routes to late_room after 00:00")
	var rc := s.recap()
	expect(rc.chapter == "c1" and rc.authored == "第一章核心脉络：钟声与暗道。" and rc.recent.size() <= 6 and rc.recent[0].begins_with("[00:05]"),
		"recap returns chapter, authored summary, and stamped milestones")
	var re := Session.new()
	expect(re.restore(story, JSON.parse_string(JSON.stringify(s.serialize()))) and re.clock_text() == s.clock_text() and re.recap() == s.recap() and re.timeline_log == s.timeline_log,
		"clock, timeline, and recap serialize and replay identically")


func _test_loadout_tools_weapons_and_alternatives() -> void:
	var story := {
		"id": "loadout_tools_test", "title": "装备工具与多技能", "entry": "prep",
		"loadout": true, "pack_slots": 5, "starting_sanity": 90,
		"equipment": [
			{"id": "knife", "name": "猎刀", "slot": "weapon", "skill": "brawl", "damage": "1d4", "impale": true, "fight_bonus": 25},
			{"id": "pistol", "name": "左轮", "slot": "weapon", "skill": "firearms", "damage": "1d10"},
			{"id": "coat", "name": "防弹衣", "slot": "armor", "guard": 3},
			{"id": "lens", "name": "放大镜", "slot": "tool", "skill_tags": ["spot_hidden"], "minutes_saved": 2},
			{"id": "med", "name": "急救包", "slot": "medical", "heal": 3, "charges": 2},
		],
		"scenes": [
			{"id": "prep", "title": "准备室", "text": "整装", "damage": [2, 2], "choices": [
				{"label": "拿刀", "to": "prep", "take": "knife"},
				{"label": "拿枪", "to": "prep", "take": "pistol"},
				{"label": "拿甲", "to": "prep", "take": "coat"},
				{"label": "拿镜", "to": "prep", "take": "lens"},
				{"label": "拿药", "to": "prep", "take": "med"},
				{"label": "勘查现场", "to": "normal_end", "minutes": 3, "repeatable": true, "check": {
					"skill": "spot_hidden", "difficulty": "regular", "fail": "fail_end",
					"great": {"to": "great_end", "clue": "隐藏笔迹", "text": "放大镜下显出隐藏笔迹。"},
					"alternatives": [
						{"skill": "library_use", "difficulty": "hard", "to": "alt_end", "fail": "fail_end", "minutes": 5, "label": "查档案"},
					],
				}},
				{"label": "自动替代判定", "to": "normal_end", "repeatable": true, "check": {
					"skill": "observe", "difficulty": "regular", "fail": "fail_end",
				}},
			]},
			{"id": "normal_end", "title": "常", "text": "常", "ending": "普通", "choices": []},
			{"id": "great_end", "title": "佳", "text": "佳", "ending": "极佳", "choices": []},
			{"id": "alt_end", "title": "档", "text": "档", "ending": "档案", "choices": []},
			{"id": "fail_end", "title": "败", "text": "败", "ending": "失败", "choices": []},
		],
	}
	expect(Importer.validate(story).ok, "loadout/tools/alternatives story validates")
	var inv := _base_investigator({"inventory": [], "san": 80, "luck": 90, "skills_ext": {"spot_hidden": 70, "library_use": 80, "brawl": 55, "firearms": 65, "listen": 50, "track": 75}})
	var s := Session.new()
	s.start(story, inv, 12)
	for i in 5:
		expect(s.choose(i), "take equipment item %d" % i)
	expect(s.loadout_enabled() and s.hp == 8, "loadout enabled and took initial 2 damage")
	# Equip knife, coat, and use med via negative loadout action codes
	var equip_actions := s.loadout_actions()
	var knife_code := -1
	var coat_code := -1
	var med_code := -1
	for act: Dictionary in equip_actions:
		if act.get("_kind") == "equip_weapon" and act.get("_id") == "knife":
			knife_code = int(act.code)
		elif act.get("_kind") == "equip_armor" and act.get("_id") == "coat":
			coat_code = int(act.code)
		elif act.get("_kind") == "heal" and act.get("_id") == "med":
			med_code = int(act.code)
	expect(knife_code >= 0 and coat_code >= 0 and med_code >= 0, "loadout_actions lists weapon, armor, and medical actions")
	expect(s.apply_loadout_action(knife_code) and s.apply_loadout_action(coat_code) and s.apply_loadout_action(med_code), "apply_loadout_action executes")
	var ld := s.loadout()
	expect(ld.weapon.id == "knife" and ld.armor.id == "coat" and s.hp == 10, "loadout tracks separate weapon/armor slots and medical heal")
	expect(s.serialize().choices.has(-100 - knife_code) and s.serialize().choices.has(-100 - med_code), "loadout actions logged as -100 - code")

	# Weapon damage-only rule: fight_bonus must NOT boost hit threshold in loadout:true cases
	expect(s.check_threshold({"skill": "brawl", "difficulty": "regular"}) == 55, "loadout:true ignores weapon fight_bonus on hit threshold")
	var legacy_story := {
		"id": "legacy_weapon", "title": "旧版", "entry": "s",
		"equipment": [{"id": "bat", "name": "棍", "fight_bonus": 20}],
		"scenes": [{"id": "s", "title": "s", "text": "s", "choices": [{"label": "拿", "to": "s", "equip": "bat"}, {"label": "终", "to": "e"}],
		}, {"id": "e", "title": "e", "text": "e", "ending": "e", "choices": []}],
	}
	var leg := Session.new()
	leg.start(legacy_story, _base_investigator({"skills": {"observe": 50, "reason": 50, "resolve": 50, "fight": 40, "agility": 50}}), 1)
	leg.choose(0)
	expect(leg.check_threshold({"skill": "fight", "difficulty": "regular"}) == 60, "legacy story without loadout:true retains fight_bonus")

	# Tool quality-only rule: lens in pack matches skill_tags, does NOT boost threshold, upgrades quality, saves minutes, triggers great
	var tools := s.matching_tools("spot_hidden")
	expect(tools.size() == 1 and tools[0].id == "lens", "matching_tools detects tool held in pack")
	expect(s.check_threshold({"skill": "spot_hidden", "difficulty": "regular"}) == 70, "tool does not boost hit threshold")

	# Find a seed where spot_hidden rolls regular success (36..70) to prove tool upgrade regular -> hard -> triggers great
	var reg_seed := 0
	for sv in range(1, 200):
		var probe := Session.new()
		probe.start(story, inv, sv)
		probe.choose(3) # take lens
		if probe.choose(5, 0) and probe.last_result.get("level", "") == "regular":
			reg_seed = sv
			break
	expect(reg_seed > 0, "found seed producing regular success on spot_hidden")
	var ts := Session.new()
	ts.start(story, inv, reg_seed)
	ts.choose(3) # take lens in pack
	expect(ts.choose(5, 0), "tool-assisted check runs")
	expect(ts.last_result.level == "regular" and ts.last_result.quality == "hard", "matching tool upgrades quality from regular to hard")
	expect(ts.elapsed_minutes == 1 and ts.last_result.minutes_saved == 2, "matching tool subtracts minutes_saved from action duration")
	expect(ts.last_result.get("great", false) == true and ts.scene_id == "great_end" and ts.clues.has("隐藏笔迹"), "upgraded quality >= hard triggers great destination and clue")
	expect(ts.current().text.contains("放大镜下显出隐藏笔迹。"), "great.text appended to scene text")
	var ts_re := Session.new()
	expect(ts_re.restore(story, JSON.parse_string(JSON.stringify(ts.serialize()))) and ts_re.scene_id == "great_end" and ts_re.last_result == ts.last_result and ts_re.current().text == ts.current().text,
		"tool + great outcome replays cleanly")

	# Auto alternatives filter out same-value skills (observe=50 == listen=50, keeps spot_hidden=70 & track=75)
	var auto_opts := s.check_options(s.current().choices[6])
	var auto_skills: Array[String] = []
	for opt: Dictionary in auto_opts:
		auto_skills.append(str(opt.skill))
	expect(not auto_skills.has("listen") and auto_skills.has("spot_hidden") and auto_skills.has("track"), "AUTO_ALTERNATIVES skips skills matching primary value")

	# Authored alternatives + choose(index, slot > 0) + replay index + 1000 * slot
	var alt_opts := s.check_options(s.current().choices[5])
	expect(alt_opts.size() == 2 and alt_opts[1].skill == "library_use" and alt_opts[1].chance == 40, "authored alternative builds slot 1 with hard difficulty")
	var slot_seed := 0
	for sv in range(1, 200):
		var p2 := Session.new()
		p2.start(story, inv, sv)
		if p2.choose(5, 1) and p2.last_result.get("level", "") == "regular":
			slot_seed = sv
			break
	expect(slot_seed > 0, "found seed where alt slot 1 succeeds with regular level")
	var sa := Session.new()
	sa.start(story, inv, slot_seed)
	expect(sa.choose(5, 1) and sa.scene_id == "alt_end" and sa.elapsed_minutes == 5 and sa.serialize().choices == [5 + 1000 * 1],
		"choose(index, slot) uses alternative target/minutes and logs index + 1000 * slot")
	var sa_re := Session.new()
	expect(sa_re.restore(story, sa.serialize()) and sa_re.scene_id == "alt_end" and sa_re.elapsed_minutes == 5, "slot > 0 replays deterministically")
	var ld_re := Session.new()
	expect(ld_re.restore(story, JSON.parse_string(JSON.stringify(s.serialize()))) and ld_re.loadout() == s.loadout() and ld_re.hp == s.hp,
		"loadout actions (-100 - code) replay deterministically")


func _test_opposed_combat_engine() -> void:
	expect(Combat.infer_weapon_damage({}) == "1d3", "unarmed damage defaults to 1d3")
	expect(Combat.infer_weapon_damage({"fight_bonus": 10}) == "1d4", "fight_bonus<=10 infers 1d4")
	expect(Combat.infer_weapon_damage({"fight_bonus": 20}) == "1d6", "fight_bonus<=20 infers 1d6")
	expect(Combat.infer_weapon_damage({"fight_bonus": 25}) == "1d8", "fight_bonus>20 infers 1d8")
	expect(Combat.damage_bonus_expr({"attributes": {"str": 90, "siz": 80}}) == "1d6", "high STR+SIZ gives 1d6 DB")

	var story := {
		"id": "combat_test", "title": "战局", "entry": "prep", "loadout": true, "pack_slots": 2,
		"equipment": [
			{"id": "spear", "name": "鱼叉", "slot": "weapon", "skill": "brawl", "damage": "1d6", "impale": true, "fight_bonus": 30},
			{"id": "gun", "name": "霰弹枪", "slot": "weapon", "skill": "firearms", "damage": "2d6"},
			{"id": "med", "name": "止血带", "slot": "medical", "heal": 3, "charges": 1},
		],
		"scenes": [
			{"id": "prep", "title": "甲板", "text": "遇敌", "choices": [
				{"label": "拿鱼叉", "to": "prep", "take": "spear"},
				{"label": "拿枪", "to": "prep", "take": "gun"},
				{"label": "拿药", "to": "prep", "take": "med"},
				{"label": "开战", "to": "win_sc", "combat": {
					"enemy": {"name": "水鬼", "hp": 6, "brawl": 55, "dodge": 25, "damage": "1d4", "armor": 0},
					"win": "win_sc", "lose": "lose_sc", "flee": "flee_sc", "flee_skills": ["dodge", "stealth"],
				}},
				{"label": "强敌", "to": "win_sc", "combat": {
					"enemy": {"name": "巨怪", "hp": 30, "brawl": 95, "dodge": 80, "damage": "1d3+4", "armor": 0},
					"win": "win_sc", "lose": "lose_sc", "flee": "flee_sc",
				}},
			]},
			{"id": "win_sc", "title": "胜", "text": "胜", "ending": "击退", "choices": []},
			{"id": "lose_sc", "title": "败", "text": "败", "ending": "倒下", "choices": []},
			{"id": "flee_sc", "title": "逃", "text": "逃", "ending": "撤离", "choices": []},
		],
	}
	expect(Importer.validate(story).ok, "combat story validates")
	var inv := _base_investigator({
		"hp": 12,
		"attributes": {"str": 85, "siz": 80, "con": 20, "dex": 70, "pow": 60},
		"skills": {"observe": 50, "reason": 50, "resolve": 60, "fight": 40, "agility": 60},
		"skills_ext": {"brawl": 75, "firearms": 85, "dodge": 80, "stealth": 70},
	})
	# Win path + impale extreme check + firearms skill usage
	var win_seed := 0
	var flee_seed := 0
	var lose_mw_seed := 0
	for sv in range(1, 200):
		if win_seed == 0:
			var w := Session.new()
			w.start(story, inv, sv)
			w.choose(0)
			w.apply_loadout_action(0)
			w.choose(3)
			expect(w.in_combat(), "combat enters active state")
			for step_i in 10:
				if not w.in_combat():
					break
				w.apply_combat_action(0)
			if w.scene_id == "win_sc":
				win_seed = sv
		if flee_seed == 0:
			var f := Session.new()
			f.start(story, inv, sv)
			f.choose(3)
			if f.apply_combat_action(10) and f.scene_id == "flee_sc":
				flee_seed = sv
		if lose_mw_seed == 0:
			var l := Session.new()
			l.start(story, inv, sv)
			l.choose(4)
			l.apply_combat_action(1) # dodge against brawl 95; if hit 5..7 damage >= floor(12/2)=6 and con 20 fails -> Major Wound unconscious
			if not l.in_combat() and l.scene_id == "lose_sc" and l.hp > 0:
				lose_mw_seed = sv
		if win_seed > 0 and flee_seed > 0 and lose_mw_seed > 0:
			break
	expect(win_seed > 0 and flee_seed > 0 and lose_mw_seed > 0, "observed combat win, flee, and Major Wound CON lose")

	var ws := Session.new()
	ws.start(story, inv, win_seed)
	ws.choose(0)
	ws.apply_loadout_action(0)
	ws.choose(3)
	var acts := ws.combat_actions()
	expect(int(acts[0].chance) == 75 and int(acts[1].chance) == 80, "combat attack uses weapon brawl without fight_bonus and dodge uses dodge")
	for step_i in 10:
		if not ws.in_combat():
			break
		ws.apply_combat_action(0)
	expect(ws.scene_id == "win_sc" and ws.serialize().choices.has(-200), "combat win clears combat and logs -200 action")
	var ws_re := Session.new()
	expect(ws_re.restore(story, JSON.parse_string(JSON.stringify(ws.serialize()))) and ws_re.scene_id == "win_sc" and ws_re.history == ws.history,
		"combat win replays deterministically")

	var mw := Session.new()
	mw.start(story, inv, lose_mw_seed)
	mw.choose(4)
	mw.apply_combat_action(1)
	expect(mw.scene_id == "lose_sc" and mw.hp > 0 and not mw.last_wound.is_empty() and mw.history.back().has("damage"),
		"Major Wound CON fail transitions to lose_sc while hp > 0 and preserves last_wound in history")

	# Direct impale unit check: extreme hit with 1d6 impale + 1d6 DB >= 6 (max weapon) + 1 (extra roll) + 6 (max DB) = 13..18
	var test_rng := RandomNumberGenerator.new()
	test_rng.seed = 9
	var imp_dmg := Combat._player_damage({"damage": "1d6", "impale": true}, "brawl", "extreme", inv, test_rng)
	expect(imp_dmg >= 13 and imp_dmg <= 18, "extreme impale deals max weapon + extra roll + max DB")
	var gun_dmg := Combat._player_damage({"damage": "1d6"}, "firearms", "regular", inv, test_rng)
	expect(gun_dmg >= 1 and gun_dmg <= 6, "firearms does not add melee damage bonus")


func _test_phase2_import_validations() -> void:
	var ws_end := {"id": "ws_end", "title": "t", "entry": "e", "scenes": [{"id": "e", "title": "e", "text": "t", "ending": "   ", "choices": []}]}
	expect(not Importer.validate(ws_end).ok, "whitespace-only ending rejected")

	var bad_insp := {"id": "bad_insp", "title": "t", "entry": "a", "scenes": [
		{"id": "a", "title": "a", "text": "t", "inspection": {"prompt": "看", "hotspots": []}, "choices": [{"label": "end", "to": "e"}]},
		{"id": "e", "title": "e", "text": "t", "ending": "e", "choices": []},
	]}
	expect(not Importer.validate(bad_insp).ok, "SceneInspection errors fail Importer.validate")

	for built_id: String in ["zero_echo", "thirteenth_bell", "keeper_practice"]:
		var spoof := {"id": built_id, "title": "t", "entry": "e", "scenes": [{"id": "e", "title": "e", "text": "t", "ending": "e", "choices": []}]}
		expect(not Importer.validate(spoof).ok, "external story cannot spoof built-in id: " + built_id)
	expect(Importer.from_path("res://cases/zero_echo.json").ok, "bundled cases pass reserved id check via from_path")

	var ch_ext := Importer.character_from_text('{"name":"唐宁","occupation":"记者","san":72,"luck":65,"mp":12,"attributes":{"str":55,"pow":72},"skills":{"observe":60,"reason":60,"resolve":60},"skills_ext":{"spot_hidden":75}}')
	expect(ch_ext.ok and ch_ext.character.occupation == "记者" and ch_ext.character.san == 72 and ch_ext.character.mp == 12 and ch_ext.character.skills_ext.spot_hidden == 75,
		"character import validates and preserves occupation, san, mp, attributes, skills_ext")
	expect(not Importer.character_from_text('{"name":"x","san":0}').ok, "san 0 rejected")
	expect(not Importer.character_from_text('{"name":"x","mp":100}').ok, "mp 100 rejected")
	expect(not Importer.character_from_text('{"name":"x","skills_ext":{"not_a_skill":50}}').ok, "unknown skills_ext key rejected")

	var bad_dmg := {"id": "bd", "title": "t", "entry": "e", "equipment": [{"id": "w", "name": "刀", "damage": "abc"}], "scenes": [{"id": "e", "title": "e", "text": "t", "ending": "e", "choices": []}]}
	expect(not Importer.validate(bad_dmg).ok, "invalid weapon damage dice rejected")
	var bad_wskill := {"id": "bws", "title": "t", "entry": "e", "equipment": [{"id": "w", "name": "刀", "skill": "spot_hidden"}], "scenes": [{"id": "e", "title": "e", "text": "t", "ending": "e", "choices": []}]}
	expect(not Importer.validate(bad_wskill).ok, "non-combat weapon skill rejected")
	var bad_tags := {"id": "bt", "title": "t", "entry": "e", "equipment": [{"id": "t", "name": "镜", "skill_tags": ["bad_skill"]}], "scenes": [{"id": "e", "title": "e", "text": "t", "ending": "e", "choices": []}]}
	expect(not Importer.validate(bad_tags).ok, "invalid skill_tags rejected")
	var bad_great := {"id": "bg", "title": "t", "entry": "a", "scenes": [
		{"id": "a", "title": "a", "text": "t", "choices": [{"label": "c", "to": "e", "check": {"skill": "spot_hidden", "difficulty": "regular", "fail": "e", "great": {"to": "missing"}}}]},
		{"id": "e", "title": "e", "text": "t", "ending": "e", "choices": []},
	]}
	expect(not Importer.validate(bad_great).ok, "dangling great.to rejected")


func _initialize() -> void:
	_test_roll_levels_and_sanity_threshold()
	_test_luck_and_rng_preservation()
	_test_pending_luck_push_and_serialization()
	_test_madness_and_defeat_and_evaluation()
	_test_import_and_followup_exclusions()
	_test_ext_skills_attrs_and_sanity_pow()
	_test_consumed_actions_and_anti_deadlock()
	_test_clock_timeline_routes_and_recap()
	_test_loadout_tools_weapons_and_alternatives()
	_test_opposed_combat_engine()
	_test_phase2_import_validations()
	for failure: String in failures:
		printerr("FAIL: ", failure)
	print("Rules v3: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
