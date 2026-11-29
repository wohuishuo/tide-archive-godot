class_name StorySession
extends RefCounted

const Combat = preload("res://scripts/combat_engine.gd")

const SKILL_NAMES := {
	"observe": "观察",
	"reason": "推理",
	"resolve": "意志",
	"fight": "斗殴",
	"agility": "敏捷",
}

const ATTR_NAMES := {
	"str": "力量",
	"con": "体质",
	"siz": "体型",
	"dex": "敏捷",
	"app": "外貌",
	"int": "智力",
	"pow": "意志",
	"edu": "教育",
}

const EXT_SKILLS := {
	"spot_hidden": {"label": "侦查", "base": 25, "fallback": "observe"},
	"listen": {"label": "聆听", "base": 20, "fallback": "observe"},
	"library_use": {"label": "图书馆使用", "base": 20, "fallback": "reason"},
	"occult": {"label": "神秘学", "base": 5, "fallback": "reason"},
	"cthulhu_mythos": {"label": "克苏鲁神话", "base": 0, "fallback": ""},
	"history": {"label": "历史", "base": 5, "fallback": "reason"},
	"psychology": {"label": "心理学", "base": 10, "fallback": "resolve"},
	"persuade": {"label": "说服", "base": 10, "fallback": "resolve"},
	"fast_talk": {"label": "话术", "base": 5, "fallback": "resolve"},
	"intimidate": {"label": "恐吓", "base": 15, "fallback": "resolve"},
	"charm": {"label": "取悦", "base": 15, "fallback": "resolve"},
	"stealth": {"label": "潜行", "base": 20, "fallback": "agility"},
	"dodge": {"label": "闪避", "base": 0, "fallback": "agility"},
	"climb": {"label": "攀爬", "base": 20, "fallback": "agility"},
	"jump": {"label": "跳跃", "base": 20, "fallback": "agility"},
	"swim": {"label": "游泳", "base": 20, "fallback": "agility"},
	"brawl": {"label": "斗殴", "base": 25, "fallback": "fight"},
	"throw": {"label": "投掷", "base": 20, "fallback": "fight"},
	"firearms": {"label": "射击", "base": 20, "fallback": "fight"},
	"first_aid": {"label": "急救", "base": 30, "fallback": "reason"},
	"medicine": {"label": "医学", "base": 1, "fallback": "reason"},
	"locksmith": {"label": "锁匠", "base": 1, "fallback": "observe"},
	"mechanical_repair": {"label": "机械维修", "base": 10, "fallback": "reason"},
	"navigate": {"label": "导航", "base": 10, "fallback": "observe"},
	"track": {"label": "追踪", "base": 10, "fallback": "observe"},
}

const AUTO_ALTERNATIVES := {
	"agility": ["dodge", "stealth", "climb", "jump"],
	"fight": ["brawl", "throw", "intimidate"],
	"observe": ["spot_hidden", "listen", "track"],
	"reason": ["library_use", "occult", "history"],
	"resolve": ["psychology", "persuade", "fast_talk", "charm"],
}

const COMBAT_SKILLS := ["fight", "brawl", "firearms", "throw"]
const PHYSICAL_SKILLS := ["fight", "agility", "brawl", "dodge", "climb", "jump", "swim", "stealth", "throw", "firearms"]

const BASE_HP := 10
const BASE_FIGHT := 35
const BASE_AGILITY := 50
const SNAPSHOT_VERSION := 2
const DIFFICULTY_DIVISORS := {"regular": 1.0, "hard": 2.0, "extreme": 5.0}
const MADNESS_TABLE := [
	{"title": "失忆片段", "text": "刚才几分钟的经过像被水冲淡的墨迹一样整段消失，只剩指尖按在纸角的压痕。"},
	{"title": "器物疑惧", "text": "每次听见纸页翻动或门锁轻响，你都怀疑阴影后面还有另一道目光正在靠近。"},
	{"title": "偏执复核", "text": "你忍不住一遍遍核对已经写下的字句，生怕移开视线后页码就会自行调换。"},
	{"title": "惊悸眩晕", "text": "耳边嗡鸣不止，呼吸急促得几乎握不住笔，眼前墙面与桌面都在轻微倾斜。"},
	{"title": "失语震颤", "text": "你想出声记下眼前所见，喉咙却像被潮气堵住，手指仍止不住地发抖。"},
	{"title": "幻听回响", "text": "屋里安静下来以后，先前的声响仍在走廊尽头反复回荡，一时分不清哪句是真的。"},
	{"title": "强迫秩序", "text": "你必须先把随身物件与笔记按次序摆正，否则胸口翻涌的不安便会越压越紧。"},
	{"title": "逃避冲动", "text": "你的视线总不受控制地飘向最近的门框与楼梯，只想立刻转身离开这里。"},
]

var story: Dictionary = {}
var investigator: Dictionary = {}
var sanity: int = 100
var scene_sanity_loss: int = 0
var max_hp: int = BASE_HP
var hp: int = BASE_HP
var luck: int = 50
var max_luck: int = 50
var active_madness: Dictionary = {}
var equipment_id := ""
var last_wound: Dictionary = {}
var clues: Array = []
var history: Array = []
var last_result: Dictionary = {}
var active_event: Dictionary = {}
var encounters: Array[Dictionary] = []
var timeline_log: Array = []
var scene_id: String = ""
var elapsed_minutes: int = 0
var trust: Dictionary = {}
var deductions: Array = []
var _deductions: Dictionary = {}

var _rng := RandomNumberGenerator.new()
var _scenes: Dictionary = {}
var _visited: Dictionary = {}
var _trust_actions: Dictionary = {}
var _remaining_events: Array = []
var _equipment: Dictionary = {}
var _pack: Dictionary = {}
var _taken_sources: Dictionary = {}
var _pending: Dictionary = {}
var _action_log: Array[int] = []
var _weapon_id: String = ""
var _armor_id: String = ""
var _consumed_actions: Dictionary = {}
var _ignore_consumed: bool = false
var _fired_timeline: Dictionary = {}
var _new_timeline_events: Array = []
var _combat: Dictionary = {}
var _milestones: Array[String] = []
var _current_chapter: String = ""
var _scene_extra_text: String = ""


func start(new_story: Dictionary, new_investigator: Dictionary, seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
		seed_value = _rng.seed
	_start_seeded(new_story, new_investigator, seed_value)


func current() -> Dictionary:
	var scene: Dictionary = _scenes.get(scene_id, {})
	if scene.is_empty():
		return {}
	var extra_parts: PackedStringArray = []
	if clock_enabled() and scene.has("time_text"):
		var now := _unwrapped_clock_minutes()
		for entry: Variant in scene["time_text"]:
			if entry is Dictionary and _time_matches(entry, now):
				var t := str(entry.get("text", ""))
				if not t.is_empty():
					extra_parts.append(t)
	if not _scene_extra_text.is_empty():
		extra_parts.append(_scene_extra_text)
	if not extra_parts.is_empty():
		var copy := scene.duplicate()
		copy["text"] = str(scene.get("text", "")) + "\n\n" + "\n\n".join(extra_parts)
		return copy
	return scene


func max_sanity() -> int:
	return maxi(0, 99 - int(investigator.get("skills_ext", {}).get("cthulhu_mythos", 0)))


func skill_value(key: String) -> int:
	if key == "sanity":
		return sanity
	if key == "luck":
		return luck
	if ATTR_NAMES.has(key):
		return int(investigator.get("attributes", {}).get(key, 50))
	if SKILL_NAMES.has(key):
		var fallback_base := BASE_FIGHT if key == "fight" else (BASE_AGILITY if key == "agility" else 50)
		return int(investigator.get("skills", {}).get(key, fallback_base))
	if EXT_SKILLS.has(key):
		var ext: Dictionary = investigator.get("skills_ext", {})
		if ext.has(key):
			return int(ext[key])
		var fb := str(EXT_SKILLS[key]["fallback"])
		var skills: Dictionary = investigator.get("skills", {})
		if not fb.is_empty() and skills.has(fb):
			return int(skills[fb])
		if key == "dodge":
			return floori(float(investigator.get("attributes", {}).get("dex", 50)) / 2.0)
		return int(EXT_SKILLS[key]["base"])
	return 50


func skill_label(key: String) -> String:
	if key == "sanity":
		return "理智"
	if key == "luck":
		return "幸运"
	if SKILL_NAMES.has(key):
		return SKILL_NAMES[key]
	if EXT_SKILLS.has(key):
		return str(EXT_SKILLS[key]["label"])
	if ATTR_NAMES.has(key):
		return ATTR_NAMES[key]
	return key


func clock_enabled() -> bool:
	return story.has("clock_start")


func clock_minutes() -> int:
	return posmod(_unwrapped_clock_minutes(), 1440)


func clock_text() -> String:
	if not clock_enabled():
		return ""
	var m := clock_minutes()
	return "%02d:%02d" % [m / 60, m % 60]


func take_new_timeline_events() -> Array:
	var out := _new_timeline_events.duplicate(true)
	_new_timeline_events.clear()
	return out


func loadout_enabled() -> bool:
	return bool(story.get("loadout", false))


static func _item_slot(item: Dictionary) -> String:
	if item.has("slot"):
		return str(item["slot"])
	if item.has("damage") or str(item.get("skill", "")) in ["brawl", "throw", "firearms"] or int(item.get("fight_bonus", 0)) > 0:
		return "weapon"
	if int(item.get("guard", 0)) > 0:
		return "armor"
	if int(item.get("heal", 0)) > 0:
		return "medical"
	return "tool"


func active_weapon() -> Dictionary:
	if loadout_enabled():
		return _equipment.get(_weapon_id, {})
	var eq := equipment()
	return eq if not eq.is_empty() and _item_slot(eq) == "weapon" else {}


func active_armor() -> Dictionary:
	if loadout_enabled():
		return _equipment.get(_armor_id, {})
	var eq := equipment()
	return eq if not eq.is_empty() and _item_slot(eq) == "armor" else {}


func armor_guard() -> int:
	if loadout_enabled():
		return int(active_armor().get("guard", 0))
	return int(equipment().get("guard", 0))


func loadout() -> Dictionary:
	var pack_list: Array[Dictionary] = []
	for item_id: String in _pack:
		if not loadout_enabled() and item_id == equipment_id:
			continue
		if _equipment.has(item_id):
			pack_list.append({"item": _equipment[item_id].duplicate(true), "charges": int(_pack[item_id])})
	if not story.has("pack_slots") and not loadout_enabled() and not equipment_id.is_empty():
		var eq := equipment()
		if _item_slot(eq) not in ["weapon", "armor"]:
			pack_list.append({"item": eq.duplicate(true), "charges": 1 if int(eq.get("heal", 0)) > 0 else 0})
	return {
		"weapon": active_weapon().duplicate(true),
		"armor": active_armor().duplicate(true),
		"pack": pack_list,
	}


func loadout_actions() -> Array[Dictionary]:
	if not loadout_enabled():
		return []
	var result: Array[Dictionary] = []
	var pack_full := story.has("pack_slots") and _pack.size() >= int(story.pack_slots)
	if not _weapon_id.is_empty() and _equipment.has(_weapon_id):
		result.append({
			"code": result.size(),
			"label": "收起武器：%s" % str(_equipment[_weapon_id].get("name", _weapon_id)),
			"enabled": not pack_full,
			"_kind": "stow_weapon",
			"_id": _weapon_id,
		})
	if not _armor_id.is_empty() and _equipment.has(_armor_id):
		result.append({
			"code": result.size(),
			"label": "脱下护甲：%s" % str(_equipment[_armor_id].get("name", _armor_id)),
			"enabled": not pack_full,
			"_kind": "stow_armor",
			"_id": _armor_id,
		})
	for item_id: String in _pack:
		if not _equipment.has(item_id):
			continue
		var item: Dictionary = _equipment[item_id]
		var slot := _item_slot(item)
		if slot == "weapon":
			result.append({
				"code": result.size(),
				"label": "装备武器：%s" % str(item.get("name", item_id)),
				"enabled": true,
				"_kind": "equip_weapon",
				"_id": item_id,
			})
		elif slot == "armor":
			result.append({
				"code": result.size(),
				"label": "穿上护甲：%s" % str(item.get("name", item_id)),
				"enabled": true,
				"_kind": "equip_armor",
				"_id": item_id,
			})
		elif int(item.get("heal", 0)) > 0:
			result.append({
				"code": result.size(),
				"label": "使用 %s 治疗" % str(item.get("name", item_id)),
				"enabled": hp < max_hp and int(_pack[item_id]) > 0,
				"_kind": "heal",
				"_id": item_id,
			})
	return result


func apply_loadout_action(code: int) -> bool:
	if not loadout_enabled() or not _pending.is_empty() or in_combat():
		return false
	if not current().get("ending", "").is_empty():
		return false
	var actions := loadout_actions()
	if code < 0 or code >= actions.size():
		return false
	var act: Dictionary = actions[code]
	if not bool(act["enabled"]):
		return false
	var item_id := str(act["_id"])
	match str(act["_kind"]):
		"stow_weapon":
			_pack[item_id] = 0
			_weapon_id = ""
			if equipment_id == item_id:
				equipment_id = _armor_id
		"stow_armor":
			_pack[item_id] = 0
			_armor_id = ""
			if equipment_id == item_id:
				equipment_id = _weapon_id
		"equip_weapon":
			_pack.erase(item_id)
			if not _weapon_id.is_empty():
				_pack[_weapon_id] = 0
			_weapon_id = item_id
			equipment_id = item_id
		"equip_armor":
			_pack.erase(item_id)
			if not _armor_id.is_empty():
				_pack[_armor_id] = 0
			_armor_id = item_id
			if equipment_id.is_empty():
				equipment_id = item_id
		"heal":
			var restored_hp := mini(max_hp - hp, int(_equipment[item_id].get("heal", 0)))
			hp += restored_hp
			_pack[item_id] = int(_pack[item_id]) - 1
			if int(_pack[item_id]) <= 0:
				_pack.erase(item_id)
			_add_milestone("治疗：生命 +%d" % restored_hp)
		_:
			return false
	_action_log.append(-100 - code)
	return true


func matching_tools(skill: String) -> Array[Dictionary]:
	var seen := {}
	var held_ids: Array[String] = []
	for id: String in [equipment_id, _weapon_id, _armor_id]:
		if not id.is_empty() and not seen.has(id):
			seen[id] = true
			held_ids.append(id)
	for id: String in _pack:
		if not seen.has(id):
			seen[id] = true
			held_ids.append(id)
	var matches: Array[Dictionary] = []
	for id: String in held_ids:
		if not _equipment.has(id):
			continue
		var item: Dictionary = _equipment[id]
		var tags: Variant = item.get("skill_tags", [])
		if tags is Array and tags.has(skill):
			matches.append(item.duplicate(true))
	return matches


func is_consumed(sid: String, index: int) -> bool:
	if _ignore_consumed:
		return false
	return _consumed_actions.get(sid, {}).has(index)


func visible_choices() -> Array[Dictionary]:
	_check_anti_deadlock()
	var result: Array[Dictionary] = []
	var choices: Array = current().get("choices", [])
	for i in choices.size():
		var c: Dictionary = choices[i]
		var reasons := lock_reasons(c)
		result.append({
			"index": i,
			"choice": c,
			"available": reasons.is_empty(),
			"consumed": is_consumed(scene_id, i),
			"reasons": reasons,
		})
	return result


func check_options(choice: Dictionary) -> Array[Dictionary]:
	if not choice.has("check"):
		return []
	var check: Dictionary = choice["check"]
	var primary_skill := str(check["skill"])
	var default_diff := str(check.get("difficulty", ""))
	var options: Array[Dictionary] = [{
		"slot": 0,
		"skill": primary_skill,
		"label": str(check.get("label", skill_label(primary_skill))),
		"chance": check_threshold(check),
		"difficulty": default_diff,
		"_check": check.duplicate(true),
	}]
	if check.has("alternatives"):
		var alts: Array = check["alternatives"]
		var limit := mini(4, alts.size())
		for i in limit:
			var alt: Dictionary = alts[i]
			var alt_skill := str(alt["skill"])
			var alt_check := check.duplicate(true)
			alt_check["skill"] = alt_skill
			if alt.has("difficulty"):
				alt_check["difficulty"] = alt["difficulty"]
				alt_check.erase("dc")
			elif alt.has("dc"):
				alt_check["dc"] = alt["dc"]
				alt_check.erase("difficulty")
			if alt.has("fail"):
				alt_check["fail"] = alt["fail"]
			if alt.has("great"):
				alt_check["great"] = alt["great"]
			var opt := {
				"slot": options.size(),
				"skill": alt_skill,
				"label": str(alt.get("label", skill_label(alt_skill))),
				"chance": check_threshold(alt_check),
				"difficulty": str(alt_check.get("difficulty", "")),
				"_check": alt_check,
			}
			if alt.has("to"):
				opt["_to"] = str(alt["to"])
			if alt.has("minutes"):
				opt["_minutes"] = int(alt["minutes"])
			options.append(opt)
	else:
		var primary_val := skill_value(primary_skill)
		for alt_skill: String in AUTO_ALTERNATIVES.get(primary_skill, []):
			if options.size() >= 5:
				break
			if skill_value(alt_skill) == primary_val:
				continue
			var alt_check := check.duplicate(true)
			alt_check["skill"] = alt_skill
			options.append({
				"slot": options.size(),
				"skill": alt_skill,
				"label": skill_label(alt_skill),
				"chance": check_threshold(alt_check),
				"difficulty": default_diff,
				"_check": alt_check,
			})
	return options


func recap() -> Dictionary:
	var chapter := str(current().get("chapter", ""))
	if chapter.is_empty():
		chapter = _current_chapter
	var authored := str(story.get("chapter_recaps", {}).get(chapter, ""))
	var count := mini(6, _milestones.size())
	var recent: Array[String] = []
	for i in range(_milestones.size() - count, _milestones.size()):
		recent.append(_milestones[i])
	return {
		"chapter": chapter,
		"authored": authored,
		"recent": recent,
	}


func in_combat() -> bool:
	return not _combat.is_empty()


func combat_state() -> Dictionary:
	if _combat.is_empty():
		return {}
	return {
		"enemy": {
			"name": str(_combat["enemy"]["name"]),
			"hp": int(_combat["enemy"]["hp"]),
			"max_hp": int(_combat["enemy"]["max_hp"]),
		},
		"round": int(_combat["round"]),
		"log": _combat["log"].duplicate(),
	}


func combat_medical_info() -> Dictionary:
	if not equipment_id.is_empty() and _equipment.has(equipment_id):
		var eq: Dictionary = _equipment[equipment_id]
		if int(eq.get("heal", 0)) > 0:
			var ch := int(_pack.get(equipment_id, 1)) if story.has("pack_slots") else 1
			if ch > 0:
				return {"id": equipment_id, "name": str(eq.get("name", equipment_id)), "heal": int(eq["heal"]), "charges": ch}
	for id: String in _pack:
		if _equipment.has(id):
			var item: Dictionary = _equipment[id]
			if int(item.get("heal", 0)) > 0 and int(_pack[id]) > 0:
				return {"id": id, "name": str(item.get("name", id)), "heal": int(item["heal"]), "charges": int(_pack[id])}
	return {}


func consume_combat_heal() -> int:
	var med := combat_medical_info()
	if med.is_empty() or hp >= max_hp:
		return 0
	var id := str(med["id"])
	var restored := mini(max_hp - hp, int(med["heal"]))
	hp += restored
	if story.has("pack_slots") or loadout_enabled() or _pack.has(id):
		_pack[id] = int(_pack.get(id, 1)) - 1
		if int(_pack[id]) <= 0:
			_pack.erase(id)
			if equipment_id == id:
				equipment_id = _weapon_id if not _weapon_id.is_empty() else _armor_id
	elif equipment_id == id:
		equipment_id = ""
	if restored > 0:
		_add_milestone("战时急救：生命 +%d" % restored)
	return restored


func combat_actions() -> Array[Dictionary]:
	return Combat.actions(self, _combat)


func apply_combat_action(code: int) -> bool:
	if not in_combat():
		return false
	var res: Dictionary = Combat.step(self, _combat, code, _rng)
	if not bool(res.get("ok", false)):
		return false
	_action_log.append(-200 - code)
	var wound: Dictionary = res.get("wound", {})
	if not wound.is_empty():
		last_wound = wound.duplicate()
		if int(wound.get("applied", 0)) > 0:
			_add_milestone("受伤：生命 −%d" % int(wound["applied"]))
	var outcome := str(res.get("outcome", "ongoing"))
	if outcome == "ongoing":
		return true
	var final_wound := last_wound.duplicate()
	var record: Dictionary = _combat["record"]
	record["combat_log"] = _combat["log"].duplicate()
	record["combat_outcome"] = outcome
	var dest := str(res.get("destination", ""))
	_combat = {}
	if outcome == "lose":
		_enter(dest)
		if not final_wound.is_empty():
			last_wound = {
				"applied": int(last_wound.get("applied", 0)) + int(final_wound.get("applied", 0)),
				"blocked": int(last_wound.get("blocked", 0)) + int(final_wound.get("blocked", 0)),
			}
		if sanity <= 0 and str(current().get("ending", "")).is_empty():
			var mad_id: String = str(story.get("mad_scene", ""))
			if not mad_id.is_empty() and _scenes.has(mad_id) and mad_id != scene_id:
				_enter(mad_id)
			else:
				_enter_synthetic("__lost")
		_trigger_madness_if_needed()
		if not last_wound.is_empty():
			record["damage"] = last_wound.duplicate()
		history.append(record)
		_check_anti_deadlock()
	else:
		_enter_and_finalize(dest, record)
	return true


func available(choice: Dictionary) -> bool:
	return lock_reasons(choice).is_empty()


func lock_reasons(choice: Dictionary) -> PackedStringArray:
	var reasons := PackedStringArray()
	if sanity < int(choice.get("min_sanity", 0)):
		reasons.append("理智不足：需要 %d" % int(choice.min_sanity))
	if hp < int(choice.get("min_hp", 0)):
		reasons.append("生命值不足：需要 %d" % int(choice.min_hp))
	var required_gear: String = choice.get("requires_gear", "")
	var has_gear := (equipment_id == required_gear) or (loadout_enabled() and (_weapon_id == required_gear or _armor_id == required_gear))
	if not required_gear.is_empty() and not has_gear:
		reasons.append("需要装备：%s" % _equipment.get(required_gear, {}).get("name", required_gear))
	if choice.get("treat", false) and not can_treat():
		reasons.append("需要受伤并携带治疗装备")
	for clue in missing_clues(choice):
		reasons.append("缺少线索：%s" % clue)
	var action_minutes := int(choice["minutes"]) if choice.has("minutes") else int(story.get("default_minutes", 0))
	var finish := elapsed_minutes + action_minutes
	if story.has("time_limit") and finish > int(story.time_limit):
		reasons.append("时间不足：限时 %d 分钟" % int(story.time_limit))
	if choice.has("max_elapsed") and finish > int(choice.max_elapsed):
		reasons.append("已错过时机：须在 %d 分钟内完成" % int(choice.max_elapsed))
	if clock_enabled():
		var now := _unwrapped_clock_minutes()
		if choice.has("after"):
			var a := _unwrap_target_minutes(str(choice["after"]))
			if a >= 0 and now < a:
				reasons.append("需在 %s 后进行" % str(choice["after"]))
		if choice.has("before"):
			var b := _unwrap_target_minutes(str(choice["before"]))
			if b >= 0 and now >= b:
				reasons.append("已过 %s 期限" % str(choice["before"]))
	for contact_id: String in choice.get("requires_trust", {}):
		var minimum := int(choice.requires_trust[contact_id])
		if int(trust.get(contact_id, 0)) < minimum:
			reasons.append("信任不足：%s 需要 %d" % [_contact_name(contact_id), minimum])
	if choice.has("deduce"):
		var info := deduction_info(choice)
		if info.is_empty():
			reasons.append("推论不存在")
		elif info.completed:
			reasons.append("已完成推论：%s" % info.title)
		else:
			for clue: String in info.missing:
				reasons.append("推论缺少线索：%s" % clue)
	if story.has("pack_slots"):
		var required_item: String = choice.get("requires_item", "")
		if not required_item.is_empty() and not _pack.has(required_item):
			reasons.append("缺少随身物品：%s" % _equipment.get(required_item, {}).get("name", required_item))
		if choice.has("take"):
			var item_id: String = choice.take
			if _pack.has(item_id) or (loadout_enabled() and (_weapon_id == item_id or _armor_id == item_id)):
				reasons.append("已携带：%s" % _equipment.get(item_id, {}).get("name", item_id))
			if _take_used(choice):
				reasons.append("此处物品已取走")
			if _pack.size() >= int(story.pack_slots):
				reasons.append("背包已满：最多 %d 件（含手持装备）" % int(story.pack_slots))
		if choice.has("wear"):
			if not _pack.has(choice.wear):
				reasons.append("背包中没有这件装备")
			elif equipment_id == choice.wear or (loadout_enabled() and (_weapon_id == choice.wear or _armor_id == choice.wear)):
				reasons.append("已在使用这件装备")
		if choice.get("stow", false) and equipment_id.is_empty():
			reasons.append("当前没有可收起的装备")
	return reasons


func _take_used(choice: Dictionary) -> bool:
	var choices: Array = current().get("choices", [])
	var index := -1
	for candidate in choices.size():
		if is_same(choices[candidate], choice):
			index = candidate
			break
	return _taken_sources.get(scene_id, {}).has(index)


func inventory_summary() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if loadout_enabled():
		if not _weapon_id.is_empty() and _equipment.has(_weapon_id):
			result.append({"id": _weapon_id, "name": _equipment[_weapon_id].name, "active": true, "charges": 0})
		if not _armor_id.is_empty() and _equipment.has(_armor_id):
			result.append({"id": _armor_id, "name": _equipment[_armor_id].name, "active": true, "charges": 0})
		for item_id: String in _pack:
			if item_id in [_weapon_id, _armor_id] or not _equipment.has(item_id):
				continue
			result.append({"id": item_id, "name": _equipment[item_id].name, "active": false, "charges": int(_pack[item_id])})
		return result
	if story.has("pack_slots"):
		for item_id: String in _pack:
			result.append({"id": item_id, "name": _equipment[item_id].name,
				"active": equipment_id == item_id, "charges": int(_pack[item_id])})
	elif not equipment_id.is_empty():
		result.append({"id": equipment_id, "name": equipment().get("name", equipment_id),
			"active": true, "charges": 1 if int(equipment().get("heal", 0)) > 0 else 0})
	return result


func deduction_info(choice: Dictionary) -> Dictionary:
	var id: String = choice.get("deduce", "")
	if not _deductions.has(id):
		return {}
	var info: Dictionary = _deductions[id].duplicate(true)
	info["completed"] = deductions.has(id)
	var missing := PackedStringArray()
	for clue: String in info.requires_all:
		if not clues.has(clue):
			missing.append(clue)
	info["missing"] = missing
	return info


func _contact_name(id: String) -> String:
	for contact: Dictionary in story.get("contacts", []):
		if contact.id == id:
			return contact.name
	return id


func equipment() -> Dictionary:
	return _equipment.get(equipment_id, {})


func can_treat() -> bool:
	if loadout_enabled():
		return hp < max_hp and not combat_medical_info().is_empty()
	return hp < max_hp and int(equipment().get("heal", 0)) > 0 \
		and (not story.has("pack_slots") or int(_pack.get(equipment_id, 0)) > 0)


func injury_penalty() -> int:
	return mini(25, ceili((max_hp - hp) / 2.0) * 5)


func missing_clues(choice: Dictionary) -> PackedStringArray:
	var missing := PackedStringArray()
	var required: String = choice.get("requires", "")
	if not required.is_empty() and not clues.has(required):
		missing.append(required)
	for clue: String in choice.get("requires_all", []):
		if not clues.has(clue) and not missing.has(clue):
			missing.append(clue)
	return missing


func choose(index: int, slot: int = 0) -> bool:
	if not _pending.is_empty() or in_combat():
		return false
	if not current().get("ending", "").is_empty():
		return false
	_check_anti_deadlock()
	var choices: Array = current().get("choices", [])
	if index < 0 or index >= choices.size():
		return false
	if is_consumed(scene_id, index):
		return false
	var choice: Dictionary = choices[index]
	if not available(choice):
		return false

	var destination := str(choice.get("to", ""))
	if clock_enabled() and choice.has("time_routes"):
		var now := _unwrapped_clock_minutes()
		for entry: Variant in choice["time_routes"]:
			if entry is Dictionary and _time_matches(entry, now):
				destination = str(entry.get("to", destination))
				break

	var action_minutes := int(choice["minutes"]) if choice.has("minutes") else int(story.get("default_minutes", 0))
	var check: Dictionary = {}
	if choice.has("check"):
		if slot == 0:
			check = choice["check"]
		else:
			var opts := check_options(choice)
			if slot < 0 or slot >= opts.size():
				return false
			var chosen_opt: Dictionary = opts[slot]
			check = chosen_opt["_check"]
			if chosen_opt.has("_to"):
				destination = str(chosen_opt["_to"])
			if chosen_opt.has("_minutes"):
				action_minutes = int(chosen_opt["_minutes"])
		if not _scenes.has(destination) or not _scenes.has(str(check["fail"])):
			return false
	elif choice.has("combat"):
		if slot != 0:
			return false
		var c_def: Dictionary = choice["combat"]
		if not _scenes.has(str(c_def.get("win", ""))) or not _scenes.has(str(c_def.get("lose", ""))) or not _scenes.has(str(c_def.get("flee", ""))):
			return false
	else:
		if slot != 0 or not _scenes.has(destination):
			return false

	last_result = {}
	var record := {
		"scene_id": scene_id,
		"title": current().get("title", ""),
		"choice": choice["label"],
		"index": index,
		"slot": slot,
	}
	var fail_destination := destination
	var great_text := ""
	if not check.is_empty():
		last_result = _roll(check)
		if last_result["success"]:
			var outcome := _apply_success_tools_and_great(check, last_result, destination, action_minutes, record)
			destination = str(outcome["destination"])
			action_minutes = int(outcome["minutes"])
			great_text = str(outcome["great_text"])
		else:
			last_result["quality"] = str(last_result["level"])
			fail_destination = str(check["fail"])
		record["roll"] = last_result.duplicate()

	if story.has("pack_slots"):
		if choice.has("take"):
			var item_id: String = choice.take
			var item: Dictionary = _equipment[item_id]
			_pack[item_id] = int(item.get("charges", 1)) if int(item.get("heal", 0)) > 0 else 0
			var taken: Dictionary = _taken_sources.get(scene_id, {})
			taken[index] = true
			_taken_sources[scene_id] = taken
			record["taken"] = item_id
		if choice.has("wear"):
			_equip_item(str(choice.wear))
			record["equipment"] = equipment().get("name", "空手")
		if choice.get("stow", false):
			record["stowed"] = equipment_id
			if loadout_enabled():
				if equipment_id == _weapon_id:
					_weapon_id = ""
				if equipment_id == _armor_id:
					_armor_id = ""
			equipment_id = ""
	if choice.has("equip"):
		_equip_item(str(choice["equip"]))
		record["equipment"] = equipment().get("name", "空手")
	if choice.get("treat", false):
		if loadout_enabled():
			var restored_hp := consume_combat_heal()
			record["healed"] = restored_hp
		else:
			var restored_hp := mini(max_hp - hp, int(equipment()["heal"]))
			hp += restored_hp
			if story.has("pack_slots"):
				_pack[equipment_id] = int(_pack[equipment_id]) - 1
				if int(_pack[equipment_id]) == 0:
					_pack.erase(equipment_id)
					equipment_id = ""
			else:
				equipment_id = ""
			record["healed"] = restored_hp
			if restored_hp > 0:
				_add_milestone("治疗：生命 +%d" % restored_hp)

	_advance_clock(action_minutes)
	if action_minutes > 0 or choice.has("minutes"):
		record["minutes"] = action_minutes
		record["elapsed_minutes"] = elapsed_minutes
	record["clock"] = clock_text()

	var applied_trust: Dictionary = {}
	var scene_trust_actions: Dictionary = _trust_actions.get(scene_id, {})
	if choice.has("trust") and not scene_trust_actions.has(index):
		for contact_id: String in choice.trust:
			var previous := int(trust.get(contact_id, 0))
			var updated := clampi(previous + int(choice.trust[contact_id]), -100, 100)
			trust[contact_id] = updated
			if updated != previous:
				applied_trust[contact_id] = updated - previous
		scene_trust_actions[index] = true
		_trust_actions[scene_id] = scene_trust_actions
	if not applied_trust.is_empty():
		record["trust"] = applied_trust
		for contact_id: String in applied_trust:
			_add_milestone("%s 信任 %+d" % [_contact_name(contact_id), int(applied_trust[contact_id])])

	if choice.has("deduce"):
		var info := deduction_info(choice)
		deductions.append(info.id)
		_collect(info.clue)
		record["deduction"] = info.duplicate(true)
		_add_milestone("完成推论：" + str(info.get("title", info.id)))

	if _is_consumable(choice) and not _ignore_consumed:
		var consumed_map: Dictionary = _consumed_actions.get(scene_id, {})
		consumed_map[index] = true
		_consumed_actions[scene_id] = consumed_map

	_action_log.append(index + 1000 * slot)

	if choice.has("combat"):
		_combat = Combat.start_combat(choice["combat"], record)
		return true

	var is_pushable := bool(check.get("pushable", choice.get("pushable", true)))
	var skill_name := str(check.get("skill", ""))
	var non_pushable_skill := skill_name in COMBAT_SKILLS or skill_name in ["sanity", "luck"]
	var can_pend := not check.is_empty() and not bool(last_result.get("success", true)) \
		and not non_pushable_skill and is_pushable and str(last_result.get("level", "")) != "fumble"
	if can_pend:
		last_result["pending"] = true
		record["roll"] = last_result.duplicate()
		_pending = {
			"choice": choice.duplicate(true),
			"index": index,
			"destination": fail_destination,
			"success_destination": destination,
			"check": check.duplicate(true),
			"record": record,
			"pushed": false,
			"minutes_applied": action_minutes,
		}
		return true

	var final_dest := destination if (check.is_empty() or bool(last_result.get("success", false))) else fail_destination
	_enter_and_finalize(final_dest, record, great_text)
	return true


func pending_options() -> Dictionary:
	if _pending.is_empty():
		return {
			"active": false,
			"can_luck": false,
			"luck_cost": 0,
			"luck": luck,
			"can_push": false,
			"pushed": false,
		}
	var pushed := bool(_pending.get("pushed", false))
	var luck_cost := maxi(0, int(last_result.get("roll", 0)) - int(last_result.get("threshold", 0)))
	return {
		"active": true,
		"can_luck": (not pushed) and luck >= luck_cost and luck_cost > 0,
		"luck_cost": luck_cost,
		"luck": luck,
		"can_push": not pushed,
		"pushed": pushed,
	}


func resolve_pending(action: String) -> bool:
	if _pending.is_empty() or in_combat():
		return false
	var options := pending_options()
	var pending_copy := _pending
	var record: Dictionary = pending_copy["record"]
	var choice: Dictionary = pending_copy["choice"]
	var check: Dictionary = pending_copy["check"]
	var success_dest := str(pending_copy.get("success_destination", choice.get("to", "")))
	var base_minutes := int(pending_copy.get("minutes_applied", 0))

	match action:
		"accept":
			_pending = {}
			_action_log.append(-1)
			last_result["pending"] = false
			record["roll"] = last_result.duplicate()
			_enter_and_finalize(str(pending_copy["destination"]), record)
			return true
		"luck":
			if not options["can_luck"]:
				return false
			var cost := int(options["luck_cost"])
			luck -= cost
			_pending = {}
			_action_log.append(-2)
			last_result["success"] = true
			last_result["level"] = "regular"
			last_result["luck_spent"] = cost
			last_result["pending"] = false
			var outcome := _apply_success_tools_and_great(check, last_result, success_dest, base_minutes, record)
			if int(outcome["minutes"]) < base_minutes:
				elapsed_minutes = maxi(0, elapsed_minutes - (base_minutes - int(outcome["minutes"])))
				record["minutes"] = int(outcome["minutes"])
				record["elapsed_minutes"] = elapsed_minutes
				record["clock"] = clock_text()
			record["roll"] = last_result.duplicate()
			_enter_and_finalize(str(outcome["destination"]), record, str(outcome["great_text"]))
			return true
		"push":
			if not options["can_push"]:
				return false
			pending_copy["pushed"] = true
			_pending = {}
			_action_log.append(-3)
			var reroll := _roll(check)
			reroll["pushed"] = true
			reroll["pending"] = false
			if reroll["success"]:
				last_result = reroll
				var outcome := _apply_success_tools_and_great(check, last_result, success_dest, base_minutes, record)
				if int(outcome["minutes"]) < base_minutes:
					elapsed_minutes = maxi(0, elapsed_minutes - (base_minutes - int(outcome["minutes"])))
					record["minutes"] = int(outcome["minutes"])
					record["elapsed_minutes"] = elapsed_minutes
					record["clock"] = clock_text()
				record["roll"] = last_result.duplicate()
				_enter_and_finalize(str(outcome["destination"]), record, str(outcome["great_text"]))
				return true
			reroll["push_failed"] = true
			reroll["quality"] = str(reroll["level"])
			last_result = reroll
			record["roll"] = last_result.duplicate()
			var push_fail_id: String = str(check.get("push_fail", choice.get("push_fail", "")))
			var fail_dest := push_fail_id if (not push_fail_id.is_empty() and _scenes.has(push_fail_id)) else str(check["fail"])
			_enter(fail_dest)
			if str(check.get("skill", "")) in PHYSICAL_SKILLS:
				var push_dmg := _rng.randi_range(1, 3)
				var blocked := mini(push_dmg, armor_guard())
				var applied := mini(hp, push_dmg - blocked)
				hp -= applied
				last_wound = {
					"applied": int(last_wound.get("applied", 0)) + applied,
					"blocked": int(last_wound.get("blocked", 0)) + blocked,
				}
				if applied > 0:
					_add_milestone("受伤：生命 −%d" % applied)
			else:
				var push_san := mini(sanity, _rng.randi_range(1, 4))
				sanity -= push_san
				scene_sanity_loss += push_san
				if push_san > 0:
					record["push_sanity_loss"] = push_san
			_finalize_after_enter(record)
			return true
	return false


func status_effects() -> Dictionary:
	var madness_copy := active_madness.duplicate(true)
	var madness_on := int(madness_copy.get("remaining_checks", 0)) > 0
	return {
		"injury_penalty": injury_penalty(),
		"madness": madness_copy if madness_on else {},
		"madness_active": madness_on,
		"penalty_dice": -1 if madness_on else 0,
		"hp": hp,
		"max_hp": max_hp,
		"sanity": sanity,
		"max_sanity": max_sanity(),
		"luck": luck,
		"max_luck": max_luck,
	}


func evaluation() -> Dictionary:
	var unique_clues: Dictionary = {}
	for scene: Dictionary in story.get("scenes", []):
		var clue: String = str(scene.get("clue", ""))
		if not clue.is_empty():
			unique_clues[clue] = true
	for event: Dictionary in story.get("events", []):
		var clue: String = str(event.get("clue", ""))
		if not clue.is_empty():
			unique_clues[clue] = true
	for deduction: Dictionary in story.get("deductions", []):
		var clue: String = str(deduction.get("clue", ""))
		if not clue.is_empty():
			unique_clues[clue] = true
	for ev: Dictionary in story.get("timeline", []):
		var clue: String = str(ev.get("clue", ""))
		if not clue.is_empty():
			unique_clues[clue] = true
	var clue_total := unique_clues.size()
	var ded_total: int = story.get("deductions", []).size()
	var clue_score := roundi(clampf(float(clues.size()) / float(clue_total), 0.0, 1.0) * 40.0) if clue_total > 0 else 30
	var ded_score := roundi(clampf(float(deductions.size()) / float(ded_total), 0.0, 1.0) * 20.0) if ded_total > 0 else 20
	var san_score := roundi(clampf(float(sanity) / 100.0, 0.0, 1.0) * 10.0)
	var hp_score := roundi(clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0) * 10.0)
	var scene := current()
	var tone: String = str(scene.get("tone", ""))
	var defeated := bool(scene.get("synthetic", false)) or hp <= 0 or sanity <= 0
	var tone_score := 0 if (defeated or tone == "bad") else (20 if tone == "good" else 12)
	var total := clue_score + ded_score + san_score + hp_score + tone_score
	var rank := "D"
	if total >= 85:
		rank = "S"
	elif total >= 70:
		rank = "A"
	elif total >= 55:
		rank = "B"
	elif total >= 35:
		rank = "C"
	if defeated:
		rank = "D" if total < 45 else "C"
	elif tone == "bad" and rank in ["S", "A", "B"]:
		rank = "C"
	return {
		"rank": rank,
		"clues": clues.size(),
		"clue_total": clue_total,
		"deductions": deductions.size(),
		"sanity": sanity,
		"hp": hp,
		"steps": history.size(),
	}


func serialize() -> Dictionary:
	return {
		"version": SNAPSHOT_VERSION,
		"story_id": story.get("id", ""),
		"scene_id": scene_id,
		"investigator": investigator.duplicate(true),
		# A string also preserves all 64 bits when a snapshot is encoded as JSON.
		"seed": str(_rng.seed),
		"choices": _action_log.duplicate(),
	}


func restore(saved_story: Dictionary, snapshot: Dictionary) -> bool:
	var version_raw: Variant = snapshot.get("version")
	if not (version_raw is int or (version_raw is float and floorf(version_raw) == version_raw)):
		return false
	var version := int(version_raw)
	if version != 1 and version != SNAPSHOT_VERSION:
		return false
	if snapshot.get("story_id") != saved_story.get("id"):
		return false
	var seed_text: Variant = snapshot.get("seed")
	var saved_investigator: Variant = snapshot.get("investigator")
	var choices: Variant = snapshot.get("choices")
	if not seed_text is String or not seed_text.is_valid_int() or str(seed_text.to_int()) != seed_text:
		return false
	if not _valid_investigator(saved_investigator) or not choices is Array:
		return false

	# Replaying the recorded choices restores the event pool, journal and RNG together.
	var restored = get_script().new()
	restored._start_seeded(saved_story, saved_investigator, seed_text.to_int())
	if restored.current().is_empty():
		return false
	restored._ignore_consumed = (version == 1)
	for index: Variant in choices:
		if not index is int and not (index is float and index == floorf(index)):
			return false
		var action := int(index)
		if action >= 0:
			if version == 1 and action >= 1000:
				return false
			if not restored._pending.is_empty():
				if version == 1:
					if not restored.resolve_pending("accept"):
						return false
				else:
					return false
			var idx := action % 1000
			var slot := action / 1000
			if not restored.choose(idx, slot):
				return false
			if version == 1 and not restored._pending.is_empty():
				if not restored.resolve_pending("accept"):
					return false
		elif action in [-1, -2, -3]:
			if version == 1:
				return false
			var pending_action := "accept" if action == -1 else ("luck" if action == -2 else "push")
			if not restored.resolve_pending(pending_action):
				return false
		elif action <= -100 and action > -200:
			if version == 1:
				return false
			if not restored.apply_loadout_action(-100 - action):
				return false
		elif action <= -200:
			if version == 1:
				return false
			if not restored.apply_combat_action(-200 - action):
				return false
		else:
			return false
	restored._ignore_consumed = false
	if restored.scene_id != snapshot.get("scene_id"):
		return false

	story = restored.story
	investigator = restored.investigator
	sanity = restored.sanity
	scene_sanity_loss = restored.scene_sanity_loss
	max_hp = restored.max_hp
	hp = restored.hp
	luck = restored.luck
	max_luck = restored.max_luck
	active_madness = restored.active_madness
	equipment_id = restored.equipment_id
	last_wound = restored.last_wound
	clues = restored.clues
	history = restored.history
	last_result = restored.last_result
	active_event = restored.active_event
	encounters = restored.encounters
	timeline_log = restored.timeline_log
	elapsed_minutes = restored.elapsed_minutes
	trust = restored.trust
	deductions = restored.deductions
	_deductions = restored._deductions
	scene_id = restored.scene_id
	_rng = restored._rng
	_scenes = restored._scenes
	_visited = restored._visited
	_trust_actions = restored._trust_actions
	_remaining_events = restored._remaining_events
	_equipment = restored._equipment
	_pack = restored._pack
	_taken_sources = restored._taken_sources
	_pending = restored._pending
	_action_log = restored._action_log
	_weapon_id = restored._weapon_id
	_armor_id = restored._armor_id
	_consumed_actions = restored._consumed_actions
	_fired_timeline = restored._fired_timeline
	_new_timeline_events = restored._new_timeline_events
	_combat = restored._combat
	_milestones = restored._milestones
	_current_chapter = restored._current_chapter
	_scene_extra_text = restored._scene_extra_text
	return true


func _start_seeded(new_story: Dictionary, new_investigator: Dictionary, seed_value: int) -> void:
	story = new_story
	investigator = new_investigator.duplicate(true)
	var base_san: Variant = investigator.get("san")
	if base_san == null:
		base_san = investigator.get("attributes", {}).get("pow")
	if base_san == null:
		base_san = investigator.get("skills", {}).get("resolve", 50)
	var inv_san := clampi(int(base_san), 15, 99)
	var story_san := int(story.get("starting_sanity", 100))
	var san_cap := mini(story_san, max_sanity())
	sanity = mini(inv_san, san_cap)
	if story_san >= 15 and max_sanity() >= 15:
		sanity = clampi(sanity, 15, 99)
	scene_sanity_loss = 0
	max_hp = int(investigator.get("hp", BASE_HP))
	hp = max_hp
	var raw_luck: Variant = investigator.get("luck", investigator.get("幸运", -1))
	if (raw_luck is int or (raw_luck is float and floorf(raw_luck) == raw_luck)) and int(raw_luck) >= 1 and int(raw_luck) <= 99:
		luck = int(raw_luck)
	else:
		var derived := 15 + posmod(hash(str(seed_value) + ":luck"), 61)
		luck = clampi(roundi(derived / 5.0) * 5, 15, 90)
	max_luck = luck
	active_madness = {}
	equipment_id = ""
	_weapon_id = ""
	_armor_id = ""
	last_wound = {}
	clues.clear()
	history.clear()
	last_result = {}
	active_event = {}
	encounters.clear()
	timeline_log.clear()
	scene_id = ""
	elapsed_minutes = 0
	trust.clear()
	deductions.clear()
	_deductions.clear()
	for contact: Dictionary in story.get("contacts", []):
		trust[contact.id] = 0
	for deduction: Dictionary in story.get("deductions", []):
		_deductions[deduction.id] = deduction
	_rng.seed = seed_value
	_scenes.clear()
	_visited.clear()
	_trust_actions.clear()
	_remaining_events = story.get("events", []).duplicate()
	_equipment.clear()
	_pack.clear()
	_taken_sources.clear()
	_pending = {}
	_action_log.clear()
	_consumed_actions.clear()
	_ignore_consumed = false
	_fired_timeline.clear()
	_new_timeline_events.clear()
	_combat = {}
	_milestones.clear()
	_current_chapter = ""
	_scene_extra_text = ""
	for item: Dictionary in story.get("equipment", []):
		_equipment[item["id"]] = item
	for scene: Dictionary in story.get("scenes", []):
		_scenes[scene["id"]] = scene
	_enter(story.get("entry", ""))
	_check_defeat_and_madness()


func _equip_item(item_id: String) -> void:
	if not loadout_enabled():
		equipment_id = item_id
		return
	var item: Dictionary = _equipment.get(item_id, {})
	var slot := _item_slot(item)
	_pack.erase(item_id)
	if slot == "weapon":
		if not _weapon_id.is_empty() and _weapon_id != item_id:
			_pack[_weapon_id] = 0
		_weapon_id = item_id
		equipment_id = item_id
	elif slot == "armor":
		if not _armor_id.is_empty() and _armor_id != item_id:
			_pack[_armor_id] = 0
		_armor_id = item_id
		if equipment_id.is_empty():
			equipment_id = item_id
	else:
		_pack[item_id] = int(item.get("charges", 1)) if int(item.get("heal", 0)) > 0 else 0


func _apply_success_tools_and_great(check: Dictionary, result: Dictionary, dest: String, action_minutes: int, record: Dictionary) -> Dictionary:
	var skill := str(check["skill"])
	var tools := matching_tools(skill)
	var quality := _upgrade_quality(str(result["level"]), not tools.is_empty())
	result["quality"] = quality
	var out_dest := dest
	var out_minutes := action_minutes
	var great_text := ""
	if not tools.is_empty():
		var tool_names: Array[String] = []
		var saved := 0
		for t: Dictionary in tools:
			tool_names.append(str(t.get("name", "")))
			saved = maxi(saved, int(t.get("minutes_saved", 0)))
		result["tools"] = tool_names
		if saved > 0:
			out_minutes = maxi(0, out_minutes - saved)
			result["minutes_saved"] = saved
	var great: Variant = check.get("great", {})
	if quality in ["hard", "extreme", "critical"] and great is Dictionary and not great.is_empty():
		result["great"] = true
		if great.has("to") and not str(great["to"]).is_empty() and _scenes.has(str(great["to"])):
			out_dest = str(great["to"])
		if great.has("clue") and not str(great["clue"]).is_empty():
			var gc := str(great["clue"])
			_collect(gc)
			record["great_clue"] = gc
			result["great_clue"] = gc
		if great.has("text") and not str(great["text"]).is_empty():
			great_text = str(great["text"])
			record["great_text"] = great_text
			result["great_text"] = great_text
	return {"destination": out_dest, "minutes": out_minutes, "great_text": great_text}


static func _upgrade_quality(level: String, has_tools: bool) -> String:
	if not has_tools:
		return level
	if level == "regular":
		return "hard"
	if level == "hard":
		return "extreme"
	return level


static func _is_consumable(choice: Dictionary) -> bool:
	if bool(choice.get("repeatable", false)):
		return false
	return choice.has("check") or choice.has("deduce") or choice.has("take") \
		or choice.has("trust") or choice.get("treat", false) == true \
		or bool(choice.get("once", false)) or choice.has("combat")


func _check_anti_deadlock() -> void:
	if _ignore_consumed or not _pending.is_empty() or in_combat():
		return
	if not current().get("ending", "").is_empty():
		return
	var choices: Array = current().get("choices", [])
	if choices.is_empty() or _consumed_actions.get(scene_id, {}).is_empty():
		return
	for i in choices.size():
		if not is_consumed(scene_id, i) and available(choices[i]):
			return
	_consumed_actions.erase(scene_id)


static func _parse_clock(hhmm: Variant) -> int:
	if not hhmm is String:
		return -1
	var parts := str(hhmm).strip_edges().split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return -1
	var hh := parts[0].to_int()
	var mm := parts[1].to_int()
	if hh < 0 or hh > 23 or mm < 0 or mm > 59:
		return -1
	return hh * 60 + mm


func _start_clock_minutes() -> int:
	return maxi(0, _parse_clock(story.get("clock_start", "00:00")))


func _unwrapped_clock_minutes() -> int:
	return _start_clock_minutes() + elapsed_minutes


func _unwrap_target_minutes(hhmm: String) -> int:
	var parsed := _parse_clock(hhmm)
	if parsed < 0:
		return -1
	var start_min := _start_clock_minutes()
	if parsed < start_min - 360:
		return parsed + 1440
	return parsed


func _time_matches(entry: Dictionary, now_unwrapped: int) -> bool:
	if entry.has("after"):
		var a := _unwrap_target_minutes(str(entry["after"]))
		if a >= 0 and now_unwrapped < a:
			return false
	if entry.has("before"):
		var b := _unwrap_target_minutes(str(entry["before"]))
		if b >= 0 and now_unwrapped >= b:
			return false
	return true


func _advance_clock(added_minutes: int) -> void:
	if added_minutes <= 0:
		return
	elapsed_minutes += added_minutes
	if not clock_enabled():
		return
	var now := _unwrapped_clock_minutes()
	var timeline: Array = story.get("timeline", [])
	var pending_events: Array[Dictionary] = []
	for idx in timeline.size():
		if _fired_timeline.has(idx):
			continue
		var ev: Variant = timeline[idx]
		if not ev is Dictionary:
			continue
		var at_val := _unwrap_target_minutes(str(ev.get("at", "")))
		if at_val >= 0 and now >= at_val:
			pending_events.append({"idx": idx, "at": at_val, "ev": ev})
	pending_events.sort_custom(func(a: Dictionary, b: Dictionary): return int(a["at"]) < int(b["at"]) if int(a["at"]) != int(b["at"]) else int(a["idx"]) < int(b["idx"]))
	for item: Dictionary in pending_events:
		var idx := int(item["idx"])
		var ev: Dictionary = item["ev"]
		_fired_timeline[idx] = true
		var rec := {"at": str(ev.get("at", "")), "title": str(ev.get("title", "")), "text": str(ev.get("text", ""))}
		if ev.has("clue") and not str(ev["clue"]).is_empty():
			_collect(str(ev["clue"]))
			rec["clue"] = str(ev["clue"])
		if ev.has("sanity"):
			var prev_san := sanity
			sanity = clampi(sanity + int(ev["sanity"]), 0, max_sanity())
			rec["sanity_applied"] = sanity - prev_san
		timeline_log.append(rec)
		_new_timeline_events.append(rec.duplicate(true))
		_add_milestone("事件：%s" % str(rec["title"]))


func _add_milestone(text: String) -> void:
	var stamp := "[%s] " % clock_text() if clock_enabled() else ""
	_milestones.append(stamp + text)


func _enter_and_finalize(destination: String, record: Dictionary, extra_text: String = "") -> void:
	_enter(destination)
	if not extra_text.is_empty():
		_scene_extra_text = extra_text
	_finalize_after_enter(record)


func _finalize_after_enter(record: Dictionary) -> void:
	_check_defeat_and_madness()
	if not last_wound.is_empty():
		record["damage"] = last_wound.duplicate()
		if int(last_wound.get("applied", 0)) > 0:
			_add_milestone("受伤：生命 −%d" % int(last_wound["applied"]))
	_check_anti_deadlock()
	history.append(record)


func _check_defeat_and_madness() -> void:
	if hp <= 0 and str(current().get("ending", "")).is_empty():
		var ko_id: String = str(story.get("ko_scene", ""))
		if not ko_id.is_empty() and _scenes.has(ko_id) and ko_id != scene_id:
			_enter(ko_id)
		else:
			_enter_synthetic("__fallen")
	if sanity <= 0 and str(current().get("ending", "")).is_empty():
		var mad_id: String = str(story.get("mad_scene", ""))
		if not mad_id.is_empty() and _scenes.has(mad_id) and mad_id != scene_id:
			_enter(mad_id)
		else:
			_enter_synthetic("__lost")
	_trigger_madness_if_needed()


func _trigger_madness_if_needed() -> void:
	if scene_sanity_loss >= 5 and sanity > 0 and not bool(current().get("synthetic", false)):
		var idx := posmod(hash(str(_rng.seed) + ":" + scene_id), MADNESS_TABLE.size())
		var entry: Dictionary = MADNESS_TABLE[idx]
		var wp_threshold: int = clampi(int(investigator.get("attributes", {}).get("pow", investigator.get("skills", {}).get("resolve", 50))), 1, 99)
		var mad_roll := 1 + posmod(hash(str(_rng.seed) + ":mad:" + scene_id), 100)
		var resisted := mad_roll <= wp_threshold
		var duration := 1 if resisted else 2
		active_madness = {
			"title": entry["title"],
			"text": entry["text"],
			"remaining_checks": duration,
			"resisted": resisted,
			"willpower_roll": mad_roll,
			"willpower_threshold": wp_threshold,
		}


func _enter_synthetic(synthetic_id: String) -> void:
	var prev_art: String = str(current().get("art", "rules_dread"))
	if prev_art.is_empty():
		prev_art = "rules_dread"
	var ending_scene: Dictionary
	if synthetic_id == "__fallen":
		ending_scene = {
			"id": "__fallen",
			"title": "力竭倒下",
			"place": "调查中止",
			"speaker": "调查记录",
			"art": prev_art,
			"ending": "力竭倒下",
			"tone": "bad",
			"synthetic": true,
			"text": "伤势终于压垮了你。视线边缘一点点暗下去，手中的纸页与物件从脱力的指间滑落，散在冰冷的地面上。\n\n这场调查在你支撑不住的那一刻被迫中断。未竟的线索与尚未写完的记录仍留在原地，只能等待后来者重新拾起。",
			"choices": [],
		}
	else:
		ending_scene = {
			"id": "__lost",
			"title": "理智崩塌",
			"place": "调查中止",
			"speaker": "调查记录",
			"art": prev_art,
			"ending": "理智崩塌",
			"tone": "bad",
			"synthetic": true,
			"text": "接连逼近的异象彻底冲垮了你的判断。眼前的字句、回声与倒影混成一团无法分辨的噪音，你再也分不清哪些是纸上的记录，哪些只是脑海里挥之不去的幻觉。\n\n调查笔记停在了最后一页半截的墨迹上。理智耗尽之后，这次调查就此终止。",
			"choices": [],
		}
	_scenes[synthetic_id] = ending_scene
	scene_id = synthetic_id
	active_event = {}
	_scene_extra_text = ""
	_visited[synthetic_id] = true


func _enter(destination: String) -> void:
	scene_id = destination
	active_event = {}
	scene_sanity_loss = 0
	last_wound = {}
	_scene_extra_text = ""
	var scene: Dictionary = _scenes.get(scene_id, {})
	if not str(scene.get("chapter", "")).is_empty():
		_current_chapter = str(scene["chapter"])
	_collect(scene.get("clue", ""))
	var first_visit := not _visited.has(scene_id)
	if first_visit and scene.has("sanity_loss"):
		var bounds: Array = scene["sanity_loss"]
		scene_sanity_loss = mini(sanity, _rng.randi_range(int(bounds[0]), int(bounds[1])))
		sanity -= scene_sanity_loss
	if first_visit and scene.has("damage"):
		var bounds: Array = scene["damage"]
		var damage := _rng.randi_range(int(bounds[0]), int(bounds[1]))
		var blocked := mini(damage, armor_guard())
		var applied := mini(hp, damage - blocked)
		hp -= applied
		last_wound = {"applied": applied, "blocked": blocked}
	if first_visit and scene.get("event", false):
		_draw_event(scene)
	_visited[scene_id] = true


func _draw_event(scene: Dictionary) -> void:
	var pool: Array = scene.get("event_pool", [])
	var eligible: Array[int] = []
	for index in _remaining_events.size():
		if pool.is_empty() or pool.has(_remaining_events[index]["id"]):
			eligible.append(index)
	if eligible.is_empty():
		return
	var index := eligible[_rng.randi_range(0, eligible.size() - 1)]
	active_event = _remaining_events.pop_at(index).duplicate()
	var previous_sanity := sanity
	sanity = clampi(sanity + int(active_event.get("sanity", 0)), 0, max_sanity())
	active_event["sanity_applied"] = sanity - previous_sanity
	_collect(active_event.get("clue", ""))
	encounters.append({"scene": scene["title"], "event": active_event})


func _collect(clue: String) -> void:
	if not clue.is_empty() and not clues.has(clue):
		clues.append(clue)
		_add_milestone("获得线索：" + clue)


func _roll(check: Dictionary) -> Dictionary:
	var threshold := check_threshold(check)
	var first := _rng.randi_range(1, 100)
	var candidates: Array[int] = [first]
	var dice := int(check.get("dice", 0))
	if int(active_madness.get("remaining_checks", 0)) > 0:
		dice = clampi(dice - 1, -2, 2)
		active_madness["remaining_checks"] = int(active_madness["remaining_checks"]) - 1
		if int(active_madness["remaining_checks"]) <= 0:
			active_madness = {}
	for index in absi(dice):
		var extra := _rng.randi_range(0, 9) * 10 + first % 10
		candidates.append(100 if extra == 0 else extra)
	var roll: int = candidates.max() if dice < 0 else candidates.min()
	var success := roll <= threshold
	var level := _roll_level(roll, threshold)
	return {
		"skill": check["skill"],
		"roll": roll,
		"dc": int(check.get("dc", 50)),
		"threshold": threshold,
		"success": success,
		"level": level,
		"quality": level,
		"pending": false,
		"candidates": candidates,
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


func check_threshold(check: Dictionary) -> int:
	var skill_id: String = str(check["skill"])
	var skill: int
	if skill_id == "sanity":
		skill = clampi(sanity, 0, 100)
	elif skill_id == "luck":
		skill = clampi(luck, 0, 100)
	else:
		skill = skill_value(skill_id)
		if skill_id in PHYSICAL_SKILLS:
			var bonus := 0
			if not loadout_enabled() and not in_combat() and skill_id in ["fight", "brawl"]:
				bonus = int(equipment().get("fight_bonus", 0))
			skill = clampi(skill + bonus - injury_penalty(), 0, 99)
	if check.has("difficulty"):
		return floori(skill / float(DIFFICULTY_DIVISORS[check["difficulty"]]))
	# Difficulty 50 leaves the investigator's base percentile chance unchanged.
	return clampi(skill + 50 - int(check["dc"]), 5, 95)


func _valid_investigator(value: Variant) -> bool:
	if not value is Dictionary or not value.get("name") is String or value["name"].strip_edges().is_empty():
		return false
	if not value.get("role", "") is String or not value.get("bio", "") is String:
		return false
	if value.has("occupation") and not value.get("occupation") is String:
		return false
	var skills: Variant = value.get("skills", {})
	if not skills is Dictionary:
		return false
	var health: Variant = value.get("hp", BASE_HP)
	if not (health is int or health is float) or health < 1 or health > 100 or health != floorf(health):
		return false
	for skill: String in SKILL_NAMES:
		var score: Variant = skills.get(skill, 50)
		if not (score is int or score is float) or score < 1 or score > 99 or score != floorf(score):
			return false
	if value.has("skills_ext"):
		var ext: Variant = value["skills_ext"]
		if not ext is Dictionary:
			return false
		for key: Variant in ext:
			if not EXT_SKILLS.has(key):
				return false
			var v: Variant = ext[key]
			if not (v is int or v is float) or v < 0 or v > 99 or v != floorf(v):
				return false
	if value.has("attributes"):
		var attrs: Variant = value["attributes"]
		if not attrs is Dictionary:
			return false
		for key: Variant in attrs:
			if not ATTR_NAMES.has(key):
				return false
			var v: Variant = attrs[key]
			if not (v is int or v is float) or v < 1 or v > 100 or v != floorf(v):
				return false
	for opt_field in ["san", "luck", "mp"]:
		if value.has(opt_field):
			var v: Variant = value[opt_field]
			var lower := 0 if opt_field == "mp" else 1
			if not (v is int or v is float) or v < lower or v > 99 or v != floorf(v):
				return false
	return true
