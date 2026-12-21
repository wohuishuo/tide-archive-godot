class_name EvidenceInspector
extends Control
## Tactile Dark-Gothic Archival Document & Relic Inspector with interactive Lantern / UV Spotlight Reveal.
## Dragging a finger across the weathered vellum document casts an amber oil-lantern or violet UV beam
## via art/uv_reveal.gdshader, enhanced with a subtle forensic aperture ring & paper-tooth glow overlay,
## tilted stamp_classified.png dossier watermark, divider_ornate.png header rule, and Android-safe
## >=72px bottom toolbar (>=40px bottom safe inset) with generous chamfer clearance.

signal hidden_note_revealed(doc_id: String, note: String)
signal close_requested

const UV_SHADER := preload("res://art/uv_reveal.gdshader")
const PLATE_SHADER := preload("res://art/ui_gothic_plate.gdshader")

const SCRIM_COLOR := Color("#0c0b12fa")
const BRASS_ANTIQUE := Color("#c8a566")
const BRASS_BRIGHT := Color("#e2c68c")
const VELLUM_WARM := Color("#f2e8d8")
const VELLUM_BODY := Color("#dfd4c0")
const VELLUM_MUTED := Color("#a99e8e")

static var _lens_tooth_tex_cache: Texture2D = null

var _doc: Dictionary = {}
var _lens_mode: int = 2 # 0=常规, 1=提灯(琥珀), 2=紫外线(紫青)
var _light_uv := Vector2(0.50, 0.62)
var _hidden_revealed := false
var _stamped := false
var _stamp_scale := 1.0
var _time_sec := 0.0
var _motion := true

var _font_disp: Font
var _font_body: Font
var _dim_scrim: ColorRect
var _sheet: ColorRect
var _sheet_mat: ShaderMaterial
var _frame_border: Control
var _classified_stamp: TextureRect
var _header_divider: Control
var _lens_ring_overlay: Control
var _lens_tooth_tex: Texture2D
var _title_lbl: Label
var _cat_lbl: Label
var _body_lbl: Label
var _hint_lbl: Label
var _hidden_vp: SubViewport
var _hidden_lbl: Label
var _lens_btn_off: Button
var _lens_btn_lamp: Button
var _lens_btn_uv: Button
var _stamp_btn: Button
var _close_btn: Button
var _seal_overlay: Control
var _stamp_tween: Tween
var _shared_btn_pad: StyleBoxEmpty = null
var _last_vp_size := Vector2i.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_fonts()


func _ready() -> void:
	_ensure_built()
	_sync_process()


func _exit_tree() -> void:
	if _stamp_tween != null and _stamp_tween.is_valid():
		_stamp_tween.kill()
	_stamp_tween = null
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if not is_visible_in_tree():
			if _stamp_tween != null and _stamp_tween.is_valid():
				_stamp_tween.kill()
			_stamp_tween = null
			if is_instance_valid(_hidden_vp):
				_hidden_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_sync_process()


func _sync_process() -> void:
	set_process(_motion and is_inside_tree() and is_visible_in_tree() and _lens_mode > 0 and DisplayServer.get_name() != "headless")


func open_evidence(doc_dict: Dictionary) -> void:
	_ensure_built()
	_doc = doc_dict.duplicate(true)
	_hidden_revealed = bool(_doc.get("discovered_hidden", false))
	_stamped = false
	_stamp_scale = 1.0
	_light_uv = Vector2(0.50, 0.64)

	_title_lbl.text = str(_doc.get("title", "未命名证物"))
	_cat_lbl.text = "卷宗类别 · %s  |  %s" % [str(_doc.get("category", "机密手稿")), str(_doc.get("seal_tag", "密卷"))]
	_body_lbl.text = str(_doc.get("body", ""))
	var h_note := str(_doc.get("hidden_note", "")).strip_edges()
	_hidden_lbl.text = h_note if not h_note.is_empty() else ""
	if is_instance_valid(_hidden_vp):
		_hidden_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_hint_lbl.text = "在纸面拖动手指以移动%s · 寻找隐藏暗注" % ("提灯" if _lens_mode == 1 else ("紫外灯" if _lens_mode == 2 else "视角"))
	_sheet_mat.set_shader_parameter("has_hidden_tex", 1.0 if not h_note.is_empty() else 0.0)
	_sheet_mat.set_shader_parameter("light_uv", _light_uv)
	_sheet_mat.set_shader_parameter("lens_mode", _lens_mode)
	_stamp_btn.text = "盖章归档"
	_sync_lens_button_states()
	_lens_ring_overlay.queue_redraw()
	_seal_overlay.queue_redraw()
	visible = true
	_sync_process()


func set_lens_mode(mode: int) -> void:
	_ensure_built()
	_lens_mode = clampi(mode, 0, 2)
	_sheet_mat.set_shader_parameter("lens_mode", _lens_mode)
	_hint_lbl.text = "拖动纸面移动光源 · " + (["常规阅览（点击下方切换透视）", "暖黄提灯透视：显影干涸血墨", "紫外线荧光：显影隐写密文"][_lens_mode])
	_sync_lens_button_states()
	_lens_ring_overlay.queue_redraw()
	_sync_process()


func set_spotlight_uv(uv: Vector2) -> void:
	_ensure_built()
	_light_uv = Vector2(clampf(uv.x, 0.05, 0.95), clampf(uv.y, 0.05, 0.95))
	_sheet_mat.set_shader_parameter("light_uv", _light_uv)
	_lens_ring_overlay.queue_redraw()
	if _lens_mode > 0 and not _hidden_revealed and not str(_doc.get("hidden_note", "")).strip_edges().is_empty():
		if _light_uv.y >= 0.42 and _light_uv.y <= 0.88 and _light_uv.x >= 0.14 and _light_uv.x <= 0.86:
			_hidden_revealed = true
			hidden_note_revealed.emit(str(_doc.get("id", "")), str(_doc.get("hidden_note", "")))


func trigger_archive_stamp(instant: bool = false) -> void:
	_ensure_built()
	_stamped = true
	_stamp_btn.text = "已归档"
	if _stamp_tween != null and _stamp_tween.is_valid():
		_stamp_tween.kill()
	if instant or not _motion or DisplayServer.get_name() == "headless" or not is_inside_tree():
		_stamp_scale = 1.0
		_seal_overlay.queue_redraw()
		return
	_stamp_scale = 2.0
	_stamp_tween = create_tween().bind_node(self)
	_stamp_tween.tween_method(_set_stamp_scale, 2.0, 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_stamp_scale(v: float) -> void:
	_stamp_scale = v
	if is_instance_valid(_seal_overlay):
		_seal_overlay.queue_redraw()


func set_motion(enabled: bool) -> void:
	_motion = enabled
	_sync_process()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _motion or _lens_mode <= 0 or DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_time_sec += minf(delta, 0.05)
	if _sheet_mat != null:
		_sheet_mat.set_shader_parameter("time_sec", _time_sec)
	if is_instance_valid(_lens_ring_overlay):
		_lens_ring_overlay.queue_redraw()


func _ensure_fonts() -> void:
	if _font_disp == null:
		_font_disp = UiThemeBuilder.load_font("res://art/display.otf")
	if _font_body == null:
		_font_body = UiThemeBuilder.load_font("res://art/interface.otf")


func _ensure_built() -> void:
	if is_instance_valid(_sheet):
		return
	_ensure_fonts()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)

	# Opaque obsidian scrim so underlying HUD/dialogue never ghosts between toolbar buttons.
	_dim_scrim = ColorRect.new()
	_dim_scrim.name = "DimScrim"
	_dim_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_scrim.color = SCRIM_COLOR
	_dim_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim_scrim)

	# Off-screen SubViewport holding crisp hidden Mythos marginalia / secret cipher ink.
	_hidden_vp = SubViewport.new()
	_hidden_vp.size = Vector2i(920, 620)
	_hidden_vp.transparent_bg = true
	_hidden_vp.disable_3d = true
	_hidden_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_hidden_vp)

	_hidden_lbl = Label.new()
	_hidden_lbl.position = Vector2(56, 316)
	_hidden_lbl.size = Vector2(808, 250)
	_hidden_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hidden_lbl.add_theme_font_override("font", _font_disp if _font_disp != null else ThemeDB.fallback_font)
	_hidden_lbl.add_theme_font_size_override("font_size", 32)
	_hidden_lbl.add_theme_color_override("font_color", Color(0.76, 0.96, 1.0, 1.0))
	_hidden_lbl.add_theme_constant_override("line_spacing", 14)
	_hidden_vp.add_child(_hidden_lbl)

	# Main interactive aged-vellum sheet driven by art/uv_reveal.gdshader.
	_sheet_mat = ShaderMaterial.new()
	_sheet_mat.shader = UV_SHADER
	_sheet_mat.set_shader_parameter("hidden_tex", _hidden_vp.get_texture())
	_sheet_mat.set_shader_parameter("lens_mode", _lens_mode)
	_sheet_mat.set_shader_parameter("light_uv", _light_uv)
	_sheet_mat.set_shader_parameter("light_radius", 0.34)
	_sheet_mat.set_shader_parameter("light_softness", 0.14)

	_sheet = ColorRect.new()
	_sheet.name = "VellumSheet"
	_sheet.clip_contents = true
	_sheet.material = _sheet_mat
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.gui_input.connect(_on_sheet_input)
	add_child(_sheet)

	_frame_border = Control.new()
	_frame_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_border.draw.connect(_draw_vellum_frame)
	_sheet.add_child(_frame_border)

	# Subtle weathered tilted stamp_classified.png dossier watermark (net ~-6 deg, alpha 0.38).
	var stamp_tex := UiAaaAssets.ornament("stamp_classified")
	if stamp_tex != null:
		_classified_stamp = TextureRect.new()
		_classified_stamp.name = "ClassifiedWatermark"
		_classified_stamp.texture = stamp_tex
		_classified_stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_classified_stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_classified_stamp.modulate = Color(1.0, 1.0, 1.0, 0.38)
		_classified_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheet.add_child(_classified_stamp)

	# Tactile forensic UV/lantern lamp aperture ring & paper-tooth glow overlay.
	_lens_tooth_tex = _build_lens_tooth_texture()
	_lens_ring_overlay = Control.new()
	_lens_ring_overlay.name = "LensRingOverlay"
	_lens_ring_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lens_ring_overlay.draw.connect(_draw_lens_ring)
	_sheet.add_child(_lens_ring_overlay)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_override("font", _font_disp if _font_disp != null else ThemeDB.fallback_font)
	_title_lbl.add_theme_font_size_override("font_size", 30)
	_title_lbl.add_theme_color_override("font_color", VELLUM_WARM)
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.85))
	_title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_title_lbl.clip_text = true
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_title_lbl)

	_cat_lbl = Label.new()
	_cat_lbl.add_theme_font_override("font", _font_body if _font_body != null else ThemeDB.fallback_font)
	_cat_lbl.add_theme_font_size_override("font_size", 18)
	_cat_lbl.add_theme_color_override("font_color", BRASS_ANTIQUE)
	_cat_lbl.clip_text = true
	_cat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_cat_lbl)

	# Ornate brass hairline divider beneath dossier header.
	_header_divider = UiAaaAssets.make_divider(24.0, Color(0.96, 0.88, 0.72, 0.88))
	_sheet.add_child(_header_divider)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_override("font", _font_body if _font_body != null else ThemeDB.fallback_font)
	_body_lbl.add_theme_font_size_override("font_size", 23)
	_body_lbl.add_theme_color_override("font_color", VELLUM_BODY)
	_body_lbl.add_theme_constant_override("line_spacing", 10)
	_body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_body_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.add_theme_font_override("font", _font_body if _font_body != null else ThemeDB.fallback_font)
	_hint_lbl.add_theme_font_size_override("font_size", 18)
	_hint_lbl.add_theme_color_override("font_color", VELLUM_MUTED)
	_hint_lbl.clip_text = true
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_hint_lbl)

	_seal_overlay = Control.new()
	_seal_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal_overlay.draw.connect(_draw_archive_seal)
	_sheet.add_child(_seal_overlay)

	# Bottom 5-button toolbar (>=72px high, >=40px Android bottom safe inset, generous L/R >=18px padding).
	_lens_btn_off = _make_btn("常规", Color("#1b1824f4"), Color("#c4ab7ca0"), BRASS_ANTIQUE)
	_lens_btn_off.pressed.connect(_on_lens_off_pressed)
	add_child(_lens_btn_off)

	_lens_btn_lamp = _make_btn("提灯透视", Color("#342211f4"), Color("#e0a854d0"), Color("#e0a854"))
	_lens_btn_lamp.pressed.connect(_on_lens_lamp_pressed)
	add_child(_lens_btn_lamp)

	_lens_btn_uv = _make_btn("紫外灯", Color("#22193cf4"), Color("#9a88e8d8"), Color("#9a88e8"))
	_lens_btn_uv.pressed.connect(_on_lens_uv_pressed)
	add_child(_lens_btn_uv)

	_stamp_btn = _make_btn("盖章归档", Color("#941e2ffa"), Color("#e0bd74d8"), Color("#e2c68c"))
	_stamp_btn.pressed.connect(_on_stamp_pressed)
	add_child(_stamp_btn)

	_close_btn = _make_btn("关闭 ×", Color("#191722f4"), Color("#c4aa7aa8"), BRASS_ANTIQUE)
	_close_btn.pressed.connect(_on_close_pressed)
	add_child(_close_btn)

	_sync_lens_button_states()
	_layout()


func _make_btn(txt: String, top_col: Color, bd_col: Color, acc_col: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", _font_body if _font_body != null else ThemeDB.fallback_font)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color("#f6efe4"))
	btn.add_theme_color_override("font_hover_color", Color("#fff9ee"))
	btn.add_theme_color_override("font_pressed_color", Color("#f2e4cc"))
	btn.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.85))
	btn.add_theme_constant_override("shadow_offset_y", 1)
	# Inner horizontal padding >= 18px inside clean compact bevels so 4-char labels never crowd chamfers.
	if _shared_btn_pad == null:
		_shared_btn_pad = StyleBoxEmpty.new()
		_shared_btn_pad.content_margin_left = 18.0
		_shared_btn_pad.content_margin_right = 18.0
		_shared_btn_pad.content_margin_top = 8.0
		_shared_btn_pad.content_margin_bottom = 8.0
	for s: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(s, _shared_btn_pad)

	var bg := ColorRect.new()
	bg.name = "PlateBg"
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sm := ShaderMaterial.new()
	sm.shader = PLATE_SHADER
	sm.set_shader_parameter("chamfer_px", 7.0)
	sm.set_shader_parameter("fill_top", top_col)
	sm.set_shader_parameter("fill_bottom", top_col.darkened(0.45))
	sm.set_shader_parameter("border_color", bd_col)
	sm.set_shader_parameter("accent_color", acc_col)
	sm.set_shader_parameter("grain_strength", 0.07)
	sm.set_shader_parameter("hover_glow", 0.0)
	bg.material = sm
	btn.add_child(bg)
	UiMotion.attach_press_juice(btn, 0.96, 1.02, false, _motion)
	return btn


func _sync_lens_button_states() -> void:
	if not is_instance_valid(_lens_btn_off):
		return
	var specs := [
		[_lens_btn_off, 0, Color("#1b1824f4"), Color("#c8a56696"), Color("#2c2638f8"), Color("#e2c68cf0")],
		[_lens_btn_lamp, 1, Color("#26190cf4"), Color("#c8a05692"), Color("#432b12fa"), Color("#efc06cf8")],
		[_lens_btn_uv, 2, Color("#1a142df4"), Color("#8474c890"), Color("#2c1e54fa"), Color("#b2a2f8f8")],
	]
	for sp: Array in specs:
		var btn: Button = sp[0]
		var active: bool = (_lens_mode == int(sp[1]))
		var bg := btn.get_node_or_null("PlateBg") as ColorRect
		if bg != null and bg.material is ShaderMaterial:
			var sm := bg.material as ShaderMaterial
			var top_c: Color = sp[4] if active else sp[2]
			var bd_c: Color = sp[5] if active else sp[3]
			sm.set_shader_parameter("fill_top", top_c)
			sm.set_shader_parameter("fill_bottom", top_c.darkened(0.42))
			sm.set_shader_parameter("border_color", bd_c)
			sm.set_shader_parameter("hover_glow", 0.42 if active else 0.0)
		btn.add_theme_color_override("font_color", Color("#fff8ec") if active else Color("#cfc6b8"))


func _on_lens_off_pressed() -> void:
	set_lens_mode(0)


func _on_lens_lamp_pressed() -> void:
	set_lens_mode(1)


func _on_lens_uv_pressed() -> void:
	set_lens_mode(2)


func _on_stamp_pressed() -> void:
	trigger_archive_stamp(false)


func _on_close_pressed() -> void:
	close_requested.emit()


func _layout() -> void:
	if not is_instance_valid(_sheet):
		return
	var w := size.x if size.x > 60.0 else 720.0
	var h := size.y if size.y > 60.0 else 1280.0
	var insets := UiThemeBuilder.safe_insets(self, 40.0, 24.0)
	var side_safe := maxf(float(insets.get("left", 24.0)), float(insets.get("right", 24.0)))
	var top_safe := maxf(float(insets.get("top", 0.0)), 24.0)
	var bot_safe := float(insets.get("bottom", 40.0))

	var narrow := w < 600.0
	var pad_x := maxf(18.0, side_safe) if not narrow else maxf(16.0, side_safe - 6.0)
	var sheet_w := w - pad_x * 2.0
	var btn_h := 74.0
	var sheet_top := top_safe + 14.0
	var row_y := h - bot_safe - btn_h
	var sheet_h := maxf(320.0, row_y - 18.0 - sheet_top)

	_sheet.position = Vector2(pad_x, sheet_top)
	_sheet.size = Vector2(sheet_w, sheet_h)
	_sheet_mat.set_shader_parameter("rect_size", _sheet.size)
	var next_vp_sz := Vector2i(maxi(200, int(sheet_w)), maxi(200, int(sheet_h)))
	if next_vp_sz != _last_vp_size:
		_last_vp_size = next_vp_sz
		_hidden_vp.size = next_vp_sz
		_hidden_lbl.position = Vector2(44.0, sheet_h * 0.50)
		_hidden_lbl.size = Vector2(sheet_w - 88.0, sheet_h * 0.36)
		if is_visible_in_tree():
			_hidden_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_frame_border.size = _sheet.size
	_lens_ring_overlay.size = _sheet.size
	_seal_overlay.size = _sheet.size
	_frame_border.queue_redraw()
	_lens_ring_overlay.queue_redraw()
	_seal_overlay.queue_redraw()

	var text_pad_x := 36.0 if narrow else 46.0
	var sw := clampf(sheet_w * 0.27, 126.0, 182.0)
	var sh := sw / 2.91
	_title_lbl.add_theme_font_size_override("font_size", 23 if narrow else 26)
	_title_lbl.position = Vector2(text_pad_x, 38.0)
	_title_lbl.size = Vector2(maxf(140.0, sheet_w - text_pad_x - sw - 34.0), 40.0)
	_cat_lbl.add_theme_font_size_override("font_size", 17 if narrow else 18)
	_cat_lbl.position = Vector2(text_pad_x, 82.0)
	_cat_lbl.size = Vector2(maxf(140.0, sheet_w - text_pad_x - sw - 34.0), 28.0)

	# Tilted stamp_classified.png watermark tucked cleanly in top-right corner clear of title text.
	if is_instance_valid(_classified_stamp):
		_classified_stamp.size = Vector2(sw, sh)
		_classified_stamp.position = Vector2(sheet_w - sw - 26.0, 30.0)
		_classified_stamp.pivot_offset = _classified_stamp.size * 0.5
		# Asset already carries ~-4 deg bake; -2 deg yields crisp ~-6 deg net archive stamp angle.
		_classified_stamp.rotation_degrees = -2.0

	_header_divider.position = Vector2(text_pad_x - 8.0, 114.0)
	_header_divider.size = Vector2(sheet_w - (text_pad_x - 8.0) * 2.0, 24.0)

	_body_lbl.add_theme_font_size_override("font_size", 21 if narrow else 23)
	_body_lbl.position = Vector2(text_pad_x, 148.0)
	_body_lbl.size = Vector2(sheet_w - text_pad_x * 2.0, sheet_h * 0.36)
	_hint_lbl.add_theme_font_size_override("font_size", 17 if narrow else 18)
	_hint_lbl.position = Vector2(text_pad_x, sheet_h - 46.0)
	_hint_lbl.size = Vector2(sheet_w - text_pad_x * 2.0, 30.0)

	# Weighted 5-button toolbar giving 4-char buttons (提灯透视 / 盖章归档) spacious L/R >= 18px padding.
	var gap := 6.0 if narrow else 8.0
	var avail_bw := sheet_w - gap * 4.0
	var weights := [0.78, 1.24, 0.92, 1.24, 0.92]
	var w_sum := 5.10
	var btns: Array[Button] = [_lens_btn_off, _lens_btn_lamp, _lens_btn_uv, _stamp_btn, _close_btn]
	var cur_x := pad_x
	var fsz := 17 if narrow else 20
	for i in btns.size():
		var b := btns[i]
		var bw := floorf(avail_bw * (float(weights[i]) / w_sum))
		if i == btns.size() - 1:
			bw = maxf(64.0, (pad_x + sheet_w) - cur_x)
		b.position = Vector2(cur_x, row_y)
		b.size = Vector2(bw, btn_h)
		b.add_theme_font_size_override("font_size", fsz)
		var bg := b.get_node_or_null("PlateBg") as ColorRect
		if bg != null and bg.material is ShaderMaterial:
			(bg.material as ShaderMaterial).set_shader_parameter("plate_size", b.size)
		cur_x += bw + gap


func _on_sheet_input(event: InputEvent) -> void:
	var local_p := Vector2.ZERO
	var valid := false
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask != 0:
		local_p = (event as InputEventMouseMotion).position
		valid = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		local_p = (event as InputEventMouseButton).position
		valid = true
	elif event is InputEventScreenDrag:
		local_p = (event as InputEventScreenDrag).position
		valid = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		local_p = (event as InputEventScreenTouch).position
		valid = true
	if valid and _sheet.size.x > 1.0 and _sheet.size.y > 1.0:
		set_spotlight_uv(Vector2(local_p.x / _sheet.size.x, local_p.y / _sheet.size.y))
		accept_event()


func _draw_vellum_frame() -> void:
	var w := _frame_border.size.x
	var h := _frame_border.size.y
	if w < 20.0 or h < 20.0:
		return
	var brass := Color(BRASS_ANTIQUE.r, BRASS_ANTIQUE.g, BRASS_ANTIQUE.b, 0.78)
	_frame_border.draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), brass, false, 2.0)
	_frame_border.draw_rect(Rect2(14.0, 14.0, w - 28.0, h - 28.0), Color(brass.r, brass.g, brass.b, 0.34), false, 1.2)
	var b := 26.0
	for pt: Array in [[Vector2(14, 14), 1, 1], [Vector2(w - 14, 14), -1, 1], [Vector2(14, h - 14), 1, -1], [Vector2(w - 14, h - 14), -1, -1]]:
		var p: Vector2 = pt[0]
		var sx: float = float(pt[1])
		var sy: float = float(pt[2])
		_frame_border.draw_line(p, p + Vector2(b * sx, 0), brass, 2.2)
		_frame_border.draw_line(p, p + Vector2(0, b * sy), brass, 2.2)


func _draw_lens_ring() -> void:
	if _lens_mode <= 0 or not is_instance_valid(_lens_ring_overlay):
		return
	var w := _lens_ring_overlay.size.x
	var h := _lens_ring_overlay.size.y
	if w < 20.0 or h < 20.0:
		return
	var flicker := (0.95 + 0.05 * sin(_time_sec * 13.0) * cos(_time_sec * 7.3)) if _lens_mode == 1 else (0.98 + 0.02 * sin(_time_sec * 4.2))
	var eff_r := 0.34 * h * flicker
	var center := Vector2(_light_uv.x * w, _light_uv.y * h)

	var is_uv := (_lens_mode == 2)
	var halo_tint := Color(0.68, 0.56, 0.98, 0.25) if is_uv else Color(0.95, 0.74, 0.38, 0.22)
	var rim_outer := Color(0.66, 0.60, 0.96, 0.24) if is_uv else Color(0.90, 0.70, 0.36, 0.22)
	var rim_inner := Color(0.56, 0.88, 0.96, 0.14) if is_uv else Color(0.96, 0.84, 0.58, 0.13)

	# 1. Soft paper-tooth radial glow texture around the aperture edge.
	if _lens_tooth_tex != null:
		var span := eff_r * 2.16
		_lens_ring_overlay.draw_texture_rect(_lens_tooth_tex, Rect2(center - Vector2(span, span) * 0.5, Vector2(span, span)), false, halo_tint)

	# 2. Faint forensic glass aperture rings.
	var r_outer := eff_r * 0.89
	var r_inner := eff_r * 0.82
	_lens_ring_overlay.draw_arc(center, r_outer, 0.0, TAU, 72, rim_outer, 1.5, true)
	_lens_ring_overlay.draw_arc(center, r_inner, 0.0, TAU, 64, rim_inner, 1.0, true)

	# 3. Delicate forensic optical reticle ticks (N/E/S/W + subtle 45 deg notches).
	for i in 8:
		var ang := float(i) * (TAU / 8.0)
		var dir := Vector2(cos(ang), sin(ang))
		var cardinal := (i % 2 == 0)
		var t_len := 11.0 if cardinal else 6.0
		var ta := 0.26 if cardinal else 0.13
		var tc := Color(rim_outer.r, rim_outer.g, rim_outer.b, ta)
		_lens_ring_overlay.draw_line(center + dir * (r_outer - t_len * 0.45), center + dir * (r_outer + t_len * 0.55), tc, 1.2 if cardinal else 0.9, true)

	# 4. Subtle deterministic paper-tooth stipple motes hugging the UV ring falloff.
	var mote_col := Color(0.76, 0.72, 1.0, 0.11) if is_uv else Color(1.0, 0.86, 0.58, 0.10)
	for j in 32:
		var a := float(j) * (TAU / 32.0) + sin(float(j) * 2.1) * 0.06
		var radial_j := r_outer * (0.93 + 0.10 * sin(float(j) * 4.7 + 0.5))
		var mp := center + Vector2(cos(a), sin(a)) * radial_j
		var mr := 1.2 + 0.9 * absf(cos(float(j) * 3.3))
		_lens_ring_overlay.draw_circle(mp, mr, mote_col)


static func _build_lens_tooth_texture() -> Texture2D:
	if _lens_tooth_tex_cache != null:
		return _lens_tooth_tex_cache
	const DIM := 160
	var buf := PackedByteArray()
	buf.resize(DIM * DIM * 4)
	var half := float(DIM - 1) * 0.5
	var p := 0
	for y in DIM:
		var dy := (float(y) - half) / half
		var dy2 := dy * dy
		for x in DIM:
			var dx := (float(x) - half) / half
			var r := sqrt(dx * dx + dy2)
			# Soft annulus peaking near r=0.81 (matching shader halo ring) with subtle paper-tooth noise.
			var d_band := (r - 0.81) / 0.125
			var band := exp(-(d_band * d_band))
			var outer_soft := 1.0 - smoothstep(0.90, 1.0, r)
			var hv: float = sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453
			var grain: float = 0.72 + 0.56 * (hv - floorf(hv))
			var fiber: float = 0.88 + 0.12 * sin(float(y) * 1.4 + sin(float(x) * 0.28) * 1.8)
			var alpha := clampf(band * outer_soft * grain * fiber * 0.92, 0.0, 1.0)
			buf[p] = 255
			buf[p + 1] = 255
			buf[p + 2] = 255
			buf[p + 3] = int(roundf(alpha * 255.0))
			p += 4
	var img := Image.create_from_data(DIM, DIM, false, Image.FORMAT_RGBA8, buf)
	_lens_tooth_tex_cache = ImageTexture.create_from_image(img)
	return _lens_tooth_tex_cache


static func clear_procedural_caches() -> void:
	_lens_tooth_tex_cache = null


func _draw_archive_seal() -> void:
	if not _stamped:
		return
	var w := _seal_overlay.size.x
	var h := _seal_overlay.size.y
	var sc := Vector2(w - 122.0, h - 118.0)
	var r := 58.0 * _stamp_scale
	_seal_overlay.draw_set_transform(sc, deg_to_rad(-11.0), Vector2.ONE)
	var rim := PackedVector2Array()
	for i in 28:
		var ang := (float(i) / 28.0) * TAU
		var wob := 1.0 + 0.08 * sin(ang * 5.0 + 0.7) + 0.04 * cos(ang * 9.0)
		rim.append(Vector2(cos(ang), sin(ang)) * r * wob)
	_seal_overlay.draw_colored_polygon(rim, Color("#6b1420"))
	_seal_overlay.draw_circle(Vector2.ZERO, r * 0.80, Color("#9e1f30"))
	_seal_overlay.draw_arc(Vector2.ZERO, r * 0.68, 0.0, TAU, 28, Color("#f2d298a8"), 1.6, true)
	var f: Font = _font_disp if _font_disp != null else ThemeDB.fallback_font
	if f != null:
		var t := "归档"
		var tsz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, int(r * 0.48))
		_seal_overlay.draw_string(f, Vector2(-tsz.x * 0.5, tsz.y * 0.28), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.48), Color("#faf0de"))
	_seal_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
