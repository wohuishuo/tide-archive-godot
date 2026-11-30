class_name UiChoiceList
extends VBoxContainer
## Centered floating Galgame choice cards with ui_choice_card.png, >=96px height, >=26px labels, 2nd-row skill tooltips, investigated badges & confirmation.

var _buttons: Array[Button] = []
var _card_pool: Array[Dictionary] = []
var _footer_panel: PanelContainer
var _footer_label: Label


func get_choice_buttons() -> Array[Button]:
	return _buttons


func render(ui: Object, session: StorySession, motion: bool) -> void:
	_buttons.clear()
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if session == null:
		_hide_pool_from(0)
		if is_instance_valid(_footer_panel):
			_footer_panel.visible = false
		return

	var entries := _resolve_visible_choices(session)
	var shown_idx := 0
	var investigated_count := 0

	for raw_entry: Variant in entries:
		if not raw_entry is Dictionary:
			continue
		var entry: Dictionary = raw_entry
		var choice: Dictionary = entry.get("choice", entry) if entry.get("choice") is Dictionary else entry
		var choice_index := int(entry.get("index", shown_idx))
		var investigated := bool(entry.get("investigated", entry.get("consumed", false)))
		var repeat_hint := str(entry.get("repeat_hint", ""))
		if investigated:
			investigated_count += 1
		var unlocked := bool(entry.get("available", session.available(choice)))
		var reasons := _resolve_reasons(session, entry, choice)
		if not reasons.is_empty():
			unlocked = false

		var slot_data := _acquire_card(shown_idx)
		_bind_choice_card(slot_data, ui, session, choice, choice_index, unlocked, investigated, repeat_hint, reasons, shown_idx)
		var card := slot_data["card"] as PanelContainer
		card.visible = true
		if motion and DisplayServer.get_name() != "headless" and is_inside_tree():
			_animate_entrance(card, shown_idx)
		else:
			card.modulate.a = 1.0
		shown_idx += 1

	_hide_pool_from(shown_idx)
	_update_footer(investigated_count)


func _acquire_card(pool_idx: int) -> Dictionary:
	while _card_pool.size() <= pool_idx:
		var slot_data := _create_pooled_card()
		_card_pool.append(slot_data)
		add_child(slot_data["card"])
		if is_instance_valid(_footer_panel):
			move_child(_footer_panel, get_child_count() - 1)
	return _card_pool[pool_idx]


func _hide_pool_from(start_idx: int) -> void:
	for i in range(start_idx, _card_pool.size()):
		var card := _card_pool[i]["card"] as PanelContainer
		if is_instance_valid(card):
			card.visible = false


func _create_pooled_card() -> Dictionary:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 96.0
	card.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("choice_card"))

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)

	var top_row := HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 8)
	col.add_child(top_row)

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.custom_minimum_size.y = 54.0
	btn.add_theme_font_size_override("font_size", 26)
	UiThemeBuilder.style_button(btn, "transparent", 8, 4)
	top_row.add_child(btn)

	var inv_badge := PanelContainer.new()
	inv_badge.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#151814ee"), UiThemeBuilder.BRASS, 1, 4, 8, 4))
	inv_badge.visible = false
	inv_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(inv_badge)

	var inv_row := HBoxContainer.new()
	inv_row.add_theme_constant_override("separation", 4)
	inv_badge.add_child(inv_row)
	var inv_tex := UiThemeBuilder.icon_texture("investigated")
	if inv_tex != null:
		var inv_icon := TextureRect.new()
		inv_icon.texture = inv_tex
		inv_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		inv_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		inv_icon.custom_minimum_size = Vector2(18, 18)
		inv_row.add_child(inv_icon)
	var inv_lbl := Label.new()
	inv_lbl.text = "已调查 ✓"
	inv_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	inv_lbl.add_theme_font_size_override("font_size", 16)
	inv_row.add_child(inv_lbl)

	var meta_flow := HFlowContainer.new()
	meta_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_flow.add_theme_constant_override("h_separation", 8)
	meta_flow.add_theme_constant_override("v_separation", 6)
	col.add_child(meta_flow)

	var skill_row := HFlowContainer.new()
	skill_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_row.add_theme_constant_override("h_separation", 8)
	skill_row.add_theme_constant_override("v_separation", 6)
	col.add_child(skill_row)

	var reason_lbl := Label.new()
	reason_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason_lbl.add_theme_color_override("font_color", Color("#e58a8a"))
	reason_lbl.add_theme_font_size_override("font_size", 16)
	reason_lbl.visible = false
	col.add_child(reason_lbl)

	return {
		"card": card,
		"btn": btn,
		"inv_badge": inv_badge,
		"meta_flow": meta_flow,
		"skill_row": skill_row,
		"reason_lbl": reason_lbl,
		"bound_cb": Callable(),
	}


func _bind_choice_card(slot_data: Dictionary, ui: Object, session: StorySession, choice: Dictionary, index: int, unlocked: bool, investigated: bool, repeat_hint: String, reasons: PackedStringArray, display_order: int) -> void:
	var card := slot_data["card"] as PanelContainer
	var btn := slot_data["btn"] as Button
	var inv_badge := slot_data["inv_badge"] as PanelContainer
	var meta_flow := slot_data["meta_flow"] as HFlowContainer
	var skill_row := slot_data["skill_row"] as HFlowContainer
	var reason_lbl := slot_data["reason_lbl"] as Label

	card.modulate = Color(0.86, 0.84, 0.80, 0.94) if investigated else Color.WHITE
	if not unlocked:
		card.modulate = Color(0.68, 0.60, 0.60, 0.88)

	var options := _resolve_check_options(session, choice)
	var default_slot := 0
	if not options.is_empty() and options[0] is Dictionary:
		default_slot = int(options[0].get("slot", 0))

	btn.disabled = not unlocked
	btn.set_meta("choice_index", index)
	btn.set_meta("choice_slot", default_slot)
	btn.set_meta("investigated", investigated)

	var label_text := str(choice.get("label", ""))
	if display_order < 9 and not _is_portrait(ui):
		label_text = "%02d   %s" % [display_order + 1, label_text]
	btn.text = label_text
	btn.tooltip_text = "\n".join(reasons) if not unlocked else (repeat_hint if investigated and not repeat_hint.is_empty() else str(choice.get("label", "")))
	btn.add_theme_font_size_override("font_size", 26)
	btn.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if (unlocked and choice.has("deduce")) else UiThemeBuilder.PARCHMENT)

	var lead_icon := UiThemeBuilder.icon_texture("lock" if not unlocked else ("check" if (not options.is_empty() and not investigated) else "clue" if choice.has("deduce") else ""))
	btn.icon = lead_icon

	var prev_cb: Variant = slot_data.get("bound_cb")
	if prev_cb is Callable and (prev_cb as Callable).is_valid() and btn.pressed.is_connected(prev_cb as Callable):
		btn.pressed.disconnect(prev_cb as Callable)
	var new_cb := _on_card_pressed.bind(ui, index, default_slot, investigated, repeat_hint)
	btn.pressed.connect(new_cb)
	slot_data["bound_cb"] = new_cb
	_buttons.append(btn)

	inv_badge.visible = investigated

	_clear_flow(meta_flow)
	_clear_flow(skill_row)

	if not investigated and options.size() == 1 and options[0] is Dictionary:
		var opt: Dictionary = options[0]
		var opt_text := _format_check_chip(session, opt)
		var chk_dict: Dictionary = opt.get("_check", {}) if opt.get("_check") is Dictionary else {}
		var dice := int(opt.get("dice", chk_dict.get("dice", 0)))
		if dice > 0:
			opt_text += " · 奖%d" % dice
		elif dice < 0:
			opt_text += " · 罚%d" % absi(dice)
		var sk_key := str(opt.get("skill", ""))
		_add_chip(meta_flow, opt_text, UiThemeBuilder.BRASS_BRIGHT, Color("#241b14"), "check", UiThemeBuilder.skill_tooltip(sk_key))

	var minutes := int(choice.get("minutes", 0))
	if minutes > 0:
		_add_chip(meta_flow, "%d 分钟" % minutes, UiThemeBuilder.MUTED, Color("#18151d"), "clock")

	var req_clues := _required_clues_list(choice)
	for clue: String in req_clues:
		var has_clue := session.clues.has(clue)
		_add_chip(
			meta_flow,
			"线索：%s" % clue,
			UiThemeBuilder.TEAL.lightened(0.35) if has_clue else UiThemeBuilder.CRIMSON_BRIGHT,
			Color("#101b1d") if has_clue else Color("#241013"),
			"clue" if has_clue else "lock"
		)

	var tools := _resolve_matching_tools(session, options)
	for tool: Variant in tools:
		var tool_text := _format_tool_badge(tool)
		if not tool_text.is_empty():
			_add_chip(meta_flow, tool_text, UiThemeBuilder.TEAL.lightened(0.45), Color("#102224"), "gear")

	meta_flow.visible = meta_flow.get_child_count() > 0

	if not investigated and options.size() > 1:
		for opt_i in options.size():
			var opt_var: Variant = options[opt_i]
			if not opt_var is Dictionary:
				continue
			var opt: Dictionary = opt_var
			var slot := int(opt.get("slot", opt_i))
			var sk_key := str(opt.get("skill", ""))
			var chip_btn := Button.new()
			chip_btn.text = _format_check_chip(session, opt)
			chip_btn.tooltip_text = UiThemeBuilder.skill_tooltip(sk_key)
			chip_btn.custom_minimum_size.y = 54 if _is_portrait(ui) else 42
			chip_btn.disabled = not unlocked
			chip_btn.add_theme_font_size_override("font_size", 18)
			var chip_icon := UiThemeBuilder.icon_texture("check")
			if chip_icon != null:
				chip_btn.icon = chip_icon
			UiThemeBuilder.style_button(chip_btn, "chip", 12, 6)
			chip_btn.pressed.connect(_on_card_pressed.bind(ui, index, slot, false, ""))
			skill_row.add_child(chip_btn)

	skill_row.visible = skill_row.get_child_count() > 0

	if not unlocked and not reasons.is_empty():
		reason_lbl.text = "未解锁：" + "；".join(reasons)
		reason_lbl.visible = true
	else:
		reason_lbl.visible = false


func _on_card_pressed(ui: Object, index: int, slot: int, investigated: bool, repeat_hint: String) -> void:
	if investigated:
		var audio: Variant = ui.get("_audio") if ui != null else null
		if audio is Object and (audio as Object).has_method("sfx"):
			(audio as Object).call("sfx", "investigated")
		_show_repeat_confirm(ui, index, repeat_hint)
		return
	_on_choose_pressed(ui, index, slot)


func _show_repeat_confirm(ui: Object, index: int, repeat_hint: String) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var msg := repeat_hint.strip_edges()
	if msg.is_empty():
		msg = "这里已经调查过了"
	if not msg.ends_with("。") and not msg.ends_with("？"):
		msg += "。"
	msg += "确定再调查一次？"

	var body: VBoxContainer = ui.call("_open_modal", "再次调查确认", "", false, "", true)
	if body == null:
		return
	var is_port := _is_portrait(ui)
	var btn_h := 88.0 if is_port else 50.0
	body.add_child(ui.call("_wrap", msg, UiThemeBuilder.PARCHMENT, 26))

	var yes_btn: Button = ui.call("_button", "确定再调查", func() -> void:
		if ui.has_method("_close_modal"):
			ui.call("_close_modal", false)
		if ui.has_method("_repeat_choice"):
			ui.call("_repeat_choice", index)
	, "primary")
	yes_btn.custom_minimum_size.y = btn_h
	yes_btn.add_theme_font_size_override("font_size", 24)
	body.add_child(yes_btn)

	var no_btn: Button = ui.call("_button", "返回选择", func() -> void:
		if ui.has_method("_close_modal"):
			ui.call("_close_modal")
	, "quiet")
	no_btn.custom_minimum_size.y = btn_h
	no_btn.add_theme_font_size_override("font_size", 24)
	body.add_child(no_btn)


func _update_footer(investigated_count: int) -> void:
	if investigated_count <= 0:
		if is_instance_valid(_footer_panel):
			_footer_panel.visible = false
		return
	if not is_instance_valid(_footer_panel):
		_footer_panel = PanelContainer.new()
		_footer_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_footer_panel.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0e0d10cc"), Color("#342c24"), 1, 3, 12, 6))
		_footer_label = Label.new()
		_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_footer_label.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
		_footer_label.add_theme_font_size_override("font_size", 16)
		_footer_panel.add_child(_footer_label)
		add_child(_footer_panel)
	_footer_label.text = "含 %d 项已调查地点（点击可复查上次记录，不重新骰点）" % investigated_count
	_footer_panel.visible = true
	move_child(_footer_panel, get_child_count() - 1)


func _add_chip(parent: Container, text: String, fg: Color, bg: Color, icon_name: String = "", tooltip: String = "") -> void:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(bg, fg.darkened(0.3), 1, 4, 10, 4))
	if not tooltip.is_empty():
		pill.tooltip_text = tooltip
		pill.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)

	if not icon_name.is_empty():
		var tex := UiThemeBuilder.icon_texture(icon_name)
		if tex != null:
			var icon := TextureRect.new()
			icon.texture = tex
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(16, 16)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", fg)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)
	parent.add_child(pill)


func _animate_entrance(card: PanelContainer, order: int) -> void:
	card.modulate.a = 0.0
	var delay := minf(float(order) * 0.04, 0.28)
	var tw := create_tween().bind_node(card)
	tw.tween_interval(delay)
	tw.tween_property(card, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_choose_pressed(ui: Object, index: int, slot: int) -> void:
	UiThemeBuilder.play_ui_sfx(ui, "ui_click")
	if ui == null or not ui.has_method("_choose"):
		return
	var arity := _method_arity(ui, "_choose")
	if arity >= 2:
		ui.call("_choose", index, slot)
	else:
		ui.call("_choose", index)


func _resolve_visible_choices(session: StorySession) -> Array:
	if session.has_method("visible_choices"):
		var raw: Variant = session.call("visible_choices")
		if raw is Array:
			return raw
	var fallback: Array = []
	var choices: Array = session.current().get("choices", [])
	for i in choices.size():
		var c: Variant = choices[i]
		if c is Dictionary:
			fallback.append({
				"index": i,
				"choice": c,
				"consumed": false,
				"investigated": false,
				"available": session.available(c),
				"reasons": session.lock_reasons(c),
			})
	return fallback


func _resolve_reasons(session: StorySession, entry: Dictionary, choice: Dictionary) -> PackedStringArray:
	for key: String in ["reasons", "lock_reasons"]:
		var raw: Variant = entry.get(key)
		if raw is PackedStringArray:
			return raw
		if raw is Array:
			var arr := PackedStringArray()
			for r: Variant in raw:
				arr.append(str(r))
			return arr
	return session.lock_reasons(choice)


func _resolve_check_options(session: StorySession, choice: Dictionary) -> Array:
	if session.has_method("check_options"):
		var raw: Variant = session.call("check_options", choice)
		if raw is Array:
			return raw
	var check_var: Variant = choice.get("check", {})
	if not check_var is Dictionary or (check_var as Dictionary).is_empty():
		return []
	var chk: Dictionary = check_var
	var out: Array = []
	out.append(_fallback_option(session, chk, 0))
	var alts: Variant = chk.get("alternatives", [])
	if alts is Array:
		for i in (alts as Array).size():
			var alt: Variant = (alts as Array)[i]
			if alt is Dictionary:
				out.append(_fallback_option(session, alt as Dictionary, i + 1))
	return out


func _fallback_option(session: StorySession, chk: Dictionary, slot: int) -> Dictionary:
	var skill := str(chk.get("skill", "observe"))
	var threshold := session.check_threshold(chk) if session.has_method("check_threshold") else 50
	return {
		"slot": slot,
		"skill": skill,
		"label": UiThemeBuilder.skill_label(session, skill),
		"threshold": threshold,
		"chance": threshold,
		"dice": int(chk.get("dice", 0)),
	}


func _format_check_chip(session: StorySession, opt: Dictionary) -> String:
	var skill_key := str(opt.get("skill", ""))
	var title := str(opt.get("label", opt.get("skill_name", "")))
	if title.is_empty():
		title = UiThemeBuilder.skill_label(session, skill_key)
	var pct := -1
	if opt.has("chance"):
		pct = int(opt["chance"])
	elif opt.has("percent"):
		pct = int(opt["percent"])
	elif opt.has("probability"):
		var p := float(opt["probability"])
		pct = roundi(p * 100.0) if p <= 1.0 else roundi(p)
	elif opt.has("threshold"):
		pct = int(opt["threshold"])
	return "%s %d%%" % [title, pct] if pct >= 0 else title


func _resolve_matching_tools(session: StorySession, options: Array) -> Array:
	if not session.has_method("matching_tools") or options.is_empty():
		return []
	var seen_skills := {}
	var seen_tools := {}
	var out: Array = []
	for opt_var: Variant in options:
		if not opt_var is Dictionary:
			continue
		var skill := str((opt_var as Dictionary).get("skill", "")).strip_edges()
		if skill.is_empty() or seen_skills.has(skill):
			continue
		seen_skills[skill] = true
		var raw: Variant = session.call("matching_tools", skill)
		if raw is Array:
			for tool_var: Variant in raw:
				if tool_var is Dictionary:
					var tid := str((tool_var as Dictionary).get("id", (tool_var as Dictionary).get("name", "")))
					if not seen_tools.has(tid):
						seen_tools[tid] = true
						out.append(tool_var)
	return out


func _format_tool_badge(tool: Variant) -> String:
	if tool is String:
		return tool
	if not tool is Dictionary:
		return ""
	var t: Dictionary = tool
	var name := str(t.get("name", t.get("title", "")))
	var effect := str(t.get("effect", t.get("badge", t.get("summary", ""))))
	if effect.is_empty():
		var saved := int(t.get("minutes_saved", 0))
		effect = "提档 · 省%d分" % saved if saved > 0 else "提档"
	if name.is_empty():
		return effect
	return "%s · %s" % [name, effect] if not effect.is_empty() else name


func _required_clues_list(choice: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var single := str(choice.get("requires", "")).strip_edges()
	if not single.is_empty():
		out.append(single)
	var all_var: Variant = choice.get("requires_all", [])
	if all_var is Array:
		for c: Variant in all_var:
			var s := str(c).strip_edges()
			if not s.is_empty() and not out.has(s):
				out.append(s)
	return out


func _method_arity(obj: Object, method_name: String) -> int:
	if obj == null:
		return 0
	for m: Dictionary in obj.get_method_list():
		if str(m.get("name", "")) == method_name:
			var args: Variant = m.get("args", [])
			return (args as Array).size() if args is Array else 0
	return 0


func _is_portrait(ui: Object) -> bool:
	if ui != null and ui.get("_portrait") is bool:
		return bool(ui.get("_portrait"))
	return true


func _clear_flow(container: Container) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _exit_tree() -> void:
	_buttons.clear()
	_card_pool.clear()
