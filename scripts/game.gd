extends Node

func _ready() -> void:
# Connect the buttons to the click sound and their actions
	$UI/MarginContainer/HBoxContainer/statButton2.pressed.connect(_on_stats_pressed)
	$UI/MarginContainer/HBoxContainer/Credits.pressed.connect(_on_credits_pressed)


func _on_stats_pressed() -> void:
	$Click.play()
# Add your stats logic here (e.g., opening a popup)

func _on_credits_pressed() -> void:
	$Click.play()
# Add your credits logic here
