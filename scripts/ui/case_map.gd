class_name CaseMap
extends Control
## Interactive Dark-Gothic Case Location & Evacuation Map (Tide Archive AAA Folio).
## Wrapped in modal_folio_frame.png over an opaque sumi-obsidian scrim, framing the 2K
## hand-drawn parchment chart inside a double antique-brass bezel with corner flourishes,
## desaturated sea-glass/brass cartographer pins, tactile brass-rimmed map tags with
## pointer notches, and a clean selected-location folio card clearing Android safe insets.

signal node_selected(scene_id: String)
signal close_requested

const MAP_ALIASES := {
	"black_goat_sanatorium": "black_goat",
}
const MAP_CACHE_MAX := 4

static var _map_tex_cache: Dictionary = {} # stem -> Texture2D
static var _map_tex_order: Array[String] = []

const SCRIM_COLOR := Color("#0c0b12fa")
const BRASS_ANTIQUE := Color("#c8a566")
const BRASS_BRIGHT := Color("#e2c68c")
const SEA_GLASS := Color("#4ca896")
const SEA_GLASS_DEEP := Color("#24594f")
const LACQUER_CRIMSON := Color("#8c1f2e")
const LACQUER_MUTED_RIM := Color("#c97870")
const TAG_BG := Color("#15131df0")
const VELLUM_WARM := Color("#f2e8d8")
const VELLUM_MUTED := Color("#9c938a")
const VELLUM_DESC := Color("#c6bcb0")

var _case_id: String = ""
var _nodes: Array[Dictionary] = []
var _current_scene_id: String = ""
var _evac_routes: Array[Dictionary] = []
var _selected_idx: int = -1
var _map_tex: Texture2D
var _time_sec: float = 0.0
var _pulse_accum: float = 0.0
var _motion: bool = true

var _font_disp: Font
var _font_body: Font
var _dim_scrim: ColorRect
var _folio_panel: Control
var _header_lbl: Label
var _sub_lbl: Label
var _close_btn: Button
var _header_divider: Control
var _map_bezel: Control
var _canvas: Control
var _pulse_layer: Control
var _preview_card: Control
var _preview_bg: NinePatchRect
var _preview_title: Label
var _preview_meta: Label
var _preview_desc: Label
var _go_btn: Button
var _go_foil_mat: ShaderMaterial

var _go_states_nav: Dictionary = {}
var _go_states_cur: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_fonts()


func _ready() -> void:
	_ensure_built()
	_sync_process()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_sync_process()


func _sync_process() -> void:
	var active := _motion and is_inside_tree() and is_visible_in_tree() and DisplayServer.get_name() != "headless"
	set_process(active)
	if is_instance_valid(_go_btn):
		var foil_ov := _go_btn.get_node_or_null("_FoilOverlay") as CanvasItem
		if foil_ov != null:
			foil_ov.set_process(active)


func setup_map(case_id: String, nodes: Array, current_scene_id: String, evac_routes: Array = []) -> void:
	_ensure_built()
	var next_case := case_id.strip_edges()
	var same_case := (next_case == _case_id and _map_tex != null)
	_case_id = next_case
	_current_scene_id = current_scene_id.strip_edges()
	_nodes.clear()
	for entry: Variant in nodes:
		if entry is Dictionary:
			_nodes.append((entry as Dictionary).duplicate(true))
	_evac_routes.clear()
	for ev: Variant in evac_routes:
		if ev is Dictionary:
			_evac_routes.append((ev as Dictionary).duplicate(true))

	if not same_case:
		_map_tex = _try_load_map_texture(_case_id)
	_selected_idx = -1
	for i in _nodes.size():
		if _is_current_node(_nodes[i]):
			_selected_idx = i
			break
	if _selected_idx < 0 and not _nodes.is_empty():
		_selected_idx = 0

	var title_txt := _case_title_hint(_case_id)
	var evac_count := _evac_routes.size()
	if evac_count == 0:
		for nd: Dictionary in _nodes:
			if bool(nd.get("is_evac", false)):
				evac_count += 1
	_header_lbl.text = "%s · 案卷舆图" % title_txt
	_sub_lbl.text = "共 %d 处地点 · %d 处撤离点 · 点击坐标查看线索与耗时" % [_nodes.size(), evac_count]
	_layout()
	_update_preview_card()
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()
	if is_instance_valid(_pulse_layer):
		_pulse_layer.queue_redraw()
	if is_instance_valid(_map_bezel):
		_map_bezel.queue_redraw()
	visible = true
	_sync_process()


func set_motion(enabled: bool) -> void:
	_motion = enabled
	_sync_process()


func select_node(scene_id: String) -> void:
	for i in _nodes.size():
		if _node_target_id(_nodes[i]) == scene_id or str(_nodes[i].get("id", "")) == scene_id:
			_selected_idx = i
			_update_preview_card()
			if is_instance_valid(_canvas):
				_canvas.queue_redraw()
			if is_instance_valid(_pulse_layer):
				_pulse_layer.queue_redraw()
			return


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _motion or DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var dt := minf(delta, 0.05)
	_time_sec += dt
	_pulse_accum += dt
	# Throttle pulse-ring-only layer to ~30Hz; static 2K map/routes/tags never redraw per frame.
	if _pulse_accum >= 0.033:
		_pulse_accum = 0.0
		if is_instance_valid(_pulse_layer):
			_pulse_layer.queue_redraw()


func _ensure_fonts() -> void:
	if _font_disp == null:
		_font_disp = UiThemeBuilder.load_font("res://art/display.otf")
	if _font_body == null:
		_font_body = UiThemeBuilder.load_font("res://art/interface.otf")


func _ensure_built() -> void:
	if is_instance_valid(_canvas):
		return
	_ensure_fonts()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)

	# Opaque sumi-obsidian backdrop scrim (zero HUD/dialogue ghost bleed-through).
	_dim_scrim = ColorRect.new()
	_dim_scrim.name = "DimScrim"
	_dim_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_scrim.color = SCRIM_COLOR
	_dim_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim_scrim)

	# Archival folio container wrapped in modal_folio_frame.png.
	_folio_panel = Control.new()
	_folio_panel.name = "MapFolio"
	_folio_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_folio_panel)
	UiAaaAssets.attach_folio_frame(_folio_panel, false, false)

	_header_lbl = Label.new()
	_header_lbl.add_theme_font_override("font", _font_disp if _font_disp != null else ThemeDB.fallback_font)
	_header_lbl.add_theme_font_size_override("font_size", 28)
	_header_lbl.add_theme_color_override("font_color", VELLUM_WARM)
	_header_lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.85))
	_header_lbl.add_theme_constant_override("shadow_offset_x", 0)
	_header_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_header_lbl.clip_text = true
	_header_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folio_panel.add_child(_header_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.add_theme_font_override("font", _font_body if _font_body != null else ThemeDB.fallback_font)
	_sub_lbl.add_theme_font_size_override("font_size", 18)
	_sub_lbl.add_theme_color_override("font_color", VELLUM_MUTED)
	_sub_lbl.clip_text = true
	_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folio_panel.add_child(_sub_lbl)

	# Studio title_sub_plaque close button (>= 96x64px clearing chamfers).
	_close_btn = Button.new()
	_close_btn.name = "CloseBtn"
	_close_btn.text = "关闭 ×"
	_close_btn.custom_minimum_size = Vector2(138.0, 64.0)
	_close_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close_btn.add_theme_font_override("font", _font_disp if _font_disp != null else ThemeDB.fallback_font)
	_close_btn.add_theme_font_size_override("font_size", 21)
	_close_btn.add_theme_color_override("font_color", VELLUM_WARM)
	_close_btn.add_theme_color_override("font_hover_color", BRASS_BRIGHT)
	_close_btn.add_theme_color_override("font_pressed_color", VELLUM_WARM)
	_close_btn.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.85))
	_close_btn.add_theme_constant_override("shadow_offset_y", 1)
	_apply_clean_plate_states(_close_btn, "title_sub_plaque", Vector4(24.0, 10.0, 24.0, 10.0))
	_close_btn.pressed.connect(_on_close_pressed)
	UiMotion.attach_press_juice(_close_btn, 0.96, 1.02, false, _motion)
	_folio_panel.add_child(_close_btn)

	# Ornate brass hairline divider beneath header.
	_header_divider = UiAaaAssets.make_divider(22.0, Color(0.98, 0.92, 0.80, 0.92))
	_folio_panel.add_child(_header_divider)

	# Interactive 2K parchment map canvas clipped strictly inside its double antique-brass bezel.
	_canvas = Control.new()
	_canvas.name = "MapCanvas"
	_canvas.clip_contents = true
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_map)
	_canvas.gui_input.connect(_on_canvas_input)
	_folio_panel.add_child(_canvas)

	_pulse_layer = Control.new()
	_pulse_layer.name = "MapPulseLayer"
	_pulse_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pulse_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pulse_layer.draw.connect(_draw_pulse_rings)
	_canvas.add_child(_pulse_layer)

	_map_bezel = Control.new()
	_map_bezel.name = "MapBezel"
	_map_bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_bezel.draw.connect(_draw_map_bezel)
	_folio_panel.add_child(_map_bezel)
	UiAaaAssets.attach_corner_filigree(_map_bezel, 30.0, 1.0, Color(1.0, 0.94, 0.80, 0.90))

	# Selected location folio card using title_sub_plaque (zero red vertical left strip collision!).
	_preview_card = Control.new()
	_preview_card.name = "LocationPreview"
	_preview_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_preview_bg = UiAaaAssets.make_plate_nine_patch("title_sub_plaque")
	_preview_bg.name = "CardPlate"
	_preview_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_bg.modulate = Color(1.04, 1.01, 0.98, 1.0)
	_preview_card.add_child(_preview_bg)

	_preview_title = Label.new()
	_preview_title.add_theme_font_override("font", _font_disp if _font_disp != null else ThemeDB.fallback_font)
	_preview_title.add_theme_font_size_override("font_size", 25)
	_preview_title.add_theme_color_override("font_color", VELLUM_WARM)
	_preview_title.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.88))
	_preview_title.add_theme_constant_override("shadow_offset_y", 2)
	_preview_title.clip_text = true
	_preview_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_card.add_child(_preview_title)

	_preview_meta = Label.new()
	_preview_meta.add_theme_font_override("font", _font_body if _font_body != null else ThemeDB.fallback_font)
	_preview_meta.add_theme_font_size_override("font_size", 18)
	_preview_meta.add_theme_color_override("font_color", BRASS_ANTIQUE)
	_preview_meta.clip_text = true
	_preview_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_card.add_child(_preview_meta)

	_preview_desc = Label.new()
	_preview_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_desc.add_theme_font_override("font", _font_body if _font_body != null else ThemeDB.fallback_font)
	_preview_desc.add_theme_font_size_override("font_size", 18)
	_preview_desc.add_theme_color_override("font_color", VELLUM_DESC)
	_preview_desc.add_theme_constant_override("line_spacing", 4)
	_preview_desc.clip_text = true
	_preview_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_card.add_child(_preview_desc)

	# Action CTA: combat_attack_plate when navigable, muted combat_deck_steel when 当前所在.
	_go_states_nav = _build_clean_plate_states("combat_attack_plate", Color.WHITE, Vector4(24.0, 10.0, 24.0, 10.0))
	_go_states_cur = _build_clean_plate_states("combat_deck_steel", Color(0.84, 0.82, 0.88, 0.94), Vector4(24.0, 10.0, 24.0, 10.0))

	_go_btn = Button.new()
	_go_btn.name = "GoBtn"
	_go_btn.text = "前往调查"
	_go_btn.custom_minimum_size = Vector2(160.0, 68.0)
	_go_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_go_btn.add_theme_font_override("font", _font_disp if _font_disp != null else ThemeDB.fallback_font)
	_go_btn.add_theme_font_size_override("font_size", 21)
	_go_btn.add_theme_color_override("font_color", Color("#fff4e2"))
	_go_btn.add_theme_color_override("font_hover_color", Color("#fff9ee"))
	_go_btn.add_theme_color_override("font_pressed_color", Color("#f2e4cc"))
	_go_btn.add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.03, 0.88))
	_go_btn.add_theme_constant_override("shadow_offset_y", 1)
	_apply_states(_go_btn, _go_states_nav)
	_go_foil_mat = UiAaaAssets.apply_foil(_go_btn, {"plate_key": "combat_attack_plate", "idle_breath": 0.14, "foil_strength": 0.42})
	var foil_ov := _go_btn.get_node_or_null("_FoilOverlay") as Control
	if foil_ov != null:
		foil_ov.offset_left = 0.0
		foil_ov.offset_top = 0.0
		foil_ov.offset_right = 0.0
		foil_ov.offset_bottom = 0.0
	_go_btn.pressed.connect(_on_go_pressed)
	UiMotion.attach_press_juice(_go_btn, 0.962, 1.018, true, _motion)
	_preview_card.add_child(_go_btn)

	_folio_panel.add_child(_preview_card)
	_layout()


func _build_clean_plate_states(plate_key: String, base_tint: Color, content_pad: Vector4) -> Dictionary:
	var tints := {
		"normal": base_tint,
		"hover": Color(minf(1.12, base_tint.r * 1.10), minf(1.10, base_tint.g * 1.07), minf(1.06, base_tint.b * 1.02), base_tint.a),
		"pressed": Color(base_tint.r * 0.84, base_tint.g * 0.78, base_tint.b * 0.76, base_tint.a),
		"disabled": Color(base_tint.r * 0.62, base_tint.g * 0.60, base_tint.b * 0.64, base_tint.a * 0.82),
	}
	var out: Dictionary = {}
	for sk: String in ["normal", "hover", "pressed", "disabled"]:
		var sb := UiAaaAssets.plate_stylebox(plate_key, tints[sk], content_pad)
		sb.expand_margin_left = 0.0
		sb.expand_margin_top = 0.0
		sb.expand_margin_right = 0.0
		sb.expand_margin_bottom = 0.0
		out[sk] = sb
	out["focus"] = UiThemeBuilder.flat_box(Color.TRANSPARENT, Color("#e2c68c77"), 1, 4, int(content_pad.x), int(content_pad.y))
	return out


func _apply_clean_plate_states(btn: Button, plate_key: String, content_pad: Vector4) -> void:
	_apply_states(btn, _build_clean_plate_states(plate_key, Color.WHITE, content_pad))


func _apply_states(btn: Button, states: Dictionary) -> void:
	for sk: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		if states.has(sk):
			btn.add_theme_stylebox_override(sk, states[sk] as StyleBox)


func _layout() -> void:
	if not is_instance_valid(_canvas) or not is_instance_valid(_folio_panel):
		return
	var w := size.x if size.x > 60.0 else 720.0
	var h := size.y if size.y > 60.0 else 1280.0
	var insets := UiThemeBuilder.safe_insets(self, 40.0, 24.0)
	var side_safe := maxf(float(insets.get("left", 24.0)), float(insets.get("right", 24.0)))
	var top_safe := maxf(float(insets.get("top", 0.0)), 24.0)
	var bot_safe := float(insets.get("bottom", 40.0))

	var folio_w := minf(w - side_safe * 2.0, 740.0)
	var narrow := folio_w < 540.0
	var inner_x := 28.0 if narrow else 34.0
	var inner_top := 30.0 if narrow else 34.0
	var inner_bot := 34.0 if narrow else 36.0
	var cw_map := maxf(240.0, folio_w - inner_x * 2.0)

	var header_h := 74.0
	var div_gap_top := 10.0
	var div_h := 22.0
	var div_gap_bot := 12.0
	var map_card_gap := 18.0
	var card_h := 204.0 if narrow else 188.0

	var avail_h := maxf(520.0, h - (top_safe + 12.0) - bot_safe)
	var overhead := inner_top + header_h + div_gap_top + div_h + div_gap_bot + map_card_gap + card_h + inner_bot
	var max_map_h := maxf(230.0, avail_h - overhead)

	# Keep full lush 16:9 cartography proportions while giving pins clear breathing room.
	var target_map_h := cw_map * 0.70
	if _map_tex != null:
		var tex_sz := _map_tex.get_size()
		var tex_aspect := tex_sz.x / maxf(tex_sz.y, 1.0)
		target_map_h = cw_map / maxf(tex_aspect * 0.84, 1.0)
	var map_h := clampf(target_map_h, 230.0, max_map_h)

	var folio_h := overhead + map_h
	var folio_x := (w - folio_w) * 0.5
	var folio_y := top_safe + 12.0 + maxf(0.0, (avail_h - folio_h) * 0.46)
	# Strictly guarantee bottom >= 40px Android safe inset.
	if folio_y + folio_h > h - bot_safe:
		folio_y = maxf(top_safe, h - bot_safe - folio_h)

	_folio_panel.position = Vector2(folio_x, folio_y)
	_folio_panel.size = Vector2(folio_w, folio_h)

	var close_w := 126.0 if narrow else 138.0
	var close_h := 64.0
	_header_lbl.add_theme_font_size_override("font_size", 25 if narrow else 28)
	_header_lbl.position = Vector2(inner_x, inner_top)
	_header_lbl.size = Vector2(cw_map - close_w - 14.0, 38.0)
	_sub_lbl.add_theme_font_size_override("font_size", 17 if narrow else 18)
	_sub_lbl.position = Vector2(inner_x, inner_top + 40.0)
	_sub_lbl.size = Vector2(cw_map - close_w - 14.0, 28.0)
	_close_btn.position = Vector2(inner_x + cw_map - close_w, inner_top + 2.0)
	_close_btn.size = Vector2(close_w, close_h)

	var div_y := inner_top + header_h + div_gap_top
	_header_divider.position = Vector2(inner_x, div_y)
	_header_divider.size = Vector2(cw_map, div_h)

	var map_top := div_y + div_h + div_gap_bot
	_canvas.position = Vector2(inner_x, map_top)
	_canvas.size = Vector2(cw_map, map_h)

	var bezel_pad := 4.0
	_map_bezel.position = Vector2(inner_x - bezel_pad, map_top - bezel_pad)
	_map_bezel.size = Vector2(cw_map + bezel_pad * 2.0, map_h + bezel_pad * 2.0)
	_map_bezel.queue_redraw()

	var card_top := map_top + map_h + map_card_gap
	_preview_card.position = Vector2(inner_x, card_top)
	_preview_card.size = Vector2(cw_map, card_h)

	# Safe padding L/R >= 36px clearing title_sub_plaque chamfered corners & rivets.
	var card_pad_x := 36.0
	var btn_h := 70.0
	var btn_w := 150.0 if narrow else 200.0
	var inner_gap := 14.0 if narrow else 22.0
	var text_w := maxf(140.0, cw_map - card_pad_x * 2.0 - btn_w - inner_gap)

	_preview_title.add_theme_font_size_override("font_size", 22 if narrow else 25)
	_preview_title.position = Vector2(card_pad_x, 22.0)
	_preview_title.size = Vector2(text_w, 36.0)
	_preview_meta.add_theme_font_size_override("font_size", 17 if narrow else 18)
	_preview_meta.position = Vector2(card_pad_x, 60.0)
	_preview_meta.size = Vector2(text_w, 28.0)
	_preview_desc.add_theme_font_size_override("font_size", 17 if narrow else 18)
	_preview_desc.position = Vector2(card_pad_x, 94.0)
	_preview_desc.size = Vector2(text_w, maxf(48.0, card_h - 114.0))

	_go_btn.add_theme_font_size_override("font_size", 19 if narrow else 21)
	_go_btn.position = Vector2(cw_map - card_pad_x - btn_w, (card_h - btn_h) * 0.5)
	_go_btn.size = Vector2(btn_w, btn_h)

	_canvas.queue_redraw()
	if is_instance_valid(_pulse_layer):
		_pulse_layer.queue_redraw()


func _on_close_pressed() -> void:
	close_requested.emit()


func _on_go_pressed() -> void:
	if _selected_idx >= 0 and _selected_idx < _nodes.size():
		node_selected.emit(_node_target_id(_nodes[_selected_idx]))


func _on_canvas_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var pressed := false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (event as InputEventMouseButton).position
		pressed = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pos = (event as InputEventScreenTouch).position
		pressed = true
	if not pressed:
		return
	var cw := _canvas.size.x
	var ch := _canvas.size.y
	var hit_i := -1
	var best_d := 56.0
	for i in _nodes.size():
		var np := Vector2(float(_nodes[i].get("x", 0.5)) * cw, float(_nodes[i].get("y", 0.5)) * ch)
		var d := np.distance_to(pos)
		if d < best_d:
			best_d = d
			hit_i = i
	if hit_i >= 0:
		_selected_idx = hit_i
		_update_preview_card()
		_canvas.queue_redraw()
		if is_instance_valid(_pulse_layer):
			_pulse_layer.queue_redraw()
		accept_event()


func _update_preview_card() -> void:
	if _selected_idx < 0 or _selected_idx >= _nodes.size():
		_preview_title.text = "—"
		_preview_meta.text = ""
		_preview_desc.text = ""
		return
	var nd: Dictionary = _nodes[_selected_idx]
	var is_evac := bool(nd.get("is_evac", false))
	var is_cur := _is_current_node(nd)
	_preview_title.text = _node_title(nd)
	var c_got := int(nd.get("clues_found", 0))
	var c_tot := int(nd.get("clues_total", 0))
	var danger := int(nd.get("danger", 0))
	var t_min := int(nd.get("travel_min", 15))
	var tags: Array[String] = []
	if is_cur:
		tags.append("当前位置")
	elif is_evac:
		tags.append("撤离撤出点")
	else:
		tags.append("耗时 %d 分钟" % t_min)
	if c_tot > 0:
		tags.append("线索 %d/%d" % [c_got, c_tot])
	if danger > 0:
		tags.append("危险度 %s" % ("!".repeat(mini(danger, 3))))
	_preview_meta.text = "  ·  ".join(tags)
	_preview_meta.add_theme_color_override("font_color", SEA_GLASS if is_evac else (Color("#d48078") if danger >= 2 else BRASS_ANTIQUE))
	_preview_desc.text = str(nd.get("desc", "点击前往探索该区域，使用提灯与检定搜寻暗藏线索。"))

	_go_btn.text = "当前所在" if is_cur else ("立即撤离" if is_evac else "前往调查")
	var foil_ov := _go_btn.get_node_or_null("_FoilOverlay") as CanvasItem
	if is_cur:
		_apply_states(_go_btn, _go_states_cur)
		_go_btn.add_theme_color_override("font_color", Color("#c8bfb2"))
		_go_btn.add_theme_color_override("font_hover_color", Color("#dcd4c8"))
		if foil_ov != null:
			foil_ov.visible = false
	else:
		_apply_states(_go_btn, _go_states_nav)
		_go_btn.add_theme_color_override("font_color", Color("#fff4e2"))
		_go_btn.add_theme_color_override("font_hover_color", Color("#fffaf0"))
		if foil_ov != null:
			foil_ov.visible = true


func _draw_map_bezel() -> void:
	if not is_instance_valid(_map_bezel):
		return
	var w := _map_bezel.size.x
	var h := _map_bezel.size.y
	if w < 16.0 or h < 16.0:
		return
	# Crisp recessed obsidian groove + double antique-brass bezel framing the vivid chart.
	_map_bezel.draw_rect(Rect2(Vector2(1.0, 1.0), Vector2(w - 2.0, h - 2.0)), Color("#0f0d15"), false, 4.0)
	_map_bezel.draw_rect(Rect2(Vector2(0.5, 0.5), Vector2(w - 1.0, h - 1.0)), Color(BRASS_ANTIQUE.r, BRASS_ANTIQUE.g, BRASS_ANTIQUE.b, 0.90), false, 2.0)
	_map_bezel.draw_rect(Rect2(Vector2(4.0, 4.0), Vector2(w - 8.0, h - 8.0)), Color(BRASS_BRIGHT.r, BRASS_BRIGHT.g, BRASS_BRIGHT.b, 0.44), false, 1.0)


func _draw_map() -> void:
	var w := _canvas.size.x
	var h := _canvas.size.y
	if w < 10.0 or h < 10.0:
		return
	var c := _canvas
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color("#0d0c12"), true)

	# 1. Full vivid 2K hand-drawn parchment map (aspect-preserved cover crop) OR antique blueprint fallback.
	if _map_tex != null:
		var tex_sz := _map_tex.get_size()
		var dst_aspect := w / maxf(h, 1.0)
		var src_aspect := tex_sz.x / maxf(tex_sz.y, 1.0)
		var src_rect := Rect2(Vector2.ZERO, tex_sz)
		if src_aspect > dst_aspect:
			var crop_w := tex_sz.y * dst_aspect
			src_rect = Rect2((tex_sz.x - crop_w) * 0.5, 0.0, crop_w, tex_sz.y)
		elif src_aspect < dst_aspect:
			var crop_h := tex_sz.x / dst_aspect
			src_rect = Rect2(0.0, (tex_sz.y - crop_h) * 0.5, tex_sz.x, crop_h)
		c.draw_texture_rect_region(_map_tex, Rect2(Vector2.ZERO, Vector2(w, h)), src_rect, Color(1.0, 0.98, 0.94, 1.0))
	else:
		var grid_col := Color(0.78, 0.65, 0.40, 0.14)
		var fine_col := Color(0.30, 0.66, 0.59, 0.08)
		for gx in range(1, 12):
			var px := (float(gx) / 12.0) * w
			c.draw_line(Vector2(px, 0), Vector2(px, h), fine_col if gx % 2 != 0 else grid_col, 1.0)
		for gy in range(1, 10):
			var py := (float(gy) / 10.0) * h
			c.draw_line(Vector2(0, py), Vector2(w, py), fine_col if gy % 2 != 0 else grid_col, 1.0)
		var chart_c := Vector2(w * 0.52, h * 0.54)
		for ri in [0.22, 0.38, 0.54, 0.72]:
			c.draw_arc(chart_c, minf(w, h) * ri, 0.0, TAU, 48, Color(0.78, 0.65, 0.40, 0.12), 1.2, true)
		var wave_pts := PackedVector2Array()
		for i in 32:
			var t := float(i) / 31.0
			wave_pts.append(Vector2(t * w, h * 0.72 + sin(t * 7.5 + 0.6) * 28.0 + cos(t * 15.0) * 10.0))
		for i in range(wave_pts.size() - 1):
			c.draw_line(wave_pts[i], wave_pts[i + 1], Color(SEA_GLASS.r, SEA_GLASS.g, SEA_GLASS.b, 0.28), 1.8, true)
		_draw_compass_rose(c, Vector2(w * 0.11, h * 0.84), minf(w, h) * 0.095)

	# 2. Dashed ink travel routes between connected nodes.
	var node_map: Dictionary = {}
	for i in _nodes.size():
		var nd: Dictionary = _nodes[i]
		node_map[str(nd.get("id", ""))] = Vector2(float(nd.get("x", 0.5)) * w, float(nd.get("y", 0.5)) * h)
	for i in _nodes.size():
		var nd: Dictionary = _nodes[i]
		var p0: Vector2 = node_map[str(nd.get("id", ""))]
		var links: Variant = nd.get("links", [])
		if links is Array:
			for lk: Variant in links as Array:
				var lid := str(lk)
				if node_map.has(lid):
					var p1: Vector2 = node_map[lid]
					var is_evac_path := bool(nd.get("is_evac", false))
					var lcol := Color(SEA_GLASS.r, SEA_GLASS.g, SEA_GLASS.b, 0.70) if is_evac_path else Color(BRASS_ANTIQUE.r, BRASS_ANTIQUE.g, BRASS_ANTIQUE.b, 0.56)
					_draw_dashed_curve(c, p0, p1, lcol, 1.8)

	# 3. Sleek cartographer pins (pulse rings drawn on dedicated _pulse_layer to avoid redrawing 2K map at 60Hz).
	var font := _font_body if _font_body != null else ThemeDB.fallback_font

	for i in _nodes.size():
		var nd: Dictionary = _nodes[i]
		var pos := Vector2(float(nd.get("x", 0.5)) * w, float(nd.get("y", 0.5)) * h)
		var is_cur := _is_current_node(nd)
		var is_sel := (i == _selected_idx)
		var is_evac := bool(nd.get("is_evac", false))
		var danger := int(nd.get("danger", 0))

		# Delicate 4-tick brass surveyor reticle on active/selected coordinate (static).
		if is_cur or is_sel:
			var ring_col := BRASS_BRIGHT if is_cur else BRASS_ANTIQUE
			for k in 4:
				var ang := float(k) * PI * 0.5
				var d := Vector2(cos(ang), sin(ang))
				c.draw_line(pos + d * 17.5, pos + d * 22.5, Color(ring_col.r, ring_col.g, ring_col.b, 0.78), 1.2, true)

		# Sleek enamel pin medallion + soft contact shadow.
		var pin_r := 14.0 if (is_cur or is_sel) else 12.5
		c.draw_circle(pos + Vector2(0.0, 2.5), pin_r + 1.5, Color(0.03, 0.02, 0.04, 0.62))
		var pin_col := SEA_GLASS_DEEP if is_evac else (LACQUER_CRIMSON if danger >= 2 else (Color("#846634") if is_cur else Color("#1c1925")))
		var rim_col := SEA_GLASS if is_evac else (LACQUER_MUTED_RIM if danger >= 2 else (BRASS_BRIGHT if is_cur else BRASS_ANTIQUE))
		c.draw_circle(pos, pin_r, pin_col)
		c.draw_arc(pos, pin_r, 0.0, TAU, 24, rim_col, 1.8, true)
		c.draw_arc(pos, pin_r - 2.6, 0.0, TAU, 24, Color(0.06, 0.05, 0.08, 0.52), 1.0, true)
		c.draw_circle(pos, 4.4, VELLUM_WARM if is_cur else rim_col)
		c.draw_circle(pos + Vector2(-4.0, -4.0), 1.5, Color(1.0, 0.98, 0.90, 0.28))

		# Compact oxblood/brass danger pip upper-right.
		if danger > 0 and not is_evac:
			var dp := pos + Vector2(11.5, -11.5)
			var pip := PackedVector2Array([dp + Vector2(0, -7), dp + Vector2(7, 0), dp + Vector2(0, 7), dp + Vector2(-7, 0)])
			c.draw_colored_polygon(pip, LACQUER_CRIMSON)
			for s in 4:
				c.draw_line(pip[s], pip[(s + 1) % 4], Color(BRASS_ANTIQUE.r, BRASS_ANTIQUE.g, BRASS_ANTIQUE.b, 0.85), 1.0, true)
			if font != null:
				c.draw_string(font, dp + Vector2(-4.0, 4.2), "!", HORIZONTAL_ALIGNMENT_CENTER, 8.0, 12, VELLUM_WARM)

	# Pass 2: tactile antique-brass/lacquer map tags with subtle pointer notch & drop shadow.
	if font != null:
		for i in _nodes.size():
			var nd: Dictionary = _nodes[i]
			var pos := Vector2(float(nd.get("x", 0.5)) * w, float(nd.get("y", 0.5)) * h)
			var is_cur := _is_current_node(nd)
			var is_sel := (i == _selected_idx)
			var is_evac := bool(nd.get("is_evac", false))
			var danger := int(nd.get("danger", 0))
			var lbl := _node_title(nd)
			var c_tot := int(nd.get("clues_total", 0))
			var c_got := int(nd.get("clues_found", 0))
			var cap := ("%s %d/%d" % [lbl, c_got, c_tot]) if c_tot > 0 else lbl
			var fsz := 16 if w < 460.0 else 17
			var tsz := font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
			var tag_w := tsz.x + 24.0
			var tag_h := 28.0
			var place_above := (pos.y > h - 62.0)
			var raw_x := pos.x - tag_w * 0.5
			var tag_x := clampf(raw_x, 8.0, maxf(8.0, w - tag_w - 8.0))
			var tag_y := (pos.y - 22.0 - tag_h) if place_above else (pos.y + 22.0)
			var br := Rect2(tag_x, tag_y, tag_w, tag_h)
			var notch_x := clampf(pos.x, tag_x + 10.0, tag_x + tag_w - 10.0)
			var border_col := BRASS_BRIGHT if is_sel else BRASS_ANTIQUE
			var accent_pip := SEA_GLASS if is_evac else (LACQUER_CRIMSON if danger >= 2 else (BRASS_BRIGHT if is_cur else Color(BRASS_ANTIQUE.r, BRASS_ANTIQUE.g, BRASS_ANTIQUE.b, 0.55)))

			# Soft contact shadow beneath tag.
			c.draw_rect(Rect2(br.position + Vector2(0.0, 2.5), br.size), Color(0.02, 0.015, 0.03, 0.70), true)
			# Lacquer obsidian substrate.
			c.draw_rect(br, TAG_BG, true)
			# Subtle inner top bevel sheen.
			c.draw_line(br.position + Vector2(2, 1.5), Vector2(br.end.x - 2, br.position.y + 1.5), Color(0.90, 0.80, 0.58, 0.14), 1.0)
			# Crisp antique-brass 1px border.
			c.draw_rect(br, border_col, false, 1.0)
			# Subtle inner status tick (no flat neon cyan border!).
			c.draw_rect(Rect2(br.position.x + 3.0, br.position.y + 6.0, 2.5, br.size.y - 12.0), accent_pip, true)

			# Subtle brass-trimmed pointer notch pointing directly toward the pin coordinate.
			if place_above:
				var tip := Vector2(notch_x, br.end.y + 5.5)
				var nl := Vector2(notch_x - 5.0, br.end.y - 0.5)
				var nr := Vector2(notch_x + 5.0, br.end.y - 0.5)
				c.draw_colored_polygon(PackedVector2Array([nl, nr, tip]), TAG_BG)
				c.draw_line(nl, tip, border_col, 1.0, true)
				c.draw_line(nr, tip, border_col, 1.0, true)
			else:
				var tip := Vector2(notch_x, br.position.y - 5.5)
				var nl := Vector2(notch_x - 5.0, br.position.y + 0.5)
				var nr := Vector2(notch_x + 5.0, br.position.y + 0.5)
				c.draw_colored_polygon(PackedVector2Array([nl, nr, tip]), TAG_BG)
				c.draw_line(nl, tip, border_col, 1.0, true)
				c.draw_line(nr, tip, border_col, 1.0, true)

			# Crisp serif/sans parchment label.
			var tx := br.position.x + 12.0
			var ty := br.position.y + br.size.y * 0.5 + float(fsz) * 0.34
			c.draw_string(font, Vector2(tx, ty + 1.0), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.03, 0.02, 0.04, 0.85))
			c.draw_string(font, Vector2(tx, ty), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, VELLUM_WARM)


func _draw_pulse_rings() -> void:
	if not is_instance_valid(_pulse_layer):
		return
	var w := _pulse_layer.size.x
	var h := _pulse_layer.size.y
	if w < 10.0 or h < 10.0:
		return
	var pulse := 0.5 + 0.5 * sin(_time_sec * 3.6)
	for i in _nodes.size():
		var nd: Dictionary = _nodes[i]
		var is_cur := _is_current_node(nd)
		var is_sel := (i == _selected_idx)
		var is_evac := bool(nd.get("is_evac", false))
		if not (is_evac or is_cur or is_sel):
			continue
		var pos := Vector2(float(nd.get("x", 0.5)) * w, float(nd.get("y", 0.5)) * h)
		if is_evac:
			var ea := 0.36 + 0.24 * (1.0 - pulse)
			_pulse_layer.draw_arc(pos, 20.0 + pulse * 6.5, 0.0, TAU, 32, Color(SEA_GLASS.r, SEA_GLASS.g, SEA_GLASS.b, ea), 1.8, true)
		if is_cur or is_sel:
			var ring_col := BRASS_BRIGHT if is_cur else BRASS_ANTIQUE
			var ra := 0.38 + 0.28 * (1.0 - pulse)
			_pulse_layer.draw_arc(pos, 22.0 + pulse * 7.5, 0.0, TAU, 32, Color(ring_col.r, ring_col.g, ring_col.b, ra), 1.8, true)


func _draw_dashed_curve(c: CanvasItem, p0: Vector2, p1: Vector2, col: Color, width: float) -> void:
	var mid := (p0 + p1) * 0.5 + Vector2(-(p1 - p0).y, (p1 - p0).x).normalized() * 18.0
	var steps := 24
	for s in range(0, steps, 2):
		var t0 := float(s) / float(steps)
		var t1 := float(s + 1) / float(steps)
		var a := p0.lerp(mid, t0).lerp(mid.lerp(p1, t0), t0)
		var b := p0.lerp(mid, t1).lerp(mid.lerp(p1, t1), t1)
		c.draw_line(a, b, col, width, true)


func _draw_compass_rose(c: CanvasItem, center: Vector2, r: float) -> void:
	var brass := Color(BRASS_ANTIQUE.r, BRASS_ANTIQUE.g, BRASS_ANTIQUE.b, 0.55)
	c.draw_arc(center, r, 0.0, TAU, 36, brass, 1.4, true)
	c.draw_arc(center, r * 0.78, 0.0, TAU, 28, Color(brass.r, brass.g, brass.b, 0.30), 1.0, true)
	for i in 4:
		var ang := float(i) * PI * 0.5 - PI * 0.5
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x)
		var tri := PackedVector2Array([center + dir * r * 1.08, center + perp * r * 0.16, center - perp * r * 0.16])
		c.draw_colored_polygon(tri, Color("#c8a566aa") if i == 0 else Color("#8f744478"))
	if _font_disp != null:
		c.draw_string(_font_disp, center + Vector2(-7, -r * 1.16), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, BRASS_BRIGHT)


func _node_title(nd: Dictionary) -> String:
	var n := str(nd.get("name", "")).strip_edges()
	if not n.is_empty():
		return n
	var lbl := str(nd.get("label", "")).strip_edges()
	if not lbl.is_empty():
		return lbl
	return _node_target_id(nd)


func _node_target_id(nd: Dictionary) -> String:
	var sid := str(nd.get("scene_id", "")).strip_edges()
	if not sid.is_empty():
		return sid
	return str(nd.get("id", "")).strip_edges()


func _is_current_node(nd: Dictionary) -> bool:
	if _current_scene_id.is_empty():
		return false
	return _node_target_id(nd) == _current_scene_id or str(nd.get("id", "")) == _current_scene_id


static func _try_load_map_texture(case_id: String) -> Texture2D:
	if case_id.is_empty():
		return null
	if _map_tex_cache.has(case_id):
		_map_tex_order.erase(case_id)
		_map_tex_order.append(case_id)
		return _map_tex_cache[case_id] as Texture2D
	var stems: Array[String] = [case_id]
	var alias := str(MAP_ALIASES.get(case_id, ""))
	if not alias.is_empty() and alias != case_id:
		stems.append(alias)
	for stem: String in stems:
		if _map_tex_cache.has(stem):
			var cached := _map_tex_cache[stem] as Texture2D
			_map_tex_cache[case_id] = cached
			_map_tex_order.erase(stem)
			_map_tex_order.append(stem)
			return cached
		for p: String in ["res://art/map_%s.jpg" % stem, "res://art/map_%s.png" % stem]:
			if FileAccess.file_exists(p):
				var bytes := FileAccess.get_file_as_bytes(p)
				var img := Image.new()
				var err := img.load_jpg_from_buffer(bytes) if p.ends_with(".jpg") else img.load_png_from_buffer(bytes)
				if err == OK and not img.is_empty():
					var tex := ImageTexture.create_from_image(img)
					while _map_tex_order.size() >= MAP_CACHE_MAX:
						var oldest: String = _map_tex_order.pop_front()
						_map_tex_cache.erase(oldest)
					_map_tex_cache[case_id] = tex
					_map_tex_order.append(case_id)
					if stem != case_id:
						_map_tex_cache[stem] = tex
					return tex
	return null


static func clear_map_cache() -> void:
	_map_tex_cache.clear()
	_map_tex_order.clear()


func _case_title_hint(cid: String) -> String:
	match cid:
		"reef_oath": return "暗礁之下"
		"black_goat_sanatorium": return "黑山羊之院"
		"thirteenth_bell": return "第十三声钟"
		"bulltown_revolver": return "公牛镇左轮"
		"beneath_ground": return "地底秘径"
		"night_ferry": return "夜渡船影"
		"glass_negative": return "玻璃底片"
		"quiet_ward": return "静寂病房"
		"zero_echo": return "零号回声"
		"last_signal": return "最后电波"
		_: return "调查档案"
