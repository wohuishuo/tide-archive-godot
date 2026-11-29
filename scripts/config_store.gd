extends RefCounted


static func read(config: ConfigFile, path: String) -> Error:
	var result := config.load(path)
	if result != OK:
		config.clear()
		var backup := path + ".bak"
		if FileAccess.file_exists(backup):
			result = config.load(backup)
			if result != OK:
				config.clear()
	return result


static func write(config: ConfigFile, path: String) -> Error:
	var pending := ProjectSettings.globalize_path(path + ".tmp")
	var target := ProjectSettings.globalize_path(path)
	var status := config.save(pending)
	if status != OK:
		return status
	var previous := ConfigFile.new()
	if FileAccess.file_exists(path) and previous.load(path) == OK:
		status = DirAccess.rename_absolute(target, target + ".bak")
	if status == OK:
		status = DirAccess.rename_absolute(pending, target)
	if status != OK and FileAccess.file_exists(pending):
		DirAccess.remove_absolute(pending)
	return status
