class_name HotspotLayer
extends Control
## Interactive scene investigation hotspots overlay (AAA Dark-Gothic Archival Edition).
## Transparent mouse_filter=PASS layer over 2K scene artwork with pulsing antique-brass
## gothic reticle rings (48px visual / 72px touch target), crisp obsidian-brass floating tags,
## and a tactile modal_folio_frame inspection card with forged nav_deduce medallion & gunmetal CTA.

signal hotspot_inspected(hs: Dictionary)

const RETICLE_TOUCH_PX := 72.0
const RETICLE_VISUAL_PX := 48.0

var _serif: Font = null
var _sans: Font = null

var _hotspots: Array[Dictionary] = []
var _discovered: Dictionary = {}
var _owned_tags: Dictionary = {}
var _nodes: Array[Dictionary] = []
var _pulse_time: float = 0.0
var _fx_source: Object = null
var _audio_source: Object = null

var _card_scrim: ColorRect = null
var _card_root: Control = null
var _card_title: Label = null
var _card_badge: Label = null
var _card_badge_icon: TextureRect = null
var _card_desc: Label = null
var _card_clue_wrap: PanelContainer = null
var _card_clue_sb: StyleBoxFlat = null
var _card_clue_rail: ColorRect = null
var _card_clue: Label = null
var _card_close_btn: Button = null
var _card_margin: MarginContainer = null
var _card_vbox: VBoxContainer = null
var _card_tween: Tween = null
var _active_hs: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	_serif = UiThemeBuilder.load_font("res://art/display.otf")
	_sans = UiThemeBuilder.load_font("res://art/interface.otf")
	resized.connect(_layout_hotspots)
	_build_inspection_card()
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if not is_visible_in_tree():
			hide_card()
			set_process(false)
		elif not _hotspots.is_empty() and DisplayServer.get_name() != "headless":
			set_process(true)
			queue_redraw()


func _exit_tree() -> void:
	if _card_tween != null and _card_tween.is_valid():
		_card_tween.kill()
	_card_tween = null
	if is_instance_valid(_card_root):
		UiMotion.kill_motion(_card_root)
	set_process(false)


func bind_fx_audio(fx: Object, audio: Object) -> void:
	_fx_source = fx
	_audio_source = audio


func load_hotspots(hotspots_arr: Array, discovered_ids: Array = [], owned_tool_tags: Array = []) -> void:
	_clear_reticles()
	hide_card()
	_hotspots.clear()
	_discovered.clear()
	_owned_tags.clear()

	for d_id: Variant in discovered_ids:
		_discovered[str(d_id)] = true
	for t: Variant in owned_tool_tags:
		_owned_tags[str(t).strip_edges()] = true

	for raw: Variant in hotspots_arr:
		if not (raw is Dictionary):
			continue
		var hs := (raw as Dictionary).duplicate(true)
		var hid := str(hs.get("id", "")).strip_edges()
		if hid.is_empty():
			continue
		_hotspots.append(hs)
		_spawn_reticle(hs)

	_layout_hotspots()
	var active := not _hotspots.is_empty()
	visible = active
	set_process(active and is_visible_in_tree() and DisplayServer.get_name() != "headless")
	queue_redraw()


func clear_hotspots() -> void:
	_clear_reticles()
	hide_card()
	_hotspots.clear()
	visible = false
	set_process(false)
	queue_redraw()


func is_card_open() -> bool:
	return is_instance_valid(_card_root) and _card_root.visible


func hide_card() -> void:
	if _card_tween != null and _card_tween.is_valid():
		_card_tween.kill()
	_card_tween = null
	if is_instance_valid(_card_root):
		UiMotion.kill_motion(_card_root)
		_card_root.visible = false
		_card_root.scale = Vector2.ONE
		_card_root.modulate = Color.WHITE
	if is_instance_valid(_card_scrim):
		_card_scrim.visible = false
		_card_scrim.modulate = Color.WHITE
	for entry: Dictionary in _nodes:
		var tag := entry.get("tag") as PanelContainer
		if is_instance_valid(tag):
			tag.visible = bool(entry.get("has_label", false))
	_active_hs = {}


func get_hotspot_count() -> int:
	return _hotspots.size()


func _process(delta: float) -> void:
	if _hotspots.is_empty() or not visible:
		set_process(false)
		return
	_pulse_time += minf(delta, 0.05)
	queue_redraw()


func _clear_reticles() -> void:
	for entry: Dictionary in _nodes:
		var btn: Variant = entry.get("btn")
		if is_instance_valid(btn as Object):
			var btn_node := btn as Node
			if btn_node.get_parent() != null:
				btn_node.get_parent().remove_child(btn_node)
			btn_node.queue_free()
		var tag: Variant = entry.get("tag")
		if is_instance_valid(tag as Object):
			var tag_node := tag as Node
			if tag_node.get_parent() != null:
				tag_node.get_parent().remove_child(tag_node)
			tag_node.queue_free()
	_nodes.clear()


func _has_required_tool(hs: Dictionary) -> bool:
	var req := str(hs.get("requires_tool_tag", "")).strip_edges()
	if req.is_empty():
		return true
	return _owned_tags.has(req)


func _spawn_reticle(hs: Dictionary) -> void:
	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(RETICLE_TOUCH_PX, RETICLE_TOUCH_PX)
	btn.size = Vector2(RETICLE_TOUCH_PX, RETICLE_TOUCH_PX)
	var empty_sb := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_sb)
	btn.add_theme_stylebox_override("hover", empty_sb)
	btn.add_theme_stylebox_override("pressed", empty_sb)
	btn.add_theme_stylebox_override("focus", empty_sb)
	btn.pressed.connect(_on_hotspot_pressed.bind(hs))
	add_child(btn)

	# Crisp obsidian-brass floating tag (zero mud over bright or busy scene art!)
	var lbl_text := str(hs.get("label", "")).strip_edges()
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.visible = not lbl_text.is_empty()
	var tag_sb := StyleBoxFlat.new()
	tag_sb.bg_color = Color(0.055, 0.047, 0.078, 0.90)
	tag_sb.border_color = Color("#c8a566a8")
	tag_sb.set_border_width_all(1)
	tag_sb.set_corner_radius_all(3)
	tag_sb.content_margin_left = 10.0
	tag_sb.content_margin_right = 10.0
	tag_sb.content_margin_top = 3.0
	tag_sb.content_margin_bottom = 3.0
	tag_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	tag_sb.shadow_size = 5
	tag_sb.shadow_offset = Vector2(0.0, 2.0)
	tag.add_theme_stylebox_override("panel", tag_sb)

	var lbl := Label.new()
	lbl.text = lbl_text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _sans != null:
		lbl.add_theme_font_override("font", _sans)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.015, 0.03, 0.90))
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	tag.add_child(lbl)
	add_child(tag)

	_nodes.append({"hs": hs, "btn": btn, "tag": tag, "tag_sb": tag_sb, "lbl": lbl, "has_label": not lbl_text.is_empty()})


func _refresh_tag_styles() -> void:
	for entry: Dictionary in _nodes:
		var hs: Dictionary = entry["hs"]
		var tag_sb := entry.get("tag_sb") as StyleBoxFlat
		var lbl := entry.get("lbl") as Label
		if tag_sb == null or not is_instance_valid(lbl):
			continue
		var hid := str(hs.get("id", ""))
		var done := _discovered.has(hid)
		var req := str(hs.get("requires_tool_tag", "")).strip_edges()
		var has_tool := _has_required_tool(hs)
		if done:
			tag_sb.border_color = Color("#5ec49999")
			lbl.add_theme_color_override("font_color", Color("#b8ecd3"))
		elif not req.is_empty() and has_tool:
			tag_sb.border_color = Color("#e8c468cc")
			lbl.add_theme_color_override("font_color", Color("#fff0c6"))
		elif not req.is_empty() and not has_tool:
			tag_sb.border_color = Color("#b85864aa")
			lbl.add_theme_color_override("font_color", Color("#f2bcc0"))
		else:
			tag_sb.border_color = Color("#c8a566a8")
			lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)


func _layout_hotspots() -> void:
	if size.x <= 8.0 or size.y <= 8.0:
		return
	var insets := UiThemeBuilder.safe_insets(self, float(UiThemeBuilder.SAFE_BOTTOM_MIN), 10.0)
	var min_x := maxf(10.0, float(insets.get("left", 10.0)))
	var max_x := maxf(min_x + 40.0, size.x - maxf(10.0, float(insets.get("right", 10.0))))
	var min_y := maxf(10.0, maxf(float(insets.get("top", 0.0)) + 10.0, size.y * 0.11))
	var max_y := maxf(min_y + 40.0, size.y - maxf(10.0, float(insets.get("bottom", 10.0))))

	var reticle_rects: Array[Rect2] = []
	var tag_items: Array[Dictionary] = []

	for entry: Dictionary in _nodes:
		var hs: Dictionary = entry["hs"]
		var btn := entry["btn"] as Button
		if not is_instance_valid(btn):
			continue
		var nx := clampf(float(hs.get("x", 0.5)), 0.08, 0.92)
		var ny := clampf(float(hs.get("y", 0.38)), 0.12, 0.78)
		var cx := size.x * nx
		var cy := size.y * ny
		btn.position = Vector2(cx - RETICLE_TOUCH_PX * 0.5, cy - RETICLE_TOUCH_PX * 0.5)
		reticle_rects.append(Rect2(cx - RETICLE_VISUAL_PX * 0.5 - 4.0, cy - RETICLE_VISUAL_PX * 0.5 - 4.0, RETICLE_VISUAL_PX + 8.0, RETICLE_VISUAL_PX + 8.0))

		var tag := entry.get("tag") as PanelContainer
		if is_instance_valid(tag) and bool(entry.get("has_label", false)):
			var tsz := tag.get_combined_minimum_size()
			tag.size = tsz
			tag_items.append({
				"tag": tag,
				"cx": cx,
				"cy": cy,
				"size": tsz,
				"rect": Rect2(Vector2.ZERO, tsz),
			})

	# Smart anti-collision placement for nearby hotspot floating tags (zero label overlap!)
	var gap := 8.0
	var pad_rect := 6.0
	var placed_rects: Array[Rect2] = []
	for item: Dictionary in tag_items:
		var cx: float = float(item["cx"])
		var cy: float = float(item["cy"])
		var tsz: Vector2 = item["size"]
		var half_r := RETICLE_VISUAL_PX * 0.5
		var candidates := [
			Vector2(cx - tsz.x * 0.5, cy + half_r + gap),
			Vector2(cx - tsz.x * 0.5, cy - half_r - tsz.y - gap),
			Vector2(cx + half_r + gap + 2.0, cy - tsz.y * 0.5),
			Vector2(cx - half_r - tsz.x - gap - 2.0, cy - tsz.y * 0.5),
			Vector2(cx - tsz.x * 0.5, cy + half_r + gap + tsz.y + gap),
			Vector2(cx - tsz.x * 0.5, cy - half_r - tsz.y * 2.0 - gap * 2.0),
		]
		var chosen := _clamp_tag_pos(candidates[0], tsz, min_x, max_x, min_y, max_y)
		var best_score := 1e12
		for cand: Vector2 in candidates:
			var p := _clamp_tag_pos(cand, tsz, min_x, max_x, min_y, max_y)
			var r := Rect2(p, tsz).grow(pad_rect * 0.5)
			var score := 0.0
			for pr: Rect2 in placed_rects:
				if r.intersects(pr):
					var ov := r.intersection(pr)
					score += ov.get_area() * 10.0 + 5000.0
			for rr: Rect2 in reticle_rects:
				if r.intersects(rr):
					var ov_r := r.intersection(rr)
					score += ov_r.get_area() * 4.0 + 800.0
			score += p.distance_to(cand) * 0.5
			if score < best_score:
				best_score = score
				chosen = p
			if score <= 0.1:
				break
		var final_rect := Rect2(chosen, tsz)
		item["rect"] = final_rect
		placed_rects.append(final_rect.grow(pad_rect * 0.5))

	# Pairwise relaxation passes to separate any stubborn dense clusters cleanly
	var n := tag_items.size()
	for _pass in 6:
		var moved := false
		for i in n:
			var ri: Rect2 = tag_items[i]["rect"]
			for j in range(i + 1, n):
				var rj: Rect2 = tag_items[j]["rect"]
				var gi := ri.grow(pad_rect * 0.5)
				var gj := rj.grow(pad_rect * 0.5)
				if not gi.intersects(gj):
					continue
				var ov := gi.intersection(gj)
				var ci := ri.get_center()
				var cj := rj.get_center()
				if ov.size.y <= ov.size.x * 1.4:
					var push_y := ov.size.y * 0.5 + 2.0
					if ci.y <= cj.y:
						ri.position.y -= push_y
						rj.position.y += push_y
					else:
						ri.position.y += push_y
						rj.position.y -= push_y
				else:
					var push_x := ov.size.x * 0.5 + 2.0
					if ci.x <= cj.x:
						ri.position.x -= push_x
						rj.position.x += push_x
					else:
						ri.position.x += push_x
						rj.position.x -= push_x
				ri.position = _clamp_tag_pos(ri.position, ri.size, min_x, max_x, min_y, max_y)
				rj.position = _clamp_tag_pos(rj.position, rj.size, min_x, max_x, min_y, max_y)
				tag_items[i]["rect"] = ri
				tag_items[j]["rect"] = rj
				moved = true
		if not moved:
			break

	for item: Dictionary in tag_items:
		var tag := item["tag"] as PanelContainer
		var r: Rect2 = item["rect"]
		tag.position = Vector2(roundf(r.position.x), roundf(r.position.y))
		tag.visible = not is_card_open()

	_refresh_tag_styles()
	if is_instance_valid(_card_root) and _card_root.visible:
		_layout_card()
	queue_redraw()


func _clamp_tag_pos(pos: Vector2, tsz: Vector2, min_x: float, max_x: float, min_y: float, max_y: float) -> Vector2:
	return Vector2(
		clampf(pos.x, min_x, maxf(min_x, max_x - tsz.x)),
		clampf(pos.y, min_y, maxf(min_y, max_y - tsz.y))
	)


func _draw() -> void:
	if _hotspots.is_empty():
		return
	for i in _nodes.size():
		var entry: Dictionary = _nodes[i]
		var hs: Dictionary = entry["hs"]
		var btn := entry["btn"] as Button
		if not is_instance_valid(btn):
			continue
		var hid := str(hs.get("id", ""))
		var done := _discovered.has(hid)
		var req := str(hs.get("requires_tool_tag", "")).strip_edges()
		var has_tool := _has_required_tool(hs)
		var center := btn.position + Vector2(RETICLE_TOUCH_PX * 0.5, RETICLE_TOUCH_PX * 0.5)
		var phase := _pulse_time * 2.4 + float(i) * 1.1
		var pulse := 0.5 + 0.5 * sin(phase)

		var main_col := Color("#d4af68") # Antique brass
		if done:
			main_col = Color("#6ad1a1") # Emerald inspected
		elif not req.is_empty() and has_tool:
			main_col = Color("#f6c852") # Glowing amber tool match
		elif not req.is_empty() and not has_tool:
			main_col = Color("#b85864") # Muted crimson tool needed

		# Soft dark shadow halo + obsidian backing disk for contrast over bright sky/CG
		draw_circle(center + Vector2(0.0, 2.0), RETICLE_VISUAL_PX * 0.60, Color(0.015, 0.012, 0.024, 0.36))
		draw_circle(center, RETICLE_VISUAL_PX * 0.54, Color(0.04, 0.032, 0.056, 0.68))

		# Expanding pulse ripple (stops pulsing once inspected)
		if not done:
			var r_wave := RETICLE_VISUAL_PX * (0.48 + pulse * 0.30)
			var w_col := Color(main_col.r, main_col.g, main_col.b, (1.0 - pulse) * 0.56)
			draw_arc(center, r_wave, 0.0, TAU, 36, w_col, 2.0, true)

		# Sculpted antique-brass outer ring + recessed inner bezel
		var r_out := RETICLE_VISUAL_PX * 0.47
		var r_in := RETICLE_VISUAL_PX * 0.34
		draw_arc(center, r_out, 0.0, TAU, 36, Color(main_col.r, main_col.g, main_col.b, 0.96), 2.5, true)
		draw_arc(center, r_in, 0.0, TAU, 28, Color(main_col.r, main_col.g, main_col.b, 0.58), 1.4, true)

		# Rotating 4 cardinal compass notches
		var rot := _pulse_time * 0.42 + float(i) * 0.6 if not done else 0.0
		for k in 4:
			var ang := rot + float(k) * (PI * 0.5)
			var dir := Vector2(cos(ang), sin(ang))
			draw_line(center + dir * (r_in - 2.0), center + dir * (r_out + 6.0), Color(main_col.r, main_col.g, main_col.b, 0.96), 2.2, true)

		if done:
			# Crisp custom checkmark
			var p1 := center + Vector2(-8.0, 1.0)
			var p2 := center + Vector2(-2.0, 7.0)
			var p3 := center + Vector2(9.0, -6.0)
			draw_line(p1 + Vector2(0.0, 1.0), p2 + Vector2(0.0, 1.0), Color(0.02, 0.04, 0.03, 0.55), 3.6, true)
			draw_line(p2 + Vector2(0.0, 1.0), p3 + Vector2(0.0, 1.0), Color(0.02, 0.04, 0.03, 0.55), 3.6, true)
			draw_line(p1, p2, main_col, 3.0, true)
			draw_line(p2, p3, main_col, 3.0, true)
		else:
			# Center jewel diamond pin with warm highlight
			var ds := 5.8 + pulse * 1.4
			var pts := PackedVector2Array([
				center + Vector2(0.0, -ds),
				center + Vector2(ds, 0.0),
				center + Vector2(0.0, ds),
				center + Vector2(-ds, 0.0),
			])
			draw_colored_polygon(pts, Color(main_col.r, main_col.g, main_col.b, 0.88))
			var in_ds := ds * 0.56
			var pts_in := PackedVector2Array([
				center + Vector2(0.0, -in_ds),
				center + Vector2(in_ds, 0.0),
				center + Vector2(0.0, in_ds),
				center + Vector2(-in_ds, 0.0),
			])
			draw_colored_polygon(pts_in, Color(1.0, 0.95, 0.82, 0.96))


func _on_hotspot_pressed(hs: Dictionary) -> void:
	var hid := str(hs.get("id", ""))
	var req := str(hs.get("requires_tool_tag", "")).strip_edges()
	var has_tool := _has_required_tool(hs)

	var audio := _resolve_audio()
	var sfx_name := "psych_insight" if (not req.is_empty() and has_tool) else "clue_stamp"
	if audio != null and audio.has_method("play_sfx"):
		audio.call("play_sfx", sfx_name)

	var fx := _resolve_fx()
	if fx != null and is_instance_valid(fx):
		var nx := clampf(float(hs.get("x", 0.5)), 0.08, 0.92)
		var ny := clampf(float(hs.get("y", 0.38)), 0.12, 0.78)
		var pos := global_position + Vector2(size.x * nx, size.y * ny)
		if fx.has_method("play_combat_vfx"):
			fx.call("play_combat_vfx", "light" if (not req.is_empty() and has_tool) else "tool_scan", pos)

	_show_card(hs, has_tool)
	if has_tool and not _discovered.has(hid):
		_discovered[hid] = true
		hotspot_inspected.emit(hs)
		_refresh_tag_styles()
		queue_redraw()


func _build_inspection_card() -> void:
	_card_scrim = ColorRect.new()
	_card_scrim.name = "HotspotCardScrim"
	_card_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_scrim.color = Color(0.032, 0.026, 0.048, 0.58)
	_card_scrim.visible = false
	_card_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_scrim.gui_input.connect(_on_scrim_gui_input)
	add_child(_card_scrim)

	_card_root = Control.new()
	_card_root.name = "HotspotInspectionCard"
	_card_root.visible = false
	_card_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_card_root)

	# Tactile obsidian-leather & brass-clasp archival folio frame
	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UiAaaAssets.plate_stylebox("modal_folio_frame", Color.WHITE, Vector4(36, 30, 36, 30)))
	_card_root.add_child(frame)

	_card_margin = MarginContainer.new()
	_card_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_margin.add_theme_constant_override("margin_left", 46)
	_card_margin.add_theme_constant_override("margin_right", 46)
	_card_margin.add_theme_constant_override("margin_top", 36)
	_card_margin.add_theme_constant_override("margin_bottom", 34)
	_card_root.add_child(_card_margin)

	_card_vbox = VBoxContainer.new()
	_card_vbox.add_theme_constant_override("separation", 10)
	_card_margin.add_child(_card_vbox)

	# Header: Display serif title + forged 3D nav_deduce medallion & BRASS_BRIGHT badge
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_vbox.add_child(head)

	_card_title = Label.new()
	_card_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _serif != null:
		_card_title.add_theme_font_override("font", _serif)
	_card_title.add_theme_font_size_override("font_size", 28)
	_card_title.add_theme_color_override("font_color", Color("#f2e8d6"))
	_card_title.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.90))
	_card_title.add_theme_constant_override("shadow_offset_x", 0)
	_card_title.add_theme_constant_override("shadow_offset_y", 2)
	head.add_child(_card_title)

	var badge_box := HBoxContainer.new()
	badge_box.add_theme_constant_override("separation", 7)
	badge_box.alignment = BoxContainer.ALIGNMENT_END
	badge_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(badge_box)

	_card_badge_icon = TextureRect.new()
	_card_badge_icon.texture = UiAaaAssets.medallion("nav_deduce")
	_card_badge_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_badge_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_badge_icon.custom_minimum_size = Vector2(34.0, 34.0)
	_card_badge_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_card_badge_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_box.add_child(_card_badge_icon)

	_card_badge = Label.new()
	if _sans != null:
		_card_badge.add_theme_font_override("font", _sans)
	_card_badge.add_theme_font_size_override("font_size", 19)
	_card_badge.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	_card_badge.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.85))
	_card_badge.add_theme_constant_override("shadow_offset_y", 1)
	_card_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_box.add_child(_card_badge)

	# Ornate brass hairline divider
	_card_vbox.add_child(UiAaaAssets.make_divider(18.0, Color(1.0, 0.96, 0.88, 0.90)))

	# Tightly wrapped description copy (NO EXPAND_FILL creating dead vertical void!)
	_card_desc = Label.new()
	_card_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _sans != null:
		_card_desc.add_theme_font_override("font", _sans)
	_card_desc.add_theme_font_size_override("font_size", 21)
	_card_desc.add_theme_color_override("font_color", Color("#ded5c7"))
	_card_desc.add_theme_constant_override("line_spacing", 6)
	_card_vbox.add_child(_card_desc)

	# Sleek left-accented clue ledger strip (zero 4-sided box soup!)
	_card_clue_wrap = PanelContainer.new()
	_card_clue_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var clue_sb := StyleBoxFlat.new()
	clue_sb.bg_color = Color(0.085, 0.145, 0.125, 0.56)
	clue_sb.border_color = Color(0.36, 0.72, 0.56, 0.90)
	clue_sb.set_border_width_all(0)
	clue_sb.border_width_left = 3
	clue_sb.content_margin_left = 14.0
	clue_sb.content_margin_right = 14.0
	clue_sb.content_margin_top = 9.0
	clue_sb.content_margin_bottom = 9.0
	_card_clue_sb = clue_sb
	_card_clue_wrap.add_theme_stylebox_override("panel", clue_sb)
	_card_vbox.add_child(_card_clue_wrap)

	_card_clue = Label.new()
	_card_clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _sans != null:
		_card_clue.add_theme_font_override("font", _sans)
	_card_clue.add_theme_font_size_override("font_size", 19)
	_card_clue.add_theme_color_override("font_color", Color("#7ad3a7"))
	_card_clue_wrap.add_child(_card_clue)

	# Slight clean spacer above sculpted steel CTA
	var cta_gap := Control.new()
	cta_gap.custom_minimum_size.y = 4.0
	cta_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_vbox.add_child(cta_gap)

	# Sculpted riveted dark-gunmetal & antique-brass button (combat_deck_steel)
	_card_close_btn = Button.new()
	_card_close_btn.text = "收起勘验记录"
	_card_close_btn.custom_minimum_size = Vector2(0.0, 76.0)
	_card_close_btn.focus_mode = Control.FOCUS_NONE
	_card_close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _serif != null:
		_card_close_btn.add_theme_font_override("font", _serif)
	_card_close_btn.add_theme_font_size_override("font_size", 22)
	_card_close_btn.add_theme_color_override("font_color", Color("#f2e8d6"))
	_card_close_btn.add_theme_color_override("font_hover_color", UiThemeBuilder.BRASS_BRIGHT)
	_card_close_btn.add_theme_color_override("font_pressed_color", Color("#ffffff"))
	_card_close_btn.add_theme_color_override("font_shadow_color", Color(0.02, 0.015, 0.03, 0.90))
	_card_close_btn.add_theme_constant_override("shadow_offset_y", 1)
	_card_close_btn.add_theme_constant_override("outline_size", 0)
	var btn_states := UiAaaAssets.plate_button_states("combat_deck_steel", Vector4(36.0, 12.0, 36.0, 12.0))
	_card_close_btn.add_theme_stylebox_override("normal", btn_states["normal"])
	_card_close_btn.add_theme_stylebox_override("hover", btn_states["hover"])
	_card_close_btn.add_theme_stylebox_override("pressed", btn_states["pressed"])
	_card_close_btn.add_theme_stylebox_override("disabled", btn_states["disabled"])
	_card_close_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiAaaAssets.apply_foil(_card_close_btn, {"plate_key": "combat_deck_steel", "idle_breath": 0.14, "foil_strength": 0.36})
	UiMotion.attach_press_juice(_card_close_btn, 0.964, 1.016, false, true)
	_card_close_btn.pressed.connect(hide_card)
	_card_vbox.add_child(_card_close_btn)


func _on_scrim_gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
		hide_card()


func _layout_card() -> void:
	if not is_instance_valid(_card_root):
		return
	var insets := UiThemeBuilder.safe_insets(self, float(UiThemeBuilder.SAFE_BOTTOM_MIN), 24.0)
	var side_safe := maxf(float(insets.get("left", 0.0)), 24.0)
	var top_safe := maxf(float(insets.get("top", 0.0)), 110.0)
	var bot_safe := maxf(float(insets.get("bottom", 0.0)), float(UiThemeBuilder.SAFE_BOTTOM_MIN))

	var cw := minf(size.x - side_safe * 2.0, 668.0)
	var side_m := 38 if cw < 560.0 else 46
	if is_instance_valid(_card_margin):
		_card_margin.add_theme_constant_override("margin_left", side_m)
		_card_margin.add_theme_constant_override("margin_right", side_m)
	var inner_w := maxf(cw - float(side_m * 2), 220.0)
	# Compute snug height synchronously using font metrics (zero anchor warnings, zero dead void!)
	var desc_h := 32.0
	if _sans != null and not _card_desc.text.is_empty():
		desc_h = _sans.get_multiline_string_size(_card_desc.text, HORIZONTAL_ALIGNMENT_LEFT, inner_w, 21, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y + 6.0
	else:
		desc_h = maxf(32.0, ceilf(float(_card_desc.text.length()) / maxf(inner_w / 21.0, 8.0)) * 30.0)
	var clue_h := 0.0
	if is_instance_valid(_card_clue_wrap) and _card_clue_wrap.visible:
		var raw_ch := 28.0
		if _sans != null and not _card_clue.text.is_empty():
			raw_ch = _sans.get_multiline_string_size(_card_clue.text, HORIZONTAL_ALIGNMENT_LEFT, inner_w - 28.0, 19, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y
		clue_h = raw_ch + 20.0 + 10.0 # panel padding + vbox separation
	# Top/bottom margins (36+34) + header (38) + divider (18) + gaps (10+10+4+10) + button (76)
	var content_h := 70.0 + 38.0 + 18.0 + 34.0 + desc_h + clue_h + 76.0
	var max_h := maxf(240.0, size.y - top_safe - bot_safe - 32.0)
	var ch := clampf(content_h, 240.0, minf(max_h, 460.0))
	_card_root.size = Vector2(cw, ch)
	_card_root.position = Vector2(
		(size.x - cw) * 0.5,
		clampf(size.y * 0.54 - ch * 0.5, top_safe, maxf(top_safe, size.y - ch - bot_safe - 12.0))
	)


func _show_card(hs: Dictionary, has_tool: bool) -> void:
	_active_hs = hs
	var req := str(hs.get("requires_tool_tag", "")).strip_edges()
	var clue := str(hs.get("clue", "")).strip_edges()
	_card_title.text = str(hs.get("label", "细查目标"))
	var clue_sb := _card_clue_sb

	if not req.is_empty() and not has_tool:
		_card_badge.text = "需专用工具"
		_card_badge.add_theme_color_override("font_color", Color("#e57d84"))
		if is_instance_valid(_card_badge_icon):
			_card_badge_icon.modulate = Color(1.06, 0.84, 0.82, 1.0)
		_card_desc.text = str(hs.get("desc", "此处似乎藏有异样，但缺少合适器材，暂时无法深入勘验。"))
		_card_clue.text = "需要配备：%s" % req
		_card_clue.add_theme_color_override("font_color", Color("#ffb39e"))
		if clue_sb != null:
			clue_sb.bg_color = Color(0.18, 0.08, 0.10, 0.62)
			clue_sb.border_color = Color(0.84, 0.34, 0.40, 0.92)
		_card_clue_wrap.visible = true
	else:
		_card_badge.text = "已收录" if _discovered.has(str(hs.get("id", ""))) else "新发现"
		_card_badge.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
		if is_instance_valid(_card_badge_icon):
			_card_badge_icon.modulate = Color.WHITE
		_card_desc.text = str(hs.get("desc", ""))
		var san_hint := str(hs.get("san_hint", "")).strip_edges()
		if not clue.is_empty():
			_card_clue.text = "获得线索：%s%s" % [clue, (" · " + san_hint) if not san_hint.is_empty() else ""]
			_card_clue.add_theme_color_override("font_color", Color("#7cd6a9"))
			if clue_sb != null:
				clue_sb.bg_color = Color(0.085, 0.145, 0.125, 0.62)
				clue_sb.border_color = Color(0.36, 0.74, 0.56, 0.92)
			_card_clue_wrap.visible = true
		elif not san_hint.is_empty():
			_card_clue.text = san_hint
			_card_clue.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
			if clue_sb != null:
				clue_sb.bg_color = Color(0.15, 0.12, 0.08, 0.58)
				clue_sb.border_color = Color(0.80, 0.65, 0.40, 0.90)
			_card_clue_wrap.visible = true
		else:
			_card_clue_wrap.visible = false

	if _card_tween != null and _card_tween.is_valid():
		_card_tween.kill()
		_card_tween = null
	UiMotion.kill_motion(_card_root)
	# Hide floating reticle labels while the inspection folio modal is open (zero text bleed behind scrim!).
	for entry: Dictionary in _nodes:
		var tag := entry.get("tag") as PanelContainer
		if is_instance_valid(tag):
			tag.visible = false
	_layout_card()
	if is_instance_valid(_card_scrim):
		if _card_scrim.get_index() != get_child_count() - 1:
			move_child(_card_scrim, get_child_count() - 1)
		_card_scrim.modulate = Color.WHITE
		_card_scrim.visible = true
	if _card_root.get_index() != get_child_count() - 1:
		move_child(_card_root, get_child_count() - 1)
	UiMotion.animate_modal_in(_card_root, 0.22, true, _card_scrim)


func _resolve_audio() -> Object:
	if is_instance_valid(_audio_source):
		return _audio_source
	if is_inside_tree():
		var node := get_node_or_null("/root/AudioDirector")
		if is_instance_valid(node):
			_audio_source = node
			return _audio_source
	return null


func _resolve_fx() -> Object:
	if is_instance_valid(_fx_source):
		return _fx_source
	var p := get_parent()
	while p != null:
		var f: Variant = p.get("_fx")
		if f is Object and is_instance_valid(f as Object):
			_fx_source = f as Object
			return _fx_source
		p = p.get_parent()
	return null
