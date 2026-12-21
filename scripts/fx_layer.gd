class_name FxLayer
extends CanvasLayer
## Dual-layer visual effects manager (GL Compatibility safe, strict <=60 total particle cap):
## - Stage VFX layer (_stage_vfx_root): mounted strictly BELOW UiSceneView._ui_column (or fallback
##   CanvasLayer 10) hosting weather, spell_cast_fx, combat_vfx (gun/slash/monster_claw/heal/spell),
##   burst particles, and floating damage numbers so VFX NEVER stamp over combat buttons or text!
## - Post/Screen Overlay layer (CanvasLayer 20): Pass-4 Filmic post-process, progressive edge-only
##   san_madness.gdshader (center 75%+ strictly clear), low-HP vignette, flash, toasts & title card.

const SAN_MADNESS_SHADER := preload("res://art/san_madness.gdshader")
const SPELL_SHADER := preload("res://art/spell_cast_fx.gdshader")
const COMBAT_VFX_SHADER := preload("res://art/combat_vfx.gdshader")
const FILMIC_SHADER := preload("res://art/filmic_post.gdshader")

const MAX_TOTAL_PARTICLES := 60
const MAX_NOTIF_QUEUE := 6
const MAX_DAMAGE_LABELS := 6
const DEFAULT_STAGE_CENTER_NORM := Vector2(0.5, 0.30)

const TOAST_PRIORITY := {
	"warn": 5,
	"clue": 4,
	"item": 3,
	"trust": 2,
	"good": 2,
	"info": 1,
}

const TOAST_STYLES := {
	"clue": {"color": Color("#d8b978"), "tag": "线索"},
	"trust": {"color": Color("#7cc4c8"), "tag": "关系"},
	"item": {"color": Color("#cfa463"), "tag": "物品"},
	"warn": {"color": Color("#ffa992"), "tag": "警示"},
	"good": {"color": Color("#a2d9bd"), "tag": "达成"},
	"info": {"color": Color("#a6bbc0"), "tag": "档案"},
}

const SPELL_PRESETS := {
	"elder_sign": {"color": Color(0.92, 0.78, 0.38, 1.0), "sides": 5.0},
	"banish": {"color": Color(0.90, 0.26, 0.28, 1.0), "sides": 5.0},
	"arcane_purge": {"color": Color(0.94, 0.80, 0.44, 1.0), "sides": 5.0},
	"mind_shield": {"color": Color(0.32, 0.80, 0.84, 1.0), "sides": 6.0},
	"flesh_ward": {"color": Color(0.42, 0.76, 0.68, 1.0), "sides": 6.0},
	"staunch_rite": {"color": Color(0.46, 0.84, 0.62, 1.0), "sides": 6.0},
	"ward": {"color": Color(0.36, 0.78, 0.86, 1.0), "sides": 6.0},
	"reveal_illusion": {"color": Color(0.74, 0.56, 0.96, 1.0), "sides": 6.0},
	"astral_sense": {"color": Color(0.68, 0.64, 0.96, 1.0), "sides": 6.0},
	"true_sight": {"color": Color(0.76, 0.62, 0.96, 1.0), "sides": 6.0},
	"shrivelling": {"color": Color(0.78, 0.22, 0.34, 1.0), "sides": 8.0},
	"radiant_bolt": {"color": Color(0.98, 0.84, 0.48, 1.0), "sides": 8.0},
	"fire_grip": {"color": Color(0.96, 0.46, 0.22, 1.0), "sides": 8.0},
	"soul_shock": {"color": Color(0.64, 0.36, 0.92, 1.0), "sides": 8.0},
	"wither": {"color": Color(0.52, 0.86, 0.44, 1.0), "sides": 8.0},
}

const COMBAT_VFX_PRESETS := {
	"gun": {"kind_int": 0, "primary": Color(1.0, 0.86, 0.46, 1.0), "secondary": Color(0.96, 0.48, 0.16, 1.0), "dur": 0.36, "shake": 7.0, "particles": 12},
	"shotgun": {"kind_int": 0, "primary": Color(1.0, 0.90, 0.56, 1.0), "secondary": Color(0.96, 0.34, 0.12, 1.0), "dur": 0.44, "shake": 11.5, "particles": 16},
	"firearm": {"kind_int": 0, "primary": Color(1.0, 0.86, 0.46, 1.0), "secondary": Color(0.96, 0.48, 0.16, 1.0), "dur": 0.36, "shake": 7.0, "particles": 12},
	"slash": {"kind_int": 1, "primary": Color(0.96, 0.96, 1.0, 1.0), "secondary": Color(0.86, 0.18, 0.24, 1.0), "dur": 0.34, "shake": 6.0, "particles": 10},
	"blade": {"kind_int": 1, "primary": Color(0.96, 0.96, 1.0, 1.0), "secondary": Color(0.86, 0.18, 0.24, 1.0), "dur": 0.34, "shake": 6.0, "particles": 10},
	"monster_claw": {"kind_int": 2, "primary": Color(1.0, 0.56, 0.44, 1.0), "secondary": Color(0.86, 0.10, 0.16, 1.0), "dur": 0.44, "shake": 10.0, "particles": 14},
	"claw": {"kind_int": 2, "primary": Color(1.0, 0.56, 0.44, 1.0), "secondary": Color(0.86, 0.10, 0.16, 1.0), "dur": 0.44, "shake": 10.0, "particles": 14},
	"heal": {"kind_int": 3, "primary": Color(0.42, 0.88, 0.64, 1.0), "secondary": Color(0.92, 0.84, 0.48, 1.0), "dur": 0.68, "shake": 0.0, "particles": 10},
	"spell": {"kind_int": 4, "primary": Color(0.96, 0.80, 0.42, 1.0), "secondary": Color(0.62, 0.38, 0.92, 1.0), "dur": 0.62, "shake": 5.5, "particles": 14},
	"eldritch": {"kind_int": 4, "primary": Color(0.96, 0.80, 0.42, 1.0), "secondary": Color(0.62, 0.38, 0.92, 1.0), "dur": 0.62, "shake": 5.5, "particles": 14},
	"crit": {"kind_int": 5, "primary": Color(1.0, 0.88, 0.42, 1.0), "secondary": Color(0.96, 0.56, 0.16, 1.0), "dur": 0.54, "shake": 9.5, "particles": 16},
	"fumble": {"kind_int": 6, "primary": Color(0.96, 0.24, 0.28, 1.0), "secondary": Color(0.45, 0.04, 0.08, 1.0), "dur": 0.58, "shake": 11.0, "particles": 12},
	"blunt": {"kind_int": 5, "primary": Color(0.92, 0.84, 0.72, 1.0), "secondary": Color(0.68, 0.42, 0.24, 1.0), "dur": 0.34, "shake": 8.5, "particles": 12},
	"explosive": {"kind_int": 5, "primary": Color(1.0, 0.76, 0.28, 1.0), "secondary": Color(0.92, 0.24, 0.10, 1.0), "dur": 0.58, "shake": 13.0, "particles": 18},
	"sacred": {"kind_int": 3, "primary": Color(0.98, 0.88, 0.54, 1.0), "secondary": Color(0.86, 0.94, 1.0, 1.0), "dur": 0.72, "shake": 3.0, "particles": 14},
	"light": {"kind_int": 3, "primary": Color(1.0, 0.90, 0.58, 1.0), "secondary": Color(0.95, 0.68, 0.28, 1.0), "dur": 0.55, "shake": 0.0, "particles": 10},
	"tool_scan": {"kind_int": 4, "primary": Color(0.48, 0.88, 0.96, 1.0), "secondary": Color(0.28, 0.56, 0.84, 1.0), "dur": 0.52, "shake": 0.0, "particles": 10},
	"tool_radio": {"kind_int": 4, "primary": Color(0.56, 0.94, 0.72, 1.0), "secondary": Color(0.28, 0.68, 0.52, 1.0), "dur": 0.54, "shake": 0.0, "particles": 8},
	"tool_lock": {"kind_int": 1, "primary": Color(0.88, 0.82, 0.64, 1.0), "secondary": Color(0.56, 0.50, 0.36, 1.0), "dur": 0.38, "shake": 2.0, "particles": 8},
	"armor_block": {"kind_int": 4, "primary": Color(0.84, 0.90, 0.98, 1.0), "secondary": Color(0.46, 0.58, 0.74, 1.0), "dur": 0.42, "shake": 4.0, "particles": 12},
	"bribe": {"kind_int": 3, "primary": Color(0.98, 0.84, 0.38, 1.0), "secondary": Color(0.82, 0.58, 0.20, 1.0), "dur": 0.56, "shake": 0.0, "particles": 12},
}

var _target: Control
var _target_base_pos: Vector2 = Vector2.ZERO
var _shaking: bool = false
var _motion: bool = true
var _fx_tier: String = "high"
var _setup_done: bool = false
var _audio_source: Object

# Fallback CanvasLayer strictly below Post/Overlay (layer 10 < layer 20).
var _stage_canvas: CanvasLayer
var _stage_vfx_root: Control
var _stage_vfx_host: Node
var _stage_vfx_in_scene: bool = false

# Stage VFX nodes (hosted inside _stage_vfx_root, strictly BELOW UI panels & buttons)
var _weather: CPUParticles2D
var _weather_kind: String = "none"
var _weather_paused: bool = false
var _soft_tex: Texture2D
var _rain_tex: Texture2D

var _spell_rect: ColorRect
var _spell_mat: ShaderMaterial
var _spell_tween: Tween
var _spell_particles: CPUParticles2D
var _spell_particle_timer: Tween

var _combat_vfx_rect: ColorRect
var _combat_vfx_mat: ShaderMaterial
var _combat_vfx_tween: Tween
var _combat_particles: CPUParticles2D
var _combat_particle_timer: Tween
var _damage_layer: Control
var _lantern_glow_rect: TextureRect
var _lantern_glow_strength: float = 0.0
var _lantern_glow_tween: Tween
var _item_banner_panel: PanelContainer
var _item_banner_icon: TextureRect
var _item_banner_title: Label
var _item_banner_sub: Label
var _item_banner_tween: Tween

# Post/Screen Overlay layer (CanvasLayer 20)
var _overlay_root: Control

var _filmic_rect: ColorRect
var _filmic_mat: ShaderMaterial
var _filmic_enabled: bool = false
var _filmic_strength: float = 0.0
var _impact_pulse: float = 0.0
var _impact_tween: Tween

var _sanity_rect: ColorRect
var _sanity_material: ShaderMaterial
var _sanity_ratio: float = 1.0
var _sanity_intensity: float = 0.0

var _low_hp_rect: TextureRect
var _low_hp_ratio: float = 1.0
var _low_hp_tween: Tween

var _flash_rect: ColorRect
var _flash_tween: Tween
var _shake_tween: Tween

var _toast_anchor: Control
var _toast_panel: PanelContainer
var _toast_tag: Label
var _toast_label: Label
var _toast_tween: Tween

var _title_overlay: Control
var _title_scrim: ColorRect
var _title_top_bar: ColorRect
var _title_bottom_bar: ColorRect
var _title_center: VBoxContainer
var _title_label: Label
var _subtitle_label: Label
var _title_tween: Tween

var _audio_poll_accum: float = 0.0
var _hit_stop_token: int = 0

var _notif_queue: Array[Dictionary] = []
var _notif_active: bool = false
var _notif_active_entry: Dictionary = {}
var _notif_active_key: String = ""
var _notif_active_item_name: String = ""
var _notif_active_type: String = ""
var _notif_gen: int = 0
var _title_card_active: bool = false
var _title_active_key: String = ""
var _title_gen: int = 0
var _modal_open: bool = false
var _intertitle_poll_tween: Tween
var _active_damage_labels: Array[Label] = []

var _cached_serif_font: Font
var _toast_styles: Dictionary = {}
var _item_banner_styles: Dictionary = {}
var _icon_cache: Dictionary = {}
var _lantern_glow_tex: GradientTexture2D
var _vignette_tex: GradientTexture2D


func _init() -> void:
	layer = 20


func _ready() -> void:
	_connect_viewport()
	set_process(false)
	if _setup_done:
		_ensure_stage_vfx_host()
		_apply_weather()
		_update_sanity_visual()
		_update_filmic_visual()
		_update_low_hp()


func _exit_tree() -> void:
	_hit_stop_token += 1
	_notif_gen += 1
	_title_gen += 1
	Engine.time_scale = 1.0
	_notif_queue.clear()
	_active_damage_labels.clear()
	_toast_styles.clear()
	_item_banner_styles.clear()
	_icon_cache.clear()
	_cached_serif_font = null
	_lantern_glow_tex = null
	_vignette_tex = null
	_kill_tween(_shake_tween)
	_kill_tween(_flash_tween)
	_kill_tween(_low_hp_tween)
	_kill_tween(_toast_tween)
	_kill_tween(_title_tween)
	_kill_tween(_spell_tween)
	_kill_tween(_spell_particle_timer)
	_kill_tween(_combat_vfx_tween)
	_kill_tween(_combat_particle_timer)
	_kill_tween(_lantern_glow_tween)
	_kill_tween(_item_banner_tween)
	_kill_tween(_impact_tween)
	_kill_tween(_intertitle_poll_tween)
	set_process(false)


func setup(target: Control, motion: bool, fx_tier: String = "high") -> void:
	_clear_overlays()
	_target = target
	_target_base_pos = target.position if is_instance_valid(target) else Vector2.ZERO
	_shaking = false
	_motion = motion
	_fx_tier = fx_tier if fx_tier in ["high", "medium", "low"] else "high"
	_ensure_particle_textures()

	# Stage VFX fallback CanvasLayer (strictly below Post/Overlay layer 20)
	_stage_canvas = CanvasLayer.new()
	_stage_canvas.name = "FxStageLayer"
	_stage_canvas.layer = 10
	add_child(_stage_canvas)

	_build_stage_vfx_nodes(_stage_canvas)
	_stage_vfx_host = _stage_canvas
	_stage_vfx_in_scene = false

	# Post/Screen Overlay layer (CanvasLayer 20)
	_overlay_root = Control.new()
	_overlay_root.name = "FxOverlayRoot"
	_overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_root)

	# Pass-4 Filmic post-process (subtle cinematic grading; strictly below edge-only SAN, LowHp, Flash, Toasts & TitleCard)
	_filmic_mat = ShaderMaterial.new()
	_filmic_mat.shader = FILMIC_SHADER
	_filmic_mat.set_shader_parameter("strength", _filmic_strength)
	_filmic_mat.set_shader_parameter("quality_level", 2.0)
	_filmic_mat.set_shader_parameter("impact_pulse", 0.0)
	_filmic_mat.set_shader_parameter("music_bass", 0.0)
	_filmic_mat.set_shader_parameter("music_pulse", 0.0)
	_filmic_rect = ColorRect.new()
	_filmic_rect.name = "FilmicPost"
	_filmic_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_filmic_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filmic_rect.material = _filmic_mat
	_filmic_rect.visible = false
	_overlay_root.add_child(_filmic_rect)

	# Edge-only Sanity Madness vignette lives strictly on _stage_vfx_root (BELOW dialogue text & UI!).
	_sanity_material = ShaderMaterial.new()
	_sanity_material.shader = SAN_MADNESS_SHADER
	_sanity_material.set_shader_parameter("sanity_ratio", _sanity_ratio)
	_sanity_material.set_shader_parameter("quality_level", 2.0)
	_sanity_rect = ColorRect.new()
	_sanity_rect.name = "SanityMadness"
	_sanity_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sanity_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sanity_rect.material = _sanity_material
	_sanity_rect.visible = false
	if is_instance_valid(_stage_vfx_root):
		_stage_vfx_root.add_child(_sanity_rect)
	else:
		_overlay_root.add_child(_sanity_rect)

	_low_hp_rect = TextureRect.new()
	_low_hp_rect.name = "LowHpVignette"
	_low_hp_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_low_hp_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_low_hp_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_hp_rect.texture = _build_vignette_texture()
	_low_hp_rect.visible = false
	_overlay_root.add_child(_low_hp_rect)

	_flash_rect = ColorRect.new()
	_flash_rect.name = "ScreenFlash"
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color.WHITE
	_flash_rect.visible = false
	_overlay_root.add_child(_flash_rect)

	_build_toast_ui()
	_build_item_banner_ui()
	_build_title_card_ui()

	_setup_done = true
	_connect_viewport()
	_ensure_stage_vfx_host()
	_apply_weather()
	_update_sanity_visual()
	_update_filmic_visual()
	_update_low_hp()


func _build_stage_vfx_nodes(parent: Node) -> void:
	_stage_vfx_root = Control.new()
	_stage_vfx_root.name = "StageVfxRoot"
	_stage_vfx_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_vfx_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_vfx_root.clip_contents = true
	parent.add_child(_stage_vfx_root)

	_weather = CPUParticles2D.new()
	_weather.name = "WeatherParticles"
	_weather.emitting = false
	_weather.visible = false
	_stage_vfx_root.add_child(_weather)

	_spell_mat = ShaderMaterial.new()
	_spell_mat.shader = SPELL_SHADER
	_spell_mat.set_shader_parameter("progress", 0.0)
	_spell_mat.set_shader_parameter("spell_color", Color(0.90, 0.75, 0.38, 1.0))
	_spell_mat.set_shader_parameter("center_uv", DEFAULT_STAGE_CENTER_NORM)
	_spell_mat.set_shader_parameter("sigil_sides", 5.0)
	_spell_mat.set_shader_parameter("quality_level", 2.0)
	_spell_rect = ColorRect.new()
	_spell_rect.name = "SpellCastFx"
	_spell_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spell_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spell_rect.color = Color.WHITE
	_spell_rect.material = _spell_mat
	_spell_rect.visible = false
	_stage_vfx_root.add_child(_spell_rect)

	_spell_particles = CPUParticles2D.new()
	_spell_particles.name = "SpellBurstParticles"
	_spell_particles.texture = _soft_tex
	_spell_particles.one_shot = true
	_spell_particles.explosiveness = 0.88
	_spell_particles.emitting = false
	_spell_particles.visible = false
	_spell_particles.amount = 18
	_spell_particles.lifetime = 0.85
	_spell_particles.spread = 180.0
	_spell_particles.gravity = Vector2(0.0, -30.0)
	_spell_particles.initial_velocity_min = 95.0
	_spell_particles.initial_velocity_max = 260.0
	_spell_particles.scale_amount_min = 0.25
	_spell_particles.scale_amount_max = 0.65
	_stage_vfx_root.add_child(_spell_particles)

	_combat_vfx_mat = ShaderMaterial.new()
	_combat_vfx_mat.shader = COMBAT_VFX_SHADER
	_combat_vfx_mat.set_shader_parameter("progress", 0.0)
	_combat_vfx_mat.set_shader_parameter("vfx_kind", 0)
	_combat_vfx_mat.set_shader_parameter("center_uv", DEFAULT_STAGE_CENTER_NORM)
	_combat_vfx_mat.set_shader_parameter("aspect", 0.5625)
	_combat_vfx_rect = ColorRect.new()
	_combat_vfx_rect.name = "CombatVfx"
	_combat_vfx_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_combat_vfx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combat_vfx_rect.color = Color.WHITE
	_combat_vfx_rect.material = _combat_vfx_mat
	_combat_vfx_rect.visible = false
	_stage_vfx_root.add_child(_combat_vfx_rect)

	_combat_particles = CPUParticles2D.new()
	_combat_particles.name = "CombatBurstParticles"
	_combat_particles.texture = _soft_tex
	_combat_particles.one_shot = true
	_combat_particles.explosiveness = 0.90
	_combat_particles.emitting = false
	_combat_particles.visible = false
	_combat_particles.amount = 14
	_combat_particles.lifetime = 0.52
	_combat_particles.spread = 180.0
	_combat_particles.gravity = Vector2(0.0, 120.0)
	_combat_particles.initial_velocity_min = 110.0
	_combat_particles.initial_velocity_max = 280.0
	_combat_particles.scale_amount_min = 0.18
	_combat_particles.scale_amount_max = 0.52
	_stage_vfx_root.add_child(_combat_particles)

	_damage_layer = Control.new()
	_damage_layer.name = "DamageNumbers"
	_damage_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_damage_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_vfx_root.add_child(_damage_layer)

	_lantern_glow_rect = TextureRect.new()
	_lantern_glow_rect.name = "LanternKeyGlow"
	_lantern_glow_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lantern_glow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lantern_glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern_glow_rect.texture = _build_lantern_glow_texture()
	_lantern_glow_rect.visible = false
	_stage_vfx_root.add_child(_lantern_glow_rect)
	_stage_vfx_root.move_child(_lantern_glow_rect, 0)

	_update_lantern_glow()


func _find_scene_stage_mount() -> Dictionary:
	# Locate active UiSceneView._stage_root & ._ui_column so Stage VFX stays strictly BELOW UI panels!
	var main_node := get_parent()
	if not is_instance_valid(main_node):
		return {}
	var sv_var: Variant = main_node.get("_scene_view")
	if not (sv_var is Object) or not is_instance_valid(sv_var as Object):
		return {}
	var sv := sv_var as Control
	var sr_var: Variant = sv.get("_stage_root")
	var uc_var: Variant = sv.get("_ui_column")
	if sr_var is Control and is_instance_valid(sr_var as Control):
		var sr := sr_var as Control
		var insert_idx := -1
		if uc_var is Control and is_instance_valid(uc_var as Control) and (uc_var as Control).get_parent() == sr:
			insert_idx = (uc_var as Control).get_index()
		return {"root": sr, "insert_idx": insert_idx}
	return {}


func _ensure_stage_vfx_host() -> void:
	if not _setup_done:
		return
	var mount := _find_scene_stage_mount()
	var desired_host: Node = mount.get("root", _stage_canvas) if not mount.is_empty() else _stage_canvas
	var insert_idx: int = int(mount.get("insert_idx", -1)) if not mount.is_empty() else -1
	var want_in_scene := not mount.is_empty()

	if not is_instance_valid(_stage_vfx_root):
		if is_instance_valid(desired_host):
			_build_stage_vfx_nodes(desired_host)
			_stage_vfx_host = desired_host
			_stage_vfx_in_scene = want_in_scene
			if want_in_scene and insert_idx >= 0 and is_instance_valid(_stage_vfx_root):
				desired_host.move_child(_stage_vfx_root, mini(insert_idx, desired_host.get_child_count() - 1))
			_apply_weather()
		return

	if is_instance_valid(desired_host) and _stage_vfx_root.get_parent() != desired_host:
		if _stage_vfx_root.get_parent() != null:
			_stage_vfx_root.get_parent().remove_child(_stage_vfx_root)
		desired_host.add_child(_stage_vfx_root)
		_stage_vfx_host = desired_host
		_stage_vfx_in_scene = want_in_scene
		_apply_weather()

	if want_in_scene and insert_idx >= 0 and is_instance_valid(_stage_vfx_root) and _stage_vfx_root.get_parent() == desired_host:
		var ui_idx := insert_idx
		if _stage_vfx_root.get_index() >= ui_idx:
			desired_host.move_child(_stage_vfx_root, ui_idx)
	if is_instance_valid(_sanity_rect) and is_instance_valid(_stage_vfx_root) and _sanity_rect.get_parent() != _stage_vfx_root:
		if _sanity_rect.get_parent() != null:
			_sanity_rect.get_parent().remove_child(_sanity_rect)
		_stage_vfx_root.add_child(_sanity_rect)


func set_audio_source(audio: Object) -> void:
	_audio_source = audio


func bind_audio(audio: Object) -> void:
	set_audio_source(audio)


func set_motion(enabled: bool) -> void:
	_motion = enabled
	if not _motion:
		_stop_shake()
		_stop_spell_fx()
		_stop_combat_vfx()
		_clear_hit_stop()
	_update_sanity_visual()
	_update_filmic_visual()
	_apply_weather()
	_update_low_hp()


func set_fx_quality(tier: String) -> void:
	var norm := tier.strip_edges().to_lower()
	if norm not in ["high", "medium", "low"]:
		norm = "high"
	_fx_tier = norm
	if _fx_tier == "low":
		_stop_spell_fx()
		_stop_combat_vfx()
		_clear_hit_stop()
	_update_sanity_visual()
	_update_filmic_visual()
	_apply_weather()
	_update_low_hp()


func _stop_spell_fx() -> void:
	_kill_tween(_spell_tween)
	_kill_tween(_spell_particle_timer)
	if _spell_mat != null:
		_spell_mat.set_shader_parameter("progress", 0.0)
	if is_instance_valid(_spell_rect):
		_spell_rect.visible = false
	if is_instance_valid(_spell_particles):
		_spell_particles.emitting = false
		_spell_particles.visible = false


func _stop_combat_vfx() -> void:
	_kill_tween(_combat_vfx_tween)
	_kill_tween(_combat_particle_timer)
	if _combat_vfx_mat != null:
		_combat_vfx_mat.set_shader_parameter("progress", 0.0)
	if is_instance_valid(_combat_vfx_rect):
		_combat_vfx_rect.visible = false
	if is_instance_valid(_combat_particles):
		_combat_particles.emitting = false
		_combat_particles.visible = false


func set_filmic_enabled(enabled: bool, strength: float = 0.82) -> void:
	_filmic_enabled = enabled
	_filmic_strength = clampf(strength, 0.0, 1.0)
	_update_filmic_visual()


func trigger_impact(intensity: float = 0.85, eclipse_color: Color = Color(0.86, 0.14, 0.18, 1.0), dur: float = 0.48) -> void:
	trigger_impact_pulse(intensity, eclipse_color, dur)


func trigger_impact_pulse(intensity: float = 0.85, eclipse_color: Color = Color(0.86, 0.14, 0.18, 1.0), dur: float = 0.48) -> void:
	if not _motion or _fx_tier == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	if not is_instance_valid(_filmic_rect) or _filmic_mat == null:
		return
	var peak := clampf(intensity, 0.05, 1.0)
	var safe_dur := maxf(dur, 0.12)
	_kill_tween(_impact_tween)
	_filmic_mat.set_shader_parameter("eclipse_tint", eclipse_color)
	_filmic_mat.set_shader_parameter("quality_level", 2.0 if _fx_tier == "high" else 1.0)
	_filmic_mat.set_shader_parameter("strength", maxf(_filmic_strength, 0.72))
	_filmic_rect.visible = true
	_impact_pulse = peak
	_filmic_mat.set_shader_parameter("impact_pulse", _impact_pulse)

	_impact_tween = create_tween().bind_node(self)
	_impact_tween.tween_method(func(v: float) -> void:
		_impact_pulse = v
		if _filmic_mat != null:
			_filmic_mat.set_shader_parameter("impact_pulse", v)
	, peak, 0.0, safe_dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_impact_tween.tween_callback(func() -> void:
		_impact_pulse = 0.0
		_update_filmic_visual()
	)


func trigger_hit_stop(duration_sec: float = 0.055) -> void:
	if not _motion or _fx_tier == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	var safe_dur := clampf(duration_sec, 0.015, 0.14)
	_hit_stop_token += 1
	var token := _hit_stop_token
	Engine.time_scale = 0.06
	# ignore_time_scale=true guarantees wall-clock recovery even while slowed!
	var timer := tree.create_timer(safe_dur, true, false, true)
	timer.timeout.connect(func() -> void:
		if token == _hit_stop_token:
			Engine.time_scale = 1.0
	)


func _clear_hit_stop() -> void:
	_hit_stop_token += 1
	Engine.time_scale = 1.0


func _stage_size() -> Vector2:
	if is_instance_valid(_stage_vfx_root) and _stage_vfx_root.size.x > 16.0 and _stage_vfx_root.size.y > 16.0:
		return _stage_vfx_root.size
	return _viewport_size()


func _stage_pos_to_local_and_uv(stage_pos: Vector2) -> Dictionary:
	var s_size := _stage_size()
	if stage_pos.x < 0.0 or stage_pos.y < 0.0:
		var def_uv := DEFAULT_STAGE_CENTER_NORM
		return {"local": Vector2(s_size.x * def_uv.x, s_size.y * def_uv.y), "uv": def_uv}
	var local_pos := stage_pos
	if is_instance_valid(_stage_vfx_root) and _stage_vfx_in_scene:
		local_pos = stage_pos - _stage_vfx_root.global_position
	var uv := Vector2(
		clampf(local_pos.x / maxf(s_size.x, 1.0), 0.08, 0.92),
		clampf(local_pos.y / maxf(s_size.y, 1.0), 0.08, 0.92)
	)
	return {"local": Vector2(s_size.x * uv.x, s_size.y * uv.y), "uv": uv}


func play_combat_vfx(kind: String, stage_pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	_ensure_stage_vfx_host()
	var key := kind.strip_edges().to_lower()
	var cfg: Dictionary = COMBAT_VFX_PRESETS.get(key, COMBAT_VFX_PRESETS["slash"])
	var primary: Color = cfg["primary"] as Color
	var secondary: Color = cfg["secondary"] as Color
	var dur: float = float(cfg["dur"])
	var shake_amt: float = float(cfg["shake"])
	var want_particles: int = int(cfg["particles"])
	var mapped := _stage_pos_to_local_and_uv(stage_pos)
	var c_uv: Vector2 = mapped["uv"] as Vector2
	var local_pos: Vector2 = mapped["local"] as Vector2

	if key in ["spell", "eldritch"]:
		play_spell_fx("elder_sign", primary, c_uv, maxf(dur, 0.85))

	if not is_instance_valid(_combat_vfx_rect) or _combat_vfx_mat == null or not is_inside_tree():
		return
	if not _motion or _fx_tier == "low" or DisplayServer.get_name() == "headless":
		return

	_kill_tween(_combat_vfx_tween)
	_kill_tween(_combat_particle_timer)

	var s_size := _stage_size()
	var aspect := clampf(s_size.x / maxf(s_size.y, 1.0), 0.3, 3.0)
	_combat_vfx_mat.set_shader_parameter("vfx_kind", int(cfg["kind_int"]))
	_combat_vfx_mat.set_shader_parameter("primary_color", primary)
	_combat_vfx_mat.set_shader_parameter("secondary_color", secondary)
	_combat_vfx_mat.set_shader_parameter("center_uv", c_uv)
	_combat_vfx_mat.set_shader_parameter("aspect", aspect)
	_combat_vfx_mat.set_shader_parameter("progress", 0.0)
	_combat_vfx_rect.visible = true

	_combat_vfx_tween = create_tween().bind_node(_combat_vfx_rect)
	_combat_vfx_tween.tween_method(func(p: float) -> void:
		if _combat_vfx_mat != null:
			_combat_vfx_mat.set_shader_parameter("progress", p)
	, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_combat_vfx_tween.tween_callback(func() -> void:
		if _combat_vfx_mat != null:
			_combat_vfx_mat.set_shader_parameter("progress", 0.0)
		if is_instance_valid(_combat_vfx_rect):
			_combat_vfx_rect.visible = false
	)

	if is_instance_valid(_combat_particles):
		var used := _active_non_combat_particles()
		var desired := want_particles if _fx_tier == "high" else maxi(4, floori(float(want_particles) * 0.6))
		var budget := mini(desired, maxi(0, MAX_TOTAL_PARTICLES - used))
		if budget > 0:
			_combat_particles.emitting = false
			_combat_particles.position = local_pos
			_combat_particles.amount = budget
			_combat_particles.color = Color(primary.r, primary.g, primary.b, 0.92)
			_combat_particles.gravity = Vector2(0.0, -50.0) if int(cfg["kind_int"]) == 3 else Vector2(0.0, 140.0)
			_combat_particles.visible = true
			_combat_particles.restart()
			_combat_particles.emitting = true
			_combat_particle_timer = create_tween().bind_node(_combat_particles)
			_combat_particle_timer.tween_interval(dur + 0.25)
			_combat_particle_timer.tween_callback(func() -> void:
				if is_instance_valid(_combat_particles):
					_combat_particles.emitting = false
					_combat_particles.visible = false
			)

	if shake_amt > 0.0:
		shake(shake_amt, minf(dur * 0.8, 0.30))


func detach_stage_vfx() -> void:
	if not is_instance_valid(_stage_vfx_root) or not is_instance_valid(_stage_canvas):
		return
	clear_damage_numbers()
	_stop_spell_fx()
	_stop_combat_vfx()
	if _stage_vfx_root.get_parent() != _stage_canvas:
		if _stage_vfx_root.get_parent() != null:
			_stage_vfx_root.get_parent().remove_child(_stage_vfx_root)
		_stage_canvas.add_child(_stage_vfx_root)
	_stage_vfx_host = _stage_canvas
	_stage_vfx_in_scene = false


func set_modal_open(open: bool) -> void:
	_modal_open = open
	if open:
		clear_scene_prompts()
		_kill_tween(_flash_tween)
		if is_instance_valid(_flash_rect):
			_flash_rect.hide()
		set_weather_paused(true)
		_kill_tween(_low_hp_tween)
		if is_instance_valid(_low_hp_rect):
			_low_hp_rect.hide()
		_kill_tween(_lantern_glow_tween)
		if is_instance_valid(_lantern_glow_rect):
			_lantern_glow_rect.hide()
	else:
		set_weather_paused(false)
		_update_low_hp()
		_update_lantern_glow()
		_pump_notifications()


func _scene_has_intertitle() -> bool:
	var main_node := get_parent()
	if not is_instance_valid(main_node):
		return false
	var sv_var: Variant = main_node.get("_scene_view")
	if sv_var is Object and is_instance_valid(sv_var as Object):
		if (sv_var as Object).has_method("has_active_intertitle") and bool((sv_var as Object).call("has_active_intertitle")):
			return true
		if (sv_var as Object).has_method("is_cg_visible") and bool((sv_var as Object).call("is_cg_visible")):
			return true
		var hs_var: Variant = (sv_var as Object).get("_hotspot_layer")
		if hs_var is Object and is_instance_valid(hs_var as Object) and (hs_var as Object).has_method("is_card_open") and bool((hs_var as Object).call("is_card_open")):
			return true
		var pc_var: Variant = (sv_var as Object).get("_psych_cutin_node")
		if pc_var is Control and is_instance_valid(pc_var as Control) and (pc_var as Control).visible:
			return true
	return false


func _scene_is_in_combat() -> bool:
	var main_node := get_parent()
	if not is_instance_valid(main_node):
		return false
	var sess_var: Variant = main_node.get("_session")
	if sess_var is Object and is_instance_valid(sess_var as Object) and (sess_var as Object).has_method("in_combat"):
		if bool((sess_var as Object).call("in_combat")):
			return true
	var sv_var: Variant = main_node.get("_scene_view")
	if sv_var is Object and is_instance_valid(sv_var as Object):
		var cv_var: Variant = (sv_var as Object).get("_combat_view")
		if cv_var is Control and is_instance_valid(cv_var as Control) and (cv_var as Control).is_visible_in_tree():
			return true
	return false


func reconcile_after_scene_refresh() -> void:
	if _scene_has_intertitle() or _scene_is_in_combat():
		defer_notifications_for_intertitle()
		return
	if _notif_active:
		call_deferred("_realign_active_notification")


func _realign_active_notification() -> void:
	if not _notif_active or _modal_open or not is_inside_tree():
		return
	if _scene_has_intertitle() or _scene_is_in_combat():
		defer_notifications_for_intertitle()
		return
	if _notif_active_type == "toast" and is_instance_valid(_toast_anchor) and _toast_anchor.visible:
		var est_h := maxf(54.0, _toast_panel.get_combined_minimum_size().y)
		var band_t := _compute_safe_vertical_band(est_h)
		if not bool(band_t.get("fits", true)):
			defer_notifications_for_intertitle()
			return
		var rest_y := float(band_t["min_y"])
		if _toast_anchor.position.y < rest_y - 2.0 or _toast_anchor.position.y > float(band_t["max_y"]) + 2.0:
			_kill_tween(_toast_tween)
			_toast_anchor.position.y = clampf(rest_y, 24.0, float(band_t["max_y"]))
			_toast_anchor.modulate.a = 1.0
			var gen_t := _notif_gen
			var hold_t := 0.92 if not _notif_queue.is_empty() else 1.72
			_toast_tween = create_tween().bind_node(_toast_anchor)
			_toast_tween.tween_interval(hold_t)
			_toast_tween.tween_property(_toast_anchor, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_toast_tween.tween_callback(_finish_active_notification.bind(gen_t))
	elif _notif_active_type == "item" and is_instance_valid(_item_banner_panel) and _item_banner_panel.visible:
		var est_ih := maxf(58.0, _item_banner_panel.get_combined_minimum_size().y)
		var band_i := _compute_safe_vertical_band(est_ih)
		if not bool(band_i.get("fits", true)):
			defer_notifications_for_intertitle()
			return
		var rest_iy := float(band_i["min_y"])
		if _item_banner_panel.position.y < rest_iy - 2.0 or _item_banner_panel.position.y > float(band_i["max_y"]) + 2.0:
			_item_banner_panel.position.y = clampf(rest_iy, 24.0, float(band_i["max_y"]))


func defer_notifications_for_intertitle() -> void:
	if _notif_active:
		if not _notif_active_entry.is_empty():
			_notif_queue.push_front(_notif_active_entry)
		_notif_gen += 1
		_notif_active = false
		_notif_active_entry = {}
		_notif_active_key = ""
		_notif_active_item_name = ""
		_notif_active_type = ""
		_kill_tween(_toast_tween)
		_kill_tween(_item_banner_tween)
		_hide_toast()
		_hide_item_banner()
	clear_damage_numbers()
	_skip_title_card(false)
	_schedule_intertitle_retry()


func _schedule_intertitle_retry() -> void:
	if _notif_queue.is_empty() or _modal_open or not is_inside_tree():
		_kill_tween(_intertitle_poll_tween)
		return
	if _intertitle_poll_tween != null and _intertitle_poll_tween.is_valid() and _intertitle_poll_tween.is_running():
		return
	_kill_tween(_intertitle_poll_tween)
	_intertitle_poll_tween = create_tween().bind_node(self)
	_intertitle_poll_tween.tween_interval(0.15)
	_intertitle_poll_tween.tween_callback(_pump_notifications)


func clear_scene_prompts() -> void:
	_notif_gen += 1
	_notif_queue.clear()
	_notif_active = false
	_notif_active_entry = {}
	_notif_active_key = ""
	_notif_active_item_name = ""
	_notif_active_type = ""
	_kill_tween(_toast_tween)
	_kill_tween(_item_banner_tween)
	_kill_tween(_intertitle_poll_tween)
	_hide_toast()
	_hide_item_banner()
	clear_damage_numbers()
	_skip_title_card(false)


func flush_all_overlays() -> void:
	clear_scene_prompts()
	_clear_hit_stop()
	_stop_shake()
	_stop_spell_fx()
	_stop_combat_vfx()
	_kill_tween(_flash_tween)
	_kill_tween(_impact_tween)
	_impact_pulse = 0.0
	if is_instance_valid(_flash_rect):
		_flash_rect.hide()
	_update_filmic_visual()


func clear_damage_numbers() -> void:
	for lbl: Label in _active_damage_labels:
		if is_instance_valid(lbl):
			if lbl.has_meta("_dmg_tween"):
				var prev: Variant = lbl.get_meta("_dmg_tween")
				if prev is Tween and (prev as Tween).is_valid():
					(prev as Tween).kill()
			lbl.queue_free()
	_active_damage_labels.clear()
	if is_instance_valid(_damage_layer):
		for child: Node in _damage_layer.get_children():
			if is_instance_valid(child):
				if child.has_meta("_dmg_tween"):
					var prev_c: Variant = child.get_meta("_dmg_tween")
					if prev_c is Tween and (prev_c as Tween).is_valid():
						(prev_c as Tween).kill()
				child.queue_free()


func spawn_damage_number(text: String, color: Color = Color(1.0, 0.90, 0.68, 1.0), stage_pos: Vector2 = Vector2(-1.0, -1.0), is_crit: bool = false) -> void:
	_ensure_stage_vfx_host()
	if not is_instance_valid(_damage_layer) or not is_inside_tree():
		return
	if _modal_open or _title_card_active or _scene_has_intertitle():
		return
	if text.strip_edges().is_empty():
		return
	if not _motion or _fx_tier == "low" or DisplayServer.get_name() == "headless":
		return

	# Prune freed entries and enforce strict cap so labels never pile up.
	var alive: Array[Label] = []
	for existing: Label in _active_damage_labels:
		if is_instance_valid(existing):
			alive.append(existing)
	_active_damage_labels = alive
	while _active_damage_labels.size() >= MAX_DAMAGE_LABELS:
		var oldest: Label = _active_damage_labels.pop_front()
		if is_instance_valid(oldest):
			if oldest.has_meta("_dmg_tween"):
				var o_tw: Variant = oldest.get_meta("_dmg_tween")
				if o_tw is Tween and (o_tw as Tween).is_valid():
					(o_tw as Tween).kill()
			oldest.queue_free()

	var s_size := _stage_size()
	var bounds := _compute_safe_vertical_band(68.0)
	var min_y := float(bounds["min_y"])
	var max_y := maxf(min_y + 24.0, float(bounds["max_y"]))

	var mapped := _stage_pos_to_local_and_uv(stage_pos)
	var base_pos: Vector2 = mapped["local"] as Vector2
	var jitter_x := randf_range(-20.0, 20.0)
	var lbl_w := 220.0
	var lbl_h := 68.0
	var target_x := clampf(base_pos.x - lbl_w * 0.5 + jitter_x, 12.0, maxf(12.0, s_size.x - lbl_w - 12.0))
	var target_y := clampf(base_pos.y - lbl_h * 0.5, min_y + 18.0, max_y)

	# Stagger vertically if another active damage label overlaps horizontally & vertically.
	for attempt in 4:
		var hit := false
		for existing: Label in _active_damage_labels:
			if absf(existing.position.x - target_x) < 170.0 and absf(existing.position.y - target_y) < 48.0:
				hit = true
				break
		if not hit:
			break
		target_y -= 50.0
		if target_y < min_y + 10.0:
			target_y = clampf(base_pos.y - lbl_h * 0.5 + float(attempt + 1) * 50.0, min_y + 10.0, max_y)

	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var fsize := 48 if is_crit else 36
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.03, 0.98))
	lbl.add_theme_constant_override("outline_size", 6)
	var serif := _load_serif_font()
	if serif != null:
		lbl.add_theme_font_override("font", serif)
	lbl.custom_minimum_size = Vector2(lbl_w, lbl_h)
	lbl.size = Vector2(lbl_w, lbl_h)
	lbl.pivot_offset = lbl.size * 0.5
	lbl.position = Vector2(target_x, target_y)
	lbl.scale = Vector2(1.45, 1.45) if is_crit else Vector2(1.18, 1.18)
	lbl.modulate.a = 1.0
	_damage_layer.add_child(lbl)
	_active_damage_labels.append(lbl)

	var rise := minf(68.0 if is_crit else 50.0, maxf(16.0, target_y - min_y))
	var tw := lbl.create_tween().set_parallel(true)
	lbl.set_meta("_dmg_tween", tw)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", target_y - rise, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(lbl, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(func() -> void:
		_active_damage_labels.erase(lbl)
		if is_instance_valid(lbl):
			lbl.queue_free()
	)


func play_spell_fx(spell_id: String, color: Color = Color(0.90, 0.72, 0.34, 1.0), center_norm: Vector2 = DEFAULT_STAGE_CENTER_NORM, dur: float = 1.05) -> void:
	_ensure_stage_vfx_host()
	if not is_instance_valid(_spell_rect) or _spell_mat == null or not is_inside_tree():
		return
	var clean_id := spell_id.strip_edges().to_lower()
	var preset: Dictionary = SPELL_PRESETS.get(clean_id, {})
	var final_color := color
	if color == Color(0.90, 0.72, 0.34, 1.0) and preset.has("color"):
		final_color = preset["color"] as Color
	var sides := float(preset.get("sides", 5.0))

	if not _motion or _fx_tier == "low" or DisplayServer.get_name() == "headless":
		flash(final_color, 0.16, 0.28)
		return

	_kill_tween(_spell_tween)
	_kill_tween(_spell_particle_timer)

	var s_size := _stage_size()
	var aspect := clampf(s_size.x / maxf(s_size.y, 1.0), 0.3, 3.0)
	var c_uv := Vector2(clampf(center_norm.x, 0.1, 0.9), clampf(center_norm.y, 0.1, 0.85))

	_spell_mat.set_shader_parameter("spell_color", final_color)
	_spell_mat.set_shader_parameter("center_uv", c_uv)
	_spell_mat.set_shader_parameter("aspect", aspect)
	_spell_mat.set_shader_parameter("sigil_sides", sides)
	_spell_mat.set_shader_parameter("quality_level", 2.0 if _fx_tier == "high" else 1.0)
	_spell_mat.set_shader_parameter("progress", 0.0)
	_spell_rect.visible = true

	var safe_dur := maxf(dur, 0.35)
	_spell_tween = create_tween().bind_node(_spell_rect)
	_spell_tween.tween_method(func(p: float) -> void:
		if _spell_mat != null:
			_spell_mat.set_shader_parameter("progress", p)
	, 0.0, 1.0, safe_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_spell_tween.tween_callback(func() -> void:
		if _spell_mat != null:
			_spell_mat.set_shader_parameter("progress", 0.0)
		if is_instance_valid(_spell_rect):
			_spell_rect.visible = false
	)

	# Arcane particle burst strictly budgeted so total particles <= MAX_TOTAL_PARTICLES (60).
	if is_instance_valid(_spell_particles):
		var used := _active_weather_particles() + _active_combat_particles()
		var desired := 18 if _fx_tier == "high" else 10
		var budget := mini(desired, maxi(0, MAX_TOTAL_PARTICLES - used))
		if budget > 0:
			_spell_particles.emitting = false
			_spell_particles.position = Vector2(s_size.x * c_uv.x, s_size.y * c_uv.y)
			_spell_particles.amount = budget
			_spell_particles.color = Color(final_color.r, final_color.g, final_color.b, 0.92)
			_spell_particles.visible = true
			_spell_particles.restart()
			_spell_particles.emitting = true
			_spell_particle_timer = create_tween().bind_node(_spell_particles)
			_spell_particle_timer.tween_interval(safe_dur + 0.15)
			_spell_particle_timer.tween_callback(func() -> void:
				if is_instance_valid(_spell_particles):
					_spell_particles.emitting = false
					_spell_particles.visible = false
			)

	flash(final_color, 0.08, 0.24)


func play_clue_flash() -> void:
	_ensure_stage_vfx_host()
	if _modal_open or _title_card_active or _scene_has_intertitle():
		return
	if not _motion or _fx_tier == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	# Visual sigil flash only; textual clue announcement flows through serialized toast() queue to prevent overlap.
	play_spell_fx("elder_sign", Color(0.92, 0.78, 0.42, 0.85), Vector2(0.5, 0.20), 0.72)


func play_psych_pulse(stage_pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	_ensure_stage_vfx_host()
	if not _motion or _fx_tier == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var mapped := _stage_pos_to_local_and_uv(stage_pos)
	var c_uv: Vector2 = mapped["uv"] as Vector2
	play_spell_fx("astral_sense", Color(0.46, 0.88, 0.96, 0.90), c_uv, 0.78)


func play_bribe_shimmer(stage_pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	_ensure_stage_vfx_host()
	if not _motion or _fx_tier == "low" or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var mapped := _stage_pos_to_local_and_uv(stage_pos)
	var local_pos: Vector2 = mapped["local"] as Vector2
	if is_instance_valid(_combat_particles):
		var used := _active_non_combat_particles()
		var budget := mini(14, maxi(0, MAX_TOTAL_PARTICLES - used))
		if budget > 0:
			_kill_tween(_combat_particle_timer)
			_combat_particles.emitting = false
			_combat_particles.position = local_pos
			_combat_particles.amount = budget
			_combat_particles.color = Color(0.98, 0.84, 0.40, 0.96)
			_combat_particles.gravity = Vector2(0.0, -40.0)
			_combat_particles.visible = true
			_combat_particles.restart()
			_combat_particles.emitting = true
			_combat_particle_timer = create_tween().bind_node(_combat_particles)
			_combat_particle_timer.tween_interval(0.85)
			_combat_particle_timer.tween_callback(func() -> void:
				if is_instance_valid(_combat_particles):
					_combat_particles.emitting = false
					_combat_particles.visible = false
			)


func play_lightning_flash() -> void:
	var main_node := get_parent()
	if is_instance_valid(main_node):
		var atmo_var: Variant = main_node.get("_atmosphere")
		if atmo_var is Object and is_instance_valid(atmo_var as Object) and (atmo_var as Object).has_method("trigger_lightning_flash"):
			(atmo_var as Object).call("trigger_lightning_flash", 0.95, true)
			return
	flash(Color(0.86, 0.93, 1.0), 0.36, 0.38)
	var audio := _resolve_audio()
	if audio != null and audio.has_method("play_sfx"):
		audio.call("play_sfx", "thunder_crack")


func active_particle_count() -> int:
	return _active_weather_particles() + _active_spell_particles() + _active_combat_particles()


func _active_weather_particles() -> int:
	if is_instance_valid(_weather) and _weather.visible and _weather.emitting:
		return _weather.amount
	return 0


func _active_spell_particles() -> int:
	if is_instance_valid(_spell_particles) and _spell_particles.visible and _spell_particles.emitting:
		return _spell_particles.amount
	return 0


func _active_combat_particles() -> int:
	if is_instance_valid(_combat_particles) and _combat_particles.visible and _combat_particles.emitting:
		return _combat_particles.amount
	return 0


func _active_non_combat_particles() -> int:
	return _active_weather_particles() + _active_spell_particles()


func shake(strength: float = 8.0, dur: float = 0.35) -> void:
	if not _motion or _fx_tier == "low" or not is_instance_valid(_target) or not is_inside_tree():
		return
	if strength <= 0.0 or dur <= 0.0:
		return
	if not _shaking:
		_target_base_pos = _target.position
	_shaking = true
	_kill_tween(_shake_tween)
	_shake_tween = create_tween().bind_node(self)
	_shake_tween.tween_method(func(progress: float) -> void:
		if not is_instance_valid(_target):
			_kill_tween(_shake_tween)
			_shaking = false
			return
		var amp := strength * (1.0 - progress)
		_target.position = _target_base_pos + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amp
	, 0.0, 1.0, dur)
	_shake_tween.tween_callback(_stop_shake)


func flash(color: Color, peak: float = 0.28, dur: float = 0.5) -> void:
	if _modal_open or not is_instance_valid(_flash_rect) or not is_inside_tree():
		return
	var safe_dur := maxf(dur, 0.05)
	var safe_peak := clampf(peak, 0.0, 1.0)
	_kill_tween(_flash_tween)
	_flash_rect.color = Color(color.r, color.g, color.b, 1.0)
	_flash_rect.modulate.a = 0.0
	_flash_rect.show()
	_flash_tween = create_tween().bind_node(_flash_rect)
	_flash_tween.tween_property(_flash_rect, "modulate:a", safe_peak, safe_dur * 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(_flash_rect, "modulate:a", 0.0, safe_dur * 0.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_flash_tween.tween_callback(func() -> void:
		if is_instance_valid(_flash_rect):
			_flash_rect.hide()
	)


func set_low_hp(ratio: float) -> void:
	_low_hp_ratio = ratio
	_update_low_hp()


func set_hp_critical_ratio(hp_ratio_01: float) -> void:
	_low_hp_ratio = clampf(hp_ratio_01, 0.0, 1.0)
	_update_low_hp()


func set_lantern_glow(strength_01: float) -> void:
	_lantern_glow_strength = clampf(strength_01, 0.0, 1.0)
	_ensure_stage_vfx_host()
	_update_lantern_glow()


func _update_lantern_glow() -> void:
	if not is_instance_valid(_lantern_glow_rect):
		return
	var active := (not _modal_open) and _lantern_glow_strength > 0.01 and _motion and _fx_tier != "low" and DisplayServer.get_name() != "headless"
	if not active:
		_kill_tween(_lantern_glow_tween)
		_lantern_glow_rect.visible = false
		return
	var base_a := lerpf(0.08, 0.34, _lantern_glow_strength)
	_lantern_glow_rect.visible = true
	if not is_inside_tree():
		_lantern_glow_rect.modulate.a = base_a
		return
	if _lantern_glow_tween != null and _lantern_glow_tween.is_valid() and _lantern_glow_tween.is_running():
		return
	_kill_tween(_lantern_glow_tween)
	_lantern_glow_rect.modulate.a = base_a
	_lantern_glow_tween = create_tween().bind_node(_lantern_glow_rect).set_loops()
	_lantern_glow_tween.tween_property(_lantern_glow_rect, "modulate:a", base_a * 1.24, 0.85).set_trans(Tween.TRANS_SINE)
	_lantern_glow_tween.tween_property(_lantern_glow_rect, "modulate:a", base_a * 0.80, 0.95).set_trans(Tween.TRANS_SINE)


func play_item_card_banner(item_name: String, subtitle: String = "", icon_name: String = "", accent_color: Color = Color("#d4af68")) -> void:
	if not is_instance_valid(_item_banner_panel) or not is_inside_tree():
		return
	var clean_name := item_name.strip_edges()
	var clean_sub := subtitle.strip_edges()
	if clean_name.is_empty() or _modal_open:
		return
	var key := "item:%s:%s" % [clean_name, clean_sub]
	# Drop duplicate or replace redundant plain "获得物品 · <name>" toast already queued.
	if _notif_active and _notif_active_key == key:
		return
	for idx in range(_notif_queue.size() - 1, -1, -1):
		var q: Dictionary = _notif_queue[idx]
		if str(q.get("key", "")) == key:
			return
		if str(q.get("type", "")) == "toast" and str(q.get("text", "")).contains(clean_name) and str(q.get("kind", "")) == "item":
			_notif_queue.remove_at(idx)
	_enqueue_notification({
		"type": "item",
		"key": key,
		"item_name": clean_name,
		"subtitle": clean_sub,
		"icon_name": icon_name.strip_edges().trim_suffix(".svg"),
		"accent": accent_color,
		"priority": int(TOAST_PRIORITY["item"]),
	})


func _present_item_banner(entry: Dictionary, quick_mode: bool, gen: int) -> void:
	if not is_instance_valid(_item_banner_panel) or not is_inside_tree():
		_finish_active_notification(gen)
		return
	var clean_name := str(entry.get("item_name", ""))
	var clean_sub := str(entry.get("subtitle", ""))
	var ic_clean := str(entry.get("icon_name", ""))
	var accent_color: Color = entry.get("accent", Color("#d4af68")) as Color

	_item_banner_title.text = clean_name
	_item_banner_sub.text = clean_sub
	_item_banner_sub.visible = not clean_sub.is_empty()
	_item_banner_icon.visible = false
	if not ic_clean.is_empty():
		var ic_tex := _load_cached_icon(ic_clean)
		if ic_tex != null:
			_item_banner_icon.texture = ic_tex
			_item_banner_icon.modulate = accent_color
			_item_banner_icon.visible = true

	_item_banner_panel.add_theme_stylebox_override("panel", _get_item_banner_style(accent_color))
	_item_banner_title.add_theme_color_override("font_color", Color("#f0ece6"))
	_item_banner_sub.add_theme_color_override("font_color", accent_color)

	_hide_toast()
	_kill_tween(_item_banner_tween)
	var vp := _viewport_size()
	var pw := clampf(vp.x - 40.0, 220.0, 380.0)
	_item_banner_panel.custom_minimum_size.x = minf(260.0, pw)
	_item_banner_panel.size = Vector2(pw, 60.0)
	var est_h := maxf(58.0, _item_banner_panel.get_combined_minimum_size().y)
	var band := _compute_safe_vertical_band(est_h)
	if not bool(band.get("fits", true)):
		_defer_entry_without_overlap(entry, gen)
		return
	var rest_y := clampf(float(band["min_y"]), 24.0, float(band["max_y"]))
	var target_x := maxf(20.0, (vp.x - maxf(_item_banner_panel.size.x, pw)) * 0.5)
	_item_banner_panel.position = Vector2(target_x, rest_y)
	_item_banner_panel.visible = true
	var hold_sec := 0.85 if quick_mode else 1.25
	if not _motion or _fx_tier == "low":
		_item_banner_panel.modulate.a = 1.0
		_item_banner_tween = create_tween().bind_node(_item_banner_panel)
		_item_banner_tween.tween_interval(hold_sec)
		_item_banner_tween.tween_callback(_finish_active_notification.bind(gen))
		return

	_item_banner_panel.position = Vector2(target_x - 20.0, rest_y)
	_item_banner_panel.modulate.a = 0.0
	_item_banner_tween = create_tween().bind_node(_item_banner_panel)
	_item_banner_tween.set_parallel(true)
	_item_banner_tween.tween_property(_item_banner_panel, "position:x", target_x, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_item_banner_tween.tween_property(_item_banner_panel, "modulate:a", 1.0, 0.14)
	_item_banner_tween.chain().tween_interval(hold_sec)
	_item_banner_tween.chain().set_parallel(true)
	_item_banner_tween.tween_property(_item_banner_panel, "position:x", target_x + 20.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_item_banner_tween.tween_property(_item_banner_panel, "modulate:a", 0.0, 0.16)
	_item_banner_tween.chain().tween_callback(_finish_active_notification.bind(gen))


func set_sanity_ratio(ratio_01: float) -> void:
	_sanity_ratio = clampf(ratio_01, 0.0, 1.0)
	if _sanity_ratio < 0.65:
		_sanity_intensity = clampf((0.65 - _sanity_ratio) / 0.65, 0.0, 1.0)
	else:
		_sanity_intensity = 0.0
	_update_sanity_visual()


func set_sanity(ratio: float) -> void:
	set_sanity_ratio(ratio)


func set_weather(kind: String) -> void:
	var normalized := kind.strip_edges().to_lower()
	if not normalized in ["fog", "rain", "dust", "embers", "snow", "none"]:
		normalized = "none"
	_weather_kind = normalized
	_ensure_stage_vfx_host()
	_apply_weather()


func set_weather_paused(paused: bool) -> void:
	_weather_paused = paused
	if is_instance_valid(_weather):
		var show_w := (not _weather_paused) and _motion and _fx_tier != "low" and _weather_kind != "none" and is_inside_tree()
		_weather.visible = show_w
		_weather.emitting = show_w


func is_stage_vfx_below_ui() -> bool:
	if not is_instance_valid(_stage_vfx_root):
		return false
	if _stage_vfx_in_scene:
		var main_node := get_parent()
		if is_instance_valid(main_node):
			var sv_var: Variant = main_node.get("_scene_view")
			if sv_var is Control and is_instance_valid(sv_var as Control):
				var uc_var: Variant = (sv_var as Control).get("_ui_column")
				if uc_var is Control and is_instance_valid(uc_var as Control):
					return _stage_vfx_root.get_parent() == (uc_var as Control).get_parent() and _stage_vfx_root.get_index() < (uc_var as Control).get_index()
	return _stage_canvas != null and _stage_canvas.layer < layer


func toast(text: String, kind: String = "info") -> void:
	if not is_instance_valid(_toast_panel) or not is_instance_valid(_toast_anchor) or not is_inside_tree():
		return
	var clean_text := text.strip_edges()
	if clean_text.is_empty() or _modal_open:
		return
	var norm_kind := kind if TOAST_STYLES.has(kind) else "info"
	var key := "toast:%s:%s" % [norm_kind, clean_text]
	if _notif_active and _notif_active_key == key:
		return
	# Collapse redundant "获得物品 · X" toast when richer item banner for X is active or queued.
	if norm_kind == "item" and not _notif_active_item_name.is_empty() and clean_text.contains(_notif_active_item_name):
		return
	for q: Dictionary in _notif_queue:
		if str(q.get("key", "")) == key:
			return
		if norm_kind == "item" and str(q.get("type", "")) == "item":
			var nm := str(q.get("item_name", ""))
			if not nm.is_empty() and clean_text.contains(nm):
				return
	_enqueue_notification({
		"type": "toast",
		"key": key,
		"text": clean_text,
		"kind": norm_kind,
		"priority": int(TOAST_PRIORITY.get(norm_kind, 1)),
	})


func _enqueue_notification(entry: Dictionary) -> void:
	if _notif_queue.size() >= MAX_NOTIF_QUEUE:
		var lowest_idx := 0
		var lowest_pri := int(_notif_queue[0].get("priority", 1))
		for i in range(1, _notif_queue.size()):
			var p := int(_notif_queue[i].get("priority", 1))
			if p < lowest_pri:
				lowest_pri = p
				lowest_idx = i
		var incoming_pri := int(entry.get("priority", 1))
		if incoming_pri < lowest_pri:
			return
		_notif_queue.remove_at(lowest_idx)
	_notif_queue.append(entry)
	_pump_notifications()


func _pump_notifications() -> void:
	if _notif_active or _modal_open or _title_card_active or _notif_queue.is_empty() or not is_inside_tree():
		return
	if _scene_has_intertitle() or _scene_is_in_combat():
		_schedule_intertitle_retry()
		return
	_kill_tween(_intertitle_poll_tween)
	var next_entry: Dictionary = _notif_queue.pop_front()
	_notif_gen += 1
	var gen := _notif_gen
	_notif_active = true
	_notif_active_entry = next_entry
	_notif_active_key = str(next_entry.get("key", ""))
	_notif_active_type = str(next_entry.get("type", "toast"))
	_notif_active_item_name = str(next_entry.get("item_name", "")) if _notif_active_type == "item" else ""
	var quick_mode := not _notif_queue.is_empty()
	if _notif_active_type == "item":
		_present_item_banner(next_entry, quick_mode, gen)
	else:
		_present_toast(next_entry, quick_mode, gen)


func _finish_active_notification(gen: int) -> void:
	if gen != _notif_gen:
		return
	_notif_active = false
	_notif_active_entry = {}
	_notif_active_key = ""
	_notif_active_item_name = ""
	_notif_active_type = ""
	_hide_toast()
	_hide_item_banner()
	_pump_notifications()


func _defer_entry_without_overlap(entry: Dictionary, gen: int) -> void:
	if gen != _notif_gen:
		return
	_notif_queue.push_front(entry)
	_notif_gen += 1
	_notif_active = false
	_notif_active_entry = {}
	_notif_active_key = ""
	_notif_active_item_name = ""
	_notif_active_type = ""
	_hide_toast()
	_hide_item_banner()
	_schedule_intertitle_retry()


func _present_toast(entry: Dictionary, quick_mode: bool, gen: int) -> void:
	if not is_instance_valid(_toast_panel) or not is_instance_valid(_toast_anchor) or not is_inside_tree():
		_finish_active_notification(gen)
		return
	var kind := str(entry.get("kind", "info"))
	var text := str(entry.get("text", ""))
	var cfg: Dictionary = TOAST_STYLES.get(kind, TOAST_STYLES["info"])
	var accent: Color = cfg["color"]
	_toast_tag.text = cfg["tag"]
	_toast_tag.add_theme_color_override("font_color", accent)
	_toast_label.text = text

	# Wrap long toast lines cleanly inside viewport margins (including narrow 540px screens).
	var vp := _viewport_size()
	var max_panel_w := clampf(vp.x - 40.0, 220.0, 620.0)
	var chrome_w := 120.0
	var max_lbl_w := maxf(100.0, max_panel_w - chrome_w)
	var lbl_font := _toast_label.get_theme_font("font")
	var est_w := lbl_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x if lbl_font != null else float(text.length() * 20)
	if est_w > max_lbl_w:
		_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_toast_label.custom_minimum_size.x = max_lbl_w
	else:
		_toast_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_toast_label.custom_minimum_size.x = 0.0

	_toast_panel.add_theme_stylebox_override("panel", _get_toast_style(kind, accent))
	_hide_item_banner()
	_kill_tween(_toast_tween)

	var est_h := maxf(54.0, _toast_panel.get_combined_minimum_size().y)
	var band := _compute_safe_vertical_band(est_h)
	if not bool(band.get("fits", true)):
		_defer_entry_without_overlap(entry, gen)
		return
	var rest_y := clampf(float(band["min_y"]), 24.0, float(band["max_y"]))
	_toast_anchor.offset_left = 20.0
	_toast_anchor.offset_right = -20.0
	_toast_anchor.show()
	_toast_anchor.modulate.a = 1.0
	var hold_sec := 0.92 if quick_mode else 1.72
	if not _motion:
		_toast_anchor.position.y = rest_y
		_toast_tween = create_tween().bind_node(_toast_anchor)
		_toast_tween.tween_interval(hold_sec)
		_toast_tween.tween_callback(_finish_active_notification.bind(gen))
		return

	# Keep entry/exit slide strictly below HUD edge (never drag across HUD text!).
	_toast_anchor.position.y = rest_y - 12.0
	_toast_anchor.modulate.a = 0.0
	var io_dur := 0.14 if quick_mode else 0.18
	_toast_tween = create_tween().bind_node(_toast_anchor)
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(_toast_anchor, "position:y", rest_y, io_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_property(_toast_anchor, "modulate:a", 1.0, io_dur)
	_toast_tween.chain().tween_interval(hold_sec)
	_toast_tween.chain().set_parallel(true)
	_toast_tween.tween_property(_toast_anchor, "position:y", rest_y - 8.0, io_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_toast_tween.tween_property(_toast_anchor, "modulate:a", 0.0, io_dur)
	_toast_tween.chain().tween_callback(_finish_active_notification.bind(gen))


func _compute_safe_vertical_band(panel_h: float) -> Dictionary:
	var vp := _viewport_size()
	var is_port := vp.y >= vp.x
	var min_y := 28.0
	var max_y := maxf(min_y + 40.0, vp.y - panel_h - 36.0)
	var main_node := get_parent()
	var raw_max_y := max_y
	if is_instance_valid(main_node):
		var sv_var: Variant = main_node.get("_scene_view")
		if sv_var is Control and is_instance_valid(sv_var as Control):
			var sv := sv_var as Control
			var hud_var: Variant = sv.get("_hud")
			if hud_var is Control and is_instance_valid(hud_var as Control):
				var hud := hud_var as Control
				if hud.visible:
					var h_val := maxf(hud.size.y, hud.get_combined_minimum_size().y)
					var hud_bottom := hud.global_position.y + h_val
					# Guard frame-0 pre-layout where HUD height isn't resolved yet.
					if h_val < 40.0:
						hud_bottom = 148.0 if is_port else 108.0
					min_y = maxf(min_y, hud_bottom + 10.0)
			# Also clear SceneView._top_banner_stack (_onboarding_bar + _status_strip) so toasts NEVER overlap top banners.
			var tbs_var: Variant = sv.get("_top_banner_stack")
			if tbs_var is Control and is_instance_valid(tbs_var as Control):
				var tbs := tbs_var as Control
				if tbs.is_visible_in_tree():
					var tbs_h := maxf(tbs.size.y, tbs.get_combined_minimum_size().y)
					if tbs_h > 4.0:
						min_y = maxf(min_y, tbs.global_position.y + tbs_h + 8.0)
			# Strictly stay above QuickMenu / DialogueBox / ChoiceOverlay (including narrow 540x1200 screens!).
			for lower_prop: String in ["_quick_menu", "_dialogue_box", "_choice_overlay"]:
				var lp_var: Variant = sv.get(lower_prop)
				if lp_var is Control and is_instance_valid(lp_var as Control):
					var lp := lp_var as Control
					if lp.is_visible_in_tree() and lp.size.y > 12.0:
						var lp_top := lp.global_position.y
						if lp_top > 80.0:
							raw_max_y = minf(raw_max_y, lp_top - panel_h - 10.0)
	var fits := min_y <= raw_max_y
	return {"min_y": min_y, "max_y": maxf(min_y, raw_max_y), "fits": fits}


func _compute_safe_toast_y(panel_h: float) -> float:
	var band := _compute_safe_vertical_band(panel_h)
	return clampf(float(band["min_y"]), 24.0, float(band["max_y"]))


func title_card(chapter: String, subtitle: String = "") -> void:
	if _modal_open or _scene_has_intertitle() or _scene_is_in_combat() or not is_instance_valid(_title_overlay) or not is_inside_tree():
		return
	var clean_ch := chapter.strip_edges()
	var clean_sub := subtitle.strip_edges()
	if clean_ch.is_empty():
		return
	var card_key := "%s||%s" % [clean_ch, clean_sub]
	if _title_card_active and _title_active_key == card_key:
		return

	_title_gen += 1
	var my_gen := _title_gen
	_title_card_active = true
	_title_active_key = card_key

	# Suspend active toast/item banner (preserving it at front of queue) & clear floating damage numbers so nothing competes with intertitle.
	if _notif_active:
		if not _notif_active_entry.is_empty():
			_notif_queue.push_front(_notif_active_entry)
		_notif_gen += 1
		_notif_active = false
		_notif_active_entry = {}
		_notif_active_key = ""
		_notif_active_item_name = ""
		_notif_active_type = ""
		_kill_tween(_toast_tween)
		_kill_tween(_item_banner_tween)
		_hide_toast()
		_hide_item_banner()
	clear_damage_numbers()

	_kill_tween(_title_tween)
	_title_label.text = clean_ch
	_subtitle_label.text = clean_sub
	_subtitle_label.visible = not clean_sub.is_empty()

	var view := _viewport_size()
	var view_h := view.y
	var bar_h := clampf(view_h * 0.13, 64.0, 120.0)
	_title_top_bar.custom_minimum_size.y = bar_h
	_title_top_bar.offset_left = 0.0
	_title_top_bar.offset_right = 0.0
	_title_top_bar.offset_top = 0.0
	_title_top_bar.offset_bottom = bar_h
	_title_bottom_bar.custom_minimum_size.y = bar_h
	_title_bottom_bar.offset_left = 0.0
	_title_bottom_bar.offset_right = 0.0
	_title_bottom_bar.offset_top = -bar_h
	_title_bottom_bar.offset_bottom = 0.0

	_title_overlay.show()
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	if not _motion:
		_title_overlay.modulate.a = 1.0
		if is_instance_valid(_title_scrim):
			_title_scrim.modulate.a = 1.0
		_title_top_bar.position.y = 0.0
		_title_bottom_bar.position.y = view_h - bar_h
		_title_center.modulate.a = 1.0
		_subtitle_label.modulate.a = 1.0
		_title_tween = create_tween().bind_node(_title_overlay)
		_title_tween.tween_interval(1.8)
		_title_tween.tween_callback(_finish_title_card.bind(my_gen))
		return

	# Opaque-first backing fade (0.05s) before text fades in; text fades out before backing fades out (zero bleed over scene text!).
	_title_overlay.modulate.a = 1.0
	if is_instance_valid(_title_scrim):
		_title_scrim.modulate.a = 0.0
	_title_top_bar.position.y = -bar_h
	_title_bottom_bar.position.y = view_h
	_title_center.modulate.a = 0.0
	_subtitle_label.modulate.a = 0.0

	_title_tween = create_tween().bind_node(_title_overlay)
	if is_instance_valid(_title_scrim):
		_title_tween.tween_property(_title_scrim, "modulate:a", 1.0, 0.05).set_trans(Tween.TRANS_SINE)
	_title_tween.set_parallel(true)
	_title_tween.tween_property(_title_top_bar, "position:y", 0.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_title_tween.tween_property(_title_bottom_bar, "position:y", view_h - bar_h, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_title_tween.tween_property(_title_center, "modulate:a", 1.0, 0.32).set_delay(0.06)
	_title_tween.tween_property(_subtitle_label, "modulate:a", 1.0, 0.28).set_delay(0.14)
	_title_tween.chain().tween_interval(1.15)
	_title_tween.chain().set_parallel(true)
	_title_tween.tween_property(_title_center, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_SINE)
	_title_tween.tween_property(_subtitle_label, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
	_title_tween.chain().set_parallel(true)
	if is_instance_valid(_title_scrim):
		_title_tween.tween_property(_title_scrim, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
	_title_tween.tween_property(_title_top_bar, "position:y", -bar_h, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_title_tween.tween_property(_title_bottom_bar, "position:y", view_h, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_title_tween.chain().tween_callback(_finish_title_card.bind(my_gen))


func pop(ctrl: Control) -> void:
	if not _motion or _fx_tier == "low" or not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	if ctrl.has_meta("_fx_pop_tween"):
		var prev: Variant = ctrl.get_meta("_fx_pop_tween")
		if prev is Tween and prev.is_valid():
			prev.kill()
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(0.96, 0.96)
	var tw := ctrl.create_tween()
	ctrl.set_meta("_fx_pop_tween", tw)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not is_instance_valid(_filmic_rect) or not _filmic_rect.visible or _filmic_mat == null:
		set_process(false)
		return
	_audio_poll_accum += delta
	if _audio_poll_accum < 0.033:
		return
	_audio_poll_accum = 0.0

	var audio := _resolve_audio()
	if audio != null and audio.has_method("get_music_energy"):
		var energy_var: Variant = audio.call("get_music_energy")
		if energy_var is Dictionary:
			var energy := energy_var as Dictionary
			_filmic_mat.set_shader_parameter("music_bass", clampf(float(energy.get("bass", 0.0)), 0.0, 1.0))
			_filmic_mat.set_shader_parameter("music_pulse", clampf(float(energy.get("pulse", 0.0)), 0.0, 1.0))


func _clear_overlays() -> void:
	_clear_hit_stop()
	_kill_tween(_shake_tween)
	_kill_tween(_flash_tween)
	_kill_tween(_low_hp_tween)
	_kill_tween(_toast_tween)
	_kill_tween(_title_tween)
	_kill_tween(_spell_tween)
	_kill_tween(_spell_particle_timer)
	_kill_tween(_combat_vfx_tween)
	_kill_tween(_combat_particle_timer)
	_kill_tween(_lantern_glow_tween)
	_kill_tween(_item_banner_tween)
	_kill_tween(_impact_tween)
	_kill_tween(_intertitle_poll_tween)
	_notif_gen += 1
	_title_gen += 1
	_notif_queue.clear()
	_notif_active = false
	_notif_active_entry = {}
	_notif_active_key = ""
	_notif_active_item_name = ""
	_notif_active_type = ""
	_title_card_active = false
	_title_active_key = ""
	_active_damage_labels.clear()
	_shaking = false
	_impact_pulse = 0.0
	set_process(false)
	if is_instance_valid(_item_banner_panel):
		_item_banner_panel.queue_free()
	if is_instance_valid(_stage_vfx_root):
		_stage_vfx_root.queue_free()
	if is_instance_valid(_stage_canvas):
		_stage_canvas.queue_free()
	if is_instance_valid(_overlay_root):
		_overlay_root.queue_free()
	_stage_vfx_root = null
	_stage_vfx_host = null
	_stage_vfx_in_scene = false
	_stage_canvas = null
	_overlay_root = null
	_filmic_rect = null
	_filmic_mat = null
	_sanity_rect = null
	_sanity_material = null
	_weather = null
	_spell_rect = null
	_spell_mat = null
	_spell_particles = null
	_combat_vfx_rect = null
	_combat_vfx_mat = null
	_combat_particles = null
	_damage_layer = null
	_lantern_glow_rect = null
	_item_banner_panel = null
	_item_banner_icon = null
	_item_banner_title = null
	_item_banner_sub = null
	_low_hp_rect = null
	_flash_rect = null
	_toast_anchor = null
	_toast_panel = null
	_title_overlay = null


func _stop_shake() -> void:
	_kill_tween(_shake_tween)
	if _shaking and is_instance_valid(_target):
		_target.position = _target_base_pos
	_shaking = false


func _update_sanity_visual() -> void:
	if not is_instance_valid(_sanity_rect) or _sanity_material == null:
		return
	_sanity_material.set_shader_parameter("sanity_ratio", _sanity_ratio)
	_sanity_material.set_shader_parameter("quality_level", 2.0 if _fx_tier == "high" else (1.0 if _fx_tier == "medium" else 0.0))
	_sanity_rect.visible = _motion and _fx_tier != "low" and DisplayServer.get_name() != "headless" and _sanity_ratio <= 0.65


func _update_filmic_visual() -> void:
	if not is_instance_valid(_filmic_rect) or _filmic_mat == null:
		return
	# Keep post-process OFF by default so 2K artwork & UI render in 100% true original RGB colors.
	# Only activates briefly for transient horror impact_pulse flashes.
	var active_post := _motion and DisplayServer.get_name() != "headless" and _fx_tier != "low" and _impact_pulse > 0.005
	_filmic_mat.set_shader_parameter("strength", clampf(_impact_pulse, 0.0, 1.0))
	_filmic_mat.set_shader_parameter("quality_level", 2.0 if _fx_tier == "high" else (1.0 if _fx_tier == "medium" else 0.0))
	_filmic_mat.set_shader_parameter("impact_pulse", _impact_pulse)
	_filmic_rect.visible = active_post
	set_process(active_post)


func _update_low_hp() -> void:
	if not is_instance_valid(_low_hp_rect):
		return
	var active := (not _modal_open) and _low_hp_ratio > 0.0 and _low_hp_ratio <= 0.35
	if not active:
		_kill_tween(_low_hp_tween)
		_low_hp_rect.hide()
		return
	var severity := 1.0 - clampf(_low_hp_ratio / 0.35, 0.0, 1.0)
	var min_a := lerpf(0.24, 0.42, severity)
	var max_a := lerpf(0.46, 0.78, severity)
	_low_hp_rect.show()
	if not _motion or _fx_tier == "low" or not is_inside_tree():
		_kill_tween(_low_hp_tween)
		_low_hp_rect.modulate.a = (min_a + max_a) * 0.5
		return
	if is_instance_valid(_low_hp_tween) and _low_hp_tween.is_running():
		return
	_kill_tween(_low_hp_tween)
	_low_hp_rect.modulate.a = min_a
	_low_hp_tween = create_tween().bind_node(_low_hp_rect).set_loops()
	_low_hp_tween.tween_property(_low_hp_rect, "modulate:a", max_a, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_low_hp_tween.tween_property(_low_hp_rect, "modulate:a", min_a, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _apply_weather() -> void:
	if not is_instance_valid(_weather):
		return
	if _weather_paused or not _motion or _fx_tier == "low" or _weather_kind == "none" or not is_inside_tree():
		_weather.emitting = false
		_weather.hide()
		return

	var view := _stage_size()
	var scale_amt := 1.0 if _fx_tier == "high" else 0.58
	# Reserve 18 particles for simultaneous spell/combat bursts so total <= 60 ALWAYS.
	var weather_cap := 42
	_weather.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_weather.local_coords = false
	_weather.direction = Vector2.ZERO
	_weather.spread = 25.0
	_weather.gravity = Vector2.ZERO
	_weather.scale_amount_min = 1.0
	_weather.scale_amount_max = 1.0
	_weather.angle_min = 0.0
	_weather.angle_max = 0.0

	match _weather_kind:
		"fog":
			_weather.texture = _soft_tex
			_weather.position = view * Vector2(0.5, 0.55)
			_weather.emission_rect_extents = Vector2(view.x * 0.65, view.y * 0.42)
			_weather.amount = mini(weather_cap, maxi(6, roundi(18 * scale_amt)))
			_weather.lifetime = 6.5
			_weather.preprocess = 2.0
			_weather.direction = Vector2(1.0, 0.05)
			_weather.spread = 14.0
			_weather.initial_velocity_min = 16.0
			_weather.initial_velocity_max = 38.0
			_weather.scale_amount_min = 5.5
			_weather.scale_amount_max = 11.0
			_weather.color = Color(0.72, 0.84, 0.86, 0.08)
		"rain":
			_weather.texture = _rain_tex
			_weather.position = Vector2(view.x * 0.54, -12.0)
			_weather.emission_rect_extents = Vector2(view.x * 0.62, 6.0)
			_weather.amount = mini(weather_cap, maxi(12, roundi(42 * scale_amt)))
			_weather.lifetime = clampf((view.y + 40.0) / 760.0, 0.8, 2.2)
			_weather.preprocess = 1.0
			_weather.direction = Vector2(-0.16, 1.0)
			_weather.spread = 4.0
			_weather.gravity = Vector2(0.0, 120.0)
			_weather.initial_velocity_min = 700.0
			_weather.initial_velocity_max = 920.0
			_weather.scale_amount_min = 0.8
			_weather.scale_amount_max = 1.3
			_weather.angle_min = 8.0
			_weather.angle_max = 10.0
			_weather.color = Color(0.68, 0.81, 0.88, 0.28)
		"snow":
			_weather.texture = _soft_tex
			_weather.position = Vector2(view.x * 0.5, -10.0)
			_weather.emission_rect_extents = Vector2(view.x * 0.62, 8.0)
			_weather.amount = mini(weather_cap, maxi(12, roundi(40 * scale_amt)))
			_weather.lifetime = 4.5
			_weather.preprocess = 1.5
			_weather.direction = Vector2(-0.22, 1.0)
			_weather.spread = 18.0
			_weather.gravity = Vector2(0.0, 18.0)
			_weather.initial_velocity_min = 90.0
			_weather.initial_velocity_max = 180.0
			_weather.scale_amount_min = 0.22
			_weather.scale_amount_max = 0.45
			_weather.color = Color(0.88, 0.92, 0.98, 0.42)
		"dust":
			_weather.texture = _soft_tex
			_weather.position = view * 0.5
			_weather.emission_rect_extents = view * 0.52
			_weather.amount = mini(weather_cap, maxi(8, roundi(26 * scale_amt)))
			_weather.lifetime = 5.5
			_weather.preprocess = 1.5
			_weather.direction = Vector2(0.3, -0.4)
			_weather.spread = 180.0
			_weather.gravity = Vector2(0.0, -3.0)
			_weather.initial_velocity_min = 6.0
			_weather.initial_velocity_max = 18.0
			_weather.scale_amount_min = 0.16
			_weather.scale_amount_max = 0.36
			_weather.color = Color(0.88, 0.79, 0.56, 0.24)
		"embers":
			_weather.texture = _soft_tex
			_weather.position = Vector2(view.x * 0.5, view.y + 10.0)
			_weather.emission_rect_extents = Vector2(view.x * 0.52, 8.0)
			_weather.amount = mini(weather_cap, maxi(8, roundi(28 * scale_amt)))
			_weather.lifetime = 3.2
			_weather.preprocess = 1.0
			_weather.direction = Vector2(0.08, -1.0)
			_weather.spread = 24.0
			_weather.gravity = Vector2(0.0, -24.0)
			_weather.initial_velocity_min = 60.0
			_weather.initial_velocity_max = 140.0
			_weather.scale_amount_min = 0.18
			_weather.scale_amount_max = 0.42
			_weather.color = Color(0.96, 0.50, 0.24, 0.58)

	_weather.show()
	_weather.emitting = true


func _build_toast_ui() -> void:
	_toast_anchor = Control.new()
	_toast_anchor.name = "ToastAnchor"
	_toast_anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_anchor.custom_minimum_size.y = 56
	_toast_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_anchor.visible = false
	_overlay_root.add_child(_toast_anchor)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_anchor.add_child(center)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_toast_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(row)

	_toast_tag = Label.new()
	_toast_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_tag.add_theme_font_size_override("font_size", 18)
	row.add_child(_toast_tag)

	var sep := Label.new()
	sep.text = "·"
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep.add_theme_color_override("font_color", Color("#6a5a44"))
	sep.add_theme_font_size_override("font_size", 18)
	row.add_child(sep)

	_toast_label = Label.new()
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.add_theme_color_override("font_color", Color("#e9e7db"))
	_toast_label.add_theme_font_size_override("font_size", 20)
	row.add_child(_toast_label)


func _hide_toast() -> void:
	if is_instance_valid(_toast_anchor):
		_toast_anchor.hide()


func _hide_item_banner() -> void:
	if is_instance_valid(_item_banner_panel):
		_item_banner_panel.hide()


func _finish_title_card(gen: int) -> void:
	if gen != _title_gen:
		return
	_skip_title_card(true)


func _build_title_card_ui() -> void:
	_title_overlay = Control.new()
	_title_overlay.name = "ChapterTitleCard"
	_title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.visible = false
	_title_overlay.gui_input.connect(_on_title_gui_input)
	_overlay_root.add_child(_title_overlay)

	_title_scrim = ColorRect.new()
	_title_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_scrim.color = Color(0.024, 0.024, 0.035, 1.0)
	_title_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(_title_scrim)

	_title_top_bar = ColorRect.new()
	_title_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title_top_bar.color = Color(0.008, 0.012, 0.018, 0.96)
	_title_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(_title_top_bar)

	_title_bottom_bar = ColorRect.new()
	_title_bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_title_bottom_bar.color = Color(0.008, 0.012, 0.018, 0.96)
	_title_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(_title_bottom_bar)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(center)

	_title_center = VBoxContainer.new()
	_title_center.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_center.add_theme_constant_override("separation", 10)
	_title_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_title_center)

	var ornament := Label.new()
	ornament.text = "◈"
	ornament.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ornament.add_theme_color_override("font_color", Color("#d8b978"))
	ornament.add_theme_font_size_override("font_size", 22)
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_center.add_child(ornament)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override("font_color", Color("#e9e7db"))
	_title_label.add_theme_font_size_override("font_size", 38)
	var serif := _load_serif_font()
	if serif != null:
		_title_label.add_theme_font_override("font", serif)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_center.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_color_override("font_color", Color("#a6bbc0"))
	_subtitle_label.add_theme_font_size_override("font_size", 20)
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_center.add_child(_subtitle_label)


func _on_title_gui_input(event: InputEvent) -> void:
	if not is_instance_valid(_title_overlay) or not _title_overlay.visible:
		return
	var clicked: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if clicked:
		_skip_title_card()
		_title_overlay.accept_event()


func _skip_title_card(pump_queue: bool = true) -> void:
	_title_gen += 1
	_title_card_active = false
	_title_active_key = ""
	_kill_tween(_title_tween)
	if is_instance_valid(_title_overlay):
		_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title_overlay.hide()
	if pump_queue:
		_pump_notifications()


func _build_item_banner_ui() -> void:
	_item_banner_panel = PanelContainer.new()
	_item_banner_panel.name = "ItemCardBanner"
	_item_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_banner_panel.visible = false
	_overlay_root.add_child(_item_banner_panel)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_item_banner_panel.add_child(row)

	_item_banner_icon = TextureRect.new()
	_item_banner_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_banner_icon.custom_minimum_size = Vector2(26, 26)
	_item_banner_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_item_banner_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_item_banner_icon)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)

	_item_banner_title = Label.new()
	_item_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_banner_title.add_theme_font_size_override("font_size", 22)
	col.add_child(_item_banner_title)

	_item_banner_sub = Label.new()
	_item_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_banner_sub.add_theme_font_size_override("font_size", 16)
	col.add_child(_item_banner_sub)


func _build_lantern_glow_texture() -> GradientTexture2D:
	if _lantern_glow_tex != null:
		return _lantern_glow_tex
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.36, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.80, 0.42, 0.75),
		Color(0.96, 0.62, 0.24, 0.34),
		Color(0.82, 0.40, 0.14, 0.08),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.34)
	tex.fill_to = Vector2(1.0, 0.34)
	tex.width = 256
	tex.height = 256
	_lantern_glow_tex = tex
	return tex


func _build_vignette_texture() -> GradientTexture2D:
	if _vignette_tex != null:
		return _vignette_tex
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.50, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(0.65, 0.08, 0.07, 0.0),
		Color(0.65, 0.08, 0.07, 0.0),
		Color(0.58, 0.06, 0.05, 0.45),
		Color(0.45, 0.04, 0.04, 0.85),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	_vignette_tex = tex
	return tex


func _get_toast_style(kind: String, accent: Color) -> StyleBoxFlat:
	var cached: StyleBoxFlat = _toast_styles.get(kind)
	if cached != null:
		return cached
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0c0b10f2")
	style.border_color = Color(accent.r, accent.g, accent.b, 0.80)
	style.set_border_width_all(1)
	style.border_width_left = 4
	style.set_corner_radius_all(4)
	style.content_margin_left = 14
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_toast_styles[kind] = style
	return style


func _get_item_banner_style(accent: Color) -> StyleBoxFlat:
	var key := accent.to_html(true)
	var cached: StyleBoxFlat = _item_banner_styles.get(key)
	if cached != null:
		return cached
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#0b0b10ee")
	st.border_color = Color(accent.r, accent.g, accent.b, 0.78)
	st.set_border_width_all(1)
	st.border_width_left = 4
	st.set_corner_radius_all(8)
	st.content_margin_left = 14
	st.content_margin_right = 18
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	_item_banner_styles[key] = st
	return st


func _load_cached_icon(ic_clean: String) -> Texture2D:
	if _icon_cache.has(ic_clean):
		return _icon_cache[ic_clean] as Texture2D
	var ic_path := "res://art/icons/%s.svg" % ic_clean
	var tex: Texture2D = load(ic_path) as Texture2D if ResourceLoader.exists(ic_path) else null
	_icon_cache[ic_clean] = tex
	return tex


func _ensure_particle_textures() -> void:
	if _soft_tex == null:
		var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
		var center := Vector2(11.5, 11.5)
		for y in 24:
			for x in 24:
				var d := Vector2(x, y).distance_to(center) / 11.5
				var a := clampf(1.0 - d * d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
		_soft_tex = ImageTexture.create_from_image(img)
	if _rain_tex == null:
		var rimg := Image.create(4, 28, false, Image.FORMAT_RGBA8)
		for y in 28:
			var t := float(y) / 27.0
			var va := sin(t * PI)
			for x in 4:
				var ha := 1.0 if (x == 1 or x == 2) else 0.45
				rimg.set_pixel(x, y, Color(1.0, 1.0, 1.0, va * ha))
		_rain_tex = ImageTexture.create_from_image(rimg)


func _load_serif_font() -> Font:
	if _cached_serif_font != null:
		return _cached_serif_font
	var path := "res://art/display.otf"
	if ResourceLoader.exists(path):
		_cached_serif_font = load(path) as Font
	return _cached_serif_font


func _resolve_audio() -> Object:
	if is_instance_valid(_audio_source):
		return _audio_source
	var p := get_parent()
	if p != null:
		var a: Variant = p.get("_audio")
		if a is Object and is_instance_valid(a as Object):
			_audio_source = a as Object
			return _audio_source
	if is_inside_tree():
		var node := get_node_or_null("/root/AudioDirector")
		if is_instance_valid(node):
			_audio_source = node
			return _audio_source
	return null


func _viewport_size() -> Vector2:
	if is_inside_tree() and get_viewport() != null:
		return get_viewport().get_visible_rect().size
	return Vector2(720.0, 1280.0)


func _connect_viewport() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	if not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)


func _on_viewport_resized() -> void:
	_apply_weather()


func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()
