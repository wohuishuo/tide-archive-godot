extends RefCounted
## Story chapter recap modal with authored prose, recent milestones, and resume button.
## Styled as a cohesive dark-gothic archival folio matching Backlog and Rules Reference.


static func show(ui: Object, on_continue: Callable = Callable()) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var session: Object = ui._session
	if session == null:
		return
	var info: Dictionary = {}
	var raw_recap: Variant = session.recap()
	if raw_recap is Dictionary:
		info = raw_recap

	var story: Dictionary = session.story if session.get("story") is Dictionary else {}
	var scene: Dictionary = session.current() if session.has_method("current") else {}
	var story_title := str(story.get("title", "当前调查"))
	var place := str(scene.get("place", ""))
	var subtitle := "%s · %s" % [story_title, place] if not place.is_empty() else story_title
	var body: VBoxContainer = ui._open_modal("前情提要", subtitle)
	if body == null:
		return

	var is_port: bool = ui._portrait == true
	var motion_ok := UiThemeBuilder.motion_enabled(ui)
	var vp_w := 720.0
	if ui is Control and (ui as Control).is_inside_tree():
		vp_w = (ui as Control).get_viewport_rect().size.x
	var narrow := is_port and vp_w > 0.0 and vp_w < 620.0
	_style_modal_folio(ui, body, narrow)
	_style_modal_scrollbar(ui)
	body.add_theme_constant_override("separation", 12)

	var serif := UiThemeBuilder.ui_font(ui, true)
	var chapter := str(info.get("chapter", scene.get("chapter", ""))).strip_edges()
	if chapter.is_empty():
		chapter = str(scene.get("title", "调查途中"))

	var badge := PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var badge_sb := UiThemeBuilder.flat_box(Color("#18131beb"), UiThemeBuilder.BRASS, 1, 2, 16, 10)
	badge_sb.border_width_left = 3
	badge.add_theme_stylebox_override("panel", badge_sb)
	body.add_child(badge)

	var badge_row: HBoxContainer = ui._row(10)
	badge_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.add_child(badge_row)
	var chapter_label: Label = ui._wrap("当前章节 · " + chapter, UiThemeBuilder.BRASS_BRIGHT, 22 if is_port else 20)
	if serif != null:
		chapter_label.add_theme_font_override("font", serif)
	chapter_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge_row.add_child(chapter_label)

	if session.has_method("clock_enabled") and bool(session.clock_enabled()):
		badge_row.add_child(ui._label(str(session.clock_text()), 20 if is_port else 18, UiThemeBuilder.PARCHMENT))

	var authored := str(info.get("authored", "")).strip_edges()
	var prose_card := PanelContainer.new()
	prose_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card_pad := Vector4(36.0 if narrow else 44.0, 20.0, 36.0 if narrow else 44.0, 20.0)
	prose_card.add_theme_stylebox_override("panel", UiAaaAssets.plate_stylebox("choice_tarot_plate", Color.WHITE, card_pad))
	body.add_child(prose_card)
	var prose_text := authored if not authored.is_empty() else "调查刚刚展开，暂时还没有整理的章节提要。"
	var prose_label: Label = ui._wrap(prose_text, UiThemeBuilder.PARCHMENT if not authored.is_empty() else UiThemeBuilder.MUTED, 22 if is_port else 20)
	prose_card.add_child(prose_label)

	body.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.85)))
	body.add_child(ui._label("近期关键进展", 22 if is_port else 20, UiThemeBuilder.BRASS_BRIGHT, true))
	var recent: Array = info.get("recent", []) if info.get("recent") is Array else []
	if recent.is_empty():
		body.add_child(ui._wrap("尚无已记录的行动节点。", UiThemeBuilder.MUTED, 20 if is_port else 18))
	else:
		var row_even := _make_milestone_box(UiThemeBuilder.SURFACE_CONTAINER)
		var row_odd := _make_milestone_box(UiThemeBuilder.SURFACE_ELEVATED)
		for i in recent.size():
			var row_panel := PanelContainer.new()
			row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_panel.add_theme_stylebox_override("panel", row_even if (i % 2 == 0) else row_odd)
			row_panel.add_child(ui._wrap("▸  " + str(recent[i]), UiThemeBuilder.PARCHMENT, 20 if is_port else 18))
			body.add_child(row_panel)

	body.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.85)))
	var ui_id := ui.get_instance_id()
	var continue_btn: Button = ui._button("继续调查", func():
		var target := instance_from_id(ui_id)
		if target != null and target.has_method("_close_modal"):
			target.call("_close_modal")
		if on_continue.is_valid():
			on_continue.call()
	, "primary")
	continue_btn.custom_minimum_size.y = 84.0 if is_port else 52.0
	continue_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	continue_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	continue_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiMotion.attach_press_juice(continue_btn, 0.975, 1.0, false, motion_ok)
	body.add_child(continue_btn)

	var safe := UiAaaAssets.safe_insets(body, 28.0 if is_port else 12.0, 0.0)
	var foot_pad := Control.new()
	foot_pad.custom_minimum_size.y = maxf(16.0, float(safe.get("bottom", 24.0)))
	foot_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(foot_pad)


static func _make_milestone_box(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg.r, bg.g, bg.b, 0.82)
	sb.border_color = UiThemeBuilder.HAIRLINE
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


static func _style_modal_folio(ui: Object, body: Control, narrow: bool) -> void:
	var modal: Variant = ui.get("_modal")
	if not (modal is Node):
		return
	var cur: Node = body
	var shell: PanelContainer = null
	while cur != null and cur != modal:
		if cur is PanelContainer:
			shell = cur as PanelContainer
		cur = cur.get_parent()
	if shell != null:
		var pad := Vector4(24.0, 22.0, 24.0, 22.0) if narrow else Vector4(36.0, 28.0, 36.0, 28.0)
		UiAaaAssets.attach_folio_frame(shell, false, false, pad)


static func _style_modal_scrollbar(ui: Object) -> void:
	var modal: Variant = ui.get("_modal")
	if not (modal is Control):
		return
	var scrolls := (modal as Control).find_children("*", "SmoothScroll", true, false)
	if scrolls.is_empty() or not (scrolls[0] is ScrollContainer):
		return
	var vbar := (scrolls[0] as ScrollContainer).get_v_scroll_bar()
	if not is_instance_valid(vbar):
		return
	vbar.custom_minimum_size.x = 5.0
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.78, 0.65, 0.40, 0.42)
	grab.set_corner_radius_all(2)
	var grab_h := StyleBoxFlat.new()
	grab_h.bg_color = Color(0.89, 0.77, 0.55, 0.72)
	grab_h.set_corner_radius_all(2)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	vbar.add_theme_stylebox_override("grabber", grab)
	vbar.add_theme_stylebox_override("grabber_highlight", grab_h)
	vbar.add_theme_stylebox_override("grabber_pressed", grab_h)
	vbar.add_theme_stylebox_override("scroll", track)
