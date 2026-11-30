class_name CombatEngine
extends RefCounted
## CoC 7e opposed turn-based combat resolver. All randomness flows through caller _rng.

const LEVEL_RANK := {"fumble": 0, "fail": 1, "regular": 2, "hard": 3, "extreme": 4, "critical": 5}
const DEFAULT_FLEE_SKILLS := ["dodge", "stealth", "climb", "fast_talk"]


static func parse_dice_expr(expr: String) -> Dictionary:
	var raw := expr.strip_edges().to_lower().replace(" ", "")
	if raw.is_empty():
		return {}
	if raw.is_valid_int():
		return {"count": 0, "sides": 0, "mod": raw.to_int()}
	var d_pos := raw.find("d")
	if d_pos <= 0:
		return {}
	var count_str := raw.left(d_pos)
	if not count_str.is_valid_int():
		return {}
	var count := count_str.to_int()
	if count < 1 or count > 20:
		return {}
	var rest := raw.substr(d_pos + 1)
	var mod := 0
	var plus := rest.find("+")
	var minus := rest.find("-")
	var op_pos := -1
	if plus > 0 and (minus < 0 or plus < minus):
		op_pos = plus
	elif minus > 0:
		op_pos = minus
	var sides_str := rest if op_pos < 0 else rest.left(op_pos)
	if not sides_str.is_valid_int():
		return {}
	var sides := sides_str.to_int()
	if sides < 2 or sides > 100:
		return {}
	if op_pos >= 0:
		var mod_str := rest.substr(op_pos)
		if not mod_str.is_valid_int():
			return {}
		mod = mod_str.to_int()
	return {"count": count, "sides": sides, "mod": mod}


static func valid_dice_expr(expr: Variant) -> bool:
	return expr is String and not parse_dice_expr(expr).is_empty()


static func roll_dice_expr(expr: String, rng: RandomNumberGenerator, maximize: bool = false) -> int:
	var parsed := parse_dice_expr(expr)
	if parsed.is_empty():
		return 0
	var total: int = int(parsed["mod"])
	var count: int = int(parsed["count"])
	var sides: int = int(parsed["sides"])
	for i in count:
		total += sides if maximize else rng.randi_range(1, sides)
	return total


static func infer_weapon_damage(weapon: Dictionary) -> String:
	if weapon.has("damage") and valid_dice_expr(weapon["damage"]):
		return str(weapon["damage"])
	var bonus := int(weapon.get("fight_bonus", 0))
	if bonus <= 0:
		return "1d3"
	if bonus <= 10:
		return "1d4"
	if bonus <= 20:
		return "1d6"
	return "1d8"


static func damage_bonus_expr(investigator: Dictionary) -> String:
	var attrs: Variant = investigator.get("attributes", {})
	if not attrs is Dictionary or (not attrs.has("str") and not attrs.has("siz")):
		return ""
	var total := int(attrs.get("str", 50)) + int(attrs.get("siz", 50))
	if total <= 64:
		return "-2"
	if total <= 84:
		return "-1"
	if total <= 124:
		return ""
	if total <= 164:
		return "1d4"
	return "1d6"


static func roll_d100(rng: RandomNumberGenerator, threshold: int) -> Dictionary:
	var roll := rng.randi_range(1, 100)
	var level := _roll_level(roll, threshold)
	return {
		"roll": roll,
		"threshold": threshold,
		"success": roll <= threshold,
		"level": level,
	}


static func _roll_level(roll: int, threshold: int) -> String:
	if roll > threshold:
		if roll == 100 or (threshold < 50 and roll >= 96):
			return "fumble"
		return "fail"
	if roll == 1:
		return "critical"
	if roll <= floori(threshold / 5.0):
		return "extreme"
	if roll <= floori(threshold / 2.0):
		return "hard"
	return "regular"


static func start_combat(combat_def: Dictionary, record: Dictionary) -> Dictionary:
	var enemy_def: Dictionary = combat_def.get("enemy", {})
	var max_hp := maxi(1, int(enemy_def.get("hp", 8)))
	var flee_raw: Array = combat_def.get("flee_skills", DEFAULT_FLEE_SKILLS)
	var flee_skills: Array[String] = []
	for s: Variant in flee_raw:
		flee_skills.append(str(s))
	return {
		"enemy": {
			"name": str(enemy_def.get("name", "敌手")),
			"hp": max_hp,
			"max_hp": max_hp,
			"brawl": int(enemy_def.get("brawl", 40)),
			"dodge": int(enemy_def.get("dodge", 25)),
			"damage": str(enemy_def.get("damage", "1d4")),
			"armor": int(enemy_def.get("armor", 0)),
		},
		"win": str(combat_def.get("win", "")),
		"lose": str(combat_def.get("lose", "")),
		"flee": str(combat_def.get("flee", "")),
		"flee_skills": flee_skills,
		"round": 1,
		"log": ["遭遇 %s（生命 %d）。" % [str(enemy_def.get("name", "敌手")), max_hp]],
		"record": record,
	}


static func actions(session: Object, state: Dictionary) -> Array[Dictionary]:
	if state.is_empty():
		return []
	var result: Array[Dictionary] = []
	var weapon: Dictionary = session.active_weapon()
	var w_skill := str(weapon.get("skill", "brawl"))
	if w_skill not in ["brawl", "throw", "firearms"]:
		w_skill = "brawl"
	var w_name := str(weapon.get("name", "徒手")) if not weapon.is_empty() else "徒手"
	var atk_chance: int = session.check_threshold({"skill": w_skill, "difficulty": "regular"})
	result.append({
		"code": 0,
		"label": "攻击 · %s（%s）" % [w_name, session.skill_label(w_skill)],
		"chance": atk_chance,
		"enabled": true,
	})
	result.append({
		"code": 1,
		"label": "闪避（%s）" % session.skill_label("dodge"),
		"chance": session.check_threshold({"skill": "dodge", "difficulty": "regular"}),
		"enabled": true,
	})
	result.append({
		"code": 2,
		"label": "反击（%s）" % session.skill_label("brawl"),
		"chance": session.check_threshold({"skill": "brawl", "difficulty": "regular"}),
		"enabled": true,
	})
	var med: Dictionary = session.combat_medical_info()
	if not med.is_empty():
		result.append({
			"code": 3,
			"label": "急救 · %s" % str(med["name"]),
			"chance": 100,
			"enabled": session.hp < session.max_hp and int(med["charges"]) > 0,
		})
	var flee_skills: Array = state.get("flee_skills", DEFAULT_FLEE_SKILLS)
	for i in flee_skills.size():
		var f_skill := str(flee_skills[i])
		result.append({
			"code": 10 + i,
			"label": "撤离（%s）" % session.skill_label(f_skill),
			"chance": session.check_threshold({"skill": f_skill, "difficulty": "regular"}),
			"enabled": true,
		})
	return result


static func step(session: Object, state: Dictionary, code: int, rng: RandomNumberGenerator) -> Dictionary:
	var avail := actions(session, state)
	var found := false
	for item in avail:
		if int(item["code"]) == code and bool(item["enabled"]):
			found = true
			break
	if not found:
		return {"ok": false}

	var enemy: Dictionary = state["enemy"]
	var weapon: Dictionary = session.active_weapon()
	var armor_guard: int = session.armor_guard()
	var log_lines: Array[String] = []
	var wound := {}
	var healed := 0

	if code == 0:
		var w_skill := str(weapon.get("skill", "brawl"))
		if w_skill not in ["brawl", "throw", "firearms"]:
			w_skill = "brawl"
		var p_thresh: int = session.check_threshold({"skill": w_skill, "difficulty": "regular"})
		var p_roll := roll_d100(rng, p_thresh)
		var hit := false
		if w_skill == "firearms":
			hit = p_roll["success"]
			if not hit:
				log_lines.append("射击未中（%02d/%02d）。" % [p_roll["roll"], p_thresh])
		else:
			var e_def := roll_d100(rng, int(enemy["dodge"]))
			hit = p_roll["success"] and (not e_def["success"] or LEVEL_RANK[p_roll["level"]] > LEVEL_RANK[e_def["level"]])
			if not p_roll["success"]:
				log_lines.append("你的攻击落空（%02d/%02d）。" % [p_roll["roll"], p_thresh])
			elif not hit:
				log_lines.append("%s闪开了你的攻击（%02d vs 闪避 %02d）。" % [enemy["name"], p_roll["roll"], e_def["roll"]])
		if hit:
			var dmg := _player_damage(weapon, w_skill, str(p_roll["level"]), session.investigator, rng)
			var dealt := maxi(0, dmg - int(enemy["armor"]))
			enemy["hp"] = maxi(0, int(enemy["hp"]) - dealt)
			log_lines.append("命中%s（%02d/%02d），造成 %d 点伤害（对方剩余 %d）。" % [enemy["name"], p_roll["roll"], p_thresh, dealt, enemy["hp"]])
			if int(enemy["hp"]) <= 0:
				state["log"].append_array(log_lines)
				return {"ok": true, "outcome": "win", "destination": state["win"], "wound": wound, "healed": healed, "log_entries": log_lines}
		var atk := _enemy_attack(session, enemy, armor_guard, rng, log_lines)
		if not atk["wound"].is_empty():
			wound = atk["wound"]
		if atk["defeated"]:
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}

	elif code == 1:
		var p_thresh: int = session.check_threshold({"skill": "dodge", "difficulty": "regular"})
		var p_roll := roll_d100(rng, p_thresh)
		var e_roll := roll_d100(rng, int(enemy["brawl"]))
		if p_roll["success"] and (not e_roll["success"] or LEVEL_RANK[p_roll["level"]] >= LEVEL_RANK[e_roll["level"]]):
			log_lines.append("你成功闪避了%s的攻势（%02d/%02d）。" % [enemy["name"], p_roll["roll"], p_thresh])
		elif e_roll["success"]:
			var atk := _apply_enemy_hit(session, enemy, e_roll, armor_guard, rng, log_lines)
			wound = atk["wound"]
			if atk["defeated"]:
				state["log"].append_array(log_lines)
				return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}
		else:
			log_lines.append("%s的攻击未能命中。" % enemy["name"])

	elif code == 2:
		var p_thresh: int = session.check_threshold({"skill": "brawl", "difficulty": "regular"})
		var p_roll := roll_d100(rng, p_thresh)
		var e_roll := roll_d100(rng, int(enemy["brawl"]))
		if p_roll["success"] and (not e_roll["success"] or LEVEL_RANK[p_roll["level"]] > LEVEL_RANK[e_roll["level"]]):
			var melee_weapon := weapon if str(weapon.get("skill", "brawl")) == "brawl" else {}
			var dmg := _player_damage(melee_weapon, "brawl", str(p_roll["level"]), session.investigator, rng)
			var dealt := maxi(0, dmg - int(enemy["armor"]))
			enemy["hp"] = maxi(0, int(enemy["hp"]) - dealt)
			log_lines.append("反击命中%s（%02d/%02d），造成 %d 点伤害（对方剩余 %d）。" % [enemy["name"], p_roll["roll"], p_thresh, dealt, enemy["hp"]])
			if int(enemy["hp"]) <= 0:
				state["log"].append_array(log_lines)
				return {"ok": true, "outcome": "win", "destination": state["win"], "wound": wound, "healed": healed, "log_entries": log_lines}
		elif e_roll["success"]:
			var atk := _apply_enemy_hit(session, enemy, e_roll, armor_guard, rng, log_lines)
			wound = atk["wound"]
			if atk["defeated"]:
				state["log"].append_array(log_lines)
				return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}
		else:
			log_lines.append("双方交错，均未命中。")

	elif code == 3:
		healed = session.consume_combat_heal()
		log_lines.append("紧急处理伤势，恢复 %d 点生命。" % healed)
		var atk := _enemy_attack(session, enemy, armor_guard, rng, log_lines)
		if not atk["wound"].is_empty():
			wound = atk["wound"]
		if atk["defeated"]:
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}

	elif code >= 10:
		var flee_skills: Array = state.get("flee_skills", DEFAULT_FLEE_SKILLS)
		var f_idx := code - 10
		if f_idx < 0 or f_idx >= flee_skills.size():
			return {"ok": false}
		var f_skill := str(flee_skills[f_idx])
		var p_thresh: int = session.check_threshold({"skill": f_skill, "difficulty": "regular"})
		var p_roll := roll_d100(rng, p_thresh)
		if p_roll["success"]:
			log_lines.append("凭借%s成功脱离战斗（%02d/%02d）。" % [session.skill_label(f_skill), p_roll["roll"], p_thresh])
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "flee", "destination": state["flee"], "wound": wound, "healed": healed, "log_entries": log_lines}
		log_lines.append("尝试%s撤离失败（%02d/%02d）。" % [session.skill_label(f_skill), p_roll["roll"], p_thresh])
		var atk := _enemy_attack(session, enemy, armor_guard, rng, log_lines)
		if not atk["wound"].is_empty():
			wound = atk["wound"]
		if atk["defeated"]:
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}

	state["log"].append_array(log_lines)
	state["round"] = int(state["round"]) + 1
	return {"ok": true, "outcome": "ongoing", "destination": "", "wound": wound, "healed": healed, "log_entries": log_lines}


static func _player_damage(weapon: Dictionary, w_skill: String, level: String, investigator: Dictionary, rng: RandomNumberGenerator) -> int:
	var expr := infer_weapon_damage(weapon)
	var extreme := level in ["extreme", "critical"]
	var total := roll_dice_expr(expr, rng, extreme)
	if extreme and bool(weapon.get("impale", false)):
		total += roll_dice_expr(expr, rng, false)
	if w_skill != "firearms" and bool(weapon.get("db", true)):
		var db_expr := damage_bonus_expr(investigator)
		if not db_expr.is_empty():
			var db := roll_dice_expr(db_expr, rng, extreme)
			if w_skill == "throw":
				db = floori(db / 2.0)
			total += db
	return maxi(1, total)


static func _enemy_attack(session: Object, enemy: Dictionary, armor_guard: int, rng: RandomNumberGenerator, log_lines: Array[String]) -> Dictionary:
	var e_roll := roll_d100(rng, int(enemy["brawl"]))
	if not e_roll["success"]:
		log_lines.append("%s反扑落空（%02d/%02d）。" % [enemy["name"], e_roll["roll"], int(enemy["brawl"])])
		return {"wound": {}, "defeated": false}
	return _apply_enemy_hit(session, enemy, e_roll, armor_guard, rng, log_lines)


static func _apply_enemy_hit(session: Object, enemy: Dictionary, e_roll: Dictionary, armor_guard: int, rng: RandomNumberGenerator, log_lines: Array[String]) -> Dictionary:
	var extreme: bool = str(e_roll["level"]) in ["extreme", "critical"]
	var raw_dmg := maxi(1, roll_dice_expr(str(enemy["damage"]), rng, extreme))
	var blocked := mini(raw_dmg, armor_guard)
	var applied := mini(session.hp, maxi(0, raw_dmg - blocked))
	session.hp -= applied
	var wound := {"applied": applied, "blocked": blocked}
	log_lines.append("%s命中你（%02d/%02d），生命 −%d%s。" % [
		enemy["name"], e_roll["roll"], int(enemy["brawl"]), applied,
		"（护甲抵消 %d）" % blocked if blocked > 0 else "",
	])
	if session.hp <= 0:
		log_lines.append("生命耗尽，倒在现场。")
		return {"wound": wound, "defeated": true}
	if applied >= floori(session.max_hp / 2.0) and applied > 0:
		var con_thresh: int = session.skill_value("con")
		var con_roll := roll_d100(rng, con_thresh)
		if not con_roll["success"]:
			log_lines.append("受到重伤，体质检定失败（%02d/%02d），陷入昏迷。" % [con_roll["roll"], con_thresh])
			return {"wound": wound, "defeated": true}
		log_lines.append("受到重伤，但通过体质检定（%02d/%02d）勉强保持清醒。" % [con_roll["roll"], con_thresh])
	return {"wound": wound, "defeated": false}
