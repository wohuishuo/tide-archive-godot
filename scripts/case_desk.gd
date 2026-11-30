extends RefCounted

const Followup = preload("res://scripts/followup_case.gd")

const CASES := [
	{"path":"res://cases/night_ferry.json", "art":"ferry_pier", "title":"无人到站", "place":"雾夜渡口", "pitch":"三名证人报出三个时间。潮水抵达前，你能把谁带回岸上？"},
	{"path":"res://cases/glass_negative.json", "art":"glass_shop", "title":"底片里的第四人", "place":"即将歇业的照相馆", "pitch":"全家福明明只有三个人。有人要最后一张照片，也有人要那块玻璃消失。"},
	{"path":"res://cases/quiet_ward.json", "art":"ward_lobby", "title":"病区熄灯以后", "place":"江北疗养所", "pitch":"车队签收了七号床。司机记得那个座位上的东西，是一只绑牢的皮箱。"},
	{"path":"res://cases/zero_echo.json", "art":"echo_arrival", "title":"零点回声", "place":"鹭脊水库", "pitch":"暴雨封路。电台的求救声，比当事人早了十二秒。"},
	{"path":"res://cases/last_signal.json", "art":"lighthouse", "title":"末班潮讯", "place":"海岸旧站", "pitch":"最后一班渡船已经解缆，守灯人周雁却没有来换班。"},
	{"path":"res://cases/thirteenth_bell.json", "art":"bell_square", "title":"第十三声钟", "place":"雾钟镇", "pitch":"钟楼多敲了一下，镇上就少了一个孩子。"},
	{"path":"res://cases/bulltown_revolver.json", "art":"bt_town_board", "title":"爱与左轮诗篇·公牛镇", "place":"公牛镇 · 一九二六年深秋", "pitch":"警局门口贴着无人敢揭的天价悬赏。两辆崭新无泥的黑车与汤姆逊枪声，把你引向矿山深处的献祭排练。"},
	{"path":"res://cases/beneath_ground.json", "art":"bg_blizzard_trail", "title":"地面之下", "place":"北境黑松林 · 一九九八年寒冬", "pitch":"暴雪夜的孤立猎人木屋，女探员腰斩爬出四米深井。下潜三十米，在白霜冷库与枯骨王座间追索百年交易。"},
]

static var _case_ending_cache: Dictionary = {}


static func select_case(ui, index: int = 0) -> void:
	var safe_idx := clampi(index, 0, CASES.size() - 1)
	var entry: Dictionary = CASES[safe_idx]
	var is_port: bool = ui._portrait == true
	var btn_h := 88.0 if is_port else 48.0
	var body: VBoxContainer = ui._open_modal("调查委托（%d 宗）" % CASES.size(), entry.place)
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	body.add_child(tabs)
	for i in CASES.size():
		var tab: Button = ui._button(CASES[i].title, select_case.bind(ui, i), "primary" if i == safe_idx else "quiet")
		tab.custom_minimum_size.y = 68.0 if is_port else 42.0
		tab.add_theme_font_size_override("font_size", 20 if is_port else 16)
		tabs.add_child(tab)
	var cover := TextureRect.new()
	cover.texture = ui._texture(entry.art)
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.custom_minimum_size.y = 240 if is_port else 170
	body.add_child(cover)
	body.add_child(ui._wrap(entry.pitch, ui.INK, 24))
	var accept: Button = ui._button("接下委托 · " + entry.title, ui._open_case.bind(entry.path), "primary")
	accept.custom_minimum_size.y = btn_h
	accept.add_theme_font_size_override("font_size", 24 if is_port else 18)
	body.add_child(accept)
	var cab: Button = ui._button("查看结案柜与鉴赏", endings.bind(ui), "quiet")
	cab.custom_minimum_size.y = btn_h
	cab.add_theme_font_size_override("font_size", 24 if is_port else 18)
	body.add_child(cab)


static func show_slots(ui) -> void:
	UiSaveLoadScreen.show(ui, "both")


static func record_ending(ui) -> void:
	var session: StorySession = ui._session
	var scene := session.current()
	if str(scene.get("ending", "")).is_empty() or bool(scene.get("synthetic", false)) or session.scene_id in ["__fallen", "__lost"]:
		return
	if str(session.story.id).begins_with("followup_") and session.story.get("title") == "潮线复查会":
		if not ui._config.has_section_key("followup_endings",session.scene_id):
			ui._config.set_value("followup_endings",session.scene_id,str(scene.ending))
			ui._settings_pending(true)
		return
	if not bool(session.story.get("bundled_case", false)):
		return
	for item: Dictionary in CASES:
		if item.path.get_file().get_basename() == session.story.id:
			var section: String = "endings/" + session.story.id
			if not ui._config.has_section_key(section, session.scene_id):
				ui._config.set_value(section, session.scene_id, {
					"title": scene.ending, "scene":scene.title, "name":session.investigator.name,
					"steps":session.history.size(), "clues":session.clues.size()
				})
				ui._settings_pending(true)
			return


static func _case_endings_meta(item: Dictionary) -> Dictionary:
	var path := str(item.get("path", ""))
	if _case_ending_cache.has(path):
		return _case_ending_cache[path]
	var parsed := StoryImport.from_path(path)
	if not parsed.ok:
		return {}
	var story: Dictionary = parsed.story
	var ending_ids: Array[String] = []
	for scene: Dictionary in story.get("scenes", []):
		if not str(scene.get("ending", "")).is_empty() and not bool(scene.get("synthetic", false)):
			ending_ids.append(str(scene.id))
	var meta := {"id": str(story.id), "title": str(story.title), "ending_ids": ending_ids}
	_case_ending_cache[path] = meta
	return meta


static func endings(ui) -> void:
	var body: VBoxContainer = ui._open_modal("结案柜", "每种结局收录首次抵达时的调查员和线索数。")
	var is_port: bool = ui._portrait == true
	var btn_h := 88.0 if is_port else 48.0
	var reports := earned_reports(ui)
	if reports.size() >= 2:
		var h_btn: Button = ui._button("召集潮线复查会", hearing.bind(ui,reports), "primary")
		h_btn.custom_minimum_size.y = btn_h
		body.add_child(h_btn)
	else:
		body.add_child(ui._wrap("完成两份不同的核心调查委托后，可带自己的结案记录参加跨案复查会。当前 %d / 2。" % reports.size(), ui.MUTED, 24))
	var gal_btn: Button = ui._button("打开 CG 与剧照鉴赏", UiGallery.show.bind(ui), "quiet")
	gal_btn.custom_minimum_size.y = btn_h
	body.add_child(gal_btn)
	if ui._config.has_section("followup_endings"):
		for id: String in ui._config.get_section_keys("followup_endings"):
			body.add_child(ui._wrap("复查会 · " + str(ui._config.get_value("followup_endings",id)), ui.ACCENT, 24))
	for item: Dictionary in CASES:
		var meta := _case_endings_meta(item)
		if meta.is_empty():
			continue
		var section: String = "endings/" + str(meta["id"])
		var archive: Array = []
		var ending_ids: Array = meta["ending_ids"]
		var total := ending_ids.size()
		for eid: String in ending_ids:
			if ui._config.has_section_key(section, eid):
				archive.append(ui._config.get_value(section, eid))
		body.add_child(ui._label("%s   %d / %d" % [str(meta["title"]), archive.size(), total], 24, ui.ACCENT, true))
		for report: Dictionary in archive:
			body.add_child(ui._wrap("%s · %s\n%s，行动 %d 次，取得 %d 条线索" % [report.title, report.scene, report.name, report.steps, report.clues], ui.INK, 24))
		if archive.is_empty():
			body.add_child(ui._wrap("尚无结案记录", ui.MUTED, 24))
		body.add_child(ui._line())


static func earned_reports(ui) -> Dictionary:
	var cases := {}
	for item: Dictionary in CASES:
		var id: String = item.path.get_file().get_basename()
		if not Followup.CASE_IDS.has(id):
			continue
		var section := "endings/" + id
		if not ui._config.has_section(section):
			continue
		var reports := []
		for ending_id: String in ui._config.get_section_keys(section):
			var saved: Variant = ui._config.get_value(section,ending_id)
			if saved is Dictionary and saved.has_all(["title","name"]):
				reports.append({"case_id":id, "case_title":item.title, "ending_id":ending_id, "ending_title":saved.title, "investigator":saved.name})
		if not reports.is_empty():
			cases[id] = reports
	return cases


static func hearing(ui, reports: Dictionary) -> void:
	var body: VBoxContainer = ui._open_modal("潮线复查会", "每份委托可以提交一份你亲自取得的结案。至少带两份不同委托。")
	var is_port: bool = ui._portrait == true
	var btn_h := 88.0 if is_port else 48.0
	var inputs := {}
	for id: String in reports:
		var records: Array = reports[id]
		body.add_child(ui._label(records[0].case_title, 24, ui.ACCENT, true))
		var picker := OptionButton.new()
		picker.custom_minimum_size.y = btn_h
		picker.add_theme_font_size_override("font_size", 22 if is_port else 17)
		picker.fit_to_longest_item = false
		picker.add_item("这次不提交")
		for report: Dictionary in records:
			picker.add_item("%s · %s" % [report.ending_title,report.investigator])
		picker.select(1)
		body.add_child(picker)
		inputs[id] = picker
	var notice: Label = ui._wrap("", ui.DANGER, 24)
	body.add_child(notice)
	var go_btn: Button = ui._button("把选好的记录带到会场", func():
		var selected := []
		for id: String in inputs:
			var index: int = inputs[id].selected - 1
			if index >= 0:
				selected.append(reports[id][index])
		var result := Followup.build(selected)
		if result.ok:
			ui._show_investigators(result.story)
		else:
			notice.text = result.error
	, "primary")
	go_btn.custom_minimum_size.y = btn_h
	body.add_child(go_btn)
	var ret_btn: Button = ui._button("回结案柜", endings.bind(ui))
	ret_btn.custom_minimum_size.y = btn_h
	body.add_child(ret_btn)


static func evidence(ui) -> void:
	var s: StorySession = ui._session
	var is_port: bool = ui._portrait == true
	var btn_h := 88.0 if is_port else 48.0
	var body: VBoxContainer = ui._open_modal("证据桌", str(s.story.title))
	for contact: Dictionary in s.story.get("contacts", []):
		body.add_child(ui._wrap("%s · 信任 %+d" % [contact.name, int(s.trust.get(contact.id, 0))], ui.ACCENT, 24))
	if not s.story.get("contacts", []).is_empty():
		body.add_child(ui._line())
	for d: Dictionary in s.story.get("deductions", []):
		var info := s.deduction_info({"deduce":d.id})
		body.add_child(ui._label(d.title, 24, ui.INK, true))
		var matched := 0
		for clue: String in d.requires_all:
			if s.clues.has(clue):
				matched += 1
				body.add_child(ui._wrap("✓ " + clue, ui.GOOD, 24))
		if info.completed:
			body.add_child(ui._wrap(d.text, ui.ACCENT, 24))
		elif matched == d.requires_all.size():
			var at_scene := false
			var choices: Array = s.current().choices
			for i in choices.size():
				if choices[i].get("deduce", "") == d.id and s.available(choices[i]):
					var d_btn: Button = ui._button(choices[i].label, ui._choose_evidence.bind(i), "primary")
					d_btn.custom_minimum_size.y = btn_h
					body.add_child(d_btn)
					at_scene = true
					break
			if not at_scene:
				body.add_child(ui._wrap("材料已齐。在调查中找到可核对这些材料的位置。", ui.ACCENT, 24))
		else:
			body.add_child(ui._wrap("现有证据 %d / %d" % [matched, d.requires_all.size()], ui.MUTED, 24))
		body.add_child(ui._line())
	body.add_child(ui._label("带回的证物", 24, ui.INK, true))
	for clue: String in s.clues:
		body.add_child(ui._wrap(clue, ui.ACCENT, 24))
	if s.clues.is_empty():
		body.add_child(ui._wrap("调查现场或与证人交谈后，线索会出现在这里。", ui.MUTED, 24))
	var route_btn: Button = ui._button("查看走过的路线", route.bind(ui))
	route_btn.custom_minimum_size.y = btn_h
	body.add_child(route_btn)


static func route(ui) -> void:
	var s: StorySession = ui._session
	var body: VBoxContainer = ui._open_modal("来时的路", "按到访顺序记录。重复经过的地点会合并，岔路保留在调查笔记中。")
	var order: Array[String] = []
	var visits := {}
	var lookup := {}
	for scene: Dictionary in s.story.scenes:
		lookup[scene.id] = scene
	var ids := PackedStringArray()
	for action: Dictionary in s.history:
		ids.append(action.scene_id)
	ids.append(s.scene_id)
	for id in ids:
		if not visits.has(id):
			order.append(id)
		visits[id] = int(visits.get(id, 0)) + 1
	for id in order:
		var scene: Dictionary = lookup[id]
		var label := "%s · %s" % [scene.get("place",""), scene.title]
		if visits[id] > 1:
			label += "  ×%d" % int(visits[id])
		if id == s.scene_id:
			label += "  ← 现在"
		body.add_child(ui._wrap(label, ui.ACCENT if id == s.scene_id else ui.INK, 24))
	var back_btn: Button = ui._button("返回证据桌", evidence.bind(ui))
	back_btn.custom_minimum_size.y = 88.0 if ui._portrait == true else 48.0
	body.add_child(back_btn)
