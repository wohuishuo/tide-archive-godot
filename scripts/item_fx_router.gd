class_name ItemFXRouter
extends RefCounted
## Unified router dispatching synchronized VFX, SFX, secondary echoes, hit-stop, screen shake,
## and gothic activation banners for all 200 items & spells (safe no-op if fx/audio null).

const REGISTRY_PATH := "res://scripts/item_fx_registry.gd"
const FALLBACK_PROFILE := {
	"vfx_kind": "tool_scan",
	"sfx_id": "clue_stamp",
	"equip_sfx_id": "page_flip",
	"accent_color": Color("#d4af68"),
	"shake": 0.0,
	"hit_stop": 0.0,
	"light_boost": 0.0,
	"aura_tag": "",
	"icon_name": "gear",
}

static var _registry_script: GDScript = null
static var _registry_checked: bool = false


static func _get_registry() -> GDScript:
	if not _registry_checked:
		_registry_checked = true
		if ResourceLoader.exists(REGISTRY_PATH):
			_registry_script = load(REGISTRY_PATH) as GDScript
	return _registry_script


static func _lookup_item_profile(item_or_id: Variant) -> Dictionary:
	var reg := _get_registry()
	if reg != null and reg.has_method("profile_for"):
		var prof_var: Variant = reg.call("profile_for", item_or_id)
		if prof_var is Dictionary and not (prof_var as Dictionary).is_empty():
			return prof_var as Dictionary
	var prof := FALLBACK_PROFILE.duplicate(true)
	var name_str := _item_display_name(item_or_id)
	if name_str.contains("枪") or name_str.contains("步枪") or name_str.contains("左轮"):
		prof["vfx_kind"] = "shotgun" if name_str.contains("霰弹") else "gun"
		prof["sfx_id"] = "gun_shotgun" if name_str.contains("霰弹") else ("gun_rifle" if name_str.contains("步枪") else "gun_revolver")
		prof["equip_sfx_id"] = "revolver_cock"
		prof["accent_color"] = Color("#e06844")
		prof["shake"] = 0.65
		prof["hit_stop"] = 0.045
	elif name_str.contains("刀") or name_str.contains("剑") or name_str.contains("斧"):
		prof["vfx_kind"] = "slash"
		prof["sfx_id"] = "blade_slash"
		prof["equip_sfx_id"] = "blade_draw"
		prof["accent_color"] = Color("#d8dce8")
		prof["shake"] = 0.45
		prof["hit_stop"] = 0.035
	elif name_str.contains("急救") or name_str.contains("药") or name_str.contains("绷带") or name_str.contains("手术"):
		prof["vfx_kind"] = "heal"
		prof["sfx_id"] = "clue_stamp"
		prof["accent_color"] = Color("#63d19a")
	elif name_str.contains("灯") or name_str.contains("手电") or name_str.contains("火把"):
		prof["vfx_kind"] = "light"
		prof["sfx_id"] = "lantern_click"
		prof["equip_sfx_id"] = "lantern_click"
		prof["accent_color"] = Color("#f0be6a")
		prof["light_boost"] = 0.7
	return prof


static func _lookup_spell_profile(spell_id: String) -> Dictionary:
	var reg := _get_registry()
	if reg != null and reg.has_method("spell_profile"):
		var prof_var: Variant = reg.call("spell_profile", spell_id)
		if prof_var is Dictionary and not (prof_var as Dictionary).is_empty():
			return prof_var as Dictionary
	var prof := FALLBACK_PROFILE.duplicate(true)
	prof["vfx_kind"] = "spell"
	prof["sfx_id"] = "spell_chant_surge"
	prof["accent_color"] = Color("#b488f0")
	prof["shake"] = 0.45
	prof["hit_stop"] = 0.05
	prof["icon_name"] = "spell"
	return prof


static func _item_display_name(item_or_id: Variant) -> String:
	if item_or_id is Dictionary:
		var d := item_or_id as Dictionary
		return str(d.get("name", d.get("id", "物品"))).strip_edges()
	return str(item_or_id).strip_edges()


static func _play_sfx(audio: Object, sfx_id: String) -> void:
	if audio == null or not is_instance_valid(audio) or sfx_id.is_empty():
		return
	if audio.has_method("play_sfx"):
		audio.call("play_sfx", sfx_id)
	elif audio.has_method("play"):
		audio.call("play", sfx_id)


static func _play_delayed_sfx(anchor: Object, audio: Object, sfx_id: String, delay_sec: float) -> void:
	if audio == null or not is_instance_valid(audio) or sfx_id.is_empty() or delay_sec <= 0.0:
		return
	if DisplayServer.get_name() == "headless":
		return
	var node := anchor as Node if (anchor is Node and is_instance_valid(anchor)) else (audio as Node if audio is Node and is_instance_valid(audio) else null)
	if node == null or not node.is_inside_tree():
		return
	var tree := node.get_tree()
	if tree == null:
		return
	var timer := tree.create_timer(delay_sec, true, false, true)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(audio):
			_play_sfx(audio, sfx_id)
	)


static func play_item_use(item_or_id: Variant, fx: Object, audio: Object, stage_pos: Vector2 = Vector2(-1.0, -1.0), is_crit: bool = false) -> Dictionary:
	var prof := _lookup_item_profile(item_or_id)
	var vfx_kind := str(prof.get("vfx_kind", "tool_scan"))
	var sfx_id := str(prof.get("sfx_id", "clue_stamp"))
	var accent: Color = prof.get("accent_color", Color("#d4af68")) as Color
	var shake_ratio := clampf(float(prof.get("shake", 0.0)), 0.0, 1.0)
	var hit_stop_sec := clampf(float(prof.get("hit_stop", 0.0)), 0.0, 0.08)
	var item_name := _item_display_name(item_or_id)
	var icon_name := str(prof.get("icon_name", "gear"))

	_play_sfx(audio, sfx_id)
	if is_crit:
		_play_delayed_sfx(fx, audio, "crit_gong", 0.05)
	elif vfx_kind in ["gun", "shotgun"]:
		_play_delayed_sfx(fx, audio, "shell_casing", 0.22)
	elif vfx_kind in ["slash", "blunt"]:
		_play_delayed_sfx(fx, audio, "hit_flesh", 0.06)

	if fx != null and is_instance_valid(fx):
		if fx.has_method("play_combat_vfx"):
			fx.call("play_combat_vfx", "crit" if is_crit else vfx_kind, stage_pos)
			if is_crit and vfx_kind != "crit":
				fx.call("play_combat_vfx", vfx_kind, stage_pos)
		if hit_stop_sec > 0.005 and fx.has_method("trigger_hit_stop"):
			fx.call("trigger_hit_stop", minf(0.08, hit_stop_sec * (1.35 if is_crit else 1.0)))
		if shake_ratio > 0.02 and fx.has_method("shake"):
			fx.call("shake", lerpf(3.0, 13.0, shake_ratio) * (1.25 if is_crit else 1.0), 0.28)
		if not item_name.is_empty() and fx.has_method("play_item_card_banner"):
			var sub := "暴击 · 效果倍增" if is_crit else "道具启动"
			fx.call("play_item_card_banner", item_name, sub, icon_name, accent)
	return prof


static func play_item_equip(item_or_id: Variant, fx: Object, audio: Object) -> Dictionary:
	var prof := _lookup_item_profile(item_or_id)
	var equip_sfx := str(prof.get("equip_sfx_id", "page_flip"))
	var accent: Color = prof.get("accent_color", Color("#d4af68")) as Color
	var light_boost := clampf(float(prof.get("light_boost", 0.0)), 0.0, 1.0)
	var item_name := _item_display_name(item_or_id)
	var icon_name := str(prof.get("icon_name", "gear"))

	_play_sfx(audio, equip_sfx)
	if fx != null and is_instance_valid(fx):
		if fx.has_method("play_item_card_banner"):
			fx.call("play_item_card_banner", item_name, "已装备就绪", icon_name, accent)
		if light_boost > 0.01 and fx.has_method("set_lantern_glow"):
			fx.call("set_lantern_glow", light_boost)
	return prof


static func play_armor_absorb(absorbed_dmg: int, fx: Object, audio: Object, stage_pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	if absorbed_dmg <= 0:
		return
	_play_sfx(audio, "armor_ricochet")
	if fx != null and is_instance_valid(fx):
		if fx.has_method("play_combat_vfx"):
			fx.call("play_combat_vfx", "armor_block", stage_pos)
		if fx.has_method("spawn_damage_number"):
			fx.call("spawn_damage_number", "护甲抵挡 -%d" % absorbed_dmg, Color("#c6d6ea"), stage_pos, false)


static func play_spell_cast(spell_id: String, fx: Object, audio: Object, stage_pos: Vector2 = Vector2(-1.0, -1.0)) -> Dictionary:
	var prof := _lookup_spell_profile(spell_id)
	var sfx_id := str(prof.get("sfx_id", "spell_chant_surge"))
	var accent: Color = prof.get("accent_color", Color("#b488f0")) as Color
	var shake_ratio := clampf(float(prof.get("shake", 0.45)), 0.0, 1.0)
	var hit_stop_sec := clampf(float(prof.get("hit_stop", 0.045)), 0.0, 0.08)

	_play_sfx(audio, sfx_id)
	if fx != null and is_instance_valid(fx):
		var c_uv := Vector2(0.5, 0.30)
		if stage_pos.x >= 0.0 and stage_pos.y >= 0.0 and fx.has_method("_stage_pos_to_local_and_uv"):
			var mapped: Dictionary = fx.call("_stage_pos_to_local_and_uv", stage_pos)
			c_uv = mapped.get("uv", c_uv) as Vector2
		if fx.has_method("play_spell_fx"):
			fx.call("play_spell_fx", spell_id, accent, c_uv, 1.05)
		if fx.has_method("play_combat_vfx"):
			fx.call("play_combat_vfx", "spell", stage_pos)
		if hit_stop_sec > 0.005 and fx.has_method("trigger_hit_stop"):
			fx.call("trigger_hit_stop", hit_stop_sec)
		if shake_ratio > 0.02 and fx.has_method("shake"):
			fx.call("shake", lerpf(3.0, 11.0, shake_ratio), 0.32)
	return prof
