class_name UiThemeBuilder
extends RefCounted
## Portrait gothic-horror palette, 9-patch texture boxes with StyleBoxFlat fallbacks, and shared UI helpers.

const INK_BLACK := Color("#0b0a0c")
const PANEL_BG := Color("#121015e8")
const DIALOG_BG := Color("#0b0a0cf2")
const NAMEPLATE_BG := Color("#1a0c10f5")
const HUD_BG := Color("#0b0a0cf5")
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
	"charm": "魅惑",
	"stealth": "潜行",
	"dodge": "闪避",
	"climb": "攀爬",
	"jump": "跳跃",
	"swim": "游泳",
	"brawl": "徒手格斗",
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


static func build(display_font: Font, body_font: Font) -> Theme:
	var serif := display_font if display_font != null else load_font("res://art/display.otf")
	var sans := body_font if body_font != null else load_font("res://art/interface.otf")

	var theme := Theme.new()
	if sans != null:
		theme.default_font = sans
	theme.default_font_size = 18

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

	theme.set_stylebox("panel", "TooltipPanel", flat_box(INK_BLACK, BRASS, 1, 4, 10, 6))
	theme.set_color("font_color", "TooltipLabel", PARCHMENT)
	theme.set_font_size("font_size", "TooltipLabel", 14)

	theme.set_stylebox("panel", "FileDialog", flat_box(INK_BLACK, BRASS, 1, 4, 12, 12))

	for input_type: String in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", input_type, flat_box(INK_BLACK, BRASS_DIM, 1, 4, 10, 8))
		theme.set_stylebox("focus", input_type, flat_box(INK_BLACK, BRASS_BRIGHT, 1, 4, 10, 8))
		theme.set_stylebox("read_only", input_type, flat_box(Color("#121014"), BRASS_DIM, 1, 4, 10, 8))
		theme.set_color("font_color", input_type, PARCHMENT)
		theme.set_color("font_placeholder_color", input_type, MUTED)

	theme.set_stylebox("normal", "CheckButton", flat_box(BUTTON_BG, BRASS_DIM, 1, 4, 12, 8))
	theme.set_stylebox("hover", "CheckButton", flat_box(BUTTON_HOVER_BG, BRASS, 1, 4, 12, 8))
	theme.set_stylebox("pressed", "CheckButton", flat_box(BUTTON_PRESSED_BG, BRASS_BRIGHT, 1, 4, 12, 8))
	theme.set_stylebox("hover_pressed", "CheckButton", flat_box(BUTTON_PRESSED_BG, BRASS_BRIGHT, 1, 4, 12, 8))
	theme.set_stylebox("focus", "CheckButton", flat_box(Color.TRANSPARENT, BRASS_BRIGHT, 2, 4, 12, 8))
	theme.set_color("font_color", "CheckButton", PARCHMENT)
	theme.set_color("font_pressed_color", "CheckButton", BRASS_BRIGHT)
	theme.set_color("font_hover_color", "CheckButton", BRASS_BRIGHT)

	theme.set_stylebox("panel", "PopupMenu", flat_box(PANEL_BG, BRASS, 1, 4, 8, 8))
	theme.set_stylebox("hover", "PopupMenu", flat_box(BUTTON_HOVER_BG, BRASS_BRIGHT, 1, 3, 8, 6))
	theme.set_color("font_color", "PopupMenu", PARCHMENT)
	theme.set_color("font_hover_color", "PopupMenu", BRASS_BRIGHT)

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
		"dialog":
			var dlg := flat_box(DIALOG_BG, BRASS, 2, 4, 18, 14)
			dlg.border_width_top = 2
			dlg.border_width_bottom = 3
			return dlg
		"nameplate":
			var plate := flat_box(NAMEPLATE_BG, BRASS, 1, 3, 14, 5)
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


static func motion_enabled(ui: Object) -> bool:
	if ui == null:
		return true
	var cfg: Variant = ui.get("_config")
	if cfg is ConfigFile:
		return bool((cfg as ConfigFile).get_value("accessibility", "motion", true))
	return true


static func play_ui_sfx(ui: Object, sfx_id: String = "ui_click") -> void:
	if ui == null:
		return
	var audio: Variant = ui.get("_audio")
	if audio is Object and (audio as Object).has_method("ui"):
		(audio as Object).call("ui", sfx_id)
	elif ui.has_method("_play_sound"):
		ui.call("_play_sound", "choose")
