extends RefCounted

const MAX_ARCHIVE_BYTES := 16 * 1024 * 1024
const MAX_XML_BYTES := 4 * 1024 * 1024
const WIDE_CARD := {
	"name": "E3", "role": "E5", "hp": "G10", "observe": "AN35", "reason": "AA7",
	"resolve": "AG3", "fight": "R34", "agility": "AA3",
}
const COMPACT_CARD := {
	"name": "C3", "role": "C5", "hp": "E10", "observe": "U34", "reason": "M7",
	"resolve": "P3", "fight": "J33", "agility": "M3",
}
const FIELD_LABELS := {
	"姓名": "name", "职业": "role", "简介": "bio", "生命值": "hp", "HP": "hp",
	"观察": "observe", "侦查": "observe", "推理": "reason", "意志": "resolve",
	"斗殴": "fight", "格斗": "fight", "敏捷": "agility",
}


static func is_zip(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_buffer(4) == PackedByteArray([0x50, 0x4b, 0x03, 0x04])


static func word(path: String) -> Dictionary:
	var archive := _open(path)
	if archive.is_empty():
		return _error("无法打开 Word 文件。请保存为未加密的 DOCX，文件上限为 16 MiB。")
	var parser := _xml(archive, "word/document.xml")
	if parser == null:
		return _error("没有找到可读取的 Word 正文。请检查文件格式和大小。")
	var headings := _word_styles(archive)
	var paragraphs := PackedStringArray()
	var paragraph := ""
	var level := 0
	var in_text := false
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				match _tag(parser):
					"p":
						paragraph = ""
						level = 0
					"pStyle":
						var style := _attribute(parser, "val")
						level = int(headings.get(style, _heading_level(style)))
					"outlineLvl":
						var outline := _attribute(parser, "val")
						if outline.is_valid_int() and outline.to_int() in range(6):
							level = outline.to_int() + 1
					"t":
						in_text = not parser.is_empty()
					"tab":
						paragraph += "\t"
					"br", "cr":
						paragraph += "\n"
			XMLParser.NODE_TEXT, XMLParser.NODE_CDATA:
				if in_text:
					paragraph += parser.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				match _tag(parser):
					"t":
						in_text = false
					"p":
						if not paragraph.strip_edges().is_empty():
							if level > 0:
								paragraph = "#".repeat(level) + " " + paragraph.strip_edges()
							paragraphs.append(paragraph)
	if paragraphs.is_empty():
		return _error("Word 没有可读正文。仅含图片的文档可先做文字识别。")
	return {"ok": true, "text": "\n\n".join(paragraphs)}


static func character_sheet(path: String, fallback_name: String = "") -> Dictionary:
	var archive := _open(path)
	if archive.is_empty():
		return _error("无法打开 Excel 人物卡。请保存为未加密的 XLSX，文件上限为 16 MiB。")
	var sheet_path := _worksheet(archive)
	var parser := _xml(archive, sheet_path)
	if parser == null:
		return _error("没有找到可读取的「人物卡」工作表。")
	var shared := _shared_strings(archive)
	var cells := _sheet_cells(parser, shared)
	var mapped := {}
	var con := ""
	var size := ""
	if str(cells.get("Y3", "")).begins_with("敏捷"):
		mapped = WIDE_CARD
		con = "U5"
		size = "U7"
	elif str(cells.get("L3", "")).begins_with("敏捷"):
		mapped = COMPACT_CARD
		con = "J5"
		size = "J7"
	var fields: Dictionary = {}
	if not mapped.is_empty():
		for field: String in mapped:
			fields[field] = cells.get(mapped[field], "")
		if _positive_int(fields.get("hp", "")) == 0:
			var combined := _positive_int(cells.get(con, "")) + _positive_int(cells.get(size, ""))
			fields["hp"] = str(floori(combined / 10.0)) if combined >= 10 else ""
	else:
		for row in range(1, 101):
			var label: String = cells.get("A%d" % row, "")
			var field: String = FIELD_LABELS.get(label.strip_edges(), "")
			if not field.is_empty():
				fields[field] = cells.get("B%d" % row, "")
	var name := str(fields.get("name", "")).strip_edges()
	if name.is_empty():
		name = fallback_name.strip_edges()
		if name.is_empty():
			return _error("请在 XLSX 的「人物卡」填好姓名并保存后再导入。")
	var person := {"name": name, "role": str(fields.get("role", "")), "bio": str(fields.get("bio", "")), "skills": {}}
	for key in ["observe", "reason", "resolve", "fight", "agility", "hp"]:
		var score := _positive_int(fields.get(key, ""))
		if score > 0:
			if key == "hp":
				person["hp"] = mini(score, 100)
			else:
				person["skills"][key] = mini(score, 99)
	return {"ok": true, "person": person}


static func _open(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_ARCHIVE_BYTES:
		return {}
	var sizes := _entry_sizes(file)
	file.close()
	var archive := ZIPReader.new()
	return {"reader": archive, "sizes": sizes} if not sizes.is_empty() and archive.open(path) == OK else {}


# Bound the uncompressed size before ZIPReader allocates each office document part.
static func _entry_sizes(file: FileAccess) -> Dictionary:
	var length := file.get_length()
	var tail_start := maxi(0, length - 65_557)
	file.seek(tail_start)
	var tail := file.get_buffer(length - tail_start)
	var footer := tail.size() - 22
	while footer >= 0:
		if tail.decode_u32(footer) == 0x06054b50 and footer + 22 + tail.decode_u16(footer + 20) == tail.size():
			break
		footer -= 1
	if footer < 0 or tail.decode_u32(footer + 4) != 0:
		return {}
	var count := tail.decode_u16(footer + 10)
	var directory_size := tail.decode_u32(footer + 12)
	var directory_start := tail.decode_u32(footer + 16)
	if count > 4096 or count != tail.decode_u16(footer + 8) or directory_size > MAX_XML_BYTES:
		return {}
	if directory_start + directory_size > tail_start + footer:
		return {}
	file.seek(directory_start)
	var directory := file.get_buffer(directory_size)
	var sizes := {}
	var offset := 0
	for index in count:
		if offset + 46 > directory.size() or directory.decode_u32(offset) != 0x02014b50:
			return {}
		var name_end := offset + 46 + directory.decode_u16(offset + 28)
		var next := name_end + directory.decode_u16(offset + 30) + directory.decode_u16(offset + 32)
		if next > directory.size():
			return {}
		var name := directory.slice(offset + 46, name_end).get_string_from_utf8()
		if name.is_empty() or sizes.has(name):
			return {}
		sizes[name] = directory.decode_u32(offset + 24)
		offset = next
	return sizes


static func _xml(archive: Dictionary, path: String) -> XMLParser:
	var size := int(archive.sizes.get(path, 0))
	if size <= 0 or size > MAX_XML_BYTES:
		return null
	var reader: ZIPReader = archive.reader
	var bytes := reader.read_file(path)
	if bytes.size() != size:
		return null
	var parser := XMLParser.new()
	return parser if parser.open_buffer(bytes) == OK else null


static func _word_styles(archive: Dictionary) -> Dictionary:
	var parser := _xml(archive, "word/styles.xml")
	var headings := {}
	if parser == null:
		return headings
	var id := ""
	while parser.read() == OK:
		if parser.get_node_type() != XMLParser.NODE_ELEMENT:
			continue
		match _tag(parser):
			"style":
				id = _attribute(parser, "styleId")
			"name":
				var level := _heading_level(_attribute(parser, "val"))
				if level > 0 and not id.is_empty():
					headings[id] = level
	return headings


static func _heading_level(style: String) -> int:
	var key := style.to_lower().replace(" ", "")
	if key in ["title", "标题"]:
		return 1
	var number := key.trim_prefix("heading").trim_prefix("标题")
	if number != key and number.is_valid_int():
		return clampi(number.to_int() + 1, 2, 6)
	return 0


static func _worksheet(archive: Dictionary) -> String:
	var book := _xml(archive, "xl/workbook.xml")
	var links := _xml(archive, "xl/_rels/workbook.xml.rels")
	if book == null or links == null:
		return ""
	var id := ""
	while book.read() == OK:
		if book.get_node_type() != XMLParser.NODE_ELEMENT or _tag(book) != "sheet":
			continue
		var sheet_id := book.get_named_attribute_value_safe("r:id")
		if id.is_empty():
			id = sheet_id
		if _attribute(book, "name").strip_edges() == "人物卡":
			id = sheet_id
			break
	if id.is_empty():
		return ""
	while links.read() == OK:
		if links.get_node_type() == XMLParser.NODE_ELEMENT and _tag(links) == "Relationship" and _attribute(links, "Id") == id:
			var target := _attribute(links, "Target")
			var member := (target.trim_prefix("/") if target.begins_with("/") else "xl/".path_join(target)).simplify_path()
			if member.begins_with("xl/worksheets/") and member.ends_with(".xml"):
				return member
	return ""


static func _shared_strings(archive: Dictionary) -> PackedStringArray:
	var parser := _xml(archive, "xl/sharedStrings.xml")
	var result := PackedStringArray()
	if parser == null:
		return result
	var value := ""
	var in_text := false
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				if _tag(parser) == "si":
					value = ""
					if parser.is_empty():
						result.append("")
				elif _tag(parser) == "t":
					in_text = not parser.is_empty()
			XMLParser.NODE_TEXT:
				if in_text:
					value += parser.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				if _tag(parser) == "t":
					in_text = false
				elif _tag(parser) == "si":
					result.append(value)
	return result


static func _sheet_cells(parser: XMLParser, shared: PackedStringArray) -> Dictionary:
	var values := {}
	var address := ""
	var cell_type := ""
	var value := ""
	var in_value := false
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				match _tag(parser):
					"c":
						address = _attribute(parser, "r") if not parser.is_empty() else ""
						cell_type = _attribute(parser, "t")
						value = ""
					"v", "t":
						in_value = not address.is_empty() and not parser.is_empty()
			XMLParser.NODE_TEXT:
				if in_value:
					value += parser.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				match _tag(parser):
					"v", "t":
						in_value = false
					"c":
						if cell_type == "s":
							var index := value.to_int() if value.is_valid_int() else -1
							value = shared[index] if index >= 0 and index < shared.size() else ""
						if not address.is_empty() and not value.is_empty() and cell_type != "e":
							values[address] = value
						address = ""
	return values


static func _tag(parser: XMLParser) -> String:
	return parser.get_node_name().get_slice(":", parser.get_node_name().get_slice_count(":") - 1)


static func _attribute(parser: XMLParser, id: String) -> String:
	for index in parser.get_attribute_count():
		var name := parser.get_attribute_name(index)
		if name == id or name.ends_with(":" + id):
			return parser.get_attribute_value(index)
	return ""


static func _positive_int(value: String) -> int:
	var number := value.strip_edges()
	if not number.is_valid_float():
		return 0
	return maxi(0, floori(number.to_float()))


static func _error(message: String) -> Dictionary:
	return {"ok": false, "error": message}
