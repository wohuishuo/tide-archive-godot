extends RefCounted
## Caller supplies personally earned reports; this builder never reads other endings from saves.

const Importer = preload("res://scripts/story_import.gd")
const CASE_IDS := ["zero_echo", "last_signal", "night_ferry", "glass_negative", "quiet_ward"]
const DIRECT := {
	"zero_echo": ["ending_signal", "ending_safe", "ending_record"],
	"last_signal": ["rescue", "held"],
	"night_ferry": ["ending_record", "ending_rescue", "ending_release"],
	"glass_negative": ["ending_anonymous", "ending_correction", "ending_accountability"],
	"quiet_ward": ["end_terms", "end_amend", "end_witness"],
}
const DETAILS := {
	"zero_echo": "接收机的面板拆下来以后，原先遮着标签的胶布露出了黄色的一边。你把频道与记录载体分开写，不让一段声音替所有到场者回答。",
	"last_signal": "旧站寄来一张盐花结硬的值班纸。灯位、联络和人员去向原来挤在同一栏；换一张表并不能让它们自动成为同一件事。",
	"night_ferry": "渡口记录上有一条被潮水浸宽的横线。复查会不再要求你证明所有人的时间都能对齐，只请你指出哪些话是本人说的，哪些是你后来推定的。",
	"glass_negative": "接触样的白边保留着边号，旁边是没有放大的人脸。记录一个人曾经存在，并不要求再替她开一次没有征求同意的门。",
	"quiet_ward": "病区交班纸的复印件仍带着订书钉的锈点。你把床位、物件与签收人各列一行，不让一个床号替一个人完成交接。",
}
const SOURCE_ART := {"zero_echo":"echo_relay", "last_signal":"lighthouse", "night_ferry":"ferry_pier", "glass_negative":"glass_print", "quiet_ward":"ward_records"}


static func _text(value: Variant, maximum: int) -> bool:
	if not value is String or value.strip_edges().is_empty() or value.length() > maximum:
		return false
	for index in value.length():
		if value.unicode_at(index) < 32 or value.unicode_at(index) == 127:
			return false
	return true


static func _scene(id: String, title: String, text: String, choices: Array, art: String = "epilogue_table", clue: String = "") -> Dictionary:
	var scene := {"id": id, "title": title, "place": "桥南县 · 一九九九年潮线复查会", "art": art, "text": text, "choices": choices}
	if not clue.is_empty():
		scene.clue = clue
	return scene


static func build(reports: Array) -> Dictionary:
	if reports.size() < 2 or reports.size() > 5:
		return {"ok": false, "error": "请提交亲自完成的 2–5 个不同核心案件结案记录。"}
	var selected: Array[Dictionary] = []
	var seen := {}
	for supplied: Variant in reports:
		if not supplied is Dictionary:
			return {"ok": false, "error": "结案记录格式错误。"}
		for field in ["case_id", "case_title", "ending_id", "ending_title", "investigator"]:
			if not _text(supplied.get(field), 60 if field in ["case_id", "ending_id", "investigator"] else 180):
				return {"ok": false, "error": "结案记录缺少有效的 %s，或文字过长。" % field}
		var id: String = supplied.case_id
		if not CASE_IDS.has(id) or seen.has(id):
			return {"ok": false, "error": "请使用不同的核心案件记录；练习、重复案件和导入作品不计入。"}
		var source := Importer.from_path("res://cases/%s.json" % id)
		if not source.ok:
			return {"ok": false, "error": "无法核对原案件资料。"}
		var valid_ending := false
		if not supplied.ending_id in ["__fallen", "__lost"]:
			for scene: Dictionary in source.story.scenes:
				if scene.id == supplied.ending_id and scene.get("ending", "") == supplied.ending_title and not scene.get("ending", "").is_empty() and not scene.get("synthetic", false) and not scene.id in ["__fallen", "__lost"]:
					valid_ending = true
		if not valid_ending or source.story.title != supplied.case_title:
			return {"ok": false, "error": "结案记录与原案件不一致；请从已获得的结案柜重新选择。"}
		seen[id] = true
		var report := {}
		for field in ["case_id", "case_title", "ending_id", "ending_title", "investigator"]:
			report[field] = supplied[field]
		selected.append(report)
	selected.sort_custom(func(a: Dictionary, b: Dictionary): return a.case_id < b.case_id)
	return _assemble(selected)


static func _assemble(reports: Array[Dictionary]) -> Dictionary:
	var contacts: Array = []
	var people := {}
	var trust_needed := {}
	var signatures: PackedStringArray = []
	var original_clues: Array = []
	var witness_choices: Array = []
	var witness_scenes: Array = []
	var manifest: PackedStringArray = []
	var anonymous_manifest: PackedStringArray = []
	for report in reports:
		var person_id := "author_" + str(report.investigator).sha256_text().left(16)
		if not people.has(person_id):
			people[person_id] = true
			contacts.append({"id": person_id, "name": report.investigator})
			trust_needed[person_id] = 20
			signatures.append(report.investigator)
		var source_clue := "已核对《%s》本人结案：%s／%s" % [report.case_title, report.ending_title, report.investigator]
		original_clues.append(source_clue)
		manifest.append("《%s》：%s；记录人 %s" % [report.case_title, report.ending_title, report.investigator])
		anonymous_manifest.append("《%s》：%s" % [report.case_title, report.ending_title])
		var direct: bool = DIRECT[report.case_id].has(report.ending_id)
		var response_choice := {"label": "请%s转交本次署名授权单" % report.investigator, "to": "response_" + report.case_id, "trust": {person_id: 20}}
		if not direct:
			response_choice["requires"] = "跨卷核对证明登记状态需要更正"
			response_choice.label = "先完成跨卷核对，再请%s转交授权单" % report.investigator
		witness_choices.append({"label": "核对《%s》· %s" % [report.case_title, report.investigator], "to": "witness_" + report.case_id})
		witness_scenes.append(_scene("witness_" + report.case_id, "《%s》的原记录页" % report.case_title,
			"%s把自己的结案摘要放到桌上。封面写《%s》，本人抵达的结果是「%s」。今天的复查只引用这一份结果，不替任何没走过的岔路补词。\n\n%s\n\n%s" % [report.investigator, report.case_title, report.ending_title, DETAILS[report.case_id], "这份结案已留有可转交的记录渠道，可以现在询问记录人是否愿在本次更正中署名。旧案署名仍不等于本次授权。" if direct else "这份结案的转交条件还没有核实。本次先核对登记错误，再由记录人确认是否愿意转交；不能把尚待处理的结案当成已经开放的证人名单。"],
			[response_choice, {"label": "只摘录本人结案，不索取署名","to":"desk"}], "epilogue_table", source_clue))
		witness_scenes.append(_scene("response_" + report.case_id, "授权只到记录人的名字",
			"你把本次用途读给%s：只更正县级索引中把已结案统一记成「未结」的错误，保留结案的原意，不发表受访者的新住址或私人病历。\n\n%s愿意转交这份明确限定的申请，并同意自己的记录署名可以进入本次核验。不曾署名的当事人仍须另行征求意见，今天不拿他们的沉默当同意。\n\n你把这次答复另记日期，不倒填进旧卷。" % [report.investigator, report.investigator], [{"label":"保存本次答复，回到证据桌","to":"desk"}], "epilogue_table", "《%s》的本次转交范围已限定" % report.case_title))
	var provenance := ["登记簿将提交卷宗统一标为未结"]
	provenance.append_array(original_clues)
	var story := {
		"id": "followup_" + JSON.stringify(reports).sha256_text().left(24), "title": "潮线复查会", "subtitle": "桥南县 · 一九九九年秋", "entry": "hall", "starting_sanity": 90,
		"description": "由本人已完成的 %d 份不同结案记录生成。核对登记、分别征求署名授权，决定怎样更正旧卷。" % reports.size(),
		"contacts": contacts,
		"characters": [{"id":"reviewer","name":"沈禾","role":"复查记录员","bio":"你负责把来源、结论和授权写在不同的栏里。桌上的每一份结案都来自已经走完的调查，本次只沿用那份真实抵达的结果。","hp":10,"skills":{"observe":70,"reason":75,"resolve":70,"fight":35,"agility":55}}],
		"deductions": [
			{"id":"provenance","title":"不能把不同的结案都记成未结","requires_all":provenance,"clue":"跨卷核对证明登记状态需要更正","text":"逐份亲历结案与统一未结字段相冲突。更正应保留每份实际结果，不能把多卷不同的处置改成同一个圆满结局。"},
			{"id":"permission","title":"旧记录与新授权是两件事","requires_all":["旧案署名不等于本次公开授权",original_clues[0]],"clue":"更正历史与公开现名必须分开授权","text":"一份旧卷能证明它如何结案，却不能替记录人或受访者签署新的发表许可。可核验的历史更正先成立；本次实名由独立授权决定。"}
		],
		"scenes": []
	}
	var scenes: Array = story.scenes
	scenes.append(_scene("hall", "雨伞搁在门外", "县文化站借出一间小厅，门口还贴着上星期电影的海报。潮位表压在热水瓶下，来的人各带一只文件袋。没有人被要求重新讲一遍最害怕的夜晚。\n\n你收到的只是这些本人结案：\n" + "\n".join(manifest) + "\n\n总登记却把它们全写成了「未结」。卷宗移库前，你要决定是照抄这个省事的字段，还是留下可复核的更正。", [{"label":"把提交的卷宗摆上桌","to":"desk"}], "epilogue_hall"))
	var desk_choices := witness_choices.duplicate(true)
	desk_choices.append_array([
		{"label":"检查移库总登记","to":"registry"}, {"label":"核对本次公开的授权范围","to":"scope"},
		{"label":"对照全部亲历结案，形成跨卷核验","deduce":"provenance","to":"review"},
		{"label":"把历史事实和本次发表许可分开推论","deduce":"permission","to":"review"},
		{"label":"带上现有材料，准备处理意见","to":"copies"},
		{"label":"证据不足，暂停移库标注并留待复核","to":"ending_suspend"}
	])
	scenes.append(_scene("desk", "桌上不留空白的来源栏", "文件袋按案件分开，结案结果和记录人都保留原文。你可以先读任一卷，也可以先看总登记。拿到材料以后，仍需亲自做出推论；系统不会把看到两句话当作你已同意它们之间的关系。\n\n转交申请属于这一次复查，不会自动扩展旧授权。每个记录人的答复只计一次，不靠反复询问刷出同意。", desk_choices))
	scenes.append(_scene("registry", "一个方便归档的错误", "移库员指着总登记的铅字格：「旧系统没有这些结果选项，空着又过不了表，只好全填未结。」他没有伪造出新的夜晚，却把彼此不同的结案压成了一个错误状态。\n\n你保留这一页与填表说明。更正这个错误，首先需要逐份核对原记录，而不是宣布以前的每一个决定都正确。", [{"label":"带回错误字段和填表说明","to":"desk"}], "epilogue_table", "登记簿将提交卷宗统一标为未结"))
	scenes.append(_scene("scope", "签名不能复写", "一位家属把旧卷末尾的签名指给你看，问能否直接复印到这次发表许可上。你递给他一张空白的新表，写清用途、公开范围和可以拒绝的部分。\n\n当年的调查记录不因拒绝这次发表而失效，这次同意也不能回头改变当年的事实。你今天最多请求记录人授权自己的名字，不能用他们替所有受访者签名。", [{"label":"记下两种签名的边界","to":"desk"}], "epilogue_table", "旧案署名不等于本次公开授权"))
	scenes.append(_scene("review", "在结论后面留下前提", "你把刚完成的推论及其来源列在笔记里。旁边没有盖「全部属实」的章：总登记的状态错误可以被证明，不代表卷内每一句话都已经过本次重新核验。\n\n小厅的窗开了一条缝，纸角被吹起，你拿一只空水杯压住。更正的范围越具体，别人越能知道从哪里继续检查。", [{"label":"回证据桌补足另一条推论或征询","to":"desk"},{"label":"整理公开与封存的两份复制件","to":"copies"}]))
	scenes.append(_scene("copies", "两份复制件", "你把原件装回护袋，在复制件上标出处与更正页码。公开件只包含原结案状态和核验办法；私人联系方式、病历细节及地址不因移库而进入公开版本。\n\n匿名更正不需要把每个记录人推到台前。实名更正则须得到本次记录人的明确答复；未取得答复时，不能把空白签名栏打印成默认同意。", [{"label":"核对实名更正需要的答复","to":"consent"},{"label":"提交不公开现名的历史更正","requires_all":["跨卷核对证明登记状态需要更正","更正历史与公开现名必须分开授权"],"to":"decision"},{"label":"回去补证或征询","to":"desk"},{"label":"暂缓发表，保留核验材料","to":"ending_suspend"}]))
	scenes.append(_scene("consent", "逐个问，而不是一排签", "本次需要询问的记录人是：" + "、".join(signatures) + "。同一人参与两卷，只需确认本人一次；不同记录人的同意不能互相顶替。\n\n答复只允许在这次索引更正中署记录人的名字，不允许转贴受访者的私人去向。你把未答复的栏留白。", [{"label":"已取得每位记录人本次答复，提交限定实名更正","requires_trust":trust_needed,"requires_all":["跨卷核对证明登记状态需要更正","更正历史与公开现名必须分开授权"],"to":"ending_named"},{"label":"改用匿名历史更正","requires_all":["跨卷核对证明登记状态需要更正","更正历史与公开现名必须分开授权"],"to":"decision"},{"label":"返回分别征询，不强求同意","to":"desk"},{"label":"暂停，等待核验与答复","to":"ending_suspend"}]))
	scenes.append(_scene("decision", "更正只写已经证明的部分", "你逐字读出更正：原统一未结字段不准确，应按提交的本人结案逐项修订。以下结果照录，不替它们增加圆满或失败的评语：\n" + "\n".join(anonymous_manifest) + "\n\n公开稿不附现名，保留可向保管人申请核验的原件编号。不同意公开的人，没有因此丢掉自己经历过的历史。", [{"label":"以匿名版本完成更正","to":"ending_anonymous"},{"label":"再核对实名许可","to":"consent"},{"label":"暂缓签发","to":"ending_suspend"}]))
	for item in [
		["ending_anonymous","匿名更正","没有人的住址出现在更正页上。移库索引按实际结案分别改写，并注明本次只核对来源与状态，没有替各卷重判。\n\n几个月后，有人查到旧卷，先看见更正页，再沿编号申请复核。小厅里那些不同的夜晚终于没有被一个方便的词盖住。"],
		["ending_named","经同意的署名更正","更正页只印上本次明确授权的记录人：" + "、".join(signatures) + "。每份原结案仍保留自己的结果，署名只承担本次核验的范围，不替受访者作新的公开承诺。\n\n纸张送去装订时，新的授权单与旧案分袋保存。留下名字的人知道自己究竟为哪一句话签了名。"],
		["ending_suspend","带着问题暂停","你没有让迁库期限替证据下结论。原件编号、已核实部分与尚缺的答复分别封存，错误字段标注为待核，禁止沿用为新的事实依据。\n\n暂停不是把文件塞回看不见的地方。下一位保管人能读到明确的问题，也能找到继续核验的人。门外的伞已经干了，你把目录留在最上面。"],
	]:
		var end := _scene(item[0], item[1], item[2], [], "epilogue_hall")
		end.ending = item[1]
		scenes.append(end)
	scenes.append_array(witness_scenes)
	for page: Dictionary in scenes:
		if page.id.begins_with("witness_"):
			page.art = SOURCE_ART[page.id.trim_prefix("witness_")]
		elif page.id == "registry":
			page.art = "archive"
		elif page.id == "review":
			page.cue = "inference"
		elif page.id.begins_with("ending_"):
			page.cue = "ending"
	return Importer.validate(story)
