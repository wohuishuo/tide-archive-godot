class_name CombatEngine
extends RefCounted
## CoC 7e opposed turn-based combat resolver with Bestiary monsters & spell casting.
## All randomness flows through caller _rng.

const BestiaryRef = preload("res://scripts/bestiary.gd")
const SpellCatalogRef = preload("res://scripts/spell_catalog.gd")

const LEVEL_RANK := {"fumble": 0, "fail": 1, "regular": 2, "hard": 3, "extreme": 4, "critical": 5}
const DEFAULT_FLEE_SKILLS := ["dodge", "stealth", "climb", "fast_talk"]
const RELOAD_ACTION_CODE := 4
const COVER_ACTION_CODE := 5
const RANGE_ACTION_CODE := 6
const SPELL_ACTION_BASE := 20
const RANGES := ["close", "mid", "far"]
const RANGE_LABELS := {"close": "近身", "mid": "中距", "far": "远距"}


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


static func resolve_enemy_def(enemy_def: Dictionary) -> Dictionary:
	var resolved: Dictionary = {}
	var monster_id := str(enemy_def.get("monster_id", "")).strip_edges()
	if not monster_id.is_empty() and BestiaryRef.has_monster(monster_id):
		resolved = BestiaryRef.get_monster(monster_id)
	for key: Variant in enemy_def:
		resolved[key] = enemy_def[key]
	if not monster_id.is_empty():
		resolved["monster_id"] = monster_id
	return resolved


static func infer_magazine_size(weapon: Dictionary) -> int:
	if weapon.is_empty():
		return -1
	if weapon.has("ammo_max"):
		return int(weapon["ammo_max"])
	var w_skill := str(weapon.get("skill", "brawl"))
	if w_skill != "firearms":
		return -1
	var nm := str(weapon.get("name", ""))
	if nm.contains("霰弹") or nm.contains("双管") or nm.contains("猎枪"):
		return 2
	if nm.contains("冲锋"):
		return 20
	if nm.contains("步枪") or nm.contains("卡宾") or nm.contains("狙击"):
		return 5
	if nm.contains("左轮"):
		return 6
	if nm.contains("手枪") or nm.contains("自动"):
		return 8
	return 6


static func sync_weapon_ammo(state: Dictionary, weapon: Dictionary) -> void:
	if state.is_empty():
		return
	var wid := str(weapon.get("id", weapon.get("name", "")))
	var prev_wid := str(state.get("ammo_weapon_id", "__unset__"))
	var mag := infer_magazine_size(weapon)
	if prev_wid != wid:
		state["ammo_weapon_id"] = wid
		state["ammo_max"] = mag
		state["ammo_cur"] = mag
	elif not state.has("ammo_max"):
		state["ammo_max"] = mag
		state["ammo_cur"] = mag


static func compute_enemy_intent(state: Dictionary) -> Dictionary:
	var enemy: Dictionary = state.get("enemy", {})
	var profiles := BestiaryRef.get_intent_profile(enemy)
	if profiles.is_empty():
		return {"id": "strike", "label": "猛扑", "detail": "", "damage_hint": str(enemy.get("damage", "1d4")), "san_threat": 0, "counter_hint": "", "severity": "normal", "is_heavy": false}
	var statuses: Dictionary = state.get("enemy_statuses", {})
	if int(statuses.get("stun_turns", 0)) > 0 or bool(state.get("enemy_stunned", false)):
		return {
			"id": "stunned",
			"label": "眩晕硬直 · 动作中断",
			"detail": "本回合无法发动攻击或蓄力。",
			"damage_hint": "0",
			"san_threat": 0,
			"counter_hint": "绝佳反攻/施法窗口",
			"severity": "stunned",
			"is_heavy": false,
		}
	var r := int(state.get("round", 1))
	var seed_key := "%s:%s:%d" % [str(enemy.get("monster_id", "")), str(enemy.get("name", "")), r]
	var idx := 0
	if r <= 1:
		idx = 0
	elif r % 3 == 0:
		idx = 2
	else:
		idx = posmod(hash(seed_key), profiles.size())
	var chosen: Dictionary = (profiles[idx] as Dictionary).duplicate(true)
	return chosen


static func _ensure_tactical_state(state: Dictionary) -> void:
	if not state.has("enemy_statuses") or not (state["enemy_statuses"] is Dictionary):
		state["enemy_statuses"] = {"burn_turns": 0, "stun_turns": 1 if bool(state.get("enemy_stunned", false)) else 0, "exposed_turns": 0}
	if not state.has("range"):
		state["range"] = "close"
	if not state.has("player_cover_turns"):
		state["player_cover_turns"] = 0
	if not state.has("enemy_intent") or not (state["enemy_intent"] is Dictionary):
		state["enemy_intent"] = compute_enemy_intent(state)


static func _tick_enemy_statuses(state: Dictionary, enemy: Dictionary, rng: RandomNumberGenerator, log_lines: Array[String]) -> bool:
	_ensure_tactical_state(state)
	var st: Dictionary = state["enemy_statuses"]
	var burn := int(st.get("burn_turns", 0))
	if burn > 0:
		var burn_dmg := maxi(1, roll_dice_expr("1d4", rng, false))
		enemy["hp"] = maxi(0, int(enemy["hp"]) - burn_dmg)
		st["burn_turns"] = burn - 1
		log_lines.append("灼烧持续伤害：%s损失 %d 点生命（剩余 %d，灼烧余 %d 回合）。" % [enemy["name"], burn_dmg, int(enemy["hp"]), int(st["burn_turns"])])
	var exp_t := int(st.get("exposed_turns", 0))
	if exp_t > 0:
		st["exposed_turns"] = exp_t - 1
	state["enemy_statuses"] = st
	if int(state.get("player_cover_turns", 0)) > 0:
		state["player_cover_turns"] = int(state["player_cover_turns"]) - 1
	return int(enemy["hp"]) <= 0


static func _roll_enemy_attack_check(enemy: Dictionary, rng: RandomNumberGenerator, has_cover: bool, log_lines: Array[String]) -> Dictionary:
	var thresh := int(enemy["brawl"])
	if not has_cover:
		return roll_d100(rng, thresh)
	var units := rng.randi_range(0, 9)
	var t1 := rng.randi_range(0, 9)
	var t2 := rng.randi_range(0, 9)
	var r1 := 100 if (t1 == 0 and units == 0) else (t1 * 10 + units)
	var r2 := 100 if (t2 == 0 and units == 0) else (t2 * 10 + units)
	var worse := maxi(r1, r2)
	log_lines.append("掩体生效：敌方承受惩罚骰（%02d / %02d -> 取 %02d）。" % [r1, r2, worse])
	return {
		"roll": worse,
		"threshold": thresh,
		"success": worse <= thresh,
		"level": _roll_level(worse, thresh),
	}


static func start_combat(combat_def: Dictionary, record: Dictionary, initial_wards: Dictionary = {}) -> Dictionary:
	var raw_enemy: Dictionary = combat_def.get("enemy", {})
	var enemy_def := resolve_enemy_def(raw_enemy)
	var max_hp := maxi(1, int(enemy_def.get("hp", 8)))
	var flee_raw: Array = combat_def.get("flee_skills", DEFAULT_FLEE_SKILLS)
	var flee_skills: Array[String] = []
	for s: Variant in flee_raw:
		flee_skills.append(str(s))
	var weaknesses: Array[String] = []
	var raw_weak: Variant = enemy_def.get("weakness", [])
	if raw_weak is Array:
		for w: Variant in raw_weak:
			var ws := str(w).strip_edges().to_lower()
			if not ws.is_empty() and not weaknesses.has(ws):
				weaknesses.append(ws)
	var san_loss_arr: Array = []
	var raw_san: Variant = enemy_def.get("san_loss", [])
	if raw_san is Array and (raw_san as Array).size() == 2:
		san_loss_arr = [int(raw_san[0]), int(raw_san[1])]
	var abilities: Array[String] = []
	var raw_abilities: Variant = enemy_def.get("abilities", [])
	if raw_abilities is Array:
		for ab: Variant in raw_abilities:
			abilities.append(str(ab))
	var enemy_name := str(enemy_def.get("name", "敌手"))
	var resist_mundane := bool(enemy_def.get("resist_mundane", false))
	var intro_log: Array[String] = ["遭遇 %s（生命 %d）。" % [enemy_name, max_hp]]
	if resist_mundane:
		intro_log.append("%s具有常规武器抗性，普通刀枪仅造成减半伤害。" % enemy_name)
	var state := {
		"enemy": {
			"monster_id": str(enemy_def.get("monster_id", "")),
			"name": enemy_name,
			"hp": max_hp,
			"max_hp": max_hp,
			"brawl": int(enemy_def.get("brawl", 40)),
			"dodge": int(enemy_def.get("dodge", 25)),
			"damage": str(enemy_def.get("damage", "1d4")),
			"armor": int(enemy_def.get("armor", 0)),
			"resist_mundane": resist_mundane,
			"weakness": weaknesses,
			"san_loss": san_loss_arr,
			"portrait": str(enemy_def.get("portrait", "")),
			"lore": str(enemy_def.get("lore", "")),
			"abilities": abilities,
		},
		"win": str(combat_def.get("win", "")),
		"lose": str(combat_def.get("lose", "")),
		"flee": str(combat_def.get("flee", "")),
		"flee_skills": flee_skills,
		"round": 1,
		"ward_armor": int(initial_wards.get("armor_bonus", 0)),
		"elder_sign_active": bool(initial_wards.get("elder_sign", false)),
		"mind_shield_active": bool(initial_wards.get("mind_shield", false)),
		"enemy_stunned": false,
		"enemy_statuses": {"burn_turns": 0, "stun_turns": 0, "exposed_turns": 0},
		"range": "mid" if str(combat_def.get("start_range", "")) == "mid" else "close",
		"player_cover_turns": 0,
		"ammo_weapon_id": "__unset__",
		"ammo_cur": -1,
		"ammo_max": -1,
		"log": intro_log,
		"record": record,
	}
	state["enemy_intent"] = compute_enemy_intent(state)
	return state


static func _combat_spells_for_session(session: Object) -> Array[Dictionary]:
	if not session.has_method("known_spells"):
		return []
	var result: Array[Dictionary] = []
	for sp: Dictionary in session.known_spells():
		var target := str(sp.get("target", ""))
		var usable := target in ["combat", "ward"] or not str(sp.get("damage", "")).is_empty() \
			or int(sp.get("guard_bonus", 0)) > 0 or int(sp.get("heal", 0)) > 0
		if usable:
			result.append(sp)
	return result


static func actions(session: Object, state: Dictionary) -> Array[Dictionary]:
	if state.is_empty():
		return []
	var result: Array[Dictionary] = []
	var weapon: Dictionary = session.active_weapon()
	sync_weapon_ammo(state, weapon)
	_ensure_tactical_state(state)
	var w_skill := str(weapon.get("skill", "brawl"))
	if w_skill not in ["brawl", "throw", "firearms"]:
		w_skill = "brawl"
	var w_name := str(weapon.get("name", "徒手")) if not weapon.is_empty() else "徒手"
	var atk_chance: int = session.check_threshold({"skill": w_skill, "difficulty": "regular"})
	var ammo_max := int(state.get("ammo_max", -1))
	var ammo_cur := int(state.get("ammo_cur", -1))
	var has_ammo := ammo_max < 0 or ammo_cur > 0
	var atk_label := "攻击 · %s（%s）" % [w_name, session.skill_label(w_skill)] if has_ammo else "攻击 · %s（需装弹）" % w_name
	result.append({
		"code": 0,
		"label": atk_label,
		"chance": atk_chance,
		"enabled": has_ammo,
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
	if ammo_max > 0:
		result.append({
			"code": RELOAD_ACTION_CODE,
			"label": "装弹 · 补满弹匣（%d/%d）" % [ammo_cur, ammo_max],
			"chance": 100,
			"enabled": ammo_cur < ammo_max,
			"kind": "tactical",
		})
	result.append({
		"code": COVER_ACTION_CODE,
		"label": "掩体防御（敌方下击惩罚骰）",
		"chance": 100,
		"enabled": true,
		"kind": "tactical",
	})
	var cur_range := str(state.get("range", "close"))
	var next_range: String = str(RANGES[(RANGES.find(cur_range) + 1) % RANGES.size()])
	result.append({
		"code": RANGE_ACTION_CODE,
		"label": "拉扯距离（%s → %s）" % [str(RANGE_LABELS.get(cur_range, "近身")), str(RANGE_LABELS.get(next_range, "中距"))],
		"chance": 100,
		"enabled": true,
		"kind": "tactical",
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
	var combat_spells := _combat_spells_for_session(session)
	for s_idx in combat_spells.size():
		var sp: Dictionary = combat_spells[s_idx]
		var mp_cost := int(sp.get("mp_cost", 0))
		var san_cost := int(sp.get("san_cost", 0))
		var has_res: bool = int(session.get("mp")) >= mp_cost and int(session.get("sanity")) >= san_cost
		var is_heal_only := int(sp.get("heal", 0)) > 0 and str(sp.get("damage", "")).is_empty() and int(sp.get("guard_bonus", 0)) <= 0
		var can_use: bool = has_res and (not is_heal_only or int(session.hp) < int(session.max_hp))
		result.append({
			"code": SPELL_ACTION_BASE + s_idx,
			"label": "法术 · %s（MP %d / SAN %d）" % [str(sp.get("name", sp.get("id", ""))), mp_cost, san_cost],
			"chance": 100,
			"enabled": can_use,
			"kind": "spell",
			"spell_id": str(sp.get("id", "")),
			"mp_cost": mp_cost,
			"san_cost": san_cost,
			"color": str(sp.get("color", "#b8955a")),
		})
	return result


static func cast_spell(session: Object, state: Dictionary, spell_id: String, rng: RandomNumberGenerator) -> Dictionary:
	if state.is_empty():
		return {"ok": false, "error": "当前不在战斗中。"}
	var sid := spell_id.strip_edges()
	var spell: Dictionary = SpellCatalogRef.get_spell(sid)
	if spell.is_empty():
		return {"ok": false, "error": "未知法术：%s" % sid}
	if session.has_method("knows_spell") and not session.knows_spell(sid):
		return {"ok": false, "error": "尚未掌握法术「%s」。" % str(spell.get("name", sid))}
	var mp_cost := int(spell.get("mp_cost", 0))
	var san_cost := int(spell.get("san_cost", 0))
	if int(session.get("mp")) < mp_cost:
		return {"ok": false, "error": "魔法值不足（需要 %d，当前 %d）。" % [mp_cost, int(session.get("mp"))]}
	if int(session.get("sanity")) < san_cost:
		return {"ok": false, "error": "理智不足（需要 %d，当前 %d）。" % [san_cost, int(session.get("sanity"))]}
	var is_heal_only := int(spell.get("heal", 0)) > 0 and str(spell.get("damage", "")).is_empty() and int(spell.get("guard_bonus", 0)) <= 0
	if is_heal_only and session.hp >= session.max_hp:
		return {"ok": false, "error": "生命值已满，无需施放治疗秘仪。"}
	return _resolve_spell_cast(session, state, spell, rng)


static func _resolve_spell_cast(session: Object, state: Dictionary, spell: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var enemy: Dictionary = state["enemy"]
	var log_lines: Array[String] = []
	var wound := {}
	var healed := 0
	var damage_dealt := 0
	var ward_added := 0
	var weakness_triggered := false

	var sp_name := str(spell.get("name", spell.get("id", "秘术")))
	var mp_cost := int(spell.get("mp_cost", 0))
	var san_cost := int(spell.get("san_cost", 0))
	session.mp = maxi(0, int(session.mp) - mp_cost)
	session.sanity = maxi(0, int(session.sanity) - san_cost)
	var cost_text := "MP −%d" % mp_cost
	if san_cost > 0:
		cost_text += "，SAN −%d" % san_cost
	log_lines.append("施放「%s」（%s）。" % [sp_name, cost_text])

	var dmg_expr := str(spell.get("damage", "")).strip_edges()
	if not dmg_expr.is_empty() and valid_dice_expr(dmg_expr):
		_ensure_tactical_state(state)
		var st: Dictionary = state["enemy_statuses"]
		var raw_dmg := maxi(1, roll_dice_expr(dmg_expr, rng, false))
		var vs_w := str(spell.get("vs_weakness", "")).strip_edges().to_lower()
		var enemy_weaknesses: Array = enemy.get("weakness", [])
		if not vs_w.is_empty() and enemy_weaknesses.has(vs_w):
			weakness_triggered = true
			raw_dmg = maxi(raw_dmg + 2, ceili(float(raw_dmg) * 1.5))
			st["exposed_turns"] = maxi(int(st.get("exposed_turns", 0)), 2)
			if vs_w in ["elder_sign", "silver", "magic"]:
				st["stun_turns"] = maxi(int(st.get("stun_turns", 0)), 1)
				state["enemy_stunned"] = true
				log_lines.append("弱点共鸣！%s陷入破防与眩晕，蓄力动作被打断！" % enemy["name"])
		elif int(st.get("exposed_turns", 0)) > 0:
			raw_dmg = ceili(float(raw_dmg) * 1.25)
		damage_dealt = raw_dmg
		enemy["hp"] = maxi(0, int(enemy["hp"]) - damage_dealt)
		var note := "（无视物理抗性%s）" % ("、克制弱点！" if weakness_triggered else "")
		log_lines.append("「%s」命中%s，造成 %d 点秘术伤害%s（对方剩余 %d）。" % [
			sp_name, enemy["name"], damage_dealt, note, int(enemy["hp"]),
		])
		if str(spell.get("effect", "")) == "stun_damage":
			st["stun_turns"] = maxi(int(st.get("stun_turns", 0)), 1)
			state["enemy_stunned"] = true
			log_lines.append("%s的意识陷入震慑，暂时无法反击！" % enemy["name"])
		state["enemy_statuses"] = st

	var guard_bonus := int(spell.get("guard_bonus", 0))
	if guard_bonus > 0:
		ward_added = guard_bonus
		state["ward_armor"] = int(state.get("ward_armor", 0)) + guard_bonus
		log_lines.append("秘术护盾生效：护甲 +%d（当前法术护甲 %d）。" % [guard_bonus, int(state["ward_armor"])])

	var effect := str(spell.get("effect", ""))
	if effect == "ward_and_seal":
		_ensure_tactical_state(state)
		state["elder_sign_active"] = true
		enemy["brawl"] = maxi(10, int(enemy["brawl"]) - 10)
		var wst: Dictionary = state["enemy_statuses"]
		if (enemy.get("weakness", []) as Array).has("elder_sign"):
			wst["stun_turns"] = maxi(int(wst.get("stun_turns", 0)), 1)
			state["enemy_stunned"] = true
			log_lines.append("旧印辉光灼烧弱点，强行压制并打断了%s的蓄力！" % enemy["name"])
		else:
			log_lines.append("旧印辉光压制了%s的攻势。" % enemy["name"])
		state["enemy_statuses"] = wst
	elif effect == "san_shield":
		state["mind_shield_active"] = true

	var heal_val := int(spell.get("heal", 0))
	if heal_val > 0:
		healed = mini(session.max_hp - session.hp, heal_val)
		session.hp += healed
		log_lines.append("秘仪止血愈创，恢复 %d 点生命。" % healed)

	if int(enemy["hp"]) <= 0:
		state["log"].append_array(log_lines)
		return {
			"ok": true,
			"outcome": "win",
			"destination": state["win"],
			"wound": wound,
			"healed": healed,
			"damage_dealt": damage_dealt,
			"ward_added": ward_added,
			"weakness_triggered": weakness_triggered,
			"mp_spent": mp_cost,
			"san_spent": san_cost,
			"spell": spell.duplicate(true),
			"log_entries": log_lines,
		}

	if int(session.sanity) <= 0:
		log_lines.append("秘术反噬耗尽了最后的理智。")
		state["log"].append_array(log_lines)
		return {
			"ok": true,
			"outcome": "lose",
			"destination": state["lose"],
			"wound": wound,
			"healed": healed,
			"damage_dealt": damage_dealt,
			"ward_added": ward_added,
			"weakness_triggered": weakness_triggered,
			"mp_spent": mp_cost,
			"san_spent": san_cost,
			"spell": spell.duplicate(true),
			"log_entries": log_lines,
		}

	_ensure_tactical_state(state)
	var c_st: Dictionary = state["enemy_statuses"]
	if bool(state.get("enemy_stunned", false)) or int(c_st.get("stun_turns", 0)) > 0:
		c_st["stun_turns"] = maxi(0, int(c_st.get("stun_turns", 0)) - 1)
		state["enemy_stunned"] = int(c_st["stun_turns"]) > 0
		state["enemy_statuses"] = c_st
		log_lines.append("%s仍处于震慑状态，错过了反击。" % enemy["name"])
	else:
		var effective_guard := _effective_armor_guard(session, state)
		var atk := _enemy_attack_with_state(session, state, enemy, effective_guard, rng, log_lines)
		if not atk["wound"].is_empty():
			wound = atk["wound"]
		if atk["defeated"]:
			state["log"].append_array(log_lines)
			return {
				"ok": true,
				"outcome": "lose",
				"destination": state["lose"],
				"wound": wound,
				"healed": healed,
				"damage_dealt": damage_dealt,
				"ward_added": ward_added,
				"weakness_triggered": weakness_triggered,
				"mp_spent": mp_cost,
				"san_spent": san_cost,
				"spell": spell.duplicate(true),
				"log_entries": log_lines,
			}

	if _tick_enemy_statuses(state, enemy, rng, log_lines):
		state["log"].append_array(log_lines)
		return {
			"ok": true,
			"outcome": "win",
			"destination": state["win"],
			"wound": wound,
			"healed": healed,
			"damage_dealt": damage_dealt,
			"ward_added": ward_added,
			"weakness_triggered": weakness_triggered,
			"mp_spent": mp_cost,
			"san_spent": san_cost,
			"spell": spell.duplicate(true),
			"log_entries": log_lines,
		}

	state["log"].append_array(log_lines)
	state["round"] = int(state["round"]) + 1
	state["enemy_intent"] = compute_enemy_intent(state)
	return {
		"ok": true,
		"outcome": "ongoing",
		"destination": "",
		"wound": wound,
		"healed": healed,
		"damage_dealt": damage_dealt,
		"ward_added": ward_added,
		"weakness_triggered": weakness_triggered,
		"mp_spent": mp_cost,
		"san_spent": san_cost,
		"spell": spell.duplicate(true),
		"log_entries": log_lines,
	}


static func _effective_armor_guard(session: Object, state: Dictionary) -> int:
	var base_guard: int = session.armor_guard()
	var ward := int(state.get("ward_armor", 0))
	return base_guard + ward


static func _is_fire_weapon(weapon: Dictionary) -> bool:
	var wname := str(weapon.get("name", ""))
	if str(weapon.get("damage_type", "")).to_lower() == "fire":
		return true
	for token in ["火把", "燃烧", "火焰", "信号枪", "炸药", "手榴弹", "爆破"]:
		if wname.contains(token):
			return true
	return false


static func _apply_weapon_damage_to_enemy(weapon: Dictionary, raw_dmg: int, enemy: Dictionary, log_notes: Array[String], state: Dictionary = {}) -> int:
	var dmg := raw_dmg
	var weaknesses: Array = enemy.get("weakness", [])
	var is_fire := _is_fire_weapon(weapon)
	var is_silver := str(weapon.get("damage_type", "")).to_lower() == "silver" or str(weapon.get("name", "")).contains("银")
	var st: Dictionary = state.get("enemy_statuses", {}) if not state.is_empty() else {}
	if is_fire and weaknesses.has("fire"):
		dmg = maxi(dmg + 2, ceili(float(dmg) * 1.5))
		log_notes.append("火焰命中弱点·灼烧2回合")
		if not state.is_empty():
			st["burn_turns"] = maxi(int(st.get("burn_turns", 0)), 2)
			state["enemy_statuses"] = st
	elif is_silver and (weaknesses.has("silver") or weaknesses.has("elder_sign")):
		dmg = maxi(dmg + 2, ceili(float(dmg) * 1.5))
		log_notes.append("银质/圣印弱点·破防")
		if not state.is_empty():
			st["exposed_turns"] = maxi(int(st.get("exposed_turns", 0)), 2)
			st["stun_turns"] = maxi(int(st.get("stun_turns", 0)), 1)
			state["enemy_stunned"] = true
			state["enemy_statuses"] = st
	elif bool(enemy.get("resist_mundane", false)) and not is_fire:
		dmg = maxi(1, floori(float(dmg) / 2.0))
		log_notes.append("常规武器抗性减半")
	if not state.is_empty() and int(st.get("exposed_turns", 0)) > 0:
		dmg = ceili(float(dmg) * 1.25)
		log_notes.append("破防增伤")
	var dealt := maxi(0, dmg - int(enemy["armor"]))
	enemy["hp"] = maxi(0, int(enemy["hp"]) - dealt)
	return dealt


static func _tick_if_supported(session: Object, skill: String) -> void:
	if session.has_method("mark_skill_ticked"):
		session.mark_skill_ticked(skill)


static func step(session: Object, state: Dictionary, code: int, rng: RandomNumberGenerator) -> Dictionary:
	var avail := actions(session, state)
	var matched_action := {}
	for item in avail:
		if int(item["code"]) == code and bool(item["enabled"]):
			matched_action = item
			break
	if matched_action.is_empty():
		return {"ok": false}

	if code >= SPELL_ACTION_BASE and str(matched_action.get("kind", "")) == "spell":
		return cast_spell(session, state, str(matched_action.get("spell_id", "")), rng)

	var enemy: Dictionary = state["enemy"]
	var weapon: Dictionary = session.active_weapon()
	sync_weapon_ammo(state, weapon)
	_ensure_tactical_state(state)
	var armor_guard: int = _effective_armor_guard(session, state)
	var log_lines: Array[String] = []
	var wound := {}
	var healed := 0

	if code == 0:
		var w_skill := str(weapon.get("skill", "brawl"))
		if w_skill not in ["brawl", "throw", "firearms"]:
			w_skill = "brawl"
		if w_skill == "firearms" and int(state.get("ammo_max", -1)) > 0:
			state["ammo_cur"] = maxi(0, int(state.get("ammo_cur", 0)) - 1)
		var p_thresh: int = session.check_threshold({"skill": w_skill, "difficulty": "regular"})
		var p_roll := roll_d100(rng, p_thresh)
		var hit := false
		if w_skill == "firearms":
			hit = p_roll["success"]
			if not hit:
				log_lines.append("射击未中（%02d/%02d，余弹 %d/%d）。" % [p_roll["roll"], p_thresh, int(state.get("ammo_cur", 0)), int(state.get("ammo_max", 0))])
		else:
			var e_def := roll_d100(rng, int(enemy["dodge"]))
			hit = p_roll["success"] and (not e_def["success"] or LEVEL_RANK[p_roll["level"]] > LEVEL_RANK[e_def["level"]])
			if not p_roll["success"]:
				log_lines.append("你的攻击落空（%02d/%02d）。" % [p_roll["roll"], p_thresh])
			elif not hit:
				log_lines.append("%s闪开了你的攻击（%02d vs 闪避 %02d）。" % [enemy["name"], p_roll["roll"], e_def["roll"]])
		if p_roll["success"]:
			_tick_if_supported(session, w_skill)
		if hit:
			var dmg := _player_damage(weapon, w_skill, str(p_roll["level"]), session.investigator, rng)
			var notes: Array[String] = []
			var dealt := _apply_weapon_damage_to_enemy(weapon, dmg, enemy, notes, state)
			var note_str := "（%s）" % "、".join(notes) if not notes.is_empty() else ""
			log_lines.append("命中%s（%02d/%02d），造成 %d 点伤害%s（对方剩余 %d）。" % [enemy["name"], p_roll["roll"], p_thresh, dealt, note_str, enemy["hp"]])
			if int(enemy["hp"]) <= 0:
				state["log"].append_array(log_lines)
				return {"ok": true, "outcome": "win", "destination": state["win"], "wound": wound, "healed": healed, "log_entries": log_lines}
		var atk := _enemy_attack_with_state(session, state, enemy, armor_guard, rng, log_lines)
		if not atk["wound"].is_empty():
			wound = atk["wound"]
		if atk["defeated"]:
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}

	elif code == 1:
		var p_thresh: int = session.check_threshold({"skill": "dodge", "difficulty": "regular"})
		var p_roll := roll_d100(rng, p_thresh)
		var e_roll := _roll_enemy_attack_check(enemy, rng, int(state.get("player_cover_turns", 0)) > 0, log_lines)
		if p_roll["success"] and (not e_roll["success"] or LEVEL_RANK[p_roll["level"]] >= LEVEL_RANK[e_roll["level"]]):
			_tick_if_supported(session, "dodge")
			log_lines.append("你成功闪避了%s的攻势（%02d/%02d）。" % [enemy["name"], p_roll["roll"], p_thresh])
		elif e_roll["success"]:
			var atk := _apply_enemy_hit_with_state(session, state, enemy, e_roll, armor_guard, rng, log_lines)
			wound = atk["wound"]
			if atk["defeated"]:
				state["log"].append_array(log_lines)
				return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}
		else:
			log_lines.append("%s的攻击未能命中。" % enemy["name"])

	elif code == 2:
		var p_thresh: int = session.check_threshold({"skill": "brawl", "difficulty": "regular"})
		var p_roll := roll_d100(rng, p_thresh)
		var e_roll := _roll_enemy_attack_check(enemy, rng, int(state.get("player_cover_turns", 0)) > 0, log_lines)
		if p_roll["success"] and (not e_roll["success"] or LEVEL_RANK[p_roll["level"]] > LEVEL_RANK[e_roll["level"]]):
			_tick_if_supported(session, "brawl")
			var melee_weapon := weapon if str(weapon.get("skill", "brawl")) == "brawl" else {}
			var dmg := _player_damage(melee_weapon, "brawl", str(p_roll["level"]), session.investigator, rng)
			var notes: Array[String] = []
			var dealt := _apply_weapon_damage_to_enemy(melee_weapon, dmg, enemy, notes, state)
			var note_str := "（%s）" % "、".join(notes) if not notes.is_empty() else ""
			log_lines.append("反击命中%s（%02d/%02d），造成 %d 点伤害%s（对方剩余 %d）。" % [enemy["name"], p_roll["roll"], p_thresh, dealt, note_str, enemy["hp"]])
			if int(enemy["hp"]) <= 0:
				state["log"].append_array(log_lines)
				return {"ok": true, "outcome": "win", "destination": state["win"], "wound": wound, "healed": healed, "log_entries": log_lines}
		elif e_roll["success"]:
			var atk := _apply_enemy_hit_with_state(session, state, enemy, e_roll, armor_guard, rng, log_lines)
			wound = atk["wound"]
			if atk["defeated"]:
				state["log"].append_array(log_lines)
				return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}
		else:
			log_lines.append("双方交错，均未命中。")

	elif code == 3:
		healed = session.consume_combat_heal()
		log_lines.append("紧急处理伤势，恢复 %d 点生命。" % healed)
		var atk := _enemy_attack_with_state(session, state, enemy, armor_guard, rng, log_lines)
		if not atk["wound"].is_empty():
			wound = atk["wound"]
		if atk["defeated"]:
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}

	elif code == RELOAD_ACTION_CODE:
		state["ammo_cur"] = int(state.get("ammo_max", 6))
		state["player_cover_turns"] = maxi(int(state.get("player_cover_turns", 0)), 1)
		log_lines.append("压低身形迅速装填弹匣（%d/%d），并借掩体降低敌方命中率。" % [int(state["ammo_cur"]), int(state["ammo_max"])])
		var atk := _enemy_attack_with_state(session, state, enemy, armor_guard, rng, log_lines)
		if not atk["wound"].is_empty():
			wound = atk["wound"]
		if atk["defeated"]:
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}

	elif code == COVER_ACTION_CODE:
		state["player_cover_turns"] = 1
		log_lines.append("闪入掩体警戒防御，敌方本次进攻将承受惩罚骰。")
		var atk := _enemy_attack_with_state(session, state, enemy, armor_guard, rng, log_lines)
		if not atk["wound"].is_empty():
			wound = atk["wound"]
		if atk["defeated"]:
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}

	elif code == RANGE_ACTION_CODE:
		var cur_r := str(state.get("range", "close"))
		var nxt_r: String = str(RANGES[(RANGES.find(cur_r) + 1) % RANGES.size()])
		state["range"] = nxt_r
		log_lines.append("调整交战距离：%s → %s。" % [str(RANGE_LABELS.get(cur_r, "近身")), str(RANGE_LABELS.get(nxt_r, "中距"))])
		var atk := _enemy_attack_with_state(session, state, enemy, armor_guard, rng, log_lines)
		if not atk["wound"].is_empty():
			wound = atk["wound"]
		if atk["defeated"]:
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}

	elif code >= 10 and code < SPELL_ACTION_BASE:
		var flee_skills: Array = state.get("flee_skills", DEFAULT_FLEE_SKILLS)
		var f_idx := code - 10
		if f_idx < 0 or f_idx >= flee_skills.size():
			return {"ok": false}
		var f_skill := str(flee_skills[f_idx])
		var p_thresh: int = session.check_threshold({"skill": f_skill, "difficulty": "regular"})
		var p_roll := roll_d100(rng, p_thresh)
		if p_roll["success"]:
			_tick_if_supported(session, f_skill)
			log_lines.append("凭借%s成功脱离战斗（%02d/%02d）。" % [session.skill_label(f_skill), p_roll["roll"], p_thresh])
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "flee", "destination": state["flee"], "wound": wound, "healed": healed, "log_entries": log_lines}
		log_lines.append("尝试%s撤离失败（%02d/%02d）。" % [session.skill_label(f_skill), p_roll["roll"], p_thresh])
		var atk := _enemy_attack_with_state(session, state, enemy, armor_guard, rng, log_lines)
		if not atk["wound"].is_empty():
			wound = atk["wound"]
		if atk["defeated"]:
			state["log"].append_array(log_lines)
			return {"ok": true, "outcome": "lose", "destination": state["lose"], "wound": wound, "healed": healed, "log_entries": log_lines}

	if _tick_enemy_statuses(state, enemy, rng, log_lines):
		state["log"].append_array(log_lines)
		return {"ok": true, "outcome": "win", "destination": state["win"], "wound": wound, "healed": healed, "log_entries": log_lines}

	state["log"].append_array(log_lines)
	state["round"] = int(state["round"]) + 1
	state["enemy_intent"] = compute_enemy_intent(state)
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


static func _enemy_attack_with_state(session: Object, state: Dictionary, enemy: Dictionary, armor_guard: int, rng: RandomNumberGenerator, log_lines: Array[String]) -> Dictionary:
	_ensure_tactical_state(state)
	var st: Dictionary = state["enemy_statuses"]
	if bool(state.get("enemy_stunned", false)) or int(st.get("stun_turns", 0)) > 0:
		st["stun_turns"] = maxi(0, int(st.get("stun_turns", 0)) - 1)
		state["enemy_stunned"] = int(st["stun_turns"]) > 0
		state["enemy_statuses"] = st
		log_lines.append("%s陷入眩晕硬直，错失本回合攻击！" % enemy["name"])
		return {"wound": {}, "defeated": false}
	var e_roll := _roll_enemy_attack_check(enemy, rng, int(state.get("player_cover_turns", 0)) > 0, log_lines)
	if not e_roll["success"]:
		log_lines.append("%s反扑落空（%02d/%02d）。" % [enemy["name"], e_roll["roll"], int(enemy["brawl"])])
		return {"wound": {}, "defeated": false}
	return _apply_enemy_hit_with_state(session, state, enemy, e_roll, armor_guard, rng, log_lines)


static func _apply_enemy_hit_with_state(session: Object, state: Dictionary, enemy: Dictionary, e_roll: Dictionary, armor_guard: int, rng: RandomNumberGenerator, log_lines: Array[String]) -> Dictionary:
	var intent: Dictionary = state.get("enemy_intent", {})
	var is_heavy := bool(intent.get("is_heavy", false))
	var san_threat := int(intent.get("san_threat", 0))
	var extreme: bool = str(e_roll["level"]) in ["extreme", "critical"]
	var raw_dmg := maxi(1, roll_dice_expr(str(enemy["damage"]), rng, extreme))
	if is_heavy:
		raw_dmg += 2
	var blocked := mini(raw_dmg, armor_guard)
	var applied := mini(session.hp, maxi(0, raw_dmg - blocked))
	session.hp -= applied
	var wound := {"applied": applied, "blocked": blocked, "heavy": is_heavy}
	log_lines.append("%s%s命中你（%02d/%02d），生命 −%d%s。" % [
		enemy["name"], "蓄力重击" if is_heavy else "", e_roll["roll"], int(enemy["brawl"]), applied,
		"（护甲抵消 %d）" % blocked if blocked > 0 else "",
	])
	if san_threat > 0 and session.get("sanity") != null:
		var actual_san := maxi(1, floori(float(san_threat) / 2.0)) if bool(state.get("mind_shield_active", false)) else san_threat
		session.sanity = maxi(0, int(session.sanity) - actual_san)
		wound["san_lost"] = actual_san
		log_lines.append("精神侵蚀冲击理智：SAN −%d%s。" % [actual_san, "（精神屏障减半）" if bool(state.get("mind_shield_active", false)) else ""])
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
