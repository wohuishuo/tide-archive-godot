class_name DeductionBoard
extends Control
## Interactive visual Clue Deduction Web (AAA Dark-Gothic Archival Corkboard).
## Opaque obsidian-mahogany corkboard framed in stitched leather & antique-brass clasps,
## tilted aged dark-vellum index cards with subtle brass corner rivets & paper tooth,
## 3D shaded crimson wax thumbtacks, braided oxblood silk catenary cords with cast shadows,
## and a bottom deduced-conclusions ledger strip respecting Android 15 safe insets.

signal deduction_solved(deduction: Dictionary)
signal close_requested()

const CARD_TILTS_DEG := [-1.15, 1.35, 0.90, -1.45, -0.55, 1.15, -1.00, 0.80]

static var _cork_tex: Texture2D = null
static var _vellum_tex: Texture2D = null

var _serif: Font = null
var _sans: Font = null

var _clues: Array[String] = []
var _deductions: Array[Dictionary] = []
var _solved: Dictionary = {}
var _cards: Dictionary = {} # clue_text -> {holder, panel, btn, pin, pin_local, index, rot_deg, down, hover}
var _selected_clue: String = ""
var _thread_anim: float = 1.0
var _thread_tween: Tween = null
var _card_tweens: Dictionary = {} # clue_text -> Tween
var _ledger_styles_done: Dictionary = {}
var _ledger_styles_sealed: Dictionary = {}
var _shared_empty_sb: StyleBoxEmpty = StyleBoxEmpty.new()
var _fx_source: Object = null
var _audio_source: Object = null
var _last_solved_pair: Array[String] = []

var _outer_margin: MarginContainer = null
var _header_title: Label = null
var _status_label: Label = null
var _close_btn: Button = null
var _board_area: Control = null
var _thread_overlay: Control = null
var _board_scroll: ScrollContainer = null
var _board_content: Control = null
var _ledger_section: Control = null
var _ledger_count: Label = null
var _ledger_scroll: ScrollContainer = null
var _ledger_list: VBoxContainer = null

var _insight_scrim: ColorRect = null
var _insight_root: Control = null
var _insight_title: Label = null
var _insight_body: Label = null
var _insight_reward: Label = null
var _insight_seal: TextureRect = null
var _insight_ok: Button = null
var _insight_pair_label: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_serif = UiThemeBuilder.load_font("res://art/display.otf")
	_sans = UiThemeBuilder.load_font("res://art/interface.otf")
	_build_ui()
	resized.connect(_on_resized)
	_apply_safe_margins()
	set_process(false)


func _exit_tree() -> void:
	_kill_all_tweens()
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_kill_all_tweens()
		set_process(false)


func _kill_all_tweens() -> void:
	if _thread_tween != null and _thread_tween.is_valid():
		_thread_tween.kill()
	_thread_tween = null
	for k: Variant in _card_tweens:
		var tw: Variant = _card_tweens[k]
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_card_tweens.clear()


func bind_fx_audio(fx: Object, audio: Object) -> void:
	_fx_source = fx
	_audio_source = audio


func setup(clues: Array, deductions_cfg: Array, solved_ids: Array = []) -> void:
	_clues.clear()
	_deductions.clear()
	_solved.clear()
	_selected_clue = ""
	_last_solved_pair.clear()

	for c: Variant in clues:
		var cs := str(c).strip_edges()
		if not cs.is_empty() and not _clues.has(cs):
			_clues.append(cs)
	for sid: Variant in solved_ids:
		_solved[str(sid)] = true
	for raw_d: Variant in deductions_cfg:
		if not (raw_d is Dictionary):
			continue
		var d := (raw_d as Dictionary).duplicate(true)
		# Normalize both Phase 3 ({clue_a, clue_b, title, insight, reward_clue}) and legacy ({requires_all, text, clue})
		if not d.has("clue_a") and d.get("requires_all") is Array and (d["requires_all"] as Array).size() >= 2:
			d["clue_a"] = str(d["requires_all"][0])
			d["clue_b"] = str(d["requires_all"][1])
		if not d.has("insight") and d.has("text"):
			d["insight"] = str(d["text"])
		if not d.has("reward_clue") and d.has("clue"):
			d["reward_clue"] = str(d["clue"])
		if not str(d.get("clue_a", "")).is_empty() and not str(d.get("clue_b", "")).is_empty():
			_deductions.append(d)

	_apply_safe_margins()
	_rebuild_cards()
	_rebuild_ledger()
	_refresh_status()
	_hide_insight()
	_queue_board_redraw()


func _build_ui() -> void:
	# 1. Fully opaque obsidian-mahogany backing (zero HUD/dialogue bleed-through!)
	var opaque_bg := ColorRect.new()
	opaque_bg.name = "_OpaqueBoardBg"
	opaque_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opaque_bg.color = Color("#0b0a10")
	opaque_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(opaque_bg)

	# 2. Subtle procedural woven mahogany-obsidian felt/corkboard grain + radial gaslight pool
	var felt_rect := TextureRect.new()
	felt_rect.name = "_BoardFeltGrain"
	felt_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	felt_rect.texture = _get_cork_texture()
	felt_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	felt_rect.stretch_mode = TextureRect.STRETCH_TILE
	felt_rect.modulate = Color(1.0, 1.0, 1.0, 0.92)
	felt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(felt_rect)

	var vignette := Control.new()
	vignette.name = "_BoardLanternWash"
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.draw.connect(_draw_backdrop_wash.bind(vignette))
	add_child(vignette)

	# 3. Tactile leather & brass archival folio border framing the entire board (already includes 3D corner clasps)
	var folio_frame := UiAaaAssets.make_plate_nine_patch("modal_folio_frame")
	folio_frame.name = "_BoardFolioFrame"
	folio_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	folio_frame.modulate = Color(0.95, 0.92, 0.88, 0.96)
	add_child(folio_frame)

	# Subtle warm gaslight floating archival dust motes (instant no-op in headless)
	UiMotion.attach_ambient_motes(self, "dust", 18, true)

	# 4. Main vertical layout inside safe area + frame margins (clears stitched inner rail cleanly)
	_outer_margin = MarginContainer.new()
	_outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_outer_margin.add_theme_constant_override("margin_left", 36)
	_outer_margin.add_theme_constant_override("margin_right", 36)
	_outer_margin.add_theme_constant_override("margin_top", 34)
	_outer_margin.add_theme_constant_override("margin_bottom", 44)
	add_child(_outer_margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_outer_margin.add_child(outer)

	# Header bar
	var header_pad := MarginContainer.new()
	header_pad.add_theme_constant_override("margin_left", 8)
	header_pad.add_theme_constant_override("margin_right", 6)
	header_pad.add_theme_constant_override("margin_top", 6)
	header_pad.add_theme_constant_override("margin_bottom", 2)
	outer.add_child(header_pad)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 12)
	hrow.alignment = BoxContainer.ALIGNMENT_CENTER
	header_pad.add_child(hrow)

	var med := TextureRect.new()
	med.texture = UiAaaAssets.medallion("nav_deduce")
	med.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	med.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	med.custom_minimum_size = Vector2(52.0, 52.0)
	med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	med.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hrow.add_child(med)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_box.add_theme_constant_override("separation", 2)
	hrow.add_child(title_box)

	_header_title = Label.new()
	_header_title.text = "线索推理板"
	if _serif != null:
		_header_title.add_theme_font_override("font", _serif)
	_header_title.add_theme_font_size_override("font_size", 30)
	_header_title.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_header_title.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.90))
	_header_title.add_theme_constant_override("shadow_offset_x", 0)
	_header_title.add_theme_constant_override("shadow_offset_y", 2)
	_header_title.add_theme_constant_override("shadow_outline_size", 2)
	title_box.add_child(_header_title)

	_status_label = Label.new()
	_status_label.text = "依次轻点两条线索，以红线串联真相"
	if _sans != null:
		_status_label.add_theme_font_override("font", _sans)
	_status_label.add_theme_font_size_override("font_size", 18)
	_status_label.add_theme_color_override("font_color", Color("#c2ae8a"))
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_box.add_child(_status_label)

	_close_btn = Button.new()
	_close_btn.text = "返回"
	_close_btn.custom_minimum_size = Vector2(124.0, 66.0)
	_close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _serif != null:
		_close_btn.add_theme_font_override("font", _serif)
	_close_btn.add_theme_font_size_override("font_size", 22)
	_close_btn.add_theme_color_override("font_color", Color("#f2e8d6"))
	_close_btn.add_theme_color_override("font_hover_color", UiThemeBuilder.BRASS_BRIGHT)
	_close_btn.add_theme_color_override("font_pressed_color", Color("#ffffff"))
	_close_btn.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.90))
	_close_btn.add_theme_constant_override("shadow_offset_x", 0)
	_close_btn.add_theme_constant_override("shadow_offset_y", 1)
	_close_btn.add_theme_constant_override("outline_size", 0)
	var close_states := UiAaaAssets.plate_button_states("title_sub_plaque", Vector4(34.0, 12.0, 34.0, 12.0))
	_close_btn.add_theme_stylebox_override("normal", close_states["normal"])
	_close_btn.add_theme_stylebox_override("hover", close_states["hover"])
	_close_btn.add_theme_stylebox_override("pressed", close_states["pressed"])
	_close_btn.add_theme_stylebox_override("disabled", close_states["disabled"])
	_close_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiAaaAssets.apply_foil(_close_btn, {"plate_key": "title_sub_plaque", "idle_breath": 0.14, "foil_strength": 0.34})
	UiMotion.attach_press_juice(_close_btn, 0.955, 1.025, false, true)
	_close_btn.pressed.connect(_on_close_pressed)
	hrow.add_child(_close_btn)

	# Ornate brass hairline divider below header
	outer.add_child(UiAaaAssets.make_divider(20.0, Color(1.0, 0.96, 0.88, 0.92)))

	# Interactive corkboard canvas (supports scrolling smoothly if >6 clues)
	_board_scroll = ScrollContainer.new()
	_board_scroll.name = "_BoardScroll"
	_board_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_board_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_style_thin_brass_scrollbar(_board_scroll)
	outer.add_child(_board_scroll)

	_board_area = Control.new()
	_board_area.name = "DeductionCanvas"
	_board_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_area.clip_contents = true
	_board_area.draw.connect(_draw_board_grid)
	_board_scroll.add_child(_board_area)
	_board_scroll.resized.connect(_layout_cards)

	_board_content = _board_area

	_thread_overlay = Control.new()
	_thread_overlay.name = "DeductionThreadOverlay"
	_thread_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_thread_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thread_overlay.z_index = 6
	_thread_overlay.draw.connect(_draw_board_threads)
	_board_area.add_child(_thread_overlay)

	# Tactile bottom conclusions ledger strip ("已解锁推论")
	_build_ledger_strip(outer)

	# Full-screen breakthrough reveal modal
	_build_insight_banner()


func _build_ledger_strip(parent_vbox: VBoxContainer) -> void:
	_ledger_section = VBoxContainer.new()
	_ledger_section.name = "_DeductionLedgerStrip"
	_ledger_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ledger_section.custom_minimum_size = Vector2(0.0, 268.0)
	(_ledger_section as VBoxContainer).add_theme_constant_override("separation", 8)
	parent_vbox.add_child(_ledger_section)

	_ledger_section.add_child(UiAaaAssets.make_divider(18.0, Color(1.0, 0.96, 0.88, 0.85)))

	var lhead_pad := MarginContainer.new()
	lhead_pad.add_theme_constant_override("margin_left", 6)
	lhead_pad.add_theme_constant_override("margin_right", 6)
	_ledger_section.add_child(lhead_pad)

	var lhead := HBoxContainer.new()
	lhead.add_theme_constant_override("separation", 10)
	lhead.alignment = BoxContainer.ALIGNMENT_CENTER
	lhead_pad.add_child(lhead)

	var book_icon := TextureRect.new()
	book_icon.texture = UiAaaAssets.medallion("nav_notebook")
	book_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	book_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	book_icon.custom_minimum_size = Vector2(30.0, 30.0)
	book_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	book_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lhead.add_child(book_icon)

	var ltitle := Label.new()
	ltitle.text = "已解锁推论"
	if _serif != null:
		ltitle.add_theme_font_override("font", _serif)
	ltitle.add_theme_font_size_override("font_size", 22)
	ltitle.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	ltitle.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.88))
	ltitle.add_theme_constant_override("shadow_offset_y", 1)
	lhead.add_child(ltitle)

	_ledger_count = Label.new()
	_ledger_count.text = "0 / 0"
	if _serif != null:
		_ledger_count.add_theme_font_override("font", _serif)
	_ledger_count.add_theme_font_size_override("font_size", 19)
	_ledger_count.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	_ledger_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhead.add_child(_ledger_count)

	var lhint := Label.new()
	lhint.text = "轻点已解条目回看详情"
	if _sans != null:
		lhint.add_theme_font_override("font", _sans)
	lhint.add_theme_font_size_override("font_size", 18)
	lhint.add_theme_color_override("font_color", Color("#9c938a"))
	lhead.add_child(lhint)

	_ledger_scroll = ScrollContainer.new()
	_ledger_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ledger_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ledger_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_ledger_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_style_thin_brass_scrollbar(_ledger_scroll)
	_ledger_section.add_child(_ledger_scroll)

	var list_pad := MarginContainer.new()
	list_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_pad.add_theme_constant_override("margin_left", 4)
	list_pad.add_theme_constant_override("margin_right", 8)
	list_pad.add_theme_constant_override("margin_top", 2)
	list_pad.add_theme_constant_override("margin_bottom", 8)
	_ledger_scroll.add_child(list_pad)

	_ledger_list = VBoxContainer.new()
	_ledger_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ledger_list.add_theme_constant_override("separation", 10)
	list_pad.add_child(_ledger_list)


func _rebuild_ledger() -> void:
	if not is_instance_valid(_ledger_list):
		return
	for ch: Node in _ledger_list.get_children():
		_ledger_list.remove_child(ch)
		ch.queue_free()

	var total := _deductions.size()
	var done_count := 0
	for d: Dictionary in _deductions:
		if _solved.has(str(d.get("id", ""))):
			done_count += 1
	if is_instance_valid(_ledger_count):
		_ledger_count.text = "%d / %d" % [done_count, total]

	if total == 0:
		var empty_lbl := Label.new()
		empty_lbl.text = "本案尚未收录可串联的推论卷宗"
		if _sans != null:
			empty_lbl.add_theme_font_override("font", _sans)
		empty_lbl.add_theme_font_size_override("font_size", 18)
		empty_lbl.add_theme_color_override("font_color", Color("#8f867d"))
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.custom_minimum_size.y = 72.0
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_ledger_list.add_child(empty_lbl)
		return

	# Show solved deductions first, then sealed pending slots
	var ordered: Array[Dictionary] = []
	for d: Dictionary in _deductions:
		if _solved.has(str(d.get("id", ""))):
			ordered.append(d)
	for d: Dictionary in _deductions:
		if not _solved.has(str(d.get("id", ""))):
			ordered.append(d)

	for i in ordered.size():
		var d: Dictionary = ordered[i]
		var did := str(d.get("id", ""))
		var is_done := _solved.has(did)
		var card := _make_ledger_card(d, is_done, i + 1)
		_ledger_list.add_child(card)


func _make_ledger_card(ded: Dictionary, is_done: bool, seq_no: int) -> Control:
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, 144.0 if is_done else 84.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.flat = false
	btn.disabled = not is_done
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_done else Control.CURSOR_ARROW

	_ensure_ledger_styles()
	var styles := _ledger_styles_done if is_done else _ledger_styles_sealed
	btn.add_theme_stylebox_override("normal", styles["normal"])
	btn.add_theme_stylebox_override("hover", styles["hover"])
	btn.add_theme_stylebox_override("pressed", styles["pressed"])
	btn.add_theme_stylebox_override("disabled", styles["disabled"])
	btn.add_theme_stylebox_override("focus", _shared_empty_sb)

	# Accent left bar overlay for strong material separation (crimson-brass when solved, muted patina when sealed)
	var accent_rail := ColorRect.new()
	accent_rail.color = Color("#a82336") if is_done else Color("#5e4d3268")
	accent_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent_rail.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	accent_rail.offset_right = 4.0
	btn.add_child(accent_rail)

	if is_done:
		# Subtle dark parchment fiber tooth inside solved card
		var tooth := TextureRect.new()
		tooth.texture = _get_vellum_texture()
		tooth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tooth.stretch_mode = TextureRect.STRETCH_TILE
		tooth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tooth.offset_left = 4.0
		tooth.modulate = Color(1.0, 0.96, 0.90, 0.16)
		tooth.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(tooth)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	btn.add_child(pad)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 3)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_col)

	var title_lbl := Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _serif != null:
		title_lbl.add_theme_font_override("font", _serif)
	if is_done:
		title_lbl.text = str(ded.get("title", "核心推论"))
		title_lbl.add_theme_font_size_override("font_size", 21)
		title_lbl.add_theme_color_override("font_color", Color("#f2e8d6"))
		title_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.03, 0.85))
		title_lbl.add_theme_constant_override("shadow_offset_y", 1)
	else:
		title_lbl.text = "封存推论卷宗 · %02d" % seq_no
		title_lbl.add_theme_font_size_override("font_size", 19)
		title_lbl.add_theme_color_override("font_color", Color("#8e8378"))
	text_col.add_child(title_lbl)

	var body_lbl := Label.new()
	body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _sans != null:
		body_lbl.add_theme_font_override("font", _sans)
	body_lbl.add_theme_font_size_override("font_size", 18)
	if is_done:
		var raw_insight := str(ded.get("insight", ded.get("text", ""))).strip_edges()
		if raw_insight.length() > 30:
			raw_insight = raw_insight.substr(0, 30) + "…"
		body_lbl.text = raw_insight
		body_lbl.max_lines_visible = 2
		body_lbl.add_theme_color_override("font_color", Color("#c6bcad"))
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		body_lbl.text = "尚待串联两条关联线索以启封真相"
		body_lbl.add_theme_color_override("font_color", Color("#6d655e"))
	text_col.add_child(body_lbl)

	if is_done:
		var pair_lbl := Label.new()
		pair_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _sans != null:
			pair_lbl.add_theme_font_override("font", _sans)
		pair_lbl.add_theme_font_size_override("font_size", 18)
		pair_lbl.add_theme_color_override("font_color", Color("#c8a566"))
		pair_lbl.text = "%s  —  %s" % [str(ded.get("clue_a", "")), str(ded.get("clue_b", ""))]
		pair_lbl.clip_text = true
		pair_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text_col.add_child(pair_lbl)

		var seal := TextureRect.new()
		seal.texture = UiAaaAssets.ornament("wax_seal_gold")
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal.custom_minimum_size = Vector2(46.0, 46.0)
		seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seal.pivot_offset = Vector2(23.0, 23.0)
		seal.rotation_degrees = -6.0 if (seq_no % 2 == 1) else 5.0
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(seal)

		# Keep hover_scale=1.0 inside ScrollContainer so drag-scrolling never flickers/jitters cards.
		UiMotion.attach_press_juice(btn, 0.985, 1.0, false, true)
		btn.pressed.connect(_show_insight.bind(ded))
	else:
		var dim_med := TextureRect.new()
		dim_med.texture = UiAaaAssets.medallion("nav_deduce")
		dim_med.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dim_med.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dim_med.custom_minimum_size = Vector2(36.0, 36.0)
		dim_med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dim_med.modulate = Color(0.56, 0.50, 0.44, 0.40)
		dim_med.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(dim_med)

	return btn


func _rebuild_cards() -> void:
	for k: Variant in _cards:
		var entry: Dictionary = _cards[k]
		if is_instance_valid(entry.get("holder") as Object):
			(entry["holder"] as Node).queue_free()
	_cards.clear()
	for k2: Variant in _card_tweens:
		var tw: Variant = _card_tweens[k2]
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_card_tweens.clear()

	for i in _clues.size():
		var clue_text := _clues[i]
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.z_index = 2
		_board_area.add_child(holder)

		# Custom tactile dark-vellum index card backing (gradient tooth, rivets, drop shadow)
		var card_bg := Control.new()
		card_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_bg.draw.connect(_draw_clue_card.bind(card_bg, clue_text))
		holder.add_child(card_bg)

		# Inner content layout
		var pad := MarginContainer.new()
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 16)
		pad.add_theme_constant_override("margin_right", 16)
		pad.add_theme_constant_override("margin_top", 34)
		pad.add_theme_constant_override("margin_bottom", 12)
		holder.add_child(pad)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 4)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_child(cv)

		# Delicate archival category header inside card (index tint + mini hairline)
		var meta_row := HBoxContainer.new()
		meta_row.alignment = BoxContainer.ALIGNMENT_CENTER
		meta_row.add_theme_constant_override("separation", 6)
		meta_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(meta_row)

		var icon_name := "nav_notebook" if (i % 2 == 0) else "nav_deduce"
		var mini_icon := TextureRect.new()
		mini_icon.texture = UiAaaAssets.medallion(icon_name)
		mini_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mini_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mini_icon.custom_minimum_size = Vector2(20.0, 20.0)
		mini_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mini_icon.modulate = Color(1.0, 0.94, 0.84, 0.86)
		mini_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meta_row.add_child(mini_icon)

		var cat_lbl := Label.new()
		cat_lbl.text = "证物 %02d" % (i + 1)
		if _sans != null:
			cat_lbl.add_theme_font_override("font", _sans)
		cat_lbl.add_theme_font_size_override("font_size", 18)
		cat_lbl.add_theme_color_override("font_color", Color("#a99573"))
		cat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meta_row.add_child(cat_lbl)

		var lbl := Label.new()
		lbl.text = clue_text
		if _serif != null:
			lbl.add_theme_font_override("font", _serif)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 21)
		lbl.add_theme_color_override("font_color", Color("#efe6d6"))
		lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.015, 0.03, 0.88))
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 1)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(lbl)

		# Full-card invisible hit button
		var btn := Button.new()
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.tooltip_text = clue_text
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_stylebox_override("normal", _shared_empty_sb)
		btn.add_theme_stylebox_override("hover", _shared_empty_sb)
		btn.add_theme_stylebox_override("pressed", _shared_empty_sb)
		btn.add_theme_stylebox_override("focus", _shared_empty_sb)
		btn.pressed.connect(_on_clue_tapped.bind(clue_text))
		btn.button_down.connect(_on_card_press_visual.bind(clue_text, true))
		btn.button_up.connect(_on_card_press_visual.bind(clue_text, false))
		btn.mouse_entered.connect(_on_card_hover_visual.bind(clue_text, true))
		btn.mouse_exited.connect(_on_card_hover_visual.bind(clue_text, false))
		holder.add_child(btn)

		var rot_deg := float(CARD_TILTS_DEG[i % CARD_TILTS_DEG.size()])
		_cards[clue_text] = {
			"holder": holder,
			"card_bg": card_bg,
			"lbl": lbl,
			"cat_lbl": cat_lbl,
			"btn": btn,
			"pin": Vector2.ZERO,
			"pin_local": Vector2.ZERO,
			"index": i,
			"rot_deg": rot_deg,
			"hover": false,
			"down": false,
		}

	if is_instance_valid(_thread_overlay):
		_board_area.move_child(_thread_overlay, _board_area.get_child_count() - 1)
	_layout_cards()


func _on_resized() -> void:
	_apply_safe_margins()
	_layout_cards()


func _apply_safe_margins() -> void:
	if not is_instance_valid(_outer_margin):
		return
	var insets := UiThemeBuilder.safe_insets(self, float(UiThemeBuilder.SAFE_BOTTOM_MIN), 36.0)
	var top_pad := maxf(float(insets.get("top", 0.0)), 32.0)
	var bot_pad := maxf(float(insets.get("bottom", 0.0)), 42.0)
	var side_pad := maxf(float(insets.get("left", 0.0)), 34.0)
	var right_pad := maxf(float(insets.get("right", 0.0)), 34.0)
	_outer_margin.add_theme_constant_override("margin_left", int(roundf(side_pad)))
	_outer_margin.add_theme_constant_override("margin_right", int(roundf(right_pad)))
	_outer_margin.add_theme_constant_override("margin_top", int(roundf(top_pad)))
	_outer_margin.add_theme_constant_override("margin_bottom", int(roundf(bot_pad)))
	if is_instance_valid(_ledger_section):
		var avail_h := size.y if size.y > 200.0 else 1280.0
		var ledger_h := clampf(avail_h * 0.312, 304.0, 404.0)
		_ledger_section.custom_minimum_size.y = ledger_h


func _layout_cards() -> void:
	if not is_instance_valid(_board_area):
		return
	var view_w := _board_scroll.size.x if (is_instance_valid(_board_scroll) and _board_scroll.size.x > 64.0) else maxf(size.x - 48.0, 320.0)
	var view_h := _board_scroll.size.y if (is_instance_valid(_board_scroll) and _board_scroll.size.y > 64.0) else maxf(size.y * 0.56, 360.0)

	if _clues.is_empty():
		_board_area.custom_minimum_size = Vector2(0.0, view_h)
		_layout_insight_banner()
		_queue_board_redraw()
		return

	var cols := 2
	var pad_x := 16.0 if view_w < 520.0 else 24.0
	var gap_x := clampf(view_w * 0.068, 22.0, 48.0)
	var card_w := clampf((view_w - pad_x * 2.0 - gap_x) / float(cols), 180.0, 316.0)
	var rows := ceili(float(_clues.size()) / float(cols))
	var usable_h := maxf(view_h - 48.0, 260.0)
	var row_step := clampf(usable_h / float(maxi(rows, 1)), 142.0, 200.0)
	var card_h := clampf(row_step * 0.72, 108.0, 140.0)
	var total_grid_h := float(maxi(rows - 1, 0)) * row_step + card_h + 26.0
	var canvas_h := maxf(view_h, total_grid_h + 52.0)

	# IMPORTANT: Keep X minimum 0.0 so ScrollContainer ALWAYS shrinks cleanly on tall/narrow screens!
	_board_area.custom_minimum_size = Vector2(0.0, canvas_h)
	_board_area.size = Vector2(view_w, canvas_h)

	var grid_w := card_w * float(cols) + gap_x
	var start_x := (view_w - grid_w) * 0.5
	var start_y := maxf(28.0, (canvas_h - total_grid_h) * 0.44)

	for i in _clues.size():
		var clue_text := _clues[i]
		if not _cards.has(clue_text):
			continue
		var entry: Dictionary = _cards[clue_text]
		var holder := entry["holder"] as Control
		var col := i % cols
		var row := i / cols
		var is_odd_last := (_clues.size() % 2 == 1 and i == _clues.size() - 1)
		var px := start_x + (grid_w - card_w) * 0.5 if is_odd_last else start_x + float(col) * (card_w + gap_x)
		# Subtle organic pinned offset so the board looks handcrafted, never a rigid CAD table
		var stagger_y := 0.0
		if not is_odd_last:
			stagger_y = 22.0 if col == 1 else 0.0
		else:
			stagger_y = 8.0
		var py := start_y + float(row) * row_step + stagger_y

		var rot_deg := 0.35 if is_odd_last else float(entry["rot_deg"])
		holder.position = Vector2(px, py)
		holder.size = Vector2(card_w, card_h)
		holder.pivot_offset = Vector2(card_w * 0.5, card_h * 0.5)
		holder.rotation_degrees = rot_deg

		# Compute exact world pin anchor accounting for holder rotation!
		var pin_local := Vector2(card_w * 0.5, 14.0)
		var pivot := holder.pivot_offset
		var pin_board := holder.position + pivot + (pin_local - pivot).rotated(deg_to_rad(rot_deg))
		entry["pin"] = pin_board
		entry["pin_local"] = pin_local
		entry["rot_deg"] = rot_deg
		var lbl := entry.get("lbl") as Label
		if is_instance_valid(lbl):
			lbl.add_theme_font_size_override("font_size", 18 if card_w < 236.0 else 21)
		_cards[clue_text] = entry

	_update_card_highlights()
	_layout_insight_banner()
	_queue_board_redraw()


func _queue_board_redraw() -> void:
	if is_instance_valid(_board_area):
		_board_area.queue_redraw()
	if is_instance_valid(_thread_overlay):
		_thread_overlay.queue_redraw()
	for clue_text: String in _cards:
		var bg: Variant = (_cards[clue_text] as Dictionary).get("card_bg")
		if is_instance_valid(bg as Object):
			(bg as Control).queue_redraw()


func _is_clue_in_solved(clue_text: String) -> bool:
	for d: Dictionary in _deductions:
		if _solved.has(str(d.get("id", ""))):
			if str(d.get("clue_a", "")) == clue_text or str(d.get("clue_b", "")) == clue_text:
				return true
	return false


func _update_card_highlights() -> void:
	for clue_text: String in _cards:
		var entry: Dictionary = _cards[clue_text]
		var is_sel := clue_text == _selected_clue
		var in_solved := _is_clue_in_solved(clue_text)
		var lbl := entry.get("lbl") as Label
		var cat_lbl := entry.get("cat_lbl") as Label
		if is_instance_valid(lbl):
			lbl.add_theme_color_override("font_color", Color("#fff6e4") if is_sel else (Color("#f0e6d4") if in_solved else Color("#e6dccb")))
		if is_instance_valid(cat_lbl):
			cat_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if is_sel else (Color("#d2af6f") if in_solved else Color("#a18f71")))
		var holder := entry.get("holder") as Control
		if is_instance_valid(holder):
			holder.z_index = 5 if is_sel else (3 if in_solved else 2)
		var bg := entry.get("card_bg") as Control
		if is_instance_valid(bg):
			bg.queue_redraw()


func _draw_clue_card(card: Control, clue_text: String) -> void:
	var w := card.size.x
	var h := card.size.y
	if w < 10.0 or h < 10.0:
		return
	var is_sel := clue_text == _selected_clue
	var in_solved := _is_clue_in_solved(clue_text)
	var entry: Dictionary = _cards.get(clue_text, {})
	var is_hover := bool(entry.get("hover", false))
	var rect := Rect2(Vector2.ZERO, Vector2(w, h))

	# Soft layered cast drop shadow on corkboard (gives physical floating thickness!)
	card.draw_rect(Rect2(Vector2(4.0, 9.0), Vector2(w, h)), Color(0.0, 0.0, 0.0, 0.34), true)
	card.draw_rect(Rect2(Vector2(2.0, 5.0), Vector2(w, h)), Color(0.0, 0.0, 0.0, 0.42), true)

	# Selected antique-brass outer halo
	if is_sel:
		card.draw_rect(Rect2(Vector2(-3.0, -3.0), Vector2(w + 6.0, h + 6.0)), Color(0.89, 0.75, 0.44, 0.24), true)

	# Warm obsidian-vellum card substrate (#1c1822 base + #231e2b inner tooth)
	var base_col := Color("#261f2d") if is_sel else (Color("#201a26") if in_solved else Color("#1c1822"))
	if is_hover and not is_sel:
		base_col = base_col.lightened(0.06)
	card.draw_rect(rect, base_col, true)

	# Subtle parchment tooth texture tile
	var tooth := _get_vellum_texture()
	if tooth != null:
		card.draw_texture_rect(tooth, rect, true, Color(1.0, 0.94, 0.86, 0.32 if is_sel else 0.22))

	# Inner vellum cushion highlight (#231e2b upper-left lit wash)
	card.draw_rect(Rect2(Vector2(2.0, 2.0), Vector2(w - 4.0, h * 0.44)), Color(0.20, 0.165, 0.25, 0.28), true)

	# Subtle archival ruled ledger lines inside the card face
	var rule_col := Color(0.91, 0.85, 0.74, 0.055)
	var ry := 44.0
	while ry < h - 14.0:
		card.draw_line(Vector2(14.0, ry), Vector2(w - 14.0, ry), rule_col, 1.0)
		ry += 22.0

	# Top-edge crimson/brass index ribbon stripe (subtle archival tab accent)
	var strip_col := Color(0.89, 0.75, 0.44, 0.82) if is_sel else (Color(0.65, 0.14, 0.22, 0.88) if in_solved else Color(0.78, 0.65, 0.40, 0.36))
	card.draw_rect(Rect2(Vector2(0.0, 0.0), Vector2(w, 3.0)), strip_col, true)

	# Inner recessed brass border
	var border_col := Color("#e2c68c") if is_sel else (Color("#c8a5669a") if in_solved else (Color("#c8a56674") if is_hover else Color("#c8a56648")))
	card.draw_rect(rect, border_col, false, 1.6 if is_sel else 1.1)
	card.draw_rect(Rect2(Vector2(5.0, 5.0), Vector2(w - 10.0, h - 10.0)), Color(border_col.r, border_col.g, border_col.b, 0.22 if not is_sel else 0.42), false, 1.0)

	# Delicate L-shaped antique-brass corner brackets & micro rivets
	var bl := 11.0
	var bcol := Color(border_col.r, border_col.g, border_col.b, 0.92 if (is_sel or in_solved) else 0.64)
	var corners := [
		[Vector2(2.0, 2.0), Vector2(1.0, 1.0)],
		[Vector2(w - 2.0, 2.0), Vector2(-1.0, 1.0)],
		[Vector2(2.0, h - 2.0), Vector2(1.0, -1.0)],
		[Vector2(w - 2.0, h - 2.0), Vector2(-1.0, -1.0)],
	]
	for cf: Array in corners:
		var p := cf[0] as Vector2
		var dir := cf[1] as Vector2
		card.draw_line(p, p + Vector2(dir.x * bl, 0.0), bcol, 2.0, true)
		card.draw_line(p, p + Vector2(0.0, dir.y * bl), bcol, 2.0, true)
		var rivet_p := p + Vector2(dir.x * 5.5, dir.y * 5.5)
		card.draw_circle(rivet_p, 1.6, bcol)

	# Small darkened pin eyelet hole right under where the 3D wax thumbtack anchors
	var eyelet := Vector2(w * 0.5, 14.0)
	card.draw_circle(eyelet, 5.0, Color(0.03, 0.02, 0.04, 0.68))
	card.draw_arc(eyelet, 5.4, 0.0, TAU, 16, Color(border_col.r, border_col.g, border_col.b, 0.50), 1.0, true)


func _on_card_press_visual(clue_text: String, is_down: bool) -> void:
	if not _cards.has(clue_text):
		return
	var entry: Dictionary = _cards[clue_text]
	entry["down"] = is_down
	_cards[clue_text] = entry
	_animate_card_scale(clue_text, 0.965 if is_down else (1.022 if bool(entry.get("hover", false)) else 1.0))


func _on_card_hover_visual(clue_text: String, is_hover: bool) -> void:
	if not _cards.has(clue_text):
		return
	var entry: Dictionary = _cards[clue_text]
	entry["hover"] = is_hover
	_cards[clue_text] = entry
	var bg := entry.get("card_bg") as Control
	if is_instance_valid(bg):
		bg.queue_redraw()
	if not bool(entry.get("down", false)):
		_animate_card_scale(clue_text, 1.022 if is_hover else 1.0)


func _animate_card_scale(clue_text: String, target_scale: float) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	if not _cards.has(clue_text):
		return
	var holder := (_cards[clue_text] as Dictionary).get("holder") as Control
	if not is_instance_valid(holder):
		return
	var old_tw: Variant = _card_tweens.get(clue_text)
	if old_tw is Tween and (old_tw as Tween).is_valid():
		(old_tw as Tween).kill()
	var tw := holder.create_tween()
	tw.set_trans(Tween.TRANS_BACK if target_scale >= 1.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "scale", Vector2(target_scale, target_scale), 0.14)
	_card_tweens[clue_text] = tw


func _on_close_pressed() -> void:
	close_requested.emit()


func _on_clue_tapped(clue_text: String) -> void:
	var audio := _resolve_audio()
	if _selected_clue.is_empty():
		_selected_clue = clue_text
		if audio != null and audio.has_method("play_sfx"):
			audio.call("play_sfx", "clue_stamp")
		_status_label.text = "已选：「%s」· 请再点另一条线索" % clue_text
		_update_card_highlights()
		_queue_board_redraw()
		return

	if _selected_clue == clue_text:
		_selected_clue = ""
		_refresh_status()
		_update_card_highlights()
		_queue_board_redraw()
		return

	var a := _selected_clue
	var b := clue_text
	_selected_clue = ""
	var matched := _find_matching_deduction(a, b)
	if not matched.is_empty():
		var did := str(matched.get("id", a + "|" + b))
		_solved[did] = true
		_last_solved_pair = [a, b]
		_animate_thread_reveal()
		if audio != null and audio.has_method("play_sfx"):
			audio.call("play_sfx", "psych_insight")
		var fx := _resolve_fx()
		if fx != null and is_instance_valid(fx) and _cards.has(a) and _cards.has(b):
			var mid: Vector2 = ((_cards[a]["pin"] as Vector2) + (_cards[b]["pin"] as Vector2)) * 0.5 + _board_area.global_position
			if fx.has_method("play_combat_vfx"):
				fx.call("play_combat_vfx", "bribe", mid)
		_rebuild_ledger()
		_show_insight(matched)
		deduction_solved.emit(matched)
		_refresh_status()
	else:
		if audio != null and audio.has_method("play_sfx"):
			audio.call("play_sfx", "click")
		_status_label.text = "「%s」与「%s」尚无直接关联" % [a, b]
	_update_card_highlights()
	_queue_board_redraw()


func _find_matching_deduction(a: String, b: String) -> Dictionary:
	for d: Dictionary in _deductions:
		var da := str(d.get("clue_a", ""))
		var db := str(d.get("clue_b", ""))
		if (da == a and db == b) or (da == b and db == a):
			return d
	return {}


func _animate_thread_reveal() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		_thread_anim = 1.0
		_queue_board_redraw()
		return
	if _thread_tween != null and _thread_tween.is_valid():
		_thread_tween.kill()
	_thread_anim = 0.0
	var self_id := get_instance_id()
	_thread_tween = create_tween().bind_node(self)
	_thread_tween.tween_method(func(v: float) -> void:
		var obj: Object = instance_from_id(self_id)
		if obj is DeductionBoard:
			var board := obj as DeductionBoard
			board._thread_anim = v
			board._queue_board_redraw()
	, 0.0, 1.0, 0.56).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw_backdrop_wash(ctrl: Control) -> void:
	var w := ctrl.size.x
	var h := ctrl.size.y
	if w < 10.0 or h < 10.0:
		return
	# Subtle warm mahogany-amber gaslight pool over upper-center corkboard
	var center := Vector2(w * 0.5, h * 0.37)
	var max_r := maxf(w, h) * 0.76
	for i in range(12, 0, -1):
		var frac := float(i) / 12.0
		var r := max_r * frac
		var a := pow(1.0 - frac, 1.15) * 0.22
		ctrl.draw_circle(center, r, Color(0.32, 0.17, 0.13, a))
	# Edge darkening burnish
	ctrl.draw_rect(Rect2(Vector2.ZERO, Vector2(w, 96.0)), Color(0.02, 0.015, 0.03, 0.35), true)
	ctrl.draw_rect(Rect2(Vector2(0.0, h - 120.0), Vector2(w, 120.0)), Color(0.02, 0.015, 0.03, 0.48), true)


func _draw_board_grid() -> void:
	var bw := _board_area.size.x
	var bh := _board_area.size.y
	if bw < 10.0 or bh < 10.0:
		return

	# Very subtle Victorian cartography cross-rules & compass rose watermark (zero harsh CAD grid!)
	var line_col := Color(0.78, 0.65, 0.42, 0.038)
	var step := 88.0
	var x := step
	while x < bw:
		_board_area.draw_line(Vector2(x, 0.0), Vector2(x, bh), line_col, 1.0)
		x += step
	var y := step
	while y < bh:
		_board_area.draw_line(Vector2(0.0, y), Vector2(bw, y), line_col, 1.0)
		y += step

	# Soft engraved compass astrolabe rings behind the cards
	var c := Vector2(bw * 0.5, bh * 0.48)
	var r_outer := minf(bw, bh) * 0.42
	var ring_col := Color(0.78, 0.65, 0.42, 0.055)
	_board_area.draw_arc(c, r_outer, 0.0, TAU, 72, ring_col, 1.2, true)
	_board_area.draw_arc(c, r_outer * 0.68, 0.0, TAU, 56, Color(0.78, 0.65, 0.42, 0.040), 1.0, true)
	_board_area.draw_arc(c, r_outer * 0.34, 0.0, TAU, 40, Color(0.78, 0.65, 0.42, 0.035), 1.0, true)
	for k in 8:
		var ang := float(k) * (TAU / 8.0)
		var d := Vector2(cos(ang), sin(ang))
		var inner_r := r_outer * (0.28 if k % 2 == 0 else 0.88)
		_board_area.draw_line(c + d * inner_r, c + d * (r_outer + 8.0), Color(0.78, 0.65, 0.42, 0.042), 1.0, true)


func _draw_board_threads() -> void:
	var canvas := _thread_overlay if is_instance_valid(_thread_overlay) else _board_area
	# 1. Draw solved braided oxblood silk catenary cords with soft cast shadows
	for d: Dictionary in _deductions:
		var did := str(d.get("id", ""))
		if not _solved.has(did):
			continue
		var a := str(d.get("clue_a", ""))
		var b := str(d.get("clue_b", ""))
		if not _cards.has(a) or not _cards.has(b):
			continue
		var p0: Vector2 = _cards[a]["pin"] as Vector2
		var p1: Vector2 = _cards[b]["pin"] as Vector2
		var is_latest := (_last_solved_pair.size() == 2 and ((_last_solved_pair[0] == a and _last_solved_pair[1] == b) or (_last_solved_pair[0] == b and _last_solved_pair[1] == a)))
		var frac := _thread_anim if is_latest else 1.0
		_draw_silk_thread(canvas, p0, p1, frac, is_latest)

	# 2. Draw 3D shaded crimson/gold wax thumbtacks on top so cords physically wrap under pins!
	for clue_text: String in _cards:
		var pin: Vector2 = _cards[clue_text]["pin"] as Vector2
		var is_sel := clue_text == _selected_clue
		if is_sel:
			canvas.draw_arc(pin, 16.5, 0.0, TAU, 32, Color(0.92, 0.78, 0.44, 0.44), 2.0, true)
			canvas.draw_arc(pin, 21.5, 0.0, TAU, 32, Color(0.92, 0.78, 0.44, 0.22), 1.4, true)
		_draw_wax_thumbtack(canvas, pin, is_sel)


func _draw_silk_thread(canvas: Control, p0: Vector2, p1: Vector2, frac: float, highlight: bool) -> void:
	var dist := p0.distance_to(p1)
	var sag := clampf(dist * 0.16 + 10.0, 22.0, 62.0)
	var ctrl := (p0 + p1) * 0.5 + Vector2(0.0, sag)
	var segs := 36
	var max_seg := maxi(2, int(round(float(segs) * clampf(frac, 0.0, 1.0))))

	var pts := PackedVector2Array()
	var sh_soft := PackedVector2Array()
	var sh_tight := PackedVector2Array()
	for i in range(max_seg + 1):
		var t := float(i) / float(segs)
		var it := 1.0 - t
		var pt := it * it * p0 + 2.0 * it * t * ctrl + t * t * p1
		var arch_lift := sin(t * PI) # Center hangs farther off the board -> deeper cast shadow!
		pts.append(pt)
		sh_soft.append(pt + Vector2(2.0, 6.0 + arch_lift * 8.0))
		sh_tight.append(pt + Vector2(1.0, 4.0 + arch_lift * 5.0))
	if pts.size() < 2:
		return

	# Multi-pass cast drop shadows on the corkboard
	canvas.draw_polyline(sh_soft, Color(0.015, 0.01, 0.02, 0.34), 9.0, true)
	canvas.draw_polyline(sh_tight, Color(0.015, 0.01, 0.02, 0.42), 5.0, true)

	# Outer dark oxblood braided sheath
	var sheath := Color("#4f0c16") if not highlight else Color("#6e1a18")
	canvas.draw_polyline(pts, sheath, 5.4, true)

	# Rich oxblood silk core (subtle warm gold glow if just deduced)
	if highlight:
		canvas.draw_polyline(pts, Color(0.95, 0.62, 0.32, 0.28), 9.5, true)
	var core := Color("#a81e31") if not highlight else Color("#d13838")
	canvas.draw_polyline(pts, core, 3.2, true)

	# Woven silk twist sheen running along the curve
	var braid_pts := PackedVector2Array()
	for i in pts.size():
		var p := pts[i]
		var prev := pts[maxi(i - 1, 0)]
		var nxt := pts[mini(i + 1, pts.size() - 1)]
		var tang := (nxt - prev).normalized()
		if tang.length_squared() < 0.01:
			tang = Vector2.RIGHT
		var nrm := Vector2(-tang.y, tang.x)
		var twist := sin(float(i) * 1.45) * 0.95
		braid_pts.append(p + nrm * twist + Vector2(-0.5, -0.8))
	var sheen_col := Color(0.96, 0.80, 0.56, 0.72) if highlight else Color(0.88, 0.42, 0.44, 0.60)
	canvas.draw_polyline(braid_pts, sheen_col, 1.35, true)

	# Small silk tie collar loops right behind the thumbtacks
	canvas.draw_arc(p0, 9.5, 0.0, TAU, 20, sheath, 2.2, true)
	if frac > 0.94:
		canvas.draw_arc(p1, 9.5, 0.0, TAU, 20, sheath, 2.2, true)


func _draw_wax_thumbtack(canvas: Control, pin: Vector2, selected: bool) -> void:
	# Grounded drop shadow
	canvas.draw_circle(pin + Vector2(3.0, 6.0), 12.2, Color(0.0, 0.0, 0.0, 0.28))
	canvas.draw_circle(pin + Vector2(1.8, 3.8), 10.2, Color(0.0, 0.0, 0.0, 0.52))

	# Metallic antique-brass collar flange
	canvas.draw_circle(pin + Vector2(0.4, 0.8), 10.6, Color("#574324"))
	canvas.draw_circle(pin, 10.2, Color("#e2c68c") if selected else Color("#b89352"))
	canvas.draw_arc(pin, 10.2, 0.0, TAU, 24, Color("#f4e2b2") if selected else Color("#d8ba7d"), 1.0, true)

	# Multi-layered 3D shaded wax dome (crimson lacquer, or antique-gold when selected)
	if selected:
		canvas.draw_circle(pin, 8.8, Color("#5c4116"))
		canvas.draw_circle(pin + Vector2(-0.5, -0.5), 7.8, Color("#a87d2d"))
		canvas.draw_circle(pin + Vector2(-1.4, -1.4), 5.8, Color("#d6b25e"))
		canvas.draw_arc(pin, 4.9, 0.0, TAU, 20, Color(0.42, 0.28, 0.08, 0.45), 1.0, true)
		canvas.draw_circle(pin + Vector2(-2.6, -2.6), 2.4, Color(1.0, 0.96, 0.82, 0.78))
		canvas.draw_circle(pin + Vector2(-3.1, -3.1), 1.0, Color(1.0, 0.99, 0.94, 0.92))
	else:
		canvas.draw_circle(pin, 8.8, Color("#400711"))
		canvas.draw_circle(pin + Vector2(-0.4, -0.5), 7.8, Color("#7f1222"))
		canvas.draw_circle(pin + Vector2(-1.4, -1.4), 5.8, Color("#b52338"))
		canvas.draw_arc(pin, 4.9, 0.0, TAU, 20, Color(0.28, 0.03, 0.07, 0.50), 1.0, true)
		canvas.draw_circle(pin + Vector2(-2.6, -2.6), 2.4, Color(1.0, 0.84, 0.78, 0.74))
		canvas.draw_circle(pin + Vector2(-3.1, -3.1), 1.0, Color(1.0, 0.96, 0.92, 0.92))


func _refresh_status() -> void:
	var total := _deductions.size()
	var done := 0
	for d: Dictionary in _deductions:
		if _solved.has(str(d.get("id", ""))):
			done += 1
	_status_label.text = "已解锁推论 %d/%d · 轻点两条线索串联红线" % [done, total]


func _build_insight_banner() -> void:
	_insight_scrim = ColorRect.new()
	_insight_scrim.name = "DeductionInsightScrim"
	_insight_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_insight_scrim.color = Color(0.035, 0.028, 0.048, 0.72)
	_insight_scrim.visible = false
	_insight_scrim.z_index = 18
	_insight_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_insight_scrim.gui_input.connect(_on_insight_scrim_input)
	add_child(_insight_scrim)

	_insight_root = Control.new()
	_insight_root.name = "DeductionInsightBanner"
	_insight_root.visible = false
	_insight_root.z_index = 19
	_insight_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_insight_root)

	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UiAaaAssets.plate_stylebox("modal_folio_frame", Color.WHITE, Vector4(36, 30, 36, 30)))
	_insight_root.add_child(frame)

	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 44)
	m.add_theme_constant_override("margin_right", 44)
	m.add_theme_constant_override("margin_top", 34)
	m.add_theme_constant_override("margin_bottom", 42)
	_insight_root.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(head)

	var head_med := TextureRect.new()
	head_med.texture = UiAaaAssets.medallion("nav_deduce")
	head_med.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head_med.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head_med.custom_minimum_size = Vector2(36.0, 36.0)
	head_med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head_med.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_med)

	var tag_col := VBoxContainer.new()
	tag_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag_col.add_theme_constant_override("separation", 1)
	head.add_child(tag_col)

	var tag := Label.new()
	tag.text = "推理突破"
	if _sans != null:
		tag.add_theme_font_override("font", _sans)
	tag.add_theme_font_size_override("font_size", 18)
	tag.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	tag_col.add_child(tag)

	_insight_pair_label = Label.new()
	if _sans != null:
		_insight_pair_label.add_theme_font_override("font", _sans)
	_insight_pair_label.add_theme_font_size_override("font_size", 18)
	_insight_pair_label.add_theme_color_override("font_color", Color("#a99a85"))
	_insight_pair_label.clip_text = true
	_insight_pair_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tag_col.add_child(_insight_pair_label)

	_insight_seal = TextureRect.new()
	_insight_seal.texture = UiAaaAssets.ornament("wax_seal_gold")
	_insight_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insight_seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_insight_seal.custom_minimum_size = Vector2(54.0, 54.0)
	_insight_seal.pivot_offset = Vector2(27.0, 27.0)
	_insight_seal.rotation_degrees = -6.0
	_insight_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_insight_seal)

	_insight_title = Label.new()
	if _serif != null:
		_insight_title.add_theme_font_override("font", _serif)
	_insight_title.add_theme_font_size_override("font_size", 27)
	_insight_title.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	_insight_title.add_theme_color_override("font_shadow_color", Color(0.02, 0.015, 0.03, 0.90))
	_insight_title.add_theme_constant_override("shadow_offset_y", 2)
	_insight_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_insight_title)

	v.add_child(UiAaaAssets.make_divider(18.0, Color(1.0, 0.96, 0.88, 0.88)))

	_insight_body = Label.new()
	_insight_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _sans != null:
		_insight_body.add_theme_font_override("font", _sans)
	_insight_body.add_theme_font_size_override("font_size", 20)
	_insight_body.add_theme_color_override("font_color", Color("#ded5c7"))
	_insight_body.add_theme_constant_override("line_spacing", 7)
	v.add_child(_insight_body)

	_insight_reward = Label.new()
	_insight_reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _sans != null:
		_insight_reward.add_theme_font_override("font", _sans)
	_insight_reward.add_theme_font_size_override("font_size", 19)
	_insight_reward.add_theme_color_override("font_color", Color("#72d1a3"))
	v.add_child(_insight_reward)

	_insight_ok = Button.new()
	_insight_ok.text = "收下推论"
	_insight_ok.custom_minimum_size = Vector2(0.0, 80.0)
	_insight_ok.focus_mode = Control.FOCUS_NONE
	_insight_ok.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _serif != null:
		_insight_ok.add_theme_font_override("font", _serif)
	_insight_ok.add_theme_font_size_override("font_size", 24)
	_insight_ok.add_theme_color_override("font_color", Color("#fff4e2"))
	_insight_ok.add_theme_color_override("font_hover_color", Color("#ffffff"))
	_insight_ok.add_theme_color_override("font_pressed_color", Color("#f2e4ce"))
	_insight_ok.add_theme_color_override("font_shadow_color", Color(0.04, 0.01, 0.02, 0.85))
	_insight_ok.add_theme_constant_override("shadow_offset_y", 1)
	_insight_ok.add_theme_constant_override("outline_size", 0)
	var ok_states := UiAaaAssets.plate_button_states("combat_attack_plate", Vector4(44.0, 12.0, 44.0, 12.0))
	_insight_ok.add_theme_stylebox_override("normal", ok_states["normal"])
	_insight_ok.add_theme_stylebox_override("hover", ok_states["hover"])
	_insight_ok.add_theme_stylebox_override("pressed", ok_states["pressed"])
	_insight_ok.add_theme_stylebox_override("disabled", ok_states["disabled"])
	_insight_ok.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiAaaAssets.apply_foil(_insight_ok, {"plate_key": "combat_attack_plate", "idle_breath": 0.16, "foil_strength": 0.42})
	UiMotion.attach_press_juice(_insight_ok, 0.962, 1.018, true, true)
	_insight_ok.pressed.connect(_hide_insight)
	v.add_child(_insight_ok)


func _on_insight_scrim_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
		_hide_insight()


func _layout_insight_banner() -> void:
	if not is_instance_valid(_insight_root):
		return
	var insets := UiThemeBuilder.safe_insets(self, float(UiThemeBuilder.SAFE_BOTTOM_MIN), 24.0)
	var bot_safe := maxf(float(insets.get("bottom", 0.0)), float(UiThemeBuilder.SAFE_BOTTOM_MIN))
	var side_safe := maxf(float(insets.get("left", 0.0)), 24.0)
	var cw := minf(size.x - side_safe * 2.0, 668.0)
	var inner_w := maxf(cw - 88.0, 220.0)
	var title_h := 36.0
	var body_h := 60.0
	if _sans != null and not _insight_body.text.is_empty():
		body_h = _sans.get_multiline_string_size(_insight_body.text, HORIZONTAL_ALIGNMENT_LEFT, inner_w, 20, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y + 10.0
	var reward_h := 0.0
	if is_instance_valid(_insight_reward) and _insight_reward.visible:
		reward_h = 34.0
		if _sans != null and not _insight_reward.text.is_empty():
			reward_h = maxf(30.0, _sans.get_multiline_string_size(_insight_reward.text, HORIZONTAL_ALIGNMENT_LEFT, inner_w, 19, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y + 8.0)
	# top+bot margins (34+42) + head (54) + title (36) + divider (18) + gaps (10*5) + cta (80)
	var content_h := 76.0 + 54.0 + title_h + 18.0 + 50.0 + body_h + reward_h + 80.0
	var ch := clampf(content_h, 352.0, maxf(380.0, size.y * 0.72))
	_insight_root.size = Vector2(cw, ch)
	_insight_root.position = Vector2((size.x - cw) * 0.5, size.y - ch - bot_safe - 8.0)


func _show_insight(ded: Dictionary) -> void:
	_insight_title.text = str(ded.get("title", "核心推论"))
	_insight_body.text = str(ded.get("insight", ded.get("text", "")))
	if is_instance_valid(_insight_pair_label):
		_insight_pair_label.text = "%s  —  %s" % [str(ded.get("clue_a", "")), str(ded.get("clue_b", ""))]
	var rc := str(ded.get("reward_clue", ded.get("clue", ""))).strip_edges()
	_insight_reward.text = "解锁核心线索：%s" % rc if not rc.is_empty() else ""
	_insight_reward.visible = not rc.is_empty()
	_layout_insight_banner()
	if is_instance_valid(_insight_scrim):
		move_child(_insight_scrim, get_child_count() - 1)
		_insight_scrim.visible = true
	move_child(_insight_root, get_child_count() - 1)
	UiMotion.animate_modal_in(_insight_root, 0.24, true, _insight_scrim)
	if is_instance_valid(_insight_seal):
		UiMotion.slam_stamp(_insight_seal, 0.34, -6.0, 1.9, true)


func _hide_insight() -> void:
	if is_instance_valid(_insight_root):
		UiMotion.kill_motion(_insight_root)
		_insight_root.visible = false
	if is_instance_valid(_insight_scrim):
		_insight_scrim.visible = false


static func _style_thin_brass_scrollbar(scroll: ScrollContainer) -> void:
	var vbar := scroll.get_v_scroll_bar()
	if not is_instance_valid(vbar):
		return
	vbar.custom_minimum_size.x = 5.0
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.78, 0.65, 0.40, 0.42)
	grab.set_corner_radius_all(3)
	var grab_h := grab.duplicate() as StyleBoxFlat
	grab_h.bg_color = Color(0.89, 0.77, 0.55, 0.72)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	vbar.add_theme_stylebox_override("grabber", grab)
	vbar.add_theme_stylebox_override("grabber_highlight", grab_h)
	vbar.add_theme_stylebox_override("grabber_pressed", grab_h)
	vbar.add_theme_stylebox_override("scroll", track)


func _ensure_ledger_styles() -> void:
	if not _ledger_styles_done.is_empty():
		return
	for is_done: bool in [true, false]:
		var n_sb := StyleBoxFlat.new()
		n_sb.bg_color = Color("#1c1822f0") if is_done else Color("#121018cf")
		n_sb.border_color = Color("#c8a56668") if is_done else Color("#c8a56626")
		n_sb.set_border_width_all(1)
		n_sb.border_width_left = 4
		n_sb.set_corner_radius_all(4)
		n_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35) if is_done else Color(0.0, 0.0, 0.0, 0.16)
		n_sb.shadow_size = 6 if is_done else 2

		var h_sb := n_sb.duplicate() as StyleBoxFlat
		h_sb.bg_color = Color("#241e2bf6")
		h_sb.border_color = Color("#e2c68ca8")

		var p_sb := n_sb.duplicate() as StyleBoxFlat
		p_sb.bg_color = Color("#17131df8")
		p_sb.border_color = Color("#c4283eb0")

		var d_sb := n_sb.duplicate() as StyleBoxFlat
		d_sb.bg_color = Color("#121018b8")
		d_sb.border_color = Color("#c8a56624")

		var dict := {"normal": n_sb, "hover": h_sb, "pressed": p_sb, "disabled": d_sb}
		if is_done:
			_ledger_styles_done = dict
		else:
			_ledger_styles_sealed = dict


static func _get_cork_texture() -> Texture2D:
	if _cork_tex != null:
		return _cork_tex
	const DIM := 192
	var buf := PackedByteArray()
	buf.resize(DIM * DIM * 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40721
	var p := 0
	for y in DIM:
		var wy := sin(float(y) * TAU / 24.0) * 0.008
		for x in DIM:
			# Subtle diagonal obsidian-mahogany woven felt + tiny cork specks
			var weave := ((x + y) % 4 == 0)
			var cross := ((x - y + DIM) % 6 == 0)
			var n := rng.randf_range(-0.018, 0.018)
			var speck := 0.022 if rng.randf() > 0.986 else (-0.016 if rng.randf() > 0.984 else 0.0)
			var delta := n + wy + speck + (0.007 if weave else 0.0) + (0.005 if cross else 0.0)
			buf[p] = int(roundf(clampf(0.072 + delta * 1.25, 0.03, 0.16) * 255.0))
			buf[p + 1] = int(roundf(clampf(0.056 + delta * 0.95, 0.025, 0.13) * 255.0))
			buf[p + 2] = int(roundf(clampf(0.082 + delta * 0.85, 0.04, 0.16) * 255.0))
			buf[p + 3] = 255
			p += 4
	var img := Image.create_from_data(DIM, DIM, false, Image.FORMAT_RGBA8, buf)
	_cork_tex = ImageTexture.create_from_image(img)
	return _cork_tex


static func _get_vellum_texture() -> Texture2D:
	if _vellum_tex != null:
		return _vellum_tex
	const DIM := 128
	var buf := PackedByteArray()
	buf.resize(DIM * DIM * 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91823
	var p := 0
	for y in DIM:
		for x in DIM:
			var fiber := sin(float(x) * 0.35 + float(y) * 0.09) * 0.035
			var n := rng.randf_range(-0.06, 0.06)
			var v := clampf(0.5 + fiber + n, 0.25, 0.82)
			buf[p] = int(roundf(clampf(v * 0.96, 0.0, 1.0) * 255.0))
			buf[p + 1] = int(roundf(clampf(v * 0.88, 0.0, 1.0) * 255.0))
			buf[p + 2] = int(roundf(clampf(v * 0.78, 0.0, 1.0) * 255.0))
			buf[p + 3] = 46 # ~0.18 * 255
			p += 4
	var img := Image.create_from_data(DIM, DIM, false, Image.FORMAT_RGBA8, buf)
	_vellum_tex = ImageTexture.create_from_image(img)
	return _vellum_tex


static func clear_procedural_caches() -> void:
	_cork_tex = null
	_vellum_tex = null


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
