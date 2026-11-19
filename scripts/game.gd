extends Node

func _ready() -> void:
	# Connect the buttons to the click sound and their actions
	$UI/MarginContainer/HBoxContainer/playButton.pressed.connect(_on_play_pressed)
	$UI/MarginContainer/HBoxContainer/statButton2.pressed.connect(_on_stats_pressed)
	$UI/MarginContainer/HBoxContainer/Credits.pressed.connect(_on_credits_pressed)

func _on_play_pressed() -> void:
	$Click.play()
	# Wait for the audio to process without relying on get_tree()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_stats_pressed() -> void:
	$Click.play()
	# Add your stats logic here (e.g., opening a popup)
	
func _on_credits_pressed() -> void:
	$Click.play()
	# Add your credits logic here
