extends Node

func _ready() -> void:
# Connect the buttons to the click sound and their actions
	$UI/MarginContainer/HBoxContainer/statButton2.pressed.connect(_on_stats_pressed)
	$UI/MarginContainer/HBoxContainer/Credits.pressed.connect(_on_credits_pressed)
	$UI/MarginContainer/HBoxContainer/Tutorialbutton.pressed.connect(_on_tutorial_pressed)
	$UI/MarginContainer/HBoxContainer/statButton2.pressed.connect(_on_settings_pressed)
	$SettingsDialog.confirmed.connect(_on_settings_confirmed)
	$SettingsDialog/VBoxContainer/VolumeSlider.value_changed.connect(_on_volume_changed)
	$SettingsDialog/VBoxContainer/VolumeSlider.value = SaveManager.load_volume()
	_apply_volume(SaveManager.load_volume())
	
	var lang = SaveManager.load_language()
	TranslationServer.set_locale(lang)
	if lang == "id":
		$SettingsDialog/VBoxContainer/LanguageDropdown.select(1)
	else:
		$SettingsDialog/VBoxContainer/LanguageDropdown.select(0)

func _on_stats_pressed() -> void:
	$Click.play()
# Add your stats logic here (e.g., opening a popup)

func _on_credits_pressed() -> void:
	$Click.play()
	await get_tree().process_frame
	$CreditsDialog.popup_centered()

func _on_tutorial_pressed() -> void:
	$Click.play()
	await get_tree().process_frame
	$TutorialDialog.popup_centered()

func _on_settings_pressed() -> void:
	$Click.play()
	await get_tree().process_frame
	$SettingsDialog.popup_centered()

func _on_volume_changed(value: float) -> void:
	_apply_volume(value)

func _apply_volume(value: float) -> void:
	# Convert linear 0-1 to Decibels (Godot's audio scale)
	AudioServer.set_bus_volume_db(0, linear_to_db(value))
	if value == 0:
		AudioServer.set_bus_mute(0, true)
	else:
		AudioServer.set_bus_mute(0, false)

func _on_settings_confirmed() -> void:
	var vol = $SettingsDialog/VBoxContainer/VolumeSlider.value
	var lang = "en" if $SettingsDialog/VBoxContainer/LanguageDropdown.selected == 0 else "id"
	
	SaveManager.save_settings(vol, lang)
	TranslationServer.set_locale(lang)
