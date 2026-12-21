extends RefCounted
## Investigator's Leather Equipment Case modal.
## Features side-by-side visual paper-doll sockets framed in slot_socket_frame.png
## with live forged 3D metallic item medallions, ornate brass dividers, and clean
## hairline leather-folio inventory rows with direct quick-equip/use buttons & UiMotion juice.

const TRAY_BG := Color("#14101644")
const ACTIVE_ROW_BG := Color("#1e1b289c")
const HAIRLINE_BRASS := Color("#c8a5662a")
const HAIRLINE_SOFT := Color("#c8a5661a")
const SOCKET_GHOST_TINT := Color(0.80, 0.72, 0.58, 0.24)
const EMPTY_WARM_PEWTER := Color("#9a9080c8")
const HEAL_STEEL_TINT := Color(0.84, 1.06, 0.94, 1.0)
const ARMOR_STEEL_TINT := Color(1.06, 1.00, 0.90, 1.0)
const ACTION_TEXT_BRIGHT := Color("#fff4e2")
const SCROLL_BRASS := Color("#c8a5665c")
const SCROLL_BRASS_HOVER := Color("#c8a56699")
const SCROLL_BRASS_PRESS := Color("#c8a566cc")


class DiamondDivider extends Control:
	## Delicate vertical antique-brass hairline split by a centered gothic diamond lozenge.
	func _init() -> void:
		custom_minimum_size = Vector2(14.0, 120.0)
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var cx := size.x * 0.5
		var cy := size.y * 0.5
		var gap := 10.0
		var top_y := 8.0
		var bot_y := size.y - 8.0
		var line_col := Color("#c8a56648")
		if cy - gap > top_y:
			draw_line(Vector2(cx, top_y), Vector2(cx, cy - gap), line_col, 1.0)
		if bot_y > cy + gap:
			draw_line(Vector2(cx, cy + gap), Vector2(cx, bot_y), line_col, 1.0)
		var r := 4.5
		var pts := PackedVector2Array([
			Vector2(cx, cy - r),
			Vector2(cx + r, cy),
			Vector2(cx, cy + r),
			Vector2(cx - r, cy),
		])
		draw_colored_polygon(pts, Color("#c8a566cc"))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color("#e8d39f"), 1.0)


static var _scroll_fade_tex: Texture2D = null
static var _scrollbar_styles_cache: Dictionary = {}
static var _plate_btn_styles_cache: Dictionary = {}
static var _ghost_tex_cache: Dictionary = {}


static func clear_caches() -> void:
	_scroll_fade_tex = null
	_scrollbar_styles_cache.clear()
	_plate_btn_styles_cache.clear()
	_ghost_tex_cache.clear()

const META_LOADOUT_BODY := &"_loadout_modal_body"
const META_LOADOUT_SCROLL := &"_loadout_modal_scroll"
const META_LOADOUT_TAG := &"_loadout_modal_tag"
const META_LOADOUT_FADE := &"_loadout_fade_node"


static func _acquire_body(ui: Object, title: String, subtitle: String) -> Dictionary:
	var existing_modal: Variant = ui.get("_modal")
	if is_instance_valid(existing_modal) and existing_modal is Node:
		var m := existing_modal as Node
		if bool(m.get_meta(META_LOADOUT_TAG, false)):
			var prev_body: Variant = m.get_meta(META_LOADOUT_BODY, null)
			var prev_scroll: Variant = m.get_meta(META_LOADOUT_SCROLL, null)
			if is_instance_valid(prev_body) and prev_body is VBoxContainer:
				var pb := prev_body as VBoxContainer
				var sc := prev_scroll as ScrollContainer if is_instance_valid(prev_scroll) else null
				var saved_scroll := sc.scroll_vertical if sc != null else 0
				for ch: Node in pb.get_children():
					UiMotion.kill_motion(ch)
					pb.remove_child(ch)
					ch.queue_free()
				return {"body": pb, "scroll": sc, "reused": true, "saved_scroll": saved_scroll}

	var body: VBoxContainer = ui._open_modal(title, subtitle)
	var sc_new := body.get_parent() as ScrollContainer if body != null else null
	var modal_now: Variant = ui.get("_modal")
	if is_instance_valid(modal_now) and modal_now is Node:
		var mn := modal_now as Node
		mn.set_meta(META_LOADOUT_TAG, true)
		mn.set_meta(META_LOADOUT_BODY, body)
		if sc_new != null:
			mn.set_meta(META_LOADOUT_SCROLL, sc_new)
	return {"body": body, "scroll": sc_new, "reused": false, "saved_scroll": 0}


static func _restore_scroll_deferred(scroll_id: int, target_y: int) -> void:
	var obj := instance_from_id(scroll_id)
	if is_instance_valid(obj) and obj is ScrollContainer:
		var sc := obj as ScrollContainer
		var vbar := sc.get_v_scroll_bar()
		var max_y := maxi(0, int(ceilf(vbar.max_value - vbar.page))) if vbar != null else target_y
		sc.scroll_vertical = clampi(target_y, 0, max_y)
		_sync_fade_visibility(scroll_id)


static func _sync_fade_visibility(scroll_id: int) -> void:
	var obj := instance_from_id(scroll_id)
	if not is_instance_valid(obj) or not (obj is ScrollContainer):
		return
	var sc := obj as ScrollContainer
	var fade_var: Variant = sc.get_meta(META_LOADOUT_FADE, null)
	if not is_instance_valid(fade_var) or not (fade_var is CanvasItem):
		return
	var vbar := sc.get_v_scroll_bar()
	if vbar == null:
		(fade_var as CanvasItem).visible = false
		return
	var can_scroll := (vbar.max_value - vbar.page) > 4.0
	var at_bottom := (vbar.value + vbar.page) >= (vbar.max_value - 4.0)
	(fade_var as CanvasItem).visible = can_scroll and not at_bottom


static func _on_scroll_moved(_val: float, scroll_id: int) -> void:
	_sync_fade_visibility(scroll_id)


static func _get_scroll_fade_tex() -> Texture2D:
	if _scroll_fade_tex != null:
		return _scroll_fade_tex
	var fade_grad := Gradient.new()
	fade_grad.colors = PackedColorArray([Color(0.043, 0.035, 0.063, 0.0), Color(0.043, 0.035, 0.063, 0.88)])
	var fade_tex := GradientTexture2D.new()
	fade_tex.gradient = fade_grad
	fade_tex.width = 4
	fade_tex.height = 48
	fade_tex.fill_from = Vector2(0.0, 0.0)
	fade_tex.fill_to = Vector2(0.0, 1.0)
	_scroll_fade_tex = fade_tex
	return _scroll_fade_tex


static func show(ui: Object) -> void:
	var session: Object = ui._session
	var enabled := bool(session.loadout_enabled())
	var story: Dictionary = session.story if session.get("story") is Dictionary else {}
	var pack_slots := int(story.get("pack_slots", 0))
	var subtitle := "切换武器、护具与随身行囊 · 整理装备不消耗时间" if enabled else "当前仅作只读展示"
	var acq := _acquire_body(ui, "武器、护具与个人行囊", subtitle)
	var body: VBoxContainer = acq["body"] as VBoxContainer
	if body == null:
		return
	var reused: bool = bool(acq["reused"])
	var sc_ref: ScrollContainer = acq["scroll"] as ScrollContainer
	var saved_scroll: int = int(acq["saved_scroll"])
	var is_port: bool = ui._portrait == true
	var motion_on: bool = UiThemeBuilder.motion_enabled(ui)
	var display_font := UiThemeBuilder.ui_font(ui, true)

	_polish_modal_chrome(body)

	# 1. Compact utility bar (Armory + optional Spellbook) — unified forged 3D metallic medallions
	var quick_row := HBoxContainer.new()
	quick_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick_row.add_theme_constant_override("separation", UiThemeBuilder.GRID_SM)
	body.add_child(quick_row)

	var cash_val := int(session.get("wallet_cash")) if session.get("wallet_cash") != null else 0
	var shop_btn := UiThemeBuilder.make_primary_btn("补给站 ($%d)" % cash_val, "nav_bag")
	shop_btn.custom_minimum_size.y = 68.0 if is_port else 54.0
	shop_btn.pressed.connect(UiArmoryShop.show.bind(ui))
	quick_row.add_child(shop_btn)

	if not UiSpellbook.resolve_known_spells(session).is_empty():
		var sp_btn := UiThemeBuilder.make_secondary_btn("随身秘术书", "act_spell")
		sp_btn.custom_minimum_size.y = 68.0 if is_port else 54.0
		sp_btn.pressed.connect(UiSpellbook.show.bind(ui, "field"))
		quick_row.add_child(sp_btn)

	# 2. Resolve equipment, packs, and direct action lookup tables
	var data: Dictionary = _resolve_loadout(session, enabled)
	var weapon: Dictionary = data.get("weapon", {}) if data.get("weapon") is Dictionary else {}
	var armor: Dictionary = data.get("armor", {}) if data.get("armor") is Dictionary else {}
	var pack: Array = data.get("pack", []) if data.get("pack") is Array else []
	var personal_pack: Array = data.get("personal_pack", []) if data.get("personal_pack") is Array else []
	var active_weapon_id := str(weapon.get("id", ""))
	var active_armor_id := str(armor.get("id", ""))

	var actions: Array = session.loadout_actions() if enabled else []
	var action_map := _index_actions(actions)
	var consumed_codes: Dictionary = {}

	var stow_w: Dictionary = action_map["stow_weapon"]
	if not stow_w.is_empty():
		consumed_codes[int(stow_w.get("code", -1))] = true
	var stow_a: Dictionary = action_map["stow_armor"]
	if not stow_a.is_empty():
		consumed_codes[int(stow_a.get("code", -1))] = true

	# 3. Top visual Paper-Doll Equipment Case (Weapon Socket | Diamond Divider | Armor Socket)
	# Warm subtle leather wash (no heavy flat slate box!), brass seam lines, tightened vertical rhythm
	body.add_child(UiAaaAssets.make_divider(16.0))
	var case_tray := PanelContainer.new()
	case_tray.name = "_LeatherEquipmentTray"
	case_tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tray_sb := StyleBoxFlat.new()
	tray_sb.bg_color = TRAY_BG
	tray_sb.border_color = Color("#c8a5661f")
	tray_sb.border_width_top = 0
	tray_sb.border_width_bottom = 0
	tray_sb.border_width_left = 0
	tray_sb.border_width_right = 0
	tray_sb.content_margin_left = 8.0
	tray_sb.content_margin_right = 8.0
	tray_sb.content_margin_top = 8.0
	tray_sb.content_margin_bottom = 10.0
	case_tray.add_theme_stylebox_override("panel", tray_sb)
	body.add_child(case_tray)

	var equip_row := HBoxContainer.new()
	equip_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equip_row.add_theme_constant_override("separation", 8)
	case_tray.add_child(equip_row)

	_render_paperdoll_socket(ui, session, equip_row, weapon, "weapon", "主手 · 武器槽", "徒手 · 1d3", stow_w, is_port, motion_on, display_font)
	equip_row.add_child(DiamondDivider.new())
	_render_paperdoll_socket(ui, session, equip_row, armor, "armor", "身躯 · 护具槽", "无减伤", stow_a, is_port, motion_on, display_font)

	# 4. Case pack leather-folio list (collapses into sleek single inline row when empty!)
	body.add_child(UiAaaAssets.make_divider(16.0))
	var pack_heading := "案件随身包 · %d/%d" % [pack.size(), pack_slots] if pack_slots > 0 else "案件随身包"
	var pack_list: VBoxContainer = null
	if pack.is_empty():
		var empty_hdr := _make_section_header(ui, "nav_bag", pack_heading, display_font, "暂无案件物品")
		body.add_child(empty_hdr)
	else:
		pack_list = VBoxContainer.new()
		pack_list.name = "_CasePackList"
		pack_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pack_list.add_theme_constant_override("separation", 0)
		body.add_child(_make_section_header(ui, "nav_bag", pack_heading, display_font))
		body.add_child(pack_list)
		var by_id: Dictionary = action_map["by_id"]
		for entry: Variant in pack:
			_render_folio_row(ui, session, pack_list, entry, by_id, consumed_codes, active_weapon_id, active_armor_id, enabled, is_port, motion_on, display_font)

	# 5. Personal investigator pack leather-folio list
	body.add_child(UiAaaAssets.make_divider(16.0))
	var personal_list: VBoxContainer = null
	if personal_pack.is_empty():
		body.add_child(_make_section_header(ui, "nav_cases", "个人行囊（0 件）", display_font, "暂无额外随身物品"))
	else:
		personal_list = VBoxContainer.new()
		personal_list.name = "_PersonalPackList"
		personal_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		personal_list.add_theme_constant_override("separation", 0)
		body.add_child(_make_section_header(ui, "nav_cases", "个人行囊（%d 件）" % personal_pack.size(), display_font))
		body.add_child(personal_list)
		var by_id_p: Dictionary = action_map["by_id"]
		for p_entry: Variant in personal_pack:
			_render_folio_row(ui, session, personal_list, p_entry, by_id_p, consumed_codes, active_weapon_id, active_armor_id, enabled, is_port, motion_on, display_font)

	# 6. Fallback section ONLY for unmatched custom/legacy actions or read-only note
	if not enabled:
		var note: Label = ui._wrap("提示：当前剧本仅展示随身装备状态。", UiThemeBuilder.MUTED, 19)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(note)
	else:
		var unmatched: Array[Dictionary] = []
		for action: Variant in actions:
			if not action is Dictionary:
				continue
			var ad := action as Dictionary
			var code := int(ad.get("code", -1))
			if code >= 0 and not consumed_codes.has(code):
				unmatched.append(ad)
		if not unmatched.is_empty():
			body.add_child(UiAaaAssets.make_divider(16.0))
			body.add_child(_make_section_header(ui, "nav_notebook", "其他装备操作", display_font))
			var btn_h := 68.0 if is_port else 50.0
			for ad: Dictionary in unmatched:
				var code := int(ad.get("code", 0))
				var label := str(ad.get("label", "执行操作"))
				var can_act := bool(ad.get("enabled", true))
				var fallback_btn := UiThemeBuilder.make_secondary_btn(label)
				fallback_btn.disabled = not can_act
				fallback_btn.custom_minimum_size.y = btn_h
				fallback_btn.pressed.connect(_on_action.bind(ui, session, code))
				body.add_child(fallback_btn)

	# Bottom breathing room so last row clears the bottom fade gracefully
	var bottom_pad := Control.new()
	bottom_pad.custom_minimum_size.y = 28.0
	bottom_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(bottom_pad)

	# Only cascade short lists on initial open (zero alpha-0 flash on equip/stow in-place refresh!)
	if not reused:
		if pack_list != null and pack.size() <= 12:
			UiMotion.cascade_children(pack_list, 0.032, 0.20, 10.0, motion_on)
		if personal_list != null and personal_pack.size() <= 12:
			UiMotion.cascade_children(personal_list, 0.032, 0.20, 10.0, motion_on)

	if sc_ref != null and is_instance_valid(sc_ref):
		var sc_id := sc_ref.get_instance_id()
		if reused:
			_restore_scroll_deferred.bind(sc_id, saved_scroll).call_deferred()
		else:
			sc_ref.scroll_vertical = 0
			_sync_fade_visibility.bind(sc_id).call_deferred()


static func _polish_modal_chrome(body: VBoxContainer) -> void:
	# Align header, subtitle, dividers & rows onto one 26px horizontal grid inset,
	# replace thick bright-gold default VScrollBar with a refined 4px muted antique-brass bar,
	# and add a subtle bottom scroll fade strip inside the modal frame.
	if body == null or not is_instance_valid(body):
		return
	body.add_theme_constant_override("separation", 6)

	var scroll := body.get_parent() as ScrollContainer
	if scroll != null:
		scroll.clip_contents = true
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var vsb := scroll.get_v_scroll_bar()
		if vsb != null:
			vsb.custom_minimum_size.x = 4.0
			if _scrollbar_styles_cache.is_empty():
				_scrollbar_styles_cache["grabber"] = UiThemeBuilder.flat_box(SCROLL_BRASS, Color.TRANSPARENT, 0, 2, 0, 0)
				_scrollbar_styles_cache["grabber_highlight"] = UiThemeBuilder.flat_box(SCROLL_BRASS_HOVER, Color.TRANSPARENT, 0, 2, 0, 0)
				_scrollbar_styles_cache["grabber_pressed"] = UiThemeBuilder.flat_box(SCROLL_BRASS_PRESS, Color.TRANSPARENT, 0, 2, 0, 0)
				_scrollbar_styles_cache["empty"] = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0)
			vsb.add_theme_stylebox_override("grabber", _scrollbar_styles_cache["grabber"])
			vsb.add_theme_stylebox_override("grabber_highlight", _scrollbar_styles_cache["grabber_highlight"])
			vsb.add_theme_stylebox_override("grabber_pressed", _scrollbar_styles_cache["grabber_pressed"])
			vsb.add_theme_stylebox_override("scroll", _scrollbar_styles_cache["empty"])
			vsb.add_theme_stylebox_override("scroll_focus", _scrollbar_styles_cache["empty"])

		var stack := scroll.get_parent()
		if stack != null:
			var inner_margin := stack.get_parent() as MarginContainer
			if inner_margin != null:
				inner_margin.add_theme_constant_override("margin_left", maxi(10, inner_margin.get_theme_constant("margin_left")))
				inner_margin.add_theme_constant_override("margin_right", maxi(10, inner_margin.get_theme_constant("margin_right")))
				if stack is VBoxContainer and stack.get_node_or_null("_LoadoutScrollFadeAnchor") == null:
					var anchor := Control.new()
					anchor.name = "_LoadoutScrollFadeAnchor"
					anchor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					anchor.custom_minimum_size = Vector2(0.0, 0.0)
					anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
					var fade_rect := TextureRect.new()
					fade_rect.texture = _get_scroll_fade_tex()
					fade_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					fade_rect.stretch_mode = TextureRect.STRETCH_SCALE
					fade_rect.anchor_left = 0.0
					fade_rect.anchor_right = 1.0
					fade_rect.anchor_top = 0.0
					fade_rect.anchor_bottom = 0.0
					fade_rect.offset_left = 0.0
					fade_rect.offset_right = -6.0
					fade_rect.offset_top = -42.0
					fade_rect.offset_bottom = 0.0
					fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
					anchor.add_child(fade_rect)
					stack.add_child(anchor)
					stack.move_child(anchor, scroll.get_index() + 1)
					scroll.set_meta(META_LOADOUT_FADE, fade_rect)
					if vsb != null:
						var sc_id := scroll.get_instance_id()
						if not vsb.value_changed.is_connected(_on_scroll_moved):
							vsb.value_changed.connect(_on_scroll_moved.bind(sc_id))
						if not vsb.changed.is_connected(_sync_fade_visibility):
							vsb.changed.connect(_sync_fade_visibility.bind(sc_id))


static func _on_action(ui: Object, session: Object, code: int) -> void:
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists("res://scripts/item_fx_router.gd"):
		var r := load("res://scripts/item_fx_router.gd")
		if r != null and r.has_method("play_item_equip") and session != null and session.has_method("loadout_actions"):
			for a: Variant in session.call("loadout_actions"):
				if a is Dictionary and int((a as Dictionary).get("code", -1)) == code:
					var target_item: Variant = (a as Dictionary).get("item", str((a as Dictionary).get("label", "")))
					r.call("play_item_equip", target_item, ui.get("_fx"), ui.get("_audio"))
					break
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


static func _index_actions(actions: Array) -> Dictionary:
	var stow_w: Dictionary = {}
	var stow_a: Dictionary = {}
	var by_id: Dictionary = {}
	for raw: Variant in actions:
		if not raw is Dictionary:
			continue
		var act := raw as Dictionary
		var kind := str(act.get("_kind", ""))
		var iid := str(act.get("_id", ""))
		if kind == "stow_weapon" and stow_w.is_empty():
			stow_w = act
		elif kind == "stow_armor" and stow_a.is_empty():
			stow_a = act
		elif not iid.is_empty() and not by_id.has(iid):
			by_id[iid] = act
	return {"stow_weapon": stow_w, "stow_armor": stow_a, "by_id": by_id}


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


static func _make_section_header(ui: Object, medallion_name: String, title: String, display_font: Font, trailing_muted: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size.y = 34.0
	row.add_theme_constant_override("separation", 10)
	var icon_tex := UiAaaAssets.medallion(medallion_name)
	if icon_tex != null:
		var ic := TextureRect.new()
		ic.texture = icon_tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(28.0, 28.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
	var lbl: Label = ui._label(title, 20, UiThemeBuilder.BRASS_BRIGHT, true)
	if display_font != null:
		lbl.add_theme_font_override("font", display_font)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(lbl)
	if not trailing_muted.is_empty():
		var trail: Label = ui._label(trailing_muted, 18, EMPTY_WARM_PEWTER, false)
		trail.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		trail.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(trail)
	return row


static func _render_paperdoll_socket(
	ui: Object,
	session: Object,
	parent_row: HBoxContainer,
	item: Dictionary,
	kind: String,
	heading: String,
	empty_short: String,
	stow_action: Dictionary,
	is_port: bool,
	motion_on: bool,
	display_font: Font
) -> void:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.add_theme_constant_override("separation", 5)
	parent_row.add_child(col)

	var head_lbl: Label = ui._label(heading, 18, UiThemeBuilder.BRASS, false)
	if display_font != null:
		head_lbl.add_theme_font_override("font", display_font)
	head_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head_lbl)

	# Visual square equipment socket framed inside slot_socket_frame.png
	# Inner well ratio of 240x240 socket (44px bezel) is 152/240 ≈ 0.633 → keep medallion comfortably nested!
	var sock_px := 136.0 if is_port else 114.0
	var emb_px := 74.0 if is_port else 60.0
	var socket_center := CenterContainer.new()
	socket_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(socket_center)

	var socket := Control.new()
	socket.name = "_WeaponSocket" if kind == "weapon" else "_ArmorSocket"
	socket.custom_minimum_size = Vector2(sock_px, sock_px)
	socket.size = Vector2(sock_px, sock_px)
	socket_center.add_child(socket)

	var frame_tex := UiAaaAssets.plate_texture("slot_socket_frame")
	if frame_tex != null:
		var frame_bg := TextureRect.new()
		frame_bg.name = "_SocketFrameBg"
		frame_bg.texture = frame_tex
		frame_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		socket.add_child(frame_bg)
		if not item.is_empty():
			UiAaaAssets.apply_foil(frame_bg, {
				"idle_breath": 0.16,
				"foil_strength": 0.36,
				"rim_lift": 0.45,
			})
	else:
		var fallback := Panel.new()
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fallback.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, UiThemeBuilder.BRASS_PATINA, 1, 8, 0, 0))
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		socket.add_child(fallback)

	var emb_center := CenterContainer.new()
	emb_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	emb_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	socket.add_child(emb_center)

	if not item.is_empty():
		var emblem_tex := UiThemeBuilder.item_emblem_texture(item)
		if emblem_tex != null:
			var emb := TextureRect.new()
			emb.texture = emblem_tex
			emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			emb.custom_minimum_size = Vector2(emb_px, emb_px)
			emb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			emb_center.add_child(emb)
	else:
		var ghost_box := VBoxContainer.new()
		ghost_box.alignment = BoxContainer.ALIGNMENT_CENTER
		ghost_box.add_theme_constant_override("separation", 2)
		ghost_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		emb_center.add_child(ghost_box)
		var ghost_path := "res://art/ui_items/item_revolver.png" if kind == "weapon" else "res://art/ui_items/item_armor.png"
		var ghost_tex: Texture2D = null
		if _ghost_tex_cache.has(ghost_path):
			ghost_tex = _ghost_tex_cache[ghost_path] as Texture2D
		elif ResourceLoader.exists(ghost_path):
			ghost_tex = load(ghost_path) as Texture2D
			_ghost_tex_cache[ghost_path] = ghost_tex
		if ghost_tex != null:
			var ghost_ic := TextureRect.new()
			ghost_ic.texture = ghost_tex
			ghost_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ghost_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ghost_ic.custom_minimum_size = Vector2(emb_px * 0.68, emb_px * 0.68)
			ghost_ic.modulate = SOCKET_GHOST_TINT
			ghost_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ghost_box.add_child(ghost_ic)
		var empty_lbl := Label.new()
		empty_lbl.text = "空置"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 18)
		empty_lbl.add_theme_color_override("font_color", EMPTY_WARM_PEWTER)
		empty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost_box.add_child(empty_lbl)

	# Name & compact stat readout below socket
	if not item.is_empty():
		var nm_lbl: Label = ui._wrap(str(item.get("name", "未命名")), UiThemeBuilder.PARCHMENT, 20 if is_port else 18)
		if display_font != null:
			nm_lbl.add_theme_font_override("font", display_font)
		nm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(nm_lbl)

		var stat_parts := _stat_tags(session, item, kind)
		if not stat_parts.is_empty():
			var st_lbl: Label = ui._wrap(" · ".join(stat_parts.slice(0, 2)), UiThemeBuilder.BRASS_BRIGHT, 18)
			st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(st_lbl)
	else:
		var nm_empty: Label = ui._wrap(empty_short, EMPTY_WARM_PEWTER, 18)
		nm_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(nm_empty)

	# Direct stow/unequip button right beneath occupied socket
	if not stow_action.is_empty():
		var btn_wrap := CenterContainer.new()
		btn_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(btn_wrap)
		var stow_text := "收起" if kind == "weapon" else "脱下"
		var stow_btn := _make_compact_action_btn(
			stow_text,
			str(stow_action.get("label", stow_text)),
			"steel",
			Color.WHITE,
			bool(stow_action.get("enabled", true)),
			is_port,
			motion_on
		)
		stow_btn.pressed.connect(_on_action.bind(ui, session, int(stow_action.get("code", 0))))
		btn_wrap.add_child(stow_btn)


static func _render_folio_row(
	ui: Object,
	session: Object,
	list_box: VBoxContainer,
	entry: Variant,
	by_id: Dictionary,
	consumed_codes: Dictionary,
	active_weapon_id: String,
	active_armor_id: String,
	enabled: bool,
	is_port: bool,
	motion_on: bool,
	display_font: Font
) -> void:
	if not entry is Dictionary:
		return
	var entry_dict := entry as Dictionary
	var item: Dictionary = entry_dict.get("item", entry_dict) if entry_dict.get("item") is Dictionary else entry_dict
	var item_id := str(entry_dict.get("id", item.get("id", "")))
	if item_id.is_empty():
		item_id = str(item.get("id", ""))
	var charges := int(entry_dict.get("charges", item.get("charges", 0)))
	var qty := int(entry_dict.get("qty", item.get("qty", 1)))
	var is_active := bool(entry_dict.get("active", false))
	var is_equipped := (not item_id.is_empty()) and (item_id == active_weapon_id or item_id == active_armor_id)

	var matched_action: Dictionary = {}
	if enabled and not item_id.is_empty() and by_id.has(item_id):
		var candidate := by_id[item_id] as Dictionary
		var c_kind := str(candidate.get("_kind", ""))
		var redundant_equip := (c_kind == "equip_weapon" and item_id == active_weapon_id) or (c_kind == "equip_armor" and item_id == active_armor_id)
		var c_code := int(candidate.get("code", -1))
		if c_code >= 0:
			consumed_codes[c_code] = true
		if not redundant_equip:
			matched_action = candidate

	var row_wrap := VBoxContainer.new()
	row_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_wrap.add_theme_constant_override("separation", 0)
	list_box.add_child(row_wrap)

	var row_panel := PanelContainer.new()
	row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row_sb := StyleBoxFlat.new()
	row_sb.bg_color = ACTIVE_ROW_BG if (is_active or is_equipped) else Color.TRANSPARENT
	row_sb.border_color = UiThemeBuilder.BRASS if (is_active or is_equipped) else Color.TRANSPARENT
	row_sb.border_width_left = 3 if (is_active or is_equipped) else 0
	row_sb.border_width_top = 0
	row_sb.border_width_right = 0
	row_sb.border_width_bottom = 0
	row_sb.content_margin_left = 10.0 if (is_active or is_equipped) else 4.0
	row_sb.content_margin_right = 14.0
	row_sb.content_margin_top = 10.0
	row_sb.content_margin_bottom = 10.0
	row_panel.add_theme_stylebox_override("panel", row_sb)
	row_wrap.add_child(row_panel)

	var hbox := HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 12)
	row_panel.add_child(hbox)

	# Left: mini tactile socket (kept aspect via TextureRect so 9-slice corners never crush)
	var mini_px := 68.0 if is_port else 56.0
	var mini_emb_px := 38.0 if is_port else 32.0
	var mini_sock := Control.new()
	mini_sock.custom_minimum_size = Vector2(mini_px, mini_px)
	mini_sock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mini_sock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(mini_sock)

	var s_tex := UiAaaAssets.plate_texture("slot_socket_frame")
	if s_tex != null:
		var s_bg := TextureRect.new()
		s_bg.texture = s_tex
		s_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		s_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		s_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mini_sock.add_child(s_bg)

	var p_emblem := UiThemeBuilder.item_emblem_texture(item)
	if p_emblem != null:
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mini_sock.add_child(center)
		var pe := TextureRect.new()
		pe.texture = p_emblem
		pe.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pe.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pe.custom_minimum_size = Vector2(mini_emb_px, mini_emb_px)
		pe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(pe)

	# Center: editorial item title, inline stats, description
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	hbox.add_child(info)

	var title := str(item.get("name", "随身物品"))
	if qty > 1:
		title += " ×%d" % qty
	if is_equipped:
		title += " · 装备中"
	elif is_active:
		title += " · 使用中"
	var p_lbl: Label = ui._wrap(title, UiThemeBuilder.BRASS_BRIGHT if is_equipped else UiThemeBuilder.PARCHMENT, 21 if is_port else 19)
	if display_font != null:
		p_lbl.add_theme_font_override("font", display_font)
	info.add_child(p_lbl)

	var tags := _stat_tags(session, item, str(item.get("slot", "pack")))
	if int(item.get("heal", 0)) > 0 or charges > 0:
		if charges > 0:
			tags.append("剩余 %d 次" % charges)
		elif int(item.get("heal", 0)) > 0:
			tags.append("已耗尽")
	if not tags.is_empty():
		var tag_col := UiThemeBuilder.EMERALD if int(item.get("heal", 0)) > 0 else UiThemeBuilder.BRASS
		info.add_child(ui._wrap(" · ".join(tags), tag_col, 18))

	var desc := str(item.get("description", "")).strip_edges()
	if not desc.is_empty():
		info.add_child(ui._wrap(desc, UiThemeBuilder.MUTED, 18))

	# Right: direct quick-equip / wear / heal button
	if not matched_action.is_empty():
		var kind := str(matched_action.get("_kind", ""))
		var btn_label := "装备"
		var btn_variant := "primary"
		var btn_tint := Color.WHITE
		if kind == "equip_armor":
			btn_label = "穿戴"
			btn_variant = "steel"
			btn_tint = ARMOR_STEEL_TINT
		elif kind == "heal":
			btn_label = "治疗"
			btn_variant = "steel"
			btn_tint = HEAL_STEEL_TINT
		var q_btn := _make_compact_action_btn(
			btn_label,
			str(matched_action.get("label", btn_label)),
			btn_variant,
			btn_tint,
			bool(matched_action.get("enabled", true)),
			is_port,
			motion_on
		)
		q_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		q_btn.pressed.connect(_on_action.bind(ui, session, int(matched_action.get("code", 0))))
		hbox.add_child(q_btn)
	elif is_equipped:
		var badge := Label.new()
		badge.text = "已装备"
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.custom_minimum_size.x = 76.0
		badge.add_theme_font_size_override("font_size", 18)
		badge.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
		hbox.add_child(badge)

	var rule := ColorRect.new()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.custom_minimum_size.y = 1.0
	rule.color = HAIRLINE_SOFT
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_wrap.add_child(rule)


static func _make_compact_action_btn(
	text: String,
	tooltip: String,
	variant: String,
	tint: Color,
	enabled: bool,
	is_port: bool,
	motion_on: bool
) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.tooltip_text = tooltip
	btn.disabled = not enabled
	btn.custom_minimum_size = Vector2(128.0 if is_port else 108.0, 62.0 if is_port else 48.0)
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.add_theme_font_size_override("font_size", 20 if is_port else 18)
	btn.add_theme_color_override("font_color", ACTION_TEXT_BRIGHT)
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", ACTION_TEXT_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color("#8a8076"))
	btn.add_theme_color_override("font_outline_color", Color("#050408e6"))
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_color_override("font_shadow_color", Color("#050408cc"))
	btn.add_theme_constant_override("shadow_offset_y", 1)

	var plate_key := "combat_attack_plate" if variant == "primary" else "combat_deck_steel"
	if UiAaaAssets.has_plate(plate_key):
		var cache_key := "%s|%s" % [plate_key, tint.to_html(true)]
		var states: Dictionary = _plate_btn_styles_cache.get(cache_key, {}) if _plate_btn_styles_cache.get(cache_key) is Dictionary else {}
		if states.is_empty():
			states = UiAaaAssets.plate_button_states(plate_key, Vector4(14.0, 8.0, 14.0, 8.0))
			if tint != Color.WHITE:
				for sk: String in ["normal", "hover", "pressed", "disabled"]:
					var st: StyleBoxTexture = states[sk]
					st.modulate_color = st.modulate_color * tint
			states["focus"] = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c77"), 1, 6, 12, 8)
			_plate_btn_styles_cache[cache_key] = states
		btn.add_theme_stylebox_override("normal", states["normal"])
		btn.add_theme_stylebox_override("hover", states["hover"])
		btn.add_theme_stylebox_override("pressed", states["pressed"])
		btn.add_theme_stylebox_override("disabled", states["disabled"])
		btn.add_theme_stylebox_override("focus", states["focus"])
	else:
		UiThemeBuilder.style_button(btn, variant, 14, 8)
	UiMotion.attach_press_juice(btn, 0.955, 1.02, false, motion_on)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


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
	var scene_tag := str(item.get("scene_tag", "")).strip_edges()
	if not scene_tag.is_empty():
		tags.append("专场：%s" % str(UiArmoryShop.SCENE_TAG_LABELS.get(scene_tag, scene_tag)))
	var saved := int(item.get("minutes_saved", 0))
	if saved > 0:
		tags.append("省时 %d 分钟" % saved)
	return tags
