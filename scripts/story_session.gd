class_name StorySession
extends RefCounted

const Combat = preload("res://scripts/combat_engine.gd")
const Catalog = preload("res://scripts/item_catalog.gd")
const OccupationsRef = preload("res://scripts/occupations.gd")
const BestiaryRef = preload("res://scripts/bestiary.gd")
const SpellCatalogRef = preload("res://scripts/spell_catalog.gd")

const PERSONAL_ID_PREFIX := "__personal_"
const DEFAULT_WARN_MINUTES := 15
const DEFAULT_REPEAT_TEXT := "你又仔细看了一遍，没有新的发现。"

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
	"credit_rating": {"label": "信用评级", "base": 0, "fallback": ""},
	"archaeology": {"label": "考古学", "base": 1, "fallback": "reason"},
	"anthropology": {"label": "人类学", "base": 1, "fallback": "reason"},
	"natural_world": {"label": "博物学", "base": 10, "fallback": "observe"},
	"science": {"label": "科学", "base": 1, "fallback": "reason"},
	"electrical_repair": {"label": "电气维修", "base": 10, "fallback": "reason"},
	"drive_auto": {"label": "汽车驾驶", "base": 20, "fallback": "agility"},
	"pilot": {"label": "驾驶", "base": 1, "fallback": "agility"},
	"disguise": {"label": "乔装", "base": 5, "fallback": "resolve"},
	"sleight_of_hand": {"label": "妙手", "base": 10, "fallback": "agility"},
	"appraisal": {"label": "估价", "base": 5, "fallback": "reason"},
	"law": {"label": "法律", "base": 5, "fallback": "reason"},
}

const TOOL_TAG_NAMES := {
	"light": "强光照明",
	"gas_mask": "防毒面具",
	"diving": "潜水装备",
	"radio": "无线电台",
	"climbing": "攀登索具",
	"rope": "登山绳索",
	"lockpick": "开锁套装",
	"occult_ward": "秘术护符",
	"forensics": "勘验套件",
	"explosives": "爆破器材",
	"medical_pro": "专业医疗",
	"sedative": "医用镇静剂",
	"navigation": "导航海图",
	"disguise": "乔装证件",
	"camera": "取证相机",
	"thermal": "热成像仪",
	"emf": "电磁探测仪",
	"crowbar": "破拆撬棍",
	"flare": "求救信号弹",
	"audio_bug": "监听录音",
	"optics": "夜视望远镜",
	"repair": "机电维修箱",
	"archive": "考据典籍",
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
	{"id": "paranoia", "title": "偏执妄想", "text": "每次听见纸页翻动或门锁轻响，你都笃定阴影后面有人正在暗中盯梢并准备灭口。", "hallucination_choice_text": "立刻撕毁手头所有笔记（幻觉：似乎有人在偷窥字迹）"},
	{"id": "auditory_echo", "title": "听觉幻觉", "text": "屋里安静下来以后，潮水拍打门板与低沉吟唱仍在耳蜗深处反复回荡，分不清真伪。", "hallucination_choice_text": "回应门外那道呼唤你的熟悉嗓音（幻觉）"},
	{"id": "suffocation", "title": "深海窒息恐惧", "text": "喉咙像是灌满了冰冷咸涩的海水，每次呼吸都伴随着胸口撕裂般的压迫与眩晕。", "hallucination_choice_text": "砸碎窗玻璃扑向雾夜深呼吸（幻觉）"},
	{"id": "compulsive_script", "title": "强迫性抄录符文", "text": "指尖不受控制地颤动，你几乎克制不住在每张空白纸角反复描摹非欧几里得螺旋纹路的冲动。", "hallucination_choice_text": "用指尖鲜血在墙上补全那道缺失符印（幻觉）"},
	{"id": "amnesia", "title": "短暂失忆", "text": "刚才几分钟的经过像被水冲淡的墨迹一样整段消失，只剩指尖按在纸角的压痕。", "hallucination_choice_text": "假装从未见过眼前的证物直接转身离开（幻觉）"},
	{"id": "hysterical_laugh", "title": "歇斯底里狂笑", "text": "荒谬的恐惧冲垮了克制，嘴角不受控制地抽搐上扬，喉间溢出压抑不住的嘶哑轻笑。", "hallucination_choice_text": "放声大笑揭穿这整场荒诞剧目（幻觉）"},
	{"id": "object_dread", "title": "器物疑惧", "text": "桌上的铜灯、怀表与镜面都仿佛在暗中变换角度，每件器物背后都藏着冰冷的恶意注视。", "hallucination_choice_text": "打碎眼前所有反光的镜面与灯罩（幻觉）"},
	{"id": "aphasia_tremor", "title": "失语震颤", "text": "你想出声记下眼前所见，声带却像被潮气锁死，握笔的五指剧烈发抖难以成字。", "hallucination_choice_text": "闭上双眼静候阴影吞没视线（幻觉）"},
	{"id": "compulsive_order", "title": "强迫秩序", "text": "你必须先把随身物件与笔记按精确角度重新排齐，否则胸口翻涌的不安会越压越紧。", "hallucination_choice_text": "蹲在原地重新清点所有铜钱与弹壳（幻觉）"},
	{"id": "flee_impulse", "title": "逃避冲动", "text": "视线总不受控制地飘向最近的门框与楼梯，本能疯狂催促你立刻抛下一切狂奔逃离。", "hallucination_choice_text": "不管不顾撞开最近的暗门向外狂奔（幻觉）"},
]

var story: Dictionary = {}
var investigator: Dictionary = {}
var sanity: int = 100
var scene_sanity_loss: int = 0
var max_hp: int = BASE_HP
var hp: int = BASE_HP
var luck: int = 50
var max_luck: int = 50
var mp: int = 10
var max_mp: int = 10
var wallet_cash: int = 0
var ticked_skills: Dictionary = {}
var active_madness: Dictionary = {}
var pending_luck_or_push: Dictionary = {}
var npc_trust: Dictionary = {}
var last_trust_delta: Dictionary = {}
var _low_san_madness_triggered: bool = false
var _career: Object = null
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
var inspected_hotspots: Array[String] = []
var solved_deductions: Array[String] = []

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
var last_repeat_text: String = ""
var _personal_pack: Dictionary = {}
var _personal_order: Array[String] = []
var _investigated: Dictionary = {}
var _task_defs: Array[Dictionary] = []
var _task_by_id: Dictionary = {}
var _task_started_by_choice: Dictionary = {}
var _task_active: Dictionary = {}
var _task_completed: Dictionary = {}
var _task_expired: Dictionary = {}
var _pending_action_meta: Dictionary = {}
var _bribed_contacts: Dictionary = {}
var _psych_checked: Dictionary = {}
var _active_wards: Dictionary = {}
var _learned_spells: Array[String] = []
var _v5_actions: Array[Dictionary] = []
var _replaying_v5: bool = false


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
		if key == "credit_rating":
			return credit_rating()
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
	return true


func _legacy_single_gear() -> bool:
	return not bool(story.get("loadout", false))


static func _is_personal_id(item_id: String) -> bool:
	return item_id.begins_with(PERSONAL_ID_PREFIX)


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
	if not _weapon_id.is_empty() and _equipment.has(_weapon_id):
		return _equipment[_weapon_id]
	if _legacy_single_gear():
		var eq := equipment()
		if not eq.is_empty() and _item_slot(eq) == "weapon":
			return eq
	return {}


func active_armor() -> Dictionary:
	if not _armor_id.is_empty() and _equipment.has(_armor_id):
		return _equipment[_armor_id]
	if _legacy_single_gear():
		var eq := equipment()
		if not eq.is_empty() and _item_slot(eq) == "armor":
			return eq
	return {}


func armor_guard() -> int:
	var guard := int(_equipment.get(_armor_id, {}).get("guard", 0))
	if _legacy_single_gear() and not equipment_id.is_empty():
		guard = maxi(guard, int(equipment().get("guard", 0)))
	return guard


func personal_inventory() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for pid: String in _personal_order:
		if not _personal_pack.has(pid) or not _equipment.has(pid):
			continue
		var item: Dictionary = _equipment[pid].duplicate(true)
		var count := int(_personal_pack[pid])
		var charges := count if int(item.get("heal", 0)) > 0 else 0
		result.append({
			"id": pid,
			"item": item,
			"charges": charges,
			"qty": int(item.get("qty", 1)),
		})
	return result


func loadout() -> Dictionary:
	var pack_list: Array[Dictionary] = []
	var legacy := _legacy_single_gear()
	for item_id: String in _pack:
		if legacy and item_id == equipment_id:
			continue
		if _equipment.has(item_id):
			pack_list.append({"item": _equipment[item_id].duplicate(true), "charges": int(_pack[item_id])})
	if not story.has("pack_slots") and legacy and not equipment_id.is_empty():
		var eq := equipment()
		if _item_slot(eq) not in ["weapon", "armor"]:
			pack_list.append({"item": eq.duplicate(true), "charges": 1 if int(eq.get("heal", 0)) > 0 else 0})
	return {
		"weapon": active_weapon().duplicate(true),
		"armor": active_armor().duplicate(true),
		"pack": pack_list,
		"personal_pack": personal_inventory(),
	}


func loadout_actions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var legacy := _legacy_single_gear()
	var pack_full := story.has("pack_slots") and _pack.size() >= int(story.pack_slots)
	if not _weapon_id.is_empty() and _equipment.has(_weapon_id):
		result.append({
			"code": result.size(),
			"label": "收起武器：%s" % str(_equipment[_weapon_id].get("name", _weapon_id)),
			"enabled": _is_personal_id(_weapon_id) or legacy or (not pack_full),
			"_kind": "stow_weapon",
			"_id": _weapon_id,
		})
	if not _armor_id.is_empty() and _equipment.has(_armor_id):
		result.append({
			"code": result.size(),
			"label": "脱下护甲：%s" % str(_equipment[_armor_id].get("name", _armor_id)),
			"enabled": _is_personal_id(_armor_id) or legacy or (not pack_full),
			"_kind": "stow_armor",
			"_id": _armor_id,
		})
	for item_id: String in _pack:
		if not _equipment.has(item_id) or item_id == _weapon_id or item_id == _armor_id:
			continue
		var item: Dictionary = _equipment[item_id]
		var slot := _item_slot(item)
		if slot == "weapon":
			var can_swap_w := _weapon_id.is_empty() or _is_personal_id(_weapon_id) or legacy or (not pack_full)
			result.append({
				"code": result.size(),
				"label": "装备武器：%s" % str(item.get("name", item_id)),
				"enabled": can_swap_w,
				"_kind": "equip_weapon",
				"_id": item_id,
			})
		elif slot == "armor":
			var can_swap_a := _armor_id.is_empty() or _is_personal_id(_armor_id) or legacy or (not pack_full)
			result.append({
				"code": result.size(),
				"label": "穿上护甲：%s" % str(item.get("name", item_id)),
				"enabled": can_swap_a,
				"_kind": "equip_armor",
				"_id": item_id,
			})
		elif int(item.get("heal", 0)) > 0:
			var charges := int(_pack[item_id])
			if charges <= 0 and not story.has("pack_slots"):
				charges = 1
			result.append({
				"code": result.size(),
				"label": "使用 %s 治疗" % str(item.get("name", item_id)),
				"enabled": hp < max_hp and charges > 0,
				"_kind": "heal",
				"_id": item_id,
			})
	for pid: String in _personal_order:
		if not _personal_pack.has(pid) or not _equipment.has(pid):
			continue
		var item: Dictionary = _equipment[pid]
		var slot := _item_slot(item)
		if slot == "weapon":
			var can_swap_pw := _weapon_id.is_empty() or _is_personal_id(_weapon_id) or legacy or (not pack_full)
			result.append({
				"code": result.size(),
				"label": "装备武器：%s" % str(item.get("name", pid)),
				"enabled": can_swap_pw,
				"_kind": "equip_weapon",
				"_id": pid,
			})
		elif slot == "armor":
			var can_swap_pa := _armor_id.is_empty() or _is_personal_id(_armor_id) or legacy or (not pack_full)
			result.append({
				"code": result.size(),
				"label": "穿上护甲：%s" % str(item.get("name", pid)),
				"enabled": can_swap_pa,
				"_kind": "equip_armor",
				"_id": pid,
			})
		elif int(item.get("heal", 0)) > 0:
			result.append({
				"code": result.size(),
				"label": "使用 %s 治疗" % str(item.get("name", pid)),
				"enabled": hp < max_hp and int(_personal_pack[pid]) > 0,
				"_kind": "heal",
				"_id": pid,
			})
	return result


func _stow_slot_weapon() -> void:
	if _weapon_id.is_empty():
		return
	var legacy := _legacy_single_gear()
	if _is_personal_id(_weapon_id):
		_personal_pack[_weapon_id] = maxi(1, int(_equipment.get(_weapon_id, {}).get("qty", 1)))
	elif not legacy:
		_pack[_weapon_id] = 0
	if equipment_id == _weapon_id:
		equipment_id = "" if legacy else _armor_id
	_weapon_id = ""


func _stow_slot_armor() -> void:
	if _armor_id.is_empty():
		return
	var legacy := _legacy_single_gear()
	if _is_personal_id(_armor_id):
		_personal_pack[_armor_id] = maxi(1, int(_equipment.get(_armor_id, {}).get("qty", 1)))
	elif not legacy:
		_pack[_armor_id] = 0
	if equipment_id == _armor_id:
		equipment_id = "" if legacy else _weapon_id
	_armor_id = ""


func apply_loadout_action(code: int) -> bool:
	if not _pending.is_empty() or in_combat():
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
	var is_personal := _is_personal_id(item_id)
	var legacy := _legacy_single_gear()
	match str(act["_kind"]):
		"stow_weapon":
			_stow_slot_weapon()
		"stow_armor":
			_stow_slot_armor()
		"equip_weapon":
			if is_personal:
				_personal_pack.erase(item_id)
			elif not legacy:
				_pack.erase(item_id)
			_stow_slot_weapon()
			_weapon_id = item_id
			if not legacy or not is_personal:
				equipment_id = item_id
		"equip_armor":
			if is_personal:
				_personal_pack.erase(item_id)
			elif not legacy:
				_pack.erase(item_id)
			_stow_slot_armor()
			_armor_id = item_id
			if not legacy and equipment_id.is_empty():
				equipment_id = item_id
			elif legacy and not is_personal:
				equipment_id = item_id
		"heal":
			var restored_hp := mini(max_hp - hp, int(_equipment[item_id].get("heal", 0)))
			hp += restored_hp
			if is_personal:
				_personal_pack[item_id] = int(_personal_pack[item_id]) - 1
				if int(_personal_pack[item_id]) <= 0:
					_personal_pack.erase(item_id)
			else:
				_pack[item_id] = int(_pack[item_id]) - 1
				if int(_pack[item_id]) <= 0:
					_pack.erase(item_id)
					if equipment_id == item_id:
						equipment_id = ""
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
	for pid: String in _personal_order:
		if _personal_pack.has(pid) and not seen.has(pid):
			seen[pid] = true
			held_ids.append(pid)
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
		var consumed := is_consumed(scene_id, i)
		var reasons := _compute_lock_reasons(c, consumed)
		var repeat_hint := _format_repeat_hint(scene_id, i) if consumed else ""
		result.append({
			"index": i,
			"choice": c,
			"available": reasons.is_empty(),
			"consumed": consumed,
			"investigated": consumed,
			"repeat_hint": repeat_hint,
			"missing_tool_tags": missing_tool_tags(c),
			"reasons": reasons,
		})
	return result


func _format_repeat_hint(sid: String, index: int) -> String:
	var entry: Variant = _investigated.get(sid, {}).get(str(index))
	if entry is Dictionary:
		var gained: Array = (entry as Dictionary).get("clues", [])
		if not gained.is_empty():
			var parts := PackedStringArray()
			for clue: Variant in gained:
				parts.append(str(clue))
			return "这里已经调查过了（已得线索：%s）" % "、".join(parts)
	return "这里已经调查过了"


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
	var en: Dictionary = _combat["enemy"]
	return {
		"enemy": {
			"monster_id": str(en.get("monster_id", "")),
			"name": str(en["name"]),
			"hp": int(en["hp"]),
			"max_hp": int(en["max_hp"]),
			"armor": int(en.get("armor", 0)),
			"resist_mundane": bool(en.get("resist_mundane", false)),
			"weakness": (en.get("weakness", []) as Array).duplicate(),
			"san_loss": (en.get("san_loss", []) as Array).duplicate(),
			"portrait": str(en.get("portrait", "")),
			"lore": str(en.get("lore", "")),
			"abilities": (en.get("abilities", []) as Array).duplicate(),
		},
		"round": int(_combat["round"]),
		"ward_armor": int(_combat.get("ward_armor", 0)),
		"elder_sign_active": bool(_combat.get("elder_sign_active", false)),
		"mind_shield_active": bool(_combat.get("mind_shield_active", false)),
		"enemy_intent": (_combat.get("enemy_intent", {}) as Dictionary).duplicate(true),
		"enemy_statuses": (_combat.get("enemy_statuses", {}) as Dictionary).duplicate(true),
		"ammo_cur": int(_combat.get("ammo_cur", -1)),
		"ammo_max": int(_combat.get("ammo_max", -1)),
		"range": str(_combat.get("range", "close")),
		"player_cover_turns": int(_combat.get("player_cover_turns", 0)),
		"log": _combat["log"].duplicate(),
	}


func _case_medical_info() -> Dictionary:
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


func combat_medical_info() -> Dictionary:
	var case_med := _case_medical_info()
	if not case_med.is_empty():
		return case_med
	for pid: String in _personal_order:
		if _personal_pack.has(pid) and _equipment.has(pid):
			var item: Dictionary = _equipment[pid]
			if int(item.get("heal", 0)) > 0 and int(_personal_pack[pid]) > 0:
				return {"id": pid, "name": str(item.get("name", pid)), "heal": int(item["heal"]), "charges": int(_personal_pack[pid])}
	return {}


func consume_combat_heal() -> int:
	var med := combat_medical_info()
	if med.is_empty() or hp >= max_hp:
		return 0
	var id := str(med["id"])
	var restored := mini(max_hp - hp, int(med["heal"]))
	hp += restored
	if _is_personal_id(id):
		_personal_pack[id] = int(_personal_pack.get(id, 1)) - 1
		if int(_personal_pack[id]) <= 0:
			_personal_pack.erase(id)
	elif story.has("pack_slots") or not _legacy_single_gear() or _pack.has(id):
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
	_finalize_combat_outcome(res)
	return true


func _finalize_combat_outcome(res: Dictionary) -> void:
	var wound: Dictionary = res.get("wound", {})
	if not wound.is_empty():
		last_wound = wound.duplicate()
		if int(wound.get("applied", 0)) > 0:
			_add_milestone("受伤：生命 −%d" % int(wound["applied"]))
	var outcome := str(res.get("outcome", "ongoing"))
	if outcome == "ongoing":
		return
	var final_wound := last_wound.duplicate()
	var record: Dictionary = _combat["record"]
	var combat_meta: Dictionary = _combat.get("meta", {})
	record["combat_log"] = _combat["log"].duplicate()
	record["combat_outcome"] = outcome
	if outcome == "win":
		var win_mid := str(_combat.get("enemy", {}).get("monster_id", ""))
		if _career != null and not win_mid.is_empty() and _career.has_method("record_monster_defeated"):
			_career.call("record_monster_defeated", win_mid, str(story.get("id", "")))
	var dest := str(res.get("destination", ""))
	_combat = {}
	last_repeat_text = ""
	if outcome == "lose":
		var before_clues := clues.duplicate()
		_enter(dest)
		_append_new_clues(combat_meta, before_clues)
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
		_record_investigation(dest, combat_meta)
		_check_timed_tasks_expiry(record)
		if not last_wound.is_empty():
			record["damage"] = last_wound.duplicate()
		history.append(record)
		_check_anti_deadlock()
	else:
		_enter_and_finalize(dest, record, "", combat_meta, outcome == "win")


func available(choice: Dictionary) -> bool:
	return lock_reasons(choice).is_empty()


func lock_reasons(choice: Dictionary) -> PackedStringArray:
	return _compute_lock_reasons(choice, false)


func _compute_lock_reasons(choice: Dictionary, repeat_mode: bool, override_minutes: int = -1) -> PackedStringArray:
	var reasons := PackedStringArray()
	if sanity < int(choice.get("min_sanity", 0)):
		reasons.append("理智不足：需要 %d" % int(choice.min_sanity))
	if hp < int(choice.get("min_hp", 0)):
		reasons.append("生命值不足：需要 %d" % int(choice.min_hp))
	var required_gear: String = choice.get("requires_gear", "")
	var has_gear := (equipment_id == required_gear) or (_weapon_id == required_gear or _armor_id == required_gear)
	if not required_gear.is_empty() and not has_gear:
		reasons.append("需要装备：%s" % _equipment.get(required_gear, {}).get("name", required_gear))
	for req_tag: String in missing_tool_tags(choice):
		reasons.append("缺少专用工具：%s（%s）" % [tool_tag_label(req_tag), req_tag])
	if not repeat_mode and choice.has("bribe") and choice["bribe"] is Dictionary:
		var b_cost: int = int(_bribe_effective_cost(int((choice["bribe"] as Dictionary).get("cost", 0)))["cost"])
		if wallet_cash < b_cost:
			reasons.append("现金不足：打点需要 $%d（当前 $%d）" % [b_cost, wallet_cash])
	if not repeat_mode and choice.get("treat", false) and not can_treat():
		reasons.append("需要受伤并携带治疗装备")
	for clue in missing_clues(choice):
		reasons.append("缺少线索：%s" % clue)
	var action_minutes := override_minutes if override_minutes >= 0 else (int(choice["minutes"]) if choice.has("minutes") else int(story.get("default_minutes", 0)))
	var finish := elapsed_minutes + action_minutes
	if story.has("time_limit") and not _has_authored_timed_tasks() and finish > int(story.time_limit):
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
	if not repeat_mode and choice.has("deduce"):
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
		if not repeat_mode and choice.has("take"):
			var item_id: String = choice.take
			if _pack.has(item_id) or (not _legacy_single_gear() and (_weapon_id == item_id or _armor_id == item_id)):
				reasons.append("已携带：%s" % _equipment.get(item_id, {}).get("name", item_id))
			if _take_used(choice):
				reasons.append("此处物品已取走")
			if _pack.size() >= int(story.pack_slots):
				reasons.append("背包已满：最多 %d 件（含手持装备）" % int(story.pack_slots))
		if not repeat_mode and choice.has("wear"):
			if not _pack.has(choice.wear):
				reasons.append("背包中没有这件装备")
			elif equipment_id == choice.wear or (not _legacy_single_gear() and (_weapon_id == choice.wear or _armor_id == choice.wear)):
				reasons.append("已在使用这件装备")
		if not repeat_mode and choice.get("stow", false) and equipment_id.is_empty():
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
	if not _legacy_single_gear():
		if not _weapon_id.is_empty() and not _is_personal_id(_weapon_id) and _equipment.has(_weapon_id):
			result.append({"id": _weapon_id, "name": _equipment[_weapon_id].name, "active": true, "charges": 0})
		if not _armor_id.is_empty() and not _is_personal_id(_armor_id) and _equipment.has(_armor_id):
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
	if not _legacy_single_gear():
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
	if choice.has("bribe") and choice["bribe"] is Dictionary:
		var b_to := str((choice["bribe"] as Dictionary).get("to", ""))
		if not b_to.is_empty():
			destination = b_to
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
	last_repeat_text = ""
	var record := {
		"scene_id": scene_id,
		"title": current().get("title", ""),
		"choice": choice["label"],
		"index": index,
		"slot": slot,
	}
	var action_meta := {
		"scene_id": scene_id,
		"index": index,
		"choice_id": str(choice.get("id", "")),
		"label": str(choice.get("label", "")),
		"minutes": action_minutes,
		"is_consumable": _is_consumable(choice),
		"complete_task": str(choice.get("complete_task", "")),
		"choice_clue": str(choice.get("clue", "")),
		"gained_clues": [],
	}
	var fail_destination := destination
	var great_text := ""
	if not check.is_empty():
		last_result = _roll(check)
		if last_result["success"]:
			var before_check_clues := clues.duplicate()
			var outcome := _apply_success_tools_and_great(check, last_result, destination, action_minutes, record)
			destination = str(outcome["destination"])
			action_minutes = int(outcome["minutes"])
			great_text = str(outcome["great_text"])
			action_meta["minutes"] = action_minutes
			_append_new_clues(action_meta, before_check_clues)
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
			if not _legacy_single_gear():
				if equipment_id == _weapon_id:
					_weapon_id = ""
				if equipment_id == _armor_id:
					_armor_id = ""
			equipment_id = ""
	if choice.has("equip"):
		_equip_item(str(choice["equip"]))
		record["equipment"] = equipment().get("name", "空手")
	if choice.get("treat", false):
		if not _legacy_single_gear():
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
	if choice.has("start_task") and not str(choice["start_task"]).is_empty():
		_activate_task(str(choice["start_task"]), record)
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
		var before_ded_clues := clues.duplicate()
		deductions.append(info.id)
		_collect(info.clue)
		_append_new_clues(action_meta, before_ded_clues)
		record["deduction"] = info.duplicate(true)
		_add_milestone("完成推论：" + str(info.get("title", info.id)))

	if choice.has("bribe") and choice["bribe"] is Dictionary:
		var bdef: Dictionary = choice["bribe"]
		var b_contact := str(bdef.get("contact", ""))
		var b_base := int(bdef.get("cost", 0))
		var b_pricing := _bribe_effective_cost(b_base)
		var b_cost := int(b_pricing["cost"])
		wallet_cash = maxi(0, wallet_cash - b_cost)
		var b_trust := int(bdef.get("trust", 2))
		var prev_bt := int(trust.get(b_contact, 0))
		trust[b_contact] = clampi(prev_bt + b_trust, -100, 100)
		_bribed_contacts[b_contact] = true
		var b_clue := str(bdef.get("clue", ""))
		if not b_clue.is_empty():
			var before_b_clues := clues.duplicate()
			_collect(b_clue)
			_append_new_clues(action_meta, before_b_clues)
		record["bribe"] = {
			"contact": b_contact,
			"cost": b_cost,
			"discount": int(b_pricing["discount"]),
			"trust_delta": trust[b_contact] - prev_bt,
			"clue": b_clue,
		}
		_add_milestone("打点 %s（-$%d）" % [_contact_name(b_contact), b_cost])

	if _is_consumable(choice) and not _ignore_consumed:
		var consumed_map: Dictionary = _consumed_actions.get(scene_id, {})
		consumed_map[index] = true
		_consumed_actions[scene_id] = consumed_map

	_action_log.append(index + 1000 * slot)

	if choice.has("combat"):
		_combat = Combat.start_combat(choice["combat"], record, _active_wards)
		_combat["meta"] = action_meta.duplicate(true)
		var seen_mid := str(_combat.get("enemy", {}).get("monster_id", ""))
		if _career != null and not seen_mid.is_empty() and _career.has_method("record_monster_seen"):
			_career.call("record_monster_seen", seen_mid, str(story.get("id", "")))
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
			"meta": action_meta.duplicate(true),
		}
		return true

	var action_succeeded := check.is_empty() or bool(last_result.get("success", false))
	var final_dest := destination if action_succeeded else fail_destination
	_enter_and_finalize(final_dest, record, great_text, action_meta, action_succeeded)
	return true


func repeat_choice(index: int) -> bool:
	if not _pending.is_empty() or in_combat():
		return false
	if not current().get("ending", "").is_empty():
		return false
	_check_anti_deadlock()
	var choices: Array = current().get("choices", [])
	if index < 0 or index >= choices.size():
		return false
	if not is_consumed(scene_id, index):
		return false
	var choice: Dictionary = choices[index]
	var action_minutes := int(choice["minutes"]) if choice.has("minutes") else int(story.get("default_minutes", 0))
	if not _compute_lock_reasons(choice, true, action_minutes).is_empty():
		return false

	var dest := _lookup_investigated_destination(scene_id, index, choice)
	if dest.is_empty() or not _scenes.has(dest):
		return false

	last_result = {}
	var repeat_msg := str(choice.get("repeat_text", ""))
	if repeat_msg.strip_edges().is_empty():
		repeat_msg = DEFAULT_REPEAT_TEXT

	var record := {
		"scene_id": scene_id,
		"title": current().get("title", ""),
		"choice": choice["label"],
		"index": index,
		"slot": 0,
		"repeat": true,
		"repeat_text": repeat_msg,
	}
	_advance_clock(action_minutes)
	if action_minutes > 0 or choice.has("minutes"):
		record["minutes"] = action_minutes
		record["elapsed_minutes"] = elapsed_minutes
	record["clock"] = clock_text()

	_action_log.append(-1000 - index)
	_enter(dest, true)
	last_repeat_text = repeat_msg
	_scene_extra_text = repeat_msg
	_check_timed_tasks_expiry(record)
	_check_anti_deadlock()
	history.append(record)
	return true


func pending_options() -> Dictionary:
	if _pending.is_empty():
		pending_luck_or_push = {
			"active": false,
			"skill_id": "",
			"skill_name": "",
			"rolled": 0,
			"target": 0,
			"luck_cost": 0,
			"can_spend_luck": false,
			"can_push": false,
			"pushed": false,
			"choice_ref": {},
		}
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
	var can_luck := (not pushed) and luck >= luck_cost and luck_cost > 0
	var sk_id := str(last_result.get("skill", _pending.get("check", {}).get("skill", "")))
	pending_luck_or_push = {
		"active": true,
		"skill_id": sk_id,
		"skill_name": skill_label(sk_id) if not sk_id.is_empty() else "",
		"rolled": int(last_result.get("roll", 0)),
		"target": int(last_result.get("threshold", 0)),
		"luck_cost": luck_cost,
		"can_spend_luck": can_luck,
		"can_push": not pushed,
		"pushed": pushed,
		"choice_ref": _pending.get("choice", {}).duplicate(true),
	}
	return {
		"active": true,
		"can_luck": can_luck,
		"luck_cost": luck_cost,
		"luck": luck,
		"can_push": not pushed,
		"pushed": pushed,
	}


func get_pending_luck_or_push() -> Dictionary:
	pending_options()
	return pending_luck_or_push.duplicate(true)


func spend_luck_to_succeed() -> Dictionary:
	var info := get_pending_luck_or_push()
	if not bool(info.get("active", false)):
		return {"ok": false, "error": "当前没有可改命的失败检定。"}
	if not bool(info.get("can_spend_luck", false)):
		return {"ok": false, "error": "幸运值不足（需要 %d，当前 %d）。" % [int(info.get("luck_cost", 0)), luck]}
	var cost := int(info.get("luck_cost", 0))
	var ok := resolve_pending("luck")
	pending_options()
	return {
		"ok": ok,
		"error": "" if ok else "燃运改命失败。",
		"luck_spent": cost if ok else 0,
		"remaining_luck": luck,
		"result": last_result.duplicate(true),
		"outcome_text": "消耗 %d 点幸运逆转检定为成功（剩余幸运 %d）。" % [cost, luck] if ok else "",
	}


func push_failed_roll() -> Dictionary:
	var info := get_pending_luck_or_push()
	if not bool(info.get("active", false)):
		return {"ok": false, "error": "当前没有可孤注一掷的检定。"}
	if not bool(info.get("can_push", false)):
		return {"ok": false, "error": "该检定已孤注一掷过，无法再次重掷。"}
	var san_before := sanity
	var hp_before := hp
	var ok := resolve_pending("push")
	pending_options()
	var succ := bool(last_result.get("success", false))
	var penalty := {}
	if not succ:
		var san_loss := maxi(0, san_before - sanity)
		var hp_loss := maxi(0, hp_before - hp)
		if san_loss == 0 and hp_loss == 0 and sanity > 1:
			sanity = maxi(1, sanity - 2)
			san_loss = 2
		penalty = {"san_loss": san_loss, "hp_loss": hp_loss}
	return {
		"ok": ok,
		"error": "" if ok else "孤注一掷执行失败。",
		"success": succ,
		"rolled": int(last_result.get("roll", 0)),
		"threshold": int(last_result.get("threshold", 0)),
		"penalty": penalty,
		"outcome_text": "孤注一掷成功！" if succ else "孤注一掷失败，承受额外代价！",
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
	var action_meta: Dictionary = pending_copy.get("meta", {}).duplicate(true)

	match action:
		"accept":
			_pending = {}
			_action_log.append(-1)
			last_result["pending"] = false
			record["roll"] = last_result.duplicate()
			var accept_dest := str(pending_copy["destination"])
			action_meta["destination"] = accept_dest
			_enter_and_finalize(accept_dest, record, "", action_meta, false)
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
			var before_luck_clues := clues.duplicate()
			var outcome := _apply_success_tools_and_great(check, last_result, success_dest, base_minutes, record)
			_append_new_clues(action_meta, before_luck_clues)
			if int(outcome["minutes"]) < base_minutes:
				elapsed_minutes = maxi(0, elapsed_minutes - (base_minutes - int(outcome["minutes"])))
				record["minutes"] = int(outcome["minutes"])
				record["elapsed_minutes"] = elapsed_minutes
				record["clock"] = clock_text()
			action_meta["minutes"] = int(outcome["minutes"])
			record["roll"] = last_result.duplicate()
			_enter_and_finalize(str(outcome["destination"]), record, str(outcome["great_text"]), action_meta, true)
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
				var before_push_clues := clues.duplicate()
				var outcome := _apply_success_tools_and_great(check, last_result, success_dest, base_minutes, record)
				_append_new_clues(action_meta, before_push_clues)
				if int(outcome["minutes"]) < base_minutes:
					elapsed_minutes = maxi(0, elapsed_minutes - (base_minutes - int(outcome["minutes"])))
					record["minutes"] = int(outcome["minutes"])
					record["elapsed_minutes"] = elapsed_minutes
					record["clock"] = clock_text()
				action_meta["minutes"] = int(outcome["minutes"])
				record["roll"] = last_result.duplicate()
				_enter_and_finalize(str(outcome["destination"]), record, str(outcome["great_text"]), action_meta, true)
				return true
			reroll["push_failed"] = true
			reroll["quality"] = str(reroll["level"])
			last_result = reroll
			record["roll"] = last_result.duplicate()
			var push_fail_id: String = str(check.get("push_fail", choice.get("push_fail", "")))
			var fail_dest := push_fail_id if (not push_fail_id.is_empty() and _scenes.has(push_fail_id)) else str(check["fail"])
			var before_fail_clues := clues.duplicate()
			_enter(fail_dest)
			_append_new_clues(action_meta, before_fail_clues)
			action_meta["destination"] = fail_dest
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
			_finalize_after_enter(record, action_meta, false)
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
		"mp": mp,
		"max_mp": max_mp,
		"wallet_cash": wallet_cash,
		"credit_rating": credit_rating(),
		"active_wards": _active_wards.duplicate(true),
	}


func evaluation() -> Dictionary:
	var unique_clues: Dictionary = {}
	for scene: Dictionary in story.get("scenes", []):
		var clue: String = str(scene.get("clue", ""))
		if not clue.is_empty():
			unique_clues[clue] = true
		for c: Variant in scene.get("choices", []):
			if c is Dictionary:
				var cclue: String = str((c as Dictionary).get("clue", ""))
				if not cclue.is_empty():
					unique_clues[cclue] = true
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
	var data := {
		"version": SNAPSHOT_VERSION,
		"story_id": story.get("id", ""),
		"scene_id": scene_id,
		"investigator": investigator.duplicate(true),
		# A string also preserves all 64 bits when a snapshot is encoded as JSON.
		"seed": str(_rng.seed),
		"choices": _action_log.duplicate(),
		"investigated": _investigated.duplicate(true),
		"timed_tasks": _serialize_timed_tasks(),
		"personal_pack": _serialize_personal_pack(),
		"last_repeat_text": last_repeat_text,
		"wallet_cash": wallet_cash,
		"mp": mp,
		"max_mp": max_mp,
		"ticked_skills": ticked_skills.duplicate(true),
		"v5_actions": _v5_actions.duplicate(true),
	}
	if not inspected_hotspots.is_empty():
		data["inspected_hotspots"] = inspected_hotspots.duplicate()
	if not solved_deductions.is_empty():
		data["solved_deductions"] = solved_deductions.duplicate()
	if not npc_trust.is_empty():
		data["npc_trust"] = npc_trust.duplicate(true)
	if _low_san_madness_triggered:
		data["low_san_madness_triggered"] = true
	return data


func deserialize(saved_story: Dictionary, snapshot: Dictionary) -> bool:
	return restore(saved_story, snapshot)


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
	for opt_dict_key: String in ["investigated", "timed_tasks", "personal_pack", "ticked_skills"]:
		if snapshot.has(opt_dict_key) and not snapshot[opt_dict_key] is Dictionary:
			return false
	if snapshot.has("last_repeat_text") and not snapshot["last_repeat_text"] is String:
		return false
	if snapshot.has("v5_actions") and not snapshot["v5_actions"] is Array:
		return false
	for opt_arr_key: String in ["inspected_hotspots", "solved_deductions"]:
		if snapshot.has(opt_arr_key) and not snapshot[opt_arr_key] is Array:
			return false

	# Replaying the recorded choices restores the event pool, journal and RNG together.
	var restored = get_script().new()
	restored._start_seeded(saved_story, saved_investigator, seed_text.to_int())
	if restored.current().is_empty():
		return false
	restored._ignore_consumed = (version == 1)
	var v5_list: Array = snapshot.get("v5_actions", []) if version >= 2 else []
	var v5_ptr := 0
	for step_idx in choices.size():
		while v5_ptr < v5_list.size():
			var ev: Variant = v5_list[v5_ptr]
			if not ev is Dictionary or int((ev as Dictionary).get("at_step", 0)) > step_idx:
				break
			if not restored._replay_v5_action(ev as Dictionary):
				return false
			v5_ptr += 1
		var index: Variant = choices[step_idx]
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
		elif action <= -200 and action > -1000:
			if version == 1:
				return false
			if not restored.apply_combat_action(-200 - action):
				return false
		elif action <= -1000:
			if version == 1:
				return false
			if not restored.repeat_choice(-1000 - action):
				return false
		else:
			return false
	while v5_ptr < v5_list.size():
		var ev: Variant = v5_list[v5_ptr]
		if not ev is Dictionary or not restored._replay_v5_action(ev as Dictionary):
			return false
		v5_ptr += 1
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
	mp = restored.mp
	max_mp = restored.max_mp
	wallet_cash = restored.wallet_cash
	ticked_skills = restored.ticked_skills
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
	last_repeat_text = restored.last_repeat_text
	_personal_pack = restored._personal_pack
	_personal_order = restored._personal_order
	_investigated = restored._investigated
	_task_defs = restored._task_defs
	_task_by_id = restored._task_by_id
	_task_started_by_choice = restored._task_started_by_choice
	_task_active = restored._task_active
	_task_completed = restored._task_completed
	_task_expired = restored._task_expired
	_pending_action_meta = restored._pending_action_meta
	_bribed_contacts = restored._bribed_contacts
	_psych_checked = restored._psych_checked
	_active_wards = restored._active_wards
	_learned_spells = restored._learned_spells
	_v5_actions = restored._v5_actions
	_replaying_v5 = false
	inspected_hotspots.clear()
	if snapshot.has("inspected_hotspots") and snapshot["inspected_hotspots"] is Array:
		for raw_hid: Variant in snapshot["inspected_hotspots"]:
			var hid := str(raw_hid).strip_edges()
			if not hid.is_empty() and not inspected_hotspots.has(hid):
				inspected_hotspots.append(hid)
	solved_deductions.clear()
	if snapshot.has("solved_deductions") and snapshot["solved_deductions"] is Array:
		for raw_did: Variant in snapshot["solved_deductions"]:
			var did := str(raw_did).strip_edges()
			if not did.is_empty() and not solved_deductions.has(did):
				solved_deductions.append(did)
				if not deductions.has(did):
					deductions.append(did)
	_restore_hotspot_and_deduction_clues()
	npc_trust.clear()
	if snapshot.has("npc_trust") and snapshot["npc_trust"] is Dictionary:
		for nk: Variant in snapshot["npc_trust"]:
			npc_trust[str(nk)] = clampi(int(snapshot["npc_trust"][nk]), -3, 3)
	_low_san_madness_triggered = bool(snapshot.get("low_san_madness_triggered", false))
	last_trust_delta = {}
	pending_options()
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
	var raw_mp: Variant = investigator.get("mp", null)
	if raw_mp != null and (raw_mp is int or (raw_mp is float and floorf(raw_mp) == raw_mp)):
		max_mp = clampi(int(raw_mp), 0, 99)
	else:
		var pow_for_mp: Variant = investigator.get("attributes", {}).get("pow", null)
		if pow_for_mp != null:
			max_mp = clampi(floori(float(pow_for_mp) / 5.0), 0, 99)
		else:
			max_mp = clampi(floori(float(investigator.get("skills", {}).get("resolve", 50)) / 5.0), 0, 99)
	mp = max_mp
	wallet_cash = _initial_wallet_cash()
	ticked_skills.clear()
	_bribed_contacts.clear()
	_psych_checked.clear()
	_active_wards.clear()
	_learned_spells.clear()
	_v5_actions.clear()
	_replaying_v5 = false
	inspected_hotspots.clear()
	solved_deductions.clear()
	npc_trust.clear()
	last_trust_delta = {}
	_low_san_madness_triggered = false
	pending_luck_or_push = {}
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
	last_repeat_text = ""
	_personal_pack.clear()
	_personal_order.clear()
	_investigated.clear()
	_task_defs.clear()
	_task_by_id.clear()
	_task_started_by_choice.clear()
	_task_active.clear()
	_task_completed.clear()
	_task_expired.clear()
	_pending_action_meta = {}
	for item: Dictionary in story.get("equipment", []):
		_equipment[item["id"]] = item
	for scene: Dictionary in story.get("scenes", []):
		_scenes[scene["id"]] = scene
	_init_personal_pack()
	_init_timed_tasks()
	_enter(story.get("entry", ""))
	_check_defeat_and_madness()
	_check_timed_tasks_expiry()


func _equip_item(item_id: String) -> void:
	if _legacy_single_gear():
		equipment_id = item_id
		return
	var item: Dictionary = _equipment.get(item_id, {})
	var slot := _item_slot(item)
	if _is_personal_id(item_id):
		_personal_pack.erase(item_id)
	else:
		_pack.erase(item_id)
	if slot == "weapon":
		if not _weapon_id.is_empty() and _weapon_id != item_id:
			if _is_personal_id(_weapon_id):
				_personal_pack[_weapon_id] = maxi(1, int(_equipment.get(_weapon_id, {}).get("qty", 1)))
			else:
				_pack[_weapon_id] = 0
		_weapon_id = item_id
		equipment_id = item_id
	elif slot == "armor":
		if not _armor_id.is_empty() and _armor_id != item_id:
			if _is_personal_id(_armor_id):
				_personal_pack[_armor_id] = maxi(1, int(_equipment.get(_armor_id, {}).get("qty", 1)))
			else:
				_pack[_armor_id] = 0
		_armor_id = item_id
		if equipment_id.is_empty():
			equipment_id = item_id
	else:
		if _is_personal_id(item_id):
			var count := int(item.get("charges", 1)) * maxi(1, int(item.get("qty", 1))) if int(item.get("heal", 0)) > 0 else maxi(1, int(item.get("qty", 1)))
			_personal_pack[item_id] = count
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
		or bool(choice.get("once", false)) or choice.has("combat") \
		or choice.has("clue") or choice.has("bribe")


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


func _enter_and_finalize(destination: String, record: Dictionary, extra_text: String = "", action_meta: Dictionary = {}, action_succeeded: bool = true) -> void:
	var before_clues := clues.duplicate()
	_enter(destination)
	if not extra_text.is_empty():
		_scene_extra_text = extra_text
	if not action_meta.is_empty():
		action_meta["destination"] = destination
		_append_new_clues(action_meta, before_clues)
	_finalize_after_enter(record, action_meta, action_succeeded)


func _finalize_after_enter(record: Dictionary, action_meta: Dictionary = {}, action_succeeded: bool = true) -> void:
	if action_succeeded and not action_meta.is_empty():
		var choice_clue := str(action_meta.get("choice_clue", ""))
		if not choice_clue.is_empty():
			var before_choice_clue := clues.duplicate()
			_collect(choice_clue)
			_append_new_clues(action_meta, before_choice_clue)
			if not before_choice_clue.has(choice_clue) and clues.has(choice_clue):
				record["choice_clue"] = choice_clue
		var complete_id := str(action_meta.get("complete_task", ""))
		if not complete_id.is_empty():
			_complete_task(complete_id, record)
	_check_defeat_and_madness()
	if not action_meta.is_empty():
		var dest := str(action_meta.get("destination", scene_id))
		_record_investigation(dest, action_meta)
	_check_timed_tasks_expiry(record)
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
		active_madness = {}
		var mad_id: String = str(story.get("mad_scene", ""))
		if not mad_id.is_empty() and _scenes.has(mad_id) and mad_id != scene_id:
			_enter(mad_id)
		else:
			_enter_synthetic("__lost")
	_trigger_madness_if_needed()


func _trigger_madness_if_needed() -> void:
	var low_san_cross := sanity > 0 and sanity < 35 and scene_sanity_loss > 0 and not _low_san_madness_triggered
	if (scene_sanity_loss >= 5 or low_san_cross) and sanity > 0 and not bool(current().get("synthetic", false)):
		if low_san_cross:
			_low_san_madness_triggered = true
		var idx := posmod(hash(str(_rng.seed) + ":" + scene_id + (":lowsan" if low_san_cross and scene_sanity_loss < 5 else "")), MADNESS_TABLE.size())
		var entry: Dictionary = MADNESS_TABLE[idx]
		var wp_threshold: int = clampi(int(investigator.get("attributes", {}).get("pow", investigator.get("skills", {}).get("resolve", 50))), 1, 99)
		var mad_roll := 1 + posmod(hash(str(_rng.seed) + ":mad:" + scene_id), 100)
		var resisted := mad_roll <= wp_threshold
		var duration := 1 if resisted else 2
		active_madness = {
			"id": str(entry.get("id", "mad_%d" % idx)),
			"title": entry["title"],
			"text": entry["text"],
			"hallucination_choice_text": str(entry.get("hallucination_choice_text", "回应阴影中的低语（幻觉）")),
			"remaining_checks": duration,
			"turns_left": duration,
			"resisted": resisted,
			"willpower_roll": mad_roll,
			"willpower_threshold": wp_threshold,
			"trigger": "low_san" if (low_san_cross and scene_sanity_loss < 5) else "shock",
		}


func recover_madness() -> Dictionary:
	if active_madness.is_empty():
		return {"ok": false, "recovered_title": ""}
	var title := str(active_madness.get("title", ""))
	active_madness = {}
	return {"ok": true, "recovered_title": title}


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


func _enter(destination: String, repeat_visit: bool = false) -> void:
	scene_id = destination
	active_event = {}
	scene_sanity_loss = 0
	last_wound = {}
	_scene_extra_text = ""
	if not repeat_visit:
		last_repeat_text = ""
	var scene: Dictionary = _scenes.get(scene_id, {})
	if not str(scene.get("chapter", "")).is_empty():
		_current_chapter = str(scene["chapter"])
	if not repeat_visit:
		_collect(scene.get("clue", ""))
		var first_visit := not _visited.has(scene_id)
		if first_visit and scene.has("sanity_loss"):
			var bounds: Array = scene["sanity_loss"]
			var raw_san := _rng.randi_range(int(bounds[0]), int(bounds[1]))
			if raw_san > 0 and (bool(_active_wards.get("mind_shield", false)) or bool(_active_wards.get("elder_sign", false))):
				raw_san = maxi(1, floori(float(raw_san) / 2.0))
			scene_sanity_loss = mini(sanity, raw_san)
			sanity -= scene_sanity_loss
		if first_visit and scene.has("damage"):
			var bounds: Array = scene["damage"]
			var damage := _rng.randi_range(int(bounds[0]), int(bounds[1]))
			var blocked := mini(damage, total_guard())
			var applied := mini(hp, damage - blocked)
			hp -= applied
			last_wound = {"applied": applied, "blocked": blocked}
		if first_visit and scene.get("event", false):
			_draw_event(scene)
		for t: Dictionary in _task_defs:
			if str(t.get("start_scene", "")) == scene_id:
				_activate_task(str(t.get("id", "")))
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
		active_madness["turns_left"] = int(active_madness["remaining_checks"])
		if int(active_madness["remaining_checks"]) <= 0:
			active_madness = {}
	for index in absi(dice):
		var extra := _rng.randi_range(0, 9) * 10 + first % 10
		candidates.append(100 if extra == 0 else extra)
	var roll: int = candidates.max() if dice < 0 else candidates.min()
	var success := roll <= threshold
	var level := _roll_level(roll, threshold)
	if success:
		mark_skill_ticked(str(check["skill"]))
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
			if _legacy_single_gear() and not in_combat() and skill_id in ["fight", "brawl"]:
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
	for opt_field in ["san", "luck", "mp", "credit_rating"]:
		if value.has(opt_field):
			var v: Variant = value[opt_field]
			var lower := 0 if opt_field in ["mp", "credit_rating"] else 1
			if not (v is int or v is float) or v < lower or v > 99 or v != floorf(v):
				return false
	for sp_field in ["spells", "starting_spells"]:
		if value.has(sp_field):
			var spv: Variant = value[sp_field]
			if not spv is Array:
				return false
			for s: Variant in spv:
				if not s is String or str(s).strip_edges().is_empty():
					return false
	if value.has("portrait") and not value["portrait"] is String:
		return false
	if value.has("cash"):
		var cv: Variant = value["cash"]
		if not (cv is String or cv is Dictionary or cv is int or cv is float):
			return false
	if value.has("backstory"):
		var bv: Variant = value["backstory"]
		if not (bv is String or bv is Dictionary):
			return false
	if value.has("inventory"):
		var inv_list: Variant = value["inventory"]
		if not inv_list is Array:
			return false
		for entry: Variant in inv_list:
			if not entry is Dictionary:
				return false
			var ed: Dictionary = entry
			if not ed.get("name") is String or str(ed["name"]).strip_edges().is_empty():
				return false
			if ed.has("qty"):
				var q: Variant = ed["qty"]
				if not (q is int or (q is float and q == floorf(q))) or int(q) < 1:
					return false
	return true


func _init_personal_pack() -> void:
	var source_items: Array = []
	var from_kit := false
	if investigator.has("inventory") and investigator["inventory"] is Array:
		source_items = investigator["inventory"]
	else:
		var occ := str(investigator.get("occupation", investigator.get("role", "")))
		source_items = OccupationsRef.starting_kit(occ)
		from_kit = true
	for raw: Variant in source_items:
		var enriched := _enrich_inventory_item(raw, from_kit)
		if enriched.is_empty():
			continue
		var pid := "%s%d" % [PERSONAL_ID_PREFIX, _personal_order.size()]
		enriched["id"] = pid
		var qty := maxi(1, int(enriched.get("qty", 1)))
		var count := int(enriched.get("charges", 1)) * qty if int(enriched.get("heal", 0)) > 0 else qty
		_equipment[pid] = enriched
		_personal_order.append(pid)
		_personal_pack[pid] = count


func _enrich_inventory_item(raw: Variant, skip_catalog: bool = false) -> Dictionary:
	var item: Dictionary = {}
	if raw is String:
		item = {"name": str(raw).strip_edges()}
	elif raw is Dictionary:
		item = (raw as Dictionary).duplicate(true)
	else:
		return {}
	var item_name := str(item.get("name", "")).strip_edges()
	if item_name.is_empty():
		return {}
	item["name"] = item_name
	if not skip_catalog:
		var cat: Dictionary = Catalog.lookup(item_name)
		for key: Variant in cat:
			var k := str(key)
			if not item.has(k):
				item[k] = cat[k]
			elif k == "skill_tags" and item[k] is Array and (item[k] as Array).is_empty():
				item[k] = cat[k]
	item["qty"] = maxi(1, int(item.get("qty", 1)))
	if not item.has("slot"):
		item["slot"] = _item_slot(item)
	if str(item["slot"]) == "medical" and not item.has("charges"):
		item["charges"] = 1
	if not item.has("description") and item.has("notes"):
		item["description"] = str(item["notes"])
	return item


func _serialize_personal_pack() -> Dictionary:
	var pack_copy := {}
	for pid: String in _personal_order:
		if _personal_pack.has(pid):
			pack_copy[pid] = int(_personal_pack[pid])
	return {
		"pack": pack_copy,
		"order": _personal_order.duplicate(),
		"weapon_id": _weapon_id if _is_personal_id(_weapon_id) else "",
		"armor_id": _armor_id if _is_personal_id(_armor_id) else "",
	}


func _has_authored_timed_tasks() -> bool:
	var tasks: Variant = story.get("timed_tasks", [])
	return tasks is Array and not (tasks as Array).is_empty()


func _init_timed_tasks() -> void:
	var has_authored := _has_authored_timed_tasks()
	if has_authored:
		for scene: Dictionary in story.get("scenes", []):
			for c: Variant in scene.get("choices", []):
				if c is Dictionary:
					var st := str((c as Dictionary).get("start_task", ""))
					if not st.is_empty():
						_task_started_by_choice[st] = true
		var raw_tasks: Array = story.get("timed_tasks", [])
		for raw_t: Variant in raw_tasks:
			if not raw_t is Dictionary:
				continue
			var t := (raw_t as Dictionary).duplicate(true)
			var tid := str(t.get("id", ""))
			if tid.is_empty() or _task_by_id.has(tid):
				continue
			_task_defs.append(t)
			_task_by_id[tid] = t
			var has_start_scene := not str(t.get("start_scene", "")).is_empty()
			if not has_start_scene and not _task_started_by_choice.has(tid):
				_activate_task(tid)
	elif story.has("time_limit") and int(story["time_limit"]) > 0:
		var limit_min := int(story["time_limit"])
		var synth := {
			"id": "__time_limit",
			"title": "调查时限",
			"minutes": limit_min,
			"warn_minutes": DEFAULT_WARN_MINUTES,
			"_synthetic_limit": true,
		}
		_task_defs.append(synth)
		_task_by_id["__time_limit"] = synth
		_activate_task("__time_limit")


func _activate_task(task_id: String, record: Dictionary = {}) -> void:
	if task_id.is_empty() or _task_active.has(task_id) or _task_completed.has(task_id) or _task_expired.has(task_id):
		return
	var t: Dictionary = _task_by_id.get(task_id, {})
	if t.is_empty():
		return
	var deadline_elapsed := elapsed_minutes
	var deadline_text := str(t.get("deadline", ""))
	if not deadline_text.is_empty():
		var target_unwrapped := _unwrap_target_minutes(deadline_text)
		if target_unwrapped >= 0:
			deadline_elapsed = target_unwrapped - _start_clock_minutes()
		elif t.has("minutes"):
			deadline_elapsed = elapsed_minutes + int(t["minutes"])
	elif t.has("minutes"):
		deadline_elapsed = elapsed_minutes + int(t["minutes"])
	if deadline_text.is_empty():
		if clock_enabled():
			var total_m := posmod(_start_clock_minutes() + deadline_elapsed, 1440)
			deadline_text = "%02d:%02d" % [total_m / 60, total_m % 60]
		else:
			deadline_text = "限时 %d 分钟" % int(t.get("minutes", deadline_elapsed))
	_task_active[task_id] = {
		"id": task_id,
		"title": str(t.get("title", task_id)),
		"started_at": elapsed_minutes,
		"deadline_elapsed": deadline_elapsed,
		"deadline_text": deadline_text,
		"expire_scene": str(t.get("expire_scene", "")),
		"warn_minutes": int(t.get("warn_minutes", DEFAULT_WARN_MINUTES)),
		"_synthetic_limit": bool(t.get("_synthetic_limit", false)),
	}
	if not bool(t.get("_synthetic_limit", false)):
		_add_milestone("接取限时任务：%s" % str(t.get("title", task_id)))
		if not record.is_empty():
			var started_list: Array = record.get("started_tasks", [])
			started_list.append(task_id)
			record["started_tasks"] = started_list


func _complete_task(task_id: String, record: Dictionary = {}) -> void:
	if not _task_active.has(task_id):
		return
	var state: Dictionary = _task_active[task_id]
	if elapsed_minutes > int(state.get("deadline_elapsed", 0)):
		return
	_task_active.erase(task_id)
	_task_completed[task_id] = {
		"id": task_id,
		"title": str(state.get("title", task_id)),
		"completed_at": elapsed_minutes,
	}
	if not bool(state.get("_synthetic_limit", false)):
		_add_milestone("完成限时任务：%s" % str(state.get("title", task_id)))
		if not record.is_empty():
			var done_list: Array = record.get("completed_tasks", [])
			done_list.append(task_id)
			record["completed_tasks"] = done_list


func active_tasks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for t: Dictionary in _task_defs:
		var tid := str(t.get("id", ""))
		if not _task_active.has(tid):
			continue
		var state: Dictionary = _task_active[tid]
		var remaining := maxi(0, int(state.get("deadline_elapsed", 0)) - elapsed_minutes)
		var warn_min := int(state.get("warn_minutes", DEFAULT_WARN_MINUTES))
		result.append({
			"id": tid,
			"title": str(state.get("title", tid)),
			"remaining": remaining,
			"deadline_text": str(state.get("deadline_text", "")),
			"warning": remaining <= warn_min,
		})
	return result


func _serialize_timed_tasks() -> Dictionary:
	return {
		"active": _task_active.duplicate(true),
		"completed": _task_completed.duplicate(true),
		"expired": _task_expired.duplicate(true),
	}


func _check_timed_tasks_expiry(record: Dictionary = {}) -> void:
	if not current().get("ending", "").is_empty():
		return
	for t: Dictionary in _task_defs:
		var tid := str(t.get("id", ""))
		if not _task_active.has(tid):
			continue
		var state: Dictionary = _task_active[tid]
		if bool(state.get("_synthetic_limit", false)):
			continue
		var remaining := int(state.get("deadline_elapsed", 0)) - elapsed_minutes
		if remaining <= 0:
			_task_active.erase(tid)
			_task_expired[tid] = {
				"id": tid,
				"title": str(state.get("title", tid)),
				"expired_at": elapsed_minutes,
			}
			_add_milestone("限时任务超时：%s" % str(state.get("title", tid)))
			if not record.is_empty():
				var exp_list: Array = record.get("expired_tasks", [])
				exp_list.append(tid)
				record["expired_tasks"] = exp_list
			var exp_scene := str(state.get("expire_scene", ""))
			if not exp_scene.is_empty() and _scenes.has(exp_scene) and exp_scene != scene_id:
				_enter(exp_scene)
				_check_defeat_and_madness()
				break


func _append_new_clues(action_meta: Dictionary, before_clues: Array) -> void:
	var gained: Array = action_meta.get("gained_clues", [])
	for c: Variant in clues:
		if not before_clues.has(c) and not gained.has(c):
			gained.append(str(c))
	action_meta["gained_clues"] = gained


func _record_investigation(dest: String, action_meta: Dictionary) -> void:
	if not bool(action_meta.get("is_consumable", false)):
		return
	var sid := str(action_meta.get("scene_id", ""))
	if sid.is_empty():
		return
	var index := int(action_meta.get("index", -1))
	if index < 0:
		return
	var scene_map: Dictionary = _investigated.get(sid, {})
	var gained: Array = []
	for c: Variant in action_meta.get("gained_clues", []):
		var cs := str(c)
		if not cs.is_empty() and not gained.has(cs):
			gained.append(cs)
	scene_map[str(index)] = {
		"index": index,
		"choice_id": str(action_meta.get("choice_id", "")),
		"label": str(action_meta.get("label", "")),
		"destination": dest,
		"clues": gained,
	}
	_investigated[sid] = scene_map


func _lookup_investigated_destination(sid: String, index: int, choice: Dictionary) -> String:
	var scene_map: Dictionary = _investigated.get(sid, {})
	var entry: Variant = scene_map.get(str(index))
	if entry is Dictionary:
		var dest := str((entry as Dictionary).get("destination", ""))
		if not dest.is_empty():
			return dest
	var cid := str(choice.get("id", ""))
	var label := str(choice.get("label", ""))
	for key: Variant in scene_map:
		var val: Variant = scene_map[key]
		if val is Dictionary:
			var vd: Dictionary = val
			if (not cid.is_empty() and str(vd.get("choice_id", "")) == cid) or (not label.is_empty() and str(vd.get("label", "")) == label):
				var dest := str(vd.get("destination", ""))
				if not dest.is_empty():
					return dest
	return str(choice.get("to", ""))


# ==============================================================================
# v5.0 Core Rules: Economy, Shop, Bribe, Psychology, Tool Tags,
# Objectives & Multi-Route Evacuation, Field/Combat Spells, Skill Growth
# ==============================================================================

func credit_rating() -> int:
	var ext: Variant = investigator.get("skills_ext", {})
	if ext is Dictionary and (ext as Dictionary).has("credit_rating"):
		return clampi(int((ext as Dictionary)["credit_rating"]), 0, 99)
	if investigator.has("credit_rating") and investigator["credit_rating"] != null:
		return clampi(int(investigator["credit_rating"]), 0, 99)
	var cash_raw: Variant = investigator.get("cash")
	if cash_raw is Dictionary and (cash_raw as Dictionary).has("credit_rating"):
		return clampi(int((cash_raw as Dictionary)["credit_rating"]), 0, 99)
	var occ_key := str(investigator.get("occupation", investigator.get("role", ""))).strip_edges()
	if not occ_key.is_empty():
		for item: Dictionary in OccupationsRef.LIST:
			if str(item.get("id", "")) == occ_key or str(item.get("name", "")) == occ_key:
				var cr_range: Array[int] = OccupationsRef.credit_range(item)
				return floori(float(cr_range[0] + cr_range[1]) / 2.0)
	return 25


func purchasing_power() -> Dictionary:
	var budget: Dictionary = Catalog.credit_to_budget(credit_rating())
	budget["wallet_cash"] = wallet_cash
	return budget


func _parse_cash_int(val: Variant) -> int:
	if val == null:
		return -1
	if val is int:
		return int(val) if int(val) >= 0 else -1
	if val is float:
		if is_nan(float(val)) or float(val) < 0.0:
			return -1
		return roundi(float(val))
	if val is Dictionary:
		var d: Dictionary = val
		if d.has("cash"):
			return _parse_cash_int(d["cash"])
		if d.has("amount"):
			return _parse_cash_int(d["amount"])
		return -1
	if val is String:
		var raw := str(val).strip_edges()
		if raw.is_empty():
			return -1
		var digits := ""
		for i in raw.length():
			var ch := raw.substr(i, 1)
			if ch >= "0" and ch <= "9":
				digits += ch
			elif not digits.is_empty():
				break
		if not digits.is_empty() and digits.is_valid_int():
			return digits.to_int()
	return -1


func _initial_wallet_cash() -> int:
	if investigator.has("cash"):
		var parsed := _parse_cash_int(investigator["cash"])
		if parsed >= 0:
			return parsed
	var budget: Dictionary = Catalog.credit_to_budget(credit_rating())
	return maxi(0, int(budget.get("cash", 50)))


func _add_personal_item(item_name: String, qty: int = 1, overrides: Dictionary = {}) -> Dictionary:
	var raw := {"name": item_name, "qty": maxi(1, qty)}
	for k: Variant in overrides:
		raw[k] = overrides[k]
	var enriched := _enrich_inventory_item(raw, false)
	if enriched.is_empty():
		return {}
	for pid: String in _personal_order:
		if not _personal_pack.has(pid) or not _equipment.has(pid):
			continue
		if pid == _weapon_id or pid == _armor_id:
			continue
		var existing: Dictionary = _equipment[pid]
		if str(existing.get("name", "")) == str(enriched["name"]):
			var add_qty := int(enriched["qty"])
			existing["qty"] = int(existing.get("qty", 1)) + add_qty
			if int(existing.get("heal", 0)) > 0:
				_personal_pack[pid] = int(_personal_pack[pid]) + int(existing.get("charges", 1)) * add_qty
			else:
				_personal_pack[pid] = int(_personal_pack[pid]) + add_qty
			return existing
	var pid := "%s%d" % [PERSONAL_ID_PREFIX, _personal_order.size()]
	enriched["id"] = pid
	var q := maxi(1, int(enriched.get("qty", 1)))
	var count := int(enriched.get("charges", 1)) * q if int(enriched.get("heal", 0)) > 0 else q
	_equipment[pid] = enriched
	_personal_order.append(pid)
	_personal_pack[pid] = count
	return enriched


func _shop_item_unit_cost(item_name: String) -> int:
	var scene_shop_def: Variant = current().get("shop")
	if scene_shop_def is Dictionary and (scene_shop_def as Dictionary).get("items") is Array:
		for raw_it: Variant in (scene_shop_def as Dictionary)["items"]:
			if raw_it is Dictionary and str((raw_it as Dictionary).get("name", "")).strip_edges() == item_name:
				if (raw_it as Dictionary).has("cost"):
					return maxi(0, int((raw_it as Dictionary)["cost"]))
	var cat: Dictionary = Catalog.lookup(item_name)
	if cat.has("cost"):
		return maxi(0, int(cat["cost"]))
	return 15


func buy_item(item_name: String, qty: int = 1, price_mult: float = 1.0) -> Dictionary:
	if not _pending.is_empty() or in_combat() or not current().get("ending", "").is_empty():
		return {"ok": false, "error": "当前状态无法购买物品。", "item": {}, "cost": 0, "remaining_cash": wallet_cash}
	var clean_name := item_name.strip_edges()
	if clean_name.is_empty() or qty < 1 or price_mult < 0.0:
		return {"ok": false, "error": "无效的商品或数量。", "item": {}, "cost": 0, "remaining_cash": wallet_cash}
	var unit_cost := _shop_item_unit_cost(clean_name)
	var cost := maxi(0, roundi(float(unit_cost * qty) * price_mult))
	if unit_cost > 0 and price_mult > 0.0 and cost == 0:
		cost = 1
	if wallet_cash < cost:
		return {
			"ok": false,
			"error": "现金不足：需要 $%d，当前仅有 $%d。" % [cost, wallet_cash],
			"item": {},
			"cost": cost,
			"remaining_cash": wallet_cash,
		}
	wallet_cash -= cost
	var added := _add_personal_item(clean_name, qty)
	_add_milestone("购入装备：%s ×%d（-$%d）" % [clean_name, qty, cost])
	if not _replaying_v5:
		_v5_actions.append({
			"at_step": _action_log.size(),
			"type": "buy",
			"name": clean_name,
			"qty": qty,
			"price_mult": price_mult,
		})
	return {
		"ok": true,
		"error": "",
		"item": added.duplicate(true),
		"cost": cost,
		"remaining_cash": wallet_cash,
	}


func scene_shop(shop_override: Dictionary = {}) -> Dictionary:
	var raw: Variant = shop_override if not shop_override.is_empty() else current().get("shop")
	if not raw is Dictionary or (raw as Dictionary).is_empty():
		return {
			"available": false,
			"title": "",
			"max_tier": "basic",
			"price_mult": 1.0,
			"items": [],
			"wallet_cash": wallet_cash,
		}
	var sdef: Dictionary = raw
	var default_tier := str(purchasing_power().get("max_shop_tier", "restricted"))
	var max_tier := str(sdef.get("max_tier", default_tier))
	var price_mult := float(sdef.get("price_mult", 1.0))
	var items: Array[Dictionary] = []
	var custom_items: Variant = sdef.get("items")
	if custom_items is Array and not (custom_items as Array).is_empty():
		for entry: Variant in custom_items:
			var nm := ""
			var custom_cost := -1
			if entry is String:
				nm = str(entry).strip_edges()
			elif entry is Dictionary:
				nm = str((entry as Dictionary).get("name", "")).strip_edges()
				if (entry as Dictionary).has("cost"):
					custom_cost = int((entry as Dictionary)["cost"])
			if nm.is_empty():
				continue
			var item := Catalog.lookup(nm)
			item["name"] = nm
			var base_cost := custom_cost if custom_cost >= 0 else int(item.get("cost", 15))
			item["base_cost"] = base_cost
			item["cost"] = maxi(0, roundi(float(base_cost) * price_mult))
			if entry is Dictionary:
				for k: Variant in (entry as Dictionary):
					if str(k) != "cost":
						item[k] = (entry as Dictionary)[k]
			items.append(item)
	else:
		for cat_item: Dictionary in Catalog.shop_catalog("", max_tier):
			var copy := cat_item.duplicate(true)
			var base_cost := int(copy.get("cost", 15))
			copy["base_cost"] = base_cost
			copy["cost"] = maxi(0, roundi(float(base_cost) * price_mult))
			items.append(copy)
	return {
		"available": true,
		"title": str(sdef.get("title", "黑市与补给")),
		"max_tier": max_tier,
		"price_mult": price_mult,
		"items": items,
		"wallet_cash": wallet_cash,
	}


func _bribe_effective_cost(amount: int) -> Dictionary:
	var cr := credit_rating()
	var discount_rate := 0.20 if cr >= 70 else (0.10 if cr >= 50 else 0.0)
	var bonus_dice := 2 if cr >= 80 else (1 if cr >= 50 else 0)
	var base := maxi(0, amount)
	var effective := base
	if base > 0 and discount_rate > 0.0:
		effective = maxi(1, roundi(float(base) * (1.0 - discount_rate)))
	return {
		"cost": effective,
		"discount": maxi(0, base - effective),
		"bonus_dice": bonus_dice,
	}


func bribe_npc(contact_id: String, amount: int, difficulty: String = "regular", bonus_trust: int = 2) -> Dictionary:
	if not _pending.is_empty() or in_combat() or not current().get("ending", "").is_empty():
		return {"ok": false, "error": "当前状态无法进行打点。", "cost": 0, "remaining_cash": wallet_cash, "success": false, "bypassed": false, "bypass_flag": "", "trust_delta": 0, "roll": {}}
	var cid := contact_id.strip_edges()
	if cid.is_empty() or amount < 0:
		return {"ok": false, "error": "无效的打点对象或金额。", "cost": 0, "remaining_cash": wallet_cash, "success": false, "bypassed": false, "bypass_flag": "", "trust_delta": 0, "roll": {}}
	var pricing := _bribe_effective_cost(amount)
	var effective_cost: int = int(pricing["cost"])
	var bonus_dice: int = int(pricing["bonus_dice"])
	if wallet_cash < effective_cost:
		return {
			"ok": false,
			"error": "现金不足：打点需要 $%d，当前仅有 $%d。" % [effective_cost, wallet_cash],
			"contact": cid,
			"cost": effective_cost,
			"base_cost": amount,
			"discount": int(pricing["discount"]),
			"bonus_dice": bonus_dice,
			"remaining_cash": wallet_cash,
			"success": false,
			"bypassed": false,
			"bypass_flag": "",
			"trust_delta": 0,
			"trust": int(trust.get(cid, 0)),
			"roll": {},
		}
	wallet_cash -= effective_cost
	var best_skill := "credit_rating"
	var best_val := skill_value("credit_rating")
	for cand: String in ["persuade", "charm", "fast_talk"]:
		var cv := skill_value(cand)
		if cv > best_val:
			best_val = cv
			best_skill = cand
	var diff := difficulty if DIFFICULTY_DIVISORS.has(difficulty) else "regular"
	var roll := _roll({"skill": best_skill, "difficulty": diff, "dice": bonus_dice})
	var trust_delta := 0
	var bypassed := false
	var msg := ""
	var cname := _contact_name(cid)
	if bool(roll["success"]):
		bypassed = true
		trust_delta = bonus_trust + (1 if str(roll["level"]) in ["hard", "extreme", "critical"] else 0)
		msg = "%s不动声色地收下打点，信任 %+d 并为你放行。" % [cname, trust_delta]
	elif str(roll["level"]) == "fumble":
		bypassed = false
		trust_delta = -1
		msg = "你的试探显得过于露骨，%s面露警惕，收下钞票却拒绝合作。" % cname
	else:
		bypassed = true
		trust_delta = maxi(1, floori(float(bonus_trust) / 2.0)) if bonus_trust > 0 else 0
		msg = "%s犹豫片刻还是收下现金，勉强替你开了口子（信任 %+d）。" % [cname, trust_delta]
	trust[cid] = clampi(int(trust.get(cid, 0)) + trust_delta, -100, 100)
	var npc_delta := 2 if (bypassed and bool(roll["success"])) else (-1 if str(roll["level"]) == "fumble" else (1 if bypassed else 0))
	if npc_delta != 0:
		adjust_npc_trust(cid, npc_delta, "现金打点")
	if bypassed:
		_bribed_contacts[cid] = true
	_add_milestone("打点 %s（-$%d，信任 %+d）" % [cname, effective_cost, trust_delta])
	if not _replaying_v5:
		_v5_actions.append({
			"at_step": _action_log.size(),
			"type": "bribe",
			"contact": cid,
			"amount": amount,
			"difficulty": diff,
			"bonus_trust": bonus_trust,
		})
	return {
		"ok": true,
		"error": "",
		"contact": cid,
		"cost": effective_cost,
		"base_cost": amount,
		"discount": int(pricing["discount"]),
		"bonus_dice": bonus_dice,
		"remaining_cash": wallet_cash,
		"success": bool(roll["success"]),
		"bypassed": bypassed,
		"bypass_flag": ("bribe:" + cid) if bypassed else "",
		"trust_delta": trust_delta,
		"trust": int(trust[cid]),
		"roll": roll,
		"message": msg,
	}


func is_bribed(contact_id: String) -> bool:
	return _bribed_contacts.has(contact_id.strip_edges())


func scene_bribe() -> Dictionary:
	var raw: Variant = current().get("bribe")
	if not raw is Dictionary or (raw as Dictionary).is_empty():
		return {"available": false}
	var bdef: Dictionary = raw
	var cid := str(bdef.get("contact", ""))
	var base_cost := int(bdef.get("cost", 0))
	var pricing := _bribe_effective_cost(base_cost)
	return {
		"available": not is_bribed(cid),
		"already_bribed": is_bribed(cid),
		"contact": cid,
		"contact_name": _contact_name(cid),
		"base_cost": base_cost,
		"cost": int(pricing["cost"]),
		"discount": int(pricing["discount"]),
		"trust": int(bdef.get("trust", 2)),
		"clue": str(bdef.get("clue", "")),
		"to": str(bdef.get("to", "")),
		"difficulty": str(bdef.get("difficulty", "regular")),
		"can_afford": wallet_cash >= int(pricing["cost"]),
	}


func psychology_available() -> bool:
	if not _pending.is_empty() or in_combat() or not current().get("ending", "").is_empty():
		return false
	if _psych_checked.has(scene_id):
		return false
	var sc := current()
	if sc.get("psychology") is Dictionary and not (sc["psychology"] as Dictionary).is_empty():
		return true
	return not str(sc.get("speaker", "")).strip_edges().is_empty()


func psychology_check(speaker: String = "") -> Dictionary:
	if not _pending.is_empty() or in_combat() or not current().get("ending", "").is_empty():
		return {"ok": false, "already_checked": false, "error": "当前状态无法进行心理学审视。"}
	if _psych_checked.has(scene_id):
		return {
			"ok": false,
			"already_checked": true,
			"error": "本场景已经进行过心理学审视。",
			"previous": (_psych_checked[scene_id] as Dictionary).duplicate(true),
		}
	var sc := current()
	var psych_def: Dictionary = sc["psychology"] if sc.get("psychology") is Dictionary else {}
	var target_speaker := speaker.strip_edges()
	if target_speaker.is_empty():
		target_speaker = str(psych_def.get("speaker", sc.get("speaker", ""))).strip_edges()
	if target_speaker.is_empty():
		return {"ok": false, "already_checked": false, "error": "当前场景没有可审视的发言人。"}
	var diff := str(psych_def.get("difficulty", "regular"))
	if not DIFFICULTY_DIVISORS.has(diff):
		diff = "regular"
	var roll := _roll({"skill": "psychology", "difficulty": diff})
	var truth := ""
	var lie_tell := ""
	var gained_clue := ""
	var hint := ""
	var authored := not psych_def.is_empty()
	if bool(roll["success"]):
		if authored:
			truth = str(psych_def.get("truth", "")).strip_edges()
			lie_tell = str(psych_def.get("lie_tell", "")).strip_edges()
			var c_str := str(psych_def.get("clue", "")).strip_edges()
			if not c_str.is_empty():
				_collect(c_str)
				gained_clue = c_str
			var parts := PackedStringArray()
			if not lie_tell.is_empty():
				parts.append("神态破绽：%s" % lie_tell)
			if not truth.is_empty():
				parts.append("真实意图：%s" % truth)
			hint = "\n".join(parts)
		else:
			var mood := str(sc.get("mood", "")).to_lower()
			var tense := mood in ["tense", "dread", "danger", "combat", "horror"] or sc.has("sanity_loss")
			if str(roll["level"]) in ["hard", "extreme", "critical"]:
				if tense:
					lie_tell = "%s语速偏急，视线数次掠过侧方，明显在刻意回避某个关键细节。" % target_speaker
					truth = "对方隐瞒了与当前危险直接相关的内情。"
				else:
					truth = "%s的呼吸与眼神一致，所言基本属实，但情绪深处仍存顾忌。" % target_speaker
				hint = (lie_tell + "\n" + truth).strip_edges()
			else:
				if tense:
					lie_tell = "%s的指节发紧、停顿略显生硬，话语里或许留有半截未说出口的真相。" % target_speaker
					hint = lie_tell
				else:
					truth = "%s的神态与语气大体自然，暂时未见明显伪装痕迹。" % target_speaker
					hint = truth
		_add_milestone("心理学审视：%s（成功）" % target_speaker)
		adjust_npc_trust(target_speaker, 1, "洞悉实情")
	else:
		if str(roll["level"]) == "fumble":
			hint = "你的注视太过露骨，%s察觉到了试探，表情瞬间收敛得滴水不漏。" % target_speaker
			adjust_npc_trust(target_speaker, -1, "试探败露")
		else:
			hint = "%s神色沉稳，你一时未能从对方的微表情与语调中捕捉到可靠破绽。" % target_speaker
	var res := {
		"ok": true,
		"already_checked": false,
		"scene_id": scene_id,
		"speaker": target_speaker,
		"success": bool(roll["success"]),
		"lie_caught": bool(roll["success"]) and not lie_tell.is_empty(),
		"roll": roll,
		"truth": truth,
		"lie_tell": lie_tell,
		"clue": gained_clue,
		"hint": hint,
		"authored": authored,
		"trust_delta": last_trust_delta.duplicate(true),
	}
	_psych_checked[scene_id] = res.duplicate(true)
	if not _replaying_v5:
		_v5_actions.append({
			"at_step": _action_log.size(),
			"type": "psych",
			"speaker": speaker,
		})
	return res


func tool_tag_label(tag: String) -> String:
	return str(TOOL_TAG_NAMES.get(tag.strip_edges(), tag))


static func _extract_tool_tags(obj: Dictionary) -> PackedStringArray:
	var tags := PackedStringArray()
	for field in ["requires_tool_tag", "required_tool_tag"]:
		if not obj.has(field) or obj[field] == null:
			continue
		var raw: Variant = obj[field]
		if raw is String:
			var t := str(raw).strip_edges()
			if not t.is_empty() and not tags.has(t):
				tags.append(t)
		elif raw is Array:
			for entry: Variant in raw:
				var t := str(entry).strip_edges()
				if not t.is_empty() and not tags.has(t):
					tags.append(t)
	return tags


func _all_held_items() -> Array[Dictionary]:
	var seen := {}
	var items: Array[Dictionary] = []
	for id: String in [equipment_id, _weapon_id, _armor_id]:
		if not id.is_empty() and not seen.has(id) and _equipment.has(id):
			seen[id] = true
			items.append(_equipment[id])
	for id: String in _pack:
		if not seen.has(id) and _equipment.has(id):
			seen[id] = true
			items.append(_equipment[id])
	for pid: String in _personal_order:
		if _personal_pack.has(pid) and not seen.has(pid) and _equipment.has(pid):
			seen[pid] = true
			items.append(_equipment[pid])
	return items


func has_tool_tag(tag: String) -> bool:
	var want := tag.strip_edges()
	if want.is_empty():
		return true
	if want == "occult_ward" and bool(_active_wards.get("elder_sign", false)):
		return true
	for item: Dictionary in _all_held_items():
		if str(item.get("scene_tag", "")).strip_edges() == want:
			return true
		var stags: Variant = item.get("scene_tags", [])
		if stags is Array and (stags as Array).has(want):
			return true
		var nm := str(item.get("name", "")).strip_edges()
		if not nm.is_empty():
			var cat: Dictionary = Catalog.lookup(nm)
			if str(cat.get("scene_tag", "")).strip_edges() == want:
				return true
	return false


func missing_tool_tags(choice_or_scene: Dictionary) -> PackedStringArray:
	var missing := PackedStringArray()
	for tag: String in _extract_tool_tags(choice_or_scene):
		if not has_tool_tag(tag) and not missing.has(tag):
			missing.append(tag)
	return missing


func scene_tool_warnings() -> Dictionary:
	var sc := current()
	var req := _extract_tool_tags(sc)
	var miss := missing_tool_tags(sc)
	var warns := PackedStringArray()
	for t: String in miss:
		warns.append("当前险境建议配备：%s（%s）" % [tool_tag_label(t), t])
	return {
		"required": req,
		"missing": miss,
		"warnings": warns,
	}


func objective_progress() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw: Variant = story.get("objectives_checklist", [])
	if not raw is Array:
		return result
	for entry: Variant in raw:
		if not entry is Dictionary:
			continue
		var obj: Dictionary = entry
		var oid := str(obj.get("id", ""))
		var title := str(obj.get("title", oid))
		var optional := bool(obj.get("optional", false))
		var req_clues: Array[String] = []
		if obj.get("required_clues") is Array:
			for c: Variant in obj["required_clues"]:
				var cs := str(c).strip_edges()
				if not cs.is_empty():
					req_clues.append(cs)
		elif obj.has("required_clue") and not str(obj["required_clue"]).strip_edges().is_empty():
			req_clues.append(str(obj["required_clue"]).strip_edges())
		var req_scene := str(obj.get("required_scene", "")).strip_edges()
		var have_clues := 0
		for c: String in req_clues:
			if clues.has(c):
				have_clues += 1
		var clues_ok := have_clues == req_clues.size()
		var scene_ok := req_scene.is_empty() or _visited.has(req_scene)
		var done := clues_ok and scene_ok and (not req_clues.is_empty() or not req_scene.is_empty())
		var progress_text := ""
		if done:
			progress_text = "已完成"
		elif not req_clues.is_empty() and not req_scene.is_empty():
			if scene_ok:
				progress_text = "线索 %d/%d" % [have_clues, req_clues.size()]
			else:
				progress_text = "线索 %d/%d · 待抵达目标地点" % [have_clues, req_clues.size()]
		elif not req_clues.is_empty():
			progress_text = "线索 %d/%d" % [have_clues, req_clues.size()]
		elif not req_scene.is_empty():
			progress_text = "待抵达目标地点"
		else:
			progress_text = "进行中"
		result.append({
			"id": oid,
			"title": title,
			"done": done,
			"progress_text": progress_text,
			"optional": optional,
		})
	return result


func evacuation_status() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw: Variant = story.get("evacuation_options", [])
	if not raw is Array:
		return result
	for entry: Variant in raw:
		if not entry is Dictionary:
			continue
		var opt: Dictionary = entry
		var eid := str(opt.get("id", ""))
		var title := str(opt.get("title", eid))
		var method := str(opt.get("method", ""))
		var target_scene := str(opt.get("scene_id", ""))
		var desc := str(opt.get("description", ""))
		var missing := PackedStringArray()
		for tag: String in missing_tool_tags(opt):
			missing.append("缺少专用工具：%s" % tool_tag_label(tag))
		if opt.has("min_credit") and opt["min_credit"] != null:
			var need_cr := int(opt["min_credit"])
			if credit_rating() < need_cr:
				missing.append("信用评级不足：需 %d（当前 %d）" % [need_cr, credit_rating()])
		if opt.has("min_cash") and opt["min_cash"] != null:
			var need_cash := int(opt["min_cash"])
			if wallet_cash < need_cash:
				missing.append("现金不足：需 $%d（当前 $%d）" % [need_cash, wallet_cash])
		var req_clue_raw: Variant = opt.get("requires_clue")
		if req_clue_raw is String:
			var rc := str(req_clue_raw).strip_edges()
			if not rc.is_empty() and not clues.has(rc):
				missing.append("缺少线索：%s" % rc)
		elif req_clue_raw is Array:
			for c: Variant in req_clue_raw:
				var rc := str(c).strip_edges()
				if not rc.is_empty() and not clues.has(rc):
					missing.append("缺少线索：%s" % rc)
		if not _scenes.has(target_scene):
			missing.append("撤离终点未配置")
		result.append({
			"id": eid,
			"title": title,
			"method": method,
			"scene_id": target_scene,
			"unlocked": missing.is_empty(),
			"missing": missing,
			"description": desc,
		})
	return result


func evacuate(evac_id: String) -> bool:
	if not _pending.is_empty() or in_combat() or not current().get("ending", "").is_empty():
		return false
	var want_id := evac_id.strip_edges()
	var matched := {}
	for entry: Dictionary in evacuation_status():
		if str(entry["id"]) == want_id:
			matched = entry
			break
	if matched.is_empty() or not bool(matched.get("unlocked", false)):
		return false
	var dest := str(matched.get("scene_id", ""))
	if dest.is_empty() or not _scenes.has(dest):
		return false
	if not _replaying_v5:
		_v5_actions.append({
			"at_step": _action_log.size(),
			"type": "evacuate",
			"evac_id": want_id,
		})
	_add_milestone("启动撤离方案：%s" % str(matched.get("title", want_id)))
	var record := {
		"scene_id": scene_id,
		"title": current().get("title", ""),
		"choice": "撤离：" + str(matched.get("title", want_id)),
		"evacuate": want_id,
		"clock": clock_text(),
	}
	_enter_and_finalize(dest, record, "", {}, true)
	return true


func known_spells() -> Array[Dictionary]:
	var ids: Array[String] = []
	var has_explicit := investigator.has("spells") or investigator.has("starting_spells")
	if has_explicit:
		var raw: Variant = investigator.get("spells", investigator.get("starting_spells", []))
		if raw is Array:
			for s: Variant in raw:
				var sid := str(s).strip_edges()
				if not sid.is_empty() and not ids.has(sid):
					ids.append(sid)
	else:
		var occ := str(investigator.get("occupation", investigator.get("role", ""))).strip_edges()
		if not occ.is_empty():
			for sid: String in OccupationsRef.starting_spells(occ):
				if not ids.has(sid):
					ids.append(sid)
	for sid: String in _learned_spells:
		if not ids.has(sid):
			ids.append(sid)
	var result: Array[Dictionary] = []
	for sid: String in ids:
		var sp := SpellCatalogRef.get_spell(sid)
		if not sp.is_empty():
			result.append(sp)
	return result


func knows_spell(spell_id: String) -> bool:
	var want := spell_id.strip_edges()
	for sp: Dictionary in known_spells():
		if str(sp.get("id", "")) == want:
			return true
	return false


func active_ward_armor() -> int:
	return int(_active_wards.get("armor_bonus", 0))


func total_guard() -> int:
	return armor_guard() + active_ward_armor()


func cast_combat_spell(spell_id: String) -> Dictionary:
	if not in_combat():
		return {"ok": false, "error": "当前不在战斗中。"}
	var sid := spell_id.strip_edges()
	var res: Dictionary = Combat.cast_spell(self, _combat, sid, _rng)
	if not bool(res.get("ok", false)):
		return res
	if not _replaying_v5:
		_v5_actions.append({
			"at_step": _action_log.size(),
			"type": "combat_spell",
			"spell_id": sid,
		})
	_finalize_combat_outcome(res)
	return res


func cast_field_spell(spell_id: String) -> Dictionary:
	if in_combat():
		return {"ok": false, "error": "战斗中请使用战斗施法。"}
	if not _pending.is_empty() or not current().get("ending", "").is_empty():
		return {"ok": false, "error": "当前状态无法施放场外法术。"}
	var sid := spell_id.strip_edges()
	var spell: Dictionary = SpellCatalogRef.get_spell(sid)
	if spell.is_empty():
		return {"ok": false, "error": "未知法术：%s" % sid}
	if not knows_spell(sid):
		return {"ok": false, "error": "尚未掌握法术「%s」。" % str(spell.get("name", sid))}
	var target := str(spell.get("target", ""))
	var guard_bonus := int(spell.get("guard_bonus", 0))
	var heal_val := int(spell.get("heal", 0))
	if target == "combat" and guard_bonus <= 0 and heal_val <= 0:
		return {"ok": false, "error": "「%s」为战斗攻击法术，仅可在遭遇敌人时施放。" % str(spell.get("name", sid))}
	var mp_cost := int(spell.get("mp_cost", 0))
	var san_cost := int(spell.get("san_cost", 0))
	if mp < mp_cost:
		return {"ok": false, "error": "魔法值不足（需要 %d，当前 %d）。" % [mp_cost, mp]}
	if sanity < san_cost:
		return {"ok": false, "error": "理智不足（需要 %d，当前 %d）。" % [san_cost, sanity]}
	if heal_val > 0 and guard_bonus <= 0 and target != "investigate" and hp >= max_hp:
		return {"ok": false, "error": "生命值已满，无需施放治疗秘仪。"}

	mp -= mp_cost
	sanity = maxi(0, sanity - san_cost)
	var healed := 0
	var ward_added := 0
	var hint := ""
	var effect := str(spell.get("effect", ""))
	var parts := PackedStringArray()

	if heal_val > 0:
		healed = mini(max_hp - hp, heal_val)
		hp += healed
		parts.append("秘仪止血愈创，生命 +%d。" % healed)

	if guard_bonus > 0:
		ward_added = guard_bonus
		_active_wards["armor_bonus"] = int(_active_wards.get("armor_bonus", 0)) + guard_bonus
		parts.append("护盾生效，秘术护甲 +%d（当前法术护甲 %d）。" % [guard_bonus, int(_active_wards["armor_bonus"])])

	if effect == "ward_and_seal" or sid == "elder_sign":
		_active_wards["elder_sign"] = true
		parts.append("旧印庇护已激活：抵御邪祟并视作具备「秘术护符」条件。")
	elif effect == "san_shield" or sid == "mind_shield":
		_active_wards["mind_shield"] = true
		parts.append("精神屏障已激活：后续神话理智冲击减半。")

	if target == "investigate" or sid in ["reveal_illusion", "astral_sense"]:
		hint = _compute_divination_hint(sid)
		parts.append(hint)

	var msg := " ".join(parts)
	_add_milestone("施放法术：%s（MP −%d%s）" % [str(spell.get("name", sid)), mp_cost, "，SAN −%d" % san_cost if san_cost > 0 else ""])
	if not _replaying_v5:
		_v5_actions.append({
			"at_step": _action_log.size(),
			"type": "field_spell",
			"spell_id": sid,
		})
	_check_defeat_and_madness()
	return {
		"ok": true,
		"error": "",
		"spell": spell.duplicate(true),
		"mp_spent": mp_cost,
		"san_spent": san_cost,
		"mp": mp,
		"sanity": sanity,
		"healed": healed,
		"ward_added": ward_added,
		"elder_sign": bool(_active_wards.get("elder_sign", false)),
		"mind_shield": bool(_active_wards.get("mind_shield", false)),
		"hint": hint,
		"message": msg,
	}


func cast_spell(spell_id: String) -> Dictionary:
	if in_combat():
		return cast_combat_spell(spell_id)
	return cast_field_spell(spell_id)


func _compute_divination_hint(spell_id: String) -> String:
	var sc := current()
	if sc.has("psychology") and sc["psychology"] is Dictionary:
		var pd: Dictionary = sc["psychology"]
		var truth := str(pd.get("truth", "")).strip_edges()
		var tell := str(pd.get("lie_tell", "")).strip_edges()
		if not truth.is_empty():
			return "秘术洞察：%s" % truth
		if not tell.is_empty():
			return "秘术洞察：%s" % tell
	var req_tags := _extract_tool_tags(sc)
	var combat_names: Array[String] = []
	var hidden_clues: Array[String] = []
	for c: Variant in sc.get("choices", []):
		if not c is Dictionary:
			continue
		var cd: Dictionary = c
		if cd.has("combat") and cd["combat"] is Dictionary:
			var en := Combat.resolve_enemy_def((cd["combat"] as Dictionary).get("enemy", {}))
			combat_names.append(str(en.get("name", "潜伏威胁")))
		for t: String in _extract_tool_tags(cd):
			if not req_tags.has(t):
				req_tags.append(t)
		if cd.has("requires") and not clues.has(str(cd["requires"])):
			hidden_clues.append(str(cd["requires"]))
	if not combat_names.is_empty():
		return "星界波动预警：此地潜伏着「%s」的强烈恶意。" % "、".join(combat_names)
	if not req_tags.is_empty():
		var names: Array[String] = []
		for t: String in req_tags:
			names.append(tool_tag_label(t))
		return "秘术显现关键契机：此处的机关或险境需要「%s」。" % "、".join(names)
	if not hidden_clues.is_empty():
		return "灵觉隐约指向尚未拼齐的关键线索：「%s」。" % hidden_clues[0]
	if spell_id == "reveal_illusion":
		return "幻象迷雾散去：眼前并无额外秘术伪装，可安心按既有线索推进。"
	return "星界气息微澜：周围残留着古老的仪式回响，但暂无即刻扑袭的实体。"


func mark_skill_ticked(skill: String) -> void:
	var key := skill.strip_edges()
	if key.is_empty() or key == "cthulhu_mythos":
		return
	if SKILL_NAMES.has(key) or EXT_SKILLS.has(key):
		ticked_skills[key] = true


func run_skill_growth() -> Array[Dictionary]:
	var keys: Array[String] = []
	for k: Variant in ticked_skills.keys():
		if bool(ticked_skills[k]):
			keys.append(str(k))
	keys.sort()
	var results: Array[Dictionary] = []
	for sk: String in keys:
		var old_val := skill_value(sk)
		var res: Dictionary = OccupationsRef.roll_skill_growth(old_val, _rng)
		var new_val := int(res.get("new_value", old_val))
		var improved := bool(res.get("improved", false))
		if improved:
			if EXT_SKILLS.has(sk):
				if not investigator.has("skills_ext") or not investigator["skills_ext"] is Dictionary:
					investigator["skills_ext"] = {}
				investigator["skills_ext"][sk] = new_val
				if sk == "credit_rating":
					investigator["credit_rating"] = new_val
			elif SKILL_NAMES.has(sk):
				if not investigator.has("skills") or not investigator["skills"] is Dictionary:
					investigator["skills"] = {}
				investigator["skills"][sk] = new_val
		results.append({
			"skill": sk,
			"label": skill_label(sk),
			"old_value": old_val,
			"rolled": int(res.get("rolled", 0)),
			"improved": improved,
			"gain": int(res.get("gain", 0)),
			"new_value": new_val,
		})
	return results


func _replay_v5_action(ev: Dictionary) -> bool:
	_replaying_v5 = true
	var ok := false
	match str(ev.get("type", "")):
		"buy":
			var res := buy_item(str(ev.get("name", "")), int(ev.get("qty", 1)), float(ev.get("price_mult", 1.0)))
			ok = bool(res.get("ok", false))
		"bribe":
			var res := bribe_npc(str(ev.get("contact", "")), int(ev.get("amount", 0)), str(ev.get("difficulty", "regular")), int(ev.get("bonus_trust", 2)))
			ok = bool(res.get("ok", false))
		"psych":
			var res := psychology_check(str(ev.get("speaker", "")))
			ok = bool(res.get("ok", false))
		"field_spell":
			var res := cast_field_spell(str(ev.get("spell_id", "")))
			ok = bool(res.get("ok", false))
		"combat_spell":
			var res := cast_combat_spell(str(ev.get("spell_id", "")))
			ok = bool(res.get("ok", false))
		"evacuate":
			ok = evacuate(str(ev.get("evac_id", "")))
		_:
			ok = false
	_replaying_v5 = false
	if ok:
		_v5_actions.append(ev.duplicate(true))
	return ok


func current_hotspots() -> Array:
	var sc: Dictionary = _scenes.get(scene_id, {})
	var hs: Variant = sc.get("hotspots", [])
	if hs is Array:
		return (hs as Array).duplicate(true)
	return []


func inspect_hotspot(hs: Dictionary) -> Dictionary:
	var hid := str(hs.get("id", "")).strip_edges()
	var already := false
	if not hid.is_empty():
		already = inspected_hotspots.has(hid)
		if not already:
			inspected_hotspots.append(hid)
	var clue := str(hs.get("clue", "")).strip_edges()
	var clue_added := false
	if not clue.is_empty() and not clues.has(clue):
		_collect(clue)
		clue_added = true
	return {
		"already_inspected": already,
		"clue_added": clue_added,
		"clue": clue,
	}


func story_deductions() -> Array:
	var raw: Variant = story.get("deductions", [])
	if raw is Array:
		return (raw as Array).duplicate(true)
	return []


func solve_deduction(ded: Dictionary) -> Dictionary:
	var did := str(ded.get("id", "")).strip_edges()
	var already := false
	if not did.is_empty():
		already = solved_deductions.has(did)
		if not already:
			solved_deductions.append(did)
		if not deductions.has(did):
			deductions.append(did)
	var reward_clue := str(ded.get("reward_clue", ded.get("clue", ""))).strip_edges()
	if not reward_clue.is_empty() and not clues.has(reward_clue):
		_collect(reward_clue)
	return {
		"already_solved": already,
		"reward_clue": reward_clue,
	}


func owned_tool_tags() -> Array:
	var tags: Array = []
	var seen: Dictionary = {}
	if bool(_active_wards.get("elder_sign", false)):
		seen["occult_ward"] = true
		tags.append("occult_ward")
	for item: Dictionary in _all_held_items():
		var direct := str(item.get("scene_tag", "")).strip_edges()
		if not direct.is_empty() and not seen.has(direct):
			seen[direct] = true
			tags.append(direct)
		var stags: Variant = item.get("scene_tags", [])
		if stags is Array:
			for raw_t: Variant in stags:
				var ts := str(raw_t).strip_edges()
				if not ts.is_empty() and not seen.has(ts):
					seen[ts] = true
					tags.append(ts)
		var nm := str(item.get("name", "")).strip_edges()
		if not nm.is_empty():
			var cat: Dictionary = Catalog.lookup(nm)
			var ctag := str(cat.get("scene_tag", "")).strip_edges()
			if not ctag.is_empty() and not seen.has(ctag):
				seen[ctag] = true
				tags.append(ctag)
	return tags


func _restore_hotspot_and_deduction_clues() -> void:
	if not inspected_hotspots.is_empty():
		for sc_val: Variant in _scenes.values():
			if not (sc_val is Dictionary):
				continue
			var hs_arr: Variant = (sc_val as Dictionary).get("hotspots", [])
			if not (hs_arr is Array):
				continue
			for raw_hs: Variant in hs_arr:
				if not (raw_hs is Dictionary):
					continue
				var hs: Dictionary = raw_hs
				if inspected_hotspots.has(str(hs.get("id", "")).strip_edges()):
					var cl := str(hs.get("clue", "")).strip_edges()
					if not cl.is_empty() and not clues.has(cl):
						clues.append(cl)
	if not solved_deductions.is_empty():
		var raw_deds: Variant = story.get("deductions", [])
		if raw_deds is Array:
			for raw_d: Variant in raw_deds:
				if not (raw_d is Dictionary):
					continue
				var d: Dictionary = raw_d
				if solved_deductions.has(str(d.get("id", "")).strip_edges()):
					var rc := str(d.get("reward_clue", d.get("clue", ""))).strip_edges()
					if not rc.is_empty() and not clues.has(rc):
						clues.append(rc)


func adjust_npc_trust(npc_id: String, delta: int, reason: String = "") -> Dictionary:
	var key := npc_id.strip_edges()
	if key.is_empty():
		return {}
	var old_val := clampi(int(npc_trust.get(key, 0)), -3, 3)
	var new_val := clampi(old_val + delta, -3, 3)
	npc_trust[key] = new_val
	var label := "态度不变"
	if new_val > old_val:
		label = "信任提升"
	elif new_val < old_val:
		label = "戒备上升"
	last_trust_delta = {
		"npc_id": key,
		"old_value": old_val,
		"new_value": new_val,
		"delta": new_val - old_val,
		"requested_delta": delta,
		"label": label,
		"reason": reason,
	}
	return last_trust_delta.duplicate(true)


func get_npc_trust(npc_id: String) -> int:
	return clampi(int(npc_trust.get(npc_id.strip_edges(), 0)), -3, 3)


func bind_career(career: Object) -> void:
	_career = career
