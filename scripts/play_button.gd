extends Button

func _ready() -> void:
	pressed.connect(_on_play_pressed)

func _on_play_pressed() -> void:
	$"../../../../Click".play()
	await get_tree().create_timer(0.1).timeout
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")
