extends Control

signal program_ready(program)

@onready var turn_manager = get_node('../TurnManager')
@onready var textEdit = $TextEdit

var next_letter_index := 0
var pending_turret_node: Node2D = null
var pending_default_name: String = ""

func _ready() -> void:
	program_ready.connect(turn_manager._on_program_ready)
	textEdit.text_changed.connect(_on_text_changed)
	$runButton.pressed.connect(_on_run_pressed)
	$HBoxContainer/moveTemplateButton.pressed.connect(_on_move_pressed)
	$HBoxContainer/shootTemplateButton.pressed.connect(_on_shoot_pressed)
	$HBoxContainer/turnTemplateButton.pressed.connect(_on_turn_pressed)
	$NamePromptDialog.confirmed.connect(_on_name_prompt_confirmed)

func _on_move_pressed() -> void:
	textEdit.insert_text_at_caret("subject.move(5)\n")

func _on_turn_pressed() -> void:
	textEdit.insert_text_at_caret("subject.turn(angle)\n")

func _on_shoot_pressed() -> void:
	textEdit.insert_text_at_caret("subject.shoot()\n")

func _on_run_pressed() -> void:
	turn_manager.get_node("Timer").stop()
	var used_lines = _count_active_lines()
	if max_instruction_lines > 0 and used_lines > max_instruction_lines:
		print("Too many instructions - max is ", max_instruction_lines)
		return

	var preamble = ""
	for turret_name in turn_manager.turret_lookup.keys():
		preamble += "\tvar %s = turret_lookup[\"%s\"]\n" % [turret_name, turret_name]

	var body = ""
	for line in textEdit.text.split("\n"):
		var transformed = _auto_await(line)
		body += "\t" + transformed + "\n"

	var source = "extends \"res://scripts/playerProgramBase.gd\"\n\nfunc run():\n" + preamble + body

	var script = GDScript.new()
	script.source_code = source
	var err = script.reload()
	
	if err != OK:
		print("Syntax error - check indentation, colons, and parentheses")
		return
	
	if _contains_if_statement(textEdit.text):
		turn_manager.player_used_if = true
		turn_manager.objectives_updated.emit()
		
	if _contains_loop(textEdit.text):
		turn_manager.player_used_loop = true
		turn_manager.objectives_updated.emit()
	
	if _contains_nested_loop(textEdit.text):
		turn_manager.player_used_nested_loop = true
		turn_manager.objectives_updated.emit()
	
	var program = script.new()
	program_ready.emit(program)

func _auto_await(line: String) -> String:
	var regex = RegEx.new()
	regex.compile("^(\\t*)([A-Za-z_][A-Za-z0-9_]*\\.(move|turn|shoot)\\(.*\\))\\s*$")
	var m = regex.search(line)
	if m:
		return m.get_string(1) + "await " + m.get_string(2)
	return line

func register_turret_name(turret_node: Node2D) -> void:
	var letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var default_name = letters[next_letter_index % letters.length()]
	next_letter_index += 1
	pending_turret_node = turret_node
	pending_default_name = default_name
	$NamePromptDialog/NameLineEdit.text = default_name
	$NamePromptDialog.popup_centered()
	
func _on_name_prompt_confirmed() -> void:
	var chosen_name = $NamePromptDialog/NameLineEdit.text.strip_edges()
	if chosen_name == "":
		chosen_name = pending_default_name
	turn_manager.turret_lookup[chosen_name] = pending_turret_node
	pending_turret_node.set_display_name(chosen_name)
	textEdit.insert_text_at_caret("#define turret as %s\n" % chosen_name)
	textEdit.register_variable_name(chosen_name)

func _count_active_lines() -> int:
	var count = 0
	for line in textEdit.text.split("\n"):
		var trimmed = line.strip_edges()
		if trimmed != "" and not trimmed.begins_with("#"):
			count += 1
	return count
	
func _on_text_changed() -> void:
	instruction_count_changed.emit(_count_active_lines(), max_instruction_lines)

func _contains_if_statement(source: String) -> bool:
	var lines = source.split("\n")
	var if_regex = RegEx.new()
	if_regex.compile("^(\\t*)if\\s.*:\\s*$")

	for i in lines.size():
		var m = if_regex.search(lines[i])
		if m:
			var if_indent = m.get_string(1).length()
			if i + 1 < lines.size():
				var next_line = lines[i + 1]
				var next_indent = 0
				while next_indent < next_line.length() and next_line[next_indent] == "\t":
					next_indent += 1
				var next_trimmed = next_line.strip_edges()
				if next_trimmed != "" and next_indent > if_indent:
					return true
	return false

func _contains_loop(source: String) -> bool:
	var regex = RegEx.new()
	regex.compile("(?m)^\\s*(for\\s+\\w+\\s+in\\s+.+:|while\\s+.+:)\\s*$")
	return regex.search(source) != null

func _contains_nested_loop(source: String) -> bool:
	var lines = source.split("\n")
	var loop_regex = RegEx.new()
	loop_regex.compile("^(\\t*)(for\\s+\\w+\\s+in\\s+.+:|while\\s+.+:)\\s*$")

	var outer_loop_indents = []
	for i in lines.size():
		var m = loop_regex.search(lines[i])
		if m:
			var indent = m.get_string(1).length()
			for outer_indent in outer_loop_indents:
				if indent > outer_indent:
					return true
			outer_loop_indents.append(indent)
	return false

signal instruction_count_changed(used: int, max_lines: int)
@export var max_instruction_lines := 5  # 0 = unlimited, set per level
