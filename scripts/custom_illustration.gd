extends RefCounted
## Offline, bounded import of user supplied story illustrations.

const MAX_BYTES := 12 * 1024 * 1024
const MAX_PIXELS := 20_000_000
const MAX_EDGE := 1280
const MAX_OUTPUT_BYTES := 1024 * 1024
const STORE := "user://illustrations"
const BACKGROUND := Color("d8d5cc")
const TEX_CACHE_LIMIT := 12
const META_CACHE_LIMIT := 64

static var _tex_cache: Dictionary = {}
static var _tex_lru: Array[String] = []
static var _path_cache: Dictionary = {}
static var _exists_cache: Dictionary = {}


static func install(story_id: String, source: String) -> Dictionary:
	if story_id.strip_edges().is_empty():
		return _error("无法为这篇故事保存图片。")
	var file := FileAccess.open(source, FileAccess.READ)
	if file == null:
		return _error("无法读取图片，请检查文件权限。")
	var length := file.get_length()
	if length <= 0 or length > MAX_BYTES:
		return _error("图片文件需小于 12 MiB。")
	var bytes := file.get_buffer(length)
	file.close()
	if bytes.size() != length:
		return _error("图片未能完整读取，请重试。")
	var dimensions := _dimensions(bytes)
	if dimensions == Vector2i.ZERO:
		return _error("请选择有效的 JPEG 或 PNG 图片。")
	if dimensions.x <= 0 or dimensions.y <= 0 or dimensions.x * dimensions.y > MAX_PIXELS:
		return _error("图片尺寸过大，请选择不超过 2000 万像素的图片。")
	var image := Image.new()
	var err := image.load_jpg_from_buffer(bytes) if bytes[0] == 0xff else image.load_png_from_buffer(bytes)
	if err != OK or image.is_empty() or image.get_width() != dimensions.x or image.get_height() != dimensions.y:
		return _error("图片数据无效或已损坏。")
	if image.get_format() == Image.FORMAT_RGBA8 or image.detect_alpha():
		image.convert(Image.FORMAT_RGBA8)
		var flat := Image.create(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
		flat.fill(BACKGROUND)
		flat.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
		image = flat
	var scale := minf(1.0, float(MAX_EDGE) / maxf(image.get_width(), image.get_height()))
	if scale < 1.0:
		image.resize(maxi(1, roundi(image.get_width() * scale)), maxi(1, roundi(image.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
	var encoded := image.save_jpg_to_buffer(0.86)
	if encoded.size() > MAX_OUTPUT_BYTES:
		encoded = image.save_jpg_to_buffer(0.72)
	if encoded.size() > MAX_OUTPUT_BYTES:
		return _error("压缩后的图片仍过大，请选择更简单的图片。")
	var dir_err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STORE))
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		return _error("无法保存图片，请检查设备存储空间。")
	var target := _path(story_id)
	var temp := target + ".tmp"
	var out := FileAccess.open(temp, FileAccess.WRITE)
	if out == null:
		return _error("无法保存图片，请检查设备存储空间。")
	out.store_buffer(encoded)
	out.flush()
	var write_err := out.get_error()
	out.close()
	if write_err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return _error("图片保存失败，请重试。")
	var replace_err := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(target))
	if replace_err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return _error("图片替换失败，请重试。")
	_evict_path(target)
	_exists_cache[target] = true
	return {"ok": true}


static func texture(story_id: String) -> Texture2D:
	var path := _path(story_id)
	if _tex_cache.has(path):
		_touch_lru(path)
		return _tex_cache[path] as Texture2D
	if _exists_cache.has(path) and not bool(_exists_cache[path]):
		return null
	if not FileAccess.file_exists(path):
		_remember_exists(path, false)
		return null
	_remember_exists(path, true)
	var image := Image.new()
	if image.load(path) != OK:
		return null
	if not image.is_compressed() and not image.has_mipmaps() and image.get_width() >= 4 and image.get_height() >= 4:
		image.generate_mipmaps()
	var tex := ImageTexture.create_from_image(image)
	_put_tex_lru(path, tex)
	return tex


static func exists(story_id: String) -> bool:
	var path := _path(story_id)
	if _exists_cache.has(path):
		return bool(_exists_cache[path])
	var found := FileAccess.file_exists(path)
	_remember_exists(path, found)
	return found


static func remove(story_id: String) -> Error:
	var path := _path(story_id)
	_evict_path(path)
	_remember_exists(path, false)
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func clear_cache() -> void:
	_tex_cache.clear()
	_tex_lru.clear()
	_path_cache.clear()
	_exists_cache.clear()


static func _touch_lru(path: String) -> void:
	var idx := _tex_lru.find(path)
	if idx >= 0 and idx != _tex_lru.size() - 1:
		_tex_lru.remove_at(idx)
		_tex_lru.append(path)


static func _put_tex_lru(path: String, tex: ImageTexture) -> void:
	if _tex_cache.has(path):
		_tex_cache[path] = tex
		_touch_lru(path)
		return
	while _tex_lru.size() >= TEX_CACHE_LIMIT:
		var oldest := _tex_lru[0]
		_tex_lru.remove_at(0)
		_tex_cache.erase(oldest)
	_tex_cache[path] = tex
	_tex_lru.append(path)


static func _evict_path(path: String) -> void:
	_tex_cache.erase(path)
	var idx := _tex_lru.find(path)
	if idx >= 0:
		_tex_lru.remove_at(idx)


static func _remember_exists(path: String, present: bool) -> void:
	if _exists_cache.size() >= META_CACHE_LIMIT and not _exists_cache.has(path):
		_exists_cache.clear()
	_exists_cache[path] = present


static func _path(story_id: String) -> String:
	if _path_cache.has(story_id):
		return str(_path_cache[story_id])
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(story_id.to_utf8_buffer())
	var out := STORE.path_join(context.finish().hex_encode() + ".jpg")
	if _path_cache.size() >= META_CACHE_LIMIT:
		_path_cache.clear()
	_path_cache[story_id] = out
	return out


static func _dimensions(bytes: PackedByteArray) -> Vector2i:
	if bytes.size() >= 24 and bytes[0] == 0x89 and bytes[1] == 0x50 and bytes[2] == 0x4e and bytes[3] == 0x47:
		if bytes[12] != 0x49 or bytes[13] != 0x48 or bytes[14] != 0x44 or bytes[15] != 0x52:
			return Vector2i.ZERO
		return Vector2i(_be32(bytes, 16), _be32(bytes, 20))
	if bytes.size() < 4 or bytes[0] != 0xff or bytes[1] != 0xd8:
		return Vector2i.ZERO
	var i := 2
	while i + 4 <= bytes.size():
		if bytes[i] != 0xff:
			i += 1
			continue
		while i < bytes.size() and bytes[i] == 0xff:
			i += 1
		if i >= bytes.size():
			break
		var marker := bytes[i]
		i += 1
		if marker in [0xd8, 0xd9] or marker == 0x01 or marker in range(0xd0, 0xd8):
			continue
		if i + 2 > bytes.size():
			break
		var size := (int(bytes[i]) << 8) | int(bytes[i + 1])
		if size < 2 or i + size > bytes.size():
			break
		if marker in [0xc0, 0xc1, 0xc2, 0xc3, 0xc5, 0xc6, 0xc7, 0xc9, 0xca, 0xcb, 0xcd, 0xce, 0xcf]:
			if size < 7:
				return Vector2i.ZERO
			return Vector2i((int(bytes[i + 5]) << 8) | int(bytes[i + 6]), (int(bytes[i + 3]) << 8) | int(bytes[i + 4]))
		i += size
	return Vector2i.ZERO


static func _error(message: String) -> Dictionary:
	return {"ok": false, "error": message}


static func _be32(bytes: PackedByteArray, offset: int) -> int:
	return (int(bytes[offset]) << 24) | (int(bytes[offset + 1]) << 16) | (int(bytes[offset + 2]) << 8) | int(bytes[offset + 3])
