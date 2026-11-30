extends RefCounted
## Weapon, armor, case pack, and personal investigator inventory loadout modal.

const CARD_BG := Color("#121017eb")
const EMPTY_BG := Color("#0c0b10e0")


static func show(ui: Object) -> void:
	var session: Object = ui._session
	var enabled := bool(session.loadout_enabled())
	var story: Dictionary = session.story if session.get("story") is Dictionary else {}
	var pack_slots := int(story.get("pack_slots", 0))
	var subtitle := "切换武器、护具与随身行囊 · 整理装备不消耗时间" if enabled else "当前仅作只读展示"
	var body: VBoxContainer = ui._open_modal("武器、护具与个人行囊", subtitle)
	var is_port: bool = ui._portrait == true
	var btn_h := 88.0 if is_port else 48.0

	var data: Dictionary = _resolve_loadout(session, enabled)
	var weapon: Dictionary = data.get("weapon", {}) if data.get("weapon") is Dictionary else {}
	var armor: Dictionary = data.get("armor", {}) if data.get("armor") is Dictionary else {}
	var pack: Array = data.get("pack", []) if data.get("pack") is Array else []
	var personal_pack: Array = data.get("personal_pack", []) if data.get("personal_pack") is Array else []

	body.add_child(ui._label("武器槽", 24, ui.ACCENT, true))
	_render_slot_card(ui, session, body, weapon, "weapon", "未装备武器（徒手 · 斗殴 · 伤害 1d3）")

	body.add_child(ui._label("护具槽", 24, ui.ACCENT, true))
	_render_slot_card(ui, session, body, armor, "armor", "未穿戴护具（无减伤）")

	var pack_heading := "案件随身包   %d / %d" % [pack.size(), pack_slots] if pack_slots > 0 else "案件随身包"
	body.add_child(ui._label(pack_heading, 24, ui.ACCENT, true))
	if pack.is_empty():
		_render_empty_card(ui, body, "案件随身包中暂无物品。")
	else:
		for entry: Variant in pack:
			_render_pack_card(ui, session, body, entry)

	body.add_child(ui._line())
	body.add_child(ui._label("个人行囊（%d 件 · 不占案件背包格）" % personal_pack.size(), 24, ui.ACCENT, true))
	if personal_pack.is_empty():
		_render_empty_card(ui, body, "当前未在行囊中存放额外私人随身物品。")
	else:
		for p_entry: Variant in personal_pack:
			_render_pack_card(ui, session, body, p_entry)

	body.add_child(ui._line())
	if not enabled:
		body.add_child(ui._wrap("提示：当前剧本仅展示随身装备状态。", ui.MUTED, 24))
		return

	var actions: Array = session.loadout_actions()
	body.add_child(ui._label("切换装备与急救", 24, ui.ACCENT, true))
	if actions.is_empty():
		body.add_child(ui._wrap("当前没有可切换或使用的装备操作。", ui.MUTED, 24))
		return

	for action: Variant in actions:
		if not action is Dictionary:
			continue
		var code := int(action.get("code", 0))
		var label := str(action.get("label", "执行操作"))
		var can_act := bool(action.get("enabled", true))
		var button: Button = ui._button(label, _on_action.bind(ui, session, code), "primary" if can_act else "quiet")
		button.disabled = not can_act
		button.custom_minimum_size.y = btn_h
		button.add_theme_font_size_override("font_size", 24 if is_port else 18)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(button)


static func _on_action(ui: Object, session: Object, code: int) -> void:
	if ui.has_method("_apply_loadout"):
		ui._apply_loadout(code)
		show(ui)
		return
	if bool(session.apply_loadout_action(code)):
		if ui.has_method("_save"):
			ui._save()
		if ui.has_method("_show_scene"):
			ui._show_scene(false)
		show(ui)


static func _resolve_loadout(session: Object, enabled: bool) -> Dictionary:
	var data: Dictionary = {}
	var raw: Variant = session.loadout()
	if raw is Dictionary:
		data = raw
	var weapon: Dictionary = data.get("weapon", {}) if data.get("weapon") is Dictionary else {}
	var armor: Dictionary = data.get("armor", {}) if data.get("armor") is Dictionary else {}
	var pack: Array = data.get("pack", []) if data.get("pack") is Array else []
	var personal_pack: Array = data.get("personal_pack", []) if data.get("personal_pack") is Array else []
	if personal_pack.is_empty() and session.has_method("personal_inventory"):
		var pi: Variant = session.call("personal_inventory")
		if pi is Array:
			personal_pack = pi
	if enabled or not weapon.is_empty() or not armor.is_empty() or not pack.is_empty() or not personal_pack.is_empty():
		return {"weapon": weapon, "armor": armor, "pack": pack, "personal_pack": personal_pack}

	var fallback_pack: Array = []
	if session.has_method("equipment"):
		var eq: Variant = session.equipment()
		if eq is Dictionary and not eq.is_empty():
			var slot := str(eq.get("slot", ""))
			if slot == "weapon" or int(eq.get("fight_bonus", 0)) > 0:
				weapon = eq
			elif slot == "armor" or int(eq.get("guard", 0)) > 0:
				armor = eq
			else:
				fallback_pack.append({"item": eq, "charges": int(eq.get("charges", 1 if int(eq.get("heal", 0)) > 0 else 0)), "active": true})
	if fallback_pack.is_empty() and session.has_method("inventory_summary"):
		for summary: Variant in session.inventory_summary():
			if summary is Dictionary:
				var item_id := str(summary.get("id", ""))
				if item_id != str(weapon.get("id", "")) and item_id != str(armor.get("id", "")):
					fallback_pack.append({"item": summary, "charges": int(summary.get("charges", 0)), "active": bool(summary.get("active", false))})
	return {"weapon": weapon, "armor": armor, "pack": fallback_pack, "personal_pack": personal_pack}


static func _render_slot_card(ui: Object, session: Object, body: VBoxContainer, item: Dictionary, kind: String, empty_text: String) -> void:
	if item.is_empty():
		_render_empty_card(ui, body, empty_text)
		return
	var col: VBoxContainer = _begin_card(ui, body, CARD_BG, ui.EDGE)
	var name_label: Label = ui._wrap(str(item.get("name", "未命名装备")), ui.INK, 24)
	col.add_child(name_label)
	var stat_parts := _stat_tags(session, item, kind)
	if not stat_parts.is_empty():
		col.add_child(ui._wrap(" · ".join(stat_parts), ui.GOOD, 20))
	var desc := str(item.get("description", "")).strip_edges()
	if not desc.is_empty():
		col.add_child(ui._wrap(desc, ui.MUTED, 24))


static func _render_pack_card(ui: Object, session: Object, body: VBoxContainer, entry: Variant) -> void:
	if not entry is Dictionary:
		return
	var item: Dictionary = entry.get("item", entry) if entry.get("item") is Dictionary else entry
	var charges := int(entry.get("charges", item.get("charges", 0)))
	var qty := int(entry.get("qty", item.get("qty", 1)))
	var is_active := bool(entry.get("active", false))
	var col: VBoxContainer = _begin_card(ui, body, CARD_BG, ui.ACCENT if is_active else ui.EDGE)

	var title := str(item.get("name", "随身物品"))
	if qty > 1:
		title += " ×%d" % qty
	if is_active:
		title += "（使用中）"
	col.add_child(ui._wrap(title, ui.INK, 24))

	var tags := _stat_tags(session, item, str(item.get("slot", "pack")))
	if int(item.get("heal", 0)) > 0 or charges > 0:
		if charges > 0:
			tags.append("剩余 %d 次" % charges)
		elif int(item.get("heal", 0)) > 0:
			tags.append("已耗尽")
	if not tags.is_empty():
		col.add_child(ui._wrap(" · ".join(tags), ui.ACCENT, 20))

	var desc := str(item.get("description", "")).strip_edges()
	if not desc.is_empty():
		col.add_child(ui._wrap(desc, ui.MUTED, 24))


static func _stat_tags(session: Object, item: Dictionary, kind: String) -> PackedStringArray:
	var tags := PackedStringArray()
	var slot := str(item.get("slot", kind))
	var fight_bonus := int(item.get("fight_bonus", 0))
	var guard := int(item.get("guard", 0))
	var heal := int(item.get("heal", 0))
	if kind == "weapon" or slot == "weapon" or item.has("damage") or fight_bonus > 0:
		var w_skill := str(item.get("skill", "brawl"))
		tags.append("技能 %s" % UiThemeBuilder.skill_label(session, w_skill))
		var dmg := str(item.get("damage", "")).strip_edges()
		if dmg.is_empty():
			dmg = CombatEngine.infer_weapon_damage(item)
		tags.append("伤害 %s" % dmg)
		if bool(item.get("impale", false)):
			tags.append("可穿刺")
		if fight_bonus > 0 and not (session != null and session.has_method("loadout_enabled") and bool(session.loadout_enabled())):
			tags.append("斗殴 %+d" % fight_bonus)
	if guard > 0 or kind == "armor" or slot == "armor":
		tags.append("减伤 %d" % guard)
	if heal > 0:
		tags.append("治疗 +%d" % heal)
	var skill_tags: Variant = item.get("skill_tags", [])
	if skill_tags is Array and not (skill_tags as Array).is_empty():
		var names := PackedStringArray()
		for sk: Variant in skill_tags:
			names.append(UiThemeBuilder.skill_label(session, str(sk)))
		tags.append("增益技能：%s" % "、".join(names))
	var saved := int(item.get("minutes_saved", 0))
	if saved > 0:
		tags.append("省时 %d 分钟" % saved)
	return tags


static func _render_empty_card(ui: Object, body: VBoxContainer, text: String) -> void:
	var col: VBoxContainer = _begin_card(ui, body, EMPTY_BG, ui.EDGE)
	col.add_child(ui._wrap(text, ui.MUTED, 24))


static func _begin_card(ui: Object, parent: VBoxContainer, fill: Color, border: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", ui._box(fill, border, 1, 6, 14, 12))
	parent.add_child(panel)
	var col: VBoxContainer = ui._column(6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(col)
	return col
