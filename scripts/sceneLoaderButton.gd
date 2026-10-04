extends Button

@export var target_scene_path: String

func _ready() -> void:
	pressed.connect(_on_pressed)

func _on_pressed() -> void:
	if target_scene_path != "":
		get_tree().change_scene_to_file(target_scene_path)
