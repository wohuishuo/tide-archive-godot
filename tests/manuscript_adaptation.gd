extends SceneTree
const Adapter = preload("res://scripts/manuscript_adaptation.gd")
const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")
var checks := 0
var failures: Array[String] = []
const PERSON := {"name": "叶知秋", "role": "乡村医生", "hp": 12, "skills": {"observe": 58, "reason": 67, "resolve": 56, "fight": 31, "agility": 65}}

func expect(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures.append(label)

func walk(s: RefCounted, target: String) -> bool:
 var choices: Array = s.current().choices
 for i in choices.size():
  if choices[i].to == target and s.available(choices[i]):
   return s.choose(i)
 return false

func session(story: Dictionary, seed_value: int = 77) -> RefCounted:
 var s := Session.new()
 s.start(story, PERSON, seed_value)
 return s

func _initialize() -> void:
 var small := "# 河口来信\n许姨把一封没有邮戳的信放在桌边。她说：潮水会退，等信的人不会总在原地。\n\n门背写着 {{name}}，只是信中一个未填写的称呼，不该被改成玩家姓名。"
 var large := ""
 for chapter in 35:
  large += "# 第%d章 河堤上的灯\n" % (chapter + 1)
  for paragraph in 5:
   large += "巡堤员把旧灯放在石阶上，灯座下面夹着当天的水位表。她先记下刻度，再回去告诉等候的人：今晚不必冒险过河。河面上有橹声，却看不见船；这并不足以说明有人失踪。\n\n"
 var fixtures := [small, large]
 var styles := ["archive", "broadcast"]
 var ids: Array[String] = []
 for source_text: String in fixtures:
  var source := Importer.from_text(source_text, "河口来信")
  expect(source.ok, "source import succeeds")
  if not source.ok:
   continue
  var original: Dictionary = source.story.duplicate(true)
  for style: String in styles:
   var result := Adapter.adapt(source.story, style)
   expect(result.ok, "adapter validates " + style + ": " + str(result.get("error", "")))
   if not result.ok:
    continue
   var story: Dictionary = result.story
   expect(source.story == original, "source unchanged")
   expect(Adapter.adapt(source.story, style) == result, "adaptation is reproducible")
   expect(not ids.has(story.id), "different source/style have unique ids")
   ids.append(story.id)
   var pages: Array = []
   var source_pages: Array = []
   var map := {}
   for scene: Dictionary in source.story.scenes:
    if scene.get("speaker", "") == "卷内原文":
     source_pages.append(scene)
   for scene: Dictionary in story.scenes:
    expect(not map.has(scene.id), "scene ids unique")
    map[scene.id] = scene
    if scene.get("manuscript_original", false):
     pages.append(scene)
    else:
     expect(scene.text.begins_with("【增写游戏情境】"), "invented frame clearly labeled")
   expect(pages.size() == source_pages.size(), "all source pages preserved")
   for i in pages.size():
    expect(pages[i].text == source_pages[i].text, "page text byte-for-byte intact")
    expect(not pages[i].personalize, "literal original placeholders remain original")
    expect(pages[i].source_scene_id == source_pages[i].id, "page provenance retained")
   var evidence_count := 0
   for scene: Dictionary in story.scenes:
    if str(scene.id).begins_with("evidence_"):
     evidence_count += 1
     var index := int(str(scene.id).trim_prefix("evidence_"))
     var page_index := 0 if mini(12, pages.size()) == 1 else int(index * (pages.size() - 1) / float(mini(12, pages.size()) - 1))
     var excerpt: String = pages[page_index].text.substr(0, mini(84, pages[page_index].text.length()))
     expect(scene.text.contains(excerpt) and scene.clue.ends_with(excerpt), "quoted evidence is actual source text")
     expect(not scene.personalize, "quoted original placeholders are not substituted")
   expect(evidence_count <= 12, "large manuscripts have bounded checkpoints")
   expect(story.events[0].id.begins_with(style), "frame owns distinct event pool")
   expect(story.scenes[0].text.contains("{{name}}") and story.scenes[0].text.contains("{{role}}"), "investigator plays actor role")
   var s := session(story)
   expect(s.investigator.name == PERSON.name and s.investigator.role == PERSON.role, "imported character passed through")
   expect(walk(s, "read_0") and walk(s, "inquiry_0"), "investigate real first page")
   expect(walk(s, "review_0") and walk(s, "evidence_0"), "safe evidence route bypasses dice")
   expect(walk(s, "adapt_hub") and walk(s, "adapt_source") and walk(s, "adapt_hub"), "record provenance")
   expect(walk(s, "adapt_conclusion") and walk(s, "adapt_verified"), "deduction and verified ending obtainable")
   var replay := Session.new()
   expect(replay.restore(story, s.serialize()), "adaptation journal replays")
   expect(replay.scene_id == "adapt_verified" and replay.clues == s.clues, "replay preserves inference")
   s = session(story)
   expect(walk(s, "read_0") and walk(s, "adapt_withdraw"), "early safe ending obtainable")
   s = session(story)
   expect(walk(s, "read_0"), "enter reading flow")
   for i in pages.size():
    expect(s.current().text == pages[i].text, "reading route displays exact current page")
    expect(walk(s, "read_%d" % (i + 1) if i + 1 < pages.size() else "adapt_hub"), "uninterrupted reading advances")
   expect(not walk(s, "adapt_verified"), "unearned inference ending locked")
   expect(walk(s, "adapt_sealed"), "unverified sealed ending obtainable")
   var found_care := false
   var found_survivor := false
   for seed_value in range(1, 65):
    s = session(story, seed_value)
    walk(s, "read_0")
    walk(s, "inquiry_0")
    # Pick observe, not the safe alternate.
    s.choose(0)
    if s.scene_id == "wound_0":
     var before: int = s.hp
     found_care = walk(s, "review_0") and s.hp > before and s.equipment_id == ""
    s = session(story, seed_value)
    walk(s, "read_0")
    for i in pages.size():
     walk(s, "read_%d" % (i + 1) if i + 1 < pages.size() else "adapt_hub")
    walk(s, "adapt_last")
    if s.scene_id == "adapt_last":
     found_survivor = walk(s, "adapt_survivor")
    if found_care and found_survivor:
     break
   expect(found_care, "failure injury has usable field care")
   expect(found_survivor, "risk survival fourth ending reachable with native dice")
 expect(not Adapter.adapt({}, "archive").ok, "invalid story rejected")
 var source: Dictionary = Importer.from_text(small, "河口来信").story
 expect(not Adapter.adapt(source, "unknown").ok, "unknown style rejected")
 var wrong := {"id": "not_manuscript", "title": "case", "entry": "end", "scenes": [{"id": "end", "title": "end", "text": "fiction", "ending": "end", "choices": []}]}
 expect(not Adapter.adapt(wrong).ok, "non-manuscript package rejected")
 print("Manuscript adaptation: %d checks, %d failures." % [checks, failures.size()])
 for failure: String in failures:
  printerr("FAIL: ", failure)
 quit(0 if failures.is_empty() else 1)
