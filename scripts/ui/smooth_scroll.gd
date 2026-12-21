class_name SmoothScroll
extends ScrollContainer
## Custom inertial scroll container with integer-snapped positioning,
## elastic edge bounce, emulation-safe touch/mouse arbitration, zero idle _process,
## and >12px drag-cancel for child buttons (zero disabled-flash or UiMotion fight).

const DRAG_THRESHOLD := 12.0
const FRICTION := 6.8
const SPRING_STIFFNESS := 20.0
const MAX_OVERSCROLL := 0.0
const OVERSCROLL_RESIST := 0.0
const WHEEL_IMPULSE := 760.0

const SETTLE_VELOCITY := 6.0
const SETTLE_OVERSCROLL := 0.5
const RELEASE_STALE_USEC := 90000
const MIN_VEL_DT_SEC := 0.008
const SCROLL_COOLDOWN_MSEC := 140
const MAX_FRAME_DT := 0.05

const POINTER_NONE := 0
const POINTER_MOUSE := 1
const POINTER_TOUCH := 2

const META_SCROLLING := &"_smooth_scroll_active"
const META_LAST_SCROLL_MSEC := &"_smooth_scroll_last_msec"

var _pressed := false
var _dragging := false
var _pointer_kind := POINTER_NONE
var _press_pos := Vector2.ZERO
var _last_pos := Vector2.ZERO
var _last_usec := 0
var _vel_sample_usec := 0
var _vel_accum_dy := 0.0
var _scroll_f := 0.0
var _velocity := 0.0
var _overscroll := 0.0
var _applied_overscroll_px := 0.0
var _overscroll_active := false
var _last_scroll_msec := -1000
var _pressed_btn: BaseButton = null


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
	set_process(false)
	set_meta(META_SCROLLING, false)
	set_meta(META_LAST_SCROLL_MSEC, _last_scroll_msec)
	var vbar := get_v_scroll_bar()
	if vbar != null:
		if not vbar.value_changed.is_connected(_on_vbar_changed):
			vbar.value_changed.connect(_on_vbar_changed)
		if not vbar.changed.is_connected(_on_vbar_range_changed):
			vbar.changed.connect(_on_vbar_range_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE \
			or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_interaction_and_settle()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_reset_interaction_and_settle()


func is_dragging() -> bool:
	return _dragging


func is_scrolling() -> bool:
	if _dragging or is_processing():
		return true
	return (Time.get_ticks_msec() - _last_scroll_msec) < SCROLL_COOLDOWN_MSEC


func stop_scroll() -> void:
	_reset_interaction_and_settle()


func scroll_to_top() -> void:
	_velocity = 0.0
	_overscroll = 0.0
	_scroll_f = 0.0
	if scroll_vertical != 0:
		scroll_vertical = 0
	_apply_overscroll_offset(0.0)
	_set_scrolling_meta(false)
	set_process(false)


func scroll_to_bottom() -> void:
	_velocity = 0.0
	_overscroll = 0.0
	var max_s := _max_scroll()
	var target_i := roundi(max_s)
	_scroll_f = float(target_i)
	if scroll_vertical != target_i:
		scroll_vertical = target_i
	_apply_overscroll_offset(0.0)
	_set_scrolling_meta(false)
	set_process(false)


func fling(velocity_y: float) -> void:
	_scroll_f = float(scroll_vertical)
	_velocity = velocity_y
	if absf(_velocity) < SETTLE_VELOCITY and absf(_overscroll) < SETTLE_OVERSCROLL:
		_settle_now(_max_scroll())
		return
	_mark_scroll_activity()
	_set_scrolling_meta(true)
	set_process(true)


func _on_vbar_changed(val: float) -> void:
	if not _pressed and not is_processing():
		_scroll_f = val


func _on_vbar_range_changed() -> void:
	var max_s := _max_scroll()
	if _scroll_f > max_s:
		_scroll_f = max_s
		var target_i := roundi(max_s)
		if scroll_vertical != target_i:
			scroll_vertical = target_i
		if not _pressed and not is_processing():
			_apply_overscroll_offset(0.0)
	if max_s <= 0.5 and not _pressed and (_overscroll != 0.0 or _velocity != 0.0):
		_settle_now(0.0)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var vp := get_viewport()
	if vp == null:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed and _max_scroll() > 0.5 and _pointer_targets_self(mb.position):
				if not is_processing():
					_scroll_f = float(scroll_vertical)
				var dir := -1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
				if dir * _velocity < 0.0:
					_velocity = dir * WHEEL_IMPULSE
				else:
					_velocity = clampf(_velocity + dir * WHEEL_IMPULSE, -3200.0, 3200.0)
				_mark_scroll_activity()
				_set_scrolling_meta(true)
				set_process(true)
				vp.set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _pointer_kind == POINTER_NONE and _max_scroll() > 0.5 \
						and not vp.gui_is_dragging() and _pointer_targets_self(mb.position):
					_begin_pointer(mb.position, POINTER_MOUSE)
			elif _pressed and _pointer_kind == POINTER_MOUSE:
				_end_pointer(true)
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION or st.index != 0:
			return
		if st.pressed:
			if _pointer_kind == POINTER_NONE and _max_scroll() > 0.5 \
					and not vp.gui_is_dragging() and _pointer_targets_self(st.position):
				_begin_pointer(st.position, POINTER_TOUCH)
		elif _pressed and _pointer_kind == POINTER_TOUCH:
			_end_pointer(true)
		return

	if event is InputEventMouseMotion and _pressed and _pointer_kind == POINTER_MOUSE:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_end_pointer(false)
			return
		_drag_pointer(mm.position)
	elif event is InputEventScreenDrag and _pressed and _pointer_kind == POINTER_TOUCH:
		var sd := event as InputEventScreenDrag
		if sd.device == InputEvent.DEVICE_ID_EMULATION or sd.index != 0:
			return
		_drag_pointer(sd.position)


func _begin_pointer(pos: Vector2, kind: int) -> void:
	_pressed_btn = _find_button_at(self, pos)
	# OptionButton opens a separate PopupMenu window on mouse-down that consumes mouse-up.
	if _pressed_btn is OptionButton:
		_pressed = false
		_dragging = false
		_pointer_kind = POINTER_NONE
		_pressed_btn = null
		return
	var now_usec := Time.get_ticks_usec()
	_pressed = true
	_dragging = false
	_pointer_kind = kind
	_press_pos = pos
	_last_pos = pos
	_last_usec = now_usec
	_vel_sample_usec = now_usec
	_vel_accum_dy = 0.0
	_velocity = 0.0
	_scroll_f = float(scroll_vertical)
	set_process(false)


func _drag_pointer(pos: Vector2) -> void:
	var now_usec := Time.get_ticks_usec()
	if not _dragging:
		if pos.distance_to(_press_pos) <= DRAG_THRESHOLD:
			return
		_dragging = true
		_last_pos = pos
		_last_usec = now_usec
		_vel_sample_usec = now_usec
		_vel_accum_dy = 0.0
		_mark_scroll_activity()
		_set_scrolling_meta(true)
		_cancel_pressed_button()
		var vp0 := get_viewport()
		if vp0 != null:
			vp0.set_input_as_handled()
		return

	var dy := pos.y - _last_pos.y
	_last_pos = pos
	_last_usec = now_usec
	if is_zero_approx(dy):
		return

	_vel_accum_dy += dy
	var dt := float(now_usec - _vel_sample_usec) / 1000000.0
	if dt >= MIN_VEL_DT_SEC:
		var inst_vel := clampf(-_vel_accum_dy / dt, -3600.0, 3600.0)
		_velocity = lerpf(_velocity, inst_vel, 0.45)
		_vel_accum_dy = 0.0
		_vel_sample_usec = now_usec

	_mark_scroll_activity()
	_apply_scroll_delta(-dy)
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func _end_pointer(consume_if_dragged: bool) -> void:
	var was_dragging := _dragging
	_pressed = false
	_dragging = false
	_pointer_kind = POINTER_NONE
	_pressed_btn = null

	if was_dragging:
		if (Time.get_ticks_usec() - _last_usec) > RELEASE_STALE_USEC:
			_velocity = 0.0
		_mark_scroll_activity()
		if absf(_velocity) >= SETTLE_VELOCITY or absf(_overscroll) >= SETTLE_OVERSCROLL:
			_set_scrolling_meta(true)
			set_process(true)
		else:
			_settle_now(_max_scroll())
		if consume_if_dragged and get_viewport() != null:
			get_viewport().set_input_as_handled()
	elif absf(_overscroll) >= SETTLE_OVERSCROLL or absf(_velocity) >= SETTLE_VELOCITY:
		_set_scrolling_meta(true)
		set_process(true)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_reset_interaction_and_settle()
		return
	if _pressed:
		set_process(false)
		return

	var dt := clampf(delta, 0.0, MAX_FRAME_DT)
	var max_s := _max_scroll()
	if _scroll_f > max_s:
		_scroll_f = max_s
		var clamped_i := roundi(max_s)
		if scroll_vertical != clamped_i:
			scroll_vertical = clamped_i

	var had_overscroll := not is_zero_approx(_overscroll)
	if absf(_velocity) > 0.1:
		_velocity *= exp(-FRICTION * dt)
		if had_overscroll:
			_velocity *= exp(-SPRING_STIFFNESS * dt)
		_apply_scroll_delta(_velocity * dt)

	if not is_zero_approx(_overscroll):
		_overscroll *= exp(-SPRING_STIFFNESS * dt)
		if absf(_overscroll) < SETTLE_OVERSCROLL:
			_overscroll = 0.0
		_apply_overscroll_offset(_overscroll)

	_mark_scroll_activity()

	if absf(_velocity) < SETTLE_VELOCITY and absf(_overscroll) < SETTLE_OVERSCROLL:
		_settle_now(max_s)


func _apply_scroll_delta(delta_y: float) -> void:
	var max_s := _max_scroll()
	var remaining := delta_y

	# Drain existing overscroll cleanly before scrolling back inside [0, max_s].
	if _overscroll > 0.0 and remaining > 0.0:
		var drained := minf(_overscroll, remaining)
		_overscroll -= drained
		remaining -= drained
	elif _overscroll < 0.0 and remaining < 0.0:
		var drained := minf(-_overscroll, -remaining)
		_overscroll += drained
		remaining += drained

	var target := _scroll_f + remaining
	var target_i := scroll_vertical
	if target < 0.0:
		var excess := target
		_scroll_f = 0.0
		target_i = 0
		if MAX_OVERSCROLL <= 0.0:
			_overscroll = 0.0
			_velocity = 0.0
		else:
			_overscroll = clampf(_overscroll - excess * OVERSCROLL_RESIST, 0.0, MAX_OVERSCROLL)
	elif target > max_s:
		var excess := target - max_s
		_scroll_f = max_s
		target_i = roundi(max_s)
		if MAX_OVERSCROLL <= 0.0:
			_overscroll = 0.0
			_velocity = 0.0
		else:
			_overscroll = clampf(_overscroll - excess * OVERSCROLL_RESIST, -MAX_OVERSCROLL, 0.0)
	else:
		_scroll_f = target
		target_i = roundi(_scroll_f)

	if scroll_vertical != target_i:
		scroll_vertical = target_i
	_apply_overscroll_offset(_overscroll)


func _settle_now(max_s: float) -> void:
	_velocity = 0.0
	_overscroll = 0.0
	_scroll_f = clampf(_scroll_f, 0.0, max_s)
	var target_i := roundi(_scroll_f)
	_scroll_f = float(target_i)
	if scroll_vertical != target_i:
		scroll_vertical = target_i
	_apply_overscroll_offset(0.0)
	_set_scrolling_meta(false)
	set_process(false)


func _reset_interaction_and_settle() -> void:
	var was_dragging := _dragging
	_pressed = false
	_dragging = false
	_pointer_kind = POINTER_NONE
	if was_dragging:
		_cancel_pressed_button()
	else:
		_pressed_btn = null
	_settle_now(_max_scroll())


func _mark_scroll_activity() -> void:
	_last_scroll_msec = Time.get_ticks_msec()
	set_meta(META_LAST_SCROLL_MSEC, _last_scroll_msec)


func _set_scrolling_meta(active: bool) -> void:
	set_meta(META_SCROLLING, active)


func _get_content_control() -> Control:
	for child: Node in get_children():
		if child is Control and (child as Control).visible:
			return child as Control
	return null


func _max_scroll() -> float:
	var content := _get_content_control()
	if content == null:
		return 0.0
	return maxf(0.0, content.size.y - size.y)


static func _calc_scroll_max(sc: ScrollContainer) -> float:
	for child: Node in sc.get_children():
		if child is Control and (child as Control).visible:
			return maxf(0.0, (child as Control).size.y - sc.size.y)
	return 0.0


func _apply_overscroll_offset(offset: float) -> void:
	var snapped := roundf(offset)
	if is_zero_approx(snapped) and not _overscroll_active:
		return
	if _overscroll_active and not is_zero_approx(snapped) and absf(snapped - _applied_overscroll_px) < 0.5:
		return
	var content := _get_content_control()
	_applied_overscroll_px = snapped
	_overscroll_active = not is_zero_approx(snapped)
	if content != null:
		content.position.y = -float(scroll_vertical) + snapped


func _pointer_targets_self(pos: Vector2) -> bool:
	if not get_global_rect().has_point(pos):
		return false
	# Let native scrollbar thumbs handle direct scrollbar drags without inversion.
	var vbar := get_v_scroll_bar()
	if vbar != null and vbar.visible and vbar.get_global_rect().has_point(pos):
		return false
	var hbar := get_h_scroll_bar()
	if hbar != null and hbar.visible and hbar.get_global_rect().has_point(pos):
		return false
	var vp := get_viewport()
	if vp == null:
		return true
	var hovered := vp.gui_get_hovered_control()
	if hovered == null:
		return true
	if hovered is Range:
		return false
	if hovered == self:
		return true
	if is_ancestor_of(hovered):
		# Yield to an inner scrollable ScrollContainer so nested lists never fight.
		var cur: Node = hovered
		while cur != null and cur != self:
			if cur is ScrollContainer and _calc_scroll_max(cur as ScrollContainer) > 0.5:
				return false
			cur = cur.get_parent()
		return true
	if hovered.is_ancestor_of(self):
		return true
	return hovered.mouse_filter != Control.MOUSE_FILTER_STOP


func _cancel_pressed_button() -> void:
	var btn := _pressed_btn
	_pressed_btn = null
	if btn == null or not is_instance_valid(btn):
		return
	if btn.has_focus():
		btn.release_focus()
	if not btn.disabled and not btn.toggle_mode:
		btn.disabled = true
		btn.disabled = false
	UiMotion.reset_press_state(btn)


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
