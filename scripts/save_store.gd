class_name SaveStore
extends RefCounted

const SLOT := "user://investigation.save"
const BACKUP := "user://investigation.save.bak"
const PENDING := "user://investigation.save.tmp"
const VERSION := 1
const MAX_SAVE_BYTES := 32 * 1024 * 1024
const DIGEST_BYTES := 32


static func write_slot(story: Dictionary, snapshot: Dictionary) -> Error:
	var payload := var_to_bytes({"version": VERSION, "story": story, "snapshot": snapshot})
	if payload.size() > MAX_SAVE_BYTES:
		return ERR_OUT_OF_MEMORY
	var file := FileAccess.open(PENDING, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(_digest(payload))
	file.store_buffer(payload)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return write_error

	var current_path := ProjectSettings.globalize_path(SLOT)
	var backup_path := ProjectSettings.globalize_path(BACKUP)
	var pending_path := ProjectSettings.globalize_path(PENDING)
	if not _read(SLOT).is_empty():
		var rotate_error := DirAccess.rename_absolute(current_path, backup_path)
		if rotate_error != OK:
			return rotate_error
	return DirAccess.rename_absolute(pending_path, current_path)


static func read_slot() -> Dictionary:
	var data := _read(SLOT)
	if data.is_empty():
		return _read(BACKUP)
	return data


static func exists() -> bool:
	return not read_slot().is_empty()


static func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var size := file.get_length()
	if size < DIGEST_BYTES + 4 or size > MAX_SAVE_BYTES + DIGEST_BYTES:
		return {}
	var expected_digest := file.get_buffer(DIGEST_BYTES)
	var payload := file.get_buffer(size - DIGEST_BYTES)
	if _digest(payload) != expected_digest:
		return {}
	var data: Variant = bytes_to_var(payload)
	if not data is Dictionary or data.get("version") != VERSION:
		return {}
	if not data.get("story") is Dictionary or not data.get("snapshot") is Dictionary:
		return {}
	return data


static func _digest(payload: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(payload)
	return context.finish()
