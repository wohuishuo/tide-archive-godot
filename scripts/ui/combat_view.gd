class_name UiCombatView
extends VBoxContainer
## Full-Stage Dark-Gothic Boss Theatre (AAA Mobile UI):
## Top floating Boss HP vial framed inside bespoke wrought-iron boss_bar_ornate.png +
## Open unobstructed central stage for the animated Mythos creature +
## Bottom sumi-ink feathered tactical deck with combat_attack_plate.png (Attack ONLY),
## combat_deck_steel.png (all other tactics), forged 3D act_*.png medallions,
## UiProbArc engraved radial brass probability gauges (zero bracketed odds),
## sculpted brass bullet chamber dots, and crisp single-line Android M3 touch targets.

const WEAKNESS_LABELS := {
	"fire": "火焰",
	"magic": "秘术",
	"silver": "白银",
	"light": "强光",
	"sunlight": "强光",
	"electricity": "电击",
	"cold": "严寒",
	"water": "流水",
	"illusion": "破幻",
	"psychic": "精神",
	"banish": "驱逐术",
	"elder_sign": "旧印",
	"explosives": "爆破",
}

const BOSS_CONTENT_PAD := Vector4(96.0, 20.0, 96.0, 22.0)

static var _plate_btn_styles_cache: Dictionary = {}
static var _bestiary_script: GDScript = null
static var _item_fx_router: GDScript = null


static func clear_caches() -> void:
	_plate_btn_styles_cache.clear()
	_bestiary_script = null
	_item_fx_router = null

var _last_player_hp := -1
var _last_enemy_hp := -1
var _last_combat_id := ""
var _entered_monster_key := ""
var _boss_wrap_ref: Control


class _ChamberDotsControl extends Control:
	## Diegetic antique-brass revolver chamber dots (zero lambdas, zero external textures).
	var ammo_cur := 0
	var ammo_max := 0
	var dot_size := 14.0
	var dot_gap := 5.0

	func setup(cur: int, max_val: int, is_port: bool) -> void:
		ammo_max = clampi(max_val, 0, 12)
		ammo_cur = clampi(cur, 0, ammo_max)
		dot_size = 15.0 if is_port else 12.0
		dot_gap = 5.0 if is_port else 4.0
		var w := float(ammo_max) * dot_size + float(maxi(0, ammo_max - 1)) * dot_gap + 4.0
		custom_minimum_size = Vector2(w, dot_size + 4.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _draw() -> void:
		if ammo_max <= 0:
			return
		var r := dot_size * 0.5
		var cy := size.y * 0.5
		var brass_hi := Color("#ebd094")
		var brass_mid := Color("#c8a566")
		var brass_dark := Color("#46351c")
		var casing_core := Color("#d89a56")
		var primer := Color("#ff6b62")
		var empty_bore := Color("#0a090e")
		var empty_rim := Color("#5c5244")
		for i in ammo_max:
			var cx := 2.0 + r + float(i) * (dot_size + dot_gap)
			var center := Vector2(cx, cy)
			var loaded := i < ammo_cur
			# Contact shadow
			draw_circle(center + Vector2(0.0, 1.0), r + 0.4, Color(0.0, 0.0, 0.0, 0.65))
			if loaded:
				# Sculpted brass cartridge rim & hot copper-crimson primer cap
				draw_circle(center, r, brass_dark)
				draw_circle(center, r * 0.86, brass_mid)
				draw_arc(center, r * 0.82, PI * 0.90, PI * 1.75, 16, brass_hi, 1.3, true)
				draw_circle(center, r * 0.56, casing_core)
				draw_circle(center, r * 0.28, primer)
				draw_circle(center + Vector2(-r * 0.14, -r * 0.14), maxf(1.0, r * 0.14), Color(1.0, 0.95, 0.82, 0.68))
			else:
				# Spent recessed blued-iron chamber bore
				draw_circle(center, r, empty_rim)
				draw_circle(center, r * 0.78, empty_bore)
				draw_arc(center, r * 0.78, PI * 0.15, PI * 0.85, 14, Color(0.42, 0.36, 0.28, 0.48), 1.0, true)


func boss_header_height() -> float:
	if is_instance_valid(_boss_wrap_ref) and _boss_wrap_ref.visible:
		return maxf(_boss_wrap_ref.size.y, _boss_wrap_ref.get_combined_minimum_size().y)
	return 0.0


func render(ui: Object, session: StorySession) -> void:
	_clear_children()
	add_theme_constant_override("separation", 0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	if session == null or not session.has_method("in_combat") or not bool(session.call("in_combat")):
		_last_player_hp = -1
		_last_enemy_hp = -1
		_last_combat_id = ""
		_entered_monster_key = ""
		_boss_wrap_ref = null
		hide()
		return

	show()
	var state: Dictionary = {}
	if session.has_method("combat_state"):
		var raw_state: Variant = session.call("combat_state")
		if raw_state is Dictionary:
			state = raw_state

	var is_port: bool = ui == null or bool(ui.get("_portrait"))
	var motion_ok := UiThemeBuilder.motion_enabled(ui)
	var insets := UiThemeBuilder.safe_insets(self, float(UiThemeBuilder.SAFE_BOTTOM_MIN) if is_port else 16.0, 16.0 if is_port else 12.0)
	var vp_w := _effective_width(ui, is_port)
	var is_narrow := vp_w < 620.0
	var outer_x := mini(24, int(roundf(float(insets["left"])))) if not is_narrow else 12
	var bottom_safe := maxi(44, maxi(UiThemeBuilder.SAFE_BOTTOM_MIN, int(roundf(float(insets["bottom"]))))) if is_port else 16

	var enemy: Dictionary = state.get("enemy", state) if state.get("enemy") is Dictionary else state
	var monster_id := str(enemy.get("monster_id", state.get("monster_id", ""))).strip_edges()
	var bestiary_entry := _lookup_bestiary(monster_id)
	var enemy_name := str(enemy.get("name", bestiary_entry.get("name", state.get("enemy_name", "未知敌对者"))))
	var enemy_hp := int(enemy.get("hp", state.get("enemy_hp", 10)))
	var enemy_max := maxi(1, int(enemy.get("max_hp", state.get("enemy_max_hp", maxi(enemy_hp, 1)))))
	var round_num := int(state.get("round", state.get("turn", 1)))
	var portrait_id := str(enemy.get("portrait", bestiary_entry.get("portrait", ""))).strip_edges()
	var resist_mundane := bool(enemy.get("resist_mundane", bestiary_entry.get("resist_mundane", false)))
	var weaknesses: Array = enemy.get("weakness", bestiary_entry.get("weakness", [])) if (enemy.get("weakness", bestiary_entry.get("weakness", [])) is Array) else []
	var san_loss_var: Variant = enemy.get("san_loss", bestiary_entry.get("san_loss", ""))

	var combat_key := "%s:%s" % [session.scene_id, enemy_name]
	var is_new_combat := (_last_combat_id != combat_key)
	var stage_center := _monster_stage_pos(ui)
	var m_stage := _get_monster_stage(ui)
	if _entered_monster_key != combat_key:
		_entered_monster_key = combat_key
		_last_enemy_hp = enemy_hp
		_trigger_monster_entrance(ui, portrait_id, not monster_id.is_empty())
	var took_damage := int(state.get("last_player_damage", state.get("player_damage", 0))) > 0
	if _last_combat_id == combat_key and _last_player_hp >= 0 and session.hp < _last_player_hp:
		took_damage = true
		var p_lost := _last_player_hp - session.hp
		if is_instance_valid(m_stage) and m_stage.has_method("play_attack_lunge"):
			m_stage.call("play_attack_lunge")
		var armor_blocked := int(session.last_wound.get("blocked", 0)) if session.last_wound is Dictionary else 0
		if armor_blocked > 0:
			_call_item_fx_router("play_armor_absorb", [armor_blocked, ui.get("_fx") if ui != null else null, ui.get("_audio") if ui != null else null, stage_center])
		_fire_stage_vfx(ui, "monster_claw", stage_center, "-%d" % p_lost, UiThemeBuilder.CRIMSON_BRIGHT, p_lost >= 4)
	if _last_combat_id == combat_key and _last_enemy_hp >= 0 and enemy_hp < _last_enemy_hp:
		var e_lost := _last_enemy_hp - enemy_hp
		if is_instance_valid(m_stage) and m_stage.has_method("play_hit_recoil"):
			m_stage.call("play_hit_recoil", e_lost >= 6)
		_fire_stage_vfx(ui, "", stage_center + Vector2(0, 48), "-%d" % e_lost, UiThemeBuilder.BRASS_BRIGHT, e_lost >= 6)
	var prev_enemy_hp := _last_enemy_hp
	_last_combat_id = combat_key
	_last_player_hp = session.hp
	_last_enemy_hp = enemy_hp
	if took_damage:
		_trigger_damage_fx(ui)

	var serif := UiThemeBuilder.ui_font(ui, true)

	# ===== 1. BESPOKE WROUGHT-IRON BOSS BAR (boss_bar_ornate.png + Liquid Crimson Vial) =====
	var boss_wrap := MarginContainer.new()
	_boss_wrap_ref = boss_wrap
	boss_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_wrap.add_theme_constant_override("margin_left", maxi(8, outer_x - 8))
	boss_wrap.add_theme_constant_override("margin_right", maxi(8, outer_x - 8))
	boss_wrap.add_theme_constant_override("margin_top", 8)
	boss_wrap.add_theme_constant_override("margin_bottom", 0)
	boss_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_wrap)

	var boss_stack := VBoxContainer.new()
	boss_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_stack.add_theme_constant_override("separation", 4)
	boss_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_wrap.add_child(boss_stack)

	var boss_bar := PanelContainer.new()
	boss_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_bar.custom_minimum_size.y = 96.0 if is_port else 84.0
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if UiAaaAssets.has_plate("boss_bar_ornate"):
		boss_bar.add_theme_stylebox_override("panel", UiAaaAssets.plate_stylebox("boss_bar_ornate", Color.WHITE, BOSS_CONTENT_PAD))
	else:
		boss_bar.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(UiThemeBuilder.SURFACE_CONTAINER, UiThemeBuilder.CRIMSON_BRIGHT, 1, 6, 20, 10))
	boss_stack.add_child(boss_bar)

	var boss_col := VBoxContainer.new()
	boss_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boss_col.add_theme_constant_override("separation", 6)
	boss_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar.add_child(boss_col)

	var head_row := HBoxContainer.new()
	head_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_theme_constant_override("separation", 8)
	head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_col.add_child(head_row)

	var name_lbl := Label.new()
	name_lbl.text = enemy_name
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	name_lbl.add_theme_font_size_override("font_size", 24 if (is_port and not is_narrow) else 20)
	name_lbl.add_theme_color_override("font_shadow_color", Color("#000000e6"))
	name_lbl.add_theme_constant_override("shadow_offset_y", 2)
	if serif != null:
		name_lbl.add_theme_font_override("font", serif)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.add_child(name_lbl)

	var round_lbl := Label.new()
	round_lbl.text = "第 %d 回合" % maxi(1, round_num)
	round_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	round_lbl.add_theme_font_size_override("font_size", 18)
	round_lbl.add_theme_color_override("font_shadow_color", Color("#000000d8"))
	round_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if serif != null:
		round_lbl.add_theme_font_override("font", serif)
	round_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.add_child(round_lbl)

	var hp_row := HBoxContainer.new()
	hp_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_theme_constant_override("separation", 10)
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_col.add_child(hp_row)

	var hp_ratio := clampf(float(enemy_hp) / float(enemy_max), 0.0, 1.0)
	var trail_ratio := hp_ratio
	if (not is_new_combat) and prev_enemy_hp >= 0 and prev_enemy_hp > enemy_hp:
		trail_ratio = clampf(float(prev_enemy_hp) / float(enemy_max), hp_ratio, 1.0)
	var boss_gauge := UiThemeBuilder.make_liquid_gauge(Color("#9c1b2e"), Color("#f25568"), Vector2(80.0, 18.0), 4.0)
	var hp_bar := boss_gauge["rect"] as ColorRect
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var boss_mat := boss_gauge["mat"] as ShaderMaterial
	boss_mat.set_shader_parameter("fill_ratio", hp_ratio)
	boss_mat.set_shader_parameter("trail_ratio", trail_ratio)
	boss_mat.set_shader_parameter("frame_color", Color("#c8a566b8"))
	boss_mat.set_shader_parameter("empty_color", Color(0.04, 0.032, 0.048, 0.94))
	boss_mat.set_shader_parameter("pulse_danger", 0.70 if hp_ratio <= 0.35 else 0.0)
	hp_row.add_child(hp_bar)

	var hp_val := Label.new()
	hp_val.text = "%d / %d" % [maxi(0, enemy_hp), enemy_max]
	hp_val.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	hp_val.add_theme_font_size_override("font_size", 18)
	hp_val.add_theme_color_override("font_shadow_color", Color("#000000d8"))
	hp_val.add_theme_constant_override("shadow_offset_y", 1)
	if serif != null:
		hp_val.add_theme_font_override("font", serif)
	hp_val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_child(hp_val)

	# Compact trait line & telegraphed enemy intent warning strictly BELOW wrought-iron bar
	var e_st: Dictionary = state.get("enemy_statuses", {}) if state.get("enemy_statuses") is Dictionary else {}
	var has_cover := int(state.get("player_cover_turns", 0)) > 0 or bool(state.get("player_cover", false)) or bool(state.get("in_cover", false))
	var san_str := _format_san_loss(san_loss_var)
	var trait_tokens := PackedStringArray()
	if resist_mundane:
		trait_tokens.append("物理抗性")
	var wk_labels := PackedStringArray()
	for wk: Variant in weaknesses:
		var wk_key := str(wk).strip_edges()
		if not wk_key.is_empty():
			wk_labels.append(str(WEAKNESS_LABELS.get(wk_key, wk_key)))
	if not wk_labels.is_empty():
		trait_tokens.append("弱点: " + " / ".join(wk_labels))
	if not san_str.is_empty():
		trait_tokens.append("SAN " + san_str)
	if int(e_st.get("burn_turns", 0)) > 0:
		trait_tokens.append("灼烧 %d" % int(e_st["burn_turns"]))
	if int(e_st.get("stun_turns", 0)) > 0:
		trait_tokens.append("眩晕 %d" % int(e_st["stun_turns"]))
	if int(e_st.get("exposed_turns", 0)) > 0:
		trait_tokens.append("破防 %d" % int(e_st["exposed_turns"]))
	if has_cover:
		trait_tokens.append("掩体 %d" % maxi(1, int(state.get("player_cover_turns", 1))))

	if not trait_tokens.is_empty():
		var traits_pad := MarginContainer.new()
		traits_pad.add_theme_constant_override("margin_left", 20)
		traits_pad.add_theme_constant_override("margin_right", 20)
		traits_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boss_stack.add_child(traits_pad)
		var traits_lbl := Label.new()
		traits_lbl.text = "  ·  ".join(trait_tokens)
		traits_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		traits_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		traits_lbl.clip_text = true
		traits_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		traits_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
		traits_lbl.add_theme_font_size_override("font_size", 18)
		traits_lbl.add_theme_color_override("font_shadow_color", Color("#000000f0"))
		traits_lbl.add_theme_constant_override("shadow_offset_y", 2)
		traits_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		traits_pad.add_child(traits_lbl)

	# Telegraphed Enemy Intent Warning Ribbon (CoC 7e Tactical Telegraphing)
	var intent_var: Variant = state.get("enemy_intent", {})
	if intent_var is Dictionary and not (intent_var as Dictionary).is_empty():
		var intent := intent_var as Dictionary
		var i_lbl := str(intent.get("label", "")).strip_edges()
		var i_cnt := str(intent.get("counter_hint", intent.get("detail", ""))).strip_edges()
		var is_lethal := bool(intent.get("is_heavy", false)) or str(intent.get("severity", "")) in ["heavy", "san"] or int(intent.get("san_threat", 0)) > 0 or str(intent.get("id", "")).contains("heavy") or str(intent.get("id", "")).contains("shriek") or str(intent.get("id", "")).contains("charge")
		if not i_lbl.is_empty():
			var intent_margin := MarginContainer.new()
			intent_margin.add_theme_constant_override("margin_left", 24)
			intent_margin.add_theme_constant_override("margin_right", 24)
			intent_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			boss_stack.add_child(intent_margin)

			var intent_card := PanelContainer.new()
			intent_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			intent_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var i_bg := Color("#230a11cf") if is_lethal else Color("#12101ac4")
			var i_accent := Color("#e03c52") if is_lethal else Color("#c8a566cc")
			var i_box := UiThemeBuilder.flat_box(i_bg, i_accent, 0, 2, 16, 4)
			i_box.border_width_left = 3
			i_box.border_width_top = 0
			i_box.border_width_right = 0
			i_box.border_width_bottom = 0
			intent_card.add_theme_stylebox_override("panel", i_box)
			intent_margin.add_child(intent_card)

			var i_txt := "意图 · %s" % i_lbl
			var dmg_h := str(intent.get("damage_hint", "")).strip_edges()
			if not dmg_h.is_empty():
				i_txt += "（%s）" % dmg_h
			if not i_cnt.is_empty() and not is_narrow:
				i_txt += "  ·  " + i_cnt
			var intent_lbl := Label.new()
			intent_lbl.text = i_txt
			intent_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			intent_lbl.clip_text = true
			intent_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			intent_lbl.add_theme_color_override("font_color", Color("#ff9ca8") if is_lethal else UiThemeBuilder.BRASS_BRIGHT)
			intent_lbl.add_theme_font_size_override("font_size", 18)
			intent_lbl.add_theme_color_override("font_shadow_color", Color("#000000e0"))
			intent_lbl.add_theme_constant_override("shadow_offset_y", 1)
			intent_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			intent_card.add_child(intent_lbl)

	# ===== 2. OPEN FULL-STAGE MONSTER ARENA (Unobstructed center window for dark-gothic anime creature!) =====
	var arena_spacer := Control.new()
	arena_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena_spacer.custom_minimum_size.y = 260.0 if is_port else 150.0
	arena_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(arena_spacer)

	# ===== 3. FEATHERED SUMI-INK TACTICAL DECK (Bottom Thumb Zone, Android 15 Edge-to-Edge Safe Inset) =====
	var deck := Control.new()
	deck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(deck)

	# Organic feathered ink-wash backdrop (zero hard rectangular top cutoff!)
	var ink_bg := TextureRect.new()
	ink_bg.name = "_CombatInkBackdrop"
	ink_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ink_bg.offset_top = -54.0
	ink_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dock_tex := UiAaaAssets.ornament("dialogue_ink_dock")
	if dock_tex != null:
		ink_bg.texture = dock_tex
		ink_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ink_bg.stretch_mode = TextureRect.STRETCH_SCALE
	UiAaaAssets.apply_ink_dock(ink_bg, {
		"texture_mix": 0.45 if dock_tex != null else 0.0,
		"ink_color": Color(0.051, 0.047, 0.071, 0.96),
		"mist_color": Color(0.11, 0.095, 0.145, 0.62),
		"edge_rim_color": Color(0.784, 0.647, 0.400, 0.34),
		"feather_height": 0.24,
		"bottom_density": 0.99,
		"breath_amp": 0.024,
		"grain_amount": 0.052,
	})
	deck.add_child(ink_bg)

	var deck_margin := MarginContainer.new()
	deck_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_margin.add_theme_constant_override("margin_left", outer_x)
	deck_margin.add_theme_constant_override("margin_right", outer_x)
	deck_margin.add_theme_constant_override("margin_top", 12)
	deck_margin.add_theme_constant_override("margin_bottom", bottom_safe)
	deck.add_child(deck_margin)

	var deck_col := VBoxContainer.new()
	deck_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_col.add_theme_constant_override("separation", 8)
	deck_margin.add_child(deck_col)

	# 2-line latest-roll ticker framed in obsidian-vellum tarot plate (tap to open full combat log!)
	var raw_log: Variant = state.get("log", state.get("rounds", []))
	var log_entries: Array = raw_log if raw_log is Array else []
	var latest_lines := PackedStringArray()
	for entry: Variant in log_entries:
		var msg := str(entry.get("text", entry)) if entry is Dictionary else str(entry)
		if not msg.strip_edges().is_empty():
			latest_lines.append(msg.strip_edges())
	var ticker_text := "交锋一触即发。选择你的战斗行动。"
	if not latest_lines.is_empty():
		var start_idx := maxi(0, latest_lines.size() - 2)
		var tail := PackedStringArray()
		for i in range(start_idx, latest_lines.size()):
			tail.append(latest_lines[i])
		ticker_text = "\n".join(tail)

	var is_single_log := latest_lines.size() <= 1
	var ticker_btn := Button.new()
	ticker_btn.text = ticker_text
	ticker_btn.tooltip_text = "轻触展开完整战斗记录"
	ticker_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	ticker_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ticker_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ticker_btn.custom_minimum_size.y = (60.0 if is_single_log else 68.0) if is_port else 48.0
	ticker_btn.add_theme_font_size_override("font_size", 19 if is_port else 16)
	ticker_btn.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
	ticker_btn.add_theme_color_override("font_hover_color", UiThemeBuilder.BRASS_BRIGHT)
	ticker_btn.add_theme_color_override("font_pressed_color", UiThemeBuilder.PARCHMENT)
	ticker_btn.add_theme_color_override("font_shadow_color", Color("#000000c0"))
	ticker_btn.clip_contents = true
	if UiAaaAssets.has_plate("choice_tarot_plate"):
		var t_pad_y := 7.0 if is_single_log else 10.0
		var t_states := _cached_plate_states("choice_tarot_plate", Vector4(76.0, t_pad_y, 76.0, t_pad_y), Color("#e2c68c66"), 76, int(t_pad_y))
		ticker_btn.add_theme_stylebox_override("normal", t_states["normal"])
		ticker_btn.add_theme_stylebox_override("hover", t_states["hover"])
		ticker_btn.add_theme_stylebox_override("pressed", t_states["pressed"])
		ticker_btn.add_theme_stylebox_override("focus", t_states["focus"])
	else:
		UiThemeBuilder.attach_gothic_plate(ticker_btn, "choice", 6.0)
	UiMotion.attach_press_juice(ticker_btn, 0.985, 1.006, false, motion_ok)
	ticker_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ticker_btn.pressed.connect(_open_full_log_modal.bind(ui, enemy_name, latest_lines))
	deck_col.add_child(ticker_btn)

	# Keep wrapper Deck's minimum size synced cleanly with deck_margin (final value set after all children added)
	deck_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	var deck_id := deck.get_instance_id()
	var margin_id := deck_margin.get_instance_id()
	deck_margin.minimum_size_changed.connect(_sync_deck_min_h.bind(deck_id, margin_id))

	# Slim Hardware Weapon & Diegetic Brass Bullet Chamber Strip
	var mp_cur := int(session.get("mp")) if session.get("mp") != null else maxi(0, int(session.investigator.get("attributes", {}).get("pow", 50)) / 5)
	var weapon_dict := _active_weapon_dict(session, state)
	var ammo_max := int(state.get("ammo_max", -1))
	var ammo_cur := int(state.get("ammo_cur", ammo_max))

	var hw_bar := PanelContainer.new()
	hw_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hw_sb := UiThemeBuilder.flat_box(Color(0.082, 0.075, 0.114, 0.88), Color("#c8a56644"), 0, 4, 12, 6)
	hw_sb.border_width_top = 1
	hw_sb.border_width_bottom = 1
	hw_bar.add_theme_stylebox_override("panel", hw_sb)
	deck_col.add_child(hw_bar)

	var weapon_row := HBoxContainer.new()
	weapon_row.add_theme_constant_override("separation", 8)
	weapon_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hw_bar.add_child(weapon_row)

	var w_tex := UiThemeBuilder.item_emblem_texture(weapon_dict)
	if w_tex == null:
		w_tex = UiAaaAssets.medallion("act_attack")
	if w_tex != null:
		var w_icon := TextureRect.new()
		w_icon.texture = w_tex
		w_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		w_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		w_icon.custom_minimum_size = Vector2(30.0, 30.0) if is_port else Vector2(24.0, 24.0)
		w_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		w_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		weapon_row.add_child(w_icon)

	var weapon_lbl := Label.new()
	weapon_lbl.text = _weapon_summary(session, state)
	weapon_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapon_lbl.clip_text = true
	weapon_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	weapon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	weapon_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
	weapon_lbl.add_theme_font_size_override("font_size", 18)
	weapon_row.add_child(weapon_lbl)

	if ammo_max > 0:
		var chamber := _ChamberDotsControl.new()
		chamber.setup(ammo_cur, mini(ammo_max, 8), is_port and not is_narrow)
		weapon_row.add_child(chamber)
		var ammo_lbl := Label.new()
		ammo_lbl.text = "%d/%d" % [maxi(0, ammo_cur), ammo_max]
		ammo_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ammo_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT if ammo_cur > 0 else UiThemeBuilder.CRIMSON_BRIGHT)
		ammo_lbl.add_theme_font_size_override("font_size", 18)
		weapon_row.add_child(ammo_lbl)

	# Combat-only tactical readout on right (never duplicates HUD MP/SAN!)
	var range_name := "近身"
	match str(state.get("range", "close")):
		"mid": range_name = "中距"
		"far", "long": range_name = "远距"
	var tac_parts := PackedStringArray()
	if has_cover:
		tac_parts.append("掩体%d" % maxi(1, int(state.get("player_cover_turns", 1))))
	var ward_armor := int(state.get("ward_armor", 0))
	if ward_armor > 0:
		tac_parts.append("护甲+%d" % ward_armor)
	if state.has("range") and not (is_narrow and ammo_max > 0):
		tac_parts.append("距离·" + range_name if ammo_max <= 0 else range_name)
	if not tac_parts.is_empty():
		if ammo_max > 0:
			var sep_dot := Label.new()
			sep_dot.text = "·"
			sep_dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			sep_dot.add_theme_color_override("font_color", Color("#c8a56688"))
			sep_dot.add_theme_font_size_override("font_size", 18)
			weapon_row.add_child(sep_dot)
		var tac_lbl := Label.new()
		tac_lbl.text = " · ".join(tac_parts)
		tac_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tac_lbl.add_theme_color_override("font_color", UiThemeBuilder.ABYSS_TEAL if has_cover else Color("#c8b896"))
		tac_lbl.add_theme_font_size_override("font_size", 18)
		weapon_row.add_child(tac_lbl)

	# ===== 4. 2-COLUMN TACTICAL ACTION GRID (attack_plate ONLY for Attack; deck_steel for all others) =====
	var actions: Array = []
	if session.has_method("combat_actions"):
		var raw_actions: Variant = session.call("combat_actions")
		if raw_actions is Array:
			actions = raw_actions

	var main_actions: Array[Dictionary] = []
	var flee_actions: Array[Dictionary] = []
	var spell_actions: Array[Dictionary] = []
	for act_var: Variant in actions:
		if not act_var is Dictionary:
			continue
		var ad := act_var as Dictionary
		var lbl := str(ad.get("label", ""))
		var cd := str(ad.get("code", ""))
		if cd.begins_with("flee") or lbl.begins_with("撤离"):
			flee_actions.append(ad)
		elif str(ad.get("kind", "")) == "spell":
			spell_actions.append(ad)
		else:
			main_actions.append(ad)

	if flee_actions.size() == 1:
		main_actions.append(flee_actions[0])

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	deck_col.add_child(grid)

	var btn_h := (76.0 if main_actions.size() > 6 else 82.0) if is_port else 62.0
	# Keep the 2-column grid 100% symmetrical (zero orphan empty slot!): any odd trailing action spans full width cleanly below the pairs.
	var pair_count := main_actions.size() - (main_actions.size() % 2)
	for i in main_actions.size():
		var act: Dictionary = main_actions[i]
		var code: Variant = act.get("code", "")
		var code_s := str(code).to_lower()
		var label := str(act.get("label", "行动"))
		var pct := _action_percent(act)
		var enabled := bool(act.get("enabled", act.get("available", true)))

		var is_spell := str(act.get("kind", "")) == "spell"
		var is_flee := code_s.begins_with("flee") or label.begins_with("撤离")
		var is_counter := code_s in ["counter", "parry", "2"] or label.contains("反击")
		var is_dodge := code_s in ["dodge", "evade", "1"] or label.contains("闪避")
		var is_heal := code_s in ["heal", "first_aid", "aid", "3"] or label.contains("急救")
		var is_cover := code_s in ["cover", "take_cover", "5"] or label.contains("掩体")
		var is_range := code_s in ["range", "change_range", "6"] or label.contains("距离") or label.contains("拉扯")
		var is_reload := code_s in ["reload", "4"] or label.contains("装弹")
		var is_attack := (not is_counter) and (not is_reload) and (not is_spell) and (code_s in ["attack", "strike", "fight", "shoot", "0"] or label.contains("攻") or label.contains("斗"))

		var med_name := _medallion_for_action(is_attack, is_dodge, is_counter, is_heal, is_cover, is_range, is_reload, is_flee, is_spell)
		var is_odd_tail := (i >= pair_count)
		var short_lbl := _compact_action_label(label, is_attack, is_dodge, is_counter, is_heal, is_cover, is_range, is_reload, is_flee, is_spell, is_narrow and not is_odd_tail)
		if is_odd_tail and is_range and label.contains("→"):
			var rp_a := label.find("（")
			var rp_b := label.find("）")
			if rp_a >= 0 and rp_b > rp_a:
				short_lbl = "拉扯距离 · " + label.substr(rp_a + 1, rp_b - rp_a - 1).strip_edges()

		# Strict contract: combat_attack_plate.png is reserved for ATTACK ONLY; ALL others use combat_deck_steel.png!
		var plate_key := "combat_attack_plate" if is_attack else "combat_deck_steel"
		var btn := _make_plate_action_btn(plate_key, label, 68.0 if (is_odd_tail and is_port) else btn_h, enabled, is_attack, is_counter, is_spell, motion_ok)
		btn.pressed.connect(_on_action_pressed.bind(ui, session, code, act))
		var disabled_badge := ""
		if not enabled:
			if is_heal and session.hp >= session.max_hp:
				disabled_badge = "满"
			elif is_reload and ammo_max > 0 and ammo_cur >= ammo_max:
				disabled_badge = "满"
			else:
				disabled_badge = "—"
		_decorate_tactical_btn(btn, med_name, short_lbl, pct, enabled, is_attack, is_port, is_narrow, motion_ok, serif, is_odd_tail, "", disabled_badge)
		if is_odd_tail:
			deck_col.add_child(btn)
		else:
			grid.add_child(btn)

	# Bottom utility row: side-by-side Evac & Combat Spellbook matching top-row left-label + right-dial alignment
	var known := UiSpellbook.resolve_known_spells(session)
	var has_combat_spell := not spell_actions.is_empty()
	if not has_combat_spell:
		for sp: Dictionary in known:
			if str(sp.get("target", "combat")) in ["combat", "ward", "all", ""]:
				has_combat_spell = true
				break
	var has_multi_flee := flee_actions.size() > 1

	if has_multi_flee or has_combat_spell:
		var util_row := HBoxContainer.new()
		util_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		util_row.add_theme_constant_override("separation", 8)
		deck_col.add_child(util_row)
		var util_h := 70.0 if is_port else 54.0

		if has_multi_flee:
			var flee_full := "择路撤离（%d）" % flee_actions.size()
			var flee_btn := _make_plate_action_btn("combat_deck_steel", flee_full, util_h, true, false, false, false, motion_ok)
			flee_btn.pressed.connect(_open_flee_picker.bind(ui, session, flee_actions))
			_decorate_tactical_btn(flee_btn, "act_evac", "择路撤离", -1, true, false, is_port, is_narrow, motion_ok, serif, false, "%d路" % flee_actions.size())
			util_row.add_child(flee_btn)

		if has_combat_spell:
			var sp_full := ("秘术法术书（%d 种 · MP %d）" % [spell_actions.size(), mp_cur]) if not spell_actions.is_empty() else ("秘术法术书（MP %d）" % mp_cur)
			var sp_label := "法术书" if is_narrow else "秘术法术书"
			var sp_badge := ("%d式" % spell_actions.size()) if not spell_actions.is_empty() else ""
			var spell_btn := _make_plate_action_btn("combat_deck_steel", sp_full, util_h, true, false, false, true, motion_ok)
			spell_btn.pressed.connect(_on_open_combat_spells.bind(ui))
			_decorate_tactical_btn(spell_btn, "act_spell", sp_label, -1, true, false, is_port, is_narrow, motion_ok, serif, false, sp_badge)
			util_row.add_child(spell_btn)

	# Sync deck min height right after populating all children
	deck.custom_minimum_size.y = deck_margin.get_combined_minimum_size().y

	# Staggered entrance ONLY when a new combat begins (never re-bounces every turn tap!)
	if is_new_combat and motion_ok:
		UiMotion.cascade_children(grid, 0.032, 0.22, 10.0, motion_ok, 10)


func _sync_deck_min_h(deck_id: int, margin_id: int) -> void:
	var deck_obj: Object = instance_from_id(deck_id)
	var margin_obj: Object = instance_from_id(margin_id)
	if deck_obj is Control and margin_obj is Control:
		(deck_obj as Control).custom_minimum_size.y = (margin_obj as Control).get_combined_minimum_size().y


static func _cached_plate_states(plate_key: String, pad: Vector4, focus_border: Color, focus_px: int, focus_py: int) -> Dictionary:
	var cache_key := "%s|%.1f,%.1f,%.1f,%.1f|%s" % [plate_key, pad.x, pad.y, pad.z, pad.w, focus_border.to_html(true)]
	if _plate_btn_styles_cache.has(cache_key):
		return _plate_btn_styles_cache[cache_key] as Dictionary
	var states := UiAaaAssets.plate_button_states(plate_key, pad)
	states["focus"] = UiThemeBuilder.flat_box(Color.TRANSPARENT, focus_border, 1, 6, focus_px, focus_py)
	_plate_btn_styles_cache[cache_key] = states
	return states


func _make_plate_action_btn(plate_key: String, semantic_text: String, min_h: float, enabled: bool, is_attack: bool, is_counter: bool, is_spell: bool, motion_ok: bool) -> Button:
	var btn := Button.new()
	btn.text = semantic_text
	btn.disabled = not enabled
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = min_h
	btn.clip_contents = false
	btn.add_theme_color_override("font_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_focus_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_disabled_color", Color.TRANSPARENT)

	var zero_pad := Vector4(0.0, 0.0, 0.0, 0.0)
	if UiAaaAssets.has_plate(plate_key):
		var states := _cached_plate_states(plate_key, zero_pad, Color("#e2c68c77"), 0, 0)
		btn.add_theme_stylebox_override("normal", states["normal"])
		btn.add_theme_stylebox_override("hover", states["hover"])
		btn.add_theme_stylebox_override("pressed", states["pressed"])
		btn.add_theme_stylebox_override("disabled", states["disabled"])
		btn.add_theme_stylebox_override("focus", states["focus"])
	else:
		UiThemeBuilder.attach_gothic_plate(btn, "attack" if is_attack else "steel", 6.0)

	if enabled and UiAaaAssets.has_plate(plate_key):
		var foil_opts := {
			"plate_key": plate_key,
			"idle_breath": 0.24 if is_attack else (0.14 if is_spell else 0.0),
			"foil_strength": 0.56 if is_attack else 0.42,
		}
		if is_attack:
			foil_opts["rim_color"] = Color("#f0bd66")
		elif is_counter:
			foil_opts["rim_color"] = Color("#d85a6a")
		elif is_spell:
			foil_opts["rim_color"] = Color("#b488e8")
		UiAaaAssets.apply_foil(btn, foil_opts)

	UiMotion.attach_press_juice(btn, 0.962, 1.016, is_attack, motion_ok)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


func _decorate_tactical_btn(btn: Button, medallion_name: String, short_lbl: String, pct: int, enabled: bool, is_attack: bool, is_port: bool, is_narrow: bool, motion_ok: bool, serif_font: Font, center_wide: bool = false, count_badge: String = "", disabled_label: String = "") -> void:
	# Tight silhouette-safe clearance past attack blade chevrons / steel corner rivets
	var pad_l := (34 if is_attack else 20) if not is_narrow else (24 if is_attack else 14)
	var pad_r := (30 if is_attack else 18) if not is_narrow else (20 if is_attack else 12)
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", pad_l)
	pad.add_theme_constant_override("margin_right", pad_r)
	pad.add_theme_constant_override("margin_top", 5)
	pad.add_theme_constant_override("margin_bottom", 5)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(pad)

	var has_right_slot := (pct >= 0) or (not count_badge.is_empty())
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER if ((not has_right_slot) or center_wide) else BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 6 if is_narrow else 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)

	var med_tex := UiAaaAssets.medallion(medallion_name)
	if med_tex == null:
		med_tex = UiThemeBuilder.icon_texture(medallion_name)
	if med_tex != null:
		var med_px := (40.0 if (is_port and not is_narrow) else 34.0)
		var ic := TextureRect.new()
		ic.texture = med_tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(med_px, med_px)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.modulate = Color.WHITE if enabled else Color(0.55, 0.52, 0.58, 0.72)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)

	var expand_lbl := has_right_slot and (not center_wide)
	var lbl := Label.new()
	lbl.text = short_lbl
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL if expand_lbl else Control.SIZE_SHRINK_CENTER
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if expand_lbl else HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.max_lines_visible = 1
	# Never set clip_text=true on a SIZE_SHRINK_CENTER Label (Godot shrinks its min width to 0px!).
	lbl.clip_text = expand_lbl
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if expand_lbl else TextServer.OVERRUN_NO_TRIMMING
	lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT if enabled else Color("#807880"))
	lbl.add_theme_font_size_override("font_size", 21 if (is_port and not is_narrow) else 18)
	lbl.add_theme_color_override("font_shadow_color", Color("#000000e0"))
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	if is_attack and serif_font != null:
		lbl.add_theme_font_override("font", serif_font)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)

	var dial_px := 54.0 if (is_port and not is_narrow) else 46.0
	if pct >= 0:
		var arc := UiProbArc.create(float(pct), dial_px, enabled, false)
		arc.set_motion(motion_ok)
		arc.set_show_percent_sign(false)
		if (not enabled) and (not disabled_label.is_empty()):
			arc.set_percent(0.0, false)
			arc.set_label_override(disabled_label)
		if serif_font != null:
			arc.set_font(serif_font)
		row.add_child(arc)
	elif not count_badge.is_empty():
		var badge := UiProbArc.create(0.0, dial_px, true, false)
		badge.set_motion(false)
		badge.set_show_percent_sign(false)
		badge.set_label_override(count_badge)
		if serif_font != null:
			badge.set_font(serif_font)
		row.add_child(badge)


func _medallion_for_action(is_attack: bool, is_dodge: bool, is_counter: bool, is_heal: bool, is_cover: bool, is_range: bool, is_reload: bool, is_flee: bool, is_spell: bool) -> String:
	if is_spell:
		return "act_spell"
	if is_attack or is_reload:
		return "act_attack"
	if is_dodge:
		return "act_dodge"
	if is_counter:
		return "act_counter"
	if is_heal:
		return "act_heal"
	if is_cover:
		return "act_cover"
	if is_range:
		return "act_range"
	if is_flee:
		return "act_evac"
	return "act_attack"


func _compact_action_label(raw: String, is_attack: bool, is_dodge: bool, is_counter: bool, is_heal: bool, is_cover: bool, is_range: bool, is_reload: bool, is_flee: bool, is_spell: bool, is_narrow: bool) -> String:
	var s := raw.strip_edges()
	if is_attack:
		if s.contains("需装弹"):
			return "需装弹"
		var paren := s.find("（")
		if paren > 0:
			s = s.substr(0, paren).strip_edges()
		if is_narrow:
			return "攻击"
		var dot := s.find("·")
		if dot > 0:
			var w := s.substr(dot + 1).strip_edges()
			if w.length() > 4:
				w = w.replace("警用", "").replace("制式", "").replace("猎用", "").replace("战术", "")
			return "攻击 · " + w if w.length() <= 4 else w
		return "攻击"
	if is_dodge:
		return "闪避"
	if is_counter:
		return "反击"
	if is_heal:
		if is_narrow:
			return "急救"
		return "急救包" if s.contains("急救包") else "急救"
	if is_cover:
		return "掩体防御" if not is_narrow else "掩体"
	if is_reload:
		return "装弹补匣" if not is_narrow else "装弹"
	if is_range:
		if s.contains("→"):
			var a := s.find("（")
			var b := s.find("）")
			if a >= 0 and b > a:
				var span := s.substr(a + 1, b - a - 1).replace("近身", "近").replace("中距", "中").replace("远距", "远").replace(" ", "")
				return span if is_narrow else ("距离 " + span)
		return "拉扯距离" if not is_narrow else "距离"
	if is_flee:
		var fp := s.find("（")
		var fb := s.find("）")
		if fp >= 0 and fb > fp:
			var sk := s.substr(fp + 1, fb - fp - 1).strip_edges()
			return ("撤 · " + sk) if is_narrow else ("撤离 · " + sk)
		return "撤离"
	if is_spell:
		var sp := s.find("（")
		if sp > 0:
			s = s.substr(0, sp).strip_edges()
		return s.replace("法术 · ", "")
	return s


func _open_flee_picker(ui: Object, session: StorySession, flee_actions: Array[Dictionary]) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var body: VBoxContainer = ui.call("_open_modal", "择路撤离", "选择一项检定试图脱离当前交锋", false, "", true)
	if body == null:
		return
	var is_port: bool = bool(ui.get("_portrait"))
	var motion_ok := UiThemeBuilder.motion_enabled(ui)
	var serif := UiThemeBuilder.ui_font(ui, true)
	for act: Dictionary in flee_actions:
		var code: Variant = act.get("code", "")
		var label := str(act.get("label", "撤离"))
		var pct := _action_percent(act)
		var enabled := bool(act.get("enabled", act.get("available", true)))
		# Zero bracketed odds: forged act_evac medallion + UiProbArc engraved brass gauge
		var btn := _make_plate_action_btn("combat_deck_steel", label, 80.0 if is_port else 64.0, enabled, false, false, false, motion_ok)
		btn.pressed.connect(_on_flee_option_pressed.bind(ui, session, code, act))
		_decorate_tactical_btn(btn, "act_evac", label, pct, enabled, false, is_port, false, motion_ok, serif)
		body.add_child(btn)
	if motion_ok:
		UiMotion.cascade_children(body, 0.04, 0.22, 10.0, motion_ok)


func _on_flee_option_pressed(ui: Object, session: StorySession, code: Variant, act: Dictionary) -> void:
	if ui != null and ui.has_method("_close_modal"):
		ui.call("_close_modal", false)
	_on_action_pressed(ui, session, code, act)


func _open_full_log_modal(ui: Object, enemy_name: String, lines: PackedStringArray) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var body: VBoxContainer = ui.call("_open_modal", "战斗记录 · " + enemy_name, "共 %d 条回合动态" % lines.size())
	if body == null:
		return
	if lines.is_empty():
		body.add_child(ui.call("_wrap", "尚未开始交锋。", UiThemeBuilder.MUTED, 22))
		return
	for i in lines.size():
		var ln := lines[i]
		var is_hurt := ln.contains("受伤") or ln.contains("命中你") or ln.contains("生命 −")
		body.add_child(ui.call("_wrap", ln, Color("#f29690") if is_hurt else UiThemeBuilder.PARCHMENT, 21))
		if i < lines.size() - 1:
			body.add_child(UiAaaAssets.make_divider(12.0, Color(1.0, 1.0, 1.0, 0.45)))


func _on_action_pressed(ui: Object, session: StorySession, code: Variant, act: Dictionary = {}) -> void:
	var stage_pos := _monster_stage_pos(ui)
	var label := str(act.get("label", ""))
	var is_spell := str(act.get("kind", "")) == "spell"
	var is_heal := str(code).contains("heal") or label.contains("急救") or label.contains("包扎")
	var is_gun := label.contains("枪") or label.contains("射") or str(code) == "shoot"
	var vfx_kind := "spell" if is_spell else ("heal" if is_heal else ("gun" if is_gun else "slash"))

	if is_spell:
		if DisplayServer.get_name() != "headless" and ui != null:
			_call_item_fx_router("play_spell_cast", [str(act.get("spell_id", "")), ui.get("_fx"), ui.get("_audio"), stage_pos])
			var audio: Variant = ui.get("_audio")
			if audio is Object and (audio as Object).has_method("sfx"):
				(audio as Object).call("sfx", "spell_cast")
			var fx: Variant = ui.get("_fx")
			if fx is Object:
				if (fx as Object).has_method("play_combat_vfx"):
					(fx as Object).call("play_combat_vfx", "spell", stage_pos)
				elif (fx as Object).has_method("play_spell_fx"):
					var hex_c := str(act.get("color", "#e5c687"))
					var col := Color(hex_c) if Color.html_is_valid(hex_c) else UiThemeBuilder.BRASS_BRIGHT
					(fx as Object).call("play_spell_fx", str(act.get("spell_id", "")), col)
	else:
		UiThemeBuilder.play_ui_sfx(ui, "ui_click")
		if DisplayServer.get_name() != "headless" and ui != null:
			var eq_w: Dictionary = session.active_weapon() if (session != null and session.has_method("active_weapon")) else {}
			if not eq_w.is_empty() and (str(code) in ["attack", "strike", "fight", "shoot", "0"] or label.contains("攻") or label.contains("斗")):
				_call_item_fx_router("play_item_use", [eq_w, ui.get("_fx"), ui.get("_audio"), stage_pos, false])
			var fx2: Variant = ui.get("_fx")
			if fx2 is Object:
				if (fx2 as Object).has_method("play_combat_vfx"):
					(fx2 as Object).call("play_combat_vfx", vfx_kind, stage_pos)
				if not is_heal and (fx2 as Object).has_method("trigger_hit_stop"):
					(fx2 as Object).call("trigger_hit_stop", 0.05)

	if ui != null and ui.has_method("_apply_combat"):
		ui.call("_apply_combat", code)
		return
	if session != null and session.has_method("apply_combat_action"):
		var before_hp := session.hp
		session.call("apply_combat_action", code)
		if session.hp < before_hp:
			_trigger_damage_fx(ui)
		if ui != null and ui.has_method("_save"):
			ui.call("_save")
		if ui != null and ui.has_method("_show_scene"):
			ui.call("_show_scene", true)
			return
		render(ui, session)


func _effective_width(ui: Object, is_port: bool) -> float:
	if is_inside_tree():
		var vr := get_viewport_rect().size.x
		if vr > 100.0:
			return vr if is_port else minf(vr, 620.0)
	if ui != null and ui is Control:
		var uw := (ui as Control).size.x
		if uw > 100.0:
			return uw if is_port else minf(uw, 620.0)
	return 720.0 if is_port else 580.0


func _get_monster_stage(ui: Object) -> Control:
	if ui == null:
		return null
	var sv: Variant = ui.get("_scene_view")
	if is_instance_valid(sv):
		var ms: Variant = sv.get("_monster_stage")
		if is_instance_valid(ms) and ms is Control:
			return ms as Control
	return null


func _call_item_fx_router(method_name: String, args: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _item_fx_router == null and ResourceLoader.exists("res://scripts/item_fx_router.gd"):
		_item_fx_router = load("res://scripts/item_fx_router.gd") as GDScript
	if _item_fx_router != null and _item_fx_router.has_method(method_name):
		_item_fx_router.callv(method_name, args)


func _monster_stage_pos(ui: Object) -> Vector2:
	var ms := _get_monster_stage(ui)
	if is_instance_valid(ms) and ms.visible and ms.has_method("get_center_global"):
		var gc: Vector2 = ms.call("get_center_global")
		if gc != Vector2.ZERO:
			return gc
	if ui != null:
		var sv: Variant = ui.get("_scene_view")
		if is_instance_valid(sv):
			var vp_sz: Vector2 = (sv as Control).size
			if vp_sz.x > 0.0 and vp_sz.y > 0.0:
				return Vector2(vp_sz.x * 0.5, vp_sz.y * 0.30)
	return Vector2(360.0, 380.0)


func _fire_stage_vfx(ui: Object, kind: String, pos: Vector2, dmg_text: String, col: Color, is_crit: bool) -> void:
	if DisplayServer.get_name() == "headless" or ui == null:
		return
	var fx: Variant = ui.get("_fx")
	if not is_instance_valid(fx):
		return
	if not kind.is_empty() and (fx as Object).has_method("play_combat_vfx"):
		(fx as Object).call("play_combat_vfx", kind, pos)
	if not dmg_text.is_empty() and (fx as Object).has_method("spawn_damage_number"):
		(fx as Object).call("spawn_damage_number", dmg_text, col, pos, is_crit)
	if is_crit and (fx as Object).has_method("trigger_hit_stop"):
		(fx as Object).call("trigger_hit_stop", 0.07)


func _trigger_damage_fx(ui: Object) -> void:
	if ui == null:
		return
	var fx: Variant = ui.get("_fx")
	if fx is Object:
		if (fx as Object).has_method("shake"):
			(fx as Object).call("shake", 9.0, 0.35)
		if (fx as Object).has_method("flash"):
			(fx as Object).call("flash", UiThemeBuilder.CRIMSON, 0.24, 0.38)


func _active_weapon_dict(session: StorySession, state: Dictionary) -> Dictionary:
	if state.get("weapon") is Dictionary and not (state["weapon"] as Dictionary).is_empty():
		return state["weapon"]
	if session.has_method("loadout"):
		var raw_loadout: Variant = session.call("loadout")
		if raw_loadout is Dictionary and (raw_loadout as Dictionary).get("weapon") is Dictionary:
			return (raw_loadout as Dictionary)["weapon"]
	if session.has_method("equipment"):
		var eq := session.equipment()
		if not eq.is_empty() and (str(eq.get("slot", "")) == "weapon" or int(eq.get("fight_bonus", 0)) > 0 or eq.has("damage")):
			return eq
	return {}


func _weapon_summary(session: StorySession, state: Dictionary) -> String:
	var weapon := _active_weapon_dict(session, state)
	var w_name := str(weapon.get("name", "徒手")) if not weapon.is_empty() else "徒手"
	var skill_key := str(weapon.get("skill", "brawl"))
	var skill_name := UiThemeBuilder.skill_label(session, skill_key)
	var dmg := str(weapon.get("damage", weapon.get("dice", ""))).strip_edges()
	if dmg.is_empty():
		dmg = CombatEngine.infer_weapon_damage(weapon)
	if skill_key != "firearms":
		var db := CombatEngine.damage_bonus_expr(session.investigator)
		if not db.is_empty():
			dmg += "+" + db if not db.begins_with("-") else db
	return "%s · %s %s" % [w_name, skill_name, dmg]


func _action_percent(act: Dictionary) -> int:
	for key: String in ["chance", "percent", "threshold"]:
		if act.has(key):
			return int(act[key])
	if act.has("probability"):
		var p := float(act["probability"])
		return roundi(p * 100.0) if p <= 1.0 else roundi(p)
	return -1


func _on_open_combat_spells(ui: Object) -> void:
	UiThemeBuilder.play_ui_sfx(ui, "ui_open")
	UiSpellbook.show(ui, "combat")


func _lookup_bestiary(monster_id: String) -> Dictionary:
	if monster_id.is_empty():
		return {}
	if _bestiary_script == null and ResourceLoader.exists("res://scripts/bestiary.gd"):
		_bestiary_script = load("res://scripts/bestiary.gd") as GDScript
	if _bestiary_script != null and _bestiary_script.has_method("get_monster"):
		var raw: Variant = _bestiary_script.call("get_monster", monster_id)
		if raw is Dictionary:
			return raw
	return {}


func _trigger_monster_entrance(ui: Object, portrait_id: String, is_mythos: bool) -> void:
	if ui == null or portrait_id.is_empty():
		return
	var sv: Variant = ui.get("_scene_view")
	if is_instance_valid(sv):
		var m_stage: Variant = sv.get("_monster_stage")
		var stage: Variant = sv.get("_sprite_stage")
		var loaded_live := false
		if is_instance_valid(m_stage) and m_stage.has_method("load_monster"):
			if is_instance_valid(stage) and stage.has_method("clear_immediate"):
				stage.call("clear_immediate")
			if m_stage.has_method("set_quality"):
				m_stage.call("set_quality", UiThemeBuilder.fx_quality(ui))
			if m_stage.has_method("set_motion"):
				m_stage.call("set_motion", UiThemeBuilder.motion_enabled(ui))
			loaded_live = bool(m_stage.call("load_monster", portrait_id, true))
		if not loaded_live and is_instance_valid(stage):
			var motion := UiThemeBuilder.motion_enabled(ui)
			if stage.has_method("show_monster"):
				stage.call("show_monster", portrait_id, motion)
			elif stage.has_method("show_character"):
				stage.call("show_character", portrait_id, "center", motion)
	if is_mythos and DisplayServer.get_name() != "headless":
		var audio: Variant = ui.get("_audio")
		if audio is Object and (audio as Object).has_method("sfx"):
			(audio as Object).call("sfx", "monster_roar_deep")
		var fx: Variant = ui.get("_fx")
		if fx is Object and (fx as Object).has_method("shake"):
			(fx as Object).call("shake", 8.0, 0.36)


func _format_san_loss(raw: Variant) -> String:
	if raw is String:
		return str(raw).strip_edges()
	if raw is Array and (raw as Array).size() >= 2:
		return "%s/%s" % [str((raw as Array)[0]), str((raw as Array)[1])]
	return ""


func _clear_children() -> void:
	for child: Node in get_children():
		UiMotion.kill_motion(child)
		remove_child(child)
		child.queue_free()
