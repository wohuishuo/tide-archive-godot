class_name UiDialogueBox
extends PanelContainer
## Ornate gothic dialogue container with speaker nameplate, backlog modal, paragraph pagination, and typewriter reveal.

signal finished
signal page_changed(page: int, total: int)

const MIN_ORPHAN_LEN := 18
const MAX_MERGED_LEN := 150

var _ui: Object
var _built := false

var _header_row: HBoxContainer
var _nameplate: PanelContainer
var _speaker_label: Label
var _backlog_btn: Button
var _body: RichTextLabel
var _footer_row: HBoxContainer
var _page_label: Label
var _next_indicator: Label

var _pages: Array[String] = [""]
var _page_idx := 0
var _full_text := ""
var _speaker := ""
var _typewriter := false
var _motion := true
var _typing := false
var _done := false

var _type_tween: Tween
var _blink_tween: Tween
var _press_pos := Vector2.ZERO


func _ready() -> void:
	_ensure_built()


func build(ui: Object) -> void:
	_ui = ui
	_ensure_built()
	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null and is_instance_valid(_speaker_label):
		_speaker_label.add_theme_font_override("font", serif)


func display(text: String, speaker: String = "", typewriter: bool = false, font_size: int = 18, motion: bool = true) -> void:
	_ensure_built()
	_kill_type_tween()
	_stop_blink()

	_full_text = text
	_speaker = speaker.strip_edges()
	_typewriter = typewriter
	_motion = motion
	_done = false
	_typing = false

	_speaker_label.text = _speaker
	_nameplate.visible = not _speaker.is_empty()
	set_font_size(font_size)

	_pages = _split_paragraphs(text)
	_page_idx = 0
	_show_page(0)


func set_font_size(size: int) -> void:
	_ensure_built()
	_body.add_theme_font_size_override("normal_font_size", size)


func skip_to_end() -> void:
	_ensure_built()
	_kill_type_tween()
	_typing = false
	if _pages.is_empty():
		_pages = [""]
	_page_idx = _pages.size() - 1
	_body.text = _pages[_page_idx]
	_body.visible_ratio = 1.0
	page_changed.emit(_page_idx + 1, _pages.size())
	_update_footer()
	if not _done:
		_done = true
		_stop_blink()
		_next_indicator.visible = false
		finished.emit()


func is_finished() -> bool:
	return _done


func advance_or_finish() -> void:
	if _typing:
		_finish_current_page()
		return
	if _page_idx < _pages.size() - 1:
		UiThemeBuilder.play_ui_sfx(_ui, "page_turn")
		_page_idx += 1
		_show_page(_page_idx)
	elif not _done:
		_done = true
		_stop_blink()
		_next_indicator.visible = false
		finished.emit()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("dialog"))
	gui_input.connect(_on_box_gui_input)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 8)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)

	_header_row = HBoxContainer.new()
	_header_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_row.add_theme_constant_override("separation", 8)
	_header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_header_row)

	_nameplate = PanelContainer.new()
	_nameplate.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("nameplate"))
	_nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nameplate.visible = false
	_header_row.add_child(_nameplate)

	_speaker_label = Label.new()
	_speaker_label.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	_speaker_label.add_theme_font_size_override("font_size", 15)
	_speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null:
		_speaker_label.add_theme_font_override("font", serif)
	_nameplate.add_child(_speaker_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_row.add_child(spacer)

	_backlog_btn = Button.new()
	_backlog_btn.text = "回看"
	_backlog_btn.custom_minimum_size.y = 32
	_backlog_btn.add_theme_font_size_override("font_size", 13)
	var backlog_tex := UiThemeBuilder.icon_texture("backlog")
	if backlog_tex != null:
		_backlog_btn.icon = backlog_tex
	UiThemeBuilder.style_button(_backlog_btn, "chip", 10, 4)
	_backlog_btn.pressed.connect(_open_backlog)
	_header_row.add_child(_backlog_btn)

	_body = RichTextLabel.new()
	_body.fit_content = true
	_body.scroll_active = false
	_body.custom_minimum_size.y = 52
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_color_override("default_color", UiThemeBuilder.PARCHMENT)
	_body.add_theme_constant_override("line_separation", 6)
	_body.add_theme_font_size_override("normal_font_size", 18)
	stack.add_child(_body)

	_footer_row = HBoxContainer.new()
	_footer_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_row.add_theme_constant_override("separation", 8)
	_footer_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_footer_row)

	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_row.add_child(foot_spacer)

	_page_label = Label.new()
	_page_label.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	_page_label.add_theme_font_size_override("font_size", 12)
	_page_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_row.add_child(_page_label)

	_next_indicator = Label.new()
	_next_indicator.text = "▼"
	_next_indicator.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	_next_indicator.add_theme_font_size_override("font_size", 14)
	_next_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_row.add_child(_next_indicator)


func _split_paragraphs(raw: String) -> Array[String]:
	var clean := raw.replace("\r\n", "\n").strip_edges()
	if clean.is_empty():
		return [""]
	var chunks: PackedStringArray = clean.split("\n\n", false)
	var trimmed: Array[String] = []
	for c: String in chunks:
		var part := c.strip_edges()
		if not part.is_empty():
			trimmed.append(part)
	if trimmed.is_empty():
		return [""]
	var merged: Array[String] = []
	for part: String in trimmed:
		if not merged.is_empty() and (part.length() <= MIN_ORPHAN_LEN or merged[-1].length() <= MIN_ORPHAN_LEN):
			if merged[-1].length() + part.length() + 2 <= MAX_MERGED_LEN:
				merged[-1] = merged[-1] + "\n\n" + part
				continue
		merged.append(part)
	return merged


func _show_page(idx: int) -> void:
	_kill_type_tween()
	_page_idx = clampi(idx, 0, maxi(0, _pages.size() - 1))
	_body.text = _pages[_page_idx]
	page_changed.emit(_page_idx + 1, _pages.size())
	_update_footer()

	if _typewriter and not _pages[_page_idx].is_empty() and is_inside_tree():
		_typing = true
		_body.visible_ratio = 0.0
		_next_indicator.visible = false
		_stop_blink()
		var char_count := maxi(1, _body.get_total_character_count())
		var dur := clampf(float(char_count) / 55.0, 0.22, 3.6)
		_type_tween = create_tween().bind_node(_body)
		_type_tween.tween_property(_body, "visible_ratio", 1.0, dur)
		_type_tween.tween_callback(_on_reveal_complete)
	else:
		_body.visible_ratio = 1.0
		_on_reveal_complete()


func _finish_current_page() -> void:
	_kill_type_tween()
	_body.visible_ratio = 1.0
	_on_reveal_complete()


func _on_reveal_complete() -> void:
	_typing = false
	if _page_idx >= _pages.size() - 1:
		_next_indicator.visible = false
		_stop_blink()
		if not _done:
			_done = true
			finished.emit()
	else:
		_next_indicator.visible = true
		_start_blink()


func _update_footer() -> void:
	var total := _pages.size()
	_page_label.text = "%d / %d" % [_page_idx + 1, total] if total > 1 else ""
	_footer_row.visible = total > 1 or _next_indicator.visible


func _start_blink() -> void:
	_stop_blink()
	if not _motion or not is_inside_tree():
		_next_indicator.modulate.a = 1.0
		return
	_next_indicator.modulate.a = 1.0
	_blink_tween = create_tween().bind_node(_next_indicator).set_loops()
	_blink_tween.tween_property(_next_indicator, "modulate:a", 0.25, 0.45).set_trans(Tween.TRANS_SINE)
	_blink_tween.tween_property(_next_indicator, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)


func _stop_blink() -> void:
	if _blink_tween != null and _blink_tween.is_valid():
		_blink_tween.kill()
	if is_instance_valid(_next_indicator):
		_next_indicator.modulate.a = 1.0


func _kill_type_tween() -> void:
	if _type_tween != null and _type_tween.is_valid():
		_type_tween.kill()


func _on_box_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press_pos = mb.position
			elif mb.position.distance_to(_press_pos) < 18.0 and (_typing or _page_idx < _pages.size() - 1):
				advance_or_finish()
				accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_press_pos = st.position
		elif st.position.distance_to(_press_pos) < 24.0 and (_typing or _page_idx < _pages.size() - 1):
			advance_or_finish()
			accept_event()


func _open_backlog() -> void:
	UiThemeBuilder.play_ui_sfx(_ui, "ui_open")
	if _ui == null or not _ui.has_method("_open_modal"):
		return
	var session: Variant = _ui.get("_session")
	var subtitle := ""
	if session is Object and (session as Object).has_method("current"):
		var cur: Variant = (session as Object).call("current")
		if cur is Dictionary:
			subtitle = str(cur.get("title", ""))
	var body: VBoxContainer = _ui.call("_open_modal", "对话与场景回看", subtitle)
	if body == null:
		return

	var full_card := PanelContainer.new()
	full_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	full_card.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("paper"))
	body.add_child(full_card)

	var card_col := VBoxContainer.new()
	card_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_col.add_theme_constant_override("separation", 6)
	full_card.add_child(card_col)

	if not _speaker.is_empty():
		var spk := Label.new()
		spk.text = "发言：" + _speaker
		spk.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
		spk.add_theme_font_size_override("font_size", 15)
		card_col.add_child(spk)

	var prose_lbl := Label.new()
	prose_lbl.text = _full_text if not _full_text.strip_edges().is_empty() else "（当前场景暂无正文）"
	prose_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prose_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	prose_lbl.add_theme_font_size_override("font_size", 17)
	card_col.add_child(prose_lbl)

	if session is Object and session.get("history") is Array:
		var history: Array = session.get("history")
		if not history.is_empty():
			var hdr := Label.new()
			hdr.text = "最近行动足迹"
			hdr.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
			hdr.add_theme_font_size_override("font_size", 18)
			body.add_child(hdr)
			var start_idx := maxi(0, history.size() - 12)
			for i in range(history.size() - 1, start_idx - 1, -1):
				var entry: Variant = history[i]
				if not entry is Dictionary:
					continue
				var item := PanelContainer.new()
				item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				item.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#121015"), UiThemeBuilder.BRASS_DIM, 1, 3, 10, 6))
				body.add_child(item)
				var line := Label.new()
				line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				line.text = "%s → %s" % [str(entry.get("title", "")), str(entry.get("choice", ""))]
				line.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
				line.add_theme_font_size_override("font_size", 14)
				item.add_child(line)
