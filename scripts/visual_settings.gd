extends RefCounted

const THEMES := {
	"authored":["作者画面",[]],
	"fog":["雾港值夜",["ferry_cabin","ferry_pier","ferry_bell","ferry_morning"]],
	"silver":["暗房底片",["glass_darkroom","glass_shop","glass_courtyard","glass_print"]],
	"photo":["我的插画",[]]
}


static func art_key(story: Dictionary, scene: Dictionary) -> String:
	var art: String = scene.get("art","station")
	var mode: Variant = story.get("visual_theme","authored")
	if scene.has("inspection") or not mode is String or not THEMES.has(mode):
		return art
	if mode == "photo":
		return "photo_" + str(story.id).sha256_text()
	if mode == "authored":
		return art
	var index := ["archive","station","coast","lighthouse"].find(art)
	if not str(scene.get("ending","")).is_empty():
		index = 3
	if index < 0:
		index = absi(art.hash()) % 3
	return THEMES[mode][1][index]


static func show(ui, story: Dictionary, for_cast: bool, notice: String = "") -> void:
	var mode: Variant = story.get("visual_theme","authored")
	var body: VBoxContainer = ui._open_modal("卷内插画", str(story.title))
	for id: String in ["authored","fog","silver"]:
		var caption: String = THEMES[id][0]
		body.add_child(ui._button(caption, ui._save_visual.bind(story,id,for_cast), "primary" if mode == id else "secondary"))
	body.add_child(ui._button("选择自己的 JPG 或 PNG…", ui._open_illustration.bind(story,for_cast)))
	if mode == "photo":
		body.add_child(ui._wrap("已使用本机插画。重新选择会替换这份作品的图片。", ui.ACCENT, 16))
	if ui._has_illustration(story):
		if mode != "photo":
			body.add_child(ui._button("使用已保存的插画",ui._save_visual.bind(story,"photo",for_cast)))
		body.add_child(ui._button("移除这份作品的自选插画", confirm_remove.bind(ui,story,for_cast), "quiet"))
	body.add_child(ui._wrap("带观察点的场景会使用原来的勘验图，以便对准证物。", ui.MUTED, 16))
	if not notice.is_empty():
		body.add_child(ui._wrap(notice, ui.ACCENT, 16))
	if for_cast:
		body.add_child(ui._button("回到调查员列表",ui._show_investigators.bind(story)))
	else:
		body.add_child(ui._button("返回档案库",ui._show_library))


static func confirm_remove(ui, story: Dictionary, for_cast: bool) -> void:
	var panel: VBoxContainer = ui._open_modal("移除作品插画？", "设备相册里的原图仍可再次选择。")
	panel.add_child(ui._button("移除本作使用的副本",ui._remove_illustration.bind(story,for_cast)))
	panel.add_child(ui._button("保留并返回",show.bind(ui,story,for_cast), "primary"))
