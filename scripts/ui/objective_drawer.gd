class_name UiObjectiveDrawer
extends RefCounted
## Leather-Bound 4-Tab Investigator's Case Notebook (modal_folio_frame + tab_ribbon_active + forged medallions).
## Tabs: 破案目标 | 撤离路线 | 推理板 | 案发舆图 · UV 证物透视 CTA · Ink-check markers · 3D Wax-Seal Evac Readiness.

const METHOD_LABELS := {
	"helicopter": "直升机撤离",
	"boat": "船只突围",
	"tunnel": "密道撤离",
	"ritual": "秘仪破局",
	"vehicle": "载具突围",
	"climb": "索降撤离",
	"land": "陆路撤离",
}


class _InkCheckMark extends Control:
	var done: bool = false
	var optional: bool = false

	func _init(is_done: bool = false, is_optional: bool = false) -> void:
		done = is_done
		optional = is_optional
		custom_minimum_size = Vector2(36.0, 36.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		if done:
			# Engraved emerald wax-ink seal with antique-brass bevel + crisp check stroke
			draw_circle(c + Vector2(0.0, 1.5), r + 1.5, Color(0.02, 0.015, 0.03, 0.55))
			draw_circle(c, r, Color(0.24, 0.56, 0.45, 0.96))
			draw_arc(c, r, 0.0, TAU, 28, UiThemeBuilder.BRASS_BRIGHT, 2.0, true)
			draw_arc(c, r - 3.0, 0.0, TAU, 24, Color(0.08, 0.24, 0.19, 0.55), 1.0, true)
			var p1 := c + Vector2(-r * 0.44, r * 0.02)
			var p2 := c + Vector2(-r * 0.10, r * 0.36)
			var p3 := c + Vector2(r * 0.48, -r * 0.34)
			draw_line(p1, p2, Color(0.96, 0.93, 0.84, 1.0), 3.0, true)
			draw_line(p2, p3, Color(0.96, 0.93, 0.84, 1.0), 3.0, true)
		elif optional:
			# Hollow patina diamond for optional clues/objectives
			var pts := PackedVector2Array([
				c + Vector2(0.0, -r * 0.88),
				c + Vector2(r * 0.88, 0.0),
				c + Vector2(0.0, r * 0.88),
				c + Vector2(-r * 0.88, 0.0),
				c + Vector2(0.0, -r * 0.88),
			])
			draw_colored_polygon(PackedVector2Array([pts[0], pts[1], pts[2], pts[3]]), Color(0.11, 0.095, 0.145, 0.85))
			draw_polyline(pts, Color(0.61, 0.58, 0.54, 0.72), 1.8, true)
			draw_circle(c, 2.6, Color(0.78, 0.65, 0.40, 0.55))
		else:
			# Recessed obsidian well + antique-brass compass ring waiting to be inked
			draw_circle(c, r, Color(0.075, 0.065, 0.10, 0.92))
			draw_arc(c, r, 0.0, TAU, 28, UiThemeBuilder.BRASS, 2.0, true)
			draw_arc(c, r - 4.0, 0.0, TAU, 24, Color(0.43, 0.35, 0.21, 0.50), 1.0, true)
			draw_circle(c, 3.2, Color(0.78, 0.65, 0.40, 0.85))


const META_OBJ_TAG := &"_objective_modal_tag"
const META_OBJ_BODY := &"_objective_modal_body"
const META_OBJ_SCROLL := &"_objective_modal_scroll"
const META_OBJ_FADE := &"_objective_fade_node"

static var _scroll_fade_tex: Texture2D = null
static var _scrollbar_styles_cache: Dictionary = {}
static var _tab_idle_styles_cache: Dictionary = {}
static var _tab_active_styles_cache: Dictionary = {}
static var _obj_row_styles_cache: Dictionary = {}
static var _uv_btn_styles_cache: Dictionary = {}
static var _evac_card_sb_cache: Dictionary = {}


static func clear_caches() -> void:
	_scroll_fade_tex = null
	_scrollbar_styles_cache.clear()
	_tab_idle_styles_cache.clear()
	_tab_active_styles_cache.clear()
	_obj_row_styles_cache.clear()
	_uv_btn_styles_cache.clear()
	_evac_card_sb_cache.clear()


static func _acquire_body(ui: Object, title: String, subtitle: String) -> Dictionary:
	var existing_modal: Variant = ui.get("_modal")
	if is_instance_valid(existing_modal) and existing_modal is Node:
		var m := existing_modal as Node
		if bool(m.get_meta(META_OBJ_TAG, false)):
			var prev_body: Variant = m.get_meta(META_OBJ_BODY, null)
			var prev_scroll: Variant = m.get_meta(META_OBJ_SCROLL, null)
			if is_instance_valid(prev_body) and prev_body is VBoxContainer:
				var pb := prev_body as VBoxContainer
				var sc := prev_scroll as ScrollContainer if is_instance_valid(prev_scroll) else null
				for ch: Node in pb.get_children():
					UiMotion.kill_motion(ch)
					pb.remove_child(ch)
					ch.queue_free()
				return {"body": pb, "scroll": sc, "reused": true}

	var body: VBoxContainer = ui.call("_open_modal", title, subtitle)
	var sc_new := body.get_parent() as ScrollContainer if body != null else null
	var modal_now: Variant = ui.get("_modal")
	if is_instance_valid(modal_now) and modal_now is Node:
		var mn := modal_now as Node
		mn.set_meta(META_OBJ_TAG, true)
		mn.set_meta(META_OBJ_BODY, body)
		if sc_new != null:
			mn.set_meta(META_OBJ_SCROLL, sc_new)
	return {"body": body, "scroll": sc_new, "reused": false}


static func show(ui: Object, active_tab: String = "objectives") -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var session: StorySession = ui.get("_session") as StorySession
	if session == null:
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var story: Dictionary = session.story if session.story is Dictionary else {}
	var case_title := str(story.get("title", "当前调查"))
	var acq := _acquire_body(ui, "调查手记", case_title)
	var body: VBoxContainer = acq["body"] as VBoxContainer
	if body == null:
		return
	var reused: bool = bool(acq["reused"])
	var sc_ref: ScrollContainer = acq["scroll"] as ScrollContainer

	var shell := _find_modal_shell(body)
	var safe := UiThemeBuilder.safe_insets(shell if shell != null else body, float(UiThemeBuilder.SAFE_BOTTOM_MIN), 24.0)
	var is_narrow := _is_narrow_viewport(shell if shell != null else body)
	if not reused:
		_upgrade_modal_folio(body, shell, safe, is_port, is_narrow, case_title)

	body.add_theme_constant_override("separation", 12 if is_port else 10)

	var deds: Array = session.call("story_deductions") if session.has_method("story_deductions") else (story.get("deductions", []) if story.get("deductions") is Array else [])
	var docs: Array = story.get("evidence_docs", []) if story.get("evidence_docs") is Array else []
	var objectives := _resolve_objectives(session)
	var done_cnt := 0
	for o: Dictionary in objectives:
		if bool(o.get("done", false)):
			done_cnt += 1
	var evacs := _resolve_evacuations(session)
	var unlocked_cnt := 0
	for ev_it: Dictionary in evacs:
		if bool(ev_it.get("unlocked", false)):
			unlocked_cnt += 1

	# 1. Leather-bound 4-Tab Bookmark Ribbon Bar (破案目标 | 撤离路线 | 推理板 | 案发舆图)
	var tab_row := _build_tab_bar(ui, active_tab, is_port, is_narrow, unlocked_cnt, deds.size())
	body.add_child(tab_row)

	# 2. Compact Archival Ledger Summary Strip (UiProbArc completion gauge + weathered classified stamp)
	var status_strip := _build_ledger_status_strip(ui, done_cnt, objectives.size(), unlocked_cnt, evacs.size(), session.clues.size(), is_port)
	body.add_child(status_strip)

	# 3. Prominent UV 证物透视 Archive CTA (only when case includes UV documents)
	if not docs.is_empty():
		body.add_child(_build_uv_cta(ui, docs.size(), is_port))

	# 4. Tab Content Ledger
	var content_box := VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 10 if is_port else 8)
	body.add_child(content_box)

	if active_tab == "evac":
		_build_evac_header(ui, content_box, evacs.size(), unlocked_cnt, is_port)
		if evacs.is_empty():
			content_box.add_child(ui.call("_wrap", "本委托未配置独立紧急撤离预案，请循剧情节点推进结局。", UiThemeBuilder.MUTED, 20))
		else:
			var btn_h := 80.0 if is_port else 52.0
			for ev: Dictionary in evacs:
				_render_evac_card(ui, session, content_box, ev, btn_h, is_port)
	else:
		_build_objectives_header(ui, content_box, done_cnt, objectives.size(), is_port)
		if objectives.is_empty():
			var cur_obj := str(session.current().get("objective", "")).strip_edges()
			content_box.add_child(ui.call("_wrap", cur_obj if not cur_obj.is_empty() else "收集关键线索并推进现场调查，查明真相或平安撤离。", UiThemeBuilder.PARCHMENT, 21))
		else:
			var obj_list := VBoxContainer.new()
			obj_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			obj_list.add_theme_constant_override("separation", 0)
			content_box.add_child(obj_list)
			for idx in objectives.size():
				_render_objective_card(ui, obj_list, objectives[idx], is_port, idx)
			if (not reused) and objectives.size() <= 12:
				UiMotion.cascade_children(obj_list, 0.036, 0.20, 12.0)

		content_box.add_child(UiAaaAssets.make_divider(18.0))
		content_box.add_child(_build_evac_summary_band(ui, evacs.size(), unlocked_cnt, is_port))

	# 5. Compact inline carried tool tags footer
	var carried_tags := _collect_carried_tool_tags(session)
	if not carried_tags.is_empty():
		body.add_child(UiAaaAssets.make_divider(18.0))
		var tag_row := HBoxContainer.new()
		tag_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag_row.add_theme_constant_override("separation", 10)
		var bag_tex := UiAaaAssets.medallion("nav_bag")
		if bag_tex != null:
			var bag_ic := TextureRect.new()
			bag_ic.texture = bag_tex
			bag_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bag_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bag_ic.custom_minimum_size = Vector2(28.0, 28.0)
			bag_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bag_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag_row.add_child(bag_ic)
		var tags_cn := PackedStringArray()
		for tag: String in carried_tags:
			tags_cn.append(str(UiArmoryShop.SCENE_TAG_LABELS.get(tag, tag)))
		var tag_lbl: Label = ui.call("_wrap", "随身专场标签：" + " · ".join(tags_cn), UiThemeBuilder.ABYSS_TEAL, 18)
		tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag_row.add_child(tag_lbl)
		body.add_child(tag_row)

	# Generous safe-area scroll tail (zero bottom clipping on 1080×1920 & 1080×2400)
	var tail_pad := Control.new()
	tail_pad.custom_minimum_size.y = maxf(40.0, float(safe.get("bottom", 40.0)))
	tail_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(tail_pad)

	if active_tab == "evac" and (not reused) and evacs.size() <= 12:
		UiMotion.cascade_children(content_box, 0.040, 0.22, 12.0)

	if sc_ref != null and is_instance_valid(sc_ref):
		sc_ref.scroll_vertical = 0
		_sync_fade_visibility.bind(sc_ref.get_instance_id()).call_deferred()


static func _find_modal_shell(body: Control) -> PanelContainer:
	var cur: Node = body
	for _i in 6:
		if cur == null:
			return null
		cur = cur.get_parent()
		if cur is PanelContainer:
			return cur as PanelContainer
	return null


static func _is_narrow_viewport(ctrl: Control) -> bool:
	if ctrl == null or not is_instance_valid(ctrl):
		return false
	var vp := ctrl.get_viewport_rect().size
	return vp.x > 0.0 and vp.x <= 580.0


static func _sync_fade_visibility(scroll_id: int) -> void:
	var obj := instance_from_id(scroll_id)
	if not is_instance_valid(obj) or not (obj is ScrollContainer):
		return
	var sc := obj as ScrollContainer
	var fade_var: Variant = sc.get_meta(META_OBJ_FADE, null)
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


static func _get_scroll_fade_texture() -> Texture2D:
	if _scroll_fade_tex != null:
		return _scroll_fade_tex
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(0.051, 0.047, 0.071, 0.0),
		Color(0.051, 0.047, 0.071, 0.52),
		Color(0.051, 0.047, 0.071, 0.94),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 4
	tex.height = 40
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	_scroll_fade_tex = tex
	return tex


static func _style_brass_scrollbar(scroll: ScrollContainer) -> void:
	if scroll == null or not is_instance_valid(scroll):
		return
	var vbar := scroll.get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size.x = 4.0
	if _scrollbar_styles_cache.is_empty():
		var track := StyleBoxFlat.new()
		track.bg_color = Color.TRANSPARENT
		track.content_margin_left = 0.0
		track.content_margin_right = 0.0
		var grab := StyleBoxFlat.new()
		grab.bg_color = Color(0.784, 0.647, 0.400, 0.42)
		grab.set_corner_radius_all(2)
		var grab_h := StyleBoxFlat.new()
		grab_h.bg_color = Color(0.886, 0.776, 0.549, 0.68)
		grab_h.set_corner_radius_all(2)
		_scrollbar_styles_cache["track"] = track
		_scrollbar_styles_cache["grab"] = grab
		_scrollbar_styles_cache["grab_h"] = grab_h
	vbar.add_theme_stylebox_override("scroll", _scrollbar_styles_cache["track"])
	vbar.add_theme_stylebox_override("scroll_focus", _scrollbar_styles_cache["track"])
	vbar.add_theme_stylebox_override("grabber", _scrollbar_styles_cache["grab"])
	vbar.add_theme_stylebox_override("grabber_highlight", _scrollbar_styles_cache["grab_h"])
	vbar.add_theme_stylebox_override("grabber_pressed", _scrollbar_styles_cache["grab_h"])


static func _upgrade_modal_folio(body: VBoxContainer, shell: PanelContainer, safe: Dictionary, is_port: bool, is_narrow: bool = false, inline_subtitle: String = "") -> void:
	if shell != null and is_instance_valid(shell):
		var pad_x := 22.0 if is_narrow else (30.0 if is_port else 36.0)
		var pad_top := 26.0 if is_port else 28.0
		var pad_bot := maxf(34.0, float(safe.get("bottom", 40.0))) if is_port else 26.0
		# Use modal_folio_frame.png directly without stacking a second outer border or corner layer
		UiAaaAssets.attach_folio_frame(shell, false, false, Vector4(pad_x, pad_top, pad_x, pad_bot))

		# Subtle forged notebook medallion + compact inline case subtitle saving ~34px above fold
		var inner_margin := shell.get_child(0) if shell.get_child_count() > 0 else null
		var stack: Node = inner_margin.get_child(0) if (inner_margin != null and inner_margin.get_child_count() > 0) else null
		if stack != null and stack is VBoxContainer:
			(stack as VBoxContainer).add_theme_constant_override("separation", 6)
		if stack != null and stack.get_child_count() > 0 and stack.get_child(0) is HBoxContainer:
			var headline := stack.get_child(0) as HBoxContainer
			var nb_tex := UiAaaAssets.medallion("nav_notebook")
			if nb_tex != null and headline.get_node_or_null("_NotebookHeadIcon") == null:
				var nb_ic := TextureRect.new()
				nb_ic.name = "_NotebookHeadIcon"
				nb_ic.texture = nb_tex
				nb_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				nb_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				nb_ic.custom_minimum_size = Vector2(40.0, 40.0) if is_port else Vector2(32.0, 32.0)
				nb_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				nb_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				headline.add_child(nb_ic)
				headline.move_child(nb_ic, 0)

			# Collapse separate subtitle row into a sleek inline stack beside the icon (saves ~34px!)
			if not inline_subtitle.is_empty() and stack.get_child_count() > 1 and stack.get_child(1) is Label:
				var sub_node := stack.get_child(1) as Label
				var title_idx := 1 if headline.get_child_count() > 1 else 0
				if headline.get_child(title_idx) is Label and headline.get_node_or_null("_NotebookTitleCol") == null:
					var title_lbl := headline.get_child(title_idx) as Label
					var title_col := VBoxContainer.new()
					title_col.name = "_NotebookTitleCol"
					title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					title_col.add_theme_constant_override("separation", 0)
					headline.remove_child(title_lbl)
					headline.add_child(title_col)
					headline.move_child(title_col, title_idx)
					title_col.add_child(title_lbl)
					var compact_sub := Label.new()
					compact_sub.text = inline_subtitle
					compact_sub.clip_text = true
					compact_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
					compact_sub.add_theme_font_size_override("font_size", 18)
					compact_sub.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
					compact_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
					title_col.add_child(compact_sub)
					sub_node.visible = false

	# Keep inner SmoothScroll tight with subtle 4px brass scrollbar + bottom ink scroll-fade
	var scroll := body.get_parent()
	if scroll is ScrollContainer:
		var sc := scroll as ScrollContainer
		sc.clip_contents = true
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_style_brass_scrollbar(sc)
		# Wrap scroll inside a thin overlay host to anchor soft bottom fade without modifying scroll content
		var stack_parent := sc.get_parent()
		if stack_parent != null and stack_parent.get_node_or_null("_NotebookFadeStrip") == null and is_port:
			var fade := TextureRect.new()
			fade.name = "_NotebookFadeStrip"
			fade.texture = _get_scroll_fade_texture()
			fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			fade.stretch_mode = TextureRect.STRETCH_SCALE
			fade.custom_minimum_size.y = 28.0
			fade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sc_idx := sc.get_index()
			var host := Control.new()
			host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			host.size_flags_vertical = Control.SIZE_EXPAND_FILL
			host.custom_minimum_size = sc.custom_minimum_size
			host.mouse_filter = Control.MOUSE_FILTER_PASS
			stack_parent.add_child(host)
			stack_parent.move_child(host, sc_idx)
			stack_parent.remove_child(sc)
			host.add_child(sc)
			sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			host.add_child(fade)
			fade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			fade.offset_top = -34.0
			fade.offset_bottom = 0.0
			fade.offset_left = 0.0
			fade.offset_right = -6.0
			sc.set_meta(META_OBJ_FADE, fade)
			var vb := sc.get_v_scroll_bar()
			if vb != null:
				var sc_id := sc.get_instance_id()
				if not vb.value_changed.is_connected(_on_scroll_moved):
					vb.value_changed.connect(_on_scroll_moved.bind(sc_id))
				if not vb.changed.is_connected(_sync_fade_visibility):
					vb.changed.connect(_sync_fade_visibility.bind(sc_id))


static func _build_tab_bar(ui: Object, active_tab: String, is_port: bool, is_narrow: bool, unlocked_cnt: int, ded_cnt: int) -> Control:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rail_sb := StyleBoxFlat.new()
	rail_sb.bg_color = Color(0.055, 0.047, 0.074, 0.72)
	rail_sb.border_width_bottom = 2
	rail_sb.border_color = Color(0.784, 0.647, 0.400, 0.46)
	rail_sb.content_margin_left = 2.0
	rail_sb.content_margin_right = 2.0
	rail_sb.content_margin_top = 2.0
	rail_sb.content_margin_bottom = 4.0
	frame.add_theme_stylebox_override("panel", rail_sb)

	var tab_row := HBoxContainer.new()
	tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_theme_constant_override("separation", 4)
	frame.add_child(tab_row)

	var tab_defs := [
		{"id": "objectives", "label": "破案目标", "icon": "nav_notebook", "badge": ""},
		{"id": "evac", "label": "撤离路线", "icon": "act_evac", "badge": "emerald" if unlocked_cnt > 0 else ""},
		{"id": "deduce", "label": "推理板", "icon": "nav_deduce", "badge": "gold" if ded_cnt > 0 else ""},
		{"id": "map", "label": "案发舆图", "icon": "nav_map", "badge": ""},
	]

	var ui_id := ui.get_instance_id()
	for td: Dictionary in tab_defs:
		var tid := str(td["id"])
		var label_text := str(td["label"])
		var icon_name := str(td["icon"])
		var badge_kind := str(td["badge"])
		var is_active := tid == active_tab

		var t_btn := Button.new()
		# Preserve real Button.text for automated selectors while rendering crisp stacked [medallion / label]
		t_btn.text = label_text
		t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_btn.custom_minimum_size.y = 78.0 if is_port else 62.0
		t_btn.clip_contents = false
		t_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for c_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_outline_color"]:
			t_btn.add_theme_color_override(c_name, Color.TRANSPARENT)
		t_btn.add_theme_constant_override("outline_size", 0)

		if is_active and UiAaaAssets.has_plate("tab_ribbon_active"):
			if _tab_active_styles_cache.is_empty():
				_tab_active_styles_cache = UiAaaAssets.plate_button_states("tab_ribbon_active", Vector4(4.0, 5.0, 4.0, 10.0))
				_tab_active_styles_cache["focus"] = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c77"), 1, 4, 4, 6)
			t_btn.add_theme_stylebox_override("normal", _tab_active_styles_cache["normal"])
			t_btn.add_theme_stylebox_override("hover", _tab_active_styles_cache["hover"])
			t_btn.add_theme_stylebox_override("pressed", _tab_active_styles_cache["pressed"])
			t_btn.add_theme_stylebox_override("disabled", _tab_active_styles_cache["disabled"])
			t_btn.add_theme_stylebox_override("focus", _tab_active_styles_cache["focus"])
			UiAaaAssets.apply_foil(t_btn, {"plate_key": "tab_ribbon_active", "idle_breath": 0.14, "foil_strength": 0.34})
		else:
			if _tab_idle_styles_cache.is_empty():
				var idle_sb := StyleBoxFlat.new()
				idle_sb.bg_color = Color(0.112, 0.095, 0.142, 0.88)
				idle_sb.border_width_top = 1
				idle_sb.border_width_left = 1
				idle_sb.border_width_right = 1
				idle_sb.border_color = Color(0.784, 0.647, 0.400, 0.22)
				idle_sb.corner_radius_top_left = 3
				idle_sb.corner_radius_top_right = 3
				var idle_h := StyleBoxFlat.new()
				idle_h.bg_color = Color(0.165, 0.138, 0.205, 0.94)
				idle_h.border_width_top = 1
				idle_h.border_width_left = 1
				idle_h.border_width_right = 1
				idle_h.border_color = Color(0.886, 0.776, 0.549, 0.46)
				idle_h.corner_radius_top_left = 3
				idle_h.corner_radius_top_right = 3
				var idle_p := StyleBoxFlat.new()
				idle_p.bg_color = Color(0.310, 0.051, 0.090, 0.82)
				idle_p.border_width_top = 1
				idle_p.border_color = UiThemeBuilder.BRASS_BRIGHT
				idle_p.corner_radius_top_left = 3
				idle_p.corner_radius_top_right = 3
				_tab_idle_styles_cache["normal"] = idle_sb
				_tab_idle_styles_cache["hover"] = idle_h
				_tab_idle_styles_cache["pressed"] = idle_p
				_tab_idle_styles_cache["focus"] = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c55"), 1, 3, 4, 6)
			t_btn.add_theme_stylebox_override("normal", _tab_idle_styles_cache["normal"])
			t_btn.add_theme_stylebox_override("hover", _tab_idle_styles_cache["hover"])
			t_btn.add_theme_stylebox_override("pressed", _tab_idle_styles_cache["pressed"])
			t_btn.add_theme_stylebox_override("disabled", _tab_idle_styles_cache["normal"])
			t_btn.add_theme_stylebox_override("focus", _tab_idle_styles_cache["focus"])

		var overlay := CenterContainer.new()
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_btn.add_child(overlay)

		var inner := VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 2)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(inner)

		var ic_tex := UiAaaAssets.medallion(icon_name)
		if ic_tex != null:
			var ic_px := 24.0 if (is_narrow and is_active) else (27.0 if is_port else 24.0)
			var ic_wrap := Control.new()
			ic_wrap.custom_minimum_size = Vector2(ic_px, ic_px)
			ic_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			ic_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ic := TextureRect.new()
			ic.texture = ic_tex
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ic.modulate = Color.WHITE if is_active else Color(0.86, 0.82, 0.78, 0.90)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ic_wrap.add_child(ic)
			# Tuck indicator pip crisply onto the corner of the medallion itself (never floating loose!)
			if not badge_kind.is_empty():
				var pip := Panel.new()
				var pip_col := UiThemeBuilder.ABYSS_TEAL if badge_kind == "emerald" else UiThemeBuilder.BRASS_BRIGHT
				pip.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(pip_col, Color("#0d0c12"), 1, 5, 0, 0))
				pip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
				pip.offset_left = -6.0
				pip.offset_top = -3.0
				pip.offset_right = 4.0
				pip.offset_bottom = 7.0
				pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ic_wrap.add_child(pip)
			inner.add_child(ic_wrap)

		var lbl := Label.new()
		lbl.text = label_text
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if is_active else UiThemeBuilder.PARCHMENT.darkened(0.22))
		lbl.add_theme_color_override("font_outline_color", Color("#0d0c12d8"))
		lbl.add_theme_constant_override("outline_size", 1)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(lbl)

		if is_active:
			# Lift label cleanly above the tapered gold-stitched bottom bevel on narrow 540px screens
			var vel_pad := Control.new()
			vel_pad.custom_minimum_size.y = 7.0 if is_narrow else 5.0
			vel_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(vel_pad)

		UiMotion.attach_press_juice(t_btn, 0.96, 1.015, false, true)
		t_btn.pressed.connect(func() -> void:
			var target_ui := instance_from_id(ui_id)
			if target_ui == null:
				return
			if tid == "deduce":
				if target_ui.has_method("_close_modal"):
					target_ui.call("_close_modal", false)
				var sv: Variant = target_ui.get("_scene_view")
				if is_instance_valid(sv) and sv.has_method("open_deduction_board"):
					sv.call("open_deduction_board")
			elif tid == "map":
				if target_ui.has_method("_close_modal"):
					target_ui.call("_close_modal", false)
				var sv2: Variant = target_ui.get("_scene_view")
				if is_instance_valid(sv2) and sv2.has_method("open_case_map"):
					sv2.call("open_case_map")
			else:
				show(target_ui, tid)
		)
		tab_row.add_child(t_btn)

	return frame


static func _build_ledger_status_strip(ui: Object, done_cnt: int, total_cnt: int, unlocked_cnt: int, evac_total: int, clue_cnt: int, is_port: bool) -> Control:
	var strip := PanelContainer.new()
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.094, 0.082, 0.125, 0.88)
	sb.border_width_left = 3
	sb.border_width_bottom = 1
	sb.border_color = UiThemeBuilder.BRASS
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	strip.add_theme_stylebox_override("panel", sb)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_child(row)

	var pct := 0.0 if total_cnt <= 0 else (float(done_cnt) / float(total_cnt) * 100.0)
	var dial := UiProbArc.create(pct, 48.0 if is_port else 44.0, true, false)
	dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dial)

	var meta_col := VBoxContainer.new()
	meta_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta_col.add_theme_constant_override("separation", 1)
	row.add_child(meta_col)

	var head_lbl: Label = ui.call("_label", "案卷进度 · %d / %d" % [done_cnt, total_cnt], 20 if is_port else 18, UiThemeBuilder.PARCHMENT, true)
	meta_col.add_child(head_lbl)
	var sub_txt := "线索 %d 份 · 撤离就绪 %d / %d" % [clue_cnt, unlocked_cnt, evac_total]
	var sub_lbl: Label = ui.call("_label", sub_txt, 18, UiThemeBuilder.ABYSS_TEAL if unlocked_cnt > 0 else UiThemeBuilder.MUTED, false)
	meta_col.add_child(sub_lbl)

	var stamp_tex := UiAaaAssets.ornament("stamp_classified")
	if stamp_tex != null:
		var stamp := TextureRect.new()
		stamp.texture = stamp_tex
		stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var st_sz := Vector2(134.0, 46.0) if is_port else Vector2(112.0, 38.0)
		stamp.custom_minimum_size = st_sz
		stamp.pivot_offset = st_sz * 0.5
		stamp.rotation_degrees = -2.5
		stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stamp.modulate = Color(1.0, 1.0, 1.0, 0.88)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(stamp)

	return strip


static func _build_uv_cta(ui: Object, doc_count: int, is_port: bool) -> Button:
	var btn := Button.new()
	var label_text := "证物透视（%d 份紫外档案）" % doc_count
	btn.text = label_text
	btn.custom_minimum_size.y = 68.0 if is_port else 52.0
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for c_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_outline_color"]:
		btn.add_theme_color_override(c_name, Color.TRANSPARENT)
	btn.add_theme_constant_override("outline_size", 0)

	if UiAaaAssets.has_plate("combat_deck_steel"):
		if _uv_btn_styles_cache.is_empty():
			var states := UiAaaAssets.plate_button_states("combat_deck_steel")
			# Richer enchanted amethyst UV archive tint
			var uv_tint := Color(1.12, 0.88, 1.48, 1.0)
			for sk: String in ["normal", "hover", "pressed", "disabled"]:
				var st: StyleBoxTexture = states[sk]
				st.modulate_color = st.modulate_color * uv_tint
			states["focus"] = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#c4a2f599"), 1, 6, 16, 10)
			_uv_btn_styles_cache = states
		btn.add_theme_stylebox_override("normal", _uv_btn_styles_cache["normal"])
		btn.add_theme_stylebox_override("hover", _uv_btn_styles_cache["hover"])
		btn.add_theme_stylebox_override("pressed", _uv_btn_styles_cache["pressed"])
		btn.add_theme_stylebox_override("disabled", _uv_btn_styles_cache["disabled"])
		btn.add_theme_stylebox_override("focus", _uv_btn_styles_cache["focus"])
		UiAaaAssets.apply_foil(btn, {"plate_key": "combat_deck_steel", "idle_breath": 0.28, "foil_strength": 0.56, "lacquer_sheen_color": Color(0.84, 0.66, 1.0, 1.0)})
	else:
		UiThemeBuilder.attach_gothic_plate(btn, "steel", 6.0, UiThemeBuilder.SAN_PURPLE, 3.0, true)

	# Tightly centered [nav_deduce + label + ›] relic cluster — zero empty dead chasm!
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)

	var lens_tex := UiAaaAssets.medallion("nav_deduce")
	if lens_tex != null:
		var ic := TextureRect.new()
		ic.texture = lens_tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(36.0, 36.0) if is_port else Vector2(28.0, 28.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 21 if is_port else 18)
	lbl.add_theme_color_override("font_color", Color("#f3eaff"))
	lbl.add_theme_color_override("font_outline_color", Color("#180c2ee0"))
	lbl.add_theme_constant_override("outline_size", 1)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)

	var arrow := Label.new()
	arrow.text = "›"
	arrow.add_theme_font_size_override("font_size", 26 if is_port else 22)
	arrow.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(arrow)

	UiMotion.attach_press_juice(btn, 0.968, 1.015, false, true)
	var ui_id := ui.get_instance_id()
	btn.pressed.connect(func() -> void:
		var target_ui := instance_from_id(ui_id)
		if target_ui == null:
			return
		if target_ui.has_method("_close_modal"):
			target_ui.call("_close_modal", false)
		var sv3: Variant = target_ui.get("_scene_view")
		if is_instance_valid(sv3) and sv3.has_method("open_evidence_inspector"):
			sv3.call("open_evidence_inspector")
	)
	return btn


static func _build_objectives_header(ui: Object, body: VBoxContainer, done_cnt: int, total_cnt: int, is_port: bool) -> void:
	var head := HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_constant_override("separation", 8)
	var lbl: Label = ui.call("_label", "核心破案与通关目标（%d / %d）" % [done_cnt, total_cnt], 22 if is_port else 19, UiThemeBuilder.BRASS_BRIGHT, true)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(lbl)
	body.add_child(head)


static func _build_evac_header(ui: Object, body: VBoxContainer, total_cnt: int, unlocked_cnt: int, is_port: bool) -> void:
	var head := HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_constant_override("separation", 10)
	var lbl: Label = ui.call("_label", "多路线撤离与破局预案（%d 条）" % total_cnt, 22 if is_port else 19, UiThemeBuilder.BRASS_BRIGHT, true)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(lbl)
	var badge_lbl: Label = ui.call("_label", "已就绪 %d" % unlocked_cnt, 18, UiThemeBuilder.ABYSS_TEAL if unlocked_cnt > 0 else UiThemeBuilder.MUTED, true)
	head.add_child(badge_lbl)
	var trail := Control.new()
	trail.custom_minimum_size.x = 12.0
	trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(trail)
	body.add_child(head)


static func _render_objective_card(ui: Object, body: VBoxContainer, obj: Dictionary, is_port: bool, row_index: int = 0) -> void:
	var done := bool(obj.get("done", false))
	var optional := bool(obj.get("optional", false))
	var title := str(obj.get("title", "调查目标"))
	var prog := str(obj.get("progress_text", "")).strip_edges()

	# Open editorial leather-folio ledger row (NO 4-sided Notion box soup!) — cached StyleBoxFlat reuse
	var entry := PanelContainer.new()
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var state_key := "%s|%s|%d" % ["d" if done else "p", "o" if optional else "m", row_index % 2]
	if not _obj_row_styles_cache.has(state_key):
		var fill := Color(0.080, 0.135, 0.118, 0.56) if done else (Color(0.092, 0.080, 0.122, 0.34) if (row_index % 2 == 0) else Color(0.068, 0.058, 0.092, 0.22))
		var accent := UiThemeBuilder.ABYSS_TEAL if done else (UiThemeBuilder.BRASS_PATINA if optional else UiThemeBuilder.BRASS)
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.border_width_left = 3
		sb.border_width_bottom = 1
		sb.border_color = Color(accent.r, accent.g, accent.b, 0.78 if done else 0.42)
		sb.content_margin_left = 14.0
		sb.content_margin_right = 12.0
		sb.content_margin_top = 10.0 if is_port else 8.0
		sb.content_margin_bottom = 10.0 if is_port else 8.0
		_obj_row_styles_cache[state_key] = sb
	entry.add_theme_stylebox_override("panel", _obj_row_styles_cache[state_key])
	body.add_child(entry)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	entry.add_child(row)

	var mark := _InkCheckMark.new(done, optional)
	row.add_child(mark)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)

	var prefix := "已完成 · " if done else ("可选 · " if (optional and not title.contains("可选")) else "")
	var title_col := Color("#b7e8d2") if done else UiThemeBuilder.PARCHMENT
	var title_lbl: Label = ui.call("_wrap", "%s%s" % [prefix, title], title_col, 20 if is_port else 18)
	col.add_child(title_lbl)

	if not prog.is_empty():
		var prog_lbl: Label = ui.call("_wrap", prog, UiThemeBuilder.BRASS if not done else UiThemeBuilder.MUTED, 18)
		col.add_child(prog_lbl)


static func _build_evac_summary_band(ui: Object, evac_total: int, unlocked_cnt: int, is_port: bool) -> Control:
	var band := PanelContainer.new()
	band.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiThemeBuilder.flat_box(Color(0.118, 0.106, 0.157, 0.90), Color(0.784, 0.647, 0.400, 0.32), 1, 4, 16, 12)
	band.add_theme_stylebox_override("panel", sb)

	var evac_row := HBoxContainer.new()
	evac_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	evac_row.add_theme_constant_override("separation", 12)
	band.add_child(evac_row)

	var seal_tex := UiAaaAssets.ornament("wax_seal_gold" if unlocked_cnt > 0 else "wax_seal_crimson")
	if seal_tex != null:
		var seal := TextureRect.new()
		seal.texture = seal_tex
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal.custom_minimum_size = Vector2(44.0, 44.0) if is_port else Vector2(36.0, 36.0)
		seal.pivot_offset = seal.custom_minimum_size * 0.5
		seal.rotation_degrees = -6.0 if unlocked_cnt > 0 else 4.0
		seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		evac_row.add_child(seal)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 2)
	evac_row.add_child(text_col)

	var evac_lbl: Label = ui.call("_label", "多路线撤离与破局预案（%d 条）" % evac_total, 20 if is_port else 18, UiThemeBuilder.BRASS_BRIGHT, true)
	evac_lbl.clip_text = true
	evac_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text_col.add_child(evac_lbl)

	var sub_msg := ("已有 %d 条路线满足撤离条件" % unlocked_cnt) if unlocked_cnt > 0 else "查看所需工具与解锁条件"
	var sub_lbl: Label = ui.call("_label", sub_msg, 18, UiThemeBuilder.ABYSS_TEAL if unlocked_cnt > 0 else UiThemeBuilder.MUTED, false)
	text_col.add_child(sub_lbl)

	var evac_link := Button.new()
	evac_link.text = "查看 ›"
	evac_link.custom_minimum_size = Vector2(108.0, 64.0 if is_port else 46.0)
	evac_link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	evac_link.add_theme_font_size_override("font_size", 19 if is_port else 18)
	evac_link.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	UiThemeBuilder.attach_gothic_plate(evac_link, "secondary", 6.0, Color.TRANSPARENT, 0.0, false)
	UiMotion.attach_press_juice(evac_link, 0.96, 1.02, false, true)
	evac_link.pressed.connect(show.bind(ui, "evac"))
	evac_row.add_child(evac_link)

	return band


static func _render_evac_card(ui: Object, session: StorySession, body: VBoxContainer, ev: Dictionary, btn_h: float, is_port: bool) -> void:
	var evac_id := str(ev.get("id", ""))
	var title := str(ev.get("title", "撤离路线"))
	var method := str(ev.get("method", "land"))
	var method_cn := str(METHOD_LABELS.get(method, method))
	var unlocked := bool(ev.get("unlocked", false))
	var desc := str(ev.get("description", "")).strip_edges()
	var missing_raw: Variant = ev.get("missing", [])
	var missing_parts := PackedStringArray()
	if missing_raw is PackedStringArray:
		for m: String in (missing_raw as PackedStringArray):
			missing_parts.append(str(UiArmoryShop.SCENE_TAG_LABELS.get(m, m)))
	elif missing_raw is Array:
		for m: Variant in (missing_raw as Array):
			var ms := str(m)
			missing_parts.append(str(UiArmoryShop.SCENE_TAG_LABELS.get(ms, ms)))

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var plate_key := "title_sub_plaque"
	var c_key := "unlocked" if unlocked else "locked"
	if not _evac_card_sb_cache.has(c_key):
		if UiAaaAssets.has_plate(plate_key):
			var tint := Color(1.16, 1.07, 0.88, 1.0) if unlocked else Color(1.06, 0.90, 0.92, 1.0)
			_evac_card_sb_cache[c_key] = UiAaaAssets.plate_stylebox(plate_key, tint, Vector4(30.0, 22.0, 30.0, 22.0))
		else:
			var accent := UiThemeBuilder.BRASS_BRIGHT if unlocked else UiThemeBuilder.CRIMSON
			_evac_card_sb_cache[c_key] = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_ELEVATED, accent, 1, 6, 18, 14)
	card.add_theme_stylebox_override("panel", _evac_card_sb_cache[c_key])
	body.add_child(card)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)

	var icon_tex := UiAaaAssets.medallion("act_evac")
	if icon_tex != null:
		var ic := TextureRect.new()
		ic.texture = icon_tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(36.0, 36.0) if is_port else Vector2(28.0, 28.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(ic)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_col.add_theme_constant_override("separation", 2)
	head.add_child(title_col)

	var name_lbl: Label = ui.call("_wrap", title, UiThemeBuilder.BRASS_BRIGHT if unlocked else UiThemeBuilder.PARCHMENT, 21 if is_port else 18)
	title_col.add_child(name_lbl)
	var method_lbl: Label = ui.call("_label", method_cn, 18, UiThemeBuilder.ABYSS_TEAL if unlocked else UiThemeBuilder.BRASS, false)
	title_col.add_child(method_lbl)

	# 3D Wax Seal readiness stamp + crisp state label
	var seal_wrap := HBoxContainer.new()
	seal_wrap.add_theme_constant_override("separation", 6)
	seal_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var seal_tex := UiAaaAssets.ornament("wax_seal_gold" if unlocked else "wax_seal_crimson")
	if seal_tex != null:
		var seal := TextureRect.new()
		seal.texture = seal_tex
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal.custom_minimum_size = Vector2(38.0, 38.0) if is_port else Vector2(30.0, 30.0)
		seal.pivot_offset = seal.custom_minimum_size * 0.5
		seal.rotation_degrees = -6.0 if unlocked else 5.0
		seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal_wrap.add_child(seal)
	var st_col := UiThemeBuilder.ABYSS_TEAL if unlocked else UiThemeBuilder.CRIMSON_BRIGHT
	var state_lbl: Label = ui.call("_label", "已就绪" if unlocked else "待满足", 18, st_col, true)
	state_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal_wrap.add_child(state_lbl)
	head.add_child(seal_wrap)

	if not desc.is_empty():
		col.add_child(ui.call("_wrap", desc, UiThemeBuilder.MUTED, 20 if is_port else 18))

	if not missing_parts.is_empty():
		col.add_child(ui.call("_wrap", "尚缺条件：" + " · ".join(missing_parts), Color("#f0948c"), 19 if is_port else 18))

	var cta_inset := MarginContainer.new()
	cta_inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cta_inset.add_theme_constant_override("margin_left", 16)
	cta_inset.add_theme_constant_override("margin_right", 16)
	col.add_child(cta_inset)

	if unlocked:
		var exec_btn := UiThemeBuilder.make_primary_btn("立即执行 · " + title, "act_evac")
		_clean_centered_btn_outline(exec_btn, 21 if is_port else 18)
		exec_btn.custom_minimum_size.y = btn_h
		exec_btn.pressed.connect(_confirm_evacuate.bind(ui, session, evac_id, title))
		cta_inset.add_child(exec_btn)
	else:
		var shop_btn := UiThemeBuilder.make_secondary_btn("前往补给站查看所需工具", "nav_bag")
		_clean_centered_btn_outline(shop_btn, 21 if is_port else 18)
		shop_btn.custom_minimum_size.y = 68.0 if is_port else 48.0
		shop_btn.pressed.connect(UiArmoryShop.show.bind(ui, {}, "tool"))
		cta_inset.add_child(shop_btn)


static func _confirm_evacuate(ui: Object, session: StorySession, evac_id: String, title: String) -> void:
	if ui == null or session == null:
		return
	var is_port: bool = bool(ui.get("_portrait"))
	var body: VBoxContainer = ui.call("_open_modal", "确认执行撤离方案？", title, false, "", true)
	if body == null:
		return
	var shell := _find_modal_shell(body)
	var safe := UiThemeBuilder.safe_insets(shell if shell != null else body, float(UiThemeBuilder.SAFE_BOTTOM_MIN), 24.0)
	_upgrade_modal_folio(body, shell, safe, is_port)
	body.add_theme_constant_override("separation", 16)

	var seal_tex := UiAaaAssets.ornament("wax_seal_crimson")
	if seal_tex != null:
		var seal_center := CenterContainer.new()
		seal_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var seal := TextureRect.new()
		seal.texture = seal_tex
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal.custom_minimum_size = Vector2(76.0, 76.0)
		seal.pivot_offset = seal.custom_minimum_size * 0.5
		seal.rotation_degrees = -6.0
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal_center.add_child(seal)
		body.add_child(seal_center)
		UiMotion.slam_stamp(seal, 0.34, -6.0)

	body.add_child(ui.call("_wrap", "即将启动「%s」，直接进入对应撤离/破局终盘场景。确认现在执行？" % title, UiThemeBuilder.PARCHMENT, 22 if is_port else 19))
	body.add_child(UiAaaAssets.make_divider(18.0))

	var yes_text := "确认执行 · " + title
	var yes_btn := UiThemeBuilder.make_primary_btn(yes_text, "act_evac")
	_clean_centered_btn_outline(yes_btn, 19 if yes_text.length() > 14 else (24 if is_port else 19))
	yes_btn.custom_minimum_size.y = 88.0 if is_port else 52.0
	yes_btn.pressed.connect(_execute_evacuate.bind(ui, session, evac_id))
	body.add_child(yes_btn)

	var no_btn := UiThemeBuilder.make_secondary_btn("返回方案列表", "nav_notebook")
	_clean_centered_btn_outline(no_btn, 23 if is_port else 19)
	no_btn.custom_minimum_size.y = 80.0 if is_port else 48.0
	no_btn.pressed.connect(show.bind(ui, "evac"))
	body.add_child(no_btn)


static func _clean_centered_btn_outline(btn: Button, font_sz: int) -> void:
	# Eliminates ghost outline peeking from the hidden underlying Button.text created by set_centered_icon_label
	btn.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	btn.add_theme_constant_override("outline_size", 0)
	var holder := btn.get_node_or_null("_CenteredIconLabel")
	if holder != null and holder.get_child_count() > 0:
		var row := holder.get_child(0)
		for ch: Node in row.get_children():
			if ch is Label:
				var lbl := ch as Label
				lbl.add_theme_font_size_override("font_size", font_sz)


static func _execute_evacuate(ui: Object, session: StorySession, evac_id: String) -> void:
	if ui == null or session == null:
		return
	if session.has_method("evacuate") and bool(session.call("evacuate", evac_id)):
		if DisplayServer.get_name() != "headless":
			var audio: Variant = ui.get("_audio")
			if audio is Object and (audio as Object).has_method("sfx"):
				(audio as Object).call("sfx", "evac_heli")
		if ui.has_method("_close_modal"):
			ui.call("_close_modal", false)
		if ui.has_method("_save"):
			ui.call("_save")
		if ui.has_method("_show_scene"):
			ui.call("_show_scene", false)


static func _resolve_objectives(session: StorySession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if session.has_method("objective_progress"):
		var raw: Variant = session.call("objective_progress")
		if raw is Array:
			for it: Variant in raw:
				if it is Dictionary:
					out.append(it)
			return out
	# Fallback from story deductions + current scene objective
	var story: Dictionary = session.story if session.story is Dictionary else {}
	for d: Variant in story.get("deductions", []):
		if d is Dictionary:
			var dd := d as Dictionary
			var reqs: Array = dd.get("requires_all", [])
			var matched := 0
			for cl: Variant in reqs:
				if session.clues.has(str(cl)):
					matched += 1
			var done := session.deductions.has(str(dd.get("id", "")))
			out.append({
				"id": str(dd.get("id", "")),
				"title": "完成推论：" + str(dd.get("title", "")),
				"done": done,
				"progress_text": "已证成" if done else ("线索 %d / %d" % [matched, reqs.size()]),
				"optional": false,
			})
	return out


static func _resolve_evacuations(session: StorySession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if session.has_method("evacuation_status"):
		var raw: Variant = session.call("evacuation_status")
		if raw is Array:
			for it: Variant in raw:
				if it is Dictionary:
					out.append(it)
	return out


static func _collect_carried_tool_tags(session: StorySession) -> Array[String]:
	var out: Array[String] = []
	if session == null or not session.has_method("has_tool_tag"):
		return out
	for tag: String in UiArmoryShop.SCENE_TAG_LABELS.keys():
		if bool(session.call("has_tool_tag", tag)):
			out.append(tag)
	return out
