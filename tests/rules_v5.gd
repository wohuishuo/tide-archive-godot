extends SceneTree

const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Catalog = preload("res://scripts/item_catalog.gd")
const Bestiary = preload("res://scripts/bestiary.gd")
const Spells = preload("res://scripts/spell_catalog.gd")
const Occupations = preload("res://scripts/occupations.gd")
const Store = preload("res://scripts/save_store.gd")

var checks := 0
var failures: Array[String] = []


func expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)


func _inv(extra: Dictionary = {}) -> Dictionary:
	var base := {
		"name": "陆沉",
		"role": "神秘学家",
		"occupation": "occultist",
		"bio": "专研旧印与潮汐密契的学者。",
		"hp": 14,
		"san": 70,
		"mp": 16,
		"luck": 65,
		"credit_rating": 60,
		"attributes": {"str": 55, "con": 60, "siz": 60, "dex": 65, "app": 55, "int": 80, "pow": 80, "edu": 85},
		"skills": {"observe": 65, "reason": 75, "resolve": 70, "fight": 55, "agility": 60},
		"skills_ext": {
			"spot_hidden": 70,
			"psychology": 80,
			"persuade": 75,
			"occult": 85,
			"brawl": 60,
			"dodge": 55,
			"firearms": 65,
			"credit_rating": 60,
			"archaeology": 55,
			"science": 45,
			"law": 30,
		},
		"inventory": [],
	}
	for k: String in extra:
		base[k] = extra[k]
	return base


func _v5_story() -> Dictionary:
	return {
		"id": "v5_full_rules_case",
		"title": "雾港密契 v5 规则测试",
		"entry": "dock",
		"clock_start": "22:00",
		"default_minutes": 10,
		"pack_slots": 1,
		"contacts": [
			{"id": "harbor_guard", "name": "港务守卫"},
			{"id": "smuggler", "name": "走私船长"},
		],
		"equipment": [
			{"id": "case_lamp", "name": "手电筒", "slot": "tool", "scene_tag": "light"},
		],
		"objectives_checklist": [
			{"id": "obj_ledger", "title": "查明走私账簿", "required_clues": ["港务暗账"]},
			{"id": "obj_vault", "title": "潜入沉窟", "required_clues": ["守卫口供"], "required_scene": "vault"},
			{"id": "obj_bonus", "title": "查清祭司真名", "required_clues": ["黑潮印记"], "optional": true},
		],
		"evacuation_options": [
			{
				"id": "evac_heli",
				"title": "短波呼叫直升机接应",
				"method": "直升机",
				"scene_id": "end_heli",
				"requires_tool_tag": ["radio", "flare"],
				"min_credit": 50,
				"description": "凭高信用调动包机，以无线电与信号弹引导降落。",
			},
			{
				"id": "evac_boat",
				"title": "走私装甲艇强行突围",
				"method": "快艇",
				"scene_id": "end_boat",
				"requires_clue": "港务暗账",
				"description": "借暗账逼迫走私船长开船离港。",
			},
			{
				"id": "evac_seal",
				"title": "旧印封锁暗礁",
				"method": "仪式封印",
				"scene_id": "end_seal",
				"requires_tool_tag": "occult_ward",
				"description": "以旧印或秘术护符封死裂隙。",
			},
		],
		"scenes": [
			{
				"id": "dock",
				"title": "雾夜码头",
				"place": "旧港三号泊位",
				"speaker": "港务守卫",
				"vo": "v5_dock_01",
				"required_tool_tag": "gas_mask",
				"text": "[[vo:v5_dock_01]][[expr:npc_guard:tense]]浓雾笼罩石阶，港务守卫紧攥铁链挡在闸口。",
				"shop": {
					"title": "走私暗仓",
					"max_tier": "black_market",
					"price_mult": 1.0,
					"items": [
						"防毒面具",
						"短波无线电台",
						"高空求救信号弹",
						{"name": "厚重皮夹克", "cost": 30},
						"急救包",
					],
				},
				"bribe": {"contact": "harbor_guard", "cost": 50, "trust": 3, "clue": "守卫口供"},
				"psychology": {
					"speaker": "港务守卫",
					"truth": "他其实刚收了走私船长一笔封口费，不敢报警。",
					"lie_tell": "提到沉窟潮位时他的眼皮剧烈抽动，左手下意识按向账本袋。",
					"difficulty": "regular",
					"clue": "港务暗账",
				},
				"choices": [
					{"label": "戴上防毒面具进入毒雾沉窟", "to": "vault", "requires_tool_tag": "gas_mask"},
					{"label": "现金打点走私船长套出暗记", "to": "dock", "bribe": {"contact": "smuggler", "cost": 100, "trust": 4, "clue": "黑潮印记"}},
					{"label": "与暗礁修格斯交战", "combat": {"enemy": {"monster_id": "shoggoth", "hp": 18}, "win": "vault", "lose": "end_ko", "flee": "dock"}},
					{"label": "迎战深潜者", "combat": {"enemy": {"monster_id": "deep_one", "hp": 12}, "win": "vault", "lose": "end_ko", "flee": "dock"}},
					{"label": "前往普通货栈", "to": "warehouse"},
				],
			},
			{
				"id": "warehouse",
				"title": "旧货栈",
				"place": "北岸",
				"speaker": "走私船长",
				"mood": "tense",
				"sanity_loss": [6, 6],
				"text": "货栈里堆满盐渍木箱。",
				"choices": [
					{"label": "核查货单", "to": "dock", "check": {"skill": "spot_hidden", "difficulty": "regular", "fail": "dock"}},
					{"label": "检验地质样本", "to": "dock", "check": {"skill": "science", "difficulty": "regular", "fail": "dock"}},
					{"label": "返回码头", "to": "dock"},
				],
			},
			{
				"id": "vault",
				"title": "潮汐沉窟",
				"place": "暗礁下层",
				"speaker": "记录员",
				"clue": "守卫口供",
				"text": "幽绿海水漫过祭坛台阶。",
				"choices": [
					{"label": "返回码头", "to": "dock"},
				],
			},
			{"id": "end_heli", "title": "直升机升空", "place": "崖顶", "speaker": "档案记录", "ending": "空中撤离", "tone": "good", "text": "螺旋桨撕开雾幕。", "choices": []},
			{"id": "end_boat", "title": "装甲艇突围", "place": "外海", "speaker": "档案记录", "ending": "海上脱险", "tone": "good", "text": "快艇冲出暗礁。", "choices": []},
			{"id": "end_seal", "title": "旧印封渊", "place": "暗礁祭坛", "speaker": "档案记录", "ending": "仪式封印", "tone": "good", "text": "金光锁死裂隙。", "choices": []},
			{"id": "end_ko", "title": "力竭失陷", "place": "码头", "speaker": "档案记录", "ending": "倒下", "tone": "bad", "text": "你失去了意识。", "choices": []},
		],
	}


func _test_versions_and_validation() -> void:
	expect(Store.VERSION == 1, "SaveStore.VERSION remains 1")
	expect(Session.SNAPSHOT_VERSION == 2, "StorySession.SNAPSHOT_VERSION remains 2")
	expect(Session.EXT_SKILLS.size() == 37, "StorySession.EXT_SKILLS expanded to 37 CoC 7e skills")
	var story := _v5_story()
	var val := Importer.validate(story)
	expect(val.ok, "full v5 story validates cleanly: " + str(val.get("error", "")))

	var bad_mon := story.duplicate(true)
	bad_mon["scenes"][0]["choices"][2]["combat"]["enemy"] = {"monster_id": "nonexistent_beast"}
	expect(not Importer.validate(bad_mon).ok, "unknown monster_id rejected by StoryImport")

	var bad_evac := story.duplicate(true)
	bad_evac["evacuation_options"][0]["scene_id"] = "missing_scene"
	expect(not Importer.validate(bad_evac).ok, "evacuation_options pointing to missing scene rejected")

	var bad_psy := story.duplicate(true)
	bad_psy["scenes"][0]["psychology"] = {"speaker": "谁"}
	expect(not Importer.validate(bad_psy).ok, "psychology without truth or lie_tell rejected")

	var char_res := Importer.character_from_text(JSON.stringify(_inv({"spells": ["elder_sign", "fire_grip"]})))
	expect(char_res.ok, "v5 investigator with 37 skills, credit_rating, spells imports cleanly: " + str(char_res.get("error", "")))
	expect(int(char_res.character.get("credit_rating", 0)) == 60, "credit_rating preserved on character")
	expect(char_res.character.get("spells", []).size() == 2, "spells preserved on character")


func _test_wallet_shopping_and_bribe() -> void:
	var story := _v5_story()
	# 1. Wallet initialized from credit_to_budget when cash omitted.
	var s := Session.new()
	s.start(story, _inv({"credit_rating": 60, "skills_ext": {"credit_rating": 60, "persuade": 80, "psychology": 80}}), 11)
	var expected_budget := Catalog.credit_to_budget(60)
	expect(s.wallet_cash == int(expected_budget["cash"]), "wallet_cash derived from ItemCatalog.credit_to_budget(60)")
	expect(s.credit_rating() == 60 and s.skill_value("credit_rating") == 60, "credit_rating & skill_value align")

	# 2. Wallet initialized from explicit cash (int / dict / string).
	var s_int := Session.new()
	s_int.start(story, _inv({"cash": 350}), 11)
	expect(s_int.wallet_cash == 350, "wallet_cash reads explicit int cash")
	var s_dict := Session.new()
	s_dict.start(story, _inv({"cash": {"cash": 420, "credit_rating": 55}}), 11)
	expect(s_dict.wallet_cash == 420, "wallet_cash reads workshop dict cash")

	# 3. scene_shop & buy_item (no pack_slots limit, respects custom shop cost & price_mult).
	var shop := s.scene_shop()
	expect(bool(shop["available"]) and (shop["items"] as Array).size() == 5, "scene_shop exposes authored shop catalog")
	var before_cash := s.wallet_cash
	var buy_mask := s.buy_item("防毒面具", 1, 1.0)
	expect(bool(buy_mask["ok"]) and int(buy_mask["cost"]) == 45 and s.wallet_cash == before_cash - 45, "buy_item deducts catalog cost and adds mask")
	var buy_jacket := s.buy_item("厚重皮夹克", 1, 1.0)
	expect(bool(buy_jacket["ok"]) and int(buy_jacket["cost"]) == 30, "buy_item respects custom shop item cost")
	var buy_med := s.buy_item("急救包", 2, 0.5)
	expect(bool(buy_med["ok"]) and int(buy_med["cost"]) == 20, "buy_item applies qty and price_mult")
	expect(s.personal_inventory().size() == 3, "purchased items stored in personal inventory ignoring pack_slots=1")

	var s_broke := Session.new()
	s_broke.start(story, _inv({"cash": 5}), 11)
	var fail_buy := s_broke.buy_item("水肺潜水套件", 1, 1.0)
	expect(not bool(fail_buy["ok"]) and s_broke.wallet_cash == 5, "buy_item blocks purchase when wallet_cash insufficient")

	# 4. bribe_npc with credit rating discount & bonus die.
	var s_rich := Session.new()
	s_rich.start(story, _inv({"cash": 500, "credit_rating": 75, "skills_ext": {"credit_rating": 75, "persuade": 95}}), 21)
	var bres := s_rich.bribe_npc("harbor_guard", 100, "regular", 3)
	expect(bool(bres["ok"]) and int(bres["cost"]) == 80 and int(bres["discount"]) == 20, "high credit rating grants 20% bribe discount")
	expect(int(bres["bonus_dice"]) >= 1 and s_rich.wallet_cash == 420, "high credit rating grants bonus die and deducts discounted cash")
	expect(bool(bres["bypassed"]) and s_rich.is_bribed("harbor_guard") and int(s_rich.trust.get("harbor_guard", 0)) >= 1, "bribe grants trust and bypass flag")

	# 5. choice.bribe execution & cash gate.
	expect(s_broke.choose(1) == false, "choice.bribe locked when wallet_cash insufficient")
	var s_ch := Session.new()
	s_ch.start(story, _inv({"cash": 200, "credit_rating": 55, "skills_ext": {"credit_rating": 55}}), 21)
	expect(s_ch.choose(1), "choice.bribe executes when affordable")
	expect(s_ch.wallet_cash == 110 and s_ch.is_bribed("smuggler") and s_ch.clues.has("黑潮印记"), "choice.bribe spends discounted cash, sets bypass, and grants clue")


func _test_psychology_and_tool_tags() -> void:
	var story := _v5_story()
	# Find a seed where psychology (85) succeeds on dock.
	var ok_seed := 0
	for sv in range(1, 100):
		var probe := Session.new()
		probe.start(story, _inv({"skills_ext": {"psychology": 90}}), sv)
		var pr := probe.psychology_check()
		if bool(pr.get("ok", false)) and bool(pr.get("success", false)):
			ok_seed = sv
			break
	expect(ok_seed > 0, "found deterministic seed for psychology success")

	var s := Session.new()
	s.start(story, _inv({"skills_ext": {"psychology": 90}}), ok_seed)
	expect(s.psychology_available(), "psychology_available true on scene with authored psychology")
	var pr := s.psychology_check()
	expect(bool(pr["ok"]) and bool(pr["success"]) and bool(pr["authored"]), "authored psychology_check succeeds")
	expect(str(pr["truth"]).contains("封口费") and str(pr["lie_tell"]).contains("眼皮"), "psychology_check returns truth and lie_tell")
	expect(s.clues.has("港务暗账"), "authored psychology_check grants clue")
	expect(bool(s.ticked_skills.get("psychology", false)), "successful psychology_check marks psychology ticked")
	expect(not s.psychology_available(), "psychology_available false after once-per-scene check")
	var pr2 := s.psychology_check()
	expect(not bool(pr2["ok"]) and bool(pr2["already_checked"]), "second psychology_check in same scene rejected")

	# Generic scene psychology check (warehouse has speaker but no authored psychology block).
	expect(s.choose(4), "move to warehouse")
	expect(s.psychology_available(), "psychology_available true on generic scene with speaker")
	var gpr := s.psychology_check()
	expect(bool(gpr["ok"]) and not bool(gpr["authored"]) and not str(gpr["hint"]).is_empty(), "generic psychology_check produces hint")

	# Tool tags: scene warning + choice gate + unlock via buy_item!
	var s2 := Session.new()
	s2.start(story, _inv({"cash": 500}), 7)
	expect(not s2.has_tool_tag("gas_mask"), "initially lacks gas_mask tool tag")
	var warns := s2.scene_tool_warnings()
	expect((warns["missing"] as PackedStringArray).has("gas_mask"), "scene_tool_warnings flags missing required_tool_tag")
	var vc := s2.visible_choices()
	expect(not bool(vc[0]["available"]) and (vc[0]["missing_tool_tags"] as PackedStringArray).has("gas_mask"), "visible_choices exposes missing_tool_tags and locks choice")
	expect(not s2.choose(0), "choose(0) blocked without gas_mask")
	var bought := s2.buy_item("防毒面具")
	expect(bool(bought["ok"]) and s2.has_tool_tag("gas_mask"), "buying gas mask grants gas_mask scene_tag")
	expect((s2.scene_tool_warnings()["missing"] as PackedStringArray).is_empty(), "scene_tool_warnings clears after buying gas mask")
	expect(s2.choose(0) and s2.scene_id == "vault", "gas_mask choice unlocks and enters vault")


func _test_objectives_and_evacuation() -> void:
	var story := _v5_story()
	var s := Session.new()
	s.start(story, _inv({"cash": 600, "credit_rating": 60, "skills_ext": {"credit_rating": 60, "psychology": 95}}), 5)

	var objs := s.objective_progress()
	expect(objs.size() == 3 and not bool(objs[0]["done"]) and bool(objs[2]["optional"]), "objective_progress reports 3 objectives with optional flag")
	expect(str(objs[0]["progress_text"]).contains("0/1"), "incomplete objective shows clue progress")

	var evacs := s.evacuation_status()
	expect(evacs.size() == 3 and not bool(evacs[0]["unlocked"]) and not bool(evacs[1]["unlocked"]) and not bool(evacs[2]["unlocked"]), "all 3 evac routes start locked")
	expect(not s.evacuate("evac_heli"), "evacuate rejects locked route")

	# Buy radio + flare to unlock helicopter evacuation.
	expect(bool(s.buy_item("短波无线电台")["ok"]), "buy shortwave radio")
	expect(bool(s.buy_item("高空求救信号弹")["ok"]), "buy distress flare")
	evacs = s.evacuation_status()
	expect(bool(evacs[0]["unlocked"]) and (evacs[0]["missing"] as PackedStringArray).is_empty(), "evac_heli unlocks once radio+flare held and credit >= 50")

	# Low credit blocks heli even with tools.
	var s_low := Session.new()
	s_low.start(story, _inv({"cash": 600, "credit_rating": 20, "skills_ext": {"credit_rating": 20}}), 5)
	s_low.buy_item("短波无线电台")
	s_low.buy_item("高空求救信号弹")
	expect(not bool(s_low.evacuation_status()[0]["unlocked"]), "low credit rating blocks min_credit evacuation")

	# Execute unlocked evacuation -> enters target ending scene.
	expect(s.evacuate("evac_heli") and s.scene_id == "end_heli", "evacuate('evac_heli') enters end_heli")

	# Check objective completion after visiting vault and getting clues.
	var s_obj := Session.new()
	s_obj.start(story, _inv({"cash": 500}), 5)
	s_obj.buy_item("防毒面具")
	s_obj.choose(0) # enter vault (gives clue 守卫口供 and visits vault)
	var objs2 := s_obj.objective_progress()
	expect(bool(objs2[1]["done"]) and str(objs2[1]["progress_text"]) == "已完成", "scene+clue objective flips done upon reaching vault")


func _test_bestiary_combat_and_spells() -> void:
	var story := _v5_story()
	# 1. Starting spells from occupation when explicit spells omitted.
	var s_occ := Session.new()
	s_occ.start(story, _inv({"occupation": "occultist", "role": "神秘学家"}), 9)
	var occ_spells := s_occ.known_spells()
	expect(occ_spells.size() >= 4 and s_occ.knows_spell("elder_sign") and s_occ.knows_spell("fire_grip") and s_occ.knows_spell("flesh_ward"),
		"occultist auto-derives starting spells via Occupations.starting_spells")

	# 2. Field spells: elder_sign, mind_shield, flesh_ward, staunch_rite, reveal_illusion.
	var s_field := Session.new()
	s_field.start(story, _inv({
		"mp": 20, "san": 70, "hp": 14,
		"spells": ["elder_sign", "mind_shield", "flesh_ward", "staunch_rite", "reveal_illusion", "shrivelling"],
	}), 9)
	expect(not bool(s_field.cast_field_spell("shrivelling")["ok"]), "combat-only spell rejected outside combat")
	var es := s_field.cast_field_spell("elder_sign")
	expect(bool(es["ok"]) and s_field.has_tool_tag("occult_ward"), "field elder_sign grants occult_ward protection")
	expect(bool(s_field.evacuation_status()[2]["unlocked"]), "elder_sign protection unlocks occult_ward evacuation")
	var fw := s_field.cast_field_spell("flesh_ward")
	expect(bool(fw["ok"]) and s_field.active_ward_armor() >= 4 and s_field.total_guard() >= 4, "field flesh_ward adds ward armor")
	s_field.hp = 8
	var sr := s_field.cast_field_spell("staunch_rite")
	expect(bool(sr["ok"]) and int(sr["healed"]) == 4 and s_field.hp == 12, "field staunch_rite heals HP")
	var ri := s_field.cast_field_spell("reveal_illusion")
	expect(bool(ri["ok"]) and not str(ri["hint"]).is_empty(), "field reveal_illusion produces divination hint")
	var ms := s_field.cast_field_spell("mind_shield")
	expect(bool(ms["ok"]), "field mind_shield succeeds")
	var san_before_wh := s_field.sanity
	expect(s_field.choose(4), "enter warehouse with sanity_loss [6,6]")
	expect(s_field.scene_sanity_loss == 3 and s_field.sanity == san_before_wh - 3, "mind_shield/elder_sign halves scene sanity_loss from 6 to 3")

	# 3. Bestiary monster_id combat + spell casting (ignores resist_mundane, bonus vs fire weakness, flesh_ward armor, staunch_rite heal).
	var s_cmb := Session.new()
	s_cmb.start(story, _inv({
		"hp": 20, "mp": 20, "san": 70,
		"spells": ["fire_grip", "flesh_ward", "staunch_rite", "soul_shock"],
	}), 33)
	expect(s_cmb.choose(2) and s_cmb.in_combat(), "start shoggoth combat via monster_id")
	var cs := s_cmb.combat_state()
	expect(str(cs["enemy"]["monster_id"]) == "shoggoth" and str(cs["enemy"]["name"]) == "修格斯", "monster_id auto-populates Bestiary name")
	expect(int(cs["enemy"]["max_hp"]) == 18, "explicit JSON hp override respected over Bestiary default")
	expect(bool(cs["enemy"]["resist_mundane"]) and (cs["enemy"]["weakness"] as Array).has("fire"), "Bestiary resist_mundane & weakness preserved")
	expect(str(cs["enemy"]["portrait"]) == "mon_shoggoth" and not str(cs["enemy"]["lore"]).is_empty(), "Bestiary portrait & lore preserved")

	var actions := s_cmb.combat_actions()
	var has_spell_action := false
	for a: Dictionary in actions:
		if str(a.get("kind", "")) == "spell" and str(a.get("spell_id", "")) == "fire_grip":
			has_spell_action = true
			break
	expect(has_spell_action, "combat_actions exposes known combat spells")

	var mp0 := s_cmb.mp
	var san0 := s_cmb.sanity
	var cast_fw := s_cmb.cast_combat_spell("flesh_ward")
	expect(bool(cast_fw["ok"]) and int(cast_fw["ward_added"]) == 4 and s_cmb.mp == mp0 - 4 and s_cmb.sanity == san0 - 2,
		"combat flesh_ward deducts MP/SAN and adds ward_armor")
	if s_cmb.in_combat():
		var hp_before_fire := int(s_cmb.combat_state()["enemy"]["hp"])
		var cast_fg := s_cmb.cast_combat_spell("fire_grip")
		expect(bool(cast_fg["ok"]) and bool(cast_fg["weakness_triggered"]) and int(cast_fg["damage_dealt"]) >= 4,
			"fire_grip triggers fire weakness bonus against shoggoth ignoring resist_mundane")
		if s_cmb.in_combat():
			expect(int(s_cmb.combat_state()["enemy"]["hp"]) == hp_before_fire - int(cast_fg["damage_dealt"]), "shoggoth HP reduced by full magic damage")
	if s_cmb.in_combat():
		var cast_ss := s_cmb.cast_combat_spell("soul_shock")
		expect(bool(cast_ss["ok"]) and (cast_ss["wound"] as Dictionary).is_empty(), "soul_shock stuns enemy preventing counterattack wound")


func _test_skill_growth_and_v5_snapshot_replay() -> void:
	var story := _v5_story()
	var s := Session.new()
	s.start(story, _inv({
		"cash": 500, "mp": 20, "san": 75,
		"credit_rating": 60,
		"spells": ["elder_sign", "reveal_illusion", "fire_grip"],
		"skills_ext": {"spot_hidden": 95, "psychology": 95, "persuade": 95, "credit_rating": 60, "science": 20, "cthulhu_mythos": 10},
	}), 42)

	# Execute a rich v5 sequence then save & restore!
	expect(bool(s.buy_item("防毒面具")["ok"]), "seq: buy gas mask")
	expect(bool(s.buy_item("短波无线电台")["ok"]), "seq: buy radio")
	expect(bool(s.buy_item("高空求救信号弹")["ok"]), "seq: buy flare")
	var b := s.bribe_npc("harbor_guard", 50, "regular", 2)
	expect(bool(b["ok"]), "seq: bribe guard")
	var p := s.psychology_check()
	expect(bool(p["ok"]) and bool(p["success"]), "seq: psychology check")
	var f := s.cast_field_spell("elder_sign")
	expect(bool(f["ok"]), "seq: cast field elder_sign")
	expect(s.choose(0) and s.scene_id == "vault", "seq: enter vault using bought gas_mask")
	expect(s.choose(0) and s.scene_id == "dock", "seq: return to dock")
	expect(s.choose(4) and s.scene_id == "warehouse", "seq: move to warehouse")
	expect(s.choose(0), "seq: roll spot_hidden (95)")
	if s.pending_options().active:
		s.resolve_pending("accept")

	# Verify ticked_skills tracked properly & persisted in snapshot.
	expect(bool(s.ticked_skills.get("psychology", false)), "psychology ticked")
	expect(not s.ticked_skills.has("cthulhu_mythos") and not s.ticked_skills.has("sanity") and not s.ticked_skills.has("luck"),
		"cthulhu_mythos/sanity/luck never ticked")

	var snap: Dictionary = JSON.parse_string(JSON.stringify(s.serialize()))
	expect(int(snap["version"]) == 2, "snapshot version stays 2")
	expect(int(snap["wallet_cash"]) == s.wallet_cash and int(snap["mp"]) == s.mp, "snapshot persists wallet_cash and mp")
	expect((snap["ticked_skills"] as Dictionary).has("psychology"), "snapshot persists ticked_skills")

	var restored := Session.new()
	expect(restored.restore(story, snap), "v5 snapshot restores deterministically")
	expect(restored.scene_id == s.scene_id and restored.wallet_cash == s.wallet_cash and restored.mp == s.mp,
		"restored scene_id, wallet_cash, mp match")
	expect(restored.sanity == s.sanity and restored.hp == s.hp and restored.clues == s.clues and restored.trust == s.trust,
		"restored sanity, hp, clues, trust match")
	expect(restored.ticked_skills == s.ticked_skills and restored.has_tool_tag("gas_mask") and restored.has_tool_tag("occult_ward"),
		"restored ticked_skills, bought tool tags, and elder_sign ward match")

	# Now evacuate & test snapshot restore across evacuate too!
	expect(s.evacuate("evac_heli") and s.scene_id == "end_heli", "evacuate after full run")
	var snap_end: Dictionary = JSON.parse_string(JSON.stringify(s.serialize()))
	var restored_end := Session.new()
	expect(restored_end.restore(story, snap_end) and restored_end.scene_id == "end_heli", "evacuation ending restores cleanly")

	# Run skill improvement growth.
	s.mark_skill_ticked("science")
	var growth := s.run_skill_growth()
	expect(growth.size() >= 2, "run_skill_growth rolls all ticked skills")
	for row: Dictionary in growth:
		expect(row.has_all(["skill", "label", "old_value", "rolled", "improved", "gain", "new_value"]), "growth row has full breakdown keys")
		var expect_imp := int(row["rolled"]) > int(row["old_value"]) or int(row["rolled"]) >= 96
		expect(bool(row["improved"]) == expect_imp, "growth improvement rule matches CoC 7e")
		if bool(row["improved"]):
			expect(int(row["new_value"]) == mini(99, int(row["old_value"]) + int(row["gain"])), "new_value equals old + gain capped at 99")
			expect(s.skill_value(str(row["skill"])) == int(row["new_value"]), "improved skill written back to investigator")


func _initialize() -> void:
	_test_versions_and_validation()
	_test_wallet_shopping_and_bribe()
	_test_psychology_and_tool_tags()
	_test_objectives_and_evacuation()
	_test_bestiary_combat_and_spells()
	_test_skill_growth_and_v5_snapshot_replay()
	for msg: String in failures:
		printerr("FAIL: " + msg)
	print("Rules v5: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
