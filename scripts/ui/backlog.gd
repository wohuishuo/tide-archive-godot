class_name UiBacklog
extends RefCounted
## Full-screen dialogue & action backlog viewer powered by SmoothScroll.


static func show(ui: Object) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var session: StorySession = ui.get("_session") as StorySession
	var subtitle := ""
	if session != null and not session.current().is_empty():
		subtitle = str(session.current().get("title", ""))
	var body: VBoxContainer = ui.call("_open_modal", "对话与行动记录", subtitle, true)
	if body == null:
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var text_sz := 24 if is_port else 22

	var entries: Array = []
	if ui.get("_backlog_entries") is Array:
		entries = ui.get("_backlog_entries")

	if entries.is_empty() and session != null and not session.current().is_empty():
		var cur := session.current()
		var clean := StageDirector.strip_commands(str(cur.get("text", "")))
		if not clean.is_empty():
			entries = [{
				"speaker": str(cur.get("speaker", "")),
				"text": clean,
				"scene_title": str(cur.get("title", "")),
				"clock": session.clock_text() if session.clock_enabled() else "",
			}]

	if entries.is_empty():
		body.add_child(ui.call("_wrap", "（暂无对话记录）", UiThemeBuilder.MUTED, text_sz))
	else:
		var card_style := UiThemeBuilder.flat_box(Color("#121017eb"), UiThemeBuilder.BRASS_DIM, 1, 6, 16, 12)
		var start_entry := maxi(0, entries.size() - 16)
		for idx in range(start_entry, entries.size()):
			var raw_entry: Variant = entries[idx]
			if not raw_entry is Dictionary:
				continue
			var entry: Dictionary = raw_entry
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", card_style)
			body.add_child(card)

			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 6)
			card.add_child(col)

			var spk := str(entry.get("speaker", "")).strip_edges()
			var scene_t := str(entry.get("scene_title", "")).strip_edges()
			var clk := str(entry.get("clock", "")).strip_edges()
			var head_parts := PackedStringArray()
			if not spk.is_empty():
				head_parts.append(spk)
			if not scene_t.is_empty():
				head_parts.append(scene_t)
			if not clk.is_empty():
				head_parts.append(clk)
			if not head_parts.is_empty():
				var hdr: Label = ui.call("_wrap", " · ".join(head_parts), UiThemeBuilder.BRASS_BRIGHT if not spk.is_empty() else UiThemeBuilder.BRASS, text_sz)
				col.add_child(hdr)

			var prose_lbl: Label = ui.call("_wrap", str(entry.get("text", "")), UiThemeBuilder.PARCHMENT, text_sz)
			col.add_child(prose_lbl)

	if session != null and not session.history.is_empty():
		body.add_child(ui.call("_line"))
		body.add_child(ui.call("_label", "行动抉择足迹", 24, UiThemeBuilder.BRASS_BRIGHT, true))
		var row_panel := PanelContainer.new()
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_panel.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0e0d12"), Color("#342c24"), 1, 4, 14, 10))
		body.add_child(row_panel)
		var lines := PackedStringArray()
		var start_idx := maxi(0, session.history.size() - 16)
		for i in range(start_idx, session.history.size()):
			var act: Variant = session.history[i]
			if not act is Dictionary:
				continue
			var line := "%02d. %s → %s" % [i + 1, str((act as Dictionary).get("title", "")), str((act as Dictionary).get("choice", ""))]
			var roll: Variant = (act as Dictionary).get("roll")
			if roll is Dictionary and not (roll as Dictionary).is_empty():
				var rd := roll as Dictionary
				line += "（%02d / %02d · %s）" % [int(rd.get("roll", 0)), int(rd.get("threshold", 0)), "成功" if bool(rd.get("success", false)) else "失败"]
			lines.append(line)
		var row_lbl: Label = ui.call("_wrap", "\n".join(lines), UiThemeBuilder.MUTED, text_sz)
		row_panel.add_child(row_lbl)

	# Scroll SmoothScroll to the newest record.
	var modal: Variant = ui.get("_modal")
	if modal is Control:
		var scrolls := (modal as Control).find_children("*", "SmoothScroll", true, false)
		if not scrolls.is_empty() and scrolls[0] is SmoothScroll:
			(func() -> void:
				if is_instance_valid(scrolls[0]):
					(scrolls[0] as SmoothScroll).scroll_to_bottom()
			).call_deferred()
