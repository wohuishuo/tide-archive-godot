class_name StorySession
extends RefCounted

const SKILL_NAMES := {
	"observe": "观察",
	"reason": "推理",
	"resolve": "意志",
	"fight": "斗殴",
	"agility": "敏捷",
}

const BASE_HP := 10
const BASE_FIGHT := 35
const BASE_AGILITY := 50
const SNAPSHOT_VERSION := 1
const DIFFICULTY_DIVISORS := {"regular": 1.0, "hard": 2.0, "extreme": 5.0}

var story: Dictionary = {}
var investigator: Dictionary = {}
var sanity: int = 100
var scene_sanity_loss: int = 0
var max_hp: int = BASE_HP
var hp: int = BASE_HP
var equipment_id := ""
var last_wound: Dictionary = {}
var clues: Array = []
var history: Array = []
var last_result: Dictionary = {}
var active_event: Dictionary = {}
var encounters: Array[Dictionary] = []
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


func start(new_story: Dictionary, new_investigator: Dictionary, seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
		seed_value = _rng.seed
	_start_seeded(new_story, new_investigator, seed_value)


func current() -> Dictionary:
	return _scenes.get(scene_id, {})


func available(choice: Dictionary) -> bool:
	return lock_reasons(choice).is_empty()


func lock_reasons(choice: Dictionary) -> PackedStringArray:
	var reasons := PackedStringArray()
	if sanity < int(choice.get("min_sanity", 0)):
		reasons.append("理智不足：需要 %d" % int(choice.min_sanity))
	if hp < int(choice.get("min_hp", 0)):
		reasons.append("生命值不足：需要 %d" % int(choice.min_hp))
	var required_gear: String = choice.get("requires_gear", "")
	if not required_gear.is_empty() and equipment_id != required_gear:
		reasons.append("需要装备：%s" % _equipment.get(required_gear, {}).get("name", required_gear))
	if choice.get("treat", false) and not can_treat():
		reasons.append("需要受伤并携带治疗装备")
	for clue in missing_clues(choice):
		reasons.append("缺少线索：%s" % clue)
	var finish := elapsed_minutes + int(choice.get("minutes", 0))
	if story.has("time_limit") and finish > int(story.time_limit):
		reasons.append("时间不足：限时 %d 分钟" % int(story.time_limit))
	if choice.has("max_elapsed") and finish > int(choice.max_elapsed):
		reasons.append("已错过时机：须在 %d 分钟内完成" % int(choice.max_elapsed))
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
			if _pack.has(item_id):
				reasons.append("已携带：%s" % _equipment.get(item_id, {}).get("name", item_id))
			if _take_used(choice):
				reasons.append("此处物品已取走")
			if _pack.size() >= int(story.pack_slots):
				reasons.append("背包已满：最多 %d 件（含手持装备）" % int(story.pack_slots))
		if choice.has("wear"):
			if not _pack.has(choice.wear):
				reasons.append("背包中没有这件装备")
			elif equipment_id == choice.wear:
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


func choose(index: int) -> bool:
	if not current().get("ending", "").is_empty():
		return false
	var choices: Array = current().get("choices", [])
	if index < 0 or index >= choices.size():
		return false
	var choice: Dictionary = choices[index]
	if not available(choice):
		return false

	var destination: String = choice["to"]
	var check: Dictionary = choice.get("check", {})
	if not _scenes.has(destination) or (not check.is_empty() and not _scenes.has(check["fail"])):
		return false

	last_result = {}
	var record := {
		"scene_id": scene_id,
		"title": current().get("title", ""),
		"choice": choice["label"],
		"index": index,
	}
	if not check.is_empty():
		last_result = _roll(check)
		record["roll"] = last_result.duplicate()
		if not last_result["success"]:
			destination = check["fail"]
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
			equipment_id = choice.wear
			record["equipment"] = equipment().get("name", "空手")
		if choice.get("stow", false):
			record["stowed"] = equipment_id
			equipment_id = ""
	if choice.has("equip"):
		equipment_id = choice["equip"]
		record["equipment"] = equipment().get("name", "空手")
	if choice.get("treat", false):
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
	elapsed_minutes += int(choice.get("minutes", 0))
	if choice.has("minutes"):
		record["minutes"] = int(choice.minutes)
		record["elapsed_minutes"] = elapsed_minutes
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
	if choice.has("deduce"):
		var info := deduction_info(choice)
		deductions.append(info.id)
		_collect(info.clue)
		record["deduction"] = info.duplicate(true)
	_enter(destination)
	if not last_wound.is_empty():
		record["damage"] = last_wound.duplicate()
	history.append(record)
	return true


func serialize() -> Dictionary:
	var choices: Array[int] = []
	for record in history:
		choices.append(record["index"])
	return {
		"version": SNAPSHOT_VERSION,
		"story_id": story.get("id", ""),
		"scene_id": scene_id,
		"investigator": investigator.duplicate(true),
		# A string also preserves all 64 bits when a snapshot is encoded as JSON.
		"seed": str(_rng.seed),
		"choices": choices,
	}


func restore(saved_story: Dictionary, snapshot: Dictionary) -> bool:
	if snapshot.get("version") != SNAPSHOT_VERSION:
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
	for index: Variant in choices:
		if not index is int and not (index is float and index == floorf(index)):
			return false
		if not restored.choose(int(index)):
			return false
	if restored.scene_id != snapshot.get("scene_id"):
		return false

	story = restored.story
	investigator = restored.investigator
	sanity = restored.sanity
	scene_sanity_loss = restored.scene_sanity_loss
	max_hp = restored.max_hp
	hp = restored.hp
	equipment_id = restored.equipment_id
	last_wound = restored.last_wound
	clues = restored.clues
	history = restored.history
	last_result = restored.last_result
	active_event = restored.active_event
	encounters = restored.encounters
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
	return true


func _start_seeded(new_story: Dictionary, new_investigator: Dictionary, seed_value: int) -> void:
	story = new_story
	investigator = new_investigator.duplicate(true)
	sanity = int(story.get("starting_sanity", 100))
	scene_sanity_loss = 0
	max_hp = int(investigator.get("hp", BASE_HP))
	hp = max_hp
	equipment_id = ""
	last_wound = {}
	clues.clear()
	history.clear()
	last_result = {}
	active_event = {}
	encounters.clear()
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
	for item: Dictionary in story.get("equipment", []):
		_equipment[item["id"]] = item
	for scene: Dictionary in story.get("scenes", []):
		_scenes[scene["id"]] = scene
	_enter(story.get("entry", ""))


func _enter(destination: String) -> void:
	scene_id = destination
	active_event = {}
	scene_sanity_loss = 0
	last_wound = {}
	var scene := current()
	_collect(scene.get("clue", ""))
	var first_visit := not _visited.has(scene_id)
	if first_visit and scene.has("sanity_loss"):
		var bounds: Array = scene["sanity_loss"]
		scene_sanity_loss = mini(sanity, _rng.randi_range(int(bounds[0]), int(bounds[1])))
		sanity -= scene_sanity_loss
	if first_visit and scene.has("damage"):
		var bounds: Array = scene["damage"]
		var damage := _rng.randi_range(int(bounds[0]), int(bounds[1]))
		var blocked := mini(damage, int(equipment().get("guard", 0)))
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
	sanity = clampi(sanity + int(active_event.get("sanity", 0)), 0, 100)
	active_event["sanity_applied"] = sanity - previous_sanity
	_collect(active_event.get("clue", ""))
	encounters.append({"scene": scene["title"], "event": active_event})


func _collect(clue: String) -> void:
	if not clue.is_empty() and not clues.has(clue):
		clues.append(clue)


func _roll(check: Dictionary) -> Dictionary:
	var threshold := check_threshold(check)
	var first := _rng.randi_range(1, 100)
	var candidates: Array[int] = [first]
	var dice := int(check.get("dice", 0))
	for index in absi(dice):
		var extra := _rng.randi_range(0, 9) * 10 + first % 10
		candidates.append(100 if extra == 0 else extra)
	var roll: int = candidates.max() if dice < 0 else candidates.min()
	return {
		"skill": check["skill"],
		"roll": roll,
		"dc": int(check.get("dc", 50)),
		"threshold": threshold,
		"success": roll <= threshold,
		"candidates": candidates,
	}


func check_threshold(check: Dictionary) -> int:
	if check["skill"] == "sanity":
		return sanity
	var skills: Dictionary = investigator.get("skills", {})
	var skill_id: String = check["skill"]
	var skill := int(skills.get(skill_id, BASE_FIGHT if skill_id == "fight" else 50))
	if skill_id in ["fight", "agility"]:
		if hp == 0:
			return 0
		var bonus := int(equipment().get("fight_bonus", 0)) if skill_id == "fight" else 0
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
	return true
