class_name SpellCatalog
extends RefCounted
## CoC 7e Mythos & Occult Spell Catalog (12 spells across combat, investigate, and ward roles).

const SPELLS := {
	"elder_sign": {
		"id": "elder_sign",
		"name": "旧印",
		"mp_cost": 2,
		"san_cost": 1,
		"target": "ward",
		"effect": "ward_and_seal",
		"damage": "1d6",
		"guard_bonus": 3,
		"heal": 0,
		"vs_weakness": "elder_sign",
		"color": "#d8b464",
		"occupations": ["occultist", "professor", "clergy", "antiquarian", "archaeologist"],
		"description": "以魔力勾勒古老五芒星印记，构筑驱邪屏障并灼伤惧怕旧印的神话存在。",
	},
	"shrivelling": {
		"id": "shrivelling",
		"name": "枯萎术",
		"mp_cost": 4,
		"san_cost": 3,
		"target": "combat",
		"effect": "arcane_damage",
		"damage": "2d6+2",
		"guard_bonus": 0,
		"heal": 0,
		"vs_weakness": "magic",
		"color": "#9c2f4b",
		"occupations": ["occultist"],
		"description": "引动阴冷的黑紫厄运射线灼蚀目标血肉，可穿透普通物理免疫。",
	},
	"banish": {
		"id": "banish",
		"name": "驱逐术",
		"mp_cost": 6,
		"san_cost": 4,
		"target": "combat",
		"effect": "banish_entity",
		"damage": "3d6+2",
		"guard_bonus": 0,
		"heal": 0,
		"vs_weakness": "magic",
		"color": "#6fc4d8",
		"occupations": ["occultist", "clergy"],
		"description": "吟诵逆向召唤真名，以强力维度震荡重创并驱离异界眷族与召唤物。",
	},
	"radiant_bolt": {
		"id": "radiant_bolt",
		"name": "光箭",
		"mp_cost": 3,
		"san_cost": 1,
		"target": "combat",
		"effect": "arcane_damage",
		"damage": "1d10+2",
		"guard_bonus": 0,
		"heal": 0,
		"vs_weakness": "sunlight",
		"color": "#f2d57e",
		"occupations": ["clergy", "archaeologist"],
		"description": "凝聚炽白金光刺穿暗影，对畏光与夜行异种造成显著克制伤害。",
	},
	"mind_shield": {
		"id": "mind_shield",
		"name": "精神屏障",
		"mp_cost": 3,
		"san_cost": 0,
		"target": "ward",
		"effect": "san_shield",
		"damage": "",
		"guard_bonus": 2,
		"heal": 0,
		"vs_weakness": "psychic",
		"color": "#7b9be0",
		"occupations": ["parapsychologist", "clergy", "author", "professor"],
		"description": "在识海筑起冷静的银蓝壁垒，稳固心神、减轻后续理智冲击与精神侵蚀。",
	},
	"reveal_illusion": {
		"id": "reveal_illusion",
		"name": "识破幻象",
		"mp_cost": 2,
		"san_cost": 1,
		"target": "investigate",
		"effect": "reveal_truth",
		"damage": "",
		"guard_bonus": 0,
		"heal": 0,
		"vs_weakness": "illusion",
		"color": "#9be0c8",
		"occupations": ["occultist", "parapsychologist", "professor"],
		"description": "拨开秘术伪装与视觉迷雾，令隐藏的符号、暗门或蛇人幻形显露真容。",
	},
	"flesh_ward": {
		"id": "flesh_ward",
		"name": "血肉防护",
		"mp_cost": 4,
		"san_cost": 2,
		"target": "ward",
		"effect": "armor_ward",
		"damage": "",
		"guard_bonus": 4,
		"heal": 0,
		"vs_weakness": "",
		"color": "#c96e52",
		"occupations": ["occultist"],
		"description": "以古老符纹强化体表，为自身叠加高额秘术护甲吸收近战与爪牙重击。",
	},
	"soul_shock": {
		"id": "soul_shock",
		"name": "灵魂震慑",
		"mp_cost": 3,
		"san_cost": 2,
		"target": "combat",
		"effect": "stun_damage",
		"damage": "2d4+2",
		"guard_bonus": 0,
		"heal": 0,
		"vs_weakness": "magic",
		"color": "#b67be6",
		"occupations": ["parapsychologist"],
		"description": "释放无形精神尖刺震荡敌方意识，造成无视护甲的灵能冲击。",
	},
	"arcane_purge": {
		"id": "arcane_purge",
		"name": "秘术破邪",
		"mp_cost": 5,
		"san_cost": 2,
		"target": "combat",
		"effect": "purge_magic",
		"damage": "2d8",
		"guard_bonus": 0,
		"heal": 0,
		"vs_weakness": "magic",
		"color": "#e2e8f8",
		"occupations": ["antiquarian", "clergy"],
		"description": "以纯白秘仪脉冲击碎亵渎诅咒与非人护盾，专克物理免疫的异界存在。",
	},
	"astral_sense": {
		"id": "astral_sense",
		"name": "星界感知",
		"mp_cost": 2,
		"san_cost": 1,
		"target": "investigate",
		"effect": "sense_aura",
		"damage": "",
		"guard_bonus": 0,
		"heal": 0,
		"vs_weakness": "occult",
		"color": "#88a8f0",
		"occupations": ["parapsychologist", "professor", "archaeologist"],
		"description": "短暂敞开灵觉，感应残留的仪式魔力、隐藏威胁与超自然气场走向。",
	},
	"fire_grip": {
		"id": "fire_grip",
		"name": "火焰之握",
		"mp_cost": 3,
		"san_cost": 2,
		"target": "combat",
		"effect": "fire_damage",
		"damage": "2d6",
		"guard_bonus": 0,
		"heal": 0,
		"vs_weakness": "fire",
		"color": "#e86430",
		"occupations": ["occultist", "antiquarian"],
		"description": "在掌心唤起苍赤烈焰灼烧敌躯，对修格斯、黑山羊幼崽等畏火怪物有奇效。",
	},
	"staunch_rite": {
		"id": "staunch_rite",
		"name": "止血秘仪",
		"mp_cost": 3,
		"san_cost": 1,
		"target": "ward",
		"effect": "heal_wounds",
		"damage": "",
		"guard_bonus": 0,
		"heal": 4,
		"vs_weakness": "",
		"color": "#58b88a",
		"occupations": ["clergy", "doctor"],
		"description": "以古老草药祷词催动生机，迅速封闭撕裂创口并恢复体力。",
	},
}

const OCCUPATION_ALIASES := {
	"神秘学家": "occultist",
	"超心理学家": "parapsychologist",
	"教授": "professor",
	"学者": "professor",
	"神职人员": "clergy",
	"牧师": "clergy",
	"神父": "clergy",
	"修女": "clergy",
	"古董商": "antiquarian",
	"考古学家": "archaeologist",
	"医生": "doctor",
	"医师": "doctor",
	"作家": "author",
}


static func has_spell(id: String) -> bool:
	return SPELLS.has(id.strip_edges())


static func all_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for key: Variant in SPELLS.keys():
		ids.append(str(key))
	return ids


static func get_spell(id: String) -> Dictionary:
	var key := id.strip_edges()
	if not SPELLS.has(key):
		return {}
	return (SPELLS[key] as Dictionary).duplicate(true)


static func list_spells(target_filter: String = "") -> Array[Dictionary]:
	var filter := target_filter.strip_edges().to_lower()
	var result: Array[Dictionary] = []
	for key: Variant in SPELLS.keys():
		var entry: Dictionary = SPELLS[key]
		if not filter.is_empty() and str(entry.get("target", "")).to_lower() != filter:
			continue
		result.append(entry.duplicate(true))
	return result


static func spells_for_occupation(occ_id: String) -> Array[String]:
	var key := _normalize_occ_id(occ_id)
	var result: Array[String] = []
	if key.is_empty():
		return result
	for spell_id: Variant in SPELLS.keys():
		var entry: Dictionary = SPELLS[spell_id]
		var occs: Array = entry.get("occupations", [])
		if occs.has(key):
			result.append(str(spell_id))
	return result


static func _normalize_occ_id(occ_id: String) -> String:
	var cleaned := occ_id.strip_edges()
	if cleaned.is_empty():
		return ""
	if OCCUPATION_ALIASES.has(cleaned):
		return str(OCCUPATION_ALIASES[cleaned])
	var lower := cleaned.to_lower()
	for alias_key: String in OCCUPATION_ALIASES:
		if lower.contains(alias_key.to_lower()):
			return str(OCCUPATION_ALIASES[alias_key])
	return lower
