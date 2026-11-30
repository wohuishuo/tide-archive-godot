class_name SmoothScroll
extends ScrollContainer
## Custom inertial scroll container with exponential deceleration, elastic edge bounce, and >12px drag-cancel for child buttons.

const DRAG_THRESHOLD := 12.0
const FRICTION := 6.8
const SPRING_STIFFNESS := 14.0
const MAX_OVERSCROLL := 88.0
const OVERSCROLL_RESIST := 0.36
const WHEEL_IMPULSE := 760.0

var _pressed := false
var _dragging := false
var _press_pos := Vector2.ZERO
var _last_pos := Vector2.ZERO
var _last_msec := 0
var _scroll_f := 0.0
var _velocity := 0.0
var _overscroll := 0.0
var _overscroll_active := false
var _pressed_btn: BaseButton = null


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
	set_process(false)
	var vbar := get_v_scroll_bar()
	if vbar != null:
		vbar.value_changed.connect(_on_vbar_changed)


func scroll_to_top() -> void:
	_velocity = 0.0
	_overscroll = 0.0
	_scroll_f = 0.0
	scroll_vertical = 0
	_apply_overscroll_offset(0.0)
	set_process(false)


func scroll_to_bottom() -> void:
	_velocity = 0.0
	_overscroll = 0.0
	var max_s := _max_scroll()
	_scroll_f = max_s
	scroll_vertical = roundi(max_s)
	_apply_overscroll_offset(0.0)
	set_process(false)


func fling(velocity_y: float) -> void:
	_scroll_f = float(scroll_vertical)
	_velocity = velocity_y
	set_process(true)


func _on_vbar_changed(val: float) -> void:
	if not _pressed and not is_processing():
		_scroll_f = val


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed and _pointer_targets_self(mb.position):
				_scroll_f = float(scroll_vertical)
				var dir := -1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
				_velocity = clampf(_velocity + dir * WHEEL_IMPULSE, -3200.0, 3200.0)
				set_process(true)
				get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _pointer_targets_self(mb.position):
					_begin_pointer(mb.position)
			elif _pressed:
				_end_pointer(true)
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.index != 0:
			return
		if st.pressed:
			if _pointer_targets_self(st.position):
				_begin_pointer(st.position)
		elif _pressed:
			_end_pointer(true)
		return

	if event is InputEventMouseMotion and _pressed:
		var mm := event as InputEventMouseMotion
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_end_pointer(false)
			return
		_drag_pointer(mm.position)
	elif event is InputEventScreenDrag and _pressed:
		var sd := event as InputEventScreenDrag
		if sd.index == 0:
			_drag_pointer(sd.position)


func _begin_pointer(pos: Vector2) -> void:
	_pressed_btn = _find_button_at(self, pos)
	# OptionButton opens a separate PopupMenu window on mouse-down that consumes mouse-up.
	if _pressed_btn is OptionButton:
		_pressed = false
		_dragging = false
		_pressed_btn = null
		return
	_pressed = true
	_dragging = false
	_press_pos = pos
	_last_pos = pos
	_last_msec = Time.get_ticks_msec()
	_velocity = 0.0
	_scroll_f = float(scroll_vertical)


func _drag_pointer(pos: Vector2) -> void:
	var dist := pos.distance_to(_press_pos)
	if not _dragging:
		if dist <= DRAG_THRESHOLD:
			return
		_dragging = true
		_cancel_pressed_button()

	var dy := pos.y - _last_pos.y
	var now := Time.get_ticks_msec()
	var dt := maxf(float(now - _last_msec) / 1000.0, 0.004)
	_last_pos = pos
	_last_msec = now

	var inst_vel := clampf(-dy / dt, -3600.0, 3600.0)
	_velocity = lerpf(_velocity, inst_vel, 0.55)
	_apply_scroll_delta(-dy)
	set_process(true)
	if get_viewport() != null:
		get_viewport().set_input_as_handled()


func _end_pointer(consume_if_dragged: bool) -> void:
	var was_dragging := _dragging
	_pressed = false
	_dragging = false
	_pressed_btn = null
	if was_dragging:
		set_process(true)
		if consume_if_dragged and get_viewport() != null:
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var max_s := _max_scroll()
	if _pressed:
		_apply_overscroll_offset(_overscroll)
		return

	if absf(_velocity) > 0.1:
		_velocity *= exp(-FRICTION * delta)
		if _overscroll != 0.0:
			_velocity *= exp(-SPRING_STIFFNESS * delta)
		_apply_scroll_delta(_velocity * delta)
	elif _overscroll != 0.0:
		_overscroll *= exp(-SPRING_STIFFNESS * delta)
		_apply_overscroll_offset(_overscroll)

	if not is_zero_approx(_overscroll) and (_scroll_f <= 0.0 or _scroll_f >= max_s):
		_overscroll *= exp(-SPRING_STIFFNESS * delta)
		_apply_overscroll_offset(_overscroll)

	if absf(_velocity) < 6.0 and absf(_overscroll) < 0.5:
		_velocity = 0.0
		_overscroll = 0.0
		_scroll_f = clampf(_scroll_f, 0.0, max_s)
		scroll_vertical = roundi(_scroll_f)
		_apply_overscroll_offset(0.0)
		set_process(false)


func _apply_scroll_delta(delta_y: float) -> void:
	var max_s := _max_scroll()
	var target := _scroll_f + delta_y
	if target < 0.0:
		var excess := target
		_scroll_f = 0.0
		scroll_vertical = 0
		_overscroll = clampf(_overscroll - excess * OVERSCROLL_RESIST, 0.0, MAX_OVERSCROLL)
	elif target > max_s:
		var excess := target - max_s
		_scroll_f = max_s
		scroll_vertical = roundi(max_s)
		_overscroll = clampf(_overscroll - excess * OVERSCROLL_RESIST, -MAX_OVERSCROLL, 0.0)
	else:
		if _overscroll != 0.0:
			var absorb := signf(_overscroll) * minf(absf(_overscroll), absf(delta_y))
			_overscroll -= absorb
			target = clampf(_scroll_f + delta_y + absorb, 0.0, max_s)
		_scroll_f = target
		scroll_vertical = roundi(_scroll_f)
	_apply_overscroll_offset(_overscroll)


func _max_scroll() -> float:
	if get_child_count() == 0:
		return 0.0
	var content := get_child(0) as Control
	if content == null:
		return 0.0
	return maxf(0.0, content.size.y - size.y)


func _apply_overscroll_offset(offset: float) -> void:
	if is_zero_approx(offset) and not _overscroll_active:
		return
	_overscroll_active = not is_zero_approx(offset)
	if get_child_count() == 0:
		return
	var content := get_child(0) as Control
	if content != null:
		content.position.y = -float(scroll_vertical) + offset


func _pointer_targets_self(pos: Vector2) -> bool:
	if not get_global_rect().has_point(pos):
		return false
	var vp := get_viewport()
	if vp == null:
		return true
	var hovered := vp.gui_get_hovered_control()
	if hovered == null or hovered == self or is_ancestor_of(hovered):
		return true
	if hovered.is_ancestor_of(self):
		return true
	return hovered.mouse_filter != Control.MOUSE_FILTER_STOP


func _cancel_pressed_button() -> void:
	if is_instance_valid(_pressed_btn) and not _pressed_btn.disabled:
		_pressed_btn.disabled = true
		_pressed_btn.disabled = false
	_pressed_btn = null


func _find_button_at(node: Node, pos: Vector2) -> BaseButton:
	for i in range(node.get_child_count() - 1, -1, -1):
		var child := node.get_child(i)
		if child is Control and (child as Control).is_visible_in_tree():
			var ctrl := child as Control
			if ctrl.get_global_rect().has_point(pos):
				var deeper := _find_button_at(ctrl, pos)
				if deeper != null:
					return deeper
				if ctrl is BaseButton and not (ctrl as BaseButton).disabled and ctrl.mouse_filter != Control.MOUSE_FILTER_IGNORE:
					return ctrl as BaseButton
	return null
