extends SceneTree
const Inspection = preload("res://scripts/scene_inspection.gd")
const Session = preload("res://scripts/story_session.gd")
const Importer = preload("res://scripts/story_import.gd")
var checks := 0
var failures: Array[String] = []

class MockUI extends Node:
	const INK = Color.WHITE
	const MUTED = Color.GRAY
	var _session = Session.new()
	var body: VBoxContainer
	var selected: Array[int] = []
	var texture: Texture2D
	func _init() -> void:
		var gradient := GradientTexture2D.new()
		gradient.width = 768
		gradient.height = 512
		texture = gradient
	func _texture(_id: String) -> Texture2D:
		return texture
	func _open_modal(_title: String, _subtitle: String) -> VBoxContainer:
		if is_instance_valid(body):
			remove_child(body)
			body.queue_free()
		body = VBoxContainer.new()
		add_child(body)
		body.size = Vector2(600, 600)
		return body
	func _wrap(text: String, _color: Color, _size: int = 18) -> Label:
		var label := Label.new()
		label.text = text
		return label
	func _button(text: String, callback: Callable, _mode: String = "secondary") -> Button:
		var button := Button.new()
		button.text = text
		button.pressed.connect(callback)
		button.custom_minimum_size.y = 48
		return button
	func _line() -> ColorRect:
		return ColorRect.new()
	func _choose_evidence(index: int) -> void:
		selected.append(index)
		_session.choose(index)

func expect(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures.append(description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var image_size := Vector2(768, 512)
	for box in [Vector2(600, 280), Vector2(300, 400), Vector2(1000, 800)]:
		var fitted: Rect2 = Inspection.image_rect(box, image_size)
		expect(is_equal_approx(fitted.size.x / fitted.size.y, 1.5), "aspect preserved")
		expect(fitted.position.x >= 0 and fitted.position.y >= 0 and fitted.end.x <= box.x + .01 and fitted.end.y <= box.y + .01, "image fits container")
		var marker: Rect2 = Inspection.marker_rect(box, image_size, Vector2(.5, .5))
		expect(marker.get_center().is_equal_approx(box / 2) and marker.size == Vector2(48, 48), "normalized center and touch target")
	for at in [Vector2.ZERO, Vector2.ONE, Vector2(.8, .4)]:
		var marker: Rect2 = Inspection.marker_rect(Vector2(300, 400), image_size, at)
		expect(marker.position.x >= 0 and marker.position.y >= 0 and marker.end.x <= 300 and marker.end.y <= 400, "edge markers keep full touch area visible")
		var crop: Rect2 = Inspection.crop_rect(image_size, at)
		expect(crop.position.x >= 0 and crop.position.y >= 0 and crop.end.x <= image_size.x and crop.end.y <= image_size.y, "zoom crop within source bounds")
	var fixture := {"id": "inspection", "title": "观察", "entry": "room", "scenes": [
		{"id": "room", "title": "现场", "text": "观察", "art": "ferry_cabin", "choices": [{"label": "继续", "to": "end"}, {"label": "需要线索", "to": "end", "requires": "证据"}], "inspection": [
			{"title": "钟", "at": [.8, .25], "text": "钟在墙上。", "choice": 0},
			{"title": "窗", "at": [.2, .4], "text": "雨水挂在窗上。", "choice": 1}]},
		{"id": "end", "title": "终", "text": "结束", "ending": "终", "choices": []}]}
	expect(Inspection.validate(fixture.scenes[0]).is_empty(), "valid schema")
	for patch in [{"at": [-.1, .2]}, {"at": [1.1, 0]}, {"at": ["bad", 0]}, {"at": [0]}, {"at": [NAN, 0]}, {"choice": -1}, {"choice": 2}, {"choice": 1.5}, {"choice": true}, {"text": ""}]:
		var bad: Dictionary = fixture.scenes[0].duplicate(true)
		bad.inspection[0].merge(patch, true)
		expect(not Inspection.validate(bad).is_empty(), "reject malformed point " + str(patch))
	var ui := MockUI.new()
	root.add_child(ui)
	ui._session.start(fixture, {"name": "调查员"}, 42)
	var before: Dictionary = ui._session.serialize()
	Inspection.show(ui)
	await process_frame
	expect(ui.body.get_child_count() == 3, "full scene image and keyboard alternative list")
	var canvas: Control = ui.body.get_child(0)
	expect(canvas.get_child_count() == 3, "two image markers")
	var list: Button = ui.body.get_child(2)
	expect(list.custom_minimum_size.y >= 48, "list touch target")
	list.pressed.emit()
	await process_frame
	var zoom: TextureRect = ui.body.get_child(0)
	expect(zoom.texture is AtlasTexture and zoom.texture.atlas == ui.texture, "closeup crops same texture")
	var action: Button = ui.body.get_child(2)
	expect(action.disabled and ui.body.get_child(3).text.contains("证据"), "locked action explains missing requirement")
	expect(ui._session.serialize() == before and ui._session.clues.is_empty(), "examining points grants no state or clues")
	Inspection.select(ui, "room", 1)
	Inspection.select(ui, "room", -1)
	Inspection.select(ui, "stale", 0)
	expect(ui.selected.is_empty(), "locked invalid stale selections ignored")
	Inspection.closeup(ui, "room", 0)
	await process_frame
	action = ui.body.get_child(2)
	expect(not action.disabled, "matching available action enabled")
	action.pressed.emit()
	expect(ui.selected == [0] and ui._session.scene_id == "end", "selection delegates exact existing choice")
	Inspection.select(ui, "room", 0)
	expect(ui.selected == [0], "stale button cannot select after scene change")
	ui.queue_free()
	for id in ["night_ferry", "glass_negative"]:
		var imported: Dictionary = Importer.from_path("res://cases/" + id + ".json")
		expect(imported.ok, "case remains importable " + id)
		var count := 0
		for scene: Dictionary in imported.story.scenes:
			if scene.has("inspection"):
				count += 1
				expect(Inspection.validate(scene).is_empty(), "authored point bounds/indices " + id + "/" + scene.id)
		expect(count >= 8, "eight authored scenes " + id)
	await process_frame
	for failure: String in failures:
		printerr("FAIL: ", failure)
	print("Scene inspection: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
