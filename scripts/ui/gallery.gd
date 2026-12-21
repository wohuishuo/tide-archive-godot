class_name UiGallery
extends RefCounted
## Curated Museum Archive — 4-Tab Gallery (剧照 | 图鉴 | 档案 | 留声机).
## Showcases 10 flagship 2K dark-gothic anime climax CGs (cg_v5_*) + 18 classic plates,
## 18-monster Bestiary Codex, Veteran Investigator Hall, and 21-track Antique Phonograph Jukebox.

const CaseDesk = preload("res://scripts/case_desk.gd")

const FLAGSHIP_CG_COUNT := 10
const SURFACE_CARD := Color("#191622ee")
const SURFACE_CARD_ALT := Color("#15131de8")
const SURFACE_CARD_LOCKED := Color("#100e16e8")
const BORDER_BRASS_SOFT := Color("#c8a56648")
const BORDER_BRASS_MED := Color("#c8a5666e")
const RAIL_CRIMSON := Color("#9c1b2e")
const HAIRLINE_RULE := Color("#c8a56624")

const CG_CATALOG := [
	# Flagship 2K Dark-Gothic Anime Climax Event CGs (10/10 Official Cases)
	{"id": "cg_v5_reef_ritual", "title": "暗礁神坛·深潜血誓", "case_id": "reef_oath", "case_title": "暗礁之下·深潜者之誓", "flagship": true},
	{"id": "cg_v5_sanatorium_eclipse", "title": "双日蚀·天台破晓", "case_id": "black_goat_sanatorium", "case_title": "黑山羊之院·黄衣残卷", "flagship": true},
	{"id": "cg_v5_bell_crimson", "title": "赤钟裂鸣·第十三响", "case_id": "thirteenth_bell", "case_title": "第十三声钟", "flagship": true},
	{"id": "cg_v5_bulltown_standoff", "title": "左轮对峙·荒镇夜火", "case_id": "bulltown_revolver", "case_title": "爱与左轮诗篇·公牛镇", "flagship": true},
	{"id": "cg_v5_beneath_abyss", "title": "地底深渊·枯骨回廊", "case_id": "beneath_ground", "case_title": "地面之下", "flagship": true},
	{"id": "cg_v5_night_ferry", "title": "夜渡孤舟·雾灯引魂", "case_id": "night_ferry", "case_title": "无人到站", "flagship": true},
	{"id": "cg_v5_glass_negative", "title": "暗房赤灯·底片现影", "case_id": "glass_negative", "case_title": "底片里的第四人", "flagship": true},
	{"id": "cg_v5_quiet_ward", "title": "寂夜病廊·荧光尽头", "case_id": "quiet_ward", "case_title": "病区熄灯以后", "flagship": true},
	{"id": "cg_v5_zero_echo", "title": "零点闸墩·回声裂谷", "case_id": "zero_echo", "case_title": "零点回声", "flagship": true},
	{"id": "cg_v5_last_signal", "title": "最后电波·风暴灯塔", "case_id": "last_signal", "case_title": "最后电波", "flagship": true},
	# Classic Story Event Plates
	{"id": "rf_cg_deep_one_rising", "title": "魔鬼礁深潜者升潮", "case_id": "reef_oath", "case_title": "暗礁之下·深潜者之誓"},
	{"id": "rf_cg_shoggoth_tunnel", "title": "潮汐暗道修格斯涌流", "case_id": "reef_oath", "case_title": "暗礁之下·深潜者之誓"},
	{"id": "rf_cg_elder_seal", "title": "旧印金辉震碎暗潮", "case_id": "reef_oath", "case_title": "暗礁之下·深潜者之誓"},
	{"id": "bg2_cg_hound_angles", "title": "锐角烟雾中的猎犬", "case_id": "black_goat_sanatorium", "case_title": "黑山羊之院·黄衣残卷"},
	{"id": "bg2_cg_dark_young", "title": "黑木祭坛幼崽苏醒", "case_id": "black_goat_sanatorium", "case_title": "黑山羊之院·黄衣残卷"},
	{"id": "bg2_cg_carcosa_eclipse", "title": "双日蚀与驱逐秘仪", "case_id": "black_goat_sanatorium", "case_title": "黑山羊之院·黄衣残卷"},
	{"id": "bg_cg_cabin_hole", "title": "木屋深井边缘", "case_id": "beneath_ground", "case_title": "地面之下"},
	{"id": "bg_cg_butcher_freezer", "title": "白霜冷库屠夫", "case_id": "beneath_ground", "case_title": "地面之下"},
	{"id": "bg_cg_king_ambush", "title": "枯骨王座强袭", "case_id": "beneath_ground", "case_title": "地面之下"},
	{"id": "bt_cg_campfire_shadows", "title": "荒原篝火错影", "case_id": "bulltown_revolver", "case_title": "爱与左轮诗篇·公牛镇"},
	{"id": "bt_cg_bone_regrowth", "title": "暗纹弹药与再生", "case_id": "bulltown_revolver", "case_title": "爱与左轮诗篇·公牛镇"},
	{"id": "bt_cg_climax_rift", "title": "蓝光熔轨与裂隙", "case_id": "bulltown_revolver", "case_title": "爱与左轮诗篇·公牛镇"},
	{"id": "bell_ritual", "title": "钟楼暗铸仪式", "case_id": "thirteenth_bell", "case_title": "第十三声钟"},
	{"id": "bell_dawn", "title": "雾散钟楼破晓", "case_id": "thirteenth_bell", "case_title": "第十三声钟"},
	{"id": "ferry_bell", "title": "渡口雾夜铜铃", "case_id": "night_ferry", "case_title": "无人到站"},
	{"id": "glass_print", "title": "底片显影时刻", "case_id": "glass_negative", "case_title": "底片里的第四人"},
	{"id": "echo_basin", "title": "水库闸墩夜雨", "case_id": "zero_echo", "case_title": "零点回声"},
	{"id": "ward_roof", "title": "疗养所天台晨光", "case_id": "quiet_ward", "case_title": "病区熄灯以后"},
]

const MUSIC_CATALOG := [
	{"id": "title", "title": "潮痕序曲", "mood": "主界面 · 哥特提琴与海雾钢琴"},
	{"id": "investigation_calm", "title": "雾港勘查", "mood": "探索 · 沉静弦乐与钟摆微鸣"},
	{"id": "investigation_tense", "title": "暗流渐起", "mood": "盘查 · 紧绷低音大提琴脉冲"},
	{"id": "danger", "title": "迫近危机", "mood": "遇险 · 急促定音鼓与铜管预警"},
	{"id": "eerie", "title": "禁忌回响", "mood": "诡异 · 玻璃琴泛音与寒风"},
	{"id": "bell_theme", "title": "第十三声钟", "mood": "主题 · 古刹青铜钟与低吟合唱"},
	{"id": "deep_sea_oath", "title": "深海旧誓", "mood": "暗礁 · 沉潜海渊弦乐挽歌"},
	{"id": "yellow_sanatorium", "title": "黄衣病栋", "mood": "疗养院 · 失真八音盒与微冷风管"},
	{"id": "western_theme", "title": "荒原左轮", "mood": "公牛镇 · 孤寂拨弦与铁轨风声"},
	{"id": "beneath_ground_theme", "title": "地底秘径", "mood": "深井 · 滴水共鸣与暗铜震荡"},
	{"id": "task_timer", "title": "午夜倒数", "mood": "限时 · 精密机械怀表与急弦"},
	{"id": "boss_mythos", "title": "旧日降临", "mood": "Boss 战 · 管风琴与雷鸣合唱"},
	{"id": "reef_oath_abyss", "title": "黑礁深渊", "mood": "深潜 · 宏大水下低频交响"},
	{"id": "carcosa_snow", "title": "毕宿五飞雪", "mood": "卡尔克萨 · 冰冷圣咏与孤笛"},
	{"id": "evacuation_chase", "title": "死线突围", "mood": "撤离 · 疾驰弦乐与螺旋桨脉冲"},
	{"id": "deduction_clockwork", "title": "发条推理", "mood": "推理板 · 清冷钢片琴与钟表齿轮"},
	{"id": "armory_noir", "title": "暗夜军械库", "mood": "补给 · 低调黑色爵士贝斯"},
	{"id": "madness_drone", "title": "理智边缘", "mood": "疯狂 · 不协和低频嗡鸣"},
	{"id": "tragedy_requiem", "title": "残卷安魂曲", "mood": "悲剧 · 独奏大提琴与哀歌"},
	{"id": "ending_good", "title": "破晓归航", "mood": "生还结局 · 温暖晨光弦乐"},
	{"id": "ending_bad", "title": "潮没档案", "mood": "沉沦结局 · 孤独尾音沉入深海"},
]

const WEAKNESS_LABELS := {
	"fire": "火焰", "magic": "秘术", "silver": "白银", "light": "强光", "sunlight": "强光",
	"electricity": "电击", "cold": "严寒", "water": "流水", "illusion": "破幻",
	"psychic": "精神", "banish": "驱逐术", "elder_sign": "旧印", "explosives": "爆破",
}

const MAX_THUMB_CACHE := 80
const CG_THUMB_MAX_W := 560
const CG_THUMB_MAX_H := 320
const MON_THUMB_MAX_W := 180
const MON_THUMB_MAX_H := 230
const SYNC_THUMB_BUDGET := 4

static var _thumb_cache: Dictionary = {}
static var _bestiary_monsters_cache: Dictionary = {}
static var _bestiary_loaded := false
static var _sb_cache: Dictionary = {}
static var _tab_states_cache: Dictionary = {}
static var _close_states_cache: Dictionary = {}

# Active Gallery modal state for flicker-free in-place tab switching & Jukebox toggles.
static var _active_modal_id := 0
static var _active_content_host_id := 0
static var _active_title_lbl_id := 0
static var _active_sub_lbl_id := 0
static var _active_scroll_id := 0
static var _active_tab := "cg"
static var _active_tab_btns: Dictionary = {}
static var _jb_tag_id := 0
static var _jb_title_id := 0
static var _jb_mood_id := 0
static var _jb_cur_id := ""
static var _jb_rows: Dictionary = {}


class _ThumbPump extends Node:
	var queue: Array[Dictionary] = []
	var ui_id := 0
	var scroll_id := 0
	var per_frame := 1

	func _process(_delta: float) -> void:
		if queue.is_empty():
			set_process(false)
			queue_free()
			return
		# Yield decoding while the user is actively dragging/flinging to prevent scroll hitches.
		if scroll_id != 0:
			var sc_obj := instance_from_id(scroll_id)
			if sc_obj != null and is_instance_valid(sc_obj):
				if bool(sc_obj.get("_pressed")) or absf(float(sc_obj.get("_velocity"))) > 180.0:
					return
		var ui_obj := instance_from_id(ui_id)
		var processed := 0
		while not queue.is_empty() and processed < per_frame:
			var job: Dictionary = queue.pop_front()
			var rect_obj := instance_from_id(int(job.get("rect_id", 0)))
			if not (rect_obj is TextureRect) or not is_instance_valid(rect_obj):
				continue
			var tex := UiGallery._load_or_build_thumb(
				ui_obj,
				str(job.get("art_id", "")),
				int(job.get("max_w", CG_THUMB_MAX_W)),
				int(job.get("max_h", CG_THUMB_MAX_H)),
				str(job.get("prefix", "cg"))
			)
			if tex != null:
				(rect_obj as TextureRect).texture = tex
			processed += 1


class PhonographDisc extends Control:
	var _audio_id := 0
	var _angle := 0.0
	var _playing := false

	func setup(audio_obj: Object, size_px: float = 84.0) -> void:
		_audio_id = audio_obj.get_instance_id() if is_instance_valid(audio_obj) else 0
		_playing = _query_playing()
		custom_minimum_size = Vector2(size_px, size_px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(DisplayServer.get_name() != "headless")

	func _query_playing() -> bool:
		var obj := instance_from_id(_audio_id)
		if obj is Object:
			var cur: Variant = (obj as Object).get("_current_music_id")
			return not str(cur).is_empty()
		return false

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_playing = _query_playing()
		if _playing:
			_angle = fmod(_angle + minf(delta, 0.05) * 1.15, TAU)
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(c.x, c.y) - 3.0
		if r <= 6.0:
			return
		draw_circle(c, r, Color("#0c0b10"))
		draw_arc(c, r, 0.0, TAU, 48, Color("#c8a566aa"), 2.0, true)
		for gi in 4:
			var gr := r * (0.48 + float(gi) * 0.115)
			draw_arc(c, gr, 0.0, TAU, 44, Color(0.78, 0.68, 0.52, 0.14 if gi % 2 == 0 else 0.08), 1.0, true)
		draw_arc(c, r * 0.72, _angle - 0.65, _angle + 0.65, 20, Color("#e2c68c44"), 3.0, true)
		draw_arc(c, r * 0.72, _angle + PI - 0.55, _angle + PI + 0.55, 20, Color("#e2c68c2e"), 2.5, true)
		var lr := r * 0.36
		draw_circle(c, lr, Color("#7e1727" if _playing else "#241920"))
		draw_arc(c, lr, 0.0, TAU, 32, Color("#c8a566cc"), 1.6, true)
		var mark_dir := Vector2(cos(_angle), sin(_angle))
		draw_line(c + mark_dir * (lr * 0.38), c + mark_dir * (lr * 0.80), Color("#e2c68ccc"), 1.8, true)
		draw_circle(c, maxf(3.0, r * 0.085), Color("#e2c68c"))
		draw_circle(c, maxf(1.5, r * 0.042), Color("#0d0c12"))


class SpectrumVisualizer extends Control:
	var _audio_id := 0
	var _levels := PackedFloat32Array([0.14, 0.24, 0.18, 0.32, 0.26, 0.19, 0.22, 0.14])
	var _peaks := PackedFloat32Array([0.18, 0.28, 0.22, 0.36, 0.30, 0.24, 0.26, 0.18])
	var _t := 0.0
	var _settled := false

	func setup(audio_obj: Object, size_vec: Vector2 = Vector2(148.0, 34.0)) -> void:
		_audio_id = audio_obj.get_instance_id() if is_instance_valid(audio_obj) else 0
		custom_minimum_size = size_vec
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_settled = false
		set_process(DisplayServer.get_name() != "headless")

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		var bass := 0.0
		var mid := 0.0
		var high := 0.0
		var pulse := 0.0
		var playing := false
		var obj := instance_from_id(_audio_id)
		if obj is Object:
			var cur: Variant = (obj as Object).get("_current_music_id")
			playing = not str(cur).is_empty()
			if playing and (obj as Object).has_method("get_music_energy"):
				var ev: Variant = (obj as Object).call("get_music_energy")
				if ev is Dictionary:
					var d := ev as Dictionary
					bass = clampf(float(d.get("bass", 0.0)), 0.0, 1.0)
					mid = clampf(float(d.get("mid", 0.0)), 0.0, 1.0)
					high = clampf(float(d.get("high", 0.0)), 0.0, 1.0)
					pulse = clampf(float(d.get("pulse", 0.0)), 0.0, 1.0)
		if not playing and _settled:
			return
		var dt := minf(delta, 0.05)
		_t += dt
		var still_moving := false
		for i in 8:
			var band := bass if i < 2 else (mid if i < 5 else high)
			var wave := 0.5 + 0.5 * sin(_t * (4.1 + float(i) * 0.72) + float(i) * 0.92)
			var target := (0.20 + band * 0.64 + pulse * 0.18) * (0.52 + 0.48 * wave) if playing else 0.10
			_levels[i] = lerpf(_levels[i], clampf(target, 0.10, 1.0), 1.0 - exp(-dt * 11.0))
			if _levels[i] >= _peaks[i]:
				_peaks[i] = _levels[i]
			else:
				_peaks[i] = maxf(_levels[i], _peaks[i] - dt * 0.42)
			if absf(_levels[i] - 0.10) > 0.004 or absf(_peaks[i] - 0.10) > 0.004:
				still_moving = true
		_settled = (not playing) and (not still_moving)
		queue_redraw()

	func _draw() -> void:
		var count := 8
		var gap := 6.0
		var total_gap := gap * float(count - 1)
		var bar_w := maxf(6.0, (size.x - total_gap) / float(count))
		var max_h := maxf(16.0, size.y - 6.0)
		var start_x := (size.x - (bar_w * float(count) + total_gap)) * 0.5
		draw_line(Vector2(start_x, size.y - 1.0), Vector2(size.x - start_x, size.y - 1.0), Color("#c8a56655"), 1.0)
		for i in count:
			var x := start_x + float(i) * (bar_w + gap)
			var h := clampf(_levels[i] * max_h, 4.0, max_h)
			var y := size.y - 2.0 - h
			draw_rect(Rect2(Vector2(x, size.y - 2.0 - max_h), Vector2(bar_w, max_h)), Color(0.05, 0.04, 0.07, 0.45), true)
			var base_col := UiThemeBuilder.BRASS_BRIGHT if i % 2 == 0 else Color("#b83546")
			var low_col := Color("#8c6d3a") if i % 2 == 0 else Color("#6e1422")
			draw_rect(Rect2(Vector2(x, y), Vector2(bar_w, h)), low_col, true)
			draw_rect(Rect2(Vector2(x, y), Vector2(bar_w, maxf(3.0, h * 0.45))), base_col, true)
			var py := clampf(size.y - 2.0 - _peaks[i] * max_h - 3.0, 0.0, size.y - 4.0)
			draw_rect(Rect2(Vector2(x, py), Vector2(bar_w, 2.0)), Color("#f0dfb4cc"), true)


static func unlock_cg(ui: Object, cg_id: String) -> void:
	if ui == null:
		return
	var clean := cg_id.strip_edges()
	if clean.is_empty() or clean == "clear":
		return
	var cfg: Variant = ui.get("_config")
	if not cfg is ConfigFile:
		return
	var config := cfg as ConfigFile
	if not config.has_section_key("gallery_cgs", clean):
		config.set_value("gallery_cgs", clean, Time.get_datetime_string_from_system(false, true).left(16))
		if ui.has_method("_settings_pending"):
			ui.call("_settings_pending", true)


static func unlocked_cg_count(ui: Object) -> int:
	if ui == null:
		return 0
	var cfg: Variant = ui.get("_config")
	if not cfg is ConfigFile:
		return 0
	var config := cfg as ConfigFile
	var count := 0
	for item: Dictionary in CG_CATALOG:
		if config.has_section_key("gallery_cgs", str(item["id"])):
			count += 1
	return count


static func _flagship_unlocked_count(config: ConfigFile) -> int:
	if config == null:
		return 0
	var count := 0
	for item: Dictionary in CG_CATALOG:
		if bool(item.get("flagship", false)) and config.has_section_key("gallery_cgs", str(item["id"])):
			count += 1
	return count


static func _bestiary_monsters() -> Dictionary:
	if _bestiary_loaded:
		return _bestiary_monsters_cache
	_bestiary_loaded = true
	if not ResourceLoader.exists("res://scripts/bestiary.gd"):
		return _bestiary_monsters_cache
	var bs := load("res://scripts/bestiary.gd")
	if bs == null:
		return _bestiary_monsters_cache
	var m_var: Variant = bs.get("MONSTERS")
	if m_var is Dictionary:
		_bestiary_monsters_cache = m_var as Dictionary
	return _bestiary_monsters_cache


static func clear_caches() -> void:
	_thumb_cache.clear()
	_bestiary_monsters_cache = {}
	_bestiary_loaded = false
	_sb_cache.clear()
	_tab_states_cache.clear()
	_close_states_cache.clear()
	_reset_active_refs()


static func _reset_active_refs() -> void:
	_active_modal_id = 0
	_active_content_host_id = 0
	_active_title_lbl_id = 0
	_active_sub_lbl_id = 0
	_active_scroll_id = 0
	_active_tab_btns.clear()
	_jb_tag_id = 0
	_jb_title_id = 0
	_jb_mood_id = 0
	_jb_cur_id = ""
	_jb_rows.clear()


static func _cached_flat_sb(key: String, fill: Color, border: Color, weight: int = 1, radius: int = 4, ix: int = 12, iy: int = 8) -> StyleBoxFlat:
	if _sb_cache.has(key):
		return _sb_cache[key] as StyleBoxFlat
	var sb := UiThemeBuilder.flat_box(fill, border, weight, radius, ix, iy)
	_sb_cache[key] = sb
	return sb


static func _cached_plate_sb(plate_key: String, tint: Color, pad: Vector4) -> StyleBoxTexture:
	var key := "p|%s|%s|%s" % [plate_key, tint.to_html(true), str(pad)]
	if _sb_cache.has(key):
		return _sb_cache[key] as StyleBoxTexture
	var sb := UiAaaAssets.plate_stylebox(plate_key, tint, pad)
	_sb_cache[key] = sb
	return sb


static func _cached_tab_states(key: String, pad: Vector4) -> Dictionary:
	if _tab_states_cache.has(key):
		return _tab_states_cache[key] as Dictionary
	var raw_states := UiAaaAssets.plate_button_states("title_sub_plaque", pad)
	var n := (raw_states["normal"] as StyleBoxTexture).duplicate() as StyleBoxTexture
	var h := (raw_states["hover"] as StyleBoxTexture).duplicate() as StyleBoxTexture
	var p := (raw_states["pressed"] as StyleBoxTexture).duplicate() as StyleBoxTexture
	n.modulate_color = Color(0.76, 0.74, 0.82, 0.92)
	h.modulate_color = Color(0.96, 0.92, 0.88, 1.0)
	p.modulate_color = Color(0.68, 0.64, 0.70, 1.0)
	var states := {"normal": n, "hover": h, "pressed": p}
	_tab_states_cache[key] = states
	return states


static func _load_or_build_thumb(ui: Object, art_id: String, max_w: int, max_h: int, prefix: String) -> Texture2D:
	var key := "%s:%s" % [prefix, art_id]
	if _thumb_cache.has(key):
		return _thumb_cache[key] as Texture2D

	var path := ""
	if ui != null and ui.has_method("_resolve_art_path"):
		path = str(ui.call("_resolve_art_path", art_id))
	if path.is_empty():
		for ext: String in [".jpg", ".png"]:
			var cand := "res://art/%s%s" % [art_id, ext]
			if ResourceLoader.exists(cand) or FileAccess.file_exists(cand):
				path = cand
				break

	var img: Image = null
	if not path.is_empty() and ResourceLoader.has_cached(path):
		var cached_tex := ResourceLoader.get_cached_ref(path) as Texture2D
		if cached_tex != null:
			img = cached_tex.get_image()
	elif not path.is_empty() and FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			var decoded := Image.new()
			var ok := (decoded.load_png_from_buffer(bytes) == OK) if path.ends_with(".png") else (decoded.load_jpg_from_buffer(bytes) == OK)
			if ok and not decoded.is_empty():
				img = decoded

	if img == null or img.is_empty():
		if ui != null and ui.has_method("_texture"):
			var fb := ui.call("_texture", art_id) as Texture2D
			if fb != null:
				_put_thumb_cache(key, fb)
			return fb
		return null

	var src_w := img.get_width()
	var src_h := img.get_height()
	if src_w > max_w or src_h > max_h:
		var scale := minf(float(max_w) / float(maxi(src_w, 1)), float(max_h) / float(maxi(src_h, 1)))
		var tw := maxi(16, int(roundf(float(src_w) * scale)))
		var th := maxi(16, int(roundf(float(src_h) * scale)))
		if img.is_compressed():
			img.decompress()
		img.resize(tw, th, Image.INTERPOLATE_BILINEAR)
	if not UiMotion.is_headless() and not img.is_compressed() and img.get_width() >= 16 and img.get_height() >= 16:
		img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_put_thumb_cache(key, tex)
	return tex


static func _put_thumb_cache(key: String, tex: Texture2D) -> void:
	if _thumb_cache.size() >= MAX_THUMB_CACHE:
		var oldest: Variant = _thumb_cache.keys()[0]
		_thumb_cache.erase(oldest)
	_thumb_cache[key] = tex


static func _header_for_tab(ui: Object, config: ConfigFile, tab: String, career_data: Dictionary) -> Dictionary:
	var unlocked_count := unlocked_cg_count(ui)
	var heading := "CG 与结局鉴赏"
	var subtitle := "已收录剧照 %d / %d  ·  十案终幕 %d / %d" % [unlocked_count, CG_CATALOG.size(), _flagship_unlocked_count(config), FLAGSHIP_CG_COUNT]
	match tab:
		"bestiary":
			var m_total := _bestiary_monsters().size()
			var enc_arr: Array = career_data.get("encountered_monsters", []) if career_data.get("encountered_monsters") is Array else []
			heading = "神话图鉴 · Bestiary"
			subtitle = "全卷收录 %d 种  ·  已遭遇 %d 种" % [m_total, enc_arr.size()]
		"career":
			var vets: Array = career_data.get("veterans", []) if career_data.get("veterans") is Array else []
			heading = "资深调查员档案"
			subtitle = "已归档调查员 %d 名  ·  跨案承继技能与勋章" % vets.size()
		"jukebox":
			heading = "留声机 · 原声鉴赏"
			subtitle = "典藏 %d 首暗黑哥特交响母带  ·  实时频谱驱动" % MUSIC_CATALOG.size()
	return {"heading": heading, "subtitle": subtitle}


static func _load_career_data() -> Dictionary:
	if not ResourceLoader.exists("res://scripts/archive_career.gd"):
		return {}
	var cs := load("res://scripts/archive_career.gd")
	if cs != null and cs.has_method("load_career"):
		var cd: Variant = cs.call("load_career")
		if cd is Dictionary:
			return cd as Dictionary
	return {}


static func _add_left_accent_card(parent: Control, fill: Color, border: Color, rail_color: Color, inset_x: int, inset_y: int) -> HBoxContainer:
	## Clean tonal card with uniform brass hairline and a dedicated 3px left accent rail.
	## Avoids StyleBoxFlat's single-border_color bleed (which turns all 4 borders crimson/magenta).
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	var fill_key := "accent|%s|%s" % [fill.to_html(true), border.to_html(true)]
	card.add_theme_stylebox_override("panel", _cached_flat_sb(fill_key, fill, border, 1, 4, 0, 0))
	parent.add_child(card)

	var outer := HBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 0)
	card.add_child(outer)

	if rail_color.a > 0.01:
		var rail := ColorRect.new()
		rail.custom_minimum_size = Vector2(3.0, 0.0)
		rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rail.color = rail_color
		rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		outer.add_child(rail)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", inset_x)
	pad.add_theme_constant_override("margin_right", inset_x)
	pad.add_theme_constant_override("margin_top", inset_y)
	pad.add_theme_constant_override("margin_bottom", inset_y)
	outer.add_child(pad)

	var inner := HBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 12)
	pad.add_child(inner)
	return inner


static func show(ui: Object, tab: String = "cg") -> void:
	_show_internal(ui, tab, 0)


static func _show_internal(ui: Object, tab: String, restore_scroll: int) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var cfg: Variant = ui.get("_config")
	var config: ConfigFile = cfg as ConfigFile if cfg is ConfigFile else null
	var career_data := _load_career_data() if (tab == "bestiary" or tab == "career") else {}
	var hdr := _header_for_tab(ui, config, tab, career_data)
	var is_port: bool = bool(ui.get("_portrait"))

	# Reuse existing Gallery modal shell on tab switches to eliminate fade/bounce flicker.
	var cur_modal: Variant = ui.get("_modal")
	if _active_modal_id != 0 and is_instance_valid(cur_modal) and (cur_modal as Object).get_instance_id() == _active_modal_id:
		var host_obj := instance_from_id(_active_content_host_id)
		if host_obj is VBoxContainer and is_instance_valid(host_obj):
			_switch_tab_in_place(ui, tab, hdr, config, career_data, is_port, restore_scroll)
			return

	_reset_active_refs()
	var body: VBoxContainer = ui.call("_open_modal", str(hdr["heading"]), str(hdr["subtitle"]))
	if body == null:
		return
	var new_modal: Variant = ui.get("_modal")
	if new_modal is Object:
		_active_modal_id = (new_modal as Object).get_instance_id()
	_active_tab = tab

	_upgrade_modal_shell(body, is_port, true)
	body.add_theme_constant_override("separation", 12 if is_port else 10)

	# 4 Tactile Bookmark Tabs pinned above ScrollContainer on `stack` so they stay sticky while scrolling!
	var scroll_node := body.get_parent()
	var stack_node: VBoxContainer = (scroll_node.get_parent() as VBoxContainer) if (scroll_node is ScrollContainer and scroll_node.get_parent() is VBoxContainer) else null
	if scroll_node is ScrollContainer:
		_active_scroll_id = scroll_node.get_instance_id()

	var tab_row := HBoxContainer.new()
	tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_theme_constant_override("separation", 8)
	var tab_div := UiAaaAssets.make_divider(16.0)
	if stack_node != null:
		var sc_idx := scroll_node.get_index()
		stack_node.add_child(tab_row)
		stack_node.move_child(tab_row, sc_idx)
		stack_node.add_child(tab_div)
		stack_node.move_child(tab_div, sc_idx + 1)
	else:
		body.add_child(tab_row)
		body.add_child(tab_div)

	var ui_id := ui.get_instance_id()
	for td: Dictionary in [
		{"id": "cg", "label": "剧照"},
		{"id": "bestiary", "label": "图鉴"},
		{"id": "career", "label": "档案"},
		{"id": "jukebox", "label": "留声机"},
	]:
		var tid := str(td["id"])
		var active := tid == tab
		var tb := Button.new()
		tb.text = str(td["label"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size.y = 60.0 if is_port else 46.0
		tb.add_theme_font_override("font", UiThemeBuilder.ui_font(ui, active))
		tb.add_theme_font_size_override("font_size", 20 if is_port else 17)
		_apply_tab_visual(ui, tb, active)
		UiMotion.attach_press_juice(tb, 0.96, 1.015)
		tb.pressed.connect(func() -> void:
			var u := instance_from_id(ui_id)
			if u is Object:
				_show_internal(u, tid, 0)
		)
		tab_row.add_child(tb)
		_active_tab_btns[tid] = tb.get_instance_id()

	var content_host := VBoxContainer.new()
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_host.add_theme_constant_override("separation", 12 if is_port else 10)
	body.add_child(content_host)
	_active_content_host_id = content_host.get_instance_id()

	_populate_tab_content(ui, content_host, tab, config, career_data, is_port)

	var insets := UiThemeBuilder.safe_insets(body, 24.0, 24.0)
	var tail := Control.new()
	tail.custom_minimum_size.y = maxf(24.0, float(insets.get("bottom", 24.0)) * 0.5)
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(tail)

	if restore_scroll > 0 and _active_scroll_id != 0:
		var sc_id := _active_scroll_id
		var apply_scroll := func() -> void:
			var sc := instance_from_id(sc_id)
			if sc is ScrollContainer:
				(sc as ScrollContainer).scroll_vertical = restore_scroll
		apply_scroll.call_deferred()


static func _switch_tab_in_place(ui: Object, tab: String, hdr: Dictionary, config: ConfigFile, career_data: Dictionary, is_port: bool, restore_scroll: int) -> void:
	_active_tab = tab
	_jb_tag_id = 0
	_jb_title_id = 0
	_jb_mood_id = 0
	_jb_cur_id = ""
	_jb_rows.clear()

	var t_lbl := instance_from_id(_active_title_lbl_id)
	if t_lbl is Label:
		(t_lbl as Label).text = str(hdr["heading"])
		(t_lbl as Label).tooltip_text = str(hdr["heading"])
	var s_lbl := instance_from_id(_active_sub_lbl_id)
	if s_lbl is Label:
		(s_lbl as Label).text = str(hdr["subtitle"])

	for tid: Variant in _active_tab_btns.keys():
		var b_obj := instance_from_id(int(_active_tab_btns[tid]))
		if b_obj is Button and is_instance_valid(b_obj):
			_apply_tab_visual(ui, b_obj as Button, str(tid) == tab)

	var host := instance_from_id(_active_content_host_id) as VBoxContainer
	if host != null and is_instance_valid(host):
		for ch: Node in host.get_children():
			host.remove_child(ch)
			ch.queue_free()
		_populate_tab_content(ui, host, tab, config, career_data, is_port)

	var sc := instance_from_id(_active_scroll_id)
	if sc is ScrollContainer:
		if restore_scroll > 0:
			(sc as ScrollContainer).scroll_vertical = restore_scroll
		elif (sc as ScrollContainer).has_method("scroll_to_top"):
			(sc as ScrollContainer).call("scroll_to_top")
		else:
			(sc as ScrollContainer).scroll_vertical = 0


static func _apply_tab_visual(ui: Object, tb: Button, active: bool) -> void:
	tb.add_theme_font_override("font", UiThemeBuilder.ui_font(ui, active))
	var old_ov := tb.get_node_or_null("_FoilOverlay")
	if active:
		if _sb_cache.has("tab_active"):
			tb.add_theme_stylebox_override("normal", _sb_cache["tab_active"])
			tb.add_theme_stylebox_override("hover", _sb_cache["tab_active"])
			tb.add_theme_stylebox_override("pressed", _sb_cache["tab_active"])
		else:
			UiThemeBuilder.style_button(tb, "tab_active")
			var ns := tb.get_theme_stylebox("normal")
			if ns != null:
				_sb_cache["tab_active"] = ns
		tb.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
		tb.add_theme_color_override("font_hover_color", Color.WHITE)
		tb.add_theme_color_override("font_pressed_color", UiThemeBuilder.PARCHMENT)
		if old_ov == null:
			UiAaaAssets.apply_foil(tb, {"idle_breath": 0.16, "foil_strength": 0.34, "overlay_only": 1.0})
	else:
		if old_ov != null:
			tb.remove_child(old_ov)
			old_ov.queue_free()
		_style_idle_bookmark_tab(tb)


static func _populate_tab_content(ui: Object, host: VBoxContainer, tab: String, config: ConfigFile, career_data: Dictionary, is_port: bool) -> void:
	if tab == "bestiary":
		_render_bestiary_tab(ui, host, career_data, is_port)
	elif tab == "career":
		_render_career_tab(ui, host, career_data, is_port)
	elif tab == "jukebox":
		_render_jukebox_tab(ui, host, is_port)
	else:
		_render_cg_tab(ui, host, config, is_port)


static func _upgrade_modal_shell(body: VBoxContainer, is_port: bool, show_stamp: bool = false) -> void:
	var scroll := body.get_parent()
	if not (scroll is ScrollContainer):
		return
	var stack := scroll.get_parent()
	if not (stack is VBoxContainer):
		return
	var inner_margin := stack.get_parent()
	if not (inner_margin is MarginContainer):
		return
	var shell := inner_margin.get_parent()
	if shell is PanelContainer:
		var insets := UiThemeBuilder.safe_insets(body, 40.0, 24.0)
		var bot_pad := maxf(40.0, float(insets.get("bottom", 40.0))) if is_port else 34.0
		var side_pad := 40.0 if is_port else 44.0
		UiAaaAssets.attach_folio_frame(shell as PanelContainer, false, false, Vector4(side_pad, 40.0, side_pad, bot_pad))
	stack.add_theme_constant_override("separation", 8)
	var captured_sub := false
	for ch in stack.get_children():
		if ch is HBoxContainer:
			var hbox := ch as HBoxContainer
			var close_idx := -1
			for i in hbox.get_child_count():
				var hch := hbox.get_child(i)
				if hch is Label:
					var lbl := hch as Label
					if show_stamp:
						_active_title_lbl_id = lbl.get_instance_id()
					lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
					lbl.add_theme_font_size_override("font_size", 27 if is_port else 24)
					lbl.add_theme_color_override("font_shadow_color", Color("#000000cc"))
					lbl.add_theme_constant_override("shadow_offset_y", 2)
				elif hch is Button:
					close_idx = i
					var cb := hch as Button
					cb.custom_minimum_size = Vector2(114.0 if is_port else 96.0, 58.0 if is_port else 46.0)
					cb.add_theme_font_size_override("font_size", 19 if is_port else 16)
					cb.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
					var old_bg := cb.get_node_or_null("_PlateBg")
					if old_bg != null:
						old_bg.queue_free()
					if _close_states_cache.is_empty():
						_close_states_cache = UiAaaAssets.plate_button_states("title_sub_plaque", Vector4(16.0, 6.0, 16.0, 6.0))
					cb.add_theme_stylebox_override("normal", _close_states_cache["normal"])
					cb.add_theme_stylebox_override("hover", _close_states_cache["hover"])
					cb.add_theme_stylebox_override("pressed", _close_states_cache["pressed"])
					cb.add_theme_stylebox_override("disabled", _close_states_cache["disabled"])
					UiMotion.attach_press_juice(cb, 0.95, 1.02)
			if show_stamp and close_idx > 0:
				var stamp_tex := UiAaaAssets.ornament("stamp_classified")
				if stamp_tex != null:
					var stamp := TextureRect.new()
					stamp.texture = stamp_tex
					stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					stamp.custom_minimum_size = Vector2(110.0 if is_port else 98.0, 38.0 if is_port else 34.0)
					stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					stamp.modulate = Color(1.0, 1.0, 1.0, 0.78)
					stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
					hbox.add_child(stamp)
					hbox.move_child(stamp, close_idx)
		elif ch is Label and show_stamp and not captured_sub:
			captured_sub = true
			_active_sub_lbl_id = ch.get_instance_id()
		elif ch is ColorRect or ch is HSeparator or ch.name == "_OrnateDivider":
			var idx := ch.get_index()
			ch.visible = false
			var div := UiAaaAssets.make_divider(16.0)
			stack.add_child(div)
			stack.move_child(div, idx + 1)
			break


static func _style_idle_bookmark_tab(btn: Button) -> void:
	if UiAaaAssets.has_plate("title_sub_plaque"):
		var states := _cached_tab_states("idle_tab", Vector4(10.0, 6.0, 10.0, 6.0))
		btn.add_theme_stylebox_override("normal", states["normal"])
		btn.add_theme_stylebox_override("hover", states["hover"])
		btn.add_theme_stylebox_override("pressed", states["pressed"])
		btn.add_theme_stylebox_override("focus", _cached_flat_sb("tab_focus", Color.TRANSPARENT, UiThemeBuilder.BRASS_BRIGHT, 1, 4, 8, 6))
	else:
		var n := _cached_flat_sb("tab_fb_n", SURFACE_CARD_ALT, BORDER_BRASS_SOFT, 1, 4, 8, 6)
		var h := _cached_flat_sb("tab_fb_h", Color("#221e2ef4"), BORDER_BRASS_MED, 1, 4, 8, 6)
		btn.add_theme_stylebox_override("normal", n)
		btn.add_theme_stylebox_override("hover", h)
		btn.add_theme_stylebox_override("pressed", h)
	btn.add_theme_color_override("font_color", Color("#b8afa2"))
	btn.add_theme_color_override("font_hover_color", UiThemeBuilder.PARCHMENT)
	btn.add_theme_color_override("font_pressed_color", UiThemeBuilder.BRASS_BRIGHT)


static func _render_cg_tab(ui: Object, body: VBoxContainer, config: ConfigFile, is_port: bool) -> void:
	var ui_id := ui.get_instance_id()
	var cabinet_btn := UiThemeBuilder.make_primary_btn("打开完整结案柜 · 跨案复查会", "nav_cases")
	cabinet_btn.custom_minimum_size.y = 66.0 if is_port else 52.0
	cabinet_btn.pressed.connect(func() -> void:
		var u := instance_from_id(ui_id)
		if u is Object:
			CaseDesk.endings(u)
	)
	body.add_child(cabinet_btn)

	body.add_child(ui.call("_label", "十案终幕 · 2K 典藏剧照", 20 if is_port else 18, UiThemeBuilder.BRASS_BRIGHT, true))
	var flagship_grid := GridContainer.new()
	flagship_grid.columns = 1 if is_port else 2
	flagship_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flagship_grid.add_theme_constant_override("h_separation", 14)
	flagship_grid.add_theme_constant_override("v_separation", 14)
	body.add_child(flagship_grid)

	var classic_header: Label = ui.call("_label", "历代卷宗 · 剧情插画", 20 if is_port else 18, UiThemeBuilder.MUTED, true)
	var classic_grid := GridContainer.new()
	classic_grid.columns = 1 if is_port else 2
	classic_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	classic_grid.add_theme_constant_override("h_separation", 14)
	classic_grid.add_theme_constant_override("v_separation", 14)

	var pending_thumbs: Array[Dictionary] = []
	var sync_left := SYNC_THUMB_BUDGET if not UiMotion.is_headless() else 999
	for item: Dictionary in CG_CATALOG:
		var is_flagship := bool(item.get("flagship", false))
		var card := _build_cg_card(ui, item, config, is_port, is_flagship, pending_thumbs, sync_left)
		if is_flagship:
			flagship_grid.add_child(card)
		else:
			classic_grid.add_child(card)
		if sync_left > 0 and config != null and config.has_section_key("gallery_cgs", str(item["id"])):
			sync_left -= 1

	if not pending_thumbs.is_empty():
		var pump := _ThumbPump.new()
		pump.ui_id = ui_id
		pump.scroll_id = _active_scroll_id
		pump.queue = pending_thumbs
		pump.per_frame = 1
		body.add_child(pump)

	body.add_child(UiAaaAssets.make_divider(18.0))
	body.add_child(classic_header)
	body.add_child(classic_grid)

	body.add_child(UiAaaAssets.make_divider(18.0))
	body.add_child(ui.call("_label", "各案结局收录总览", 21 if is_port else 19, UiThemeBuilder.BRASS_BRIGHT, true))
	var endings_box := VBoxContainer.new()
	endings_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	endings_box.add_theme_constant_override("separation", 8)
	body.add_child(endings_box)
	for case_item: Dictionary in CaseDesk.CASES:
		var meta := CaseDesk._case_endings_meta(case_item)
		if meta.is_empty():
			continue
		var section := "endings/" + str(meta["id"])
		var ending_ids: Array = meta.get("ending_ids", [])
		var found_titles: PackedStringArray = []
		if config != null:
			for eid: String in ending_ids:
				if config.has_section_key(section, eid):
					var rec: Variant = config.get_value(section, eid)
					if rec is Dictionary:
						found_titles.append(str((rec as Dictionary).get("title", eid)))
		var has_any := not found_titles.is_empty()
		var inner := _add_left_accent_card(
			endings_box,
			SURFACE_CARD if has_any else SURFACE_CARD_ALT,
			BORDER_BRASS_MED if has_any else Color("#ffffff14"),
			UiThemeBuilder.BRASS_BRIGHT if has_any else Color.TRANSPARENT,
			14, 10
		)
		var summary_text := "%s（%d / %d）：%s" % [
			str(meta["title"]),
			found_titles.size(),
			ending_ids.size(),
			"、".join(found_titles) if has_any else "尚未抵达结局",
		]
		var lbl: Label = ui.call("_wrap", summary_text, UiThemeBuilder.PARCHMENT if has_any else UiThemeBuilder.MUTED, 18)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.add_child(lbl)

	# Instant in-place render (zero alpha=0 flash on tab switch).


static func _build_cg_card(ui: Object, item: Dictionary, config: ConfigFile, is_port: bool, is_flagship: bool, pending_thumbs: Array[Dictionary], sync_left: int) -> PanelContainer:
	var cid := str(item["id"])
	var title := str(item["title"])
	var case_title := str(item["case_title"])
	var is_unlocked := config != null and config.has_section_key("gallery_cgs", cid)
	var ui_id := ui.get_instance_id()

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill := SURFACE_CARD if (is_unlocked and is_flagship) else (SURFACE_CARD_ALT if is_unlocked else SURFACE_CARD_LOCKED)
	var border := BORDER_BRASS_MED if (is_unlocked and is_flagship) else (BORDER_BRASS_SOFT if is_unlocked else Color("#c8a5662a"))
	var sb_key := "cg_card|%s|%s" % [fill.to_html(true), border.to_html(true)]
	card.add_theme_stylebox_override("panel", _cached_flat_sb(sb_key, fill, border, 1, 4, 10, 10))

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)

	if is_unlocked:
		var frame := PanelContainer.new()
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var f_border := BORDER_BRASS_MED if is_flagship else BORDER_BRASS_SOFT
		frame.add_theme_stylebox_override("panel", _cached_flat_sb("cg_f|" + f_border.to_html(true), Color("#09080c"), f_border, 1, 2, 2, 2))
		frame.clip_contents = true
		col.add_child(frame)

		var pic_btn := Button.new()
		pic_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pic_btn.custom_minimum_size.y = (232.0 if is_flagship else 196.0) if is_port else (188.0 if is_flagship else 160.0)
		UiThemeBuilder.style_button(pic_btn, "transparent", 0, 0)
		pic_btn.pressed.connect(func() -> void:
			var u := instance_from_id(ui_id)
			if u is Object:
				_preview_cg(u, cid, title, case_title)
		)
		var pic := TextureRect.new()
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var cache_key := "cg:%s" % cid
		if _thumb_cache.has(cache_key):
			pic.texture = _thumb_cache[cache_key] as Texture2D
		elif sync_left > 0:
			pic.texture = _load_or_build_thumb(ui, cid, CG_THUMB_MAX_W, CG_THUMB_MAX_H, "cg")
		else:
			pending_thumbs.append({
				"rect_id": pic.get_instance_id(),
				"art_id": cid,
				"max_w": CG_THUMB_MAX_W,
				"max_h": CG_THUMB_MAX_H,
				"prefix": "cg",
			})
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic_btn.add_child(pic)
		if is_flagship:
			UiAaaAssets.attach_corner_filigree(pic_btn, 26.0, 4.0, Color(1.0, 1.0, 1.0, 0.72))
			var seal_tex := UiAaaAssets.ornament("wax_seal_gold")
			if seal_tex != null:
				var seal := TextureRect.new()
				seal.texture = seal_tex
				seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
				seal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
				seal.offset_left = -46.0
				seal.offset_top = 6.0
				seal.offset_right = -6.0
				seal.offset_bottom = 46.0
				seal.rotation_degrees = 8.0
				seal.pivot_offset = Vector2(20.0, 20.0)
				pic_btn.add_child(seal)
		frame.add_child(pic_btn)
	else:
		# Atmospheric frosted archival teaser plate (no depressing blank black box, zero spoilers)
		var locked_box := PanelContainer.new()
		locked_box.custom_minimum_size.y = 148.0 if is_flagship else 124.0
		locked_box.clip_contents = true
		locked_box.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#12101a"), BORDER_BRASS_SOFT, 1, 3, 0, 0))

		var folio_bg := UiAaaAssets.ornament("grimoire_folio_bg")
		if folio_bg != null:
			var bg_tex := TextureRect.new()
			bg_tex.texture = folio_bg
			bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			bg_tex.modulate = Color(0.58, 0.56, 0.68, 0.42)
			bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			locked_box.add_child(bg_tex)

		var wash := ColorRect.new()
		wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wash.color = Color("#0c0b128c")
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		locked_box.add_child(wash)
		UiAaaAssets.attach_corner_filigree(locked_box, 24.0, 5.0, Color(1.0, 1.0, 1.0, 0.46))

		var lpad := MarginContainer.new()
		lpad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lpad.add_theme_constant_override("margin_left", 16)
		lpad.add_theme_constant_override("margin_right", 16)
		lpad.add_theme_constant_override("margin_top", 10)
		lpad.add_theme_constant_override("margin_bottom", 10)
		locked_box.add_child(lpad)

		var lcol := VBoxContainer.new()
		lcol.alignment = BoxContainer.ALIGNMENT_CENTER
		lcol.add_theme_constant_override("separation", 6)
		lpad.add_child(lcol)

		var seal_tex2 := UiAaaAssets.ornament("wax_seal_crimson")
		if seal_tex2 != null:
			var lock_seal := TextureRect.new()
			lock_seal.texture = seal_tex2
			lock_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lock_seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lock_seal.custom_minimum_size = Vector2(46.0, 46.0)
			lock_seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			lock_seal.rotation_degrees = -6.0
			lock_seal.pivot_offset = Vector2(23.0, 23.0)
			lock_seal.modulate = Color(1.0, 1.0, 1.0, 0.88)
			lock_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lcol.add_child(lock_seal)

		var lock_lbl := Label.new()
		lock_lbl.text = "封存卷宗 · 推进《%s》解锁" % case_title
		lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lock_lbl.add_theme_color_override("font_color", Color("#cfc5b6"))
		lock_lbl.add_theme_font_size_override("font_size", 18)
		lcol.add_child(lock_lbl)
		col.add_child(locked_box)

	var cap_row := HBoxContainer.new()
	cap_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_row.add_theme_constant_override("separation", 8)
	var cap_col := VBoxContainer.new()
	cap_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_col.add_theme_constant_override("separation", 2)
	cap_col.add_child(ui.call("_wrap", title, UiThemeBuilder.BRASS_BRIGHT if (is_unlocked and is_flagship) else (UiThemeBuilder.PARCHMENT if is_unlocked else UiThemeBuilder.MUTED), 21 if is_port else 18))
	cap_col.add_child(ui.call("_wrap", case_title, UiThemeBuilder.MUTED, 18))
	cap_row.add_child(cap_col)
	col.add_child(cap_row)

	if is_unlocked:
		var view_btn := UiThemeBuilder.make_secondary_btn("全屏鉴赏 · " + title, "nav_gallery")
		view_btn.custom_minimum_size.y = 58.0 if is_port else 46.0
		view_btn.pressed.connect(func() -> void:
			var u := instance_from_id(ui_id)
			if u is Object:
				_preview_cg(u, cid, title, case_title)
		)
		col.add_child(view_btn)

	return card


static func _preview_cg(ui: Object, cg_id: String, title: String, case_title: String) -> void:
	if ui == null or not ui.has_method("_open_modal"):
		return
	var body: VBoxContainer = ui.call("_open_modal", title, case_title)
	if body == null:
		return
	var is_port: bool = bool(ui.get("_portrait"))
	_upgrade_modal_shell(body, is_port, false)
	body.add_theme_constant_override("separation", 16)

	if ui.has_method("_texture"):
		var frame := PanelContainer.new()
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.add_theme_stylebox_override("panel", UiThemeBuilder.flat_box(Color("#09080c"), Color("#c8a566aa"), 1, 4, 8, 8))
		body.add_child(frame)
		var pic := TextureRect.new()
		pic.texture = ui.call("_texture", cg_id) as Texture2D
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size.y = 460.0 if is_port else 360.0
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(pic)
		UiAaaAssets.attach_corner_filigree(frame, 36.0, 6.0, Color(1.0, 1.0, 1.0, 0.85))

	var meta_row := HBoxContainer.new()
	meta_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_row.add_theme_constant_override("separation", 12)
	body.add_child(meta_row)
	var meta_col := VBoxContainer.new()
	meta_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_col.add_theme_constant_override("separation", 2)
	meta_col.add_child(ui.call("_wrap", title, UiThemeBuilder.BRASS_BRIGHT, 24 if is_port else 20))
	meta_col.add_child(ui.call("_wrap", "归属卷宗 · " + case_title, UiThemeBuilder.MUTED, 18))
	meta_row.add_child(meta_col)
	var stamp_tex := UiAaaAssets.ornament("stamp_classified")
	if stamp_tex != null:
		var stamp := TextureRect.new()
		stamp.texture = stamp_tex
		stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stamp.custom_minimum_size = Vector2(128.0, 44.0)
		stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stamp.modulate = Color(1.0, 1.0, 1.0, 0.85)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meta_row.add_child(stamp)

	body.add_child(UiAaaAssets.make_divider(18.0))

	var ui_id := ui.get_instance_id()
	var back_btn := UiThemeBuilder.make_primary_btn("返回鉴赏柜", "nav_gallery", is_port)
	back_btn.custom_minimum_size.y = 84.0 if is_port else 56.0
	back_btn.pressed.connect(func() -> void:
		var u := instance_from_id(ui_id)
		if u is Object:
			show(u, "cg")
	)
	body.add_child(back_btn)


static func _render_bestiary_tab(ui: Object, body: VBoxContainer, c_data: Dictionary, is_port: bool) -> void:
	var monsters := _bestiary_monsters()
	var unlocked_ids: Dictionary = {}
	if c_data.get("encountered_monsters") is Array:
		for mid: Variant in (c_data["encountered_monsters"] as Array):
			unlocked_ids[str(mid)] = true

	var list_box := VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 10)
	body.add_child(list_box)

	var socket_sb: StyleBox = _cached_plate_sb("slot_socket_frame", Color.WHITE, Vector4(7.0, 7.0, 7.0, 7.0)) if UiAaaAssets.has_plate("slot_socket_frame") else _cached_flat_sb("mon_sock_fb", Color("#0d0c12"), BORDER_BRASS_MED, 1, 4, 4, 4)
	var pending_thumbs: Array[Dictionary] = []
	var sync_left := SYNC_THUMB_BUDGET + 2 if not UiMotion.is_headless() else 999
	var ui_id := ui.get_instance_id()

	var index_num := 0
	for mid: Variant in monsters.keys():
		index_num += 1
		var m_key := str(mid)
		var m: Dictionary = monsters[mid] if monsters[mid] is Dictionary else {}
		var is_unlocked := unlocked_ids.is_empty() or unlocked_ids.has(m_key)

		# Unified M3 tonal surface + subtle antique-brass hairline + 3px crimson-lacquer left rail
		var row := _add_left_accent_card(
			list_box,
			SURFACE_CARD if is_unlocked else SURFACE_CARD_LOCKED,
			BORDER_BRASS_SOFT if is_unlocked else Color("#ffffff14"),
			RAIL_CRIMSON if is_unlocked else Color.TRANSPARENT,
			12, 12
		)

		var socket := PanelContainer.new()
		socket.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		socket.add_theme_stylebox_override("panel", socket_sb)
		row.add_child(socket)

		var portrait_id := str(m.get("portrait", "mon_" + m_key))
		var pic := TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(86.0 if is_port else 76.0, 112.0 if is_port else 98.0)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cache_key := "mon:%s" % portrait_id
		if _thumb_cache.has(cache_key):
			pic.texture = _thumb_cache[cache_key] as Texture2D
		elif sync_left > 0:
			pic.texture = _load_or_build_thumb(ui, portrait_id, MON_THUMB_MAX_W, MON_THUMB_MAX_H, "mon")
			sync_left -= 1
		else:
			pending_thumbs.append({
				"rect_id": pic.get_instance_id(),
				"art_id": portrait_id,
				"max_w": MON_THUMB_MAX_W,
				"max_h": MON_THUMB_MAX_H,
				"prefix": "mon",
			})
		if not is_unlocked:
			pic.modulate = Color(0.08, 0.08, 0.12, 1.0)
		socket.add_child(pic)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.add_theme_constant_override("separation", 4)
		row.add_child(col)

		var title_line := "No.%02d  %s" % [index_num, str(m.get("name", m_key)) if is_unlocked else "？？？ · 未遭遇造物"]
		col.add_child(ui.call("_wrap", title_line, UiThemeBuilder.BRASS_BRIGHT if is_unlocked else UiThemeBuilder.MUTED, 21 if is_port else 19))
		if is_unlocked:
			var san_raw: Variant = m.get("san_loss", "")
			var san_txt := ("%s/%s" % [str((san_raw as Array)[0]), str((san_raw as Array)[1])]) if (san_raw is Array and (san_raw as Array).size() >= 2) else str(san_raw)
			var wks := PackedStringArray()
			if m.get("weakness") is Array:
				for wk: Variant in (m["weakness"] as Array):
					wks.append(str(WEAKNESS_LABELS.get(str(wk), str(wk))))
			col.add_child(ui.call("_wrap", "HP %d · SAN %s%s" % [int(m.get("hp", 10)), san_txt, (" · 弱:" + "/".join(wks)) if not wks.is_empty() else ""], UiThemeBuilder.PARCHMENT, 18))
			var lore := str(m.get("lore", m.get("description", ""))).strip_edges()
			if not lore.is_empty():
				col.add_child(ui.call("_wrap", lore, UiThemeBuilder.MUTED, 18))
		else:
			col.add_child(ui.call("_wrap", "在委托调查中遭遇该存在后解锁完整档案。", UiThemeBuilder.MUTED, 18))

	if not pending_thumbs.is_empty():
		var pump := _ThumbPump.new()
		pump.ui_id = ui_id
		pump.scroll_id = _active_scroll_id
		pump.queue = pending_thumbs
		pump.per_frame = 1
		body.add_child(pump)

	# Instant in-place render (zero alpha=0 flash on tab switch).


static func _render_career_tab(ui: Object, body: VBoxContainer, c_data: Dictionary, is_port: bool) -> void:
	var vets: Array = c_data.get("veterans", []) if c_data.get("veterans") is Array else []
	if vets.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if UiAaaAssets.has_plate("case_folder_cover"):
			empty_card.add_theme_stylebox_override("panel", _cached_plate_sb("case_folder_cover", Color(0.92, 0.90, 0.94, 0.96), Vector4(48.0, 56.0, 44.0, 40.0)))
		else:
			empty_card.add_theme_stylebox_override("panel", _cached_flat_sb("career_empty_fb", SURFACE_CARD, BORDER_BRASS_SOFT, 1, 4, 24, 24))
		var ecol := VBoxContainer.new()
		ecol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ecol.alignment = BoxContainer.ALIGNMENT_CENTER
		ecol.add_theme_constant_override("separation", 12)
		empty_card.add_child(ecol)
		var med := UiAaaAssets.medallion("nav_notebook")
		if med != null:
			var icon := TextureRect.new()
			icon.texture = med
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(64.0, 64.0)
			icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			icon.modulate = Color(1.0, 1.0, 1.0, 0.85)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ecol.add_child(icon)
		var etitle: Label = ui.call("_label", "资深调查员荣誉堂 · 待归档", 22 if is_port else 19, UiThemeBuilder.BRASS_BRIGHT, true)
		etitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ecol.add_child(etitle)
		ecol.add_child(UiAaaAssets.make_divider(18.0))
		ecol.add_child(ui.call("_wrap", "尚未收录资深调查员档案。完成任意委托并通过结案「技能成长仪式」后，调查员的成长技能、结案勋章与神话伤痕将永久铭刻于此。", UiThemeBuilder.MUTED, 19 if is_port else 17))
		body.add_child(empty_card)
		return

	var list_box := VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 14)
	body.add_child(list_box)

	var first := true
	for v_var: Variant in vets:
		if not v_var is Dictionary:
			continue
		var v := v_var as Dictionary
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if UiAaaAssets.has_plate("case_folder_cover"):
			card.add_theme_stylebox_override("panel", _cached_plate_sb("case_folder_cover", Color.WHITE, Vector4(46.0, 54.0, 42.0, 38.0)))
		else:
			card.add_theme_stylebox_override("panel", _cached_flat_sb("career_row_fb", SURFACE_CARD, BORDER_BRASS_MED, 1, 4, 20, 16))
		list_box.add_child(card)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		row.add_child(col)
		col.add_child(ui.call("_wrap", "%s · %s" % [str(v.get("name", "调查员")), str(v.get("occupation", v.get("role", "特派员")))], UiThemeBuilder.BRASS_BRIGHT, 23 if is_port else 20))
		var medals: Array = v.get("medals", []) if v.get("medals") is Array else []
		col.add_child(ui.call("_wrap", "结案勋章：%d 枚  ·  成长纪录已存档" % medals.size(), UiThemeBuilder.PARCHMENT, 18))
		var scars: Array = v.get("scars", []) if v.get("scars") is Array else []
		if not scars.is_empty():
			col.add_child(ui.call("_wrap", "神话伤痕：%d 处" % scars.size(), UiThemeBuilder.CRIMSON_BRIGHT, 18))

		var seal_tex := UiAaaAssets.ornament("wax_seal_gold")
		if seal_tex != null:
			var seal := TextureRect.new()
			seal.texture = seal_tex
			seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			seal.custom_minimum_size = Vector2(60.0 if is_port else 52.0, 60.0 if is_port else 52.0)
			seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			seal.rotation_degrees = -6.0
			seal.pivot_offset = Vector2(30.0, 30.0) if is_port else Vector2(26.0, 26.0)
			seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(seal)
			if first:
				UiMotion.slam_stamp(seal, 0.34, -6.0, 1.85)
		first = false

	# Instant in-place render (zero alpha=0 flash on tab switch).


static func _render_jukebox_tab(ui: Object, body: VBoxContainer, is_port: bool) -> void:
	var audio_var: Variant = ui.get("_audio") if ui != null else null
	var audio_obj: Object = audio_var as Object if is_instance_valid(audio_var) else null
	var cur_id := str(audio_obj.get("_current_music_id")) if audio_obj != null else ""

	var cur_title := "未在播放"
	var cur_mood := "轻触下方曲目开始试听黑胶母带"
	var cur_idx := 0
	for i in MUSIC_CATALOG.size():
		var td: Dictionary = MUSIC_CATALOG[i]
		if str(td["id"]) == cur_id:
			cur_title = str(td["title"])
			cur_mood = str(td["mood"])
			cur_idx = i + 1
			break

	# Antique Phonograph Now-Playing Deck mounted over armory_ledger_bg.png
	var deck := PanelContainer.new()
	deck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if UiAaaAssets.has_plate("armory_ledger_bg"):
		deck.add_theme_stylebox_override("panel", _cached_plate_sb("armory_ledger_bg", Color.WHITE, Vector4(26.0, 22.0, 26.0, 26.0)))
	else:
		deck.add_theme_stylebox_override("panel", _cached_flat_sb("jb_deck_fb", SURFACE_CARD, BORDER_BRASS_MED, 1, 4, 20, 16))
	body.add_child(deck)

	var deck_row := HBoxContainer.new()
	deck_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_row.add_theme_constant_override("separation", 14)
	deck.add_child(deck_row)

	var disc_socket := PanelContainer.new()
	disc_socket.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if UiAaaAssets.has_plate("slot_socket_frame"):
		disc_socket.add_theme_stylebox_override("panel", _cached_plate_sb("slot_socket_frame", Color.WHITE, Vector4(9.0, 9.0, 9.0, 9.0)))
	else:
		disc_socket.add_theme_stylebox_override("panel", _cached_flat_sb("jb_disc_fb", Color("#0d0c12"), BORDER_BRASS_MED, 1, 4, 8, 8))
	deck_row.add_child(disc_socket)
	var disc := PhonographDisc.new()
	disc.setup(audio_obj, 74.0 if is_port else 62.0)
	disc_socket.add_child(disc)

	var now_col := VBoxContainer.new()
	now_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	now_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	now_col.add_theme_constant_override("separation", 4)
	deck_row.add_child(now_col)
	var tag_txt := ("正在播放 · TRACK %02d" % cur_idx) if cur_idx > 0 else "留声机待机 · 21 TRACKS"
	var tag_lbl: Label = ui.call("_label", tag_txt, 18, UiThemeBuilder.BRASS if cur_idx > 0 else UiThemeBuilder.MUTED, false)
	now_col.add_child(tag_lbl)
	var title_lbl: Label = ui.call("_wrap", cur_title, UiThemeBuilder.BRASS_BRIGHT if cur_idx > 0 else UiThemeBuilder.PARCHMENT, 23 if is_port else 20)
	now_col.add_child(title_lbl)
	var mood_lbl: Label = ui.call("_wrap", cur_mood, UiThemeBuilder.MUTED, 18)
	now_col.add_child(mood_lbl)

	_jb_tag_id = tag_lbl.get_instance_id()
	_jb_title_id = title_lbl.get_instance_id()
	_jb_mood_id = mood_lbl.get_instance_id()
	_jb_cur_id = cur_id
	_jb_rows.clear()

	var spec := SpectrumVisualizer.new()
	spec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spec.setup(audio_obj, Vector2(0.0, 32.0))
	now_col.add_child(spec)

	body.add_child(UiAaaAssets.make_divider(16.0))

	# Hairline-ruled editorial vinyl playlist updated in-place (zero rebuild, zero scroll jump, zero flicker)
	var list_box := VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 0)
	body.add_child(list_box)

	var audio_id := audio_obj.get_instance_id() if audio_obj != null else 0
	var active_sb := _cached_flat_sb("jb_row_on", Color("#1f1a29f2"), BORDER_BRASS_MED, 1, 4, 0, 0)
	var idle_sb: StyleBoxEmpty = _sb_cache.get("jb_row_empty")
	if idle_sb == null:
		idle_sb = StyleBoxEmpty.new()
		_sb_cache["jb_row_empty"] = idle_sb
	# Cache shared button StyleBoxes once (zero per-row allocations & zero foil shader churn)
	var play_n: StyleBox = _sb_cache.get("jb_play_n")
	var play_h: StyleBox = _sb_cache.get("jb_play_h")
	var play_p: StyleBox = _sb_cache.get("jb_play_p")
	var stop_n: StyleBox = _sb_cache.get("jb_stop_n")
	var stop_h: StyleBox = _sb_cache.get("jb_stop_h")
	var stop_p: StyleBox = _sb_cache.get("jb_stop_p")
	if play_n == null:
		var p_states := UiAaaAssets.plate_button_states("title_sub_plaque")
		play_n = p_states["normal"]
		play_h = p_states["hover"]
		play_p = p_states["pressed"]
		_sb_cache["jb_play_n"] = play_n
		_sb_cache["jb_play_h"] = play_h
		_sb_cache["jb_play_p"] = play_p
	if stop_n == null:
		var s_states := UiAaaAssets.plate_button_states("combat_attack_plate")
		stop_n = s_states["normal"]
		stop_h = s_states["hover"]
		stop_p = s_states["pressed"]
		_sb_cache["jb_stop_n"] = stop_n
		_sb_cache["jb_stop_h"] = stop_h
		_sb_cache["jb_stop_p"] = stop_p

	for i in MUSIC_CATALOG.size():
		var entry: Dictionary = MUSIC_CATALOG[i]
		var tid := str(entry["id"])
		var t_title := str(entry["title"])
		var t_mood := str(entry["mood"])
		var is_playing := tid == cur_id

		var wrap := VBoxContainer.new()
		wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wrap.add_theme_constant_override("separation", 0)
		list_box.add_child(wrap)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		card.add_theme_stylebox_override("panel", active_sb if is_playing else idle_sb)
		wrap.add_child(card)

		var outer := HBoxContainer.new()
		outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer.add_theme_constant_override("separation", 0)
		card.add_child(outer)

		var rail := ColorRect.new()
		rail.custom_minimum_size = Vector2(3.0, 0.0)
		rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rail.color = RAIL_CRIMSON
		rail.visible = is_playing
		rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		outer.add_child(rail)

		var pad := MarginContainer.new()
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.add_theme_constant_override("margin_left", 11)
		pad.add_theme_constant_override("margin_right", 12)
		pad.add_theme_constant_override("margin_top", 10)
		pad.add_theme_constant_override("margin_bottom", 10)
		outer.add_child(pad)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)
		pad.add_child(row)

		var rule := ColorRect.new()
		rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rule.custom_minimum_size.y = 1.0
		rule.color = HAIRLINE_RULE
		rule.visible = not is_playing
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(rule)

		var num_lbl: Label = ui.call("_label", "%02d" % (i + 1), 19 if is_port else 17, UiThemeBuilder.BRASS_BRIGHT if is_playing else UiThemeBuilder.MUTED, true)
		num_lbl.custom_minimum_size.x = 32.0
		num_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(num_lbl)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)
		var row_title: Label = ui.call("_wrap", t_title, UiThemeBuilder.BRASS_BRIGHT if is_playing else UiThemeBuilder.PARCHMENT, 20 if is_port else 18)
		info.add_child(row_title)
		info.add_child(ui.call("_wrap", t_mood, UiThemeBuilder.MUTED, 18))

		var act_btn := Button.new()
		act_btn.text = "停止" if is_playing else "播放"
		act_btn.custom_minimum_size = Vector2(104.0 if is_port else 88.0, 56.0 if is_port else 44.0)
		act_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		act_btn.add_theme_font_size_override("font_size", 19 if is_port else 16)
		act_btn.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
		act_btn.add_theme_color_override("font_hover_color", Color("#fff6e4") if is_playing else UiThemeBuilder.BRASS_BRIGHT)
		act_btn.add_theme_color_override("font_pressed_color", UiThemeBuilder.PARCHMENT)
		act_btn.add_theme_stylebox_override("normal", stop_n if is_playing else play_n)
		act_btn.add_theme_stylebox_override("hover", stop_h if is_playing else play_h)
		act_btn.add_theme_stylebox_override("pressed", stop_p if is_playing else play_p)
		act_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UiMotion.attach_press_juice(act_btn, 0.962, 1.0, false, true)
		_jb_rows[tid] = {
			"idx": i + 1,
			"title": t_title,
			"mood": t_mood,
			"card_id": card.get_instance_id(),
			"rail_id": rail.get_instance_id(),
			"rule_id": rule.get_instance_id(),
			"num_id": num_lbl.get_instance_id(),
			"title_id": row_title.get_instance_id(),
			"btn_id": act_btn.get_instance_id(),
		}
		var track_id := tid
		act_btn.pressed.connect(func() -> void:
			var next_id := "" if _jb_cur_id == track_id else track_id
			var ao := instance_from_id(audio_id)
			if ao is Object and (ao as Object).has_method("play_music"):
				(ao as Object).call("play_music", next_id, 0.45)
			_update_jukebox_in_place(next_id, active_sb, idle_sb, play_n, play_h, play_p, stop_n, stop_h, stop_p)
		)
		row.add_child(act_btn)


static func _update_jukebox_in_place(
	next_id: String,
	active_sb: StyleBox,
	idle_sb: StyleBox,
	play_n: StyleBox, play_h: StyleBox, play_p: StyleBox,
	stop_n: StyleBox, stop_h: StyleBox, stop_p: StyleBox
) -> void:
	var old_id := _jb_cur_id
	_jb_cur_id = next_id
	for tid_toggle: String in [old_id, next_id]:
		if tid_toggle.is_empty() or not _jb_rows.has(tid_toggle):
			continue
		var r: Dictionary = _jb_rows[tid_toggle]
		var on := tid_toggle == next_id
		var card := instance_from_id(int(r["card_id"])) as PanelContainer
		if card != null:
			card.add_theme_stylebox_override("panel", active_sb if on else idle_sb)
		var rail := instance_from_id(int(r["rail_id"])) as ColorRect
		if rail != null:
			rail.visible = on
		var rule := instance_from_id(int(r["rule_id"])) as ColorRect
		if rule != null:
			rule.visible = not on
		var num_lbl := instance_from_id(int(r["num_id"])) as Label
		if num_lbl != null:
			num_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if on else UiThemeBuilder.MUTED)
		var r_title := instance_from_id(int(r["title_id"])) as Label
		if r_title != null:
			r_title.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT if on else UiThemeBuilder.PARCHMENT)
		var btn := instance_from_id(int(r["btn_id"])) as Button
		if btn != null:
			btn.text = "停止" if on else "播放"
			btn.add_theme_color_override("font_hover_color", Color("#fff6e4") if on else UiThemeBuilder.BRASS_BRIGHT)
			btn.add_theme_stylebox_override("normal", stop_n if on else play_n)
			btn.add_theme_stylebox_override("hover", stop_h if on else play_h)
			btn.add_theme_stylebox_override("pressed", stop_p if on else play_p)

	var tag_lbl := instance_from_id(_jb_tag_id) as Label
	var title_lbl := instance_from_id(_jb_title_id) as Label
	var mood_lbl := instance_from_id(_jb_mood_id) as Label
	if not next_id.is_empty() and _jb_rows.has(next_id):
		var meta: Dictionary = _jb_rows[next_id]
		if tag_lbl != null:
			tag_lbl.text = "正在播放 · TRACK %02d" % int(meta["idx"])
			tag_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS)
		if title_lbl != null:
			title_lbl.text = str(meta["title"])
			title_lbl.add_theme_color_override("font_color", UiThemeBuilder.BRASS_BRIGHT)
		if mood_lbl != null:
			mood_lbl.text = str(meta["mood"])
	else:
		if tag_lbl != null:
			tag_lbl.text = "留声机待机 · 21 TRACKS"
			tag_lbl.add_theme_color_override("font_color", UiThemeBuilder.MUTED)
		if title_lbl != null:
			title_lbl.text = "未在播放"
			title_lbl.add_theme_color_override("font_color", UiThemeBuilder.PARCHMENT)
		if mood_lbl != null:
			mood_lbl.text = "轻触下方曲目开始试听黑胶母带"
