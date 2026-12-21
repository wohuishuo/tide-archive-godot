extends RefCounted

const Followup = preload("res://scripts/followup_case.gd")

const CASES := [
	{"path":"res://cases/night_ferry.json", "art":"ferry_pier", "title":"无人到站", "place":"雾夜渡口", "tag":"雾夜悬疑", "pitch":"三名证人报出三个时间。潮水抵达前，你能把谁带回岸上？"},
	{"path":"res://cases/glass_negative.json", "art":"glass_shop", "title":"底片里的第四人", "place":"即将歇业的照相馆", "tag":"民国照相", "pitch":"全家福明明只有三个人。有人要最后一张照片，也有人要那块玻璃消失。"},
	{"path":"res://cases/quiet_ward.json", "art":"ward_lobby", "title":"病区熄灯以后", "place":"江北疗养所", "tag":"医院怪谈", "pitch":"车队签收了七号床。司机记得那个座位上的东西，是一只绑牢的皮箱。"},
	{"path":"res://cases/zero_echo.json", "art":"echo_arrival", "title":"零点回声", "place":"鹭脊水库", "tag":"暴雨电台", "pitch":"暴雨封路。电台的求救声，比当事人早了十二秒。"},
	{"path":"res://cases/last_signal.json", "art":"lighthouse", "title":"末班潮讯", "place":"海岸旧站", "tag":"海雾灯塔", "pitch":"最后一班渡船已经解缆，守灯人周雁却没有来换班。"},
	{"path":"res://cases/thirteenth_bell.json", "art":"bell_square", "title":"第十三声钟", "place":"雾钟镇", "tag":"古镇奇谈", "pitch":"钟楼多敲了一下，镇上就少了一个孩子。"},
	{"path":"res://cases/bulltown_revolver.json", "art":"bt_town_board", "title":"爱与左轮诗篇·公牛镇", "place":"公牛镇 · 一九二六年深秋", "tag":"西部怪谈", "pitch":"警局门口贴着无人敢揭的天价悬赏。两辆崭新无泥的黑车与汤姆逊枪声，把你引向矿山深处的献祭排练。"},
	{"path":"res://cases/beneath_ground.json", "art":"bg_blizzard_trail", "title":"地面之下", "place":"北境黑松林 · 一九九八年寒冬", "tag":"暴雪秘井", "pitch":"暴雪夜的孤立猎人木屋，女探员腰斩爬出四米深井。下潜三十米，在白霜冷库与枯骨王座间追索百年交易。"},
	{"path":"res://cases/reef_oath.json", "art":"rf_harbor_fog", "title":"暗礁之下·深潜者之誓", "place":"雾礁港 · 一九二八年深秋", "tag":"深海克苏鲁", "pitch":"退潮后的魔鬼礁露出非人浮雕与古老黄金誓约。在深潜者与修格斯封锁海港前，查明真相并杀出重围。"},
	{"path":"res://cases/black_goat_sanatorium.json", "art":"bg2_mountain_gate", "title":"黑山羊之院·黄衣残卷", "place":"黑松崖孤山疗养院 · 暴风雨夜", "tag":"暴雪疗养院", "pitch":"狂风切断山道，疯癫学者紧攥的黄衣残卷引来角隅猎犬与黑木母胎。找到生路，或直面群星。"},
]

const FOLDER_W := 680.0
const FOLDER_H := 360.0
const FOLDER_ASPECT := FOLDER_W / FOLDER_H
const CLIP_RECT := Rect2i(546, 0, 50, 108)

static var _case_ending_cache: Dictionary = {}
static var _clip_overlay_tex: Texture2D = null
static var _clip_extract_tried := false
static var _hero_scrim_ramp: GradientTexture2D = null
static var _card_states_sel: Dictionary = {}
static var _card_states_unsel: Dictionary = {}
static var _card_focus_sb: StyleBoxFlat = null
static var _thumb_sb_sel: StyleBoxFlat = null
static var _thumb_sb_unsel: StyleBoxFlat = null
static var _file_chip_sb: StyleBoxFlat = null
static var _photo_mat_sb: StyleBoxFlat = null
static var _ribbon_sb: StyleBoxTexture = null
static var _accent_note_sbs: Dictionary = {}
static var _plaque_sb_cache: Dictionary = {}
static var _danger_btn_states: Dictionary = {}
static var _ribbon_disc_sbs: Dictionary = {}


static func clear_caches() -> void:
	_case_ending_cache.clear()
	_clip_overlay_tex = null
	_clip_extract_tried = false
	_hero_scrim_ramp = null
	_card_states_sel.clear()
	_card_states_unsel.clear()
	_card_focus_sb = null
	_thumb_sb_sel = null
	_thumb_sb_unsel = null
	_file_chip_sb = null
	_photo_mat_sb = null
	_ribbon_sb = null
	_accent_note_sbs.clear()
	_plaque_sb_cache.clear()
	_danger_btn_states.clear()
	_ribbon_disc_sbs.clear()


static func _get_hero_scrim_ramp() -> GradientTexture2D:
	if _hero_scrim_ramp != null:
		return _hero_scrim_ramp
	var hero_grad := Gradient.new()
	hero_grad.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	hero_grad.colors = PackedColorArray([
		Color(0.051, 0.047, 0.071, 0.06),
		Color(0.051, 0.047, 0.071, 0.10),
		Color(0.051, 0.047, 0.071, 0.68),
		Color(0.051, 0.047, 0.071, 0.92),
	])
	var ramp := GradientTexture2D.new()
	ramp.gradient = hero_grad
	ramp.width = 4
	ramp.height = 128
	ramp.fill_to = Vector2(0.0, 1.0)
	_hero_scrim_ramp = ramp
	return _hero_scrim_ramp


static func _get_card_states(is_sel: bool) -> Dictionary:
	var pad := Vector4(16.0, 10.0, 16.0, 10.0)
	if is_sel:
		if _card_states_sel.is_empty():
			var base_tint := Color(1.36, 1.13, 0.82, 1.0)
			var st := UiAaaAssets.plate_button_states("title_sub_plaque", pad)
			for sk: String in ["normal", "hover", "pressed", "disabled"]:
				var s := st[sk] as StyleBoxTexture
				s.modulate_color = s.modulate_color * base_tint
			_card_states_sel = st
		return _card_states_sel
	if _card_states_unsel.is_empty():
		var base_tint := Color(0.75, 0.73, 0.82, 0.94)
		var st := UiAaaAssets.plate_button_states("title_sub_plaque", pad)
		for sk: String in ["normal", "hover", "pressed", "disabled"]:
			var s := st[sk] as StyleBoxTexture
			s.modulate_color = s.modulate_color * base_tint
		_card_states_unsel = st
	return _card_states_unsel


static func _get_card_focus_sb() -> StyleBoxFlat:
	if _card_focus_sb == null:
		_card_focus_sb = UiThemeBuilder.flat_box(Color.TRANSPARENT, UiThemeBuilder.BRASS_BRIGHT, 1, 6, 16, 10)
	return _card_focus_sb


static func _get_thumb_sb(is_sel: bool) -> StyleBoxFlat:
	if is_sel:
		if _thumb_sb_sel == null:
			_thumb_sb_sel = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, UiThemeBuilder.BRASS_BRIGHT, 2, 2, 2, 2)
		return _thumb_sb_sel
	if _thumb_sb_unsel == null:
		_thumb_sb_unsel = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, Color("#6e593588"), 1, 2, 2, 2)
	return _thumb_sb_unsel


static func _get_file_chip_sb() -> StyleBoxFlat:
	if _file_chip_sb == null:
		var sb := UiThemeBuilder.flat_box(Color(0.051, 0.047, 0.071, 0.72), Color("#c8a56699"), 1, 2, 10, 3)
		sb.border_width_left = 3
		sb.border_color = UiThemeBuilder.CRIMSON_BRIGHT
		_file_chip_sb = sb
	return _file_chip_sb


static func _get_photo_mat_sb() -> StyleBoxFlat:
	if _photo_mat_sb == null:
		_photo_mat_sb = UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_BASE, Color("#c8a56655"), 1, 2, 0, 0)
	return _photo_mat_sb


static func _get_ribbon_sb() -> StyleBoxTexture:
	if _ribbon_sb == null:
		_ribbon_sb = UiAaaAssets.plate_stylebox("tab_ribbon_active", Color.WHITE, Vector4(20.0, 6.0, 20.0, 10.0))
	return _ribbon_sb


static func _get_plaque_sb(key: String, tint: Color, pad: Vector4) -> StyleBoxTexture:
	var cache_key := "%s|%s|%s" % [key, tint.to_html(true), str(pad)]
	if not _plaque_sb_cache.has(cache_key):
		_plaque_sb_cache[cache_key] = UiAaaAssets.plate_stylebox(key, tint, pad)
	return _plaque_sb_cache[cache_key] as StyleBoxTexture


static func _get_accent_note_sb(bg_col: Color) -> StyleBoxFlat:
	var key := bg_col.to_html(true)
	if not _accent_note_sbs.has(key):
		_accent_note_sbs[key] = UiThemeBuilder.flat_box(bg_col, Color.TRANSPARENT, 0, 2, 0, 0)
	return _accent_note_sbs[key] as StyleBoxFlat


static func _get_danger_btn_states() -> Dictionary:
	if _danger_btn_states.is_empty():
		_danger_btn_states = UiAaaAssets.plate_button_states("combat_attack_plate", Vector4(28.0, 12.0, 28.0, 12.0))
	return _danger_btn_states


static func _get_ribbon_disc_sb(radius: int) -> StyleBoxFlat:
	if not _ribbon_disc_sbs.has(radius):
		_ribbon_disc_sbs[radius] = UiThemeBuilder.flat_box(Color(0.068, 0.058, 0.088, 0.96), UiThemeBuilder.BRASS_BRIGHT, 2, radius, 2, 2)
	return _ribbon_disc_sbs[radius] as StyleBoxFlat


class _DeckState extends Node:
	var ui
	var ui_id := 0
	var subtitle_lbl: Label
	var hero_cover: TextureRect
	var hero_file_lbl: Label
	var hero_title_lbl: Label
	var hero_meta_lbl: Label
	var hero_seal: TextureRect
	var hero_stamp: TextureRect
	var synopsis_lbl: Label
	var accept_btn: Button
	var accept_cb: Callable = Callable()
	var card_refs: Array[Dictionary] = []
	var selected_idx := -1
	var is_port := true
	var narrow := false
	var motion_on := true
	var hero_tween: Tween = null
	var card_states_sel: Dictionary = {}
	var card_states_unsel: Dictionary = {}
	var thumb_sb_sel: StyleBoxFlat = null
	var thumb_sb_unsel: StyleBoxFlat = null

	func _exit_tree() -> void:
		if hero_tween != null and hero_tween.is_valid():
			hero_tween.kill()
		hero_tween = null
		if is_instance_valid(hero_seal):
			UiMotion.kill_motion(hero_seal)
		if is_instance_valid(hero_stamp):
			UiMotion.kill_motion(hero_stamp)
		for cref: Dictionary in card_refs:
			var b: Variant = cref.get("btn")
			if b is Node and is_instance_valid(b):
				UiMotion.kill_motion(b as Node)
		card_refs.clear()
		ui = null

	func apply_card_visual(idx: int, is_sel: bool) -> void:
		if idx < 0 or idx >= card_refs.size():
			return
		var cref: Dictionary = card_refs[idx]
		var btn: Button = cref.get("btn")
		if btn == null or not is_instance_valid(btn):
			return
		var prog: Vector2i = cref.get("prog", Vector2i.ZERO)
		var cleared := bool(cref.get("cleared", false))
		var st: Dictionary = card_states_sel if is_sel else card_states_unsel
		btn.add_theme_stylebox_override("normal", st["normal"])
		btn.add_theme_stylebox_override("hover", st["hover"])
		btn.add_theme_stylebox_override("pressed", st["pressed"])
		btn.add_theme_stylebox_override("disabled", st["disabled"])
		var rail: Control = cref.get("active_rail")
		if is_instance_valid(rail):
			rail.visible = is_sel
		var ribbon: Control = cref.get("ribbon")
		if is_instance_valid(ribbon):
			ribbon.visible = is_sel
		var foil: Control = btn.get_node_or_null("_FoilOverlay") as Control
		if is_sel:
			if foil == null:
				UiAaaAssets.apply_foil(btn, {"plate_key": "title_sub_plaque", "idle_breath": 0.22, "foil_strength": 0.48})
			else:
				foil.visible = true
		elif foil != null:
			UiMotion.kill_motion(btn)
			btn.scale = Vector2.ONE
			btn.modulate = Color.WHITE
			foil.visible = false
		var thumb_frame: PanelContainer = cref.get("thumb_frame")
		if is_instance_valid(thumb_frame):
			thumb_frame.add_theme_stylebox_override("panel", thumb_sb_sel if is_sel else thumb_sb_unsel)
		var thumb: TextureRect = cref.get("thumb")
		if is_instance_valid(thumb):
			thumb.modulate = Color(1.06, 1.04, 1.0, 1.0) if is_sel else Color(0.84, 0.84, 0.90, 0.96)
		var num_lbl: Label = cref.get("num_lbl")
		if is_instance_valid(num_lbl):
			num_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if is_sel else UiThemeBuilder.BRASS)
		var tag_lbl: Label = cref.get("tag_lbl")
		if is_instance_valid(tag_lbl):
			tag_lbl.visible = (not is_sel or not narrow)
			tag_lbl.add_theme_color_override("font_color", UiThemeBuilder.ABYSS_TEAL if is_sel else Color("#5aa58e"))
		var prog_lbl: Label = cref.get("prog_lbl")
		if is_instance_valid(prog_lbl):
			prog_lbl.visible = (prog.y > 0 and not is_sel)
		var sel_prog_lbl: Label = cref.get("sel_prog_lbl")
		if is_instance_valid(sel_prog_lbl):
			sel_prog_lbl.visible = (prog.y > 0 and is_sel)
		var title_lbl: Label = cref.get("title_lbl")
		if is_instance_valid(title_lbl):
			title_lbl.add_theme_color_override("font_color", Color("#fff5e2") if is_sel else UiThemeBuilder.PARCHMENT.darkened(0.08))
		var place_lbl: Label = cref.get("place_lbl")
		if is_instance_valid(place_lbl):
			place_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT.darkened(0.16) if is_sel else UiThemeBuilder.MUTED)
		var mini_seal: TextureRect = cref.get("mini_seal")
		if is_instance_valid(mini_seal):
			mini_seal.visible = cleared or (is_sel and prog.x > 0)

	func select_index(new_idx: int) -> void:
		var safe_idx := clampi(new_idx, 0, CASES.size() - 1)
		if safe_idx == selected_idx:
			return
		var prev_idx := selected_idx
		selected_idx = safe_idx
		if prev_idx >= 0:
			apply_card_visual(prev_idx, false)
		apply_card_visual(safe_idx, true)

		var entry: Dictionary = CASES[safe_idx]
		var target_ui = ui
		if target_ui == null and ui_id != 0:
			target_ui = instance_from_id(ui_id)
		var hero_prog: Vector2i = card_refs[safe_idx].get("prog", Vector2i.ZERO) if safe_idx < card_refs.size() else Vector2i.ZERO
		var all_cleared := hero_prog.y > 0 and hero_prog.x >= hero_prog.y

		if is_instance_valid(subtitle_lbl):
			subtitle_lbl.text = str(entry.place)
		if is_instance_valid(hero_file_lbl):
			hero_file_lbl.text = "FILE %02d" % (safe_idx + 1)
		if is_instance_valid(hero_title_lbl):
			hero_title_lbl.text = str(entry.title)
		if is_instance_valid(hero_meta_lbl):
			var meta_line := str(entry.get("tag", "怪谈"))
			if hero_prog.y > 0:
				meta_line += "  ·  结局 %d/%d" % [hero_prog.x, hero_prog.y]
			hero_meta_lbl.text = meta_line
			hero_meta_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if hero_prog.x > 0 else UiThemeBuilder.MUTED)
		if is_instance_valid(synopsis_lbl):
			synopsis_lbl.text = str(entry.pitch)
		if is_instance_valid(hero_cover) and target_ui != null:
			var next_tex: Texture2D = target_ui._texture(entry.art)
			if hero_cover.texture != next_tex:
				hero_cover.texture = next_tex
				if motion_on and DisplayServer.get_name() != "headless":
					if hero_tween != null and hero_tween.is_valid():
						hero_tween.kill()
					hero_cover.modulate.a = 0.35
					hero_tween = create_tween()
					hero_tween.tween_property(hero_cover, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if is_instance_valid(hero_seal):
			var seal_tex := UiAaaAssets.ornament("wax_seal_gold" if all_cleared else "wax_seal_crimson")
			if seal_tex != null:
				hero_seal.texture = seal_tex
			if motion_on and DisplayServer.get_name() != "headless":
				UiMotion.slam_stamp(hero_seal, 0.26, -6.0, 1.48, true)
		if is_instance_valid(hero_stamp) and motion_on and DisplayServer.get_name() != "headless":
			UiMotion.slam_stamp(hero_stamp, 0.24, NAN, 1.38, true)
		if is_instance_valid(accept_btn) and target_ui != null:
			if accept_cb.is_valid() and accept_btn.pressed.is_connected(accept_cb):
				accept_btn.pressed.disconnect(accept_cb)
			accept_cb = target_ui._open_case.bind(entry.path)
			accept_btn.pressed.connect(accept_cb)
		UiThemeBuilder.play_ui_sfx(target_ui, "ui_click")


class _PhotoCornerMounts extends Control:
	var corner_len := 18.0
	var inset := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 24.0 or h < 24.0:
			return
		var l := corner_len
		var i := inset
		var fill := Color(0.068, 0.060, 0.082, 0.96)
		var rim := Color(0.784, 0.647, 0.400, 0.85)
		var rivet := Color(0.886, 0.776, 0.549, 0.96)
		var rivet_sh := Color(0.14, 0.10, 0.06, 0.85)

		# 4 die-cut dark-leather corner photo-mount pockets with antique-brass edges & rivets.
		var corners := [
			[Vector2(i, i), Vector2(i + l, i), Vector2(i, i + l), Vector2(i + l * 0.30, i + l * 0.30)],
			[Vector2(w - i, i), Vector2(w - i - l, i), Vector2(w - i, i + l), Vector2(w - i - l * 0.30, i + l * 0.30)],
			[Vector2(i, h - i), Vector2(i + l, h - i), Vector2(i, h - i - l), Vector2(i + l * 0.30, h - i - l * 0.30)],
			[Vector2(w - i, h - i), Vector2(w - i - l, h - i), Vector2(w - i, h - i - l), Vector2(w - i - l * 0.30, h - i - l * 0.30)],
		]
		for c: Array in corners:
			var pts := PackedVector2Array([c[0], c[1], c[2]])
			draw_colored_polygon(pts, fill)
			draw_line(c[1], c[2], rim, 1.3, true)
			var rv: Vector2 = c[3]
			draw_circle(rv + Vector2(0.8, 0.9), 2.5, rivet_sh)
			draw_circle(rv, 2.2, rivet)


static func _ending_progress(ui, item: Dictionary) -> Vector2i:
	var meta := _case_endings_meta(item)
	if meta.is_empty():
		return Vector2i(0, 0)
	var section := "endings/" + str(meta["id"])
	var ending_ids: Array = meta["ending_ids"]
	var done := 0
	for eid: String in ending_ids:
		if ui != null and ui._config != null and ui._config.has_section_key(section, eid):
			done += 1
	return Vector2i(done, ending_ids.size())


static func _total_ending_stats(ui) -> Vector2i:
	var done := 0
	var total := 0
	for item: Dictionary in CASES:
		var p := _ending_progress(ui, item)
		done += p.x
		total += p.y
	return Vector2i(done, total)


static func _viewport_width(ui, is_port: bool) -> float:
	if ui != null and is_instance_valid(ui):
		var vr := (ui as Control).get_viewport_rect().size
		if vr.x > 1.0:
			return vr.x
	return 720.0 if is_port else 1366.0


static func _motion_on(ui) -> bool:
	return UiThemeBuilder.motion_enabled(ui)


static func _get_paperclip_overlay() -> Texture2D:
	if _clip_extract_tried:
		return _clip_overlay_tex
	_clip_extract_tried = true
	var base_tex := UiAaaAssets.ornament("case_folder_cover")
	if base_tex == null:
		return null
	var img := base_tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		if img.decompress() != OK:
			return null
	img.convert(Image.FORMAT_RGBA8)
	var max_x := mini(CLIP_RECT.end.x, img.get_width())
	var max_y := mini(CLIP_RECT.end.y, img.get_height())
	var cw := max_x - CLIP_RECT.position.x
	var ch := max_y - CLIP_RECT.position.y
	if cw <= 0 or ch <= 0:
		return null
	var out := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	for y in ch:
		for x in cw:
			var px := img.get_pixel(CLIP_RECT.position.x + x, CLIP_RECT.position.y + y)
			if px.a <= 0.05:
				out.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			# Outside the cardstock edge (top loop protruding above folder), preserve full wire + shadow.
			if CLIP_RECT.position.y + y < 27:
				out.set_pixel(x, y, px)
				continue
			# Over the dark cardstock interior, isolate the warm 3D brass paperclip pixels cleanly.
			var luma := px.r * 0.299 + px.g * 0.587 + px.b * 0.114
			var warmth := px.r - px.b
			var score := maxf(smoothstep(0.19, 0.31, luma), smoothstep(0.11, 0.22, warmth))
			var a := px.a * score
			out.set_pixel(x, y, Color(px.r, px.g, px.b, a))
	_clip_overlay_tex = ImageTexture.create_from_image(out)
	return _clip_overlay_tex


static func _polish_modal_chrome(ui, body: VBoxContainer, is_port: bool, add_motes: bool = true, has_sticky_footer: bool = false) -> Dictionary:
	var res := {"shell": null, "stack": null, "scroll": null, "insets": {"left": 24.0, "top": 0.0, "right": 24.0, "bottom": 40.0}}
	if body == null or not is_instance_valid(body):
		return res
	var scroll := body.get_parent()
	if not (scroll is ScrollContainer):
		return res
	var stack := scroll.get_parent()
	if not (stack is VBoxContainer):
		return res
	var inner_margin := stack.get_parent()
	var shell := inner_margin.get_parent() if inner_margin != null else null
	if shell == null:
		return res

	var vp_w := _viewport_width(ui, is_port)
	var narrow := is_port and vp_w < 640.0
	var side_min := 22.0 if narrow else (28.0 if is_port else 20.0)
	var bot_min := 40.0 if is_port else 20.0
	var insets := UiThemeBuilder.safe_insets(shell as Control, bot_min, side_min)
	res["shell"] = shell
	res["stack"] = stack
	res["scroll"] = scroll
	res["insets"] = insets

	if inner_margin is MarginContainer:
		var m := inner_margin as MarginContainer
		var top_pad := maxf(float(insets["top"]), 24.0 if is_port else 16.0)
		m.add_theme_constant_override("margin_left", int(roundf(float(insets["left"]))))
		m.add_theme_constant_override("margin_right", int(roundf(float(insets["right"]))))
		m.add_theme_constant_override("margin_top", int(roundf(top_pad)))
		m.add_theme_constant_override("margin_bottom", int(roundf(float(insets["bottom"]))))

	var s_ctrl := scroll as ScrollContainer
	s_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s_ctrl.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if has_sticky_footer:
		# Let SIZE_EXPAND_FILL govern exact height above sticky footer so shell.clip_contents never cuts it off.
		# Reserve the 4px scrollbar lane permanently so nothing reflows horizontally during selection/scroll.
		s_ctrl.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
		s_ctrl.custom_minimum_size.y = 220.0

	(stack as VBoxContainer).add_theme_constant_override("separation", 8 if narrow else 10)
	body.add_theme_constant_override("separation", 0)

	# Keep the atmospheric moonlit study window visible with a cohesive tonal #0d0c12 scrim (never pure #000).
	var dim_idx := -1
	for i in shell.get_child_count():
		var ch := shell.get_child(i)
		if ch is ColorRect:
			(ch as ColorRect).color = Color(0.051, 0.047, 0.071, 0.56)
			dim_idx = i
			break

	if add_motes and shell is Control:
		var motes := UiMotion.attach_ambient_motes(shell as Control, "dust", 18, _motion_on(ui))
		if motes != null and dim_idx >= 0 and dim_idx + 1 < shell.get_child_count():
			shell.move_child(motes, dim_idx + 1)

	# Refine modal headline typography & touch clearance without renaming close button ("关闭   ×").
	if stack.get_child_count() > 0 and stack.get_child(0) is HBoxContainer:
		var headline := stack.get_child(0) as HBoxContainer
		if headline.get_child_count() > 0 and headline.get_child(0) is Label:
			var t_lbl := headline.get_child(0) as Label
			t_lbl.add_theme_font_size_override("font_size", 28 if (is_port and not narrow) else (25 if narrow else 24))
			t_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
			t_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.07, 0.85))
			t_lbl.add_theme_constant_override("shadow_offset_y", 2)
		if headline.get_child_count() > 1 and headline.get_child(1) is Button:
			var close_btn := headline.get_child(1) as Button
			close_btn.custom_minimum_size.y = 64.0 if is_port else 44.0
			UiThemeBuilder.attach_press_juice(close_btn, 0.955, 1.02, false, _motion_on(ui))
	if stack.get_child_count() > 1 and stack.get_child(1) is Label:
		var sub_lbl := stack.get_child(1) as Label
		sub_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
		sub_lbl.add_theme_font_size_override("font_size", 20 if is_port else 17)
		sub_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.07, 0.90))
		sub_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if stack.get_child_count() > 2 and stack.get_child(2) is TextureRect:
		var hdr_div := stack.get_child(2) as TextureRect
		hdr_div.custom_minimum_size.y = 28.0 if is_port else 22.0
		hdr_div.modulate = Color(1.26, 1.18, 1.02, 1.0)

	return res


static func _wrap_scroll_content(body: VBoxContainer, is_port: bool, narrow: bool) -> VBoxContainer:
	# Pads scroll children inside the scrollbar gutter so 9-slice drop shadows (expand_margin=8) never clip.
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 10 if is_port else 8)
	pad.add_theme_constant_override("margin_right", 16 if is_port else 12)
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 12)
	body.add_child(pad)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12 if narrow else 16)
	pad.add_child(col)
	return col


static func _make_accent_note(ui, text: String, accent_col: Color, text_col: Color, font_sz: int, bg_col: Color = Color(0.082, 0.075, 0.114, 0.78)) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _get_accent_note_sb(bg_col))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var bar := ColorRect.new()
	bar.custom_minimum_size.x = 3.0
	bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bar.color = accent_col
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pad)
	var lbl: Label = ui._wrap(text, text_col, font_sz)
	lbl.add_theme_constant_override("line_spacing", 6)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(lbl)
	return panel


static func _make_case_hero_folder(ui, entry: Dictionary, safe_idx: int, hero_prog: Vector2i, is_port: bool, narrow: bool, motion_on: bool, est_width: float, refs: Dictionary = {}) -> Control:
	# Explicit Control height matching 680:360 aspect (AspectRatioContainer collapses min_y inside VBoxContainer!).
	var frame := Control.new()
	frame.name = "HeroCaseFolder"
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size.y = clampf(roundf(est_width / FOLDER_ASPECT), 200.0, 380.0)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var frame_id := frame.get_instance_id()
	frame.resized.connect(func() -> void:
		var obj: Object = instance_from_id(frame_id)
		if obj is Control:
			var c := obj as Control
			if c.size.x > 60.0:
				var want_h := clampf(roundf(c.size.x / FOLDER_ASPECT), 200.0, 380.0)
				if absf(c.custom_minimum_size.y - want_h) > 2.0:
					c.custom_minimum_size.y = want_h
	)

	# 1. Bespoke 4x-SS dark-manila/obsidian cardstock folder frame w/ crimson spine stitching & paperclip.
	var folder_bg := TextureRect.new()
	folder_bg.texture = UiAaaAssets.ornament("case_folder_cover")
	folder_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	folder_bg.stretch_mode = TextureRect.STRETCH_SCALE
	folder_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	folder_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(folder_bg)

	# 2. Glossy 2K cover photograph tucked neatly inside the folder's brass inner rule.
	var photo_mat := Panel.new()
	photo_mat.name = "HeroPhotoMat"
	photo_mat.anchor_left = 0.068
	photo_mat.anchor_top = 0.148
	photo_mat.anchor_right = 0.945
	photo_mat.anchor_bottom = 0.902
	photo_mat.offset_left = 0
	photo_mat.offset_top = 0
	photo_mat.offset_right = 0
	photo_mat.offset_bottom = 0
	photo_mat.clip_contents = true
	photo_mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo_mat.add_theme_stylebox_override("panel", _get_photo_mat_sb())
	frame.add_child(photo_mat)

	var cover := TextureRect.new()
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.texture = ui._texture(entry.art)
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo_mat.add_child(cover)
	refs["hero_cover"] = cover

	# Bottom-only tonal sumi-ink vignette so upper 50%+ of 2K artwork stays vivid & unclouded.
	var hero_scrim := TextureRect.new()
	hero_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_scrim.texture = _get_hero_scrim_ramp()
	hero_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo_mat.add_child(hero_scrim)

	# 4 die-cut dark-leather corner photo-mount pockets holding the photograph physically inside the folder.
	var mounts := _PhotoCornerMounts.new()
	mounts.corner_len = 22.0 if (is_port and not narrow) else 17.0
	photo_mat.add_child(mounts)

	# Subtle top-left file index engraving on the photograph corner (no boxy pill clutter).
	var top_tag_margin := MarginContainer.new()
	top_tag_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	top_tag_margin.add_theme_constant_override("margin_left", 22 if not narrow else 16)
	top_tag_margin.add_theme_constant_override("margin_top", 14 if not narrow else 10)
	top_tag_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo_mat.add_child(top_tag_margin)

	var file_chip := PanelContainer.new()
	file_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	file_chip.add_theme_stylebox_override("panel", _get_file_chip_sb())
	var file_lbl: Label = ui._label("FILE %02d" % (safe_idx + 1), 18 if is_port else 14, UiThemeBuilder.BRASS_BRIGHT, true)
	file_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	file_chip.add_child(file_lbl)
	top_tag_margin.add_child(file_chip)
	refs["hero_file_lbl"] = file_lbl

	# Bottom-left hero title & inline muted metadata (clear right room for the 3D wax seal!).
	var title_margin := MarginContainer.new()
	title_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	title_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	title_margin.add_theme_constant_override("margin_left", 24 if not narrow else 16)
	title_margin.add_theme_constant_override("margin_right", 104 if not narrow else 82)
	title_margin.add_theme_constant_override("margin_bottom", 18 if not narrow else 12)
	title_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo_mat.add_child(title_margin)

	var hero_col := VBoxContainer.new()
	hero_col.add_theme_constant_override("separation", 4)
	hero_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_margin.add_child(hero_col)

	var hero_title: Label = ui._label(str(entry.title), 30 if (is_port and not narrow) else (24 if narrow else 24), UiThemeBuilder.PARCHMENT, true)
	hero_title.clip_text = true
	hero_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hero_title.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.07, 0.92))
	hero_title.add_theme_constant_override("shadow_offset_y", 2)
	hero_title.add_theme_color_override("font_outline_color", Color(0.051, 0.047, 0.071, 0.85))
	hero_title.add_theme_constant_override("outline_size", 1)
	hero_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_col.add_child(hero_title)
	refs["hero_title_lbl"] = hero_title

	var meta_line := str(entry.get("tag", "怪谈"))
	if hero_prog.y > 0:
		meta_line += "  ·  结局 %d/%d" % [hero_prog.x, hero_prog.y]
	var meta_lbl: Label = ui._label(meta_line, 18 if is_port else 14, UiThemeBuilder.BRASS_BRIGHT if hero_prog.x > 0 else UiThemeBuilder.MUTED)
	meta_lbl.clip_text = true
	meta_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meta_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.07, 0.88))
	meta_lbl.add_theme_constant_override("shadow_offset_y", 1)
	meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_col.add_child(meta_lbl)
	refs["hero_meta_lbl"] = meta_lbl

	# 3. 3D antique-brass trombone paperclip overlay lifted above the top-right edge of the photograph!
	var clip_tex := _get_paperclip_overlay()
	if clip_tex != null:
		var clip_rect := TextureRect.new()
		clip_rect.name = "_FolderPaperclip"
		clip_rect.texture = clip_tex
		clip_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		clip_rect.stretch_mode = TextureRect.STRETCH_SCALE
		clip_rect.anchor_left = float(CLIP_RECT.position.x) / FOLDER_W
		clip_rect.anchor_top = float(CLIP_RECT.position.y) / FOLDER_H
		clip_rect.anchor_right = float(CLIP_RECT.end.x) / FOLDER_W
		clip_rect.anchor_bottom = float(CLIP_RECT.end.y) / FOLDER_H
		clip_rect.offset_left = 0
		clip_rect.offset_top = 0
		clip_rect.offset_right = 0
		clip_rect.offset_bottom = 0
		clip_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(clip_rect)

	# 4. Weathered crimson rubber stamp overlay ("机密卷宗 · ARCHIVE") — authored -4° tilt, clear of clip.
	var stamp_tex := UiAaaAssets.ornament("stamp_classified")
	if stamp_tex != null:
		var stamp := TextureRect.new()
		stamp.name = "_ClassifiedStamp"
		stamp.texture = stamp_tex
		stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stamp.anchor_left = 0.50
		stamp.anchor_top = 0.09
		stamp.anchor_right = 0.80
		stamp.anchor_bottom = 0.30
		stamp.offset_left = 0
		stamp.offset_top = 0
		stamp.offset_right = 0
		stamp.offset_bottom = 0
		stamp.modulate = Color(1.14, 0.94, 0.94, 0.96)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(stamp)
		refs["hero_stamp"] = stamp
		UiMotion.slam_stamp(stamp, 0.32, NAN, 1.72, motion_on)

	# 5. Tilted 3D melted wax seal (gold once all endings unlocked, crimson otherwise!).
	var all_cleared := hero_prog.y > 0 and hero_prog.x >= hero_prog.y
	var seal_tex := UiAaaAssets.ornament("wax_seal_gold" if all_cleared else "wax_seal_crimson")
	if seal_tex != null:
		var seal := TextureRect.new()
		seal.name = "_CaseWaxSeal"
		seal.texture = seal_tex
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var seal_px := 96.0 if (is_port and not narrow) else (76.0 if narrow else 72.0)
		seal.custom_minimum_size = Vector2(seal_px, seal_px)
		seal.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		seal.offset_left = -seal_px - 10.0
		seal.offset_top = -seal_px - 2.0
		seal.offset_right = -10.0
		seal.offset_bottom = -2.0
		seal.pivot_offset = Vector2(seal_px * 0.5, seal_px * 0.5)
		seal.rotation_degrees = -6.0
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(seal)
		refs["hero_seal"] = seal
		UiMotion.slam_stamp(seal, 0.38, -6.0, 1.95, motion_on)

	return frame


static func _enhance_ribbon_medallion(btn: Button, icon_name: String, label_text: String, font_sz: int, med_px: int, text_col: Color) -> void:
	# Wraps forged 3D medallion in an obsidian-enamel antique-brass bezel so it pops boldly off crimson lacquer.
	btn.text = label_text
	btn.icon = null
	for cname: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		btn.add_theme_color_override(cname, Color.TRANSPARENT)
	btn.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	btn.add_theme_constant_override("outline_size", 0)
	for child: Node in btn.get_children():
		if child.name == "_CenteredIconLabel":
			btn.remove_child(child)
			child.queue_free()
	var center := CenterContainer.new()
	center.name = "_CenteredIconLabel"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)
	var ring_px := float(med_px + 8)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(ring_px, ring_px)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _get_ribbon_disc_sb(int(roundf(ring_px * 0.5))))
	var ic := TextureRect.new()
	ic.texture = UiAaaAssets.medallion(icon_name)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(med_px, med_px)
	ic.modulate = Color(1.16, 1.12, 1.06, 1.0)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(ic)
	row.add_child(badge)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_color_override("font_color", text_col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.07, 0.92))
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.07, 0.65))
	lbl.add_theme_constant_override("outline_size", 1)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)


static func _make_case_index_card(ui, item: Dictionary, idx: int, is_sel: bool, prog: Vector2i, is_port: bool, narrow: bool, motion_on: bool, out_ref: Dictionary = {}) -> Button:
	# Entire dossier index card is ONE tactile Button (zero overlapping sibling controls, huge 48dp+ touch target).
	# Preserves item.title as btn.text so release_ui.gd selectors find & tap it cleanly.
	var card_h := 132.0 if (is_port and not narrow) else (122.0 if narrow else 98.0)
	var btn := Button.new()
	btn.name = "CaseCard_%02d" % (idx + 1)
	btn.text = str(item.title)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = card_h
	btn.clip_contents = false
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(select_case.bind(ui, idx))

	# Transparent font colors so our custom layered dossier card renders cleanly while keeping accessibility text.
	for cname: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		btn.add_theme_color_override(cname, Color.TRANSPARENT)

	var states := _get_card_states(is_sel)
	btn.add_theme_stylebox_override("normal", states["normal"])
	btn.add_theme_stylebox_override("hover", states["hover"])
	btn.add_theme_stylebox_override("pressed", states["pressed"])
	btn.add_theme_stylebox_override("disabled", states["disabled"])
	btn.add_theme_stylebox_override("focus", _get_card_focus_sb())

	if is_sel:
		UiAaaAssets.apply_foil(btn, {"plate_key": "title_sub_plaque", "idle_breath": 0.22, "foil_strength": 0.48})

	# Sleek crimson-lacquer & antique-gold active indicator bar tucked inside the left edge (toggled in-place).
	var active_rail := ColorRect.new()
	active_rail.name = "_ActiveRail"
	active_rail.color = UiThemeBuilder.CRIMSON_BRIGHT
	active_rail.anchor_left = 0.0
	active_rail.anchor_top = 0.16
	active_rail.anchor_right = 0.0
	active_rail.anchor_bottom = 0.84
	active_rail.offset_left = 10.0
	active_rail.offset_right = 14.0
	active_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	active_rail.visible = is_sel
	btn.add_child(active_rail)

	# Inner content layout padded strictly inside the gold silk stitching of title_sub_plaque.png.
	var content_margin := MarginContainer.new()
	content_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content_margin.add_theme_constant_override("margin_left", 28 if not narrow else 24)
	content_margin.add_theme_constant_override("margin_right", 26 if not narrow else 20)
	content_margin.add_theme_constant_override("margin_top", 16 if not narrow else 14)
	content_margin.add_theme_constant_override("margin_bottom", 22 if not narrow else 18)
	content_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(content_margin)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16 if not narrow else 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_margin.add_child(row)

	# Recessed antique-brass photo thumbnail frame.
	var thumb_frame := PanelContainer.new()
	thumb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thumb_frame.add_theme_stylebox_override("panel", _get_thumb_sb(is_sel))
	var thumb := TextureRect.new()
	thumb.texture = ui._texture(item.art)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb.custom_minimum_size = Vector2(120, 84) if (is_port and not narrow) else (Vector2(100, 72) if narrow else Vector2(96, 62))
	thumb.modulate = Color(1.06, 1.04, 1.0, 1.0) if is_sel else Color(0.84, 0.84, 0.90, 0.96)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_frame.add_child(thumb)
	row.add_child(thumb_frame)

	# Textual dossier column.
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 4)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)

	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 8)
	meta_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(meta_row)

	var num_lbl: Label = ui._label("FILE %02d" % (idx + 1), 18 if is_port else 13, UiThemeBuilder.BRASS_BRIGHT if is_sel else UiThemeBuilder.BRASS, true)
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_row.add_child(num_lbl)

	var tag_lbl: Label = ui._label("· " + str(item.get("tag", "怪谈")), 18 if is_port else 13, UiThemeBuilder.ABYSS_TEAL if is_sel else Color("#5aa58e"))
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_lbl.visible = (not is_sel or not narrow)
	meta_row.add_child(tag_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_row.add_child(spacer)

	var prog_lbl: Label = null
	if prog.y > 0:
		prog_lbl = ui._label("%d/%d 结局" % [prog.x, prog.y], 18 if is_port else 13, UiThemeBuilder.BRASS_BRIGHT if prog.x > 0 else UiThemeBuilder.MUTED)
		prog_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prog_lbl.visible = not is_sel
		meta_row.add_child(prog_lbl)

	var title_lbl: Label = ui._label(str(item.title), 24 if (is_port and not narrow) else (21 if narrow else 18), Color("#fff5e2") if is_sel else UiThemeBuilder.PARCHMENT.darkened(0.08), true)
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.07, 0.90))
	title_lbl.add_theme_constant_override("shadow_offset_y", 1)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(title_lbl)

	var place_row := HBoxContainer.new()
	place_row.add_theme_constant_override("separation", 8)
	place_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(place_row)

	var place_lbl: Label = ui._label(str(item.place), 18 if is_port else 13, UiThemeBuilder.PARCHMENT.darkened(0.16) if is_sel else UiThemeBuilder.MUTED)
	place_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	place_lbl.clip_text = true
	place_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	place_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place_row.add_child(place_lbl)

	# Keep ending count visible on the selected card too (consistent card rhythm, clear of bookmark tab!).
	var sel_prog_lbl: Label = null
	if prog.y > 0:
		sel_prog_lbl = ui._label("%d/%d 结局" % [prog.x, prog.y], 18 if is_port else 13, UiThemeBuilder.BRASS_BRIGHT if prog.x > 0 else Color("#c4b8a6"))
		sel_prog_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sel_prog_lbl.visible = is_sel
		place_row.add_child(sel_prog_lbl)

	# Trailing miniature wax seal on cleared / active cards (pushed down clear of lifted bookmark tab).
	var cleared := prog.y > 0 and prog.x >= prog.y
	var mini_seal: TextureRect = null
	if prog.x > 0 or cleared:
		mini_seal = TextureRect.new()
		mini_seal.texture = UiAaaAssets.ornament("wax_seal_gold" if cleared else "wax_seal_crimson")
		mini_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mini_seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ms_px := 36.0 if is_port else 30.0
		mini_seal.custom_minimum_size = Vector2(ms_px, ms_px)
		mini_seal.size_flags_vertical = Control.SIZE_SHRINK_END
		mini_seal.pivot_offset = Vector2(ms_px * 0.5, ms_px * 0.5)
		mini_seal.rotation_degrees = -6.0
		mini_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mini_seal.visible = cleared or (is_sel and prog.x > 0)
		row.add_child(mini_seal)

	# Hanging crimson-velvet index bookmark ribbon (`tab_ribbon_active.png`) lifted cleanly above top rail!
	var ribbon := PanelContainer.new()
	ribbon.name = "_ActiveBookmarkTab"
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_theme_stylebox_override("panel", _get_ribbon_sb())
	var rib_lbl: Label = ui._label("当前卷宗", 18 if is_port else 13, Color("#fff5e2"), true)
	rib_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.07, 0.90))
	rib_lbl.add_theme_constant_override("shadow_offset_y", 1)
	rib_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(rib_lbl)
	ribbon.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ribbon.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ribbon.offset_right = -24.0
	ribbon.offset_left = -24.0
	ribbon.offset_top = -6.0
	ribbon.offset_bottom = -6.0
	ribbon.visible = is_sel
	btn.add_child(ribbon)

	# Tactile feedback comes from cached StyleBoxTexture normal/hover/pressed tints (0.0px drag shift in scroll list).

	out_ref["btn"] = btn
	out_ref["active_rail"] = active_rail
	out_ref["ribbon"] = ribbon
	out_ref["thumb_frame"] = thumb_frame
	out_ref["thumb"] = thumb
	out_ref["num_lbl"] = num_lbl
	out_ref["tag_lbl"] = tag_lbl
	out_ref["prog_lbl"] = prog_lbl
	out_ref["sel_prog_lbl"] = sel_prog_lbl
	out_ref["title_lbl"] = title_lbl
	out_ref["place_lbl"] = place_lbl
	out_ref["mini_seal"] = mini_seal
	out_ref["prog"] = prog
	out_ref["cleared"] = cleared
	return btn


static func select_case(ui, index: int = 0) -> void:
	var safe_idx := clampi(index, 0, CASES.size() - 1)
	# Fast path: update the already-open CaseDesk modal in-place (zero flash, zero scroll reset, zero 10-card rebuild!)
	if ui != null:
		var existing_modal: Variant = ui.get("_modal")
		if existing_modal is Node and is_instance_valid(existing_modal):
			var existing_state := (existing_modal as Node).find_child("_CaseDeskState", true, false)
			if existing_state is _DeckState and is_instance_valid(existing_state):
				(existing_state as _DeckState).select_index(safe_idx)
				return

	var entry: Dictionary = CASES[safe_idx]
	var is_port: bool = ui._portrait == true
	var vp_w := _viewport_width(ui, is_port)
	var narrow := is_port and vp_w < 640.0
	var motion_on := _motion_on(ui)
	var hero_prog := _ending_progress(ui, entry)
	var total_stats := _total_ending_stats(ui)

	var raw_body: VBoxContainer = ui._open_modal("调查委托档案（%d 宗）" % CASES.size(), str(entry.place), is_port, "res://art/ui_pause_bg.jpg")
	var chrome := _polish_modal_chrome(ui, raw_body, is_port, true, true)
	var body := _wrap_scroll_content(raw_body, is_port, narrow)
	var insets: Dictionary = chrome.get("insets", {"left": 28.0, "right": 28.0})
	var est_folder_w := maxf(300.0, vp_w - float(insets["left"]) - float(insets["right"]) - (34.0 if is_port else 28.0))

	var state := _DeckState.new()
	state.name = "_CaseDeskState"
	state.ui = ui
	state.ui_id = ui.get_instance_id() if ui != null else 0
	state.selected_idx = safe_idx
	state.is_port = is_port
	state.narrow = narrow
	state.motion_on = motion_on
	state.card_states_sel = _get_card_states(true)
	state.card_states_unsel = _get_card_states(false)
	state.thumb_sb_sel = _get_thumb_sb(true)
	state.thumb_sb_unsel = _get_thumb_sb(false)
	raw_body.add_child(state)
	var stack_ref: Variant = chrome.get("stack")
	if stack_ref is VBoxContainer and (stack_ref as VBoxContainer).get_child_count() > 1 and (stack_ref as VBoxContainer).get_child(1) is Label:
		state.subtitle_lbl = (stack_ref as VBoxContainer).get_child(1) as Label

	# 1. Centerpiece Archival Dossier Folder Hero Showcase (2K cover + paperclip + stamp + 3D wax seal)
	var hero_refs: Dictionary = {}
	body.add_child(_make_case_hero_folder(ui, entry, safe_idx, hero_prog, is_port, narrow, motion_on, est_folder_w, hero_refs))
	state.hero_cover = hero_refs.get("hero_cover")
	state.hero_file_lbl = hero_refs.get("hero_file_lbl")
	state.hero_title_lbl = hero_refs.get("hero_title_lbl")
	state.hero_meta_lbl = hero_refs.get("hero_meta_lbl")
	state.hero_seal = hero_refs.get("hero_seal")
	state.hero_stamp = hero_refs.get("hero_stamp")

	# 2. Concise editorial synopsis strip with crimson-lacquer left bar (zero 4-sided boxy border)
	var syn_panel := _make_accent_note(
		ui,
		str(entry.pitch),
		UiThemeBuilder.CRIMSON_BRIGHT,
		UiThemeBuilder.PARCHMENT,
		21 if (is_port and not narrow) else (19 if narrow else 17)
	)
	var syn_lbls := syn_panel.find_children("*", "Label", true, false)
	if not syn_lbls.is_empty():
		state.synopsis_lbl = syn_lbls[0] as Label
	body.add_child(syn_panel)

	# 3. Forged antique-brass divider
	body.add_child(UiAaaAssets.make_divider(24.0))

	# 4. Dossier Index Deck header + stacked tactile file cards w/ tab_ribbon_active & cascade entrance
	var deck_head := HBoxContainer.new()
	deck_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(deck_head)

	var idx_title: Label = ui._label("卷宗索引", 22 if is_port else 17, UiThemeBuilder.BRASS_BRIGHT, true)
	idx_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deck_head.add_child(idx_title)

	var head_sp := Control.new()
	head_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deck_head.add_child(head_sp)

	var stat_text := "已解 %d/%d 结局" % [total_stats.x, total_stats.y] if total_stats.y > 0 else "共 %d 宗档案" % CASES.size()
	var stat_lbl: Label = ui._label(stat_text, 18 if is_port else 14, UiThemeBuilder.MUTED)
	stat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deck_head.add_child(stat_lbl)

	var index_deck := VBoxContainer.new()
	index_deck.name = "DossierIndexDeck"
	index_deck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index_deck.add_theme_constant_override("separation", 18 if (is_port and not narrow) else 16)
	body.add_child(index_deck)

	for i in CASES.size():
		var item: Dictionary = CASES[i]
		var prog := _ending_progress(ui, item)
		var cref: Dictionary = {}
		index_deck.add_child(_make_case_index_card(ui, item, i, i == safe_idx, prog, is_port, narrow, motion_on, cref))
		state.card_refs.append(cref)

	UiMotion.cascade_children(index_deck, 0.032, 0.22, 14.0, motion_on, 8)

	# 5. Secondary archive cabinet & gallery link at foot of scrollable index deck
	body.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 1.0, 1.0, 0.72)))
	var cab := UiThemeBuilder.make_secondary_btn("查看结案柜与鉴赏", "nav_gallery")
	cab.custom_minimum_size.y = 80.0 if (is_port and not narrow) else (72.0 if narrow else 48.0)
	cab.pressed.connect(endings.bind(ui))
	body.add_child(cab)

	var tail_pad := Control.new()
	tail_pad.custom_minimum_size.y = 16.0
	tail_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(tail_pad)

	# 6. Sticky Bottom Embark CTA pinned in the one-hand thumb arc above Android bottom safe inset!
	var accept := UiThemeBuilder.make_primary_btn("接下委托 · 开启卷宗", "", true)
	accept.custom_minimum_size.y = 92.0 if (is_port and not narrow) else (84.0 if narrow else 58.0)
	_enhance_ribbon_medallion(accept, "nav_cases", "接下委托 · 开启卷宗", 21 if narrow else (26 if is_port else 20), 28 if narrow else (36 if is_port else 28), Color("#fff5e2"))
	state.accept_btn = accept
	state.accept_cb = ui._open_case.bind(entry.path)
	accept.pressed.connect(state.accept_cb)

	var stack_node: Variant = chrome.get("stack")
	if stack_node is VBoxContainer:
		var stack := stack_node as VBoxContainer
		var footer_pad := MarginContainer.new()
		footer_pad.name = "StickyEmbarkFooter"
		footer_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer_pad.add_theme_constant_override("margin_left", 14 if is_port else 10)
		footer_pad.add_theme_constant_override("margin_right", 14 if is_port else 10)
		footer_pad.add_theme_constant_override("margin_top", 2)
		footer_pad.add_theme_constant_override("margin_bottom", 8)
		var footer := VBoxContainer.new()
		footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer.add_theme_constant_override("separation", 8)
		footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		footer.add_child(UiAaaAssets.make_divider(16.0, Color(1.0, 1.0, 1.0, 0.78)))
		footer.add_child(accept)
		footer_pad.add_child(footer)
		stack.add_child(footer_pad)
	else:
		body.add_child(accept)


static func show_slots(ui) -> void:
	UiSaveLoadScreen.show(ui, "both")


static func record_ending(ui) -> void:
	var session: StorySession = ui._session
	var scene := session.current()
	if str(scene.get("ending", "")).is_empty() or bool(scene.get("synthetic", false)) or session.scene_id in ["__fallen", "__lost"]:
		return
	if str(session.story.id).begins_with("followup_") and session.story.get("title") == "潮线复查会":
		if not ui._config.has_section_key("followup_endings",session.scene_id):
			ui._config.set_value("followup_endings",session.scene_id,str(scene.ending))
			ui._settings_pending(true)
		return
	if not bool(session.story.get("bundled_case", false)):
		return
	for item: Dictionary in CASES:
		if item.path.get_file().get_basename() == session.story.id:
			var section: String = "endings/" + session.story.id
			if not ui._config.has_section_key(section, session.scene_id):
				ui._config.set_value(section, session.scene_id, {
					"title": scene.ending, "scene":scene.title, "name":session.investigator.name,
					"steps":session.history.size(), "clues":session.clues.size()
				})
				ui._settings_pending(true)
			return


static func _case_endings_meta(item: Dictionary) -> Dictionary:
	var path := str(item.get("path", ""))
	if _case_ending_cache.has(path):
		return _case_ending_cache[path]
	var parsed := StoryImport.from_path(path)
	if not parsed.ok:
		return {}
	var story: Dictionary = parsed.story
	var ending_ids: Array[String] = []
	for scene: Dictionary in story.get("scenes", []):
		if not str(scene.get("ending", "")).is_empty() and not bool(scene.get("synthetic", false)):
			ending_ids.append(str(scene.id))
	var meta := {"id": str(story.id), "title": str(story.title), "ending_ids": ending_ids}
	_case_ending_cache[path] = meta
	return meta


static func endings(ui) -> void:
	var is_port: bool = ui._portrait == true
	var vp_w := _viewport_width(ui, is_port)
	var narrow := is_port and vp_w < 640.0
	var motion_on := _motion_on(ui)
	var raw_body: VBoxContainer = ui._open_modal("结案柜", "每种结局收录首次抵达时的调查员和线索数。", is_port, "res://art/ui_pause_bg.jpg")
	_polish_modal_chrome(ui, raw_body, is_port, false)
	var body := _wrap_scroll_content(raw_body, is_port, narrow)

	var btn_h := 88.0 if is_port else 48.0
	var reports := earned_reports(ui)
	if reports.size() >= 2:
		var h_btn := UiThemeBuilder.make_primary_btn("召集潮线复查会", "nav_cases")
		h_btn.custom_minimum_size.y = btn_h
		h_btn.pressed.connect(hearing.bind(ui, reports))
		body.add_child(h_btn)
	else:
		body.add_child(_make_accent_note(
			ui,
			"完成两份不同的核心调查委托后，可带自己的结案记录参加跨案复查会。当前 %d / 2。" % reports.size(),
			UiThemeBuilder.BRASS,
			UiThemeBuilder.PARCHMENT,
			20 if is_port else 17
		))

	var gal_btn := UiThemeBuilder.make_secondary_btn("打开 CG 与剧照鉴赏", "nav_gallery")
	gal_btn.custom_minimum_size.y = 80.0 if is_port else 48.0
	gal_btn.pressed.connect(UiGallery.show.bind(ui))
	body.add_child(gal_btn)

	body.add_child(UiAaaAssets.make_divider(20.0))

	if ui._config.has_section("followup_endings"):
		for id: String in ui._config.get_section_keys("followup_endings"):
			var f_card := PanelContainer.new()
			f_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			f_card.add_theme_stylebox_override("panel", _get_plaque_sb("tab_ribbon_active", Color.WHITE, Vector4(22.0, 12.0, 22.0, 16.0)))
			f_card.add_child(ui._wrap("复查会 · " + str(ui._config.get_value("followup_endings", id)), UiThemeBuilder.PARCHMENT, 21 if is_port else 17))
			body.add_child(f_card)

	var deck := VBoxContainer.new()
	deck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck.add_theme_constant_override("separation", 14)
	body.add_child(deck)

	for item: Dictionary in CASES:
		var meta := _case_endings_meta(item)
		if meta.is_empty():
			continue
		var section: String = "endings/" + str(meta["id"])
		var archive: Array = []
		var ending_ids: Array = meta["ending_ids"]
		var total := ending_ids.size()
		for eid: String in ending_ids:
			if ui._config.has_section_key(section, eid):
				archive.append(ui._config.get_value(section, eid))

		var done := archive.size()
		var all_done := total > 0 and done >= total
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c_tint := Color(1.12, 1.03, 0.88, 1.0) if all_done else Color(0.92, 0.90, 0.96, 0.95)
		card.add_theme_stylebox_override("panel", _get_plaque_sb("title_sub_plaque", c_tint, Vector4(26.0, 18.0, 26.0, 22.0)))
		deck.add_child(card)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 8)
		card.add_child(col)

		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 10)
		col.add_child(head)

		# Exact 3-space delimiter "%s   %d / %d" preserved for release_ui.gd checks!
		var c_title: Label = ui._label("%s   %d / %d" % [str(meta["title"]), done, total], 22 if is_port else 18, UiThemeBuilder.BRASS_BRIGHT if done > 0 else UiThemeBuilder.PARCHMENT, true)
		c_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(c_title)

		if done > 0:
			var seal := TextureRect.new()
			seal.texture = UiAaaAssets.ornament("wax_seal_gold" if all_done else "wax_seal_crimson")
			seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			seal.custom_minimum_size = Vector2(36.0, 36.0)
			seal.pivot_offset = Vector2(18.0, 18.0)
			seal.rotation_degrees = -6.0
			seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.add_child(seal)

		for report: Dictionary in archive:
			col.add_child(ui._wrap("%s · %s\n%s，行动 %d 次，取得 %d 条线索" % [report.title, report.scene, report.name, report.steps, report.clues], UiThemeBuilder.PARCHMENT, 19 if is_port else 16))
		if archive.is_empty():
			col.add_child(ui._wrap("尚无结案记录", UiThemeBuilder.MUTED, 19 if is_port else 15))

	UiMotion.cascade_children(deck, 0.04, 0.24, 14.0, motion_on, 10)


static func earned_reports(ui) -> Dictionary:
	var cases := {}
	for item: Dictionary in CASES:
		var id: String = item.path.get_file().get_basename()
		if not Followup.CASE_IDS.has(id):
			continue
		var section := "endings/" + id
		if not ui._config.has_section(section):
			continue
		var reports := []
		for ending_id: String in ui._config.get_section_keys(section):
			var saved: Variant = ui._config.get_value(section,ending_id)
			if saved is Dictionary and saved.has_all(["title","name"]):
				reports.append({"case_id":id, "case_title":item.title, "ending_id":ending_id, "ending_title":saved.title, "investigator":saved.name})
		if not reports.is_empty():
			cases[id] = reports
	return cases


static func hearing(ui, reports: Dictionary) -> void:
	var is_port: bool = ui._portrait == true
	var vp_w := _viewport_width(ui, is_port)
	var narrow := is_port and vp_w < 640.0
	var raw_body: VBoxContainer = ui._open_modal("潮线复查会", "每份委托可以提交一份你亲自取得的结案。至少带两份不同委托。", is_port, "res://art/ui_pause_bg.jpg")
	_polish_modal_chrome(ui, raw_body, is_port, false)
	var body := _wrap_scroll_content(raw_body, is_port, narrow)
	var btn_h := 88.0 if is_port else 48.0
	var inputs := {}
	for id: String in reports:
		var records: Array = reports[id]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _get_plaque_sb("title_sub_plaque", Color(0.95, 0.92, 0.96, 0.96), Vector4(26.0, 16.0, 26.0, 20.0)))
		body.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		card.add_child(col)
		col.add_child(ui._label(str(records[0].case_title), 22 if is_port else 18, UiThemeBuilder.BRASS_BRIGHT, true))
		var picker := OptionButton.new()
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.custom_minimum_size.y = 76.0 if is_port else 44.0
		picker.add_theme_font_size_override("font_size", 20 if is_port else 16)
		picker.fit_to_longest_item = false
		picker.clip_text = true
		picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		picker.add_item("这次不提交")
		for report: Dictionary in records:
			picker.add_item("%s · %s" % [report.ending_title,report.investigator])
		picker.select(1)
		col.add_child(picker)
		inputs[id] = picker
	var notice: Label = ui._wrap("", ui.DANGER, 20 if is_port else 17)
	body.add_child(notice)
	body.add_child(UiAaaAssets.make_divider(20.0))
	var go_btn := UiThemeBuilder.make_primary_btn("把选好的记录带到会场", "nav_cases")
	go_btn.custom_minimum_size.y = btn_h
	go_btn.pressed.connect(func():
		var selected := []
		for id: String in inputs:
			var index: int = inputs[id].selected - 1
			if index >= 0:
				selected.append(reports[id][index])
		var result := Followup.build(selected)
		if result.ok:
			ui._show_investigators(result.story)
		else:
			notice.text = result.error
	)
	body.add_child(go_btn)
	var ret_btn := UiThemeBuilder.make_secondary_btn("回结案柜", "nav_gallery")
	ret_btn.custom_minimum_size.y = 80.0 if is_port else 48.0
	ret_btn.pressed.connect(endings.bind(ui))
	body.add_child(ret_btn)


static func evidence(ui) -> void:
	var s: StorySession = ui._session
	var is_port: bool = ui._portrait == true
	var vp_w := _viewport_width(ui, is_port)
	var narrow := is_port and vp_w < 640.0
	var motion_on := _motion_on(ui)
	var btn_h := 88.0 if is_port else 48.0
	var raw_body: VBoxContainer = ui._open_modal("证据桌", str(s.story.title), is_port, "res://art/ui_pause_bg.jpg")
	_polish_modal_chrome(ui, raw_body, is_port, false)
	var body := _wrap_scroll_content(raw_body, is_port, narrow)

	var contacts: Array = s.story.get("contacts", [])
	if not contacts.is_empty():
		var c_card := PanelContainer.new()
		c_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_card.add_theme_stylebox_override("panel", _get_plaque_sb("title_sub_plaque", Color(0.92, 0.90, 0.96, 0.94), Vector4(26.0, 16.0, 26.0, 20.0)))
		body.add_child(c_card)
		var c_col := VBoxContainer.new()
		c_col.add_theme_constant_override("separation", 6)
		c_card.add_child(c_col)
		for contact: Dictionary in contacts:
			c_col.add_child(ui._wrap("%s · 信任 %+d" % [contact.name, int(s.trust.get(contact.id, 0))], UiThemeBuilder.BRASS_BRIGHT, 21 if is_port else 17))
		body.add_child(UiAaaAssets.make_divider(20.0))

	var ded_deck := VBoxContainer.new()
	ded_deck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ded_deck.add_theme_constant_override("separation", 12)
	body.add_child(ded_deck)

	for d: Dictionary in s.story.get("deductions", []):
		var info := s.deduction_info({"deduce":d.id})
		var d_card := PanelContainer.new()
		d_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var d_tint := Color(1.10, 1.03, 0.88, 1.0) if info.completed else Color(0.92, 0.90, 0.96, 0.95)
		d_card.add_theme_stylebox_override("panel", _get_plaque_sb("title_sub_plaque", d_tint, Vector4(26.0, 16.0, 26.0, 20.0)))
		ded_deck.add_child(d_card)

		var d_col := VBoxContainer.new()
		d_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d_col.add_theme_constant_override("separation", 6)
		d_card.add_child(d_col)

		var d_head := HBoxContainer.new()
		d_head.add_theme_constant_override("separation", 8)
		d_col.add_child(d_head)
		var d_title: Label = ui._label(str(d.title), 22 if is_port else 18, UiThemeBuilder.BRASS_BRIGHT if info.completed else UiThemeBuilder.PARCHMENT, true)
		d_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d_head.add_child(d_title)
		if info.completed:
			var seal := TextureRect.new()
			seal.texture = UiAaaAssets.ornament("wax_seal_gold")
			seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			seal.custom_minimum_size = Vector2(32.0, 32.0)
			seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			d_head.add_child(seal)

		var matched := 0
		for clue: String in d.requires_all:
			if s.clues.has(clue):
				matched += 1
				d_col.add_child(ui._wrap("✓ " + clue, UiThemeBuilder.ABYSS_TEAL, 20 if is_port else 16))
		if info.completed:
			d_col.add_child(ui._wrap(str(d.text), UiThemeBuilder.PARCHMENT, 20 if is_port else 16))
		elif matched == d.requires_all.size():
			var at_scene := false
			var choices: Array = s.current().choices
			for i in choices.size():
				if choices[i].get("deduce", "") == d.id and s.available(choices[i]):
					var d_btn := UiThemeBuilder.make_primary_btn(str(choices[i].label), "")
					var d_states := _get_danger_btn_states()
					d_btn.add_theme_stylebox_override("normal", d_states["normal"])
					d_btn.add_theme_stylebox_override("hover", d_states["hover"])
					d_btn.add_theme_stylebox_override("pressed", d_states["pressed"])
					d_btn.add_theme_stylebox_override("disabled", d_states["disabled"])
					d_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					d_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
					d_btn.add_theme_font_size_override("font_size", 20 if narrow else (22 if is_port else 18))
					d_btn.custom_minimum_size = Vector2(0.0, btn_h)
					d_btn.pressed.connect(ui._choose_evidence.bind(i))
					d_col.add_child(d_btn)
					at_scene = true
					break
			if not at_scene:
				d_col.add_child(ui._wrap("材料已齐。在调查中找到可核对这些材料的位置。", UiThemeBuilder.BRASS_BRIGHT, 19 if is_port else 16))
		else:
			d_col.add_child(ui._wrap("现有证据 %d / %d" % [matched, d.requires_all.size()], UiThemeBuilder.MUTED, 19 if is_port else 15))

	UiMotion.cascade_children(ded_deck, 0.04, 0.24, 14.0, motion_on, 8)

	body.add_child(UiAaaAssets.make_divider(20.0))
	body.add_child(ui._label("带回的证物", 22 if is_port else 18, UiThemeBuilder.BRASS_BRIGHT, true))
	for clue: String in s.clues:
		body.add_child(_make_accent_note(ui, clue, UiThemeBuilder.BRASS, UiThemeBuilder.PARCHMENT, 20 if is_port else 16, UiThemeBuilder.SURFACE_ELEVATED))
	if s.clues.is_empty():
		body.add_child(ui._wrap("调查现场或与证人交谈后，线索会出现在这里。", UiThemeBuilder.MUTED, 20 if is_port else 16))
	var route_btn := UiThemeBuilder.make_secondary_btn("查看走过的路线", "nav_map")
	route_btn.custom_minimum_size.y = 80.0 if is_port else 48.0
	route_btn.pressed.connect(route.bind(ui))
	body.add_child(route_btn)


static func route(ui) -> void:
	var s: StorySession = ui._session
	var is_port: bool = ui._portrait == true
	var vp_w := _viewport_width(ui, is_port)
	var narrow := is_port and vp_w < 640.0
	var motion_on := _motion_on(ui)
	var raw_body: VBoxContainer = ui._open_modal("来时的路", "按到访顺序记录。重复经过的地点会合并，岔路保留在调查笔记中。", is_port, "res://art/ui_pause_bg.jpg")
	_polish_modal_chrome(ui, raw_body, is_port, false)
	var body := _wrap_scroll_content(raw_body, is_port, narrow)

	var order: Array[String] = []
	var visits := {}
	var lookup := {}
	for scene: Dictionary in s.story.scenes:
		lookup[scene.id] = scene
	var ids := PackedStringArray()
	for action: Dictionary in s.history:
		ids.append(action.scene_id)
	ids.append(s.scene_id)
	for id in ids:
		if not visits.has(id):
			order.append(id)
		visits[id] = int(visits.get(id, 0)) + 1

	var trail := VBoxContainer.new()
	trail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trail.add_theme_constant_override("separation", 10)
	body.add_child(trail)

	for id in order:
		var scene: Dictionary = lookup[id]
		var is_now := id == s.scene_id
		var label := "%s · %s" % [scene.get("place",""), scene.title]
		if visits[id] > 1:
			label += "  ×%d" % int(visits[id])
		if is_now:
			label += "  ← 现在"
		if is_now:
			var step := PanelContainer.new()
			step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			step.add_theme_stylebox_override("panel", _get_plaque_sb("tab_ribbon_active", Color.WHITE, Vector4(22.0, 12.0, 22.0, 16.0)))
			step.add_child(ui._wrap(label, UiThemeBuilder.PARCHMENT, 20 if is_port else 16))
			trail.add_child(step)
		else:
			trail.add_child(_make_accent_note(ui, label, UiThemeBuilder.BRASS_PATINA, UiThemeBuilder.PARCHMENT.darkened(0.14), 20 if is_port else 16, UiThemeBuilder.SURFACE_ELEVATED))

	UiMotion.cascade_children(trail, 0.035, 0.22, 12.0, motion_on, 12)

	body.add_child(UiAaaAssets.make_divider(20.0))
	var back_btn := UiThemeBuilder.make_secondary_btn("返回证据桌", "nav_notebook")
	back_btn.custom_minimum_size.y = 80.0 if is_port else 48.0
	back_btn.pressed.connect(evidence.bind(ui))
	body.add_child(back_btn)
