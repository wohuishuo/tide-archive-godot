extends SceneTree

const Notes = preload("res://scripts/field_notes.gd")


func _initialize() -> void:
	var input := StoryImport.from_path("res://cases/quiet_ward.json")
	var s := StorySession.new()
	s.start(input.story,input.story.characters[0],7)
	var path := "user://test_field_notes_%d.cfg" % Time.get_ticks_usec()
	var failures := PackedStringArray()
	if not s.choose(1) or not s.choose(0) or s.clues.is_empty():
		failures.append("failed to reach bag evidence")
	else:
		var pins := PackedStringArray([s.clues[0], s.clues[0], "unseen"])
		if Notes.write(s,"翻查收条",pins,path) != OK:
			failures.append("write")
		var loaded := Notes.read(s,path)
		if loaded.pins.size() != 1 or loaded.text != "翻查收条" or not Notes.transcript(s,loaded).contains("★ " + s.clues[0]):
			failures.append("note and pins")
		var played := StorySession.new()
		if not played.restore(input.story,s.serialize()) or Notes.read(played,path) != loaded:
			failures.append("restore")
		played.start(input.story,input.story.characters[0],8)
		if not Notes.read(played,path).text.is_empty():
			failures.append("seed isolation")
		played.start(input.story,input.story.characters[1],7)
		if not Notes.read(played,path).text.is_empty():
			failures.append("investigator isolation")
		if Notes.write(s,"",PackedStringArray(),path) != OK or not Notes.read(s,path).pins.is_empty():
			failures.append("clear")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("Field notes errors: ",failures)
	quit(0 if failures.is_empty() else 1)
