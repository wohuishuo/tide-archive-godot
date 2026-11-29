class_name DicePanel
extends PanelContainer

signal finished

const INK := Color("#e9e7db")
const ACCENT := Color("#d8b978")
const MUTED := Color("#a6bbc0")
const EDGE := Color("#486064")
const BG := Color("#0b1b20eb")
const DIE_BG := Color("#10242a")

const OUTCOME_COLORS := {
	"crit_success": Color("#f0c869"),
	"extreme": Color("#5ce0c8"),
	"hard": Color("#6bc8e8"),
	"success": Color("#a2d9bd"),
	"fail": Color("#ffa992"),
	"fumble": Color("#e05252"),
}

const OUTCOME_TEXT := {
	"crit_success": "大成功",
	"extreme": "极难成功",
	"hard": "困难成功",
	"success": "成功",
	"fail": "失败",
	"fumble": "大失败",
}

const DIFFICULTY_LABELS := {
	"regular": "常规",
	"hard": "困难",
	"extreme": "极难",
}

var _ui_built: bool = false
var _skill_label: Label
var _diff_badge: PanelContainer
var _diff_label: Label
var _target_label: Label

var _tens_box: PanelContainer
var _tens_label: Label
var _ones_box: PanelContainer
var _ones_label: Label

var _outcome_badge: PanelContainer
var _outcome_label: Label
var _detail_label: Label

var _roll_tween: Tween
var _active_result: Dictionary = {}
var _last_step: int = -1


func _ready() -> void:
	_ensure_ui()


func show_roll(result: Dictionary, skill_name: String, motion: bool) -> void:
	_ensure_ui()
	_kill_tween(_roll_tween)
	_active_result = result.duplicate(true)
	_last_step = -1

	var threshold := int(result.get("threshold", 50))
	_skill_label.text = skill_name if not skill_name.is_empty() else str(result.get("skill", "检定"))
	_target_label.text = "目标 ≤ %02d" % threshold

	var diff_key: String = str(result.get("difficulty", ""))
	if DIFFICULTY_LABELS.has(diff_key):
		_diff_label.text = DIFFICULTY_LABELS[diff_key]
	else:
		var dc := int(result.get("dc", 50))
		_diff_label.text = "常规" if dc == 50 else "难度 %d" % dc

	var candidates: Array = result.get("candidates", [])
	if candidates.size() > 1:
		var parts := PackedStringArray()
		for c: Variant in candidates:
			parts.append("%02d" % int(c))
		_detail_label.text = "候选：" + " / ".join(parts)
		_detail_label.show()
	else:
		_detail_label.hide()

	_outcome_badge.scale = Vector2.ONE
	_set_die_border(_tens_box, EDGE)
	_set_die_border(_ones_box, EDGE)

	if not motion or not is_inside_tree():
		_lock_result(false)
		finished.emit.call_deferred()
		return

	_outcome_label.text = "投掷中…"
	_outcome_label.add_theme_color_override("font_color", MUTED)
	_set_outcome_style(EDGE)

	_roll_tween = create_tween().bind_node(self)
	_roll_tween.tween_method(_on_scramble_step, 0.0, 1.0, 0.70).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_roll_tween.tween_callback(func() -> void:
		_lock_result(true)
	)


func _on_scramble_step(eased_progress: float) -> void:
	var step := int(floor(eased_progress * 14.0))
	if step == _last_step or step >= 14:
		return
	_last_step = step
	# Visual-only scramble; never touches any external RNG.
	var tens_val := (randi() % 10) * 10
	var ones_val := randi() % 10
	_tens_label.text = "%02d" % tens_val
	_ones_label.text = "%d" % ones_val


func _lock_result(pulse: bool) -> void:
	var roll := clampi(int(_active_result.get("roll", 100)), 1, 100)
	var threshold := int(_active_result.get("threshold", 50))
	var success: bool = bool(_active_result.get("success", roll <= threshold))

	if roll == 100:
		_tens_label.text = "00"
		_ones_label.text = "0"
	else:
		_tens_label.text = "%02d" % ((roll / 10) * 10)
		_ones_label.text = "%d" % (roll % 10)

	var tier := _outcome_tier(roll, threshold, success)
	var col: Color = OUTCOME_COLORS[tier]
	_outcome_label.text = "%s  %02d" % [OUTCOME_TEXT[tier], roll]
	_outcome_label.add_theme_color_override("font_color", col)
	_set_outcome_style(col)
	_set_die_border(_tens_box, col)
	_set_die_border(_ones_box, col)

	if not pulse or not is_inside_tree():
		return

	_outcome_badge.pivot_offset = _outcome_badge.size * 0.5
	_outcome_badge.scale = Vector2(1.14, 1.14)
	_kill_tween(_roll_tween)
	_roll_tween = create_tween().bind_node(self)
	_roll_tween.tween_property(_outcome_badge, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_roll_tween.tween_callback(func() -> void:
		finished.emit()
	)


func _outcome_tier(roll: int, threshold: int, success: bool) -> String:
	if roll == 1 and success:
		return "crit_success"
	if not success:
		if roll == 100 or (threshold < 50 and roll >= 96):
			return "fumble"
		return "fail"
	if roll <= maxi(1, threshold / 5):
		return "extreme"
	if roll <= maxi(1, threshold / 2):
		return "hard"
	return "success"


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", _box(BG, EDGE, 1, 6, 16, 12))

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(header)

	_skill_label = Label.new()
	_skill_label.add_theme_color_override("font_color", INK)
	_skill_label.add_theme_font_size_override("font_size", 18)
	var serif := _load_serif_font()
	if serif != null:
		_skill_label.add_theme_font_override("font", serif)
	_skill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_skill_label)

	_diff_badge = PanelContainer.new()
	_diff_badge.add_theme_stylebox_override("panel", _box(Color("#142b31"), EDGE, 1, 4, 8, 2))
	_diff_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_diff_badge)

	_diff_label = Label.new()
	_diff_label.add_theme_color_override("font_color", MUTED)
	_diff_label.add_theme_font_size_override("font_size", 13)
	_diff_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_diff_badge.add_child(_diff_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)

	_target_label = Label.new()
	_target_label.add_theme_color_override("font_color", ACCENT)
	_target_label.add_theme_font_size_override("font_size", 16)
	_target_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_target_label)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(body)

	var tens_pair := _make_die_box("十位")
	_tens_box = tens_pair["box"]
	_tens_label = tens_pair["label"]
	body.add_child(_tens_box)

	var ones_pair := _make_die_box("个位")
	_ones_box = ones_pair["box"]
	_ones_label = ones_pair["label"]
	body.add_child(_ones_box)

	var arrow := Label.new()
	arrow.text = "→"
	arrow.add_theme_color_override("font_color", EDGE)
	arrow.add_theme_font_size_override("font_size", 20)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(arrow)

	_outcome_badge = PanelContainer.new()
	_outcome_badge.custom_minimum_size = Vector2(124, 56)
	_outcome_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_outcome_style(EDGE)
	body.add_child(_outcome_badge)

	var badge_center := CenterContainer.new()
	badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outcome_badge.add_child(badge_center)

	_outcome_label = Label.new()
	_outcome_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outcome_label.add_theme_font_size_override("font_size", 18)
	_outcome_label.add_theme_color_override("font_color", MUTED)
	_outcome_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_center.add_child(_outcome_label)

	_detail_label = Label.new()
	_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_label.add_theme_color_override("font_color", MUTED)
	_detail_label.add_theme_font_size_override("font_size", 13)
	_detail_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_label.hide()
	stack.add_child(_detail_label)


func _make_die_box(caption: String) -> Dictionary:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(64, 64)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", _box(DIE_BG, EDGE, 2, 6, 6, 4))

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(col)

	var digit := Label.new()
	digit.text = "00" if caption == "十位" else "0"
	digit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	digit.add_theme_color_override("font_color", INK)
	digit.add_theme_font_size_override("font_size", 26)
	var serif := _load_serif_font()
	if serif != null:
		digit.add_theme_font_override("font", serif)
	digit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(digit)

	var tag := Label.new()
	tag.text = caption
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_color_override("font_color", MUTED)
	tag.add_theme_font_size_override("font_size", 11)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(tag)

	return {"box": box, "label": digit}


func _set_die_border(box: PanelContainer, color: Color) -> void:
	if is_instance_valid(box):
		box.add_theme_stylebox_override("panel", _box(DIE_BG, color, 2, 6, 6, 4))


func _set_outcome_style(color: Color) -> void:
	if is_instance_valid(_outcome_badge):
		var fill := Color(color.r, color.g, color.b, 0.14)
		_outcome_badge.add_theme_stylebox_override("panel", _box(fill, color, 1, 5, 12, 8))


func _box(fill: Color, border: Color, weight: int, radius: int, inset_x: int, inset_y: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(weight)
	style.set_corner_radius_all(radius)
	style.content_margin_left = inset_x
	style.content_margin_right = inset_x
	style.content_margin_top = inset_y
	style.content_margin_bottom = inset_y
	return style


func _load_serif_font() -> Font:
	var path := "res://art/display.otf"
	if ResourceLoader.exists(path):
		return load(path) as Font
	return null


func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()
