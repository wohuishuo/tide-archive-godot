extends RefCounted
## Optional illustration observations. Examining a point never changes investigation state.
const TOUCH_SIZE := 48.0


static func validate(scene: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var points: Variant = scene.get("inspection", [])
	if not points is Array:
		return PackedStringArray(["inspection 须为观察点列表"])
	if not points.is_empty() and (points.size() < 2 or points.size() > 4):
		errors.append("每幅场景需要 2–4 个观察点")
	for point: Variant in points:
		if not point is Dictionary:
			errors.append("观察点须为对象")
			continue
		for field in ["title", "text"]:
			if not point.get(field) is String or point[field].strip_edges().is_empty():
				errors.append("观察点缺少 " + field)
		var at: Variant = point.get("at")
		if not at is Array or at.size() != 2:
			errors.append("观察点需要两个归一化坐标")
		else:
			for value: Variant in at:
				if not (value is int or value is float) or not is_finite(float(value)) or value < 0 or value > 1:
					errors.append("观察点坐标须为 0–1")
		if point.has("choice"):
			var index: Variant = point.choice
			if not (index is int or index is float) or not is_finite(float(index)) or index != floorf(index) or index < 0 or index >= scene.get("choices", []).size():
				errors.append("观察点引用了不存在的选项")
	return errors


static func image_rect(box: Vector2, image_size: Vector2) -> Rect2:
	if box.x <= 0 or box.y <= 0 or image_size.x <= 0 or image_size.y <= 0:
		return Rect2()
	var fitted := image_size * minf(box.x / image_size.x, box.y / image_size.y)
	return Rect2((box - fitted) / 2.0, fitted)


static func marker_rect(box: Vector2, image_size: Vector2, at: Vector2) -> Rect2:
	var fitted := image_rect(box, image_size)
	var center := fitted.position + at * fitted.size
	var origin := center - Vector2.ONE * TOUCH_SIZE / 2.0
	origin.x = clampf(origin.x, 0, maxf(0, box.x - TOUCH_SIZE))
	origin.y = clampf(origin.y, 0, maxf(0, box.y - TOUCH_SIZE))
	return Rect2(origin, Vector2.ONE * TOUCH_SIZE)


static func crop_rect(image_size: Vector2, at: Vector2) -> Rect2:
	var extent := image_size * 0.42
	var origin := at * image_size - extent / 2.0
	origin.x = clampf(origin.x, 0, image_size.x - extent.x)
	origin.y = clampf(origin.y, 0, image_size.y - extent.y)
	return Rect2(origin, extent)


static func show(ui) -> void:
	var scene: Dictionary = ui._session.current()
	var points: Array = scene.get("inspection", []) if validate(scene).is_empty() else []
	var body: VBoxContainer = ui._open_modal("查看现场 · " + scene.get("title", ""), "点图中编号，或用下方按钮逐项观察。")
	if points.is_empty():
		body.add_child(ui._wrap("这处现场没有可展开的观察点。", ui.MUTED))
		return
	var texture: Texture2D = ui._texture(scene.get("art", "archive"))
	if texture != null:
		var canvas := Control.new()
		canvas.custom_minimum_size = Vector2(260, 280)
		canvas.clip_contents = true
		body.add_child(canvas)
		var picture := TextureRect.new()
		picture.texture = texture
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.add_child(picture)
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for i in points.size():
			var point: Dictionary = points[i]
			var marker: Button = ui._button(str(i + 1), closeup.bind(ui, scene.id, i), "quiet")
			marker.tooltip_text = point.title
			marker.custom_minimum_size = Vector2(TOUCH_SIZE, TOUCH_SIZE)
			canvas.add_child(marker)
			var reposition := func():
				var rect := marker_rect(canvas.size, texture.get_size(), Vector2(point.at[0], point.at[1]))
				marker.position = rect.position
				marker.size = rect.size
			canvas.resized.connect(reposition)
			reposition.call_deferred()
	for i in points.size():
		var button: Button = ui._button("%d · %s" % [i + 1, points[i].title], closeup.bind(ui, scene.id, i))
		button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, TOUCH_SIZE)
		body.add_child(button)


static func closeup(ui, scene_id: String, index: int) -> void:
	var scene: Dictionary = ui._session.current()
	if scene.get("id") != scene_id or not validate(scene).is_empty():
		return
	var points: Array = scene.get("inspection", [])
	if index < 0 or index >= points.size():
		return
	var point: Dictionary = points[index]
	var body: VBoxContainer = ui._open_modal(point.title, "现场观察")
	var texture: Texture2D = ui._texture(scene.get("art", "archive"))
	if texture != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = crop_rect(texture.get_size(), Vector2(point.at[0], point.at[1]))
		var picture := TextureRect.new()
		picture.texture = atlas
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size.y = 230
		body.add_child(picture)
	body.add_child(ui._wrap(point.text, ui.INK, 19))
	if point.has("choice"):
		var choice: Dictionary = scene.choices[int(point.choice)]
		var reasons: PackedStringArray = ui._session.lock_reasons(choice)
		var action: Button = ui._button(choice.label, select.bind(ui, scene_id, int(point.choice)), "primary")
		action.custom_minimum_size.y = maxf(action.custom_minimum_size.y, TOUCH_SIZE)
		action.disabled = not reasons.is_empty()
		body.add_child(action)
		if not reasons.is_empty():
			body.add_child(ui._wrap("；".join(reasons), ui.MUTED))
	body.add_child(ui._line())
	body.add_child(ui._button("回到全景", show.bind(ui), "quiet"))


static func select(ui, scene_id: String, choice_index: int) -> void:
	var scene: Dictionary = ui._session.current()
	if scene.get("id") != scene_id:
		return
	var choices: Array = scene.get("choices", [])
	if choice_index >= 0 and choice_index < choices.size() and ui._session.available(choices[choice_index]):
		ui._choose_evidence(choice_index)
