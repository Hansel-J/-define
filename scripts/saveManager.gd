class_name SaveManager

static var save_path := "user://progress.cfg"

## Returns the highest level the player is allowed to play (default 1).
static func get_max_unlocked_level() -> int:
	var config = ConfigFile.new()
	if config.load(save_path) == OK:
		return config.get_value("progress", "max_level", 1)
	return 1

## Unlocks a specific level and saves it.
static func unlock_level(level: int) -> void:
	var config = ConfigFile.new()
	config.load(save_path) # Load existing if it exists
	
	var current_max = config.get_value("progress", "max_level", 1)
	if level > current_max:
		config.set_value("progress", "max_level", level)
		config.save(save_path)
		print("Progress saved. Max unlocked level: ", level)
