extends RefCounted

const Catalog = preload("res://scripts/item_catalog.gd")
const Combat = preload("res://scripts/combat_engine.gd")

const MAX_ARCHIVE_BYTES := 16 * 1024 * 1024
const MAX_XML_BYTES := 4 * 1024 * 1024
const CORE_SKILLS := ["observe", "reason", "resolve", "fight", "agility"]
const ATTRIBUTE_KEYS := ["str", "con", "siz", "dex", "app", "int", "pow", "edu"]
const BACKSTORY_KEYS := [
	"description", "ideology", "significant_people", "meaningful_locations",
	"treasured_possessions", "traits", "injuries", "phobias", "narrative",
]
const EXT_SKILL_KEYS := [
	"spot_hidden", "listen", "library_use", "occult", "cthulhu_mythos",
	"history", "psychology", "persuade", "fast_talk", "intimidate",
	"charm", "stealth", "dodge", "climb", "jump",
	"swim", "brawl", "throw", "firearms", "first_aid",
	"medicine", "locksmith", "mechanical_repair", "navigate", "track",
]
const SKILL_ALIASES := {
	"侦查": "spot_hidden", "spot_hidden": "spot_hidden",
	"聆听": "listen", "listen": "listen",
	"图书馆使用": "library_use", "图书馆": "library_use", "library_use": "library_use",
	"神秘学": "occult", "occult": "occult",
	"克苏鲁神话": "cthulhu_mythos", "克苏鲁": "cthulhu_mythos", "cthulhu_mythos": "cthulhu_mythos",
	"历史": "history", "history": "history",
	"心理学": "psychology", "psychology": "psychology",
	"说服": "persuade", "persuade": "persuade",
	"话术": "fast_talk", "fast_talk": "fast_talk",
	"恐吓": "intimidate", "intimidate": "intimidate",
	"取悦": "charm", "魅惑": "charm", "charm": "charm",
	"潜行": "stealth", "stealth": "stealth",
	"闪避": "dodge", "dodge": "dodge",
	"攀爬": "climb", "climb": "climb",
	"跳跃": "jump", "jump": "jump",
	"游泳": "swim", "swim": "swim",
	"斗殴": "brawl", "格斗": "brawl", "brawl": "brawl",
	"投掷": "throw", "throw": "throw",
	"射击": "firearms", "手枪": "firearms", "步枪": "firearms", "firearms": "firearms",
	"急救": "first_aid", "first_aid": "first_aid",
	"医学": "medicine", "medicine": "medicine",
	"锁匠": "locksmith", "撬锁": "locksmith", "开锁": "locksmith", "locksmith": "locksmith",
	"机械维修": "mechanical_repair", "mechanical_repair": "mechanical_repair",
	"导航": "navigate", "领航": "navigate", "navigate": "navigate",
	"追踪": "track", "track": "track",
}
const WEAPON_SKILL_ALIASES := {
	"斗殴": "brawl", "格斗": "brawl", "肉搏": "brawl", "斧": "brawl",
	"剑": "brawl", "矛": "brawl", "绞具": "brawl", "链枷": "brawl",
	"鞭子": "brawl", "电锯": "brawl", "电气维修": "brawl", "brawl": "brawl",
	"投掷": "throw", "爆破": "throw", "throw": "throw",
	"射击": "firearms", "手枪": "firearms", "步枪": "firearms", "霰弹枪": "firearms",
	"步枪/霰弹枪": "firearms", "冲锋枪": "firearms", "机枪": "firearms",
	"弓术": "firearms", "炮术": "firearms", "重武器": "firearms",
	"喷射器": "firearms", "火焰喷射器": "firearms", "firearms": "firearms",
}
const CARD_LAYOUTS := {
	"wide": {
		"name": "E3",
		"role": "E5",
		"hp": ["E10", "G10"],
		"san": "N10",
		"max_san": "P10",
		"luck": "AG7",
		"mp": ["W10", "Y10"],
		"attributes": {
			"str": "U3", "con": "U5", "siz": "U7", "dex": "AA3",
			"app": "AA5", "int": "AA7", "pow": "AG3", "edu": "AG5",
		},
		"skill_rows": [16, 49],
		"skill_cols": [
			{"label": "F", "sub": "H", "parts": ["J", "L", "N", "P"], "total": "R"},
			{"label": "AB", "sub": "AD", "parts": ["AF", "AH", "AJ", "AL"], "total": "AN"},
		],
		"weapon_rows": [53, 58],
		"weapon_cols": {
			"name": "B", "type": "G", "skill": "M", "damage": "W",
			"range": "AA", "impale": "AC", "ammo": "AG", "malfunction": "AJ",
		},
		"carry_rows": [79, 93],
		"carry_cols": {"status": "B", "part": "D", "name": "F", "pack": "N"},
		"cash_cells": {
			"credit_rating": "B62",
			"living_standard": "F62",
			"spending": "I62",
			"other_assets": "L62",
			"assets_detail": "L63",
			"cash": "O62",
			"currency": "S62",
			"living_detail": "B63",
			"asset_rows": [
				{"label": "交通工具", "name": "B70", "value": "B75"},
				{"label": "住所", "name": "F70", "value": "F75"},
				{"label": "奢侈品", "name": "J70", "value": "J75"},
				{"label": "股票/证券等", "name": "N70", "value": "N75"},
				{"label": "其他", "name": "R70", "value": "R75"},
			],
			"assets_total": "B76",
		},
		"bio_cells": ["AA61", "AA63", "AA65", "AA67", "AA69", "AA71", "AA73", "AA75", "W77"],
	},
	"compact": {
		"name": "C3",
		"role": "C5",
		"hp": ["D10", "E10"],
		"san": "H10",
		"max_san": "I10",
		"luck": "M10",
		"mp": ["Q10", "R10"],
		"attributes": {
			"str": "J3", "con": "J5", "siz": "J7", "dex": "M3",
			"app": "M5", "int": "M7", "pow": "P3", "edu": "P5",
		},
		"skill_rows": [15, 48],
		"skill_cols": [
			{"label": "D", "sub": "E", "parts": ["F", "G", "H", "I"], "total": "J"},
			{"label": "O", "sub": "P", "parts": ["Q", "R", "S", "T"], "total": "U"},
		],
		"weapon_rows": [52, 57],
		"weapon_cols": {
			"name": "B", "type": "D", "skill": "E", "damage": "I",
			"range": "K", "impale": "M", "ammo": "P", "malfunction": "R",
		},
		"carry_rows": [68, 76],
		"carry_cols": {"status": "", "part": "", "name": "B", "pack": ""},
		"cash_cells": {
			"credit_rating": "B61",
			"living_standard": "D61",
			"spending": "G61",
			"other_assets": "E61",
			"assets_detail": "F62",
			"cash": "I61",
			"currency": "",
			"living_detail": "B62",
			"asset_rows": [],
			"assets_total": "",
		},
		"bio_cells": ["N60", "N62", "N64", "N66", "N68", "N70", "N72", "N74", "L76"],
	},
}
const FIELD_LABELS := {
	"姓名": "name", "名字": "name", "name": "name",
	"职业": "role", "身份": "role", "role": "role", "occupation": "occupation",
	"简介": "bio", "经历": "bio", "bio": "bio",
	"生命值": "hp", "生命": "hp", "体力": "hp", "hp": "hp",
	"理智": "san", "初始理智": "san", "san": "san", "sanity": "san",
	"幸运": "luck", "luck": "luck",
	"魔法": "mp", "魔法值": "mp", "mp": "mp",
	"观察": "observe", "observe": "observe",
	"推理": "reason", "reason": "reason",
	"意志": "resolve", "resolve": "resolve",
	"斗殴": "fight", "格斗": "fight", "fight": "fight",
	"敏捷": "agility", "agility": "agility",
	"力量": "attr:str", "str": "attr:str",
	"体质": "attr:con", "con": "attr:con",
	"体型": "attr:siz", "siz": "attr:siz",
	"敏捷值": "attr:dex", "dex": "attr:dex",
	"外貌": "attr:app", "app": "attr:app",
	"智力": "attr:int", "灵感": "attr:int", "int": "attr:int",
	"意志力": "attr:pow", "pow": "attr:pow",
	"教育": "attr:edu", "edu": "attr:edu",
}


static func is_zip(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_buffer(4) == PackedByteArray([0x50, 0x4b, 0x03, 0x04])


static func word(path: String) -> Dictionary:
	var archive := _open(path)
	if archive.is_empty():
		return _error("无法打开 Word 文件。请保存为未加密的 DOCX，文件上限为 16 MiB。")
	var parser := _xml(archive, "word/document.xml")
	if parser == null:
		return _error("没有找到可读取的 Word 正文。请检查文件格式和大小。")
	var headings := _word_styles(archive)
	var paragraphs := PackedStringArray()
	var paragraph := ""
	var level := 0
	var in_text := false
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				match _tag(parser):
					"p":
						paragraph = ""
						level = 0
					"pStyle":
						var style := _attribute(parser, "val")
						level = int(headings.get(style, _heading_level(style)))
					"outlineLvl":
						var outline := _attribute(parser, "val")
						if outline.is_valid_int() and outline.to_int() in range(6):
							level = outline.to_int() + 1
					"t":
						in_text = not parser.is_empty()
					"tab":
						paragraph += "\t"
					"br", "cr":
						paragraph += "\n"
			XMLParser.NODE_TEXT, XMLParser.NODE_CDATA:
				if in_text:
					paragraph += _node_text(parser)
			XMLParser.NODE_ELEMENT_END:
				match _tag(parser):
					"t":
						in_text = false
					"p":
						if not paragraph.strip_edges().is_empty():
							if level > 0:
								paragraph = "#".repeat(level) + " " + paragraph.strip_edges()
							paragraphs.append(paragraph)
	if paragraphs.is_empty():
		return _error("Word 没有可读正文。仅含图片的文档可先做文字识别。")
	return {"ok": true, "text": "\n\n".join(paragraphs)}


static func derive_core_skills(skills_ext: Dictionary, attributes: Dictionary = {}) -> Dictionary:
	return {
		"observe": maxi(int(skills_ext.get("spot_hidden", 0)), int(skills_ext.get("listen", 0))),
		"reason": maxi(
			maxi(int(skills_ext.get("library_use", 0)), int(skills_ext.get("occult", 0))),
			floori(int(attributes.get("int", 0)) / 2.0)
		),
		"resolve": maxi(
			maxi(int(skills_ext.get("psychology", 0)), int(skills_ext.get("persuade", 0))),
			floori(int(attributes.get("pow", 0)) / 2.0)
		),
		"fight": int(skills_ext.get("brawl", 0)),
		"agility": maxi(int(skills_ext.get("dodge", 0)), floori(int(attributes.get("dex", 0)) / 2.0)),
	}


static func character_sheet(path: String, fallback_name: String = "") -> Dictionary:
	var archive := _open(path)
	if archive.is_empty():
		return _error("无法打开 Excel 人物卡。请保存为未加密的 XLSX，文件上限为 16 MiB。")
	var sheet_path := _worksheet(archive)
	var parser := _xml(archive, sheet_path)
	if parser == null:
		return _error("没有找到可读取的「人物卡」工作表。")
	var shared := _shared_strings(archive)
	var cells := _sheet_cells(parser, shared)
	if str(cells.get("Y3", "")).begins_with("敏捷"):
		return _extract_coc_card(cells, CARD_LAYOUTS["wide"], fallback_name)
	if str(cells.get("L3", "")).begins_with("敏捷"):
		return _extract_coc_card(cells, CARD_LAYOUTS["compact"], fallback_name)
	return _extract_key_value_card(cells, fallback_name)


static func _extract_coc_card(cells: Dictionary, layout: Dictionary, fallback_name: String) -> Dictionary:
	var name := str(cells.get(layout.name, "")).strip_edges()
	if name.is_empty():
		name = fallback_name.strip_edges()
		if name.is_empty():
			return _error("请在 XLSX 的「人物卡」填好姓名并保存后再导入。")
	var role := str(cells.get(layout.role, "")).strip_edges()
	var bio := _collect_bio(cells, layout.bio_cells)
	var backstory := _extract_backstory(cells, layout.bio_cells)
	var inventory := _extract_inventory(cells, layout)
	var cash := _extract_cash(cells, layout)

	var attributes := {}
	var has_attributes := false
	for attr_key: String in ATTRIBUTE_KEYS:
		var val := _positive_int(str(cells.get(layout.attributes[attr_key], "")))
		attributes[attr_key] = val
		if val > 0:
			has_attributes = true

	var skills_ext := _extract_coc_skills(cells, layout, attributes)
	var core_scores := derive_core_skills(skills_ext, attributes)
	var skills := {}
	for key: String in CORE_SKILLS:
		var score := int(core_scores.get(key, 0))
		if score > 0:
			skills[key] = clampi(score, 1, 99)

	var person := {
		"name": name,
		"role": role,
		"occupation": role,
		"bio": bio,
		"skills": skills,
		"skills_ext": skills_ext,
		"inventory": inventory,
	}
	if not cash.is_empty():
		person["cash"] = cash
	if not backstory.is_empty():
		person["backstory"] = backstory
	if has_attributes:
		person["attributes"] = attributes

	var hp_val := _first_positive(cells, layout.hp)
	if hp_val == 0 and int(attributes.get("con", 0)) + int(attributes.get("siz", 0)) >= 10:
		hp_val = floori((int(attributes["con"]) + int(attributes["siz"])) / 10.0)
	if hp_val > 0:
		person["hp"] = clampi(hp_val, 1, 100)

	var san_val := _positive_int(str(cells.get(layout.san, "")))
	if san_val == 0 and int(attributes.get("pow", 0)) > 0:
		san_val = int(attributes["pow"])
		var max_san := _positive_int(str(cells.get(layout.max_san, "")))
		if max_san == 0 and skills_ext.has("cthulhu_mythos"):
			max_san = maxi(0, 99 - int(skills_ext["cthulhu_mythos"]))
		if max_san > 0:
			san_val = mini(san_val, max_san)
	if san_val > 0:
		person["san"] = clampi(san_val, 1, 99)

	var luck_val := _positive_int(str(cells.get(layout.luck, "")))
	if luck_val > 0:
		person["luck"] = clampi(luck_val, 1, 99)

	var mp_val := _first_positive(cells, layout.mp)
	if mp_val == 0 and int(attributes.get("pow", 0)) >= 5:
		mp_val = floori(int(attributes["pow"]) / 5.0)
	if mp_val > 0 or has_attributes:
		person["mp"] = clampi(mp_val, 0, 99)

	return {"ok": true, "person": person}


static func _extract_coc_skills(cells: Dictionary, layout: Dictionary, attributes: Dictionary) -> Dictionary:
	var skills_ext := {}
	var start_row: int = int(layout.skill_rows[0])
	var end_row: int = int(layout.skill_rows[1])
	for row in range(start_row, end_row + 1):
		for col: Dictionary in layout.skill_cols:
			var label := _normalize_label(str(cells.get(col.label + str(row), "")))
			var sub := _normalize_label(str(cells.get(col.sub + str(row), "")))
			var ext_key := _match_skill_key(label, sub)
			if ext_key.is_empty():
				continue
			var score := _skill_cell_value(cells, col, row)
			if ext_key == "dodge" and score == 0 and int(attributes.get("dex", 0)) > 0:
				score = floori(int(attributes["dex"]) / 2.0)
			score = clampi(score, 0, 99)
			if skills_ext.has(ext_key):
				skills_ext[ext_key] = maxi(int(skills_ext[ext_key]), score)
			else:
				skills_ext[ext_key] = score
	return skills_ext


static func _extract_key_value_card(cells: Dictionary, fallback_name: String) -> Dictionary:
	var fields := {}
	var attributes := {}
	var skills_ext := {}
	for row in range(1, 101):
		var raw_label: String = str(cells.get("A%d" % row, "")).strip_edges()
		if raw_label.is_empty():
			continue
		var value := str(cells.get("B%d" % row, "")).strip_edges()
		var key_lower := raw_label.to_lower()
		var field: String = FIELD_LABELS.get(raw_label, FIELD_LABELS.get(key_lower, ""))
		if field.begins_with("attr:"):
			var attr_key := field.trim_prefix("attr:")
			attributes[attr_key] = _positive_int(value)
		elif not field.is_empty():
			fields[field] = value
		else:
			var ext_key := _match_skill_key(_normalize_label(raw_label), "")
			if not ext_key.is_empty() and _has_numeric(cells, "B%d" % row):
				skills_ext[ext_key] = clampi(_positive_int(value), 0, 99)

	var name := str(fields.get("name", "")).strip_edges()
	if name.is_empty():
		name = fallback_name.strip_edges()
		if name.is_empty():
			return _error("请在 XLSX 的「人物卡」填好姓名并保存后再导入。")
	var role := str(fields.get("role", fields.get("occupation", ""))).strip_edges()
	var occupation := str(fields.get("occupation", role)).strip_edges()
	var empty_inventory: Array[Dictionary] = []
	var person := {
		"name": name,
		"role": role,
		"bio": str(fields.get("bio", "")).strip_edges(),
		"skills": {},
		"inventory": empty_inventory,
	}
	if not occupation.is_empty():
		person["occupation"] = occupation
	if not attributes.is_empty():
		for attr_key: String in ATTRIBUTE_KEYS:
			if not attributes.has(attr_key):
				attributes[attr_key] = 0
		person["attributes"] = attributes
	if not skills_ext.is_empty():
		person["skills_ext"] = skills_ext

	var derived := derive_core_skills(skills_ext, attributes)
	for key: String in CORE_SKILLS:
		var score := _positive_int(str(fields.get(key, "")))
		if score == 0:
			score = int(derived.get(key, 0))
		if score > 0:
			person["skills"][key] = clampi(score, 1, 99)

	var hp_score := _positive_int(str(fields.get("hp", "")))
	if hp_score == 0 and int(attributes.get("con", 0)) + int(attributes.get("siz", 0)) >= 10:
		hp_score = floori((int(attributes["con"]) + int(attributes["siz"])) / 10.0)
	if hp_score > 0:
		person["hp"] = clampi(hp_score, 1, 100)

	var san_score := _positive_int(str(fields.get("san", "")))
	if san_score == 0 and int(attributes.get("pow", 0)) > 0:
		san_score = int(attributes["pow"])
	if san_score > 0:
		person["san"] = clampi(san_score, 1, 99)

	var luck_score := _positive_int(str(fields.get("luck", "")))
	if luck_score > 0:
		person["luck"] = clampi(luck_score, 1, 99)

	if fields.has("mp") or int(attributes.get("pow", 0)) >= 5:
		var mp_score := _positive_int(str(fields.get("mp", ""))) if fields.has("mp") else floori(int(attributes["pow"]) / 5.0)
		person["mp"] = clampi(mp_score, 0, 99)

	return {"ok": true, "person": person}


static func _clean_backstory_text(raw: Variant) -> String:
	var text := str(raw).strip_edges()
	if text.is_empty() or text in ["暂无", "无", "没有", "——", "-"]:
		return ""
	if text.begins_with("请务必在此填写背景故事"):
		return ""
	return text


static func _collect_bio(cells: Dictionary, bio_cells: Array) -> String:
	var lines := PackedStringArray()
	for ref: String in bio_cells:
		var text := _clean_backstory_text(cells.get(ref, ""))
		if not text.is_empty():
			lines.append(text)
	return "\n".join(lines)


static func _extract_backstory(cells: Dictionary, bio_cells: Array) -> Dictionary:
	var story := {}
	var count := mini(BACKSTORY_KEYS.size(), bio_cells.size())
	for i in count:
		var text := _clean_backstory_text(cells.get(str(bio_cells[i]), ""))
		if not text.is_empty():
			story[BACKSTORY_KEYS[i]] = text
	return story


static func _is_placeholder_text(raw: String) -> bool:
	var text := raw.strip_edges()
	if text.is_empty():
		return true
	var lower := text.to_lower()
	if text in ["无", "暂无", "空", "空手", "徒手", "没有", "——", "—", "-", "0", "0.0", "←请选择类型", "请选择类型", "请选择", "请看【防具表】"]:
		return true
	return lower in ["none", "n/a", "na", "null"]


static func _parse_item_qty(raw_name: String) -> Dictionary:
	var text := raw_name.strip_edges()
	var patterns := PackedStringArray([
		"^(.*?)\\s*[×\\*]\\s*(\\d+)$",
		"^(.*?)\\s+[xX]\\s*(\\d+)$",
		"^(.*?)[xX](\\d+)$",
	])
	for idx in patterns.size():
		var pattern: String = patterns[idx]
		var regex := RegEx.create_from_string(pattern)
		if regex == null:
			continue
		var m := regex.search(text)
		if m == null:
			continue
		var base := m.get_string(1).strip_edges()
		if base.is_empty():
			continue
		if idx == 2 and base.unicode_at(base.length() - 1) <= 127:
			continue
		return {"name": base, "qty": m.get_string(2).to_int()}
	return {"name": text, "qty": 1}


static func _build_inventory_entry(raw_name: String, source: String) -> Dictionary:
	var parsed := _parse_item_qty(raw_name)
	var item_name := str(parsed["name"]).strip_edges()
	var qty := mini(999, int(parsed["qty"]))
	if item_name.is_empty() or _is_placeholder_text(item_name) or qty < 1:
		return {}
	var entry: Dictionary = Catalog.lookup(item_name)
	entry["name"] = item_name
	entry["qty"] = qty
	if str(entry.get("slot", "")).strip_edges().is_empty():
		entry["slot"] = "tool"
	if not source.is_empty():
		entry["source"] = source
	return entry


static func _parse_weapon_damage(raw_dmg: String) -> Dictionary:
	var cleaned := raw_dmg.strip_edges().to_lower().replace(" ", "")
	if cleaned.is_empty() or _is_placeholder_text(cleaned):
		return {}
	var has_db := cleaned.contains("db")
	var first_tier := cleaned.get_slice("/", 0)
	first_tier = first_tier.replace("+半db", "").replace("+db", "").replace("+燃烧", "").replace("+眩晕", "")
	if Combat.valid_dice_expr(first_tier):
		return {"damage": first_tier, "db": has_db}
	var dice_re := RegEx.create_from_string("^(\\d+d\\d+(?:[+-]\\d+)?)")
	if dice_re != null:
		var m := dice_re.search(first_tier)
		if m != null:
			var candidate := m.get_string(1)
			if Combat.valid_dice_expr(candidate):
				return {"damage": candidate, "db": has_db}
	return {"db": has_db} if has_db else {}


static func _map_weapon_skill(raw_skill: String) -> String:
	var normalized := _normalize_label(raw_skill)
	if normalized.is_empty() or _is_placeholder_text(normalized):
		return ""
	if WEAPON_SKILL_ALIASES.has(normalized):
		return str(WEAPON_SKILL_ALIASES[normalized])
	var lower := normalized.to_lower()
	if WEAPON_SKILL_ALIASES.has(lower):
		return str(WEAPON_SKILL_ALIASES[lower])
	var fallback := _match_skill_key(normalized, "")
	if fallback in ["brawl", "throw", "firearms"]:
		return fallback
	return ""


static func _parse_impale_flag(raw_impale: String) -> Variant:
	var flag := raw_impale.strip_edges()
	if flag in ["✓", "√", "穿", "是", "true", "TRUE"]:
		return true
	if flag in ["×", "X", "x", "钝", "否", "false", "FALSE"]:
		return false
	return null


static func _extract_inventory(cells: Dictionary, layout: Dictionary) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var w_rows: Array = layout.get("weapon_rows", [])
	var w_cols: Dictionary = layout.get("weapon_cols", {})
	if w_rows.size() == 2 and not w_cols.is_empty():
		for row in range(int(w_rows[0]), int(w_rows[1]) + 1):
			var raw_name := str(cells.get(str(w_cols.name) + str(row), "")).strip_edges()
			if _is_placeholder_text(raw_name):
				var raw_type := str(cells.get(str(w_cols.type) + str(row), "")).strip_edges()
				if _is_placeholder_text(raw_type) or raw_type in ["肉搏", "冷兵器", "常规武器", "火器", "枪械", "投掷"]:
					continue
				raw_name = raw_type
			var entry := _build_inventory_entry(raw_name, "weapon")
			if entry.is_empty():
				continue
			entry["slot"] = "weapon"
			var mapped_skill := _map_weapon_skill(str(cells.get(str(w_cols.skill) + str(row), "")))
			if not mapped_skill.is_empty():
				entry["skill"] = mapped_skill
			elif str(entry.get("skill", "")).is_empty():
				entry["skill"] = "brawl"
			var parsed_dmg := _parse_weapon_damage(str(cells.get(str(w_cols.damage) + str(row), "")))
			if parsed_dmg.has("damage"):
				entry["damage"] = str(parsed_dmg["damage"])
			if parsed_dmg.has("db"):
				entry["db"] = bool(parsed_dmg["db"])
			var impale_val: Variant = _parse_impale_flag(str(cells.get(str(w_cols.impale) + str(row), "")))
			if impale_val is bool:
				entry["impale"] = impale_val
			for opt_key: String in ["range", "ammo", "malfunction"]:
				var col_letter := str(w_cols.get(opt_key, ""))
				if not col_letter.is_empty():
					var val := str(cells.get(col_letter + str(row), "")).strip_edges()
					if not _is_placeholder_text(val):
						entry[opt_key] = val
			items.append(entry)

	var c_rows: Array = layout.get("carry_rows", [])
	var c_cols: Dictionary = layout.get("carry_cols", {})
	if c_rows.size() == 2 and not c_cols.is_empty():
		var name_col := str(c_cols.get("name", ""))
		var status_col := str(c_cols.get("status", ""))
		var part_col := str(c_cols.get("part", ""))
		var pack_col := str(c_cols.get("pack", ""))
		if not name_col.is_empty():
			for row in range(int(c_rows[0]), int(c_rows[1]) + 1):
				var raw_item := str(cells.get(name_col + str(row), "")).strip_edges()
				var entry := _build_inventory_entry(raw_item, "carried")
				if entry.is_empty():
					continue
				if not status_col.is_empty():
					var status := str(cells.get(status_col + str(row), "")).strip_edges()
					if not _is_placeholder_text(status):
						entry["status"] = status
				if not part_col.is_empty():
					var part := str(cells.get(part_col + str(row), "")).strip_edges()
					if not _is_placeholder_text(part):
						entry["location"] = part
				items.append(entry)
		if not pack_col.is_empty():
			for row in range(int(c_rows[0]), int(c_rows[1]) + 1):
				var raw_pack := str(cells.get(pack_col + str(row), "")).strip_edges()
				var entry := _build_inventory_entry(raw_pack, "backpack")
				if entry.is_empty():
					continue
				entry["location"] = "背包"
				items.append(entry)
	return items


static func _format_clean_number(raw: String) -> String:
	var text := raw.strip_edges()
	if text.is_valid_float():
		var f := text.to_float()
		if floorf(f) == f:
			return str(int(f))
	return text


static func _extract_cash(cells: Dictionary, layout: Dictionary) -> Dictionary:
	var cfg: Dictionary = layout.get("cash_cells", {})
	if cfg.is_empty():
		return {}
	var result := {}
	for key: String in ["credit_rating", "living_standard", "spending", "living_detail"]:
		var ref := str(cfg.get(key, ""))
		if ref.is_empty():
			continue
		var val := str(cells.get(ref, "")).strip_edges()
		if not val.is_empty():
			result[key] = val

	var currency_ref := str(cfg.get("currency", ""))
	var currency := str(cells.get(currency_ref, "")).strip_edges() if not currency_ref.is_empty() else ""
	var cash_ref := str(cfg.get("cash", ""))
	var raw_cash := str(cells.get(cash_ref, "")).strip_edges() if not cash_ref.is_empty() else ""
	if not raw_cash.is_empty():
		if not currency.is_empty() and not raw_cash.contains(currency):
			result["cash"] = "%s %s" % [raw_cash, currency]
		else:
			result["cash"] = raw_cash
	if not currency.is_empty():
		result["currency"] = currency

	var asset_parts := PackedStringArray()
	for field_key in ["other_assets", "assets_detail"]:
		var ref := str(cfg.get(field_key, ""))
		if ref.is_empty():
			continue
		var text := str(cells.get(ref, "")).strip_edges()
		if text.is_empty() or _is_placeholder_text(text):
			continue
		if text in ["请在这里详述你的资产", "可以在此简易描述资产说明~"]:
			continue
		asset_parts.append(text)
	for row_cfg: Dictionary in cfg.get("asset_rows", []):
		var item_name := str(cells.get(str(row_cfg.get("name", "")), "")).strip_edges()
		var item_val := str(cells.get(str(row_cfg.get("value", "")), "")).strip_edges()
		if _is_placeholder_text(item_name):
			continue
		var clean_val := _format_clean_number(item_val)
		if not clean_val.is_empty() and not _is_placeholder_text(clean_val) and clean_val.to_float() > 0.0:
			asset_parts.append("%s(%s)" % [item_name, clean_val])
		else:
			asset_parts.append(item_name)
	if not asset_parts.is_empty():
		result["assets"] = "；".join(asset_parts)

	var total_ref := str(cfg.get("assets_total", ""))
	if not total_ref.is_empty():
		var total_raw := str(cells.get(total_ref, "")).strip_edges()
		var after_full := total_raw.get_slice("：", total_raw.get_slice_count("：") - 1)
		var num_str := after_full.get_slice(":", after_full.get_slice_count(":") - 1).strip_edges()
		if num_str.is_valid_float() and num_str.to_float() > 0.0:
			result["assets_total"] = int(floorf(num_str.to_float()))
	return result


static func _first_positive(cells: Dictionary, refs: Array) -> int:
	for ref: String in refs:
		var val := _positive_int(str(cells.get(ref, "")))
		if val > 0:
			return val
	return 0


static func _normalize_label(label: String) -> String:
	return label.strip_edges().replace(" ", "").replace("\n", "").replace("\r", "").trim_suffix("：").trim_suffix(":")


static func _match_skill_key(label: String, sub: String) -> String:
	if not sub.is_empty():
		var sub_key: String = SKILL_ALIASES.get(sub, SKILL_ALIASES.get(sub.to_lower(), ""))
		if not sub_key.is_empty():
			return sub_key
	var key: String = SKILL_ALIASES.get(label, SKILL_ALIASES.get(label.to_lower(), ""))
	if not key.is_empty():
		return key
	if label.begins_with("射击"):
		return "firearms"
	return ""


static func _has_numeric(cells: Dictionary, ref: String) -> bool:
	return cells.has(ref) and str(cells[ref]).strip_edges().is_valid_float()


static func _skill_cell_value(cells: Dictionary, col: Dictionary, row: int) -> int:
	var total_ref: String = col.total + str(row)
	if _has_numeric(cells, total_ref):
		return _positive_int(str(cells[total_ref]))
	var sum := 0
	for part_col: String in col.parts:
		sum += _positive_int(str(cells.get(part_col + str(row), "")))
	return sum


static func _open(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_ARCHIVE_BYTES:
		return {}
	var sizes := _entry_sizes(file)
	file.close()
	var archive := ZIPReader.new()
	return {"reader": archive, "sizes": sizes} if not sizes.is_empty() and archive.open(path) == OK else {}


# Bound the uncompressed size before ZIPReader allocates each office document part.
static func _entry_sizes(file: FileAccess) -> Dictionary:
	var length := file.get_length()
	var tail_start := maxi(0, length - 65_557)
	file.seek(tail_start)
	var tail := file.get_buffer(length - tail_start)
	var footer := tail.size() - 22
	while footer >= 0:
		if tail.decode_u32(footer) == 0x06054b50 and footer + 22 + tail.decode_u16(footer + 20) == tail.size():
			break
		footer -= 1
	if footer < 0 or tail.decode_u32(footer + 4) != 0:
		return {}
	var count := tail.decode_u16(footer + 10)
	var directory_size := tail.decode_u32(footer + 12)
	var directory_start := tail.decode_u32(footer + 16)
	if count > 4096 or count != tail.decode_u16(footer + 8) or directory_size > MAX_XML_BYTES:
		return {}
	if directory_start + directory_size > tail_start + footer:
		return {}
	file.seek(directory_start)
	var directory := file.get_buffer(directory_size)
	var sizes := {}
	var offset := 0
	for index in count:
		if offset + 46 > directory.size() or directory.decode_u32(offset) != 0x02014b50:
			return {}
		var name_end := offset + 46 + directory.decode_u16(offset + 28)
		var next := name_end + directory.decode_u16(offset + 30) + directory.decode_u16(offset + 32)
		if next > directory.size():
			return {}
		var name := directory.slice(offset + 46, name_end).get_string_from_utf8()
		if name.is_empty() or sizes.has(name):
			return {}
		sizes[name] = directory.decode_u32(offset + 24)
		offset = next
	return sizes


static func _xml(archive: Dictionary, path: String) -> XMLParser:
	var size := int(archive.sizes.get(path, 0))
	if size <= 0 or size > MAX_XML_BYTES:
		return null
	var reader: ZIPReader = archive.reader
	var bytes := reader.read_file(path)
	if bytes.size() != size:
		return null
	var parser := XMLParser.new()
	return parser if parser.open_buffer(bytes) == OK else null


static func _word_styles(archive: Dictionary) -> Dictionary:
	var parser := _xml(archive, "word/styles.xml")
	var headings := {}
	if parser == null:
		return headings
	var id := ""
	while parser.read() == OK:
		if parser.get_node_type() != XMLParser.NODE_ELEMENT:
			continue
		match _tag(parser):
			"style":
				id = _attribute(parser, "styleId")
			"name":
				var level := _heading_level(_attribute(parser, "val"))
				if level > 0 and not id.is_empty():
					headings[id] = level
	return headings


static func _heading_level(style: String) -> int:
	var key := style.to_lower().replace(" ", "")
	if key in ["title", "标题"]:
		return 1
	var number := key.trim_prefix("heading").trim_prefix("标题")
	if number != key and number.is_valid_int():
		return clampi(number.to_int() + 1, 2, 6)
	return 0


static func _worksheet(archive: Dictionary) -> String:
	var book := _xml(archive, "xl/workbook.xml")
	var links := _xml(archive, "xl/_rels/workbook.xml.rels")
	if book == null or links == null:
		return ""
	var id := ""
	while book.read() == OK:
		if book.get_node_type() != XMLParser.NODE_ELEMENT or _tag(book) != "sheet":
			continue
		var sheet_id := _attribute(book, "id")
		if id.is_empty():
			id = sheet_id
		if _attribute(book, "name").strip_edges() == "人物卡":
			id = sheet_id
			break
	if id.is_empty():
		return ""
	while links.read() == OK:
		if links.get_node_type() == XMLParser.NODE_ELEMENT and _tag(links) == "Relationship" and _attribute(links, "Id") == id:
			var target := _attribute(links, "Target").replace("\\", "/").strip_edges().trim_prefix("/")
			var member := (target if target.begins_with("xl/") else "xl/".path_join(target)).simplify_path()
			if member.begins_with("xl/worksheets/") and member.ends_with(".xml"):
				return member
	return ""


static func _shared_strings(archive: Dictionary) -> PackedStringArray:
	var parser := _xml(archive, "xl/sharedStrings.xml")
	var result := PackedStringArray()
	if parser == null:
		return result
	var value := ""
	var in_text := false
	var rph_depth := 0
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				var tag := _tag(parser)
				if tag == "rPh":
					if not parser.is_empty():
						rph_depth += 1
				elif rph_depth == 0:
					if tag == "si":
						value = ""
						in_text = false
						if parser.is_empty():
							result.append("")
					elif tag == "t":
						in_text = not parser.is_empty()
			XMLParser.NODE_TEXT, XMLParser.NODE_CDATA:
				if in_text and rph_depth == 0:
					value += _node_text(parser)
			XMLParser.NODE_ELEMENT_END:
				var tag := _tag(parser)
				if tag == "rPh":
					rph_depth = maxi(0, rph_depth - 1)
				elif rph_depth == 0:
					if tag == "t":
						in_text = false
					elif tag == "si":
						result.append(value)
	return result


static func _sheet_cells(parser: XMLParser, shared: PackedStringArray) -> Dictionary:
	var values := {}
	var address := ""
	var cell_type := ""
	var value := ""
	var in_value := false
	var rph_depth := 0
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				var tag := _tag(parser)
				if tag == "rPh":
					if not parser.is_empty():
						rph_depth += 1
				elif rph_depth == 0:
					match tag:
						"c":
							address = _attribute(parser, "r") if not parser.is_empty() else ""
							cell_type = _attribute(parser, "t")
							value = ""
							in_value = false
						"v", "t":
							in_value = not address.is_empty() and not parser.is_empty()
			XMLParser.NODE_TEXT, XMLParser.NODE_CDATA:
				if in_value and rph_depth == 0:
					value += _node_text(parser)
			XMLParser.NODE_ELEMENT_END:
				var tag := _tag(parser)
				if tag == "rPh":
					rph_depth = maxi(0, rph_depth - 1)
				elif rph_depth == 0:
					match tag:
						"v", "t":
							in_value = false
						"c":
							if cell_type == "s":
								var index := value.to_int() if value.is_valid_int() else -1
								value = shared[index] if index >= 0 and index < shared.size() else ""
							if not address.is_empty() and not value.is_empty() and cell_type != "e":
								values[address] = value
							address = ""
	return values


static func _tag(parser: XMLParser) -> String:
	return parser.get_node_name().get_slice(":", parser.get_node_name().get_slice_count(":") - 1)


static func _node_text(parser: XMLParser) -> String:
	return parser.get_node_name() if parser.get_node_type() == XMLParser.NODE_CDATA else parser.get_node_data()


static func _attribute(parser: XMLParser, id: String) -> String:
	for index in parser.get_attribute_count():
		var name := parser.get_attribute_name(index)
		if name == id or name.ends_with(":" + id):
			return parser.get_attribute_value(index)
	return ""


static func _positive_int(value: String) -> int:
	var number := value.strip_edges()
	if not number.is_valid_float():
		return 0
	return maxi(0, floori(number.to_float()))


static func _error(message: String) -> Dictionary:
	return {"ok": false, "error": message}
