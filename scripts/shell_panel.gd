extends Control

signal program_ready(program)

@onready var turn_manager = get_node('../TurnManager')
@onready var textEdit = $TextEdit

var next_letter_index := 0
var pending_turret_node: Node2D = null
var pending_default_name: String = ""

func _ready() -> void:
	program_ready.connect(turn_manager._on_program_ready)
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

	var preamble = ""
	for turret_name in turn_manager.turret_lookup.keys():
		preamble += "\tvar %s = turret_lookup[\"%s\"]\n" % [turret_name, turret_name]

	var body = ""
	for line in textEdit.text.split("\n"):
		body += "\t" + line + "\n"

	var source = "extends \"res://scripts/playerProgramBase.gd\"\n\nfunc run():\n" + preamble + body

	var script = GDScript.new()
	script.source_code = source
	var err = script.reload()

	if err != OK:
		print("Syntax error - check indentation, colons, and parentheses")
		return

	var program = script.new()
	program_ready.emit(program)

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
