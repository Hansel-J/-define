extends Control

@onready var title_label = $CenterContainer/ModalBackground/MarginContainer/VBoxContainer/Label
@onready var turns_value = $CenterContainer/ModalBackground/MarginContainer/VBoxContainer/overlaystat/turnsStat/turnvalue
@onready var lines_value = $CenterContainer/ModalBackground/MarginContainer/VBoxContainer/overlaystat/linesStat/linevalue
@onready var click1 = $click
@onready var click2 = $specialClick

func _ready():
	$MilestonePanel.visible = false

func show_result(won: bool, reason: String = "", turns_used: int = 0, max_turns: int = 0, lines_used: int = 0, max_lines: int = 0) -> void:
	visible = true
	
	# 1. Get the level number ONCE at the top so the whole function can use it
	var turn_manager = get_tree().current_scene.find_child("TurnManager", true, false)
	var current_level = turn_manager.level_number if turn_manager else 0
	
	if won:
		title_label.text = "Misi Berhasil"
		
		# Check for Chapter Milestones IMMEDIATELY when the level is won
		if current_level == 3:
			SaveManager.save_chapter_completed(1)
			_show_milestone_alert("BAB 1 SELESAI: PERCABANGAN", "[center]Anda telah menguasai [b]If-Statements[/b]!\n\nAnda sekarang memahami cara membuat turret mengambil keputusan berdasarkan peta.\n\n[i]Selanjutnya: Anda akan mempelajari cara mengoptimalkan aksi berulang menggunakan Loops.[/i][/center]")
		elif current_level == 6:
			SaveManager.save_chapter_completed(2)
			_show_milestone_alert("BAB 2 SELESAI: PERULANGAN", "[center]Anda telah menguasai [b]Loops[/b]!\n\nAnda sekarang memahami cara mengulang aksi secara efisien untuk menghemat baris kode.\n\n[i]Selanjutnya: Anda akan mempelajari cara mengabstraksi logika kompleks menggunakan Functions.[/i][/center]")
		elif current_level == 9:
			SaveManager.save_chapter_completed(3)
			_show_milestone_alert("BAB 3 SELESAI: ABSTRAKSI", "[center]Anda telah menguasai [b]Functions[/b]!\n\nAnda sekarang memahami cara membuat modul kode yang dapat digunakan kembali.\n\n[i]Selanjutnya: Ujian Akhir. Anda harus menggabungkan semua yang telah dipelajari.[/i][/center]")
		elif current_level == 10:
			SaveManager.save_chapter_completed(4)
			_show_milestone_alert("UJIAN AKHIR SELESAI: BERPIKIR ALGORITMIK", "[center]Anda telah menyelesaikan ujian akhir!\n\nAnda telah menguasai [b]Percabangan, Perulangan, dan Fungsi[/b]. Anda sekarang adalah Operator resmi!\n\nTerima kasih telah bermain #define.[/center]")
			
	else:
		title_label.text = "Misi Gagal"
		if reason != "":
			title_label.text += "\n\n" + reason
			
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
		
	# 2. Handle the Next Level Button ONCE at the bottom
	var next_btn = get_node_or_null("CenterContainer/ModalBackground/MarginContainer/VBoxContainer/HBoxContainer/nextlvlButton")
	if next_btn:
		if won:
			next_btn.text = "Selesai" if current_level == 10 else "Level Berikutnya"
			next_btn.visible = current_level < 10 
		else:
			next_btn.visible = false

func _show_milestone_alert(title: String, text: String) -> void:
	# Hide the normal feedback UI
	$CenterContainer/ModalBackground/MarginContainer/VBoxContainer.visible = false
	
	# Show the custom milestone panel
	$MilestonePanel.visible = true
	$MilestonePanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/TitleLabel.text = title
	
	$MilestonePanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/MilestoneText.text = text
	
	if not $MilestonePanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/CloseButton.pressed.is_connected(_on_milestone_closed):
		$MilestonePanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/CloseButton.pressed.connect(_on_milestone_closed)

func _on_milestone_closed() -> void:
	# Play sound
	var click = get_node_or_null("click")
	if click: click.play()
	
	# Hide the milestone panel and show the normal feedback UI again
	$MilestonePanel.visible = false
	$CenterContainer/ModalBackground/MarginContainer/VBoxContainer.visible = true

func _on_retry_button_pressed() -> void:
	get_tree().reload_current_scene() 

func _on_menu_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_nextlvl_button_pressed() -> void:
	print("DEBUG: Next Level button was clicked!")
	var turn_manager = get_tree().current_scene.find_child("TurnManager", true, false)
	var current_level = turn_manager.level_number if turn_manager else 0
	print("DEBUG: Current level is ", current_level)
	
	if current_level == 10:
		get_tree().change_scene_to_file("res://scenes/level_select.tscn")
	else:
		var next_path = "res://scenes/levels/level%d.tscn" % (current_level + 1)
		print("DEBUG: Attempting to load ", next_path)
		var err = get_tree().change_scene_to_file(next_path)
		if err != OK:
			print("DEBUG ERROR: Failed to load scene! Godot Error Code: ", err)
