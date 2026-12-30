extends SceneTree
## Export bit-exact Godot 4.7 RandomNumberGenerator (PCG32), randi_range, randf_range,
## hash(String), and posmod reference values into res://port/golden/rng_reference.json
## so TideRules (pure C++17) can verify exact parity.

const OUT_PATH := "res://port/golden/rng_reference.json"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var seeds: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 7919 * 1 + 0, 7919 * 2 + 5, 7919 * 8 + 9, 123456789, 2147483647]
	var rng_cases := []
	for s: int in seeds:
		var r := RandomNumberGenerator.new()
		r.seed = s
		var ri := []
		for _i in 64:
			ri.append(r.randi())
		r.seed = s
		var r100 := []
		for _i in 64:
			r100.append(r.randi_range(1, 100))
		r.seed = s
		var r09 := []
		for _i in 64:
			r09.append(r.randi_range(0, 9))
		r.seed = s
		var rf := []
		for _i in 64:
			# Full IEEE-754 float precision (Godot % supports f/e, not g)
			var fv := r.randf_range(0.0, 8.0)
			rf.append("%.17f" % fv)
		rng_cases.append({
			"seed": s,
			"randi": ri,
			"randi_range_1_100": r100,
			"randi_range_0_9": r09,
			"randf_range_0_8": rf,
		})

	var hash_inputs: Array[String] = [
		"1:luck",
		"8:luck",
		"12345:mad:scene_a",
		"1:mad:smuggler_dock_hub",
		"暗礁之下:第一幕",
		"黑山羊之院:apothecary_counter",
		"公牛镇:bt_14_gunshop_side",
		"",
		"spot_hidden",
	]
	var hashes := {}
	for k: String in hash_inputs:
		hashes[k] = str(k.hash())

	var posmod_samples := [
		{"a": -1, "b": 61, "res": posmod(-1, 61)},
		{"a": -62, "b": 61, "res": posmod(-62, 61)},
		{"a": 0, "b": 61, "res": posmod(0, 61)},
		{"a": 12345, "b": 100, "res": posmod(12345, 100)},
		{"a": -12345, "b": 100, "res": posmod(-12345, 100)},
		{"a": -2147483648, "b": 61, "res": posmod(-2147483648, 61)},
	]

	var payload := {
		"godot_version": Engine.get_version_info().string,
		"rng_cases": rng_cases,
		"hashes": hashes,
		"posmod_samples": posmod_samples,
	}
	var abs_out := ProjectSettings.globalize_path(OUT_PATH)
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var fh := FileAccess.open(abs_out, FileAccess.WRITE)
	if fh == null:
		printerr("FAIL open " + abs_out)
		quit(1)
		return
	fh.store_string(JSON.stringify(payload, "\t") + "\n")
	fh.close()
	print("RNG_REF_OK seeds=%d hashes=%d posmod=%d out=%s" % [rng_cases.size(), hashes.size(), posmod_samples.size(), abs_out])
	quit(0)
