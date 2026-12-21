class_name UiAaaAssets
extends RefCounted
## Central factory for Tide Archive's tactile dark-gothic AAA mobile UI assets.
## Exposes cached 9-slice plates, forged 3D metallic medallions, ornaments, GL-Compat shaders,
## folio framing helpers, and Android 15 edge-to-edge safe-area insets.
## Zero freed-lambda errors: all resize listeners resolve via get_instance_id()/instance_from_id().

const ROOT := "res://art/ui_aaa/"
const ICONS_ROOT := "res://art/ui_aaa/icons/"
const MATERIALS_ROOT := "res://art/ui_materials/"

const SHADER_FOIL := "res://art/ui_aaa/antique_foil.gdshader"
const SHADER_INK_DOCK := "res://art/ui_aaa/ink_wash_dock.gdshader"
const SHADER_MODAL_BLOOM := "res://art/ui_aaa/modal_bloom.gdshader"

## Exact 9-slice contracts measured by ui-tex-1..4 + baked drop-shadow expand_margins:
## [filename, tex_L, tex_T, tex_R, tex_B, content_L, content_T, content_R, content_B, exp_L, exp_T, exp_R, exp_B]
const PLATE_SPECS := {
	"title_cta_ribbon": ["title_cta_ribbon.png", 152, 38, 152, 38, 96, 18, 96, 18, 18, 18, 18, 18],
	"title_sub_plaque": ["title_sub_plaque.png", 52, 28, 52, 28, 36, 14, 36, 14, 8, 8, 8, 8],
	"choice_tarot_plate": ["choice_tarot_plate.png", 84, 26, 84, 26, 76, 18, 76, 18, 10, 10, 10, 10],
	"choice_danger_plate": ["choice_danger_plate.png", 88, 26, 88, 26, 80, 18, 80, 18, 10, 10, 10, 10],
	"speaker_banner_lacquer": ["speaker_banner_lacquer.png", 64, 18, 96, 18, 62, 12, 84, 12, 10, 12, 10, 12],
	"dialogue_ink_dock": ["dialogue_ink_dock.png", 120, 110, 120, 48, 32, 36, 32, 24, 0, 0, 0, 0],
	"hud_top_hardware": ["hud_top_hardware.png", 160, 16, 160, 68, 24, 12, 24, 24, 0, 0, 0, 0],
	"combat_deck_steel": ["combat_deck_steel.png", 48, 24, 48, 24, 36, 12, 36, 12, 8, 10, 8, 10],
	"combat_attack_plate": ["combat_attack_plate.png", 58, 24, 58, 24, 44, 12, 44, 12, 8, 10, 8, 10],
	"boss_bar_ornate": ["boss_bar_ornate.png", 96, 30, 96, 30, 48, 18, 48, 18, 8, 8, 8, 8],
	"slot_socket_frame": ["slot_socket_frame.png", 44, 44, 44, 44, 20, 20, 20, 20, 4, 4, 4, 4],
	"tab_ribbon_active": ["tab_ribbon_active.png", 32, 16, 32, 20, 20, 8, 20, 12, 4, 4, 4, 6],
	"modal_folio_frame": ["modal_folio_frame.png", 60, 60, 60, 60, 46, 48, 46, 48, 0, 0, 0, 0],
	"case_folder_cover": ["case_folder_cover.png", 48, 60, 48, 44, 28, 36, 28, 28, 4, 4, 4, 4],
	"armory_ledger_bg": ["armory_ledger_bg.png", 48, 28, 48, 28, 28, 16, 28, 16, 0, 0, 0, 0],
	"grimoire_folio_bg": ["grimoire_folio_bg.png", 36, 36, 36, 36, 28, 24, 28, 24, 0, 0, 0, 0],
}

const MEDALLION_FILES := {
	"act_attack": "act_attack.png",
	"act_dodge": "act_dodge.png",
	"act_counter": "act_counter.png",
	"act_heal": "act_heal.png",
	"act_cover": "act_cover.png",
	"act_range": "act_range.png",
	"act_evac": "act_evac.png",
	"act_spell": "act_spell.png",
	"nav_cases": "nav_cases.png",
	"nav_save": "nav_save.png",
	"nav_gallery": "nav_gallery.png",
	"nav_settings": "nav_settings.png",
	"nav_bag": "nav_bag.png",
	"nav_notebook": "nav_notebook.png",
	"nav_map": "nav_map.png",
	"nav_deduce": "nav_deduce.png",
}

const ORNAMENT_FILES := {
	"divider_ornate": ROOT + "divider_ornate.png",
	"corner_filigree": ROOT + "corner_filigree.png",
	"stamp_classified": ROOT + "stamp_classified.png",
	"dialogue_ink_dock": ROOT + "dialogue_ink_dock.png",
	"hud_top_hardware": ROOT + "hud_top_hardware.png",
	"boss_bar_ornate": ROOT + "boss_bar_ornate.png",
	"armory_ledger_bg": ROOT + "armory_ledger_bg.png",
	"grimoire_folio_bg": ROOT + "grimoire_folio_bg.png",
	"title_icon_bezel": ROOT + "title_icon_bezel.png",
	"case_folder_cover": ROOT + "case_folder_cover.png",
	"wax_seal_crimson": MATERIALS_ROOT + "wax_seal_crimson.png",
	"wax_seal_gold": MATERIALS_ROOT + "wax_seal_gold.png",
}

const META_FOIL_RESIZED := &"_aaa_foil_resized"
const META_INK_RESIZED := &"_aaa_ink_resized"
const META_BLOOM_RESIZED := &"_aaa_bloom_resized"
const META_FOIL_PLATE_KEY := &"_aaa_foil_plate_key"
const META_LAST_ASPECT := &"_aaa_last_aspect"
const META_LAST_RECT_SIZE := &"_aaa_last_rect_size"
const META_SHARED_MAT_TPL := &"_aaa_shared_mat_tpl"

const ITEMS_ROOT := "res://art/ui_items/"
const ITEM_STEMS := [
	"item_armor", "item_blade", "item_blunt", "item_explosive", "item_lantern",
	"item_medical", "item_occult", "item_radio", "item_revolver", "item_rifle",
	"item_shotgun", "item_tool", "item_valuable",
]

## Core shaders compiled once offscreen during boot so first page switch has zero GLSL compile stall.
const PREWARM_SHADERS := [
	{"path": SHADER_INK_DOCK, "params": {"texture_mix": 1.0, "active": 1.0}},
	{"path": SHADER_FOIL, "params": {"overlay_only": 0.0, "hover_amount": 0.5, "press_amount": 0.2}},
	{"path": SHADER_MODAL_BLOOM, "params": {"reveal_01": 0.5}},
	{"path": "res://art/live2d_composite.gdshader", "params": {}},
	{"path": "res://art/monster_live2d.gdshader", "params": {}},
	{"path": "res://art/weather_fx.gdshader", "params": {}},
	{"path": "res://art/scene_parallax_25d.gdshader", "params": {}},
	{"path": "res://art/cinema_grade.gdshader", "params": {}},
	{"path": "res://art/uv_reveal.gdshader", "params": {}},
	{"path": "res://art/transition_ink.gdshader", "params": {"progress": 0.5, "mode": 0}},
	{"path": "res://art/ui_gothic_plate.gdshader", "params": {}},
	{"path": "res://art/ui_liquid_gauge.gdshader", "params": {"fill_ratio": 0.6, "trail_ratio": 0.8}},
	{"path": "res://art/san_madness.gdshader", "params": {}},
	{"path": "res://art/combat_vfx.gdshader", "params": {}},
	{"path": "res://art/grain.gdshader", "params": {}},
]

const PREWARM_FONTS := [
	{"path": "res://art/interface.otf", "sizes": [18, 20, 22, 24, 26, 28]},
	{"path": "res://art/display.otf", "sizes": [24, 28, 32]},
]

const PREWARM_CJK_SEED := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz+-×÷·—…：；，。！？（）【】《》、%/$.#\"'「」『』调查员案件档案开始继续设置存档读档回放剧照图鉴留声机规则暂停返回关闭确认取消确定购买装备卸下使用施放撤离目标线索理智生命魔法力量体质体型敏捷外貌智力意志教育幸运信用评级侦查聆听观察推理心理学说服话术恐吓取悦潜行闪避斗殴射击急救医学锁匠机械电气导航追踪考古人类博物科学历史神秘学克苏鲁神话武器护具行囊道具随身手枪步枪霰弹刀匕首提灯无线电急救包护符旧印秘术咒语吟唱检定成功失败常规困难极难孤注一掷大成大败死亡重伤轻伤疯狂余分时日夜第幕章节点前往查看切换筛选全部可负担已拥有已解锁未解锁播放停止音轨章节摘要手帐时间线复盘推进跳过自动隐藏菜单标题界面音效音乐语速字号透明度动态效果高中低标准新建删改名备注保存载入导出复制说明提示警告详情属性技能职业成长预算剩余金额已装备未装备主副槽位背包补给站诊所密档"

const NON_NINESLICE_ORNAMENTS := {
	"divider_ornate": true,
	"corner_filigree": true,
	"stamp_classified": true,
	"title_icon_bezel": true,
	"wax_seal_crimson": true,
	"wax_seal_gold": true,
}

const MAT_TEMPLATE_CACHE_LIMIT := 64
const SB_CACHE_LIMIT := 256

static var _tex_cache: Dictionary = {}
static var _mip_tex_cache: Dictionary = {}
static var _shader_cache: Dictionary = {}
static var _plate_sb_cache: Dictionary = {}
static var _plate_states_cache: Dictionary = {}
static var _mat_template_cache: Dictionary = {}
static var _prewarm_assets_done := false
static var _prewarm_shaders_done := false
static var _prewarm_node_id := 0
static var _prewarm_queued := false


## Self-freeing behind-backdrop CanvasLayer that draws tiny 4x4 shader quads and tiny CJK seed labels
## over a few boot frames so Godot 4 GL Compatibility compiles GLSL programs and rasterizes common
## CJK font atlas glyphs before the player opens any UI page.
class _ShaderPrewarmLayer extends CanvasLayer:
	var _entries: Array = []
	var _font_entries: Array = []
	var _batch_size: int = 3
	var _cursor: int = 0
	var _font_cursor: int = 0
	var _active_nodes: Array[Control] = []
	var _white_tex: ImageTexture = null
	var _settled_frames: int = 0
	var _glyph_seed: String = ""

	func setup(entries: Array, batch_size: int, font_entries: Array = [], glyph_seed: String = "") -> void:
		name = "_UiShaderPrewarm"
		layer = -128
		_entries = entries
		_font_entries = font_entries
		_batch_size = maxi(1, batch_size)
		_glyph_seed = glyph_seed
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white_tex = ImageTexture.create_from_image(img)
		process_mode = Node.PROCESS_MODE_ALWAYS
		set_process(true)
		_spawn_next_batch()

	func _process(_delta: float) -> void:
		_settled_frames += 1
		if _settled_frames < 1:
			return
		_clear_active()
		_settled_frames = 0
		if _cursor >= _entries.size() and _font_cursor >= _font_entries.size():
			_white_tex = null
			set_process(false)
			queue_free()
			return
		_spawn_next_batch()

	func _spawn_next_batch() -> void:
		if _cursor < _entries.size():
			if _white_tex == null:
				return
			var spawned := 0
			while _cursor < _entries.size() and spawned < _batch_size:
				var entry: Dictionary = _entries[_cursor]
				_cursor += 1
				var sh: Shader = entry.get("shader") as Shader
				if sh == null:
					continue
				var mat := ShaderMaterial.new()
				mat.shader = sh
				var params: Dictionary = entry.get("params", {})
				for pk: Variant in params.keys():
					mat.set_shader_parameter(str(pk), params[pk])
				var tr := TextureRect.new()
				tr.texture = _white_tex
				tr.material = mat
				tr.position = Vector2(float(spawned * 6), 0.0)
				tr.size = Vector2(4.0, 4.0)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.modulate = Color(1.0, 1.0, 1.0, 0.02)
				tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(tr)
				_active_nodes.append(tr)
				spawned += 1
			return
		# Font atlas pre-rasterization (2 size entries per frame behind opaque backdrop).
		if not _glyph_seed.is_empty():
			var fspawned := 0
			while _font_cursor < _font_entries.size() and fspawned < 2:
				var fentry: Dictionary = _font_entries[_font_cursor]
				_font_cursor += 1
				var fnt: Font = fentry.get("font") as Font
				if fnt == null:
					continue
				var lbl := Label.new()
				lbl.text = _glyph_seed
				lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
				lbl.add_theme_font_override("font", fnt)
				lbl.add_theme_font_size_override("font_size", int(fentry.get("size", 22)))
				lbl.position = Vector2(0.0, 0.0)
				lbl.size = Vector2(700.0, 400.0)
				lbl.modulate = Color(1.0, 1.0, 1.0, 0.01)
				lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(lbl)
				_active_nodes.append(lbl)
				fspawned += 1

	func _clear_active() -> void:
		for n: Control in _active_nodes:
			if is_instance_valid(n):
				n.material = null
				if n is TextureRect:
					(n as TextureRect).texture = null
				remove_child(n)
				n.queue_free()
		_active_nodes.clear()

	func _exit_tree() -> void:
		_clear_active()
		_white_tex = null
		_entries.clear()
		_font_entries.clear()


static func plate_texture(key: String) -> Texture2D:
	var k := _clean_key(key)
	if PLATE_SPECS.has(k):
		var spec: Array = PLATE_SPECS[k]
		return _load_tex(ROOT + str(spec[0]))
	if ORNAMENT_FILES.has(k):
		return _load_tex(str(ORNAMENT_FILES[k]))
	return _load_tex(ROOT + k + ".png")


static func plate_margins(key: String) -> Array:
	var k := _clean_key(key)
	if PLATE_SPECS.has(k):
		var spec: Array = PLATE_SPECS[k]
		return [int(spec[1]), int(spec[2]), int(spec[3]), int(spec[4])]
	return [0, 0, 0, 0]


## Returns an IMMUTABLE cached StyleBoxTexture (zero allocation on rebuild).
## NEVER mutate modulate_color or content_margin_* on the returned instance!
static func shared_plate_stylebox(key: String, tint: Color = Color.WHITE, content_override: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)) -> StyleBoxTexture:
	var k := _clean_key(key)
	var cache_key := "%s|%s|%.1f,%.1f,%.1f,%.1f" % [k, tint.to_html(true), content_override.x, content_override.y, content_override.z, content_override.w]
	if _plate_sb_cache.has(cache_key):
		return _plate_sb_cache[cache_key] as StyleBoxTexture
	var sb := StyleBoxTexture.new()
	var tex := plate_texture(k)
	if tex != null:
		sb.texture = tex
	sb.modulate_color = tint
	if PLATE_SPECS.has(k):
		var spec: Array = PLATE_SPECS[k]
		sb.texture_margin_left = float(spec[1])
		sb.texture_margin_top = float(spec[2])
		sb.texture_margin_right = float(spec[3])
		sb.texture_margin_bottom = float(spec[4])
		sb.content_margin_left = content_override.x if content_override.x >= 0.0 else float(spec[5])
		sb.content_margin_top = content_override.y if content_override.y >= 0.0 else float(spec[6])
		sb.content_margin_right = content_override.z if content_override.z >= 0.0 else float(spec[7])
		sb.content_margin_bottom = content_override.w if content_override.w >= 0.0 else float(spec[8])
		if spec.size() >= 13:
			sb.expand_margin_left = float(spec[9])
			sb.expand_margin_top = float(spec[10])
			sb.expand_margin_right = float(spec[11])
			sb.expand_margin_bottom = float(spec[12])
	else:
		sb.content_margin_left = content_override.x if content_override.x >= 0.0 else 16.0
		sb.content_margin_top = content_override.y if content_override.y >= 0.0 else 10.0
		sb.content_margin_right = content_override.z if content_override.z >= 0.0 else 16.0
		sb.content_margin_bottom = content_override.w if content_override.w >= 0.0 else 10.0
	if _plate_sb_cache.size() >= SB_CACHE_LIMIT:
		_plate_sb_cache.clear()
	_plate_sb_cache[cache_key] = sb
	return sb


## Mutation-safe copy derived from cached prototype (use shared_plate_stylebox() when immutable).
static func plate_stylebox(key: String, tint: Color = Color.WHITE, content_override: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)) -> StyleBoxTexture:
	return shared_plate_stylebox(key, tint, content_override).duplicate() as StyleBoxTexture


## Returns a Dictionary of IMMUTABLE cached StyleBoxTextures for normal/hover/pressed/disabled.
## Pass `tint` here instead of mutating modulate_color on returned StyleBoxTextures!
static func shared_plate_button_states(key: String, content_override: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0), tint: Color = Color.WHITE) -> Dictionary:
	var k := _clean_key(key)
	var cache_key := "%s|%s|%.1f,%.1f,%.1f,%.1f" % [k, tint.to_html(true), content_override.x, content_override.y, content_override.z, content_override.w]
	if _plate_states_cache.has(cache_key):
		return _plate_states_cache[cache_key] as Dictionary
	var states := {
		"normal": shared_plate_stylebox(k, tint, content_override),
		"hover": shared_plate_stylebox(k, Color(1.10, 1.07, 1.01, 1.0) * tint, content_override),
		"pressed": shared_plate_stylebox(k, Color(0.84, 0.78, 0.76, 1.0) * tint, content_override),
		"disabled": shared_plate_stylebox(k, Color(0.56, 0.54, 0.58, 0.72) * tint, content_override),
	}
	if _plate_states_cache.size() >= SB_CACHE_LIMIT:
		_plate_states_cache.clear()
	_plate_states_cache[cache_key] = states
	return states


## Mutation-safe copy derived from cached button state prototypes (use shared_plate_button_states() when immutable).
static func plate_button_states(key: String, content_override: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0), tint: Color = Color.WHITE) -> Dictionary:
	var src := shared_plate_button_states(key, content_override, tint)
	return {
		"normal": (src["normal"] as StyleBoxTexture).duplicate() as StyleBoxTexture,
		"hover": (src["hover"] as StyleBoxTexture).duplicate() as StyleBoxTexture,
		"pressed": (src["pressed"] as StyleBoxTexture).duplicate() as StyleBoxTexture,
		"disabled": (src["disabled"] as StyleBoxTexture).duplicate() as StyleBoxTexture,
	}


static func medallion(name: String) -> Texture2D:
	var k := _clean_key(name)
	if MEDALLION_FILES.has(k):
		return load_mipmapped_texture(ICONS_ROOT + str(MEDALLION_FILES[k]))
	var direct := ICONS_ROOT + k + ".png"
	return load_mipmapped_texture(direct)


static func ornament(name: String) -> Texture2D:
	var k := _clean_key(name)
	var path := str(ORNAMENT_FILES[k]) if ORNAMENT_FILES.has(k) else (ROOT + k + ".png")
	if NON_NINESLICE_ORNAMENTS.has(k):
		return load_mipmapped_texture(path)
	return _load_tex(path)


## Loads a Texture2D and generates cached mipmaps once if uncompressed so downscaled UI icons never shimmer on scroll.
static func load_mipmapped_texture(path: String) -> Texture2D:
	if _mip_tex_cache.has(path):
		return _mip_tex_cache[path] as Texture2D
	var base := _load_tex(path)
	var mip := ensure_mipmaps(base, path)
	_mip_tex_cache[path] = mip
	return mip


static func ensure_mipmaps(tex: Texture2D, cache_key: String = "") -> Texture2D:
	if tex == null:
		return null
	if not cache_key.is_empty() and _mip_tex_cache.has(cache_key):
		return _mip_tex_cache[cache_key] as Texture2D
	var img := tex.get_image()
	if img == null or img.is_empty() or img.is_compressed() or img.has_mipmaps():
		if not cache_key.is_empty():
			_mip_tex_cache[cache_key] = tex
		return tex
	if img.get_width() < 4 or img.get_height() < 4:
		if not cache_key.is_empty():
			_mip_tex_cache[cache_key] = tex
		return tex
	var copy_img := img.duplicate() as Image
	if copy_img == null:
		return tex
	if copy_img.generate_mipmaps() != OK:
		return tex
	var out := ImageTexture.create_from_image(copy_img)
	if not cache_key.is_empty():
		_mip_tex_cache[cache_key] = out
	return out


static func has_plate(key: String) -> bool:
	return plate_texture(key) != null


static func has_medallion(name: String) -> bool:
	return medallion(name) != null


static func make_plate_nine_patch(key: String, stretch_h: int = NinePatchRect.AXIS_STRETCH_MODE_STRETCH, stretch_v: int = NinePatchRect.AXIS_STRETCH_MODE_STRETCH) -> NinePatchRect:
	var np := NinePatchRect.new()
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np.texture = plate_texture(key)
	var m := plate_margins(key)
	np.patch_margin_left = int(m[0])
	np.patch_margin_top = int(m[1])
	np.patch_margin_right = int(m[2])
	np.patch_margin_bottom = int(m[3])
	np.axis_stretch_horizontal = stretch_h
	np.axis_stretch_vertical = stretch_v
	return np


static func make_divider(height_px: float = 24.0, tint: Color = Color.WHITE) -> Control:
	var tex := ornament("divider_ornate")
	if tex == null:
		var fallback := ColorRect.new()
		fallback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fallback.custom_minimum_size.y = 1.0
		fallback.color = Color("#c8a56655")
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return fallback
	var tr := TextureRect.new()
	tr.name = "_OrnateDivider"
	tr.texture = tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.custom_minimum_size = Vector2(0.0, height_px)
	tr.modulate = tint
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func attach_corner_filigree(ctrl: Control, corner_px: float = 40.0, inset_px: float = 6.0, tint: Color = Color(1.0, 1.0, 1.0, 0.88)) -> Control:
	if ctrl == null or not is_instance_valid(ctrl):
		return null
	var existing := ctrl.get_node_or_null("_CornerFiligreeLayer")
	if existing != null:
		ctrl.remove_child(existing)
		existing.queue_free()
	var tex := ornament("corner_filigree")
	if tex == null:
		return null
	var layer := Control.new()
	layer.name = "_CornerFiligreeLayer"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.modulate = tint
	var configs := [
		[Control.PRESET_TOP_LEFT, false, false, inset_px, inset_px],
		[Control.PRESET_TOP_RIGHT, true, false, -inset_px, inset_px],
		[Control.PRESET_BOTTOM_LEFT, false, true, inset_px, -inset_px],
		[Control.PRESET_BOTTOM_RIGHT, true, true, -inset_px, -inset_px],
	]
	for cfg: Array in configs:
		var c := TextureRect.new()
		c.texture = tex
		c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		c.custom_minimum_size = Vector2(corner_px, corner_px)
		c.size = Vector2(corner_px, corner_px)
		c.flip_h = bool(cfg[1])
		c.flip_v = bool(cfg[2])
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var preset := int(cfg[0])
		var ox := float(cfg[3])
		var oy := float(cfg[4])
		c.set_anchors_preset(preset)
		if preset == Control.PRESET_TOP_LEFT:
			c.offset_left = ox
			c.offset_top = oy
			c.offset_right = ox + corner_px
			c.offset_bottom = oy + corner_px
		elif preset == Control.PRESET_TOP_RIGHT:
			c.offset_left = ox - corner_px
			c.offset_top = oy
			c.offset_right = ox
			c.offset_bottom = oy + corner_px
		elif preset == Control.PRESET_BOTTOM_LEFT:
			c.offset_left = ox
			c.offset_top = oy - corner_px
			c.offset_right = ox + corner_px
			c.offset_bottom = oy
		else:
			c.offset_left = ox - corner_px
			c.offset_top = oy - corner_px
			c.offset_right = ox
			c.offset_bottom = oy
		layer.add_child(c)
	ctrl.add_child(layer)
	return layer


static func attach_folio_frame(panel: Control, with_corners: bool = false, with_bloom: bool = false, content_override: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)) -> StyleBoxTexture:
	if panel == null or not is_instance_valid(panel):
		return null
	var sb := shared_plate_stylebox("modal_folio_frame", Color.WHITE, content_override)
	if panel is PanelContainer or panel is Panel:
		panel.add_theme_stylebox_override("panel", sb)
	else:
		var old_bg := panel.get_node_or_null("_FolioFrameBg")
		if old_bg != null:
			panel.remove_child(old_bg)
			old_bg.queue_free()
		var np := make_plate_nine_patch("modal_folio_frame")
		np.name = "_FolioFrameBg"
		np.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		panel.add_child(np)
		panel.move_child(np, 0)
	if with_corners:
		attach_corner_filigree(panel, 36.0, 12.0, Color(1.0, 1.0, 1.0, 0.72))
	if with_bloom:
		apply_modal_bloom(panel)
	return sb


static func _get_template_material(cache_key: String, shader: Shader, params: Dictionary) -> ShaderMaterial:
	if _mat_template_cache.has(cache_key):
		return _mat_template_cache[cache_key] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_meta(META_SHARED_MAT_TPL, true)
	for k: Variant in params.keys():
		mat.set_shader_parameter(str(k), params[k])
	if _mat_template_cache.size() >= MAT_TEMPLATE_CACHE_LIMIT:
		_mat_template_cache.clear()
	_mat_template_cache[cache_key] = mat
	return mat


static func _opts_signature(prefix: String, opts: Dictionary) -> String:
	var keys := opts.keys()
	keys.sort()
	var parts: PackedStringArray = PackedStringArray([prefix])
	for k: Variant in keys:
		var ks := str(k)
		if ks == "shared" or ks == "plate_key":
			continue
		parts.append("%s=%s" % [ks, str(opts[k])])
	return "|".join(parts)


## Applies antique_foil.gdshader (localized brushed-brass micro-sheen, zero white laser stripe).
## On TextureRect/NinePatchRect shades directly (overlay_only=0.0).
## On Button/PanelContainer mounts a silhouette-matched `_FoilOverlay` child (overlay_only=1.0)
## so text stays crisp and UiMotion.attach_press_juice drives hover_amount/press_amount automatically.
## Pass `shared: true` for non-interactive static plates to share a single cached ShaderMaterial.
static func apply_foil(ctrl: Control, opts: Dictionary = {}) -> ShaderMaterial:
	if ctrl == null or not is_instance_valid(ctrl):
		return null
	var shader := _load_shader(SHADER_FOIL)
	if shader == null:
		return null
	var direct_plate := (ctrl is TextureRect) or (ctrl is NinePatchRect) or (ctrl is ColorRect)
	var params := {
		"overlay_only": float(opts.get("overlay_only", 0.0 if direct_plate else 1.0)),
		"foil_strength": float(opts.get("foil_strength", 0.62 if direct_plate else 0.56)),
		"idle_breath": float(opts.get("idle_breath", 0.22)),
		"hover_amount": float(opts.get("hover_amount", 0.0)),
		"press_amount": float(opts.get("press_amount", 0.0)),
		"sheen_radius": float(opts.get("sheen_radius", 0.46)),
		"rim_lift": float(opts.get("rim_lift", 0.88)),
		"rim_width_px": float(opts.get("rim_width_px", 2.6)),
		"time_scale": float(opts.get("time_scale", 1.0)),
	}
	if opts.has("brass_color"):
		params["brass_color"] = opts["brass_color"]
	if opts.has("lacquer_sheen_color"):
		params["lacquer_sheen_color"] = opts["lacquer_sheen_color"]
	if opts.has("rim_color"):
		params["rim_color"] = opts["rim_color"]

	var aspect := _control_aspect(ctrl, 4.2)
	var use_shared := bool(opts.get("shared", false))
	var mat: ShaderMaterial
	var target: Control = ctrl
	var plate_key := str(opts.get("plate_key", ""))
	var clean_pk := _clean_key(plate_key)

	if not direct_plate:
		var old_ov := ctrl.get_node_or_null("_FoilOverlay") as Control
		if old_ov != null and str(old_ov.get_meta(META_FOIL_PLATE_KEY, "")) == clean_pk:
			target = old_ov
		else:
			if old_ov != null:
				ctrl.remove_child(old_ov)
				old_ov.queue_free()
			var ov := _make_foil_overlay_for(ctrl, plate_key)
			ov.name = "_FoilOverlay"
			ov.set_meta(META_FOIL_PLATE_KEY, clean_pk)
			ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			if PLATE_SPECS.has(clean_pk):
				var pspec: Array = PLATE_SPECS[clean_pk]
				if pspec.size() >= 13:
					ov.offset_left = -float(pspec[9])
					ov.offset_top = -float(pspec[10])
					ov.offset_right = float(pspec[11])
					ov.offset_bottom = float(pspec[12])
			ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ctrl.add_child(ov)
			target = ov

	if use_shared:
		params["plate_aspect"] = snappedf(aspect, 0.25)
		mat = _get_template_material(_opts_signature("foil_s", params), shader, params)
		target.material = mat
		return mat

	var existing_mat := target.material as ShaderMaterial
	if existing_mat != null and existing_mat.shader == shader and not existing_mat.has_meta(META_SHARED_MAT_TPL):
		mat = existing_mat
		for pk: Variant in params.keys():
			mat.set_shader_parameter(str(pk), params[pk])
	else:
		var tpl := _get_template_material(_opts_signature("foil", params), shader, params)
		mat = tpl.duplicate() as ShaderMaterial
		mat.remove_meta(META_SHARED_MAT_TPL)
		target.material = mat
	mat.set_shader_parameter("plate_aspect", aspect)
	target.set_meta(META_LAST_ASPECT, aspect)

	if not target.has_meta(META_FOIL_RESIZED):
		target.set_meta(META_FOIL_RESIZED, true)
		var target_id := target.get_instance_id()
		target.resized.connect(func() -> void:
			var obj: Object = instance_from_id(target_id)
			if obj is Control:
				var c := obj as Control
				if c.material is ShaderMaterial and c.size.y > 1.0:
					var next_asp := clampf(c.size.x / maxf(c.size.y, 1.0), 0.25, 12.0)
					var prev_asp := float(c.get_meta(META_LAST_ASPECT, -1.0))
					if absf(next_asp - prev_asp) > 0.01:
						c.set_meta(META_LAST_ASPECT, next_asp)
						(c.material as ShaderMaterial).set_shader_parameter("plate_aspect", next_asp)
		)
	return mat


## Applies ink_wash_dock.gdshader (organic breathing sumi-ink atmospheric wash).
static func apply_ink_dock(ctrl: Control, opts: Dictionary = {}) -> ShaderMaterial:
	if ctrl == null or not is_instance_valid(ctrl):
		return null
	var shader := _load_shader(SHADER_INK_DOCK)
	if shader == null:
		return null
	var has_tex := (ctrl is TextureRect) or (ctrl is NinePatchRect)
	var params := {
		"texture_mix": float(opts.get("texture_mix", 1.0 if has_tex else 0.0)),
		"breath_speed": float(opts.get("breath_speed", 0.36)),
		"breath_amp": float(opts.get("breath_amp", 0.032)),
		"feather_height": float(opts.get("feather_height", 0.48)),
		"grain_amount": float(opts.get("grain_amount", 0.058)),
		"edge_feather_x": float(opts.get("edge_feather_x", 0.0)),
		"bottom_density": float(opts.get("bottom_density", 0.97)),
		"active": float(opts.get("active", 1.0)),
	}
	if opts.has("ink_color"):
		params["ink_color"] = opts["ink_color"]
	if opts.has("mist_color"):
		params["mist_color"] = opts["mist_color"]
	if opts.has("edge_rim_color"):
		params["edge_rim_color"] = opts["edge_rim_color"]
	if opts.has("time_override"):
		params["time_override"] = float(opts["time_override"])
	var init_size := ctrl.size if (ctrl.size.x > 2.0 and ctrl.size.y > 2.0) else Vector2(720.0, 280.0)
	var use_shared := bool(opts.get("shared", false))
	var mat: ShaderMaterial
	if use_shared:
		params["rect_aspect"] = init_size.snapped(Vector2(16.0, 16.0))
		mat = _get_template_material(_opts_signature("ink_s", params), shader, params)
		ctrl.material = mat
		return mat
	var existing_mat := ctrl.material as ShaderMaterial
	if existing_mat != null and existing_mat.shader == shader and not existing_mat.has_meta(META_SHARED_MAT_TPL):
		mat = existing_mat
		for pk: Variant in params.keys():
			mat.set_shader_parameter(str(pk), params[pk])
	else:
		var tpl := _get_template_material(_opts_signature("ink", params), shader, params)
		mat = tpl.duplicate() as ShaderMaterial
		mat.remove_meta(META_SHARED_MAT_TPL)
		ctrl.material = mat
	mat.set_shader_parameter("rect_aspect", init_size)
	ctrl.set_meta(META_LAST_RECT_SIZE, init_size)
	if not ctrl.has_meta(META_INK_RESIZED):
		ctrl.set_meta(META_INK_RESIZED, true)
		var ctrl_id := ctrl.get_instance_id()
		ctrl.resized.connect(func() -> void:
			var obj: Object = instance_from_id(ctrl_id)
			if obj is Control:
				var c := obj as Control
				if c.material is ShaderMaterial and c.size.x > 2.0 and c.size.y > 2.0:
					var prev_sz: Variant = c.get_meta(META_LAST_RECT_SIZE, Vector2.ZERO)
					if not (prev_sz is Vector2) or c.size.distance_squared_to(prev_sz as Vector2) > 1.0:
						c.set_meta(META_LAST_RECT_SIZE, c.size)
						(c.material as ShaderMaterial).set_shader_parameter("rect_aspect", c.size)
		)
	return mat


## Applies modal_bloom.gdshader (radial ink-spread reveal driven by reveal_01, zero-cost when 1.0).
static func apply_modal_bloom(ctrl: Control, opts: Dictionary = {}) -> ShaderMaterial:
	if ctrl == null or not is_instance_valid(ctrl):
		return null
	var shader := _load_shader(SHADER_MODAL_BLOOM)
	if shader == null:
		return null
	var params := {
		"reveal_01": float(opts.get("reveal_01", 1.0)),
		"noise_scale": float(opts.get("noise_scale", 5.2)),
		"edge_softness": float(opts.get("edge_softness", 0.044)),
		"ember_width": float(opts.get("ember_width", 0.028)),
		"ember_intensity": float(opts.get("ember_intensity", 0.92)),
		"ink_bleed": float(opts.get("ink_bleed", 0.68)),
	}
	if opts.has("bloom_center"):
		params["bloom_center"] = opts["bloom_center"]
	if opts.has("ember_color"):
		params["ember_color"] = opts["ember_color"]
	if opts.has("ink_color"):
		params["ink_color"] = opts["ink_color"]
	var aspect := _control_aspect(ctrl, 0.75)
	if bool(opts.get("shared", false)):
		params["aspect"] = snappedf(aspect, 0.1)
		var shared_mat := _get_template_material(_opts_signature("bloom_s", params), shader, params)
		ctrl.material = shared_mat
		return shared_mat
	var mat: ShaderMaterial
	var existing_mat := ctrl.material as ShaderMaterial
	if existing_mat != null and existing_mat.shader == shader and not existing_mat.has_meta(META_SHARED_MAT_TPL):
		mat = existing_mat
		for pk: Variant in params.keys():
			mat.set_shader_parameter(str(pk), params[pk])
	else:
		var tpl := _get_template_material(_opts_signature("bloom", params), shader, params)
		mat = tpl.duplicate() as ShaderMaterial
		mat.remove_meta(META_SHARED_MAT_TPL)
		ctrl.material = mat
	mat.set_shader_parameter("aspect", aspect)
	ctrl.set_meta(META_LAST_ASPECT, aspect)
	if not ctrl.has_meta(META_BLOOM_RESIZED):
		ctrl.set_meta(META_BLOOM_RESIZED, true)
		var ctrl_id := ctrl.get_instance_id()
		ctrl.resized.connect(func() -> void:
			var obj: Object = instance_from_id(ctrl_id)
			if obj is Control:
				var c := obj as Control
				if c.material is ShaderMaterial and c.size.y > 1.0:
					var next_asp := clampf(c.size.x / maxf(c.size.y, 1.0), 0.25, 4.0)
					var prev_asp := float(c.get_meta(META_LAST_ASPECT, -1.0))
					if absf(next_asp - prev_asp) > 0.01:
						c.set_meta(META_LAST_ASPECT, next_asp)
						(c.material as ShaderMaterial).set_shader_parameter("aspect", next_asp)
		)
	return mat


## Deferred boot-time warm-up trigger invoked safely from UiThemeBuilder.build().
static func prewarm_deferred() -> void:
	if _prewarm_queued or (_prewarm_assets_done and _prewarm_shaders_done):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	_prewarm_queued = true
	tree.process_frame.connect(_run_deferred_prewarm, Object.CONNECT_ONE_SHOT)


static func _run_deferred_prewarm() -> void:
	_prewarm_queued = false
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	prewarm(tree.root)


## Warms core UI textures (with mipmaps on downscaled icons/ornaments) and compiles core GLSL shaders
## offscreen behind the backdrop so first page switch has zero shader-compilation hitch.
static func prewarm(host: Node = null, batch_size: int = 3) -> void:
	if not _prewarm_assets_done:
		_prewarm_assets_done = true
		for pk: String in PLATE_SPECS.keys():
			plate_texture(pk)
			shared_plate_stylebox(pk)
		for mk: String in MEDALLION_FILES.keys():
			medallion(mk)
		for ok: String in ORNAMENT_FILES.keys():
			ornament(ok)
		for stem: String in ITEM_STEMS:
			load_mipmapped_texture(ITEMS_ROOT + stem + ".png")

	if _prewarm_shaders_done:
		return
	_prewarm_shaders_done = true
	var entries: Array = []
	for spec: Dictionary in PREWARM_SHADERS:
		var path := str(spec.get("path", ""))
		var sh := _load_shader(path)
		if sh != null:
			entries.append({"shader": sh, "params": spec.get("params", {})})
	if DisplayServer.get_name() == "headless" or entries.is_empty():
		return
	var mount: Node = host
	if mount == null or not is_instance_valid(mount):
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			mount = tree.root
	if mount == null or not is_instance_valid(mount):
		return
	if _prewarm_node_id != 0:
		var old_pw := instance_from_id(_prewarm_node_id)
		if old_pw != null and is_instance_valid(old_pw):
			return
	var font_entries: Array = []
	for fspec: Dictionary in PREWARM_FONTS:
		var fpath := str(fspec.get("path", ""))
		if not ResourceLoader.exists(fpath):
			continue
		var fnt := load(fpath) as Font
		if fnt == null:
			continue
		for sz_v: Variant in fspec.get("sizes", []):
			font_entries.append({"font": fnt, "size": int(sz_v)})
	var unique_seed := _dedupe_glyphs(PREWARM_CJK_SEED)
	var layer := _ShaderPrewarmLayer.new()
	layer.setup(entries, batch_size, font_entries, unique_seed)
	_prewarm_node_id = layer.get_instance_id()
	mount.add_child(layer)


static func _dedupe_glyphs(raw: String) -> String:
	var seen: Dictionary = {}
	var out := ""
	for i in raw.length():
		var ch := raw[i]
		if not seen.has(ch):
			seen[ch] = true
			out += ch
	return out


## Android 15 edge-to-edge safe-area insets in logical viewport pixels.
## Returns {left, top, right, bottom} scaled from DisplayServer.get_display_safe_area().
static func safe_insets(ctrl: Control = null, min_bottom_px: float = 0.0, min_side_px: float = 0.0) -> Dictionary:
	var left_px := 0.0
	var top_px := 0.0
	var right_px := 0.0
	var bottom_px := 0.0
	if DisplayServer.get_name() != "headless":
		var win_size := DisplayServer.window_get_size()
		var safe := DisplayServer.get_display_safe_area()
		if win_size.x > 0 and win_size.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			var vp_size := Vector2(win_size.x, win_size.y)
			if ctrl != null and is_instance_valid(ctrl) and ctrl.is_inside_tree():
				var vr := ctrl.get_viewport_rect().size
				if vr.x > 1.0 and vr.y > 1.0:
					vp_size = vr
			var sx := vp_size.x / float(win_size.x)
			var sy := vp_size.y / float(win_size.y)
			left_px = maxf(0.0, float(safe.position.x) * sx)
			top_px = maxf(0.0, float(safe.position.y) * sy)
			right_px = maxf(0.0, float(win_size.x - safe.end.x) * sx)
			bottom_px = maxf(0.0, float(win_size.y - safe.end.y) * sy)
	return {
		"left": maxf(left_px, min_side_px),
		"top": top_px,
		"right": maxf(right_px, min_side_px),
		"bottom": maxf(bottom_px, min_bottom_px),
	}


static func clear_caches() -> void:
	if _prewarm_node_id != 0:
		var obj := instance_from_id(_prewarm_node_id)
		if obj != null and is_instance_valid(obj):
			if obj is Node:
				var n := obj as Node
				if n.get_parent() != null:
					n.get_parent().remove_child(n)
				n.free()
		_prewarm_node_id = 0
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.process_frame.is_connected(_run_deferred_prewarm):
		tree.process_frame.disconnect(_run_deferred_prewarm)
	_prewarm_queued = false
	_prewarm_assets_done = false
	_prewarm_shaders_done = false
	_plate_states_cache.clear()
	_plate_sb_cache.clear()
	_mat_template_cache.clear()
	_mip_tex_cache.clear()
	_tex_cache.clear()
	_shader_cache.clear()


static func _make_foil_overlay_for(ctrl: Control, plate_key: String) -> Control:
	if not plate_key.is_empty() and PLATE_SPECS.has(_clean_key(plate_key)):
		return make_plate_nine_patch(plate_key)
	var sb: StyleBox = null
	if ctrl is Button:
		sb = ctrl.get_theme_stylebox("normal")
	elif ctrl is PanelContainer or ctrl is Panel:
		sb = ctrl.get_theme_stylebox("panel")
	if sb is StyleBoxTexture:
		var sbt := sb as StyleBoxTexture
		if sbt.texture != null:
			var np := NinePatchRect.new()
			np.texture = sbt.texture
			np.patch_margin_left = int(roundf(sbt.texture_margin_left))
			np.patch_margin_top = int(roundf(sbt.texture_margin_top))
			np.patch_margin_right = int(roundf(sbt.texture_margin_right))
			np.patch_margin_bottom = int(roundf(sbt.texture_margin_bottom))
			return np
	return ColorRect.new()


static func _control_aspect(ctrl: Control, fallback: float) -> float:
	if ctrl != null and ctrl.size.x > 1.0 and ctrl.size.y > 1.0:
		return clampf(ctrl.size.x / ctrl.size.y, 0.25, 12.0)
	if ctrl != null and ctrl.custom_minimum_size.x > 1.0 and ctrl.custom_minimum_size.y > 1.0:
		return clampf(ctrl.custom_minimum_size.x / ctrl.custom_minimum_size.y, 0.25, 12.0)
	return fallback


static func _clean_key(raw: String) -> String:
	var s := raw.strip_edges()
	if s.begins_with(ICONS_ROOT):
		s = s.substr(ICONS_ROOT.length())
	elif s.begins_with(ROOT):
		s = s.substr(ROOT.length())
	if s.ends_with(".png"):
		s = s.substr(0, s.length() - 4)
	return s


static func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_tex_cache[path] = tex
	return tex


static func _load_shader(path: String) -> Shader:
	if _shader_cache.has(path):
		return _shader_cache[path] as Shader
	var sh: Shader = null
	if ResourceLoader.exists(path):
		sh = load(path) as Shader
	_shader_cache[path] = sh
	return sh
