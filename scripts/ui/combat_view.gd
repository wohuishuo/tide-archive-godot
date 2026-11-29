class_name UiCombatView
extends VBoxContainer
## CoC 7e combat panel: enemy nameplate + HP bar, equipped weapon dice/skill, round log, and % action buttons.

var _last_player_hp := -1
var _last_combat_id := ""


func render(ui: Object, session: StorySession) -> void:
	_clear_children()
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if session == null or not session.has_method("in_combat") or not bool(session.call("in_combat")):
		_last_player_hp = -1
		_last_combat_id = ""
		hide()
		return

	show()
	var state: Dictionary = {}
	if session.has_method("combat_state"):
		var raw_state: Variant = session.call("combat_state")
		if raw_state is Dictionary:
			state = raw_state

	var enemy: Dictionary = state.get("enemy", state) if state.get("enemy") is Dictionary else state
	var enemy_name := str(enemy.get("name", state.get("enemy_name", "未知敌对者")))
	var enemy_hp := int(enemy.get("hp", state.get("enemy_hp", 10)))
	var enemy_max := maxi(1, int(enemy.get("max_hp", state.get("enemy_max_hp", maxi(enemy_hp, 1)))))
	var round_num := int(state.get("round", state.get("turn", 1)))

	var combat_key := "%s:%s" % [session.scene_id, enemy_name]
	var took_damage := int(state.get("last_player_damage", state.get("player_damage", 0))) > 0
	if _last_combat_id == combat_key and _last_player_hp >= 0 and session.hp < _last_player_hp:
		took_damage = true
	_last_combat_id = combat_key
	_last_player_hp = session.hp
	if took_damage:
		_trigger_damage_fx(ui)

	# Enemy nameplate + HP bar card
	var enemy_card := PanelContainer.new()
	enemy_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_card.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#190d11f2"), UiThemeBuilder.CRIMSON, 2, 4, 12, 10))
	add_child(enemy_card)

	var enemy_col := VBoxContainer.new()
	enemy_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_col.add_theme_constant_override("separation", 6)
	enemy_card.add_child(enemy_col)

	var head_row := HBoxContainer.new()
	head_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_theme_constant_override("separation", 8)
	enemy_col.add_child(head_row)

	var name_plate := PanelContainer.new()
	name_plate.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("nameplate"))
	head_row.add_child(name_plate)

	var name_lbl := Label.new()
	name_lbl.text = "⚔ " + enemy_name
	name_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	name_lbl.add_theme_font_size_override("font_size", 16)
	var serif := UiThemeBuilder.ui_font(ui, true)
	if serif != null:
		name_lbl.add_theme_font_override("font", serif)
	name_plate.add_child(name_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.add_child(spacer)

	var round_lbl := Label.new()
	round_lbl.text = "第 %d 回合" % maxi(1, round_num)
	round_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
	round_lbl.add_theme_font_size_override("font_size", 14)
	head_row.add_child(round_lbl)

	var hp_row := HBoxContainer.new()
	hp_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_theme_constant_override("separation", 8)
	enemy_col.add_child(hp_row)

	var hp_bar := ProgressBar.new()
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bar.custom_minimum_size.y = 14
	hp_bar.min_value = 0.0
	hp_bar.max_value = float(enemy_max)
	hp_bar.value = clampf(float(enemy_hp), 0.0, float(enemy_max))
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("background", UiThemeBuilder.flat_box(UiThemeBuilder.INK_BLACK, UiThemeBuilder.BRASS_DIM, 1, 2, 0, 0))
	hp_bar.add_theme_stylebox_override("fill", UiThemeBuilder.flat_box(UiThemeBuilder.CRIMSON, UiThemeBuilder.CRIMSON_BRIGHT, 0, 2, 0, 0))
	hp_row.add_child(hp_bar)

	var hp_val := Label.new()
	hp_val.text = "%d / %d" % [maxi(0, enemy_hp), enemy_max]
	hp_val.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	hp_val.add_theme_font_size_override("font_size", 13)
	hp_row.add_child(hp_val)

	# Equipped weapon banner: e.g. "撬棍 · 斗殴 · 1d6+DB"
	var weapon_bar := PanelContainer.new()
	weapon_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapon_bar.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#121016"), UiThemeBuilder.BRASS_DIM, 1, 3, 10, 6))
	add_child(weapon_bar)

	var weapon_row := HBoxContainer.new()
	weapon_row.add_theme_constant_override("separation", 6)
	weapon_bar.add_child(weapon_row)

	var gear_tex := UiThemeBuilder.icon_texture("gear")
	if gear_tex != null:
		var gear_icon := TextureRect.new()
		gear_icon.texture = gear_tex
		gear_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gear_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gear_icon.custom_minimum_size = Vector2(16, 16)
		weapon_row.add_child(gear_icon)

	var weapon_lbl := Label.new()
	weapon_lbl.text = "当前武器：" + _weapon_summary(session, state)
	weapon_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	weapon_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapon_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	weapon_lbl.add_theme_font_size_override("font_size", 14)
	weapon_row.add_child(weapon_lbl)

	# Scrollable combat round log
	var log_panel := PanelContainer.new()
	log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_panel.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#0c0b0ee6"), Color("#342d26"), 1, 4, 10, 8))
	add_child(log_panel)

	var log_scroll := ScrollContainer.new()
	log_scroll.custom_minimum_size.y = 84
	log_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	log_panel.add_child(log_scroll)

	var log_col := VBoxContainer.new()
	log_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_col.add_theme_constant_override("separation", 4)
	log_scroll.add_child(log_col)

	var raw_log: Variant = state.get("log", state.get("rounds", []))
	var log_entries: Array = raw_log if raw_log is Array else []
	if log_entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "交锋一触即发。选择你的战斗行动。"
		empty_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
		empty_lbl.add_theme_font_size_override("font_size", 14)
		log_col.add_child(empty_lbl)
	else:
		for entry: Variant in log_entries:
			var msg := str(entry.get("text", entry)) if entry is Dictionary else str(entry)
			if msg.strip_edges().is_empty():
				continue
			var line := Label.new()
			line.text = "▸ " + msg
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var is_hurt := msg.contains("受伤") or msg.contains("命中你") or msg.contains("生命 −")
			line.add_theme_color_override("font_color", Color("#e58a8a") if is_hurt else UiThemeBuilder.PARCHMENT)
			line.add_theme_font_size_override("font_size", 14)
			log_col.add_child(line)
		var vbar := log_scroll.get_v_scroll_bar()
		if vbar != null:
			(func() -> void:
				if is_instance_valid(log_scroll) and is_instance_valid(vbar):
					log_scroll.scroll_vertical = int(vbar.max_value)
			).call_deferred()

	# Action buttons from combat_actions()
	var actions: Array = []
	if session.has_method("combat_actions"):
		var raw_actions: Variant = session.call("combat_actions")
		if raw_actions is Array:
			actions = raw_actions

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)

	for act_var: Variant in actions:
		if not act_var is Dictionary:
			continue
		var act: Dictionary = act_var
		var code: Variant = act.get("code", "")
		var label := str(act.get("label", "行动"))
		var pct := _action_percent(act)
		var btn_text := "%s  [%d%%]" % [label, pct] if pct >= 0 else label
		var enabled := bool(act.get("enabled", act.get("available", true)))

		var btn := Button.new()
		btn.text = btn_text
		btn.disabled = not enabled
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y = 48
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 15)
		var is_attack := str(code) in ["attack", "strike", "fight", "shoot"] or label.contains("攻") or label.contains("斗")
		UiThemeBuilder.style_button(btn, "primary" if (enabled and is_attack) else "chip", 10, 8)
		btn.pressed.connect(_on_action_pressed.bind(ui, session, code))
		grid.add_child(btn)


func _on_action_pressed(ui: Object, session: StorySession, code: Variant) -> void:
	UiThemeBuilder.play_ui_sfx(ui, "ui_click")
	if ui != null and ui.has_method("_apply_combat"):
		ui.call("_apply_combat", code)
		return
	if session != null and session.has_method("apply_combat_action"):
		var before_hp := session.hp
		session.call("apply_combat_action", code)
		if session.hp < before_hp:
			_trigger_damage_fx(ui)
		if ui != null and ui.has_method("_save"):
			ui.call("_save")
		if ui != null and ui.has_method("_show_scene"):
			ui.call("_show_scene", true)
			return
		render(ui, session)


func _trigger_damage_fx(ui: Object) -> void:
	if ui == null:
		return
	var fx: Variant = ui.get("_fx")
	if fx is Object:
		if (fx as Object).has_method("shake"):
			(fx as Object).call("shake", 9.0, 0.35)
		if (fx as Object).has_method("flash"):
			(fx as Object).call("flash", UiThemeBuilder.CRIMSON, 0.30, 0.45)


func _weapon_summary(session: StorySession, state: Dictionary) -> String:
	var weapon: Dictionary = {}
	if state.get("weapon") is Dictionary:
		weapon = state["weapon"]
	elif session.has_method("loadout"):
		var raw_loadout: Variant = session.call("loadout")
		if raw_loadout is Dictionary and (raw_loadout as Dictionary).get("weapon") is Dictionary:
			weapon = (raw_loadout as Dictionary)["weapon"]
	if weapon.is_empty() and session.has_method("equipment"):
		var eq := session.equipment()
		if not eq.is_empty() and (str(eq.get("slot", "")) == "weapon" or int(eq.get("fight_bonus", 0)) > 0 or eq.has("damage")):
			weapon = eq

	var w_name := str(weapon.get("name", "徒手")) if not weapon.is_empty() else "徒手"
	var skill_key := str(weapon.get("skill", "brawl"))
	var skill_name := UiThemeBuilder.skill_label(session, skill_key)
	var dmg := str(weapon.get("damage", weapon.get("dice", ""))).strip_edges()
	if dmg.is_empty():
		dmg = CombatEngine.infer_weapon_damage(weapon)
	if skill_key != "firearms":
		var db := CombatEngine.damage_bonus_expr(session.investigator)
		if not db.is_empty():
			dmg += "+" + db if not db.begins_with("-") else db
	var imp := "（可穿刺）" if bool(weapon.get("impale", false)) else ""
	return "%s · %s · %s%s" % [w_name, skill_name, dmg, imp]


func _action_percent(act: Dictionary) -> int:
	for key: String in ["chance", "percent", "threshold"]:
		if act.has(key):
			return int(act[key])
	if act.has("probability"):
		var p := float(act["probability"])
		return roundi(p * 100.0) if p <= 1.0 else roundi(p)
	return -1


func _clear_children() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
