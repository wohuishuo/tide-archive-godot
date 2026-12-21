class_name UiGrowthScreen
extends RefCounted
## Ceremonial Post-Case CoC 7e 1d100 Skill Growth Reveal:
## Aged grimoire dossier header, exact breakthrough probability UiProbArc dials before rolling,
## sculpted brass roll sockets, and dramatic 3D wax_seal_gold.png breakthrough stamps slammed via
## UiMotion.slam_stamp with ambient ember motes. Zero freed-lambda risk; instant in headless.

const COLOR_EMERALD_BRIGHT := Color("#5cd4a6")
const SEAL_INK := Color("#2a1506")
const SEAL_RIM := Color("#f5d996cc")
const MAX_FOIL_CARDS := 6

static var _display_font_cache: Font = null
static var _plate_sb_cache: Dictionary = {}
static var _calm_card_sb: StyleBoxFlat = null
static var _enamel_sb_cache: Dictionary = {}
static var _rolling_guard := false


static func show(ui: Object, results: Array = []) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var session: StorySession = ui.get("_session") as StorySession
	if session == null:
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var ticked := _collect_ticked_skills(session)

	var subtitle := "已标记 %d 项技能 · 掷 1d100 高于当前值即 +1d10" % ticked.size()
	var body: VBoxContainer = ui.call("_open_modal", "结案技能成长仪式", subtitle)
	if body == null:
		return

	_skin_modal_shell(body)
	body.add_theme_constant_override("separation", UiThemeBuilder.GRID_SM)
	var motion := UiThemeBuilder.motion_enabled(ui) and not UiMotion.is_headless()

	if ticked.is_empty() and results.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_card.add_theme_stylebox_override("panel", _cached_plate_sb("grimoire_folio_bg", Color.WHITE, Vector4(24.0, 22.0, 24.0, 22.0)))
		empty_card.add_child(ui.call("_wrap", "本局调查中尚未触发可标记成长的常规技能成功检定。下次积极运用专业技能即可在结案时进行成长检定！", UiThemeBuilder.MUTED, 21))
		body.add_child(empty_card)

		var close_btn := UiThemeBuilder.make_primary_btn("返回结案结算", "nav_cases", false)
		close_btn.add_theme_constant_override("outline_size", 0)
		close_btn.custom_minimum_size.y = 88.0 if is_port else 56.0
		close_btn.pressed.connect(_close.bind(ui))
		body.add_child(close_btn)
		_append_safe_footer(body, is_port)
		return

	if results.is_empty():
		_render_pre_roll(ui, session, body, ticked, is_port, motion)
	else:
		_render_post_roll(ui, session, body, results, is_port, motion)

	_append_safe_footer(body, is_port)


static func _render_pre_roll(ui: Object, session: StorySession, body: VBoxContainer, ticked: Array[String], is_port: bool, motion: bool) -> void:
	# Atmospheric grimoire folio banner w/ occult rings + tilted classified seal.
	var hero_card := PanelContainer.new()
	hero_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_card.add_theme_stylebox_override("panel", _cached_plate_sb("grimoire_folio_bg", Color.WHITE, Vector4(24.0, 20.0, 24.0, 20.0)))
	body.add_child(hero_card)

	if motion:
		UiMotion.attach_ambient_motes(hero_card, "dust", 14, true)

	var hero_col := VBoxContainer.new()
	hero_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_col.add_theme_constant_override("separation", 10)
	hero_card.add_child(hero_col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	hero_col.add_child(head)
	var sp_tex := UiAaaAssets.medallion("act_spell")
	if sp_tex != null:
		var ic := TextureRect.new()
		ic.texture = sp_tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(44, 44)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(ic)

	var head_lbl := Label.new()
	head_lbl.text = "待成长技能清单（%d 项）" % ticked.size()
	head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_lbl.add_theme_font_override("font", _load_display_font())
	head_lbl.add_theme_font_size_override("font_size", 26 if is_port else 24)
	head_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	head.add_child(head_lbl)

	var rule_lbl: Label = ui.call("_wrap", "依第七版规则：为每项打钩技能投掷 1d100，若结果大于当前技能值（或掷出 96–100），立即加盖金蜡印并获 +1d10 点永久成长！", UiThemeBuilder.PARCHMENT, 21)
	hero_col.add_child(rule_lbl)

	body.add_child(UiAaaAssets.make_divider(22.0))

	var list_box := VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 10)
	body.add_child(list_box)

	for sk_key: String in ticked:
		var cur_val := _skill_value(session, sk_key)
		var sk_label := UiThemeBuilder.skill_label(session, sk_key)
		var breakthrough_pct := clampf(float(maxi(5, 100 - cur_val)), 5.0, 95.0)

		var row_card := PanelContainer.new()
		row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_card.add_theme_stylebox_override("panel", _cached_plate_sb("choice_tarot_plate", Color.WHITE, Vector4(56.0, 18.0, 56.0, 18.0)))
		list_box.add_child(row_card)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 14)
		row_card.add_child(row)

		var dial := UiProbArc.create(breakthrough_pct, 56.0, true, motion)
		dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dial)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var n_lbl := Label.new()
		n_lbl.text = sk_label
		n_lbl.add_theme_font_override("font", _load_display_font())
		n_lbl.add_theme_font_size_override("font_size", 24)
		n_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
		info.add_child(n_lbl)

		var meta := Label.new()
		meta.text = "当前 %d%% · 需掷出 > %d 或 96–100" % [cur_val, cur_val]
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		meta.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
		meta.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
		info.add_child(meta)

		var pip := Label.new()
		pip.text = "待印"
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.add_theme_font_override("font", _load_display_font())
		pip.add_theme_font_size_override("font_size", 20)
		pip.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
		row.add_child(pip)

	if motion:
		UiMotion.cascade_children(list_box, 0.025, 0.20, 0.0, true, 6)

	var roll_btn := UiThemeBuilder.make_primary_btn("投掷 1d100 成长检定", "act_spell", false)
	roll_btn.add_theme_constant_override("outline_size", 0)
	roll_btn.custom_minimum_size.y = 92.0 if is_port else 58.0
	var rb_id := roll_btn.get_instance_id()
	roll_btn.pressed.connect(func() -> void:
		var b_obj := instance_from_id(rb_id)
		if b_obj is Button:
			(b_obj as Button).disabled = true
		_run_growth_ceremony(ui, session)
	)
	body.add_child(roll_btn)


static func _render_post_roll(ui: Object, session: StorySession, body: VBoxContainer, results: Array, is_port: bool, motion: bool) -> void:
	var improved_count := 0
	var total_gain := 0
	for r_var: Variant in results:
		if r_var is Dictionary and bool((r_var as Dictionary).get("improved", false)):
			improved_count += 1
			total_gain += int((r_var as Dictionary).get("gain", 0))

	# Ceremonial verdict banner w/ grimoire backdrop, ambient embers & hero wax seal slam.
	var sum_card := PanelContainer.new()
	sum_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var banner_tint := Color(1.12, 1.04, 0.90, 1.0) if improved_count > 0 else Color(0.90, 0.88, 0.94, 1.0)
	sum_card.add_theme_stylebox_override("panel", _cached_plate_sb("grimoire_folio_bg", banner_tint, Vector4(24.0, 20.0, 24.0, 20.0)))
	body.add_child(sum_card)

	if motion and improved_count > 0:
		UiMotion.attach_ambient_motes(sum_card, "ember", 20, true)

	var sum_row := HBoxContainer.new()
	sum_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_row.add_theme_constant_override("separation", 16)
	sum_card.add_child(sum_row)

	var hero_seal_size := 84.0 if is_port else 70.0
	var hero_seal_wrap := _build_wax_seal(
		"wax_seal_gold" if improved_count > 0 else "wax_seal_crimson",
		"",
		hero_seal_size,
		-6.0 if improved_count > 0 else -3.0,
		improved_count > 0
	)
	sum_row.add_child(hero_seal_wrap)
	if motion:
		UiMotion.slam_stamp(hero_seal_wrap.get_child(0) as Control, 0.36, -6.0 if improved_count > 0 else -3.0, 2.15, true)

	var sum_col := VBoxContainer.new()
	sum_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sum_col.add_theme_constant_override("separation", 4)
	sum_row.add_child(sum_col)

	var verdict := Label.new()
	verdict.text = ("突破 %d / %d 项" % [improved_count, results.size()]) if improved_count > 0 else "经验已铭刻档案"
	verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	verdict.add_theme_font_override("font", _load_display_font())
	verdict.add_theme_font_size_override("font_size", 30 if is_port else 26)
	verdict.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if improved_count > 0 else UiThemeBuilder.PARCHMENT)
	sum_col.add_child(verdict)

	var sub_text := ("成长结算完成 · 累计永久提升 +%d 点！" % total_gain) if improved_count > 0 else ("本次 %d 项成长检定均未突破瓶颈，实战经验已留存。" % results.size())
	var sub_lbl: Label = ui.call("_wrap", sub_text, COLOR_EMERALD_BRIGHT if improved_count > 0 else UiThemeBuilder.MUTED, 20)
	sum_col.add_child(sub_lbl)

	body.add_child(UiAaaAssets.make_divider(24.0))

	var cards_box := VBoxContainer.new()
	cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_box.add_theme_constant_override("separation", 12)
	body.add_child(cards_box)

	var seal_rotations := [-6.0, 5.0, -4.0, 7.0, -5.0, 4.0]
	var foil_cards_used := 0
	for i in results.size():
		var r_var: Variant = results[i]
		if not r_var is Dictionary:
			continue
		var r := r_var as Dictionary
		var improved := bool(r.get("improved", false))
		var sk_label := str(r.get("label", UiThemeBuilder.skill_label(session, str(r.get("skill", "")))))
		var old_val := int(r.get("old_value", 0))
		var rolled := int(r.get("rolled", 0))
		var gain := int(r.get("gain", 0))
		var new_val := int(r.get("new_value", old_val))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if improved:
			card.add_theme_stylebox_override("panel", _cached_plate_sb("choice_tarot_plate", Color(1.14, 1.04, 0.88, 1.0), Vector4(56.0, 18.0, 56.0, 18.0)))
			if foil_cards_used < MAX_FOIL_CARDS:
				foil_cards_used += 1
				UiAaaAssets.apply_foil(card, {"plate_key": "choice_tarot_plate", "idle_breath": 0.28, "foil_strength": 0.50})
		else:
			if _calm_card_sb == null:
				_calm_card_sb = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.HAIRLINE, 0, 6, 16, 12)
				_calm_card_sb.border_width_bottom = 1
				_calm_card_sb.border_color = UiThemeBuilder.BRASS_DIM
			card.add_theme_stylebox_override("panel", _calm_card_sb)
		cards_box.add_child(card)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		# Sculpted brass recessed 1d100 roll socket w/ dark obsidian enamel backing disc for crisp legibility.
		var sock_px := 86.0 if is_port else 70.0
		var sock := PanelContainer.new()
		sock.custom_minimum_size = Vector2(sock_px, sock_px)
		sock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sock.add_theme_stylebox_override("panel", _cached_plate_sb("slot_socket_frame", Color.WHITE if improved else Color(0.75, 0.72, 0.78, 0.9), Vector4(10.0, 10.0, 10.0, 10.0)))
		row.add_child(sock)

		var sock_center := CenterContainer.new()
		sock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sock.add_child(sock_center)

		var disc_px := 54.0 if is_port else 44.0
		var enamel := Panel.new()
		enamel.custom_minimum_size = Vector2(disc_px, disc_px)
		enamel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		enamel.add_theme_stylebox_override("panel", _cached_enamel_sb(improved, disc_px))
		sock_center.add_child(enamel)

		var roll_lbl := Label.new()
		roll_lbl.text = "%02d" % rolled
		roll_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		roll_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		roll_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		roll_lbl.add_theme_font_override("font", _load_display_font())
		roll_lbl.add_theme_font_size_override("font_size", 26 if is_port else 22)
		roll_lbl.add_theme_color_override("font_color", Color("#5fe0a0") if improved else Color("#f5ebd6"))
		roll_lbl.add_theme_color_override("font_outline_color", Color("#07060bf5"))
		roll_lbl.add_theme_constant_override("outline_size", 2)
		roll_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		enamel.add_child(roll_lbl)

		# Center skill breakthrough readout.
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.add_theme_constant_override("separation", 3)
		row.add_child(col)

		var name_lbl := Label.new()
		name_lbl.text = sk_label
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_override("font", _load_display_font())
		name_lbl.add_theme_font_size_override("font_size", 24)
		name_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if improved else UiThemeBuilder.PARCHMENT)
		col.add_child(name_lbl)

		var delta_lbl := Label.new()
		delta_lbl.text = ("+%d 点  ·  %d → %d" % [gain, old_val, new_val]) if improved else ("未突破（%d）" % old_val)
		delta_lbl.add_theme_font_size_override("font_size", 20 if improved else 19)
		delta_lbl.add_theme_color_override("font_color", COLOR_EMERALD_BRIGHT if improved else UiThemeBuilder.MUTED)
		col.add_child(delta_lbl)

		var note_lbl := Label.new()
		note_lbl.text = "掷出 %02d（需 > %d）%s" % [rolled, old_val, " · 突破成功！" if improved else " · 未达阈值"]
		note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note_lbl.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
		note_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT if improved else UiThemeBuilder.MUTED)
		col.add_child(note_lbl)

		# Right 3D gold wax breakthrough stamp (pure embossed relief, zero text collision).
		if improved:
			var rot_deg: float = float(seal_rotations[i % seal_rotations.size()])
			var stamp_wrap := _build_wax_seal("wax_seal_gold", "", 74.0 if is_port else 62.0, rot_deg, true)
			row.add_child(stamp_wrap)
			if motion:
				UiMotion.slam_stamp(stamp_wrap.get_child(0) as Control, 0.34 + minf(float(i) * 0.08, 0.45), rot_deg, 2.25, true)
		else:
			var ink_tag := Label.new()
			ink_tag.text = "铭刻"
			ink_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ink_tag.add_theme_font_override("font", _load_display_font())
			ink_tag.add_theme_font_size_override("font_size", 20)
			ink_tag.add_theme_color_override("font_color", Color("#9c938a99"))
			row.add_child(ink_tag)

	if motion:
		UiMotion.cascade_children(cards_box, 0.032, 0.22, 0.0, true, 6)

	var done_btn := UiThemeBuilder.make_primary_btn("收起成长仪式", "nav_save", false)
	done_btn.add_theme_constant_override("outline_size", 0)
	done_btn.custom_minimum_size.y = 92.0 if is_port else 58.0
	done_btn.pressed.connect(_close.bind(ui))
	body.add_child(done_btn)


static func _build_wax_seal(ornament_name: String, caption: String, px: float, rot_deg: float, bright: bool) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(px, px)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var inner := Control.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.pivot_offset = Vector2(px * 0.5, px * 0.5)
	inner.rotation_degrees = rot_deg
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(inner)

	var tex := UiAaaAssets.ornament(ornament_name)
	if tex != null:
		var img := TextureRect.new()
		img.texture = tex
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		img.modulate = Color.WHITE if bright else Color(0.78, 0.72, 0.74, 0.90)
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(img)

	if not caption.is_empty():
		var lbl := Label.new()
		lbl.text = caption
		lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", _load_display_font())
		lbl.add_theme_font_size_override("font_size", 19 if px >= 74.0 else 18)
		lbl.add_theme_color_override("font_color", SEAL_INK if ornament_name == "wax_seal_gold" else UiThemeBuilder.PARCHMENT)
		lbl.add_theme_color_override("font_outline_color", SEAL_RIM if ornament_name == "wax_seal_gold" else Color("#1c0608cc"))
		lbl.add_theme_constant_override("outline_size", 2)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(lbl)

	return holder


static func _skin_modal_shell(body: VBoxContainer) -> void:
	var node: Node = body.get_parent()
	for _i in 4:
		if node == null:
			return
		if node is PanelContainer and node.get_parent() is HBoxContainer:
			UiAaaAssets.attach_folio_frame(node as Control, false, false, Vector4(36.0, 30.0, 36.0, 34.0))
			return
		node = node.get_parent()


static func _append_safe_footer(body: VBoxContainer, is_port: bool) -> void:
	var insets := UiThemeBuilder.safe_insets(body, 28.0 if is_port else 12.0, 0.0)
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(0.0, float(insets["bottom"]))
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(tail)


static func _run_growth_ceremony(ui: Object, session: StorySession) -> void:
	if _rolling_guard:
		return
	_rolling_guard = true
	var results: Array = []
	if session != null and session.has_method("run_skill_growth"):
		var raw: Variant = session.call("run_skill_growth")
		if raw is Array:
			results = raw
	else:
		var occ_script := load("res://scripts/occupations.gd")
		for sk_key: String in _collect_ticked_skills(session):
			var cur := _skill_value(session, sk_key)
			var res: Dictionary = {"rolled": 50, "improved": false, "gain": 0, "old_value": cur, "new_value": cur}
			if occ_script != null and occ_script.has_method("roll_skill_growth"):
				var raw_r: Variant = occ_script.call("roll_skill_growth", cur)
				if raw_r is Dictionary:
					res = raw_r
			res["skill"] = sk_key
			res["label"] = UiThemeBuilder.skill_label(session, sk_key)
			results.append(res)

	var any_improved := false
	for r_var: Variant in results:
		if r_var is Dictionary and bool((r_var as Dictionary).get("improved", false)):
			any_improved = true
			break

	if not UiMotion.is_headless():
		var audio: Variant = ui.get("_audio")
		if audio is Object and (audio as Object).has_method("sfx"):
			(audio as Object).call("sfx", "skill_up" if any_improved else "roll_fail")
		var fx: Variant = ui.get("_fx")
		if any_improved and fx is Object and (fx as Object).has_method("flash"):
			(fx as Object).call("flash", UiThemeBuilder.BRASS_BRIGHT, 0.24, 0.45)

	if ui != null and ui.has_method("_save"):
		ui.call("_save")
	show(ui, results)
	_rolling_guard = false


static func _collect_ticked_skills(session: StorySession) -> Array[String]:
	var out: Array[String] = []
	if session == null:
		return out
	var raw: Variant = session.get("ticked_skills")
	if raw is Dictionary:
		for k: Variant in (raw as Dictionary).keys():
			if bool((raw as Dictionary)[k]):
				out.append(str(k))
	elif raw is Array:
		for k: Variant in (raw as Array):
			out.append(str(k))
	out.sort()
	return out


static func _skill_value(session: StorySession, key: String) -> int:
	if session != null and session.has_method("skill_value"):
		return int(session.call("skill_value", key))
	return 50


static func _close(ui: Object) -> void:
	if ui != null and ui.has_method("_close_modal"):
		ui.call("_close_modal")


static func _cached_plate_sb(plate_key: String, tint: Color, pad: Vector4) -> StyleBoxTexture:
	var key := "%s|%s|%s" % [plate_key, tint.to_html(true), str(pad)]
	if _plate_sb_cache.has(key):
		return _plate_sb_cache[key] as StyleBoxTexture
	var sb := UiAaaAssets.plate_stylebox(plate_key, tint, pad)
	_plate_sb_cache[key] = sb
	return sb


static func _cached_enamel_sb(improved: bool, disc_px: float) -> StyleBoxFlat:
	var key := "%d_%d" % [1 if improved else 0, int(roundf(disc_px))]
	if _enamel_sb_cache.has(key):
		return _enamel_sb_cache[key] as StyleBoxFlat
	var sb := UiThemeBuilder.flat_box(
		Color("#0e0d14eb"),
		Color("#c8a56699") if improved else Color("#9c938a55"),
		1,
		int(roundf(disc_px * 0.5)),
		0,
		0
	)
	_enamel_sb_cache[key] = sb
	return sb


static func _load_display_font() -> Font:
	if _display_font_cache != null:
		return _display_font_cache
	if ResourceLoader.exists("res://art/display.otf"):
		_display_font_cache = load("res://art/display.otf") as Font
		if _display_font_cache != null:
			return _display_font_cache
	return ThemeDB.fallback_font


static func clear_caches() -> void:
	_display_font_cache = null
	_plate_sb_cache.clear()
	_calm_card_sb = null
	_enamel_sb_cache.clear()
	_rolling_guard = false
