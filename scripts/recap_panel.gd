extends RefCounted
## Story chapter recap modal with authored prose, recent milestones, and resume button.

const BADGE_BG := Color("#16131beb")
const PROSE_BG := Color("#121017eb")


static func show(ui: Object, on_continue: Callable = Callable()) -> void:
	var session: Object = ui._session
	var info: Dictionary = {}
	var raw_recap: Variant = session.recap()
	if raw_recap is Dictionary:
		info = raw_recap

	var story: Dictionary = session.story if session.get("story") is Dictionary else {}
	var scene: Dictionary = session.current() if session.has_method("current") else {}
	var story_title := str(story.get("title", "当前调查"))
	var place := str(scene.get("place", ""))
	var subtitle := "%s · %s" % [story_title, place] if not place.is_empty() else story_title
	var body: VBoxContainer = ui._open_modal("前情提要", subtitle)

	var chapter := str(info.get("chapter", scene.get("chapter", ""))).strip_edges()
	if chapter.is_empty():
		chapter = str(scene.get("title", "调查途中"))

	var badge := PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.add_theme_stylebox_override("panel", ui._box(BADGE_BG, ui.ACCENT, 1, 6, 12, 8))
	body.add_child(badge)

	var badge_row: HBoxContainer = ui._row(10)
	badge_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.add_child(badge_row)
	var chapter_label: Label = ui._wrap("当前章节 · " + chapter, ui.ACCENT, 24)
	chapter_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge_row.add_child(chapter_label)

	if session.has_method("clock_enabled") and bool(session.clock_enabled()):
		badge_row.add_child(ui._label(str(session.clock_text()), 22, ui.INK))

	var authored := str(info.get("authored", "")).strip_edges()
	var prose_card := PanelContainer.new()
	prose_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prose_card.add_theme_stylebox_override("panel", ui._box(PROSE_BG, ui.EDGE, 1, 6, 16, 12))
	body.add_child(prose_card)
	var prose_text := authored if not authored.is_empty() else "调查刚刚展开，暂时还没有整理的章节提要。"
	var prose_label: Label = ui._wrap(prose_text, ui.INK if not authored.is_empty() else ui.MUTED, 24)
	prose_card.add_child(prose_label)

	body.add_child(ui._line())
	body.add_child(ui._label("近期关键进展", 24, ui.ACCENT, true))
	var recent: Array = info.get("recent", []) if info.get("recent") is Array else []
	if recent.is_empty():
		body.add_child(ui._wrap("尚无已记录的行动节点。", ui.MUTED, 24))
	else:
		for milestone: Variant in recent:
			body.add_child(ui._wrap("▸  " + str(milestone), ui.INK, 24))

	body.add_child(ui._line())
	var continue_btn: Button = ui._button("继续调查", func():
		ui._close_modal()
		if on_continue.is_valid():
			on_continue.call()
	, "primary")
	continue_btn.custom_minimum_size.y = 88.0 if ui._portrait == true else 50.0
	continue_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	continue_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(continue_btn)
