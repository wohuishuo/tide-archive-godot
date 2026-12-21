extends SceneTree
## Non-headless 720x1280 multi-frame animation capture harness (Art Bible §8.2).
## Exports 8-10 PNG frames per animation into E:/tide-tmp/anim_frames/<seq_name>/
## for pixel-level optical-flow / SSIM / delta / flicker / contact-sheet QA via:
##   python tools/analyze_visuals_pixel.py --animations

const OUT_ROOT := "E:/tide-tmp/anim_frames"
const CaseDesk = preload("res://scripts/case_desk.gd")

var game: Control
var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	if sec > 0.0:
		await create_timer(sec).timeout
	await process_frame
	await process_frame


func _clean_dir(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path)
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var n := d.get_next()
	while not n.is_empty():
		if not d.current_is_dir() and n.ends_with(".png"):
			DirAccess.remove_absolute(path.path_join(n))
		n = d.get_next()
	d.list_dir_end()


func _grab(seq_name: String, idx: int) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("FAIL empty capture %s #%d" % [seq_name, idx])
		_failed = true
		return
	var seq_dir := OUT_ROOT.path_join(seq_name)
	var p := seq_dir.path_join("frame_%02d.png" % idx)
	var err := img.save_png(p)
	if err != OK:
		printerr("FAIL save_png %s err=%d" % [p, err])
		_failed = true


func _stage() -> SpriteStage:
	if is_instance_valid(game) and is_instance_valid(game._scene_view):
		return game._scene_view.get("_sprite_stage") as SpriteStage
	return null


func _transition() -> UiTransition:
	if is_instance_valid(game) and is_instance_valid(game._scene_view):
		return game._scene_view.get("_transition") as UiTransition
	return null


func _pick_portrait_id() -> String:
	for cand: String in ["cast_wen_yu", "cast_gu_ye", "cast_lu_mian"]:
		if FileAccess.file_exists("res://art/%s.jpg" % cand):
			return cand
	return "cast_wen_yu"


func _pick_scene_case() -> String:
	for cand: String in ["res://cases/reef_oath.json", "res://cases/black_goat_sanatorium.json", "res://cases/bulltown_revolver.json"]:
		if FileAccess.file_exists(cand):
			return cand
	return "res://cases/bulltown_revolver.json"


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("anim_frame_capture.gd must run WITHOUT --headless")
		quit(1)
		return

	var watchdog := create_timer(120.0)
	watchdog.timeout.connect(func() -> void:
		printerr("anim_frame_capture timeout")
		quit(1)
	)

	DirAccess.make_dir_recursive_absolute(OUT_ROOT)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(720, 1280)
	await _wait(0.25)

	game = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	await _wait(0.60)

	# Boot into a live story scene on high FX tier
	var case_path := _pick_scene_case()
	game._open_case(case_path)
	var chars: Variant = game._selected_story.get("characters", [])
	var starter: Dictionary = chars[0] if chars is Array and not (chars as Array).is_empty() else {"name": "调查员"}
	game._start(starter)
	await _wait(0.45)
	if is_instance_valid(game._fx):
		game._fx._skip_title_card()
		game._fx.set_fx_quality("high")
		game._fx.set_motion(true)
	if is_instance_valid(game._scene_view):
		if game._scene_view.has_method("_dismiss_onboarding_hint"):
			game._scene_view._dismiss_onboarding_hint()
		game._scene_view.skip_dialogue()
		await _wait(0.20)

	var st := _stage()
	var portrait_id := _pick_portrait_id()
	if st == null:
		printerr("FAIL: SpriteStage unavailable")
		quit(1)
		return

	# 1. live2d_idle_breath (8 frames over 3.2s — page 1 so choices stay HIDDEN!)
	_clean_dir(OUT_ROOT.path_join("live2d_idle_breath"))
	st.clear_immediate()
	st.set_quality("high")
	st.set_motion(true)
	st.show_character(portrait_id, "center", false)
	st.set_expression(portrait_id, "neutral")
	st.set_pointer_focus(Vector2.ZERO)
	if is_instance_valid(game._scene_view):
		var c_ov := game._scene_view.get("_choice_overlay") as Control
		if c_ov != null:
			c_ov.visible = false
	await _wait(0.20)
	for i in 8:
		await _grab("live2d_idle_breath", i)
		await _wait(0.40)

	# 2. live2d_blink_track (10 frames: blink + pointer sweep left -> center -> right)
	_clean_dir(OUT_ROOT.path_join("live2d_blink_track"))
	var rig := st.get_node_or_null("Sprite_center") as Live2DRig
	if rig != null and rig.has_method("get_puppet_stats"):
		print("LIVE2D_PUPPET_STATS=", JSON.stringify(rig.call("get_puppet_stats")))
	var focuses: Array[Vector2] = [
		Vector2(-0.95, 0.0),
		Vector2(-0.70, -0.10),
		Vector2(-0.35, -0.05),
		Vector2(0.0, 0.0),
		Vector2(0.0, 0.0),
		Vector2(0.35, 0.05),
		Vector2(0.70, 0.12),
		Vector2(0.95, 0.18),
		Vector2(0.45, -0.15),
		Vector2(0.0, 0.0),
	]
	for i in 10:
		st.set_pointer_focus(focuses[i])
		if i == 3 and rig != null:
			rig.trigger_blink()
		await _wait(0.09 if i in [3, 4] else 0.16)
		await _grab("live2d_blink_track", i)

	# 3. live2d_speech_expr (10 frames: VO speaking pulse + all 6 expressions)
	_clean_dir(OUT_ROOT.path_join("live2d_speech_expr"))
	st.set_pointer_focus(Vector2.ZERO)
	var expr_plan: Array = [
		["neutral", false, 0.0],
		["neutral", true, 0.85],
		["neutral", true, 0.30],
		["tense", true, 0.78],
		["shock", true, 0.92],
		["shock", false, 0.0],
		["smirk", true, 0.72],
		["mad", true, 0.95],
		["mad", true, 0.45],
		["whisper", true, 0.55],
	]
	for i in expr_plan.size():
		var item: Array = expr_plan[i]
		st.set_expression(portrait_id, str(item[0]))
		st.set_speaking_pulse(bool(item[1]), float(item[2]))
		await _wait(0.22)
		await _grab("live2d_speech_expr", i)
	st.set_speaking_pulse(false, 0.0)
	st.set_expression(portrait_id, "neutral")

	# 4. scene_parallax_25d (8 frames: hide sprites so backdrop parallax is unobstructed)
	_clean_dir(OUT_ROOT.path_join("scene_parallax_25d"))
	st.clear_immediate()
	await _wait(0.15)
	var art_rect: TextureRect = game._scene_view.get("_art_rect") as TextureRect
	var p_mat: ShaderMaterial = art_rect.material as ShaderMaterial if is_instance_valid(art_rect) else null
	for i in 8:
		var t := float(i) / 7.0
		var ptr := Vector2(lerpf(-1.0, 1.0, t), sin(t * PI) * 0.45)
		if p_mat != null:
			p_mat.set_shader_parameter("pointer_offset", ptr)
			p_mat.set_shader_parameter("drift_offset", Vector2(t * 0.35 - 0.17, 0.0))
			p_mat.set_shader_parameter("music_bass", 0.35 + 0.35 * sin(t * PI))
		elif game._scene_view.has_method("set_pointer_focus"):
			game._scene_view.call("set_pointer_focus", ptr)
		await _wait(0.14)
		await _grab("scene_parallax_25d", i)
	if p_mat != null:
		p_mat.set_shader_parameter("pointer_offset", Vector2.ZERO)

	# 5. atmosphere_weather_fx (8 frames: volumetric fog + rain + embers; assert <= 60 particles)
	_clean_dir(OUT_ROOT.path_join("atmosphere_weather_fx"))
	st.show_character(portrait_id, "center", false)
	if is_instance_valid(game._scene_view):
		var atmo: Node = game._scene_view.get("_atmosphere") as Node
		if is_instance_valid(atmo) and atmo.has_method("enter"):
			atmo.call("enter", "rf_harbor_fog", true, "high")
	if is_instance_valid(game._fx):
		game._fx.set_weather("rain")
		if game._fx.has_method("active_particle_count"):
			var pcount := int(game._fx.call("active_particle_count"))
			print("atmosphere_weather_fx rain active_particle_count=", pcount)
			if pcount > 60:
				printerr("FAIL active_particle_count exceeded 60: ", pcount)
				_failed = true
	await _wait(0.25)
	for i in 8:
		if i == 4 and is_instance_valid(game._fx):
			game._fx.set_weather("embers")
		await _wait(0.20)
		await _grab("atmosphere_weather_fx", i)
	if is_instance_valid(game._fx):
		game._fx.set_weather("none")

	# 6. spell_cast_vfx (10 frames over ~0.95s)
	_clean_dir(OUT_ROOT.path_join("spell_cast_vfx"))
	if is_instance_valid(game._fx) and game._fx.has_method("play_spell_fx"):
		game._fx.call("play_spell_fx", "elder_sign", Color("#e5c687"), Vector2(0.5, 0.36), 0.95)
		if game._fx.has_method("active_particle_count"):
			var sp_count := int(game._fx.call("active_particle_count"))
			print("spell_cast_vfx active_particle_count=", sp_count)
			if sp_count > 60:
				printerr("FAIL spell active_particle_count exceeded 60: ", sp_count)
				_failed = true
	for i in 10:
		await _grab("spell_cast_vfx", i)
		await _wait(0.105)

	# 7. monster_entrance (8 frames over ~0.80s)
	_clean_dir(OUT_ROOT.path_join("monster_entrance"))
	st.clear_immediate()
	await _wait(0.12)
	var mon_id := "mon_deep_one_priest" if FileAccess.file_exists("res://art/mon_deep_one_priest.jpg") else "mon_deep_one"
	st.show_monster(mon_id, true)
	if is_instance_valid(game._fx) and game._fx.has_method("trigger_impact"):
		game._fx.call("trigger_impact", 0.85, Color(0.86, 0.14, 0.18, 1.0), 0.50)
	for i in 8:
		await _grab("monster_entrance", i)
		await _wait(0.10)
	st.hide_monster(false)
	st.show_character(portrait_id, "center", false)
	await _wait(0.15)

	# 8. dice_roll_anim (8 frames: DicePanel scramble -> settled result)
	_clean_dir(OUT_ROOT.path_join("dice_roll_anim"))
	var dice_holder := CenterContainer.new()
	dice_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dice_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.add_child(dice_holder)
	var dice := DicePanel.new()
	dice_holder.add_child(dice)
	await process_frame
	dice.show_roll({
		"skill": "心理学",
		"threshold": 65,
		"difficulty": "hard",
		"roll": 24,
		"outcome": "hard",
		"candidates": [24, 74],
	}, "心理学", true)
	for i in 8:
		await _grab("dice_roll_anim", i)
		await _wait(0.115)
	dice_holder.queue_free()
	await _wait(0.15)

	# 9. scene_transition (8 frames: ink wipe & crimson eclipse)
	_clean_dir(OUT_ROOT.path_join("scene_transition"))
	var tr := _transition()
	if tr != null:
		if tr.has_method("play_eclipse"):
			tr.call("play_eclipse", true, "high", 0.72)
		else:
			tr.fade_black(true, 0.72)
	for i in 8:
		await _grab("scene_transition", i)
		await _wait(0.105)
	if tr != null:
		tr.stop()

	# 10. ui_bottom_sheet_motion (8 frames over 0.36s: capture real smooth slide/fade curve!)
	_clean_dir(OUT_ROOT.path_join("ui_bottom_sheet_motion"))
	await _grab("ui_bottom_sheet_motion", 0)
	var opened_v5 := false
	if ResourceLoader.exists("res://scripts/ui/armory_shop.gd"):
		var shop_script := load("res://scripts/ui/armory_shop.gd")
		if shop_script != null and shop_script.has_method("show"):
			shop_script.call("show", game)
			opened_v5 = true
	if not opened_v5:
		UiPauseMenu.show(game)
	for i in range(1, 8):
		await _wait(0.048)
		await _grab("ui_bottom_sheet_motion", i)
	game._close_modal(false)
	await _wait(0.15)

	print("anim_frame_capture finished: 10 sequences captured. failed=", _failed)
	if is_instance_valid(game):
		if game.has_method("shutdown_audio"):
			game.shutdown_audio()
		for _f in 6:
			await process_frame
		if game.get_parent() == root:
			root.remove_child(game)
		game.free()
		game = null
	await process_frame
	await process_frame
	quit(1 if _failed else 0)
