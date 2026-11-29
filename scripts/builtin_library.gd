extends RefCounted

const DOCUMENTS := [
	{"title": "第七版守秘人规则书", "path": "res://references/克苏鲁的呼唤第七版守秘人规则书 Version2002.pdf"},
	{"title": "他们张开嘴巴 · 绿房子", "path": "res://references/他们张开嘴巴-绿房子.pdf"},
]
const CHARACTER_SHEETS := [
	{"title": "COC7 人物卡 · 默认", "path": "res://references/COC7.xlsx", "name": "顾青"},
	{"title": "七版半自动人物卡", "path": "res://references/COC七版半自动人物卡v1.8.7(1).xlsx", "name": "沈宁"},
]

const PREVIEW := "user://reference_preview.pdf"
const PREVIEW_PENDING := "user://reference_preview.tmp"
const COPY_BUFFER := 256 * 1024


static func copy_document(source: String, destination: String) -> Error:
	var input := FileAccess.open(source, FileAccess.READ)
	if input == null:
		return FileAccess.get_open_error()
	if ProjectSettings.globalize_path(source).simplify_path() == ProjectSettings.globalize_path(destination).simplify_path():
		return OK
	var output := FileAccess.open(destination, FileAccess.WRITE)
	if output == null:
		return FileAccess.get_open_error()
	var remaining := input.get_length()
	while remaining > 0:
		var length := mini(remaining, COPY_BUFFER)
		var chunk := input.get_buffer(length)
		if chunk.size() != length:
			return ERR_FILE_CANT_READ
		if not output.store_buffer(chunk):
			return ERR_FILE_CANT_WRITE
		remaining -= length
	output.flush()
	return output.get_error()


static func prepare_preview(source: String) -> String:
	var status := copy_document(source, PREVIEW_PENDING)
	var pending := ProjectSettings.globalize_path(PREVIEW_PENDING)
	var destination := ProjectSettings.globalize_path(PREVIEW)
	if status == OK:
		status = DirAccess.rename_absolute(pending, destination)
	if status != OK:
		DirAccess.remove_absolute(pending)
		return ""
	return destination
