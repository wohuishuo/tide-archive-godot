extends RefCounted
## Full CoC 7e investigator character sheet panel with occupation, cash, backstory, personal inventory, and skill tooltips.

const SessionScript = preload("res://scripts/story_session.gd")
const CARD_BG := Color("#121017eb")
const CELL_BG := Color("#15131be6")

const ATTRIBUTE_DEFS := [
	{"key": "str", "label": "力量 STR"},
	{"key": "con", "label": "体质 CON"},
	{"key": "siz", "label": "体型 SIZ"},
	{"key": "dex", "label": "敏捷 DEX"},
	{"key": "app", "label": "外貌 APP"},
	{"key": "int", "label": "智力 INT"},
	{"key": "pow", "label": "意志 POW"},
	{"key": "edu", "label": "教育 EDU"},
	{"key": "luck", "label": "幸运 LUCK"},
]

const CORE_ABILITY_DEFS := [
	{"key": "observe", "label": "观察", "default": 50},
	{"key": "reason", "label": "推理", "default": 50},
	{"key": "resolve", "label": "意志", "default": 50},
	{"key": "fight", "label": "斗殴", "default": 35},
	{"key": "agility", "label": "敏捷", "default": 50},
]

const EXT_SKILL_FALLBACK := [
	{"key": "spot_hidden", "label": "侦查", "default": 25},
	{"key": "listen", "label": "聆听", "default": 20},
	{"key": "library_use", "label": "图书馆使用", "default": 20},
	{"key": "occult", "label": "神秘学", "default": 5},
	{"key": "cthulhu_mythos", "label": "克苏鲁神话", "default": 0},
	{"key": "history", "label": "历史", "default": 5},
	{"key": "psychology", "label": "心理学", "default": 10},
	{"key": "persuade", "label": "说服", "default": 10},
	{"key": "fast_talk", "label": "话术", "default": 5},
	{"key": "intimidate", "label": "恐吓", "default": 15},
	{"key": "charm", "label": "取悦", "default": 15},
	{"key": "stealth", "label": "潜行", "default": 20},
	{"key": "dodge", "label": "闪避", "default": 25},
	{"key": "climb", "label": "攀爬", "default": 20},
	{"key": "jump", "label": "跳跃", "default": 20},
	{"key": "swim", "label": "游泳", "default": 20},
	{"key": "brawl", "label": "斗殴", "default": 25},
	{"key": "throw", "label": "投掷", "default": 20},
	{"key": "firearms", "label": "射击", "default": 20},
	{"key": "first_aid", "label": "急救", "default": 30},
	{"key": "medicine", "label": "医学", "default": 1},
	{"key": "locksmith", "label": "锁匠", "default": 1},
	{"key": "mechanical_repair", "label": "机械维修", "default": 10},
	{"key": "navigate", "label": "导航", "default": 10},
	{"key": "track", "label": "追踪", "default": 10},
]


static func show(ui: Object, person: Dictionary = {}, session: Object = null, confirm_action: Callable = Callable(), confirm_label: String = "选用此调查员") -> void:
	var active_session: Object = session
	if active_session == null and person.is_empty():
		active_session = ui.get("_session")
	var data: Dictionary = person
	if data.is_empty() and active_session != null:
		var inv: Variant = active_session.get("investigator")
		if inv is Dictionary:
			data = inv

	var inv_name := str(data.get("name", "未命名调查员"))
	var inv_role := str(data.get("occupation", data.get("role", "调查员"))).strip_edges()
	if inv_role.is_empty():
		inv_role = "调查员"
	var body: VBoxContainer = ui._open_modal("调查员档案", "%s · %s" % [inv_name, inv_role])

	_render_identity_card(ui, body, data, inv_name, inv_role)
	if confirm_action.is_valid():
		var confirm_btn: Button = ui._button(confirm_label, _invoke_confirm.bind(ui, confirm_action), "primary")
		confirm_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		confirm_btn.custom_minimum_size.y = 88.0 if ui._portrait == true else 50.0
		confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(confirm_btn)

	body.add_child(ui._label("当前状态", 24, ui.ACCENT, true))
	_render_status_section(ui, body, data, active_session)

	_render_dossier_section(ui, body, data, active_session)

	body.add_child(ui._line())
	body.add_child(ui._label("基础属性", 24, ui.ACCENT, true))
	_render_attribute_grid(ui, body, data, active_session)

	body.add_child(ui._line())
	body.add_child(ui._label("核心调查能力（常规 / 困难 / 极难）", 24, ui.ACCENT, true))
	_render_core_abilities(ui, body, data, active_session)

	body.add_child(ui._line())
	var ext_entries := _ext_skill_entries(active_session)
	body.add_child(ui._label("扩展技能（%d 项 · 悬停或长按查看说明）" % ext_entries.size(), 24, ui.ACCENT, true))
	_render_ext_skill_grid(ui, body, data, active_session, ext_entries)


static func _invoke_confirm(ui: Object, confirm_action: Callable) -> void:
	var before_modal: Variant = ui.get("_modal")
	confirm_action.call()
	if before_modal != null and ui.get("_modal") == before_modal and is_instance_valid(before_modal):
		ui._close_modal()


static func _render_identity_card(ui: Object, body: VBoxContainer, data: Dictionary, inv_name: String, inv_role: String) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ui._box(CARD_BG, ui.EDGE, 1, 6, 14, 12))
	body.add_child(card)

	var row: HBoxContainer = ui._row(12)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(row)

	var portrait_id := str(data.get("portrait", data.get("id", "")))
	if not portrait_id.is_empty() and ui.has_method("_texture"):
		var tex: Texture2D = null
		if portrait_id.begins_with("cast_") or portrait_id.begins_with("npc_"):
			tex = ui._texture(portrait_id)
		else:
			tex = ui._texture("cast_%s" % portrait_id)
			if tex == null:
				tex = ui._texture("npc_%s" % portrait_id)
		if tex != null and tex.resource_path != "res://art/rules_entry.jpg":
			var photo := TextureRect.new()
			photo.texture = tex
			photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			photo.custom_minimum_size = Vector2(96, 112) if ui._portrait else Vector2(84, 96)
			photo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(photo)

	var info: VBoxContainer = ui._column(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(ui._wrap("%s · %s" % [inv_name, inv_role], ui.INK, 24))
	var bio := str(data.get("bio", "")).strip_edges()
	info.add_child(ui._wrap(bio if not bio.is_empty() else "暂无调查员背景简述。", ui.MUTED, 24))


static func _render_dossier_section(ui: Object, body: VBoxContainer, data: Dictionary, session: Object) -> void:
	var has_cash := data.has("cash")
	var has_backstory := data.has("backstory")
	var personal_list: Array = []
	if session != null and session.has_method("personal_inventory"):
		var raw_p: Variant = session.call("personal_inventory")
		if raw_p is Array:
			personal_list = raw_p
	elif data.get("inventory") is Array:
		personal_list = data.get("inventory")

	if not has_cash and not has_backstory and personal_list.is_empty():
		return

	body.add_child(ui._line())
	body.add_child(ui._label("背景、资产与随身物件", 24, ui.ACCENT, true))

	if has_cash:
		var cash_text := _format_cash(data.get("cash"))
		if not cash_text.is_empty():
			body.add_child(ui._wrap("现金与资产：" + cash_text, ui.INK, 24))

	if has_backstory:
		var bs_text := _format_backstory(data.get("backstory"))
		if not bs_text.is_empty():
			var bs_card := PanelContainer.new()
			bs_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bs_card.add_theme_stylebox_override("panel", ui._box(CARD_BG, ui.EDGE, 1, 6, 14, 10))
			body.add_child(bs_card)
			bs_card.add_child(ui._wrap("背景锚点与经历：\n" + bs_text, ui.INK, 24))

	if not personal_list.is_empty():
		var inv_card := PanelContainer.new()
		inv_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inv_card.add_theme_stylebox_override("panel", ui._box(CARD_BG, ui.EDGE, 1, 6, 14, 10))
		body.add_child(inv_card)
		var inv_col: VBoxContainer = ui._column(6)
		inv_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inv_card.add_child(inv_col)
		inv_col.add_child(ui._label("个人随身物（%d 项）" % personal_list.size(), 22, ui.ACCENT))
		for entry: Variant in personal_list:
			var item: Dictionary = {}
			var qty := 1
			if entry is Dictionary:
				var ed := entry as Dictionary
				if ed.get("item") is Dictionary:
					item = ed["item"]
					qty = int(ed.get("qty", item.get("qty", 1)))
				else:
					item = ed
					qty = int(item.get("qty", 1))
			elif entry is String:
				item = {"name": str(entry)}
			if item.is_empty():
				continue
			var desc := str(item.get("description", item.get("notes", ""))).strip_edges()
			var line := "▸ %s%s" % [str(item.get("name", "物件")), (" ×%d" % qty) if qty > 1 else ""]
			if not desc.is_empty():
				line += " — " + desc
			inv_col.add_child(ui._wrap(line, ui.INK, 24))


static func _format_cash(raw: Variant) -> String:
	if raw is int or raw is float:
		return "%d 元" % int(raw)
	if raw is String:
		return str(raw).strip_edges()
	if raw is Dictionary:
		var parts := PackedStringArray()
		var d := raw as Dictionary
		if d.has("living_standard"):
			parts.append("生活水平 %s" % str(d["living_standard"]))
		if d.has("cash"):
			parts.append("现金 %s" % str(d["cash"]))
		if d.has("assets"):
			parts.append("资产 %s" % str(d["assets"]))
		if d.has("spending_level"):
			parts.append("消费水平 %s" % str(d["spending_level"]))
		if parts.is_empty():
			for k: Variant in d:
				parts.append("%s %s" % [str(k), str(d[k])])
		return " · ".join(parts)
	return ""


static func _format_backstory(raw: Variant) -> String:
	if raw is String:
		return str(raw).strip_edges()
	if raw is Dictionary:
		var d := raw as Dictionary
		var lines := PackedStringArray()
		for k: Variant in d:
			var val := str(d[k]).strip_edges()
			if not val.is_empty():
				lines.append("%s：%s" % [str(k), val])
		return "\n".join(lines)
	return ""


static func _render_status_section(ui: Object, body: VBoxContainer, data: Dictionary, session: Object) -> void:
	var max_hp := int(data.get("hp", 10))
	var cur_hp := max_hp
	var san_text := "依剧本初始理智"
	var san_color: Color = ui.MUTED
	var luck_val := int(data.get("luck", data.get("幸运", 50)))
	var max_luck_val := luck_val
	var luck_note := "（预设）" if (data.has("luck") or data.has("幸运")) else "（参考）"
	var madness: Dictionary = {}
	var injury := 0

	if session != null:
		max_hp = int(session.get("max_hp")) if session.get("max_hp") != null else max_hp
		cur_hp = int(session.get("hp")) if session.get("hp") != null else max_hp
		var san := int(session.get("sanity")) if session.get("sanity") != null else 100
		san_text = "%d / 100" % san
		san_color = ui.DANGER if san <= 35 else (ui.GOOD if san >= 70 else ui.ACCENT)
		if session.get("luck") != null:
			luck_val = int(session.get("luck"))
		if session.get("max_luck") != null:
			max_luck_val = int(session.get("max_luck"))
		else:
			max_luck_val = luck_val
		luck_note = ""
		if session.has_method("injury_penalty"):
			injury = int(session.injury_penalty())
		if session.has_method("status_effects"):
			var effects: Variant = session.status_effects()
			if effects is Dictionary and bool(effects.get("madness_active", false)):
				var m: Variant = effects.get("madness", {})
				if m is Dictionary:
					madness = m
		elif session.get("active_madness") is Dictionary:
			var raw_mad: Dictionary = session.get("active_madness")
			if int(raw_mad.get("remaining_checks", 0)) > 0:
				madness = raw_mad

	var grid := GridContainer.new()
	grid.columns = 2 if ui._portrait else 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)

	var hp_text := "%d / %d" % [cur_hp, max_hp] if session != null else "%d" % max_hp
	var hp_color: Color = ui.DANGER if cur_hp <= max_hp / 2 else ui.GOOD
	_add_stat_cell(ui, grid, "生命 HP", hp_text, hp_color, UiThemeBuilder.skill_tooltip("hp"))
	_add_stat_cell(ui, grid, "理智 SAN", san_text if session != null else "开局设定", san_color, UiThemeBuilder.skill_tooltip("san"))
	var luck_text := "%d / %d" % [luck_val, max_luck_val] if session != null else "%d %s" % [luck_val, luck_note]
	_add_stat_cell(ui, grid, "幸运 LUCK", luck_text, ui.ACCENT, UiThemeBuilder.skill_tooltip("luck"))

	if madness.is_empty():
		_add_stat_cell(ui, grid, "精神状态", "神志清醒", ui.GOOD)
	else:
		_add_stat_cell(ui, grid, "精神状态", "%s（%d 次）" % [str(madness.get("title", "疯狂发作")), int(madness.get("remaining_checks", 0))], ui.DANGER)

	if not madness.is_empty():
		var mad_card := PanelContainer.new()
		mad_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mad_card.add_theme_stylebox_override("panel", ui._box(CARD_BG, ui.DANGER, 1, 6, 12, 8))
		body.add_child(mad_card)
		var mad_col: VBoxContainer = ui._column(4)
		mad_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mad_card.add_child(mad_col)
		mad_col.add_child(ui._wrap("疯狂发作 · %s（剩余 %d 次检定附加惩罚骰）" % [str(madness.get("title", "")), int(madness.get("remaining_checks", 0))], ui.DANGER, 24))
		var mad_desc := str(madness.get("text", "")).strip_edges()
		if not mad_desc.is_empty():
			mad_col.add_child(ui._wrap(mad_desc, ui.MUTED, 24))

	if injury > 0:
		body.add_child(ui._wrap("伤势惩罚：斗殴与敏捷检定基础值 −%d" % injury, ui.DANGER, 24))


static func _render_attribute_grid(ui: Object, body: VBoxContainer, data: Dictionary, session: Object) -> void:
	var grid := GridContainer.new()
	grid.columns = 2 if ui._portrait else 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)

	for attr: Dictionary in ATTRIBUTE_DEFS:
		var key: String = attr["key"]
		var label: String = _resolve_label(session, key, attr["label"])
		var value: int = _resolve_value(session, data, key, 50)
		_add_stat_cell(ui, grid, label, "%d" % value, ui.INK, UiThemeBuilder.skill_tooltip(key))


static func _render_core_abilities(ui: Object, body: VBoxContainer, data: Dictionary, session: Object) -> void:
	var grid := GridContainer.new()
	grid.columns = 1 if ui._portrait else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)

	for ability: Dictionary in CORE_ABILITY_DEFS:
		var key: String = ability["key"]
		var label: String = _resolve_label(session, key, ability["label"])
		var value: int = _resolve_value(session, data, key, int(ability["default"]))
		var formatted := "%d（困难 %d / 极难 %d）" % [value, floori(value / 2.0), floori(value / 5.0)]
		_add_stat_cell(ui, grid, label, formatted, ui.ACCENT, UiThemeBuilder.skill_tooltip(key))


static func _render_ext_skill_grid(ui: Object, body: VBoxContainer, data: Dictionary, session: Object, entries: Array[Dictionary]) -> void:
	var grid := GridContainer.new()
	grid.columns = 2 if ui._portrait else 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)

	for entry: Dictionary in entries:
		var key: String = entry["key"]
		var label: String = _resolve_label(session, key, entry["label"])
		var value: int = _resolve_value(session, data, key, int(entry["default"]))
		var color: Color = ui.GOOD if value >= 50 else (ui.INK if value > int(entry["default"]) else ui.MUTED)
		_add_stat_cell(ui, grid, label, "%d" % value, color, UiThemeBuilder.skill_tooltip(key))


static func _add_stat_cell(ui: Object, grid: GridContainer, title: String, value_text: String, value_color: Color, tip: String = "") -> void:
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_stylebox_override("panel", ui._box(CELL_BG, ui.EDGE, 1, 4, 10, 8))
	if not tip.is_empty():
		cell.tooltip_text = tip
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(cell)

	var col: VBoxContainer = ui._column(2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(col)
	col.add_child(ui._wrap(title, ui.MUTED, 18))
	col.add_child(ui._wrap(value_text, value_color, 24 if ui._portrait else 20))


static func _ext_skill_entries(session: Object) -> Array[Dictionary]:
	var fallback_map := {}
	for item: Dictionary in EXT_SKILL_FALLBACK:
		fallback_map[item["key"]] = item

	var raw_ext: Variant = SessionScript.EXT_SKILLS
	if (raw_ext == null or (raw_ext is Dictionary and (raw_ext as Dictionary).is_empty())) and session != null and session.get_script() is Script:
		var s_consts := (session.get_script() as Script).get_script_constant_map()
		if s_consts.has("EXT_SKILLS"):
			raw_ext = s_consts["EXT_SKILLS"]

	var entries: Array[Dictionary] = []
	if raw_ext is Dictionary and not raw_ext.is_empty():
		for key_var: Variant in raw_ext:
			var key := str(key_var)
			var meta: Variant = raw_ext[key_var]
			var fb: Dictionary = fallback_map.get(key, {})
			var label := str(fb.get("label", key))
			var base_val := int(fb.get("default", 10))
			if meta is String:
				label = meta
			elif meta is Dictionary:
				label = str(meta.get("label", meta.get("name", label)))
				base_val = int(meta.get("default", meta.get("base", base_val)))
			entries.append({"key": key, "label": label, "default": base_val})
		return entries

	if raw_ext is Array and not raw_ext.is_empty():
		for elem: Variant in raw_ext:
			if elem is String:
				var fb: Dictionary = fallback_map.get(elem, {})
				entries.append({"key": elem, "label": str(fb.get("label", elem)), "default": int(fb.get("default", 10))})
			elif elem is Dictionary:
				var key := str(elem.get("key", elem.get("id", "")))
				if not key.is_empty():
					var fb: Dictionary = fallback_map.get(key, {})
					entries.append({
						"key": key,
						"label": str(elem.get("label", elem.get("name", fb.get("label", key)))),
						"default": int(elem.get("default", elem.get("base", fb.get("default", 10)))),
					})
		if not entries.is_empty():
			return entries

	for item: Dictionary in EXT_SKILL_FALLBACK:
		entries.append(item.duplicate())
	return entries


static func _resolve_label(session: Object, key: String, fallback: String) -> String:
	if session != null and session.has_method("skill_label"):
		var label := str(session.skill_label(key)).strip_edges()
		if not label.is_empty() and label != key:
			return label
	return fallback


static func _resolve_value(session: Object, data: Dictionary, key: String, fallback: int) -> int:
	if session != null:
		if key == "luck" and session.get("luck") != null:
			return int(session.get("luck"))
		if session.has_method("skill_value"):
			return int(session.skill_value(key))

	if key == "luck":
		if data.has("luck") or data.has("幸运"):
			return int(data.get("luck", data.get("幸运", fallback)))

	for container_key: String in ["attributes", "attrs", "ext_skills", "skills"]:
		var bag: Variant = data.get(container_key)
		if bag is Dictionary and bag.has(key):
			return int(bag[key])

	if data.has(key) and (data[key] is int or data[key] is float):
		return int(data[key])
	return fallback
