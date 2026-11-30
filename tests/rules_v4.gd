extends SceneTree

const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")
const Occupations = preload("res://scripts/occupations.gd")
const Catalog = preload("res://scripts/item_catalog.gd")
const Store = preload("res://scripts/save_store.gd")

var checks := 0
var failures: Array[String] = []


func expect(condition: bool, text: String) -> void:
	checks += 1
	if not condition:
		failures.append(text)


func _base_investigator(extra: Dictionary = {}) -> Dictionary:
	var base := {
		"name": "沈澜",
		"role": "档案员",
		"bio": "擅长核对旧港档案与潮汐时刻表。",
		"hp": 12,
		"san": 75,
		"luck": 65,
		"skills": {
			"observe": 60,
			"reason": 65,
			"resolve": 55,
			"fight": 50,
			"agility": 55,
		},
	}
	for k: String in extra:
		base[k] = extra[k]
	return base


func _test_timed_tasks_and_expiry() -> void:
	var story := {
		"id": "v4_timed_test",
		"title": "钟楼限时案",
		"entry": "lobby",
		"clock_start": "23:30",
		"default_minutes": 10,
		"time_limit": 20,
		"timed_tasks": [
			{
				"id": "dawn_seal",
				"title": "子夜潮门封锁",
				"deadline": "00:10",
				"expire_scene": "timeout_end",
				"warn_minutes": 15,
			},
			{
				"id": "chapel_ritual",
				"title": "礼拜堂熄烛",
				"start_scene": "chapel",
				"minutes": 25,
				"expire_scene": "timeout_end",
				"warn_minutes": 15,
			},
			{
				"id": "boiler_valve",
				"title": "锅炉泄压",
				"minutes": 20,
				"expire_scene": "timeout_end",
			},
		],
		"timeline": [
			{"at": "23:55", "title": "涨潮警报", "text": "潮位漫过防波堤。", "clue": "潮位纪录"},
		],
		"scenes": [
			{
				"id": "lobby",
				"title": "门厅",
				"place": "旧钟楼",
				"speaker": "守夜人",
				"cg": "bell_tower",
				"text": "[[bgm:night_watch]][[title:旧钟楼门厅]]钟摆发出闷响。",
				"choices": [
					{"label": "前往礼拜堂", "to": "chapel", "minutes": 5},
					{"label": "启动锅炉任务", "to": "boiler", "minutes": 5, "start_task": "boiler_valve"},
					{"label": "等待拖延", "to": "lobby", "minutes": 25},
					{"label": "守候至零点后查看侧门", "to": "good_end", "after": "23:40", "minutes": 5},
					{"label": "抢在截止前封档结束", "to": "good_end", "before": "23:50", "minutes": 5},
				],
			},
			{
				"id": "chapel",
				"title": "礼拜堂",
				"place": "钟楼东翼",
				"speaker": "记录员",
				"text": "祭坛蜡烛正在倒计时。",
				"choices": [
					{"label": "搜寻礼拜堂耗时十步", "to": "chapel", "minutes": 10},
					{"label": "踩点吹熄蜡烛", "to": "lobby", "minutes": 15, "complete_task": "chapel_ritual"},
					{"label": "直接结案", "to": "good_end", "minutes": 5},
				],
			},
			{
				"id": "boiler",
				"title": "锅炉房",
				"place": "钟楼地下",
				"speaker": "轮机手",
				"text": "蒸汽压力表不停跳动。",
				"choices": [
					{"label": "再等一会儿", "to": "boiler", "minutes": 15},
					{"label": "超出时限继续滞留", "to": "boiler", "minutes": 10},
					{"label": "返回门厅", "to": "lobby", "minutes": 5},
				],
			},
			{"id": "timeout_end", "title": "超时失手", "place": "钟楼外", "speaker": "档案记录", "ending": "超时", "tone": "bad", "text": "任务超时。", "choices": []},
			{"id": "good_end", "title": "及时封存", "place": "档案室", "speaker": "档案记录", "ending": "破案", "tone": "good", "text": "赶在危机爆发前完成任务。", "choices": []},
		],
	}
	var val := Importer.validate(story)
	expect(val.ok, "timed_tasks + cg + stage commands story validates: " + str(val.get("error", "")))

	var s := Session.new()
	s.start(story, _base_investigator({"inventory": []}), 7)

	# 1. Boot activation rule: only dawn_seal has neither start_scene nor start_task.
	var at := s.active_tasks()
	expect(at.size() == 1 and str(at[0].id) == "dawn_seal", "only task without start_scene/start_task activates at start")
	expect(int(at[0].remaining) == 40 and str(at[0].deadline_text) == "00:10" and not bool(at[0].warning), "boot task tracks deadline across midnight without premature warning")

	# 2. Entering start_scene activates chapel_ritual.
	expect(s.choose(0), "enter chapel")
	at = s.active_tasks()
	expect(at.size() == 2, "entering start_scene activates second task")
	expect(str(at[1].id) == "chapel_ritual" and int(at[1].remaining) == 25 and not bool(at[1].warning), "start_scene task starts with full minutes")

	# 3. Warning threshold + exact-deadline complete_task succeeds cleanly.
	expect(s.choose(0), "spend 10 minutes in chapel")
	at = s.active_tasks()
	expect(str(at[1].id) == "chapel_ritual" and int(at[1].remaining) == 15 and bool(at[1].warning), "warning flips true at remaining <= warn_minutes (15)")
	expect(s.choose(1), "complete chapel_ritual on exact deadline minute")
	expect(s.scene_id == "lobby", "complete_task on exact deadline enters destination instead of expiring")
	at = s.active_tasks()
	expect(at.size() == 1 and str(at[0].id) == "dawn_seal", "completed task removed from active_tasks")

	# 4. Global time_limit (20) is lifted when authored timed_tasks is present (elapsed is already 30).
	expect(s.elapsed_minutes == 30, "elapsed minutes reached 30 past legacy time_limit")
	expect(s.choose(1), "start_task choice past legacy time_limit remains unlocked; clock=" + s.clock_text())
	at = s.active_tasks()
	expect(at.size() == 2 and str(at[1].id) == "boiler_valve" and int(at[1].remaining) == 20, "start_task activates boiler_valve upon choice execution")
	expect(s.clues.has("潮位纪录"), "timeline + after/before time features continue working")

	# 5. Ending immunity: reaching ending with remaining == 0 on active task does NOT jump to expire_scene.
	var ending_case := Session.new()
	ending_case.start(story, _base_investigator({"inventory": []}), 7)
	expect(ending_case.choose(2), "wait 25m -> elapsed 25")
	expect(ending_case.choose(3), "after 23:40 unlocks choice 3 at 23:55 -> good_end at elapsed 30")
	expect(ending_case.scene_id == "good_end", "reached good_end")
	var end_after := Session.new()
	end_after.start(story, _base_investigator({"inventory": []}), 7)
	expect(end_after.choose(2), "wait 25m")
	expect(not end_after.available(end_after.current().choices[4]), "before 23:50 gate locks expired choice at 23:55")

	# 6. Auto-jump to expire_scene when active task reaches remaining <= 0 in non-ending scene.
	var exp := Session.new()
	exp.start(story, _base_investigator({"inventory": []}), 7)
	expect(exp.choose(1), "start boiler_valve at elapsed 5 -> deadline_elapsed 25")
	expect(exp.choose(0), "wait 15m -> elapsed 20, remaining 5")
	expect(exp.active_tasks().size() == 2, "still active before deadline")
	expect(exp.choose(0), "wait 15m -> elapsed 35, remaining <= 0 triggers expire_scene")
	expect(exp.scene_id == "timeout_end", "expired timed task auto-jumps to expire_scene")

	# 7. Legacy time_limit synthesizes __time_limit and retains lock behavior.
	var legacy := {
		"id": "v4_legacy_limit",
		"title": "旧时限案",
		"entry": "s",
		"time_limit": 20,
		"scenes": [
			{"id": "s", "title": "场", "place": "港", "speaker": "人", "text": "旧规则。", "choices": [
				{"label": "小步", "to": "s", "minutes": 10},
				{"label": "超时行动", "to": "e", "minutes": 15},
			]},
			{"id": "e", "title": "终", "place": "港", "speaker": "人", "ending": "结", "text": "结。", "choices": []},
		],
	}
	var leg := Session.new()
	leg.start(legacy, _base_investigator({"inventory": []}), 3)
	var synth := leg.active_tasks()
	expect(synth.size() == 1 and str(synth[0].id) == "__time_limit" and int(synth[0].remaining) == 20, "legacy time_limit produces synthetic timed task")
	expect(leg.choose(0), "advance 10m within legacy time_limit")
	expect(not leg.choose(1), "legacy time_limit still blocks choices exceeding total limit")
	expect(leg.active_tasks()[0].remaining == 10 and bool(leg.active_tasks()[0].warning), "synthetic task updates remaining and warning")

	# 8. StoryImport rejects invalid timed_tasks & task refs.
	var bad_task := story.duplicate(true)
	bad_task["timed_tasks"] = [{"id": "bad", "title": "坏", "expire_scene": "timeout_end"}]
	expect(not Importer.validate(bad_task).ok, "timed_task without minutes or deadline rejected")
	var bad_ref := story.duplicate(true)
	bad_ref["scenes"][0]["choices"][0]["complete_task"] = "no_such_task"
	expect(not Importer.validate(bad_ref).ok, "unknown complete_task rejected")


func _test_investigated_visibility_and_repeat_choice() -> void:
	var story := {
		"id": "v4_repeat_test",
		"title": "重查档案室",
		"entry": "archive",
		"clock_start": "21:00",
		"default_minutes": 5,
		"pack_slots": 2,
		"contacts": [{"id": "clerk", "name": "书记员"}],
		"deductions": [{"id": "d1", "title": "拼合航线", "text": "航线指向北岬。", "requires_all": ["航图残片", "旧收据"], "clue": "北岬坐标"}],
		"equipment": [{"id": "key", "name": "铜钥匙", "slot": "tool"}],
		"timeline": [
			{"at": "21:15", "title": "钟鸣", "text": "九点一刻。", "clue": "夜间报时"},
		],
		"timed_tasks": [
			{"id": "shift_end", "title": "换班时间", "minutes": 25, "expire_scene": "locked_end"},
		],
		"scenes": [
			{
				"id": "archive",
				"title": "档案室",
				"place": "二楼",
				"speaker": "我",
				"text": "书架与保险柜。",
				"choices": [
					{
						"label": "细看账本",
						"to": "ledger_ok",
						"minutes": 5,
						"repeat_text": "账本页角早已被你记熟，上面并无新的字迹。",
						"check": {"skill": "library_use", "difficulty": "regular", "fail": "ledger_fail", "push_fail": "ledger_push_fail"},
					},
					{
						"label": "拿取铜钥匙",
						"to": "archive",
						"take": "key",
						"minutes": 5,
					},
					{
						"label": "与书记员套话",
						"to": "archive",
						"once": true,
						"trust": {"clerk": 10},
						"minutes": 5,
						"before": "21:20",
					},
					{
						"label": "拼合航线推论",
						"to": "archive",
						"deduce": "d1",
						"minutes": 5,
					},
					{
						"label": "普通前往走廊",
						"to": "hall",
						"minutes": 5,
					},
				],
			},
			{"id": "ledger_ok", "title": "账本内页", "place": "桌前", "speaker": "记录", "clue": "航图残片", "sanity_loss": [2, 2], "damage": [1, 1], "text": "找到残片。", "choices": [{"label": "回档案室", "to": "archive", "minutes": 0}]},
			{"id": "ledger_fail", "title": "账本空页", "place": "桌前", "speaker": "记录", "clue": "旧收据", "sanity_loss": [2, 2], "text": "账本受潮模糊。", "choices": [{"label": "回档案室", "to": "archive", "minutes": 0}]},
			{"id": "ledger_push_fail", "title": "账本撕裂", "place": "桌前", "speaker": "记录", "text": "纸页碎裂。", "choices": [{"label": "回档案室", "to": "archive", "minutes": 0}]},
			{"id": "hall", "title": "走廊", "place": "二楼外", "speaker": "我", "text": "走廊微暗。", "choices": [{"label": "回档案室", "to": "archive", "minutes": 0}]},
			{"id": "locked_end", "title": "锁门", "place": "外廊", "speaker": "记录", "ending": "离开", "tone": "neutral", "text": "换班后档案室上锁。", "choices": []},
		],
	}
	expect(Importer.validate(story).ok, "repeat_test story validates")

	# Seed yielding a failing first roll (pending active, not fumble) so we test going to fail outcome on repeat.
	var inv := _base_investigator({"inventory": [], "skills_ext": {"library_use": 40}})
	var fail_seed := 0
	for sv in range(1, 300):
		var probe := Session.new()
		probe.start(story, inv, sv)
		if probe.choose(0) and probe.pending_options().active:
			fail_seed = sv
			break
	expect(fail_seed > 0, "found seed producing pending failed roll on ledger")

	var s := Session.new()
	s.start(story, inv, fail_seed)
	expect(s.choose(0), "initial check executes")
	expect(s.resolve_pending("accept"), "accept failed roll -> ledger_fail")
	expect(s.scene_id == "ledger_fail" and s.clues.has("旧收据") and s.sanity == 73, "fail destination granted clue and sanity_loss once")
	var san_after_first := s.sanity
	var clue_count_after_first := s.clues.size()
	expect(s.choose(0), "return to archive")

	# 1. visible_choices keeps investigated option in original slot with repeat_hint.
	var vc := s.visible_choices()
	expect(vc.size() == 5 and int(vc[0].index) == 0, "visible_choices keeps investigated item at original position")
	expect(bool(vc[0].investigated) and bool(vc[0].consumed) and bool(vc[0].available), "investigated item carries investigated/consumed/available")
	expect(str(vc[0].repeat_hint).contains("旧收据"), "repeat_hint cites clue gained on that choice outcome")

	# 2. choose(0) refuses, repeat_choice(0) succeeds without rerolling or duplicating rewards/penalties.
	expect(not s.choose(0), "choose() refuses already consumed choice")
	var history_before := s.history.size()
	var elapsed_before := s.elapsed_minutes
	expect(s.repeat_choice(0), "repeat_choice(0) enters last actual outcome")
	expect(s.scene_id == "ledger_fail", "repeat_choice visits actual failed outcome scene instead of success to")
	expect(s.last_result.is_empty(), "repeat_choice obeys CoC no-reroll (last_result stays empty)")
	expect(s.elapsed_minutes == elapsed_before + 5, "repeat_choice still advances clock and timed tasks")
	expect(s.clues.size() == clue_count_after_first and s.sanity == san_after_first, "repeat_choice grants no duplicate clue or sanity loss")
	expect(s.history.size() == history_before + 1, "repeat_choice appends journal step")
	expect(s.last_repeat_text == "账本页角早已被你记熟，上面并无新的字迹。", "last_repeat_text captures custom repeat_text")
	expect(s.current().text.contains("账本页角早已被你记熟，上面并无新的字迹。"), "scene text appends repeat_text")
	expect(s.choose(0), "return to archive again")

	# 3. Repeating a 'take' choice whose repeat_text is omitted uses default repeat_text and does not re-grant item.
	expect(s.choose(1), "take copper key once")
	expect(s.clues.has("夜间报时"), "timeline still triggers at 21:15 during normal play")
	vc = s.visible_choices()
	expect(bool(vc[1].investigated) and bool(vc[1].available), "consumed take option remains visible and repeatable")
	expect(s.repeat_choice(1), "repeat_choice on take choice succeeds")
	expect(s.last_repeat_text == "你又仔细看了一遍，没有新的发现。", "missing repeat_text falls back to default copy")
	expect(s.inventory_summary().size() == 1, "repeat_choice does not duplicate item")

	# 4. Prerequisite gate (`before: "21:20"`) still locks even if unconsumed or consumed once time passes!
	vc = s.visible_choices()
	expect(s.elapsed_minutes >= 20, "clock reached 21:20")
	expect(not bool(vc[2].available) and not s.choose(2) and not s.repeat_choice(2), "expired before condition blocks choice even after repeat_choice system")


func _test_inventory_personal_pack_loadout_and_starting_kit() -> void:
	# 1. StoryImport _character validates inventory/cash/backstory and enriches items via ItemCatalog.
	var char_json := JSON.stringify({
		"name": "陆川",
		"occupation": "私家侦探",
		"role": "私家侦探",
		"bio": "退役警探。",
		"portrait": "detective_lu",
		"hp": 14,
		"san": 70,
		"luck": 60,
		"cash": {"cash": "120元", "assets": "旧公寓"},
		"backstory": "曾在南港分局任职五年。",
		"skills": {"observe": 65, "reason": 55, "resolve": 60, "fight": 70, "agility": 60},
		"skills_ext": {"spot_hidden": 70, "firearms": 75, "brawl": 65},
		"inventory": [
			{"name": "左轮手枪", "qty": 1},
			{"name": "防弹背心"},
			{"name": "手电筒"},
			{"name": "急救包"},
			{"name": "电锯"},
		],
	})
	var parsed := Importer.character_from_text(char_json)
	expect(parsed.ok, "v4 character JSON imports cleanly: " + str(parsed.get("error", "")))
	var ch: Dictionary = parsed.character
	expect(ch.cash is Dictionary and str(ch.backstory).contains("南港"), "cash and backstory preserved on imported character")
	expect(ch.inventory.size() == 5 and str(ch.inventory[0].slot) == "weapon" and str(ch.inventory[0].skill) == "firearms", "ItemCatalog enriches revolver weapon")
	expect(int(ch.inventory[1].guard) == 6 and str(ch.inventory[1].slot) == "armor", "ItemCatalog enriches armor guard")
	expect(ch.inventory[2].skill_tags.has("spot_hidden") and int(ch.inventory[2].minutes_saved) == 5, "ItemCatalog enriches tool tags and minutes_saved")
	expect(int(ch.inventory[3].heal) == 3 and int(ch.inventory[3].charges) == 2 and str(ch.inventory[3].slot) == "medical", "ItemCatalog enriches medical kit")
	expect(bool(ch.inventory[4].get("db", true)) == false, "ItemCatalog preserves db=false for chainsaw")
	var num_cash := Importer.character_from_text(JSON.stringify({
		"name": "钱山", "cash": 180, "skills": {"observe": 50, "reason": 50, "resolve": 50, "fight": 50, "agility": 50},
	}))
	expect(num_cash.ok and int(num_cash.character.cash) == 180, "numeric cash supported on imported character")

	# Reject bad inventory entry.
	var bad_char := Importer.character_from_text(JSON.stringify({
		"name": "坏", "skills": {"observe": 50, "reason": 50, "resolve": 50, "fight": 50, "agility": 50},
		"inventory": [{"name": "手枪", "slot": "magic_wand"}],
	}))
	expect(not bad_char.ok, "invalid inventory slot rejected")

	# 2. All-case loadout enabled + personal pack does NOT consume pack_slots.
	var story := {
		"id": "v4_pack_isolation",
		"title": "货仓对峙",
		"entry": "pier",
		"pack_slots": 1,
		"default_minutes": 10,
		"equipment": [
			{"id": "case_crowbar", "name": "案场撬棍", "slot": "weapon", "damage": "1d6"},
		],
		"scenes": [
			{
				"id": "pier",
				"title": "码头",
				"place": "三号码头",
				"speaker": "我",
				"damage": [4, 4],
				"text": "雾色沉沉。",
				"choices": [
					{"label": "拿取案场撬棍", "to": "pier", "take": "case_crowbar"},
					{"label": "仔细勘察脚印", "to": "pier", "check": {"skill": "spot_hidden", "difficulty": "regular", "fail": "pier"}, "minutes": 10},
					{"label": "迎战码头打手", "combat": {"enemy": {"name": "打手", "hp": 6, "brawl": 40, "dodge": 20, "damage": "1d4", "armor": 0}, "win": "win_end", "lose": "lose_end", "flee": "win_end"}},
				],
			},
			{"id": "win_end", "title": "制伏", "place": "码头", "speaker": "我", "ending": "胜利", "tone": "good", "text": "结束。", "choices": []},
			{"id": "lose_end", "title": "失利", "place": "码头", "speaker": "我", "ending": "败退", "tone": "bad", "text": "倒下。", "choices": []},
		],
	}
	var s := Session.new()
	s.start(story, ch, 19)
	expect(s.loadout_enabled(), "loadout_enabled() true even when story omits loadout:true")
	expect(s.personal_inventory().size() == 5, "personal_inventory holds all 5 character items")
	expect(s.choose(0), "still allowed to take 1 case item when pack_slots=1 regardless of 5 personal items")
	expect(s.inventory_summary().size() == 1, "inventory_summary reflects case pack separately from personal_pack")

	# 3. Personal weapon, armor, medical, tool work via loadout_actions, matching_tools, and CombatEngine.
	var actions := s.loadout_actions()
	var gun_code := -1
	var armor_code := -1
	var med_code := -1
	var saw_code := -1
	for act: Dictionary in actions:
		var lbl := str(act.label)
		if act._kind == "equip_weapon" and lbl.contains("左轮手枪"):
			gun_code = int(act.code)
		elif act._kind == "equip_weapon" and lbl.contains("电锯"):
			saw_code = int(act.code)
		elif act._kind == "equip_armor" and lbl.contains("防弹背心"):
			armor_code = int(act.code)
		elif act._kind == "heal" and lbl.contains("急救包"):
			med_code = int(act.code)
	expect(gun_code >= 0 and armor_code >= 0 and med_code >= 0 and saw_code >= 0, "personal weapon/armor/medical appear in loadout_actions")
	expect(s.apply_loadout_action(gun_code) and s.apply_loadout_action(armor_code), "equip personal revolver and vest")
	expect(s.active_weapon().name == "左轮手枪" and s.armor_guard() == 6, "active_weapon and armor_guard use personal gear")
	expect(s.apply_loadout_action(med_code) and s.hp == 13, "personal medical kit heals HP")
	var tools := s.matching_tools("spot_hidden")
	expect(tools.size() >= 1 and tools[0].name == "手电筒", "personal tool participates in matching_tools")

	# Verify CombatEngine respects active personal weapon & db:false chainsaw.
	expect(s.apply_loadout_action(saw_code), "swap to personal chainsaw (db=false)")
	expect(s.choose(2), "enter combat with personal chainsaw")
	var c_acts := s.combat_actions()
	var found_saw_atk := false
	for ca: Dictionary in c_acts:
		if str(ca.get("label", "")).contains("电锯"):
			found_saw_atk = true
	expect(found_saw_atk, "CombatEngine offers attack with equipped personal weapon")

	# 4. Legacy single-gear story keeps fight_bonus in check_threshold.
	var legacy_gear_story := {
		"id": "v4_legacy_gear",
		"title": "旧单装备案",
		"entry": "r",
		"equipment": [{"id": "bat", "name": "木棒", "fight_bonus": 15}],
		"scenes": [
			{"id": "r", "title": "室", "place": "室", "speaker": "我", "text": "静。", "choices": [{"label": "拿棍", "to": "e", "equip": "bat"}]},
			{"id": "e", "title": "终", "place": "室", "speaker": "我", "ending": "完", "text": "完。", "choices": []},
		],
	}
	var lg := Session.new()
	lg.start(legacy_gear_story, _base_investigator({"inventory": []}), 1)
	lg.choose(0)
	expect(lg.loadout_enabled() and lg.check_threshold({"skill": "fight", "difficulty": "regular"}) == 65, "all cases loadout_enabled() while legacy story retains fight_bonus")

	# 5. Occupations.starting_kit covers named roles + default kit fallback + auto-fill on missing inventory.
	var roles := ["侦探", "私家侦探", "记者", "医生", "教授", "警察", "军官", "神秘学家", "技工", "猎人", "作家", "古董商", "考古学家"]
	for role_name: String in roles:
		var kit := Occupations.starting_kit(role_name)
		expect(not kit.is_empty() and kit.size() >= 3, "starting_kit non-empty for " + role_name)
		expect(kit[0].has("slot") and not str(kit[0].name).is_empty(), "starting_kit enriched via ItemCatalog for " + role_name)
	var fallback_kit := Occupations.starting_kit("")
	var fb_names: Array[String] = []
	for entry: Dictionary in fallback_kit:
		fb_names.append(str(entry.name))
	expect(fb_names == ["手电筒", "笔记本", "打火机", "急救包"], "empty occupation gets universal 4-item kit")
	expect(Occupations.starting_kit("未知流浪艺人").size() == 4, "unmatched occupation gets universal fallback kit")

	var auto_inv := _base_investigator({"occupation": "医生", "role": "医生"})
	auto_inv.erase("inventory")
	var auto_s := Session.new()
	auto_s.start(story, auto_inv, 2)
	expect(auto_s.personal_inventory().size() >= 3, "missing inventory auto-populated from Occupations.starting_kit")


func _test_serialize_restore_v4() -> void:
	var story := {
		"id": "v4_save_test",
		"title": "完整存档校验",
		"entry": "start",
		"clock_start": "20:00",
		"default_minutes": 5,
		"timed_tasks": [
			{"id": "t_open", "title": "主线时限", "minutes": 40, "expire_scene": "exp_end"},
			{"id": "t_done", "title": "先导步骤", "minutes": 30, "expire_scene": "exp_end"},
		],
		"scenes": [
			{
				"id": "start",
				"title": "起点",
				"place": "港",
				"speaker": "我",
				"damage": [2, 2],
				"text": "港口起风。",
				"choices": [
					{"label": "检查信号箱", "to": "box_scene", "once": true, "complete_task": "t_done", "repeat_text": "信号箱已经彻底排查完毕。", "minutes": 10},
					{"label": "收工结束", "to": "exp_end", "minutes": 5},
				],
			},
			{"id": "box_scene", "title": "信号箱", "place": "岸边", "speaker": "我", "clue": "电报底稿", "text": "盒盖微开。", "choices": [{"label": "回起点", "to": "start", "minutes": 5}]},
			{"id": "exp_end", "title": "过期", "place": "岸边", "speaker": "我", "ending": "过期", "text": "过时。", "choices": []},
		],
	}
	var ch := {
		"name": "林彻",
		"occupation": "记者",
		"role": "记者",
		"bio": "老记者。",
		"hp": 10,
		"san": 70,
		"luck": 55,
		"skills": {"observe": 60, "reason": 60, "resolve": 60, "fight": 50, "agility": 55},
		"inventory": [
			{"name": "小刀"},
			{"name": "急救包"},
		],
	}
	var s := Session.new()
	s.start(story, ch, 99)
	# Equip personal knife and use one heal charge.
	var knife_code := -1
	var med_code := -1
	for act: Dictionary in s.loadout_actions():
		if act._kind == "equip_weapon":
			knife_code = int(act.code)
		elif act._kind == "heal":
			med_code = int(act.code)
	expect(s.apply_loadout_action(knife_code) and s.apply_loadout_action(med_code), "equip personal weapon and heal")
	expect(s.choose(0), "investigate box & complete t_done")
	expect(s.choose(0), "return to start")
	expect(s.repeat_choice(0), "repeat investigated box choice")

	var snap := s.serialize()
	expect(int(snap.version) == 2, "SNAPSHOT_VERSION stays 2 for compatibility")
	expect(snap.has("investigated") and snap.has("timed_tasks") and snap.has("personal_pack") and snap.has("last_repeat_text"), "serialize includes v4 additive fields")
	expect(str(snap.last_repeat_text) == "信号箱已经彻底排查完毕。", "snapshot captures last_repeat_text")

	var round_snap: Dictionary = JSON.parse_string(JSON.stringify(snap))
	var d := Session.new()
	expect(d.deserialize(story, round_snap), "deserialize alias restores v4 snapshot via JSON roundtrip")
	expect(d.scene_id == s.scene_id and d.elapsed_minutes == s.elapsed_minutes and d.hp == s.hp, "restored core counters match")
	expect(d.active_weapon().name == "小刀" and d.personal_inventory().size() == 1, "restored equipped personal weapon & remaining heal charges match")
	expect(d.active_tasks().size() == 1 and str(d.active_tasks()[0].id) == "t_open" and int(d.active_tasks()[0].remaining) == s.active_tasks()[0].remaining, "restored timed_tasks active/completed state matches")
	expect(d.last_repeat_text == s.last_repeat_text and d.current().text == s.current().text, "restored last_repeat_text & scene text match")
	expect(d.choose(0), "return from repeated scene after restore")
	expect(bool(d.visible_choices()[0].investigated) and str(d.visible_choices()[0].repeat_hint).contains("电报底稿"), "restored visible_choices retains investigated flag and clue hint")

	# Backward compatibility: snapshot without v4 additive keys still restores identically!
	var v2_only := {
		"version": 2,
		"story_id": snap.story_id,
		"scene_id": snap.scene_id,
		"investigator": snap.investigator,
		"seed": snap.seed,
		"choices": snap.choices,
	}
	var legacy_load := Session.new()
	expect(legacy_load.restore(story, v2_only) and legacy_load.scene_id == s.scene_id and legacy_load.active_tasks().size() == 1, "v2 snapshot without v4 extra keys restores cleanly")


func _test_choice_clues() -> void:
	var story := {
		"id": "v4_choice_clue_test",
		"title": "选项线索检定案",
		"entry": "hall",
		"default_minutes": 5,
		"scenes": [
			{
				"id": "hall",
				"title": "门厅",
				"place": "旧宅",
				"speaker": "我",
				"text": "雨夜旧宅。",
				"choices": [
					{
						"label": "翻看门房登记薄",
						"to": "hall",
						"clue": "夜班值守记录",
						"repeat_text": "值守记录早已抄入笔记。",
						"minutes": 5,
					},
					{
						"label": "凭值守记录推开暗门",
						"to": "end_ok",
						"requires": "夜班值守记录",
						"minutes": 5,
					},
					{
						"label": "撬开铜匣核对封条",
						"to": "hall",
						"clue": "铜匣私印密信",
						"check": {"skill": "locksmith", "difficulty": "regular", "fail": "hall"},
						"minutes": 5,
					},
					{
						"label": "直接离开",
						"to": "end_ok",
						"minutes": 5,
					},
				],
			},
			{"id": "end_ok", "title": "结束", "place": "外廊", "speaker": "我", "ending": "完结", "tone": "good", "text": "调查结束。", "choices": []},
		],
	}
	var val := Importer.validate(story)
	expect(val.ok, "choice.clue + requires validation passes: " + str(val.get("error", "")))

	# Reject empty or non-string choice.clue.
	for bad_val in ["", "   ", 123, null]:
		var bad := story.duplicate(true)
		bad.scenes[0].choices[0]["clue"] = bad_val
		expect(not Importer.validate(bad).ok, "reject invalid choice.clue=" + str(bad_val))

	# Non-check choice.clue grants clue, unlocks requires, marks investigated, repeats cleanly without duplicate.
	var inv := _base_investigator({"inventory": [], "luck": 99, "skills_ext": {"locksmith": 40}})
	var s := Session.new()
	s.start(story, inv, 11)
	expect(not s.available(s.current().choices[1]), "requires locked before choice.clue gained")
	expect(s.evaluation().clue_total == 2, "evaluation().clue_total counts distinct choice.clue items")
	expect(s.choose(0), "non-check choice with clue executes")
	expect(s.clues.has("夜班值守记录") and s.clues.size() == 1, "non-check choice grants choice.clue once")
	expect(s.available(s.current().choices[1]), "choice.clue unlocks dependent requires choice")
	var vc := s.visible_choices()
	expect(bool(vc[0].investigated) and str(vc[0].repeat_hint).contains("夜班值守记录"), "choice.clue appears in repeat_hint")
	expect(not s.choose(0), "choice with clue defaults to consumable")
	expect(s.repeat_choice(0) and s.clues.size() == 1, "repeat_choice does not duplicate choice.clue")
	var rep_reload := Session.new()
	expect(rep_reload.deserialize(story, JSON.parse_string(JSON.stringify(s.serialize()))) and rep_reload.clues == s.clues and str(rep_reload.visible_choices()[0].repeat_hint).contains("夜班值守记录"),
		"choice.clue + repeat_hint survive serialize/deserialize roundtrip")

	# Check choice.clue: fail+accept does NOT grant clue; luck spend & push success DO grant clue.
	var fail_seed := 0
	var push_win_seed := 0
	for sv in range(1, 300):
		var p1 := Session.new()
		p1.start(story, inv, sv)
		if p1.choose(2) and p1.pending_options().active:
			if fail_seed == 0:
				fail_seed = sv
			if p1.resolve_pending("push") and bool(p1.last_result.get("success", false)):
				push_win_seed = sv
				break
	expect(fail_seed > 0 and push_win_seed > 0, "found seeds for pending fail and push success")

	var sf := Session.new()
	sf.start(story, inv, fail_seed)
	expect(sf.choose(2) and sf.resolve_pending("accept"), "check fails and accepts")
	expect(not sf.clues.has("铜匣私印密信"), "failed check does NOT grant choice.clue")
	expect(not str(sf.visible_choices()[2].repeat_hint).contains("铜匣私印密信"), "failed check repeat_hint does NOT list unearned choice.clue")

	var sl := Session.new()
	sl.start(story, inv, fail_seed)
	expect(sl.choose(2) and sl.resolve_pending("luck"), "luck turns failed check to success")
	expect(sl.clues.has("铜匣私印密信") and str(sl.visible_choices()[2].repeat_hint).contains("铜匣私印密信"), "luck success grants choice.clue and updates repeat_hint")

	var sp := Session.new()
	sp.start(story, inv, push_win_seed)
	expect(sp.choose(2) and sp.resolve_pending("push"), "push succeeds on choice.clue check")
	expect(sp.clues.has("铜匣私印密信"), "push success grants choice.clue")


func _initialize() -> void:
	_test_timed_tasks_and_expiry()
	_test_investigated_visibility_and_repeat_choice()
	_test_inventory_personal_pack_loadout_and_starting_kit()
	_test_serialize_restore_v4()
	_test_choice_clues()
	_test_inventory_personal_pack_loadout_and_starting_kit()
	_test_serialize_restore_v4()
	for failure: String in failures:
		printerr("FAIL: ", failure)
	print("Rules v4: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
