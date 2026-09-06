extends Control

signal commands_ready(commands)

@onready var turn_manager = get_node("../TurnManager")
@onready var textEdit = $TextEdit

var move_regex = RegEx.new()
var turn_regex = RegEx.new()
var shoot_regex = RegEx.new()

func _ready() -> void:
	move_regex.compile("^move\\(\\s*([A-Za-z][A-Za-z0-9_]*)\\s*,\\s*(\\d+)\\s*\\)$")
	turn_regex.compile("^turn\\(\\s*([A-Za-z][A-Za-z0-9_]*)\\s*,\\s*(\\d+)\\s*\\)$")
	shoot_regex.compile("^shoot\\(\\s*([A-Za-z][A-Za-z0-9_]*)\\s*\\)$")
	commands_ready.connect(turn_manager._on_commands_ready)
	$runButton.pressed.connect(_on_run_pressed)
	$HBoxContainer/moveTemplateButton.pressed.connect(_on_move_pressed)
	$HBoxContainer/shootTemplateButton.pressed.connect(_on_shoot_pressed)
	$HBoxContainer/turnTemplateButton.pressed.connect(_on_turn_pressed)

func _on_move_pressed() -> void:
	textEdit.insert_text_at_caret("move(subject, distance)")

func _on_turn_pressed() -> void:
	textEdit.insert_text_at_caret("turn(subject, angle)")
	
func _on_shoot_pressed() -> void:
	textEdit.insert_text_at_caret("shoot(subject)")

func _on_run_pressed() -> void:
	var commands = []
	var lines = textEdit.text.split("\n")

	for i in lines.size():
		var line = lines[i].strip_edges()
		if line == "":
			continue

		var move_match = move_regex.search(line)
		var turn_match = turn_regex.search(line)
		var shoot_match = shoot_regex.search(line)

		if move_match:
			commands.append({
				"cmd": "move",
				"turret": move_match.get_string(1),
				"value": int(move_match.get_string(2))
			})
		elif turn_match:
			var angle = int(turn_match.get_string(2))
			if angle % 90 != 0:
				print("Line %d: turn angle must be a multiple of 90" % (i + 1))
				return
			commands.append({
				"cmd": "turn",
				"turret": turn_match.get_string(1),
				"value": angle
			})
		elif shoot_match:
			commands.append({
				"cmd": "shoot",
				"turret": shoot_match.get_string(1)
			})
		else:
			print("Line %d: unrecognized command" % (i + 1))
			return
	commands_ready.emit(commands)
