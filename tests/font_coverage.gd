extends SceneTree
## Verifies character coverage across all cases/*.json and scripts/**/*.gd against display.otf, interface.otf, and SystemFont fallback.

var _unique_all := {}
var _unique_cjk := {}
var _unique_cases := {}
var _unique_scripts := {}


func _initialize() -> void:
	call_deferred("_run")


func _collect_string(text: String, bucket: Dictionary) -> void:
	for i in text.length():
		var code := text.unicode_at(i)
		if code < 0x20:
			continue
		_unique_all[code] = true
		bucket[code] = true
		if code >= 0x80:
			_unique_cjk[code] = true


func _walk_variant(v: Variant, bucket: Dictionary) -> void:
	if v is String:
		_collect_string(v, bucket)
	elif v is Dictionary:
		for k: Variant in (v as Dictionary):
			_walk_variant(k, bucket)
			_walk_variant((v as Dictionary)[k], bucket)
	elif v is Array:
		for item: Variant in (v as Array):
			_walk_variant(item, bucket)


func _scan_dir(dir_path: String, ext: String, bucket: Dictionary, parse_json: bool) -> int:
	var count := 0
	var d := DirAccess.open(dir_path)
	if d == null:
		return 0
	d.list_dir_begin()
	var name := d.get_next()
	while not name.is_empty():
		if not name.begins_with("."):
			var full := dir_path.path_join(name)
			if d.current_is_dir():
				count += _scan_dir(full, ext, bucket, parse_json)
			elif name.get_extension().to_lower() == ext:
				var raw := FileAccess.get_file_as_string(full)
				if parse_json:
					var parsed: Variant = JSON.parse_string(raw)
					if parsed != null:
						_walk_variant(parsed, bucket)
					else:
						_collect_string(raw, bucket)
				else:
					_collect_string(raw, bucket)
				count += 1
		name = d.get_next()
	d.list_dir_end()
	return count


func _check_font(font: Font, codes: Array) -> Array[int]:
	var missing: Array[int] = []
	for code: int in codes:
		if not font.has_char(code):
			missing.append(code)
	return missing


func _format_samples(codes: Array[int], limit: int = 24) -> String:
	var out := PackedStringArray()
	for i in mini(codes.size(), limit):
		var c := codes[i]
		out.append("%s(U+%04X)" % [char(c), c])
	return ", ".join(out)


func _run() -> void:
	var case_files := _scan_dir("res://cases", "json", _unique_cases, true)
	var script_files := _scan_dir("res://scripts", "gd", _unique_scripts, false)

	var all_codes := _unique_all.keys()
	all_codes.sort()
	var cjk_codes := _unique_cjk.keys()
	cjk_codes.sort()

	var iface_raw := load("res://art/interface.otf") as Font
	var display_raw := load("res://art/display.otf") as Font
	if iface_raw == null or display_raw == null:
		printerr("FAIL: Could not load res://art/interface.otf or res://art/display.otf")
		quit(1)
		return

	var iface_bare := iface_raw.duplicate() as Font
	iface_bare.fallbacks = []
	var display_bare := display_raw.duplicate() as Font
	display_bare.fallbacks = []

	var sans_sys := SystemFont.new()
	sans_sys.font_names = PackedStringArray(["Noto Sans CJK SC", "Microsoft YaHei", "PingFang SC"])
	var sym_sys := SystemFont.new()
	sym_sys.font_names = PackedStringArray(["Segoe UI Symbol", "Noto Sans Symbols", "Apple Symbols"])
	var serif_sys := SystemFont.new()
	serif_sys.font_names = PackedStringArray(["Noto Serif CJK SC", "Songti SC", "SimSun"])

	var iface_fb := iface_raw.duplicate() as Font
	iface_fb.fallbacks = [sans_sys, sym_sys, ThemeDB.fallback_font]
	var display_fb := display_raw.duplicate() as Font
	display_fb.fallbacks = [serif_sys, sym_sys, ThemeDB.fallback_font]

	var missing_iface := _check_font(iface_bare, all_codes)
	var missing_display := _check_font(display_bare, all_codes)
	var missing_iface_fb := _check_font(iface_fb, all_codes)
	var missing_display_fb := _check_font(display_fb, all_codes)

	var missing_iface_cjk := _check_font(iface_bare, cjk_codes)
	var missing_display_cjk := _check_font(display_bare, cjk_codes)

	print("Font Coverage Scan: %d case JSONs, %d GDScripts" % [case_files, script_files])
	print("Unique chars: total=%d (non-ASCII/CJK=%d, cases=%d, scripts=%d)" % [all_codes.size(), cjk_codes.size(), _unique_cases.size(), _unique_scripts.size()])
	print("interface.otf bare: %d/%d covered, missing=%d (non-ASCII missing=%d)" % [all_codes.size() - missing_iface.size(), all_codes.size(), missing_iface.size(), missing_iface_cjk.size()])
	if not missing_iface.is_empty():
		print("  interface.otf missing sample: ", _format_samples(missing_iface))
	print("display.otf bare: %d/%d covered, missing=%d (non-ASCII missing=%d)" % [all_codes.size() - missing_display.size(), all_codes.size(), missing_display.size(), missing_display_cjk.size()])
	if not missing_display.is_empty():
		print("  display.otf missing sample: ", _format_samples(missing_display))
	print("interface.otf + SystemFont fallback: %d/%d covered, missing=%d" % [all_codes.size() - missing_iface_fb.size(), all_codes.size(), missing_iface_fb.size()])
	if not missing_iface_fb.is_empty():
		print("  interface+fallback missing sample: ", _format_samples(missing_iface_fb))
	print("display.otf + SystemFont fallback: %d/%d covered, missing=%d" % [all_codes.size() - missing_display_fb.size(), all_codes.size(), missing_display_fb.size()])
	if not missing_display_fb.is_empty():
		print("  display+fallback missing sample: ", _format_samples(missing_display_fb))

	# Verify both font chains handle every CJK character present in cases/scripts (only rare symbols like emojis/private glyphs would trigger failure if missing from SystemFont)
	var cjk_fb_miss_sans := _check_font(iface_fb, cjk_codes)
	var cjk_fb_miss_serif := _check_font(display_fb, cjk_codes)
	print("Non-ASCII/CJK with fallback: interface missing=%d, display missing=%d" % [cjk_fb_miss_sans.size(), cjk_fb_miss_serif.size()])
	if not cjk_fb_miss_sans.is_empty():
		print("  CJK interface+fallback missing: ", _format_samples(cjk_fb_miss_sans))
	if not cjk_fb_miss_serif.is_empty():
		print("  CJK display+fallback missing: ", _format_samples(cjk_fb_miss_serif))

	quit(0 if all_codes.size() > 500 and missing_iface_fb.is_empty() and missing_display_fb.is_empty() else 1)
