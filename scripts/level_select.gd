extends Node

const SaveManager = preload("res://scripts/saveManager.gd")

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
