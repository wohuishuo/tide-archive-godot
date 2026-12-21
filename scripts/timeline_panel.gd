extends RefCounted
## Chronological timeline events, active timed tasks, and investigator action log modal.
## Styled as a cohesive dark-gothic archival folio with shared StyleBoxFlats (zero per-row allocs)
## and a stable thin brass scrollbar for flicker-free SmoothScroll playback.

const SessionScript = preload("res://scripts/story_session.gd")

const LEVEL_NAMES := {
	"critical": "大成功",
	"extreme": "极难成功",
	"hard": "困难成功",
	"regular": "常规成功",
	"fail": "失败",
	"fumble": "大失败",
}


static func show(ui: Object) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var session: Object = ui._session
	if session == null:
		return
	var clock_on := bool(session.clock_enabled())
	var clock_str := str(session.clock_text()) if clock_on else ""
	var subtitle := "当前时刻 %s · 按时间顺序记录限时任务与行动足迹" % clock_str if clock_on else "按时间顺序记录事件与调查足迹"
	var body: VBoxContainer = ui._open_modal("时间线与限时任务", subtitle)
	if body == null:
		return

	var is_port: bool = ui._portrait == true
	var vp_w := 720.0
	if ui is Control and (ui as Control).is_inside_tree():
		vp_w = (ui as Control).get_viewport_rect().size.x
	var narrow := is_port and vp_w > 0.0 and vp_w < 620.0
	_style_modal_folio(ui, body, narrow)
	_style_modal_scrollbar(ui)
	body.add_theme_constant_override("separation", 10)

	# Shared StyleBoxFlats across all cards in this modal open (zero per-row allocations)
	var card_even := _make_row_box(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.HAIRLINE, 0, Color.TRANSPARENT)
	var card_odd := _make_row_box(UiThemeBuilder.SURFACE_ELEVATED, UiThemeBuilder.HAIRLINE, 0, Color.TRANSPARENT)
	var event_even := _make_row_box(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.HAIRLINE, 3, UiThemeBuilder.BRASS)
	var event_odd := _make_row_box(UiThemeBuilder.SURFACE_ELEVATED, UiThemeBuilder.HAIRLINE, 3, UiThemeBuilder.BRASS_BRIGHT)
	var clock_sb := UiThemeBuilder.flat_box(Color("#18131beb"), UiThemeBuilder.BRASS, 1, 2, 16, 12)
	var task_sb := _make_row_box(UiThemeBuilder.SURFACE_ELEVATED, UiThemeBuilder.BRASS, 3, UiThemeBuilder.BRASS_BRIGHT)
	var task_warn_sb := _make_row_box(Color("#241116eb"), UiThemeBuilder.CRIMSON, 3, ui.DANGER)
	var serif := UiThemeBuilder.ui_font(ui, true)

	var story: Dictionary = session.story if session.get("story") is Dictionary else {}
	if clock_on:
		var clock_card := PanelContainer.new()
		clock_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clock_card.add_theme_stylebox_override("panel", clock_sb)
		body.add_child(clock_card)
		var clock_row: HBoxContainer = ui._row(10)
		clock_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clock_card.add_child(clock_row)
		var time_label: Label = ui._wrap("当前钟面时间 · " + clock_str, UiThemeBuilder.BRASS_BRIGHT, 22 if is_port else 20)
		if serif != null:
			time_label.add_theme_font_override("font", serif)
		time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clock_row.add_child(time_label)
		if story.has("time_limit") and not (story.get("timed_tasks") is Array and not (story.get("timed_tasks") as Array).is_empty()):
			var elapsed := int(session.get("elapsed_minutes")) if session.get("elapsed_minutes") != null else 0
			var limit := int(story.get("time_limit", 0))
			var remaining := limit - elapsed
			var limit_color: Color = ui.DANGER if remaining <= 15 else UiThemeBuilder.MUTED
			clock_row.add_child(ui._label("已用 %d / %d 分钟" % [elapsed, limit], 19 if is_port else 18, limit_color))

	var tasks: Array = session.active_tasks() if session.has_method("active_tasks") else []
	if not tasks.is_empty():
		body.add_child(ui._label("进行中的限时任务", 22 if is_port else 20, UiThemeBuilder.BRASS_BRIGHT, true))
		for t: Variant in tasks:
			if not t is Dictionary:
				continue
			var td := t as Dictionary
			var warn := bool(td.get("warning", false))
			var tcard := PanelContainer.new()
			tcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tcard.add_theme_stylebox_override("panel", task_warn_sb if warn else task_sb)
			body.add_child(tcard)
			var txt := "%s · 剩余 %d 分钟（截止 %s）" % [str(td.get("title", "")), int(td.get("remaining", 0)), str(td.get("deadline_text", ""))]
			tcard.add_child(ui._wrap(txt, ui.DANGER if warn else UiThemeBuilder.PARCHMENT, 21 if is_port else 19))

	body.add_child(ui._label("时间线大事记", 22 if is_port else 20, UiThemeBuilder.BRASS_BRIGHT, true))
	var raw_log: Variant = session.get("timeline_log")
	var events: Array = raw_log if raw_log is Array else []
	if events.is_empty():
		body.add_child(ui._wrap("当前尚未触发额外的时间线事件。", UiThemeBuilder.MUTED, 20 if is_port else 18))
	else:
		var ev_idx := 0
		for ev: Variant in events:
			_render_timeline_event(ui, body, ev, event_even if (ev_idx % 2 == 0) else event_odd, serif, is_port)
			ev_idx += 1

	body.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.85)))
	var history: Array = session.get("history") if session.get("history") is Array else []
	body.add_child(ui._label("行动记录（%d 步）" % history.size(), 22 if is_port else 20, UiThemeBuilder.BRASS_BRIGHT, true))
	if history.is_empty():
		body.add_child(ui._wrap("尚未选择任何调查行动。", UiThemeBuilder.MUTED, 20 if is_port else 18))
	else:
		var contacts := _contact_map(story)
		var start_idx := maxi(0, history.size() - 60)
		if start_idx > 0:
			body.add_child(ui._wrap("（仅显示最近 60 步记录，早期 %d 步已归档）" % start_idx, UiThemeBuilder.MUTED, 18))
		for index in range(start_idx, history.size()):
			var entry: Variant = history[index]
			if entry is Dictionary:
				_render_history_entry(ui, body, session, entry, index, contacts, card_even if (index % 2 == 0) else card_odd, is_port)

	var safe := UiAaaAssets.safe_insets(body, 28.0 if is_port else 12.0, 0.0)
	var foot_pad := Control.new()
	foot_pad.custom_minimum_size.y = maxf(16.0, float(safe.get("bottom", 24.0)))
	foot_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(foot_pad)


static func _make_row_box(bg: Color, line_col: Color, accent_w: int, accent_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg.r, bg.g, bg.b, 0.88)
	sb.border_color = accent_col if accent_w > 0 else line_col
	sb.border_width_left = accent_w
	sb.border_width_bottom = 1
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


static func _render_timeline_event(ui: Object, body: VBoxContainer, ev: Variant, card_sb: StyleBoxFlat, serif: Font, is_port: bool) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", card_sb)
	body.add_child(card)
	var col: VBoxContainer = ui._column(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(col)

	if ev is Dictionary:
		var at := str(ev.get("at", ev.get("clock", ""))).strip_edges()
		var title := str(ev.get("title", "时间线事件"))
		var header := "[%s] %s" % [at, title] if not at.is_empty() else title
		var hdr_lbl: Label = ui._wrap(header, UiThemeBuilder.BRASS_BRIGHT, 21 if is_port else 19)
		if serif != null:
			hdr_lbl.add_theme_font_override("font", serif)
		col.add_child(hdr_lbl)
		var text := str(ev.get("text", ev.get("description", ""))).strip_edges()
		if not text.is_empty():
			col.add_child(ui._wrap(text, UiThemeBuilder.PARCHMENT, 20 if is_port else 18))
	else:
		col.add_child(ui._wrap(str(ev), UiThemeBuilder.PARCHMENT, 20 if is_port else 18))


static func _render_history_entry(ui: Object, body: VBoxContainer, session: Object, entry: Dictionary, index: int, contacts: Dictionary, card_sb: StyleBoxFlat, is_port: bool) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", card_sb)
	body.add_child(card)
	var col: VBoxContainer = ui._column(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(col)

	var clock_tag := str(entry.get("clock", "")).strip_edges()
	var prefix := "[%s] " % clock_tag if not clock_tag.is_empty() else ""
	var scene_title := str(entry.get("title", ""))
	var choice_text := str(entry.get("choice", ""))
	var headline := "%02d. %s%s → %s" % [index + 1, prefix, scene_title, choice_text]
	col.add_child(ui._wrap(headline, UiThemeBuilder.PARCHMENT, 20 if is_port else 18))

	var roll_raw: Variant = entry.get("roll")
	if roll_raw is Dictionary and not roll_raw.is_empty():
		var roll_val := int(roll_raw.get("roll", 0))
		var threshold := int(roll_raw.get("threshold", 0))
		var success := bool(roll_raw.get("success", false))
		var skill_key := str(roll_raw.get("skill", ""))
		var skill_name := _skill_display(session, skill_key)
		var level_key := str(roll_raw.get("level", ""))
		var level_name: String = LEVEL_NAMES.get(level_key, "成功" if success else "失败")
		var roll_line := "检定 · %s %02d / %02d（%s）" % [skill_name, roll_val, threshold, level_name]
		if int(roll_raw.get("luck_spent", 0)) > 0:
			roll_line += " · 消耗幸运 %d" % int(roll_raw.get("luck_spent", 0))
		if bool(roll_raw.get("pushed", false)):
			roll_line += " · 孤注一掷"
		col.add_child(ui._wrap(roll_line, ui.GOOD if success else ui.DANGER, 19 if is_port else 17))

	var damage_raw: Variant = entry.get("damage")
	if damage_raw is Dictionary and not damage_raw.is_empty():
		var applied := int(damage_raw.get("applied", 0))
		var blocked := int(damage_raw.get("blocked", 0))
		var dmg_line := "受伤 · 生命 −%d" % applied if applied > 0 else "护具抵消了全部伤害"
		if applied > 0 and blocked > 0:
			dmg_line += "（护具抵消 %d）" % blocked
		col.add_child(ui._wrap(dmg_line, ui.DANGER if applied > 0 else ui.GOOD, 19 if is_port else 17))
	elif (damage_raw is int or damage_raw is float) and int(damage_raw) > 0:
		col.add_child(ui._wrap("受伤 · 生命 −%d" % int(damage_raw), ui.DANGER, 19 if is_port else 17))

	var healed := int(entry.get("healed", 0))
	if healed > 0:
		col.add_child(ui._wrap("治疗恢复 · 生命 +%d" % healed, ui.GOOD, 19 if is_port else 17))

	var push_san := int(entry.get("push_sanity_loss", 0))
	if push_san > 0:
		col.add_child(ui._wrap("孤注一掷代价 · 理智 −%d" % push_san, ui.DANGER, 19 if is_port else 17))

	var trust_raw: Variant = entry.get("trust")
	if trust_raw is Dictionary and not trust_raw.is_empty():
		var parts := PackedStringArray()
		for contact_id: Variant in trust_raw:
			var cid := str(contact_id)
			var delta := int(trust_raw[contact_id])
			parts.append("%s %+d" % [str(contacts.get(cid, cid)), delta])
		col.add_child(ui._wrap("证人信任 · " + "，".join(parts), UiThemeBuilder.BRASS_BRIGHT, 19 if is_port else 17))

	var ded_raw: Variant = entry.get("deduction")
	if ded_raw is Dictionary and not ded_raw.is_empty():
		col.add_child(ui._wrap("推论成立 · " + str(ded_raw.get("title", "")), ui.GOOD, 19 if is_port else 17))
	elif ded_raw is String and not ded_raw.is_empty():
		col.add_child(ui._wrap("推论成立 · " + ded_raw, ui.GOOD, 19 if is_port else 17))

	if not str(entry.get("equipment", "")).is_empty():
		col.add_child(ui._wrap("切换装备 · " + str(entry.get("equipment")), UiThemeBuilder.MUTED, 19 if is_port else 17))
	if not str(entry.get("taken", "")).is_empty():
		col.add_child(ui._wrap("收入随身包 · " + str(entry.get("taken")), UiThemeBuilder.MUTED, 19 if is_port else 17))


static func _skill_display(session: Object, key: String) -> String:
	if session != null and session.has_method("skill_label"):
		var label := str(session.skill_label(key)).strip_edges()
		if not label.is_empty():
			return label
	if key == "sanity":
		return "理智"
	return str(SessionScript.SKILL_NAMES.get(key, key))


static func _contact_map(story: Dictionary) -> Dictionary:
	var result := {}
	for contact: Variant in story.get("contacts", []):
		if contact is Dictionary:
			result[str(contact.get("id", ""))] = str(contact.get("name", contact.get("id", "")))
	return result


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
