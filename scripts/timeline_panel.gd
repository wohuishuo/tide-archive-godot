extends RefCounted
## Chronological timeline events, active timed tasks, and investigator action log modal.

const SessionScript = preload("res://scripts/story_session.gd")
const CARD_BG := Color("#121017eb")
const CLOCK_BG := Color("#18131beb")

const LEVEL_NAMES := {
	"critical": "大成功",
	"extreme": "极难成功",
	"hard": "困难成功",
	"regular": "常规成功",
	"fail": "失败",
	"fumble": "大失败",
}


static func show(ui: Object) -> void:
	var session: Object = ui._session
	var clock_on := bool(session.clock_enabled())
	var clock_str := str(session.clock_text()) if clock_on else ""
	var subtitle := "当前时刻 %s · 按时间顺序记录限时任务与行动足迹" % clock_str if clock_on else "按时间顺序记录事件与调查足迹"
	var body: VBoxContainer = ui._open_modal("时间线与限时任务", subtitle)

	var story: Dictionary = session.story if session.get("story") is Dictionary else {}
	if clock_on:
		var clock_card := PanelContainer.new()
		clock_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clock_card.add_theme_stylebox_override("panel", ui._box(CLOCK_BG, ui.ACCENT, 1, 6, 14, 10))
		body.add_child(clock_card)
		var clock_row: HBoxContainer = ui._row(10)
		clock_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clock_card.add_child(clock_row)
		var time_label: Label = ui._wrap("当前钟面时间 · " + clock_str, ui.ACCENT, 24)
		time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clock_row.add_child(time_label)
		if story.has("time_limit") and not (story.get("timed_tasks") is Array and not (story.get("timed_tasks") as Array).is_empty()):
			var elapsed := int(session.get("elapsed_minutes")) if session.get("elapsed_minutes") != null else 0
			var limit := int(story.get("time_limit", 0))
			var remaining := limit - elapsed
			var limit_color: Color = ui.DANGER if remaining <= 15 else ui.MUTED
			clock_row.add_child(ui._label("已用 %d / %d 分钟" % [elapsed, limit], 20, limit_color))

	var tasks: Array = session.active_tasks() if session.has_method("active_tasks") else []
	if not tasks.is_empty():
		body.add_child(ui._label("进行中的限时任务", 24, ui.ACCENT, true))
		for t: Variant in tasks:
			if not t is Dictionary:
				continue
			var td := t as Dictionary
			var warn := bool(td.get("warning", false))
			var tcard := PanelContainer.new()
			tcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tcard.add_theme_stylebox_override("panel", ui._box(Color("#241116eb") if warn else CARD_BG, ui.DANGER if warn else ui.ACCENT, 1, 6, 14, 10))
			body.add_child(tcard)
			var txt := "%s · 剩余 %d 分钟（截止 %s）" % [str(td.get("title", "")), int(td.get("remaining", 0)), str(td.get("deadline_text", ""))]
			tcard.add_child(ui._wrap(txt, ui.DANGER if warn else ui.INK, 24))

	body.add_child(ui._label("时间线大事记", 24, ui.ACCENT, true))
	var raw_log: Variant = session.get("timeline_log")
	var events: Array = raw_log if raw_log is Array else []
	if events.is_empty():
		body.add_child(ui._wrap("当前尚未触发额外的时间线事件。", ui.MUTED, 24))
	else:
		for ev: Variant in events:
			_render_timeline_event(ui, body, ev)

	body.add_child(ui._line())
	var history: Array = session.get("history") if session.get("history") is Array else []
	body.add_child(ui._label("行动记录（%d 步）" % history.size(), 24, ui.ACCENT, true))
	if history.is_empty():
		body.add_child(ui._wrap("尚未选择任何调查行动。", ui.MUTED, 24))
		return

	var contacts := _contact_map(story)
	for index in history.size():
		var entry: Variant = history[index]
		if entry is Dictionary:
			_render_history_entry(ui, body, session, entry, index, contacts)


static func _render_timeline_event(ui: Object, body: VBoxContainer, ev: Variant) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ui._box(CARD_BG, ui.EDGE, 1, 6, 14, 10))
	body.add_child(card)
	var col: VBoxContainer = ui._column(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(col)

	if ev is Dictionary:
		var at := str(ev.get("at", ev.get("clock", ""))).strip_edges()
		var title := str(ev.get("title", "时间线事件"))
		var header := "[%s] %s" % [at, title] if not at.is_empty() else title
		col.add_child(ui._wrap(header, ui.ACCENT, 24))
		var text := str(ev.get("text", ev.get("description", ""))).strip_edges()
		if not text.is_empty():
			col.add_child(ui._wrap(text, ui.INK, 24))
	else:
		col.add_child(ui._wrap(str(ev), ui.INK, 24))


static func _render_history_entry(ui: Object, body: VBoxContainer, session: Object, entry: Dictionary, index: int, contacts: Dictionary) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ui._box(CARD_BG, ui.EDGE, 1, 6, 14, 10))
	body.add_child(card)
	var col: VBoxContainer = ui._column(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(col)

	var clock_tag := str(entry.get("clock", "")).strip_edges()
	var prefix := "[%s] " % clock_tag if not clock_tag.is_empty() else ""
	var scene_title := str(entry.get("title", ""))
	var choice_text := str(entry.get("choice", ""))
	var headline := "%02d. %s%s → %s" % [index + 1, prefix, scene_title, choice_text]
	col.add_child(ui._wrap(headline, ui.INK, 24))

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
		col.add_child(ui._wrap(roll_line, ui.GOOD if success else ui.DANGER, 22))

	var damage_raw: Variant = entry.get("damage")
	if damage_raw is Dictionary and not damage_raw.is_empty():
		var applied := int(damage_raw.get("applied", 0))
		var blocked := int(damage_raw.get("blocked", 0))
		var dmg_line := "受伤 · 生命 −%d" % applied if applied > 0 else "护具抵消了全部伤害"
		if applied > 0 and blocked > 0:
			dmg_line += "（护具抵消 %d）" % blocked
		col.add_child(ui._wrap(dmg_line, ui.DANGER if applied > 0 else ui.GOOD, 22))
	elif (damage_raw is int or damage_raw is float) and int(damage_raw) > 0:
		col.add_child(ui._wrap("受伤 · 生命 −%d" % int(damage_raw), ui.DANGER, 22))

	var healed := int(entry.get("healed", 0))
	if healed > 0:
		col.add_child(ui._wrap("治疗恢复 · 生命 +%d" % healed, ui.GOOD, 22))

	var push_san := int(entry.get("push_sanity_loss", 0))
	if push_san > 0:
		col.add_child(ui._wrap("孤注一掷代价 · 理智 −%d" % push_san, ui.DANGER, 22))

	var trust_raw: Variant = entry.get("trust")
	if trust_raw is Dictionary and not trust_raw.is_empty():
		var parts := PackedStringArray()
		for contact_id: Variant in trust_raw:
			var cid := str(contact_id)
			var delta := int(trust_raw[contact_id])
			parts.append("%s %+d" % [str(contacts.get(cid, cid)), delta])
		col.add_child(ui._wrap("证人信任 · " + "，".join(parts), ui.ACCENT, 22))

	var ded_raw: Variant = entry.get("deduction")
	if ded_raw is Dictionary and not ded_raw.is_empty():
		col.add_child(ui._wrap("推论成立 · " + str(ded_raw.get("title", "")), ui.GOOD, 22))
	elif ded_raw is String and not ded_raw.is_empty():
		col.add_child(ui._wrap("推论成立 · " + ded_raw, ui.GOOD, 22))

	if not str(entry.get("equipment", "")).is_empty():
		col.add_child(ui._wrap("切换装备 · " + str(entry.get("equipment")), ui.MUTED, 22))
	if not str(entry.get("taken", "")).is_empty():
		col.add_child(ui._wrap("收入随身包 · " + str(entry.get("taken")), ui.MUTED, 22))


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
