class_name StageDirector
extends RefCounted
## Parses and executes inline [[cmd:args]] stage directives per page while stripping them cleanly from displayed prose.

const MIN_ORPHAN_LEN := 18
const BREAKING_CMDS := ["cg", "show", "hide", "fade", "title"]

static var _tag_regex: RegEx


static func _regex() -> RegEx:
	if _tag_regex == null:
		_tag_regex = RegEx.new()
		_tag_regex.compile("\\[\\[([^\\[\\]]+)\\]\\]")
	return _tag_regex


static func strip_commands(raw_text: String) -> String:
	var clean := _regex().sub(raw_text, "", true)
	return clean.replace("\r\n", "\n").strip_edges()


static func parse_pages(raw_text: String, max_chars: int = 120) -> Array[Dictionary]:
	var normalized := raw_text.replace("\r\n", "\n").strip_edges()
	if normalized.is_empty():
		return [{"text": "", "commands": []}]

	var raw_chunks := normalized.split("\n\n", false)
	var parsed_paras: Array[Dictionary] = []
	var pending_cmds: Array[Dictionary] = []

	for chunk: String in raw_chunks:
		var extracted := _extract_paragraph(chunk)
		var cmds: Array[Dictionary] = []
		cmds.append_array(pending_cmds)
		cmds.append_array(extracted["commands"])
		pending_cmds.clear()

		var prose: String = extracted["text"]
		if prose.is_empty():
			if not cmds.is_empty():
				pending_cmds.append_array(cmds)
			continue
		parsed_paras.append({"text": prose, "commands": cmds})

	if not pending_cmds.is_empty():
		if parsed_paras.is_empty():
			parsed_paras.append({"text": "", "commands": pending_cmds})
		else:
			(parsed_paras[-1]["commands"] as Array).append_array(pending_cmds)

	if parsed_paras.is_empty():
		return [{"text": "", "commands": []}]

	# Merge tiny orphan paragraphs only if safe and free of visual beat-breaking commands.
	var merged: Array[Dictionary] = []
	for para: Dictionary in parsed_paras:
		var p_text: String = para["text"]
		var p_cmds: Array = para["commands"]
		if not merged.is_empty() and not _has_breaking_cmd(p_cmds):
			var prev_text: String = merged[-1]["text"]
			if (p_text.length() <= MIN_ORPHAN_LEN or prev_text.length() <= MIN_ORPHAN_LEN) and prev_text.length() + p_text.length() + 2 <= max_chars:
				merged[-1]["text"] = prev_text + "\n\n" + p_text
				(merged[-1]["commands"] as Array).append_array(p_cmds)
				continue
		merged.append(para)

	# Split overly long paragraphs at sentence punctuation so 26-30px text never clips inside the 30% dialogue frame.
	var pages: Array[Dictionary] = []
	for item: Dictionary in merged:
		var parts := _split_long_paragraph(str(item["text"]), max_chars)
		for i in parts.size():
			pages.append({
				"text": parts[i],
				"commands": item["commands"] if i == 0 else [],
			})

	return pages if not pages.is_empty() else [{"text": "", "commands": []}]


static func page_has_sprite_directive(commands: Array) -> bool:
	for cmd_var: Variant in commands:
		if cmd_var is Dictionary:
			var k := str((cmd_var as Dictionary).get("cmd", ""))
			if k == "show" or k == "hide":
				return true
	return false


static func execute_commands(commands: Array, ui: Object, scene_view: Control, sprite_stage: SpriteStage, scene: Dictionary, instant: bool = false) -> float:
	if commands.is_empty():
		return 0.0
	var motion := UiThemeBuilder.motion_enabled(ui) and not instant
	var headless := DisplayServer.get_name() == "headless"
	var audio: Variant = ui.get("_audio") if ui != null else null
	var fx: Variant = ui.get("_fx") if ui != null else null
	var wait_acc := 0.0

	for cmd_var: Variant in commands:
		if not cmd_var is Dictionary:
			continue
		var entry: Dictionary = cmd_var
		var cmd := str(entry.get("cmd", ""))
		var arg := str(entry.get("arg", ""))

		match cmd:
			"bgm":
				if audio is Object and (audio as Object).has_method("play_music"):
					var music_id := "" if (arg.is_empty() or arg == "none") else arg
					(audio as Object).call("play_music", music_id)
			"amb":
				if audio is Object and (audio as Object).has_method("set_ambience"):
					var amb_id := "" if (arg.is_empty() or arg == "none") else arg
					(audio as Object).call("set_ambience", amb_id)
			"sfx":
				if not instant and not headless and not arg.is_empty() and audio is Object and (audio as Object).has_method("sfx"):
					(audio as Object).call("sfx", arg)
			"shake":
				if not instant and not headless and fx is Object and (fx as Object).has_method("shake"):
					if arg == "strong":
						(fx as Object).call("shake", 14.0, 0.45)
					else:
						(fx as Object).call("shake", 7.5, 0.28)
			"flash":
				if not instant and not headless and fx is Object and (fx as Object).has_method("flash"):
					var col := Color.WHITE
					var peak := 0.28
					if arg == "red":
						col = UiThemeBuilder.CRIMSON_BRIGHT
						peak = 0.36
					elif arg == "black":
						col = Color(0.01, 0.01, 0.02)
						peak = 0.72
					(fx as Object).call("flash", col, peak, 0.44)
			"cg":
				if scene_view != null:
					if arg == "clear" or arg.is_empty():
						if scene_view.has_method("hide_cg"):
							scene_view.call("hide_cg", motion)
					else:
						if scene_view.has_method("show_cg"):
							scene_view.call("show_cg", arg, motion)
						if ui != null and ui.has_method("_unlock_cg"):
							ui.call("_unlock_cg", arg)
			"show":
				if is_instance_valid(sprite_stage) and not arg.is_empty():
					var parts := arg.split(":", false)
					var char_id := parts[0].strip_edges() if parts.size() >= 1 else ""
					var pos := parts[1].strip_edges() if parts.size() >= 2 else "center"
					sprite_stage.show_character(char_id, pos, motion)
			"hide":
				if is_instance_valid(sprite_stage):
					sprite_stage.hide_character(arg if not arg.is_empty() else "all", motion)
			"expr":
				if is_instance_valid(sprite_stage) and not arg.is_empty() and sprite_stage.has_method("set_expression"):
					var e_parts := arg.split(":", false)
					if e_parts.size() >= 2:
						sprite_stage.call("set_expression", e_parts[0].strip_edges(), e_parts[1].strip_edges())
					else:
						var spk_expr := str(scene.get("speaker", "")).strip_edges()
						var target_expr_id := "speaker"
						if not spk_expr.is_empty() and sprite_stage.has_method("resolve_speaker_id"):
							var sess_v: Variant = ui.get("_session") if ui != null else null
							var story_v: Variant = ui.get("_story") if ui != null else null
							var story_d: Dictionary = (story_v as Dictionary) if story_v is Dictionary else {}
							var sess_o: Object = (sess_v as Object) if sess_v is Object else null
							var resolved_id := str(sprite_stage.call("resolve_speaker_id", spk_expr, story_d, sess_o))
							if not resolved_id.is_empty():
								target_expr_id = resolved_id
						sprite_stage.call("set_expression", target_expr_id, e_parts[0].strip_edges())
			"vo":
				if not arg.is_empty():
					if scene_view != null and scene_view.has_method("set_current_vo"):
						scene_view.call("set_current_vo", arg)
					if not instant and not headless and audio is Object and (audio as Object).has_method("play_vo"):
						var voice_on := true
						if ui != null and ui.get("_config") is ConfigFile:
							voice_on = bool((ui.get("_config") as ConfigFile).get_value("audio", "voice_enabled", true))
						if voice_on:
							(audio as Object).call("play_vo", arg)
			"fade":
				if not instant and not headless and scene_view != null and scene_view.has_method("play_fade_black"):
					scene_view.call("play_fade_black", motion)
			"title":
				if not instant and not headless and not arg.is_empty():
					if fx is Object and (fx as Object).has_method("title_card"):
						(fx as Object).call("title_card", arg, str(scene.get("place", "")))
					if audio is Object and (audio as Object).has_method("sfx"):
						(audio as Object).call("sfx", "chapter_card")
			"wait":
				if not instant and not headless and arg.is_valid_float():
					wait_acc += clampf(arg.to_float(), 0.0, 1.5)
	return minf(wait_acc, 1.8)


static func _extract_paragraph(chunk: String) -> Dictionary:
	var cmds: Array[Dictionary] = []
	var matches := _regex().search_all(chunk)
	for m: RegExMatch in matches:
		var inner := m.get_string(1).strip_edges()
		if inner.is_empty():
			continue
		var colon := inner.find(":")
		var cmd := (inner.substr(0, colon) if colon >= 0 else inner).strip_edges().to_lower()
		var arg := (inner.substr(colon + 1) if colon >= 0 else "").strip_edges()
		cmds.append({"cmd": cmd, "arg": arg})
	var clean := _regex().sub(chunk, "", true).strip_edges()
	return {"text": clean, "commands": cmds}


static func _has_breaking_cmd(cmds: Array) -> bool:
	for c: Variant in cmds:
		if c is Dictionary and str((c as Dictionary).get("cmd", "")) in BREAKING_CMDS:
			return true
	return false


static func _split_long_paragraph(text: String, max_chars: int) -> Array[String]:
	if text.length() <= max_chars:
		return [text]
	var out: Array[String] = []
	var remaining := text
	while remaining.length() > max_chars:
		var cut := _find_split_point(remaining, max_chars)
		var head := remaining.substr(0, cut).strip_edges()
		if not head.is_empty():
			out.append(head)
		remaining = remaining.substr(cut).strip_edges()
	if not remaining.is_empty():
		out.append(remaining)
	return out if not out.is_empty() else [text]


static func _find_split_point(text: String, limit: int) -> int:
	var min_split := maxi(24, int(limit * 0.45))
	var scan_end := mini(limit, text.length() - 1)
	for i in range(scan_end, min_split - 1, -1):
		var ch := text.substr(i, 1)
		if ch in ["。", "！", "？", "」", "”", "\n"]:
			return i + 1
	for i in range(scan_end, min_split - 1, -1):
		var ch := text.substr(i, 1)
		if ch in ["；", "，", "、", " "]:
			return i + 1
	return limit


static func clear_cache() -> void:
	_tag_regex = null
