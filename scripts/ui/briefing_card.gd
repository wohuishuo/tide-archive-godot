class_name UiBriefingCard
extends RefCounted
## Ceremonial dark-gothic archival case briefing dossier with modal_folio_frame,
## stamp_classified.png, wax_seal_crimson.png slam animation, divider_ornate, corner_filigree,
## and sculpted title_cta_ribbon embark button (>=88px portrait target).

static var _cover_frame_sb: StyleBoxFlat = null
static var _dossier_sbs: Dictionary = {}
static var _badge_sbs: Dictionary = {}


static func clear_caches() -> void:
	_cover_frame_sb = null
	_dossier_sbs.clear()
	_badge_sbs.clear()


static func _get_cover_frame_sb() -> StyleBoxFlat:
	if _cover_frame_sb == null:
		_cover_frame_sb = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, UiThemeBuilder.BRASS_PATINA, 1, 6, 3, 3)
	return _cover_frame_sb


static func _get_dossier_sb(narrow: bool) -> StyleBoxTexture:
	var key := 1 if narrow else 0
	if not _dossier_sbs.has(key):
		var dos_pad := Vector4(26.0 if narrow else 32.0, 22.0, 26.0 if narrow else 32.0, 22.0)
		_dossier_sbs[key] = UiAaaAssets.plate_stylebox("grimoire_folio_bg", Color(1.0, 1.0, 1.0, 0.96), dos_pad)
	return _dossier_sbs[key] as StyleBoxTexture


static func _get_badge_sb(fg: Color) -> StyleBoxFlat:
	var key := fg.to_html(true)
	if not _badge_sbs.has(key):
		var sb := UiThemeBuilder.flat_box(Color(0.08, 0.07, 0.11, 0.88), Color(fg.r, fg.g, fg.b, 0.34), 1, 4, 12, 8)
		sb.border_width_left = 2
		_badge_sbs[key] = sb
	return _badge_sbs[key] as StyleBoxFlat


static func show(ui: Object, story: Dictionary, on_start: Callable) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		if on_start.is_valid():
			on_start.call()
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var motion_ok := UiThemeBuilder.motion_enabled(ui)
	var vp_w := 720.0
	if ui is Control and (ui as Control).is_inside_tree():
		vp_w = (ui as Control).get_viewport_rect().size.x
	var narrow := is_port and vp_w > 0.0 and vp_w < 620.0

	var title := str(story.get("title", "未命名委托"))
	var subtitle := str(story.get("subtitle", story.get("place", ""))).strip_edges()
	var body: VBoxContainer = ui.call("_open_modal", "委托简报 · " + title, subtitle)
	if body == null:
		return

	_style_modal_folio(ui, body, narrow)
	if body.get_parent() is ScrollContainer:
		(body.get_parent() as ScrollContainer).horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_theme_constant_override("separation", 14)

	var anim_nodes: Array[int] = []

	var art_id := str(story.get("art", ""))
	if art_id.is_empty():
		var scenes_var: Variant = story.get("scenes", [])
		if scenes_var is Array and not (scenes_var as Array).is_empty() and (scenes_var as Array)[0] is Dictionary:
			art_id = str(((scenes_var as Array)[0] as Dictionary).get("art", ""))

	var cover_holder := Control.new()
	cover_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cover_h := 220.0 if is_port else 185.0
	var has_cover := false

	if not art_id.is_empty() and ui.has_method("_texture"):
		var tex := ui.call("_texture", art_id) as Texture2D
		if tex != null:
			has_cover = true
			cover_holder.custom_minimum_size.y = cover_h
			var cover_frame := PanelContainer.new()
			cover_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			cover_frame.add_theme_stylebox_override("panel", _get_cover_frame_sb())
			cover_holder.add_child(cover_frame)

			var cover := TextureRect.new()
			cover.texture = tex
			cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			cover.clip_contents = true
			cover_frame.add_child(cover)

			# Subtle brass corner filigree on hero artwork plate
			UiAaaAssets.attach_corner_filigree(cover_holder, 30.0, 4.0, Color(1.0, 1.0, 1.0, 0.72))

			# Classified rubber stamp overlay top-left
			var stamp_tex := UiAaaAssets.ornament("stamp_classified")
			if stamp_tex != null:
				var stamp := TextureRect.new()
				stamp.texture = stamp_tex
				stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				stamp.custom_minimum_size = Vector2(160.0 if not narrow else 136.0, 56.0 if not narrow else 46.0)
				stamp.position = Vector2(12.0, 10.0)
				stamp.size = stamp.custom_minimum_size
				stamp.pivot_offset = stamp.size * 0.5
				stamp.rotation_degrees = -4.0
				stamp.modulate = Color(1.0, 1.0, 1.0, 0.90)
				stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cover_holder.add_child(stamp)
				anim_nodes.append(stamp.get_instance_id())
				UiMotion.slam_stamp(stamp, 0.34, -4.0, 1.75, motion_ok)

			# Tilted 3D crimson wax seal overlapping bottom-right of cover plate
			var wax_tex := UiAaaAssets.ornament("wax_seal_crimson")
			if wax_tex != null:
				var wax_sz := 66.0 if not narrow else 56.0
				var wax := TextureRect.new()
				wax.texture = wax_tex
				wax.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				wax.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				wax.custom_minimum_size = Vector2(wax_sz, wax_sz)
				wax.size = Vector2(wax_sz, wax_sz)
				wax.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
				wax.offset_left = -wax_sz - 10.0
				wax.offset_top = -wax_sz + 14.0
				wax.offset_right = -10.0
				wax.offset_bottom = 14.0
				wax.pivot_offset = Vector2(wax_sz, wax_sz) * 0.5
				wax.rotation_degrees = 6.0
				wax.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cover_holder.add_child(wax)
				anim_nodes.append(wax.get_instance_id())
				UiMotion.slam_stamp(wax, 0.38, 6.0, 2.05, motion_ok)

			body.add_child(cover_holder)

	# Aged archival dossier sheet
	var dossier := PanelContainer.new()
	dossier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier.add_theme_stylebox_override("panel", _get_dossier_sb(narrow))
	UiAaaAssets.attach_corner_filigree(dossier, 28.0, 6.0, Color(1.0, 1.0, 1.0, 0.65))
	body.add_child(dossier)

	var dossier_col := VBoxContainer.new()
	dossier_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier_col.add_theme_constant_override("separation", 12)
	dossier.add_child(dossier_col)

	var title_row := HBoxContainer.new()
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_theme_constant_override("separation", 10)
	dossier_col.add_child(title_row)

	var heading := Label.new()
	heading.text = title
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	heading.add_theme_font_size_override("font_size", 28 if is_port else 26)
	var serif := UiThemeBuilder.ui_font(ui, true)
	if serif != null:
		heading.add_theme_font_override("font", serif)
	title_row.add_child(heading)

	# Fallback wax seal inside dossier header if case has no cover art
	if not has_cover:
		var wax_fb := UiAaaAssets.ornament("wax_seal_crimson")
		if wax_fb != null:
			var wf := TextureRect.new()
			wf.texture = wax_fb
			wf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			wf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			wf.custom_minimum_size = Vector2(54.0, 54.0)
			wf.pivot_offset = Vector2(27.0, 27.0)
			wf.rotation_degrees = 5.0
			wf.mouse_filter = Control.MOUSE_FILTER_IGNORE
			title_row.add_child(wf)
			anim_nodes.append(wf.get_instance_id())
			UiMotion.slam_stamp(wf, 0.36, 5.0, 1.95, motion_ok)

	dossier_col.add_child(UiAaaAssets.make_divider(18.0, Color(1.0, 1.0, 1.0, 0.85)))

	var briefing_text := str(story.get("briefing", "")).strip_edges()
	if briefing_text.is_empty():
		briefing_text = str(story.get("description", "")).strip_edges()
	if briefing_text.is_empty():
		briefing_text = "卷宗内未附额外简报。进入现场后留意线索与时间节点。"

	var prose := Label.new()
	prose.text = briefing_text
	prose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prose.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	prose.add_theme_font_size_override("font_size", 22 if is_port else 20)
	prose.add_theme_constant_override("line_spacing", 4)
	dossier_col.add_child(prose)

	var badges := GridContainer.new()
	badges.columns = 2
	badges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badges.add_theme_constant_override("h_separation", 10)
	badges.add_theme_constant_override("v_separation", 8)
	dossier_col.add_child(badges)

	var start_san := int(story.get("starting_sanity", 100))
	_add_badge(badges, "初始理智 %d" % start_san, UiThemeBuilder.BRASS_BRIGHT, "san")

	if story.has("clock_start"):
		_add_badge(badges, "起始时刻 %s" % str(story.get("clock_start")), UiThemeBuilder.BRASS_BRIGHT, "clock")

	if story.has("time_limit"):
		_add_badge(badges, "调查时限 %d 分钟" % int(story.get("time_limit", 0)), UiThemeBuilder.BRASS_BRIGHT, "clock")

	if story.has("pack_slots"):
		_add_badge(badges, "装备与随身包 %d 格" % int(story.get("pack_slots", 0)), UiThemeBuilder.BRASS_BRIGHT, "nav_bag")
	elif story.has("loadout") or bool(story.get("field_rules", false)):
		_add_badge(badges, "启用装备与伤势规则", UiThemeBuilder.BRASS_BRIGHT, "nav_bag")

	var accept_btn := UiThemeBuilder.make_primary_btn("接下委托", "nav_cases", true)
	accept_btn.custom_minimum_size.y = 92.0 if is_port else 68.0
	var ui_id := ui.get_instance_id()
	var accept_id := accept_btn.get_instance_id()
	var started := [false]
	accept_btn.pressed.connect(func() -> void:
		if started[0]:
			return
		started[0] = true
		var ab := instance_from_id(accept_id)
		if ab is Button:
			(ab as Button).disabled = true
		for nid: int in anim_nodes:
			var n := instance_from_id(nid)
			if n is Node:
				UiMotion.kill_motion(n as Node)
		var ui_obj := instance_from_id(ui_id)
		if ui_obj == null:
			return
		UiThemeBuilder.play_ui_sfx(ui_obj, "ui_click")
		var before_modal: Variant = ui_obj.get("_modal")
		if on_start.is_valid():
			on_start.call()
		if before_modal != null and ui_obj.get("_modal") == before_modal and is_instance_valid(before_modal) and ui_obj.has_method("_close_modal"):
			ui_obj.call("_close_modal")
	)
	body.add_child(accept_btn)

	var safe := UiAaaAssets.safe_insets(body, 28.0 if is_port else 12.0, 0.0)
	var foot_pad := Control.new()
	foot_pad.custom_minimum_size.y = maxf(16.0, float(safe.get("bottom", 24.0)))
	foot_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(foot_pad)


static func _add_badge(parent: Container, text: String, fg: Color, icon_name: String) -> void:
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.add_theme_stylebox_override("panel", _get_badge_sb(fg))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pill.add_child(row)

	var tex := UiThemeBuilder.icon_texture(icon_name)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var is_med := UiThemeBuilder.is_color_medallion(icon_name)
		icon.custom_minimum_size = Vector2(22, 22) if is_med else Vector2(18, 18)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.modulate = Color.WHITE if is_med else fg
		row.add_child(icon)

	var lbl := Label.new()
	lbl.text = text
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	lbl.add_theme_font_size_override("font_size", 18)
	row.add_child(lbl)
	parent.add_child(pill)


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
