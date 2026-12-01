extends Control

@onready var title_label = $VBoxContainer/Label
@onready var turns_value = $VBoxContainer/overlaystat/turnsStat/turnvalue
@onready var lines_value = $VBoxContainer/overlaystat/linesStat/linevalue
@onready var click1 = $click
@onready var click2 = $specialClick

func show_result(won: bool, reason: String = "", turns_used: int = 0, max_turns: int = 0, lines_used: int = 0, max_lines: int = 0) -> void:
	visible = true
	
	if won:
		title_label.text = "Misi Berhasil"
		
		# Check for Chapter Milestones IMMEDIATELY when the level is won
		var turn_manager = get_tree().current_scene.find_child("TurnManager", true, false)
		var current_level = turn_manager.level_number if turn_manager else 0
		
		if current_level == 3:
			_show_milestone_alert("BAB 1 SELESAI: PERCABANGAN", "[center]Anda telah menguasai [b]If-Statements[/b]!\n\nAnda sekarang memahami cara membuat turret mengambil keputusan berdasarkan peta.\n\n[i]Selanjutnya: Anda akan mempelajari cara mengoptimalkan aksi berulang menggunakan Loops.[/i][/center]")
		elif current_level == 6:
			_show_milestone_alert("BAB 2 SELESAI: PERULANGAN", "[center]Anda telah menguasai [b]Loops[/b]!\n\nAnda sekarang memahami cara mengulang aksi secara efisien untuk menghemat baris kode.\n\n[i]Selanjutnya: Anda akan mempelajari cara mengabstraksi logika kompleks menggunakan Functions.[/i][/center]")
		elif current_level == 9:
			_show_milestone_alert("BAB 3 SELESAI: ABSTRAKSI", "[center]Anda telah menguasai [b]Functions[/b]!\n\nAnda sekarang memahami cara membuat modul kode yang dapat digunakan kembali.\n\n[i]Selanjutnya: Ujian Akhir. Anda harus menggabungkan semua yang telah dipelajari.[/i][/center]")
		elif current_level == 10:
			_show_milestone_alert("UJIAN AKHIR SELESAI: BERPIKIR ALGORITMIK", "[center]Anda telah menyelesaikan ujian akhir!\n\nAnda telah menguasai [b]Percabangan, Perulangan, dan Fungsi[/b]. Anda sekarang adalah Operator resmi!\n\nTerima kasih telah bermain #define.[/center]")
			
		var next_btn = get_node_or_null("VBoxContainer/HBoxContainer/nextlvlButton")
		if next_btn:
			next_btn.text = "Selesai" if current_level == 10 else "Level Berikutnya"
			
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
		
	var next_btn = get_node_or_null("VBoxContainer/HBoxContainer/nextlvlButton")
	if next_btn:
		next_btn.visible = won

func _show_milestone_alert(title: String, text: String) -> void:
	var dialog = get_tree().current_scene.find_child("MilestoneDialog", true, false)
	if dialog:
		dialog.title = title
		dialog.get_node("MilestoneText").text = "\n\n[indent=150]" + text + "[/indent]"
		
		var ok_btn = dialog.get_ok_button()
		if ok_btn:
			ok_btn.custom_minimum_size = Vector2(150, 50)
			ok_btn.add_theme_font_size_override("font_size", 20)
			ok_btn.text = "OK"
			
		dialog.call_deferred("popup_centered_clamped", Vector2i(600, 350))

func _on_retry_button_pressed() -> void:
	get_tree().reload_current_scene() 

func _on_menu_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_nextlvl_button_pressed() -> void:
	var turn_manager = get_tree().current_scene.find_child("TurnManager", true, false)
	var current_level = turn_manager.level_number if turn_manager else 0
	
	if current_level == 10:
		get_tree().change_scene_to_file("res://scenes/level_select.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/levels/level_%d.tscn" % (current_level + 1))
