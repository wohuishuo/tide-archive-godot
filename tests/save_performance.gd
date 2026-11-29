extends SceneTree
## $env:APPDATA = Join-Path (Get-Location) '.work/save-performance-profile'
## Godot --headless --path . --script res://tests/save_performance.gd
const Store = preload("res://scripts/save_store.gd")
const Importer = preload("res://scripts/story_import.gd")
const Session = preload("res://scripts/story_session.gd")
var checks := 0
var failures: Array[String] = []

func expect(condition: bool, text: String) -> void:
 checks += 1
 if not condition: failures.append(text)

func median(values: Array[float]) -> float:
 values.sort()
 return (values[values.size()/2-1] + values[values.size()/2]) / 2.0

# Frozen pre-optimization write path for a same-process, interleaved comparison.
func baseline_write(story: Dictionary, snapshot: Dictionary, slot: int) -> Error:
 var primary := Store._slot_path(slot)
 var payload := var_to_bytes({"version":Store.VERSION,"story":story,"snapshot":snapshot})
 if payload.size() > Store.MAX_SAVE_BYTES:return ERR_OUT_OF_MEMORY
 var file := FileAccess.open(primary + ".tmp",FileAccess.WRITE)
 if file == null:return FileAccess.get_open_error()
 file.store_buffer(Store._digest(payload))
 file.store_buffer(payload)
 file.flush()
 var error := file.get_error()
 file.close()
 if error != OK:return error
 var verified: Dictionary = Store._read(primary + ".tmp")
 if verified.is_empty() or verified.story != story or verified.snapshot != snapshot:return ERR_FILE_CORRUPT
 if not Store._read(primary).is_empty():
  error = DirAccess.rename_absolute(ProjectSettings.globalize_path(primary),ProjectSettings.globalize_path(primary + ".bak"))
  if error != OK:return error
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(primary + ".tmp"),ProjectSettings.globalize_path(primary))

func benchmark(story: Dictionary, session: RefCounted, label: String, chars: int) -> void:
 var old_times: Array[float] = []
 var new_times: Array[float] = []
 expect(baseline_write(story,session.serialize(),2) == OK,"prime baseline " + label)
 expect(Store.write_slot(story,session.serialize(),3) == OK,"prime optimized " + label)
 for i in 10:
  session.choose(0)
  if session.pending_options().active: session.resolve_pending("accept")
  var snapshot: Dictionary = session.serialize()
  # Alternate order to share filesystem/cache conditions fairly.
  for offset in 2:
   var use_old := (i+offset)%2 == 0
   var began := Time.get_ticks_usec()
   var error := baseline_write(story,snapshot,2) if use_old else Store.write_slot(story,snapshot,3)
   var elapsed := (Time.get_ticks_usec()-began)/1000.0
   expect(error == OK,"checkpoint write " + label)
   if use_old:old_times.append(elapsed)
   else:new_times.append(elapsed)
 var old_ms := median(old_times)
 var new_ms := median(new_times)
 var old_bytes := FileAccess.get_file_as_bytes(Store._slot_path(2))
 var new_bytes := FileAccess.get_file_as_bytes(Store._slot_path(3))
 expect(old_bytes == new_bytes,"byte-for-byte v1 envelope " + label)
 expect(Store.read_slot(3).story == story and Store.read_slot(3).snapshot == session.serialize(),"readback payload " + label)
 print("SAVE_PERF %s chars=%d scenes=%d actions=%d bytes=%d baseline_median_ms=%.3f optimized_median_ms=%.3f reduction_pct=%.1f old_samples=%s new_samples=%s" % [label,chars,story.scenes.size(),session.history.size(),new_bytes.size(),old_ms,new_ms,100.0*(old_ms-new_ms)/old_ms,JSON.stringify(old_times),JSON.stringify(new_times)])

func put_bytes(path: String, bytes: PackedByteArray) -> void:
 var file := FileAccess.open(path,FileAccess.WRITE)
 file.store_buffer(bytes)
 file.close()

func envelope(value: Variant) -> PackedByteArray:
 var payload := var_to_bytes(value)
 var bytes := Store._digest(payload)
 bytes.append_array(payload)
 return bytes

func verify_corruption(story: Dictionary, snapshot: Dictionary) -> void:
 var primary := Store._slot_path(1)
 expect(Store.write_slot(story,snapshot,1) == OK,"warm fingerprint")
 expect(Store.write_slot(story,snapshot,1) == OK,"warm valid backup")
 var good := FileAccess.get_file_as_bytes(primary)
 var payload := good.slice(Store.DIGEST_BYTES)
 var digest := Store._digest(payload)
 var probe := "user://save-performance.probe"
 expect(Store._valid_fingerprints.size() <= 4,"fingerprint cache bounded to four slots")
 for length in [0,1,31,32,good.size()-1]:
  put_bytes(probe,good.slice(0,length))
  expect(not Store._verify_pending(probe,digest,payload),"partial staged write rejected at byte " + str(length))
 put_bytes(probe,good)
 expect(Store._verify_pending(probe,digest,payload),"exact staged bytes accepted")
 var altered := good.duplicate()
 altered[altered.size()-1] = (altered[-1]+1)%256
 put_bytes(probe,altered)
 expect(not Store._verify_pending(probe,digest,payload),"same-size altered staged payload rejected")
 put_bytes(primary,altered)
 expect(Store.read_slot(1).snapshot == snapshot,"warm cache still detects same-size primary corruption and uses backup")
 expect(not Store._valid_primary(primary),"fingerprint cannot trust unchanged digest header")
 var backup_bytes := FileAccess.get_file_as_bytes(primary + ".bak")
 expect(Store.write_slot(story,snapshot,1) == OK and FileAccess.get_file_as_bytes(primary + ".bak") == backup_bytes,"corrupt primary never replaces good backup")
 # A valid SHA256 is insufficient: unknown payloads must still satisfy v1 shape.
 for malformed in [{"version":"bad","story":{},"snapshot":{}},{"version":true,"story":{},"snapshot":{}},{"version":2,"story":{},"snapshot":{}},{"version":1,"story":[],"snapshot":{}},{"version":1,"story":{},"snapshot":"bad"},[1,2,3]]:
  put_bytes(primary,envelope(malformed))
  expect(not Store._valid_primary(primary) and Store.read_slot(1).snapshot == snapshot,"checksum-valid malformed primary falls back")
  expect(Store.write_slot(story,snapshot,1) == OK and FileAccess.get_file_as_bytes(primary + ".bak") == backup_bytes,"malformed primary preserves known-good backup")
 # Unknown but valid external content must be decoded and rotated, even with the cache warm.
 var external := snapshot.duplicate(true)
 external["external_marker"] = "external valid v1"
 put_bytes(primary,envelope({"version":1,"story":story,"snapshot":external}))
 expect(Store.write_slot(story,snapshot,1) == OK and Store._read(primary + ".bak").snapshot == external,"valid external primary rotates to backup")
 put_bytes(primary + ".bak",envelope({"version":1,"story":false,"snapshot":{}}))
 put_bytes(primary,PackedByteArray([1,2,3]))
 expect(Store.read_slot(1).is_empty(),"both corrupt primary and malformed backup fail closed")
 expect(Store.write_slot(story,snapshot,1) == OK,"recover when both files invalid")
 var pending := ProjectSettings.globalize_path(primary + ".tmp")
 expect(DirAccess.make_dir_absolute(pending) == OK,"block pending path with directory")
 var previous := FileAccess.get_file_as_bytes(primary)
 expect(Store.write_slot(story,snapshot,1) != OK and FileAccess.get_file_as_bytes(primary) == previous,"write-open failure preserves primary")
 DirAccess.remove_absolute(pending)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(probe))

func _initialize() -> void:
 if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/save-performance-profile/"):
  printerr("Use isolated APPDATA .work/save-performance-profile")
  quit(2)
  return
 var prose := "潮水漫过石阶时，守灯人把值班簿移到干燥的桌角。她核对每一个姓名，也记下码头上尚未归来的人。雨声隔开了钟声，调查员决定沿原路逐一询问，而不是把模糊的影子写进结论。\n".repeat(2300)
 var chinese_count := 0
 for index in prose.length():
  var codepoint := prose.unicode_at(index)
  if codepoint >= 0x4E00 and codepoint <= 0x9FFF:chinese_count += 1
 expect(chinese_count > 150000,"benchmark manuscript exceeds 150k Chinese ideographs")
 print("SAVE_MANUSCRIPT total_chars=%d chinese_ideographs=%d" % [prose.length(),chinese_count])
 var imported: Dictionary = Importer.from_text(prose,"长篇保存性能测试")
 expect(imported.ok,"synthetic legitimate manuscript imports")
 var story: Dictionary = imported.story
 var session := Session.new()
 session.start(story,{"name":"测试调查员"},42)
 for step in 150:
  session.choose(0)
  if session.pending_options().active: session.resolve_pending("accept")
 benchmark(story,session,"large",prose.length())
 var small_prose := "雨停后，守灯人合上值班簿。"
 var small_story: Dictionary = Importer.from_text(small_prose,"短篇测试").story
 var small := Session.new()
 small.start(small_story,{"name":"测试调查员"},42)
 benchmark(small_story,small,"small",small_prose.length())
 verify_corruption(small_story,small.serialize())
 for failure: String in failures:printerr("FAIL: ",failure)
 print("Save performance: %d checks, %d failures." % [checks,failures.size()])
 quit(0 if failures.is_empty() else 1)
