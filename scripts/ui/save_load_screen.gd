class_name UiSaveLoadScreen
extends RefCounted
## Save & Load slot screen using ui_save_slot.png 9-patch frame, viewport thumbnails, and SaveStore v1 compatibility.


static func show(ui: Object, mode: String = "both") -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var heading := "保存调查进度" if mode == "save" else ("读取调查进度" if mode == "load" else "调查存档")
	var subtitle := "自动存档随行动更新。手记可保存截图、章节进度与当前时刻。"
	var body: VBoxContainer = ui.call("_open_modal", heading, subtitle)
	if body == null:
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var session_var: Variant = ui.get("_session")
	var story_id := ""
	if session_var is StorySession:
		story_id = str((session_var as StorySession).story.get("id", ""))
	var training_ids: Variant = ui.get("TRAINING_IDS")
	var is_training := training_ids is Array and (training_ids as Array).has(story_id)
	var can_write := str(ui.get("_view")) == "story" and not is_training

	for i in 4:
		var detail := SaveStore.read_slot_detail(i)
		var thumb := SaveStore.read_thumbnail(i)
		var slot_name := "自动存档" if i == 0 else "手记 %d" % i

		var card := _build_slot_card(ui, i, slot_name, detail, thumb, can_write, mode, is_port)
		body.add_child(card)


static func _build_slot_card(ui: Object, slot: int, slot_name: String, detail: Dictionary, thumb: Texture2D, can_write: bool, mode: String, is_port: bool) -> Control:
	var shell := PanelContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var card_h := 240.0 if is_port else 188.0
	shell.custom_minimum_size.y = card_h

	var bg := NinePatchRect.new()
	var slot_tex_path := "res://art/ui_save_slot.png"
	if ResourceLoader.exists(slot_tex_path):
		bg.texture = load(slot_tex_path) as Texture2D
		bg.patch_margin_left = 232
		bg.patch_margin_top = 52
		bg.patch_margin_right = 80
		bg.patch_margin_bottom = 52
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.add_child(bg)

	# Thumbnail fills the left slot frame edge-to-edge with clean aspect cover & clipping.
	var thumb_margin := MarginContainer.new()
	thumb_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_margin.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	thumb_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	thumb_margin.add_theme_constant_override("margin_left", 44)
	thumb_margin.add_theme_constant_override("margin_top", 34)
	thumb_margin.add_theme_constant_override("margin_bottom", 34)
	shell.add_child(thumb_margin)

	var thumb_rect := TextureRect.new()
	thumb_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_rect.clip_contents = true
	thumb_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_rect.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	thumb_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	thumb_rect.custom_minimum_size = Vector2(156.0, 150.0 if is_port else 116.0)
	if thumb != null:
		thumb_rect.texture = thumb
	elif not detail.is_empty() and ui.has_method("_texture"):
		thumb_rect.texture = ui.call("_texture", "archive") as Texture2D
		thumb_rect.modulate = Color(0.65, 0.65, 0.70, 0.8)
	else:
		thumb_rect.visible = false
	thumb_margin.add_child(thumb_rect)

	var content_margin := MarginContainer.new()
	content_margin.add_theme_constant_override("margin_left", 236)
	content_margin.add_theme_constant_override("margin_top", 26)
	content_margin.add_theme_constant_override("margin_right", 76)
	content_margin.add_theme_constant_override("margin_bottom", 26)
	shell.add_child(content_margin)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	content_margin.add_child(col)

	var head_row := HBoxContainer.new()
	head_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_theme_constant_override("separation", 8)
	col.add_child(head_row)

	var title_lbl: Label = ui.call("_label", slot_name, 24 if is_port else 20, UiThemeBuilder.BRASS_BRIGHT, true)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(title_lbl)

	var saved_at := str(detail.get("saved_at", ""))
	if not saved_at.is_empty():
		var time_lbl: Label = ui.call("_label", saved_at, 18 if is_port else 15, UiThemeBuilder.MUTED)
		head_row.add_child(time_lbl)

	if not detail.is_empty():
		var story_title := str(detail.get("story_title", ""))
		var inv_name := str(detail.get("investigator_name", ""))
		var scene_title := str(detail.get("scene_title", ""))
		var acts := int(detail.get("action_count", 0))
		var clock_txt := str(detail.get("clock", ""))
		var line1 := "%s · %s" % [story_title, inv_name]
		var line2 := "%s · 已行动 %d 次%s" % [scene_title, acts, (" · " + clock_txt) if not clock_txt.is_empty() else ""]
		var info_lbl: Label = ui.call("_wrap", "%s\n%s" % [line1, line2], UiThemeBuilder.PARCHMENT, 24 if is_port else 18)
		info_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(info_lbl)
	else:
		var empty_lbl: Label = ui.call("_wrap", "空白手记槽位", UiThemeBuilder.MUTED, 24 if is_port else 18)
		empty_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(empty_lbl)

	var has_load := not detail.is_empty() and mode != "save"
	var has_save := can_write and slot != 0 and mode != "load"
	var btn_box: Container
	if is_port and has_load and has_save:
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 8)
		btn_box = vbox
	else:
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		btn_box = hbox
	btn_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(btn_box)

	var btn_h := 88.0 if is_port else 46.0
	if has_load:
		var load_btn: Button = ui.call("_button", "回到这个进度", _confirm_load.bind(ui, slot, mode), "primary" if mode == "load" else "secondary")
		load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		load_btn.custom_minimum_size.y = btn_h
		load_btn.add_theme_font_size_override("font_size", 24 if is_port else 17)
		btn_box.add_child(load_btn)

	if has_save:
		var save_btn: Button = ui.call("_button", "在这里留一份手记", _write_note.bind(ui, slot, not detail.is_empty(), mode), "primary" if mode == "save" else "quiet")
		save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		save_btn.custom_minimum_size.y = btn_h
		save_btn.add_theme_font_size_override("font_size", 24 if is_port else 17)
		btn_box.add_child(save_btn)

	return shell


static func _confirm_load(ui: Object, slot: int, mode: String) -> void:
	if slot == 0 or (not SaveStore.exists() and str(ui.get("_view")) == "home"):
		ui.call("_load_slot", slot)
		return
	var body: VBoxContainer = ui.call("_open_modal", "从手记继续？", "恢复后，后续行动将写入自动存档。", false, "", true)
	if body == null:
		return
	var btn_h := 88.0 if ui.get("_portrait") == true else 48.0
	var yes_btn: Button = ui.call("_button", "恢复调查", ui.call.bind("_load_slot", slot), "primary")
	yes_btn.custom_minimum_size.y = btn_h
	body.add_child(yes_btn)
	var back_btn: Button = ui.call("_button", "返回存档", show.bind(ui, mode), "quiet")
	back_btn.custom_minimum_size.y = btn_h
	body.add_child(back_btn)


static func _write_note(ui: Object, slot: int, confirm: bool, mode: String) -> void:
	if confirm:
		var body: VBoxContainer = ui.call("_open_modal", "覆盖手记 %d？" % slot, "这会用当前位置与画面截图替换此手记。", false, "", true)
		if body == null:
			return
		var btn_h := 88.0 if ui.get("_portrait") == true else 48.0
		var yes_btn: Button = ui.call("_button", "写入手记", _write_note.bind(ui, slot, false, mode), "primary")
		yes_btn.custom_minimum_size.y = btn_h
		body.add_child(yes_btn)
		var no_btn: Button = ui.call("_button", "保留原手记", show.bind(ui, mode), "quiet")
		no_btn.custom_minimum_size.y = btn_h
		body.add_child(no_btn)
		return

	var session: StorySession = ui.get("_session")
	if session == null:
		return
	if SaveStore.write_slot(session.story, session.serialize(), slot) == OK:
		var thumb: Image = null
		if ui.has_method("_capture_save_thumbnail"):
			thumb = ui.call("_capture_save_thumbnail") as Image
		var scene := session.current()
		SaveStore.write_slot_extras(slot, thumb, {
			"chapter": str(scene.get("chapter", "")),
			"clock": session.clock_text() if session.clock_enabled() else "",
			"hp": session.hp,
			"sanity": session.sanity,
		})
		var audio: Variant = ui.get("_audio")
		if audio is Object and (audio as Object).has_method("sfx"):
			(audio as Object).call("sfx", "save_ok")
		var fx: Variant = ui.get("_fx")
		if fx is Object and (fx as Object).has_method("toast"):
			(fx as Object).call("toast", "手记 %d 已保存" % slot, "good")
		show(ui, mode)
	else:
		var err_body: VBoxContainer = ui.call("_open_modal", "手记写入失败", "请检查可用存储空间。")
		if err_body != null:
			var ret_btn: Button = ui.call("_button", "返回存档", show.bind(ui, mode), "quiet")
			ret_btn.custom_minimum_size.y = 88.0 if ui.get("_portrait") == true else 48.0
			err_body.add_child(ret_btn)
