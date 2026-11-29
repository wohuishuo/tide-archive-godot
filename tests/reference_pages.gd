extends SceneTree

const Reader = preload("res://scripts/reference_reader.gd")
const Importer = preload("res://scripts/story_import.gd")
const BOOKMARK := "user://reference_pages_test.cfg"
var failures: Array[String] = []

class ReaderUI extends Control:
	const INK := Color.WHITE
	const ACCENT := Color.YELLOW
	const MUTED := Color.GRAY
	const DANGER := Color.RED
	var body: VBoxContainer
	var _file_kind := ""
	var _return_to_cast := true
	var finished: Dictionary = {}
	func _open_modal(_title: String, _subtitle: String) -> VBoxContainer:
		if is_instance_valid(body):
			remove_child(body)
			body.queue_free()
		body = VBoxContainer.new()
		add_child(body)
		return body
	func _wrap(value: String, _color: Color, _size: int) -> Label:
		var label := Label.new()
		label.text = value
		return label
	func _label(value: String, size: int, color: Color) -> Label:
		return _wrap(value, color, size)
	func _row(_gap: int) -> HBoxContainer:
		return HBoxContainer.new()
	func _line() -> HSeparator:
		return HSeparator.new()
	func _button(value: String, action: Callable, _mode: String = "secondary") -> Button:
		var button := Button.new()
		button.text = value
		button.pressed.connect(action)
		return button
	func _page_picker(parent: VBoxContainer, _title: String, maximum: int, value: int) -> SpinBox:
		var picker := SpinBox.new()
		picker.min_value = 1
		picker.max_value = maximum
		picker.value = value
		parent.add_child(picker)
		return picker
	func _finish_import(result: Dictionary) -> void:
		finished = result


func expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)


func _initialize() -> void:
	for entry in [
		{"title": "规则书", "path": "res://references/克苏鲁的呼唤第七版守秘人规则书 Version2002.pdf", "count": 400},
		{"title": "绿房子", "path": "res://references/他们张开嘴巴-绿房子.pdf", "count": 24},
	]:
		var loaded := Reader.load_document(entry)
		expect(loaded.ok, "Known PDF loads offline index")
		if not loaded.ok:
			continue
		var document: Dictionary = loaded.document
		expect(document.page_count == entry.count, "Physical page count retained")
		expect(document.pages.size() == entry.count, "Blank physical pages retain positions")
		var first_text: String = ""
		var first_page := 0
		for index in document.pages.size():
			if not document.pages[index].strip_edges().is_empty():
				first_text = document.pages[index]
				first_page = index + 1
				break
		var hits := Reader.search(document, first_text.substr(0, mini(8, first_text.length())))
		expect(not hits.is_empty() and hits[0].page == first_page, "Local search returns original physical page")
		expect(Reader.search(document, "").is_empty(), "Empty search does not enumerate all pages")
		expect(Reader.search(document, "not-a-real-phrase-5581421").is_empty(), "Unknown text has no fabricated hits")
		var result := Reader.import_range(document, first_page, mini(first_page + 3, document.page_count))
		expect(result.ok, "Readable range imports")
		if result.ok:
			expect(Importer.validate(result.story).ok, "Generated story validates")
			expect(str(result.story.title).contains("PDF 第 %d–" % first_page), "Imported title preserves selected physical range")
			expect(str(result.story.scenes).contains("PDF 第 %d 页" % first_page), "Reading headings preserve source page numbers")
		expect(not Reader.import_range(document, 0, 1).ok, "Zero page rejected")
		expect(not Reader.import_range(document, 2, 1).ok, "Reversed range rejected")
		expect(not Reader.import_range(document, 1, document.page_count + 1).ok, "Out of bounds rejected")
		expect(Reader.save_page(document, 13, BOOKMARK) == OK, "Bookmark saved")
		expect(Reader.saved_page(document, BOOKMARK) == 13, "Bookmark restored independently per book")
		expect(Reader.save_page(document, 9999, BOOKMARK) == OK, "Out of bounds bookmark clamps")
		expect(Reader.saved_page(document, BOOKMARK) == document.page_count, "Restored bookmark remains in range")
	var synthetic := {"title": "测试", "source": "test", "page_count": 3, "pages": ["甲页文字", "", "丙页文字"]}
	expect(not Reader.import_range(synthetic, 2, 2).ok, "Blank page does not invent OCR")
	var sparse := Reader.import_range(synthetic, 1, 3)
	expect(sparse.ok and str(sparse.story.description).contains("2（未补写）"), "Mixed range reports skipped physical blank page")
	expect(str(sparse.story.scenes).contains("PDF 第 3 页"), "Blank page does not renumber later pages")
	var big := {"title": "长文", "source": "big", "page_count": 61, "pages": []}
	for index in 61:
		big.pages.append("物理页 %d 的文字" % (index + 1))
	expect(Reader.import_range(big, 1, 60).ok, "Exactly 60 pages allowed")
	expect(not Reader.import_range(big, 1, 61).ok, "61 pages rejected")
	expect(not Reader.load_document({"pages": {"page_count": 2, "pages": ["x"]}}).ok, "Corrupt index rejected")
	expect(not Reader.load_document({"path": "unknown.pdf"}).ok, "Unknown source gives actionable error")
	expect(Reader.load_document({"title": "内存", "pages": ["正文"]}).ok, "Embedded page array supported")
	var ui := ReaderUI.new()
	root.add_child(ui)
	Reader.show(ui, {"title": "测试", "pages": synthetic})
	expect(is_instance_valid(ui.body), "Reader opens existing modal API")
	Reader._draw(ui, {"title": "测试", "pages": synthetic}, synthetic, 1)
	for child in ui.body.get_child(0).get_children():
		if child is Button and child.text == "下一页":
			child.pressed.emit()
	var page_label: Label = ui.body.get_child(0).get_child(1)
	expect(page_label.text == "2 / 3", "Next button navigates to physical blank page")
	Reader.show(ui, {"title": "测试", "pages": synthetic})
	page_label = ui.body.get_child(0).get_child(1)
	expect(page_label.text == "2 / 3", "Reopening reader restores last physical page")
	Reader._draw(ui, {"title": "测试", "pages": synthetic}, synthetic, 2, "丙")
	expect(ui.body.get_child_count() > 0, "Blank/search reader renders")
	var found_blank := false
	var found_hit := false
	for child in ui.body.get_children():
		if child is Label and child.text.contains("本页未提取到文字"):
			found_blank = true
		elif child is Button and child.text.contains("第 3 页") and child.text.contains("丙"):
			found_hit = true
	expect(found_blank, "Blank page renders notice label")
	expect(found_hit, "Search hit button renders matching page")
	Reader._draw(ui, {"title": "测试", "pages": synthetic}, synthetic, 1)
	for child in ui.body.get_children():
		if child is Button and child.text == "导入所选文字页":
			child.pressed.emit()
	expect(ui.finished.get("ok", false) and ui._file_kind == "story" and not ui._return_to_cast, "Reader submits successful range in story mode")
	ui.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOKMARK))
	if failures.is_empty():
		print("Reference pages passed: 400 + 24 physical pages, offline search, physical ranges, 60-page limit, bookmark and modal import.")
	else:
		for failure in failures:
			printerr("FAIL: ", failure)
	quit(0 if failures.is_empty() else 1)
