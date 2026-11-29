extends RefCounted
## Bundled UTF-8 text only: no network, subprocesses or OCR on the reading path.

const Importer = preload("res://scripts/story_import.gd")
const ConfigStore = preload("res://scripts/config_store.gd")
const BOOKMARKS := "user://reference_reader.cfg"
const INDEXES := {
	"res://references/克苏鲁的呼唤第七版守秘人规则书 Version2002.pdf": "res://references/rulebook_pages.json",
	"res://references/他们张开嘴巴-绿房子.pdf": "res://references/greenhouse_pages.json",
}
static var _documents: Dictionary = {}


static func load_document(entry: Dictionary) -> Dictionary:
	var supplied: Variant = entry.get("pages", "")
	if supplied is Array:
		return _validated({"title": entry.get("title", "内置资料"), "source": entry.get("path", ""), "page_count": supplied.size(), "pages": supplied})
	if supplied is Dictionary:
		return _validated(supplied)
	var path: String = supplied if supplied is String and not supplied.is_empty() else str(INDEXES.get(entry.get("path", ""), ""))
	if path.is_empty():
		return {"ok": false, "error": "该资料尚无离线文字索引，可保存 PDF 原件阅读。"}
	if _documents.has(path):
		return {"ok": true, "document": _documents[path]}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "无法读取离线文字索引。"}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	var result := _validated(parsed)
	if result.ok:
		_documents[path] = result.document
	return result


static func _validated(value: Variant) -> Dictionary:
	if not value is Dictionary or not value.get("pages") is Array or value.pages.is_empty():
		return {"ok": false, "error": "离线文字索引格式错误。"}
	if value.get("page_count", 0) != value.pages.size():
		return {"ok": false, "error": "离线索引的物理页数不一致。"}
	for page: Variant in value.pages:
		if not page is String:
			return {"ok": false, "error": "离线索引的页面不是文字。"}
	return {"ok": true, "document": value}


static func search(document: Dictionary, query: String, maximum: int = 100) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	var needle := query.strip_edges().to_lower()
	if needle.is_empty() or maximum <= 0:
		return hits
	var pages: Array = document.get("pages", [])
	for index in pages.size():
		var text: String = pages[index]
		var found := text.to_lower().find(needle)
		if found < 0:
			continue
		var start := maxi(0, found - 24)
		var excerpt := text.substr(start, needle.length() + 70).replace("\n", " ")
		hits.append({"page": index + 1, "excerpt": ("…" if start > 0 else "") + excerpt})
		if hits.size() >= maximum:
			break
	return hits


static func import_range(document: Dictionary, first: int, last: int) -> Dictionary:
	var verified := _validated(document)
	if not verified.ok:
		return verified
	if first < 1 or last < first or last > document.pages.size() or last - first >= 60:
		return {"ok": false, "error": "请选择有效物理页码，每次最多导入 60 页。"}
	var sections: PackedStringArray = []
	var empty: PackedStringArray = []
	for page in range(first, last + 1):
		var text: String = document.pages[page - 1]
		if text.strip_edges().is_empty():
			empty.append(str(page))
		else:
			sections.append("# PDF 第 %d 页\n\n%s" % [page, text])
	if sections.is_empty():
		return {"ok": false, "error": "所选页没有可提取的文字。原页可能为空白或扫描图，请查看 PDF 原件。"}
	var title := "%s · PDF 第 %d–%d 页" % [document.get("title", "内置资料"), first, last]
	var result := Importer.from_text("\n\n".join(sections), title)
	if result.ok:
		# from_text uses the first heading as its title; retain the selected source range.
		result.story.title = title
		result.story.id = "reference_" + (str(document.get("source", document.get("title", ""))) + ":%d:%d" % [first, last]).sha256_text().left(20)
		result.story.description = "离线原文；物理页码 %d–%d。" % [first, last]
		if not empty.is_empty():
			result.story.description += " 未提取到文字的页：%s（未补写）。" % "、".join(empty)
	return result


static func saved_page(document: Dictionary, path: String = BOOKMARKS) -> int:
	var config := ConfigFile.new()
	ConfigStore.read(config, path)
	var value: Variant = config.get_value("pages", _key(document), 1)
	if not value is int and not value is float:
		return 1
	return clampi(int(value), 1, document.pages.size())


static func save_page(document: Dictionary, page: int, path: String = BOOKMARKS) -> Error:
	var config := ConfigFile.new()
	if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
		ConfigStore.read(config, path)
	config.set_value("pages", _key(document), clampi(page, 1, document.pages.size()))
	return ConfigStore.write(config, path)


static func _key(document: Dictionary) -> String:
	return str(document.get("source", document.get("title", "内置资料"))).sha256_text()


static func show(ui: Object, entry: Dictionary) -> void:
	var result := load_document(entry)
	if not result.ok:
		var body: VBoxContainer = ui._open_modal(str(entry.get("title", "内置资料")), "离线阅读")
		body.add_child(ui._wrap(result.error, ui.DANGER, 18))
		return
	_draw(ui, entry, result.document, saved_page(result.document))


static func show_page(ui: Object, entry: Dictionary, page: int) -> void:
	var result := load_document(entry)
	if not result.ok:
		var body: VBoxContainer = ui._open_modal(str(entry.get("title", "内置资料")), "离线阅读")
		body.add_child(ui._wrap(result.error, ui.DANGER, 18))
		return
	_draw(ui, entry, result.document, page)


static func _draw(ui: Object, entry: Dictionary, document: Dictionary, page: int, query: String = "") -> void:
	page = clampi(page, 1, document.pages.size())
	var body: VBoxContainer = ui._open_modal(str(entry.get("title", document.get("title", "内置资料"))), "本机文字阅读 · 页码对应 PDF 物理页 · 无 OCR 补写")
	var status := save_page(document, page)
	var navigation: HBoxContainer = ui._row(8)
	body.add_child(navigation)
	var previous: Button = ui._button("上一页", _draw.bind(ui, entry, document, page - 1, query), "quiet")
	previous.disabled = page <= 1
	navigation.add_child(previous)
	navigation.add_child(ui._label("%d / %d" % [page, document.pages.size()], 18, ui.ACCENT))
	var next: Button = ui._button("下一页", _draw.bind(ui, entry, document, page + 1, query), "quiet")
	next.disabled = page >= document.pages.size()
	navigation.add_child(next)
	var jump: SpinBox = ui._page_picker(body, "前往物理页", document.pages.size(), page)
	body.add_child(ui._button("跳转", func(): _draw(ui, entry, document, int(jump.value), query), "quiet"))
	if status != OK:
		body.add_child(ui._wrap("阅读页未能保存，本次仍可继续阅读。", ui.DANGER, 16))
	var page_text: String = document.pages[page - 1]
	body.add_child(ui._wrap(page_text if not page_text.strip_edges().is_empty() else "本页未提取到文字；可能为空白或扫描图。请查看 PDF 原件。", ui.INK, 19))
	body.add_child(ui._line())
	var input := LineEdit.new()
	input.custom_minimum_size.y = 58 if ui.get("_portrait") == true else 36
	input.placeholder_text = "搜索本书文字"
	input.text = query
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(input)
	var submit := func(_value: String = ""): _draw(ui, entry, document, page, input.text)
	input.text_submitted.connect(submit)
	body.add_child(ui._button("搜索本书", submit, "quiet"))
	if not query.strip_edges().is_empty():
		var hits := search(document, query)
		body.add_child(ui._wrap("找到 %d 个含该文字的页面%s" % [hits.size(), "（最多显示 100 页）" if hits.size() == 100 else ""], ui.MUTED, 16))
		for hit in hits:
			var hit_button: Button = ui._button("第 %d 页 · %s" % [hit.page, hit.excerpt], _draw.bind(ui, entry, document, hit.page, query), "quiet")
			hit_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			hit_button.clip_text = true
			body.add_child(hit_button)
	body.add_child(ui._line())
	body.add_child(ui._wrap("将所选原文页导入作品 · 每次最多 60 页", ui.ACCENT, 18))
	var first: SpinBox = ui._page_picker(body, "起始页", document.pages.size(), page)
	var last: SpinBox = ui._page_picker(body, "结束页", document.pages.size(), mini(page + 7, document.pages.size()))
	var notice: Label = ui._wrap("", ui.DANGER, 16)
	body.add_child(notice)
	body.add_child(ui._button("导入所选文字页", func():
		var result := import_range(document, int(first.value), int(last.value))
		if result.ok:
			ui._file_kind = "story"
			ui._return_to_cast = false
			ui._finish_import(result)
		else:
			notice.text = result.error
	, "primary"))
