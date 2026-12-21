class_name ArchiveCareer
extends RefCounted
## Persistent local Investigator Career & Mythos Bestiary Codex store (Wave 1).
## Stores encountered/defeated monsters, veteran investigators (with grown skills/scars/medals),
## and unlocked evidence/CG IDs in user://tide_archive_career.json.

const DEFAULT_PATH := "user://tide_archive_career.json"
const CAREER_VERSION := 1

var _path: String = DEFAULT_PATH
var _data: Dictionary = {}


func _init(custom_path: String = "") -> void:
	if not custom_path.strip_edges().is_empty():
		_path = custom_path.strip_edges()
	_data = _empty_data()
	load_career()


func set_path(custom_path: String) -> void:
	_path = custom_path.strip_edges() if not custom_path.strip_edges().is_empty() else DEFAULT_PATH
	load_career()


func _empty_data() -> Dictionary:
	return {
		"version": CAREER_VERSION,
		"encountered_monsters": {},
		"veterans": [],
		"unlocked_evidence": [],
		"unlocked_cgs": [],
		"cases_cleared": [],
	}


func reset() -> void:
	_data = _empty_data()


func load_career() -> bool:
	if not FileAccess.file_exists(_path):
		_data = _empty_data()
		return false
	var text := FileAccess.get_file_as_string(_path)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		_data = _empty_data()
		return false
	var d := _empty_data()
	var src: Dictionary = parsed
	if src.get("encountered_monsters") is Dictionary:
		d["encountered_monsters"] = (src["encountered_monsters"] as Dictionary).duplicate(true)
	if src.get("veterans") is Array:
		d["veterans"] = (src["veterans"] as Array).duplicate(true)
	for k: String in ["unlocked_evidence", "unlocked_cgs", "cases_cleared"]:
		if src.get(k) is Array:
			var arr: Array = []
			for item: Variant in src[k]:
				var s := str(item).strip_edges()
				if not s.is_empty() and not arr.has(s):
					arr.append(s)
			d[k] = arr
	_data = d
	return true


func save_career() -> int:
	var dir_path := _path.get_base_dir()
	if not dir_path.is_empty() and dir_path != "user://" and dir_path != "res://":
		DirAccess.make_dir_recursive_absolute(dir_path)
	var f := FileAccess.open(_path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(_data, "\t"))
	f.close()
	return OK


func record_monster_seen(monster_id: String, case_id: String = "") -> Dictionary:
	var mid := monster_id.strip_edges()
	if mid.is_empty():
		return {"ok": false, "newly_unlocked": false}
	var monsters: Dictionary = _data["encountered_monsters"]
	var newly_unlocked := not monsters.has(mid)
	if newly_unlocked:
		monsters[mid] = {
			"id": mid,
			"seen_count": 0,
			"defeated_count": 0,
			"first_seen_case": case_id,
			"first_seen_at": Time.get_datetime_string_from_system(true),
		}
	var entry: Dictionary = monsters[mid]
	entry["seen_count"] = int(entry.get("seen_count", 0)) + 1
	monsters[mid] = entry
	_data["encountered_monsters"] = monsters
	return {"ok": true, "newly_unlocked": newly_unlocked, "entry": entry.duplicate(true)}


func record_monster_defeated(monster_id: String, case_id: String = "") -> Dictionary:
	var mid := monster_id.strip_edges()
	if mid.is_empty():
		return {"ok": false, "newly_unlocked": false}
	var seen_res := record_monster_seen(mid, case_id)
	var monsters: Dictionary = _data["encountered_monsters"]
	var entry: Dictionary = monsters[mid]
	entry["defeated_count"] = int(entry.get("defeated_count", 0)) + 1
	monsters[mid] = entry
	_data["encountered_monsters"] = monsters
	return {
		"ok": true,
		"newly_unlocked": bool(seen_res.get("newly_unlocked", false)),
		"entry": entry.duplicate(true),
	}


func is_monster_unlocked(monster_id: String) -> bool:
	return (_data["encountered_monsters"] as Dictionary).has(monster_id.strip_edges())


func monster_codex_entry(monster_id: String) -> Dictionary:
	var mid := monster_id.strip_edges()
	var monsters: Dictionary = _data["encountered_monsters"]
	if not monsters.has(mid):
		return {"id": mid, "unlocked": false, "seen_count": 0, "defeated_count": 0}
	var entry: Dictionary = (monsters[mid] as Dictionary).duplicate(true)
	entry["unlocked"] = true
	return entry


func record_case_clear(case_id: String) -> bool:
	var cid := case_id.strip_edges()
	if cid.is_empty():
		return false
	var cleared: Array = _data["cases_cleared"]
	if cleared.has(cid):
		return false
	cleared.append(cid)
	_data["cases_cleared"] = cleared
	return true


func record_evidence(evidence_id: String) -> bool:
	var eid := evidence_id.strip_edges()
	if eid.is_empty():
		return false
	var arr: Array = _data["unlocked_evidence"]
	if arr.has(eid):
		return false
	arr.append(eid)
	_data["unlocked_evidence"] = arr
	return true


func record_cg(cg_id: String) -> bool:
	var cid := cg_id.strip_edges()
	if cid.is_empty():
		return false
	var arr: Array = _data["unlocked_cgs"]
	if arr.has(cid):
		return false
	arr.append(cid)
	_data["unlocked_cgs"] = arr
	return true


func save_veteran(investigator: Dictionary, grown_skills: Dictionary = {}, case_id: String = "", scar_note: String = "", medal_title: String = "") -> Dictionary:
	var inv_name := str(investigator.get("name", "匿名调查员")).strip_edges()
	if inv_name.is_empty():
		inv_name = "匿名调查员"
	var occ := str(investigator.get("occupation", ""))
	var vid := str(investigator.get("veteran_id", "")).strip_edges()
	if vid.is_empty():
		vid = "%s::%s" % [inv_name, occ]

	var veterans: Array = _data["veterans"]
	var existing_idx := -1
	for i in veterans.size():
		if veterans[i] is Dictionary and str((veterans[i] as Dictionary).get("id", "")) == vid:
			existing_idx = i
			break

	var entry: Dictionary = {}
	if existing_idx >= 0:
		entry = (veterans[existing_idx] as Dictionary).duplicate(true)
	else:
		entry = {
			"id": vid,
			"name": inv_name,
			"occupation": occ,
			"portrait": str(investigator.get("portrait", "")),
			"cases_cleared": [],
			"skills_ext": {},
			"san": int(investigator.get("san", investigator.get("attributes", {}).get("pow", 50))),
			"hp": int(investigator.get("hp", 10)),
			"scars": [],
			"medals": [],
		}

	var merged_skills: Dictionary = entry.get("skills_ext", {}).duplicate(true)
	if investigator.get("skills_ext") is Dictionary:
		for sk: Variant in investigator["skills_ext"]:
			var sks := str(sk)
			var val := int(investigator["skills_ext"][sk])
			if val > int(merged_skills.get(sks, 0)):
				merged_skills[sks] = clampi(val, 0, 99)
	for sk: Variant in grown_skills:
		var sks := str(sk)
		var gval := int(grown_skills[sk])
		if gval > int(merged_skills.get(sks, 0)):
			merged_skills[sks] = clampi(gval, 0, 99)
	entry["skills_ext"] = merged_skills

	if investigator.has("san"):
		entry["san"] = clampi(int(investigator["san"]), 15, 99)
	if investigator.has("hp"):
		entry["hp"] = maxi(1, int(investigator["hp"]))
	if not str(investigator.get("portrait", "")).is_empty():
		entry["portrait"] = str(investigator["portrait"])

	var cleared: Array = entry.get("cases_cleared", [])
	if not case_id.strip_edges().is_empty() and not cleared.has(case_id.strip_edges()):
		cleared.append(case_id.strip_edges())
		record_case_clear(case_id)
	entry["cases_cleared"] = cleared

	var scars: Array = entry.get("scars", [])
	if not scar_note.strip_edges().is_empty() and not scars.has(scar_note.strip_edges()):
		scars.append(scar_note.strip_edges())
	entry["scars"] = scars

	var medals: Array = entry.get("medals", [])
	if not medal_title.strip_edges().is_empty() and not medals.has(medal_title.strip_edges()):
		medals.append(medal_title.strip_edges())
	entry["medals"] = medals

	entry["updated_at"] = Time.get_datetime_string_from_system(true)
	if existing_idx >= 0:
		veterans[existing_idx] = entry
	else:
		veterans.append(entry)
	_data["veterans"] = veterans
	return entry.duplicate(true)


func list_veterans() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var veterans: Array = _data.get("veterans", [])
	for v: Variant in veterans:
		if v is Dictionary:
			result.append((v as Dictionary).duplicate(true))
	return result


func summary() -> Dictionary:
	return {
		"monsters_unlocked": (_data["encountered_monsters"] as Dictionary).size(),
		"veterans_count": (_data["veterans"] as Array).size(),
		"evidence_unlocked": (_data["unlocked_evidence"] as Array).size(),
		"cgs_unlocked": (_data["unlocked_cgs"] as Array).size(),
		"cases_cleared": (_data["cases_cleared"] as Array).size(),
	}
