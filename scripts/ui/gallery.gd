class_name UiGallery
extends RefCounted
## CG Gallery & Ending Archive viewer integrated with the CaseDesk and Pause Menu.

const CaseDesk = preload("res://scripts/case_desk.gd")

const CG_CATALOG := [
	{"id": "bg_cg_cabin_hole", "title": "木屋深井边缘", "case_id": "beneath_ground", "case_title": "地面之下"},
	{"id": "bg_cg_butcher_freezer", "title": "白霜冷库屠夫", "case_id": "beneath_ground", "case_title": "地面之下"},
	{"id": "bg_cg_king_ambush", "title": "枯骨王座强袭", "case_id": "beneath_ground", "case_title": "地面之下"},
	{"id": "bt_cg_campfire_shadows", "title": "荒原篝火错影", "case_id": "bulltown_revolver", "case_title": "爱与左轮诗篇·公牛镇"},
	{"id": "bt_cg_bone_regrowth", "title": "暗纹弹药与再生", "case_id": "bulltown_revolver", "case_title": "爱与左轮诗篇·公牛镇"},
	{"id": "bt_cg_climax_rift", "title": "蓝光熔轨与裂隙", "case_id": "bulltown_revolver", "case_title": "爱与左轮诗篇·公牛镇"},
	{"id": "bell_ritual", "title": "钟楼暗铸仪式", "case_id": "thirteenth_bell", "case_title": "第十三声钟"},
	{"id": "bell_dawn", "title": "雾散钟楼破晓", "case_id": "thirteenth_bell", "case_title": "第十三声钟"},
	{"id": "ferry_bell", "title": "渡口雾夜铜铃", "case_id": "night_ferry", "case_title": "无人到站"},
	{"id": "glass_print", "title": "底片显影时刻", "case_id": "glass_negative", "case_title": "底片里的第四人"},
	{"id": "echo_basin", "title": "水库闸墩夜雨", "case_id": "zero_echo", "case_title": "零点回声"},
	{"id": "ward_roof", "title": "疗养所天台晨光", "case_id": "quiet_ward", "case_title": "病区熄灯以后"},
]


static func unlock_cg(ui: Object, cg_id: String) -> void:
	if ui == null:
		return
	var clean := cg_id.strip_edges()
	if clean.is_empty() or clean == "clear":
		return
	var cfg: Variant = ui.get("_config")
	if not cfg is ConfigFile:
		return
	var config := cfg as ConfigFile
	if not config.has_section_key("gallery_cgs", clean):
		config.set_value("gallery_cgs", clean, Time.get_datetime_string_from_system(false, true).left(16))
		if ui.has_method("_settings_pending"):
			ui.call("_settings_pending", true)


static func unlocked_cg_count(ui: Object) -> int:
	if ui == null:
		return 0
	var cfg: Variant = ui.get("_config")
	if not cfg is ConfigFile:
		return 0
	var config := cfg as ConfigFile
	var count := 0
	for item: Dictionary in CG_CATALOG:
		if config.has_section_key("gallery_cgs", str(item["id"])):
			count += 1
	return count


static func show(ui: Object) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var cfg: Variant = ui.get("_config")
	var config: ConfigFile = cfg as ConfigFile if cfg is ConfigFile else null
	var unlocked_count := unlocked_cg_count(ui)
	var body: VBoxContainer = ui.call("_open_modal", "CG 与结局鉴赏", "已解锁 CG %d / %d  ·  结案纪录按委托分别收录" % [unlocked_count, CG_CATALOG.size()])
	if body == null:
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var btn_h := 88.0 if is_port else 52.0

	var cabinet_btn: Button = ui.call("_button", "打开完整结案柜 · 跨案复查会", CaseDesk.endings.bind(ui), "primary")
	cabinet_btn.custom_minimum_size.y = btn_h
	body.add_child(cabinet_btn)

	body.add_child(ui.call("_label", "剧照与 CG 鉴赏", 24, UiThemeBuilder.BRASS_BRIGHT, true))

	var grid := GridContainer.new()
	grid.columns = 1 if is_port else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)

	for item: Dictionary in CG_CATALOG:
		var cid := str(item["id"])
		var title := str(item["title"])
		var case_title := str(item["case_title"])
		var is_unlocked := config != null and config.has_section_key("gallery_cgs", cid)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#121017eb"), UiThemeBuilder.BRASS if is_unlocked else UiThemeBuilder.BRASS_DIM, 1, 6, 12, 12))
		grid.add_child(card)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 8)
		card.add_child(col)

		if is_unlocked and ui.has_method("_texture"):
			var pic := TextureRect.new()
			pic.texture = ui.call("_texture", cid) as Texture2D
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.custom_minimum_size.y = 180 if is_port else 150
			col.add_child(pic)
		else:
			var locked_box := PanelContainer.new()
			locked_box.custom_minimum_size.y = 110
			locked_box.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#09080c"), Color("#2c2520"), 1, 4, 12, 12))
			var lock_lbl := Label.new()
			lock_lbl.text = "尚未解锁 · 推进《%s》剧情后收录" % case_title
			lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
			lock_lbl.add_theme_font_size_override("font_size", 24)
			locked_box.add_child(lock_lbl)
			col.add_child(locked_box)

		var caption: Label = ui.call("_wrap", "%s · %s" % [title, case_title], UiThemeBuilder.PARCHMENT if is_unlocked else UiThemeBuilder.MUTED, 24)
		col.add_child(caption)

		if is_unlocked:
			var view_btn: Button = ui.call("_button", "全屏鉴赏 · " + title, _preview_cg.bind(ui, cid, title, case_title), "quiet")
			view_btn.custom_minimum_size.y = btn_h
			col.add_child(view_btn)

	body.add_child(ui.call("_line"))
	body.add_child(ui.call("_label", "各案结局收录总览", 24, UiThemeBuilder.BRASS_BRIGHT, true))
	for case_item: Dictionary in CaseDesk.CASES:
		var meta := CaseDesk._case_endings_meta(case_item)
		if meta.is_empty():
			continue
		var section := "endings/" + str(meta["id"])
		var ending_ids: Array = meta.get("ending_ids", [])
		var found_titles: PackedStringArray = []
		if config != null:
			for eid: String in ending_ids:
				if config.has_section_key(section, eid):
					var rec: Variant = config.get_value(section, eid)
					if rec is Dictionary:
						found_titles.append(str((rec as Dictionary).get("title", eid)))
		var summary_text := "%s（%d / %d）：%s" % [
			str(meta["title"]),
			found_titles.size(),
			ending_ids.size(),
			"、".join(found_titles) if not found_titles.is_empty() else "尚未抵达结局",
		]
		body.add_child(ui.call("_wrap", summary_text, UiThemeBuilder.PARCHMENT if not found_titles.is_empty() else UiThemeBuilder.MUTED, 24))


static func _preview_cg(ui: Object, cg_id: String, title: String, case_title: String) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var body: VBoxContainer = ui.call("_open_modal", title, case_title)
	if body == null:
		return
	if ui.has_method("_texture"):
		var pic := TextureRect.new()
		pic.texture = ui.call("_texture", cg_id) as Texture2D
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size.y = 420 if ui.get("_portrait") == true else 340
		body.add_child(pic)
	var back_btn: Button = ui.call("_button", "返回鉴赏柜", show.bind(ui), "primary")
	back_btn.custom_minimum_size.y = 88.0 if ui.get("_portrait") == true else 52.0
	body.add_child(back_btn)
