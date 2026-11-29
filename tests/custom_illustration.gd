extends SceneTree

const Illustration = preload("res://scripts/custom_illustration.gd")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var jpg_path := "user://illustration-test.jpg"
	var png_path := "user://illustration-test.png"
	var broken_path := "user://illustration-test-bad.jpg"
	var jpg := Image.create(1800, 900, false, Image.FORMAT_RGB8)
	jpg.fill(Color("164a56"))
	assert(jpg.save_jpg(jpg_path) == OK)
	var png := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	png.fill(Color(1, 0, 0, 0))
	png.set_pixel(20, 20, Color(0, 1, 0, 1))
	assert(png.save_png(png_path) == OK)
	var bad := FileAccess.open(broken_path, FileAccess.WRITE)
	bad.store_buffer(PackedByteArray([0, 1, 2, 3]))
	bad.close()
	var id := "test/story"
	assert(Illustration.install(id, jpg_path).ok)
	assert(Illustration.exists(id))
	var first := Illustration.texture(id)
	assert(first != null and first.get_width() == 1280 and first.get_height() == 640)
	var old_pixel := first.get_image().get_pixel(10, 10)
	assert(Illustration.install(id, broken_path).ok == false)
	assert(Illustration.texture(id) != null)
	var png_result := Illustration.install(id, png_path)
	assert(png_result.ok, str(png_result))
	var second := Illustration.texture(id)
	assert(second != null and second.get_image().get_pixel(0, 0).r > 0.75)
	assert(Illustration.remove(id) == OK)
	assert(not Illustration.exists(id) and Illustration.texture(id) == null)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(jpg_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(png_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(broken_path))
	print("custom illustration checks passed; source JPEG pixel retained: ", old_pixel)
	quit(0)
