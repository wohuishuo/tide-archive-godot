class_name UiThemeBuilder
extends RefCounted
## Portrait dark-gothic tactile theme: Android M3 tonal elevation ladder + 8dp spatial grid +
## 4-tier typography + bespoke 9-slice plates (UiAaaAssets) + UiMotion juice + CoC 7e tooltips.

# ===== MATERIAL 3 TONAL SURFACE ELEVATION LADDER (no pure #000000) =====
const SURFACE_BASE := Color("#0d0c12")
const SURFACE_CONTAINER := Color("#15131d")
const SURFACE_ELEVATED := Color("#1e1b28")
const SURFACE_HIGHEST := Color("#272334")

# ===== ANDROID 8DP GRID (720px logical base = 2x 360dp) & 4-TIER M3 TYPOGRAPHY =====
const GRID_XS := 8
const GRID_SM := 16
const GRID_MD := 24
const GRID_LG := 32
const SAFE_OUTER_X := 32
const SAFE_BOTTOM_MIN := 40
const TOUCH_TARGET_MIN := 64
const TOUCH_PRIMARY_H := 92
const TOUCH_SECONDARY_H := 80
const TOUCH_CHOICE_H := 88
const TYPE_DISPLAY := 32
const TYPE_TITLE := 24
const TYPE_BODY := 22
const TYPE_LABEL := 18

# ===== DIEGETIC OBSIDIAN / ANTIQUE-BRASS / CRIMSON-LACQUER PALETTE =====
const INK_BLACK := Color("#0d0c12")
const VOID_OBSIDIAN := Color("#0d0c12")
const OBSIDIAN := Color("#0d0c12")
const SMOKED_GLASS := Color("#15131df2")
const PLUM_SHADOW := Color("#17141d")
const OXBLOOD_LACQUER := Color("#9c1b2e")
const PANEL_BG := Color("#15131df4")
const DIALOG_BG := Color("#0d0c12f0")
const NAMEPLATE_BG := Color("#9c1b2ef0")
const HUD_BG := Color("#0d0c12cc")
const PAPER_BG := Color("#17141df2")
const BUTTON_BG := Color("#1e1b28ee")
const BUTTON_HOVER_BG := Color("#272334f4")
const BUTTON_PRESSED_BG := Color("#4f0d17f6")
const BUTTON_DISABLED_BG := Color("#15131db8")

const HAIRLINE := Color("#c8a56628")
const HAIRLINE_BRIGHT := Color("#e2c68c55")
const CRIMSON := Color("#9c1b2e")
const CRIMSON_BRIGHT := Color("#c4283e")
const BLOOD_GLOW := Color("#c4283e")
const BRASS := Color("#c8a566")
const BRASS_BRIGHT := Color("#e2c68c")
const BRASS_DIM := Color("#6e593566")
const BRASS_PATINA := Color("#6e5935")
const SILVER := Color("#9c938a")
const PARCHMENT := Color("#e8dfd0")
const MUTED := Color("#9c938a")
const EMERALD := Color("#3d8f72")
const TEAL := Color("#3d8f72")
const ABYSS_TEAL := Color("#5cd4a6")
const SAN_PURPLE := Color("#7d5ba6")
const CARCOSA_OCHRE := Color("#c8a566")
const TINDALOS_VIOLET := Color("#7d5ba6")

const FRAME_TEXTURES := {
	"dialog": "res://art/ui_frame_dialog.png",
	"panel": "res://art/ui_frame_panel.png",
	"hud": "res://art/ui_hud_bar.png",
	"button": "res://art/ui_button.png",
	"button_hover": "res://art/ui_button.png",
	"button_pressed": "res://art/ui_button_pressed.png",
	"paper": "res://art/ui_paper.png",
}

const FRAME_MARGINS := {
	"v5_dialog": [108, 60, 108, 60, 56, 40, 56, 34],
	"v5_card": [108, 47, 108, 47, 56, 28, 56, 34],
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
	"credit_rating": "信用评级",
	"archaeology": "考古学",
	"anthropology": "人类学",
	"natural_world": "博物学",
	"science": "科学",
	"electrical_repair": "电气维修",
	"drive_auto": "驾驶",
	"pilot": "领航/飞行",
	"disguise": "乔装",
	"sleight_of_hand": "妙手",
	"appraisal": "估价",
	"law": "法律",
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
	"credit_rating": "衡量财富、人脉与购买力；直接决定军械预算、商店权限与贿赂谈判筹码。",
	"archaeology": "断代古迹、辨识古代石刻碑文与发掘遗迹结构。",
	"anthropology": "观察部族习俗、禁忌仪轨与封闭社群的社会暗流。",
	"natural_world": "辨认动植物、潮汐气象、毒草与异常生态变异。",
	"science": "运用化学、物理、法医与生物知识分析样本与机关。",
	"electrical_repair": "检修无线电台、发电机、电路断路与照明设备。",
	"drive_auto": "在恶劣路况或追逐中驾驶汽车、卡车与改装载具突围。",
	"pilot": "操控船只、汽艇或飞行器穿越风暴与暗礁。",
	"disguise": "借助服饰、姿态与口音冒充他人混入禁区。",
	"sleight_of_hand": "悄无声息地顺走钥匙、藏匿证物或暗中调包。",
	"appraisal": "鉴定古董、珠宝与秘教器物的真伪、年代与黑市价值。",
	"law": "洞悉司法程序、契约漏洞，并以法理向官员施压。",
	"str": "纯粹的肌肉力量，决定徒手伤害加值与负重能力。",
	"con": "体格耐力与生命上限基础，抵抗毒素、疾病与严寒。",
	"siz": "身高与体重尺度，共同决定生命值与体格大小。",
	"dex": "反应速度、先攻顺序以及闪避基础值的决定属性。",
	"app": "外表风度与第一印象，常辅助取悦与社交切入。",
	"int": "临场理解与灵感敏锐度，兴趣技能总点数为其 2 倍。",
	"pow": "意志力量，直接决定初始理智（SAN）与魔法值（MP）。",
	"edu": "受教育程度与专业学识，职业技能点多源于此。",
}


const _CustomIllustration = preload("res://scripts/custom_illustration.gd")

const _FLAT_BOX_CACHE_LIMIT := 256

static var _font_cache: Dictionary = {}
static var _icon_cache: Dictionary = {}
static var _item_tex_cache: Dictionary = {}
static var _flat_box_cache: Dictionary = {}
static var _panel_box_cache: Dictionary = {}
static var _grad_sb_cache: Dictionary = {}
static var _v_spacer_tex: ImageTexture = null
static var _h_spacer_tex: ImageTexture = null


static func build(display_font: Font, body_font: Font) -> Theme:
	var serif := display_font if display_font != null else load_font("res://art/display.otf")
	var sans := body_font if body_font != null else load_font("res://art/interface.otf")

	var theme := Theme.new()
	if sans != null:
		theme.default_font = sans
	theme.default_font_size = TYPE_BODY

	theme.set_color("font_color", "Label", PARCHMENT)
	theme.set_color("font_shadow_color", "Label", Color(0.05, 0.04, 0.07, 0.78))
	if serif != null:
		theme.set_font("font", "HeaderLarge", serif)

	theme.set_color("default_color", "RichTextLabel", PARCHMENT)
	theme.set_color("font_color", "RichTextLabel", PARCHMENT)
	theme.set_stylebox("normal", "RichTextLabel", shared_flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0))

	theme.set_stylebox("panel", "PanelContainer", panel_box("panel"))

	theme.set_color("font_color", "Button", PARCHMENT)
	theme.set_color("font_hover_color", "Button", BRASS_BRIGHT)
	theme.set_color("font_focus_color", "Button", BRASS_BRIGHT)
	theme.set_color("font_pressed_color", "Button", PARCHMENT)
	theme.set_color("font_disabled_color", "Button", Color("#6d6558"))
	theme.set_stylebox("normal", "Button", shared_flat_box(SURFACE_ELEVATED, BRASS_DIM, 1, 5, 16, 10))
	theme.set_stylebox("hover", "Button", shared_flat_box(SURFACE_HIGHEST, BRASS_BRIGHT, 1, 5, 16, 10))
	theme.set_stylebox("pressed", "Button", shared_flat_box(BUTTON_PRESSED_BG, CRIMSON_BRIGHT, 2, 5, 16, 10))
	theme.set_stylebox("disabled", "Button", shared_flat_box(SURFACE_CONTAINER, Color("#342c28"), 1, 5, 16, 10))
	theme.set_stylebox("focus", "Button", shared_flat_box(Color.TRANSPARENT, BRASS_BRIGHT, 2, 5, 16, 10))

	theme.set_stylebox("background", "ProgressBar", shared_flat_box(SURFACE_BASE, BRASS_DIM, 1, 2, 0, 0))
	theme.set_stylebox("fill", "ProgressBar", shared_flat_box(CRIMSON, CRIMSON_BRIGHT, 0, 2, 0, 0))

	theme.set_stylebox("panel", "TooltipPanel", shared_flat_box(SURFACE_CONTAINER, BRASS, 1, 4, 16, 8))
	theme.set_color("font_color", "TooltipLabel", PARCHMENT)
	theme.set_font_size("font_size", "TooltipLabel", TYPE_LABEL)

	theme.set_stylebox("panel", "FileDialog", shared_flat_box(SURFACE_CONTAINER, BRASS, 1, 4, 16, 16))

	for input_type: String in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", input_type, shared_flat_box(SURFACE_BASE, BRASS_DIM, 1, 4, 16, 10))
		theme.set_stylebox("focus", input_type, shared_flat_box(SURFACE_BASE, BRASS_BRIGHT, 1, 4, 16, 10))
		theme.set_stylebox("read_only", input_type, shared_flat_box(SURFACE_CONTAINER, BRASS_DIM, 1, 4, 16, 10))
		theme.set_color("font_color", input_type, PARCHMENT)
		theme.set_color("font_placeholder_color", input_type, MUTED)
		theme.set_font_size("font_size", input_type, TYPE_BODY)

	theme.set_stylebox("normal", "CheckButton", shared_flat_box(SURFACE_ELEVATED, BRASS_DIM, 1, 4, 16, 10))
	theme.set_stylebox("hover", "CheckButton", shared_flat_box(SURFACE_HIGHEST, BRASS, 1, 4, 16, 10))
	theme.set_stylebox("pressed", "CheckButton", shared_flat_box(BUTTON_PRESSED_BG, BRASS_BRIGHT, 1, 4, 16, 10))
	theme.set_stylebox("hover_pressed", "CheckButton", shared_flat_box(BUTTON_PRESSED_BG, BRASS_BRIGHT, 1, 4, 16, 10))
	theme.set_stylebox("focus", "CheckButton", shared_flat_box(Color.TRANSPARENT, BRASS_BRIGHT, 2, 4, 16, 10))
	theme.set_color("font_color", "CheckButton", PARCHMENT)
	theme.set_color("font_pressed_color", "CheckButton", BRASS_BRIGHT)
	theme.set_color("font_hover_color", "CheckButton", BRASS_BRIGHT)
	theme.set_font_size("font_size", "CheckButton", TYPE_BODY)

	theme.set_stylebox("panel", "PopupMenu", shared_flat_box(SURFACE_CONTAINER, BRASS, 1, 4, 8, 8))
	theme.set_stylebox("hover", "PopupMenu", shared_flat_box(SURFACE_HIGHEST, BRASS_BRIGHT, 1, 3, 8, 6))
	theme.set_color("font_color", "PopupMenu", PARCHMENT)
	theme.set_color("font_hover_color", "PopupMenu", BRASS_BRIGHT)
	theme.set_font_size("font_size", "PopupMenu", TYPE_BODY)

	theme.set_stylebox("slider", "HSlider", shared_flat_box(SURFACE_BASE, BRASS_DIM, 1, 3, 4, 4))
	theme.set_stylebox("grabber_area", "HSlider", shared_flat_box(CRIMSON, CRIMSON_BRIGHT, 0, 3, 4, 4))
	theme.set_stylebox("grabber_area_highlight", "HSlider", shared_flat_box(CRIMSON_BRIGHT, BRASS_BRIGHT, 0, 3, 4, 4))

	var v_scroll_track := shared_flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 2, 2, 0)
	var v_grab_idle := shared_flat_box(Color("#c8a56666"), Color.TRANSPARENT, 0, 2, 2, 0)
	var v_grab_hover := shared_flat_box(Color("#c8a566aa"), Color.TRANSPARENT, 0, 2, 2, 0)
	var v_grab_press := shared_flat_box(Color("#c8a566cc"), Color.TRANSPARENT, 0, 2, 2, 0)
	theme.set_stylebox("scroll", "VScrollBar", v_scroll_track)
	theme.set_stylebox("scroll_focus", "VScrollBar", v_scroll_track)
	theme.set_stylebox("grabber", "VScrollBar", v_grab_idle)
	theme.set_stylebox("grabber_highlight", "VScrollBar", v_grab_hover)
	theme.set_stylebox("grabber_pressed", "VScrollBar", v_grab_press)

	var h_scroll_track := shared_flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 2, 0, 2)
	var h_grab_idle := shared_flat_box(Color("#c8a56666"), Color.TRANSPARENT, 0, 2, 0, 2)
	var h_grab_hover := shared_flat_box(Color("#c8a566aa"), Color.TRANSPARENT, 0, 2, 0, 2)
	var h_grab_press := shared_flat_box(Color("#c8a566cc"), Color.TRANSPARENT, 0, 2, 0, 2)
	theme.set_stylebox("scroll", "HScrollBar", h_scroll_track)
	theme.set_stylebox("scroll_focus", "HScrollBar", h_scroll_track)
	theme.set_stylebox("grabber", "HScrollBar", h_grab_idle)
	theme.set_stylebox("grabber_highlight", "HScrollBar", h_grab_hover)
	theme.set_stylebox("grabber_pressed", "HScrollBar", h_grab_press)

	# Keep increment/decrement icons compact & statically cached so scrollbars stay 4px with zero orphan ImageTextures.
	if _v_spacer_tex == null:
		var v_img := Image.create(4, 1, false, Image.FORMAT_RGBA8)
		v_img.fill(Color.TRANSPARENT)
		_v_spacer_tex = ImageTexture.create_from_image(v_img)
	if _h_spacer_tex == null:
		var h_img := Image.create(1, 4, false, Image.FORMAT_RGBA8)
		h_img.fill(Color.TRANSPARENT)
		_h_spacer_tex = ImageTexture.create_from_image(h_img)
	for icon_slot: String in ["increment", "increment_highlight", "increment_pressed", "decrement", "decrement_highlight", "decrement_pressed"]:
		theme.set_icon(icon_slot, "VScrollBar", _v_spacer_tex)
		theme.set_icon(icon_slot, "HScrollBar", _h_spacer_tex)

	UiAaaAssets.prewarm_deferred()
	return theme


static func panel_box(kind: String = "panel") -> StyleBox:
	if _panel_box_cache.has(kind):
		return _panel_box_cache[kind] as StyleBox
	# Tactile obsidian-leather / brass-filigree / lacquer 9-slice plates (immutable cached instances).
	var sb: StyleBox
	match kind:
		"dialog", "dialog_large", "v5_dialog":
			if UiAaaAssets.has_plate("dialogue_ink_dock"):
				sb = UiAaaAssets.shared_plate_stylebox("dialogue_ink_dock")
			else:
				sb = _shared_flat_box_ex(DIALOG_BG, HAIRLINE, 0, 0, 24, 16, -1, 1, -1, -1)
		"choice_card", "v5_card":
			if UiAaaAssets.has_plate("choice_tarot_plate"):
				sb = UiAaaAssets.shared_plate_stylebox("choice_tarot_plate")
			else:
				sb = shared_flat_box(SURFACE_CONTAINER, HAIRLINE, 1, 6, 16, 12)
		"choice_danger":
			if UiAaaAssets.has_plate("choice_danger_plate"):
				sb = UiAaaAssets.shared_plate_stylebox("choice_danger_plate")
			else:
				sb = shared_flat_box(Color("#1f0f15f2"), CRIMSON_BRIGHT, 1, 6, 16, 12)
		"save_slot", "case_folder":
			if UiAaaAssets.has_plate("case_folder_cover"):
				sb = UiAaaAssets.shared_plate_stylebox("case_folder_cover")
			else:
				sb = shared_flat_box(SURFACE_CONTAINER, HAIRLINE, 1, 6, 16, 12)
		"nameplate":
			if UiAaaAssets.has_plate("speaker_banner_lacquer"):
				sb = UiAaaAssets.shared_plate_stylebox("speaker_banner_lacquer")
			else:
				sb = _shared_flat_box_ex(Color("#15131de8"), CRIMSON_BRIGHT, 0, 2, 16, 8, 3, -1, -1, -1)
		"hud":
			sb = shared_flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0)
		"paper", "folio", "panel":
			if UiAaaAssets.has_plate("modal_folio_frame"):
				sb = UiAaaAssets.shared_plate_stylebox("modal_folio_frame")
			else:
				sb = shared_flat_box(SURFACE_CONTAINER, BRASS_PATINA, 1, 6, 24, 16)
		"socket":
			if UiAaaAssets.has_plate("slot_socket_frame"):
				sb = UiAaaAssets.shared_plate_stylebox("slot_socket_frame")
			else:
				sb = shared_flat_box(SURFACE_BASE, BRASS_PATINA, 1, 6, 16, 16)
		"button":
			if UiAaaAssets.has_plate("title_sub_plaque"):
				sb = UiAaaAssets.shared_plate_stylebox("title_sub_plaque")
			else:
				sb = shared_flat_box(SURFACE_ELEVATED, BRASS_DIM, 1, 6, 16, 10)
		"button_hover":
			if UiAaaAssets.has_plate("title_sub_plaque"):
				sb = UiAaaAssets.shared_plate_stylebox("title_sub_plaque", Color(1.10, 1.07, 1.01, 1.0))
			else:
				sb = shared_flat_box(SURFACE_HIGHEST, BRASS_BRIGHT, 1, 6, 16, 10)
		"button_pressed":
			if UiAaaAssets.has_plate("title_sub_plaque"):
				sb = UiAaaAssets.shared_plate_stylebox("title_sub_plaque", Color(0.84, 0.78, 0.76, 1.0))
			else:
				sb = shared_flat_box(BUTTON_PRESSED_BG, CRIMSON_BRIGHT, 1, 6, 16, 10)
		"button_disabled":
			if UiAaaAssets.has_plate("title_sub_plaque"):
				sb = UiAaaAssets.shared_plate_stylebox("title_sub_plaque", Color(0.56, 0.54, 0.58, 0.72))
			else:
				sb = shared_flat_box(BUTTON_DISABLED_BG, Color("#ffffff10"), 1, 6, 16, 10)
		"crimson", "primary", "attack":
			if UiAaaAssets.has_plate("combat_attack_plate"):
				sb = UiAaaAssets.shared_plate_stylebox("combat_attack_plate")
			else:
				sb = shared_flat_box(CRIMSON, BRASS, 1, 6, 16, 10)
		"ribbon":
			if UiAaaAssets.has_plate("title_cta_ribbon"):
				sb = UiAaaAssets.shared_plate_stylebox("title_cta_ribbon")
			else:
				sb = shared_flat_box(CRIMSON, BRASS_BRIGHT, 1, 6, 24, 12)
		"steel":
			if UiAaaAssets.has_plate("combat_deck_steel"):
				sb = UiAaaAssets.shared_plate_stylebox("combat_deck_steel")
			else:
				sb = shared_flat_box(SURFACE_ELEVATED, BRASS_PATINA, 1, 6, 16, 10)
		"tab_active":
			if UiAaaAssets.has_plate("tab_ribbon_active"):
				sb = UiAaaAssets.shared_plate_stylebox("tab_ribbon_active")
			else:
				sb = _shared_flat_box_ex(Color("#9c1b2e44"), CRIMSON_BRIGHT, 0, 0, 16, 8, -1, -1, -1, 2)
		_:
			if UiAaaAssets.has_plate("modal_folio_frame"):
				sb = UiAaaAssets.shared_plate_stylebox("modal_folio_frame")
			else:
				sb = shared_flat_box(SURFACE_CONTAINER, BRASS_PATINA, 1, 6, 16, 12)
	_panel_box_cache[kind] = sb
	return sb


## Returns an IMMUTABLE cached StyleBoxFlat (zero allocation on rebuild). NEVER mutate returned object!
static func shared_flat_box(fill: Color, border: Color, weight: int = 1, radius: int = 4, inset_x: int = 12, inset_y: int = 8) -> StyleBoxFlat:
	return _shared_flat_box_ex(fill, border, weight, radius, inset_x, inset_y, -1, -1, -1, -1)


static func _shared_flat_box_ex(fill: Color, border: Color, weight: int, radius: int, inset_x: int, inset_y: int, bl: int, bt: int, br: int, bb: int) -> StyleBoxFlat:
	var key := "%s|%s|%d|%d|%d|%d|%d|%d|%d|%d" % [fill.to_html(true), border.to_html(true), weight, radius, inset_x, inset_y, bl, bt, br, bb]
	if _flat_box_cache.has(key):
		return _flat_box_cache[key] as StyleBoxFlat
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(weight)
	if bl >= 0:
		style.border_width_left = bl
	if bt >= 0:
		style.border_width_top = bt
	if br >= 0:
		style.border_width_right = br
	if bb >= 0:
		style.border_width_bottom = bb
	style.set_corner_radius_all(radius)
	style.content_margin_left = inset_x
	style.content_margin_right = inset_x
	style.content_margin_top = inset_y
	style.content_margin_bottom = inset_y
	if _flat_box_cache.size() >= _FLAT_BOX_CACHE_LIMIT:
		_flat_box_cache.clear()
	_flat_box_cache[key] = style
	return style


## Mutation-safe fresh StyleBoxFlat (callers that customize borders/margins can safely mutate it;
## use shared_flat_box() for immutable hot paths).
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
	if _font_cache.has(path):
		return _font_cache[path] as Font
	var font: Font = null
	if ResourceLoader.exists(path):
		font = load(path) as Font
	_font_cache[path] = font
	return font


static func ui_font(ui: Object, display: bool = false) -> Font:
	if ui != null:
		var prop := "_serif" if display else "_sans"
		var value: Variant = ui.get(prop)
		if value is Font:
			return value as Font
	return load_font("res://art/display.otf" if display else "res://art/interface.otf")


static func icon_texture(icon_name: String) -> Texture2D:
	var k := icon_name.strip_edges()
	if k.is_empty():
		return null
	if _icon_cache.has(k):
		return _icon_cache[k] as Texture2D
	var tex: Texture2D = null
	if k.begins_with("act_") or k.begins_with("nav_"):
		tex = UiAaaAssets.medallion(k)
	if tex == null:
		var path := "res://art/icons/%s.svg" % k
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
		else:
			tex = UiAaaAssets.medallion(k)
	_icon_cache[k] = tex
	return tex


static func is_color_medallion(icon_name: String) -> bool:
	var k := icon_name.strip_edges()
	return k.begins_with("act_") or k.begins_with("nav_") or k.begins_with("item_") or UiAaaAssets.has_medallion(k)


static func safe_insets(ctrl: Control = null, min_bottom_px: float = float(SAFE_BOTTOM_MIN), min_side_px: float = float(GRID_MD)) -> Dictionary:
	return UiAaaAssets.safe_insets(ctrl, min_bottom_px, min_side_px)


static func attach_folio_frame(panel: Control, with_corners: bool = false, with_bloom: bool = false, content_override: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)) -> StyleBoxTexture:
	return UiAaaAssets.attach_folio_frame(panel, with_corners, with_bloom, content_override)


static func attach_press_juice(btn: BaseButton, press_scale: float = 0.962, hover_scale: float = 1.018, enable_haptic: bool = false, motion_enabled: bool = true) -> void:
	UiMotion.attach_press_juice(btn, press_scale, hover_scale, enable_haptic, motion_enabled)


static var _grad_cache: Dictionary = {}
const GOTHIC_PLATE_SHADER := preload("res://art/ui_gothic_plate.gdshader")
const LIQUID_GAUGE_SHADER := preload("res://art/ui_liquid_gauge.gdshader")


static func gradient_lacquer_box(top_col: Color, bot_col: Color, border_col: Color, left_accent: Color, ix: int = 16, iy: int = 10) -> StyleBox:
	var key := "%s|%s|%s|%s" % [top_col.to_html(true), bot_col.to_html(true), border_col.to_html(true), left_accent.to_html(true)]
	var sb_key := "lacq|%s|%d|%d" % [key, ix, iy]
	if _grad_sb_cache.has(sb_key):
		return _grad_sb_cache[sb_key] as StyleBoxTexture
	var tex: Texture2D = _grad_cache.get(key)
	if tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			var t := float(y) / 63.0
			var row_col := top_col.lerp(bot_col, t)
			# Subtle top-edge inner sheen like polished obsidian / oxblood lacquer
			if y == 1:
				row_col = row_col.lerp(Color(1.0, 0.94, 0.84, row_col.a), 0.14)
			for x in 64:
				var c := row_col
				if x < 3:
					c = left_accent
				elif y == 0 or y == 63 or x == 63:
					c = border_col
				img.set_pixel(x, y, c)
		tex = ImageTexture.create_from_image(img)
		_grad_cache[key] = tex
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 4.0
	sb.texture_margin_right = 2.0
	sb.texture_margin_top = 2.0
	sb.texture_margin_bottom = 2.0
	sb.content_margin_left = ix
	sb.content_margin_right = ix
	sb.content_margin_top = iy
	sb.content_margin_bottom = iy
	if _grad_sb_cache.size() >= _FLAT_BOX_CACHE_LIMIT:
		_grad_sb_cache.clear()
	_grad_sb_cache[sb_key] = sb
	return sb


static func make_ornament_divider(accent: Color = Color.WHITE, _label_glyph: String = "") -> Control:
	# Forged antique-brass hairline with centered gothic compass lozenge (graceful 1px fallback).
	var tint := accent if accent.a > 0.2 else Color.WHITE
	if accent == HAIRLINE or accent == BRASS_DIM:
		tint = Color(1.0, 1.0, 1.0, 0.85)
	return UiAaaAssets.make_divider(24.0, tint)


# ===== BESPOKE DARK-GOTHIC TACTILE PLATE PRIMITIVES (art/ui_aaa/ + UiAaaAssets) =====

static func attach_gothic_plate(ctrl: Control, preset: String = "secondary", chamfer: float = 4.0, left_accent: Color = Color.TRANSPARENT, left_w: float = 0.0, sheen: bool = false) -> ShaderMaterial:
	# Authentic 9-slice dark-obsidian leather, antique brass & crimson lacquer plates (zero flat Notion boxes, zero glare stripes).
	if not is_instance_valid(ctrl):
		return null
	var old_plate := ctrl.get_node_or_null("_GothicPlate")
	if old_plate != null:
		ctrl.remove_child(old_plate)
		old_plate.queue_free()

	var plate_key := "title_sub_plaque"
	var tint := Color.WHITE
	match preset:
		"primary", "attack":
			plate_key = "combat_attack_plate"
		"ribbon":
			plate_key = "title_cta_ribbon"
		"steel":
			plate_key = "combat_deck_steel"
		"choice":
			plate_key = "choice_tarot_plate"
		"boss", "danger":
			plate_key = "choice_danger_plate"
		"modal", "folio":
			plate_key = "modal_folio_frame"
		"folder":
			plate_key = "case_folder_cover"
		"socket":
			plate_key = "slot_socket_frame"
		"tab":
			plate_key = "tab_ribbon_active"
		"gold":
			plate_key = "title_sub_plaque"
			tint = Color(1.16, 1.04, 0.84, 1.0)
		_:
			plate_key = "title_sub_plaque"

	if UiAaaAssets.has_plate(plate_key):
		if ctrl is PanelContainer or ctrl is Panel:
			var old_sb := ctrl.get_theme_stylebox("panel")
			var pad := Vector4(-1.0, -1.0, -1.0, -1.0)
			if old_sb is StyleBox and old_sb.content_margin_left >= 8.0:
				pad = Vector4(
					maxf(12.0, old_sb.content_margin_left),
					maxf(8.0, old_sb.content_margin_top),
					maxf(12.0, old_sb.content_margin_right),
					maxf(8.0, old_sb.content_margin_bottom)
				)
			var psb := UiAaaAssets.shared_plate_stylebox(plate_key, tint, pad)
			ctrl.add_theme_stylebox_override("panel", psb)
			if sheen:
				return UiAaaAssets.apply_foil(ctrl, {"plate_key": plate_key, "idle_breath": 0.14, "foil_strength": 0.42})
			return null
		elif ctrl is Button:
			var b := ctrl as Button
			var states := UiAaaAssets.shared_plate_button_states(plate_key, Vector4(-1.0, -1.0, -1.0, -1.0), tint)
			b.add_theme_stylebox_override("normal", states["normal"])
			b.add_theme_stylebox_override("hover", states["hover"])
			b.add_theme_stylebox_override("pressed", states["pressed"])
			b.add_theme_stylebox_override("disabled", states["disabled"])
			b.add_theme_stylebox_override("focus", shared_flat_box(Color.TRANSPARENT, Color("#e2c68c77"), 1, 6, 16, 10))
			if sheen:
				return UiAaaAssets.apply_foil(b, {"plate_key": plate_key, "idle_breath": 0.16, "foil_strength": 0.44})
			return null

	# Graceful fallback when art/ui_aaa textures are absent.
	var fill_n := SURFACE_ELEVATED
	var fill_h := SURFACE_HIGHEST
	var fill_p := BUTTON_PRESSED_BG
	var border_col := HAIRLINE
	var hover_border := HAIRLINE_BRIGHT
	var radius := clampi(int(roundf(minf(chamfer, 6.0))), 2, 6)
	match preset:
		"primary", "ribbon", "attack":
			fill_n = Color("#9c1b2ef2")
			fill_h = Color("#b52338f8")
			fill_p = Color("#731220fa")
			border_col = BRASS_DIM
			hover_border = BRASS_BRIGHT
		"choice":
			fill_n = SURFACE_CONTAINER
			fill_h = SURFACE_ELEVATED
		"modal", "folio":
			fill_n = SURFACE_CONTAINER
			fill_h = SURFACE_CONTAINER
			fill_p = SURFACE_CONTAINER
		"boss", "danger":
			fill_n = Color("#1b0e14ee")
			fill_h = Color("#28131df4")
			border_col = Color("#c4283e70")
			hover_border = Color("#e0445899")
		"gold":
			fill_n = Color("#1e1810ee")
			fill_h = Color("#2a2216f4")
			border_col = Color("#c8a56666")
			hover_border = BRASS_BRIGHT
	var has_left := left_accent.a > 0.02 and left_w > 0.5
	var lw := maxi(2, mini(4, int(roundf(left_w)))) if has_left else 0
	if ctrl is PanelContainer:
		var psb2 := _shared_flat_box_ex(fill_n, left_accent if has_left else border_col, 1, radius, 16, 12, lw if has_left else -1, -1, -1, -1)
		ctrl.add_theme_stylebox_override("panel", psb2)
	elif ctrl is Button:
		var b2 := ctrl as Button
		var ns := _shared_flat_box_ex(fill_n, left_accent if has_left else border_col, 1, radius, 16, 10, lw if has_left else -1, -1, -1, -1)
		var hs := _shared_flat_box_ex(fill_h, left_accent.lightened(0.18) if has_left else hover_border, 1, radius, 16, 10, lw if has_left else -1, -1, -1, -1)
		var ps := _shared_flat_box_ex(fill_p, CRIMSON_BRIGHT, 1, radius, 16, 10, lw if has_left else -1, -1, -1, -1)
		var ds := shared_flat_box(Color("#121018a0"), Color("#ffffff0f"), 1, radius, 16, 10)
		b2.add_theme_stylebox_override("normal", ns)
		b2.add_theme_stylebox_override("hover", hs)
		b2.add_theme_stylebox_override("pressed", ps)
		b2.add_theme_stylebox_override("disabled", ds)
		b2.add_theme_stylebox_override("focus", shared_flat_box(Color.TRANSPARENT, BRASS_BRIGHT, 1, radius, 16, 10))
	return null


static func make_liquid_gauge(liquid_col: Color, glow_col: Color, bar_size: Vector2 = Vector2(100.0, 14.0), chamfer: float = 5.0) -> Dictionary:
	var rect := ColorRect.new()
	rect.custom_minimum_size = bar_size
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = LIQUID_GAUGE_SHADER
	mat.set_shader_parameter("gauge_size", bar_size)
	mat.set_shader_parameter("chamfer_px", chamfer)
	mat.set_shader_parameter("fill_ratio", 1.0)
	mat.set_shader_parameter("trail_ratio", 1.0)
	mat.set_shader_parameter("liquid_color", liquid_col)
	mat.set_shader_parameter("glow_color", glow_col)
	mat.set_shader_parameter("empty_color", Color(0.05, 0.045, 0.068, 0.92))
	mat.set_shader_parameter("frame_color", Color(0.68, 0.60, 0.48, 0.65))
	mat.set_shader_parameter("pulse_danger", 0.0)
	mat.set_shader_parameter("time_sec", 0.0)
	rect.material = mat
	var rect_id := rect.get_instance_id()
	rect.resized.connect(func() -> void:
		var r_obj := instance_from_id(rect_id)
		if r_obj is ColorRect:
			var r := r_obj as ColorRect
			if r.material is ShaderMaterial and r.size.x > 2.0:
				(r.material as ShaderMaterial).set_shader_parameter("gauge_size", r.size)
	)
	return {"rect": rect, "mat": mat}


static func item_emblem_texture(entry: Dictionary) -> Texture2D:
	var nm := str(entry.get("name", ""))
	var slot := str(entry.get("slot", ""))
	var sk := str(entry.get("skill", ""))
	var tag := str(entry.get("scene_tag", ""))
	var stem := "item_tool"
	if tag == "light" or nm.contains("灯") or nm.contains("手电") or nm.contains("照明") or nm.contains("火把"):
		stem = "item_lantern"
	elif nm.contains("霰弹") or nm.contains("猎枪"):
		stem = "item_shotgun"
	elif nm.contains("步枪") or nm.contains("卡宾") or nm.contains("狙"):
		stem = "item_rifle"
	elif sk == "firearms" or nm.contains("枪") or nm.contains("左轮"):
		stem = "item_revolver"
	elif nm.contains("雷") or nm.contains("炸") or nm.contains("爆") or tag == "explosives" or tag == "flare" or nm.contains("信号"):
		stem = "item_explosive"
	elif nm.contains("刀") or nm.contains("剑") or nm.contains("匕") or nm.contains("斧") or nm.contains("刺"):
		stem = "item_blade"
	elif slot == "weapon":
		stem = "item_blunt"
	elif slot == "armor" or int(entry.get("guard", 0)) > 0:
		stem = "item_armor"
	elif slot == "medical" or int(entry.get("heal", 0)) > 0 or nm.contains("急救") or nm.contains("药"):
		stem = "item_medical"
	elif tag in ["radio", "emf", "thermal"] or nm.contains("电台") or nm.contains("无线") or nm.contains("探测"):
		stem = "item_radio"
	elif tag == "occult_ward" or nm.contains("护符") or nm.contains("旧印") or nm.contains("书") or nm.contains("卷"):
		stem = "item_occult"
	var path := "res://art/ui_items/%s.png" % stem
	if _item_tex_cache.has(path):
		return _item_tex_cache[path] as Texture2D
	var tex := UiAaaAssets.load_mipmapped_texture(path)
	_item_tex_cache[path] = tex
	return tex


# ===== STRICT 4-FACTORY ANDROID 2x DP MOBILE BUTTON SYSTEM (M3 48dp + art/ui_aaa plates + UiMotion) =====
# Base viewport 720x1280 = 360x640dp (2.0x xhdpi -> 1dp = 2px):
# Primary 92px (46dp), Secondary 80px (40dp), Choice >=88px (44dp), Icon/HUD 64px (32dp) with tactile bezel.
static func make_primary_btn(text: String, icon_name: String = "", use_ribbon: bool = false) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.y = float(TOUCH_PRIMARY_H)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.add_theme_font_size_override("font_size", 26)
	btn.add_theme_color_override("font_color", PARCHMENT)
	btn.add_theme_color_override("font_hover_color", Color("#fff6e4"))
	btn.add_theme_color_override("font_pressed_color", PARCHMENT)
	btn.add_theme_color_override("font_disabled_color", Color("#766e66"))
	btn.add_theme_color_override("font_outline_color", Color("#0d0c12d8"))
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_constant_override("h_separation", 10)
	attach_gothic_plate(btn, "ribbon" if use_ribbon else "primary", 8.0, Color.TRANSPARENT, 0.0, true)
	if not icon_name.is_empty() and not text.contains("\n"):
		set_centered_icon_label(btn, icon_name, text, 26, 36 if is_color_medallion(icon_name) else 28, PARCHMENT)
	else:
		_apply_uniform_icon(btn, icon_name, 34 if is_color_medallion(icon_name) else 28)
	attach_press_juice(btn, 0.962, 1.018, true, true)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


static func make_secondary_btn(text: String, icon_name: String = "") -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.y = float(TOUCH_SECONDARY_H)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.add_theme_font_size_override("font_size", TYPE_TITLE)
	btn.add_theme_color_override("font_color", PARCHMENT)
	btn.add_theme_color_override("font_hover_color", BRASS_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", PARCHMENT)
	btn.add_theme_color_override("font_disabled_color", Color("#766e66"))
	btn.add_theme_color_override("font_outline_color", Color("#0d0c12c8"))
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_constant_override("h_separation", 10)
	attach_gothic_plate(btn, "secondary", 6.0, Color.TRANSPARENT, 0.0, false)
	if not icon_name.is_empty() and not text.contains("\n"):
		set_centered_icon_label(btn, icon_name, text, TYPE_TITLE, 34 if is_color_medallion(icon_name) else 26, PARCHMENT)
	else:
		_apply_uniform_icon(btn, icon_name, 32 if is_color_medallion(icon_name) else 26)
	attach_press_juice(btn, 0.968, 1.014, false, true)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


static func make_choice_btn(title: String, meta_text: String = "", accent_color: Color = Color.TRANSPARENT, is_danger: bool = false) -> Button:
	var btn := Button.new()
	btn.text = title if meta_text.is_empty() else ("%s\n%s" % [title, meta_text])
	btn.custom_minimum_size.y = float(TOUCH_CHOICE_H)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", TYPE_TITLE)
	btn.add_theme_color_override("font_color", PARCHMENT)
	btn.add_theme_color_override("font_hover_color", Color("#fff6e4"))
	btn.add_theme_color_override("font_pressed_color", PARCHMENT)
	btn.add_theme_color_override("font_disabled_color", Color("#766e66"))
	btn.add_theme_color_override("font_outline_color", Color("#0d0c12c0"))
	btn.add_theme_constant_override("outline_size", 1)
	var danger := is_danger or (accent_color.a > 0.05 and accent_color.r > 0.55 and accent_color.r > accent_color.g * 1.45)
	var preset := "danger" if danger else "choice"
	attach_gothic_plate(btn, preset, 6.0, accent_color, 3.0 if accent_color.a > 0.05 else 0.0, false)
	attach_press_juice(btn, 0.972, 1.012, false, true)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


static func make_icon_btn(icon_name: String, label: String = "", accent: bool = false) -> Button:
	var btn := Button.new()
	var has_lbl := not label.is_empty()
	btn.text = label
	btn.custom_minimum_size = Vector2(0.0 if has_lbl else float(TOUCH_TARGET_MIN), float(TOUCH_TARGET_MIN))
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if has_lbl else HORIZONTAL_ALIGNMENT_CENTER
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_constant_override("h_separation", 8)
	btn.add_theme_color_override("font_color", PARCHMENT)
	btn.add_theme_color_override("font_hover_color", BRASS_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color("#766e66"))
	if not has_lbl:
		var trans := shared_flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 0, 0)
		btn.add_theme_stylebox_override("normal", trans)
		btn.add_theme_stylebox_override("hover", trans)
		btn.add_theme_stylebox_override("pressed", trans)
		btn.add_theme_stylebox_override("disabled", trans)
		btn.add_theme_stylebox_override("focus", shared_flat_box(Color.TRANSPARENT, Color("#e2c68c77"), 1, 32, 0, 0))
		var bezel_tex := UiAaaAssets.ornament("title_icon_bezel")
		if bezel_tex != null:
			var bezel := TextureRect.new()
			bezel.name = "_IconBezel"
			bezel.texture = bezel_tex
			bezel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			bezel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bezel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bezel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bezel.show_behind_parent = true
			if accent:
				bezel.modulate = Color(1.18, 0.92, 0.88, 1.0)
			btn.add_child(bezel)
			_apply_uniform_icon(btn, icon_name, 38 if is_color_medallion(icon_name) else 28)
		else:
			_apply_uniform_icon(btn, icon_name, 28)
			attach_gothic_plate(btn, "primary" if accent else "steel", 8.0, Color.TRANSPARENT, 0.0, accent)
	else:
		btn.custom_minimum_size = Vector2(maxf(138.0, 96.0 + float(label.length()) * 20.0), float(TOUCH_TARGET_MIN))
		attach_gothic_plate(btn, "primary" if accent else "steel", 8.0, Color.TRANSPARENT, 0.0, accent)
		set_centered_icon_label(btn, icon_name, label, 20, 30 if is_color_medallion(icon_name) else 24, PARCHMENT)
	attach_press_juice(btn, 0.945, 1.035, false, true)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


static func _apply_uniform_icon(btn: Button, icon_name: String, px: int) -> void:
	if icon_name.is_empty():
		return
	var tex := icon_texture(icon_name)
	if tex != null:
		btn.icon = tex
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", px)


static func set_centered_icon_label(btn: Button, icon_name: String, label_text: String, font_sz: int = 24, icon_px: int = 28, text_col: Color = PARCHMENT) -> void:
	# Preserves btn.text for automated selectors/accessibility while tightly centering [icon  label] in Godot 4.
	btn.text = label_text
	btn.icon = null
	btn.add_theme_color_override("font_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_focus_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_disabled_color", Color.TRANSPARENT)
	btn.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	btn.add_theme_constant_override("outline_size", 0)
	for child: Node in btn.get_children():
		if child.name == "_CenteredIconLabel":
			btn.remove_child(child)
			child.queue_free()
	var center := CenterContainer.new()
	center.name = "_CenteredIconLabel"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)
	var tex := icon_texture(icon_name)
	if tex != null:
		var ic := TextureRect.new()
		ic.texture = tex
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(icon_px, icon_px)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.modulate = Color.WHITE if is_color_medallion(icon_name) else text_col
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_color_override("font_color", text_col)
	lbl.add_theme_color_override("font_outline_color", Color("#0d0c12cc"))
	lbl.add_theme_constant_override("outline_size", 1)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)


static func clear_caches() -> void:
	_grad_sb_cache.clear()
	_grad_cache.clear()
	_panel_box_cache.clear()
	_flat_box_cache.clear()
	_item_tex_cache.clear()
	_icon_cache.clear()
	_font_cache.clear()
	_v_spacer_tex = null
	_h_spacer_tex = null
	_CustomIllustration.clear_cache()
	UiAaaAssets.clear_caches()


static func make_glass_cta_box(tint_top: Color, tint_bot: Color, border_col: Color, ix: int = 16, iy: int = 10) -> StyleBoxTexture:
	# Translucent gothic-lacquer button with fine gold hairlines & subtle inner specular sheen.
	var key := "cta|%s|%s|%s" % [tint_top.to_html(true), tint_bot.to_html(true), border_col.to_html(true)]
	var sb_key := "%s|%d|%d" % [key, ix, iy]
	if _grad_sb_cache.has(sb_key):
		return _grad_sb_cache[sb_key] as StyleBoxTexture
	var tex: Texture2D = _grad_cache.get(key)
	if tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			var t := float(y) / 63.0
			var c := tint_top.lerp(tint_bot, t)
			if y == 1:
				c = c.lerp(Color(1.0, 0.92, 0.72, maxf(c.a, 0.35)), 0.24)
			elif y == 62:
				c = c.lerp(Color(0.85, 0.26, 0.32, maxf(c.a, 0.25)), 0.16)
			for x in 64:
				var px := c
				if y == 0 or y == 63 or x == 0 or x == 63:
					px = border_col
				img.set_pixel(x, y, px)
		tex = ImageTexture.create_from_image(img)
		_grad_cache[key] = tex
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 2.0
	sb.texture_margin_right = 2.0
	sb.texture_margin_top = 2.0
	sb.texture_margin_bottom = 2.0
	sb.content_margin_left = ix
	sb.content_margin_right = ix
	sb.content_margin_top = iy
	sb.content_margin_bottom = iy
	if _grad_sb_cache.size() >= _FLAT_BOX_CACHE_LIMIT:
		_grad_sb_cache.clear()
	_grad_sb_cache[sb_key] = sb
	return sb


static func style_button(button: Button, variant: String = "normal", inset_x: int = 16, inset_y: int = 10) -> void:
	# Unified tactile obsidian-leather / brass / crimson-lacquer button system (zero flat Notion boxes).
	var normal_box: StyleBox
	var hover_box: StyleBox
	var pressed_box: StyleBox
	var disabled_box: StyleBox
	if variant == "ghost":
		normal_box = shared_flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, inset_x, inset_y)
		hover_box = shared_flat_box(Color("#c8a5661a"), Color.TRANSPARENT, 0, 6, inset_x, inset_y)
		pressed_box = shared_flat_box(Color("#9c1b2e44"), Color.TRANSPARENT, 0, 6, inset_x, inset_y)
		disabled_box = shared_flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, inset_x, inset_y)
	elif variant == "tab_active":
		if UiAaaAssets.has_plate("tab_ribbon_active"):
			var pad := Vector4(float(inset_x), maxf(8.0, float(inset_y)), float(inset_x), maxf(12.0, float(inset_y)))
			var states := UiAaaAssets.shared_plate_button_states("tab_ribbon_active", pad)
			normal_box = states["normal"]
			hover_box = states["hover"]
			pressed_box = states["pressed"]
			disabled_box = states["disabled"]
		else:
			var ta := _shared_flat_box_ex(Color("#9c1b2e44"), CRIMSON_BRIGHT, 0, 0, inset_x, inset_y, -1, -1, -1, 2)
			normal_box = ta
			hover_box = ta
			pressed_box = ta
			disabled_box = ta
	elif variant == "tab_idle":
		var ti := _shared_flat_box_ex(Color(0.082, 0.075, 0.114, 0.45), BRASS_DIM, 0, 0, inset_x, inset_y, -1, -1, -1, 1)
		normal_box = ti
		var tih := _shared_flat_box_ex(Color("#c8a56618"), BRASS, 0, 0, inset_x, inset_y, -1, -1, -1, 1)
		hover_box = tih
		pressed_box = tih
		disabled_box = ti
	elif variant == "transparent":
		normal_box = shared_flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, inset_x, inset_y)
		hover_box = shared_flat_box(Color("#c8a56614"), Color.TRANSPARENT, 0, 0, inset_x, inset_y)
		pressed_box = shared_flat_box(Color("#9c1b2e33"), Color.TRANSPARENT, 0, 0, inset_x, inset_y)
		disabled_box = shared_flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, inset_x, inset_y)
	else:
		var preset := "secondary"
		var use_sheen := false
		if variant == "primary":
			preset = "primary"
			use_sheen = true
		elif variant == "ribbon":
			preset = "ribbon"
			use_sheen = true
		elif variant == "steel":
			preset = "steel"
		elif variant == "danger":
			preset = "danger"
		attach_gothic_plate(button, preset, 6.0, Color.TRANSPARENT, 0.0, use_sheen)
		attach_press_juice(button, 0.968, 1.015, false, true)
		button.add_theme_color_override("font_color", PARCHMENT)
		button.add_theme_color_override("font_hover_color", Color("#fff6e4"))
		button.add_theme_color_override("font_focus_color", Color("#fff6e4"))
		button.add_theme_color_override("font_pressed_color", PARCHMENT)
		button.add_theme_color_override("font_disabled_color", Color("#766e66"))
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		return
	button.add_theme_stylebox_override("normal", normal_box)
	button.add_theme_stylebox_override("hover", hover_box)
	button.add_theme_stylebox_override("pressed", pressed_box)
	button.add_theme_stylebox_override("disabled", disabled_box)
	button.add_theme_stylebox_override("focus", shared_flat_box(Color.TRANSPARENT, BRASS_BRIGHT, 1, 6, inset_x, inset_y))
	button.add_theme_color_override("font_color", PARCHMENT if variant != "tab_idle" else MUTED)
	button.add_theme_color_override("font_hover_color", Color("#fff6e4"))
	button.add_theme_color_override("font_focus_color", Color("#fff6e4"))
	button.add_theme_color_override("font_pressed_color", PARCHMENT)
	button.add_theme_color_override("font_disabled_color", Color("#766e66"))
	attach_press_juice(button, 0.975, 1.01, false, true)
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
