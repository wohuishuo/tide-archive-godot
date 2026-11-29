class_name ManuscriptAdaptation
extends RefCounted
## Deterministic, offline framing. Quoted text remains evidence, never an invented plot fact.
const Importer = preload("res://scripts/story_import.gd")
const MAX_PAGES := 2048
const MAX_CHECKPOINTS := 12
const FRAMES := {
 "archive": {
  "title": "封库之前", "role": "档案保管员", "place": "即将封闭的沿江档案馆",
  "art": "archive", "risk_art": "coast", "end_art": "lighthouse",
  "opening": "洪水预警传来时，档案馆只剩一盏应急灯。保管员请你在撤离前留下能够核查的摘录。走廊里的敲击与纸页翻动重合，但它们不是原作中发生的事情。你决定先读原文，再决定哪些话能够作为记录带走。",
  "risk": "档案架向走廊倾斜，潮水把应急灯映成两盏。你能在灯熄灭前辨认纸页上的字，也可以退回高处，在干燥桌面慢慢抄录。",
  "final": "水痕抵达最后一级台阶。保管员把防水箱摆在你面前：只有标明出处、分清原句与判断的记录，才能算完成核验。",
  "sound": "架后第三次敲击", "signal": "屋顶撤离灯", "helper": "保管员补上页签",
  "publish": "把核验索引交给退潮后接手的保管员"
 },
 "broadcast": {
  "title": "停播前的信号", "role": "电台监听员", "place": "暴风雨中的山顶转播站",
  "art": "station", "risk_art": "coast", "end_art": "lighthouse",
  "opening": "备用发电机只够撑到最后一次播报。监听员收到一份文字稿，却听见耳机在你翻页前先读出几个字。那是本次游戏增写的电台情境，不是原作事实。你需要核对稿件，避免把噪声、原句和自己的解释一起送进录音。",
  "risk": "浪涌让监听台冒出一线火星，耳机里的声音开始催你接通外线。你可以抓住片刻安静分辨字句，也可以切断耳机，在隔音间对照文字。",
  "final": "主塔指示灯逐格熄灭。监听员将最后一段录音位置留给你：要说明哪些是稿件原句，哪些只是今夜监听时产生的解释。",
  "sound": "抢先半拍的读稿声", "signal": "隔音间的备用线路", "helper": "监听员标出纸稿行号",
  "publish": "把核验索引交给下一班监听员"
 }
}


static func adapt(source_story: Dictionary, style: String = "archive") -> Dictionary:
 if not FRAMES.has(style):
  return {"ok": false, "error": "改编风格须为 archive 或 broadcast。"}
 var checked := Importer.validate(source_story)
 if not checked.ok:
  return checked
 var pages: Array[Dictionary] = []
 var total_chars := 0
 for scene: Dictionary in source_story.scenes:
  if scene.get("speaker", "") == "卷内原文" or (str(scene.id).begins_with("page_") and str(scene.get("ending", "")).is_empty()):
   pages.append(scene)
   total_chars += str(scene.text).length()
 if pages.is_empty():
  return {"ok": false, "error": "没有找到导入小说的原文稿页；请先以阅读模式导入文本或 Word。"}
 if pages.size() > MAX_PAGES or total_chars > 300000:
  return {"ok": false, "error": "本次改编超过 2048 页或 30 万字符，请分卷导入。"}
 var frame: Dictionary = FRAMES[style]
 var manuscript := ""
 for page: Dictionary in pages:
  manuscript += "%d:%s" % [str(page.text).length(), page.text]
 var title := str(source_story.title)
 var digest := (style + "\n" + title + "\n" + manuscript).sha256_text().left(20)
 var scenes: Array[Dictionary] = []
 var slots: Array[int] = []
 var count := mini(MAX_CHECKPOINTS, pages.size())
 for i in count:
  var slot := 0 if count == 1 else int(i * (pages.size() - 1) / float(count - 1))
  slots.append(slot)
 var evidence: Array[String] = []
 for i in count:
  var excerpt := _excerpt(pages[slots[i]].text)
  evidence.append("原文摘录 %d：%s" % [slots[i] + 1, excerpt])
 var provenance := "来源索引：%s；%d 页；%s" % [title, pages.size(), manuscript.sha256_text().left(12)]
 var inferred := "已区分原文摘录、出处与增写情境"
 scenes.append(_scene("adapt_brief", frame.title, frame.place, frame.art,
  "【增写游戏情境】\n你是{{name}}，职业是{{role}}。你带着自己的判断与经验来到这里。\n\n" + frame.opening + "\n\n原稿《" + title + "》的每一页将以【原作正文】独立展示。这里的危险、同伴和结局均属新增框架，不是对原作情节的断言。", [
   {"label": "带防水急救包进入调查", "to": "read_0", "equip": "adapt_aid"},
   {"label": "穿防护背心进入调查", "to": "read_0", "equip": "adapt_vest"},
   {"label": "带检修短棍进入调查", "to": "read_0", "equip": "adapt_bar"}
  ], true))
 for i in pages.size():
  var next := "read_%d" % (i + 1) if i + 1 < pages.size() else "adapt_hub"
  var choices: Array = [{"label": "翻到下一页原文" if i + 1 < pages.size() else "读完，整理游戏调查记录", "to": next}]
  if slots.has(i):
   choices.push_front({"label": "进入增写调查情境，核对这一页的实际字句", "to": "inquiry_%d" % slots.find(i)})
  choices.append({"label": "暂时撤离本次游戏调查", "to": "adapt_withdraw"})
  var reading := _scene("read_%d" % i, pages[i].title, "原作正文 · %d / %d" % [i + 1, pages.size()], frame.art, pages[i].text, choices)
  reading.speaker = "卷内原文"
  reading["source_scene_id"] = pages[i].id
  reading["manuscript_original"] = true
  scenes.append(reading)
 for i in count:
  var n := slots[i]
  var next := "read_%d" % (n + 1) if n + 1 < pages.size() else "adapt_hub"
  var quote := _excerpt(pages[n].text)
  var citation := "《%s》· 稿页 %d · %s" % [title, n + 1, pages[n].title]
  var inquiry := _scene("inquiry_%d" % i, "字句与回声", "增写调查 · " + citation, frame.risk_art,
   "【增写游戏情境】\n" + frame.risk + "\n\n【原文摘录】\n「" + quote + "」\n\n以上引句直接截自该页。游戏中的声音与危险不构成原作的隐藏真相。", [
    {"label": "观察纸上的字句，与原页核对", "to": "evidence_%d" % i, "check": {"skill": "observe", "difficulty": "regular", "fail": "wound_%d" % i}},
    {"label": "稳住意志，关闭干扰后核对", "to": "evidence_%d" % i, "check": {"skill": "resolve", "difficulty": "regular", "fail": "wound_%d" % i}},
    {"label": "退回安全桌面逐字抄录", "to": "review_%d" % i},
    {"label": "放弃这条摘录，继续读原稿", "to": next},
    {"label": "沿安全路线撤离", "to": "adapt_withdraw"}
   ])
  inquiry.event = true
  inquiry.event_pool = [style + "_sound", style + "_signal", style + "_helper"]
  scenes.append(inquiry)
  scenes.append(_scene("review_%d" % i, "不冒险也可以核验", "增写调查 · 安全桌面", frame.art,
   "【增写游戏情境】\n你离开危险处，对照出处 " + citation + " 逐字抄下原句。这里不要求你猜出作者未写出的事实。\n\n【原文摘录】\n「" + quote + "」", [
    {"label": "将摘录与准确出处收入笔记", "to": "evidence_%d" % i},
    {"label": "重新打开对应原文页", "to": "read_%d" % n},
    {"label": "退出本次调查", "to": "adapt_withdraw"}
   ]))
  var found := _scene("evidence_%d" % i, "有出处的一句话", "增写调查 · 摘录笔记", frame.art,
   "【增写游戏情境】\n你以当前调查员的身份保留一条可以回到原文核查的记录。\n\n【原文摘录】\n「" + quote + "」\n出处：" + citation + "。\n\n你没有把这个句子解释成原作未曾写出的凶手、诅咒或因果。", [
    {"label": "回到原稿继续阅读", "to": next},
    {"label": "去整理调查记录", "to": "adapt_hub"}
   ])
  found.clue = evidence[i]
  scenes.append(found)
  var wound := _scene("wound_%d" % i, "框架中的代价", "增写调查 · 撤退位置", frame.risk_art,
   "【增写游戏情境】\n你没有分清那一瞬间的字句，退开时手背被碎片划伤。这个伤势来自新增游戏情境，不会改动原作正文。你仍可以治疗、回安全处核对，或就此撤离。", [
    {"label": "使用急救包后回安全桌面", "to": "review_%d" % i, "treat": true},
    {"label": "压住伤口，退回桌面慢慢核对", "to": "review_%d" % i},
    {"label": "尝试敏捷撤出危险区", "to": "adapt_hub", "check": {"skill": "agility", "difficulty": "regular", "fail": "adapt_withdraw"}},
    {"label": "结束调查，离开危险区", "to": "adapt_withdraw"}
   ])
  wound.damage = [1, 2]
  wound.sanity_loss = [1, 3]
  scenes.append(wound)
 var hub_choices: Array = [
  {"label": "登记原稿页数、标题和内容指纹", "to": "adapt_source"},
  {"label": "将实际摘录与出处合成一项审慎结论", "to": "adapt_conclusion", "deduce": "adapt_boundary"},
  {"label": "带核验索引完成交接", "to": "adapt_verified", "requires": inferred},
  {"label": "暂时封存，留下未经核验的疑问", "to": "adapt_sealed"},
  {"label": "结束游戏调查并安全撤离", "to": "adapt_withdraw"},
  {"label": "冒险稳定最后的设备，保存额外记录", "to": "adapt_last", "check": {"skill": "resolve", "difficulty": "hard", "fail": "adapt_last_wound"}},
  {"label": "借力顶开检修门，取回备用记录", "to": "adapt_last", "check": {"skill": "fight", "difficulty": "regular", "fail": "adapt_last_wound"}}
 ]
 for i in count:
  hub_choices.append({"label": "补查原文第 %d 页的实际摘录" % (slots[i] + 1), "to": "review_%d" % i})
 scenes.append(_scene("adapt_hub", "最后的交接", "增写调查 · 决策处", frame.art,
  "【增写游戏情境】\n" + frame.final + "\n\n你可以补查已标记的原页。摘录只能证明原文写了什么，不能独自证明框架中的异常是什么。", hub_choices))
 var indexed := _scene("adapt_source", "原稿来源索引", "增写调查 · 出处登记", frame.art,
  "【增写游戏情境】\n标题：《%s》\n原稿页数：%d\n正文内容指纹：%s\n\n这些是本地稿件的可复核信息，不代表外部出版鉴定。" % [title, pages.size(), manuscript.sha256_text().left(12)], [{"label": "回到交接处", "to": "adapt_hub"}])
 indexed.clue = provenance
 scenes.append(indexed)
 scenes.append(_scene("adapt_conclusion", "结论的边界", "增写调查 · 推论完成", frame.art,
  "【增写游戏情境】\n你把有出处的原文摘录与本地稿件索引并列，明确标注：原作、引用、今夜新增的框架，是三种不同来源。你能够交接一份审慎的记录，而不是宣称解开作者没有写出的谜题。", [{"label": frame.publish, "to": "adapt_verified"}, {"label": "继续复核其他原页", "to": "adapt_hub"}]))
 scenes.append(_scene("adapt_last", "留住最后一份记录", "增写调查 · 应急设备", frame.risk_art,
  "【增写游戏情境】\n你稳住呼吸，关闭了反复惊扰调查的设备，把自己这一晚的经过另存为独立记录。它不属于小说正文，也不能取代正文的证据。", [{"label": "携独立记录撤离", "to": "adapt_survivor"}, {"label": "回交接处继续核验原稿", "to": "adapt_hub"}]))
 var last_wound := _scene("adapt_last_wound", "最后一道裂口", "增写调查 · 应急设备旁", frame.risk_art,
  "【增写游戏情境】\n设备破裂，你松开了开关。原稿仍在安全桌上；你的手背又添一道伤。现在仍有出路，没有哪一份记录值得你把回去的路也关上。", [{"label": "急救后带现有记录离开", "to": "adapt_survivor", "treat": true}, {"label": "停止操作，安全撤离", "to": "adapt_withdraw"}])
 last_wound.damage = [2, 3]
 scenes.append(last_wound)
 for ending: Array in [
  ["adapt_verified", "核验后交接", "你带出原文摘录、准确出处和明确标注的推论。接手者可以翻回每一页复核，而原作的结局仍是作者写下的那一个。"],
  ["adapt_sealed", "带着疑问封存", "你没有把不确定的解释当成答案。原稿原样留存，调查笔记标为待复核；这次游戏调查结束，书页仍等你回来。"],
  ["adapt_withdraw", "先回到安全处", "你沿安全路线离开增写情境。人物的伤势和调查记录留在这次游戏中，原稿每一页仍然完整。你没有义务用冒险换取一个肯定答案。"],
  ["adapt_survivor", "保住自己的记录", "你带着关于今夜框架经历的独立记录离开。它保住了你的见证；没有完成的原文核验仍标为未完成。"]
 ]:
  var scene := _scene(ending[0], ending[1], "增写游戏结局", frame.end_art, "【增写游戏情境】\n{{name}}，{{role}}。\n\n" + ending[2], [], true)
  scene.ending = ending[1]
  scenes.append(scene)
 var events: Array[Dictionary] = [
  {"id": style + "_sound", "title": frame.sound, "text": "【增写事件】声音催促你作出解释。你可以在核对时用意志关闭干扰，或退回桌面逐字抄录。", "sanity": -2},
  {"id": style + "_signal", "title": frame.signal, "text": "【增写事件】安全出口仍亮着；任何时候都可以结束调查撤离。", "sanity": 1},
  {"id": style + "_helper", "title": frame.helper, "text": "【增写事件】同伴提醒你：先记页码和引句，再提出推论。交接处可以补查标记页和登记出处。", "sanity": 2}
 ]
 return Importer.validate({
  "id": "adapt_" + digest, "title": title + " · " + frame.title,
  "subtitle": "离线改编 · " + frame.role, "description": "保留全部原作稿页；采用独立标注的" + frame.title + "游戏情境。",
  "entry": "adapt_brief", "starting_sanity": 75, "field_rules": true,
  "characters": source_story.get("characters", []).duplicate(true), "events": events,
  "equipment": [
   {"id": "adapt_aid", "name": "防水急救包", "description": "受伤后恢复最多 4 点生命，使用后耗尽。", "heal": 4},
   {"id": "adapt_vest", "name": "防护背心", "description": "每次伤害减少 2 点。", "guard": 2},
   {"id": "adapt_bar", "name": "检修短棍", "description": "斗殴 +15。", "fight_bonus": 15}
  ],
  "deductions": [{"id": "adapt_boundary", "title": "引句与出处的交叉核验", "requires_all": [evidence[0], provenance], "clue": inferred, "text": "原文摘录与稿件出处可交叉核查；增写情境的异常不因此成为原作事实。"}],
  "adaptation": {"version": 1, "style": style, "source_id": source_story.id, "source_title": title, "page_count": pages.size(), "manuscript_hash": manuscript.sha256_text()},
  "scenes": scenes
 })


static func _excerpt(text: String) -> String:
 return text.substr(0, mini(84, text.length()))


static func _scene(id: String, title: String, place: String, art: String, text: String, choices: Array, personalize: bool = false) -> Dictionary:
 return {"id": id, "title": title, "place": place, "speaker": "增写游戏情境", "art": art, "text": text, "choices": choices, "personalize": personalize}
