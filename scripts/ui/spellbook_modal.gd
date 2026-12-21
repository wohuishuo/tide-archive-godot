class_name UiSpellbook
extends RefCounted
## CoC 7e Forbidden Grimoire Folio modal supporting Combat and Field casting.
## Tactile obsidian-leather modal folio, grimoire_folio_bg occult watermark,
## ornate brass dividers, glowing act_spell metallic medallions, antique-gold MP
## and amethyst SAN ink seals, and sculpted crimson-lacquer cast buttons.

const FONT_DISPLAY := "res://art/display.otf"
const FONT_BODY := "res://art/interface.otf"

const SEAL_GOLD_BG := Color("#231b10d8")
const SEAL_GOLD_INK := Color("#e2c68c")
const SEAL_GOLD_RULE := Color("#c8a566b8")

const SEAL_SAN_BG := Color("#1c1428d8")
const SEAL_SAN_INK := Color("#cfb0f2")
const SEAL_SAN_RULE := Color("#8a66b8b8")

const SEAL_BAD_BG := Color("#2b1016de")
const SEAL_BAD_INK := Color("#f08594")
const SEAL_BAD_RULE := Color("#c4283ecc")

static var _glow_tex_cache: Dictionary = {}
static var _cast_btn_styles_cache: Dictionary = {}
static var _scrollbar_styles_cache: Dictionary = {}
static var _spell_catalog_script: GDScript = null


static func clear_caches() -> void:
	_glow_tex_cache.clear()
	_cast_btn_styles_cache.clear()
	_scrollbar_styles_cache.clear()
	_spell_catalog_script = null

const META_SB_TAG := &"_spellbook_modal_tag"
const META_SB_BODY := &"_spellbook_modal_body"
const META_SB_SCROLL := &"_spellbook_modal_scroll"


static func _acquire_body(ui: Object, heading: String, mode_tag: String) -> Dictionary:
	var existing_modal: Variant = ui.get("_modal")
	if is_instance_valid(existing_modal) and existing_modal is Node:
		var m := existing_modal as Node
		if str(m.get_meta(META_SB_TAG, "")) == mode_tag:
			var prev_body: Variant = m.get_meta(META_SB_BODY, null)
			var prev_scroll: Variant = m.get_meta(META_SB_SCROLL, null)
			if is_instance_valid(prev_body) and prev_body is VBoxContainer:
				var pb := prev_body as VBoxContainer
				var sc := prev_scroll as ScrollContainer if is_instance_valid(prev_scroll) else null
				var saved_scroll := sc.scroll_vertical if sc != null else 0
				for ch: Node in pb.get_children():
					UiMotion.kill_motion(ch)
					pb.remove_child(ch)
					ch.queue_free()
				return {"body": pb, "scroll": sc, "reused": true, "saved_scroll": saved_scroll}

	var body: VBoxContainer = ui.call("_open_modal", heading, "")
	var sc_new := body.get_parent() as ScrollContainer if body != null else null
	var modal_now: Variant = ui.get("_modal")
	if is_instance_valid(modal_now) and modal_now is Node:
		var mn := modal_now as Node
		mn.set_meta(META_SB_TAG, mode_tag)
		mn.set_meta(META_SB_BODY, body)
		if sc_new != null:
			mn.set_meta(META_SB_SCROLL, sc_new)
	return {"body": body, "scroll": sc_new, "reused": false, "saved_scroll": 0}


static func show(ui: Object, mode: String = "field", feedback: String = "", feedback_good: bool = true) -> void:
	if ui == null or not is_instance_valid(ui) or not ui.has_method("_open_modal"):
		return
	var session: StorySession = ui.get("_session") as StorySession
	if session == null:
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var in_combat := mode == "combat" or (session.has_method("in_combat") and bool(session.call("in_combat")))
	var mp := _session_mp(session)
	var max_mp := _session_max_mp(session)
	var san := session.sanity
	var max_san := _session_max_san(session)

	var heading := "战斗秘术书" if in_combat else "随身秘术与仪式"
	# Render our custom occult folio header banner inside body instead of a plain text subtitle.
	var acq := _acquire_body(ui, heading, "combat" if in_combat else "field")
	var body: VBoxContainer = acq["body"] as VBoxContainer
	if body == null:
		return
	var reused: bool = bool(acq["reused"])
	var sc_ref: ScrollContainer = acq["scroll"] as ScrollContainer
	var saved_scroll: int = int(acq["saved_scroll"])

	var vp_w := _estimate_viewport_width(body, is_port)
	var narrow := is_port and vp_w <= 600.0
	var display_font := UiThemeBuilder.load_font(FONT_DISPLAY)
	var body_font := UiThemeBuilder.load_font(FONT_BODY)

	# Upgrade the modal shell ONCE (reused in-place on field spell casts so zero bloom/fade flicker).
	var shell := _find_folio_shell(body) if reused else _dress_folio_shell(body, is_port)
	if shell != null:
		var shell_w := _estimate_shell_width(shell, vp_w)
		if shell_w > 0.0 and shell_w <= 600.0:
			narrow = true

	# Give room for button baked shadows & glowing sigil halos inside the ScrollContainer.
	body.add_theme_constant_override("separation", 12 if is_port else 8)
	var folio_col := VBoxContainer.new()
	folio_col.name = "_GrimoireContent"
	folio_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	folio_col.add_theme_constant_override("separation", 0)
	var side_pad := MarginContainer.new()
	side_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Lock content left edge directly onto the modal title rail.
	side_pad.add_theme_constant_override("margin_left", 0)
	side_pad.add_theme_constant_override("margin_right", 6 if narrow else 10)
	side_pad.add_theme_constant_override("margin_top", 2)
	side_pad.add_theme_constant_override("margin_bottom", 12 if is_port else 8)
	side_pad.add_child(folio_col)
	body.add_child(side_pad)

	# Grimoire Folio Header Banner (grimoire_folio_bg + glowing act_spell crest + MP/SAN ink seals)
	var header := _build_grimoire_header(
		display_font,
		body_font,
		mp,
		max_mp,
		san,
		max_san,
		in_combat,
		is_port,
		narrow
	)
	folio_col.add_child(header)

	# Feedback banner after cast / failure (styled with tarot/danger plate — zero flat CSS boxes)
	if not feedback.is_empty():
		var fb_spacer := Control.new()
		fb_spacer.custom_minimum_size.y = 12.0 if is_port else 8.0
		folio_col.add_child(fb_spacer)
		folio_col.add_child(_build_feedback_banner(feedback, feedback_good, display_font, body_font, is_port))

	var spells := resolve_known_spells(session)
	var filtered: Array[Dictionary] = []
	for sp: Dictionary in spells:
		var target := str(sp.get("target", "combat"))
		if in_combat:
			if target in ["combat", "ward", "all", ""]:
				filtered.append(sp)
		else:
			if target in ["investigate", "ward", "field", "all", ""]:
				filtered.append(sp)

	if filtered.is_empty():
		folio_col.add_child(_build_divider(24.0 if is_port else 18.0, 0.78))
		folio_col.add_child(_build_empty_state(in_combat, display_font, body_font, is_port))
		if not reused:
			UiMotion.cascade_children(folio_col, 0.045, 0.24, 12.0)
		return

	var enemy_weaknesses := _current_enemy_weaknesses(session) if in_combat else PackedStringArray()
	var allow_row_foil := filtered.size() <= 12

	for i: int in range(filtered.size()):
		if i > 0:
			folio_col.add_child(_build_divider(24.0 if is_port else 18.0, 0.90))
		else:
			var lead_sp := Control.new()
			lead_sp.custom_minimum_size.y = 10.0 if is_port else 6.0
			folio_col.add_child(lead_sp)
		_render_spell_entry(
			ui,
			session,
			folio_col,
			filtered[i],
			mp,
			san,
			in_combat,
			enemy_weaknesses,
			display_font,
			body_font,
			is_port,
			narrow,
			allow_row_foil
		)

	# Trailing ornate brass compass divider to close the grimoire folio gracefully.
	var tail_sp := Control.new()
	tail_sp.custom_minimum_size.y = 2.0
	folio_col.add_child(tail_sp)
	folio_col.add_child(_build_divider(16.0 if is_port else 14.0, 0.58))

	# Intentional editorial colophon when <= 3 spells leave calm parchment below.
	if filtered.size() <= 3 and is_port:
		folio_col.add_child(_build_colophon(display_font))

	if (not reused) and filtered.size() <= 12:
		UiMotion.cascade_children(folio_col, 0.042, 0.22, 12.0)
	if sc_ref != null and is_instance_valid(sc_ref) and reused:
		_restore_scroll_deferred.bind(sc_ref.get_instance_id(), saved_scroll).call_deferred()


static func _restore_scroll_deferred(scroll_id: int, target_y: int) -> void:
	var obj := instance_from_id(scroll_id)
	if is_instance_valid(obj) and obj is ScrollContainer:
		var sc := obj as ScrollContainer
		var vbar := sc.get_v_scroll_bar()
		var max_y := maxi(0, int(ceilf(vbar.max_value - vbar.page))) if vbar != null else target_y
		sc.scroll_vertical = clampi(target_y, 0, max_y)


static func _find_folio_shell(body: VBoxContainer) -> PanelContainer:
	var node: Node = body.get_parent()
	for _i in 6:
		if node == null:
			return null
		if node is PanelContainer:
			return node as PanelContainer
		node = node.get_parent()
	return null


static func resolve_known_spells(session: StorySession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if session == null:
		return out
	if session.has_method("known_spells"):
		var raw: Variant = session.call("known_spells")
		if raw is Array:
			for sp_var: Variant in raw:
				if sp_var is Dictionary:
					out.append(sp_var)
			return out
	# Fallback lookup from investigator.spells via SpellCatalog
	var inv_spells: Variant = session.investigator.get("spells", [])
	if _spell_catalog_script == null:
		_spell_catalog_script = load("res://scripts/spell_catalog.gd") as GDScript
	if inv_spells is Array and _spell_catalog_script != null and _spell_catalog_script.has_method("get_spell"):
		for sid: Variant in inv_spells:
			var sp_raw: Variant = _spell_catalog_script.call("get_spell", str(sid))
			if sp_raw is Dictionary and not (sp_raw as Dictionary).is_empty():
				out.append(sp_raw)
	return out


static func _dress_folio_shell(body: VBoxContainer, is_port: bool) -> PanelContainer:
	var scroll := body.get_parent()
	if scroll == null or not (scroll is ScrollContainer):
		return null
	var stack := scroll.get_parent()
	if stack == null or not (stack is VBoxContainer):
		return null
	var inner_margin := stack.get_parent()
	if inner_margin == null or not (inner_margin is MarginContainer):
		return null
	var shell := inner_margin.get_parent()
	if shell == null or not (shell is PanelContainer):
		return null

	var panel := shell as PanelContainer
	var insets := UiThemeBuilder.safe_insets(panel, 0.0, 0.0)
	var extra_bottom := maxf(0.0, float(insets.get("bottom", 0.0)) - 20.0)
	# Clear modal_folio_frame's double antique-brass rails & 3D corner clasps (contract content=46,48,46,48).
	var frame_pad := Vector4(
		46.0 if is_port else 48.0,
		40.0 if is_port else 38.0,
		44.0 if is_port else 46.0,
		(34.0 if is_port else 32.0) + extra_bottom
	)
	UiAaaAssets.attach_folio_frame(panel, false, false, frame_pad)
	panel.clip_contents = true

	# Style sleek 4px muted antique-brass scrollbar with transparent track (zero raw OS grey bar).
	_style_brass_scrollbar(scroll as ScrollContainer)

	# Mount subtle full-folio grimoire_folio_bg watermark behind content.
	var old_wm := panel.get_node_or_null("_GrimoireWatermark")
	if old_wm != null:
		panel.remove_child(old_wm)
		old_wm.queue_free()
	var wm_tex := UiAaaAssets.ornament("grimoire_folio_bg")
	if wm_tex != null:
		var wm := TextureRect.new()
		wm.name = "_GrimoireWatermark"
		wm.texture = wm_tex
		wm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		wm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wm.modulate = Color(0.95, 0.88, 0.78, 0.30)
		wm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(wm)
		panel.move_child(wm, 0)

	# Add subtle floating mythos dust motes inside the clipped folio (capped at 6 to keep scroll 60fps).
	UiMotion.attach_ambient_motes(panel, "mythos", 6)

	# Polish modal header row inside _open_modal: larger display serif title + ornate brass divider.
	if stack.get_child_count() >= 2:
		var headline := stack.get_child(0)
		if headline is HBoxContainer and headline.get_child_count() >= 1:
			var title_node := headline.get_child(0)
			if title_node is Label:
				var tl := title_node as Label
				var disp := UiThemeBuilder.load_font(FONT_DISPLAY)
				if disp != null:
					tl.add_theme_font_override("font", disp)
				tl.add_theme_font_size_override("font_size", 30 if is_port else 26)
				tl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
				tl.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.05, 0.90))
				tl.add_theme_constant_override("shadow_offset_y", 2)
		# Replace plain legacy divider with divider_ornate.png.
		for idx: int in range(1, mini(3, stack.get_child_count())):
			var child := stack.get_child(idx)
			if child == scroll:
				break
			if child is ColorRect or (child is Control and child.name != "_OrnateDivider" and not (child is Label)):
				var ornate := _build_divider(18.0 if is_port else 16.0, 0.86)
				stack.remove_child(child)
				child.queue_free()
				stack.add_child(ornate)
				stack.move_child(ornate, idx)
				break

	return panel


static func _build_grimoire_header(
	display_font: Font,
	body_font: Font,
	mp: int,
	max_mp: int,
	san: int,
	max_san: int,
	in_combat: bool,
	is_port: bool,
	narrow: bool
) -> Control:
	var frame := PanelContainer.new()
	frame.name = "_GrimoireHeaderBanner"
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.clip_contents = true
	# Antique-brass top/bottom rubrication rules only (zero plain red box border!).
	var hdr_sb := StyleBoxFlat.new()
	hdr_sb.bg_color = Color("#14101ae6")
	hdr_sb.border_color = Color("#c8a56668")
	hdr_sb.border_width_top = 1
	hdr_sb.border_width_bottom = 1
	hdr_sb.border_width_left = 0
	hdr_sb.border_width_right = 0
	hdr_sb.content_margin_left = 0.0
	hdr_sb.content_margin_right = 0.0
	hdr_sb.content_margin_top = 0.0
	hdr_sb.content_margin_bottom = 0.0
	frame.add_theme_stylebox_override("panel", hdr_sb)
	frame.custom_minimum_size.y = 134.0 if is_port else 112.0

	# Cropped grimoire_folio_bg occult astrolabe art (hides outer crimson edge, keeps rings crisp).
	var wm_tex := UiAaaAssets.ornament("grimoire_folio_bg")
	if wm_tex != null:
		var bg_art := TextureRect.new()
		bg_art.texture = wm_tex
		bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg_art.offset_left = -28.0
		bg_art.offset_right = 28.0
		bg_art.offset_top = -18.0
		bg_art.offset_bottom = 18.0
		bg_art.modulate = Color(1.0, 0.96, 0.90, 0.62)
		bg_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(bg_art)

	var inner := MarginContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("margin_left", 16 if narrow else 20)
	inner.add_theme_constant_override("margin_right", 16 if narrow else 20)
	inner.add_theme_constant_override("margin_top", 14)
	inner.add_theme_constant_override("margin_bottom", 14)
	frame.add_child(inner)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12 if narrow else 16)
	inner.add_child(row)

	# Glowing act_spell.png crest
	var crest_sz := 58.0 if narrow else (68.0 if is_port else 56.0)
	var crest := _make_sigil_medallion(crest_sz, Color("#c38ef5"), true, 0.62)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crest)

	# Right info stack: mode eyebrow + antique-gold MP / amethyst SAN ink seals + hint line
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 8 if is_port else 6)
	row.add_child(info)

	var eyebrow := Label.new()
	eyebrow.text = "战时秘仪 · 即刻咏唱" if in_combat else "禁书残页 · 术式索引"
	if display_font != null:
		eyebrow.add_theme_font_override("font", display_font)
	eyebrow.add_theme_font_size_override("font_size", 18)
	eyebrow.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	eyebrow.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.05, 0.90))
	eyebrow.add_theme_constant_override("shadow_offset_y", 1)
	eyebrow.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	eyebrow.clip_text = true
	info.add_child(eyebrow)

	var seals := HFlowContainer.new()
	seals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seals.add_theme_constant_override("h_separation", 10 if narrow else 14)
	seals.add_theme_constant_override("v_separation", 6)
	info.add_child(seals)

	seals.add_child(_build_reserve_seal(
		"MP",
		"%d / %d" % [mp, max_mp],
		clampf(float(mp) / float(maxi(1, max_mp)), 0.0, 1.0),
		SEAL_GOLD_BG,
		SEAL_GOLD_INK,
		SEAL_GOLD_RULE,
		display_font,
		body_font,
		narrow
	))

	var san_low := san <= 25
	seals.add_child(_build_reserve_seal(
		"SAN",
		"%d / %d" % [san, max_san],
		clampf(float(san) / float(maxi(1, max_san)), 0.0, 1.0),
		SEAL_BAD_BG if san_low else SEAL_SAN_BG,
		SEAL_BAD_INK if san_low else SEAL_SAN_INK,
		SEAL_BAD_RULE if san_low else SEAL_SAN_RULE,
		display_font,
		body_font,
		narrow
	))

	var hint := Label.new()
	hint.text = "施法将扣减对应魔力与理智"
	if body_font != null:
		hint.add_theme_font_override("font", body_font)
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color("#b4aa9d"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(hint)

	return frame


static func _build_reserve_seal(
	tag: String,
	value_txt: String,
	ratio: float,
	bg_col: Color,
	ink_col: Color,
	rule_col: Color,
	display_font: Font,
	body_font: Font,
	narrow: bool
) -> PanelContainer:
	var seal := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = rule_col
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.corner_radius_top_left = 2
	sb.corner_radius_top_right = 2
	sb.corner_radius_bottom_left = 2
	sb.corner_radius_bottom_right = 2
	sb.content_margin_left = 10.0 if narrow else 12.0
	sb.content_margin_right = 10.0 if narrow else 12.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 9.0
	seal.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	seal.add_child(v)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)

	var glyph := Label.new()
	glyph.text = "◆"
	glyph.add_theme_font_size_override("font_size", 18)
	glyph.add_theme_color_override("font_color", rule_col.lightened(0.18))
	h.add_child(glyph)

	var tag_lbl := Label.new()
	tag_lbl.text = tag
	if body_font != null:
		tag_lbl.add_theme_font_override("font", body_font)
	tag_lbl.add_theme_font_size_override("font_size", 18)
	tag_lbl.add_theme_color_override("font_color", Color("#c8beb2"))
	h.add_child(tag_lbl)

	var val_lbl := Label.new()
	val_lbl.text = value_txt
	if display_font != null:
		val_lbl.add_theme_font_override("font", display_font)
	val_lbl.add_theme_font_size_override("font_size", 20 if not narrow else 18)
	val_lbl.add_theme_color_override("font_color", ink_col)
	val_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 0.85))
	val_lbl.add_theme_constant_override("shadow_offset_y", 1)
	h.add_child(val_lbl)

	# 4px recessed liquid gauge trough beneath reserve readout with generous breathing room.
	var track := Panel.new()
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.custom_minimum_size = Vector2(96.0 if narrow else 116.0, 5.0)
	var tr_sb := StyleBoxFlat.new()
	tr_sb.bg_color = Color(0.04, 0.03, 0.06, 0.94)
	tr_sb.corner_radius_top_left = 2
	tr_sb.corner_radius_top_right = 2
	tr_sb.corner_radius_bottom_left = 2
	tr_sb.corner_radius_bottom_right = 2
	track.add_theme_stylebox_override("panel", tr_sb)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.clip_contents = true
	v.add_child(track)

	var fill := Panel.new()
	var fl_sb := StyleBoxFlat.new()
	fl_sb.bg_color = ink_col
	fl_sb.corner_radius_top_left = 2
	fl_sb.corner_radius_top_right = 2
	fl_sb.corner_radius_bottom_left = 2
	fl_sb.corner_radius_bottom_right = 2
	fill.add_theme_stylebox_override("panel", fl_sb)
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(ratio, 0.0, 1.0)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)

	return seal


static func _build_ink_cost_seal(
	text: String,
	bg_col: Color,
	ink_col: Color,
	rule_col: Color,
	display_font: Font
) -> PanelContainer:
	# Rubricated top/bottom-ruled ink seal (no wireframe rectangle box!).
	var seal := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = rule_col
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.corner_radius_top_left = 2
	sb.corner_radius_top_right = 2
	sb.corner_radius_bottom_left = 2
	sb.corner_radius_bottom_right = 2
	sb.content_margin_left = 9.0
	sb.content_margin_right = 9.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	seal.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = "◆ " + text
	if display_font != null:
		lbl.add_theme_font_override("font", display_font)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", ink_col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 0.85))
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	seal.add_child(lbl)
	return seal


static func _build_feedback_banner(
	feedback: String,
	feedback_good: bool,
	_display_font: Font,
	body_font: Font,
	is_port: bool
) -> Control:
	var plate_key := "choice_tarot_plate" if feedback_good else "choice_danger_plate"
	var tint := Color(0.95, 1.05, 0.98, 1.0) if feedback_good else Color(1.06, 0.92, 0.94, 1.0)
	var fb := PanelContainer.new()
	fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Respect choice_tarot_plate / choice_danger_plate double-etched brass side brackets (content_L/R=76/80).
	var side_m := 80.0 if feedback_good else 84.0
	var sb := UiAaaAssets.plate_stylebox(plate_key, tint, Vector4(side_m, 16.0, side_m, 16.0))
	if sb.texture != null:
		fb.add_theme_stylebox_override("panel", sb)
	else:
		var fallback_border := UiThemeBuilder.EMERALD if feedback_good else UiThemeBuilder.CRIMSON_BRIGHT
		fb.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#121a20eb") if feedback_good else Color("#240f14eb"), fallback_border, 1, 4, 16, 10))

	var lbl := Label.new()
	lbl.text = feedback
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if body_font != null:
		lbl.add_theme_font_override("font", body_font)
	lbl.add_theme_font_size_override("font_size", 20 if is_port else 18)
	lbl.add_theme_color_override("font_color", Color("#9ee6c7") if feedback_good else Color("#f09aa7"))
	lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 0.88))
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	fb.add_child(lbl)
	return fb


static func _build_empty_state(in_combat: bool, _display_font: Font, body_font: Font, is_port: bool) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)

	var pad_top := Control.new()
	pad_top.custom_minimum_size.y = 16.0
	box.add_child(pad_top)

	var crest := _make_sigil_medallion(80.0 if is_port else 64.0, Color("#7d5ba6"), false, 0.16)
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(crest)

	var empty_msg := "当前调查员尚未习得可用于%s的秘术。选择神秘学家、超心理学者、神职人员或古董商等职业可携法术开局。" % ("战斗" if in_combat else "现场调查")
	var lbl := Label.new()
	lbl.text = empty_msg
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if body_font != null:
		lbl.add_theme_font_override("font", body_font)
	lbl.add_theme_font_size_override("font_size", 20 if is_port else 18)
	lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	box.add_child(lbl)

	var pad_bot := Control.new()
	pad_bot.custom_minimum_size.y = 16.0
	box.add_child(pad_bot)
	return box


static func _render_spell_entry(
	ui: Object,
	session: StorySession,
	parent: VBoxContainer,
	sp: Dictionary,
	mp: int,
	san: int,
	in_combat: bool,
	enemy_weaknesses: PackedStringArray,
	display_font: Font,
	body_font: Font,
	is_port: bool,
	narrow: bool,
	allow_foil: bool = true
) -> void:
	var sp_id := str(sp.get("id", ""))
	var sp_name := str(sp.get("name", sp_id))
	var mp_cost := int(sp.get("mp_cost", 1))
	var san_cost := int(sp.get("san_cost", 0))
	var hex_col := str(sp.get("color", "#c8a566"))
	var accent := Color(hex_col) if Color.html_is_valid(hex_col) else UiThemeBuilder.BRASS_BRIGHT
	var has_mp := mp >= mp_cost
	var has_san := san > san_cost
	var can_cast := has_mp and has_san

	var entry := MarginContainer.new()
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.add_theme_constant_override("margin_top", 10 if is_port else 6)
	entry.add_theme_constant_override("margin_bottom", 10 if is_port else 6)
	entry.add_theme_constant_override("margin_left", 2)
	entry.add_theme_constant_override("margin_right", 2)
	parent.add_child(entry)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12 if narrow else 16)
	entry.add_child(row)

	# Left: Glowing act_spell.png arcane sigil medallion (full-color 3D relief + soft school glow aura)
	var med_sz := 46.0 if narrow else (58.0 if is_port else 48.0)
	var sigil := _make_sigil_medallion(med_sz, accent, can_cast, 0.58 if can_cast else 0.14)
	sigil.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sigil)

	# Center: Spell title, rubricated MP/SAN ink seals, inline effect stats, description
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 6 if is_port else 4)
	row.add_child(col)

	var title_flow := HFlowContainer.new()
	title_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_flow.add_theme_constant_override("h_separation", 10)
	title_flow.add_theme_constant_override("v_separation", 2)
	col.add_child(title_flow)

	var n_lbl := Label.new()
	n_lbl.text = sp_name
	if display_font != null:
		n_lbl.add_theme_font_override("font", display_font)
	n_lbl.add_theme_font_size_override("font_size", 25 if (is_port and not narrow) else 22)
	n_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT if can_cast else UiThemeBuilder.MUTED)
	n_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 0.90))
	n_lbl.add_theme_constant_override("shadow_offset_y", 2)
	title_flow.add_child(n_lbl)

	var vs_weak := str(sp.get("vs_weakness", "")).strip_edges()
	if in_combat and not vs_weak.is_empty() and enemy_weaknesses.has(vs_weak):
		var wk_lbl := Label.new()
		wk_lbl.text = "✦ 克制弱点"
		if display_font != null:
			wk_lbl.add_theme_font_override("font", display_font)
		wk_lbl.add_theme_font_size_override("font_size", 18)
		wk_lbl.add_theme_color_override("font_color", Color("#f2c96b"))
		wk_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		title_flow.add_child(wk_lbl)

	# MP / SAN rubricated ink seals + clean inline stat readouts
	var seals_row := HFlowContainer.new()
	seals_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seals_row.add_theme_constant_override("h_separation", 8)
	seals_row.add_theme_constant_override("v_separation", 5)
	col.add_child(seals_row)

	seals_row.add_child(_build_ink_cost_seal(
		"MP %d" % mp_cost,
		SEAL_GOLD_BG if has_mp else SEAL_BAD_BG,
		SEAL_GOLD_INK if has_mp else SEAL_BAD_INK,
		SEAL_GOLD_RULE if has_mp else SEAL_BAD_RULE,
		display_font
	))
	if san_cost > 0:
		seals_row.add_child(_build_ink_cost_seal(
			"SAN %d" % san_cost,
			SEAL_SAN_BG if has_san else SEAL_BAD_BG,
			SEAL_SAN_INK if has_san else SEAL_BAD_INK,
			SEAL_SAN_RULE if has_san else SEAL_BAD_RULE,
			display_font
		))

	var meta_parts := PackedStringArray()
	var dmg := str(sp.get("damage", "")).strip_edges()
	if not dmg.is_empty():
		meta_parts.append("伤害 " + dmg)
	var heal := int(sp.get("heal", 0))
	if heal > 0:
		meta_parts.append("生命 +%d" % heal)
	var guard_bonus := int(sp.get("guard_bonus", 0))
	if guard_bonus > 0:
		meta_parts.append("减伤 +%d" % guard_bonus)
	if not meta_parts.is_empty():
		var meta_lbl := Label.new()
		meta_lbl.text = " · ".join(meta_parts)
		if body_font != null:
			meta_lbl.add_theme_font_override("font", body_font)
		meta_lbl.add_theme_font_size_override("font_size", 18)
		meta_lbl.add_theme_color_override("font_color", accent.lightened(0.28) if can_cast else Color("#8a8078"))
		meta_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seals_row.add_child(meta_lbl)

	var desc := str(sp.get("description", sp.get("effect", ""))).strip_edges()
	if not desc.is_empty():
		var d_wrap := MarginContainer.new()
		d_wrap.add_theme_constant_override("margin_top", 4)
		var d_lbl := Label.new()
		d_lbl.text = desc
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if body_font != null:
			d_lbl.add_theme_font_override("font", body_font)
		d_lbl.add_theme_font_size_override("font_size", 18 if (narrow or not is_port) else 19)
		d_lbl.add_theme_color_override("font_color", Color("#c6bbb0") if can_cast else Color("#807770"))
		d_lbl.add_theme_constant_override("line_spacing", 3)
		d_wrap.add_child(d_lbl)
		col.add_child(d_wrap)

	# Right: Sculpted crimson-lacquer "施放" button (combat_attack_plate) or muted obsidian "不足" plaque
	var cast_btn := _build_cast_button(can_cast, display_font, is_port, narrow, allow_foil)
	cast_btn.pressed.connect(_on_cast_pressed.bind(ui, session, sp_id, sp_name, accent, in_combat))
	row.add_child(cast_btn)


static func _build_cast_button(can_cast: bool, display_font: Font, is_port: bool, narrow: bool, allow_foil: bool = true) -> Button:
	var btn := Button.new()
	btn.text = "施放" if can_cast else "不足"
	btn.disabled = not can_cast
	btn.focus_mode = Control.FOCUS_ALL
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.clip_text = false
	btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var btn_w := 112.0 if narrow else (128.0 if is_port else 112.0)
	var btn_h := 64.0 if narrow else (72.0 if is_port else 52.0)
	btn.custom_minimum_size = Vector2(btn_w, btn_h)

	if display_font != null:
		btn.add_theme_font_override("font", display_font)
	btn.add_theme_font_size_override("font_size", 21 if is_port else 18)
	btn.add_theme_color_override("font_color", Color("#fff2dc") if can_cast else Color("#a89e92"))
	btn.add_theme_color_override("font_hover_color", Color("#fff9ec"))
	btn.add_theme_color_override("font_pressed_color", Color("#ffe8bf"))
	btn.add_theme_color_override("font_disabled_color", Color("#a89e92"))
	btn.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.02, 0.96))
	btn.add_theme_constant_override("shadow_offset_y", 1)
	if can_cast:
		btn.add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0.03, 0.72))
		btn.add_theme_constant_override("outline_size", 1)

	var plate_key := "combat_attack_plate" if can_cast else "title_sub_plaque"
	var content_pad := Vector4(24.0, 10.0, 24.0, 10.0) if can_cast else Vector4(20.0, 10.0, 20.0, 10.0)
	if UiAaaAssets.has_plate(plate_key):
		var cache_key := "%s|%s" % [plate_key, "on" if can_cast else "off"]
		var states: Dictionary = _cast_btn_styles_cache.get(cache_key, {}) if _cast_btn_styles_cache.get(cache_key) is Dictionary else {}
		if states.is_empty():
			states = UiAaaAssets.plate_button_states(plate_key, content_pad)
			if not can_cast:
				(states["disabled"] as StyleBoxTexture).modulate_color = Color(0.76, 0.72, 0.76, 0.90)
			states["focus"] = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c88"), 1, 6, 8, 6)
			_cast_btn_styles_cache[cache_key] = states
		btn.add_theme_stylebox_override("normal", states["normal"])
		btn.add_theme_stylebox_override("hover", states["hover"])
		btn.add_theme_stylebox_override("pressed", states["pressed"])
		btn.add_theme_stylebox_override("disabled", states["disabled"])
		btn.add_theme_stylebox_override("focus", states["focus"])
		if can_cast and allow_foil:
			UiAaaAssets.apply_foil(btn, {
				"plate_key": plate_key,
				"idle_breath": 0.24,
				"foil_strength": 0.56,
				"rim_lift": 0.92,
			})
	else:
		var styled := UiThemeBuilder.make_primary_btn(btn.text) if can_cast else UiThemeBuilder.make_secondary_btn(btn.text)
		for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			if styled.has_theme_stylebox_override(st):
				btn.add_theme_stylebox_override(st, styled.get_theme_stylebox(st))
		styled.free()

	UiMotion.attach_press_juice(btn, 0.955, 1.022, false)
	return btn


static func _make_sigil_medallion(size_px: float, glow_color: Color, active: bool, glow_alpha: float) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(size_px, size_px)
	holder.size = Vector2(size_px, size_px)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Soft radial arcane aura behind the 3D metallic Elder Sign astrolabe medallion.
	var aura := TextureRect.new()
	aura.texture = _get_glow_texture()
	aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	aura.stretch_mode = TextureRect.STRETCH_SCALE
	var aura_pad := size_px * 0.28
	aura.anchor_left = 0.0
	aura.anchor_top = 0.0
	aura.anchor_right = 1.0
	aura.anchor_bottom = 1.0
	aura.offset_left = -aura_pad
	aura.offset_top = -aura_pad
	aura.offset_right = aura_pad
	aura.offset_bottom = aura_pad
	aura.modulate = Color(glow_color.r, glow_color.g, glow_color.b, glow_alpha)
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(aura)

	var tex := UiAaaAssets.medallion("act_spell")
	if tex == null:
		tex = UiThemeBuilder.icon_texture("spell")
	if tex != null:
		var ic := TextureRect.new()
		ic.texture = tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Keep full-color 3D metallic relief crisp when castable; gently mute when unavailable.
		ic.modulate = Color.WHITE if active else Color(0.62, 0.58, 0.66, 0.66)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(ic)

	return holder


static func _get_glow_texture() -> Texture2D:
	var key := "radial_aura_64"
	if _glow_tex_cache.has(key):
		return _glow_tex_cache[key] as Texture2D
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.92),
		Color(1.0, 1.0, 1.0, 0.44),
		Color(1.0, 1.0, 1.0, 0.10),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	_glow_tex_cache[key] = tex
	return tex


static func _build_divider(height_px: float, alpha: float) -> Control:
	return UiAaaAssets.make_divider(height_px, Color(1.0, 0.96, 0.90, alpha))


static func _style_brass_scrollbar(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	scroll.clip_contents = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var vbar := scroll.get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size.x = 4.0
	if _scrollbar_styles_cache.is_empty():
		var empty := StyleBoxEmpty.new()
		var grab := StyleBoxFlat.new()
		grab.bg_color = Color("#c8a56666")
		grab.set_corner_radius_all(2)
		var grab_hi := grab.duplicate() as StyleBoxFlat
		grab_hi.bg_color = Color("#e2c68c99")
		var grab_pr := grab.duplicate() as StyleBoxFlat
		grab_pr.bg_color = Color("#c8a566cc")
		_scrollbar_styles_cache["empty"] = empty
		_scrollbar_styles_cache["grabber"] = grab
		_scrollbar_styles_cache["grabber_highlight"] = grab_hi
		_scrollbar_styles_cache["grabber_pressed"] = grab_pr
	vbar.add_theme_stylebox_override("scroll", _scrollbar_styles_cache["empty"])
	vbar.add_theme_stylebox_override("scroll_focus", _scrollbar_styles_cache["empty"])
	vbar.add_theme_stylebox_override("grabber", _scrollbar_styles_cache["grabber"])
	vbar.add_theme_stylebox_override("grabber_highlight", _scrollbar_styles_cache["grabber_highlight"])
	vbar.add_theme_stylebox_override("grabber_pressed", _scrollbar_styles_cache["grabber_pressed"])


static func _build_colophon(display_font: Font) -> Control:
	var box := VBoxContainer.new()
	box.name = "_GrimoireColophon"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	var top_sp := Control.new()
	top_sp.custom_minimum_size.y = 2.0
	box.add_child(top_sp)

	var seal := _make_sigil_medallion(30.0, Color("#8a66b8"), false, 0.14)
	seal.modulate = Color(1.0, 0.96, 0.90, 0.44)
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(seal)

	var note := Label.new()
	note.text = "— 秘仪抄本 · 慎念真名 —"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if display_font != null:
		note.add_theme_font_override("font", display_font)
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", Color("#c8a56696"))
	note.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 0.85))
	note.add_theme_constant_override("shadow_offset_y", 1)
	box.add_child(note)
	return box


static func _estimate_viewport_width(ctrl: Control, is_port: bool) -> float:
	if ctrl != null and ctrl.is_inside_tree():
		var vp := ctrl.get_viewport_rect().size
		if vp.x > 0.0:
			return vp.x
	return 720.0 if is_port else 1366.0


static func _estimate_shell_width(shell: PanelContainer, vp_w: float) -> float:
	if shell == null:
		return vp_w
	if shell.custom_minimum_size.x > 0.0:
		return shell.custom_minimum_size.x
	if shell.size.x > 0.0:
		return shell.size.x
	return vp_w


static func _on_cast_pressed(ui: Object, session: StorySession, sp_id: String, sp_name: String, accent: Color, in_combat: bool) -> void:
	if ui == null or not is_instance_valid(ui) or session == null:
		return
	var ok := false
	var msg := ""
	if in_combat:
		var combat_res: Variant = null
		if session.has_method("cast_combat_spell"):
			combat_res = session.call("cast_combat_spell", sp_id)
		elif session.has_method("cast_spell"):
			combat_res = session.call("cast_spell", sp_id)
		elif session.get("_combat") is Object and (session.get("_combat") as Object).has_method("cast_spell"):
			combat_res = (session.get("_combat") as Object).call("cast_spell", sp_id)
		if combat_res is Dictionary:
			ok = bool((combat_res as Dictionary).get("ok", true))
			msg = str((combat_res as Dictionary).get("message", (combat_res as Dictionary).get("error", "")))
		elif combat_res is bool:
			ok = bool(combat_res)
	else:
		if session.has_method("cast_field_spell"):
			var field_res: Variant = session.call("cast_field_spell", sp_id)
			if field_res is Dictionary:
				ok = bool((field_res as Dictionary).get("ok", false))
				msg = str((field_res as Dictionary).get("message", (field_res as Dictionary).get("text", (field_res as Dictionary).get("error", ""))))
			elif field_res is bool:
				ok = bool(field_res)

	if ok:
		_trigger_spell_fx(ui, sp_id, accent)
		if ui.has_method("_save"):
			ui.call("_save")
		if in_combat:
			if ui.has_method("_close_modal"):
				ui.call("_close_modal", false)
			if ui.has_method("_show_scene"):
				ui.call("_show_scene", true)
			return
		if ui.has_method("_sync_fx_vitals"):
			ui.call("_sync_fx_vitals")
		var sv: Variant = ui.get("_scene_view")
		if is_instance_valid(sv) and sv.has_method("refresh"):
			sv.call("refresh", false)
		var toast_msg := msg if not msg.is_empty() else ("已施放秘术「%s」" % sp_name)
		var fx: Variant = ui.get("_fx")
		if fx is Object and (fx as Object).has_method("toast"):
			(fx as Object).call("toast", toast_msg, "info")
		show(ui, "field", toast_msg, true)
	else:
		show(ui, "combat" if in_combat else "field", msg if not msg.is_empty() else "施法失败，当前无法触发该法术。", false)


static func _trigger_spell_fx(ui: Object, sp_id: String, accent: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if ResourceLoader.exists("res://scripts/item_fx_router.gd"):
		var r := load("res://scripts/item_fx_router.gd")
		if r != null and r.has_method("play_spell_cast"):
			r.call("play_spell_cast", sp_id, ui.get("_fx"), ui.get("_audio"))
			return
	var audio: Variant = ui.get("_audio")
	if audio is Object and (audio as Object).has_method("sfx"):
		(audio as Object).call("sfx", "spell_chant_surge")
	var fx: Variant = ui.get("_fx")
	if fx is Object:
		if (fx as Object).has_method("play_spell_fx"):
			(fx as Object).call("play_spell_fx", sp_id, accent)
		elif (fx as Object).has_method("flash"):
			(fx as Object).call("flash", accent, 0.34, 0.48)


static func _session_mp(session: StorySession) -> int:
	var raw: Variant = session.get("mp")
	if raw is int or raw is float:
		return int(raw)
	return maxi(0, int(session.investigator.get("attributes", {}).get("pow", 50)) / 5)


static func _session_max_mp(session: StorySession) -> int:
	var raw: Variant = session.get("max_mp")
	if raw is int or raw is float:
		return maxi(1, int(raw))
	return maxi(1, int(session.investigator.get("attributes", {}).get("pow", 50)) / 5)


static func _session_max_san(session: StorySession) -> int:
	if session != null and session.has_method("max_sanity"):
		var m_val: Variant = session.call("max_sanity")
		if (m_val is int or m_val is float) and int(m_val) > 0:
			return int(m_val)
	var raw: Variant = session.get("max_sanity")
	if (raw is int or raw is float) and int(raw) > 0:
		return int(raw)
	return maxi(session.sanity, 99)


static func _current_enemy_weaknesses(session: StorySession) -> PackedStringArray:
	var out := PackedStringArray()
	if session != null and session.has_method("combat_state"):
		var st: Variant = session.call("combat_state")
		if st is Dictionary:
			var enemy: Dictionary = (st as Dictionary).get("enemy", st) if (st as Dictionary).get("enemy") is Dictionary else st
			var wk: Variant = enemy.get("weakness", [])
			if wk is Array:
				for w: Variant in wk:
					out.append(str(w))
	return out
