extends Node

func _ready() -> void:
	# 1. Hide all panels at the start
	$SettingsPanel.visible = false
	$CreditsPanel.visible = false
	$TutorialPanel.visible = false
	
	# 2. Connect Main Menu Buttons
	$UI/VBoxContainer/HBoxContainer/playButton.pressed.connect(_on_play_pressed)
	$UI/VBoxContainer/HBoxContainer/Settings.pressed.connect(_on_settings_pressed)
	$UI/VBoxContainer/HBoxContainer/Tutorialbutton.pressed.connect(_on_tutorial_pressed)
	$UI/VBoxContainer/HBoxContainer/Credits.pressed.connect(_on_credits_pressed)
	$UI/VBoxContainer/HBoxContainer/Exit.pressed.connect(_on_exit_pressed)
	
	# 3. Connect Close Buttons (Using clean separate functions)
	$SettingsPanel/PanelContainer/VBoxContainer/CloseButton.pressed.connect(_on_settings_closed)
	$CreditsPanel/PanelContainer/VBoxContainer/CloseButton.pressed.connect(_on_credits_closed)
	$TutorialPanel/PanelContainer/VBoxContainer/CloseButton.pressed.connect(_on_tutorial_closed)
	
	# 4. Connect Sliders
	$SettingsPanel/PanelContainer/VBoxContainer/MusicSlider.value_changed.connect(_on_music_volume_changed)
	$SettingsPanel/PanelContainer/VBoxContainer/SFXSlider.value_changed.connect(_on_sfx_volume_changed)
	
	# 5. Load Saved Settings
	var music_vol = SaveManager.load_music_volume()
	var sfx_vol = SaveManager.load_sfx_volume()
	
	$SettingsPanel/PanelContainer/VBoxContainer/MusicSlider.value = music_vol
	$SettingsPanel/PanelContainer/VBoxContainer/SFXSlider.value = sfx_vol
	_apply_music_volume(music_vol)
	_apply_sfx_volume(sfx_vol)
	print("DEBUG: _ready() finished successfully!")
# --- Main Menu Buttons ---

func _on_play_pressed() -> void:
	$Click.play()
	await get_tree().create_timer(0.15).timeout
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_settings_pressed() -> void:
	print("DEBUG: Settings button was clicked!")
	$Click.play()
	$SettingsPanel.visible = true
	print("DEBUG: SettingsPanel visible is now: ", $SettingsPanel.visible)
	print("DEBUG: SettingsPanel global position is: ", $SettingsPanel.global_position)
	print("DEBUG: SettingsPanel size is: ", $SettingsPanel.size)

func _on_tutorial_pressed() -> void:
	$Click.play()
	$TutorialPanel.visible = true

func _on_credits_pressed() -> void:
	$Click.play()
	$CreditsPanel.visible = true

func _on_exit_pressed() -> void:
	$Click.play()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

# --- Panel Close Buttons ---

func _on_settings_closed() -> void:
	$Click.play()
	$SettingsPanel.visible = false
	# Save the settings when they close the panel
	SaveManager.save_settings(
		$SettingsPanel/PanelContainer/VBoxContainer/MusicSlider.value, 
		$SettingsPanel/PanelContainer/VBoxContainer/SFXSlider.value
	)

func _on_credits_closed() -> void:
	$Click.play()
	$CreditsPanel.visible = false

func _on_tutorial_closed() -> void:
	$Click.play()
	$TutorialPanel.visible = false

# --- Audio Logic ---

func _on_music_volume_changed(value: float) -> void:
	_apply_music_volume(value)

func _on_sfx_volume_changed(value: float) -> void:
	_apply_sfx_volume(value)

func _apply_music_volume(value: float) -> void:
	var bus_idx = AudioServer.get_bus_index("Music")
	if value == 0.0:
		AudioServer.set_bus_mute(bus_idx, true)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(value))

func _apply_sfx_volume(value: float) -> void:
	var bus_idx = AudioServer.get_bus_index("SFX")
	if value == 0.0:
		AudioServer.set_bus_mute(bus_idx, true)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(value))
