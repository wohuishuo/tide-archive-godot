extends SceneTree
## Automated Chaos Scene-Transition & Text-Overlap Detector (Tide Archive)
## Runs on live Godot 4.7.2 GPU (WITHOUT --headless) at 720x1280 and 540x1200.
## Usage (PowerShell, with isolated APPDATA):
##   $env:APPDATA = "E:\tide-tmp\audit\chaos-overlap\profile"
##   New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
##   & "E:\Godot_v4.7.2-stable_win64_console.exe" --path . --script res://tests/chaos_transition_audit.gd
##
## Walks the entire visible Control/CanvasLayer tree at t=0, 0.05s, 0.15s, 0.35s, 0.80s
## on every chaos transition, collects every visible Label / RichTextLabel (plus Button text
## with no child label) with effective alpha > 0.05 after clip_contents intersection, and
## detects every pair whose screen-space Rect2 intersects by > 4x4 px.

const OUT_DIR := "E:/tide-tmp/audit/chaos-overlap"
const CaseDesk = preload("res://scripts/case_desk.gd")
const CharacterPanel = preload("res://scripts/character_panel.gd")
const LoadoutPanel = preload("res://scripts/loadout_panel.gd")
const InvestigatorWorkshop = preload("res://scripts/investigator_workshop.gd")

const SAMPLE_TIMES := [0.0, 0.05, 0.15, 0.35, 0.80]
const SAMPLE_TIMES_FAST := [0.0, 0.05, 0.15, 0.35]
const MIN_OVERLAP_PX := 4.0
const MIN_ALPHA := 0.05
const MAX_PROOF_PNGS := 48
const OCCLUDER_OPAQUE_THRESHOLD := 0.96
const OCCLUDER_MIN_ALPHA := 0.06

const RESOLUTIONS := [
	[Vector2i(720, 1280), Vector2i(720, 1280), "720x1280"],
	[Vector2i(540, 1200), Vector2i(540, 1200), "540x1200"],
]

const SPECIAL_CASES := ["reef_oath", "black_goat_sanatorium", "bulltown_revolver"]
const MODAL_CASES := ["night_ferry", "reef_oath", "bulltown_revolver"]

var game: Control = null
var _res_tag := "720x1280"
var _case_id := "boot"
var _scene_id := ""
var _phase_tag := "boot"
var _findings: Array[Dictionary] = []
var _seen_sigs: Dictionary = {}
var _png_count := 0
var _frame_checks := 0
var _hard_count := 0
var _bleed_count := 0
var _node_ids: Dictionary = {}
var _next_draw_seq := 0
var _raw_pair_hits := 0
var _occluded_skipped := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("chaos_transition_audit.gd must run WITHOUT --headless (requires real GPU viewport).")
		quit(2)
		return

	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	for existing: String in DirAccess.get_files_at(OUT_DIR):
		if existing.ends_with(".png") or existing == "report.json" or existing == "summary.md":
			DirAccess.remove_absolute(OUT_DIR.path_join(existing))

	var watchdog := create_timer(240.0)
	watchdog.timeout.connect(func() -> void:
		printerr("FAIL chaos_transition_audit watchdog timeout (240s)")
		_write_reports()
		quit(2)
	)

	# Keep high-fidelity motion ON so animations, fades, slashes, toasts, and intertitles run for real!
	await _set_resolution(Vector2i(720, 1280), Vector2i(720, 1280), "720x1280")

	game = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame

	if is_instance_valid(game.get("_fx")):
		var fx_boot := game.get("_fx") as Object
		if fx_boot.has_method("set_motion"):
			fx_boot.call("set_motion", true)
		if fx_boot.has_method("set_fx_quality"):
			fx_boot.call("set_fx_quality", "high")

	for res_cfg: Array in RESOLUTIONS:
		var logical_sz: Vector2i = res_cfg[0]
		var win_sz: Vector2i = res_cfg[1]
		var tag: String = res_cfg[2]
		await _set_resolution(logical_sz, win_sz, tag)
		print("=== RESOLUTION %s ===" % tag)

		# 1. Home -> CaseDesk -> Briefing -> Workshop transitions
		await _audit_front_end_transitions()

		# 2. ALL 10 official cases
		for c_idx in CaseDesk.CASES.size():
			var entry: Dictionary = CaseDesk.CASES[c_idx]
			var case_path := str(entry.get("path", ""))
			var cid := case_path.get_file().get_basename()
			_case_id = cid
			print("  [%s] case %d/%d: %s" % [_res_tag, c_idx + 1, CaseDesk.CASES.size(), cid])
			await _audit_case(case_path, cid, c_idx)

	_write_reports()

	print("CHAOS_AUDIT DONE checks=%d raw_hits=%d occluded_skipped=%d unique=%d hard=%d bleed=%d pngs=%d out=%s" % [
		_frame_checks, _raw_pair_hits, _occluded_skipped, _findings.size(), _hard_count, _bleed_count, _png_count, OUT_DIR
	])

	if is_instance_valid(game):
		if game.has_method("shutdown_audio"):
			game.shutdown_audio()
		for _i in 4:
			await process_frame
		if game.get_parent() == root:
			root.remove_child(game)
		game.free()
		game = null
	await process_frame
	await process_frame
	quit(0 if _findings.is_empty() else 1)


func _set_resolution(logical_sz: Vector2i, win_sz: Vector2i, tag: String) -> void:
	_res_tag = tag
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = logical_sz
	root.size = win_sz
	await process_frame
	await process_frame
	if is_instance_valid(game):
		game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		game.size = root.get_visible_rect().size
		if game.has_method("_layout_frame"):
			game.call("_layout_frame")
	await process_frame


func _audit_front_end_transitions() -> void:
	_case_id = "_frontend"
	_scene_id = "home"
	game._show_home()
	await _sample_window("title_home", SAMPLE_TIMES_FAST)

	CaseDesk.select_case(game)
	await _sample_window("open_case_desk", SAMPLE_TIMES_FAST)
	game._close_modal(false)
	await _sample_window("close_case_desk", [0.0, 0.05, 0.15])

	game._open_case("res://cases/reef_oath.json")
	var story_ro: Dictionary = game._selected_story.duplicate(true)
	UiBriefingCard.show(game, story_ro, Callable())
	await _sample_window("open_briefing", [0.0, 0.05, 0.15])
	game._close_modal(false)

	InvestigatorWorkshop.show_coc7e(game, false)
	await _sample_window("open_workshop", [0.0, 0.05, 0.15])
	game._close_modal(false)
	await process_frame


func _audit_case(case_path: String, cid: String, case_idx: int) -> void:
	# Re-enable onboarding bar on first case and on flagship reef_oath so we audit onboarding overlaps!
	var cfg: Variant = game.get("_config")
	if cfg is ConfigFile and (case_idx == 0 or cid == "reef_oath"):
		(cfg as ConfigFile).set_value("onboarding", "onboarding_hint_seen", false)

	game._open_case(case_path)
	var chars: Variant = game._selected_story.get("characters", [])
	var starter: Dictionary = chars[0] if chars is Array and not (chars as Array).is_empty() else {"name": "调查员"}
	game._last_chapter = ""
	game._start(starter)
	if is_instance_valid(game.get("_fx")):
		var fx_s := game.get("_fx") as Object
		if fx_s.has_method("set_motion"):
			fx_s.call("set_motion", true)
		if fx_s.has_method("set_fx_quality"):
			fx_s.call("set_fx_quality", "high")

	if game._session == null or game._session.story.is_empty():
		printerr("  SKIP empty story: ", case_path)
		return

	_scene_id = str(game._session.scene_id)
	# A) Initial case entry: chapter title_card + cinema_cue intertitle + onboarding_bar + hotspots + dialogue
	await _sample_window("case_entry", SAMPLE_TIMES)

	# Collect categorized target scenes from this case
	var cue_scenes: Array[String] = []
	var match_scenes: Array[String] = []
	var hs_scenes: Array[String] = []
	var choice3_scenes: Array[String] = []
	var combat_scenes: Array[Dictionary] = []
	var cg_scenes: Array[String] = []
	var all_scenes: Array[String] = []

	var scenes_dict: Dictionary = game._session._scenes
	for sid_var: Variant in scenes_dict.keys():
		var sid := str(sid_var)
		all_scenes.append(sid)
		var sc_var: Variant = scenes_dict[sid_var]
		if not (sc_var is Dictionary):
			continue
		var sc := sc_var as Dictionary
		var cue: Variant = sc.get("cinema_cue", {})
		if cue is Dictionary and not (cue as Dictionary).is_empty():
			if bool((cue as Dictionary).get("match_cut", false)):
				match_scenes.append(sid)
			else:
				cue_scenes.append(sid)
		var hs: Variant = sc.get("hotspots", [])
		if hs is Array and not (hs as Array).is_empty():
			hs_scenes.append(sid)
		var chs: Variant = sc.get("choices", [])
		if chs is Array:
			if (chs as Array).size() >= 3:
				choice3_scenes.append(sid)
			for ci in (chs as Array).size():
				var ch_v: Variant = (chs as Array)[ci]
				if ch_v is Dictionary and (ch_v as Dictionary).get("combat") is Dictionary:
					combat_scenes.append({"scene_id": sid, "choice_idx": ci})
		if not str(sc.get("cg", "")).strip_edges().is_empty():
			cg_scenes.append(sid)

	# B) Rapid cinema_cue transitions (intertitle + match_cut + chapter banner collision!)
	var cue_targets: Array[String] = []
	if not cue_scenes.is_empty():
		cue_targets.append(cue_scenes[0])
	if not match_scenes.is_empty():
		cue_targets.append(match_scenes[0])
	elif cue_scenes.size() > 1:
		cue_targets.append(cue_scenes[1])
	for ti in cue_targets.size():
		var target_sid := cue_targets[ti]
		_jump_raw(target_sid, true)
		if ti == 0 and cue_targets.size() > 1:
			# Cut straight to the next cue mid-transition!
			await _sample_window("cinema_cue_cut1", [0.0, 0.05])
		else:
			await _sample_window("cinema_cue_cut%d" % (ti + 1), SAMPLE_TIMES)
	_dismiss_cinema_and_title()

	# C) Hotspot scenes + open card + overlapping toast, THEN skip dialogue to verify card closes cleanly on choices!
	if not hs_scenes.is_empty():
		var hs_sid := hs_scenes[0]
		_jump_raw(hs_sid, false)
		await process_frame
		var hs_layer := _get_scene_node("_hotspot_layer")
		if is_instance_valid(hs_layer) and hs_layer.is_visible_in_tree():
			var hs_arr: Array = scenes_dict.get(hs_sid, {}).get("hotspots", [])
			if not hs_arr.is_empty() and hs_layer.has_method("_show_card"):
				hs_layer.call("_show_card", hs_arr[0], true)
		_fire_toast("发现线索 · 现场异常痕迹记录", "clue")
		await _sample_window("hotspots_plus_toast", SAMPLE_TIMES_FAST)
		# Now fast-skip dialogue to expose choices and confirm HotspotCard cleanly dismisses!
		_skip_text()
		await _sample_window("hotspot_to_choices", [0.0, 0.05, 0.15])
		if is_instance_valid(hs_layer) and hs_layer.has_method("clear_hotspots"):
			hs_layer.call("clear_hotspots")

	# D) Choices (3+) + fast skip + Toast + Item banner + Title card storm!
	var ch_sid := choice3_scenes[0] if not choice3_scenes.is_empty() else (all_scenes[mini(1, all_scenes.size() - 1)] if not all_scenes.is_empty() else "")
	if not ch_sid.is_empty():
		_jump_raw(ch_sid, false)
		_skip_text()
		await process_frame
		await _sample_window("choices_exposed", [0.0, 0.05, 0.15])
		_fire_toast_storm()
		await _sample_window("toast_item_storm", SAMPLE_TIMES)

	# E) CG scene transition (if present)
	if not cg_scenes.is_empty():
		_jump_raw(cg_scenes[0], false)
		await _sample_window("cg_transition", SAMPLE_TIMES_FAST)
		if is_instance_valid(game._scene_view) and game._scene_view.has_method("hide_cg") and game._scene_view.is_cg_visible():
			game._scene_view.hide_cg(false)

	# F) Rapid back-to-back scene jumps + fast skip taps (3 scenes in ~0.06s!)
	if all_scenes.size() >= 3:
		for k in 3:
			var r_sid := all_scenes[(k * 7 + case_idx) % all_scenes.size()]
			_jump_raw(r_sid, true)
			await _sample_window("rapid_jump_%d" % k, [0.0])
			_skip_text()
			await create_timer(0.03).timeout
		await _sample_window("rapid_jump_settle", SAMPLE_TIMES)

	# G) Flagship special states: psych_slash, low_san+madness, combat, dice
	if cid in SPECIAL_CASES:
		# G1: Psych slash cut-in during choices + rapid scene switch mid-slash!
		if not ch_sid.is_empty():
			_jump_raw(ch_sid, false)
			_skip_text()
			await process_frame
		if is_instance_valid(game._scene_view) and game._scene_view.has_method("_play_psych_cutin"):
			_fire_toast("心理学验证：对方言辞出现破绽", "info")
			game._scene_view.call("_play_psych_cutin", "识破谎言！", "CONTRADICTION")
			await _sample_window("psych_slash_overlap", SAMPLE_TIMES)
			# Double cut-in + scene switch mid-slash!
			game._scene_view.call("_play_psych_cutin", "临时疯狂发作", "SHATTERED SANITY")
			if all_scenes.size() > 2:
				_jump_raw(all_scenes[2], true)
			await _sample_window("psych_slash_mid_switch", SAMPLE_TIMES_FAST)

		# G2: Low-SAN + Madness + Wound + Deduction + Event status banners storm
		game._session.sanity = 22
		game._session.scene_sanity_loss = 6
		game._session.active_madness = {"title": "幽闭惊恐", "remaining_checks": 3}
		game._session.last_wound = {"applied": 3, "blocked": 1}
		game._session.active_event = {"title": "潮声回响", "text": "远处灯塔传来不属于人世的钟鸣。", "sanity_applied": -2}
		if not all_scenes.is_empty():
			_jump_raw(all_scenes[mini(3, all_scenes.size() - 1)], true)
		_fire_toast("理智 -6 · 触发临时疯狂", "warn")
		await _sample_window("low_san_madness_storm", SAMPLE_TIMES)
		# Clean up transient state
		game._session.sanity = 70
		game._session.scene_sanity_loss = 0
		game._session.active_madness = {}
		game._session.last_wound = {}
		game._session.active_event = {}
		_dismiss_cinema_and_title()

		# G3: Combat entry + mid-combat jump out
		if not combat_scenes.is_empty():
			var c_info: Dictionary = combat_scenes[0]
			var c_sid := str(c_info["scene_id"])
			var c_idx_ch := int(c_info["choice_idx"])
			_jump_raw(c_sid, false)
			_skip_text()
			await process_frame
			game._choose(c_idx_ch, 0)
			_scene_id = str(game._session.scene_id)
			await _sample_window("combat_enter", SAMPLE_TIMES)
			# Jump right out of combat to test teardown
			if all_scenes.size() > 4:
				_jump_raw(all_scenes[4], true)
			await _sample_window("combat_exit_jump", SAMPLE_TIMES_FAST)
			_dismiss_cinema_and_title()

		# G4: Dice panel + pending luck/push + scene jump while dice open
		var dp := _get_scene_node("_dice_panel")
		var act_ov := _get_scene_node("_action_overlay")
		if is_instance_valid(dp):
			if is_instance_valid(act_ov):
				act_ov.visible = true
			dp.visible = true
			var dice_sample := {
				"roll": 68, "threshold": 52, "target": 52, "success": false,
				"level": "fail", "bonus": 0, "penalty": 0, "rolls": [68],
			}
			dp.call("show_roll", dice_sample, "侦查", true)
			dp.call("bind_pending_luck_push", {
				"can_spend_luck": true, "can_push": true, "luck_cost": 16,
				"push_risk": "若再度失败，雾中异响将引来潜伏的深潜者",
			}, Callable(), Callable(), Callable())
			_fire_toast("检定失败 · 可消耗幸运或强行孤注一掷", "warn")
			await _sample_window("dice_plus_toast", SAMPLE_TIMES_FAST)
			if all_scenes.size() > 1:
				_jump_raw(all_scenes[1], true)
			await _sample_window("dice_scene_switch", [0.0, 0.05, 0.15])
			if is_instance_valid(dp):
				dp.visible = false
			if is_instance_valid(act_ov):
				act_ov.visible = false

	# H) Modal open/close storm while title_card + toast + item banner are active!
	if cid in MODAL_CASES:
		_fire_toast_storm()
		var fx_m := game.get("_fx") as Object
		if is_instance_valid(fx_m) and fx_m.has_method("title_card"):
			fx_m.call("title_card", "第二幕：潮汐异动", "旧港码头")
		var modals: Array[Array] = [
			["modal_pause", func(): UiPauseMenu.show(game)],
			["modal_backlog", func(): UiBacklog.show(game)],
			["modal_journal", func(): game._show_journal()],
			["modal_loadout", func(): LoadoutPanel.show(game)],
			["modal_character", func(): CharacterPanel.show(game, {}, game._session, Callable())],
			["modal_objectives", func(): UiObjectiveDrawer.show(game)],
			["modal_spellbook", func(): UiSpellbook.show(game, "field")],
			["modal_saveload", func(): UiSaveLoadScreen.show(game, "both")],
			["modal_armory", func(): UiArmoryShop.show(game, game._session.scene_shop({"title": "补给", "max_tier": "black_market"}))],
		]
		for m_pair: Array in modals:
			var m_tag: String = m_pair[0]
			var m_fn: Callable = m_pair[1]
			m_fn.call()
			await _sample_window(m_tag, [0.0, 0.05, 0.15])
			game._close_modal(false)
			await _sample_window(m_tag + "_close", [0.0, 0.05])
		_dismiss_cinema_and_title()

	# Clear lingering FX between cases
	_dismiss_cinema_and_title()
	await process_frame


func _jump_raw(sid: String, force_new_chapter: bool) -> void:
	if game == null or game._session == null:
		return
	if force_new_chapter:
		game._last_chapter = "__chaos_force_diff__"
	game._session.scene_id = sid
	_scene_id = sid
	game._show_scene(false)


func _skip_text() -> void:
	if is_instance_valid(game) and is_instance_valid(game._scene_view):
		game._scene_view.skip_dialogue()


func _get_scene_node(prop_name: String) -> Control:
	if is_instance_valid(game) and is_instance_valid(game._scene_view):
		var v: Variant = game._scene_view.get(prop_name)
		if v is Control and is_instance_valid(v as Control):
			return v as Control
	return null


func _fire_toast(msg: String, kind: String) -> void:
	var fx := game.get("_fx") as Object
	if is_instance_valid(fx) and fx.has_method("toast"):
		fx.call("toast", msg, kind)


func _fire_toast_storm() -> void:
	var fx := game.get("_fx") as Object
	if not is_instance_valid(fx):
		return
	if fx.has_method("toast"):
		fx.call("toast", "获得线索 · 濡湿的码头货单残页（编号 #7）", "clue")
		fx.call("toast", "理智 -2 · 听见异常低语", "warn")
	if fx.has_method("play_item_card_banner"):
		fx.call("play_item_card_banner", "黄铜提灯", "获得关键调查工具", "lantern", Color("#d4af68"))


func _dismiss_cinema_and_title() -> void:
	var fx := game.get("_fx") as Object
	if is_instance_valid(fx):
		if fx.has_method("_skip_title_card"):
			fx.call("_skip_title_card")
		if fx.has_method("_hide_toast"):
			fx.call("_hide_toast")
	var cd := _get_scene_node("_cinema_director")
	if is_instance_valid(cd) and cd.has_method("skip_intertitle"):
		cd.call("skip_intertitle")
	if is_instance_valid(game) and is_instance_valid(game._modal):
		game._close_modal(false)


func _sample_window(phase_tag: String, times: Array) -> void:
	_phase_tag = phase_tag
	var t0_us := Time.get_ticks_usec()
	for target_t_var: Variant in times:
		var target_t := float(target_t_var)
		while true:
			var elapsed := float(Time.get_ticks_usec() - t0_us) / 1_000_000.0
			if elapsed >= target_t:
				break
			await process_frame
		await process_frame
		var actual_t := float(Time.get_ticks_usec() - t0_us) / 1_000_000.0
		await _scan_frame(actual_t, target_t)


func _scan_frame(actual_t: float, target_t: float) -> void:
	_frame_checks += 1
	var vp_rect := root.get_visible_rect()
	if vp_rect.size.x <= 1.0 or vp_rect.size.y <= 1.0:
		return

	var texts: Array[Dictionary] = []
	var occluders: Array[Dictionary] = []
	_next_draw_seq = 0

	_walk_tree(root, 0, 1.0, vp_rect, 0, texts, occluders)
	if texts.size() < 2:
		return

	# Sort by Godot painter's order: (canvas_layer, effective_z_index, draw_seq)
	texts.sort_custom(_sort_draw_item)
	occluders.sort_custom(_sort_draw_item)

	var captured_this_frame := false
	var pending_shot := ""
	for i in texts.size():
		var a: Dictionary = texts[i]
		var na: Control = a["node"]
		var ra: Rect2 = a["rect"]
		for j in range(i + 1, texts.size()):
			var b: Dictionary = texts[j]
			var nb: Control = b["node"]
			var rb: Rect2 = b["rect"]

			var inter := ra.intersection(rb)
			if inter.size.x <= MIN_OVERLAP_PX or inter.size.y <= MIN_OVERLAP_PX:
				continue
			if na.is_ancestor_of(nb) or nb.is_ancestor_of(na):
				continue
			# Exclude intentional identical-text drop-shadow sibling pairs
			if na.get_parent() == nb.get_parent() and str(a["text"]) == str(b["text"]) and ra.position.distance_to(rb.position) <= 4.0:
				continue
			# Exclude controls inside a shared rotated/skewed ancestor whose unrotated rects in that ancestor's frame don't overlap (e.g. tilted _PsychCutin VBox).
			var shared_rot := _shared_rotated_ancestor(na, nb)
			if shared_rot != null:
				var inv := shared_rot.get_global_transform_with_canvas().affine_inverse()
				var u_a := _transformed_aabb(inv * na.get_global_transform_with_canvas(), a["local_rect"])
				var u_b := _transformed_aabb(inv * nb.get_global_transform_with_canvas(), b["local_rect"])
				var ui := u_a.intersection(u_b)
				if ui.size.x <= MIN_OVERLAP_PX or ui.size.y <= MIN_OVERLAP_PX:
					continue
			_raw_pair_hits += 1

			# Determine painter-order occlusion between a (back) and b (front)
			var max_occ_alpha := _max_occluder_alpha(a, b, inter, occluders)
			if max_occ_alpha >= OCCLUDER_OPAQUE_THRESHOLD:
				_occluded_skipped += 1
				continue

			var severity := "BLEED" if max_occ_alpha >= OCCLUDER_MIN_ALPHA else "HARD"
			var key_a := _structural_key(na)
			var key_b := _structural_key(nb)
			var pair_keys := [key_a, key_b]
			pair_keys.sort()
			var sig := "%s|%s|%s|%s|%s" % [_res_tag, severity, _phase_family(_phase_tag), pair_keys[0], pair_keys[1]]
			if _seen_sigs.has(sig):
				continue
			_seen_sigs[sig] = true

			var shot_name := ""
			if _png_count < MAX_PROOF_PNGS and not captured_this_frame:
				captured_this_frame = true
				_png_count += 1
				shot_name = "overlap_%02d_%s_%s_%s.png" % [_png_count, _res_tag, _case_id, _phase_tag]
				pending_shot = shot_name

			if severity == "HARD":
				_hard_count += 1
			else:
				_bleed_count += 1

			var rec := {
				"id": _findings.size() + 1,
				"severity": severity,
				"res": _res_tag,
				"case": _case_id,
				"scene": _scene_id,
				"phase": _phase_tag,
				"t_target": target_t,
				"t_actual": snappedf(actual_t, 0.001),
				"occ_alpha": snappedf(max_occ_alpha, 0.01),
				"inter": [int(inter.position.x), int(inter.position.y), int(inter.size.x), int(inter.size.y)],
				"a_kind": a["kind"],
				"a_path": str(a["path"]),
				"a_key": key_a,
				"a_text": str(a["text"]).left(60),
				"a_alpha": snappedf(float(a["alpha"]), 0.02),
				"a_layer": int(a["layer"]),
				"a_rect": [int(ra.position.x), int(ra.position.y), int(ra.size.x), int(ra.size.y)],
				"b_kind": b["kind"],
				"b_path": str(b["path"]),
				"b_key": key_b,
				"b_text": str(b["text"]).left(60),
				"b_alpha": snappedf(float(b["alpha"]), 0.02),
				"b_layer": int(b["layer"]),
				"b_rect": [int(rb.position.x), int(rb.position.y), int(rb.size.x), int(rb.size.y)],
				"png": shot_name,
			}
			_findings.append(rec)
			print("  [OVERLAP #%d %s] %s/%s (%s t=%.2f) inter=%dx%d occ=%.2f | A(%s L%d a=%.2f) '%s' vs B(%s L%d a=%.2f) '%s' -> %s" % [
				rec["id"], severity, _case_id, _scene_id, _phase_tag, actual_t,
				int(inter.size.x), int(inter.size.y), max_occ_alpha,
				a["kind"], int(a["layer"]), float(a["alpha"]), str(a["text"]).left(28).replace("\n", " "),
				b["kind"], int(b["layer"]), float(b["alpha"]), str(b["text"]).left(28).replace("\n", " "),
				shot_name
			])
	if not pending_shot.is_empty():
		await _save_proof_png(pending_shot)


func _walk_tree(node: Node, cur_layer: int, acc_alpha: float, clip_rect: Rect2, parent_z: int, texts: Array[Dictionary], occluders: Array[Dictionary]) -> void:
	if node == null or not is_instance_valid(node):
		return
	# Skip nested SubViewports (e.g. 3D dice viewport)
	if node != root and node is Viewport:
		return

	var next_layer := cur_layer
	var next_alpha := acc_alpha
	var next_clip := clip_rect
	var next_z := parent_z

	if node is CanvasLayer:
		var cl := node as CanvasLayer
		if not cl.visible:
			return
		next_layer = cl.layer
		next_alpha = 1.0
		next_clip = root.get_visible_rect()
		next_z = 0
	elif node is CanvasItem:
		var ci := node as CanvasItem
		if not ci.visible:
			return
		next_alpha = acc_alpha * ci.modulate.a
		if next_alpha <= MIN_ALPHA:
			return
		next_z = (parent_z + ci.z_index) if ci.z_as_relative else ci.z_index

		if node is Control:
			var ctrl := node as Control
			var draw_seq := _next_draw_seq
			_next_draw_seq += 1

			var full_rect := _screen_aabb(ctrl)
			var vis_rect := full_rect.intersection(clip_rect)

			# Record potential solid/translucent occluders
			var occ_a := _control_occluder_alpha(ctrl, next_alpha)
			if occ_a >= OCCLUDER_MIN_ALPHA and vis_rect.size.x > 16.0 and vis_rect.size.y > 16.0:
				occluders.append({
					"node": ctrl,
					"layer": next_layer,
					"z": next_z,
					"seq": draw_seq,
					"alpha": occ_a,
					"rect": vis_rect,
				})

			# Record text-bearing Controls
			var eff_alpha := next_alpha * ctrl.self_modulate.a
			if eff_alpha > MIN_ALPHA and vis_rect.size.x > MIN_OVERLAP_PX and vis_rect.size.y > MIN_OVERLAP_PX:
				var txt := ""
				var kind := ""
				if ctrl is Label:
					var lbl := ctrl as Label
					if lbl.visible_characters != 0 and lbl.visible_ratio > 0.0:
						txt = lbl.text.strip_edges()
						kind = "Label"
				elif ctrl is RichTextLabel:
					var rtl := ctrl as RichTextLabel
					if rtl.visible_characters != 0 and rtl.visible_ratio > 0.0:
						txt = rtl.get_parsed_text().strip_edges()
						kind = "RichTextLabel"
				elif ctrl is Button:
					var btn := ctrl as Button
					var bt := btn.text.strip_edges()
					if not bt.is_empty() and not _has_visible_child_text(btn):
						txt = bt
						kind = "Button"
				if not txt.is_empty():
					var local_rect := Rect2(Vector2.ZERO, ctrl.size)
					var text_rect := vis_rect
					if kind == "Button":
						local_rect = _button_local_text_rect(ctrl as Button)
						text_rect = _transformed_aabb(ctrl.get_global_transform_with_canvas(), local_rect).intersection(clip_rect)
					if text_rect.size.x > MIN_OVERLAP_PX and text_rect.size.y > MIN_OVERLAP_PX:
						texts.append({
							"node": ctrl,
							"kind": kind,
							"path": str(ctrl.get_path()),
							"text": txt,
							"layer": next_layer,
							"z": next_z,
							"seq": draw_seq,
							"alpha": eff_alpha,
							"rect": text_rect,
							"local_rect": local_rect,
						})

			if ctrl.clip_contents or ctrl is ScrollContainer:
				next_clip = vis_rect
				if next_clip.size.x <= 0.5 or next_clip.size.y <= 0.5:
					return

	for child: Node in node.get_children():
		_walk_tree(child, next_layer, next_alpha, next_clip, next_z, texts, occluders)


func _has_visible_child_text(ctrl: Control) -> bool:
	for n: Node in ctrl.find_children("*", "Control", true, false):
		if n is Label and (n as Label).visible and not (n as Label).text.strip_edges().is_empty():
			return true
		if n is RichTextLabel and (n as RichTextLabel).visible and not (n as RichTextLabel).get_parsed_text().strip_edges().is_empty():
			return true
	return false


func _screen_aabb(ctrl: Control) -> Rect2:
	return _transformed_aabb(ctrl.get_global_transform_with_canvas(), Rect2(Vector2.ZERO, ctrl.size))


func _transformed_aabb(xf: Transform2D, r: Rect2) -> Rect2:
	var p0 := xf * r.position
	var p1 := xf * Vector2(r.end.x, r.position.y)
	var p2 := xf * r.end
	var p3 := xf * Vector2(r.position.x, r.end.y)
	var min_x := minf(minf(p0.x, p1.x), minf(p2.x, p3.x))
	var min_y := minf(minf(p0.y, p1.y), minf(p2.y, p3.y))
	var max_x := maxf(maxf(p0.x, p1.x), maxf(p2.x, p3.x))
	var max_y := maxf(maxf(p0.y, p1.y), maxf(p2.y, p3.y))
	return Rect2(min_x, min_y, maxf(0.0, max_x - min_x), maxf(0.0, max_y - min_y))


func _button_local_text_rect(btn: Button) -> Rect2:
	var sz := btn.size
	var ml := 0.0
	var mr := 0.0
	var mt := 0.0
	var mb := 0.0
	var sb := btn.get_theme_stylebox("normal")
	if sb != null:
		ml = maxf(0.0, sb.content_margin_left)
		mr = maxf(0.0, sb.content_margin_right)
		mt = maxf(0.0, sb.content_margin_top)
		mb = maxf(0.0, sb.content_margin_bottom)
	var inner_h := maxf(4.0, sz.y - mt - mb)
	var inner_w := maxf(4.0, sz.x - ml - mr)
	var font := btn.get_theme_font("font")
	var fsz := btn.get_theme_font_size("font_size")
	var line_h := minf(inner_h, font.get_height(fsz) if font != null and fsz > 0 else inner_h)
	# Single-line Button text sits centered inside content margins; multi-line Buttons keep full inner_h.
	if btn.text.contains("\n") or btn.autowrap_mode != TextServer.AUTOWRAP_OFF:
		line_h = inner_h
	var y0 := mt + maxf(0.0, (inner_h - line_h) * 0.5)
	return Rect2(ml, y0, inner_w, line_h)


func _shared_rotated_ancestor(a: Control, b: Control) -> Control:
	var ancestors := {}
	var cur: Node = a.get_parent()
	while cur is Control:
		ancestors[cur.get_instance_id()] = true
		cur = cur.get_parent()
	cur = b.get_parent()
	while cur is Control:
		var ctrl := cur as Control
		if ancestors.has(ctrl.get_instance_id()):
			if absf(ctrl.rotation) > 0.01:
				return ctrl
			# Keep walking upward in case a higher ancestor is rotated.
		cur = cur.get_parent()
	return null


func _control_occluder_alpha(ctrl: Control, acc_alpha: float) -> float:
	var eff := acc_alpha * ctrl.self_modulate.a
	if eff < OCCLUDER_MIN_ALPHA:
		return 0.0
	if ctrl is ColorRect:
		var cr := ctrl as ColorRect
		if cr.material != null:
			return 0.0
		return eff * cr.color.a
	if ctrl is Panel or ctrl is PanelContainer:
		var sb := ctrl.get_theme_stylebox("panel")
		if sb is StyleBoxFlat:
			var sbf := sb as StyleBoxFlat
			return eff * sbf.bg_color.a
		if sb is StyleBoxTexture:
			var sbt := sb as StyleBoxTexture
			if sbt.texture != null:
				return eff * sbt.modulate_color.a * 0.92
	return 0.0


func _sort_draw_item(a: Dictionary, b: Dictionary) -> bool:
	var la := int(a["layer"])
	var lb := int(b["layer"])
	if la != lb:
		return la < lb
	var za := int(a["z"])
	var zb := int(b["z"])
	if za != zb:
		return za < zb
	return int(a["seq"]) < int(b["seq"])


func _is_strictly_after(x: Dictionary, y: Dictionary) -> bool:
	var lx := int(x["layer"])
	var ly := int(y["layer"])
	if lx != ly:
		return lx > ly
	var zx := int(x["z"])
	var zy := int(y["z"])
	if zx != zy:
		return zx > zy
	return int(x["seq"]) > int(y["seq"])


func _max_occluder_alpha(back: Dictionary, front: Dictionary, inter: Rect2, occluders: Array[Dictionary]) -> float:
	var nb: Control = back["node"]
	var nf: Control = front["node"]
	var best := 0.0
	var inter_area := inter.size.x * inter.size.y
	if inter_area <= 0.0:
		return 0.0
	for occ: Dictionary in occluders:
		if not _is_strictly_after(occ, back):
			continue
		if _is_strictly_after(occ, front):
			break
		var onode: Control = occ["node"]
		# Ignore the front node's own Panel wrapper only? No, front's Panel backing IS what covers the back node!
		if onode == nb:
			continue
		if onode.is_ancestor_of(nb):
			continue
		var orct: Rect2 = occ["rect"]
		var cov := orct.intersection(inter)
		if cov.size.x * cov.size.y >= inter_area * 0.85:
			best = maxf(best, float(occ["alpha"]))
			if best >= OCCLUDER_OPAQUE_THRESHOLD:
				return best
	# Also treat a non-transparent Panel backing on `front` itself (rare) or ancestor of `front` (already visited above!)
	if nf.is_inside_tree() and best < OCCLUDER_OPAQUE_THRESHOLD:
		var anc := nf.get_parent()
		if anc is Control and not (anc as Control).is_ancestor_of(nb):
			var oa := _control_occluder_alpha(anc as Control, 1.0)
			if oa >= OCCLUDER_OPAQUE_THRESHOLD and _screen_aabb(anc as Control).encloses(inter):
				return oa
	return best


func _structural_key(ctrl: Control) -> String:
	var parts: PackedStringArray = []
	var cur: Node = ctrl
	var depth := 0
	while cur != null and cur != root and depth < 5:
		var nm := String(cur.name)
		# Strip generated @Class@123 numeric suffixes for grouping repeated bugs cleanly
		if nm.begins_with("@"):
			var at2 := nm.find("@", 1)
			if at2 > 1:
				nm = nm.substr(1, at2 - 1)
		parts.insert(0, nm)
		cur = cur.get_parent()
		depth += 1
	return "/".join(parts)


func _phase_family(tag: String) -> String:
	if tag.begins_with("cinema_cue"):
		return "cinema_cue"
	if tag.begins_with("rapid_jump"):
		return "rapid_jump"
	if tag.begins_with("modal_"):
		return "modal"
	return tag


func _save_proof_png(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := root.get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	img.save_png(OUT_DIR.path_join(filename))


func _write_reports() -> void:
	var json_data := {
		"frame_checks": _frame_checks,
		"raw_pair_hits": _raw_pair_hits,
		"occluded_skipped": _occluded_skipped,
		"unique_findings": _findings.size(),
		"hard_count": _hard_count,
		"bleed_count": _bleed_count,
		"png_count": _png_count,
		"findings": _findings,
	}
	var jf := FileAccess.open(OUT_DIR.path_join("report.json"), FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(json_data, "\t"))
		jf.close()

	var lines: PackedStringArray = []
	lines.append("# Chaos Transition & Text-Overlap Audit")
	lines.append("")
	lines.append("- Frame checks: **%d**" % _frame_checks)
	lines.append("- Raw intersecting pairs (>4x4 px): **%d** (occluded by >=0.96 opaque wall: %d)" % [_raw_pair_hits, _occluded_skipped])
	lines.append("- Unique visible collisions: **%d** (**HARD=%d**, **BLEED=%d**)" % [_findings.size(), _hard_count, _bleed_count])
	lines.append("- Proof PNGs captured: **%d**" % _png_count)
	lines.append("")
	lines.append("| # | Sev | Res | Case/Scene | Phase | t | Inter | A (kind/layer/alpha) | B (kind/layer/alpha) | PNG |")
	lines.append("|---|---|---|---|---|---:|---|---|---|---|")
	for rec: Dictionary in _findings:
		var inter_a: Array = rec["inter"]
		var png_s := str(rec["png"])
		lines.append("| %d | %s | %s | `%s/%s` | `%s` | %.2fs | %dx%d | %s L%d a=%.2f `%s` `%s` | %s L%d a=%.2f `%s` `%s` | %s |" % [
			int(rec["id"]), str(rec["severity"]), str(rec["res"]),
			str(rec["case"]), str(rec["scene"]), str(rec["phase"]), float(rec["t_actual"]),
			int(inter_a[2]), int(inter_a[3]),
			str(rec["a_kind"]), int(rec["a_layer"]), float(rec["a_alpha"]), str(rec["a_key"]), str(rec["a_text"]).replace("|", "/").replace("\n", " "),
			str(rec["b_kind"]), int(rec["b_layer"]), float(rec["b_alpha"]), str(rec["b_key"]), str(rec["b_text"]).replace("|", "/").replace("\n", " "),
			png_s if not png_s.is_empty() else "-"
		])
	var mf := FileAccess.open(OUT_DIR.path_join("summary.md"), FileAccess.WRITE)
	if mf != null:
		mf.store_string("\n".join(lines))
		mf.close()
