extends SceneTree

const Office = preload("res://scripts/office_import.gd")

var checks := 0
var failures: Array[String] = []


func expect(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures.append(label)
	return condition


func _test_coc7_wide_sheet() -> void:
	var missing_name := Office.character_sheet("res://references/COC7.xlsx", "")
	expect(not missing_name.get("ok", false), "COC7.xlsx with blank E3 requires fallback name")

	var res := Office.character_sheet("res://references/COC7.xlsx", "顾青")
	if not expect(res.get("ok", false), "COC7.xlsx imports via Office.character_sheet: %s" % res.get("error", "")):
		return
	var p: Dictionary = res["person"]
	expect(p.get("name", "") == "顾青", "COC7 uses fallback name when E3 blank")
	expect(p.get("role", "") == "超心理学家", "COC7 role from E5")
	expect(p.get("occupation", "") == "超心理学家", "COC7 occupation from E5")
	expect(p.get("bio", "") == "", "COC7 unfilled bio stays empty")
	expect(int(p.get("hp", 0)) == 11, "COC7 hp == 11 from G10/CON+SIZ")
	expect(int(p.get("san", 0)) == 65, "COC7 initial san == 65 from POW when N10 blank")
	expect(int(p.get("luck", 0)) == 55, "COC7 luck == 55 from AG7")
	expect(int(p.get("mp", -1)) == 13, "COC7 mp == 13 from Y10")

	var expected_attrs := {
		"str": 65, "con": 45, "siz": 70, "dex": 45,
		"app": 80, "int": 65, "pow": 65, "edu": 75,
	}
	expect(p.get("attributes", {}) == expected_attrs, "COC7 all 8 attributes match U3..AG5")

	var expected_ext := {
		"spot_hidden": 25, "listen": 20, "library_use": 70, "occult": 70, "cthulhu_mythos": 0,
		"history": 55, "psychology": 75, "persuade": 10, "fast_talk": 5, "intimidate": 15,
		"charm": 15, "stealth": 20, "dodge": 22, "climb": 20, "jump": 20,
		"swim": 20, "brawl": 65, "throw": 20, "firearms": 20, "first_aid": 30,
		"medicine": 1, "locksmith": 1, "mechanical_repair": 10, "navigate": 10, "track": 10,
	}
	var ext: Dictionary = p.get("skills_ext", {})
	expect(ext.size() == 25, "COC7 extracts all 25 extended skills")
	for key: String in expected_ext:
		expect(int(ext.get(key, -1)) == int(expected_ext[key]), "COC7 skills_ext[%s] == %d" % [key, expected_ext[key]])

	var expected_core := {"observe": 25, "reason": 70, "resolve": 75, "fight": 65, "agility": 22}
	expect(p.get("skills", {}) == expected_core, "COC7 derived core skills match non-default values")
	expect(p["skills"] != StoryImport.DEFAULT_SKILLS, "COC7 core skills are non-default")

	var imported := StoryImport.character_from_xlsx("res://references/COC7.xlsx", "顾青")
	if expect(imported.get("ok", false), "COC7 imports via StoryImport.character_from_xlsx"):
		var ch: Dictionary = imported["character"]
		expect(ch.get("name", "") == "顾青" and ch.get("role", "") == "超心理学家", "StoryImport preserves COC7 name and role")
		expect(int(ch.get("hp", 0)) == 11 and int(ch.get("luck", 0)) == 55, "StoryImport preserves COC7 hp and luck")
		expect(ch.get("skills", {}) == expected_core, "StoryImport preserves COC7 derived core skills")


func _test_v187_compact_sheet() -> void:
	var res := Office.character_sheet("res://references/COC七版半自动人物卡v1.8.7(1).xlsx", "沈宁")
	if not expect(res.get("ok", false), "v1.8.7 imports via Office.character_sheet: %s" % res.get("error", "")):
		return
	var p: Dictionary = res["person"]
	expect(p.get("name", "") == "沈宁", "v1.8.7 uses fallback name when C3 blank")
	expect(p.get("role", "") == "" and p.get("occupation", "") == "", "v1.8.7 blank occupation")
	expect(not p.has("attributes"), "v1.8.7 template omits unset zero attributes")
	expect(not p.has("hp") and not p.has("san") and not p.has("luck"), "v1.8.7 template omits unset vitals instead of reading /99 ceilings")

	var expected_ext := {
		"spot_hidden": 25, "listen": 20, "library_use": 20, "occult": 5, "cthulhu_mythos": 0,
		"history": 5, "psychology": 10, "persuade": 10, "fast_talk": 5, "intimidate": 15,
		"charm": 15, "stealth": 20, "dodge": 0, "climb": 20, "jump": 20,
		"swim": 20, "brawl": 25, "throw": 20, "firearms": 20, "first_aid": 30,
		"medicine": 1, "locksmith": 1, "mechanical_repair": 10, "navigate": 10, "track": 10,
	}
	var ext: Dictionary = p.get("skills_ext", {})
	expect(ext.size() == 25, "v1.8.7 extracts all 25 extended skills")
	for key: String in expected_ext:
		expect(int(ext.get(key, -1)) == int(expected_ext[key]), "v1.8.7 skills_ext[%s] == %d" % [key, expected_ext[key]])

	var expected_partial_core := {"observe": 25, "reason": 20, "resolve": 10, "fight": 25}
	expect(p.get("skills", {}) == expected_partial_core, "v1.8.7 derives non-zero core skills (dodge/dex unset)")

	var imported := StoryImport.character_from_xlsx("res://references/COC七版半自动人物卡v1.8.7(1).xlsx", "沈宁")
	if expect(imported.get("ok", false), "v1.8.7 imports via StoryImport.character_from_xlsx"):
		var ch: Dictionary = imported["character"]
		expect(ch.get("name", "") == "沈宁" and int(ch.get("hp", 0)) == 10, "StoryImport defaults hp=10 for blank template")
		expect(ch.get("skills", {}) == {"observe": 25, "reason": 20, "resolve": 10, "fight": 25, "agility": 50},
			"StoryImport defaults unset agility=50 while preserving non-default base skills")


func _write_synthetic_xlsx(path: String, rel_target: String) -> bool:
	var packer := ZIPPacker.new()
	if packer.open(path) != OK:
		return false
	var files := {
		"xl/workbook.xml": '<?xml version="1.0" encoding="UTF-8"?><workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:ns0="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="说明" sheetId="1" ns0:id="rId1"/><sheet name="人物卡" sheetId="2" ns0:id="rId9"/></sheets></workbook>',
		"xl/_rels/workbook.xml.rels": '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Target="worksheets/sheet2.xml"/><Relationship Id="rId9" Target="' + rel_target + '"/></Relationships>',
		"xl/sharedStrings.xml": '<?xml version="1.0" encoding="UTF-8"?><sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="3" uniqueCount="3"><si><t><![CDATA[林深]]></t><rPh sb="0" eb="2"><t>リン</t></rPh></si><si><r><t>私家</t></r><rPh sb="0" eb="2"><t>シ</t></rPh><r><t><![CDATA[侦探]]></t></r></si><si><t>敏捷&#10;DEX</t></si></sst>',
		"xl/worksheets/sheet1.xml": '<?xml version="1.0" encoding="UTF-8"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData><row r="3"><c r="C3" t="s"><v>0</v></c><c r="J3"><v>50</v></c><c r="L3" t="s"><v>2</v></c><c r="M3"><v>60</v></c><c r="P3"><v>65</v></c></row><row r="5"><c r="C5" t="s"><v>1</v></c><c r="J5"><v>60</v></c><c r="M5"><v>55</v></c><c r="P5"><v>75</v></c></row><row r="7"><c r="J7"><v>70</v></c><c r="M7"><v>70</v></c></row><row r="10"><c r="D10"><v>13</v></c><c r="H10"><v>65</v></c><c r="M10"><v>48</v></c><c r="Q10"><v>13</v></c></row><row r="16"><c r="O16" t="inlineStr"><is><t><![CDATA[图书馆使用]]></t><rPh sb="0" eb="2"><t>SKIP</t></rPh></is></c><c r="U16"><v>60</v></c></row><row r="17"><c r="O17" t="inlineStr"><is><t>聆听</t></is></c><c r="U17"><v>40</v></c></row><row r="22"><c r="D22" t="inlineStr"><is><t>魅惑</t></is></c><c r="J22"><v>25</v></c></row><row r="28"><c r="D28" t="inlineStr"><is><t>闪避</t></is></c><c r="J28"><v>30</v></c></row><row r="33"><c r="D33" t="inlineStr"><is><t>格斗：</t></is></c><c r="E33" t="inlineStr"><is><t>斗殴</t></is></c><c r="J33"><v>55</v></c></row><row r="34"><c r="O34" t="inlineStr"><is><t>侦查</t></is></c><c r="U34"><v>70</v></c></row></sheetData></worksheet>',
		"xl/worksheets/sheet2.xml": '<?xml version="1.0" encoding="UTF-8"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData/></worksheet>',
	}
	for entry_path: String in files:
		if packer.start_file(entry_path) != OK:
			packer.close()
			return false
		if packer.write_file(files[entry_path].to_utf8_buffer()) != OK:
			packer.close()
			return false
		if packer.close_file() != OK:
			packer.close()
			return false
	packer.close()
	return true


func _test_xlsx_parser_fixes() -> void:
	var stamp := Time.get_ticks_usec()
	for variant_index in 2:
		var target := "xl/worksheets/sheet1.xml" if variant_index == 0 else "/xl/worksheets/sheet1.xml"
		var tmp_path := "user://test_xlsx_audit_%d_%d.xlsx" % [stamp, variant_index]
		if expect(_write_synthetic_xlsx(tmp_path, target), "Create synthetic XLSX (%s)" % target):
			var res := Office.character_sheet(tmp_path)
			if expect(res.get("ok", false), "Parse synthetic XLSX (%s): %s" % [target, res.get("error", "")]):
				var p: Dictionary = res["person"]
				expect(p.get("name", "") == "林深", "CDATA parsed and <rPh> phonetic guide skipped (%s)" % target)
				expect(p.get("role", "") == "私家侦探" and p.get("occupation", "") == "私家侦探", "Multi-run sharedString skips <rPh> (%s)" % target)
				expect(int(p.get("hp", 0)) == 13 and int(p.get("san", 0)) == 65 and int(p.get("luck", 0)) == 48 and int(p.get("mp", -1)) == 13, "Synthetic vitals extracted (%s)" % target)
				var ext: Dictionary = p.get("skills_ext", {})
				expect(int(ext.get("library_use", 0)) == 60 and int(ext.get("spot_hidden", 0)) == 70, "inlineStr CDATA/<rPh> and skill totals extracted (%s)" % target)
				expect(p.get("skills", {}) == {"observe": 70, "reason": 60, "resolve": 32, "fight": 55, "agility": 30}, "Synthetic derived core skills (%s)" % target)
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func _test_occupations_and_coc7e_rules() -> void:
	var occs := Occupations.all()
	expect(occs.size() >= 8, "At least 8 classic CoC 7e occupations defined")
	for required_name in ["记者", "医生", "警探", "教授", "古董商", "私家侦探", "作家", "退伍军人"]:
		var found := Occupations.find(required_name)
		expect(found.get("name", "") == required_name, "Occupation present: %s" % required_name)

	var valid_ext := {}
	for key: String in Office.EXT_SKILL_KEYS:
		valid_ext[key] = true
	for occ: Dictionary in occs:
		expect(not str(occ.get("id", "")).is_empty() and not str(occ.get("name", "")).is_empty(), "Occupation id/name non-empty")
		var occ_skills: Array = occ.get("skills", [])
		expect(occ_skills.size() == 8, "Occupation %s has 8 skills" % occ.get("name", ""))
		var unique := {}
		for sk: Variant in occ_skills:
			expect(valid_ext.has(str(sk)) and not unique.has(str(sk)), "Occupation %s skill valid & unique: %s" % [occ.get("name", ""), str(sk)])
			unique[str(sk)] = true
		var weapon: Dictionary = occ.get("weapon", {})
		expect(not str(weapon.get("name", "")).is_empty() and CombatEngine.valid_dice_expr(weapon.get("damage", "")) and valid_ext.has(str(weapon.get("skill", ""))),
			"Occupation %s has valid starting weapon" % occ.get("name", ""))

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261129
	for _i in 200:
		var rolled := Occupations.roll_attributes(rng)
		var luck := Occupations.roll_luck(rng)
		for k in ["str", "con", "dex", "app", "pow"]:
			var v := int(rolled[k])
			expect(v >= 15 and v <= 90 and v % 5 == 0, "3d6*5 range/step for %s" % k)
		for k in ["siz", "int", "edu"]:
			var v := int(rolled[k])
			expect(v >= 40 and v <= 90 and v % 5 == 0, "(2d6+6)*5 range/step for %s" % k)
		expect(luck >= 15 and luck <= 90 and luck % 5 == 0, "Luck 3d6*5 range/step")

	var attrs := {"str": 55, "con": 60, "siz": 70, "dex": 50, "app": 60, "int": 70, "pow": 65, "edu": 80}
	var vitals := Occupations.derived_stats(attrs, 55)
	expect(vitals == {"hp": 13, "san": 65, "luck": 55, "mp": 13}, "CoC 7e derived HP/SAN/Luck/MP")

	var detective := Occupations.find("police_detective")
	var alloc := Occupations.allocate_skills(attrs, detective)
	expect(int(alloc.occ_budget) == 320 and int(alloc.int_budget) == 140, "Point budgets EDU*4=320 and INT*2=140")
	var occ_sum := 0
	for key: String in alloc.occ_points:
		expect(key in detective.skills, "Occupation points only spent on occupation skill %s" % key)
		occ_sum += int(alloc.occ_points[key])
	expect(occ_sum == 320, "All 320 occupation points allocated")
	var int_sum := 0
	for key: String in alloc.int_points:
		int_sum += int(alloc.int_points[key])
	expect(int_sum == 140, "All 140 personal interest points allocated")
	var ext: Dictionary = alloc.skills_ext
	expect(int(ext.get("cthulhu_mythos", -1)) == 0, "Cthulhu Mythos stays 0")
	expect(int(ext.get("dodge", 0)) >= 25, "Dodge includes floor(DEX/2)")
	for key: String in ext:
		expect(int(ext[key]) >= 0 and int(ext[key]) <= 99, "Allocated skill %s capped <= 99" % key)

	var valid_check := Occupations.validate_point_allocation(attrs, detective, ext)
	expect(valid_check.get("ok", false) and int(valid_check.get("spent_total", 0)) == 460 and int(valid_check.get("remaining", -1)) == 0,
		"Point validation accepts full 460-point allocation")

	var bad_mythos := ext.duplicate()
	bad_mythos["cthulhu_mythos"] = 5
	expect(not Occupations.validate_point_allocation(attrs, detective, bad_mythos).get("ok", false), "Rejects points added to Cthulhu Mythos")

	var over_budget := ext.duplicate()
	over_budget["spot_hidden"] = mini(99, int(over_budget["spot_hidden"]) + 5)
	expect(not Occupations.validate_point_allocation(attrs, detective, over_budget).get("ok", false), "Rejects exceeding total point budget")

	var built := Occupations.build_investigator("程默", "police_detective", attrs, 55, ext, "前刑侦队员")
	expect(built.get("name", "") == "程默" and built.get("role", "") == "警探" and built.get("occupation", "") == "警探", "Built investigator preserves name and occupation")
	expect(int(built.get("hp", 0)) == 13 and int(built.get("san", 0)) == 65 and int(built.get("luck", 0)) == 55 and int(built.get("mp", -1)) == 13, "Built investigator preserves vitals")
	expect(built.get("weapon", {}) == {"name": ".38 左轮手枪", "damage": "1d10", "skill": "firearms"}, "Built investigator includes starting weapon")
	expect(built.get("skills", {}) == Occupations.derive_core_skills(ext, attrs), "Built investigator core skills match derivation")
	expect(StoryImport.character_from_text(JSON.stringify(built)).get("ok", false), "Built CoC 7e investigator passes StoryImport validation")


func _initialize() -> void:
	_test_coc7_wide_sheet()
	_test_v187_compact_sheet()
	_test_xlsx_parser_fixes()
	_test_occupations_and_coc7e_rules()
	for failure in failures:
		printerr("FAIL: ", failure)
	print("Character sheets & 7e rules: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
