class_name Occupations
extends RefCounted
## Classic Call of Cthulhu 7th Edition occupations, dice generation, 37-skill base table,
## point split validation, starting spells, and skill improvement growth checks.

const Office = preload("res://scripts/office_import.gd")
const Catalog = preload("res://scripts/item_catalog.gd")
const Spells = preload("res://scripts/spell_catalog.gd")

const STARTING_KIT_DEFAULT := ["手电筒", "笔记本", "打火机", "急救包"]
const STARTING_KIT_BY_OCCUPATION := {
	"private_investigator": [".32 自动手枪", "开锁工具", "放大镜", "手电筒", "笔记本"],
	"police_detective": [".38 左轮手枪", "警棍", "手电筒", "笔记本", "急救包"],
	"journalist": ["便携折叠刀", "照相机", "录音笔", "笔记本", "打火机"],
	"doctor": ["手术刀", "手术包", "急救包", "手电筒", "笔记本"],
	"professor": ["实木手杖", "放大镜", "考据典籍", "笔记本", "手电筒"],
	"antiquarian": ["古董短剑", "放大镜", "考据典籍", "手电筒", "打火机"],
	"author": ["黄铜镇纸", "笔记本", "考据典籍", "打火机", "手电筒"],
	"veteran": [".45 自动手枪", "厚重皮夹克", "急救包", "指南针", "手电筒"],
	"occultist": ["礼仪短匕", "护身符", "考据典籍", "打火机", "手电筒"],
	"archaeologist": ["工兵铲", "绳索", "指南针", "手电筒", "急救包"],
	"mechanic": ["撬棍", "工具箱", "电焊手套", "手电筒", "急救包"],
	"hunter": ["20 号霰弹枪(双管)", "猎刀", "指南针", "绳索", "急救包"],
}
const KIT_ALIASES := [
	{"key": "police_detective", "tokens": ["警探", "警察", "警官", "治安", "巡警", "police"]},
	{"key": "private_investigator", "tokens": ["私家侦探", "侦探", "detective"]},
	{"key": "journalist", "tokens": ["记者", "采编", "摄影", "journalist", "reporter"]},
	{"key": "doctor", "tokens": ["医生", "医师", "法医", "护士", "doctor", "medic"]},
	{"key": "professor", "tokens": ["教授", "学者", "professor", "scholar"]},
	{"key": "antiquarian", "tokens": ["古董", "收藏家", "antiquarian"]},
	{"key": "author", "tokens": ["作家", "撰稿", "小说家", "author", "writer"]},
	{"key": "veteran", "tokens": ["退伍军人", "军官", "军人", "士兵", "veteran", "officer", "soldier"]},
	{"key": "occultist", "tokens": ["神秘学", "超心理学", "占卜", "occultist", "parapsychologist", "clergy", "牧师", "神职"]},
	{"key": "archaeologist", "tokens": ["考古", "探险", "archaeologist"]},
	{"key": "mechanic", "tokens": ["技工", "机械", "维修", "修理", "工程", "mechanic", "engineer"]},
	{"key": "hunter", "tokens": ["猎人", "猎手", "护林", "hunter"]},
]

## Explicit CoC 7e skill base values (37 skills: 25 classic core-extended + 12 v5 specialized skills).
const SKILL_BASE := {
	"spot_hidden": 25,
	"listen": 20,
	"library_use": 20,
	"occult": 5,
	"cthulhu_mythos": 0,
	"history": 5,
	"psychology": 10,
	"persuade": 10,
	"fast_talk": 5,
	"intimidate": 15,
	"charm": 15,
	"stealth": 20,
	"dodge": 0,
	"climb": 20,
	"jump": 20,
	"swim": 20,
	"brawl": 25,
	"throw": 20,
	"firearms": 20,
	"first_aid": 30,
	"medicine": 1,
	"locksmith": 1,
	"mechanical_repair": 10,
	"navigate": 10,
	"track": 10,
	# v5.0 expanded CoC 7e skills (12 additional -> 37 total)
	"credit_rating": 0,
	"archaeology": 1,
	"anthropology": 1,
	"natural_world": 10,
	"science": 1,
	"electrical_repair": 10,
	"drive_auto": 20,
	"pilot": 1,
	"disguise": 5,
	"sleight_of_hand": 10,
	"appraisal": 5,
	"law": 5,
}

## Backward-compatible alias for SKILL_BASE.
const BASE_SKILLS := SKILL_BASE

const SKILL_NAMES := {
	"spot_hidden": "侦查",
	"listen": "聆听",
	"library_use": "图书馆使用",
	"occult": "神秘学",
	"cthulhu_mythos": "克苏鲁神话",
	"history": "历史",
	"psychology": "心理学",
	"persuade": "说服",
	"fast_talk": "话术",
	"intimidate": "恐吓",
	"charm": "取悦",
	"stealth": "潜行",
	"dodge": "闪避",
	"climb": "攀爬",
	"jump": "跳跃",
	"swim": "游泳",
	"brawl": "斗殴",
	"throw": "投掷",
	"firearms": "射击",
	"first_aid": "急救",
	"medicine": "医学",
	"locksmith": "锁匠",
	"mechanical_repair": "机械维修",
	"navigate": "导航",
	"track": "追踪",
	"credit_rating": "信用评级",
	"archaeology": "考古学",
	"anthropology": "人类学",
	"natural_world": "博物学",
	"science": "科学",
	"electrical_repair": "电气维修",
	"drive_auto": "汽车驾驶",
	"pilot": "驾驶",
	"disguise": "乔装",
	"sleight_of_hand": "妙手",
	"appraisal": "估价",
	"law": "法律",
}

const INTEREST_PRIORITY := [
	"spot_hidden", "listen", "dodge", "first_aid", "psychology",
	"library_use", "stealth", "persuade", "occult", "brawl",
	"firearms", "climb", "swim", "history", "locksmith",
	"mechanical_repair", "navigate", "track", "charm", "fast_talk",
	"intimidate", "jump", "throw", "medicine",
	"drive_auto", "science", "natural_world", "appraisal", "law",
	"electrical_repair", "disguise", "sleight_of_hand", "archaeology", "anthropology", "pilot",
]

const LIST := [
	{
		"id": "journalist",
		"name": "记者",
		"credit": "9-30",
		"summary": "调查记者与外勤采编，擅长翻查档案、套话与暗中跟进。",
		"skills": ["library_use", "history", "psychology", "listen", "spot_hidden", "persuade", "fast_talk", "stealth"],
		"weapon": {"name": "便携折叠刀", "damage": "1d4", "skill": "brawl"},
	},
	{
		"id": "doctor",
		"name": "医生",
		"credit": "30-80",
		"summary": "执业医师与外科大夫，精通创伤急救、临床诊断与心理安抚。",
		"skills": ["first_aid", "medicine", "psychology", "library_use", "persuade", "spot_hidden", "listen", "dodge"],
		"weapon": {"name": "手术刀", "damage": "1d4", "skill": "brawl"},
	},
	{
		"id": "police_detective",
		"name": "警探",
		"credit": "20-50",
		"summary": "刑侦探员，受过枪械训练与审讯实战，善于识破谎言。",
		"skills": ["spot_hidden", "listen", "psychology", "firearms", "brawl", "persuade", "intimidate", "stealth"],
		"weapon": {"name": ".38 左轮手枪", "damage": "1d10", "skill": "firearms"},
	},
	{
		"id": "professor",
		"name": "教授",
		"credit": "20-70",
		"summary": "大学教席学者，常年在馆藏文献与冷门典籍中考据真相。",
		"skills": ["library_use", "history", "occult", "psychology", "persuade", "spot_hidden", "medicine", "navigate"],
		"weapon": {"name": "实木手杖", "damage": "1d6", "skill": "brawl"},
	},
	{
		"id": "antiquarian",
		"name": "古董商",
		"credit": "30-50",
		"summary": "古物与奇珍藏家，熟悉年代掌故、辨伪与隐秘圈层。",
		"skills": ["history", "library_use", "navigate", "spot_hidden", "persuade", "charm", "occult", "locksmith"],
		"weapon": {"name": "古董短剑", "damage": "1d4", "skill": "brawl"},
	},
	{
		"id": "private_investigator",
		"name": "私家侦探",
		"credit": "9-30",
		"summary": "受雇查证暗线的独立侦探，兼备潜踪、开锁与自卫能力。",
		"skills": ["spot_hidden", "library_use", "psychology", "locksmith", "stealth", "track", "brawl", "firearms"],
		"weapon": {"name": ".32 自动手枪", "damage": "1d8", "skill": "firearms"},
	},
	{
		"id": "author",
		"name": "作家",
		"credit": "9-30",
		"summary": "著述者与专栏撰稿人，敏锐于人情动机、史料与异闻。",
		"skills": ["library_use", "history", "occult", "psychology", "persuade", "spot_hidden", "listen", "charm"],
		"weapon": {"name": "黄铜镇纸", "damage": "1d3", "skill": "brawl"},
	},
	{
		"id": "veteran",
		"name": "退伍军人",
		"credit": "9-30",
		"summary": "经历战火的前线老兵，反应果断，熟悉武器、潜行与战地救护。",
		"skills": ["firearms", "brawl", "dodge", "stealth", "first_aid", "mechanical_repair", "climb", "spot_hidden"],
		"weapon": {"name": ".45 自动手枪", "damage": "1d10+2", "skill": "firearms"},
	},
	{
		"id": "occultist",
		"name": "神秘学家",
		"credit": "9-65",
		"summary": "研究秘仪、民俗与禁忌典籍的学者，常在异象边缘搜寻线索。",
		"skills": ["occult", "library_use", "history", "psychology", "persuade", "spot_hidden", "listen", "stealth"],
		"weapon": {"name": "礼仪短匕", "damage": "1d4", "skill": "brawl"},
	},
	{
		"id": "archaeologist",
		"name": "考古学家",
		"credit": "30-60",
		"summary": "田野发掘领队，兼通古史考证、野外勘测与器械维护。",
		"skills": ["history", "library_use", "spot_hidden", "climb", "navigate", "psychology", "mechanical_repair", "firearms"],
		"weapon": {"name": "工兵铲", "damage": "1d6", "skill": "brawl"},
	},
]


static func all() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in LIST:
		result.append(item.duplicate(true))
	return result


static func find(id_or_name: String) -> Dictionary:
	var key := id_or_name.strip_edges()
	for item: Dictionary in LIST:
		if item["id"] == key or item["name"] == key:
			return item.duplicate(true)
	return LIST[0].duplicate(true)


static func credit_range(occupation: Dictionary) -> Array[int]:
	var raw := str(occupation.get("credit", "9-30")).strip_edges()
	var parts := raw.split("-")
	if parts.size() >= 2 and parts[0].strip_edges().is_valid_int() and parts[1].strip_edges().is_valid_int():
		var lo := clampi(parts[0].strip_edges().to_int(), 0, 99)
		var hi := clampi(parts[1].strip_edges().to_int(), lo, 99)
		return [lo, hi]
	return [9, 30]


static func starting_spells(occ_id: String) -> Array[String]:
	return Spells.spells_for_occupation(occ_id)


static func roll_skill_growth(current_val: int, rng: RandomNumberGenerator = null) -> Dictionary:
	## CoC 7e skill improvement check: roll 1d100; if roll > current_val or roll >= 96, gain 1d10 (cap 99).
	var gen := _rng(rng)
	var old_val := clampi(current_val, 0, 99)
	var rolled := gen.randi_range(1, 100)
	var improved := (rolled > old_val) or (rolled >= 96)
	var gain := 0
	var new_val := old_val
	if improved:
		var raw_gain := gen.randi_range(1, 10)
		new_val = mini(99, old_val + raw_gain)
		gain = new_val - old_val
	return {
		"rolled": rolled,
		"improved": improved,
		"gain": gain,
		"old_value": old_val,
		"new_value": new_val,
	}


static func roll_3d6_x5(rng: RandomNumberGenerator = null) -> int:
	var gen := _rng(rng)
	return (gen.randi_range(1, 6) + gen.randi_range(1, 6) + gen.randi_range(1, 6)) * 5


static func roll_2d6_plus6_x5(rng: RandomNumberGenerator = null) -> int:
	var gen := _rng(rng)
	return (gen.randi_range(1, 6) + gen.randi_range(1, 6) + 6) * 5


static func roll_attributes(rng: RandomNumberGenerator = null) -> Dictionary:
	var gen := _rng(rng)
	return {
		"str": roll_3d6_x5(gen),
		"con": roll_3d6_x5(gen),
		"siz": roll_2d6_plus6_x5(gen),
		"dex": roll_3d6_x5(gen),
		"app": roll_3d6_x5(gen),
		"int": roll_2d6_plus6_x5(gen),
		"pow": roll_3d6_x5(gen),
		"edu": roll_2d6_plus6_x5(gen),
	}


static func roll_luck(rng: RandomNumberGenerator = null) -> int:
	return roll_3d6_x5(rng)


static func derived_stats(attributes: Dictionary, luck_val: int) -> Dictionary:
	var con := int(attributes.get("con", 0))
	var siz := int(attributes.get("siz", 0))
	var pow_val := int(attributes.get("pow", 0))
	return {
		"hp": clampi(floori((con + siz) / 10.0), 1, 100),
		"san": clampi(pow_val, 1, 99),
		"luck": clampi(luck_val, 1, 99),
		"mp": clampi(floori(pow_val / 5.0), 0, 99),
	}


static func skill_base_value(skill_key: String, dex: int = 0) -> int:
	if skill_key == "dodge":
		return clampi(floori(dex / 2.0), 0, 99)
	return int(SKILL_BASE.get(skill_key, 0))


static func base_skills(dex: int) -> Dictionary:
	var skills := SKILL_BASE.duplicate()
	skills["dodge"] = clampi(floori(dex / 2.0), 0, 99)
	return skills


static func allocate_skills(attributes: Dictionary, occupation: Dictionary) -> Dictionary:
	var bases := base_skills(int(attributes.get("dex", 0)))
	var skills := bases.duplicate()
	var occ_budget := maxi(0, int(attributes.get("edu", 0)) * 4)
	var int_budget := maxi(0, int(attributes.get("int", 0)) * 2)
	var occ_keys: Array = occupation.get("skills", [])
	var occ_points := _distribute_pool(skills, occ_keys, occ_budget, [70, 85, 99])
	var int_points := _distribute_pool(skills, INTEREST_PRIORITY, int_budget, [65, 80, 99])
	return {
		"skills_ext": skills,
		"base_values": bases,
		"occ_points": occ_points,
		"int_points": int_points,
		"occ_budget": occ_budget,
		"int_budget": int_budget,
	}


static func split_point_allocation(attributes: Dictionary, occupation: Dictionary, skills_ext: Dictionary) -> Dictionary:
	## Compute explicit per-skill base + occupation + interest breakdown.
	var bases := base_skills(int(attributes.get("dex", 0)))
	var occ_budget := maxi(0, int(attributes.get("edu", 0)) * 4)
	var int_budget := maxi(0, int(attributes.get("int", 0)) * 2)
	var occ_set := {"credit_rating": true}
	for key: Variant in occupation.get("skills", []):
		occ_set[str(key)] = true

	var occ_spent := 0
	var int_spent := 0
	var breakdown := {}
	for key: String in SKILL_BASE:
		var base_val := int(bases[key])
		var total_val := clampi(int(skills_ext.get(key, base_val)), 0, 99)
		var added := maxi(0, total_val - base_val)
		var occ_add := 0
		var int_add := 0
		if occ_set.has(key):
			occ_add = mini(added, maxi(0, occ_budget - occ_spent))
			int_add = added - occ_add
		else:
			int_add = added
		occ_spent += occ_add
		int_spent += int_add
		breakdown[key] = {
			"base": base_val,
			"occ": occ_add,
			"interest": int_add,
			"total": total_val,
			"is_occ": occ_set.has(key),
		}
	return {
		"breakdown": breakdown,
		"occ_spent": occ_spent,
		"occ_budget": occ_budget,
		"occ_remaining": occ_budget - occ_spent,
		"int_spent": int_spent,
		"int_budget": int_budget,
		"int_remaining": int_budget - int_spent,
	}


static func validate_point_allocation(attributes: Dictionary, occupation: Dictionary, skills_ext: Dictionary) -> Dictionary:
	var bases := base_skills(int(attributes.get("dex", 0)))
	var occ_budget := maxi(0, int(attributes.get("edu", 0)) * 4)
	var int_budget := maxi(0, int(attributes.get("int", 0)) * 2)
	var occ_set := {"credit_rating": true}
	for key: Variant in occupation.get("skills", []):
		occ_set[str(key)] = true
	var spent_total := 0
	var spent_non_occ := 0
	for key: String in SKILL_BASE:
		var base_val := int(bases[key])
		var val := int(skills_ext.get(key, base_val))
		if val < base_val or val > 99:
			return {"ok": false, "error": "技能「%s」须在基础值 %d 至 99 之间。" % [SKILL_NAMES.get(key, key), base_val]}
		if key == "cthulhu_mythos" and val > base_val:
			return {"ok": false, "error": "克苏鲁神话不可使用初始职业或兴趣点加值。"}
		var spent := val - base_val
		spent_total += spent
		if not occ_set.has(key):
			spent_non_occ += spent
	if spent_non_occ > int_budget:
		return {"ok": false, "error": "非本职技能加点 %d 超过了个人兴趣点上限 %d。" % [spent_non_occ, int_budget]}
	if spent_total > occ_budget + int_budget:
		return {"ok": false, "error": "总分配技能点 %d 超过了上限 %d（职业 %d + 兴趣 %d）。" % [spent_total, occ_budget + int_budget, occ_budget, int_budget]}
	return {
		"ok": true,
		"spent_total": spent_total,
		"spent_non_occ": spent_non_occ,
		"occ_budget": occ_budget,
		"int_budget": int_budget,
		"remaining": (occ_budget + int_budget) - spent_total,
	}


static func derive_core_skills(skills_ext: Dictionary, attributes: Dictionary) -> Dictionary:
	var derived := Office.derive_core_skills(skills_ext, attributes)
	for key: String in derived:
		derived[key] = clampi(int(derived[key]), 1, 99)
	return derived


static func build_investigator(name: String, occupation_id: String, attributes: Dictionary, luck_val: int, skills_ext: Dictionary, bio: String = "") -> Dictionary:
	var occ := find(occupation_id)
	var derived := derived_stats(attributes, luck_val)
	var bases := base_skills(int(attributes.get("dex", 0)))
	var clean_ext := {}
	for key: String in SKILL_BASE:
		clean_ext[key] = clampi(int(skills_ext.get(key, bases[key])), 0, 99)
	var occ_name := str(occ.get("name", "自定义调查员"))
	var occ_key := str(occ.get("id", occupation_id))
	var built := {
		"name": name.strip_edges(),
		"role": occ_name,
		"occupation": occ_name,
		"bio": bio.strip_edges(),
		"hp": derived["hp"],
		"san": derived["san"],
		"luck": derived["luck"],
		"mp": derived["mp"],
		"attributes": attributes.duplicate(true),
		"skills": derive_core_skills(clean_ext, attributes),
		"skills_ext": clean_ext,
		"weapon": occ.get("weapon", {}).duplicate(true),
		"inventory": starting_kit(occ_name),
	}
	var spells := starting_spells(occ_key)
	if not spells.is_empty():
		built["spells"] = spells
	return built


static var _kit_cache: Dictionary = {}


static func starting_kit(occupation_or_role: String) -> Array[Dictionary]:
	## Return occupation-appropriate starting inventory items enriched via ItemCatalog.
	var kit_key := _resolve_kit_key(occupation_or_role)
	if not _kit_cache.has(kit_key):
		var names: Array = STARTING_KIT_BY_OCCUPATION.get(kit_key, STARTING_KIT_DEFAULT)
		var template: Array[Dictionary] = []
		for raw_name: Variant in names:
			var item_name := str(raw_name)
			var item := Catalog.lookup(item_name)
			item["name"] = item_name
			item["qty"] = 1
			template.append(item)
		_kit_cache[kit_key] = template
	var cached: Array = _kit_cache[kit_key]
	var result: Array[Dictionary] = []
	for entry: Variant in cached:
		result.append((entry as Dictionary).duplicate(true))
	return result


static func _resolve_kit_key(occupation_or_role: String) -> String:
	var key := occupation_or_role.strip_edges()
	if key.is_empty():
		return ""
	var lower := key.to_lower()
	if STARTING_KIT_BY_OCCUPATION.has(lower):
		return lower
	for item: Dictionary in LIST:
		if str(item.get("id", "")).to_lower() == lower or str(item.get("name", "")) == key:
			var occ_id := str(item.get("id", ""))
			if STARTING_KIT_BY_OCCUPATION.has(occ_id):
				return occ_id
	for entry: Dictionary in KIT_ALIASES:
		for token: Variant in entry.get("tokens", []):
			if lower.contains(str(token).to_lower()):
				return str(entry["key"])
	return ""


static func _distribute_pool(skills: Dictionary, keys: Array, budget: int, soft_caps: Array) -> Dictionary:
	var added := {}
	var remaining := budget
	for cap_variant: Variant in soft_caps:
		var cap := mini(99, int(cap_variant))
		var step := 5
		while remaining > 0:
			var progressed := false
			for key_variant: Variant in keys:
				var key := str(key_variant)
				if key == "cthulhu_mythos" or not skills.has(key):
					continue
				var current := int(skills[key])
				if current >= cap:
					continue
				var delta := mini(mini(step, cap - current), remaining)
				if delta > 0:
					skills[key] = current + delta
					added[key] = int(added.get(key, 0)) + delta
					remaining -= delta
					progressed = true
				if remaining <= 0:
					break
			if not progressed:
				if step > 1:
					step = 1
				else:
					break
	return added


static func _rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng != null:
		return rng
	var created := RandomNumberGenerator.new()
	created.randomize()
	return created
