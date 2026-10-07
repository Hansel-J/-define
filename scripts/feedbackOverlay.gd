extends Control

func show_result(won: bool) -> void:
	visible = true
	if won:
		$VBoxContainer/Label.text = "Mission Success"
	else:
		$VBoxContainer/Label.text = "Mission Failed"
	$VBoxContainer/HBoxContainer/nextlvlButton.visible = won

func _on_retry_button_pressed() -> void:
	get_tree().reload_current_scene() 


func _on_menu_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")


func _on_nextlvl_button_pressed() -> void:
	pass # Replace with function body.
