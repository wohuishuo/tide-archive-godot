# NOTE: Must run WITHOUT --headless (requires real GPU viewport). Actively skips opening intertitle/title card to sample uncovered dice frames.
extends SceneTree
## Live non-headless GPU verification for ADR-002 DiceTheatreOverlay (t=0.05/0.25/0.55/0.90s).
## Verifies:
##  1. Standalone top-level DiceTheatreOverlay stays visible even when _choice_overlay is hidden.
##  2. Calling scene_view.refresh(false) mid-roll (t=0.18s) does NOT cancel or hide animation.
##  3. OS.low_processor_usage_mode is false during roll and restored after finish/hide.
##  4. Real rendered PNG frames at t=0.05, 0.25, 0.55, 0.90 differ significantly in the dice tray.

const OUT_DIR := "E:/tide-tmp/dice_cert"
var game: Control


func _initialize() -> void:
	call_deferred("_run")


func _grab(fname: String) -> void:
	await process_frame; await process_frame
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("FAIL empty image: " + fname)
		return
	var p := OUT_DIR.path_join(fname)
	var err := img.save_png(p)
	print("SAVED %s err=%d size=%dx%d" % [p, err, img.get_width(), img.get_height()])


func _wait_until(start_ms: int, target_sec: float) -> void:
	while (Time.get_ticks_msec() - start_ms) / 1000.0 < target_sec:
		await process_frame


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Must run WITHOUT --headless")
		quit(1)
		return

	var watchdog := create_timer(60.0)
	watchdog.timeout.connect(func() -> void:
		printerr("dice_cert_live TIMEOUT")
		quit(1)
	)

	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(720, 1280)
	await process_frame
	await process_frame

	game = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	for _i in 10:
		await process_frame
	await create_timer(0.5).timeout

	game._open_case("res://cases/reef_oath.json")
	var chars: Variant = game._selected_story.get("characters", [])
	var starter: Dictionary = chars[0] if chars is Array and not (chars as Array).is_empty() else {"name": "调查员"}
	game._start(starter)
	await create_timer(0.4).timeout
	if is_instance_valid(game._fx):
		game._fx._skip_title_card()
	if is_instance_valid(game._scene_view):
		if game._scene_view.has_method("_dismiss_onboarding_hint"):
			game._scene_view._dismiss_onboarding_hint()
		if game._scene_view.has_method("_skip_fx_title_card"):
			game._scene_view.call("_skip_fx_title_card")
		game._scene_view.skip_dialogue()
	await create_timer(3.6).timeout
	if is_instance_valid(game._fx):
		game._fx._skip_title_card()
	if is_instance_valid(game._scene_view) and game._scene_view.has_method("_skip_fx_title_card"):
		game._scene_view.call("_skip_fx_title_card")
	await process_frame
	await process_frame

	var sv: Control = game._scene_view
	var sess: StorySession = game._session
	var overlay: Control = sv.get("_dice_theatre_overlay") as Control
	var panel: DicePanel = sv.get("_dice_panel") as DicePanel
	var choice_ov: Control = sv.get("_choice_overlay") as Control

	print("PRE_CHECK overlay_exists=%s z=%d choice_ov_visible=%s low_proc_before=%s" % [
		str(overlay != null),
		overlay.z_index if overlay != null else -1,
		str(choice_ov.visible if choice_ov != null else false),
		str(OS.low_processor_usage_mode),
	])

	# Simulate the exact bug scenario: _choice_overlay hidden (_awaiting_dialogue = true)
	sv.set("_awaiting_dialogue", true)
	if choice_ov != null:
		choice_ov.visible = false
	var lp_before := OS.low_processor_usage_mode

	# Trigger animated refresh on a live roll while suppressing any stale opening intertitle
	sess.last_result = {
		"skill": "spot_hidden",
		"roll": 27,
		"threshold": 60,
		"success": true,
		"level": "hard",
		"difficulty": "regular",
	}
	var t0 := Time.get_ticks_msec()
	sv.refresh(true)
	if is_instance_valid(game._fx) and game._fx.has_method("_skip_title_card"):
		game._fx.call("_skip_title_card", false)
	if sv.has_method("_skip_fx_title_card"):
		sv.call("_skip_fx_title_card")
	# Also verify with CinemaDirector cleared
	var cd_node: Variant = sv.get("_cinema_director")
	if is_instance_valid(cd_node) and (cd_node as Object).has_method("clear_transient_overlays"):
		(cd_node as Object).call("clear_transient_overlays", false)

	# t = 0.05s
	await _wait_until(t0, 0.05)
	var gr := panel.get_global_rect() if panel != null else Rect2(0, 0, 720, 1280)
	print("T05 overlay_vis=%s panel_vis=%s rolling=%s low_proc=%s rect=%s" % [
		str(overlay.visible if overlay != null else false),
		str(panel.visible if panel != null else false),
		str(panel.is_rolling() if panel != null else false),
		str(OS.low_processor_usage_mode),
		str(gr),
	])
	await _grab("live_t05.png")

	# Inject mid-roll refresh(false) at t=0.18s (proves bug (a) refresh no longer kills animation!)
	await _wait_until(t0, 0.18)
	sv.refresh(false)
	print("T18_AFTER_REFRESH_FALSE overlay_vis=%s panel_vis=%s rolling=%s" % [
		str(overlay.visible if overlay != null else false),
		str(panel.visible if panel != null else false),
		str(panel.is_rolling() if panel != null else false),
	])

	# t = 0.25s
	await _wait_until(t0, 0.25)
	await _grab("live_t25.png")

	# t = 0.55s
	await _wait_until(t0, 0.55)
	await _grab("live_t55.png")

	# t = 0.90s (settled + wax seal slam / result hold!)
	await _wait_until(t0, 0.90)
	print("T90 overlay_vis=%s panel_vis=%s rolling=%s low_proc=%s" % [
		str(overlay.visible if overlay != null else false),
		str(panel.visible if panel != null else false),
		str(panel.is_rolling() if panel != null else false),
		str(OS.low_processor_usage_mode),
	])
	await _grab("live_t90.png")

	# Wait past 0.88s roll + 0.55s hold -> should auto-hide & restore low_processor_usage_mode
	await _wait_until(t0, 2.35)
	print("POST_HOLD overlay_vis=%s panel_vis=%s rolling=%s low_proc_after=%s low_proc_before=%s" % [
		str(overlay.visible if overlay != null else false),
		str(panel.visible if panel != null else false),
		str(panel.is_rolling() if panel != null else false),
		str(OS.low_processor_usage_mode),
		str(lp_before),
	])

	# Verify atlas SubViewports stayed UPDATE_ONCE (never UPDATE_DISABLED)
	var poly: Node = panel.get("_poly_dice") if panel != null else null
	if poly != null:
		var tavp := poly.get("_tens_atlas_vp") as SubViewport
		var uavp := poly.get("_units_atlas_vp") as SubViewport
		var main_vp := poly.get("_vp") as SubViewport
		print("ATLAS_MODES tens=%d units=%d main_hidden=%d (UPDATE_ONCE=%d UPDATE_DISABLED=%d)" % [
			tavp.render_target_update_mode if tavp != null else -1,
			uavp.render_target_update_mode if uavp != null else -1,
			main_vp.render_target_update_mode if main_vp != null else -1,
			SubViewport.UPDATE_ONCE,
			SubViewport.UPDATE_DISABLED,
		])

	# Save panel rect metadata for Python pixel diff script
	var f := FileAccess.open(OUT_DIR.path_join("meta.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({
			"panel_rect": {"x": gr.position.x, "y": gr.position.y, "w": gr.size.x, "h": gr.size.y},
			"overlay_z": overlay.z_index if overlay != null else -1,
			"lp_before": lp_before,
			"lp_after": OS.low_processor_usage_mode,
		}))
		f.close()

	if game.has_method("shutdown_audio"):
		game.shutdown_audio()
	await process_frame
	game.queue_free()
	await process_frame
	quit(0)


