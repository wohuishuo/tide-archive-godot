class_name UiChoiceList
extends VBoxContainer
## Ornate choice cards with skill probability chips, investigation tool badges, lock reasons, and staggered motion.

var _buttons: Array[Button] = []


func get_choice_buttons() -> Array[Button]:
	return _buttons


func render(ui: Object, session: StorySession, motion: bool) -> void:
	_clear_children()
	_buttons.clear()
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if session == null:
		return

	var entries := _resolve_visible_choices(session)
	var consumed_count := 0
	var shown_idx := 0

	for raw_entry: Variant in entries:
		if not raw_entry is Dictionary:
			continue
		var entry: Dictionary = raw_entry
		if bool(entry.get("consumed", false)):
			consumed_count += 1
			continue

		var choice: Dictionary = entry.get("choice", entry) if entry.get("choice") is Dictionary else entry
		var choice_index := int(entry.get("index", shown_idx))
		var unlocked := bool(entry.get("available", session.available(choice)))
		var reasons := _resolve_reasons(session, entry, choice)
		if not reasons.is_empty():
			unlocked = false

		var card := _build_choice_card(ui, session, choice, choice_index, unlocked, reasons, shown_idx)
		add_child(card)
		if motion and is_inside_tree():
			_animate_entrance(card, shown_idx)
		shown_idx += 1

	if consumed_count > 0:
		var footer := PanelContainer.new()
		footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0e0d10cc"), Color("#342c24"), 1, 3, 12, 6))
		var lbl := Label.new()
		lbl.text = "已完成 %d 项行动（见笔记·时间线）" % consumed_count
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
		lbl.add_theme_font_size_override("font_size", 13)
		footer.add_child(lbl)
		add_child(footer)


func _build_choice_card(ui: Object, session: StorySession, choice: Dictionary, index: int, unlocked: bool, reasons: PackedStringArray, display_order: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border_col := UiThemeBuilder.BRASS if unlocked else Color("#4a2426")
	var bg_col := Color("#131017eb") if unlocked else Color("#0e0c10dd")
	card.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(bg_col, border_col, 1, 4, 10, 8))

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)

	var options := _resolve_check_options(session, choice)
	var default_slot := 0
	if not options.is_empty() and options[0] is Dictionary:
		default_slot = int(options[0].get("slot", 0))

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.disabled = not unlocked
	btn.custom_minimum_size.y = 48
	btn.set_meta("choice_index", index)
	btn.set_meta("choice_slot", default_slot)

	var label_text := str(choice.get("label", ""))
	if display_order < 9 and not _is_portrait(ui):
		label_text = "%02d   %s" % [display_order + 1, label_text]
	btn.text = label_text
	btn.tooltip_text = "\n".join(reasons) if not unlocked else str(choice.get("label", ""))
	btn.add_theme_font_size_override("font_size", 17)

	var lead_icon := UiThemeBuilder.icon_texture("lock" if not unlocked else ("check" if not options.is_empty() else "clue" if choice.has("deduce") else ""))
	if lead_icon != null:
		btn.icon = lead_icon

	UiThemeBuilder.style_button(btn, "primary" if (unlocked and choice.has("deduce")) else "chip", 12, 8)
	btn.pressed.connect(_on_choose_pressed.bind(ui, index, default_slot))
	col.add_child(btn)
	_buttons.append(btn)

	# Metadata chips row: single skill option, time cost, required clue, matching investigation tools.
	var meta_flow := HFlowContainer.new()
	meta_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_flow.add_theme_constant_override("h_separation", 6)
	meta_flow.add_theme_constant_override("v_separation", 4)

	if options.size() == 1 and options[0] is Dictionary:
		var opt: Dictionary = options[0]
		var opt_text := _format_check_chip(session, opt)
		var chk_dict: Dictionary = opt.get("_check", {}) if opt.get("_check") is Dictionary else {}
		var dice := int(opt.get("dice", chk_dict.get("dice", 0)))
		if dice > 0:
			opt_text += " · 奖%d" % dice
		elif dice < 0:
			opt_text += " · 罚%d" % absi(dice)
		_add_chip(meta_flow, opt_text, UiThemeBuilder.BRASS_BRIGHT, Color("#241b14"))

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

	if meta_flow.get_child_count() > 0:
		col.add_child(meta_flow)

	# Multi-skill inline selectable chips (e.g. "闪避 55% · 潜行 40% · 话术 30%")
	if options.size() > 1:
		var skill_row := HFlowContainer.new()
		skill_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		skill_row.add_theme_constant_override("h_separation", 6)
		skill_row.add_theme_constant_override("v_separation", 6)
		col.add_child(skill_row)

		for opt_i in options.size():
			var opt_var: Variant = options[opt_i]
			if not opt_var is Dictionary:
				continue
			var opt: Dictionary = opt_var
			var slot := int(opt.get("slot", opt_i))
			var chip_btn := Button.new()
			chip_btn.text = _format_check_chip(session, opt)
			chip_btn.custom_minimum_size.y = 48 if _is_portrait(ui) else 36
			chip_btn.disabled = not unlocked
			chip_btn.add_theme_font_size_override("font_size", 14)
			var chip_icon := UiThemeBuilder.icon_texture("check")
			if chip_icon != null:
				chip_btn.icon = chip_icon
			UiThemeBuilder.style_button(chip_btn, "chip", 10, 4)
			chip_btn.pressed.connect(_on_choose_pressed.bind(ui, index, slot))
			skill_row.add_child(chip_btn)

	if not unlocked and not reasons.is_empty():
		var reason_lbl := Label.new()
		reason_lbl.text = "未解锁：" + "；".join(reasons)
		reason_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reason_lbl.add_theme_color_override("font_color", Color("#d87878"))
		reason_lbl.add_theme_font_size_override("font_size", 13)
		col.add_child(reason_lbl)

	return card


func _add_chip(parent: Container, text: String, fg: Color, bg: Color, icon_name: String = "") -> void:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(bg, fg.darkened(0.3), 1, 3, 8, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	pill.add_child(row)

	if not icon_name.is_empty():
		var tex := UiThemeBuilder.icon_texture(icon_name)
		if tex != null:
			var icon := TextureRect.new()
			icon.texture = tex
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(13, 13)
			row.add_child(icon)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", fg)
	lbl.add_theme_font_size_override("font_size", 12)
	row.add_child(lbl)
	parent.add_child(pill)


func _animate_entrance(card: PanelContainer, order: int) -> void:
	card.modulate.a = 0.0
	var delay := minf(float(order) * 0.045, 0.36)
	var tw := create_tween().bind_node(card)
	tw.tween_interval(delay)
	tw.tween_property(card, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if card.get_child_count() > 0:
		var inner := card.get_child(0) as Control
		if inner != null:
			var rest_y := 8.0
			var box := card.get_theme_stylebox("panel")
			if box != null:
				rest_y = box.content_margin_top
			tw.parallel().tween_method(func(t: float) -> void:
				if is_instance_valid(inner):
					inner.position.y = rest_y + (1.0 - t) * 14.0
			, 0.0, 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func() -> void:
				if is_instance_valid(card):
					card.queue_sort()
			)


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


func _clear_children() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
