extends SceneTree
## AAA UI Studio Capture Harness (Tide Archive)
## Renders 25 clean, ZERO-debug-header, real-gameplay 1080x1920 (and 1080x2400 20:9 Title) PNGs
## into E:/tide-tmp/shots/aaa_ui/ on real GPU (run WITHOUT --headless).

const SHOTS_DIR := "E:/tide-tmp/shots/aaa_ui"
const CaseDesk = preload("res://scripts/case_desk.gd")
const CharacterPanel = preload("res://scripts/character_panel.gd")
const LoadoutPanel = preload("res://scripts/loadout_panel.gd")
const InvestigatorWorkshop = preload("res://scripts/investigator_workshop.gd")

var game: Control
var _failed := false
var _count := 0


func _initialize() -> void:
	call_deferred("_run")


func _wait(seconds: float = 0.45) -> void:
	if seconds > 0.0:
		await create_timer(seconds).timeout
	await process_frame
	await process_frame
	await process_frame


func _set_res(logical_sz: Vector2i, window_sz: Vector2i) -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = logical_sz
	root.size = window_sz
	await process_frame
	await process_frame
	if is_instance_valid(game):
		game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		game.size = root.get_visible_rect().size
	await _wait(0.45)


func _capture(filename: String) -> void:
	if is_instance_valid(game) and is_instance_valid(game._fx):
		if game._fx.has_method("_skip_title_card"):
			game._fx._skip_title_card()
	if is_instance_valid(game) and is_instance_valid(game._scene_view):
		var cd: Control = game._scene_view.get("_cinema_director")
		if is_instance_valid(cd) and cd.has_method("skip_intertitle"):
			cd.call("skip_intertitle")
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("FAIL empty image: ", filename)
		_failed = true
		return
	var path := SHOTS_DIR.path_join(filename)
	var err := img.save_png(path)
	if err != OK:
		printerr("FAIL save_png %s err=%d" % [path, err])
		_failed = true
		return
	_count += 1
	print("Captured [%02d]: %s (%dx%d)" % [_count, path, img.get_width(), img.get_height()])


func _skip_text() -> void:
	if is_instance_valid(game) and is_instance_valid(game._scene_view):
		if game._scene_view.has_method("_dismiss_onboarding_hint"):
			game._scene_view._dismiss_onboarding_hint()
		game._scene_view.skip_dialogue()


func _hide_choices_show_dialogue() -> void:
	if is_instance_valid(game) and is_instance_valid(game._scene_view):
		var c_ov := game._scene_view.get("_choice_overlay") as Control
		if c_ov != null:
			c_ov.visible = false
		var n_row := game._scene_view.get("_npc_action_strip") as Control
		if n_row != null:
			n_row.visible = false
		var act_ov := game._scene_view.get("_action_overlay") as Control
		if act_ov != null:
			act_ov.visible = false
		var dbox: Control = game._scene_view.get("_dialogue_box")
		if is_instance_valid(dbox):
			if dbox.has_method("set_compact_mode"):
				dbox.call("set_compact_mode", false)
			dbox.custom_minimum_size.y = 228.0
			if dbox.has_method("display"):
				dbox.call("display", "海潮顺着浸烂的橡木桩柱缓缓回抽，露出附着其上的惨白藤壶与发黑海草。灯塔方向隐约传来一阵不属于凡间乐器的低沉潮鸣……", "温予", false, 24, true, 1, 0.94, {})
				if dbox.has_method("skip_to_end"):
					dbox.call("skip_to_end")
			# Re-hide choice overlay in case skip_to_end triggered completion signal
			if c_ov != null:
				c_ov.visible = false
			if n_row != null:
				n_row.visible = false
			if act_ov != null:
				act_ov.visible = false
		if game._scene_view.has_method("_update_layout"):
			game._scene_view.call("_update_layout")
		var qm: Control = game._scene_view.get("_quick_menu")
		if is_instance_valid(qm):
			qm.visible = true
			if qm.has_method("refresh_layout"):
				qm.call("refresh_layout")


func _close_modal() -> void:
	if is_instance_valid(game):
		game._close_modal(false)
	await _wait(0.28)


func _jump_scene(scene_id: String) -> void:
	if is_instance_valid(game) and game._session != null:
		game._session.scene_id = scene_id
		game._show_scene(false)
		await _wait(0.40)
		_skip_text()
		await _wait(0.28)


func _start_case(case_path: String, char_index: int = 0) -> bool:
	if not FileAccess.file_exists(case_path):
		printerr("Missing case file: ", case_path)
		_failed = true
		return false
	game._open_case(case_path)
	var chars: Variant = game._selected_story.get("characters", [])
	var starter: Dictionary = chars[mini(char_index, (chars as Array).size() - 1)] if chars is Array and not (chars as Array).is_empty() else {"name": "调查员"}
	game._start(starter)
	await _wait(0.50)
	if is_instance_valid(game._fx):
		if game._fx.has_method("_skip_title_card"):
			game._fx._skip_title_card()
		game._fx.set_fx_quality("high")
		game._fx.set_motion(true)
	_skip_text()
	await _wait(0.32)
	return not game._session.story.is_empty()


func _find_visible_btn(text_prefix: String) -> Button:
	var search_root: Node = game._modal if is_instance_valid(game._modal) else game
	for n: Node in search_root.find_children("*", "Button", true, false):
		var b := n as Button
		if b != null and b.is_visible_in_tree() and (b.text.begins_with(text_prefix) or b.text.contains(text_prefix)):
			return b
	return null


func _click_tab(label_prefix: String) -> bool:
	var b := _find_visible_btn(label_prefix)
	if b == null:
		return false
	b.pressed.emit()
	await _wait(0.48)
	return true


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("aaa_ui_capture.gd must run WITHOUT --headless")
		quit(1)
		return

	DirAccess.make_dir_recursive_absolute(SHOTS_DIR)
	for existing: String in DirAccess.get_files_at(SHOTS_DIR):
		if existing.ends_with(".png"):
			DirAccess.remove_absolute(SHOTS_DIR.path_join(existing))

	var watchdog := create_timer(210.0)
	watchdog.timeout.connect(func() -> void:
		printerr("FAIL aaa_ui_capture timeout")
		quit(1)
	)

	await _set_res(Vector2i(720, 1280), Vector2i(1080, 1920))

	game = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	await _wait(1.00)

	# 01: Title 9:16 (1080x1920)
	await _capture("01_title_9x16.png")

	# 02: Title 20:9 (1080x2400)
	await _set_res(Vector2i(720, 1280), Vector2i(1080, 2400))
	game._show_home()
	await _wait(0.75)
	await _capture("02_title_20x9.png")

	# Return to 9:16 1080x1920 for all remaining gameplay & panel shots
	await _set_res(Vector2i(720, 1280), Vector2i(1080, 1920))

	# 03: Case Desk (hero folder + wax seal + dossier cards)
	CaseDesk.select_case(game)
	await _wait(0.65)
	await _capture("03_case_desk.png")
	await _close_modal()

	# 25: Case Briefing Card (select reef_oath briefing dossier)
	game._open_case("res://cases/reef_oath.json")
	var story_ro: Dictionary = game._selected_story.duplicate(true)
	UiBriefingCard.show(game, story_ro, Callable())
	await _wait(0.65)
	await _capture("25_briefing_card.png")
	await _close_modal()

	# 04: 3-Step CoC 7e Investigator Workshop
	InvestigatorWorkshop.show_coc7e(game, false)
	await _wait(0.65)
	await _capture("04_workshop.png")
	await _close_modal()

	# Launch flagship case reef_oath
	if await _start_case("res://cases/reef_oath.json", 1):
		# Ensure rich cash, equipped weapon/armor & skills for HUD/Armory/Loadout/Character screenshots
		game._session.wallet_cash = 285
		if game._session.has_method("loadout_actions"):
			for _pass in 2:
				var la: Array = game._session.loadout_actions()
				for act: Variant in la:
					if act is Dictionary:
						var lbl := str((act as Dictionary).get("label", ""))
						if lbl.begins_with("装备") or lbl.begins_with("穿戴"):
							game._session.apply_loadout_action(int((act as Dictionary).get("code", -1)))
							break
		game._show_scene(false)
		await _wait(0.25)
		game._session.mark_skill_ticked("spot_hidden")
		game._session.mark_skill_ticked("psychology")
		game._session.mark_skill_ticked("occult")
		game._session.mark_skill_ticked("firearms")

		# 05: Dialogue + Pocket Watch HUD + Dual 2K Live2D puppets + QuickMenu (full non-compact mode!)
		var st := game._scene_view.get("_sprite_stage") as SpriteStage
		if st != null:
			st.clear_immediate()
			st.show_character("cast_wen_yu", "left", false)
			st.show_character("cast_gu_ye", "right", false)
			st.set_expression("cast_gu_ye", "tense")
			st.set_speaking_pulse(true, 0.72)
		_hide_choices_show_dialogue()
		await _wait(0.55)
		await _capture("05_dialogue_hud.png")

		# 10: Armory Ledger
		var shop_cfg: Dictionary = game._session.scene_shop({"title": "走私码头军械与潜航补给", "max_tier": "black_market"})
		UiArmoryShop.show(game, shop_cfg)
		await _wait(0.60)
		await _capture("10_armory_ledger.png")
		await _close_modal()

		# 11: Loadout Leather Case (Equipment Sockets)
		LoadoutPanel.show(game)
		await _wait(0.60)
		await _capture("11_loadout_sockets.png")
		await _close_modal()

		# 12: Forbidden Grimoire Spellbook
		UiSpellbook.show(game, "field")
		await _wait(0.60)
		await _capture("12_spellbook.png")
		await _close_modal()

		# 13: 4-Tab Case Notebook (Objectives)
		UiObjectiveDrawer.show(game)
		await _wait(0.60)
		await _capture("13_case_notebook.png")
		await _close_modal()

		# 18: Illustrated Character Sheet
		CharacterPanel.show(game, {}, game._session, Callable())
		await _wait(0.60)
		await _capture("18_character_sheet.png")
		await _close_modal()

		# 23: Pause Menu
		UiPauseMenu.show(game)
		await _wait(0.55)
		await _capture("23_pause_menu.png")
		await _close_modal()

		# 24: Save/Load Folio
		UiSaveLoadScreen.show(game, "both")
		await _wait(0.55)
		await _capture("24_save_load.png")
		await _close_modal()

		# 14: Interactive CaseMap with 2K hand-drawn parchment map (map_reef_oath.jpg) — real x/y coords!
		var sv: Control = game._scene_view
		var map_nodes := [
			{"id": "harbor_fog", "name": "迷雾渡口", "x": 0.24, "y": 0.42, "clues_found": 2, "clues_total": 3, "visited": true, "danger": 0, "desc": "外港渡口常年弥漫着咸腥雾气，栈桥木桩上附着异常银灰鳞粉。"},
			{"id": "boarding_house", "name": "潮声旅店", "x": 0.62, "y": 0.26, "clues_found": 1, "clues_total": 2, "visited": true, "danger": 1, "desc": "旅店二楼窗格正对着外港航道，阁楼藏有旧船长留下的潮汐日记。"},
			{"id": "cannery_dock", "name": "鱼肉罐头厂", "x": 0.80, "y": 0.48, "clues_found": 0, "clues_total": 3, "visited": false, "danger": 2, "desc": "夜间传来沉闷金属敲击声，废弃栈桥下隐约可见拖痕。"},
			{"id": "church_dagon", "name": "大衮密会堂", "x": 0.56, "y": 0.68, "clues_found": 0, "clues_total": 2, "visited": false, "danger": 3, "desc": "石砌钟楼终年不鸣，地窖深处涌出刺骨海水。"},
			{"id": "evac_dawn", "name": "灯塔撤离点", "x": 0.39, "y": 0.33, "is_evac": true, "evac_ready": true, "visited": false, "danger": 1, "desc": "黎明涨潮前最后一条可驶离黑礁镇的机动渔船停泊于此。"},
		]
		var evac_routes := [{"id": "dawn_boat", "label": "黎明渔船", "scene_id": "evac_dawn", "ready": true}]
		if sv.has_method("open_case_map"):
			sv.open_case_map()
		var cmap_ref := sv.get("_case_map") as Control
		if is_instance_valid(cmap_ref):
			cmap_ref.call("setup_map", "reef_oath", map_nodes, "boarding_house", evac_routes)
		await _wait(0.60)
		await _capture("14_case_map.png")
		if is_instance_valid(cmap_ref):
			cmap_ref.visible = false
		await _wait(0.20)

		# 15: UV EvidenceInspector revealing hidden Mythos annotation
		var doc := {
			"id": "reef_cipher_ledger",
			"title": "礁石教堂走私舱单（潮湿盐渍版）",
			"category": "机密档案",
			"seal_tag": "紫外密卷",
			"body": "民国十四年十一月十七日，夜半涨潮。\n渔船「白鳞号」靠泊罐头厂废弃栈桥，卸下松木板条箱七只。\n经办签名处被海水浸泡模糊，仅余淡淡鱼腥油墨味。\n\n船长附注：货单副页已转交灯塔守夜人，黎明前务必烧毁。",
			"hidden_note": "【紫外显影密文】\n血誓祭品：七名外乡水手。\n坐标：31°N 122°E 礁下石窟 · 子夜潮退开启。",
			"discovered_hidden": false,
		}
		if sv.has_method("open_evidence_inspector"):
			sv.open_evidence_inspector(doc)
		var ev_ins := sv.get("_evidence_inspector") as Control
		if is_instance_valid(ev_ins):
			ev_ins.call("open_evidence", doc)
			ev_ins.call("set_lens_mode", 2)
			ev_ins.call("set_spotlight_uv", Vector2(0.50, 0.68))
		await _wait(0.60)
		await _capture("15_evidence_uv.png")
		if is_instance_valid(ev_ins):
			ev_ins.visible = false
		await _wait(0.20)

		# 16: Interactive Scene HotspotLayer — placed on wharf/pilings/crates (never over heroines' faces!)
		var hs_layer: Control = sv.get("_hotspot_layer")
		if hs_layer != null:
			_hide_choices_show_dialogue()
			var sample_hs := [
				{"id": "hs_lantern", "label": "生锈信号灯", "x": 0.14, "y": 0.24, "desc": "玻璃罩内残留着未燃尽的鲸油与银色鳞粉。", "clue": "发现：异常鲸油灯灰"},
				{"id": "hs_ledger", "label": "潮湿船籍簿", "x": 0.84, "y": 0.25, "desc": "最后一页被撕去，边缘留有暗红色指印与铁锈。", "clue": "发现：撕毁的靠泊记录"},
				{"id": "hs_chain", "label": "断链锚钩", "x": 0.50, "y": 0.20, "desc": "生铁锁链并非被砍断，而是像被巨力生生扭曲拉直。", "clue": "发现：非人巨力痕迹", "tool_tag": "lantern"},
			]
			hs_layer.load_hotspots(sample_hs, ["hs_lantern"], ["lantern"])
			hs_layer._show_card(sample_hs[1], true)
		await _wait(0.55)
		await _capture("16_hotspot_layer.png")
		if hs_layer != null:
			hs_layer.clear_hotspots()
		await _wait(0.20)

		# 17: Interactive DeductionBoard with crimson silk thread connecting clues
		if sv.has_method("open_deduction_board"):
			sv.open_deduction_board()
		var db := sv.get("_deduction_board") as Control
		if is_instance_valid(db):
			var sample_clues := [
				"异常鲸油灯灰",
				"撕毁的靠泊记录",
				"非人巨力痕迹",
				"子夜钟声频率异常",
				"七名失踪水手名单",
			]
			var sample_deds := [
				{
					"id": "ded_smuggle",
					"clue_a": "异常鲸油灯灰",
					"clue_b": "撕毁的靠泊记录",
					"title": "密运血誓货物",
					"insight": "罐头厂栈桥并非普通走私，而是借夜潮转运祭品与秘术油料。",
					"reward_clue": "解锁：栈桥暗道坐标",
				},
				{
					"id": "ded_ritual",
					"clue_a": "非人巨力痕迹",
					"clue_b": "七名失踪水手名单",
					"title": "深潜者劫船",
					"insight": "铁链的扭曲与失踪船员印证了海底居民已登岸介入。",
					"reward_clue": "解锁：大衮信徒弱点",
				},
			]
			db.call("setup", sample_clues, sample_deds, ["ded_smuggle"])
			db.visible = true
		await _wait(0.60)
		await _capture("17_deduction_board.png")
		if is_instance_valid(db):
			db.visible = false
		await _wait(0.20)

		# 08: Combat Arena (new anime Deep One + Boss frame + UiProbArc + forged medallions)
		await _jump_scene("cannery_deep_one_ambush")
		var c_choices: Array = game._session.current().get("choices", [])
		for ci in c_choices.size():
			if c_choices[ci] is Dictionary and (c_choices[ci] as Dictionary).get("combat") is Dictionary:
				game._choose(ci, 0)
				break
		await _wait(0.85)
		var cd_comb: Control = game._scene_view.get("_cinema_director")
		if is_instance_valid(cd_comb) and cd_comb.has_method("skip_intertitle"):
			cd_comb.call("skip_intertitle")
		await _wait(0.30)
		await _capture("08_combat_arena.png")

		# 09: 3D PBR Dice Theatre (+ CoC 7e Push/Luck Fate Altar buttons!)
		var dp: Control = game._scene_view.get("_dice_panel")
		var act_ov: Control = game._scene_view.get("_action_overlay")
		var cv: Control = game._scene_view.get("_combat_view")
		if cv != null:
			cv.visible = false
		if act_ov != null:
			act_ov.visible = true
		if is_instance_valid(dp):
			var dice_sample := {
				"roll": 68,
				"threshold": 52,
				"target": 52,
				"success": false,
				"level": "fail",
				"bonus": 0,
				"penalty": 0,
				"rolls": [68],
			}
			dp.visible = true
			dp.call("show_roll", dice_sample, "侦查", true)
			dp.call("bind_pending_luck_push",
				{
					"can_spend_luck": true,
					"can_push": true,
					"luck_cost": 16,
					"push_risk": "若再度失败，雾中异响将引来潜伏的深潜者",
				},
				Callable(),
				Callable(),
				Callable()
			)
		await _wait(1.25)
		await _capture("09_dice_theatre.png")
		if is_instance_valid(dp):
			dp.visible = false
		await _wait(0.25)

	# Switch to black_goat_sanatorium for Choices + NPC Strip & Psych Eye-Slash Cut-In
	if await _start_case("res://cases/black_goat_sanatorium.json", 1):
		await _jump_scene("garage_pilot_crow")
		var st2 := game._scene_view.get("_sprite_stage") as SpriteStage
		if st2 != null:
			st2.clear_immediate()
			st2.show_character("npc_bg2_pilot", "center", false)
		await _wait(0.55)
		await _capture("06_choices_npc.png")

		# 07: Psych Eye-Slash Cut-In (minimalist black + crimson contradiction band)
		game._session.psychology_check("雷诺兹·克劳")
		if game._scene_view.has_method("_play_psych_cutin"):
			game._scene_view._play_psych_cutin("识破谎言！", "CONTRADICTION")
		await _wait(0.14)
		await _capture("07_psych_slash.png")
		await _wait(0.85)

		# 19: Ceremonial Post-Case 1d100 Skill Growth Reveal (gold wax stamps)
		game._session.mark_skill_ticked("spot_hidden")
		game._session.mark_skill_ticked("psychology")
		game._session.mark_skill_ticked("occult")
		game._session.mark_skill_ticked("firearms")
		game._session.mark_skill_ticked("listen")
		var growth_results: Array = game._session.run_skill_growth()
		# Guarantee at least 2 breakthroughs for showcase fidelity if RNG rolled low
		var had_win := false
		for gr: Variant in growth_results:
			if gr is Dictionary and bool((gr as Dictionary).get("improved", false)):
				had_win = true
		if not had_win and not growth_results.is_empty() and growth_results[0] is Dictionary:
			var g0 := growth_results[0] as Dictionary
			g0["improved"] = true
			g0["gain"] = 7
			g0["new_value"] = int(g0.get("old_value", g0.get("old_val", 40))) + 7
			g0["rolled"] = 84
		UiGrowthScreen.show(game, growth_results)
		await _wait(0.85)
		await _capture("19_growth_ceremony.png")
		await _close_modal()

	# 20 / 21 / 22: 4-Tab Museum Gallery (CGs w/ 3 unlocked flagship 2K CGs + 1 locked teaser, Bestiary, Jukebox)
	if game.get("_config") is ConfigFile:
		var cfg := game.get("_config") as ConfigFile
		cfg.set_value("gallery_cgs", "cg_v5_reef_ritual", true)
		cfg.set_value("gallery_cgs", "cg_v5_sanatorium_eclipse", true)
		cfg.set_value("gallery_cgs", "cg_v5_bell_crimson", true)
	UiGallery.show(game)
	await _wait(0.65)
	await _capture("20_gallery_cgs.png")

	await _click_tab("图鉴")
	await _capture("21_gallery_bestiary.png")

	await _click_tab("留声机")
	await _capture("22_gallery_jukebox.png")
	await _close_modal()

	print("AAA_UI_CAPTURE DONE count=%d failed=%s dir=%s" % [_count, str(_failed), SHOTS_DIR])
	if is_instance_valid(game):
		if game.has_method("shutdown_audio"):
			game.shutdown_audio()
		for _i in 6:
			await process_frame
		if game.get_parent() == root:
			root.remove_child(game)
		game.free()
		game = null
	await process_frame
	await process_frame
	quit(1 if _failed else 0)
