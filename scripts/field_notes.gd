extends RefCounted

const PATH := "user://field_notes.cfg"
const ConfigStore = preload("res://scripts/config_store.gd")
const MAX_TEXT := 1200


static func key(session: StorySession) -> String:
	return (str(session.story.id) + "\n" + str(session.serialize().seed) + "\n" + str(session.investigator.get("id",session.investigator.name))).sha256_text()


static func read(session: StorySession, path: String = PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	ConfigStore.read(cfg, path)
	var section := key(session)
	return {"text":str(cfg.get_value(section, "text", "")), "pins":PackedStringArray(cfg.get_value(section, "pins", PackedStringArray()))}


static func write(session: StorySession, note: String, pins: PackedStringArray, path: String = PATH) -> Error:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
		var status := ConfigStore.read(cfg, path)
		if status != OK:
			return status
	var section := key(session)
	var clean := PackedStringArray()
	for pin in pins:
		if session.clues.has(pin) and not clean.has(pin):
			clean.append(pin)
	var text := note.strip_edges().left(MAX_TEXT)
	if clean.is_empty() and text.is_empty():
		if cfg.has_section(section):
			cfg.erase_section(section)
	else:
		cfg.set_value(section, "text", text)
		cfg.set_value(section, "pins", clean)
	return ConfigStore.write(cfg, path)


static func transcript(session: StorySession, notes: Dictionary) -> String:
	var out := PackedStringArray([str(session.story.title), "%s · %s" % [session.investigator.name, session.investigator.role],
		"本局编号 " + str(session.serialize().seed), "当前地点 · " + str(session.current().title)])
	if not str(session.current().get("ending","")).is_empty():
		out.append("结局 · " + str(session.current().ending))
	out.append("\n证据")
	for clue: String in session.clues:
		out.append(("★ " if notes.pins.has(clue) else "· ") + clue)
	if not str(notes.text).is_empty():
		out.append("\n我的判断\n" + str(notes.text))
	out.append("\n行动记录")
	for action: Dictionary in session.history:
		var line := "%s → %s" % [action.title, action.choice]
		if action.has("roll"):
			line += " （%d / %d · %s）" % [action.roll.roll, action.roll.threshold, "成功" if action.roll.success else "失败"]
		out.append(line)
	return "\n".join(out)


static func show(ui) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var session: StorySession = ui._session
	if session == null:
		return
	var data := read(session)
	var body: VBoxContainer = ui._open_modal("我的调查手帐", "同一名调查员、案件和随机编号共用一本手帐。")
	if body == null:
		return
	var is_port: bool = ui._portrait == true
	var motion_ok := UiThemeBuilder.motion_enabled(ui)
	var vp_w := 720.0
	if ui is Control and (ui as Control).is_inside_tree():
		vp_w = (ui as Control).get_viewport_rect().size.x
	var narrow := is_port and vp_w > 0.0 and vp_w < 620.0
	_style_modal_folio(ui, body, narrow)
	_style_modal_scrollbar(ui)
	body.add_theme_constant_override("separation", 10)

	var note := TextEdit.new()
	note.text = data.text
	note.placeholder_text = "记下还没有解释的细节，或你想再问证人的一句话……"
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.custom_minimum_size.y = 168 if is_port else 118
	var te_sb := UiThemeBuilder.flat_box(Color("#120f17eb"), UiThemeBuilder.BRASS_PATINA, 1, 2, 14, 10)
	var te_focus := UiThemeBuilder.flat_box(Color("#17131df5"), UiThemeBuilder.BRASS_BRIGHT, 1, 2, 14, 10)
	note.add_theme_stylebox_override("normal", te_sb)
	note.add_theme_stylebox_override("focus", te_focus)
	note.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	note.add_theme_color_override("font_placeholder_color", UiThemeBuilder.MUTED)
	note.add_theme_font_size_override("font_size", 20 if is_port else 18)
	body.add_child(note)
	var count: Label = ui._label("%d / %d" % [note.text.length(), MAX_TEXT], 16, UiThemeBuilder.MUTED)
	body.add_child(count)
	var note_id := note.get_instance_id()
	var count_id := count.get_instance_id()
	note.text_changed.connect(func():
		var n := instance_from_id(note_id) as TextEdit
		var c := instance_from_id(count_id) as Label
		if n != null and c != null:
			c.text = "%d / %d" % [n.text.length(), MAX_TEXT]
	)
	var pins := PackedStringArray()
	body.add_child(UiAaaAssets.make_divider(18.0, Color(1.0, 1.0, 1.0, 0.85)))
	body.add_child(ui._label("标星证物", 20 if is_port else 19, UiThemeBuilder.BRASS_BRIGHT, true))
	var row_even := _make_clue_box(UiThemeBuilder.SURFACE_CONTAINER)
	var row_odd := _make_clue_box(UiThemeBuilder.SURFACE_ELEVATED)
	for i in session.clues.size():
		var clue: String = session.clues[i]
		var row_panel := PanelContainer.new()
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_panel.add_theme_stylebox_override("panel", row_even if (i % 2 == 0) else row_odd)
		var selected := CheckButton.new()
		selected.text = clue
		selected.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		selected.custom_minimum_size.y = 58 if is_port else 36
		selected.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
		selected.button_pressed = data.pins.has(clue)
		if selected.button_pressed:
			pins.append(clue)
		selected.toggled.connect(func(on: bool):
			if on:
				if not pins.has(clue):
					pins.append(clue)
			else:
				var at := pins.find(clue)
				if at >= 0:
					pins.remove_at(at)
		)
		row_panel.add_child(selected)
		body.add_child(row_panel)
	var notice: Label = ui._wrap("", UiThemeBuilder.BRASS_BRIGHT, 18 if is_port else 16)
	body.add_child(notice)
	var notice_id := notice.get_instance_id()
	var save := func() -> bool:
		var n := instance_from_id(note_id) as TextEdit
		var l := instance_from_id(notice_id) as Label
		if n == null or l == null:
			return false
		if n.text.length() > MAX_TEXT:
			l.text = "请将判断缩短至 %d 字以内再保存。" % MAX_TEXT
			return false
		if write(session, n.text, pins) != OK:
			l.text = "手帐写入失败。可以先选中并复制正文。"
			return false
		l.text = "手帐已保存。"
		return true
	var save_btn: Button = ui._button("保存手帐", save, "primary")
	save_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiMotion.attach_press_juice(save_btn, 0.975, 1.0, false, motion_ok)
	body.add_child(save_btn)
	var copy_btn: Button = ui._button("复制本局调查报告", func():
		if save.call():
			DisplayServer.clipboard_set(transcript(session, read(session)))
			var l := instance_from_id(notice_id) as Label
			if l != null:
				l.text = "调查报告已复制。"
	)
	copy_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiMotion.attach_press_juice(copy_btn, 0.975, 1.0, false, motion_ok)
	body.add_child(copy_btn)

	var safe := UiAaaAssets.safe_insets(body, 28.0 if is_port else 12.0, 0.0)
	var foot_pad := Control.new()
	foot_pad.custom_minimum_size.y = maxf(16.0, float(safe.get("bottom", 24.0)))
	foot_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(foot_pad)


static func _make_clue_box(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg.r, bg.g, bg.b, 0.84)
	sb.border_color = UiThemeBuilder.HAIRLINE
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb


static func _style_modal_folio(ui: Object, body: Control, narrow: bool) -> void:
	var modal: Variant = ui.get("_modal")
	if not (modal is Node):
		return
	var cur: Node = body
	var shell: PanelContainer = null
	while cur != null and cur != modal:
		if cur is PanelContainer:
			shell = cur as PanelContainer
		cur = cur.get_parent()
	if shell != null:
		var pad := Vector4(24.0, 22.0, 24.0, 22.0) if narrow else Vector4(36.0, 28.0, 36.0, 28.0)
		UiAaaAssets.attach_folio_frame(shell, false, false, pad)


static func _style_modal_scrollbar(ui: Object) -> void:
	var modal: Variant = ui.get("_modal")
	if not (modal is Control):
		return
	var scrolls := (modal as Control).find_children("*", "SmoothScroll", true, false)
	if scrolls.is_empty() or not (scrolls[0] is ScrollContainer):
		return
	var vbar := (scrolls[0] as ScrollContainer).get_v_scroll_bar()
	if not is_instance_valid(vbar):
		return
	vbar.custom_minimum_size.x = 5.0
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.78, 0.65, 0.40, 0.42)
	grab.set_corner_radius_all(2)
	var grab_h := StyleBoxFlat.new()
	grab_h.bg_color = Color(0.89, 0.77, 0.55, 0.72)
	grab_h.set_corner_radius_all(2)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	vbar.add_theme_stylebox_override("grabber", grab)
	vbar.add_theme_stylebox_override("grabber_highlight", grab_h)
	vbar.add_theme_stylebox_override("grabber_pressed", grab_h)
	vbar.add_theme_stylebox_override("scroll", track)
