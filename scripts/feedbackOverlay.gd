extends Control

@onready var title_label = $VBoxContainer/Label
@onready var turns_value = $VBoxContainer/overlaystat/turnsStat/turnvalue
@onready var lines_value = $VBoxContainer/overlaystat/linesStat/linevalue
@onready var click1 = $click
@onready var click2 = $specialClick

func show_result(won: bool, reason: String = "", turns_used: int = 0, max_turns: int = 0, lines_used: int = 0, max_lines: int = 0) -> void:
	visible = true
	
	if won:
		title_label.text = "Mission Success"
		#title_label.modulate = Color.CYAN
	else:
		title_label.text = "Mission Failed"
		#title_label.modulate = Color.RED
		if reason != "":
			title_label.text += "\n\n" + reason
			
		# Add the instance description if it exists (for Level 6/7)
		var builder = get_tree().current_scene.find_child("Level6Builder", true, false)
		if builder and builder.has_method("describe_instance"):
			title_label.text += "\n\n" + builder.describe_instance()
			
	# Format the stats
	if max_turns > 0:
		turns_value.text = "%d / %d" % [turns_used, max_turns]
	else:
		turns_value.text = "%d" % turns_used
		
	if max_lines > 0:
		lines_value.text = "%d / %d" % [lines_used, max_lines]
	else:
		lines_value.text = "%d" % lines_used
		
	var next_btn = get_node_or_null("VBoxContainer/HBoxContainer/nextlvlButton")
	if next_btn:
		next_btn.visible = won

func _on_retry_button_pressed() -> void:
	get_tree().reload_current_scene() 

func _on_menu_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_nextlvl_button_pressed() -> void:
	pass
