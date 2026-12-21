class_name UiSaveLoadScreen
extends RefCounted
## Tactile archival folio Save & Load screen with modal_folio_frame, tilted 3D wax seals,
## classified rubber stamp header, brass corner filigree, crafted empty slot watermarks,
## muted brass scrollbar, and SaveStore v1 compatibility.


const MAX_SLOT_COUNT := 4

static var _slot_cache: Dictionary = {}
static var _plate_sb_cache: Dictionary = {}
static var _thumb_frame_sb: Dictionary = {}
static var _scroll_sbs: Dictionary = {}


static func invalidate_cache(slot: int = -1) -> void:
	if slot < 0:
		_slot_cache.clear()
	else:
		_slot_cache.erase(slot)


static func clear_caches() -> void:
	_slot_cache.clear()
	_plate_sb_cache.clear()
	_thumb_frame_sb.clear()
	_scroll_sbs.clear()


static func show(ui: Object, mode: String = "both") -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var heading := "保存调查进度" if mode == "save" else ("读取调查进度" if mode == "load" else "调查存档")
	var subtitle := "自动存档随行动更新。手记可保存截图、章节进度与当前时刻。"
	var body: VBoxContainer = ui.call("_open_modal", heading, subtitle)
	if body == null:
		return

	var is_port: bool = bool(ui.get("_portrait"))
	var motion_ok := UiThemeBuilder.motion_enabled(ui)
	var vp_w := 720.0
	if ui is Control and (ui as Control).is_inside_tree():
		vp_w = (ui as Control).get_viewport_rect().size.x
	var narrow := is_port and vp_w > 0.0 and vp_w < 620.0

	_style_modal_folio(ui, body, narrow)
	body.add_theme_constant_override("separation", 10)

	# Archival ledger header strip with tilted classified rubber stamp
	var header_strip := HBoxContainer.new()
	header_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_strip.add_theme_constant_override("separation", 10)
	body.add_child(header_strip)

	var h_ic := UiAaaAssets.medallion("nav_save")
	if h_ic != null:
		var ic := TextureRect.new()
		ic.texture = h_ic
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(32.0, 32.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header_strip.add_child(ic)

	var ledger_lbl: Label = ui.call("_label", "档案手记槽位 · SaveStore v1", 18, UiThemeBuilder.BRASS, true)
	ledger_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ledger_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header_strip.add_child(ledger_lbl)

	var stamp_tex := UiAaaAssets.ornament("stamp_classified")
	if stamp_tex != null:
		var stamp := TextureRect.new()
		stamp.texture = stamp_tex
		stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stamp.custom_minimum_size = Vector2(126.0, 44.0)
		stamp.modulate = Color(1.0, 1.0, 1.0, 0.80)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header_strip.add_child(stamp)
		UiMotion.slam_stamp(stamp, 0.30, NAN, 1.65, motion_ok)

	var session_var: Variant = ui.get("_session")
	var story_id := ""
	if session_var is StorySession:
		story_id = str((session_var as StorySession).story.get("id", ""))
	var training_ids: Variant = ui.get("TRAINING_IDS")
	var is_training := training_ids is Array and (training_ids as Array).has(story_id)
	var can_write := str(ui.get("_view")) == "story" and not is_training

	var slot_list := VBoxContainer.new()
	slot_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_list.add_theme_constant_override("separation", 10)
	body.add_child(slot_list)

	for i in MAX_SLOT_COUNT:
		var slot_data := _read_slot_cached(session_var as StorySession, i)
		var detail: Dictionary = slot_data["detail"]
		var thumb: Texture2D = slot_data["thumb"]
		var slot_name := "自动存档" if i == 0 else "手记 %d" % i

		var card := _build_slot_card(ui, i, slot_name, detail, thumb, can_write, mode, is_port, narrow, motion_ok)
		slot_list.add_child(card)
		if i < 3:
			slot_list.add_child(UiAaaAssets.make_divider(12.0, Color(1.0, 1.0, 1.0, 0.52)))

	UiMotion.cascade_children(slot_list, 0.025, 0.18, 0.0, motion_ok, 4)

	var safe := UiAaaAssets.safe_insets(body, 28.0 if is_port else 12.0, 0.0)
	var foot_pad := Control.new()
	foot_pad.custom_minimum_size.y = maxf(16.0, float(safe.get("bottom", 24.0)))
	foot_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(foot_pad)


static func _build_slot_card(ui: Object, slot: int, slot_name: String, detail: Dictionary, thumb: Texture2D, can_write: bool, mode: String, is_port: bool, narrow: bool, motion_ok: bool) -> Control:
	var populated := not detail.is_empty()
	var shell := PanelContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Extra bottom/side padding so buttons sit well clear of brass clasps & corner filigree
	var pad := Vector4(24.0 if narrow else 30.0, 18.0, 24.0 if narrow else 30.0, 24.0)
	var tint := Color.WHITE if populated else Color(0.88, 0.84, 0.90, 0.88)
	shell.add_theme_stylebox_override("panel", _cached_plate_sb(populated, narrow, tint, pad))

	if populated:
		UiAaaAssets.attach_corner_filigree(shell, 22.0, 6.0, Color(1.0, 1.0, 1.0, 0.50))

	var card_root := VBoxContainer.new()
	card_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_root.add_theme_constant_override("separation", 8)
	shell.add_child(card_root)

	var outer_row := HBoxContainer.new()
	outer_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_row.add_theme_constant_override("separation", 14)
	card_root.add_child(outer_row)

	var thumb_w := 88.0 if narrow else 106.0
	var thumb_h := 108.0 if is_port else 92.0
	var thumb_frame := PanelContainer.new()
	thumb_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var thumb_border := UiThemeBuilder.BRASS if populated else UiThemeBuilder.BRASS_DIM
	thumb_frame.add_theme_stylebox_override("panel", _cached_thumb_frame_sb(populated, thumb_border))

	var thumb_box := Control.new()
	thumb_box.custom_minimum_size = Vector2(thumb_w, thumb_h)
	thumb_box.clip_contents = true
	thumb_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_frame.add_child(thumb_box)

	if thumb != null:
		var thumb_rect := TextureRect.new()
		thumb_rect.texture = thumb
		thumb_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		thumb_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_box.add_child(thumb_rect)
	elif populated and ui.has_method("_texture"):
		var fb_rect := TextureRect.new()
		fb_rect.texture = ui.call("_texture", "archive") as Texture2D
		fb_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fb_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		fb_rect.modulate = Color(0.76, 0.72, 0.78, 0.85)
		fb_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fb_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_box.add_child(fb_rect)
	else:
		# Crafted obsidian-vellum watermark placeholder instead of a dead black box
		var wm_bg := UiAaaAssets.ornament("grimoire_folio_bg")
		if wm_bg != null:
			var bg_tex := TextureRect.new()
			bg_tex.texture = wm_bg
			bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			bg_tex.modulate = Color(0.72, 0.66, 0.78, 0.36)
			bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			thumb_box.add_child(bg_tex)
		var wm_center := CenterContainer.new()
		wm_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wm_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_box.add_child(wm_center)
		var wm_col := VBoxContainer.new()
		wm_col.alignment = BoxContainer.ALIGNMENT_CENTER
		wm_col.add_theme_constant_override("separation", 6)
		wm_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wm_center.add_child(wm_col)
		var wm_ic := UiAaaAssets.medallion("nav_save")
		if wm_ic != null:
			var ic := TextureRect.new()
			ic.texture = wm_ic
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.custom_minimum_size = Vector2(36.0, 36.0)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			ic.modulate = Color(0.90, 0.84, 0.76, 0.45)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wm_col.add_child(ic)
		var wm_lbl := Label.new()
		wm_lbl.text = "空白手记"
		wm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wm_lbl.add_theme_color_override("font_color", Color("#9c938acc"))
		wm_lbl.add_theme_font_size_override("font_size", 18)
		wm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wm_col.add_child(wm_lbl)

	outer_row.add_child(thumb_frame)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	outer_row.add_child(col)

	var head_row := HBoxContainer.new()
	head_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_theme_constant_override("separation", 8)
	col.add_child(head_row)

	var title_lbl: Label = ui.call("_label", slot_name, 22 if is_port else 18, UiThemeBuilder.BRASS_BRIGHT if populated else UiThemeBuilder.PARCHMENT, true)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(title_lbl)

	var saved_at := str(detail.get("saved_at", ""))
	if not saved_at.is_empty():
		var time_lbl: Label = ui.call("_label", saved_at, 18 if is_port else 15, UiThemeBuilder.MUTED)
		head_row.add_child(time_lbl)

	if populated:
		var wax_name := "wax_seal_gold" if slot == 0 else "wax_seal_crimson"
		var wax_tex := UiAaaAssets.ornament(wax_name)
		if wax_tex != null:
			var wax := TextureRect.new()
			wax.texture = wax_tex
			wax.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			wax.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			wax.custom_minimum_size = Vector2(36.0 if narrow else 42.0, 36.0 if narrow else 42.0)
			wax.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			wax.pivot_offset = wax.custom_minimum_size * 0.5
			wax.rotation_degrees = -6.0 if slot % 2 == 0 else 5.0
			wax.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head_row.add_child(wax)

		var story_title := str(detail.get("story_title", ""))
		var inv_name := str(detail.get("investigator_name", ""))
		var scene_title := str(detail.get("scene_title", ""))
		var acts := int(detail.get("action_count", 0))
		var clock_txt := str(detail.get("clock", ""))
		var line1 := "%s · %s" % [story_title, inv_name]
		var line2 := "%s · 已行动 %d 次%s" % [scene_title, acts, (" · " + clock_txt) if not clock_txt.is_empty() else ""]
		var info_lbl: Label = ui.call("_wrap", "%s\n%s" % [line1, line2], UiThemeBuilder.PARCHMENT, 19 if is_port else 16)
		info_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(info_lbl)
	else:
		var empty_lbl: Label = ui.call("_wrap", "尚未写入 · 可留存当前卷宗进度与截图", UiThemeBuilder.MUTED, 19 if is_port else 16)
		empty_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(empty_lbl)

	var has_load := populated and mode != "save"
	var has_save := can_write and slot != 0 and mode != "load"
	if has_load or has_save:
		var btn_box := HFlowContainer.new()
		btn_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_box.add_theme_constant_override("h_separation", 10)
		btn_box.add_theme_constant_override("v_separation", 8)
		col.add_child(btn_box)

		if has_load:
			var load_btn := UiThemeBuilder.make_primary_btn("回到这个进度", "nav_cases") if mode == "load" else UiThemeBuilder.make_secondary_btn("回到这个进度", "nav_cases")
			load_btn.custom_minimum_size.y = 70.0 if is_port else 56.0
			load_btn.add_theme_font_size_override("font_size", 20 if is_port else 17)
			UiMotion.attach_press_juice(load_btn, 0.968, 1.0, false, motion_ok)
			load_btn.pressed.connect(_confirm_load.bind(ui, slot, mode))
			btn_box.add_child(load_btn)

		if has_save:
			var save_btn := UiThemeBuilder.make_primary_btn("在这里留一份手记", "nav_save") if mode == "save" else UiThemeBuilder.make_secondary_btn("在这里留一份手记", "nav_save")
			save_btn.custom_minimum_size.y = 70.0 if is_port else 56.0
			save_btn.add_theme_font_size_override("font_size", 19 if is_port else 17)
			UiMotion.attach_press_juice(save_btn, 0.968, 1.0, false, motion_ok)
			save_btn.pressed.connect(_write_note.bind(ui, slot, populated, mode))
			btn_box.add_child(save_btn)

	return shell


static func _confirm_load(ui: Object, slot: int, mode: String) -> void:
	if slot == 0 or (not SaveStore.exists() and str(ui.get("_view")) == "home"):
		ui.call("_load_slot", slot)
		return
	var body: VBoxContainer = ui.call("_open_modal", "从手记继续？", "恢复后，后续行动将写入自动存档。", false, "", true)
	if body == null:
		return
	var is_port: bool = ui.get("_portrait") == true
	_style_modal_folio(ui, body, is_port)
	var btn_h := 84.0 if is_port else 56.0
	var yes_btn := UiThemeBuilder.make_primary_btn("恢复调查", "nav_cases")
	yes_btn.custom_minimum_size.y = btn_h
	yes_btn.pressed.connect(ui.call.bind("_load_slot", slot))
	body.add_child(yes_btn)
	var back_btn := UiThemeBuilder.make_secondary_btn("返回存档", "back")
	back_btn.custom_minimum_size.y = btn_h
	back_btn.pressed.connect(show.bind(ui, mode))
	body.add_child(back_btn)


static func _write_note(ui: Object, slot: int, confirm: bool, mode: String) -> void:
	if confirm:
		var body: VBoxContainer = ui.call("_open_modal", "覆盖手记 %d？" % slot, "这会用当前位置与画面截图替换此手记。", false, "", true)
		if body == null:
			return
		var is_port: bool = ui.get("_portrait") == true
		_style_modal_folio(ui, body, is_port)
		var btn_h := 84.0 if is_port else 56.0
		var yes_btn := UiThemeBuilder.make_primary_btn("写入手记", "nav_save")
		yes_btn.custom_minimum_size.y = btn_h
		yes_btn.pressed.connect(_write_note.bind(ui, slot, false, mode))
		body.add_child(yes_btn)
		var no_btn := UiThemeBuilder.make_secondary_btn("保留原手记", "back")
		no_btn.custom_minimum_size.y = btn_h
		no_btn.pressed.connect(show.bind(ui, mode))
		body.add_child(no_btn)
		return

	var session: StorySession = ui.get("_session")
	if session == null:
		return
	if SaveStore.write_slot(session.story, session.serialize(), slot) == OK:
		var thumb: Image = null
		if ui.has_method("_capture_save_thumbnail"):
			thumb = ui.call("_capture_save_thumbnail") as Image
		var scene := session.current()
		SaveStore.write_slot_extras(slot, thumb, {
			"chapter": str(scene.get("chapter", "")),
			"clock": session.clock_text() if session.clock_enabled() else "",
			"hp": session.hp,
			"sanity": session.sanity,
		})
		var audio: Variant = ui.get("_audio")
		if audio is Object and (audio as Object).has_method("sfx"):
			(audio as Object).call("sfx", "save_ok")
		var fx: Variant = ui.get("_fx")
		if fx is Object and (fx as Object).has_method("toast"):
			(fx as Object).call("toast", "手记 %d 已保存" % slot, "good")
		invalidate_cache(slot)
		show(ui, mode)
	else:
		var err_body: VBoxContainer = ui.call("_open_modal", "手记写入失败", "请检查可用存储空间。")
		if err_body != null:
			_style_modal_folio(ui, err_body, ui.get("_portrait") == true)
			var ret_btn := UiThemeBuilder.make_secondary_btn("返回存档", "back")
			ret_btn.custom_minimum_size.y = 84.0 if ui.get("_portrait") == true else 56.0
			ret_btn.pressed.connect(show.bind(ui, mode))
			err_body.add_child(ret_btn)


static func _style_modal_folio(ui: Object, body: Control, narrow: bool) -> void:
	var modal: Variant = ui.get("_modal")
	if not (modal is Node):
		return
	var cur: Node = body
	var shell: PanelContainer = null
	while cur != null and cur != modal:
		if cur is PanelContainer:
			shell = cur as PanelContainer
		elif cur is ScrollContainer:
			_style_brass_scrollbar(cur as ScrollContainer)
		cur = cur.get_parent()
	if shell != null:
		var pad := Vector4(24.0, 22.0, 24.0, 22.0) if narrow else Vector4(36.0, 28.0, 36.0, 28.0)
		UiAaaAssets.attach_folio_frame(shell, false, false, pad)


static func _read_slot_cached(session: StorySession, slot: int) -> Dictionary:
	var save_path := SaveStore.SLOT if slot == 0 else "user://investigation.slot%d.save" % slot
	var meta_path := "user://save_meta_slot%d.json" % slot
	var thumb_path := "user://save_thumb_slot%d.png" % slot
	var abs_save := ProjectSettings.globalize_path(save_path)
	var save_sig := _file_sig(save_path)
	var meta_sig := _file_sig(meta_path)
	var thumb_sig := _file_sig(thumb_path)
	var session_sig := ""
	if slot == 0 and session != null:
		var ch: Variant = session.get("choices")
		var act_n := (ch as Array).size() if ch is Array else 0
		session_sig = "%s|%s|%d" % [str(session.story.get("id", "")), str(session.scene_id), act_n]
	var sig := "%s|%s|%s|%s|%s" % [abs_save, save_sig, meta_sig, thumb_sig, session_sig]

	if _slot_cache.has(slot):
		var cached: Dictionary = _slot_cache[slot]
		if str(cached.get("sig", "")) == sig:
			return cached

	var detail := SaveStore.read_slot_detail(slot)
	var thumb := _load_mipmapped_thumb(slot, thumb_path)
	var entry := {"sig": sig, "detail": detail, "thumb": thumb}
	_slot_cache[slot] = entry
	return entry


static func _file_sig(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "0:0"
	var mtime := FileAccess.get_modified_time(path)
	var f := FileAccess.open(path, FileAccess.READ)
	var flen := f.get_length() if f != null else 0
	if f != null:
		f.close()
	return "%d:%d" % [mtime, flen]


static func _load_mipmapped_thumb(slot: int, thumb_path: String) -> Texture2D:
	if not FileAccess.file_exists(thumb_path):
		return null
	var bytes := FileAccess.get_file_as_bytes(thumb_path)
	if bytes.is_empty():
		return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK or img.is_empty():
		return SaveStore.read_thumbnail(slot)
	if not UiMotion.is_headless() and not img.is_compressed() and img.get_width() >= 16 and img.get_height() >= 16:
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _cached_plate_sb(populated: bool, narrow: bool, tint: Color, pad: Vector4) -> StyleBoxTexture:
	var key := "%d_%d" % [1 if populated else 0, 1 if narrow else 0]
	if _plate_sb_cache.has(key):
		return _plate_sb_cache[key] as StyleBoxTexture
	var sb := UiAaaAssets.plate_stylebox("choice_tarot_plate", tint, pad)
	_plate_sb_cache[key] = sb
	return sb


static func _cached_thumb_frame_sb(populated: bool, border: Color) -> StyleBoxFlat:
	if _thumb_frame_sb.has(populated):
		return _thumb_frame_sb[populated] as StyleBoxFlat
	var sb := UiThemeBuilder.flat_box(Color("#12101a"), border, 1, 5, 2, 2)
	_thumb_frame_sb[populated] = sb
	return sb


static func _style_brass_scrollbar(scroll: ScrollContainer) -> void:
	var vb := scroll.get_v_scroll_bar()
	if vb == null:
		return
	if _scroll_sbs.is_empty():
		_scroll_sbs["scroll"] = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 2, 0, 0)
		_scroll_sbs["grabber"] = UiThemeBuilder.flat_box(Color("#c8a56666"), Color.TRANSPARENT, 0, 2, 0, 0)
		_scroll_sbs["grabber_highlight"] = UiThemeBuilder.flat_box(Color("#e2c68c99"), Color.TRANSPARENT, 0, 2, 0, 0)
		_scroll_sbs["grabber_pressed"] = UiThemeBuilder.flat_box(Color("#c8a566cc"), Color.TRANSPARENT, 0, 2, 0, 0)
	vb.custom_minimum_size.x = 4.0
	vb.add_theme_stylebox_override("scroll", _scroll_sbs["scroll"])
	vb.add_theme_stylebox_override("grabber", _scroll_sbs["grabber"])
	vb.add_theme_stylebox_override("grabber_highlight", _scroll_sbs["grabber_highlight"])
	vb.add_theme_stylebox_override("grabber_pressed", _scroll_sbs["grabber_pressed"])
