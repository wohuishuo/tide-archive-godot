class_name StoryImport
extends RefCounted
## Offline content import. Imported prose remains the manuscript the player reads.

const Office = preload("res://scripts/office_import.gd")
const Inspection = preload("res://scripts/scene_inspection.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const Catalog = preload("res://scripts/item_catalog.gd")
const BestiaryRef = preload("res://scripts/bestiary.gd")
const MAX_FILE_BYTES := 2 * 1024 * 1024
const MAX_PROSE_CHARS := 300_000
const PDF_TIMEOUT_MSEC := 20_000
const PDF_CHUNK_BYTES := 16 * 1024
const PAGE_CHARS := 520
const SKILLS := ["observe", "reason", "resolve"]
const DEFAULT_SKILLS := {"observe": 55, "reason": 55, "resolve": 50, "fight": 35, "agility": 50}
const RESERVED_STORY_IDS := [
	"zero_echo", "last_signal", "night_ferry", "glass_negative", "quiet_ward",
	"thirteenth_bell", "bulltown_revolver", "beneath_ground", "reef_oath", "black_goat_sanatorium",
	"field_training", "rain_drill", "keeper_practice", "keeper_practice_v1",
]
const SOURCE_CLUE := "已核验的稿页"
const HEADING_PATTERN := "(?im)^[ \t]*(?:#{1,6}[ \t]+[^\n]+|第[0-9一二三四五六七八九〇零十百千万两上中下]+[章节卷部回][^\n]*|(?:chapter|part)[ \t]+[0-9ivxlcdm]+(?:[ \t:.—-][^\n]*)?)[ \t]*$"
const CHARACTER_FIELDS := {
	"姓名": "name", "名字": "name", "name": "name",
	"职业": "role", "身份": "role", "role": "role",
	"简介": "bio", "经历": "bio", "bio": "bio",
	"观察": "observe", "observe": "observe",
	"推理": "reason", "reason": "reason",
	"意志": "resolve", "resolve": "resolve",
	"斗殴": "fight", "格斗": "fight", "fight": "fight",
	"敏捷": "agility", "agility": "agility",
	"生命值": "hp", "hp": "hp",
	"幸运": "luck", "luck": "luck",
}


static func from_path(path: String) -> Dictionary:
	var provider_uri := path.begins_with("content://")
	var filename := (path.uri_decode() if provider_uri else path).get_file()
	var extension := filename.get_extension().to_lower()
	var unknown_format := extension not in ["txt", "md", "json"]
	if extension == "docx" or (provider_uri and unknown_format and Office.is_zip(path)):
		var word := Office.word(path)
		return from_text(word.text, filename.get_basename() if extension == "docx" else "导入小说") if word.ok else word
	if extension == "doc":
		return _error("请先将旧版 Word .doc 另存为 .docx。")
	if unknown_format and not provider_uri:
		return _error("小说支持 TXT、Markdown、Word DOCX 或 JSON 文件。")
	var read := _read_text(path)
	if not read.ok:
		return read
	if extension == "json" or (unknown_format and read.text.strip_edges().begins_with("{")):
		var parsed := _parse_object(read.text)
		return validate(parsed.data, path.begins_with("res://cases/")) if parsed.ok else parsed
	return from_text(read.text, "导入小说" if unknown_format else filename.get_basename())


static func pdf_page_count(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var command := _pdf_tool("pdfinfo")
	if command.is_empty():
		return 0
	var result := _read_pdf_output(command, [path])
	if not result.ok:
		return 0
	for line in result.text.split("\n"):
		if line.begins_with("Pages:"):
			return line.get_slice(":", 1).strip_edges().to_int()
	return 0


static func from_pdf(path: String, first_page: int, last_page: int) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _error("找不到该 PDF。")
	if first_page < 1 or last_page < first_page or last_page - first_page >= 60:
		return _error("请选择有效页码，每次最多导入 60 页。")
	var command := _pdf_tool("pdftotext")
	if command.is_empty():
		return _error("系统找不到 pdftotext，请安装 Poppler 并将工具加入 PATH。")
	var args := PackedStringArray(["-enc", "UTF-8", "-f", str(first_page), "-l", str(last_page), path, "-"])
	var result := _read_pdf_output(command, args)
	if not result.ok:
		return result
	var extracted: String = result.text
	if extracted.length() > MAX_PROSE_CHARS:
		return _error("这段 PDF 的正文超过 30 万字符，请缩小页码范围。")
	var pages: Array[Dictionary] = []
	var sections := extracted.split("\f")
	for index in sections.size():
		var section := _normalize_text(sections[index]).strip_edges()
		if not section.is_empty():
			_add_pages(pages, section, "PDF 第 %d 页" % (first_page + index), index)
	if pages.is_empty():
		return _error("所选页没有可提取的文字。扫描件请先离线 OCR，或保存为 UTF-8 文本。")
	var title := "%s · %d–%d 页" % [path.get_file().get_basename().left(68), first_page, last_page]
	return _from_pages(title, extracted, pages)


static func _pdf_tool(tool: String) -> String:
	if OS.get_name() != "Windows":
		return tool
	var filename := tool + ".exe"
	var command := _windows_path_file(filename)
	if not command.is_empty() or tool != "pdftotext":
		return command
	# Some Git for Windows installations already include a compatible Xpdf tool.
	return _windows_path_file("../mingw64/bin/" + filename)


static func _windows_path_file(filename: String) -> String:
	for path in OS.get_environment("PATH").split(";", false):
		var directory := path.strip_edges().trim_prefix("\"").trim_suffix("\"")
		if directory.is_absolute_path():
			var candidate := directory.path_join(filename).simplify_path()
			if FileAccess.file_exists(candidate):
				return candidate
	return ""


static func _read_pdf_output(command: String, args: PackedStringArray) -> Dictionary:
	var process := OS.execute_with_pipe(command, args, false)
	if process.is_empty():
		return _error("无法启动 PDF 工具。请检查 pdftotext 或 pdfinfo 是否可用。")
	var stdout: FileAccess = process.stdio
	var stderr: FileAccess = process.stderr
	var pid: int = process.pid
	var deadline := Time.get_ticks_msec() + PDF_TIMEOUT_MSEC
	var bytes := PackedByteArray()
	# Read the UTF-8 bytes directly. OS.execute can decode them using the Windows code page.
	while true:
		var running := OS.is_process_running(pid)
		var chunk := stdout.get_buffer(PDF_CHUNK_BYTES)
		stderr.get_buffer(PDF_CHUNK_BYTES)
		bytes.append_array(chunk)
		if bytes.size() > MAX_PROSE_CHARS * 4:
			if running:
				OS.kill(pid)
			return _error("这段 PDF 的正文超过 30 万字符，请缩小页码范围。")
		if not running and chunk.is_empty():
			break
		if Time.get_ticks_msec() >= deadline:
			if running:
				OS.kill(pid)
			return _error("PDF 读取超时，请缩小页码范围后重试。")
		if chunk.is_empty():
			OS.delay_msec(10)
	if OS.get_process_exit_code(pid) != 0:
		return _error("无法读取 PDF。请检查页码以及文件的加密或复制限制。")
	return {"ok": true, "text": bytes.get_string_from_utf8()}


static func from_text(input: String, title_hint: String = "导入小说") -> Dictionary:
	var source := _normalize_text(input)
	if source.length() > MAX_PROSE_CHARS:
		return _error("小说最多可导入 30 万字符。请按卷拆分文件。")
	if source.strip_edges().is_empty():
		return _error("小说没有可读取的正文。")
	var title := title_hint.strip_edges().left(100)
	if title.is_empty():
		title = "导入小说"
	var first_line := source.strip_edges().get_slice("\n", 0)
	if first_line.begins_with("# ") and not first_line.substr(2).strip_edges().is_empty():
		title = first_line.substr(2).strip_edges().left(100)

	return _from_pages(title, source, _novel_pages(source))


static func _from_pages(title: String, source: String, pages: Array[Dictionary]) -> Dictionary:
	var scenes: Array[Dictionary] = []
	var artwork := ["archive", "station", "coast", "lighthouse"]
	var investigation_labels := ["观察本节细节", "推理本节脉络", "集中注意力复核本节"]
	var investigation_titles := ["观察记录", "推理记录", "复核记录"]
	var success_text := "检定成功。此节已加入调查笔记，归档时可以提交核验索引。"
	var fail_text := "检定失败。此节保留待复核状态，仍可继续阅读。"
	var checkpoints := 0
	for index in range(pages.size()):
		var page := pages[index]
		var scene_id := "page_%d" % index
		var next_id := "page_%d" % (index + 1) if index + 1 < pages.size() else "close"
		var art: String = artwork[page.chapter % artwork.size()]
		var choices: Array[Dictionary] = []
		var checkpoint: bool = page.chapter_end or page.number % 4 == 0
		if checkpoint:
			var skill_index := checkpoints % SKILLS.size()
			var confirm_id := "verify_%d" % index
			var fail_id := "doubt_%d" % index
			choices.append({
				"label": investigation_labels[skill_index],
				"to": confirm_id,
				"check": {"skill": SKILLS[skill_index], "difficulty": ["regular", "hard", "regular"][skill_index], "dice": [0, 0, -1][skill_index], "fail": fail_id},
			})
			choices.append({"label": "暂时合上这叠稿页" if next_id == "close" else "翻到下一页", "to": next_id})
			var follow: Array[Dictionary] = [{"label": "整理案头记录" if next_id == "close" else "翻到下一页", "to": next_id}]
			var confirmed := _scene(confirm_id, investigation_titles[skill_index], "导入内容", "流程提示", art, success_text, follow)
			confirmed.clue = SOURCE_CLUE
			scenes.append(confirmed)
			scenes.append(_scene(fail_id, "暂列存疑", "导入内容", "流程提示", art, fail_text, follow))
			checkpoints += 1
		else:
			choices.append({"label": "翻到下一页", "to": next_id})
		var reading := _scene(scene_id, page.heading, "稿页 · %d / %d" % [index + 1, pages.size()], "卷内原文", art, page.text, choices)
		if checkpoint and checkpoints % 2 == 1:
			reading.event = true
		scenes.append(reading)

	var closing: Array[Dictionary] = [
		{"label": "连同核验索引归档", "to": "ending_record", "requires": SOURCE_CLUE},
		{"label": "暂时封存", "to": "ending_seal"},
		{"label": "记为待复核", "to": "ending_publish"},
	]
	scenes.append(_scene("close", "阅读记录", "导入内容", "流程提示", "archive",
		"已读完本次导入的正文。请选择如何处理这次调查的记录。", closing))
	scenes.append(_ending("ending_record", "已归档", "已完成本次阅读，调查笔记保留了核验索引。"))
	scenes.append(_ending("ending_seal", "已封存", "已完成本次阅读，并暂时封存这份记录。"))
	scenes.append(_ending("ending_publish", "待复核", "已完成本次阅读，记录留待下一次调查复核。"))
	var events: Array[Dictionary] = [
		{"id": "review", "title": "复核窗口", "text": "获得一次记录提示。", "clue": "已标记待复核位置。"},
		{"id": "fatigue", "title": "阅读疲劳", "text": "本轮理智小幅下降。", "sanity": -2},
		{"id": "pause", "title": "即时整理", "text": "本轮理智小幅恢复。", "sanity": 2},
	]
	return validate({
		"id": "novel_" + (title + "\n" + source).sha256_text().left(16),
		"title": title,
		"subtitle": "本地导入",
		"description": "保留导入正文并加入独立的复核与分支流程。",
		"entry": "page_0",
		"characters": [],
		"scenes": scenes,
		"events": events,
	})


static func character_from_path(path: String) -> Dictionary:
	var provider_uri := path.begins_with("content://")
	var extension := (path.uri_decode() if provider_uri else path).get_extension().to_lower()
	var unknown_format := extension not in ["txt", "md", "json"]
	if extension == "xlsx":
		return character_from_xlsx(path)
	if extension == "docx":
		var word := Office.word(path)
		return character_from_text(word.text) if word.ok else word
	if provider_uri and unknown_format and Office.is_zip(path):
		var sheet := Office.character_sheet(path)
		if sheet.ok:
			return _character(sheet.person)
		var word := Office.word(path)
		return character_from_text(word.text) if word.ok else sheet
	if extension in ["doc", "xls"]:
		return _error("请先将旧版 Office 文件另存为 DOCX 或 XLSX。")
	if unknown_format and not provider_uri:
		return _error("人物卡支持 XLSX、DOCX、TXT、Markdown 或 JSON 文件。")
	var read := _read_text(path)
	if not read.ok:
		return read
	if extension == "json" or (unknown_format and read.text.strip_edges().begins_with("{")):
		var parsed := _parse_object(read.text)
		return _character(parsed.data) if parsed.ok else parsed
	return character_from_text(read.text)


static func character_from_xlsx(path: String, fallback_name: String = "") -> Dictionary:
	var sheet := Office.character_sheet(path, fallback_name)
	return _character(sheet.person) if sheet.ok else sheet


static func character_from_text(input: String) -> Dictionary:
	var source := _normalize_text(input).strip_edges()
	if source.length() > 32_000:
		return _error("人物卡最多可导入 32000 字符。")
	if source.is_empty():
		return _error("人物卡没有内容。")
	if source.begins_with("{") or source.begins_with("["):
		var parsed := _parse_object(source)
		return _character(parsed.data) if parsed.ok else parsed

	var fields: Dictionary = {}
	var skills: Dictionary = {}
	var bio: PackedStringArray = []
	for line in source.split("\n"):
		if line.strip_edges().is_empty():
			if not bio.is_empty():
				bio.append("")
			continue
		var colon := line.find(":")
		var full_colon := line.find("：")
		if colon == -1 or (full_colon != -1 and full_colon < colon):
			colon = full_colon
		var key: String = CHARACTER_FIELDS.get(line.left(colon).strip_edges().to_lower(), "") if colon > 0 else ""
		if key.is_empty():
			if fields.get("name", "").is_empty() and bio.is_empty():
				fields.name = line.strip_edges().trim_prefix("# ").strip_edges()
			else:
				bio.append(line)
			continue
		var value := line.substr(colon + 1).strip_edges()
		if DEFAULT_SKILLS.has(key):
			if not value.is_valid_int():
				return _error("人物卡的技能值须为 1–99 的整数。")
			skills[key] = value.to_int()
		elif key == "hp":
			if not value.is_valid_int():
				return _error("人物卡的生命值须为 1–100 的整数。")
			fields.hp = value.to_int()
		elif key == "luck":
			if not value.is_valid_int():
				return _error("人物卡的幸运值须为 1–99 的整数。")
			fields.luck = value.to_int()
		elif key == "bio":
			bio.append(value)
		else:
			fields[key] = value
	fields.bio = "\n".join(bio).strip_edges()
	fields.skills = skills
	return _character(fields)


static func _valid_skill_key(key: Variant) -> bool:
	return key is String and (DEFAULT_SKILLS.has(key) or StorySession.EXT_SKILLS.has(key) or StorySession.ATTR_NAMES.has(key) or key in ["sanity", "luck"])


static func _validate_check_dict(check: Variant, scene_id: String, scene_ids: Dictionary, allow_override_targets: bool) -> Dictionary:
	if not check is Dictionary or not _valid_skill_key(check.get("skill")):
		return _error("场景 %s 的判定须包含有效技能。" % scene_id)
	if check.has("difficulty"):
		if check.difficulty not in ["regular", "hard", "extreme"]:
			return _error("场景 %s 的判定等级须为 regular、hard 或 extreme。" % scene_id)
	elif check.has("dc") or not allow_override_targets:
		if not _whole_number(check.get("dc"), 0, 99):
			return _error("场景 %s 的 dc 须为 0–99 的整数。" % scene_id)
	if check.has("dice") and not _whole_number(check.dice, -2, 2):
		return _error("场景 %s 的奖励或惩罚骰须为 −2 至 2 的整数。" % scene_id)
	if not allow_override_targets:
		if not _nonempty_string(check.get("fail")) or not scene_ids.has(check.fail):
			return _error("场景 %s 的判定缺少有效的失败去向。" % scene_id)
	elif check.has("fail") and (not _nonempty_string(check.fail) or not scene_ids.has(check.fail)):
		return _error("场景 %s 的替代判定 fail 须指向已定义的场景。" % scene_id)
	if allow_override_targets and check.has("to") and (not _nonempty_string(check.to) or not scene_ids.has(check.to)):
		return _error("场景 %s 的替代判定 to 须指向已定义的场景。" % scene_id)
	if allow_override_targets and check.has("minutes") and not _whole_number(check.minutes, 0, 1000000):
		return _error("场景 %s 的替代判定 minutes 须为 0–1000000 的整数。" % scene_id)
	if allow_override_targets and check.has("label") and not check.label is String:
		return _error("场景 %s 的替代判定 label 须为文字。" % scene_id)
	if check.has("pushable") and not check.pushable is bool:
		return _error("场景 %s 的判定 pushable 须为 true 或 false。" % scene_id)
	if check.has("push_fail") and (not _nonempty_string(check.push_fail) or not scene_ids.has(check.push_fail)):
		return _error("场景 %s 的判定 push_fail 须指向已定义的场景。" % scene_id)
	if check.has("great"):
		var great: Variant = check.great
		if not great is Dictionary:
			return _error("场景 %s 的 great 须为对象。" % scene_id)
		if great.has("to") and (not _nonempty_string(great.to) or not scene_ids.has(great.to)):
			return _error("场景 %s 的 great.to 须指向已定义的场景。" % scene_id)
		if great.has("clue") and not _nonempty_string(great.clue):
			return _error("场景 %s 的 great.clue 须为非空文字。" % scene_id)
		if great.has("text") and not great.text is String:
			return _error("场景 %s 的 great.text 须为文字。" % scene_id)
	return {"ok": true}


static func validate(story: Dictionary, allow_bundled_id: bool = false) -> Dictionary:
	for field in ["id", "title", "entry"]:
		if not _nonempty_string(story.get(field)):
			return _error("剧本缺少有效的 %s。" % field)
	if not allow_bundled_id and RESERVED_STORY_IDS.has(story.id):
		return _error("导入剧本不能使用内置案件编号：%s。" % story.id)
	for field in ["subtitle", "description"]:
		if not story.get(field, "") is String:
			return _error("剧本的 %s 须为文字。" % field)
	if not _whole_number(story.get("starting_sanity", 100), 1, 100):
		return _error("初始理智须为 1–100 的整数。")
	if not story.get("field_rules", false) is bool:
		return _error("field_rules 须为 true 或 false。")
	if story.has("loadout") and not story.loadout is bool:
		return _error("loadout 须为 true 或 false。")
	if story.has("pack_slots") and not _whole_number(story.pack_slots, 1, 5):
		return _error("pack_slots 须为 1–5 的整数。")
	if story.has("time_limit") and not _whole_number(story.time_limit, 0, 1000000):
		return _error("time_limit 须为 0–1000000 的整数分钟。")
	if story.has("default_minutes") and not _whole_number(story.default_minutes, 0, 1000000):
		return _error("default_minutes 须为 0–1000000 的整数分钟。")
	if story.has("clock_start") and StorySession._parse_clock(story.clock_start) < 0:
		return _error("clock_start 须为 24 小时制 HH:MM。")
	if story.has("briefing") and not (story.briefing is String or story.briefing is Dictionary):
		return _error("briefing 须为文字或对象。")
	if story.has("portraits") and not (story.portraits is Dictionary or story.portraits is Array):
		return _error("portraits 须为对象或列表。")
	if story.has("chapter_recaps"):
		var recaps: Variant = story.chapter_recaps
		if not recaps is Dictionary:
			return _error("chapter_recaps 须为章节名到简介的对象。")
		for k: Variant in recaps:
			if not k is String or not recaps[k] is String:
				return _error("chapter_recaps 的键值须为文字。")
	var contacts: Variant = story.get("contacts", [])
	var deductions: Variant = story.get("deductions", [])
	if not contacts is Array or not deductions is Array:
		return _error("contacts 和 deductions 须为列表。")
	var contact_ids: Dictionary = {}
	for contact: Variant in contacts:
		if not contact is Dictionary or not _nonempty_string(contact.get("id")) or not _nonempty_string(contact.get("name")):
			return _error("联系人需要有效的 id 和 name。")
		if contact_ids.has(contact.id):
			return _error("联系人编号须唯一。")
		contact_ids[contact.id] = true
	var deduction_ids: Dictionary = {}
	var deduction_clues: Dictionary = {}
	for deduction: Variant in deductions:
		if not deduction is Dictionary:
			return _error("每条推论须为对象。")
		for field in ["id", "title", "clue", "text"]:
			if not _nonempty_string(deduction.get(field)):
				return _error("推论需要有效的 id、title、clue 和 text。")
		if deduction_ids.has(deduction.id) or deduction_clues.has(deduction.clue):
			return _error("推论编号和产出线索须唯一。")
		deduction_ids[deduction.id] = true
		deduction_clues[deduction.clue] = true
		var required: Variant = deduction.get("requires_all")
		if not required is Array or required.size() < 2:
			return _error("每条推论至少需要两条不同线索。")
		var unique: Dictionary = {}
		for clue: Variant in required:
			if not _nonempty_string(clue) or unique.has(clue) or clue == deduction.clue:
				return _error("推论前提须为不同的有效线索，不能包含产出线索。")
			unique[clue] = true
	var scenes: Variant = story.get("scenes")
	var characters: Variant = story.get("characters", [])
	var events: Variant = story.get("events", [])
	var equipment: Variant = story.get("equipment", [])
	if not scenes is Array or scenes.is_empty():
		return _error("剧本至少需要一个场景。")
	if not characters is Array or not events is Array or not equipment is Array:
		return _error("剧本的 characters、events 和 equipment 须为列表。")

	var gear_ids: Dictionary = {}
	for item: Variant in equipment:
		if not item is Dictionary or not _nonempty_string(item.get("id")) or not _nonempty_string(item.get("name")):
			return _error("每件装备都需要有效的编号和名称。")
		if gear_ids.has(item.id) or not item.get("description", "") is String:
			return _error("装备编号须唯一，description 须为文字。")
		if not _whole_number(item.get("fight_bonus", 0), 0, 50) or not _whole_number(item.get("guard", 0), 0, 50) or not _whole_number(item.get("heal", 0), 0, 100):
			return _error("装备的斗殴加值、减伤和治疗须为有效整数。")
		if item.has("charges") and (not (story.has("pack_slots") or story.get("loadout", false)) or int(item.get("heal", 0)) <= 0 or not _whole_number(item.charges, 1, 9)):
			return _error("charges 仅用于背包或装备栏模组的治疗物品，须为 1–9 的整数。")
		if item.has("slot") and item.slot not in ["weapon", "armor", "tool", "medical"]:
			return _error("装备 %s 的 slot 须为 weapon、armor、tool 或 medical。" % item.id)
		if item.has("damage") and not Combat.valid_dice_expr(item.damage):
			return _error("装备 %s 的 damage 须为有效骰子表达式。" % item.id)
		if item.has("skill") and item.skill not in ["brawl", "throw", "firearms"]:
			return _error("装备 %s 的 skill 须为 brawl、throw 或 firearms。" % item.id)
		if item.has("impale") and not item.impale is bool:
			return _error("装备 %s 的 impale 须为 true 或 false。" % item.id)
		if item.has("skill_tags"):
			if not item.skill_tags is Array:
				return _error("装备 %s 的 skill_tags 须为列表。" % item.id)
			for tag: Variant in item.skill_tags:
				if not _valid_skill_key(tag):
					return _error("装备 %s 的 skill_tags 包含无效技能。" % item.id)
		if item.has("minutes_saved") and not _whole_number(item.minutes_saved, 0, 1000000):
			return _error("装备 %s 的 minutes_saved 须为非负整数。" % item.id)
		if item.has("scene_tag") and item.scene_tag != null and not _nonempty_string(item.scene_tag):
			return _error("装备 %s 的 scene_tag 须为非空文字。" % item.id)
		if item.has("cost") and item.cost != null and not _whole_number(item.cost, 0, 1000000):
			return _error("装备 %s 的 cost 须为非负整数。" % item.id)
		gear_ids[item.id] = true

	var normalized_characters: Array[Dictionary] = []
	var character_ids: Dictionary = {}
	for character in characters:
		var result := _character(character)
		if not result.ok:
			return result
		if character_ids.has(result.character.id):
			return _error("人物编号重复：%s。" % result.character.id)
		character_ids[result.character.id] = true
		normalized_characters.append(result.character)

	var all_clues: Dictionary = {}
	if story.has("timeline"):
		var tl: Variant = story.timeline
		if not tl is Array:
			return _error("timeline 须为列表。")
		for ev: Variant in tl:
			if not ev is Dictionary or StorySession._parse_clock(ev.get("at")) < 0 or not _nonempty_string(ev.get("title")) or not _nonempty_string(ev.get("text")):
				return _error("timeline 每项须包含有效时间 at、title 和 text。")
			if ev.has("sanity") and not _whole_number(ev.sanity, -100, 100):
				return _error("timeline 事件的 sanity 须为 −100 至 100 的整数。")
			if ev.has("clue"):
				if not _nonempty_string(ev.clue):
					return _error("timeline 事件的 clue 须为文字。")
				all_clues[ev.clue] = true

	var event_ids: Dictionary = {}
	for event in events:
		if not event is Dictionary or not _nonempty_string(event.get("id")) or not _nonempty_string(event.get("title")) or not _nonempty_string(event.get("text")):
			return _error("随机事件需要有效的 id、title 和 text。")
		if event_ids.has(event.id):
			return _error("随机事件编号重复：%s。" % event.id)
		event_ids[event.id] = true
		if not _whole_number(event.get("sanity", 0), -100, 100):
			return _error("随机事件 %s 的理智变化须为 −100 至 100 的整数。" % event.id)
		if event.has("clue"):
			if not _nonempty_string(event.clue):
				return _error("随机事件 %s 的线索须为文字。" % event.id)
			all_clues[event.clue] = true

	var scene_ids: Dictionary = {}
	for scene in scenes:
		if not scene is Dictionary or not _nonempty_string(scene.get("id")):
			return _error("每个场景都需要有效的 id。")
		if scene_ids.has(scene.id):
			return _error("剧本场景编号重复：%s。" % scene.id)
		scene_ids[scene.id] = true
		if not _nonempty_string(scene.get("title")) or not _nonempty_string(scene.get("text")):
			return _error("场景 %s 缺少标题或正文。" % scene.id)
		for field in ["place", "speaker", "art", "ending", "cue"]:
			if not scene.get(field, "") is String:
				return _error("场景 %s 的 %s 须为文字。" % [scene.id, field])
		if scene.has("cg") and scene.cg != null and not _nonempty_string(scene.cg):
			return _error("场景 %s 的 cg 须为非空文字。" % scene.id)
		if scene.has("vo") and scene.vo != null and not _nonempty_string(scene.vo):
			return _error("场景 %s 的 vo 须为非空文字。" % scene.id)
		for tag_field in ["required_tool_tag", "requires_tool_tag"]:
			if scene.has(tag_field) and scene[tag_field] != null and not _valid_tag_spec(scene[tag_field]):
				return _error("场景 %s 的 %s 须为非空文字或非空文字列表。" % [scene.id, tag_field])
		if scene.has("shop") and scene.shop != null:
			var shop_res := _validate_shop_dict(scene.shop, "场景 %s" % scene.id)
			if not shop_res.ok:
				return shop_res
		if scene.has("psychology") and scene.psychology != null:
			var psy: Variant = scene.psychology
			if not psy is Dictionary:
				return _error("场景 %s 的 psychology 须为对象。" % scene.id)
			if psy.has("speaker") and psy.speaker != null and not _nonempty_string(psy.speaker):
				return _error("场景 %s 的 psychology.speaker 须为非空文字。" % scene.id)
			if not _nonempty_string(psy.get("truth")) and not _nonempty_string(psy.get("lie_tell")):
				return _error("场景 %s 的 psychology 须提供 truth 或 lie_tell。" % scene.id)
			if psy.has("difficulty") and psy.difficulty != null and psy.difficulty not in ["regular", "hard", "extreme"]:
				return _error("场景 %s 的 psychology.difficulty 须为 regular、hard 或 extreme。" % scene.id)
			if psy.has("clue") and psy.clue != null:
				if not _nonempty_string(psy.clue):
					return _error("场景 %s 的 psychology.clue 须为非空文字。" % scene.id)
				all_clues[psy.clue] = true
		if scene.has("bribe") and scene.bribe is Dictionary and scene.bribe.has("clue") and _nonempty_string(scene.bribe.clue):
			all_clues[scene.bribe.clue] = true
		if not scene.get("personalize", false) is bool:
			return _error("场景 %s 的 personalize 须为 true 或 false。" % scene.id)
		if not scene.get("event", false) is bool:
			return _error("场景 %s 的 event 须为 true 或 false。" % scene.id)
		if scene.get("event", false) and events.is_empty():
			return _error("场景 %s 启用了随机事件，剧本需要至少一项事件。" % scene.id)
		if scene.has("event_pool"):
			var pool: Variant = scene.event_pool
			if not scene.get("event", false) or not pool is Array or pool.is_empty():
				return _error("场景 %s 的 event_pool 须为非空事件编号列表，并启用 event。" % scene.id)
			for event_id: Variant in pool:
				if not _nonempty_string(event_id) or not event_ids.has(event_id):
					return _error("场景 %s 的 event_pool 包含未定义的随机事件。" % scene.id)
		if scene.has("cue") and not scene.cue.is_valid_identifier():
			return _error("场景 %s 的 cue 须为有效音效编号。" % scene.id)
		if scene.has("clue"):
			if not _nonempty_string(scene.clue):
				return _error("场景 %s 的线索须为文字。" % scene.id)
			all_clues[scene.clue] = true
		for field in ["sanity_loss", "damage"]:
			if scene.has(field):
				var bounds: Variant = scene[field]
				if not bounds is Array or bounds.size() != 2 or not _whole_number(bounds[0], 0, 100) or not _whole_number(bounds[1], int(bounds[0]), 100):
					return _error("场景 %s 的 %s 须填 0–100 之间的最小值和最大值。" % [scene.id, field])
		if not scene.get("choices") is Array:
			return _error("场景 %s 的 choices 须为列表。" % scene.id)
		if scene.has("ending") and not _nonempty_string(scene.ending):
			return _error("场景 %s 的 ending 不能为空白。" % scene.id)
		if scene.choices.is_empty() != _nonempty_string(scene.get("ending")):
			return _error("场景 %s 须有选项，或设置结局名称。" % scene.id)
		var insp_errors := Inspection.validate(scene)
		if not insp_errors.is_empty():
			return _error("场景 %s 的勘验点无效：%s" % [scene.id, insp_errors[0]])
		if scene.has("time_text"):
			var ttexts: Variant = scene.time_text
			if not ttexts is Array:
				return _error("场景 %s 的 time_text 须为列表。" % scene.id)
			for entry: Variant in ttexts:
				if not entry is Dictionary or not _nonempty_string(entry.get("text")):
					return _error("场景 %s 的 time_text 须包含有效文字。" % scene.id)
				for tf in ["before", "after"]:
					if entry.has(tf) and StorySession._parse_clock(entry[tf]) < 0:
						return _error("场景 %s 的 time_text %s 须为 HH:MM。" % [scene.id, tf])
		for choice: Variant in scene.choices:
			if not choice is Dictionary:
				continue
			if choice.has("clue"):
				if not _nonempty_string(choice.clue):
					return _error("场景 %s 的选项线索须为非空文字。" % scene.id)
				all_clues[choice.clue] = true
			if choice.has("bribe") and choice.bribe is Dictionary and choice.bribe.has("clue") and _nonempty_string(choice.bribe.clue):
				all_clues[choice.bribe.clue] = true
			if choice.has("check") and choice.check is Dictionary:
				var gc: Variant = choice.check.get("great", {})
				if gc is Dictionary and gc.has("clue") and _nonempty_string(gc.clue):
					all_clues[gc.clue] = true
				for alt: Variant in choice.check.get("alternatives", []):
					if alt is Dictionary and alt.get("great") is Dictionary and _nonempty_string(alt.great.get("clue")):
						all_clues[alt.great.clue] = true
	if not scene_ids.has(story.entry):
		return _error("剧本入口 %s 指向不存在的场景。" % story.entry)
	for field in ["ko_scene", "mad_scene"]:
		if story.has(field) and (not _nonempty_string(story[field]) or not scene_ids.has(story[field])):
			return _error("剧本的 %s 须指向已定义的场景。" % field)

	var task_ids := {}
	if story.has("timed_tasks") and story.timed_tasks != null:
		if not story.timed_tasks is Array:
			return _error("timed_tasks 须为列表。")
		for t_idx in (story.timed_tasks as Array).size():
			var task: Variant = story.timed_tasks[t_idx]
			if not task is Dictionary:
				return _error("timed_tasks[%d] 须为对象。" % t_idx)
			var tid: Variant = task.get("id")
			if not _nonempty_string(tid):
				return _error("timed_tasks[%d] 缺少有效的 id。" % t_idx)
			if task_ids.has(tid):
				return _error("限时任务编号重复：%s。" % tid)
			task_ids[tid] = true
			if not _nonempty_string(task.get("title")):
				return _error("限时任务 %s 缺少有效的 title。" % tid)
			var exp_scene: Variant = task.get("expire_scene")
			if not _nonempty_string(exp_scene) or not scene_ids.has(exp_scene):
				return _error("限时任务 %s 的 expire_scene 须指向已定义的场景。" % tid)
			if task.has("start_scene") and task.start_scene != null:
				if not _nonempty_string(task.start_scene) or not scene_ids.has(task.start_scene):
					return _error("限时任务 %s 的 start_scene 须指向已定义的场景。" % tid)
			var has_minutes: bool = task.has("minutes") and task.minutes != null
			var has_deadline: bool = task.has("deadline") and task.deadline != null
			if not has_minutes and not has_deadline:
				return _error("限时任务 %s 须填写 minutes 或 deadline。" % tid)
			if has_minutes and not _whole_number(task.minutes, 1, 1000000):
				return _error("限时任务 %s 的 minutes 须为正整数。" % tid)
			if has_deadline and StorySession._parse_clock(task.deadline) < 0:
				return _error("限时任务 %s 的 deadline 须为 HH:MM。" % tid)
			if task.has("warn_minutes") and task.warn_minutes != null and not _whole_number(task.warn_minutes, 0, 1000000):
				return _error("限时任务 %s 的 warn_minutes 须为非负整数。" % tid)

	for clue: String in deduction_clues:
		if all_clues.has(clue):
			return _error("推论产出线索不能由场景或事件直接授予。")
	# Resolve chains from physical evidence; reject undefined or cyclic premises.
	var reachable := all_clues.duplicate()
	var remaining: Array = deductions.duplicate()
	while not remaining.is_empty():
		var progress := false
		for index in range(remaining.size() - 1, -1, -1):
			var deduction: Dictionary = remaining[index]
			if reachable.has_all(deduction.requires_all):
				reachable[deduction.clue] = true
				remaining.remove_at(index)
				progress = true
		if not progress:
			return _error("推论引用了未定义线索或循环前提。")
	all_clues = reachable
	if story.has("objectives_checklist") and story.objectives_checklist != null:
		if not story.objectives_checklist is Array:
			return _error("objectives_checklist 须为列表。")
		var obj_ids := {}
		for o_idx in (story.objectives_checklist as Array).size():
			var obj: Variant = story.objectives_checklist[o_idx]
			if not obj is Dictionary or not _nonempty_string(obj.get("id")) or not _nonempty_string(obj.get("title")):
				return _error("objectives_checklist[%d] 须包含有效 id 与 title。" % o_idx)
			if obj_ids.has(obj.id):
				return _error("目标清单编号重复：%s。" % obj.id)
			obj_ids[obj.id] = true
			if obj.has("required_clues") and obj.required_clues != null:
				if not obj.required_clues is Array:
					return _error("目标 %s 的 required_clues 须为列表。" % obj.id)
				for rc: Variant in obj.required_clues:
					if not _nonempty_string(rc):
						return _error("目标 %s 的 required_clues 须为非空文字。" % obj.id)
			if obj.has("required_scene") and obj.required_scene != null:
				if not _nonempty_string(obj.required_scene) or not scene_ids.has(obj.required_scene):
					return _error("目标 %s 的 required_scene 须指向已定义场景。" % obj.id)
			if obj.has("optional") and not obj.optional is bool:
				return _error("目标 %s 的 optional 须为 true 或 false。" % obj.id)

	if story.has("evacuation_options") and story.evacuation_options != null:
		if not story.evacuation_options is Array:
			return _error("evacuation_options 须为列表。")
		var evac_ids := {}
		for e_idx in (story.evacuation_options as Array).size():
			var ev: Variant = story.evacuation_options[e_idx]
			if not ev is Dictionary or not _nonempty_string(ev.get("id")) or not _nonempty_string(ev.get("title")) or not _nonempty_string(ev.get("method")):
				return _error("evacuation_options[%d] 须包含有效 id、title 与 method。" % e_idx)
			if evac_ids.has(ev.id):
				return _error("撤离方案编号重复：%s。" % ev.id)
			evac_ids[ev.id] = true
			if not _nonempty_string(ev.get("scene_id")) or not scene_ids.has(ev.scene_id):
				return _error("撤离方案 %s 的 scene_id 须指向已定义场景。" % ev.id)
			if ev.has("requires_tool_tag") and ev.requires_tool_tag != null and not _valid_tag_spec(ev.requires_tool_tag):
				return _error("撤离方案 %s 的 requires_tool_tag 无效。" % ev.id)
			if ev.has("min_credit") and ev.min_credit != null and not _whole_number(ev.min_credit, 0, 99):
				return _error("撤离方案 %s 的 min_credit 须为 0–99 的整数。" % ev.id)
			if ev.has("min_cash") and ev.min_cash != null and not _whole_number(ev.min_cash, 0, 1000000):
				return _error("撤离方案 %s 的 min_cash 须为非负整数。" % ev.id)
			if ev.has("requires_clue") and ev.requires_clue != null and not _valid_tag_spec(ev.requires_clue):
				return _error("撤离方案 %s 的 requires_clue 无效。" % ev.id)
			if ev.has("description") and ev.description != null and not ev.description is String:
				return _error("撤离方案 %s 的 description 须为文字。" % ev.id)

	for scene in scenes:
		if scene.has("bribe") and scene.bribe != null:
			var sb_res := _validate_bribe_dict(scene.bribe, "场景 %s" % scene.id, scene_ids)
			if not sb_res.ok:
				return sb_res
		for choice in scene.choices:
			if not choice is Dictionary or not _nonempty_string(choice.get("label")):
				return _error("场景 %s 存在缺少文字的选项。" % scene.id)
			if choice.has("combat"):
				if choice.has("to") and (not _nonempty_string(choice.to) or not scene_ids.has(choice.to)):
					return _error("场景 %s 的选项「%s」指向不存在的场景。" % [scene.id, choice.label])
			elif choice.has("bribe") and choice.bribe is Dictionary and _nonempty_string(choice.bribe.get("to")):
				if choice.has("to") and (not _nonempty_string(choice.to) or not scene_ids.has(choice.to)):
					return _error("场景 %s 的选项「%s」指向不存在的场景。" % [scene.id, choice.label])
			elif not _nonempty_string(choice.get("to")) or not scene_ids.has(choice.to):
				return _error("场景 %s 的选项「%s」指向不存在的场景。" % [scene.id, choice.label])
			for tag_field in ["requires_tool_tag", "required_tool_tag"]:
				if choice.has(tag_field) and choice[tag_field] != null and not _valid_tag_spec(choice[tag_field]):
					return _error("场景 %s 的选项 %s 须为非空文字或非空文字列表。" % [scene.id, tag_field])
			if choice.has("shop") and choice.shop != null:
				var cshop_res := _validate_shop_dict(choice.shop, "场景 %s 选项" % scene.id)
				if not cshop_res.ok:
					return cshop_res
			if choice.has("bribe") and choice.bribe != null:
				var cbribe_res := _validate_bribe_dict(choice.bribe, "场景 %s 选项" % scene.id, scene_ids)
				if not cbribe_res.ok:
					return cbribe_res
			for field in ["minutes", "max_elapsed"]:
				if choice.has(field) and not _whole_number(choice[field], 0, 1000000):
					return _error("选项的 %s 须为 0–1000000 的整数分钟。" % field)
			for field in ["once", "repeatable"]:
				if choice.has(field) and not choice[field] is bool:
					return _error("场景 %s 的选项 %s 须为 true 或 false。" % [scene.id, field])
			for field in ["before", "after"]:
				if choice.has(field) and StorySession._parse_clock(choice[field]) < 0:
					return _error("场景 %s 的选项 %s 须为 HH:MM。" % [scene.id, field])
			if choice.has("time_routes"):
				var tr: Variant = choice.time_routes
				if not tr is Array:
					return _error("场景 %s 的 time_routes 须为列表。" % scene.id)
				for entry: Variant in tr:
					if not entry is Dictionary or not _nonempty_string(entry.get("to")) or not scene_ids.has(entry.to):
						return _error("场景 %s 的 time_routes 须指向已定义的场景。" % scene.id)
					for tf in ["before", "after"]:
						if entry.has(tf) and StorySession._parse_clock(entry[tf]) < 0:
							return _error("场景 %s 的 time_routes %s 须为 HH:MM。" % [scene.id, tf])
			if choice.has("deduce") and (not _nonempty_string(choice.deduce) or not deduction_ids.has(choice.deduce)):
				return _error("选项 deduce 引用了未定义的推论。")
			for field in ["trust", "requires_trust"]:
				var values: Variant = choice.get(field, {})
				if not values is Dictionary:
					return _error("选项的 %s 须为联系人编号到整数的对象。" % field)
				for contact_id: Variant in values:
					if not _nonempty_string(contact_id) or not contact_ids.has(contact_id) or not _whole_number(values[contact_id], -100, 100):
						return _error("选项的 %s 需要已定义联系人和 −100 至 100 的整数。" % field)
			if choice.has("requires"):
				if not _nonempty_string(choice.requires) or not all_clues.has(choice.requires):
					return _error("场景 %s 的选项「%s」需要一条剧本中存在的线索。" % [scene.id, choice.label])
			var required_clues: Variant = choice.get("requires_all", [])
			if not required_clues is Array:
				return _error("场景 %s 的 requires_all 须为线索列表。" % scene.id)
			for clue: Variant in required_clues:
				if not _nonempty_string(clue) or not all_clues.has(clue):
					return _error("场景 %s 的选项「%s」引用了未定义的线索。" % [scene.id, choice.label])
			if not _whole_number(choice.get("min_sanity", 0), 0, 100):
				return _error("场景 %s 的最低理智要求须为 0–100 的整数。" % scene.id)
			if not _whole_number(choice.get("min_hp", 0), 0, 100):
				return _error("场景 %s 的最低生命值须为 0–100 的整数。" % scene.id)
			for field in ["equip", "requires_gear"]:
				var gear: Variant = choice.get(field, "")
				if not gear is String or (not gear.is_empty() and not gear_ids.has(gear)):
					return _error("场景 %s 的 %s 引用了未定义的装备。" % [scene.id, field])
			if not choice.get("treat", false) is bool or (choice.get("treat", false) and choice.has("equip")):
				return _error("场景 %s 的治疗选项须使用 treat: true，且不能同时更换装备。" % scene.id)
			var pack_action_count := int(choice.has("take")) + int(choice.has("wear")) + int(choice.get("stow", false) is bool and choice.get("stow", false)) + int(choice.get("treat", false) == true) + int(choice.has("equip"))
			for field in ["take", "wear", "requires_item"]:
				if choice.has(field) and (not story.has("pack_slots") or not _nonempty_string(choice[field]) or not gear_ids.has(choice[field])):
					return _error("%s 需要 pack_slots 和有效物品编号。" % field)
			if choice.has("stow") and (not story.has("pack_slots") or not choice.stow is bool):
				return _error("stow 需要 pack_slots 且须为 true 或 false。")
			if story.has("pack_slots"):
				if (not story.get("loadout", false) and choice.has("equip")) or pack_action_count > 1:
					return _error("背包选项只能执行 take、wear、stow 或 treat 之一，不能使用 equip。")
				if choice.has("wear") and int(choice.get("minutes", 0)) != 0:
					return _error("切换背包装备不消耗时间，wear 的 minutes 须为 0。")
				if (choice.has("take") or choice.has("wear") or choice.get("stow", false) or choice.get("treat", false)) and choice.has("check"):
					return _error("背包物品操作不能同时进行技能判定。")
			if choice.has("pushable") and not choice.pushable is bool:
				return _error("场景 %s 的选项 pushable 须为 true 或 false。" % scene.id)
			if choice.has("push_fail") and (not _nonempty_string(choice.push_fail) or not scene_ids.has(choice.push_fail)):
				return _error("场景 %s 的选项 push_fail 须指向已定义的场景。" % scene.id)
			for tkey in ["start_task", "complete_task"]:
				if choice.has(tkey) and choice[tkey] != null:
					if not _nonempty_string(choice[tkey]) or not task_ids.has(choice[tkey]):
						return _error("场景 %s 的选项 %s 引用了未定义的限时任务。" % [scene.id, tkey])
			if choice.has("repeat_text") and choice.repeat_text != null and not choice.repeat_text is String:
				return _error("场景 %s 的选项 repeat_text 须为文字。" % scene.id)
			if choice.has("check"):
				var chk_res := _validate_check_dict(choice.check, scene.id, scene_ids, false)
				if not chk_res.ok:
					return chk_res
				if choice.check.has("alternatives"):
					var alts: Variant = choice.check.alternatives
					if not alts is Array or alts.size() > 4:
						return _error("场景 %s 的 alternatives 须为最多 4 项的列表。" % scene.id)
					for alt: Variant in alts:
						var alt_res := _validate_check_dict(alt, scene.id, scene_ids, true)
						if not alt_res.ok:
							return alt_res
			if choice.has("combat"):
				var combat: Variant = choice.combat
				if not combat is Dictionary or not combat.get("enemy") is Dictionary:
					return _error("场景 %s 的 combat 须包含 enemy 对象。" % scene.id)
				var enemy: Dictionary = combat.enemy
				if enemy.has("monster_id"):
					if not _nonempty_string(enemy.monster_id) or not BestiaryRef.has_monster(str(enemy.monster_id)):
						return _error("场景 %s 的 combat.enemy.monster_id 引用了未知怪物。" % scene.id)
					if enemy.has("name") and not _nonempty_string(enemy.name):
						return _error("场景 %s 的 combat.enemy.name 须为非空文字。" % scene.id)
					if enemy.has("hp") and not _whole_number(enemy.hp, 1, 1000):
						return _error("场景 %s 的 combat.enemy.hp 须为 1–1000 的整数。" % scene.id)
					if enemy.has("brawl") and not _whole_number(enemy.brawl, 1, 99):
						return _error("场景 %s 的 combat.enemy.brawl 须为 1–99 的整数。" % scene.id)
					if enemy.has("dodge") and not _whole_number(enemy.dodge, 0, 99):
						return _error("场景 %s 的 combat.enemy.dodge 须为 0–99 的整数。" % scene.id)
					if enemy.has("damage") and not Combat.valid_dice_expr(enemy.damage):
						return _error("场景 %s 的 combat.enemy.damage 须为有效骰子表达式。" % scene.id)
				elif not _nonempty_string(enemy.get("name")) or not _whole_number(enemy.get("hp"), 1, 1000) or not _whole_number(enemy.get("brawl"), 1, 99) or not _whole_number(enemy.get("dodge", 0), 0, 99) or not Combat.valid_dice_expr(enemy.get("damage")):
					return _error("场景 %s 的 combat.enemy 字段无效。" % scene.id)
				if enemy.has("armor") and not _whole_number(enemy.armor, 0, 50):
					return _error("场景 %s 的 combat.enemy.armor 须为 0–50 的整数。" % scene.id)
				for target_key in ["win", "lose", "flee"]:
					if not _nonempty_string(combat.get(target_key)) or not scene_ids.has(combat[target_key]):
						return _error("场景 %s 的 combat.%s 须指向已定义的场景。" % [scene.id, target_key])
				if combat.has("flee_skills"):
					if not combat.flee_skills is Array or combat.flee_skills.is_empty():
						return _error("场景 %s 的 combat.flee_skills 须为非空技能列表。" % scene.id)
					for fs: Variant in combat.flee_skills:
						if not _valid_skill_key(fs):
							return _error("场景 %s 的 combat.flee_skills 包含无效技能。" % scene.id)

	var normalized := story.duplicate(true)
	normalized["subtitle"] = story.get("subtitle", "")
	normalized["description"] = story.get("description", "")
	normalized["characters"] = normalized_characters
	normalized["events"] = events.duplicate(true)
	return {"ok": true, "story": normalized}


static func _character(data: Variant) -> Dictionary:
	if not data is Dictionary or not _nonempty_string(data.get("name")):
		return _error("人物卡须填写姓名。")
	for field in ["id", "role", "bio", "occupation", "portrait"]:
		if data.has(field) and data[field] != null and not data[field] is String:
			return _error("人物卡的 %s 须为文字。" % field)
	var name: String = data.name.strip_edges()
	var role: String = str(data.get("role", "") if data.get("role") != null else "").strip_edges()
	var bio: String = str(data.get("bio", "") if data.get("bio") != null else "").strip_edges()
	if name.length() > 60 or role.length() > 70 or bio.length() > 6000:
		return _error("人物卡最多允许姓名 60 字符、职业 70 字符和简介 6000 字符。")
	if role.is_empty():
		role = "自定义调查员"
	var input_skills: Variant = data.get("skills", {})
	if not input_skills is Dictionary:
		return _error("人物卡的 skills 须为对象。")
	var skills := DEFAULT_SKILLS.duplicate()
	for skill in DEFAULT_SKILLS:
		var score: Variant = input_skills.get(skill, skills[skill])
		if not _whole_number(score, 1, 99):
			return _error("人物卡技能 %s 须为 1–99 的整数。" % skill)
		skills[skill] = int(score)
	var hp: Variant = data.get("hp", 10)
	if not _whole_number(hp, 1, 100):
		return _error("人物卡的生命值须为 1–100 的整数。")
	var has_luck: bool = data.has("luck") or data.has("幸运")
	var luck_value: Variant = data.get("luck", data.get("幸运"))
	if has_luck and not _whole_number(luck_value, 1, 99):
		return _error("人物卡的幸运值须为 1–99 的整数。")
	var has_san: bool = data.has("san")
	if has_san and not _whole_number(data.san, 1, 99):
		return _error("人物卡的理智 san 须为 1–99 的整数。")
	var has_mp: bool = data.has("mp")
	if has_mp and not _whole_number(data.mp, 0, 99):
		return _error("人物卡的魔法值 mp 须为 0–99 的整数。")
	var has_credit: bool = data.has("credit_rating") and data.get("credit_rating") != null
	if has_credit and not _whole_number(data.credit_rating, 0, 99):
		return _error("人物卡的信用评级 credit_rating 须为 0–99 的整数。")
	var has_spells: bool = (data.has("spells") and data.get("spells") != null) or (data.has("starting_spells") and data.get("starting_spells") != null)
	var normalized_spells: Array[String] = []
	if has_spells:
		var raw_spells: Variant = data.get("spells", data.get("starting_spells"))
		if not raw_spells is Array:
			return _error("人物卡的 spells 须为法术编号列表。")
		for sp: Variant in raw_spells:
			if not _nonempty_string(sp):
				return _error("人物卡的 spells 须包含非空法术编号。")
			var sp_id := str(sp).strip_edges()
			if not normalized_spells.has(sp_id):
				normalized_spells.append(sp_id)
	var normalized_ext := {}
	if data.has("skills_ext"):
		var ext: Variant = data.skills_ext
		if not ext is Dictionary:
			return _error("人物卡的 skills_ext 须为对象。")
		for k: Variant in ext:
			if not StorySession.EXT_SKILLS.has(k) or not _whole_number(ext[k], 0, 99):
				return _error("人物卡扩展技能 %s 无效或不在 0–99 之间。" % str(k))
			normalized_ext[k] = int(ext[k])
	var normalized_attrs := {}
	if data.has("attributes"):
		var attrs: Variant = data.attributes
		if not attrs is Dictionary:
			return _error("人物卡的 attributes 须为对象。")
		for k: Variant in attrs:
			if not StorySession.ATTR_NAMES.has(k) or not _whole_number(attrs[k], 1, 100):
				return _error("人物卡属性 %s 无效或不在 1–100 之间。" % str(k))
			normalized_attrs[k] = int(attrs[k])
	var normalized_inventory: Array[Dictionary] = []
	var has_inventory: bool = data.has("inventory") and data.get("inventory") != null
	if has_inventory:
		if not data.inventory is Array:
			return _error("人物卡的 inventory 须为列表。")
		for idx in (data.inventory as Array).size():
			var item_res := _normalize_inventory_item(data.inventory[idx], idx)
			if not item_res.ok:
				return item_res
			normalized_inventory.append(item_res.item)
	var has_cash: bool = data.has("cash") and data.get("cash") != null
	var cash_val: Variant = ""
	if has_cash:
		if data.cash is String:
			if str(data.cash).length() > 2000:
				return _error("人物卡的 cash 过长。")
			cash_val = str(data.cash).strip_edges()
		elif data.cash is Dictionary:
			cash_val = (data.cash as Dictionary).duplicate(true)
		elif (data.cash is int or data.cash is float) and not is_nan(float(data.cash)) and float(data.cash) >= 0.0:
			cash_val = int(data.cash) if (data.cash is int or floorf(float(data.cash)) == float(data.cash)) else float(data.cash)
		else:
			return _error("人物卡的 cash 须为数字、文字或对象。")
	var has_backstory: bool = data.has("backstory") and data.get("backstory") != null
	var backstory_val: Variant = ""
	if has_backstory:
		if data.backstory is String:
			if str(data.backstory).length() > 12000:
				return _error("人物卡的 backstory 过长。")
			backstory_val = str(data.backstory).strip_edges()
		elif data.backstory is Dictionary:
			backstory_val = (data.backstory as Dictionary).duplicate(true)
		else:
			return _error("人物卡的 backstory 须为文字或对象。")
	var id: String = str(data.get("id", "") if data.get("id") != null else "").strip_edges()
	if id.is_empty():
		id = "investigator_" + (name + "\n" + role + "\n" + bio).sha256_text().left(16)
	var character := {"id": id, "name": name, "role": role, "bio": bio, "hp": int(hp), "skills": skills}
	if has_luck:
		character["luck"] = int(luck_value)
	if has_san:
		character["san"] = int(data.san)
	if has_mp:
		character["mp"] = int(data.mp)
	if has_credit:
		character["credit_rating"] = int(data.credit_rating)
	if has_spells:
		character["spells"] = normalized_spells
	if data.has("occupation") and data.occupation != null:
		character["occupation"] = str(data.occupation).strip_edges()
	if data.has("portrait") and data.portrait != null:
		character["portrait"] = str(data.portrait).strip_edges()
	if data.has("skills_ext"):
		character["skills_ext"] = normalized_ext
	if data.has("attributes"):
		character["attributes"] = normalized_attrs
	if has_inventory:
		character["inventory"] = normalized_inventory
	if has_cash:
		character["cash"] = cash_val
	if has_backstory:
		character["backstory"] = backstory_val
	return {"ok": true, "character": character}


static func _normalize_inventory_item(raw_item: Variant, idx: int) -> Dictionary:
	if not raw_item is Dictionary or not _nonempty_string(raw_item.get("name")):
		return _error("人物卡 inventory[%d] 须包含有效物品名称 name。" % idx)
	var src: Dictionary = raw_item
	if src.has("qty") and src.qty != null and not _whole_number(src.qty, 1, 999):
		return _error("人物卡物品「%s」的 qty 须为 1–999 的整数。" % str(src.name))
	if src.has("slot") and src.slot != null and src.slot not in ["weapon", "armor", "tool", "medical"]:
		return _error("人物卡物品「%s」的 slot 须为 weapon、armor、tool 或 medical。" % str(src.name))
	if src.has("damage") and src.damage != null:
		if not src.damage is String or (not str(src.damage).is_empty() and not Combat.valid_dice_expr(src.damage)):
			return _error("人物卡物品「%s」的 damage 须为有效骰子表达式。" % str(src.name))
	if src.has("skill") and src.skill != null:
		if not src.skill is String or (not str(src.skill).is_empty() and src.skill not in ["brawl", "throw", "firearms"]):
			return _error("人物卡物品「%s」的 skill 须为 brawl、throw 或 firearms。" % str(src.name))
	if src.has("impale") and src.impale != null and not src.impale is bool:
		return _error("人物卡物品「%s」的 impale 须为 true 或 false。" % str(src.name))
	if src.has("db") and src.db != null and not src.db is bool:
		return _error("人物卡物品「%s」的 db 须为 true 或 false。" % str(src.name))
	if src.has("skill_tags") and src.skill_tags != null:
		if not src.skill_tags is Array:
			return _error("人物卡物品「%s」的 skill_tags 须为列表。" % str(src.name))
		for tag: Variant in src.skill_tags:
			if not _valid_skill_key(tag):
				return _error("人物卡物品「%s」的 skill_tags 包含无效技能。" % str(src.name))
	if src.has("heal") and src.heal != null and not _whole_number(src.heal, 0, 100):
		return _error("人物卡物品「%s」的 heal 须为 0–100 的整数。" % str(src.name))
	if src.has("charges") and src.charges != null and not _whole_number(src.charges, 1, 99):
		return _error("人物卡物品「%s」的 charges 须为 1–99 的整数。" % str(src.name))
	if src.has("guard") and src.guard != null and not _whole_number(src.guard, 0, 50):
		return _error("人物卡物品「%s」的 guard 须为 0–50 的整数。" % str(src.name))
	if src.has("minutes_saved") and src.minutes_saved != null and not _whole_number(src.minutes_saved, 0, 1000000):
		return _error("人物卡物品「%s」的 minutes_saved 须为非负整数。" % str(src.name))
	if src.has("scene_tag") and src.scene_tag != null and not _nonempty_string(src.scene_tag):
		return _error("人物卡物品「%s」的 scene_tag 须为非空文字。" % str(src.name))
	if src.has("cost") and src.cost != null and not _whole_number(src.cost, 0, 1000000):
		return _error("人物卡物品「%s」的 cost 须为非负整数。" % str(src.name))
	for text_field in ["notes", "description"]:
		if src.has(text_field) and src[text_field] != null and not src[text_field] is String:
			return _error("人物卡物品「%s」的 %s 须为文字。" % [str(src.name), text_field])

	var clean := src.duplicate(true)
	clean["name"] = str(src["name"]).strip_edges()
	for blank_str_key in ["damage", "skill"]:
		if clean.has(blank_str_key) and (clean[blank_str_key] == null or str(clean[blank_str_key]).is_empty()):
			clean.erase(blank_str_key)
	var catalog := Catalog.lookup(clean["name"])
	for key: Variant in catalog:
		if not clean.has(key) or clean[key] == null or (clean[key] is String and str(clean[key]).is_empty()):
			var val: Variant = catalog[key]
			clean[key] = val.duplicate(true) if (val is Dictionary or val is Array) else val
	for int_key in ["qty", "heal", "charges", "guard", "minutes_saved"]:
		if clean.has(int_key) and clean[int_key] != null:
			clean[int_key] = int(clean[int_key])
	if not clean.has("qty") or clean["qty"] == null:
		clean["qty"] = 1
	return {"ok": true, "item": clean}


static func _novel_pages(source: String) -> Array[Dictionary]:
	var heading_regex := RegEx.create_from_string(HEADING_PATTERN)
	var pages: Array[Dictionary] = []
	var start := 0
	var content_start := 0
	var heading := "开卷"
	var chapter := 0
	for match in heading_regex.search_all(source):
		var next := match.get_start()
		if not source.substr(content_start, next - content_start).strip_edges().is_empty():
			_add_pages(pages, source.substr(start, next - start), heading, chapter)
			chapter += 1
			start = next
		content_start = match.get_end()
		var candidate := match.get_string().strip_edges().lstrip("#").strip_edges().left(100)
		if not candidate.is_empty():
			heading = candidate
	_add_pages(pages, source.substr(start), heading, chapter)
	return pages


static func _add_pages(pages: Array[Dictionary], section: String, heading: String, chapter: int) -> void:
	var start := 0
	var page := 1
	while start < section.length():
		var length := mini(PAGE_CHARS, section.length() - start)
		var chunk := section.substr(start, length)
		if start + length < section.length():
			length = _page_break(chunk)
			chunk = chunk.left(length)
		pages.append({
			"heading": heading,
			"chapter": chapter,
			"number": page,
			"chapter_end": start + length == section.length(),
			"text": chunk,
		})
		start += length
		page += 1
	# Fold page-sized whitespace into the adjacent page without losing the source.
	var last := pages.size() - 1
	while last >= 0 and pages[last].chapter == chapter:
		if pages[last].text.strip_edges().is_empty():
			if last + 1 < pages.size():
				pages[last + 1].text = pages[last].text + pages[last + 1].text
			elif last > 0:
				pages[last - 1].text += pages[last].text
				pages[last - 1].chapter_end = true
			pages.remove_at(last)
		last -= 1


static func _page_break(chunk: String) -> int:
	var paragraph := chunk.rfind("\n\n")
	if paragraph >= PAGE_CHARS / 2:
		return paragraph + 2
	var line := chunk.rfind("\n")
	if line >= PAGE_CHARS * 3 / 5:
		return line + 1
	for offset in range(chunk.length() - 1, PAGE_CHARS * 2 / 3, -1):
		if chunk.substr(offset, 1) in "。！？；…!?;.":
			return offset + 1
	var space := chunk.rfind(" ")
	if space >= PAGE_CHARS * 9 / 10:
		return space + 1
	return chunk.length()


static func _scene(id: String, title: String, place: String, speaker: String, art: String,
		body: String, choices: Array[Dictionary]) -> Dictionary:
	return {"id": id, "title": title, "place": place, "speaker": speaker, "art": art, "text": body, "choices": choices}


static func _ending(id: String, title: String, body: String) -> Dictionary:
	var result := _scene(id, title, "调查终记", "案头记录", "lighthouse", body, [])
	result.ending = title
	return result


static func _normalize_text(source: String) -> String:
	return source.trim_prefix("\ufeff").replace("\r\n", "\n").replace("\r", "\n")


static func _read_text(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _error("无法读取文件，请检查文件权限。")
	var size := file.get_length()
	if size > MAX_FILE_BYTES:
		return _error("导入文件最大为 2 MiB。")
	var bytes := file.get_buffer(size)
	if bytes.size() != size:
		return _error("文件未能完整读取，请重新导入。")
	if bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF:
		bytes = bytes.slice(3)
	var contents := bytes.get_string_from_utf8()
	if contents.to_utf8_buffer() != bytes:
		return _error("请将文件另存为 UTF-8 编码后再导入。")
	return {"ok": true, "text": _normalize_text(contents)}


static func _parse_object(source: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(source) != OK:
		return _error("JSON 读取失败，请检查第 %d 行。" % parser.get_error_line())
	if not parser.data is Dictionary:
		return _error("JSON 的最外层须为对象。")
	return {"ok": true, "data": parser.data}


static func _valid_tag_spec(value: Variant) -> bool:
	if value is String:
		return not str(value).strip_edges().is_empty()
	if value is Array and not (value as Array).is_empty():
		for entry: Variant in value:
			if not _nonempty_string(entry):
				return false
		return true
	return false


static func _validate_shop_dict(shop: Variant, ctx: String) -> Dictionary:
	if not shop is Dictionary:
		return _error("%s 的 shop 须为对象。" % ctx)
	if shop.has("title") and shop.title != null and not shop.title is String:
		return _error("%s 的 shop.title 须为文字。" % ctx)
	if shop.has("max_tier") and shop.max_tier != null and shop.max_tier not in ["basic", "restricted", "black_market"]:
		return _error("%s 的 shop.max_tier 须为 basic、restricted 或 black_market。" % ctx)
	if shop.has("price_mult") and shop.price_mult != null:
		var pm: Variant = shop.price_mult
		if not (pm is int or pm is float) or is_nan(float(pm)) or float(pm) <= 0.0:
			return _error("%s 的 shop.price_mult 须为正数。" % ctx)
	if shop.has("items") and shop.items != null:
		if not shop.items is Array:
			return _error("%s 的 shop.items 须为列表。" % ctx)
		for it: Variant in shop.items:
			if it is String:
				if str(it).strip_edges().is_empty():
					return _error("%s 的 shop.items 包含空白名称。" % ctx)
			elif it is Dictionary:
				if not _nonempty_string(it.get("name")):
					return _error("%s 的 shop.items 须包含有效 name。" % ctx)
				if it.has("cost") and it.cost != null and not _whole_number(it.cost, 0, 1000000):
					return _error("%s 的 shop.items.cost 须为非负整数。" % ctx)
			else:
				return _error("%s 的 shop.items 项须为文字或对象。" % ctx)
	return {"ok": true}


static func _validate_bribe_dict(bribe: Variant, ctx: String, scene_ids: Dictionary) -> Dictionary:
	if not bribe is Dictionary:
		return _error("%s 的 bribe 须为对象。" % ctx)
	if not _nonempty_string(bribe.get("contact")):
		return _error("%s 的 bribe.contact 须为非空文字。" % ctx)
	if not _whole_number(bribe.get("cost"), 0, 1000000):
		return _error("%s 的 bribe.cost 须为非负整数。" % ctx)
	if bribe.has("trust") and bribe.trust != null and not _whole_number(bribe.trust, -100, 100):
		return _error("%s 的 bribe.trust 须为 −100 至 100 的整数。" % ctx)
	if bribe.has("clue") and bribe.clue != null and not _nonempty_string(bribe.clue):
		return _error("%s 的 bribe.clue 须为非空文字。" % ctx)
	if bribe.has("to") and bribe.to != null and (not _nonempty_string(bribe.to) or not scene_ids.has(bribe.to)):
		return _error("%s 的 bribe.to 须指向已定义场景。" % ctx)
	if bribe.has("difficulty") and bribe.difficulty != null and bribe.difficulty not in ["regular", "hard", "extreme"]:
		return _error("%s 的 bribe.difficulty 须为 regular、hard 或 extreme。" % ctx)
	return {"ok": true}


static func _nonempty_string(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()


static func _whole_number(value: Variant, lower: int, upper: int) -> bool:
	return (value is int or value is float) and value >= lower and value <= upper and floorf(value) == value


static func _error(message: String) -> Dictionary:
	return {"ok": false, "error": message}
