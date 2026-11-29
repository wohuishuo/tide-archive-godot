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
	var session: StorySession = ui._session
	var data := read(session)
	var body: VBoxContainer = ui._open_modal("我的调查手帐", "同一名调查员、案件和随机编号共用一本手帐。")
	var note := TextEdit.new()
	note.text = data.text
	note.placeholder_text = "记下还没有解释的细节，或你想再问证人的一句话……"
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.custom_minimum_size.y = 168 if ui._portrait else 112
	body.add_child(note)
	var count: Label = ui._label("%d / %d" % [note.text.length(), MAX_TEXT], 15, ui.MUTED)
	body.add_child(count)
	note.text_changed.connect(func():
		count.text = "%d / %d" % [note.text.length(), MAX_TEXT]
	)
	var pins := PackedStringArray()
	body.add_child(ui._label("标星证物", 19, ui.ACCENT))
	for clue: String in session.clues:
		var selected := CheckButton.new()
		selected.text = clue
		selected.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		selected.custom_minimum_size.y = 58 if ui._portrait else 36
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
		body.add_child(selected)
	var notice: Label = ui._wrap("", ui.ACCENT, 16)
	body.add_child(notice)
	var save := func() -> bool:
		if note.text.length() > MAX_TEXT:
			notice.text = "请将判断缩短至 %d 字以内再保存。" % MAX_TEXT
			return false
		if write(session, note.text, pins) != OK:
			notice.text = "手帐写入失败。可以先选中并复制正文。"
			return false
		notice.text = "手帐已保存。"
		return true
	body.add_child(ui._button("保存手帐", save, "primary"))
	body.add_child(ui._button("复制本局调查报告", func():
		if save.call():
			DisplayServer.clipboard_set(transcript(session, read(session)))
			notice.text = "调查报告已复制。"
	))
