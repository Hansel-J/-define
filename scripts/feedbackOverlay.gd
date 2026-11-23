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
	if current_level == 3:
		_show_milestone("CHAPTER 1 COMPLETE: CONDITIONALS", 
		"[center]You have successfully mastered [b]If-Statements[/b]!\n\nYou now understand how to make your turret make decisions based on the map.\n\n[i]Next up: You will learn how to optimize repetitive actions using Loops.[/i][/center]", next_level_path)
	elif current_level == 6:
		_show_milestone("CHAPTER 2 COMPLETE: LOOPS", 
		"[center]You have successfully mastered [b]Loops[/b]!\n\nYou now understand how to repeat actions efficiently to save lines of code.\n\n[i]Next up: You will learn how to abstract complex logic using Functions.[/i][/center]", next_level_path)
	elif current_level == 9:
		_show_milestone("CHAPTER 3 COMPLETE: FUNCTIONS", "[center]You have successfully mastered [b]Functions[/b]!\n\nYou now understand how to create reusable modules of code.\n\n[i]Next up: The Final Test. You must combine everything you have learned.[/i][/center]", next_level_path)
	elif current_level == 10:
		_show_milestone("FINAL CHAPTER COMPLETE: ALGORITHMIC THINKING", 
		"[center]You have finished the final test!\n\nYou have mastered [b]Conditionals, Loops, and Functions[/b]. You are now an official Operator!\n\nThank you for playing #define.[/center]", 
		"res://scenes/level_select.tscn")
