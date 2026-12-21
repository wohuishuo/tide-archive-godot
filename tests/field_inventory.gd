extends SceneTree
const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")
const Store = preload("res://scripts/save_store.gd")
# Updated for v5 (additive v5 serialize keys: wallet_cash, mp, max_mp, ticked_skills, v5_actions + v5 legacy case fields).
const V3_UNCHANGED_CASE_BASELINES := {
 "field_training":"31ba1b7a913068f25579d388a27b53870a448d86bb6b73f89cbad4896ca04bae",
 "keeper_practice":"c9a92dd8d80debb457e6c3c55d11e62e86d9bf623447899c1979af01d90dd9e1",
 "rain_drill":"44cd85b9e62ea3256c8153e7350dbed11fe813463faf01048bc41bed746c5a43"}
const BASELINES := {
 "field_training":"f0d70ef04ce139859f4159a5473a7f27e8313ab16718982cb1c4e0324c713b01",
 "glass_negative":"c3625435b35dfe221837d71abbb2f6559d6883dc6883ceea793c99b7330837fc",
 "keeper_practice":"d45755ba6e7b84169b2df3fdc532df9e86baff254d6c618380cfa6ee5b767789",
 "last_signal":"fff990675d131e1c5fd59255c0393e8849cb94761b0e5092902722bcfbb2c733",
 "night_ferry":"97922ff11aab7fc3b9cb39e7b9321604358c300cb78a47d30e761f705977c8c3",
 "rain_drill":"a5ddf012b79d8de25767f125efe835a6f9d98954d144e752f67fc100851951b0",
 "zero_echo":"84d616daa1cff47d2de74734bade34413ca551032b8229a4409e44f3de9af21e"}
var checks := 0
var failures: Array[String] = []

func expect(condition: bool, text: String) -> void:
 checks += 1
 if not condition:failures.append(text)

func fixture() -> Dictionary:
 return {"id":"pack_test","title":"装备","entry":"room","pack_slots":2,
 "equipment":[{"id":"med","name":"药盒","heal":2,"charges":2},{"id":"coat","name":"外套","guard":2},{"id":"bar","name":"撬棍","fight_bonus":15}],
 "scenes":[{"id":"room","title":"装备台","text":"选择","damage":[6,6],"choices":[
 {"label":"取药","to":"room","take":"med"},
 {"label":"取衣","to":"room","take":"coat"},
 {"label":"取棍","to":"room","take":"bar"},
 {"label":"持药","to":"room","wear":"med"},
 {"label":"穿衣","to":"room","wear":"coat"},
 {"label":"收起","to":"room","stow":true},
 {"label":"治疗","to":"room","treat":true,"repeatable":true},
 {"label":"涉险","to":"injury"},
 {"label":"带药继续","to":"room","requires_item":"med"},
 {"label":"另一处药","to":"room","take":"med"},
 {"label":"持棍","to":"room","wear":"bar"},
 {"label":"结束","to":"end"}]},
 {"id":"injury","title":"险地","text":"受伤","damage":[5,5],"choices":[{"label":"返回","to":"room"}]},
 {"id":"end","title":"结束","text":"结束","ending":"结束","choices":[]}]}

func _initialize() -> void:
 var story := fixture()
 expect(Importer.validate(story).ok,"valid inventory story")
 var s := Session.new()
 s.start(story,{"name":"调查员"},42)
 expect(s.inventory_summary().is_empty() and s.hp == 4,"starts empty and initial injury")
 expect(not s.choose(5) and not s.choose(6) and not s.choose(3) and not s.choose(8),"empty stow/heal/wear/item gates")
 expect(s.choose(0) and s.inventory_summary() == [{"id":"med","name":"药盒","active":false,"charges":2}],"take stows charged medicine")
 expect(s.available(s.current().choices[8]) and not s.available({"requires_gear":"med"}),"carried requirement includes stowed; active requirement does not")
 expect(not s.choose(0) and not s.choose(9),"unique item IDs prevent duplicate collecting")
 expect(s.choose(1) and s.inventory_summary().size() == 2 and not s.choose(2),"active plus stowed capacity bounded")
 expect(s.choose(3) and s.can_treat() and not s.choose(3),"wear carried healing item; already active locked")
 expect(not s.choose(2),"active item still counts toward capacity")
 expect(s.choose(6) and s.hp == 6 and s.equipment_id == "med" and s.inventory_summary()[0].charges == 1,"one treatment consumes exactly one charge")
 var restored := Session.new()
 var snapshot: Dictionary = JSON.parse_string(JSON.stringify(s.serialize()))
 expect(restored.restore(story,snapshot) and restored.inventory_summary() == s.inventory_summary() and restored.history == s.history,"replay restores active item and remaining charges")
 expect(restored.choose(6) and s.choose(6) and restored.inventory_summary() == s.inventory_summary() and restored.hp == s.hp,"next treatment deterministic after restore")
 expect(s.hp == 8 and s.equipment_id.is_empty() and s.inventory_summary() == [{"id":"coat","name":"外套","active":false,"charges":0}],"last charge removes only used medicine")
 expect(not s.choose(0) and s.lock_reasons(s.current().choices[0]).has("此处物品已取走"),"exhausted item cannot respawn from same source")
 expect(s.choose(9) and s.choose(3) and s.choose(6) and s.hp == 10,"different source may provide same exhausted item")
 expect(not s.choose(6) and s.inventory_summary()[1].charges == 1,"full-health treatment preserves last charge")
 expect(s.choose(4) and s.equipment_id == "coat" and s.inventory_summary().size() == 2,"wear switches without discarding old active item")
 expect(s.choose(7) and s.hp == 7 and s.last_wound.blocked == 2,"carried active guard applies on entry")
 expect(s.choose(0) and s.choose(5) and s.equipment_id.is_empty() and s.inventory_summary().size() == 2,"stow keeps capacity and item")
 expect(not s.choose(5),"empty active slot cannot stow")
 expect(s.elapsed_minutes == 0,"wear and stow free authored switches")
 var summary: Array[Dictionary] = s.inventory_summary()
 summary[0].charges = 99
 expect(s.inventory_summary()[0].charges == 0,"summary is detached from live inventory")
 var again := Session.new()
 expect(again.restore(story,s.serialize()) and again.inventory_summary() == s.inventory_summary() and not again.choose(0) and not again.choose(9),"both acquisition sources consumed after replay")
 s.start(story,{"name":"调查员"},42)
 expect(s.choose(0),"fresh run resets acquisition sources")
 var twins := fixture()
 twins.scenes[0].choices[9] = twins.scenes[0].choices[0].duplicate(true)
 var twin := Session.new()
 twin.start(twins,{"name":"调查员"},42)
 twin.choose(0)
 twin.choose(3)
 twin.choose(6)
 twin.choose(6)
 expect(not twin.choose(0) and twin.choose(9),"identically authored choices retain distinct originating indices")
 var reset_copy := Session.new()
 expect(reset_copy.restore(twins,twin.serialize()) and not reset_copy.choose(0) and not reset_copy.choose(9),"identical source indices replay without recollection")
 var one_charge := fixture()
 one_charge.equipment[0].erase("charges")
 var one := Session.new()
 one.start(one_charge,{"name":"调查员"},42)
 one.choose(0)
 one.choose(3)
 one.choose(6)
 expect(one.inventory_summary().is_empty(),"default healing item has one charge")
 for value in [0,6,1.5,true,"2"]:
  var bad := fixture()
  bad.pack_slots = value
  expect(not Importer.validate(bad).ok,"reject invalid pack capacity " + str(value))
 for patch in [{"take":"unknown"},{"wear":"unknown"},{"requires_item":"unknown"},{"take":""},{"stow":"yes"},{"take":"med","wear":"coat"},{"take":"med","treat":true},{"take":"med","equip":"coat"},{"take":"med","stow":true}]:
  var bad := fixture()
  bad.scenes[0].choices[0].merge(patch,true)
  expect(not Importer.validate(bad).ok,"reject invalid action " + str(patch))
 for value in [0,10,2.5,true,"2"]:
  var bad := fixture()
  bad.equipment[0].charges = value
  expect(not Importer.validate(bad).ok,"reject invalid charges " + str(value))
 var bad := fixture()
 bad.equipment[1].charges = 2
 expect(not Importer.validate(bad).ok,"nonhealing item cannot have charges")
 bad = fixture()
 bad.scenes[0].choices[3].minutes = 1
 expect(not Importer.validate(bad).ok,"wear must be free")
 bad = fixture()
 bad.scenes[0].choices[0].check = {"skill":"observe","dc":50,"fail":"room"}
 expect(not Importer.validate(bad).ok,"ambiguous inventory plus check rejected")
 bad = fixture()
 bad.erase("pack_slots")
 expect(not Importer.validate(bad).ok,"pack fields require opt-in")
 var legacy := fixture()
 legacy.erase("pack_slots")
 legacy.equipment[0].erase("charges")
 legacy.scenes[0].choices = [{"label":"装备","to":"room","equip":"med"},{"label":"治疗","to":"room","treat":true}]
 expect(Importer.validate(legacy).ok,"legacy equip story valid")
 var old := Session.new()
 old.start(legacy,{"name":"调查员"},42)
 old.choose(0)
 expect(old.inventory_summary()[0].charges == 1,"legacy active summary")
 old.choose(1)
 expect(old.hp == 6 and old.equipment_id.is_empty() and old.choose(0),"legacy replacement/one-use/recollect behavior unchanged")
 verify_legacy()
 if ProjectSettings.globalize_path("user://").replace("\\","/").contains("/inventory-test-profile/"):
  expect(Store.write_slot(story,s.serialize(),3) == OK,"isolated persistent save")
  var saved := Store.read_slot(3)
  var loaded := Session.new()
  expect(not saved.is_empty() and loaded.restore(saved.story,saved.snapshot) and loaded.inventory_summary() == s.inventory_summary(),"persistent inventory roundtrip")
 else:
  expect(false,"use private APPDATA directory inventory-test-profile for save test")
 for failure: String in failures:printerr("FAIL: ",failure)
 print("Field inventory: %d checks, %d failures." % [checks,failures.size()])
 quit(0 if failures.is_empty() else 1)

func verify_legacy() -> void:
 for id in ["field_training", "glass_negative", "keeper_practice", "last_signal", "night_ferry", "rain_drill", "zero_echo"]:
  var story: Dictionary = Importer.from_path("res://cases/" + id + ".json").story
  var fingerprints: Array = []
  var v3_proj_fingerprints: Array = []
  for seed_value in range(1, 17):
   var s = Session.new()
   var chars: Array = story.get("characters", [])
   s.start(story, chars[(seed_value-1)%chars.size()] if not chars.is_empty() else {"name":"测试调查员"}, seed_value)
   var rng = RandomNumberGenerator.new()
   rng.seed = seed_value * 7919
   for step in 80:
    var available: Array[int] = []
    var choices: Array = s.current().get("choices", [])
    for i in choices.size():
     if s.available(choices[i]) and not s.is_consumed(s.scene_id, i): available.append(i)
    var snap: Dictionary = s.serialize()
    fingerprints.append([snap,s.history.duplicate(true),s.clues.duplicate(),s.hp,s.equipment_id,s.sanity,s.elapsed_minutes,s.trust.duplicate(),s.deductions.duplicate(),s.last_result.duplicate(true)])
    if V3_UNCHANGED_CASE_BASELINES.has(id):
     var v3_snap := {"version": snap.version, "story_id": snap.story_id, "scene_id": snap.scene_id, "investigator": snap.investigator, "seed": snap.seed, "choices": snap.choices}
     v3_proj_fingerprints.append([v3_snap,s.history.duplicate(true),s.clues.duplicate(),s.hp,s.equipment_id,s.sanity,s.elapsed_minutes,s.trust.duplicate(),s.deductions.duplicate(),s.last_result.duplicate(true)])
    if available.is_empty() or not s.current().get("ending", "").is_empty():break
    s.choose(available[rng.randi_range(0,available.size()-1)])
    if s.pending_options().active:s.resolve_pending("accept")
  expect(JSON.stringify(fingerprints).sha256_text() == BASELINES[id], "pre-feature seeded gameplay baseline " + id)
  if V3_UNCHANGED_CASE_BASELINES.has(id):
   expect(JSON.stringify(v3_proj_fingerprints).sha256_text() == V3_UNCHANGED_CASE_BASELINES[id], "v3 projection unchanged for " + id)
