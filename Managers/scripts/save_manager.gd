extends Node

const SAVE_PATH = "user://save.cfg"
const SAVE_VERSION: int = 1

var pending_data: Dictionary = {}


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game(data: Dictionary) -> Error:
	var config := ConfigFile.new()

	config.set_value("metadata", "version", SAVE_VERSION)
	config.set_value("game", "data", data)

	return config.save(SAVE_PATH)


func load_game() -> Dictionary:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return {}

	if config.get_value("metadata", "version", 0) != SAVE_VERSION:
		return {}

	return config.get_value("game", "data", {})
