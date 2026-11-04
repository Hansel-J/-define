extends Control

func show_result(won: bool, reason: String = "") -> void:
	visible = true
	if won:
		$VBoxContainer/Label.text = "Mission Success"
	else:
		$VBoxContainer/Label.text = "Mission Failed"
		if reason != "":
			$VBoxContainer/Label.text += "\n\n" + reason
			
		# Add the instance description if it exists
		var builder = get_tree().current_scene.find_child("Level6Builder", true, false)
		if builder and builder.has_method("describe_instance"):
			$VBoxContainer/Label.text += "\n\n" + builder.describe_instance()
			
	$VBoxContainer/HBoxContainer/nextlvlButton.visible = won

func _on_retry_button_pressed() -> void:
	get_tree().reload_current_scene() 


func _on_menu_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")


func _on_nextlvl_button_pressed() -> void:
	pass # Replace with function body.
