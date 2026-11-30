class_name UiBriefingCard
extends RefCounted
## Ornate case briefing dossier modal with starting sanity, time limit, loadout badges, and >=88px portrait CTA.


static func show(ui: Object, story: Dictionary, on_start: Callable) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		if on_start.is_valid():
			on_start.call()
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var title := str(story.get("title", "未命名委托"))
	var subtitle := str(story.get("subtitle", story.get("place", ""))).strip_edges()
	var body: VBoxContainer = ui.call("_open_modal", "委托简报 · " + title, subtitle)
	if body == null:
		return

	var art_id := str(story.get("art", ""))
	if art_id.is_empty():
		var scenes_var: Variant = story.get("scenes", [])
		if scenes_var is Array and not (scenes_var as Array).is_empty() and (scenes_var as Array)[0] is Dictionary:
			art_id = str(((scenes_var as Array)[0] as Dictionary).get("art", ""))
	if not art_id.is_empty() and ui.has_method("_texture"):
		var tex := ui.call("_texture", art_id) as Texture2D
		if tex != null:
			var cover_frame := PanelContainer.new()
			cover_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cover_frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(UiThemeBuilder.INK_BLACK, UiThemeBuilder.BRASS, 1, 3, 2, 2))
			body.add_child(cover_frame)
			var cover := TextureRect.new()
			cover.texture = tex
			cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			cover.custom_minimum_size.y = 200 if is_port else 175
			cover_frame.add_child(cover)

	var dossier := PanelContainer.new()
	dossier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier.add_theme_stylebox_override("panel", UiThemeBuilder.panel_box("paper"))
	body.add_child(dossier)

	var dossier_col := VBoxContainer.new()
	dossier_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier_col.add_theme_constant_override("separation", 10)
	dossier.add_child(dossier_col)

	var heading := Label.new()
	heading.text = title
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	heading.add_theme_font_size_override("font_size", 26)
	var serif := UiThemeBuilder.ui_font(ui, true)
	if serif != null:
		heading.add_theme_font_override("font", serif)
	dossier_col.add_child(heading)

	var briefing_text := str(story.get("briefing", "")).strip_edges()
	if briefing_text.is_empty():
		briefing_text = str(story.get("description", "")).strip_edges()
	if briefing_text.is_empty():
		briefing_text = "卷宗内未附额外简报。进入现场后留意线索与时间节点。"

	var prose := Label.new()
	prose.text = briefing_text
	prose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prose.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	prose.add_theme_font_size_override("font_size", 24 if is_port else 20)
	dossier_col.add_child(prose)

	var badges := HFlowContainer.new()
	badges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badges.add_theme_constant_override("h_separation", 8)
	badges.add_theme_constant_override("v_separation", 6)
	dossier_col.add_child(badges)

	var start_san := int(story.get("starting_sanity", 100))
	_add_badge(badges, "初始理智 %d" % start_san, UiThemeBuilder.SAN_PURPLE.lightened(0.38), Color("#1b1322"), "san")

	if story.has("clock_start"):
		_add_badge(badges, "起始时刻 %s" % str(story.get("clock_start")), UiThemeBuilder.BRASS_BRIGHT, Color("#1b1710"), "clock")

	if story.has("time_limit"):
		_add_badge(badges, "调查时限 %d 分钟" % int(story.get("time_limit", 0)), UiThemeBuilder.BRASS_BRIGHT, Color("#1b1710"), "clock")

	if story.has("pack_slots"):
		_add_badge(badges, "装备与随身包 %d 格" % int(story.get("pack_slots", 0)), UiThemeBuilder.TEAL.lightened(0.45), Color("#101f21"), "gear")
	elif story.has("loadout") or bool(story.get("field_rules", false)):
		_add_badge(badges, "启用装备与伤势规则", UiThemeBuilder.TEAL.lightened(0.45), Color("#101f21"), "gear")

	var accept_btn := Button.new()
	accept_btn.text = "接下委托"
	accept_btn.custom_minimum_size.y = 88.0 if is_port else 52.0
	accept_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accept_btn.add_theme_font_size_override("font_size", 24 if is_port else 18)
	UiThemeBuilder.style_button(accept_btn, "primary", 16, 10)
	accept_btn.pressed.connect(func() -> void:
		UiThemeBuilder.play_ui_sfx(ui, "ui_click")
		var before_modal: Variant = ui.get("_modal")
		if on_start.is_valid():
			on_start.call()
		if before_modal != null and ui.get("_modal") == before_modal and is_instance_valid(before_modal) and ui.has_method("_close_modal"):
			ui.call("_close_modal")
	)
	body.add_child(accept_btn)


static func _add_badge(parent: HFlowContainer, text: String, fg: Color, bg: Color, icon_name: String) -> void:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(bg, fg.darkened(0.25), 1, 4, 10, 5))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	pill.add_child(row)

	var tex := UiThemeBuilder.icon_texture(icon_name)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(16, 16)
		row.add_child(icon)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", fg)
	lbl.add_theme_font_size_override("font_size", 16)
	row.add_child(lbl)
	parent.add_child(pill)
