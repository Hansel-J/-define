extends Control

signal program_ready(program)

@onready var turn_manager = get_node('../TurnManager')
@onready var textEdit = $TextEdit

func _ready() -> void:
	program_ready.connect(turn_manager._on_program_ready)
	$runButton.pressed.connect(_on_run_pressed)
	$HBoxContainer/moveTemplateButton.pressed.connect(_on_move_pressed)
	$HBoxContainer/shootTemplateButton.pressed.connect(_on_shoot_pressed)
	$HBoxContainer/turnTemplateButton.pressed.connect(_on_turn_pressed)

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
