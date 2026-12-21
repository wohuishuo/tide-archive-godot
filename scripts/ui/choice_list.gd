class_name UiChoiceList
extends VBoxContainer
## Tactile AAA tarot-dossier choice ribbons using choice_tarot_plate.png / choice_danger_plate.png,
## localized antique_foil hover/press sheen, UiMotion.cascade_children staggered entrance,
## forged 3D metallic medallions, mini UiProbArc odds dials, and clean inline muted metadata (zero PPT pills!).

const META_FOIL_KEY := &"_choice_plate_key"
const META_CARD_JUICE := &"_choice_card_juice_attached"
const META_CARD_JUICE_TW := &"_choice_card_juice_tw"
const META_CARD_DOWN_POS := &"_choice_card_down_pos"
const META_CARD_REST_MOD := &"_ui_motion_rest_modulate"
const META_CARD_REST_SCALE := &"_ui_motion_rest_scale"

var _buttons: Array[Button] = []
var _card_pool: Array[Dictionary] = []
var _footer_wrap: VBoxContainer
var _footer_label: Label
var _last_render_sig := ""
var _plate_sb_cache: Dictionary = {}
var _skill_link_sb_cache: Dictionary = {}
var _transparent_empty_sb: StyleBoxFlat
var _transparent_focus_sb: StyleBoxFlat


func get_choice_buttons() -> Array[Button]:
	return _buttons


func clear_choices() -> void:
	_buttons.clear()
	_last_render_sig = ""
	_hide_pool_from(0)
	_remove_hallucination_card()
	if is_instance_valid(_footer_wrap):
		_footer_wrap.visible = false


func render(ui: Object, session: StorySession, motion: bool) -> void:
	_buttons.clear()
	add_theme_constant_override("separation", UiThemeBuilder.GRID_XS)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if session == null:
		clear_choices()
		return

	var entries := _resolve_visible_choices(session)
	var shown_idx := 0
	var investigated_count := 0
	var is_port := _is_portrait(ui)
	var is_danger_scene := _scene_is_danger(session)

	var sig_parts := PackedStringArray([str(session.scene_id), "1" if is_port else "0", str(entries.size())])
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
		sig_parts.append("%d:%d:%d:%s" % [choice_index, 1 if unlocked else 0, 1 if investigated else 0, str(choice.get("label", ""))])

		var slot_data := _acquire_card(shown_idx)
		_bind_choice_card(
			slot_data, ui, session, choice, choice_index,
			unlocked, investigated, repeat_hint, reasons, shown_idx,
			is_port, is_danger_scene, motion
		)
		var card := slot_data["card"] as PanelContainer
		card.visible = true
		shown_idx += 1

	_hide_pool_from(shown_idx)
	_maybe_append_hallucination_choice(ui, session, is_port, motion)
	_update_footer(investigated_count)

	# Only run staggered entrance when scene / choice composition actually changes (zero flicker on re-render!).
	var render_sig := "|".join(sig_parts)
	var should_cascade := render_sig != _last_render_sig
	_last_render_sig = render_sig
	if should_cascade:
		var slide := 12.0 if shown_idx >= 4 else 18.0
		UiMotion.cascade_children(self, 0.04 if shown_idx >= 4 else 0.045, 0.24 if shown_idx >= 4 else 0.26, slide, motion, mini(shown_idx, 6) if shown_idx >= 4 else 10)


func _maybe_append_hallucination_choice(ui: Object, session: StorySession, is_port: bool, motion: bool) -> void:
	_remove_hallucination_card()
	if session == null or not (session.active_madness is Dictionary):
		return
	var hall_txt := str(session.active_madness.get("hallucination_choice_text", "")).strip_edges()
	if hall_txt.is_empty():
		return

	var card := PanelContainer.new()
	card.name = "HallucinationCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = float(UiThemeBuilder.TOUCH_CHOICE_H) if is_port else 64.0
	card.add_theme_stylebox_override("panel", _choice_plate_stylebox("choice_danger_plate", Color(0.95, 0.78, 1.12, 0.96), is_port))
	card.set_meta(META_FOIL_KEY, "choice_danger_plate")
	card.set_meta(META_CARD_REST_MOD, Color.WHITE)
	card.set_meta(META_CARD_REST_SCALE, Vector2.ONE)
	UiAaaAssets.apply_foil(card, {
		"plate_key": "choice_danger_plate",
		"idle_breath": 0.24,
		"foil_strength": 0.48,
		"rim_color": Color(0.76, 0.52, 0.95, 1.0),
		"lacquer_sheen_color": Color(0.86, 0.68, 1.0, 1.0),
	})

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	var lead := _make_lead_medallion("act_spell", 34 if is_port else 26)
	if lead != null:
		row.add_child(lead)

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.text = hall_txt
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", 22 if is_port else 18)
	btn.add_theme_color_override("font_color", Color("#e6c4ff"))
	btn.add_theme_color_override("font_hover_color", Color("#f6e8ff"))
	btn.add_theme_color_override("font_outline_color", Color("#0d0c12d8"))
	btn.add_theme_constant_override("outline_size", 1)
	_apply_transparent_btn(btn)
	row.add_child(btn)

	_attach_card_juice(card, btn, motion)
	var card_id := card.get_instance_id()
	var ui_id := ui.get_instance_id() if ui != null else 0
	btn.pressed.connect(func() -> void:
		var ui_obj := instance_from_id(ui_id) if ui_id != 0 else null
		if DisplayServer.get_name() != "headless" and ui_obj != null:
			var ao: Variant = ui_obj.get("_audio")
			if is_instance_valid(ao) and (ao as Object).has_method("sfx"):
				(ao as Object).call("sfx", "madness_glitch")
			var fx: Variant = ui_obj.get("_fx")
			if is_instance_valid(fx):
				if (fx as Object).has_method("shake"):
					(fx as Object).call("shake", 6.0, 0.28)
				if (fx as Object).has_method("toast"):
					(fx as Object).call("toast", "那句话在指尖化作潮湿的低语消散了……只是幻觉。", "warn")
		var c_obj := instance_from_id(card_id)
		if c_obj is Node and is_instance_valid(c_obj):
			var c_node := c_obj as Node
			UiMotion.kill_motion(c_node)
			if c_node.get_parent() != null:
				c_node.get_parent().remove_child(c_node)
			c_node.queue_free()
	)
	add_child(card)
	if is_instance_valid(_footer_wrap):
		move_child(_footer_wrap, get_child_count() - 1)


func _remove_hallucination_card() -> void:
	for nm: String in ["HallucinationCard", "_HallucinationCard"]:
		var old_h := get_node_or_null(nm)
		if old_h != null:
			_kill_card_juice(old_h)
			UiMotion.kill_motion(old_h)
			remove_child(old_h)
			old_h.queue_free()


func _kill_card_juice(card: Node) -> void:
	if card == null or not is_instance_valid(card):
		return
	if card.has_meta(META_CARD_JUICE_TW):
		var old_tw: Variant = card.get_meta(META_CARD_JUICE_TW)
		if old_tw is Tween and (old_tw as Tween).is_valid():
			(old_tw as Tween).kill()
		card.remove_meta(META_CARD_JUICE_TW)


func _acquire_card(pool_idx: int) -> Dictionary:
	while _card_pool.size() <= pool_idx:
		var slot_data := _create_pooled_card(pool_idx)
		_card_pool.append(slot_data)
		add_child(slot_data["card"])
		if is_instance_valid(_footer_wrap):
			move_child(_footer_wrap, get_child_count() - 1)
	return _card_pool[pool_idx]


func _hide_pool_from(start_idx: int) -> void:
	for i in range(start_idx, _card_pool.size()):
		var slot_data: Dictionary = _card_pool[i]
		var card := slot_data.get("card") as PanelContainer
		if is_instance_valid(card):
			_kill_card_juice(card)
			UiMotion.kill_motion(card)
			UiMotion.set_foil_param(card, &"hover_amount", 0.0)
			UiMotion.set_foil_param(card, &"press_amount", 0.0)
			card.scale = Vector2.ONE
			card.visible = false
		var btn := slot_data.get("btn") as Button
		if is_instance_valid(btn):
			btn.disabled = true
			var prev_cb: Variant = slot_data.get("bound_cb")
			if prev_cb is Callable and (prev_cb as Callable).is_valid() and btn.pressed.is_connected(prev_cb as Callable):
				btn.pressed.disconnect(prev_cb as Callable)
			slot_data["bound_cb"] = Callable()


func _create_pooled_card(pool_idx: int) -> Dictionary:
	var card := PanelContainer.new()
	card.name = "ChoiceCard_%d" % pool_idx
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = float(UiThemeBuilder.TOUCH_CHOICE_H)
	card.add_theme_stylebox_override("panel", _choice_plate_stylebox("choice_tarot_plate", Color.WHITE, true))
	card.set_meta(META_FOIL_KEY, "choice_tarot_plate")
	card.set_meta(META_CARD_REST_MOD, Color.WHITE)
	card.set_meta(META_CARD_REST_SCALE, Vector2.ONE)

	UiAaaAssets.apply_foil(card, {
		"plate_key": "choice_tarot_plate",
		"idle_breath": 0.10,
		"foil_strength": 0.42,
		"sheen_radius": 0.50,
		"rim_lift": 0.85,
	})

	var main_row := HBoxContainer.new()
	main_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.add_theme_constant_override("separation", 10)
	main_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(main_row)

	var lead_icon := TextureRect.new()
	lead_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lead_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lead_icon.custom_minimum_size = Vector2(42.0, 42.0)
	lead_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lead_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lead_icon.visible = false
	main_row.add_child(lead_icon)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_row.add_child(col)

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.custom_minimum_size.y = 52.0
	btn.add_theme_font_size_override("font_size", 23)
	btn.add_theme_color_override("font_outline_color", Color("#0d0c12d8"))
	btn.add_theme_constant_override("outline_size", 1)
	_apply_transparent_btn(btn)
	col.add_child(btn)

	# Clean inline muted metadata (ZERO rounded pill boxes!)
	var meta_flow := HFlowContainer.new()
	meta_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_flow.add_theme_constant_override("h_separation", 8)
	meta_flow.add_theme_constant_override("v_separation", 2)
	meta_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(meta_flow)

	# Multi-skill alternative inline selector row (clean editorial buttons, zero box soup)
	var skill_row := HFlowContainer.new()
	skill_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_row.add_theme_constant_override("h_separation", 12)
	skill_row.add_theme_constant_override("v_separation", 4)
	col.add_child(skill_row)

	var reason_lbl := Label.new()
	reason_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason_lbl.add_theme_color_override("font_color", Color("#df8f96"))
	reason_lbl.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
	reason_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reason_lbl.visible = false
	col.add_child(reason_lbl)

	# Right-side engraved probability dial (shown cleanly on single-option skill checks)
	var prob_arc := UiProbArc.create(0.0, 48.0, true, false)
	prob_arc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prob_arc.visible = false
	main_row.add_child(prob_arc)

	# Right-side minimal investigated check marker (zero grey pill background!)
	var inv_mark := HBoxContainer.new()
	inv_mark.add_theme_constant_override("separation", 4)
	inv_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inv_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv_mark.visible = false
	main_row.add_child(inv_mark)

	var inv_tex := UiThemeBuilder.icon_texture("investigated")
	if inv_tex != null:
		var inv_icon := TextureRect.new()
		inv_icon.texture = inv_tex
		inv_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		inv_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		inv_icon.custom_minimum_size = Vector2(20.0, 20.0)
		inv_icon.modulate = UiThemeBuilder.BRASS_BRIGHT
		inv_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inv_mark.add_child(inv_icon)

	var inv_lbl := Label.new()
	inv_lbl.text = "已查"
	inv_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	inv_lbl.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
	inv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv_mark.add_child(inv_lbl)

	_attach_card_juice(card, btn, true)

	return {
		"card": card,
		"lead_icon": lead_icon,
		"btn": btn,
		"meta_flow": meta_flow,
		"skill_row": skill_row,
		"reason_lbl": reason_lbl,
		"prob_arc": prob_arc,
		"inv_mark": inv_mark,
		"bound_cb": Callable(),
	}


func _bind_choice_card(
	slot_data: Dictionary,
	ui: Object,
	session: StorySession,
	choice: Dictionary,
	index: int,
	unlocked: bool,
	investigated: bool,
	repeat_hint: String,
	reasons: PackedStringArray,
	display_order: int,
	is_port: bool,
	is_danger_scene: bool,
	motion: bool
) -> void:
	var card := slot_data["card"] as PanelContainer
	var lead_icon := slot_data["lead_icon"] as TextureRect
	var btn := slot_data["btn"] as Button
	var meta_flow := slot_data["meta_flow"] as HFlowContainer
	var skill_row := slot_data["skill_row"] as HFlowContainer
	var reason_lbl := slot_data["reason_lbl"] as Label
	var prob_arc := slot_data["prob_arc"] as UiProbArc
	var inv_mark := slot_data["inv_mark"] as HBoxContainer

	_kill_card_juice(card)
	UiMotion.kill_motion(card)
	card.custom_minimum_size.y = float(UiThemeBuilder.TOUCH_CHOICE_H) if is_port else 64.0

	var options := _resolve_check_options(session, choice)
	var default_slot := 0
	if not options.is_empty() and options[0] is Dictionary:
		default_slot = int((options[0] as Dictionary).get("slot", 0))

	var is_danger_choice := _is_danger_choice(choice, options, is_danger_scene)
	var is_deduce := choice.has("deduce")
	var plate_key := "choice_danger_plate" if (is_danger_choice or (not unlocked and choice.has("bribe"))) else "choice_tarot_plate"
	var plate_tint := Color.WHITE
	if unlocked and is_deduce and plate_key == "choice_tarot_plate":
		plate_tint = Color(1.12, 1.04, 0.88, 1.0)
	elif not unlocked:
		plate_tint = Color(0.84, 0.78, 0.80, 0.90)

	card.add_theme_stylebox_override("panel", _choice_plate_stylebox(plate_key, plate_tint, is_port))

	# Rebuild silhouette-matched foil overlay only when switching tarot <-> danger plate.
	var prev_key := str(card.get_meta(META_FOIL_KEY, ""))
	if prev_key != plate_key:
		card.set_meta(META_FOIL_KEY, plate_key)
		UiAaaAssets.apply_foil(card, {
			"plate_key": plate_key,
			"idle_breath": 0.14 if plate_key == "choice_danger_plate" else 0.10,
			"foil_strength": 0.46 if plate_key == "choice_danger_plate" else 0.42,
			"sheen_radius": 0.50,
			"rim_lift": 0.88,
			"rim_color": Color(0.95, 0.48, 0.42, 1.0) if plate_key == "choice_danger_plate" else Color(0.93, 0.74, 0.42, 1.0),
		})
	UiMotion.set_foil_param(card, &"hover_amount", 0.0)
	UiMotion.set_foil_param(card, &"press_amount", 0.0)

	# Keep pooled card rest state fresh so reused cards never retain stale dimming!
	var rest_mod := Color(0.86, 0.84, 0.80, 0.90) if investigated else (Color(0.74, 0.68, 0.72, 0.86) if not unlocked else Color.WHITE)
	card.set_meta(META_CARD_REST_MOD, rest_mod)
	card.set_meta(META_CARD_REST_SCALE, Vector2.ONE)
	card.scale = Vector2.ONE
	card.modulate = rest_mod

	# Leading forged 3D metallic medallion (keeps btn.text 100% clean for selectors!)
	var med_name := _resolve_lead_medallion(choice, options, unlocked, investigated, is_danger_choice)
	var med_tex: Texture2D = null
	var med_is_color := false
	if not med_name.is_empty():
		if UiAaaAssets.has_medallion(med_name):
			med_tex = UiAaaAssets.medallion(med_name)
			med_is_color = true
		else:
			med_tex = UiThemeBuilder.icon_texture(med_name)
	if med_tex != null:
		var m_px := (42.0 if is_port else 30.0) if med_is_color else (26.0 if is_port else 20.0)
		lead_icon.texture = med_tex
		lead_icon.custom_minimum_size = Vector2(m_px, m_px)
		lead_icon.modulate = Color.WHITE if med_is_color else (Color("#d9848c") if not unlocked else UiThemeBuilder.BRASS_BRIGHT)
		lead_icon.visible = true
	else:
		lead_icon.visible = false

	btn.disabled = not unlocked
	btn.set_meta("choice_index", index)
	btn.set_meta("choice_slot", default_slot)
	btn.set_meta("investigated", investigated)

	var label_text := str(choice.get("label", ""))
	if display_order < 9 and not is_port:
		label_text = "%02d   %s" % [display_order + 1, label_text]
	btn.text = label_text
	btn.tooltip_text = "\n".join(reasons) if not unlocked else (repeat_hint if investigated and not repeat_hint.is_empty() else str(choice.get("label", "")))
	var port_title_sz := 20 if label_text.length() >= 17 else 22
	btn.add_theme_font_size_override("font_size", port_title_sz if is_port else 19)

	var title_col := UiThemeBuilder.PARCHMENT
	if not unlocked:
		title_col = Color("#b8aeb0")
	elif is_deduce:
		title_col = UiThemeBuilder.BRASS_BRIGHT
	elif is_danger_choice:
		title_col = Color("#f3dfd9")
	btn.add_theme_color_override("font_color", title_col)
	btn.add_theme_color_override("font_hover_color", Color("#fff6e4"))
	btn.add_theme_color_override("font_pressed_color", UiThemeBuilder.PARCHMENT)
	btn.add_theme_color_override("font_disabled_color", Color("#b6abaa"))
	btn.icon = null

	var prev_cb: Variant = slot_data.get("bound_cb")
	if prev_cb is Callable and (prev_cb as Callable).is_valid() and btn.pressed.is_connected(prev_cb as Callable):
		btn.pressed.disconnect(prev_cb as Callable)
	var new_cb := _on_card_pressed.bind(ui, index, default_slot, investigated, repeat_hint)
	btn.pressed.connect(new_cb)
	slot_data["bound_cb"] = new_cb
	_buttons.append(btn)

	# Single-check engraved probability arc dial vs investigated check marker
	var show_arc := false
	var single_pct := -1
	if not investigated and options.size() == 1 and options[0] is Dictionary:
		single_pct = _extract_pct(options[0] as Dictionary)
		if single_pct >= 0:
			show_arc = true
			prob_arc.set_dial_size(48.0 if is_port else 38.0)
			prob_arc.set_enabled(unlocked)
			prob_arc.set_motion(motion)
			prob_arc.set_percent(float(single_pct), motion and not UiMotion.is_headless(), 0.0 if motion else -1.0)
	prob_arc.visible = show_arc
	inv_mark.visible = investigated and not show_arc

	_clear_flow(meta_flow)
	_clear_flow(skill_row)

	# Build clean inline muted segments (zero rounded pill boxes!)
	var muted_segs := PackedStringArray()
	var minutes := int(choice.get("minutes", 0))
	if minutes > 0:
		muted_segs.append("%d分" % minutes)
	if not investigated and options.size() == 1 and options[0] is Dictionary:
		var opt: Dictionary = options[0]
		var opt_name := _format_check_name(session, opt)
		var chk_dict: Dictionary = opt.get("_check", {}) if opt.get("_check") is Dictionary else {}
		var dice := int(opt.get("dice", chk_dict.get("dice", 0)))
		var seg := opt_name if show_arc else _format_check_chip(session, opt)
		if dice > 0:
			seg += " · 奖%d" % dice
		elif dice < 0:
			seg += " · 罚%d" % absi(dice)
		muted_segs.append(seg)
	if not muted_segs.is_empty():
		_add_inline_text(meta_flow, " · ".join(muted_segs), UiThemeBuilder.MUTED, is_port)

	var req_clues := _required_clues_list(choice)
	for clue: String in req_clues:
		var has_clue := session.clues.has(clue)
		_add_inline_text(
			meta_flow,
			("已证：%s" if has_clue else "需线索：%s") % clue,
			Color("#6cd2a8") if has_clue else Color("#e58a8a"),
			is_port
		)

	var req_tags := _required_tool_tags_list(choice)
	for tag: String in req_tags:
		var has_tag := session.has_method("has_tool_tag") and bool(session.call("has_tool_tag", tag))
		var tag_cn := str(UiArmoryShop.SCENE_TAG_LABELS.get(tag, tag))
		_add_inline_text(
			meta_flow,
			tag_cn if has_tag else ("需工具：%s" % tag_cn),
			Color("#6cd2a8") if has_tag else Color("#e58a8a"),
			is_port
		)

	if choice.has("bribe") and choice["bribe"] is Dictionary:
		var bc := int((choice["bribe"] as Dictionary).get("cost", 0))
		if bc > 0 and not label_text.contains("$%d" % bc) and not label_text.contains("贿赂"):
			_add_inline_text(meta_flow, "贿赂 $%d" % bc, UiThemeBuilder.BRASS_BRIGHT, is_port)

	if choice.has("shop"):
		_add_inline_text(meta_flow, "补给商店", UiThemeBuilder.BRASS_BRIGHT, is_port)

	var tools := _resolve_matching_tools(session, options)
	for tool_var: Variant in tools:
		var tool_text := _format_tool_badge(tool_var)
		if not tool_text.is_empty():
			_add_inline_text(meta_flow, tool_text, Color("#6cd2a8"), is_port)

	meta_flow.visible = meta_flow.get_child_count() > 0

	# Multi-option skill alternatives: sleek editorial underline links (>=64px tap target on portrait!)
	if not investigated and options.size() > 1:
		for opt_i in options.size():
			var opt_var: Variant = options[opt_i]
			if not opt_var is Dictionary:
				continue
			var opt: Dictionary = opt_var
			var slot := int(opt.get("slot", opt_i))
			var sk_key := str(opt.get("skill", ""))
			var full_chip := _format_check_chip(session, opt)
			var opt_pct := _extract_pct(opt)
			var opt_col := _odds_tier_color(opt_pct, unlocked)

			var chip_btn := Button.new()
			chip_btn.text = _format_compact_check_chip(session, opt)
			chip_btn.tooltip_text = full_chip + ("\n" + UiThemeBuilder.skill_tooltip(sk_key) if not UiThemeBuilder.skill_tooltip(sk_key).is_empty() else "")
			chip_btn.custom_minimum_size.y = 52.0 if is_port else 36.0
			chip_btn.disabled = not unlocked
			chip_btn.add_theme_font_size_override("font_size", 19 if is_port else 15)
			_apply_inline_skill_link(chip_btn, opt_col, is_port)
			chip_btn.pressed.connect(_on_card_pressed.bind(ui, index, slot, false, ""))
			skill_row.add_child(chip_btn)

	skill_row.visible = skill_row.get_child_count() > 0
	var inner_col := btn.get_parent() as VBoxContainer
	if inner_col != null:
		inner_col.add_theme_constant_override("separation", 2 if skill_row.visible else 4)

	if not unlocked and not reasons.is_empty():
		reason_lbl.text = "未解锁：" + "；".join(reasons)
		reason_lbl.visible = true
	else:
		reason_lbl.visible = false


func _attach_card_juice(card: PanelContainer, btn: BaseButton, motion: bool) -> void:
	if card.has_meta(META_CARD_JUICE):
		return
	card.set_meta(META_CARD_JUICE, true)
	var card_id := card.get_instance_id()
	btn.resized.connect(func() -> void:
		var c := instance_from_id(card_id)
		if c is Control and is_instance_valid(c):
			UiMotion.sync_center_pivot(c as Control)
	)
	if UiMotion.is_headless() or not motion:
		return
	var btn_id := btn.get_instance_id()
	btn.mouse_entered.connect(func() -> void:
		var c := instance_from_id(card_id) as Control
		var b := instance_from_id(btn_id) as BaseButton
		if c == null or not is_instance_valid(c) or not c.is_inside_tree() or (b != null and b.disabled):
			return
		if UiMotion.is_inside_active_scroll(c):
			return
		_kill_card_juice(c)
		UiMotion.sync_center_pivot(c)
		UiMotion.set_foil_param(c, &"hover_amount", 0.85)
		var tw := c.create_tween()
		tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "scale", Vector2(1.010, 1.010), 0.14)
		c.set_meta(META_CARD_JUICE_TW, tw)
	)
	btn.mouse_exited.connect(func() -> void:
		var c := instance_from_id(card_id) as Control
		if c == null or not is_instance_valid(c) or not c.is_inside_tree():
			return
		_kill_card_juice(c)
		UiMotion.set_foil_param(c, &"hover_amount", 0.0)
		UiMotion.set_foil_param(c, &"press_amount", 0.0)
		var tw := c.create_tween()
		tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "scale", Vector2.ONE, 0.16)
		c.set_meta(META_CARD_JUICE_TW, tw)
	)
	btn.focus_entered.connect(func() -> void:
		var c := instance_from_id(card_id) as Control
		var b := instance_from_id(btn_id) as BaseButton
		if c == null or not is_instance_valid(c) or not c.is_inside_tree() or (b != null and b.disabled):
			return
		UiMotion.set_foil_param(c, &"hover_amount", 0.85)
	)
	btn.focus_exited.connect(func() -> void:
		var c := instance_from_id(card_id) as Control
		if c == null or not is_instance_valid(c) or not c.is_inside_tree():
			return
		UiMotion.set_foil_param(c, &"hover_amount", 0.0)
	)
	btn.button_down.connect(func() -> void:
		var c := instance_from_id(card_id) as Control
		var b := instance_from_id(btn_id) as BaseButton
		if c == null or not is_instance_valid(c) or not c.is_inside_tree():
			return
		if b != null and b.disabled:
			return
		if UiMotion.is_inside_active_scroll(c):
			return
		_kill_card_juice(c)
		c.set_meta(META_CARD_DOWN_POS, b.get_global_mouse_position())
		UiMotion.sync_center_pivot(c)
		UiMotion.set_foil_param(c, &"press_amount", 0.92)
		var tw := c.create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "scale", Vector2(0.976, 0.970), 0.065)
		c.set_meta(META_CARD_JUICE_TW, tw)
	)
	btn.button_up.connect(func() -> void:
		var c := instance_from_id(card_id) as Control
		var b := instance_from_id(btn_id) as BaseButton
		if c == null or not is_instance_valid(c) or not c.is_inside_tree():
			return
		_kill_card_juice(c)
		var dragged := UiMotion.is_inside_active_scroll(c)
		if b != null and c.has_meta(META_CARD_DOWN_POS):
			var down_pos: Vector2 = c.get_meta(META_CARD_DOWN_POS)
			dragged = dragged or (b.get_global_mouse_position().distance_to(down_pos) > 12.0)
			c.remove_meta(META_CARD_DOWN_POS)
		var hovered := (not dragged) and b != null and b.is_hovered() and not b.disabled
		UiMotion.set_foil_param(c, &"press_amount", 0.0)
		if dragged:
			UiMotion.set_foil_param(c, &"hover_amount", 0.0)
		var tw := c.create_tween()
		tw.set_trans(Tween.TRANS_BACK if not dragged else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "scale", Vector2(1.010, 1.010) if hovered else Vector2.ONE, 0.18 if not dragged else 0.10)
		c.set_meta(META_CARD_JUICE_TW, tw)
	)


func _choice_plate_stylebox(plate_key: String, tint: Color, is_port: bool) -> StyleBox:
	var cache_key := "%s|%s|%d" % [plate_key, tint.to_html(true), 1 if is_port else 0]
	if _plate_sb_cache.has(cache_key):
		return _plate_sb_cache[cache_key] as StyleBox
	var sb: StyleBox
	if UiAaaAssets.has_plate(plate_key):
		var side_pad := 58.0 if is_port else 54.0
		if plate_key == "choice_danger_plate":
			side_pad += 4.0
		var v_pad := 14.0 if is_port else 10.0
		sb = UiAaaAssets.plate_stylebox(plate_key, tint, Vector4(side_pad, v_pad, side_pad, v_pad))
	else:
		var fill := Color("#201017ee") if plate_key == "choice_danger_plate" else UiThemeBuilder.SURFACE_CONTAINER
		var border := UiThemeBuilder.CRIMSON_BRIGHT if plate_key == "choice_danger_plate" else UiThemeBuilder.BRASS_DIM
		sb = UiThemeBuilder.flat_box(fill, border, 1, 6, 20, 12)
	_plate_sb_cache[cache_key] = sb
	return sb


func _odds_tier_color(pct: int, unlocked: bool) -> Color:
	if not unlocked:
		return UiThemeBuilder.MUTED
	if pct >= 70:
		return Color("#5cd4a6")
	if pct >= 45:
		return Color("#c8a566")
	if pct >= 0:
		return Color("#d94d5c")
	return UiThemeBuilder.BRASS_BRIGHT


func _apply_transparent_btn(btn: Button) -> void:
	if _transparent_empty_sb == null:
		_transparent_empty_sb = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 2, 0)
	if _transparent_focus_sb == null:
		_transparent_focus_sb = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c55"), 1, 4, 2, 0)
	btn.add_theme_stylebox_override("normal", _transparent_empty_sb)
	btn.add_theme_stylebox_override("hover", _transparent_empty_sb)
	btn.add_theme_stylebox_override("pressed", _transparent_empty_sb)
	btn.add_theme_stylebox_override("disabled", _transparent_empty_sb)
	btn.add_theme_stylebox_override("focus", _transparent_focus_sb)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _apply_inline_skill_link(btn: Button, text_col: Color, is_port: bool) -> void:
	var cache_key := "%s|%d" % [text_col.to_html(true), 1 if is_port else 0]
	var pack: Dictionary
	if _skill_link_sb_cache.has(cache_key):
		pack = _skill_link_sb_cache[cache_key]
	else:
		var n := StyleBoxFlat.new()
		n.bg_color = Color.TRANSPARENT
		n.border_color = Color(text_col.r, text_col.g, text_col.b, 0.78)
		n.border_width_bottom = 2
		n.content_margin_left = 4.0
		n.content_margin_right = 4.0
		n.content_margin_top = 4.0 if is_port else 2.0
		n.content_margin_bottom = 4.0 if is_port else 2.0
		var h := n.duplicate() as StyleBoxFlat
		h.bg_color = Color(0.78, 0.65, 0.40, 0.12)
		h.border_color = UiThemeBuilder.BRASS_BRIGHT
		var p := n.duplicate() as StyleBoxFlat
		p.bg_color = Color(0.61, 0.11, 0.18, 0.24)
		p.border_color = UiThemeBuilder.CRIMSON_BRIGHT
		var d := n.duplicate() as StyleBoxFlat
		d.border_color = Color(0.6, 0.56, 0.52, 0.25)
		var f := UiThemeBuilder.flat_box(Color.TRANSPARENT, UiThemeBuilder.BRASS_BRIGHT, 1, 4, 4, 4)
		pack = {"n": n, "h": h, "p": p, "d": d, "f": f}
		_skill_link_sb_cache[cache_key] = pack
	btn.add_theme_stylebox_override("normal", pack["n"])
	btn.add_theme_stylebox_override("hover", pack["h"])
	btn.add_theme_stylebox_override("pressed", pack["p"])
	btn.add_theme_stylebox_override("disabled", pack["d"])
	btn.add_theme_stylebox_override("focus", pack["f"])
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color("#fff6e4"))
	btn.add_theme_color_override("font_pressed_color", UiThemeBuilder.PARCHMENT)
	btn.add_theme_color_override("font_disabled_color", Color("#766e66"))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _add_inline_text(parent: Container, text: String, fg: Color, is_port: bool) -> void:
	if parent.get_child_count() > 0:
		var sep := Label.new()
		sep.text = "·"
		sep.add_theme_color_override("font_color", UiThemeBuilder.BRASS_DIM)
		sep.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL if is_port else 15)
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(sep)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", fg)
	lbl.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL if is_port else 15)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(lbl)


func _make_lead_medallion(med_name: String, px: int) -> TextureRect:
	var tex := UiAaaAssets.medallion(med_name)
	if tex == null:
		return null
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(float(px), float(px))
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _is_danger_choice(choice: Dictionary, options: Array, is_danger_scene: bool) -> bool:
	if bool(choice.get("danger", false)) or bool(choice.get("high_risk", false)) or bool(choice.get("mythos", false)):
		return true
	if choice.has("combat") or choice.has("bribe"):
		return true
	if str(choice.get("mood", "")).to_lower() == "danger":
		return true
	for opt_var: Variant in options:
		if opt_var is Dictionary:
			var sk := str((opt_var as Dictionary).get("skill", "")).to_lower()
			if sk in ["cthulhu_mythos", "sanity", "san", "firearms", "brawl", "fight"]:
				return true
	return is_danger_scene and bool(choice.get("combat_trigger", false))


func _scene_is_danger(session: StorySession) -> bool:
	if session == null:
		return false
	var sc: Dictionary = session.current()
	return str(sc.get("mood", "")).to_lower() == "danger"


func _resolve_lead_medallion(choice: Dictionary, options: Array, unlocked: bool, investigated: bool, is_danger_choice: bool) -> String:
	if not unlocked:
		return "lock"
	if choice.has("shop"):
		return "nav_bag"
	if choice.has("deduce"):
		return "nav_deduce"
	if choice.has("bribe"):
		return "nav_cases"
	if is_danger_choice:
		return "act_attack"
	if not options.is_empty() and not investigated:
		var sk := str((options[0] as Dictionary).get("skill", "")).to_lower() if options[0] is Dictionary else ""
		if sk in ["spot_hidden", "observe", "psychology", "reason", "library_use"]:
			return "nav_deduce"
		if sk in ["occult", "cthulhu_mythos"]:
			return "act_spell"
		if sk in ["dodge", "stealth", "agility"]:
			return "act_dodge"
		if sk in ["first_aid", "medicine"]:
			return "act_heal"
		return "nav_notebook"
	return ""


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
	body.add_child(ui.call("_wrap", msg, UiThemeBuilder.PARCHMENT, 24 if is_port else 18))

	var ui_id := ui.get_instance_id()
	var yes_btn: Button = ui.call("_button", "确定再调查", func() -> void:
		var u := instance_from_id(ui_id)
		if u != null:
			if u.has_method("_close_modal"):
				u.call("_close_modal", false)
			if u.has_method("_repeat_choice"):
				u.call("_repeat_choice", index)
	, "primary")
	yes_btn.custom_minimum_size.y = btn_h
	yes_btn.add_theme_font_size_override("font_size", 24 if is_port else 18)
	body.add_child(yes_btn)

	var no_btn: Button = ui.call("_button", "返回选择", func() -> void:
		var u := instance_from_id(ui_id)
		if u != null and u.has_method("_close_modal"):
			u.call("_close_modal")
	, "quiet")
	no_btn.custom_minimum_size.y = btn_h
	no_btn.add_theme_font_size_override("font_size", 24 if is_port else 18)
	body.add_child(no_btn)


func _update_footer(investigated_count: int) -> void:
	if investigated_count <= 0:
		if is_instance_valid(_footer_wrap):
			_footer_wrap.visible = false
		return
	if not is_instance_valid(_footer_wrap):
		_footer_wrap = VBoxContainer.new()
		_footer_wrap.name = "_FooterHint"
		_footer_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_footer_wrap.add_theme_constant_override("separation", 4)
		_footer_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_footer_wrap.add_child(UiAaaAssets.make_divider(16.0, Color(1.0, 1.0, 1.0, 0.55)))
		_footer_label = Label.new()
		_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_footer_label.add_theme_color_override("font_color", Color("#c9bfb2"))
		_footer_label.add_theme_color_override("font_outline_color", Color("#0d0c12ee"))
		_footer_label.add_theme_constant_override("outline_size", 2)
		_footer_label.add_theme_color_override("font_shadow_color", Color("#0d0c12e0"))
		_footer_label.add_theme_constant_override("shadow_offset_y", 1)
		_footer_label.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
		_footer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_footer_wrap.add_child(_footer_label)
		add_child(_footer_wrap)
	_footer_label.text = "含 %d 项已调查地点 · 点击可复查上次记录" % investigated_count
	_footer_wrap.visible = true
	move_child(_footer_wrap, get_child_count() - 1)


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


func _extract_pct(opt: Dictionary) -> int:
	if opt.has("chance"):
		return int(opt["chance"])
	if opt.has("percent"):
		return int(opt["percent"])
	if opt.has("probability"):
		var p := float(opt["probability"])
		return roundi(p * 100.0) if p <= 1.0 else roundi(p)
	if opt.has("threshold"):
		return int(opt["threshold"])
	return -1


func _format_check_name(session: StorySession, opt: Dictionary) -> String:
	var skill_key := str(opt.get("skill", ""))
	var title := str(opt.get("label", opt.get("skill_name", ""))).strip_edges()
	if title.is_empty():
		title = UiThemeBuilder.skill_label(session, skill_key)
	return title


func _format_compact_check_chip(session: StorySession, opt: Dictionary) -> String:
	var skill_key := str(opt.get("skill", ""))
	var raw_title := str(opt.get("label", opt.get("skill_name", ""))).strip_edges()
	var short_title := UiThemeBuilder.skill_label(session, skill_key)
	if not raw_title.is_empty() and raw_title.length() <= 6:
		short_title = raw_title
	elif short_title.is_empty() or short_title == skill_key:
		short_title = raw_title.left(6)
	var pct := _extract_pct(opt)
	return "%s %d%%" % [short_title, pct] if pct >= 0 else short_title


func _format_check_chip(session: StorySession, opt: Dictionary) -> String:
	var title := _format_check_name(session, opt)
	var pct := _extract_pct(opt)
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


func _required_tool_tags_list(choice: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var raw: Variant = choice.get("requires_tool_tag", choice.get("required_tool_tag", null))
	if raw is String:
		var s := str(raw).strip_edges()
		if not s.is_empty():
			out.append(s)
	elif raw is Array:
		for item: Variant in (raw as Array):
			var s := str(item).strip_edges()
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
	for slot_var: Variant in _card_pool:
		if slot_var is Dictionary:
			var card: Variant = (slot_var as Dictionary).get("card")
			if card is Node and is_instance_valid(card):
				_kill_card_juice(card as Node)
				UiMotion.kill_motion(card as Node)
	_buttons.clear()
	_card_pool.clear()
	_plate_sb_cache.clear()
	_skill_link_sb_cache.clear()
