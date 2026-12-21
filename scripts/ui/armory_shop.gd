class_name UiArmoryShop
extends RefCounted
## Antiquarian Noir Black-Market Ledger: pre-run loadout & in-game credit-rating armory/liquidation folio.
## Crafted with armory_ledger_bg.png, tab_ribbon_active.png, divider_ornate.png, forged item_*.png
## medallions inside slot_socket_frame.png, sculpted crimson lacquer price buttons, and wax_seal_gold.png.

const SLOT_TABS := [
	{"id": "", "label": "全部", "icon": "nav_bag"},
	{"id": "preset", "label": "套装", "icon": "nav_cases"},
	{"id": "firearm", "label": "枪械", "icon": "act_attack"},
	{"id": "melee", "label": "近战", "icon": "act_counter"},
	{"id": "armor", "label": "护甲", "icon": "act_cover"},
	{"id": "tool", "label": "工具", "icon": "nav_deduce"},
	{"id": "liquidate", "label": "变现", "icon": "nav_save"},
]

const PRESETS := [
	{
		"id": "detective",
		"label": "侦探标配",
		"subtitle": "夜行勘验与防身枪械的经典组合",
		"emblem": "item_revolver",
		"icon": "clue",
		"keywords": ["手枪", "左轮", "风衣", "手电", "强光", "急救", "撬棍", "电台"],
	},
	{
		"id": "occultist",
		"label": "秘术学者",
		"subtitle": "旧印护符、银刃与照明勘察行头",
		"emblem": "item_occult",
		"icon": "spell",
		"keywords": ["旧印", "护符", "匕首", "银", "法衣", "手电", "急救", "罗盘"],
	},
	{
		"id": "expedition",
		"label": "武装探险",
		"subtitle": "重火力压制、护具与野外求生器材",
		"emblem": "item_shotgun",
		"icon": "monster",
		"keywords": ["霰弹", "步枪", "防弹", "护甲", "防毒", "绳索", "急救", "信号"],
	},
]

static var _affordable_only := false
static var _expanded_limit := 24
static var _row_hairline_col := Color("#c8a5662c")
static var _item_tex_cache: Dictionary = {}
static var _plate_btn_styles_cache: Dictionary = {}
static var _scrollbar_styles_cache: Dictionary = {}
static var _tab_idle_styles_cache: Dictionary = {}
static var _card_plaque_sb: StyleBoxTexture = null
static var _scroll_fade_tex: Texture2D = null
static var _catalog_script: GDScript = null
static var _raw_catalog_cache: Dictionary = {}


static func clear_caches() -> void:
	_item_tex_cache.clear()
	_plate_btn_styles_cache.clear()
	_scrollbar_styles_cache.clear()
	_tab_idle_styles_cache.clear()
	_card_plaque_sb = null
	_scroll_fade_tex = null
	_catalog_script = null
	_raw_catalog_cache.clear()

const META_ARMORY_BODY := &"_armory_modal_body"
const META_ARMORY_SCROLL := &"_armory_modal_scroll"
const META_ARMORY_MODE := &"_armory_modal_mode"
const META_ARMORY_TITLE := &"_armory_modal_title"
const META_ARMORY_DRESSED := &"_armory_folio_dressed"
const META_ARMORY_FADE := &"_armory_fade_node"


static func _acquire_body(ui: Object, title: String, mode_tag: String, reset_scroll: bool) -> Dictionary:
	var existing_modal: Variant = ui.get("_modal")
	if is_instance_valid(existing_modal) and existing_modal is Node:
		var m := existing_modal as Node
		if str(m.get_meta(META_ARMORY_MODE, "")) == mode_tag:
			var prev_body: Variant = m.get_meta(META_ARMORY_BODY, null)
			var prev_scroll: Variant = m.get_meta(META_ARMORY_SCROLL, null)
			if is_instance_valid(prev_body) and prev_body is VBoxContainer:
				var pb := prev_body as VBoxContainer
				var sc := prev_scroll as ScrollContainer if is_instance_valid(prev_scroll) else null
				var saved_scroll := 0
				if sc != null and not reset_scroll:
					saved_scroll = sc.scroll_vertical
				for ch: Node in pb.get_children():
					UiMotion.kill_motion(ch)
					pb.remove_child(ch)
					ch.queue_free()
				var tl_var: Variant = m.get_meta(META_ARMORY_TITLE, null)
				if is_instance_valid(tl_var) and tl_var is Label:
					(tl_var as Label).text = title
				return {"body": pb, "scroll": sc, "reused": true, "saved_scroll": saved_scroll}

	var body: VBoxContainer = ui.call("_open_modal", title, "")
	if body == null:
		return {"body": null, "scroll": null, "reused": false, "saved_scroll": 0}
	var sc_new := body.get_parent() as ScrollContainer
	var modal_now: Variant = ui.get("_modal")
	if is_instance_valid(modal_now) and modal_now is Node:
		var mn := modal_now as Node
		mn.set_meta(META_ARMORY_MODE, mode_tag)
		mn.set_meta(META_ARMORY_BODY, body)
		if sc_new != null:
			mn.set_meta(META_ARMORY_SCROLL, sc_new)
		# Locate header title label for cheap in-place title updates
		var node: Node = body.get_parent()
		for _step in 6:
			if node == null:
				break
			if node is VBoxContainer and node.get_child_count() > 0 and node.get_child(0) is HBoxContainer:
				var hbox := node.get_child(0) as HBoxContainer
				for hc: Node in hbox.get_children():
					if hc is Label:
						mn.set_meta(META_ARMORY_TITLE, hc)
						break
				break
			node = node.get_parent()
	return {"body": body, "scroll": sc_new, "reused": false, "saved_scroll": 0}


static func _restore_scroll_deferred(scroll_id: int, target_y: int) -> void:
	var obj := instance_from_id(scroll_id)
	if is_instance_valid(obj) and obj is ScrollContainer:
		var sc := obj as ScrollContainer
		var vbar := sc.get_v_scroll_bar()
		var max_y := maxi(0, int(ceilf(vbar.max_value - vbar.page))) if vbar != null else target_y
		sc.scroll_vertical = clampi(target_y, 0, max_y)
		_sync_scroll_fade_visibility(scroll_id)


static func _sync_scroll_fade_visibility(scroll_id: int) -> void:
	var obj := instance_from_id(scroll_id)
	if not is_instance_valid(obj) or not (obj is ScrollContainer):
		return
	var sc := obj as ScrollContainer
	var fade_var: Variant = sc.get_meta(META_ARMORY_FADE, null)
	if not is_instance_valid(fade_var) or not (fade_var is CanvasItem):
		return
	var vbar := sc.get_v_scroll_bar()
	if vbar == null:
		(fade_var as CanvasItem).visible = false
		return
	var can_scroll := (vbar.max_value - vbar.page) > 4.0
	var at_bottom := (vbar.value + vbar.page) >= (vbar.max_value - 4.0)
	(fade_var as CanvasItem).visible = can_scroll and not at_bottom

const TIER_LABELS := {
	"basic": "常规",
	"restricted": "受限",
	"black_market": "黑市",
}

const SCENE_TAG_LABELS := {
	"gas_mask": "防毒过滤",
	"diving": "潜航闭气",
	"light": "强光照明",
	"radio": "无线通讯",
	"climbing": "攀岩索降",
	"lockpick": "机械开锁",
	"occult_ward": "辟邪护符",
	"forensics": "物证勘验",
	"explosives": "爆破破障",
	"medical_pro": "专业急救",
	"navigation": "航海定位",
	"disguise": "伪装潜入",
	"camera": "微距摄影",
	"thermal": "热源侦测",
	"emf": "异常电磁",
	"crowbar": "强力撬棍",
	"rope": "高强绳索",
	"flare": "信号照明",
	"archive": "档案检索",
	"audio_bug": "窃听采音",
	"optics": "光学观测",
	"repair": "机械维修",
	"sedative": "镇静安神",
}

const _SURFACE_ELEVATED := Color("#1e1b28")
const _SURFACE_CONTAINER := Color("#15131d")
const _INK_VOID := Color("#0d0c12")
const _BRASS_ANTIQUE := Color("#c8a566")
const _BRASS_BRIGHT := Color("#e2c68c")
const _VELLUM_WARM := Color("#e8dfd0")
const _BTN_IVORY := Color("#fff4e2")
const _BTN_OUTLINE := Color("#0a080de8")
const _VELLUM_MUTED := Color("#9c938a")
const _LACQUER_BRIGHT := Color("#c4283e")
const _INK_EMERALD := Color("#3d8f72")
const _HAIRLINE_BRASS := Color("#c8a56630")


static func show(ui: Object, shop_cfg: Dictionary = {}, filter_slot: String = "", feedback: String = "", feedback_good: bool = true) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var session: StorySession = ui.get("_session") as StorySession
	if session == null:
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var shop_title := str(shop_cfg.get("title", "军械与秘仪补给站")).strip_edges()
	if shop_title.is_empty():
		shop_title = "军械与秘仪补给站"
	var price_mult := maxf(0.25, float(shop_cfg.get("price_mult", 1.0)))
	var max_tier := str(shop_cfg.get("max_tier", "black_market")).strip_edges()
	if max_tier.is_empty():
		max_tier = "black_market"

	var cr := _investigator_credit_rating(session)
	var budget := _credit_budget(cr)
	var cash := _session_cash(session, budget)
	var level_name := str(budget.get("level_name", "常规"))
	var acq := _acquire_body(ui, shop_title, "session", feedback.is_empty())
	var body: VBoxContainer = acq["body"] as VBoxContainer
	if body == null:
		return
	var reused: bool = bool(acq["reused"])
	var sc_ref: ScrollContainer = acq["scroll"] as ScrollContainer
	var saved_scroll: int = int(acq["saved_scroll"])

	_dress_modal_folio(body, ui)
	body.add_theme_constant_override("separation", 12 if is_port else 8)

	# Single antiquarian black-market ledger header banner (zero 4-header stack!)
	var ui_id := ui.get_instance_id()
	body.add_child(_build_ledger_banner(ui, cr, level_name, cash, max_tier, price_mult, -1, is_port, Callable(UiArmoryShop, "_on_toggle_affordable_session").bind(ui_id, shop_cfg, filter_slot)))

	# Single horizontal crimson bookmark tab strip
	body.add_child(_build_tab_ribbon(filter_slot, true, is_port, ui_id, shop_cfg, {}, Callable()))

	if not feedback.is_empty():
		body.add_child(_build_feedback_strip(ui, feedback, feedback_good, is_port))

	if filter_slot == "liquidate":
		_render_liquidation_panel(ui, ui_id, session, body, cr, cash, shop_cfg, filter_slot, is_port)
		_append_safe_bottom_pad(body)
		_finalize_scroll_after_rebuild(sc_ref, saved_scroll, reused, not feedback.is_empty())
		return

	if filter_slot == "preset":
		_render_presets_tab(ui, ui_id, body, is_port, shop_cfg, {}, max_tier, price_mult, cash, filter_slot, Callable(), false, not reused)
		_append_safe_bottom_pad(body)
		_finalize_scroll_after_rebuild(sc_ref, saved_scroll, reused, not feedback.is_empty())
		return

	var base_slot := _catalog_base_slot(filter_slot)
	var raw_items := _filter_by_subcat(_load_catalog_items(base_slot, max_tier, shop_cfg), filter_slot)
	var items := _sort_and_filter_items(raw_items, cash, price_mult, _affordable_only)

	body.add_child(_build_section_heading(
		ui,
		"在册军械 · %d 项%s" % [items.size(), "（仅买得起）" if _affordable_only else ""],
		"按实用优先排列",
		is_port
	))

	if items.is_empty():
		body.add_child(_build_empty_note(ui, "当前筛选条件下暂无可购入装备。\n可关闭「仅看买得起」或前往「变现」标签抵押现钞。", is_port))
		_append_safe_bottom_pad(body)
		_finalize_scroll_after_rebuild(sc_ref, saved_scroll, reused, not feedback.is_empty())
		return

	var list_box := VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 4)
	body.add_child(list_box)

	var limit := _expanded_limit
	var shown := 0
	for entry: Dictionary in items:
		if shown >= limit:
			break
		if shown > 0:
			list_box.add_child(_make_row_divider())
		shown += 1
		var nm := str(entry.get("name", ""))
		var on_buy := Callable(UiArmoryShop, "_on_buy_in_session_id").bind(ui_id, shop_cfg, filter_slot, nm, price_mult)
		list_box.add_child(_build_shop_item_row(ui, entry, cash, price_mult, is_port, on_buy))

	# Only cascade short lists on initial open — avoids stutter & alpha-0 flash on long lists or in-place buys/tabs.
	if (not reused) and shown <= 12:
		UiMotion.cascade_children(list_box, 0.028, 0.20, 10.0, UiThemeBuilder.motion_enabled(ui), 8)

	if items.size() > limit:
		var more_btn := Button.new()
		more_btn.text = "展开更多军械（当前 %d / %d）" % [shown, items.size()]
		more_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more_btn.custom_minimum_size.y = 64.0 if is_port else 46.0
		more_btn.add_theme_font_size_override("font_size", 18 if is_port else 15)
		more_btn.add_theme_color_override("font_color", _BRASS_BRIGHT)
		more_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_apply_plate_button(more_btn, "title_sub_plaque", Vector4(24.0, 10.0, 24.0, 10.0), 0.0)
		more_btn.pressed.connect(Callable(UiArmoryShop, "_on_expand_more_session").bind(ui_id, shop_cfg, filter_slot))
		body.add_child(more_btn)
	_append_safe_bottom_pad(body)
	_finalize_scroll_after_rebuild(sc_ref, saved_scroll, reused, not feedback.is_empty())


static func show_prerun(ui: Object, person: Dictionary, on_done: Callable, filter_slot: String = "", feedback: String = "", feedback_good: bool = true) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var is_port: bool = bool(ui.get("_portrait"))

	var cr := _person_credit_rating(person)
	var budget := _credit_budget(cr)
	var cash := _person_cash(person, budget)
	var level_name := str(budget.get("level_name", "常规"))
	var max_tier := str(budget.get("max_shop_tier", "black_market"))
	var inv_list: Array = person.get("inventory", []) if person.get("inventory") is Array else []

	var acq_pr := _acquire_body(ui, "出发前军械账簿", "prerun", feedback.is_empty())
	var body: VBoxContainer = acq_pr["body"] as VBoxContainer
	if body == null:
		return
	var reused_pr: bool = bool(acq_pr["reused"])
	var sc_pr: ScrollContainer = acq_pr["scroll"] as ScrollContainer
	var saved_scroll_pr: int = int(acq_pr["saved_scroll"])

	_dress_modal_folio(body, ui)
	body.add_theme_constant_override("separation", 12 if is_port else 8)

	var ui_id := ui.get_instance_id()
	# Unified single banner header (replaces old 4-header stack!)
	body.add_child(_build_ledger_banner(ui, cr, level_name, cash, max_tier, 1.0, inv_list.size(), is_port, Callable(UiArmoryShop, "_on_toggle_affordable_prerun").bind(ui_id, person, on_done, filter_slot)))

	# Single bookmark tab ribbon (prerun excludes liquidate)
	body.add_child(_build_tab_ribbon(filter_slot, false, is_port, ui_id, {}, person, on_done))

	# Compact primary embark bar + inline owned summary (only if equipped)
	var done_btn := _make_crimson_cta("完成配装并进入委托", 84.0 if is_port else 54.0, 22 if is_port else 18, ui, false)
	done_btn.pressed.connect(Callable(UiArmoryShop, "_finish_prerun_id").bind(ui_id, person, on_done))
	body.add_child(done_btn)

	if not inv_list.is_empty():
		var bag_names := PackedStringArray()
		for item_var: Variant in inv_list:
			if item_var is Dictionary:
				var nm := str((item_var as Dictionary).get("name", ""))
				if not nm.is_empty():
					bag_names.append(nm)
			elif item_var is String:
				bag_names.append(str(item_var))
		if not bag_names.is_empty():
			var bag_lbl: Label = ui.call("_wrap", "已携装备（%d）：%s" % [bag_names.size(), "、".join(bag_names)], _BRASS_BRIGHT, 18)
			body.add_child(bag_lbl)

	if not feedback.is_empty():
		body.add_child(_build_feedback_strip(ui, feedback, feedback_good, is_port))

	if filter_slot == "preset":
		_render_presets_tab(ui, ui_id, body, is_port, {}, person, max_tier, 1.0, cash, filter_slot, on_done, true, not reused_pr)
		_append_safe_bottom_pad(body)
		_finalize_scroll_after_rebuild(sc_pr, saved_scroll_pr, reused_pr, not feedback.is_empty())
		return

	var base_slot_pr := _catalog_base_slot(filter_slot)
	var raw_items := _filter_by_subcat(_load_catalog_items(base_slot_pr, max_tier, {}), filter_slot)
	var items := _sort_and_filter_items(raw_items, cash, 1.0, _affordable_only)

	body.add_child(_build_section_heading(
		ui,
		"自由选购军械 · %d 项%s" % [items.size(), "（仅买得起）" if _affordable_only else ""],
		str(person.get("name", "调查员")),
		is_port
	))

	if items.is_empty():
		body.add_child(_build_empty_note(ui, "当前筛选条件下暂无可购入装备，可关闭「仅看买得起」或切换其他书签。", is_port))
		_append_safe_bottom_pad(body)
		_finalize_scroll_after_rebuild(sc_pr, saved_scroll_pr, reused_pr, not feedback.is_empty())
		return

	var list_box := VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 4)
	body.add_child(list_box)

	var limit := _expanded_limit
	var shown := 0
	for entry: Dictionary in items:
		if shown >= limit:
			break
		if shown > 0:
			list_box.add_child(_make_row_divider())
		shown += 1
		var cost := maxi(1, int(entry.get("cost", 15)))
		var on_buy := Callable(UiArmoryShop, "_on_buy_prerun_id").bind(ui_id, person, on_done, filter_slot, entry, cost)
		list_box.add_child(_build_shop_item_row(ui, entry, cash, 1.0, is_port, on_buy))

	if (not reused_pr) and shown <= 12:
		UiMotion.cascade_children(list_box, 0.028, 0.20, 10.0, UiThemeBuilder.motion_enabled(ui), 8)
	if items.size() > limit:
		var more_btn_pr := Button.new()
		more_btn_pr.text = "展开更多军械（当前 %d / %d）" % [shown, items.size()]
		more_btn_pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more_btn_pr.custom_minimum_size.y = 64.0 if is_port else 46.0
		more_btn_pr.add_theme_font_size_override("font_size", 18 if is_port else 15)
		more_btn_pr.add_theme_color_override("font_color", _BRASS_BRIGHT)
		more_btn_pr.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_apply_plate_button(more_btn_pr, "title_sub_plaque", Vector4(24.0, 10.0, 24.0, 10.0), 0.0)
		more_btn_pr.pressed.connect(Callable(UiArmoryShop, "_on_expand_more_prerun").bind(ui_id, person, on_done, filter_slot))
		body.add_child(more_btn_pr)
	_append_safe_bottom_pad(body)
	_finalize_scroll_after_rebuild(sc_pr, saved_scroll_pr, reused_pr, not feedback.is_empty())


static func _finalize_scroll_after_rebuild(sc: ScrollContainer, saved_scroll: int, reused: bool, keep_pos: bool) -> void:
	if sc == null or not is_instance_valid(sc):
		return
	var sc_id := sc.get_instance_id()
	if reused and keep_pos:
		Callable(UiArmoryShop, "_restore_scroll_deferred").bind(sc_id, saved_scroll).call_deferred()
	else:
		sc.scroll_vertical = 0
		Callable(UiArmoryShop, "_sync_scroll_fade_visibility").bind(sc_id).call_deferred()


# ===== Antiquarian Ledger Visual Components =====

static func _get_scroll_fade_texture() -> Texture2D:
	if _scroll_fade_tex != null:
		return _scroll_fade_tex
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.055, 0.047, 0.075, 0.0), Color(0.055, 0.047, 0.075, 0.90)])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	gtex.width = 4
	gtex.height = 44
	_scroll_fade_tex = gtex
	return _scroll_fade_tex


static func _dress_modal_folio(body: VBoxContainer, ui: Object) -> void:
	# Walk up body -> ScrollContainer -> stack -> inner_margin -> shell(PanelContainer)
	# Frame sheet with modal_folio_frame.png (52px L/R clears inner brass rail + 3D clasps)
	# and install slim 4px antique-brass VScrollBar + soft bottom scroll-fade veil ONCE.
	var scroll := body.get_parent() as ScrollContainer
	if scroll != null:
		scroll.clip_contents = true
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_style_slim_brass_scrollbar(scroll)
		var stack := scroll.get_parent()
		if stack is VBoxContainer and stack.get_node_or_null("_ArmoryScrollFadeAnchor") == null:
			# Zero-height anchor Control right after ScrollContainer inside VBoxContainer:
			# its child TextureRect projects upward -44px over the bottom of the scroll viewport!
			var anchor := Control.new()
			anchor.name = "_ArmoryScrollFadeAnchor"
			anchor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			anchor.custom_minimum_size = Vector2(0.0, 0.0)
			anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var fade_rect := TextureRect.new()
			fade_rect.texture = _get_scroll_fade_texture()
			fade_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			fade_rect.stretch_mode = TextureRect.STRETCH_SCALE
			fade_rect.anchor_left = 0.0
			fade_rect.anchor_right = 1.0
			fade_rect.anchor_top = 0.0
			fade_rect.anchor_bottom = 0.0
			fade_rect.offset_left = 0.0
			fade_rect.offset_right = -6.0
			fade_rect.offset_top = -48.0
			fade_rect.offset_bottom = 0.0
			fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			anchor.add_child(fade_rect)
			stack.add_child(anchor)
			stack.move_child(anchor, scroll.get_index() + 1)
			scroll.set_meta(META_ARMORY_FADE, fade_rect)
			var vbar := scroll.get_v_scroll_bar()
			if vbar != null:
				var sc_id := scroll.get_instance_id()
				if not vbar.value_changed.is_connected(Callable(UiArmoryShop, "_on_scroll_bar_moved")):
					vbar.value_changed.connect(Callable(UiArmoryShop, "_on_scroll_bar_moved").bind(sc_id))
				if not vbar.changed.is_connected(Callable(UiArmoryShop, "_sync_scroll_fade_visibility")):
					vbar.changed.connect(Callable(UiArmoryShop, "_sync_scroll_fade_visibility").bind(sc_id))

	var node: Node = body.get_parent()
	for _step in 6:
		if node == null:
			break
		if node is PanelContainer:
			var shell := node as PanelContainer
			if not shell.has_meta(META_ARMORY_DRESSED):
				shell.set_meta(META_ARMORY_DRESSED, true)
				UiAaaAssets.attach_folio_frame(shell, false, false, Vector4(52.0, 34.0, 52.0, 32.0))
				if UiThemeBuilder.motion_enabled(ui) and not UiMotion.is_headless():
					shell.modulate.a = 1.0
			break
		node = node.get_parent()


static func _on_scroll_bar_moved(_val: float, scroll_id: int) -> void:
	_sync_scroll_fade_visibility(scroll_id)


static func _style_slim_brass_scrollbar(scroll: ScrollContainer) -> void:
	var bar := scroll.get_v_scroll_bar()
	if bar == null:
		return
	bar.custom_minimum_size.x = 4.0
	if _scrollbar_styles_cache.is_empty():
		_scrollbar_styles_cache["grabber"] = UiThemeBuilder.flat_box(Color("#c8a56666"), Color.TRANSPARENT, 0, 2, 0, 0)
		_scrollbar_styles_cache["grabber_highlight"] = UiThemeBuilder.flat_box(Color("#e2c68ca8"), Color.TRANSPARENT, 0, 2, 0, 0)
		_scrollbar_styles_cache["grabber_pressed"] = UiThemeBuilder.flat_box(Color("#c4283eb8"), Color.TRANSPARENT, 0, 2, 0, 0)
		_scrollbar_styles_cache["track"] = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0)
	bar.add_theme_stylebox_override("grabber", _scrollbar_styles_cache["grabber"])
	bar.add_theme_stylebox_override("grabber_highlight", _scrollbar_styles_cache["grabber_highlight"])
	bar.add_theme_stylebox_override("grabber_pressed", _scrollbar_styles_cache["grabber_pressed"])
	bar.add_theme_stylebox_override("scroll", _scrollbar_styles_cache["track"])
	bar.add_theme_stylebox_override("scroll_focus", _scrollbar_styles_cache["track"])


static func _fmt_money(amount: int) -> String:
	var neg := amount < 0
	var s := str(absi(amount))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-$%s" if neg else "$%s") % out


static func _build_ledger_banner(ui: Object, cr: int, level_name: String, cash: int, max_tier: String, price_mult: float, bag_count: int, is_port: bool, on_toggle_aff: Callable) -> Control:
	var banner := Control.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.custom_minimum_size.y = 148.0 if is_port else 112.0
	banner.clip_contents = true

	var bg_tex := UiAaaAssets.ornament("armory_ledger_bg")
	if bg_tex != null:
		var bg := TextureRect.new()
		bg.texture = bg_tex
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(bg)
	else:
		var fallback := ColorRect.new()
		fallback.color = _SURFACE_CONTAINER
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(fallback)

	var is_narrow := false
	if is_port and ui is Control:
		var ui_ctrl := ui as Control
		if ui_ctrl.is_inside_tree():
			is_narrow = ui_ctrl.get_viewport_rect().size.x <= 580.0
	elif is_port and ui != null and ui.get("_modal") is Control:
		var mc := ui.get("_modal") as Control
		if mc.size.x > 10.0:
			is_narrow = mc.size.x <= 580.0

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 24 if is_narrow else (42 if is_port else 34))
	pad.add_theme_constant_override("margin_right", 14 if is_narrow else 22)
	pad.add_theme_constant_override("margin_top", 16 if is_port else 12)
	pad.add_theme_constant_override("margin_bottom", 18 if is_port else 14)
	banner.add_child(pad)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	pad.add_child(row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_theme_constant_override("separation", 2)
	row.add_child(left)

	var eyebrow := Label.new()
	eyebrow.text = "黑市账簿 · 信用评级 %d（%s）" % [cr, level_name]
	eyebrow.add_theme_font_size_override("font_size", 18 if is_port else 15)
	eyebrow.add_theme_color_override("font_color", _BRASS_ANTIQUE)
	var body_font := UiThemeBuilder.ui_font(ui, false)
	if body_font != null:
		eyebrow.add_theme_font_override("font", body_font)
	left.add_child(eyebrow)

	var val_row := HBoxContainer.new()
	val_row.add_theme_constant_override("separation", 10)
	left.add_child(val_row)

	var cash_lbl := Label.new()
	cash_lbl.text = _fmt_money(cash)
	cash_lbl.add_theme_font_size_override("font_size", 34 if is_port else 28)
	cash_lbl.add_theme_color_override("font_color", _VELLUM_WARM)
	var disp_font := UiThemeBuilder.ui_font(ui, true)
	if disp_font != null:
		cash_lbl.add_theme_font_override("font", disp_font)
	cash_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	cash_lbl.add_theme_constant_override("shadow_offset_y", 2)
	val_row.add_child(cash_lbl)

	var tier_text := "权限 %s" % str(TIER_LABELS.get(max_tier, max_tier))
	if not is_equal_approx(price_mult, 1.0):
		tier_text += " · 倍率 ×%.2f" % price_mult
	if bag_count >= 0:
		tier_text += " · 已带 %d 件" % bag_count
	var meta_lbl := Label.new()
	meta_lbl.text = tier_text
	meta_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_lbl.clip_text = true
	meta_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meta_lbl.add_theme_font_size_override("font_size", 16 if is_narrow else (18 if is_port else 15))
	meta_lbl.add_theme_color_override("font_color", _VELLUM_MUTED)
	if body_font != null:
		meta_lbl.add_theme_font_override("font", body_font)
	val_row.add_child(meta_lbl)

	# Compact right-side affordability filter toggle sitting over the compass watermark
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(right)

	var aff_btn := Button.new()
	aff_btn.text = "仅看买得起"
	aff_btn.custom_minimum_size = Vector2(146.0 if is_narrow else (188.0 if is_port else 150.0), 64.0 if is_narrow else (68.0 if is_port else 48.0))
	aff_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	aff_btn.add_theme_font_size_override("font_size", 18 if is_port else 15)
	if body_font != null:
		aff_btn.add_theme_font_override("font", body_font)
	if _affordable_only:
		_apply_plate_button(aff_btn, "tab_ribbon_active", Vector4(12.0 if is_narrow else 20.0, 10.0, 12.0 if is_narrow else 20.0, 12.0), 0.0)
		aff_btn.add_theme_color_override("font_color", _BTN_IVORY)
	else:
		_apply_plate_button(aff_btn, "title_sub_plaque", Vector4(16.0 if is_narrow else 28.0, 12.0, 16.0 if is_narrow else 28.0, 12.0), 0.0)
		aff_btn.add_theme_color_override("font_color", _BRASS_BRIGHT)
	aff_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	aff_btn.add_theme_color_override("font_outline_color", _BTN_OUTLINE)
	aff_btn.add_theme_constant_override("outline_size", 2)
	aff_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UiMotion.attach_press_juice(aff_btn, 0.96, 1.02, false, UiThemeBuilder.motion_enabled(ui))
	aff_btn.pressed.connect(on_toggle_aff)
	right.add_child(aff_btn)

	return banner


static func _build_tab_ribbon(filter_slot: String, include_liquidate: bool, is_port: bool, ui_id: int, shop_cfg: Dictionary, person: Dictionary, on_done: Callable) -> Control:
	var track := VBoxContainer.new()
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.add_theme_constant_override("separation", 0)

	var tabs := HBoxContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override("separation", 5)
	track.add_child(tabs)

	var motion_on := true
	var ui_obj: Object = instance_from_id(ui_id)
	if ui_obj != null:
		motion_on = UiThemeBuilder.motion_enabled(ui_obj)

	for tab_def: Dictionary in SLOT_TABS:
		var tid := str(tab_def["id"])
		if tid == "liquidate" and not include_liquidate:
			continue
		var is_active := tid == filter_slot
		var t_btn := Button.new()
		t_btn.text = str(tab_def["label"])
		t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_btn.custom_minimum_size.y = 64.0 if is_port else 46.0
		t_btn.add_theme_font_size_override("font_size", 18 if is_port else 15)
		t_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		t_btn.add_theme_color_override("font_outline_color", _BTN_OUTLINE)
		t_btn.add_theme_constant_override("outline_size", 1)
		if is_active:
			_apply_plate_button(t_btn, "tab_ribbon_active", Vector4(4.0, 8.0, 4.0, 12.0), 3.0)
			t_btn.add_theme_color_override("font_color", _BTN_IVORY)
			t_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		else:
			if _tab_idle_styles_cache.is_empty():
				_tab_idle_styles_cache["normal"] = UiThemeBuilder.gradient_lacquer_box(Color("#231e2be8"), Color("#14111af0"), Color("#c8a56648"), Color("#c8a56638"), 4, 8)
				_tab_idle_styles_cache["hover"] = UiThemeBuilder.gradient_lacquer_box(Color("#2e2638f2"), Color("#1a1522f4"), Color("#c8a56688"), Color("#c8a56677"), 4, 8)
				_tab_idle_styles_cache["pressed"] = UiThemeBuilder.gradient_lacquer_box(Color("#381a24f4"), Color("#201018f8"), Color("#c4283e"), Color("#c4283e"), 4, 8)
			t_btn.add_theme_stylebox_override("normal", _tab_idle_styles_cache["normal"])
			t_btn.add_theme_stylebox_override("hover", _tab_idle_styles_cache["hover"])
			t_btn.add_theme_stylebox_override("pressed", _tab_idle_styles_cache["pressed"])
			t_btn.add_theme_stylebox_override("focus", _tab_idle_styles_cache["hover"])
			t_btn.add_theme_color_override("font_color", Color("#b8ad9e"))
			t_btn.add_theme_color_override("font_hover_color", _BRASS_BRIGHT)
		UiMotion.attach_press_juice(t_btn, 0.96, 1.01, false, motion_on)
		if include_liquidate:
			t_btn.pressed.connect(Callable(UiArmoryShop, "_on_switch_tab_session").bind(ui_id, shop_cfg, tid))
		else:
			t_btn.pressed.connect(Callable(UiArmoryShop, "_on_switch_tab_prerun").bind(ui_id, person, on_done, tid))
		tabs.add_child(t_btn)

	# Unifying tarnished antique-brass bookmark rail under the tab strip
	var rail := ColorRect.new()
	rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail.custom_minimum_size.y = 2.0
	rail.color = Color("#c8a56664")
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(rail)

	return track


static func _build_section_heading(ui: Object, left_text: String, right_text: String, is_port: bool) -> Control:
	var wrap := VBoxContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_theme_constant_override("separation", 4)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	var hpad := MarginContainer.new()
	hpad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hpad.add_theme_constant_override("margin_left", 6)
	hpad.add_theme_constant_override("margin_right", 10)
	hpad.add_child(row)
	wrap.add_child(hpad)

	var left: Label = ui.call("_label", left_text, 20 if is_port else 17, _BRASS_BRIGHT, true)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)

	if not right_text.is_empty():
		var right: Label = ui.call("_label", right_text, 18 if is_port else 15, _VELLUM_MUTED, false)
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(right)

	wrap.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.88)))
	return wrap


static func _build_feedback_strip(ui: Object, text: String, good: bool, is_port: bool) -> Control:
	var accent := _INK_EMERALD if good else _LACQUER_BRIGHT
	var fill := Color("#111e1bf0") if good else Color("#241016f0")
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiThemeBuilder.flat_box(fill, accent, 0, 4, 16, 10)
	sb.border_width_left = 4
	card.add_theme_stylebox_override("panel", sb)
	var lbl: Label = ui.call("_wrap", text, Color("#9fe3cc") if good else Color("#f29aa5"), 19 if is_port else 16)
	card.add_child(lbl)
	return card


static func _build_empty_note(ui: Object, text: String, is_port: bool) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(_SURFACE_CONTAINER, _HAIRLINE_BRASS, 1, 4, 20, 20))
	var lbl: Label = ui.call("_wrap", text, _VELLUM_MUTED, 19 if is_port else 16)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(lbl)
	return card


static func _make_row_divider() -> Control:
	# Lightweight 1px antique-brass hairline avoids binding 20-47 extra ornate divider textures per tab switch.
	var rule := ColorRect.new()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.custom_minimum_size.y = 1.0
	rule.color = _row_hairline_col
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


static func _build_shop_item_row(ui: Object, entry: Dictionary, cash: int, price_mult: float, is_port: bool, on_buy: Callable) -> Control:
	var item_name := str(entry.get("name", "未命名物件"))
	var base_cost := maxi(1, int(entry.get("cost", 15)))
	var final_cost := maxi(1, roundi(float(base_cost) * price_mult))
	var can_afford := cash >= final_cost

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8 if is_port else 6)
	margin.add_theme_constant_override("margin_bottom", 8 if is_port else 6)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	# Forged 3D metallic medallion mounted inside octagonal antique-brass socket
	var socket_px := 72.0 if is_port else 56.0
	var emblem_px := 54.0 if is_port else 42.0
	row.add_child(_build_medallion_socket(_item_medallion_texture(entry), socket_px, emblem_px, can_afford))

	# Item title + crisp single-line inline metadata (zero PPT pill clutter!)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 3)
	row.add_child(col)

	var name_lbl: Label = ui.call("_wrap", item_name, _VELLUM_WARM if can_afford else _VELLUM_MUTED, 22 if is_port else 18)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(name_lbl)

	var meta := PackedStringArray()
	var slot := str(entry.get("slot", "tool"))
	if slot == "weapon" or entry.has("damage"):
		meta.append("%s %s" % [UiThemeBuilder.skill_label(null, str(entry.get("skill", "brawl"))), str(entry.get("damage", "1d6"))])
		if bool(entry.get("impale", false)):
			meta.append("穿刺")
	elif slot == "armor" or int(entry.get("guard", 0)) > 0:
		meta.append("减伤 %d" % int(entry.get("guard", 1)))
	var scene_tag := str(entry.get("scene_tag", "")).strip_edges()
	if not scene_tag.is_empty():
		meta.append(str(SCENE_TAG_LABELS.get(scene_tag, scene_tag)))
	var saved := int(entry.get("minutes_saved", 0))
	if saved > 0:
		meta.append("省%d分" % saved)
	var heal := int(entry.get("heal", 0))
	if heal > 0:
		meta.append("急救+%d" % heal)
	var tier := str(entry.get("tier", "")).strip_edges()
	if tier == "black_market" or tier == "restricted":
		meta.append(str(TIER_LABELS.get(tier, tier)))

	if not meta.is_empty():
		var meta_col := Color("#b89e74") if can_afford else Color("#736b66")
		col.add_child(ui.call("_wrap", " · ".join(meta), meta_col, 18 if is_port else 15))

	# Sculpted crimson lacquer price button ($45); tooltip preserves release_ui find_button("购入")!
	var buy_btn := Button.new()
	buy_btn.text = _fmt_money(final_cost)
	buy_btn.tooltip_text = "购入 " + item_name
	buy_btn.disabled = not can_afford
	# Min width >= 128px ensures combat_attack_plate 9-slice margins (L58+R58=116) never crunch!
	buy_btn.custom_minimum_size = Vector2(142.0 if is_port else 128.0, 68.0 if is_port else 48.0)
	buy_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var disp_font := UiThemeBuilder.ui_font(ui, true)
	if disp_font != null:
		buy_btn.add_theme_font_override("font", disp_font)
	buy_btn.add_theme_font_size_override("font_size", 22 if is_port else 18)
	buy_btn.add_theme_color_override("font_color", _BTN_IVORY)
	buy_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	buy_btn.add_theme_color_override("font_pressed_color", _BRASS_BRIGHT)
	buy_btn.add_theme_color_override("font_disabled_color", Color("#938980"))
	buy_btn.add_theme_color_override("font_outline_color", _BTN_OUTLINE)
	buy_btn.add_theme_constant_override("outline_size", 2)
	buy_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if can_afford:
		_apply_plate_button(buy_btn, "combat_attack_plate", Vector4(12.0, 8.0, 12.0, 8.0), 4.0)
		# Keep scrolling silky 60fps with ZERO shimmer: no per-row ShaderMaterial foil inside long scroll lists.
		UiMotion.attach_press_juice(buy_btn, 0.96, 1.0, true, UiThemeBuilder.motion_enabled(ui))
	else:
		_apply_plate_button(buy_btn, "combat_deck_steel", Vector4(12.0, 8.0, 12.0, 8.0), 4.0)
	buy_btn.pressed.connect(on_buy)
	row.add_child(buy_btn)

	return margin


static func _build_medallion_socket(emblem_tex: Texture2D, socket_px: float, emblem_px: float, bright: bool) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(socket_px, socket_px)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sock_tex := UiAaaAssets.plate_texture("slot_socket_frame")
	if sock_tex != null:
		var sock := TextureRect.new()
		sock.texture = sock_tex
		sock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sock.modulate = Color(1.0, 1.0, 1.0, 0.92 if bright else 0.56)
		sock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(sock)

	if emblem_tex != null:
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(center)
		var ic := TextureRect.new()
		ic.texture = emblem_tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(emblem_px, emblem_px)
		ic.modulate = Color.WHITE if bright else Color(0.68, 0.64, 0.62, 0.72)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(ic)

	return holder


static func _get_card_plaque_sb() -> StyleBoxTexture:
	if _card_plaque_sb != null:
		return _card_plaque_sb
	var card_sb := UiAaaAssets.plate_stylebox("title_sub_plaque", Color.WHITE, Vector4(28.0, 22.0, 28.0, 28.0))
	card_sb.expand_margin_left = 0.0
	card_sb.expand_margin_top = 0.0
	card_sb.expand_margin_right = 0.0
	card_sb.expand_margin_bottom = 0.0
	_card_plaque_sb = card_sb
	return _card_plaque_sb


static func _render_presets_tab(ui: Object, ui_id: int, body: VBoxContainer, is_port: bool, shop_cfg: Dictionary, person: Dictionary, max_tier: String, price_mult: float, cash: int, filter_slot: String, on_done: Callable, is_prerun: bool, play_cascade: bool = true) -> void:
	body.add_child(_build_section_heading(ui, "一键推荐出装套装", "按当前预算自动配齐", is_port))

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	body.add_child(box)

	var shared_card_sb := _get_card_plaque_sb()
	for pr: Dictionary in PRESETS:
		var pid := str(pr["id"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", shared_card_sb)
		box.add_child(card)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var stem := str(pr.get("emblem", "item_tool"))
		var em_tex := _load_item_tex(stem)
		row.add_child(_build_medallion_socket(em_tex, 74.0 if is_port else 58.0, 56.0 if is_port else 44.0, true))

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.add_theme_constant_override("separation", 4)
		row.add_child(col)

		col.add_child(ui.call("_label", str(pr["label"]), 23 if is_port else 19, _VELLUM_WARM, true))
		col.add_child(ui.call("_wrap", str(pr.get("subtitle", "")), _BRASS_ANTIQUE, 18 if is_port else 15))
		var picks_preview := _pick_preset_items(pid, max_tier, shop_cfg, cash, price_mult)
		if picks_preview.is_empty():
			col.add_child(ui.call("_wrap", "核心关键词：" + " / ".join(PackedStringArray(pr["keywords"]).slice(0, 4)), _VELLUM_MUTED, 18 if is_port else 14))
		else:
			var p_names := PackedStringArray()
			var p_total := 0
			for pe: Dictionary in picks_preview:
				var raw_nm := str(pe.get("name", ""))
				var short_nm := ""
				var depth := 0
				for ci in raw_nm.length():
					var ch := raw_nm[ci]
					if ch == "(" or ch == "（":
						depth += 1
					elif ch == ")" or ch == "）":
						depth = maxi(0, depth - 1)
					elif depth == 0:
						short_nm += ch
				short_nm = short_nm.replace("  ", " ").strip_edges()
				p_names.append(short_nm if not short_nm.is_empty() else raw_nm)
				p_total += maxi(1, roundi(float(maxi(1, int(pe.get("cost", 15)))) * price_mult))
			var items_lbl: Label = ui.call("_wrap", "、".join(p_names), _VELLUM_MUTED, 18 if is_port else 14)
			col.add_child(items_lbl)
			col.add_child(ui.call("_label", "整套预算 %s" % _fmt_money(p_total), 18 if is_port else 14, _BRASS_BRIGHT, true))

		var pbtn := _make_crimson_cta("一键购入", 72.0 if is_port else 52.0, 19 if is_port else 16, ui, false)
		pbtn.custom_minimum_size.x = 178.0 if is_port else 152.0
		pbtn.size_flags_horizontal = Control.SIZE_SHRINK_END
		pbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if is_prerun:
			pbtn.pressed.connect(Callable(UiArmoryShop, "_apply_prerun_preset_id").bind(ui_id, person, on_done, filter_slot, max_tier, pid))
		else:
			pbtn.pressed.connect(Callable(UiArmoryShop, "_apply_session_preset_id").bind(ui_id, shop_cfg, filter_slot, max_tier, price_mult, pid))
		row.add_child(pbtn)

	if play_cascade:
		UiMotion.cascade_children(box, 0.045, 0.24, 14.0, UiThemeBuilder.motion_enabled(ui), 6)


static func _render_liquidation_panel(ui: Object, ui_id: int, _session: StorySession, body: VBoxContainer, cr: int, cash: int, shop_cfg: Dictionary, filter_slot: String, is_port: bool) -> void:
	var budget := _credit_budget(cr)
	var max_assets := int(budget.get("assets", maxi(100, cr * 40)))
	var quick_amt := maxi(25, roundi(float(max_assets) * 0.15))
	var bond_amt := maxi(60, roundi(float(max_assets) * 0.30))

	body.add_child(_build_section_heading(ui, "信用评级变现与典当", "黑市银号即时兑付", is_port))

	var folio := PanelContainer.new()
	folio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiAaaAssets.plate_stylebox("title_sub_plaque", Color.WHITE, Vector4(28.0, 22.0, 28.0, 22.0))
	sb.expand_margin_left = 0.0
	sb.expand_margin_top = 0.0
	sb.expand_margin_right = 0.0
	sb.expand_margin_bottom = 0.0
	folio.add_theme_stylebox_override("panel", sb)
	body.add_child(folio)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 14)
	folio.add_child(col)

	# Header row with 3D gold wax seal
	var head := HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_constant_override("separation", 14)
	col.add_child(head)

	var seal_tex := UiAaaAssets.ornament("wax_seal_gold")
	if seal_tex != null:
		var seal := TextureRect.new()
		seal.texture = seal_tex
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal.custom_minimum_size = Vector2(76.0 if is_port else 60.0, 76.0 if is_port else 60.0)
		seal.pivot_offset = seal.custom_minimum_size * 0.5
		seal.rotation_degrees = -6.0
		seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(seal)
		UiMotion.slam_stamp(seal, 0.34, -6.0, 1.55, UiThemeBuilder.motion_enabled(ui))

	var head_col := VBoxContainer.new()
	head_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head_col.add_theme_constant_override("separation", 4)
	head.add_child(head_col)

	head_col.add_child(ui.call("_label", "阿卡姆典当行 · 信用支票簿", 24 if is_port else 20, _BRASS_BRIGHT, true))
	head_col.add_child(ui.call("_wrap", "抵押怀表、旧债券或动用信用额度，可即时兑付现钞用于军械采购与现场贿赂。", _VELLUM_MUTED, 18 if is_port else 15))

	col.add_child(UiAaaAssets.make_divider(18.0, Color(1.0, 1.0, 1.0, 0.65)))

	# 3-column antique ledger valuation row
	var stats := HBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_theme_constant_override("separation", 8)
	col.add_child(stats)
	stats.add_child(_build_ledger_stat(ui, "信用评级", str(cr), _BRASS_BRIGHT, is_port))
	stats.add_child(_build_ledger_stat(ui, "可动用资产", _fmt_money(max_assets), _VELLUM_WARM, is_port))
	stats.add_child(_build_ledger_stat(ui, "当前现钞", _fmt_money(cash), _INK_EMERALD.lightened(0.28), is_port))

	col.add_child(UiAaaAssets.make_divider(16.0, Color(1.0, 1.0, 1.0, 0.5)))

	# Playable quick pawn liquidation button (primary crimson lacquer)
	var quick_btn := _make_crimson_cta("变现 %s 现金" % _fmt_money(quick_amt), 82.0 if is_port else 56.0, 22 if is_port else 18, ui, false)
	quick_btn.tooltip_text = "抵押怀表与随身贵重品兑换现钞"
	quick_btn.pressed.connect(Callable(UiArmoryShop, "_on_liquidate_id").bind(ui_id, shop_cfg, filter_slot, quick_amt, "抵押贵重品"))
	col.add_child(quick_btn)

	# Playable bond/estate pledge option (gunmetal steel plate)
	if max_assets >= 200:
		var bond_btn := Button.new()
		bond_btn.text = "抵押债券 %s" % _fmt_money(bond_amt)
		bond_btn.tooltip_text = "动用大额信用债券兑换现钞"
		bond_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bond_btn.custom_minimum_size.y = 70.0 if is_port else 50.0
		var b_font := UiThemeBuilder.ui_font(ui, true)
		if b_font != null:
			bond_btn.add_theme_font_override("font", b_font)
		bond_btn.add_theme_font_size_override("font_size", 20 if is_port else 16)
		bond_btn.add_theme_color_override("font_color", _BTN_IVORY)
		bond_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		bond_btn.add_theme_color_override("font_pressed_color", _BRASS_BRIGHT)
		bond_btn.add_theme_color_override("font_outline_color", _BTN_OUTLINE)
		bond_btn.add_theme_constant_override("outline_size", 2)
		bond_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_apply_plate_button(bond_btn, "combat_deck_steel", Vector4(24.0, 10.0, 24.0, 10.0), 2.0)
		UiAaaAssets.apply_foil(bond_btn, {"foil_strength": 0.34, "idle_breath": 0.12})
		UiMotion.attach_press_juice(bond_btn, 0.96, 1.015, true, UiThemeBuilder.motion_enabled(ui))
		bond_btn.pressed.connect(Callable(UiArmoryShop, "_on_liquidate_id").bind(ui_id, shop_cfg, filter_slot, bond_amt, "抵押信用债券"))
		col.add_child(bond_btn)


static func _build_ledger_stat(ui: Object, label_txt: String, value_txt: String, val_color: Color, is_port: bool) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)

	var v := Label.new()
	v.text = value_txt
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_theme_font_size_override("font_size", 26 if is_port else 21)
	v.add_theme_color_override("font_color", val_color)
	var disp_font := UiThemeBuilder.ui_font(ui, true)
	if disp_font != null:
		v.add_theme_font_override("font", disp_font)
	box.add_child(v)

	var l := Label.new()
	l.text = label_txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 18 if is_port else 14)
	l.add_theme_color_override("font_color", _VELLUM_MUTED)
	var body_font := UiThemeBuilder.ui_font(ui, false)
	if body_font != null:
		l.add_theme_font_override("font", body_font)
	box.add_child(l)
	return box


static func _make_crimson_cta(text: String, height_px: float, font_px: int, ui: Object, use_ribbon: bool = false) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = height_px
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var disp_font := UiThemeBuilder.ui_font(ui, true)
	if disp_font != null:
		btn.add_theme_font_override("font", disp_font)
	btn.add_theme_font_size_override("font_size", font_px)
	btn.add_theme_color_override("font_color", _BTN_IVORY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", _BRASS_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color("#938980"))
	btn.add_theme_color_override("font_outline_color", _BTN_OUTLINE)
	btn.add_theme_constant_override("outline_size", 2)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var plate_key := "title_cta_ribbon" if use_ribbon else "combat_attack_plate"
	var ov := Vector4(24.0, 10.0, 24.0, 10.0) if use_ribbon else Vector4(24.0, 10.0, 24.0, 10.0)
	_apply_plate_button(btn, plate_key, ov, 2.0)
	UiAaaAssets.apply_foil(btn, {"foil_strength": 0.46, "idle_breath": 0.16})
	UiMotion.attach_press_juice(btn, 0.96, 1.015, true, UiThemeBuilder.motion_enabled(ui))
	return btn


static func _apply_plate_button(btn: Button, key: String, content_override: Vector4, exp_px: float) -> void:
	var cache_key := "%s|%.1f,%.1f,%.1f,%.1f|%.1f" % [key, content_override.x, content_override.y, content_override.z, content_override.w, exp_px]
	var cached: Dictionary = _plate_btn_styles_cache.get(cache_key, {}) if _plate_btn_styles_cache.get(cache_key) is Dictionary else {}
	if cached.is_empty():
		var states := UiAaaAssets.plate_button_states(key, content_override)
		for st_name: String in ["normal", "hover", "pressed", "disabled"]:
			var sb: StyleBoxTexture = states.get(st_name) as StyleBoxTexture
			if sb != null:
				sb.expand_margin_left = exp_px
				sb.expand_margin_top = exp_px
				sb.expand_margin_right = exp_px
				sb.expand_margin_bottom = exp_px
				cached[st_name] = sb
		var focus_sb := UiAaaAssets.plate_stylebox(key, Color(1.12, 1.08, 0.96, 1.0), content_override)
		focus_sb.expand_margin_left = exp_px
		focus_sb.expand_margin_top = exp_px
		focus_sb.expand_margin_right = exp_px
		focus_sb.expand_margin_bottom = exp_px
		cached["focus"] = focus_sb
		_plate_btn_styles_cache[cache_key] = cached
	for st_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		if cached.has(st_name):
			btn.add_theme_stylebox_override(st_name, cached[st_name])


static func _append_safe_bottom_pad(body: VBoxContainer) -> void:
	var insets := UiThemeBuilder.safe_insets(body, 40.0, 24.0)
	var pad := Control.new()
	pad.custom_minimum_size.y = maxf(40.0, float(insets.get("bottom", 40.0)))
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(pad)


# ===== Forged 3D Metallic Medallion Mapping (Lantern check strictly BEFORE Explosive!) =====

static func _load_item_tex(stem: String) -> Texture2D:
	if _item_tex_cache.has(stem):
		return _item_tex_cache[stem] as Texture2D
	var path := "res://art/ui_items/%s.png" % stem
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_item_tex_cache[stem] = tex
	return tex


static func _get_catalog_script() -> GDScript:
	if _catalog_script == null:
		_catalog_script = load("res://scripts/item_catalog.gd") as GDScript
	return _catalog_script


static func _item_medallion_texture(entry: Dictionary) -> Texture2D:
	var nm := str(entry.get("name", ""))
	var slot := str(entry.get("slot", ""))
	var sk := str(entry.get("skill", ""))
	var tag := str(entry.get("scene_tag", ""))
	var stem := "item_tool"
	if tag == "light" or nm.contains("灯") or nm.contains("手电") or nm.contains("照明") or nm.contains("火把") or nm.contains("提灯"):
		stem = "item_lantern"
	elif nm.contains("霰弹") or nm.contains("猎枪"):
		stem = "item_shotgun"
	elif nm.contains("步枪") or nm.contains("卡宾") or nm.contains("狙"):
		stem = "item_rifle"
	elif sk == "firearms" or nm.contains("枪") or nm.contains("左轮"):
		stem = "item_revolver"
	elif nm.contains("雷") or nm.contains("炸") or nm.contains("爆") or tag == "explosives" or tag == "flare" or nm.contains("信号"):
		stem = "item_explosive"
	elif nm.contains("刀") or nm.contains("剑") or nm.contains("匕") or nm.contains("斧") or nm.contains("刺"):
		stem = "item_blade"
	elif slot == "weapon":
		stem = "item_blunt"
	elif slot == "armor" or int(entry.get("guard", 0)) > 0:
		stem = "item_armor"
	elif slot == "medical" or int(entry.get("heal", 0)) > 0 or nm.contains("急救") or nm.contains("药"):
		stem = "item_medical"
	elif tag in ["radio", "emf", "thermal"] or nm.contains("电台") or nm.contains("无线") or nm.contains("探测"):
		stem = "item_radio"
	elif tag == "occult_ward" or nm.contains("护符") or nm.contains("旧印") or nm.contains("书") or nm.contains("卷"):
		stem = "item_occult"
	var cached_tex := _load_item_tex(stem)
	if cached_tex != null:
		return cached_tex
	return UiThemeBuilder.item_emblem_texture(entry)


# ===== Freed-Lambda-Safe Static Signal Trampolines =====

static func _resolve_ui(ui_id: int) -> Object:
	var obj := instance_from_id(ui_id)
	if obj == null or not is_instance_valid(obj):
		return null
	return obj


static func _on_toggle_affordable_session(ui_id: int, shop_cfg: Dictionary, filter_slot: String) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_affordable_only = not _affordable_only
	show(ui, shop_cfg, filter_slot)


static func _on_toggle_affordable_prerun(ui_id: int, person: Dictionary, on_done: Callable, filter_slot: String) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_affordable_only = not _affordable_only
	show_prerun(ui, person, on_done, filter_slot)


static func _on_switch_tab_session(ui_id: int, shop_cfg: Dictionary, tid: String) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_expanded_limit = 24
	show(ui, shop_cfg, tid, "", true)


static func _on_switch_tab_prerun(ui_id: int, person: Dictionary, on_done: Callable, tid: String) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_expanded_limit = 24
	show_prerun(ui, person, on_done, tid, "", true)


static func _on_expand_more_session(ui_id: int, shop_cfg: Dictionary, filter_slot: String) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_expanded_limit = mini(188, _expanded_limit + 24)
	show(ui, shop_cfg, filter_slot, "已展开至前 %d 件装备。" % _expanded_limit, true)


static func _on_expand_more_prerun(ui_id: int, person: Dictionary, on_done: Callable, filter_slot: String) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_expanded_limit = mini(188, _expanded_limit + 24)
	show_prerun(ui, person, on_done, filter_slot, "已展开至前 %d 件装备。" % _expanded_limit, true)


static func _on_liquidate_id(ui_id: int, shop_cfg: Dictionary, filter_slot: String, convert_amt: int, reason_label: String) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	var session: StorySession = ui.get("_session") as StorySession
	if session == null:
		return
	var cr := _investigator_credit_rating(session)
	var cur_cash := _session_cash(session, _credit_budget(cr))
	var next_cash := cur_cash + convert_amt
	if session.get("wallet_cash") != null:
		session.set("wallet_cash", next_cash)
	elif session.investigator.get("cash") is Dictionary:
		var cd := (session.investigator["cash"] as Dictionary).duplicate(true)
		cd["cash"] = next_cash
		session.investigator["cash"] = cd
	else:
		session.investigator["cash"] = next_cash
	_play_sfx(ui, "coin_bribe")
	if ui.has_method("_save"):
		ui.call("_save")
	show(ui, shop_cfg, filter_slot, "已%s并变现 $%d（当前现钞 $%d）。" % [reason_label, convert_amt, next_cash], true)


static func _on_buy_in_session_id(ui_id: int, shop_cfg: Dictionary, filter_slot: String, item_name: String, price_mult: float) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_on_buy_in_session(ui, shop_cfg, filter_slot, item_name, price_mult)


static func _on_buy_prerun_id(ui_id: int, person: Dictionary, on_done: Callable, filter_slot: String, entry: Dictionary, cost: int) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_on_buy_prerun(ui, person, on_done, filter_slot, entry, cost)


static func _apply_session_preset_id(ui_id: int, shop_cfg: Dictionary, filter_slot: String, max_tier: String, price_mult: float, preset_id: String) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_apply_session_preset(ui, shop_cfg, filter_slot, max_tier, price_mult, preset_id)


static func _apply_prerun_preset_id(ui_id: int, person: Dictionary, on_done: Callable, filter_slot: String, max_tier: String, preset_id: String) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_apply_prerun_preset(ui, person, on_done, filter_slot, max_tier, preset_id)


static func _finish_prerun_id(ui_id: int, person: Dictionary, on_done: Callable) -> void:
	var ui := _resolve_ui(ui_id)
	if ui == null:
		return
	_finish_prerun(ui, person, on_done)


# ===== Catalog, Filtering, Presets & Transaction Logic =====

static func _catalog_base_slot(subcat: String) -> String:
	if subcat in ["firearm", "melee"]:
		return "weapon"
	if subcat in ["preset", "liquidate"]:
		return ""
	return subcat


static func _filter_by_subcat(items: Array[Dictionary], subcat: String) -> Array[Dictionary]:
	if subcat == "" or subcat == "armor" or subcat == "tool":
		return items
	var out: Array[Dictionary] = []
	for d: Dictionary in items:
		var nm := str(d.get("name", ""))
		var sk := str(d.get("skill", ""))
		var is_gun := sk == "firearms" or nm.contains("枪") or nm.contains("左轮") or nm.contains("霰弹") or nm.contains("步枪")
		if subcat == "firearm" and is_gun:
			out.append(d)
		elif subcat == "melee" and not is_gun:
			out.append(d)
	return out


static func _sort_and_filter_items(items: Array[Dictionary], cash: int, price_mult: float, affordable_only: bool) -> Array[Dictionary]:
	var scored: Array[Dictionary] = []
	for entry: Dictionary in items:
		var cost := maxi(1, roundi(float(maxi(1, int(entry.get("cost", 15)))) * price_mult))
		if affordable_only and cost > cash:
			continue
		var slot := str(entry.get("slot", "tool"))
		var nm := str(entry.get("name", ""))
		var score := 0
		if cost <= 6 or nm.contains("投石") or nm.contains("石块"):
			score -= 100
		if slot == "weapon" and (nm.contains("枪") or nm.contains("左轮") or nm.contains("霰弹") or nm.contains("步枪") or nm.contains("刀") or nm.contains("剑")):
			score += 45
		elif slot == "armor" or int(entry.get("guard", 0)) > 0:
			score += 42
		elif slot == "medical" or int(entry.get("heal", 0)) > 0:
			score += 40
		if not str(entry.get("scene_tag", "")).strip_edges().is_empty():
			score += 36
		if bool(entry.get("impale", false)):
			score += 8
		if cost <= cash:
			score += 18
		scored.append({"entry": entry, "score": score, "cost": cost})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(a["score"])
		var sb := int(b["score"])
		if sa != sb:
			return sa > sb
		return int(a["cost"]) < int(b["cost"])
	)
	var out: Array[Dictionary] = []
	for s: Dictionary in scored:
		out.append(s["entry"])
	return out


static func _pick_preset_items(preset_id: String, max_tier: String, shop_cfg: Dictionary, cash: int, price_mult: float) -> Array[Dictionary]:
	var preset: Dictionary = {}
	for pr: Dictionary in PRESETS:
		if str(pr["id"]) == preset_id:
			preset = pr
			break
	if preset.is_empty():
		return []
	var keywords: Array = preset.get("keywords", [])
	var pool := _sort_and_filter_items(_load_catalog_items("", max_tier, shop_cfg), cash, price_mult, true)
	var picked: Array[Dictionary] = []
	var used_names := {}
	var spent := 0
	for kw_var: Variant in keywords:
		if picked.size() >= 3:
			break
		var kw := str(kw_var)
		for entry: Dictionary in pool:
			var nm := str(entry.get("name", ""))
			if used_names.has(nm) or not nm.contains(kw):
				continue
			var c := maxi(1, roundi(float(maxi(1, int(entry.get("cost", 15)))) * price_mult))
			if spent + c <= cash:
				spent += c
				used_names[nm] = true
				picked.append(entry)
				break
	return picked


static func _apply_session_preset(ui: Object, shop_cfg: Dictionary, filter_slot: String, max_tier: String, price_mult: float, preset_id: String) -> void:
	var session: StorySession = ui.get("_session") as StorySession
	if session == null or not session.has_method("buy_item"):
		return
	var cr := _investigator_credit_rating(session)
	var cash := _session_cash(session, _credit_budget(cr))
	var picks := _pick_preset_items(preset_id, max_tier, shop_cfg, cash, price_mult)
	if picks.is_empty():
		show(ui, shop_cfg, filter_slot, "当前预算暂不足以一键配齐该预设，请尝试切换「仅看买得起」单件购入或前往「变现」。", false)
		return
	var bought := PackedStringArray()
	for entry: Dictionary in picks:
		var nm := str(entry.get("name", ""))
		var res_var: Variant = session.call("buy_item", nm, 1, price_mult)
		if res_var is Dictionary and bool((res_var as Dictionary).get("ok", false)):
			bought.append(nm)
	if not bought.is_empty():
		_play_sfx(ui, "coin_bribe")
		if ui.has_method("_save"):
			ui.call("_save")
		show(ui, shop_cfg, filter_slot, "已按预设一键配装：%s" % "、".join(bought), true)
	else:
		show(ui, shop_cfg, filter_slot, "预设内装备暂无法购入（可能已拥有或预算不足）。", false)


static func _apply_prerun_preset(ui: Object, person: Dictionary, on_done: Callable, filter_slot: String, max_tier: String, preset_id: String) -> void:
	var cr := _person_credit_rating(person)
	var budget := _credit_budget(cr)
	var cash := _person_cash(person, budget)
	var picks := _pick_preset_items(preset_id, max_tier, {}, cash, 1.0)
	if picks.is_empty():
		show_prerun(ui, person, on_done, filter_slot, "当前预算暂不足以一键配齐该预设。", false)
		return
	var inv: Array = person.get("inventory", []) if person.get("inventory") is Array else []
	var bought := PackedStringArray()
	var spent := 0
	for entry: Dictionary in picks:
		var cost := maxi(1, int(entry.get("cost", 15)))
		if spent + cost <= cash:
			spent += cost
			var ni := entry.duplicate(true)
			ni["qty"] = 1
			inv.append(ni)
			bought.append(str(entry.get("name", "")))
	var next_cash := cash - spent
	if person.get("cash") is Dictionary:
		var cd := (person["cash"] as Dictionary).duplicate(true)
		cd["cash"] = next_cash
		person["cash"] = cd
	else:
		person["cash"] = next_cash
	person["inventory"] = inv
	_play_sfx(ui, "coin_bribe")
	show_prerun(ui, person, on_done, filter_slot, "已按预设配置：%s（余款 $%d）" % ["、".join(bought), next_cash], true)


static func _on_buy_in_session(ui: Object, shop_cfg: Dictionary, filter_slot: String, item_name: String, price_mult: float) -> void:
	var session: StorySession = ui.get("_session") as StorySession
	if session == null:
		return
	if session.has_method("buy_item"):
		var res_var: Variant = session.call("buy_item", item_name, 1, price_mult)
		if res_var is Dictionary:
			var res := res_var as Dictionary
			if bool(res.get("ok", false)):
				_play_sfx(ui, "coin_bribe")
				if DisplayServer.get_name() != "headless" and ResourceLoader.exists("res://scripts/item_fx_router.gd"):
					var r := load("res://scripts/item_fx_router.gd")
					if r != null and r.has_method("play_item_equip"):
						r.call("play_item_equip", item_name, ui.get("_fx"), ui.get("_audio"))
				if ui.has_method("_save"):
					ui.call("_save")
				if ui.has_method("_show_scene"):
					var sv: Variant = ui.get("_scene_view")
					if is_instance_valid(sv) and sv.has_method("refresh"):
						sv.call("refresh", false)
				var rem := int(res.get("remaining_cash", 0))
				show(ui, shop_cfg, filter_slot, "已购入「%s」，收入个人行囊（余款 $%d）。" % [item_name, rem], true)
				return
			show(ui, shop_cfg, filter_slot, str(res.get("error", "无法购买该装备。")), false)
			return
	show(ui, shop_cfg, filter_slot, "当前存档模式暂不支持现金商店。", false)


static func _on_buy_prerun(ui: Object, person: Dictionary, on_done: Callable, filter_slot: String, entry: Dictionary, cost: int) -> void:
	var cr := _person_credit_rating(person)
	var budget := _credit_budget(cr)
	var cash := _person_cash(person, budget)
	if cash < cost:
		show_prerun(ui, person, on_done, filter_slot, "预算不足，无法购入「%s」。" % str(entry.get("name", "")), false)
		return
	var next_cash := cash - cost
	if person.get("cash") is Dictionary:
		var cd := (person["cash"] as Dictionary).duplicate(true)
		cd["cash"] = next_cash
		person["cash"] = cd
	else:
		person["cash"] = next_cash
	var inv: Array = person.get("inventory", []) if person.get("inventory") is Array else []
	var new_item := entry.duplicate(true)
	new_item["qty"] = 1
	inv.append(new_item)
	person["inventory"] = inv
	_play_sfx(ui, "coin_bribe")
	show_prerun(ui, person, on_done, filter_slot, "已配置「%s」（剩余预算 $%d）。" % [str(entry.get("name", "")), next_cash], true)


static func _finish_prerun(ui: Object, person: Dictionary, on_done: Callable) -> void:
	if ui != null and ui.has_method("_close_modal"):
		ui.call("_close_modal", false)
	if on_done.is_valid():
		on_done.call(person)


static func _load_catalog_items(filter_slot: String, max_tier: String, shop_cfg: Dictionary) -> Array[Dictionary]:
	var raw_items: Variant = shop_cfg.get("items", [])
	var has_custom_filter := raw_items is Array and not (raw_items as Array).is_empty()
	var cache_key := "%s|%s" % [filter_slot, max_tier]
	if (not has_custom_filter) and _raw_catalog_cache.has(cache_key):
		return _raw_catalog_cache[cache_key] as Array[Dictionary]

	var out: Array[Dictionary] = []
	var allow_names: Array[String] = []
	var cost_overrides: Dictionary = {}
	if raw_items is Array:
		for raw_it: Variant in raw_items:
			if raw_it is String:
				var nm := str(raw_it).strip_edges()
				if not nm.is_empty():
					allow_names.append(nm)
			elif raw_it is Dictionary:
				var d := raw_it as Dictionary
				var nm := str(d.get("name", "")).strip_edges()
				if not nm.is_empty():
					allow_names.append(nm)
					if d.has("cost"):
						cost_overrides[nm] = int(d["cost"])
	var catalog_script := _get_catalog_script()
	if catalog_script != null and catalog_script.has_method("shop_catalog"):
		var raw: Variant = catalog_script.call("shop_catalog", filter_slot, max_tier)
		if raw is Array:
			for it: Variant in raw:
				if it is Dictionary:
					var d := it as Dictionary
					var nm := str(d.get("name", ""))
					if allow_names.is_empty() or allow_names.has(nm):
						if cost_overrides.has(nm):
							var d_copy := d.duplicate(true)
							d_copy["cost"] = cost_overrides[nm]
							out.append(d_copy)
						else:
							out.append(d)
			if not has_custom_filter:
				_raw_catalog_cache[cache_key] = out
			return out
	if catalog_script != null:
		if filter_slot == "" or filter_slot == "weapon":
			var weapons: Variant = catalog_script.get("WEAPONS")
			if weapons is Dictionary:
				for k: Variant in (weapons as Dictionary):
					var w: Variant = (weapons as Dictionary)[k]
					if w is Dictionary:
						var wd := (w as Dictionary).duplicate(true)
						wd["name"] = str(k)
						wd["slot"] = "weapon"
						if not wd.has("cost"):
							wd["cost"] = 35
						if allow_names.is_empty() or allow_names.has(str(k)):
							out.append(wd)
		if filter_slot == "" or filter_slot == "armor":
			var armors: Variant = catalog_script.get("ARMOR")
			if armors is Dictionary:
				for k: Variant in (armors as Dictionary):
					var a: Variant = (armors as Dictionary)[k]
					if a is Dictionary:
						var ad := (a as Dictionary).duplicate(true)
						ad["name"] = str(k)
						ad["slot"] = "armor"
						if not ad.has("cost"):
							ad["cost"] = 40
						if allow_names.is_empty() or allow_names.has(str(k)):
							out.append(ad)
		if filter_slot == "" or filter_slot == "tool" or filter_slot == "medical":
			var tools: Variant = catalog_script.get("TOOLS")
			if tools is Dictionary:
				for k: Variant in (tools as Dictionary):
					var t: Variant = (tools as Dictionary)[k]
					if t is Dictionary:
						var td := (t as Dictionary).duplicate(true)
						td["name"] = str(k)
						var s := str(td.get("slot", "tool"))
						if filter_slot == "" or s == filter_slot:
							if not td.has("cost"):
								td["cost"] = 20
							if allow_names.is_empty() or allow_names.has(str(k)):
								out.append(td)
	return out


static func _credit_budget(cr: int) -> Dictionary:
	var catalog_script := _get_catalog_script()
	if catalog_script != null and catalog_script.has_method("credit_to_budget"):
		var raw: Variant = catalog_script.call("credit_to_budget", cr)
		if raw is Dictionary:
			return raw
	var cash := maxi(25, cr * 10)
	return {
		"level_name": "宽裕" if cr >= 50 else ("小康" if cr >= 25 else "拮据"),
		"cash": cash,
		"spending": maxi(10, cr * 2),
		"assets": cash * 5,
		"max_shop_tier": "black_market" if cr >= 40 else ("restricted" if cr >= 20 else "basic"),
	}


static func _investigator_credit_rating(session: StorySession) -> int:
	if session == null:
		return 30
	if session.has_method("skill_value"):
		var v := int(session.call("skill_value", "credit_rating"))
		if v > 0:
			return v
	return _person_credit_rating(session.investigator)


static func _person_credit_rating(person: Dictionary) -> int:
	if person.has("credit_rating"):
		return int(person["credit_rating"])
	for bag_key: String in ["skills_ext", "ext_skills", "skills"]:
		var bag: Variant = person.get(bag_key)
		if bag is Dictionary and (bag as Dictionary).has("credit_rating"):
			return int((bag as Dictionary)["credit_rating"])
	return 30


static func _session_cash(session: StorySession, budget: Dictionary) -> int:
	if session != null and session.get("wallet_cash") != null:
		return int(session.get("wallet_cash"))
	return _person_cash(session.investigator if session != null else {}, budget)


static func _person_cash(person: Dictionary, budget: Dictionary) -> int:
	var raw: Variant = person.get("cash")
	if raw is int or raw is float:
		return int(raw)
	if raw is Dictionary and (raw as Dictionary).has("cash"):
		var cv: Variant = (raw as Dictionary)["cash"]
		if cv is int or cv is float:
			return int(cv)
		var digits := str(cv).replace("$", "").replace(",", "").strip_edges()
		if digits.is_valid_int():
			return digits.to_int()
	return int(budget.get("cash", 200))


static func _play_sfx(ui: Object, sfx_id: String) -> void:
	if ui == null or DisplayServer.get_name() == "headless":
		return
	var audio: Variant = ui.get("_audio")
	if audio is Object and (audio as Object).has_method("sfx"):
		(audio as Object).call("sfx", sfx_id)
	else:
		UiThemeBuilder.play_ui_sfx(ui, "ui_click")
