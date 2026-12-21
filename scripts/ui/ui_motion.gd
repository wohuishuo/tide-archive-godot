class_name UiMotion
extends RefCounted
## Tactile micro-animation & game-feel toolkit for Tide Archive (Godot 4.7.2).
## Zero freed-lambda errors (all callbacks resolve instance_from_id()).
## Instant, non-blocking no-op in headless mode so release_ui.gd never stalls.

const DEFAULT_PRESS_SCALE := 0.962
const DEFAULT_HOVER_SCALE := 1.018
const DEFAULT_CASCADE_STEP := 0.045
const DEFAULT_MODAL_IN_DUR := 0.28
const DEFAULT_MODAL_OUT_DUR := 0.18
const DEFAULT_STAMP_DUR := 0.34

const META_PRESS_ATTACHED := &"_ui_motion_press_attached"
const META_PRESS_TWEEN := &"_ui_motion_press_tw"
const META_FOIL_TWEEN := &"_ui_motion_foil_tw"
const META_MODAL_TWEEN := &"_ui_motion_modal_tw"
const META_STAMP_TWEEN := &"_ui_motion_stamp_tw"
const META_CASCADE_TWEEN := &"_ui_motion_cascade_tw"
const META_REST_SCALE := &"_ui_motion_rest_scale"
const META_REST_MODULATE := &"_ui_motion_rest_modulate"
const META_REST_POS := &"_ui_motion_rest_pos"
const META_REST_ROT := &"_ui_motion_rest_rot"
const META_MOTE_PRESET := &"_ui_motion_mote_preset"
const META_CASCADE_ITEMS := &"_ui_motion_cascade_items"
const META_CASCADE_ACTIVE := &"_ui_motion_cascade_active"
const META_FOIL_PREFIX := "_ui_motion_foil_tw_"

const MAX_CASCADE_ITEMS_HEAVY := 8
const MAX_CASCADE_ITEMS_CAP := 12
const MAX_AMBIENT_MOTES_DESKTOP := 28
const MAX_AMBIENT_MOTES_MOBILE := 18
const MOTE_PREPROCESS_SEC := 0.55
const SCROLL_COOLDOWN_MSEC := 140

const MOTES_NODE_NAME := &"_AmbientMotes"

static var _mote_tex_cache: Texture2D = null
static var _shader_uniform_cache: Dictionary = {}


static func clear_caches() -> void:
	_mote_tex_cache = null
	_shader_uniform_cache.clear()


static func is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


static func can_animate(node: Node, motion_enabled: bool = true) -> bool:
	return motion_enabled and not is_headless() and node != null and is_instance_valid(node) and node.is_inside_tree()


static func sync_center_pivot(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	if ctrl.size.x > 0.5 and ctrl.size.y > 0.5:
		ctrl.pivot_offset = ctrl.size * 0.5


static func kill_motion(ctrl: Node) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	_restore_interrupted_cascade(ctrl)
	for key: StringName in [META_PRESS_TWEEN, META_FOIL_TWEEN, META_MODAL_TWEEN, META_STAMP_TWEEN, META_CASCADE_TWEEN]:
		_kill_meta_tween(ctrl, key)
	var foil_keys: Array[StringName] = []
	for key: StringName in ctrl.get_meta_list():
		if String(key).begins_with(META_FOIL_PREFIX):
			foil_keys.append(key)
	for key: StringName in foil_keys:
		_kill_meta_tween(ctrl, key)


static func reset_press_state(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	_kill_meta_tween(ctrl, META_PRESS_TWEEN)
	var foil_keys: Array[StringName] = []
	for key: StringName in ctrl.get_meta_list():
		if String(key).begins_with(META_FOIL_PREFIX):
			foil_keys.append(key)
	for key: StringName in foil_keys:
		_kill_meta_tween(ctrl, key)
	if not ctrl.has_meta(META_CASCADE_ACTIVE):
		ctrl.scale = _get_rest_scale(ctrl)
		ctrl.modulate = _get_rest_modulate(ctrl)
	set_foil_param(ctrl, &"hover_amount", 0.0)
	set_foil_param(ctrl, &"press_amount", 0.0)


static func is_inside_scroll_container(ctrl: Node) -> bool:
	var cur := ctrl.get_parent() if ctrl != null else null
	var depth := 0
	while cur != null and depth < 12:
		if cur is ScrollContainer:
			return true
		cur = cur.get_parent()
		depth += 1
	return false


static func is_inside_active_scroll(ctrl: Node) -> bool:
	var cur := ctrl.get_parent() if ctrl != null else null
	var depth := 0
	var now_msec := Time.get_ticks_msec()
	while cur != null and depth < 12:
		if cur is ScrollContainer:
			if cur.get_meta(&"_smooth_scroll_active", false):
				return true
			if cur.has_meta(&"_smooth_scroll_last_msec"):
				var last_ms := int(cur.get_meta(&"_smooth_scroll_last_msec", -1000))
				if (now_msec - last_ms) < SCROLL_COOLDOWN_MSEC:
					return true
		cur = cur.get_parent()
		depth += 1
	return false


# ===== 1. SPRING-DAMPED BUTTON PRESS RECOIL + ANTIQUE FOIL RESPONSE =====

static func attach_press_juice(
	btn: BaseButton,
	press_scale: float = DEFAULT_PRESS_SCALE,
	hover_scale: float = DEFAULT_HOVER_SCALE,
	enable_haptic: bool = false,
	motion_enabled: bool = true
) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	if is_headless() or not motion_enabled:
		return
	if btn.has_meta(META_PRESS_ATTACHED):
		return
	btn.set_meta(META_PRESS_ATTACHED, true)
	_capture_rest_state(btn)
	sync_center_pivot(btn)

	var btn_id := btn.get_instance_id()
	btn.resized.connect(func() -> void:
		var c := _get_control(btn_id)
		if c != null and not c.has_meta(META_CASCADE_ACTIVE):
			sync_center_pivot(c)
	)
	btn.visibility_changed.connect(func() -> void:
		var b := _get_button(btn_id)
		if b != null and not b.is_visible_in_tree():
			reset_press_state(b)
	)
	btn.mouse_entered.connect(func() -> void:
		var b := _get_button(btn_id)
		if b == null or b.disabled:
			return
		var in_scroll := is_inside_scroll_container(b)
		if (OS.has_feature("mobile") and in_scroll) or is_inside_active_scroll(b) or b.has_meta(META_CASCADE_ACTIVE):
			return
		if in_scroll:
			# Avoid scaling rows inside ScrollContainer so clipped borders never shimmer or jitter.
			_animate_button_scale(b, 1.0, Color(1.025, 1.015, 0.99, 1.0), 0.14, Tween.TRANS_CUBIC, Tween.EASE_OUT)
			_animate_foil_param(b, &"hover_amount", 0.85, 0.16)
		else:
			_animate_button_scale(b, hover_scale, Color(1.04, 1.02, 0.98, 1.0), 0.14, Tween.TRANS_CUBIC, Tween.EASE_OUT)
			_animate_foil_param(b, &"hover_amount", 1.0, 0.16)
	)
	btn.mouse_exited.connect(func() -> void:
		var b := _get_button(btn_id)
		if b == null:
			return
		if is_inside_active_scroll(b):
			reset_press_state(b)
			return
		if b.has_meta(META_CASCADE_ACTIVE):
			set_foil_param(b, &"hover_amount", 0.0)
			set_foil_param(b, &"press_amount", 0.0)
			return
		_animate_button_scale(b, 1.0, Color.WHITE, 0.18, Tween.TRANS_CUBIC, Tween.EASE_OUT)
		_animate_foil_param(b, &"hover_amount", 0.0, 0.22)
		_animate_foil_param(b, &"press_amount", 0.0, 0.18)
	)
	btn.focus_entered.connect(func() -> void:
		var b := _get_button(btn_id)
		if b == null or b.disabled:
			return
		var in_scroll := is_inside_scroll_container(b)
		if is_inside_active_scroll(b) or b.has_meta(META_CASCADE_ACTIVE):
			return
		if in_scroll:
			_animate_button_scale(b, 1.0, Color(1.02, 1.012, 0.99, 1.0), 0.14, Tween.TRANS_CUBIC, Tween.EASE_OUT)
			_animate_foil_param(b, &"hover_amount", 0.7, 0.16)
		else:
			_animate_button_scale(b, hover_scale, Color(1.03, 1.02, 0.99, 1.0), 0.14, Tween.TRANS_CUBIC, Tween.EASE_OUT)
			_animate_foil_param(b, &"hover_amount", 0.85, 0.16)
	)
	btn.focus_exited.connect(func() -> void:
		var b := _get_button(btn_id)
		if b == null:
			return
		if is_inside_active_scroll(b):
			reset_press_state(b)
			return
		if b.has_meta(META_CASCADE_ACTIVE):
			set_foil_param(b, &"hover_amount", 0.0)
			return
		_animate_button_scale(b, 1.0, Color.WHITE, 0.18, Tween.TRANS_CUBIC, Tween.EASE_OUT)
		_animate_foil_param(b, &"hover_amount", 0.0, 0.20)
	)
	btn.button_down.connect(func() -> void:
		var b := _get_button(btn_id)
		if b == null or b.disabled or is_inside_active_scroll(b):
			return
		if b.has_meta(META_CASCADE_ACTIVE):
			b.remove_meta(META_CASCADE_ACTIVE)
		var in_scroll := is_inside_scroll_container(b)
		if enable_haptic and OS.has_feature("mobile") and not in_scroll:
			Input.vibrate_handheld(12)
		# Keep scrolled cards at scale=1.0 on touch-down so wide rows never shift horizontally before drag-cancel.
		var squash_mul := clampf(press_scale, 0.82, 0.99)
		var squash_vec := Vector2.ONE if in_scroll else Vector2(squash_mul, squash_mul * 0.99)
		_animate_button_scale_vec(b, squash_vec, Color(0.94, 0.91, 0.89, 1.0), 0.065, Tween.TRANS_QUAD, Tween.EASE_OUT)
		_animate_foil_param(b, &"press_amount", 1.0, 0.07)
	)
	btn.button_up.connect(func() -> void:
		var b := _get_button(btn_id)
		if b == null:
			return
		if is_inside_active_scroll(b):
			reset_press_state(b)
			return
		var in_scroll := is_inside_scroll_container(b)
		var can_hover := b.is_hovered() and not b.disabled and not (OS.has_feature("mobile") and in_scroll)
		var target := (1.0 if in_scroll else hover_scale) if can_hover else 1.0
		var tint := Color(1.025, 1.012, 0.985, 1.0) if can_hover else Color.WHITE
		_animate_button_scale(b, target, tint, 0.24, Tween.TRANS_BACK, Tween.EASE_OUT)
		_animate_foil_param(b, &"press_amount", 0.0, 0.22)
	)


static func _animate_button_scale(btn: BaseButton, mul: float, tint_mul: Color, dur: float, trans: Tween.TransitionType, ease_t: Tween.EaseType) -> void:
	_animate_button_scale_vec(btn, Vector2(mul, mul), tint_mul, dur, trans, ease_t)


static func _animate_button_scale_vec(btn: BaseButton, mul: Vector2, tint_mul: Color, dur: float, trans: Tween.TransitionType, ease_t: Tween.EaseType) -> void:
	if not can_animate(btn, true):
		return
	_kill_meta_tween(btn, META_PRESS_TWEEN)
	sync_center_pivot(btn)
	var rest_scale := _get_rest_scale(btn)
	var rest_mod := _get_rest_modulate(btn)
	var target_scale := rest_scale * mul
	var target_mod := Color(
		clampf(rest_mod.r * tint_mul.r, 0.0, 1.2),
		clampf(rest_mod.g * tint_mul.g, 0.0, 1.2),
		clampf(rest_mod.b * tint_mul.b, 0.0, 1.2),
		rest_mod.a
	)
	var tw := btn.create_tween().set_parallel(true)
	tw.set_trans(trans).set_ease(ease_t)
	tw.tween_property(btn, "scale", target_scale, maxf(dur, 0.03))
	tw.tween_property(btn, "modulate", target_mod, maxf(dur * 0.85, 0.03))
	btn.set_meta(META_PRESS_TWEEN, tw)


static func set_foil_param(ctrl: Control, param: StringName, value: float) -> void:
	var mat := _find_shader_material_with_uniform(ctrl, param)
	if mat != null:
		mat.set_shader_parameter(param, value)


static func _animate_foil_param(ctrl: Control, param: StringName, target: float, dur: float) -> void:
	if not can_animate(ctrl, true):
		return
	var mat := _find_shader_material_with_uniform(ctrl, param)
	if mat == null:
		return
	var meta_key := StringName("%s_%s" % [String(META_FOIL_TWEEN), String(param)])
	_kill_meta_tween(ctrl, meta_key)
	var start_val := 0.0
	var cur: Variant = mat.get_shader_parameter(param)
	if cur is float or cur is int:
		start_val = float(cur)
	if absf(start_val - target) < 0.004:
		return
	var mat_id := mat.get_instance_id()
	var tw := ctrl.create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		var m := _get_shader_material(mat_id)
		if m != null:
			m.set_shader_parameter(param, v)
	, start_val, target, maxf(dur, 0.04))
	ctrl.set_meta(meta_key, tw)


# ===== 2. STAGGERED CHOICE / LIST CASCADE ENTRANCE =====

static func cascade_children(
	container: Node,
	delay_step: float = DEFAULT_CASCADE_STEP,
	duration: float = 0.26,
	slide_px: float = 18.0,
	motion_enabled: bool = true,
	max_stagger_count: int = 12
) -> void:
	if container == null or not is_instance_valid(container):
		return
	_restore_interrupted_cascade(container)
	var items: Array[Control] = []
	for child: Node in container.get_children():
		if not (child is Control):
			continue
		var ctrl := child as Control
		if not ctrl.visible:
			continue
		if str(ctrl.name).begins_with("_"):
			continue
		_capture_rest_state(ctrl)
		items.append(ctrl)
	if items.is_empty():
		return

	if not can_animate(container, motion_enabled):
		for ctrl: Control in items:
			_restore_settled_visual(ctrl)
			sync_center_pivot(ctrl)
		return

	var is_layout_container := container is Container
	var in_scroll := is_inside_scroll_container(container) or (container is ScrollContainer)
	var cap := mini(maxi(max_stagger_count, 0), MAX_CASCADE_ITEMS_HEAVY if items.size() > 24 else MAX_CASCADE_ITEMS_CAP)
	var anim_items: Array[Control] = []
	var clip_rect := Rect2()
	var has_clip := false
	if in_scroll:
		var sc := _find_ancestor_scroll(container)
		if sc != null and sc.size.y > 4.0 and items[0].size.y > 1.0:
			clip_rect = sc.get_global_rect().grow(64.0)
			has_clip = true

	for ctrl: Control in items:
		if anim_items.size() >= cap:
			_restore_settled_visual(ctrl)
			sync_center_pivot(ctrl)
			continue
		if has_clip and not clip_rect.intersects(ctrl.get_global_rect()):
			_restore_settled_visual(ctrl)
			sync_center_pivot(ctrl)
			continue
		anim_items.append(ctrl)

	if anim_items.is_empty():
		return

	var safe_step := maxf(delay_step, 0.0)
	var safe_dur := maxf(duration, 0.08)
	var master := container.create_tween().set_parallel(true)
	var anim_ids: Array[int] = []
	container.set_meta(META_CASCADE_TWEEN, master)

	for i: int in anim_items.size():
		var ctrl := anim_items[i]
		_kill_meta_tween(ctrl, META_PRESS_TWEEN)
		var rest_scale := _get_rest_scale(ctrl)
		var rest_mod := _get_rest_modulate(ctrl)
		var delay := float(i) * safe_step

		sync_center_pivot(ctrl)
		ctrl.set_meta(META_CASCADE_ACTIVE, true)
		var ctrl_id := ctrl.get_instance_id()
		anim_ids.append(ctrl_id)
		ctrl.modulate = Color(rest_mod.r, rest_mod.g, rest_mod.b, 0.0)
		master.tween_property(ctrl, "modulate:a", rest_mod.a, safe_dur * 0.80) \
			.set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		# Avoid scale popping inside ScrollContainer so clipped borders stay crisp and jitter-free.
		if not in_scroll:
			ctrl.scale = rest_scale * Vector2(0.97, 0.945)
			master.tween_property(ctrl, "scale", rest_scale, safe_dur) \
				.set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			ctrl.scale = rest_scale

		if not is_layout_container and slide_px > 0.1 and not in_scroll:
			var rest_pos := _get_rest_pos(ctrl)
			ctrl.position = Vector2(rest_pos.x, rest_pos.y + slide_px)
			master.tween_property(ctrl, "position:y", rest_pos.y, safe_dur) \
				.set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		master.tween_callback(func() -> void:
			var c := _get_control(ctrl_id)
			if c != null:
				c.remove_meta(META_CASCADE_ACTIVE)
				sync_center_pivot(c)
				if not c.has_meta(META_PRESS_TWEEN):
					c.scale = _get_rest_scale(c)
					var rm := _get_rest_modulate(c)
					c.modulate = Color(rm.r, rm.g, rm.b, rm.a)
		).set_delay(delay + safe_dur + 0.01)

	container.set_meta(META_CASCADE_ITEMS, anim_ids)
	var container_id := container.get_instance_id()
	master.chain().tween_callback(func() -> void:
		if is_instance_id_valid(container_id):
			var cont_obj := instance_from_id(container_id)
			if cont_obj is Node and is_instance_valid(cont_obj):
				(cont_obj as Node).remove_meta(META_CASCADE_ITEMS)
	)


# ===== 3. SMOOTH MODAL INK-BLOOM OPEN / CLOSE =====

static func animate_modal_in(
	ctrl: Control,
	duration: float = DEFAULT_MODAL_IN_DUR,
	motion_enabled: bool = true,
	scrim: CanvasItem = null,
	on_done: Callable = Callable()
) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		if on_done.is_valid():
			on_done.call()
		return
	_kill_meta_tween(ctrl, META_MODAL_TWEEN)
	_capture_rest_state(ctrl)
	if scrim != null and is_instance_valid(scrim):
		_capture_rest_modulate_ci(scrim)
		scrim.visible = true
	ctrl.visible = true

	var rest_scale := _get_rest_scale(ctrl)
	var rest_mod := _get_rest_modulate(ctrl)
	var bloom_mat := _find_shader_material_with_uniform(ctrl, &"reveal_01")

	if not can_animate(ctrl, motion_enabled):
		ctrl.scale = rest_scale
		ctrl.modulate = rest_mod
		if scrim != null and is_instance_valid(scrim):
			scrim.modulate = _get_rest_modulate_ci(scrim)
		if bloom_mat != null:
			bloom_mat.set_shader_parameter(&"reveal_01", 1.0)
		if on_done.is_valid():
			on_done.call()
		return

	var has_size := ctrl.size.x > 0.5 and ctrl.size.y > 0.5
	if has_size:
		sync_center_pivot(ctrl)
	var ctrl_id := ctrl.get_instance_id()
	var scrim_id := scrim.get_instance_id() if (scrim != null and is_instance_valid(scrim)) else 0
	var bloom_mat_id := bloom_mat.get_instance_id() if bloom_mat != null else 0
	var safe_dur := maxf(duration, 0.08)

	ctrl.scale = (rest_scale * 0.945) if has_size else rest_scale
	ctrl.modulate = Color(rest_mod.r, rest_mod.g, rest_mod.b, 0.0)
	if bloom_mat != null:
		bloom_mat.set_shader_parameter(&"reveal_01", 0.0)
	if scrim != null and is_instance_valid(scrim):
		var srm := _get_rest_modulate_ci(scrim)
		scrim.modulate = Color(srm.r, srm.g, srm.b, 0.0)

	var tw := ctrl.create_tween().set_parallel(true)
	ctrl.set_meta(META_MODAL_TWEEN, tw)
	if has_size:
		tw.tween_property(ctrl, "scale", rest_scale, safe_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "modulate:a", rest_mod.a, safe_dur * 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if scrim != null and is_instance_valid(scrim):
		var srm2 := _get_rest_modulate_ci(scrim)
		tw.tween_property(scrim, "modulate:a", srm2.a, safe_dur * 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if bloom_mat_id != 0:
		tw.tween_method(func(v: float) -> void:
			var m := _get_shader_material(bloom_mat_id)
			if m != null:
				m.set_shader_parameter(&"reveal_01", v)
		, 0.0, 1.0, safe_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	tw.chain().tween_callback(func() -> void:
		var c := _get_control(ctrl_id)
		if c != null:
			sync_center_pivot(c)
			c.scale = _get_rest_scale(c)
			c.modulate = _get_rest_modulate(c)
			var m := _get_shader_material(bloom_mat_id)
			if m != null:
				m.set_shader_parameter(&"reveal_01", 1.0)
		if scrim_id != 0:
			var s := _get_canvas_item(scrim_id)
			if s != null:
				s.modulate = _get_rest_modulate_ci(s)
		if on_done.is_valid():
			on_done.call()
	)


static func animate_modal_out(
	ctrl: Control,
	duration: float = DEFAULT_MODAL_OUT_DUR,
	motion_enabled: bool = true,
	scrim: CanvasItem = null,
	hide_on_done: bool = true,
	on_done: Callable = Callable()
) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		if on_done.is_valid():
			on_done.call()
		return
	_kill_meta_tween(ctrl, META_MODAL_TWEEN)
	_capture_rest_state(ctrl)
	if scrim != null and is_instance_valid(scrim):
		_capture_rest_modulate_ci(scrim)

	var rest_scale := _get_rest_scale(ctrl)
	var rest_mod := _get_rest_modulate(ctrl)
	var bloom_mat := _find_shader_material_with_uniform(ctrl, &"reveal_01")

	if not can_animate(ctrl, motion_enabled) or not ctrl.visible:
		ctrl.scale = rest_scale
		ctrl.modulate = rest_mod
		if bloom_mat != null:
			bloom_mat.set_shader_parameter(&"reveal_01", 1.0)
		if scrim != null and is_instance_valid(scrim):
			scrim.modulate = _get_rest_modulate_ci(scrim)
			if hide_on_done:
				scrim.visible = false
		if hide_on_done:
			ctrl.visible = false
		if on_done.is_valid():
			on_done.call()
		return

	var has_size := ctrl.size.x > 0.5 and ctrl.size.y > 0.5
	if has_size:
		sync_center_pivot(ctrl)
	var ctrl_id := ctrl.get_instance_id()
	var scrim_id := scrim.get_instance_id() if (scrim != null and is_instance_valid(scrim)) else 0
	var bloom_mat_id := bloom_mat.get_instance_id() if bloom_mat != null else 0
	var safe_dur := maxf(duration, 0.06)

	var tw := ctrl.create_tween().set_parallel(true)
	ctrl.set_meta(META_MODAL_TWEEN, tw)
	if has_size:
		tw.tween_property(ctrl, "scale", rest_scale * 0.955, safe_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(ctrl, "modulate:a", 0.0, safe_dur * 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	if scrim != null and is_instance_valid(scrim):
		tw.tween_property(scrim, "modulate:a", 0.0, safe_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	if bloom_mat_id != 0:
		tw.tween_method(func(v: float) -> void:
			var m := _get_shader_material(bloom_mat_id)
			if m != null:
				m.set_shader_parameter(&"reveal_01", v)
		, 1.0, 0.0, safe_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	tw.chain().tween_callback(func() -> void:
		var c := _get_control(ctrl_id)
		if c != null:
			if hide_on_done:
				c.visible = false
			c.scale = _get_rest_scale(c)
			c.modulate = _get_rest_modulate(c)
			# Reset reveal_01 to 1.0 so future direct visible = true never stays clipped.
			var m := _get_shader_material(bloom_mat_id)
			if m != null:
				m.set_shader_parameter(&"reveal_01", 1.0)
		if scrim_id != 0:
			var s := _get_canvas_item(scrim_id)
			if s != null:
				if hide_on_done:
					s.visible = false
				s.modulate = _get_rest_modulate_ci(s)
		if on_done.is_valid():
			on_done.call()
	)


# ===== 4. WAX-STAMP / RUBBER-STAMP SLAM =====

static func slam_stamp(
	ctrl: Control,
	duration: float = DEFAULT_STAMP_DUR,
	target_rotation_deg: float = NAN,
	from_scale: float = 2.15,
	motion_enabled: bool = true,
	on_impact: Callable = Callable()
) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		if on_impact.is_valid():
			on_impact.call()
		return
	_kill_meta_tween(ctrl, META_STAMP_TWEEN)
	_capture_rest_state(ctrl)
	var final_rot := _get_rest_rot(ctrl) if is_nan(target_rotation_deg) else target_rotation_deg
	var rest_scale := _get_rest_scale(ctrl)
	var rest_mod := _get_rest_modulate(ctrl)
	ctrl.visible = true

	if not can_animate(ctrl, motion_enabled):
		ctrl.scale = rest_scale
		ctrl.rotation_degrees = final_rot
		ctrl.modulate = rest_mod
		if on_impact.is_valid():
			on_impact.call()
		return

	sync_center_pivot(ctrl)
	var safe_dur := maxf(duration, 0.12)
	var drop_dur := safe_dur * 0.40
	var settle_dur := safe_dur * 0.60
	var start_scale := maxf(from_scale, 1.25)

	ctrl.scale = rest_scale * start_scale
	ctrl.rotation_degrees = final_rot - 9.0
	ctrl.modulate = Color(rest_mod.r, rest_mod.g, rest_mod.b, 0.0)

	var ctrl_id := ctrl.get_instance_id()
	var tw := ctrl.create_tween()
	ctrl.set_meta(META_STAMP_TWEEN, tw)

	# Phase 1: heavy weighted drop straight onto paper.
	tw.set_parallel(true)
	tw.tween_property(ctrl, "scale", rest_scale * 0.90, drop_dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_property(ctrl, "rotation_degrees", final_rot + 2.2, drop_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ctrl, "modulate:a", rest_mod.a, drop_dur * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Impact callback on seal contact.
	tw.chain().tween_callback(func() -> void:
		if on_impact.is_valid():
			on_impact.call()
	)

	# Phase 2: elastic wax-seal rebound & micro-settle.
	tw.set_parallel(true)
	tw.tween_property(ctrl, "scale", rest_scale * 1.045, settle_dur * 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "rotation_degrees", final_rot - 0.8, settle_dur * 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(ctrl, "scale", rest_scale, settle_dur * 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "rotation_degrees", final_rot, settle_dur * 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		var c := _get_control(ctrl_id)
		if c != null:
			sync_center_pivot(c)
			c.scale = _get_rest_scale(c)
			c.rotation_degrees = final_rot
			c.modulate = _get_rest_modulate(c)
	)


# ===== 5. AMBIENT FLOATING DUST / EMBER EMITTER HELPER =====

static func attach_ambient_motes(
	parent: Control,
	preset: String = "dust",
	amount: int = 24,
	motion_enabled: bool = true
) -> Control:
	if parent == null or not is_instance_valid(parent):
		return null
	var existing := parent.get_node_or_null(NodePath(MOTES_NODE_NAME)) as Control
	if existing != null:
		if str(existing.get_meta(META_MOTE_PRESET, "")) == preset and (existing.get_child_count() > 0) == (motion_enabled and not is_headless()):
			return existing
		parent.remove_child(existing)
		existing.queue_free()

	var host := Control.new()
	host.name = String(MOTES_NODE_NAME)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.clip_contents = true
	host.set_meta(META_MOTE_PRESET, preset)
	parent.add_child(host)

	if is_headless() or not motion_enabled:
		host.visible = false
		return host

	var particles := CPUParticles2D.new()
	particles.name = "Motes"
	particles.texture = _get_soft_mote_texture()
	var max_amt := MAX_AMBIENT_MOTES_MOBILE if OS.has_feature("mobile") else MAX_AMBIENT_MOTES_DESKTOP
	particles.amount = clampi(amount, 4, max_amt)
	particles.local_coords = true
	particles.preprocess = MOTE_PREPROCESS_SEC
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.spread = 36.0
	particles.scale_amount_min = 0.22
	particles.scale_amount_max = 0.58

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.22, 0.72, 1.0])
	match preset:
		"ember":
			particles.lifetime = 4.2
			particles.direction = Vector2(0.18, -1.0)
			particles.gravity = Vector2(4.0, -14.0)
			particles.initial_velocity_min = 16.0
			particles.initial_velocity_max = 42.0
			particles.scale_amount_min = 0.18
			particles.scale_amount_max = 0.44
			grad.colors = PackedColorArray([
				Color(0.95, 0.64, 0.34, 0.0),
				Color(0.95, 0.64, 0.34, 0.58),
				Color(0.76, 0.20, 0.18, 0.36),
				Color(0.50, 0.10, 0.12, 0.0),
			])
		"ash":
			particles.lifetime = 6.5
			particles.direction = Vector2(0.25, 1.0)
			particles.gravity = Vector2(-5.0, 8.0)
			particles.initial_velocity_min = 10.0
			particles.initial_velocity_max = 26.0
			particles.scale_amount_min = 0.16
			particles.scale_amount_max = 0.38
			grad.colors = PackedColorArray([
				Color(0.80, 0.82, 0.86, 0.0),
				Color(0.80, 0.82, 0.86, 0.30),
				Color(0.56, 0.54, 0.62, 0.20),
				Color(0.40, 0.38, 0.46, 0.0),
			])
		"mythos":
			particles.lifetime = 5.6
			particles.direction = Vector2(-0.15, -1.0)
			particles.gravity = Vector2(6.0, -4.0)
			particles.initial_velocity_min = 8.0
			particles.initial_velocity_max = 22.0
			grad.colors = PackedColorArray([
				Color(0.49, 0.36, 0.65, 0.0),
				Color(0.54, 0.42, 0.72, 0.36),
				Color(0.30, 0.62, 0.56, 0.24),
				Color(0.20, 0.44, 0.42, 0.0),
			])
		_:
			# "dust": warm gas-lantern archival dust motes.
			particles.lifetime = 6.0
			particles.direction = Vector2(0.22, -1.0)
			particles.gravity = Vector2(3.0, -3.5)
			particles.initial_velocity_min = 8.0
			particles.initial_velocity_max = 22.0
			grad.colors = PackedColorArray([
				Color(0.91, 0.84, 0.67, 0.0),
				Color(0.91, 0.84, 0.67, 0.34),
				Color(0.78, 0.65, 0.40, 0.22),
				Color(0.78, 0.65, 0.40, 0.0),
			])

	particles.color_ramp = grad
	particles.emitting = true
	host.add_child(particles)

	_sync_mote_bounds(host, particles)
	var host_id := host.get_instance_id()
	var part_id := particles.get_instance_id()
	host.resized.connect(func() -> void:
		var h := _get_control(host_id)
		if h != null and is_instance_id_valid(part_id):
			var p_obj := instance_from_id(part_id)
			if p_obj is CPUParticles2D and is_instance_valid(p_obj):
				_sync_mote_bounds(h, p_obj as CPUParticles2D)
	)
	host.visibility_changed.connect(func() -> void:
		var h := _get_control(host_id)
		if h != null and is_instance_id_valid(part_id):
			var p_obj := instance_from_id(part_id)
			if p_obj is CPUParticles2D and is_instance_valid(p_obj):
				var p := p_obj as CPUParticles2D
				var vis := h.is_visible_in_tree()
				p.emitting = vis
				p.set_process(vis)
	)
	var start_vis := host.is_visible_in_tree()
	particles.emitting = start_vis
	particles.set_process(start_vis)
	return host


static func _sync_mote_bounds(host: Control, particles: CPUParticles2D) -> void:
	var sz := host.size
	if sz.x < 4.0 or sz.y < 4.0:
		sz = Vector2(720.0, 1280.0)
	particles.position = sz * 0.5
	particles.emission_rect_extents = sz * 0.5


static func _get_soft_mote_texture() -> Texture2D:
	if _mote_tex_cache != null:
		return _mote_tex_cache
	const DIM := 32
	var img := Image.create(DIM, DIM, false, Image.FORMAT_RGBA8)
	var center := Vector2(DIM - 1, DIM - 1) * 0.5
	var max_r := float(DIM) * 0.5
	for y: int in DIM:
		for x: int in DIM:
			var d := Vector2(x, y).distance_to(center) / max_r
			var core := pow(maxf(0.0, 1.0 - d), 2.4)
			var halo := pow(maxf(0.0, 1.0 - d), 5.0) * 0.45
			var a := clampf(core * 0.72 + halo, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.98, 0.92, a))
	_mote_tex_cache = ImageTexture.create_from_image(img)
	return _mote_tex_cache


# ===== INTERNAL HELPERS =====

static func _capture_rest_state(ctrl: Control) -> void:
	if not ctrl.has_meta(META_REST_SCALE):
		ctrl.set_meta(META_REST_SCALE, ctrl.scale)
	if not ctrl.has_meta(META_REST_MODULATE):
		var m := ctrl.modulate
		if m.a < 0.05:
			m.a = 1.0
		ctrl.set_meta(META_REST_MODULATE, m)
	if not ctrl.has_meta(META_REST_POS):
		ctrl.set_meta(META_REST_POS, ctrl.position)
	if not ctrl.has_meta(META_REST_ROT):
		ctrl.set_meta(META_REST_ROT, ctrl.rotation_degrees)


static func _restore_interrupted_cascade(container: Node) -> void:
	_kill_meta_tween(container, META_CASCADE_TWEEN)
	if not container.has_meta(META_CASCADE_ITEMS):
		return
	var raw_ids: Variant = container.get_meta(META_CASCADE_ITEMS)
	container.remove_meta(META_CASCADE_ITEMS)
	if not (raw_ids is Array):
		return
	var is_layout := container is Container
	for raw_id: Variant in (raw_ids as Array):
		if not (raw_id is int):
			continue
		var c := _get_control(int(raw_id))
		if c == null:
			continue
		c.remove_meta(META_CASCADE_ACTIVE)
		sync_center_pivot(c)
		c.scale = _get_rest_scale(c)
		c.modulate = _get_rest_modulate(c)
		if not is_layout and c.has_meta(META_REST_POS):
			c.position = _get_rest_pos(c)


static func _find_ancestor_scroll(node: Node) -> ScrollContainer:
	var cur := node
	var depth := 0
	while cur != null and depth < 12:
		if cur is ScrollContainer:
			return cur as ScrollContainer
		cur = cur.get_parent()
		depth += 1
	return null


static func _capture_rest_modulate_ci(ci: CanvasItem) -> void:
	if not ci.has_meta(META_REST_MODULATE):
		ci.set_meta(META_REST_MODULATE, ci.modulate)


static func _get_rest_scale(ctrl: Control) -> Vector2:
	var v: Variant = ctrl.get_meta(META_REST_SCALE, Vector2.ONE)
	return (v as Vector2) if (v is Vector2) else Vector2.ONE


static func _get_rest_modulate(ctrl: Control) -> Color:
	var v: Variant = ctrl.get_meta(META_REST_MODULATE, Color.WHITE)
	return (v as Color) if (v is Color) else Color.WHITE


static func _get_rest_modulate_ci(ci: CanvasItem) -> Color:
	var v: Variant = ci.get_meta(META_REST_MODULATE, Color.WHITE)
	return (v as Color) if (v is Color) else Color.WHITE


static func _get_rest_pos(ctrl: Control) -> Vector2:
	var v: Variant = ctrl.get_meta(META_REST_POS, ctrl.position)
	return (v as Vector2) if (v is Vector2) else ctrl.position


static func _get_rest_rot(ctrl: Control) -> float:
	var v: Variant = ctrl.get_meta(META_REST_ROT, ctrl.rotation_degrees)
	return float(v) if (v is float or v is int) else ctrl.rotation_degrees


static func _restore_settled_visual(ctrl: Control) -> void:
	ctrl.scale = _get_rest_scale(ctrl)
	ctrl.modulate = _get_rest_modulate(ctrl)


static func _kill_meta_tween(node: Node, key: StringName) -> void:
	if not node.has_meta(key):
		return
	var old: Variant = node.get_meta(key)
	if old is Tween:
		var tw := old as Tween
		if tw.is_valid():
			tw.kill()
	node.remove_meta(key)


static func _get_control(instance_id: int) -> Control:
	if instance_id == 0 or not is_instance_id_valid(instance_id):
		return null
	var obj: Object = instance_from_id(instance_id)
	if obj != null and is_instance_valid(obj) and obj is Control:
		return obj as Control
	return null


static func _get_button(instance_id: int) -> BaseButton:
	if instance_id == 0 or not is_instance_id_valid(instance_id):
		return null
	var obj: Object = instance_from_id(instance_id)
	if obj != null and is_instance_valid(obj) and obj is BaseButton:
		return obj as BaseButton
	return null


static func _get_canvas_item(instance_id: int) -> CanvasItem:
	if instance_id == 0 or not is_instance_id_valid(instance_id):
		return null
	var obj: Object = instance_from_id(instance_id)
	if obj != null and is_instance_valid(obj) and obj is CanvasItem:
		return obj as CanvasItem
	return null


static func _get_shader_material(instance_id: int) -> ShaderMaterial:
	if instance_id == 0 or not is_instance_id_valid(instance_id):
		return null
	var obj: Object = instance_from_id(instance_id)
	if obj != null and is_instance_valid(obj) and obj is ShaderMaterial:
		return obj as ShaderMaterial
	return null


static func _find_shader_material_with_uniform(ctrl: Control, uniform_name: StringName) -> ShaderMaterial:
	if ctrl == null or not is_instance_valid(ctrl):
		return null
	if ctrl.material is ShaderMaterial:
		var m := ctrl.material as ShaderMaterial
		if _shader_has_uniform(m.shader, uniform_name):
			return m
	for child_name: String in ["_FoilOverlay", "_ModalBloom", "_BloomOverlay", "_PlateBg", "_GothicPlate"]:
		var child := ctrl.get_node_or_null(child_name)
		if child is CanvasItem and (child as CanvasItem).material is ShaderMaterial:
			var cm := (child as CanvasItem).material as ShaderMaterial
			if _shader_has_uniform(cm.shader, uniform_name):
				return cm
	return null


static func _shader_has_uniform(shader: Shader, uniform_name: StringName) -> bool:
	if shader == null or not is_instance_valid(shader):
		return false
	var sid := shader.get_instance_id()
	var cached: Variant = _shader_uniform_cache.get(sid)
	if not (cached is Dictionary):
		if _shader_uniform_cache.size() >= 64:
			_shader_uniform_cache.clear()
		var map: Dictionary = {}
		for info: Dictionary in shader.get_shader_uniform_list():
			var uname := str(info.get("name", ""))
			if not uname.is_empty():
				map[StringName(uname)] = true
		_shader_uniform_cache[sid] = map
		cached = map
	return (cached as Dictionary).has(uniform_name)
