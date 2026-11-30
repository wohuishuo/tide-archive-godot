class_name UiThemeBuilder
extends RefCounted
## Portrait gothic-horror palette, 9-patch texture boxes with StyleBoxFlat fallbacks, CoC 7e tooltips, and shared UI helpers.

const INK_BLACK := Color("#0b0a0c")
const PANEL_BG := Color("#121015e8")
const DIALOG_BG := Color("#0b0a0cf2")
const NAMEPLATE_BG := Color("#1a0c10f5")
const HUD_BG := Color("#0b0a0cb8")
const PAPER_BG := Color("#161317f2")
const BUTTON_BG := Color("#16131a")
const BUTTON_HOVER_BG := Color("#211922")
const BUTTON_PRESSED_BG := Color("#2a1015")
const BUTTON_DISABLED_BG := Color("#0f0e11")

const CRIMSON := Color("#7a1e22")
const CRIMSON_BRIGHT := Color("#a82c32")
const BRASS := Color("#b8955a")
const BRASS_BRIGHT := Color("#d8b978")
const BRASS_DIM := Color("#5c4a2e")
const PARCHMENT := Color("#e8dfc8")
const MUTED := Color("#a59a86")
const TEAL := Color("#3f6b6e")
const SAN_PURPLE := Color("#6b4b7a")

const FRAME_TEXTURES := {
	"dialog": "res://art/ui_frame_dialog.png",
	"dialog_large": "res://art/ui_dialog_large.png",
	"choice_card": "res://art/ui_choice_card.png",
	"save_slot": "res://art/ui_save_slot.png",
	"panel": "res://art/ui_frame_panel.png",
	"nameplate": "res://art/ui_nameplate.png",
	"hud": "res://art/ui_hud_bar.png",
	"button": "res://art/ui_button.png",
	"button_hover": "res://art/ui_button.png",
	"button_pressed": "res://art/ui_button_pressed.png",
	"paper": "res://art/ui_paper.png",
}

const FRAME_MARGINS := {
	"dialog": [56, 46, 56, 46, 38, 30, 38, 28],
	"dialog_large": [112, 84, 112, 84, 54, 40, 54, 40],
	"choice_card": [46, 40, 46, 40, 38, 26, 38, 26],
	"save_slot": [232, 52, 80, 52, 246, 32, 82, 32],
	"panel": [96, 96, 96, 96, 74, 66, 74, 48],
	"nameplate": [56, 28, 56, 28, 52, 13, 52, 13],
	"hud": [48, 30, 48, 30, 26, 18, 26, 16],
	"button": [56, 20, 56, 20, 66, 11, 66, 11],
	"button_hover": [56, 20, 56, 20, 66, 11, 66, 11],
	"button_pressed": [64, 30, 64, 30, 66, 11, 66, 11],
	"paper": [18, 18, 18, 18, 18, 14, 18, 14],
}

const DEFAULT_SKILLS := {
	"observe": "观察",
	"reason": "推理",
	"resolve": "意志",
	"sanity": "理智",
	"fight": "斗殴",
	"agility": "敏捷",
	"spot_hidden": "侦查",
	"listen": "聆听",
	"library_use": "图书馆使用",
	"occult": "神秘学",
	"cthulhu_mythos": "克苏鲁神话",
	"history": "历史",
	"psychology": "心理学",
	"persuade": "说服",
	"fast_talk": "话术",
	"intimidate": "恐吓",
	"charm": "取悦",
	"stealth": "潜行",
	"dodge": "闪避",
	"climb": "攀爬",
	"jump": "跳跃",
	"swim": "游泳",
	"brawl": "斗殴",
	"throw": "投掷",
	"firearms": "射击",
	"first_aid": "急救",
	"medicine": "医学",
	"locksmith": "锁匠",
	"mechanical_repair": "机械维修",
	"navigate": "导航",
	"track": "追踪",
	"str": "力量",
	"con": "体质",
	"siz": "体型",
	"dex": "敏捷",
	"app": "外貌",
	"int": "智力",
	"pow": "意志",
	"edu": "教育",
	"luck": "幸运",
}

const SKILL_TOOLTIPS := {
	"luck": "命运眷顾储备；可消耗改写险境检定结果，越低越易厄运缠身。",
	"sanity": "心理承受极限；目击恐怖或惨状时检定扣减，归零即永久疯狂。",
	"san": "心理承受极限；目击恐怖或惨状时检定扣减，归零即永久疯狂。",
	"hp": "肉体耐受上限；降至2以下重伤昏迷，归零进入濒死或死亡。",
	"mp": "精神与施法能量；随休息缓慢恢复，耗尽将导致疲惫或昏迷。",
	"observe": "综合察觉与环境扫视能力，未细分的勘察检定常以此为准。",
	"reason": "分析文献、医学推演与梳理线索逻辑的综合能力。",
	"resolve": "面对惊吓、审讯交锋与精神压迫时的定力与交涉底气。",
	"fight": "近身搏斗、使用武器与物理压制的综合实战能力。",
	"agility": "突发躲闪、潜近与翻越障碍的身体协调能力。",
	"spot_hidden": "敏锐扫视环境，发现暗门、血迹、隐藏物件或潜伏威胁。",
	"listen": "捕捉隔墙私语、远处脚步与黑暗中不易察觉的异常声响。",
	"library_use": "在档案、旧报纸与书库中有条理地检索关键文献线索。",
	"occult": "辨识民间传说、秘教仪式与占卜符号（非真神话本身）。",
	"cthulhu_mythos": "对禁忌宇宙真相的理解；越精深则理智上限越低。",
	"history": "考证古迹年代、家族谱系、地方掌故与事件脉络。",
	"psychology": "洞察微表情与言辞破绽，判断对方是否撒谎或动摇。",
	"persuade": "以逻辑、诚意与事实改变他人立场，耗时长但效果稳固。",
	"fast_talk": "用伪装、欺骗或巧言在短时间内迅速糊弄目标过关。",
	"intimidate": "以气势、威胁或暴力暗示迫使对方屈服，易结下怨恨。",
	"charm": "借助魅力、奉承或共情博取好感，诱使对方主动配合。",
	"stealth": "压低身形与脚步，悄无声息地尾随、潜入或避开视线。",
	"dodge": "在遭突袭、挥砍或飞来横祸时敏捷闪身规避致命伤害。",
	"climb": "借助绳索或徒手翻越峭壁、外墙、管道等垂直障碍。",
	"jump": "跨越沟壑、屋顶间隙或在坠落时缓冲落点降低损伤。",
	"swim": "在急流、深水或暗潮中维持浮力、潜游与水下自救。",
	"brawl": "徒手格斗及使用匕首、棍棒等近身武器进行肉搏攻防。",
	"throw": "将石块、燃烧瓶或投掷物精准砸向目标或制造声响。",
	"firearms": "使用手枪、步枪或霰弹枪进行瞄准击发与战术压制。",
	"first_aid": "现场紧急止血、包扎与固定伤处，抢回濒死同伴生机。",
	"medicine": "诊断疑难病症、尸检死因、毒理分析与外科救治。",
	"locksmith": "不用钥匙撬开机械门锁、保险箱或破解简易机关。",
	"mechanical_repair": "检修枪械卡壳、故障车辆与精密机械装置。",
	"navigate": "借助地图、罗盘或星象在荒野、迷雾与海上辨明方向。",
	"track": "循着泥地足迹、折枝、胎痕与血滴追查目标去向。",
	"str": "纯粹的肌肉力量，决定徒手伤害加值与负重能力。",
	"con": "体格耐力与生命上限基础，抵抗毒素、疾病与严寒。",
	"siz": "身高与体重尺度，共同决定生命值与体格大小。",
	"dex": "反应速度、先攻顺序以及闪避基础值的决定属性。",
	"app": "外表风度与第一印象，常辅助取悦与社交切入。",
	"int": "临场理解与灵感敏锐度，兴趣技能总点数为其 2 倍。",
	"pow": "意志力量，直接决定初始理智（SAN）与魔法值（MP）。",
	"edu": "受教育程度与专业学识，职业技能点多源于此。",
}


static func build(display_font: Font, body_font: Font) -> Theme:
	var serif := display_font if display_font != null else load_font("res://art/display.otf")
	var sans := body_font if body_font != null else load_font("res://art/interface.otf")

	var theme := Theme.new()
	if sans != null:
		theme.default_font = sans
	theme.default_font_size = 24

	theme.set_color("font_color", "Label", PARCHMENT)
	theme.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.72))
	if serif != null:
		theme.set_font("font", "HeaderLarge", serif)

	theme.set_color("default_color", "RichTextLabel", PARCHMENT)
	theme.set_color("font_color", "RichTextLabel", PARCHMENT)
	theme.set_stylebox("normal", "RichTextLabel", flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0))

	theme.set_stylebox("panel", "PanelContainer", panel_box("panel"))

	theme.set_color("font_color", "Button", PARCHMENT)
	theme.set_color("font_hover_color", "Button", BRASS_BRIGHT)
	theme.set_color("font_focus_color", "Button", BRASS_BRIGHT)
	theme.set_color("font_pressed_color", "Button", PARCHMENT)
	theme.set_color("font_disabled_color", "Button", Color("#6d6558"))
	theme.set_stylebox("normal", "Button", panel_box("button"))
	theme.set_stylebox("hover", "Button", panel_box("button_hover"))
	theme.set_stylebox("pressed", "Button", panel_box("button_pressed"))
	theme.set_stylebox("disabled", "Button", panel_box("button_disabled"))
	theme.set_stylebox("focus", "Button", flat_box(Color.TRANSPARENT, BRASS_BRIGHT, 2, 4, 14, 9))

	theme.set_stylebox("background", "ProgressBar", flat_box(INK_BLACK, BRASS_DIM, 1, 2, 0, 0))
	theme.set_stylebox("fill", "ProgressBar", flat_box(CRIMSON, CRIMSON_BRIGHT, 0, 2, 0, 0))

	theme.set_stylebox("panel", "TooltipPanel", flat_box(INK_BLACK, BRASS, 1, 4, 12, 8))
	theme.set_color("font_color", "TooltipLabel", PARCHMENT)
	theme.set_font_size("font_size", "TooltipLabel", 18)

	theme.set_stylebox("panel", "FileDialog", flat_box(INK_BLACK, BRASS, 1, 4, 12, 12))

	for input_type: String in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", input_type, flat_box(INK_BLACK, BRASS_DIM, 1, 4, 12, 10))
		theme.set_stylebox("focus", input_type, flat_box(INK_BLACK, BRASS_BRIGHT, 1, 4, 12, 10))
		theme.set_stylebox("read_only", input_type, flat_box(Color("#121014"), BRASS_DIM, 1, 4, 12, 10))
		theme.set_color("font_color", input_type, PARCHMENT)
		theme.set_color("font_placeholder_color", input_type, MUTED)
		theme.set_font_size("font_size", input_type, 24)

	theme.set_stylebox("normal", "CheckButton", flat_box(BUTTON_BG, BRASS_DIM, 1, 4, 14, 10))
	theme.set_stylebox("hover", "CheckButton", flat_box(BUTTON_HOVER_BG, BRASS, 1, 4, 14, 10))
	theme.set_stylebox("pressed", "CheckButton", flat_box(BUTTON_PRESSED_BG, BRASS_BRIGHT, 1, 4, 14, 10))
	theme.set_stylebox("hover_pressed", "CheckButton", flat_box(BUTTON_PRESSED_BG, BRASS_BRIGHT, 1, 4, 14, 10))
	theme.set_stylebox("focus", "CheckButton", flat_box(Color.TRANSPARENT, BRASS_BRIGHT, 2, 4, 14, 10))
	theme.set_color("font_color", "CheckButton", PARCHMENT)
	theme.set_color("font_pressed_color", "CheckButton", BRASS_BRIGHT)
	theme.set_color("font_hover_color", "CheckButton", BRASS_BRIGHT)
	theme.set_font_size("font_size", "CheckButton", 24)

	theme.set_stylebox("panel", "PopupMenu", flat_box(PANEL_BG, BRASS, 1, 4, 8, 8))
	theme.set_stylebox("hover", "PopupMenu", flat_box(BUTTON_HOVER_BG, BRASS_BRIGHT, 1, 3, 8, 6))
	theme.set_color("font_color", "PopupMenu", PARCHMENT)
	theme.set_color("font_hover_color", "PopupMenu", BRASS_BRIGHT)
	theme.set_font_size("font_size", "PopupMenu", 22)

	theme.set_stylebox("slider", "HSlider", flat_box(INK_BLACK, BRASS_DIM, 1, 3, 4, 4))
	theme.set_stylebox("grabber_area", "HSlider", flat_box(CRIMSON, CRIMSON_BRIGHT, 0, 3, 4, 4))
	theme.set_stylebox("grabber_area_highlight", "HSlider", flat_box(CRIMSON_BRIGHT, BRASS_BRIGHT, 0, 3, 4, 4))

	var scroll_grabber := flat_box(BRASS_DIM, BRASS, 0, 3, 2, 2)
	var scroll_track := flat_box(Color("#0b0a0c99"), Color.TRANSPARENT, 0, 3, 2, 2)
	for bar_type: String in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("grabber", bar_type, scroll_grabber)
		theme.set_stylebox("grabber_highlight", bar_type, flat_box(BRASS, BRASS_BRIGHT, 0, 3, 2, 2))
		theme.set_stylebox("grabber_pressed", bar_type, flat_box(CRIMSON, BRASS, 0, 3, 2, 2))
		theme.set_stylebox("scroll", bar_type, scroll_track)

	return theme


static func panel_box(kind: String = "panel") -> StyleBox:
	var tex_path: String = str(FRAME_TEXTURES.get(kind, ""))
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		var tex := load(tex_path) as Texture2D
		if tex != null:
			var box := StyleBoxTexture.new()
			box.texture = tex
			var m: Array = FRAME_MARGINS.get(kind, [16, 16, 16, 16, 12, 8, 12, 8])
			box.texture_margin_left = float(m[0])
			box.texture_margin_top = float(m[1])
			box.texture_margin_right = float(m[2])
			box.texture_margin_bottom = float(m[3])
			box.content_margin_left = float(m[4])
			box.content_margin_top = float(m[5])
			box.content_margin_right = float(m[6])
			box.content_margin_bottom = float(m[7])
			if kind == "button_hover":
				box.modulate_color = Color(1.12, 1.06, 0.96, 1.0)
			return box

	match kind:
		"dialog", "dialog_large":
			var dlg := flat_box(DIALOG_BG, BRASS, 2, 6, 36, 28)
			dlg.border_width_top = 2
			dlg.border_width_bottom = 3
			return dlg
		"choice_card":
			return flat_box(Color("#121017eb"), BRASS, 2, 6, 26, 18)
		"save_slot":
			return flat_box(Color("#121015eb"), BRASS, 2, 6, 24, 18)
		"nameplate":
			var plate := flat_box(NAMEPLATE_BG, BRASS, 1, 3, 18, 7)
			plate.border_width_left = 3
			plate.border_width_bottom = 2
			return plate
		"hud":
			var hud := flat_box(HUD_BG, BRASS, 0, 0, 12, 8)
			hud.border_width_bottom = 2
			return hud
		"paper":
			return flat_box(PAPER_BG, BRASS, 1, 4, 16, 14)
		"button":
			return flat_box(BUTTON_BG, BRASS, 1, 4, 14, 9)
		"button_hover":
			return flat_box(BUTTON_HOVER_BG, BRASS_BRIGHT, 1, 4, 14, 9)
		"button_pressed":
			return flat_box(BUTTON_PRESSED_BG, CRIMSON, 2, 4, 14, 9)
		"button_disabled":
			return flat_box(BUTTON_DISABLED_BG, Color("#3a3228"), 1, 4, 14, 9)
		"crimson":
			return flat_box(BUTTON_PRESSED_BG, CRIMSON_BRIGHT, 1, 4, 14, 9)
		_:
			return flat_box(PANEL_BG, BRASS, 1, 4, 14, 10)


static func flat_box(fill: Color, border: Color, weight: int = 1, radius: int = 4, inset_x: int = 12, inset_y: int = 8) -> StyleBoxFlat:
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


static func load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path) as Font
	return null


static func ui_font(ui: Object, display: bool = false) -> Font:
	if ui != null:
		var prop := "_serif" if display else "_sans"
		var value: Variant = ui.get(prop)
		if value is Font:
			return value as Font
	return load_font("res://art/display.otf" if display else "res://art/interface.otf")


static func icon_texture(icon_name: String) -> Texture2D:
	var path := "res://art/icons/%s.svg" % icon_name
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func style_button(button: Button, variant: String = "normal", inset_x: int = 14, inset_y: int = 9) -> void:
	var normal_box: StyleBox
	var hover_box: StyleBox
	var pressed_box: StyleBox
	var disabled_box: StyleBox
	var fx := inset_x
	var fy := inset_y
	if variant in ["quiet", "chip", "compact"]:
		normal_box = flat_box(BUTTON_BG, BRASS_DIM, 1, 4, inset_x, inset_y)
		hover_box = flat_box(BUTTON_HOVER_BG, BRASS, 1, 4, inset_x, inset_y)
		pressed_box = flat_box(BUTTON_PRESSED_BG, BRASS_BRIGHT, 1, 4, inset_x, inset_y)
		disabled_box = flat_box(BUTTON_DISABLED_BG, Color("#3a3228"), 1, 4, inset_x, inset_y)
	elif variant == "primary":
		normal_box = flat_box(BUTTON_PRESSED_BG, CRIMSON_BRIGHT, 1, 4, inset_x, inset_y)
		hover_box = flat_box(Color("#3b151c"), BRASS_BRIGHT, 1, 4, inset_x, inset_y)
		pressed_box = flat_box(Color("#521b23"), BRASS, 2, 4, inset_x, inset_y)
		disabled_box = flat_box(BUTTON_DISABLED_BG, Color("#3a3228"), 1, 4, inset_x, inset_y)
	elif variant == "transparent":
		normal_box = flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 4, inset_x, inset_y)
		hover_box = flat_box(Color("#ffffff12"), BRASS_DIM, 1, 4, inset_x, inset_y)
		pressed_box = flat_box(Color("#d8b97822"), BRASS, 1, 4, inset_x, inset_y)
		disabled_box = flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 4, inset_x, inset_y)
	else:
		fx = maxi(inset_x, 66)
		fy = maxi(inset_y, 11)
		normal_box = panel_box("button")
		hover_box = panel_box("button_hover")
		pressed_box = panel_box("button_pressed")
		disabled_box = panel_box("button_disabled")
		for sb: StyleBox in [normal_box, hover_box, pressed_box, disabled_box]:
			sb.content_margin_left = fx
			sb.content_margin_right = fx
			sb.content_margin_top = fy
			sb.content_margin_bottom = fy
	button.add_theme_stylebox_override("normal", normal_box)
	button.add_theme_stylebox_override("hover", hover_box)
	button.add_theme_stylebox_override("pressed", pressed_box)
	button.add_theme_stylebox_override("disabled", disabled_box)
	button.add_theme_stylebox_override("focus", flat_box(Color.TRANSPARENT, BRASS_BRIGHT, 2, 4, fx, fy))
	button.add_theme_color_override("font_color", PARCHMENT)
	button.add_theme_color_override("font_hover_color", BRASS_BRIGHT)
	button.add_theme_color_override("font_focus_color", BRASS_BRIGHT)
	button.add_theme_color_override("font_pressed_color", PARCHMENT)
	button.add_theme_color_override("font_disabled_color", Color("#6d6558"))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func skill_label(session: Object, key: String) -> String:
	if session != null and session.has_method("skill_label"):
		var label := str(session.call("skill_label", key)).strip_edges()
		if not label.is_empty() and label != key:
			return label
	return str(DEFAULT_SKILLS.get(key, key))


static func skill_tooltip(key: String) -> String:
	return str(SKILL_TOOLTIPS.get(key, ""))


static func motion_enabled(ui: Object) -> bool:
	if ui == null:
		return true
	var cfg: Variant = ui.get("_config")
	if cfg is ConfigFile:
		return bool((cfg as ConfigFile).get_value("accessibility", "motion", true))
	return true


static func fx_quality(ui: Object) -> String:
	var default_tier := "medium" if (ui != null and ui.get("_android") == true) else "high"
	if ui == null:
		return default_tier
	var cfg: Variant = ui.get("_config")
	if cfg is ConfigFile:
		var tier := str((cfg as ConfigFile).get_value("accessibility", "fx_quality", default_tier)).to_lower()
		if tier in ["high", "medium", "low"]:
			return tier
	return default_tier


static func play_ui_sfx(ui: Object, sfx_id: String = "ui_click") -> void:
	if ui == null:
		return
	var audio: Variant = ui.get("_audio")
	if audio is Object and (audio as Object).has_method("ui"):
		(audio as Object).call("ui", sfx_id)
	elif ui.has_method("_play_sound"):
		ui.call("_play_sound", "choose")
