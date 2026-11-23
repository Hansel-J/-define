extends Button

const SaveManager = preload("res://scripts/saveManager.gd")

@export var target_scene_path: String

func _ready() -> void:
	pressed.connect(_on_pressed)
	
	if name.begins_with("Level"):
		var level_num = name.replace("Level", "").to_int()
		
		# Color coding based on the 3-3-3-1 Chapter Structure
		if level_num >= 1 and level_num <= 3:
			modulate = Color(0.8, 1.0, 0.8) # Chapter 1: Soft Green
		elif level_num >= 4 and level_num <= 6:
			modulate = Color(0.8, 0.9, 1.0) # Chapter 2: Soft Blue
		elif level_num >= 7 and level_num <= 9:
			modulate = Color(0.9, 0.8, 1.0) # Chapter 3: Soft Purple
		elif level_num == 10:
			modulate = Color(1.0, 0.9, 0.5) # Chapter 4: Gold/Boss
			
		# Locking logic
				# Locking logic
		if level_num > SaveManager.get_max_unlocked_level():
			disabled = true
			
			# Dim the background slightly (0.8 instead of 0.3 so it's not pitch black)
			modulate = Color(0.8, 0.8, 0.8) 
			
			# Force the text to be White with 50% opacity (WCAG contrast fix)
			add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))
		else:
			# Ensure unlocked buttons have full color and normal text
			remove_theme_color_override("font_disabled_color")

func _on_pressed() -> void:
	var click_sound = get_tree().current_scene.find_child("ClickSound", true, false)
	if click_sound:
		click_sound.play()
		
	if target_scene_path != "":
		await get_tree().create_timer(0.15).timeout
		get_tree().change_scene_to_file(target_scene_path)
