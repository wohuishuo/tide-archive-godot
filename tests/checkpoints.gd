extends SceneTree

const Store = preload("res://scripts/save_store.gd")
var failures: Array[String] = []
var checks := 0


func expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)


func path_for(slot: int) -> String:
	return Store.SLOT if slot == 0 else "user://investigation.slot%d.save" % slot


func clean() -> void:
	for slot in range(4):
		for suffix in ["", ".bak", ".tmp"]:
			var path := ProjectSettings.globalize_path(path_for(slot) + suffix)
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)


func manifest() -> Dictionary:
	var result := {}
	for filename in DirAccess.get_files_at("user://"):
		result[filename] = FileAccess.get_file_as_bytes("user://" + filename)
	return result


func _initialize() -> void:
	# Refuse to modify a real player profile even if invoked without the documented APPDATA.
	if not ProjectSettings.globalize_path("user://").replace("\\", "/").contains("/checkpoint-test-profile/"):
		printerr("Run with APPDATA pointing to .work/checkpoint-test-profile.")
		quit(2)
		return
	clean()
	var story := {"id": "checkpoint", "title": "调查", "scenes": [{"id": "desk", "title": "案头"}]}
	var snapshot := {"scene_id": "desk", "investigator": {"name": "调查员"}, "choices": [0, 1]}
	for slot in range(4):
		expect(not Store.exists(slot) and Store.read_summary(slot).is_empty(), "new slot empty %d" % slot)
		var specific := snapshot.duplicate(true)
		specific["marker"] = slot
		expect(Store.write_slot(story, specific, slot) == OK, "write slot %d" % slot)
	for slot in range(4):
		expect(Store.read_slot(slot).snapshot.marker == slot, "independent slot %d" % slot)
		expect(Store.read_summary(slot) == {"story_title": "调查", "investigator_name": "调查员", "scene_title": "案头", "action_count": 2}, "summary slot %d" % slot)
		var next := snapshot.duplicate(true)
		next["marker"] = slot + 10
		expect(Store.write_slot(story, next, slot) == OK, "overwrite slot %d" % slot)
		expect(Store.read_slot(slot).snapshot.marker == slot + 10, "updated primary slot %d" % slot)
		var corrupt := FileAccess.open(path_for(slot), FileAccess.WRITE)
		corrupt.store_string("corrupted")
		corrupt.close()
		expect(Store.exists(slot) and Store.read_slot(slot).snapshot.marker == slot, "corrupt primary falls back %d" % slot)
		expect(Store.write_slot(story, next, slot) == OK and Store.read_slot(slot).snapshot.marker == slot + 10, "recover overwrite preserves backup %d" % slot)
		var third := next.duplicate(true)
		third.marker = slot + 20
		expect(Store.write_slot(story, third, slot) == OK, "rotate existing backup %d" % slot)
	# Default arguments retain the autosave path and exact binary envelope.
	var current := Store.read_slot()
	var payload := var_to_bytes({"version": Store.VERSION, "story": current.story, "snapshot": current.snapshot})
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(payload)
	var expected := digest.finish()
	expected.append_array(payload)
	expect(FileAccess.get_file_as_bytes(Store.SLOT) == expected, "legacy autosave bytes unchanged")
	expect(Store.exists() and current.snapshot.marker == 20, "legacy default calls")
	var before := manifest()
	for invalid in [-1, 4, 2147483647]:
		expect(Store.write_slot(story, snapshot, invalid) == ERR_INVALID_PARAMETER, "invalid slot write rejected")
		expect(Store.read_slot(invalid).is_empty() and Store.read_summary(invalid).is_empty() and not Store.exists(invalid), "invalid slot read rejected")
	expect(before == manifest(), "invalid slots touch no files")
	# A directory blocking the pending filename must leave the current save untouched.
	var pending := ProjectSettings.globalize_path(path_for(2) + ".tmp")
	expect(DirAccess.make_dir_absolute(pending) == OK, "create blocked pending path")
	var previous := FileAccess.get_file_as_bytes(path_for(2))
	expect(Store.write_slot(story, snapshot, 2) != OK, "invalid pending path write rejected")
	expect(FileAccess.get_file_as_bytes(path_for(2)) == previous, "failed write preserves primary")
	DirAccess.remove_absolute(pending)
	for filename in DirAccess.get_files_at("user://"):
		if filename.begins_with("investigation"):
			expect(not filename.ends_with(".tmp"), "successful writes leave no pending file")
	clean()
	for failure in failures:
		printerr("FAIL: ", failure)
	print("Checkpoints: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
