extends SceneTree

const Illustration = preload("res://scripts/custom_illustration.gd")
var failures: Array[String] = []


func expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var user_root := ProjectSettings.globalize_path("user://").replace("\\", "/").to_lower()
	if not user_root.contains("/illustration-test-profile/") and not user_root.contains("/appdata-custom_illustration/"):
		printerr("Use an isolated APPDATA profile for custom_illustration test; got ", user_root)
		quit(2)
		return
	var jpg_path := "user://illustration-test.jpg"
	var png_path := "user://illustration-test.png"
	var broken_path := "user://illustration-test-bad.jpg"
	var jpg := Image.create(1800, 900, false, Image.FORMAT_RGB8)
	jpg.fill(Color("164a56"))
	expect(jpg.save_jpg(jpg_path) == OK, "Save test jpg")
	var png := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	png.fill(Color(1, 0, 0, 0))
	png.set_pixel(20, 20, Color(0, 1, 0, 1))
	expect(png.save_png(png_path) == OK, "Save test png")
	var bad := FileAccess.open(broken_path, FileAccess.WRITE)
	bad.store_buffer(PackedByteArray([0, 1, 2, 3]))
	bad.close()
	var id := "test/story"
	expect(Illustration.install(id, jpg_path).ok, "Install valid jpg")
	expect(Illustration.exists(id), "Installed illustration exists")
	var first := Illustration.texture(id)
	expect(first != null and first.get_width() == 1280 and first.get_height() == 640, "JPG scales to 1280x640")
	var old_pixel := first.get_image().get_pixel(10, 10)
	expect(Illustration.install(id, broken_path).ok == false, "Corrupt jpg rejected")
	expect(Illustration.texture(id) != null, "Previous illustration retained on failure")
	var png_result := Illustration.install(id, png_path)
	expect(png_result.ok, "Install valid png: " + str(png_result))
	var second := Illustration.texture(id)
	expect(second != null and second.get_image().get_pixel(0, 0).r > 0.75, "PNG replaces illustration")
	expect(Illustration.remove(id) == OK, "Remove illustration")
	expect(not Illustration.exists(id) and Illustration.texture(id) == null, "Removed illustration clears state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(jpg_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(png_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(broken_path))
	if failures.is_empty():
		print("custom illustration checks passed; source JPEG pixel retained: ", old_pixel)
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: ", f)
		quit(1)
