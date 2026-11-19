extends Button

const SaveManager = preload("res://scripts/saveManager.gd")

@export var target_scene_path: String

func _ready() -> void:
	pressed.connect(_on_pressed)
	
	# Extract the level number from the node's name (e.g., "Level3" becomes 3)
	# This assumes your buttons are named exactly Level1, Level2, etc.
	if name.begins_with("Level"):
		var level_num = name.replace("Level", "").to_int()
		
		# Check if this level is unlocked
		if level_num > SaveManager.get_max_unlocked_level():
			disabled = true
			modulate = Color(0.3, 0.3, 0.3) # Dark grey to show it's locked
		else:
			disabled = false
			modulate = Color.WHITE

func _on_pressed() -> void:
	$"../../../../../Click".play()
	await get_tree().create_timer(0.1).timeout
	if target_scene_path != "":
		get_tree().change_scene_to_file(target_scene_path)
