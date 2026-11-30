class_name SaveStore
extends RefCounted

const SLOT := "user://investigation.save"
const BACKUP := "user://investigation.save.bak"
const PENDING := "user://investigation.save.tmp"
const VERSION := 1
const MAX_SAVE_BYTES := 32 * 1024 * 1024
const DIGEST_BYTES := 32
const THUMB_WIDTH := 200
const THUMB_HEIGHT := 120
# Four bounded fingerprints of payloads whose v1 envelope shape is known valid.
# Every use still reads and hashes the actual file; timestamps are never trusted.
static var _valid_fingerprints: Dictionary = {}


static func write_slot(story: Dictionary, snapshot: Dictionary, slot: int = 0) -> Error:
	if not _valid_slot(slot):
		return ERR_INVALID_PARAMETER
	var primary := _slot_path(slot)
	var backup := primary + ".bak"
	var pending := primary + ".tmp"
	var payload := var_to_bytes({"version": VERSION, "story": story, "snapshot": snapshot})
	if payload.size() > MAX_SAVE_BYTES:
		return ERR_OUT_OF_MEMORY
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var expected_digest := _digest(payload)
	file.store_buffer(expected_digest)
	file.store_buffer(payload)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return write_error

	# Compare exact bytes from disk with the just-encoded envelope. Decoding this
	# known payload again adds no integrity guarantee and is costly for novels.
	if not _verify_pending(pending, expected_digest, payload):
		return ERR_FILE_CORRUPT
	var current_path := ProjectSettings.globalize_path(primary)
	var backup_path := ProjectSettings.globalize_path(backup)
	var pending_path := ProjectSettings.globalize_path(pending)
	if _valid_primary(primary):
		var rotate_error := DirAccess.rename_absolute(current_path, backup_path)
		if rotate_error != OK:
			return rotate_error
	var commit_error := DirAccess.rename_absolute(pending_path, current_path)
	if commit_error == OK:
		_valid_fingerprints[primary] = expected_digest
	return commit_error


static func write_slot_extras(slot: int, thumbnail: Image, meta: Dictionary = {}) -> void:
	if not _valid_slot(slot):
		return
	if thumbnail != null and not thumbnail.is_empty():
		var img := thumbnail.duplicate() as Image
		if img.get_width() != THUMB_WIDTH or img.get_height() != THUMB_HEIGHT:
			img.resize(THUMB_WIDTH, THUMB_HEIGHT, Image.INTERPOLATE_BILINEAR)
		var png_bytes := img.save_png_to_buffer()
		if not png_bytes.is_empty():
			var tp := _thumb_path(slot)
			var f := FileAccess.open(tp, FileAccess.WRITE)
			if f != null:
				f.store_buffer(png_bytes)
				f.flush()
				f.close()
	var info := meta.duplicate(true)
	if not info.has("saved_at"):
		info["saved_at"] = Time.get_datetime_string_from_system(false, true).replace("T", " ").left(16)
	var mf := FileAccess.open(_meta_path(slot), FileAccess.WRITE)
	if mf != null:
		mf.store_string(JSON.stringify(info))
		mf.flush()
		mf.close()


static func read_thumbnail(slot: int) -> Texture2D:
	if not _valid_slot(slot):
		return null
	var path := _thumb_path(slot)
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


static func read_slot_detail(slot: int = 0) -> Dictionary:
	var summary := read_summary(slot)
	if summary.is_empty():
		return {}
	var detail := summary.duplicate(true)
	var mpath := _meta_path(slot)
	if FileAccess.file_exists(mpath):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(mpath))
		if parsed is Dictionary:
			for k: Variant in (parsed as Dictionary):
				detail[k] = (parsed as Dictionary)[k]
	return detail


static func read_slot(slot: int = 0) -> Dictionary:
	if not _valid_slot(slot):
		return {}
	var primary := _slot_path(slot)
	var data := _read(primary)
	if data.is_empty():
		return _read(primary + ".bak")
	return data


static func exists(slot: int = 0) -> bool:
	return not read_slot(slot).is_empty()


static func read_summary(slot: int = 0) -> Dictionary:
	var data := read_slot(slot)
	if data.is_empty():
		return {}
	var snapshot: Dictionary = data.snapshot
	var story: Dictionary = data.story
	var scene_title := ""
	var scenes: Variant = story.get("scenes", [])
	if scenes is Array:
		for scene: Variant in scenes:
			if scene is Dictionary and scene.get("id") == snapshot.get("scene_id"):
				scene_title = str(scene.get("title", ""))
				break
	var investigator: Variant = snapshot.get("investigator", {})
	var choices: Variant = snapshot.get("choices", [])
	return {
		"story_title": str(story.get("title", "")),
		"investigator_name": str(investigator.get("name", "")) if investigator is Dictionary else "",
		"scene_title": scene_title,
		"action_count": choices.size() if choices is Array else 0,
	}


static func _valid_slot(slot: int) -> bool:
	return slot >= 0 and slot <= 3


static func _slot_path(slot: int) -> String:
	return SLOT if slot == 0 else "user://investigation.slot%d.save" % slot


static func _thumb_path(slot: int) -> String:
	return "user://save_thumb_slot%d.png" % slot


static func _meta_path(slot: int) -> String:
	return "user://save_meta_slot%d.json" % slot


static func _verify_pending(path: String, expected_digest: PackedByteArray, payload: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() != DIGEST_BYTES + payload.size():
		return false
	if file.get_buffer(DIGEST_BYTES) != expected_digest:
		return false
	# PackedByteArray equality compares every byte, including a truncated read.
	return file.get_buffer(payload.size()) == payload


static func _verified_payload(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var size := file.get_length()
	if size < DIGEST_BYTES + 4 or size > MAX_SAVE_BYTES + DIGEST_BYTES:
		return {}
	var expected_digest := file.get_buffer(DIGEST_BYTES)
	var payload := file.get_buffer(size - DIGEST_BYTES)
	if payload.size() != size - DIGEST_BYTES or _digest(payload) != expected_digest:
		return {}
	return {"digest": expected_digest, "payload": payload}


static func _decode_payload(payload: PackedByteArray) -> Dictionary:
	var data: Variant = bytes_to_var(payload)
	if not data is Dictionary:
		return {}
	var version: Variant = data.get("version")
	if not (version is int or version is float) or version != VERSION:
		return {}
	if not data.get("story") is Dictionary or not data.get("snapshot") is Dictionary:
		return {}
	return data


static func _valid_primary(path: String) -> bool:
	var envelope := _verified_payload(path)
	if envelope.is_empty():
		return false
	if _valid_fingerprints.get(path, PackedByteArray()) == envelope.digest:
		return true
	# External or unfamiliar content must pass the original shape validation.
	if _decode_payload(envelope.payload).is_empty():
		return false
	_valid_fingerprints[path] = envelope.digest
	return true


static func _read(path: String) -> Dictionary:
	var envelope := _verified_payload(path)
	return {} if envelope.is_empty() else _decode_payload(envelope.payload)


static func _digest(payload: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(payload)
	return context.finish()
