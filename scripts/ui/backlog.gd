class_name UiBacklog
extends RefCounted
## Full-screen archival dialogue & action transcript folio powered by SmoothScroll,
## modal_folio_frame, ornate brass dividers, and lambda-safe deferred scroll.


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
	var vp_w := 720.0
	if ui is Control and (ui as Control).is_inside_tree():
		vp_w = (ui as Control).get_viewport_rect().size.x
	var narrow := is_port and vp_w > 0.0 and vp_w < 620.0
	var text_sz := 22 if is_port else 20

	_style_modal_folio(ui, body, narrow)
	var scroll := _find_modal_scroll(ui)
	if scroll != null:
		_style_thin_brass_scrollbar(scroll)

	body.add_theme_constant_override("separation", 10)

	# Subtle archival ledger banner
	var hdr_row := HBoxContainer.new()
	hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_theme_constant_override("separation", 10)
	body.add_child(hdr_row)
	var nb_ic := UiAaaAssets.medallion("nav_notebook")
	if nb_ic != null:
		var ic := TextureRect.new()
		ic.texture = nb_ic
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(30.0, 30.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hdr_row.add_child(ic)
	var hdr_lbl: Label = ui.call("_label", "调查实录 · 最近对话笔录", 18, UiThemeBuilder.BRASS, true)
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hdr_row.add_child(hdr_lbl)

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

	var tarot_pad := Vector4(36.0 if narrow else 44.0, 20.0, 36.0 if narrow else 44.0, 20.0)
	var tarot_sb := UiAaaAssets.plate_stylebox("choice_tarot_plate", Color.WHITE, tarot_pad)

	if entries.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_card.add_theme_stylebox_override("panel", tarot_sb)
		empty_card.add_child(ui.call("_wrap", "（暂无对话记录）", UiThemeBuilder.MUTED, text_sz))
		body.add_child(empty_card)
	else:
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 6)
		body.add_child(list)

		# Reuse 4 crisp archival ledger StyleBoxFlats across all rows (zero per-row allocs / no rounded-corner AA cost)
		var sb_even_narr := _make_row_box(UiThemeBuilder.SURFACE_CONTAINER, 0, UiThemeBuilder.HAIRLINE)
		var sb_odd_narr := _make_row_box(UiThemeBuilder.SURFACE_ELEVATED, 0, UiThemeBuilder.HAIRLINE)
		var sb_even_spk := _make_row_box(UiThemeBuilder.SURFACE_CONTAINER, 3, UiThemeBuilder.CRIMSON)
		var sb_odd_spk := _make_row_box(UiThemeBuilder.SURFACE_ELEVATED, 3, UiThemeBuilder.BRASS)

		var serif := UiThemeBuilder.ui_font(ui, true)
		var start_entry := maxi(0, entries.size() - 16)
		for idx in range(start_entry, entries.size()):
			var raw_entry: Variant = entries[idx]
			if not raw_entry is Dictionary:
				continue
			var entry: Dictionary = raw_entry
			var spk := str(entry.get("speaker", "")).strip_edges()
			var scene_t := str(entry.get("scene_title", "")).strip_edges()
			var clk := str(entry.get("clock", "")).strip_edges()

			var is_even := (idx % 2 == 0)
			var row_box: StyleBoxFlat
			if not spk.is_empty():
				row_box = sb_even_spk if is_even else sb_odd_spk
			else:
				row_box = sb_even_narr if is_even else sb_odd_narr
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", row_box)
			list.add_child(card)

			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 6)
			card.add_child(col)

			var head_parts := PackedStringArray()
			if not spk.is_empty():
				head_parts.append(spk)
			if not scene_t.is_empty():
				head_parts.append(scene_t)
			if not clk.is_empty():
				head_parts.append(clk)
			if not head_parts.is_empty():
				var hdr: Label = ui.call("_wrap", " · ".join(head_parts), UiThemeBuilder.BRASS_BRIGHT if not spk.is_empty() else UiThemeBuilder.BRASS, 20 if is_port else 18)
				if serif != null and not spk.is_empty():
					hdr.add_theme_font_override("font", serif)
				col.add_child(hdr)

			var prose_lbl: Label = ui.call("_wrap", str(entry.get("text", "")), UiThemeBuilder.PARCHMENT, text_sz)
			col.add_child(prose_lbl)

	if session != null and not session.history.is_empty():
		body.add_child(UiAaaAssets.make_divider(22.0, Color(1.0, 1.0, 1.0, 0.85)))
		var act_hdr: Label = ui.call("_label", "行动抉择足迹", 24 if is_port else 20, UiThemeBuilder.BRASS_BRIGHT, true)
		body.add_child(act_hdr)

		var row_panel := PanelContainer.new()
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_panel.add_theme_stylebox_override("panel", tarot_sb)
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
		var row_lbl: Label = ui.call("_wrap", "\n".join(lines), UiThemeBuilder.PARCHMENT, 20 if is_port else 18)
		row_panel.add_child(row_lbl)

	var safe := UiAaaAssets.safe_insets(body, 28.0 if is_port else 12.0, 0.0)
	var foot_pad := Control.new()
	foot_pad.custom_minimum_size.y = maxf(16.0, float(safe.get("bottom", 24.0)))
	foot_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(foot_pad)

	# Scroll SmoothScroll to newest entry after layout settles (zero jump/flicker or freed-lambda risk)
	if scroll != null:
		_scroll_bottom_deferred.bind(scroll.get_instance_id(), 2).call_deferred()


static func _make_row_box(bg: Color, accent_w: int, border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg.r, bg.g, bg.b, 0.90)
	sb.border_color = border_col
	sb.border_width_left = accent_w
	sb.border_width_bottom = 1
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	return sb


static func _find_modal_scroll(ui: Object) -> SmoothScroll:
	var modal: Variant = ui.get("_modal")
	if modal is Control:
		var scrolls := (modal as Control).find_children("*", "SmoothScroll", true, false)
		if not scrolls.is_empty() and scrolls[0] is SmoothScroll:
			return scrolls[0] as SmoothScroll
	return null


static func _style_thin_brass_scrollbar(scroll: ScrollContainer) -> void:
	var vbar := scroll.get_v_scroll_bar()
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


static func _scroll_bottom_deferred(scroll_id: int, remaining_passes: int = 1) -> void:
	var obj := instance_from_id(scroll_id)
	if not (obj is SmoothScroll):
		return
	var s := obj as SmoothScroll
	if not s.is_inside_tree() or not s.is_visible_in_tree():
		return
	# Abort if the user already grabbed or flung the list.
	if bool(s.get("_pressed")) or absf(float(s.get("_velocity"))) > 1.0:
		return
	s.scroll_to_bottom()
	if remaining_passes > 1:
		var tree := s.get_tree()
		if tree != null:
			tree.process_frame.connect(_scroll_bottom_deferred.bind(scroll_id, remaining_passes - 1), CONNECT_ONE_SHOT)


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
