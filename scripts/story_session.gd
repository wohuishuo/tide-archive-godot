class_name StorySession
extends RefCounted

const SKILL_NAMES := {
	"observe": "观察",
	"reason": "推理",
	"resolve": "意志",
}

const SNAPSHOT_VERSION := 1

var story: Dictionary = {}
var investigator: Dictionary = {}
var sanity: int = 100
var clues: Array = []
var history: Array = []
var last_result: Dictionary = {}
var active_event: Dictionary = {}
var scene_id: String = ""

var _rng := RandomNumberGenerator.new()
var _scenes: Dictionary = {}
var _visited: Dictionary = {}
var _remaining_events: Array = []


func start(new_story: Dictionary, new_investigator: Dictionary, seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
		seed_value = _rng.seed
	_start_seeded(new_story, new_investigator, seed_value)


func current() -> Dictionary:
	return _scenes.get(scene_id, {})


func available(choice: Dictionary) -> bool:
	var required_clue: String = choice.get("requires", "")
	return required_clue.is_empty() or clues.has(required_clue)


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
	history.append(record)
	_enter(destination)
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
	clues = restored.clues
	history = restored.history
	last_result = restored.last_result
	active_event = restored.active_event
	scene_id = restored.scene_id
	_rng = restored._rng
	_scenes = restored._scenes
	_visited = restored._visited
	_remaining_events = restored._remaining_events
	return true


func _start_seeded(new_story: Dictionary, new_investigator: Dictionary, seed_value: int) -> void:
	story = new_story
	investigator = new_investigator.duplicate(true)
	sanity = 100
	clues.clear()
	history.clear()
	last_result = {}
	active_event = {}
	scene_id = ""
	_rng.seed = seed_value
	_scenes.clear()
	_visited.clear()
	_remaining_events = story.get("events", []).duplicate()
	for scene: Dictionary in story.get("scenes", []):
		_scenes[scene["id"]] = scene
	_enter(story.get("entry", ""))


func _enter(destination: String) -> void:
	scene_id = destination
	active_event = {}
	var scene := current()
	_collect(scene.get("clue", ""))
	if scene.get("event", false) and not _visited.has(scene_id) and not _remaining_events.is_empty():
		var event_index := _rng.randi_range(0, _remaining_events.size() - 1)
		active_event = _remaining_events.pop_at(event_index).duplicate()
		var previous_sanity := sanity
		sanity = clampi(sanity + int(active_event.get("sanity", 0)), 0, 100)
		active_event["sanity_applied"] = sanity - previous_sanity
		_collect(active_event.get("clue", ""))
	_visited[scene_id] = true


func _collect(clue: String) -> void:
	if not clue.is_empty() and not clues.has(clue):
		clues.append(clue)


func _roll(check: Dictionary) -> Dictionary:
	var skill: String = check["skill"]
	var skills: Dictionary = investigator.get("skills", {})
	var difficulty := int(check["dc"])
	# Difficulty 50 leaves the investigator's base percentile chance unchanged.
	var threshold := clampi(int(skills.get(skill, 50)) + 50 - difficulty, 5, 95)
	var roll := _rng.randi_range(1, 100)
	return {
		"skill": skill,
		"roll": roll,
		"dc": difficulty,
		"threshold": threshold,
		"success": roll <= threshold,
	}


func _valid_investigator(value: Variant) -> bool:
	if not value is Dictionary or not value.get("name") is String or value["name"].strip_edges().is_empty():
		return false
	if not value.get("role", "") is String or not value.get("bio", "") is String:
		return false
	var skills: Variant = value.get("skills", {})
	if not skills is Dictionary:
		return false
	for skill: String in SKILL_NAMES:
		var score: Variant = skills.get(skill, 50)
		if not (score is int or score is float) or score < 1 or score > 99 or score != floorf(score):
			return false
	return true
