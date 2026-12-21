extends RefCounted
## Illustrated CoC 7e Investigator Dossier Card:
## Tactile archival folio framing, manila-obsidian folder hero cover w/ portrait socket & tilted
## classified ink stamp, visual HP/SAN/LUCK liquid gauges, item medallions, brass attribute bars,
## engraved UiProbArc core ability dials, and hairline-ruled extended skills ledger.

const SessionScript = preload("res://scripts/story_session.gd")

static var _display_font_cache: Font = null
static var _coin_tex_cache: Texture2D = null
static var _plate_sb_cache: Dictionary = {}
static var _flat_sb_cache: Dictionary = {}
static var _bust_atlas_cache: Dictionary = {}
static var _ext_entries_cache: Dictionary = {}
const MAX_BUST_CACHE := 32

const COLOR_EMERALD_BRIGHT := Color("#5cd4a6")
const COLOR_HP_LIQUID := Color("#a82436")
const COLOR_HP_GLOW := Color("#e05a68")
const COLOR_SAN_LIQUID := Color("#6a4a9e")
const COLOR_SAN_GLOW := Color("#b18be8")
const COLOR_LUCK_LIQUID := Color("#b88e42")
const COLOR_LUCK_GLOW := Color("#f0cf88")

const ATTRIBUTE_DEFS := [
	{"key": "str", "label": "力量 STR"},
	{"key": "con", "label": "体质 CON"},
	{"key": "siz", "label": "体型 SIZ"},
	{"key": "dex", "label": "敏捷 DEX"},
	{"key": "app", "label": "外貌 APP"},
	{"key": "int", "label": "智力 INT"},
	{"key": "pow", "label": "意志 POW"},
	{"key": "edu", "label": "教育 EDU"},
	{"key": "luck", "label": "幸运 LUCK"},
]

const CORE_ABILITY_DEFS := [
	{"key": "observe", "label": "观察", "default": 50},
	{"key": "reason", "label": "推理", "default": 50},
	{"key": "resolve", "label": "意志", "default": 50},
	{"key": "fight", "label": "斗殴", "default": 35},
	{"key": "agility", "label": "敏捷", "default": 50},
]

const EXT_SKILL_FALLBACK := [
	{"key": "spot_hidden", "label": "侦查", "default": 25},
	{"key": "listen", "label": "聆听", "default": 20},
	{"key": "library_use", "label": "图书馆使用", "default": 20},
	{"key": "occult", "label": "神秘学", "default": 5},
	{"key": "cthulhu_mythos", "label": "克苏鲁神话", "default": 0},
	{"key": "history", "label": "历史", "default": 5},
	{"key": "psychology", "label": "心理学", "default": 10},
	{"key": "persuade", "label": "说服", "default": 10},
	{"key": "fast_talk", "label": "话术", "default": 5},
	{"key": "intimidate", "label": "恐吓", "default": 15},
	{"key": "charm", "label": "取悦", "default": 15},
	{"key": "stealth", "label": "潜行", "default": 20},
	{"key": "dodge", "label": "闪避", "default": 25},
	{"key": "climb", "label": "攀爬", "default": 20},
	{"key": "jump", "label": "跳跃", "default": 20},
	{"key": "swim", "label": "游泳", "default": 20},
	{"key": "brawl", "label": "斗殴", "default": 25},
	{"key": "throw", "label": "投掷", "default": 20},
	{"key": "firearms", "label": "射击", "default": 20},
	{"key": "first_aid", "label": "急救", "default": 30},
	{"key": "medicine", "label": "医学", "default": 1},
	{"key": "locksmith", "label": "锁匠", "default": 1},
	{"key": "mechanical_repair", "label": "机械维修", "default": 10},
	{"key": "navigate", "label": "导航", "default": 10},
	{"key": "track", "label": "追踪", "default": 10},
	{"key": "credit_rating", "label": "信用评级", "default": 15},
	{"key": "archaeology", "label": "考古学", "default": 1},
	{"key": "anthropology", "label": "人类学", "default": 1},
	{"key": "natural_world", "label": "博物学", "default": 10},
	{"key": "science", "label": "科学", "default": 1},
	{"key": "electrical_repair", "label": "电气维修", "default": 10},
	{"key": "drive_auto", "label": "驾驶", "default": 20},
	{"key": "pilot", "label": "领航/飞行", "default": 1},
	{"key": "disguise", "label": "乔装", "default": 5},
	{"key": "sleight_of_hand", "label": "妙手", "default": 10},
	{"key": "appraisal", "label": "估价", "default": 5},
	{"key": "law", "label": "法律", "default": 5},
]


static func show(ui: Object, person: Dictionary = {}, session: Object = null, confirm_action: Callable = Callable(), confirm_label: String = "选用此调查员") -> void:
	var active_session: Object = session
	if active_session == null and person.is_empty():
		active_session = ui.get("_session")
	var data: Dictionary = person
	if data.is_empty() and active_session != null:
		var inv: Variant = active_session.get("investigator")
		if inv is Dictionary:
			data = inv

	var inv_name := str(data.get("name", "未命名调查员"))
	var inv_role := str(data.get("occupation", data.get("role", "调查员"))).strip_edges()
	if inv_role.is_empty():
		inv_role = "调查员"
	var body: VBoxContainer = ui._open_modal("调查员档案", "%s · %s" % [inv_name, inv_role])
	if body == null:
		return

	_skin_modal_shell(body)
	body.add_theme_constant_override("separation", UiThemeBuilder.GRID_SM)
	var motion := UiThemeBuilder.motion_enabled(ui) and not UiMotion.is_headless()

	_render_identity_card(ui, body, data, inv_name, inv_role, motion)

	if confirm_action.is_valid():
		var confirm_btn := UiThemeBuilder.make_primary_btn(confirm_label, "nav_cases", false)
		confirm_btn.add_theme_constant_override("outline_size", 0)
		confirm_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		confirm_btn.custom_minimum_size.y = 88.0 if _is_portrait(ui) else 56.0
		confirm_btn.pressed.connect(_invoke_confirm.bind(ui, confirm_action))
		body.add_child(confirm_btn)

	body.add_child(_section_header("nav_notebook", "当前状态"))
	_render_status_section(ui, body, data, active_session, motion)

	_render_dossier_section(ui, body, data, active_session)

	body.add_child(UiAaaAssets.make_divider(22.0))
	body.add_child(_section_header("nav_cases", "基础属性"))
	_render_attribute_grid(ui, body, data, active_session)

	body.add_child(UiAaaAssets.make_divider(22.0))
	body.add_child(_section_header("nav_deduce", "核心调查能力（常规 / 困难 / 极难）"))
	_render_core_abilities(ui, body, data, active_session, motion)

	body.add_child(UiAaaAssets.make_divider(22.0))
	var ext_entries := _ext_skill_entries(active_session)
	body.add_child(_section_header("nav_map", "扩展技能（%d 项 · 悬停或长按查看说明）" % ext_entries.size()))
	_render_ext_skill_grid(ui, body, data, active_session, ext_entries)

	# Android 15 edge-to-edge bottom safe clearance when scrolled to end.
	var insets := UiThemeBuilder.safe_insets(body, 28.0 if _is_portrait(ui) else 12.0, 0.0)
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(0.0, float(insets["bottom"]))
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(tail)

	if motion:
		UiMotion.cascade_children(body, 0.018, 0.16, 0.0, true, 4)


static func _skin_modal_shell(body: VBoxContainer) -> void:
	# Walk body -> scroll -> stack -> inner_margin -> shell and attach tactile leather folio frame.
	var node: Node = body.get_parent()
	for _i in 4:
		if node == null:
			return
		if node is PanelContainer and node.get_parent() is HBoxContainer:
			UiAaaAssets.attach_folio_frame(node as Control, false, false, Vector4(36.0, 30.0, 36.0, 34.0))
			return
		node = node.get_parent()


static func _section_header(medallion_name: String, title_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 10)
	var tex := UiAaaAssets.medallion(medallion_name)
	if tex != null:
		var ic := TextureRect.new()
		ic.texture = tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(30, 30)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", _load_display_font())
	lbl.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_TITLE)
	lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	lbl.add_theme_color_override("font_outline_color", Color("#0d0c12d0"))
	lbl.add_theme_constant_override("outline_size", 1)
	row.add_child(lbl)
	return row


static func _invoke_confirm(ui: Object, confirm_action: Callable) -> void:
	var before_modal: Variant = ui.get("_modal")
	confirm_action.call()
	if before_modal != null and ui.get("_modal") == before_modal and is_instance_valid(before_modal):
		ui._close_modal()


static func _render_identity_card(ui: Object, body: VBoxContainer, data: Dictionary, inv_name: String, inv_role: String, motion: bool) -> void:
	var is_port := _is_portrait(ui)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = false
	var folder_sb := _cached_plate_sb("case_folder_cover", Color.WHITE, Vector4(24.0, 34.0, 24.0, 24.0))
	card.add_theme_stylebox_override("panel", folder_sb)
	body.add_child(card)

	var inner := MarginContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("margin_top", 4)
	inner.add_theme_constant_override("margin_bottom", 4)
	card.add_child(inner)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UiThemeBuilder.GRID_SM)
	inner.add_child(row)

	# Bust portrait framed prominently inside octagonal antique-brass socket bezel + filigree corners.
	var socket_w := 148.0 if is_port else 124.0
	var socket_h := 168.0 if is_port else 140.0
	var socket := PanelContainer.new()
	socket.custom_minimum_size = Vector2(socket_w, socket_h)
	socket.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	socket.add_theme_stylebox_override("panel", _cached_plate_sb("slot_socket_frame", Color(1.14, 1.06, 0.94, 1.0), Vector4(22.0, 22.0, 22.0, 22.0)))
	row.add_child(socket)

	var portrait_mat := PanelContainer.new()
	portrait_mat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_mat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_mat.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#1d1826f6"), Color("#c8a5667a"), 1, 2, 2, 2))
	socket.add_child(portrait_mat)

	var portrait_tex := _resolve_portrait(ui, data)
	var photo := TextureRect.new()
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	photo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if portrait_tex != null:
		photo.texture = _make_bust_portrait_texture(portrait_tex)
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	else:
		photo.texture = UiAaaAssets.medallion("nav_cases")
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_mat.add_child(photo)
	UiAaaAssets.attach_corner_filigree(portrait_mat, 18.0, 1.0, Color(1.0, 0.94, 0.80, 0.85))

	# Right-side typographic identity dossier column.
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 6)
	row.add_child(info)

	# Reserve clean vertical space for tilted classified stamp in top-right.
	var stamp_tag := HBoxContainer.new()
	stamp_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(stamp_tag)
	var file_code := Label.new()
	var code_raw := str(data.get("id", "ARCHIVE")).to_upper()
	if code_raw.length() > 14:
		code_raw = code_raw.substr(0, 14)
	file_code.text = "NO. %s" % code_raw
	file_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	file_code.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
	file_code.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
	stamp_tag.add_child(file_code)

	var name_lbl := Label.new()
	name_lbl.text = inv_name
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_override("font", _load_display_font())
	name_lbl.add_theme_font_size_override("font_size", 30 if is_port else 26)
	name_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	name_lbl.add_theme_color_override("font_outline_color", Color("#0d0c12d8"))
	name_lbl.add_theme_constant_override("outline_size", 1)
	info.add_child(name_lbl)

	var role_lbl := Label.new()
	role_lbl.text = inv_role
	role_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role_lbl.add_theme_font_size_override("font_size", 20)
	role_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	info.add_child(role_lbl)

	var bio := str(data.get("bio", "")).strip_edges()
	var bio_lbl := Label.new()
	bio_lbl.text = bio if not bio.is_empty() else "暂无调查员背景简述。"
	bio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio_lbl.add_theme_font_size_override("font_size", 19)
	bio_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	info.add_child(bio_lbl)

	# Tilted weathered crimson classified stamp pinned to upper-right of folder cover.
	var stamp_tex := UiAaaAssets.ornament("stamp_classified")
	if stamp_tex != null:
		var stamp_overlay := Control.new()
		stamp_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stamp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(stamp_overlay)

		var stamp := TextureRect.new()
		stamp.name = "_ClassifiedStamp"
		stamp.texture = stamp_tex
		stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sw := 148.0 if is_port else 124.0
		var sh := 50.0 if is_port else 42.0
		stamp.custom_minimum_size = Vector2(sw, sh)
		stamp.size = Vector2(sw, sh)
		stamp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		stamp.offset_left = -sw - 90.0
		stamp.offset_right = -90.0
		stamp.offset_top = 0.0
		stamp.offset_bottom = sh
		stamp.pivot_offset = Vector2(sw * 0.5, sh * 0.5)
		stamp.rotation_degrees = -4.0
		stamp.modulate = Color(1.0, 1.0, 1.0, 0.88)
		stamp_overlay.add_child(stamp)
		if motion:
			UiMotion.slam_stamp(stamp, 0.36, -4.0, 1.75, true)


static func _resolve_portrait(ui: Object, data: Dictionary) -> Texture2D:
	var portrait_id := str(data.get("portrait", data.get("id", "")))
	if portrait_id.is_empty() or not ui.has_method("_texture"):
		return null
	var tex: Texture2D = null
	if portrait_id.begins_with("cast_") or portrait_id.begins_with("npc_"):
		tex = ui._texture(portrait_id)
	else:
		tex = ui._texture("cast_%s" % portrait_id)
		if tex == null:
			tex = ui._texture("npc_%s" % portrait_id)
	if tex != null and tex.resource_path != "res://art/rules_entry.jpg":
		return tex
	return null


static func _make_bust_portrait_texture(src: Texture2D) -> Texture2D:
	if src == null:
		return null
	var key := src.resource_path if not src.resource_path.is_empty() else str(src.get_rid().get_id())
	if _bust_atlas_cache.has(key):
		var cached: AtlasTexture = _bust_atlas_cache[key] as AtlasTexture
		if cached != null and cached.atlas == src:
			return cached
	var sz := src.get_size()
	# Crop full-body tall character cards into an expressive upper-body/bust portrait.
	if sz.x > 64.0 and sz.y > sz.x * 1.15:
		var atlas := AtlasTexture.new()
		atlas.atlas = src
		atlas.filter_clip = true
		var rx := sz.x * 0.16
		var ry := sz.y * 0.02
		var rw := sz.x * 0.68
		var rh := minf(sz.y - ry, sz.y * 0.56)
		atlas.region = Rect2(rx, ry, rw, rh)
		if _bust_atlas_cache.size() >= MAX_BUST_CACHE:
			_bust_atlas_cache.clear()
		_bust_atlas_cache[key] = atlas
		return atlas
	return src


static func _render_status_section(ui: Object, body: VBoxContainer, data: Dictionary, session: Object, motion: bool) -> void:
	var max_hp := maxi(1, int(data.get("hp", 10)))
	var cur_hp := max_hp
	var san_val := 100
	var san_text := "开局设定"
	var san_color: Color = UiThemeBuilder.MUTED
	var luck_val := int(data.get("luck", data.get("幸运", 50)))
	var max_luck_val := maxi(1, luck_val)
	var luck_note := "（预设）" if (data.has("luck") or data.has("幸运")) else "（参考）"
	var madness: Dictionary = {}
	var injury := 0

	if session != null:
		max_hp = maxi(1, int(session.get("max_hp")) if session.get("max_hp") != null else max_hp)
		cur_hp = int(session.get("hp")) if session.get("hp") != null else max_hp
		san_val = int(session.get("sanity")) if session.get("sanity") != null else 100
		san_text = "%d / 100" % san_val
		san_color = UiThemeBuilder.CRIMSON_BRIGHT if san_val <= 35 else (COLOR_EMERALD_BRIGHT if san_val >= 70 else UiThemeBuilder.BRASS_BRIGHT)
		if session.get("luck") != null:
			luck_val = int(session.get("luck"))
		if session.get("max_luck") != null:
			max_luck_val = maxi(1, int(session.get("max_luck")))
		else:
			max_luck_val = maxi(1, luck_val)
		luck_note = ""
		if session.has_method("injury_penalty"):
			injury = int(session.injury_penalty())
		if session.has_method("status_effects"):
			var effects: Variant = session.status_effects()
			if effects is Dictionary and bool(effects.get("madness_active", false)):
				var m: Variant = effects.get("madness", {})
				if m is Dictionary:
					madness = m
		elif session.get("active_madness") is Dictionary:
			var raw_mad: Dictionary = session.get("active_madness")
			if int(raw_mad.get("remaining_checks", 0)) > 0:
				madness = raw_mad

	var grid := GridContainer.new()
	grid.columns = 2 if _is_portrait(ui) else 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiThemeBuilder.GRID_SM)
	grid.add_theme_constant_override("v_separation", UiThemeBuilder.GRID_SM)
	body.add_child(grid)

	var hp_text := "%d / %d" % [cur_hp, max_hp] if session != null else "%d" % max_hp
	var hp_ratio := clampf(float(cur_hp) / float(max_hp), 0.0, 1.0)
	var hp_color: Color = UiThemeBuilder.CRIMSON_BRIGHT if cur_hp <= max_hp / 2 else COLOR_EMERALD_BRIGHT
	_add_vital_gauge_cell(grid, "生命 HP", hp_text, hp_color, hp_ratio, COLOR_HP_LIQUID, COLOR_HP_GLOW, "act_heal", UiThemeBuilder.skill_tooltip("hp"), hp_ratio <= 0.35)

	var san_ratio := clampf(float(san_val) / 100.0, 0.0, 1.0) if session != null else 0.72
	_add_vital_gauge_cell(grid, "理智 SAN", san_text, san_color, san_ratio, COLOR_SAN_LIQUID, COLOR_SAN_GLOW, "act_spell", UiThemeBuilder.skill_tooltip("san"), san_val <= 35 and session != null)

	var luck_text := "%d / %d" % [luck_val, max_luck_val] if session != null else "%d %s" % [luck_val, luck_note]
	var luck_ratio := clampf(float(luck_val) / float(maxi(max_luck_val, 1)), 0.0, 1.0) if session != null else clampf(float(luck_val) / 99.0, 0.0, 1.0)
	_add_vital_gauge_cell(grid, "幸运 LUCK", luck_text, UiThemeBuilder.BRASS_BRIGHT, luck_ratio, COLOR_LUCK_LIQUID, COLOR_LUCK_GLOW, "act_dodge", UiThemeBuilder.skill_tooltip("luck"), false)

	_add_sanity_state_cell(grid, madness, motion)

	if not madness.is_empty():
		var mad_card := PanelContainer.new()
		mad_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mad_card.add_theme_stylebox_override("panel", _cached_plate_sb("choice_danger_plate", Color.WHITE, Vector4(56.0, 18.0, 56.0, 18.0)))
		body.add_child(mad_card)
		var mad_col := VBoxContainer.new()
		mad_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mad_col.add_theme_constant_override("separation", 4)
		mad_card.add_child(mad_col)
		mad_col.add_child(ui._wrap("疯狂发作 · %s（剩余 %d 次检定附加惩罚骰）" % [str(madness.get("title", "")), int(madness.get("remaining_checks", 0))], UiThemeBuilder.CRIMSON_BRIGHT, 22))
		var mad_desc := str(madness.get("text", "")).strip_edges()
		if not mad_desc.is_empty():
			mad_col.add_child(ui._wrap(mad_desc, UiThemeBuilder.MUTED, 19))

	if injury > 0:
		var inj_card := PanelContainer.new()
		inj_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inj_sb := UiThemeBuilder.flat_box(Color("#241118e8"), UiThemeBuilder.CRIMSON_BRIGHT, 0, 4, 16, 10)
		inj_sb.border_width_left = 3
		inj_card.add_theme_stylebox_override("panel", inj_sb)
		inj_card.add_child(ui._wrap("伤势惩罚：斗殴与敏捷检定基础值 −%d" % injury, UiThemeBuilder.CRIMSON_BRIGHT, 20))
		body.add_child(inj_card)


static func _add_vital_gauge_cell(grid: GridContainer, title: String, value_text: String, value_color: Color, ratio: float, liquid_col: Color, glow_col: Color, icon_name: String, tip: String, danger_pulse: bool) -> void:
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiThemeBuilder.flat_box(Color("#191622f0"), Color("#c8a56638"), 1, 6, 14, 12)
	cell.add_theme_stylebox_override("panel", sb)
	if not tip.is_empty():
		cell.tooltip_text = tip
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(cell)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var ic_tex := UiAaaAssets.medallion(icon_name)
	if ic_tex != null:
		var ic := TextureRect.new()
		ic.texture = ic_tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(28, 28)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(ic)
	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
	t_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(t_lbl)

	var v_lbl := Label.new()
	v_lbl.text = value_text
	v_lbl.add_theme_font_override("font", _load_display_font())
	v_lbl.add_theme_font_size_override("font_size", 24)
	v_lbl.add_theme_color_override("font_color", value_color)
	v_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(v_lbl)

	if UiMotion.is_headless():
		col.add_child(_make_static_bar(ratio, liquid_col, glow_col, 10.0))
	else:
		var g_dict := UiThemeBuilder.make_liquid_gauge(liquid_col, glow_col, Vector2(0.0, 12.0), 4.0)
		var g_rect := g_dict["rect"] as ColorRect
		var g_mat := g_dict["mat"] as ShaderMaterial
		g_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g_mat.set_shader_parameter("fill_ratio", ratio)
		g_mat.set_shader_parameter("trail_ratio", ratio)
		g_mat.set_shader_parameter("pulse_danger", 1.0 if danger_pulse else 0.0)
		col.add_child(g_rect)


static func _add_sanity_state_cell(grid: GridContainer, madness: Dictionary, motion: bool) -> void:
	var is_mad := not madness.is_empty()
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiThemeBuilder.flat_box(Color("#231018ec") if is_mad else Color("#191622f0"), Color("#c4283e77") if is_mad else Color("#c8a56638"), 1, 6, 14, 12)
	cell.add_theme_stylebox_override("panel", sb)
	grid.add_child(cell)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	cell.add_child(row)

	var seal_tex := UiAaaAssets.ornament("wax_seal_crimson" if is_mad else "wax_seal_gold")
	if seal_tex != null:
		var sw := Control.new()
		sw.custom_minimum_size = Vector2(46, 46)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(sw)
		var seal := TextureRect.new()
		seal.texture = seal_tex
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		seal.pivot_offset = Vector2(23, 23)
		seal.rotation_degrees = -5.0 if is_mad else 4.0
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.add_child(seal)
		if motion and is_mad:
			UiMotion.slam_stamp(seal, 0.38, -5.0, 1.9, true)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)

	var t_lbl := Label.new()
	t_lbl.text = "精神状态"
	t_lbl.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
	t_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	col.add_child(t_lbl)

	var v_lbl := Label.new()
	v_lbl.text = ("%s（%d 次）" % [str(madness.get("title", "疯狂发作")), int(madness.get("remaining_checks", 0))]) if is_mad else "神志清醒"
	v_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v_lbl.add_theme_font_override("font", _load_display_font())
	v_lbl.add_theme_font_size_override("font_size", 22)
	v_lbl.add_theme_color_override("font_color", UiThemeBuilder.CRIMSON_BRIGHT if is_mad else COLOR_EMERALD_BRIGHT)
	col.add_child(v_lbl)


static func _render_dossier_section(ui: Object, body: VBoxContainer, data: Dictionary, session: Object) -> void:
	var has_cash := data.has("cash")
	var has_backstory := data.has("backstory")
	var personal_list: Array = []
	if session != null and session.has_method("personal_inventory"):
		var raw_p: Variant = session.call("personal_inventory")
		if raw_p is Array:
			personal_list = raw_p
	elif data.get("inventory") is Array:
		personal_list = data.get("inventory")

	if not has_cash and not has_backstory and personal_list.is_empty():
		return

	body.add_child(UiAaaAssets.make_divider(22.0))
	body.add_child(_section_header("nav_bag", "背景、资产与随身物件"))

	if has_cash or (session != null and session.get("wallet_cash") != null):
		var cash_text := _format_cash(data.get("cash")) if has_cash else ("可用现金 $%d" % int(session.get("wallet_cash")))
		if not cash_text.is_empty():
			var cash_card := PanelContainer.new()
			cash_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cash_card.add_theme_stylebox_override("panel", _cached_plate_sb("armory_ledger_bg", Color(1.0, 1.0, 1.0, 0.96), Vector4(22.0, 14.0, 22.0, 14.0)))
			body.add_child(cash_card)
			var crow := HBoxContainer.new()
			crow.add_theme_constant_override("separation", 12)
			cash_card.add_child(crow)
			var coin_tex := _cached_coin_tex()
			if coin_tex != null:
				var cic := TextureRect.new()
				cic.texture = coin_tex
				cic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				cic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				cic.custom_minimum_size = Vector2(44, 44)
				cic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				crow.add_child(cic)
			var c_lbl: Label = ui._wrap("现金与资产：" + cash_text, UiThemeBuilder.PARCHMENT, 20)
			c_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			crow.add_child(c_lbl)

	var spells_list: Array = []
	if session is StorySession:
		spells_list = UiSpellbook.resolve_known_spells(session)
	elif data.get("spells") is Array:
		var sp_cat := load("res://scripts/spell_catalog.gd")
		for sid: Variant in (data["spells"] as Array):
			if sp_cat != null and sp_cat.has_method("get_spell"):
				var spd: Variant = sp_cat.call("get_spell", str(sid))
				if spd is Dictionary and not (spd as Dictionary).is_empty():
					spells_list.append(spd)
	if not spells_list.is_empty():
		var sp_card := PanelContainer.new()
		sp_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp_card.add_theme_stylebox_override("panel", _cached_plate_sb("grimoire_folio_bg", Color(1.0, 1.0, 1.0, 0.94), Vector4(20.0, 14.0, 20.0, 14.0)))
		body.add_child(sp_card)
		var sp_row := HBoxContainer.new()
		sp_row.add_theme_constant_override("separation", 12)
		sp_card.add_child(sp_row)
		var sp_tex := UiAaaAssets.medallion("act_spell")
		if sp_tex != null:
			var sp_ic := TextureRect.new()
			sp_ic.texture = sp_tex
			sp_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			sp_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			sp_ic.custom_minimum_size = Vector2(40, 40)
			sp_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sp_row.add_child(sp_ic)
		var sp_names := PackedStringArray()
		for sp: Dictionary in spells_list:
			sp_names.append("%s · MP %d" % [str(sp.get("name", sp.get("id", ""))), int(sp.get("mp_cost", 1))])
		var sp_lbl: Label = ui._wrap("已知秘术：" + "　/　".join(sp_names), UiThemeBuilder.BRASS_BRIGHT, 21)
		sp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp_row.add_child(sp_lbl)

	if has_backstory:
		var bs_text := _format_backstory(data.get("backstory"))
		if not bs_text.is_empty():
			var bs_card := PanelContainer.new()
			bs_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var bs_sb := UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.BRASS, 0, 4, 18, 14)
			bs_sb.border_width_left = 3
			bs_card.add_theme_stylebox_override("panel", bs_sb)
			body.add_child(bs_card)
			var bs_col := VBoxContainer.new()
			bs_col.add_theme_constant_override("separation", 6)
			bs_card.add_child(bs_col)
			bs_col.add_child(ui._label("背景锚点与经历", 20, UiThemeBuilder.BRASS_BRIGHT, true))
			bs_col.add_child(ui._wrap(bs_text, UiThemeBuilder.PARCHMENT, 21))

	if not personal_list.is_empty():
		var inv_card := PanelContainer.new()
		inv_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inv_sb := UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.HAIRLINE, 1, 6, 16, 14)
		inv_card.add_theme_stylebox_override("panel", inv_sb)
		body.add_child(inv_card)
		var inv_col := VBoxContainer.new()
		inv_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inv_col.add_theme_constant_override("separation", 8)
		inv_card.add_child(inv_col)
		inv_col.add_child(ui._label("个人随身物（%d 项）" % personal_list.size(), 21, UiThemeBuilder.BRASS_BRIGHT, true))
		for idx in personal_list.size():
			var entry: Variant = personal_list[idx]
			var item: Dictionary = {}
			var qty := 1
			if entry is Dictionary:
				var ed := entry as Dictionary
				if ed.get("item") is Dictionary:
					item = ed["item"]
					qty = int(ed.get("qty", item.get("qty", 1)))
				else:
					item = ed
					qty = int(item.get("qty", 1))
			elif entry is String:
				item = {"name": str(entry)}
			if item.is_empty():
				continue
			if idx > 0:
				var rule := ColorRect.new()
				rule.custom_minimum_size = Vector2(0.0, 1.0)
				rule.color = UiThemeBuilder.HAIRLINE
				rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
				inv_col.add_child(rule)
			var irow := HBoxContainer.new()
			irow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			irow.add_theme_constant_override("separation", 12)
			inv_col.add_child(irow)
			var i_tex := UiThemeBuilder.item_emblem_texture(item)
			if i_tex != null:
				var iic := TextureRect.new()
				iic.texture = i_tex
				iic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				iic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				iic.custom_minimum_size = Vector2(40, 40)
				iic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				irow.add_child(iic)
			var desc := str(item.get("description", item.get("notes", ""))).strip_edges()
			var name_line := "%s%s" % [str(item.get("name", "物件")), (" ×%d" % qty) if qty > 1 else ""]
			var icol := VBoxContainer.new()
			icol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			icol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icol.add_theme_constant_override("separation", 2)
			irow.add_child(icol)
			icol.add_child(ui._wrap(name_line, UiThemeBuilder.PARCHMENT, 21))
			if not desc.is_empty():
				icol.add_child(ui._wrap(desc, UiThemeBuilder.MUTED, 18))


static func _render_attribute_grid(ui: Object, body: VBoxContainer, data: Dictionary, session: Object) -> void:
	var grid := GridContainer.new()
	grid.columns = 2 if _is_portrait(ui) else 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiThemeBuilder.GRID_SM)
	grid.add_theme_constant_override("v_separation", 12)
	body.add_child(grid)

	for attr: Dictionary in ATTRIBUTE_DEFS:
		var key: String = attr["key"]
		var label: String = _resolve_label(session, key, attr["label"])
		var value: int = _resolve_value(session, data, key, 50)
		var bar_col := COLOR_EMERALD_BRIGHT if value >= 70 else (UiThemeBuilder.BRASS if value >= 50 else Color("#9c8f7d"))
		_add_bar_stat_cell(grid, label, value, bar_col, UiThemeBuilder.skill_tooltip(key), true)


static func _render_core_abilities(ui: Object, body: VBoxContainer, data: Dictionary, session: Object, motion: bool) -> void:
	var grid := GridContainer.new()
	grid.columns = 1 if _is_portrait(ui) else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiThemeBuilder.GRID_SM)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)

	for ability: Dictionary in CORE_ABILITY_DEFS:
		var key: String = ability["key"]
		var label: String = _resolve_label(session, key, ability["label"])
		var value: int = _resolve_value(session, data, key, int(ability["default"]))
		var hard_v := floori(value / 2.0)
		var ext_v := floori(value / 5.0)
		var tip := UiThemeBuilder.skill_tooltip(key)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.HAIRLINE, 0, 6, 14, 10)
		sb.border_width_left = 3
		sb.border_color = UiProbArc.tier_color(float(value), false)
		card.add_theme_stylebox_override("panel", sb)
		if not tip.is_empty():
			card.tooltip_text = tip
			card.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(card)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 14)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)

		var dial := UiProbArc.create(float(value), 58.0, true, motion)
		dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dial)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.add_theme_constant_override("separation", 4)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(col)

		var top := HBoxContainer.new()
		top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(top)
		var nm_lbl := Label.new()
		nm_lbl.text = label
		nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm_lbl.add_theme_font_override("font", _load_display_font())
		nm_lbl.add_theme_font_size_override("font_size", 24)
		nm_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
		nm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(nm_lbl)

		var tier_lbl := Label.new()
		tier_lbl.text = "困难 %d  ·  极难 %d" % [hard_v, ext_v]
		tier_lbl.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
		tier_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
		tier_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(tier_lbl)

		var tier_col := UiProbArc.tier_color(float(value), true)
		col.add_child(_make_static_bar(clampf(float(value) / 100.0, 0.0, 1.0), tier_col.darkened(0.28), tier_col, 6.0))


static func _render_ext_skill_grid(ui: Object, body: VBoxContainer, data: Dictionary, session: Object, entries: Array[Dictionary]) -> void:
	var grid := GridContainer.new()
	grid.columns = 2 if _is_portrait(ui) else 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiThemeBuilder.GRID_SM)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)

	var ticked: Dictionary = {}
	if session != null and session.get("ticked_skills") is Dictionary:
		ticked = session.get("ticked_skills")

	for entry: Dictionary in entries:
		var key: String = entry["key"]
		var is_ticked := bool(ticked.get(key, false))
		var label: String = _resolve_label(session, key, entry["label"])
		if is_ticked:
			label = "◆ " + label
		var base_def := int(entry["default"])
		var value: int = _resolve_value(session, data, key, base_def)
		var raised := value > base_def
		var bar_col := UiThemeBuilder.BRASS_BRIGHT if is_ticked else (COLOR_EMERALD_BRIGHT if value >= 50 else (UiThemeBuilder.BRASS if raised else Color("#5e585f")))
		_add_ext_ledger_cell(grid, label, value, bar_col, is_ticked or raised or value >= 50, UiThemeBuilder.skill_tooltip(key))


static func _add_bar_stat_cell(grid: GridContainer, title: String, value: int, accent_col: Color, tip: String, show_sub: bool) -> void:
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := _cached_flat_sb("bar_stat", UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.BRASS_DIM, 0, 1, 4, 12, 10)
	cell.add_theme_stylebox_override("panel", sb)
	if not tip.is_empty():
		cell.tooltip_text = tip
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(cell)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 5)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(col)

	var top := HBoxContainer.new()
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
	t_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
	t_lbl.clip_text = true
	t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(t_lbl)

	var v_lbl := Label.new()
	v_lbl.text = "%d" % value
	v_lbl.add_theme_font_override("font", _load_display_font())
	v_lbl.add_theme_font_size_override("font_size", 26)
	v_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT if value >= 50 else UiThemeBuilder.MUTED.lightened(0.2))
	v_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(v_lbl)

	col.add_child(_make_static_bar(clampf(float(value) / 99.0, 0.0, 1.0), accent_col.darkened(0.32), accent_col, 6.0))
	if show_sub:
		var sub := Label.new()
		sub.text = "困难 %d · 极难 %d" % [floori(value / 2.0), floori(value / 5.0)]
		sub.add_theme_font_size_override("font_size", 18)
		sub.add_theme_color_override("font_color", Color("#9c938acc"))
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(sub)


static func _add_ext_ledger_cell(grid: GridContainer, title: String, value: int, accent_col: Color, highlight: bool, tip: String) -> void:
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill := UiThemeBuilder.SURFACE_CONTAINER if highlight else Color(0.082, 0.075, 0.114, 0.35)
	var bcol := accent_col if highlight else Color("#c8a56622")
	var sb_key := "ext_%d_%s" % [1 if highlight else 0, bcol.to_html(true)]
	var sb := _cached_flat_sb(sb_key, fill, bcol, 0, 1, 2, 10, 8)
	cell.add_theme_stylebox_override("panel", sb)
	if not tip.is_empty():
		cell.tooltip_text = tip
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(cell)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(col)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.clip_text = true
	t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t_lbl.add_theme_font_size_override("font_size", UiThemeBuilder.TYPE_LABEL)
	t_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if title.begins_with("◆") else (UiThemeBuilder.PARCHMENT if highlight else UiThemeBuilder.MUTED))
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(t_lbl)

	var v_lbl := Label.new()
	v_lbl.text = "%d" % value
	v_lbl.add_theme_font_override("font", _load_display_font())
	v_lbl.add_theme_font_size_override("font_size", 21)
	v_lbl.add_theme_color_override("font_color", accent_col if highlight else UiThemeBuilder.MUTED)
	v_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v_lbl)

	if highlight:
		col.add_child(_make_static_bar(clampf(float(value) / 100.0, 0.0, 1.0), accent_col.darkened(0.35), accent_col, 4.0))


static func _make_static_bar(ratio: float, base_col: Color, bright_col: Color, height_px: float = 6.0) -> Control:
	var track := Panel.new()
	track.custom_minimum_size = Vector2(0.0, height_px)
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.clip_contents = true
	track.add_theme_stylebox_override("panel", _cached_flat_sb("bar_track", Color("#0a090ee0"), Color("#c8a5662a"), 1, 1, 3, 0, 0))

	var fill := ColorRect.new()
	fill.color = base_col.lerp(bright_col, 0.65)
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_right = clampf(ratio, 0.02, 1.0)
	fill.anchor_bottom = 1.0
	fill.offset_left = 1.0
	fill.offset_top = 1.0
	fill.offset_right = -1.0
	fill.offset_bottom = -1.0
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)

	# Delicate 50% engraved brass tick mark.
	var tick := ColorRect.new()
	tick.color = Color("#e2c68c44")
	tick.anchor_left = 0.5
	tick.anchor_right = 0.5
	tick.anchor_top = 0.0
	tick.anchor_bottom = 1.0
	tick.offset_left = 0.0
	tick.offset_right = 1.0
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(tick)
	return track


static func _format_cash(raw: Variant) -> String:
	if raw is int or raw is float:
		return "%d 元" % int(raw)
	if raw is String:
		return str(raw).strip_edges()
	if raw is Dictionary:
		var parts := PackedStringArray()
		var d := raw as Dictionary
		if d.has("living_standard"):
			parts.append("生活水平 %s" % str(d["living_standard"]))
		if d.has("cash"):
			parts.append("现金 %s" % str(d["cash"]))
		if d.has("assets"):
			parts.append("资产 %s" % str(d["assets"]))
		if d.has("spending_level"):
			parts.append("消费水平 %s" % str(d["spending_level"]))
		if parts.is_empty():
			for k: Variant in d:
				parts.append("%s %s" % [str(k), str(d[k])])
		return " · ".join(parts)
	return ""


static func _format_backstory(raw: Variant) -> String:
	if raw is String:
		return str(raw).strip_edges()
	if raw is Dictionary:
		var d := raw as Dictionary
		var lines := PackedStringArray()
		for k: Variant in d:
			var val := str(d[k]).strip_edges()
			if not val.is_empty():
				lines.append("%s：%s" % [str(k), val])
		return "\n".join(lines)
	return ""


static func _ext_skill_entries(session: Object) -> Array[Dictionary]:
	var s_key := 0
	if session != null and session.get_script() is Script:
		s_key = (session.get_script() as Script).get_instance_id()
	if _ext_entries_cache.has(s_key):
		return _ext_entries_cache[s_key] as Array[Dictionary]

	var fallback_map := {}
	for item: Dictionary in EXT_SKILL_FALLBACK:
		fallback_map[item["key"]] = item

	var raw_ext: Variant = SessionScript.EXT_SKILLS
	if (raw_ext == null or (raw_ext is Dictionary and (raw_ext as Dictionary).is_empty())) and session != null and session.get_script() is Script:
		var s_consts := (session.get_script() as Script).get_script_constant_map()
		if s_consts.has("EXT_SKILLS"):
			raw_ext = s_consts["EXT_SKILLS"]

	var entries: Array[Dictionary] = []
	if raw_ext is Dictionary and not raw_ext.is_empty():
		for key_var: Variant in raw_ext:
			var key := str(key_var)
			var meta: Variant = raw_ext[key_var]
			var fb: Dictionary = fallback_map.get(key, {})
			var label := str(fb.get("label", key))
			var base_val := int(fb.get("default", 10))
			if meta is String:
				label = meta
			elif meta is Dictionary:
				label = str(meta.get("label", meta.get("name", label)))
				base_val = int(meta.get("default", meta.get("base", base_val)))
			entries.append({"key": key, "label": label, "default": base_val})
		_ext_entries_cache[s_key] = entries
		return entries

	if raw_ext is Array and not raw_ext.is_empty():
		for elem: Variant in raw_ext:
			if elem is String:
				var fb: Dictionary = fallback_map.get(elem, {})
				entries.append({"key": elem, "label": str(fb.get("label", elem)), "default": int(fb.get("default", 10))})
			elif elem is Dictionary:
				var key := str(elem.get("key", elem.get("id", "")))
				if not key.is_empty():
					var fb: Dictionary = fallback_map.get(key, {})
					entries.append({
						"key": key,
						"label": str(elem.get("label", elem.get("name", fb.get("label", key)))),
						"default": int(elem.get("default", elem.get("base", fb.get("default", 10)))),
					})
		if not entries.is_empty():
			_ext_entries_cache[s_key] = entries
			return entries

	for item: Dictionary in EXT_SKILL_FALLBACK:
		entries.append(item.duplicate())
	_ext_entries_cache[s_key] = entries
	return entries


static func _resolve_label(session: Object, key: String, fallback: String) -> String:
	if session != null and session.has_method("skill_label"):
		var label := str(session.skill_label(key)).strip_edges()
		if not label.is_empty() and label != key:
			return label
	return fallback


static func _resolve_value(session: Object, data: Dictionary, key: String, fallback: int) -> int:
	if session != null:
		if key == "luck" and session.get("luck") != null:
			return int(session.get("luck"))
		if session.has_method("skill_value"):
			return int(session.skill_value(key))

	if key == "luck":
		if data.has("luck") or data.has("幸运"):
			return int(data.get("luck", data.get("幸运", fallback)))

	for container_key: String in ["attributes", "attrs", "ext_skills", "skills"]:
		var bag: Variant = data.get(container_key)
		if bag is Dictionary and bag.has(key):
			return int(bag[key])

	if data.has(key) and (data[key] is int or data[key] is float):
		return int(data[key])
	return fallback


static func _is_portrait(ui: Object) -> bool:
	return ui != null and bool(ui.get("_portrait"))


static func _cached_plate_sb(plate_key: String, tint: Color, pad: Vector4) -> StyleBoxTexture:
	var key := "%s|%s|%s" % [plate_key, tint.to_html(true), str(pad)]
	if _plate_sb_cache.has(key):
		return _plate_sb_cache[key] as StyleBoxTexture
	var sb := UiAaaAssets.plate_stylebox(plate_key, tint, pad)
	_plate_sb_cache[key] = sb
	return sb


static func _cached_flat_sb(key: String, fill: Color, border: Color, border_all: int, border_bottom: int, radius: int, ix: int, iy: int) -> StyleBoxFlat:
	if _flat_sb_cache.has(key):
		return _flat_sb_cache[key] as StyleBoxFlat
	var sb := UiThemeBuilder.flat_box(fill, border, border_all, radius, ix, iy)
	if border_bottom > 0:
		sb.border_width_bottom = border_bottom
		sb.border_color = border
	_flat_sb_cache[key] = sb
	return sb


static func _load_display_font() -> Font:
	if _display_font_cache != null:
		return _display_font_cache
	if ResourceLoader.exists("res://art/display.otf"):
		_display_font_cache = load("res://art/display.otf") as Font
		if _display_font_cache != null:
			return _display_font_cache
	return ThemeDB.fallback_font


static func _cached_coin_tex() -> Texture2D:
	if _coin_tex_cache != null:
		return _coin_tex_cache
	if ResourceLoader.exists("res://art/ui_items/item_valuable.png"):
		_coin_tex_cache = UiAaaAssets.load_mipmapped_texture("res://art/ui_items/item_valuable.png")
	if _coin_tex_cache == null:
		_coin_tex_cache = UiAaaAssets.medallion("nav_save")
	return _coin_tex_cache


static func clear_caches() -> void:
	_display_font_cache = null
	_coin_tex_cache = null
	_plate_sb_cache.clear()
	_flat_sb_cache.clear()
	_bust_atlas_cache.clear()
	_ext_entries_cache.clear()
