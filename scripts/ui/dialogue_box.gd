class_name UiDialogueBox
extends PanelContainer
## Bottom ~30% ornate Galgame dialogue container using ui_dialog_large.png, adjustable speed & opacity, per-page stage commands, and read-page persistence.

signal finished
signal page_changed(page: int, total: int, commands: Array, instant: bool)

const TICK_MIN_INTERVAL_MSEC := 68
const SPEED_CPS := [30.0, 58.0, 105.0, 10000.0]

var _ui: Object
var _built := false

var _nameplate: PanelContainer
var _speaker_label: Label
var _body: RichTextLabel
var _footer_row: HBoxContainer
var _page_label: Label
var _next_indicator: Label

var _pages: Array[Dictionary] = [{"text": "", "commands": []}]
var _page_idx := 0
var _full_text := ""
var _speaker := ""
var _typewriter := true
var _motion := true
var _typing := false
var _done := false
var _text_speed_tier := 1
var _last_tick_msec := 0
var _scene_ctx: Dictionary = {}

var _type_tween: Tween
var _wait_tween: Tween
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


func display(text: String, speaker: String = "", typewriter: bool = true, font_size: int = 28, motion: bool = true, text_speed: int = 1, opacity: float = 0.92, scene_ctx: Dictionary = {}) -> void:
	_ensure_built()
	_kill_tweens()
	_stop_blink()

	_full_text = StageDirector.strip_commands(text)
	_speaker = speaker.strip_edges()
	_typewriter = typewriter
	_motion = motion
	_text_speed_tier = clampi(text_speed, 0, SPEED_CPS.size() - 1)
	_scene_ctx = scene_ctx
	_done = false
	_typing = false

	_speaker_label.text = _speaker
	_nameplate.visible = not _speaker.is_empty()
	set_font_size(font_size)
	set_opacity(opacity)

	var max_chars := 100 if font_size <= 26 else (82 if font_size <= 28 else 68)
	_pages = StageDirector.parse_pages(text, max_chars)
	_page_idx = 0
	_show_page(0)


func set_font_size(size: int) -> void:
	_ensure_built()
	var safe_sz := maxi(24, size)
	_body.add_theme_font_size_override("normal_font_size", safe_sz)


func set_opacity(alpha: float) -> void:
	_ensure_built()
	self_modulate = Color(1.0, 1.0, 1.0, clampf(alpha, 0.55, 1.0))


func skip_to_end() -> void:
	_ensure_built()
	_kill_tweens()
	_typing = false
	if _pages.is_empty():
		_pages = [{"text": "", "commands": []}]
	# Execute visual state commands for intermediate pages instantly so stage/sprites/CG stay synced.
	for idx in range(_page_idx + 1, _pages.size()):
		var page_dict: Dictionary = _pages[idx]
		page_changed.emit(idx + 1, _pages.size(), page_dict.get("commands", []), true)
		_mark_current_page_read(idx)
	_page_idx = _pages.size() - 1
	_body.text = str(_pages[_page_idx].get("text", ""))
	_body.visible_ratio = 1.0
	_mark_current_page_read(_page_idx)
	_update_footer()
	if not _done:
		_done = true
		_stop_blink()
		_next_indicator.visible = false
		finished.emit()


func is_finished() -> bool:
	return _done


func current_page_index() -> int:
	return _page_idx


func page_count() -> int:
	return _pages.size()


func current_page_is_read() -> bool:
	if _ui != null and _ui.has_method("_is_page_read"):
		return bool(_ui.call("_is_page_read", _page_idx))
	return false


func advance_or_finish() -> void:
	if _typing:
		_finish_current_page()
		return
	if _page_idx < _pages.size() - 1:
		if DisplayServer.get_name() != "headless":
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
	add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("dialog_large"))
	gui_input.connect(_on_box_gui_input)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 8)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)

	var header_row := HBoxContainer.new()
	header_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_theme_constant_override("separation", 8)
	header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(header_row)

	_nameplate = PanelContainer.new()
	_nameplate.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("nameplate"))
	_nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nameplate.visible = false
	header_row.add_child(_nameplate)

	_speaker_label = Label.new()
	_speaker_label.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	_speaker_label.add_theme_font_size_override("font_size", 22)
	_speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var serif := UiThemeBuilder.ui_font(_ui, true)
	if serif != null:
		_speaker_label.add_theme_font_override("font", serif)
	_nameplate.add_child(_speaker_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(spacer)

	_page_label = Label.new()
	_page_label.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	_page_label.add_theme_font_size_override("font_size", 16)
	_page_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(_page_label)

	_body = RichTextLabel.new()
	_body.fit_content = false
	_body.scroll_active = false
	_body.clip_contents = true
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_color_override("default_color", UiThemeBuilder.PARCHMENT)
	_body.add_theme_constant_override("line_separation", 7)
	_body.add_theme_font_size_override("normal_font_size", 28)
	stack.add_child(_body)

	_footer_row = HBoxContainer.new()
	_footer_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_row.add_theme_constant_override("separation", 6)
	_footer_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_footer_row)

	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_row.add_child(foot_spacer)

	_next_indicator = Label.new()
	_next_indicator.text = "▼"
	_next_indicator.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	_next_indicator.add_theme_font_size_override("font_size", 18)
	_next_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_row.add_child(_next_indicator)


func _show_page(idx: int) -> void:
	_kill_tweens()
	_page_idx = clampi(idx, 0, maxi(0, _pages.size() - 1))
	var page_dict: Dictionary = _pages[_page_idx]
	var page_text := str(page_dict.get("text", ""))
	var cmds: Array = page_dict.get("commands", [])

	_body.text = page_text
	_update_footer()

	page_changed.emit(_page_idx + 1, _pages.size(), cmds, false)
	_mark_current_page_read(_page_idx)

	var instant_speed := _text_speed_tier >= 3
	if _typewriter and not instant_speed and not page_text.is_empty() and is_inside_tree():
		_typing = true
		_body.visible_ratio = 0.0
		_next_indicator.visible = false
		_stop_blink()
		var cps: float = SPEED_CPS[_text_speed_tier]
		var char_count := maxi(1, page_text.length())
		var dur := clampf(float(char_count) / cps, 0.14, 4.2)
		_type_tween = create_tween().bind_node(_body)
		_type_tween.tween_method(_on_type_progress, 0.0, 1.0, dur)
		_type_tween.tween_callback(_on_reveal_complete)
	else:
		_body.visible_ratio = 1.0
		_on_reveal_complete()


func _on_type_progress(ratio: float) -> void:
	_body.visible_ratio = ratio
	if ratio < 0.98 and DisplayServer.get_name() != "headless" and _ui != null:
		var now := Time.get_ticks_msec()
		if now - _last_tick_msec >= TICK_MIN_INTERVAL_MSEC:
			_last_tick_msec = now
			var audio: Variant = _ui.get("_audio")
			if audio is Object and (audio as Object).has_method("sfx"):
				(audio as Object).call("sfx", "type_tick", 0.06, -12.0)


func _finish_current_page() -> void:
	_kill_tweens()
	_body.visible_ratio = 1.0
	_on_reveal_complete()


func _on_reveal_complete() -> void:
	_typing = false
	if _page_idx >= _pages.size() - 1:
		_next_indicator.visible = true
		_start_blink()
		if not _done:
			_done = true
			finished.emit()
	else:
		_next_indicator.visible = true
		_start_blink()


func _update_footer() -> void:
	var total := _pages.size()
	_page_label.text = "%d / %d" % [_page_idx + 1, total] if total > 1 else ""
	_footer_row.visible = true


func _mark_current_page_read(idx: int) -> void:
	if _ui != null and _ui.has_method("_mark_page_read"):
		_ui.call("_mark_page_read", idx)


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


func _kill_tweens() -> void:
	if _type_tween != null and _type_tween.is_valid():
		_type_tween.kill()
	if _wait_tween != null and _wait_tween.is_valid():
		_wait_tween.kill()


func _on_box_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press_pos = mb.position
			elif mb.position.distance_to(_press_pos) < 18.0:
				advance_or_finish()
				accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_press_pos = st.position
		elif st.position.distance_to(_press_pos) < 24.0:
			advance_or_finish()
			accept_event()
