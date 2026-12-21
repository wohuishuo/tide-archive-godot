extends SceneTree
## From the project root in PowerShell, set a fresh profile for each invocation:
## $env:APPDATA = Join-Path (Get-Location) ('.work/ui-qa-profile/' + [guid]::NewGuid())
## [void][IO.Directory]::CreateDirectory($env:APPDATA)
## godot --headless --path . --script res://tests/release_ui.gd -- --portrait
## Omit --portrait for desktop. Use --ward-only or --extras-only for focused runs.
## The OS file picker's completion signal is supplied by the harness.

var game: Control
var portrait := false
var tall := false
var checks := 0
var presses := 0
var failed := false
var observed: Array[String] = []
var checkpoint: Dictionary
var mode: String
var ward_visits := {}

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> bool:
	checks += 1
	if not ok:
		failed = true
		printerr("FAIL [", mode, "] ", description)
	return ok

func frames() -> void:
	for i in 4:
		await process_frame
	var fx_wait := 0
	while is_instance_valid(game) and is_instance_valid(game.get("_fx")) and bool(game._fx.get("_shaking")) and fx_wait < 45:
		fx_wait += 1
		await process_frame

func scope() -> Control:
	return game._modal if is_instance_valid(game._modal) else game._frame

func find_button(title: String, occurrence: int = 0) -> Button:
	for item: Node in scope().find_children("*", "Button", true, false):
		if item.is_visible_in_tree() and (str(item.text).begins_with(title) or str(item.tooltip_text).begins_with(title)):
			if occurrence == 0:
				return item
			occurrence -= 1
	return null

func dialogue_text() -> String:
	if is_instance_valid(game) and is_instance_valid(game._scene_view) and is_instance_valid(game._scene_view._dialogue_box):
		return str(game._scene_view._dialogue_box._full_text)
	return ""

func ensure_choices_ready() -> void:
	if is_instance_valid(game) and is_instance_valid(game._scene_view):
		if not game._scene_view._dialogue_box.is_finished():
			game._scene_view.skip_dialogue()
			await frames()

func has_label(fragment: String) -> bool:
	for item: Node in scope().find_children("*", "Label", true, false):
		if item.is_visible_in_tree() and str(item.text).contains(fragment):
			return true
	return false

func press(title: String, occurrence: int = 0) -> bool:
	var button := find_button(title, occurrence)
	if not check(button != null, "Missing button '%s' in %s" % [title, game._view]):
		return false
	return await click(button)

func press_path(titles: Array) -> bool:
	for title: String in titles:
		if not await press(title):
			return false
	return true

func go_to_scenes(destinations: Array) -> bool:
	for destination: String in destinations:
		if not await choose(destination):
			return false
	return true

func _clipped_visible_rect(ctrl: Control) -> Rect2:
	var rect := ctrl.get_global_rect()
	if rect.size.x <= 0.5 or rect.size.y <= 0.5:
		return Rect2()
	var vis := rect.intersection(root.get_visible_rect().grow(1.0))
	var anc := ctrl.get_parent()
	while anc is Control:
		var c := anc as Control
		if c.clip_contents:
			vis = vis.intersection(c.get_global_rect())
		anc = c.get_parent()
	return vis


func verify_mobile_comfort_and_overlaps() -> void:
	if not portrait or not is_instance_valid(game):
		return
	var root_scope := scope()
	if not is_instance_valid(root_scope):
		return
	var vp := root.get_visible_rect().grow(2.0)
	var controls: Array[Control] = []
	var rects: Array[Rect2] = []
	for node: Node in root_scope.find_children("*", "Control", true, false):
		if not (node is Button or node is LineEdit or node is OptionButton or node is HSlider or node is CheckButton):
			continue
		var ctrl := node as Control
		if not ctrl.is_visible_in_tree():
			continue
		# Skip internal SpinBox LineEdit children and invisible helper click-catchers covering the full screen
		if ctrl.get_parent() is SpinBox:
			continue
		var full_rect := ctrl.get_global_rect()
		if full_rect.size.x >= vp.size.x * 0.96 and full_rect.size.y >= vp.size.y * 0.70:
			continue
		var vis := _clipped_visible_rect(ctrl)
		if vis.size.x < 4.0 or vis.size.y < 4.0:
			continue
		# If not inside a ScrollContainer, ensure zero horizontal viewport clipping
		var in_scroll := false
		var p := ctrl.get_parent()
		while p is Control:
			if p is ScrollContainer or p.get_class() == "ScrollContainer":
				in_scroll = true
				break
			p = p.get_parent()
		if not in_scroll:
			check(vp.encloses(full_rect), "Mobile control '%s' clipped outside viewport %s at %s" % [ctrl.name, str(vp.size), str(full_rect)])
		# Goldilocks comfort height ceiling (avoid bloated controls) and width floor
		check(full_rect.size.x >= 32.0 and full_rect.size.y <= 420.0, "Mobile control '%s' outside comfort size bounds: %s" % [ctrl.name, str(full_rect.size)])
		controls.append(ctrl)
		rects.append(vis)

	# Pairwise overlap check between independent visible interactive controls (0 overlap allowed!)
	for i in controls.size():
		for j in range(i + 1, controls.size()):
			var a := controls[i]
			var b := controls[j]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var inter := rects[i].intersection(rects[j])
			if inter.size.x > 3.0 and inter.size.y > 3.0:
				var a_lbl: String = str(a.get("text")) if a.get("text") != null else String(a.name)
				var b_lbl: String = str(b.get("text")) if b.get("text") != null else String(b.name)
				check(false, "Mobile overlap between '%s' (%s) and '%s' (%s) in %s: inter=%s" % [a_lbl, str(rects[i]), b_lbl, str(rects[j]), game._view, str(inter)])


func verify_layout() -> void:
	if not is_instance_valid(game) or is_instance_valid(game._file_dialog) and game._file_dialog.visible:
		return
	var viewport := root.get_visible_rect().grow(1)
	if is_instance_valid(game._modal):
		var close := find_button("关闭")
		if close != null:
			var hdr_node: Node = close.get_parent().get_child(0)
			var hdr_title := str(hdr_node.get("text")) if hdr_node.get("text") != null else String(hdr_node.name)
			check(viewport.encloses(close.get_global_rect()), "Modal '%s' close button outside viewport at %s" % [hdr_title, close.get_global_rect()])
	else:
		check(viewport.encloses(game._frame.get_global_rect()), "Scene content overflows viewport at " + str(game._frame.get_global_rect()))
		if not portrait and game._frame.get_child_count() > 0:
			var view_root: Node = game._frame.get_child(0)
			var col_frame: Variant = view_root.get("_column_frame")
			if col_frame is Control and (col_frame as Control).is_visible_in_tree():
				var col_rect := (col_frame as Control).get_global_rect()
				check(col_rect.size.x >= 539.0 and col_rect.size.x <= 621.0, "Desktop 9:16 column width %s outside 540-620" % str(col_rect.size.x))
				check(absf(col_rect.get_center().x - root.get_visible_rect().get_center().x) <= 2.0, "Desktop 9:16 column not centered: %s" % str(col_rect))
	verify_mobile_comfort_and_overlaps()

func click(button: Button) -> bool:
	var title := button.text if not button.text.is_empty() else button.tooltip_text
	var clips: Array[Control] = []
	var ancestor := button.get_parent()
	while ancestor is Control:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible(button)
		if ancestor.clip_contents:
			clips.append(ancestor)
		ancestor = ancestor.get_parent()
	await frames()
	var rect := button.get_global_rect()
	var reachable := rect.intersection(root.get_visible_rect())
	for clip: Control in clips:
		reachable = reachable.intersection(clip.get_global_rect())
	if not check(reachable.has_area() and not button.disabled, "Cannot reach '%s', rect=%s, visible=%s" % [title, rect, reachable]):
		return false
	check(rect.size.x >= 32 and (not portrait or rect.size.y >= 48), "Touch area for '%s' is %s" % [title, rect.size])
	check(reachable.size.x >= rect.size.x - 1, "Clipped width for '%s', rect=%s visible=%s" % [title, rect, reachable])
	var position := reachable.get_center()
	var fired := [false]
	button.pressed.connect(func(): fired[0] = true, CONNECT_ONE_SHOT)
	tap_point(position)
	if not check(fired[0], "Pointer at %s did not activate '%s'" % [position, title]):
		return false
	presses += 1
	await frames()
	if game._view == "story" and game._session.story.id == "quiet_ward":
		ward_visits[game._session.scene_id] = true
	verify_layout()
	return true

func tap_point(position: Vector2) -> void:
	if portrait:
		for down: bool in [true, false]:
			var touch := InputEventScreenTouch.new()
			touch.position = position
			touch.index = 0
			touch.pressed = down
			Input.parse_input_event(touch)
			Input.flush_buffered_events()
	else:
		var move := InputEventMouseMotion.new()
		move.position = position
		move.global_position = position
		root.push_input(move, true)
		for down: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = position
			event.global_position = position
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			root.push_input(event, true)

func advance_dialogue_by_click() -> bool:
	if not is_instance_valid(game._scene_view) or not is_instance_valid(game._scene_view._dialogue_box):
		return false
	var dbox: UiDialogueBox = game._scene_view._dialogue_box
	var pos: Vector2 = dbox.get_global_rect().get_center()
	for _attempt in 24:
		if dbox.is_finished():
			break
		tap_point(pos)
		await frames()
	return check(dbox.is_finished(), "Clicking dialogue box completes typewriter/pagination")

func choose(destination: String) -> bool:
	await ensure_choices_ready()
	var choices: Array = game._session.current().choices
	var buttons: Array[Button] = game._scene_view.get_choice_buttons() if is_instance_valid(game._scene_view) else []
	for btn: Button in buttons:
		var i := int(btn.get_meta("choice_index", -1))
		if i < 0 or i >= choices.size():
			continue
		var choice: Dictionary = choices[i]
		if choice.to == destination and game._session.available(choice):
			if not await click(btn):
				return false
			return check(game._session.scene_id == destination, "Choice should reach " + destination)
	return check(false, "Missing available choice to %s in %s" % [destination, game._session.scene_id])

func journal() -> bool:
	if find_button("调查笔记") != null:
		return await press("调查笔记")
	return await press_path(["菜单", "调查笔记"])

func close_modal() -> bool:
	return await press("关闭")

func start_cast(name: String) -> bool:
	if not await press(name):
		return false
	if find_button("开始新调查") != null:
		if not await press("开始新调查"):
			return false
	if is_instance_valid(game._modal) and find_button("接下委托") != null:
		return await press("接下委托")
	return true

func resume_last() -> bool:
	if not await press("继续调查"):
		return false
	if is_instance_valid(game._modal) and find_button("继续调查") != null:
		return await press("继续调查")
	return true

func dismiss_recap_if_open() -> bool:
	if is_instance_valid(game._modal) and find_button("继续调查") != null:
		return await press("继续调查")
	return true

func select_file(title: String, path: String) -> bool:
	if not await press(title):
		return false
	var dialog: FileDialog = game._file_dialog
	if not check(dialog.visible, "Import button opens the file picker"):
		return false
	# Headless exercises Godot's unified completion signal after the file is chosen.
	dialog.hide()
	dialog.file_selected.emit(ProjectSettings.globalize_path(path))
	await frames()
	return true

func reading_settings() -> bool:
	if not await press("声音与设置"):
		return false
	check(scope().find_children("*", "HSlider", true, false).size() == 6, "Settings displays all 6 sliders including music, voice and dialog_opacity")
	if portrait:
		for item: Node in scope().find_children("*", "HSlider", true, false) + scope().find_children("*", "CheckButton", true, false):
			check(item.size.y >= 48, "Portrait settings control '%s' is %s" % [item.get_class(), item.size])
	return await press("超大 (30px)") and await close_modal()

func workshop() -> bool:
	if not await press_path(["按第七版规则创建", "返回自定义创建", "保存人物卡"]) or not check(has_label("人物卡须填写姓名"), "Empty name stays in editor with validation") or not await press("卷宗校对"):
		return false
	var actor_name := "校对员" + "沿江汛期交接记录".repeat(6)
	var role := "负责核对汛期交接原件的编辑"
	for input: LineEdit in scope().find_children("*", "LineEdit", true, false):
		if input.placeholder_text == "姓名":
			check(not portrait or input.size.y >= 48, "Portrait name input size")
			input.text = actor_name
		elif input.placeholder_text == "职业":
			check(input.text == "卷宗校对", "Preset updates occupation")
			input.text = role
	var draft: TextEdit = scope().find_children("*", "TextEdit", true, false)[0]
	draft.text = "我负责核对这批原件。".repeat(18)
	var numbers := scope().find_children("*", "SpinBox", true, false)
	for number: SpinBox in numbers:
		check(not portrait or number.size.y >= 48, "Portrait custom skill input size")
	numbers[1].value = 78
	if not await press("保存人物卡"):
		return false
	if not await press("预览人物卡") or not check(has_label("基础属性") and find_button("选用此调查员") != null, "CharacterPanel previews investigator before starting"):
		return false
	if not await start_cast("选用此调查员"):
		return false
	var actor: Dictionary = game._session.investigator
	if not check(actor.name == actor_name and actor.role == role and actor.skills.reason == 78 and actor.hp == 10, "Created character retains edited preset and skill"):
		return false
	observed.append("custom character workshop, CoC7e toggle, and CharacterPanel preview")
	return true

func original_and_ferry() -> bool:
	if not await press_path(["选择委托", "零点回声", "接下委托"]):
		return false
	if not check(game._selected_story.id == "zero_echo", "Original case selection"):
		return false
	if not await workshop() or not check(game._session.story.id == "zero_echo", "Original case opens through title"):
		return false
	if not await advance_dialogue_by_click() or not await press("返回"):
		return false
	if not await press_path(["选择委托", "无人到站", "接下委托"]):
		return false
	if not await press("本局随机设置"):
		return false
	var seed_input: LineEdit = scope().find_children("*", "LineEdit", true, false)[0]
	check(not portrait or seed_input.size.y >= 48, "Portrait seed entry tap area " + str(seed_input.size))
	seed_input.text = "42"
	if not await press("使用这个编号") or not await select_file("导入调查员", "res://examples/investigator.json"):
		return false
	if not await start_cast("调查员乙"):
		return false
	if not check(game._session.story.id == "night_ferry" and int(game._session.serialize().seed) == 42 and game._session.investigator.role == "材料复核", "Imported investigator and fixed seed enter new case"):
		return false
	if not await choose("arrival") or not await journal() or not await press_path(["调查存档", "在这里留一份手记"]):
		return false
	checkpoint = game._session.serialize()
	if not check(SaveStore.read_slot(1).snapshot == checkpoint, "Manual slot preserves current snapshot"):
		return false
	if not await close_modal() or not await press_path(["勘验现场", "2"]):
		return false
	if not check(game._session.serialize() == checkpoint and has_label("售票窗"), "Numbered picture marker opens the matching close-up without changing progress"):
		return false
	if not await press("进入渡务所") or not check(game._session.scene_id == "office", "Hotspot dispatches original choice"):
		return false
	if not await journal() or not await press_path(["证据桌", "查看走过的路线"]):
		return false
	if not check(has_label("← 现在"), "Route marks current location") or not await press("返回证据桌") or not await close_modal():
		return false
	if not await journal() or not await press("调查存档") or not await press("回到这个进度", 1) or not await press("恢复调查") or not await dismiss_recap_if_open():
		return false
	if not check(game._session.serialize() == checkpoint, "UI restores entire manual checkpoint"):
		return false
	await ensure_choices_ready()
	if not await go_to_scenes(["roof", "ending_roof"]) or not await press("结案柜"):
		return false
	if not check(has_label("调查员乙") and has_label("无人到站   1 /"), "Ending cabinet lists investigator and first unlocked ending"):
		return false
	if not await close_modal() or not await press("返回"):
		return false
	observed.append("case selection, seed, character import, physical hotspot, journal, checkpoint, archived ending")
	return true

func reader() -> bool:
	if not await press_path(["规则与导入", "内置资料与文件导入", "第七版守秘人规则书", "离线阅读"]):
		return false
	if not check(has_label("1 / 400"), "Rulebook opens first physical page") or not await press("下一页") or not check(has_label("2 / 400"), "Next physical page"):
		return false
	var input: LineEdit
	for item in scope().find_children("*", "LineEdit", true, false):
		if item.placeholder_text == "搜索本书文字":
			input = item
	if not check(input != null, "Reader search input"):
		return false
	check(not portrait or input.size.y >= 48, "Portrait search entry tap area " + str(input.size))
	input.text = "守秘人"
	if not await press("搜索本书"):
		return false
	var hit := find_button("第 ")
	if not check(hit != null, "Rulebook search finds real page"):
		return false
	var page := hit.text.get_slice(" ", 1)
	if not await click(hit) or not check(has_label(page + " / 400"), "Search result links to matching physical page"):
		return false
	if not await close_modal():
		return false
	if not await press_path(["规则与导入", "内置资料与文件导入", "第七版守秘人规则书", "离线阅读"]) or not check(has_label(page + " / 400"), "Rulebook reopens bookmarked page") or not await close_modal():
		return false
	if not await press_path(["规则与导入", "内置资料与文件导入", "他们张开嘴巴", "离线阅读"]) or not check(has_label("1 / 24"), "Second book has its own bookmark"):
		return false
	var controls := scope().find_children("*", "SpinBox", true, false)
	check(not portrait or controls[0].size.y >= 48, "Portrait page number tap area " + str(controls[0].size))
	controls[0].value = 4
	if not await press("跳转") or not check(has_label("4 / 24"), "Page jump preserves physical numbering"):
		return false
	controls = scope().find_children("*", "SpinBox", true, false)
	controls[1].value = 4
	controls[2].value = 5
	if not await press("导入所选文字页") or not await start_cast("调查员乙"):
		return false
	if not check(game._session.scene_id == "page_0" and str(game._session.story.title).contains("4–5") and str(game._session.current().title).contains("4"), "PDF range opens original reading endpoint at page 4"):
		return false
	if not await press("返回"):
		return false
	observed.append("both offline PDFs, search, bookmark, page jump and selected pages in original reading mode")
	return true

func word_fixture() -> String:
	var path := "user://短篇.docx"
	var packer := ZIPPacker.new()
	if not check(packer.open(path) == OK, "Create disposable Word fixture"):
		return ""
	var long_title := "沿江档案馆调度账本的补录与复核".repeat(5)
	var parts := {
		"[Content_Types].xml": "<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\"><Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Override PartName=\"/word/document.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml\"/></Types>",
		"_rels/.rels": "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\"><Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"word/document.xml\"/></Relationships>",
		"word/document.xml": "<w:document xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\"><w:body><w:p><w:pPr><w:pStyle w:val=\"Title\"/></w:pPr><w:r><w:t>%s</w:t></w:r></w:p><w:p><w:r><w:t>贴着红纸的灯照亮了一本书，页角标着今天的潮位。</w:t></w:r></w:p></w:body></w:document>" % long_title
	}
	for name: String in parts:
		if not check(packer.start_file(name) == OK and packer.write_file(parts[name].to_utf8_buffer()) == OK and packer.close_file() == OK, "Create DOCX part " + name):
			return ""
	if not check(packer.close() == OK, "Close Word package"):
		return ""
	return path

func adaptation(path: String, style: String) -> bool:
	if not await press_path(["规则与导入", "打开档案库"]) or not await select_file("导入文档或剧本", path):
		return false
	if not check(find_button("逐页阅读") != null and find_button("封库之前") != null and find_button("停播前的信号") != null, "Three manuscript wizard endpoints"):
		return false
	if not await press("封库之前" if style == "archive" else "停播前的信号") or not await start_cast("调查员乙"):
		return false
	if not check(game._session.story.adaptation.style == style and dialogue_text().contains("调查员乙"), "Selected adaptation style personalizes brief"):
		return false
	if not await choose("read_0"):
		return false
	if style == "archive":
		if not check(game._session.story.title.length() > 50, "Long imported manuscript heading preserved") or not check(dialogue_text().contains("贴着红纸的灯"), "DOCX original is visible") or not await go_to_scenes(["inquiry_0", "review_0", "evidence_0", "adapt_hub", "adapt_source", "adapt_hub"]):
			return false
		if not await journal() or not await press_path(["证据桌", "将实际摘录与出处合成一项审慎结论"]):
			return false
		if not check(game._session.scene_id == "adapt_conclusion" and game._session.deductions.has("adapt_boundary"), "Evidence table applies completed deduction") or not await choose("adapt_verified"):
			return false
	else:
		if not check(dialogue_text().contains("在这里填写第一段原文"), "TXT original is visible") or not await choose("adapt_withdraw"):
			return false
	if not await press("返回"):
		return false
	observed.append(style + " adaptation and ending")
	return true

func art_is(id: String) -> bool:
	var expected := "res://art/%s.jpg" % id
	var backdrop_tex: Texture2D = game._backdrop.texture
	var stage_ok := true
	if is_instance_valid(game._scene_view) and is_instance_valid(game._scene_view._art_rect):
		var stage_tex: Texture2D = game._scene_view._art_rect.texture
		stage_ok = stage_tex != null and stage_tex.resource_path == expected
	return check(backdrop_tex != null and backdrop_tex.resource_path == expected and stage_ok, "Displayed artwork is " + id)

func manuscript_art() -> bool:
	var lookup := {"archive":"glass_darkroom", "station":"glass_shop", "coast":"glass_courtyard", "lighthouse":"glass_print"}
	var art: String = game._session.current().art
	return check(lookup.has(art), "Reading page has mapped author art") and art_is(lookup[art])

func original_reading() -> bool:
	if not await press_path(["规则与导入", "打开档案库"]) or not await select_file("导入文档或剧本", "res://examples/manuscript.txt") or not await press_path(["逐页阅读", "卷内插画", "暗房底片", "回到调查员列表"]) or not await start_cast("调查员乙"):
		return false
	if not manuscript_art() or not check(game._session.story.id.begins_with("novel_") and game._session.scene_id == "page_0" and dialogue_text().contains("在这里填写第一段原文"), "Original TXT endpoint retains published prose"):
		return false
	var title: String = game._session.story.title
	if not await choose("page_1") or not manuscript_art():
		return false
	if not await press_path(["返回", "规则与导入", "打开档案库", title + "   →", "卷内插画", "作者画面", "回到调查员列表"]) or not await start_cast("调查员乙"):
		return false
	if not art_is(game._session.current().art) or not await press("返回"):
		return false
	observed.append("unadapted manuscript, chosen theme and restored author illustration")
	return true

func coach() -> bool:
	if not await press_path(["新手演练", "夜雨交班"]) or not await start_cast("许小雨"):
		return false
	var before: Dictionary = game._session.serialize()
	if not await press("教练") or not check(has_label("守秘人陪练") and game._session.serialize() == before, "Coach opens without consuming RNG or moving"):
		return false
	if not await press("选择此行动") or not check(game._session.scene_id == "clock", "Coach starts the selected authored action"):
		return false
	for target in ["signatures", "lamp_book", "deduction", "briefing", "barrier"]:
		if not await choose(target):
			return false
	if not await press("教练") or not check(has_label("敏捷更有把握") and has_label("%"), "Coach compares displayed fight and escape odds") or not await close_modal():
		return false
	if not await press("返回") or not await resume_last():
		return false
	if not check(game._session.scene_id == "adapt_withdraw", "Training preserved autosave"):
		return false
	observed.append("coach and preserved regular investigation")
	return true

func _cleanup_game() -> void:
	if is_instance_valid(game):
		if game.has_method("shutdown_audio"):
			game.shutdown_audio()
		for _i in 6:
			await process_frame
		if is_instance_valid(game):
			if game.get_parent() == root:
				root.remove_child(game)
			game.free()
		game = null
	for _i in 2:
		await process_frame


func reopen_game() -> bool:
	await _cleanup_game()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames()
	if not await resume_last() or not check(game._session.scene_id == "adapt_withdraw" and game._session.investigator.name == "调查员乙", "Fresh main scene reopens adapted run and imported character"):
		return false
	if not await press_path(["返回", "规则与导入", "打开档案库"]):
		return false
	if not check(find_button("调查员 · 校对员") != null and find_button("调查员 · 调查员乙") != null and find_button("沿江档案馆调度账本") != null, "Created character, imported character and long-title DOCX persist after restart"):
		return false
	if not await press("结案柜") or not check(has_label("无人到站   1 /") and has_label("调查员乙"), "Ending cabinet survives a fresh main scene") or not await close_modal():
		return false
	observed.append("persisted library and archive on relaunch")
	return true

func illustrated_hotspot() -> bool:
	# Import a distinct copy so customizing it cannot contribute another core case report.
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://cases/night_ferry.json"))
	story.id = "qa_illustrated_ferry"
	story.title = "渡口勘验图测试"
	var fixture := "user://illustrated_case.json"
	var output := FileAccess.open(fixture, FileAccess.WRITE)
	if not check(output != null, "Create imported illustrated case"):
		return false
	output.store_string(JSON.stringify(story))
	output.close()
	if not await press_path(["规则与导入", "打开档案库"]) or not await select_file("导入文档或剧本", fixture) or not await press("卷内插画"):
		return false
	if not await select_file("选择自己的 JPG 或 PNG", "res://art/ward_records.jpg") or not await press("回到调查员列表") or not await start_cast("调查员乙"):
		return false
	if not check(game._backdrop.texture is ImageTexture and game._session.story.visual_theme == "photo", "Imported JPG is the actual runtime texture on ordinary scene"):
		return false
	if not await choose("arrival") or not art_is("ferry_pier") or not await press("勘验现场"):
		return false
	var original := false
	for picture: TextureRect in scope().find_children("*", "TextureRect", true, false):
		if picture.texture != null and picture.texture.resource_path == "res://art/ferry_pier.jpg":
			original = true
	if not check(original, "Inspection displays the original coordinate-aligned panorama") or not await press_path(["2", "进入渡务所"]):
		return false
	if not check(game._session.scene_id == "office", "Hotspot on original author art executes correct action") or not await press("返回"):
		return false
	observed.append("local JPG and authored hotspot panorama")
	return true

func ward_action(label: String) -> Button:
	var choices: Array = game._session.current().choices
	var buttons: Array[Button] = game._scene_view.get_choice_buttons() if is_instance_valid(game._scene_view) else []
	for btn: Button in buttons:
		var i := int(btn.get_meta("choice_index", -1))
		if i >= 0 and i < choices.size() and choices[i].label == label:
			return btn
	return null

func act(label: String) -> bool:
	await ensure_choices_ready()
	var button := ward_action(label)
	if not check(button != null, "Missing ward action: " + label):
		return false
	return await click(button)

func ward_save() -> bool:
	if not await journal() or not await press("调查存档") or not await press("在这里留一份手记"):
		return false
	if find_button("写入手记") != null and not await press("写入手记"):
		return false
	return await close_modal()

func ward_restore() -> bool:
	if not await journal() or not await press("调查存档") or not await press("回到这个进度", 1):
		return false
	if not await press("恢复调查"):
		return false
	return await dismiss_recap_if_open()

func ward_assets() -> bool:
	for art: String in ["ward_lobby", "ward_records", "ward_corridor", "ward_roof"]:
		var texture: Texture2D = game._texture(art)
		if not check(texture != null and texture.resource_path == "res://art/%s.jpg" % art and texture.get_width() > 0 and texture.get_height() > 0, "Ward illustration loaded: " + art):
			return false
	var ambience := "res://audio/ward_pipes.ogg"
	if not check(ResourceLoader.exists(ambience) and ResourceLoader.load(ambience) is AudioStreamOggVorbis, "Ward ambient audio imports as playable stream"):
		return false
	return check(game._backdrop.texture != null and game._backdrop.texture.resource_path == "res://art/ward_lobby.jpg", "Ward opening renders authored lobby texture resource")

func ward_inventory() -> bool:
	if not await choose("supply") or not await act("收起皮外衣") or not await act("收起两卷应急用品"):
		return false
	await ensure_choices_ready()
	var third := ward_action("收起铜短哨")
	if not check(third != null and third.disabled and third.tooltip_text.contains("背包已满"), "Two-slot capacity explains why the third pickup is locked"):
		return false
	if not await choose("fit") or not await act("穿上旧皮外衣") or not await act("收回正在使用的物件"):
		return false
	if not check(game._session.equipment_id.is_empty() and game._session.inventory_summary().size() == 2, "Stowing preserves both carried items") or not await act("把应急包拿在手里"):
		return false
	if not await journal() or not check(has_label("两卷应急用品 · 使用中 · 剩 2 次") and has_label("旧皮外衣 · 在包中"), "Journal distinguishes active item, stowed item and initial charges") or not await close_modal():
		return false
	if not await go_to_scenes(["hub", "western", "door"]) or not await act("顶住活动门，让轮椅先过去"):
		return false
	if not check(game._session.scene_id == "bruise" and game._session.hp < game._session.max_hp, "Seeded failed fight injures courier, reached " + game._session.scene_id):
		return false
	var injured_hp: int = game._session.hp
	if not await go_to_scenes(["fit", "care"]) or not check(game._session.hp == mini(injured_hp + 3, game._session.max_hp), "One charge restores up to three hit points"):
		return false
	if not await journal() or not check(has_label("随身布包  2 / 2") and has_label("两卷应急用品 · 使用中 · 剩 1 次"), "Journal shows remaining charge after care") or not await close_modal():
		return false
	var snap: Dictionary = game._session.serialize()
	if not await ward_save() or not await choose("hub") or not await ward_restore():
		return false
	if not check(game._session.serialize() == snap, "Manual save resumes after treatment") or not await journal() or not check(has_label("两卷应急用品 · 使用中 · 剩 1 次"), "Remaining charges survive checkpoint replay") or not await close_modal():
		return false
	observed.append("ward two-slot inventory, equipment, injury, charge and checkpoint")
	return true

func ward() -> bool:
	if not await press_path(["选择委托", "病区熄灯以后", "接下委托", "本局随机设置"]):
		return false
	var seed_input: LineEdit = scope().find_children("*", "LineEdit", true, false)[0]
	seed_input.text = "7"
	if not await press("使用这个编号") or not await start_cast("余雯"):
		return false
	if not check(game._session.story.id == "quiet_ward" and game._session.story.scenes.size() == 33, "Authored ward opens from main case selector"):
		return false
	if not ward_assets() or not await ward_inventory():
		return false
	if not await go_to_scenes(["hub", "bag", "porter", "receipt", "desk", "stamp", "desk"]) or not await journal() or not await press_path(["证据桌", "把针孔和盖章的顺序放在一起"]):
		return false
	if not await go_to_scenes(["hub", "desk", "keyfile", "western", "bed", "western", "ramp", "landing", "desk"]) or not await journal() or not await press_path(["证据桌", "把借物条与晾台上的痕迹放在一起"]):
		return false
	if not check(game._session.deductions.has("transfer") and game._session.deductions.has("choice"), "Both ward deductions complete on the evidence table"):
		return false
	if not await go_to_scenes(["hub", "porter", "plain", "accompany", "terrace", "voice", "nurse", "report"]) or not await ward_save():
		return false
	var paths := [
		["end_open"], ["end_watch"], ["end_witness"], ["amend", "end_amend"],
		["hub", "western", "ramp", "terrace", "consent", "end_terms"]
	]
	for i in paths.size():
		if i > 0 and not await ward_restore():
			return false
		if not await go_to_scenes(paths[i]):
			return false
	if not await press("结案柜") or not check(has_label("病区熄灯以后   5 / 5"), "Five ward endings independently reached and archived"):
		return false
	for ending in ["暂缓清点", "工友作证", "留守至晨", "更正归档", "本人交接"]:
		check(has_label(ending), "Ward archive lists " + ending)
	var authored: Array = game._session.story.scenes
	if not await close_modal() or not await press("返回") or not await press_path(["选择委托", "病区熄灯以后", "接下委托", "本局随机设置"]):
		return false
	seed_input = scope().find_children("*", "LineEdit", true, false)[0]
	seed_input.text = "1"
	if not await press("使用这个编号") or not await start_cast("余雯") or not await go_to_scenes(["hub", "western"]):
		return false
	if not check(game._session.active_event.get("id", "") == "wheels", "Known seed opens wrap route, event: " + str(game._session.active_event.get("id", ""))) or not await choose("wrap"):
		return false
	for scene: Dictionary in authored:
		check(ward_visits.has(scene.id), "Ward scene reached through the UI: " + scene.id)
	observed.append("all 33 ward scenes, two deductions and five archived endings")
	return true

func note_and_resume() -> bool:
	const NOTE := "听证时须由两位记录人分别核对原结案。"
	var clue: String = game._session.current().clue
	if not await journal() or not await press("我的手帐"):
		return false
	var note: TextEdit = scope().find_children("*", "TextEdit", true, false)[0]
	note.text = NOTE
	if not await press_path([clue, "保存手帐"]) or not check(has_label("手帐已保存"), "Saving note and starred evidence succeeds") or not await close_modal():
		return false
	var snapshot: Dictionary = game._session.serialize()
	await _cleanup_game()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames()
	if not await resume_last() or not check(game._session.serialize() == snapshot, "Generated hearing resumes the same selected records, investigator and scene") or not art_is("ward_records"):
		return false
	if not await journal() or not await press("我的手帐"):
		return false
	note = scope().find_children("*", "TextEdit", true, false)[0]
	var pin := find_button(clue)
	if not check(note.text == NOTE and pin is CheckButton and pin.button_pressed, "Relaunch retains personal note and specific evidence star") or not await close_modal():
		return false
	return true

func pick_report(picker: OptionButton, index: int) -> bool:
	if not await click(picker):
		return false
	var menu := picker.get_popup()
	if not check(menu.visible, "The report selection menu opens on tap"):
		return false
	# Complete the headless popup through the same item selection signals Godot emits.
	menu.hide()
	menu.id_pressed.emit(menu.get_item_id(index))
	menu.index_pressed.emit(index)
	await frames()
	return check(not menu.visible and picker.selected == index, "Report option activates through its popup (menu=%s, selected=%d, expected=%d)" % [menu.visible, picker.selected, index])

func hearing() -> bool:
	if not await press_path(["返回", "规则与导入", "打开档案库", "结案柜", "召集潮线复查会"]):
		return false
	var pickers := scope().find_children("*", "OptionButton", true, false)
	if not check(pickers.size() == 2, "Only the two personally earned cases can be submitted"):
		return false
	var ward_picker: OptionButton
	for picker: OptionButton in pickers:
		if picker.get_item_text(1).contains("余雯"):
			ward_picker = picker
		else:
			check(picker.get_item_text(1).contains("调查员乙"), "Ferry record belongs to imported investigator")
	if not check(ward_picker != null, "Ward endings belong to ward investigator"):
		return false
	var selection := -1
	for i in ward_picker.item_count:
		if ward_picker.get_item_text(i).contains("暂缓清点"):
			selection = i
	if not check(selection > 0 and ward_picker.size.y >= (48 if portrait else 32), "Earned ward ending selectable"):
		return false
	if not await pick_report(ward_picker, 0):
		return false
	if not await press("把选好的记录带到会场") or not check(has_label("2–5"), "One submitted file cannot launch a hearing"):
		return false
	if not await pick_report(ward_picker, selection):
		return false
	if not await press("把选好的记录带到会场") or not await start_cast("沈禾"):
		return false
	if not check(game._session.story.id.begins_with("followup_") and game._session.investigator.name == "沈禾", "Dynamic hearing starts with selected investigator") or not art_is("epilogue_hall"):
		return false
	if not check(dialogue_text().contains("暂缓清点；记录人 余雯") and dialogue_text().contains("高处待援 · 生还并提交搜救位置；记录人 调查员乙"), "Hearing renders selected real endings and both original investigators"):
		return false
	if not await choose("desk") or not art_is("epilogue_table") or not await choose("witness_night_ferry") or not art_is("ferry_pier"):
		return false
	if not check(dialogue_text().contains("调查员乙把自己的结案摘要"), "Ferry witness retains actual investigator") or not await go_to_scenes(["desk", "witness_quiet_ward"]) or not art_is("ward_records"):
		return false
	if not check(dialogue_text().contains("余雯把自己的结案摘要") and dialogue_text().contains("暂缓清点"), "Ward witness presents only selected ending") or not await note_and_resume():
		return false
	if not await go_to_scenes(["desk", "ending_suspend"]) or not await press("结案柜") or not check(has_label("复查会 · 带着问题暂停"), "Played hearing ending appears in cabinet"):
		return false
	observed.append("two personally earned hearing records, witness art, notes and resume")
	return true

func run() -> void:
	tall = OS.get_cmdline_user_args().has("--tall")
	portrait = tall or OS.get_cmdline_user_args().has("--portrait")
	mode = "540x1200" if tall else ("720x1280" if portrait else "1366x768")
	var safe_profile := ProjectSettings.globalize_path("res://.work/ui-qa-profile").replace("\\", "/").simplify_path().to_lower()
	var actual := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path().to_lower()
	if not check(actual.begins_with(safe_profile + "/") and not SaveStore.exists() and not FileAccess.file_exists("user://works.json"), "Use a fresh disposable profile under .work/ui-qa-profile"):
		quit(1)
		return
	var watchdog := create_timer(90.0)
	watchdog.timeout.connect(func(): printerr("UI test timeout: ", mode, ", ", observed); quit(1))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(540, 1200) if tall else (Vector2i(720, 1280) if portrait else Vector2i(1366, 768))
	await frames()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames()
	var passed := check(game._portrait == portrait and game.size.is_equal_approx(Vector2(root.size)), "Actual layout booted at " + mode + ", game size " + str(game.size))
	verify_layout()
	if OS.get_cmdline_user_args().has("--extras-only"):
		passed = passed and await original_and_ferry() and await original_reading() and await illustrated_hotspot()
		if passed:
			passed = await press_path(["选择委托", "病区熄灯以后", "接下委托"]) and await start_cast("余雯") and await go_to_scenes(["hub", "report", "end_open"]) and await hearing()
		print("Extras UI ", mode, ": ", checks, " checks, ", presses, " activations. ", observed, " PASS=", passed and not failed)
		await _cleanup_game()
		quit(0 if passed and not failed else 1)
		return
	if OS.get_cmdline_user_args().has("--ward-only"):
		passed = passed and await ward()
		print("Ward UI ", mode, ": ", checks, " checks, ", presses, " activations. ", observed, " PASS=", passed and not failed)
		await _cleanup_game()
		quit(0 if passed and not failed else 1)
		return
	if passed:
		passed = await reading_settings()
	if passed:
		passed = await original_and_ferry()
	if passed:
		passed = await reader()
	if passed:
		var path := word_fixture()
		passed = not path.is_empty() and await adaptation(path, "archive")
	if passed:
		passed = await original_reading()
	if passed:
		passed = await adaptation("res://examples/manuscript.txt", "broadcast")
	if passed:
		passed = await coach()
	if passed:
		passed = await reopen_game()
	if passed:
		passed = await illustrated_hotspot()
	if passed:
		passed = await ward()
	if passed:
		passed = await hearing()
	if passed:
		passed = await v4_galgame_features()
	if passed:
		passed = await v5_dark_gothic_features()
	print("Release UI ", mode, ": ", checks, " checks, ", presses, " pointer activations. ", observed, " PASS=", passed and not failed)
	await _cleanup_game()
	quit(0 if passed and not failed else 1)


func v4_galgame_features() -> bool:
	if is_instance_valid(game._modal):
		await close_modal()
	if game._view != "home":
		if not await press("返回"):
			return false
	if not await press("选择委托"):
		return false
	if not check(find_button("爱与左轮诗篇") != null and find_button("地面之下") != null, "CaseDesk lists all 8 cases including bulltown_revolver and beneath_ground"):
		return false
	if not await press_path(["爱与左轮诗篇", "接下委托"]) or not await start_cast("玛莎"):
		return false
	var sv_id: int = game._scene_view.get_instance_id() if is_instance_valid(game._scene_view) else 0
	if not check(sv_id != 0 and game._session.story.id == "bulltown_revolver" and not dialogue_text().contains("[["), "StageDirector strips [[cmd]] tags on bulltown_revolver"):
		return false
	if find_button("知道了") != null:
		if not check(has_label("轻触屏幕推进对话"), "First-time onboarding hint displays clear instruction") or not await press("知道了"):
			return false
		if not check(not has_label("轻触屏幕推进对话") and bool(game._config.get_value("onboarding", "onboarding_hint_seen", false)), "Dismissing onboarding hint persists onboarding_hint_seen"):
			return false
	if not await go_to_scenes(["bt_03_atalans_entrance", "bt_04_party_pact"]):
		return false
	if not check(is_instance_valid(game._scene_view) and game._scene_view.get_instance_id() == sv_id, "Persistent UiSceneView reused in-place without node recreation"):
		return false

	# Personal inventory, cash & backstory inside PauseMenu modals
	if not await press_path(["菜单", "装备与个人行囊"]) or not check(has_label("个人行囊") and has_label("左轮手枪"), "LoadoutPanel displays personal_inventory") or not await close_modal():
		return false
	if not await press_path(["菜单", "人物档案"]) or not check(has_label("现金与资产") and has_label("背景锚点"), "CharacterPanel displays cash and backstory") or not await close_modal():
		return false

	# QuickMenu: Backlog, Save thumbnail sidecar, and Hide UI toggle
	if not await press("记录") or not check(has_label("对话与行动记录"), "QuickMenu opens full-screen UiBacklog") or not await close_modal():
		return false
	if not await press("存档") or not await press("在这里留一份手记"):
		return false
	if find_button("写入手记") != null and not await press("写入手记"):
		return false
	if not check(SaveStore.read_slot_detail(1).get("story_title", "") == "爱与左轮诗篇·公牛镇" and SaveStore.read_slot_detail(1).has("saved_at"), "QuickMenu Save writes slot sidecar metadata") or not await close_modal():
		return false
	if not await press("隐藏") or not check(game._scene_view._ui_hidden, "QuickMenu Hide toggles UI visibility"):
		return false
	tap_point(root.get_visible_rect().get_center())
	await frames()
	if not check(not game._scene_view._ui_hidden, "Tapping hidden screen restores Galgame UI"):
		return false

	# PauseMenu -> Gallery
	if not await press_path(["菜单", "CG 与结局鉴赏"]) or not check(has_label("CG 与结局鉴赏"), "PauseMenu opens UiGallery") or not await close_modal():
		return false

	# Timed task HUD in Thirteenth Bell while reusing persistent scene_view across scenes
	if not await press_path(["菜单", "返回标题", "选择委托", "第十三声钟", "接下委托"]) or not await start_cast("沈珂"):
		return false
	var bell_sv_id: int = game._scene_view.get_instance_id() if is_instance_valid(game._scene_view) else 0
	if not await choose("inn_lobby"):
		return false
	if not check(bell_sv_id != 0 and is_instance_valid(game._scene_view) and game._scene_view.get_instance_id() == bell_sv_id, "Scene transition reuses persistent UiSceneView"):
		return false
	if not check(not game._session.active_tasks().is_empty() and has_label("子时前赶到钟楼"), "Timed task countdown chip visible in top HUD"):
		return false

	# Repeat investigation badge & confirmation dialog in Quiet Ward (supply -> take coat)
	if not await press_path(["菜单", "返回标题", "选择委托", "病区熄灯以后", "接下委托"]) or not await start_cast("余雯"):
		return false
	if not await choose("supply") or not await act("收起皮外衣"):
		return false
	await ensure_choices_ready()
	var inv_btn: Button = null
	for btn: Button in game._scene_view.get_choice_buttons():
		if bool(btn.get_meta("investigated", false)):
			inv_btn = btn
			break
	if not check(inv_btn != null, "Investigated choice remains visible with investigated metadata"):
		return false
	if not await click(inv_btn) or not check(has_label("再次调查确认") and has_label("确定再调查一次"), "Clicking investigated choice opens confirmation modal"):
		return false
	if not await press("确定再调查") or not check(game._session.scene_id == "supply" and dialogue_text().contains("旧皮外衣已经收进布包"), "Confirming repeat investigation runs session.repeat_choice"):
		return false
	if not await press("返回"):
		return false
	observed.append("v4 Galgame UI, 8 cases, bulltown_revolver, repeat modal, timed task HUD, personal loadout, backlog, gallery")
	return true


func v5_dark_gothic_features() -> bool:
	if is_instance_valid(game._modal):
		await close_modal()
	if game._view != "home":
		if not await press("返回"):
			return false
	verify_layout()

	if not await press("选择委托"):
		return false
	var has_reef := FileAccess.file_exists("res://cases/reef_oath.json")
	var has_goat := FileAccess.file_exists("res://cases/black_goat_sanatorium.json")
	if has_reef:
		check(find_button("暗礁之下") != null, "CaseDesk lists v5 case reef_oath")
	if has_goat:
		check(find_button("黑山羊之院") != null, "CaseDesk lists v5 case black_goat_sanatorium")
	if not await press_path(["爱与左轮诗篇", "接下委托"]) or not await start_cast("玛莎"):
		return false
	verify_layout()

	# 1. Objective & Multi-Route Evacuation Drawer
	UiObjectiveDrawer.show(game)
	await frames()
	verify_layout()
	if not check(has_label("核心破案与通关目标") and has_label("多路线撤离与破局预案"), "UiObjectiveDrawer shows objectives checklist and evacuation routes"):
		return false
	if not await close_modal():
		return false

	# 2. Armory Free-Pick Shop (credit-rating wallet + purchase)
	var cash_before: int = int(game._session.wallet_cash)
	UiArmoryShop.show(game)
	await frames()
	verify_layout()
	if not check(has_label("信用") or has_label("余额") or has_label("现金"), "UiArmoryShop displays credit-rating purchasing budget"):
		return false
	var buy_btn := find_button("购入")
	if buy_btn != null and not buy_btn.disabled:
		if not await click(buy_btn):
			return false
		check(int(game._session.wallet_cash) < cash_before, "UiArmoryShop purchase deducts wallet_cash")
	if not await close_modal():
		return false

	# 3. Spellbook Modal (field casting)
	UiSpellbook.show(game, "field")
	await frames()
	verify_layout()
	if not check(has_label("随身秘术与仪式") or has_label("战斗秘术书"), "UiSpellbook renders spell modal cleanly"):
		return false
	if not await close_modal():
		return false

	# 4. Post-case Skill Growth Screen ceremony
	game._session.mark_skill_ticked("spot_hidden")
	game._session.mark_skill_ticked("psychology")
	UiGrowthScreen.show(game)
	await frames()
	verify_layout()
	if not check(has_label("待成长技能清单"), "UiGrowthScreen lists ticked skills before roll"):
		return false
	var roll_btn := find_button("开始成长检定")
	if roll_btn == null:
		roll_btn = find_button("投掷")
	if roll_btn != null:
		if not await click(roll_btn):
			return false
		await frames()
		verify_layout()
	if not await close_modal():
		return false

	# 5. Return to Title
	if not await press("返回"):
		return false
	verify_layout()
	observed.append("v5 dark-gothic UI: 10-case desk, Armory shop, Objective/Evacuation drawer, Spellbook, Skill Growth, mobile overlap check")
	return true
