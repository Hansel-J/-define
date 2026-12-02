extends Node

const SaveManager = preload("res://scripts/saveManager.gd")

func _ready() -> void:
	$UI/Button.pressed.connect(_on_back_pressed)
	_update_star("Star1", 1)
	_update_star("Star2", 2)
	_update_star("Star3", 3)
	_update_star("Star4", 4)

func _update_star(star_name: String, chapter_num: int) -> void:
	var star = find_child(star_name, true, false)
	if star:
		# Show the star only if the chapter is completed
		star.visible = SaveManager.is_chapter_completed(chapter_num)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.ctrl_pressed and event.shift_pressed:
		# CTRL + SHIFT + U = Unlock All Levels
		if event.keycode == KEY_U:
			SaveManager.unlock_level(10)
			print("DEV CHEAT: All levels unlocked.")
			get_tree().reload_current_scene()
			
		# CTRL + SHIFT + R = Reset Save Data
		elif event.keycode == KEY_R:
			var dir = DirAccess.open("user://")
			if dir:
				dir.remove("progress.cfg")
			print("DEV CHEAT: Save data wiped.")
			get_tree().reload_current_scene()
		
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	$Click.play() # Play the sound directly
	await get_tree().create_timer(0.15).timeout
	get_tree().change_scene_to_file("res://scenes/game.tscn")
