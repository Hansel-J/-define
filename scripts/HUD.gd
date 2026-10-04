extends Control

@onready var turn_label = $MarginContainer/VBoxContainer/TurnLabel
@onready var pips_container = $MarginContainer/VBoxContainer/PipsContainer

func _ready() -> void:
	var turn_manager = get_node("../TurnManager")
	var shell_panel = get_node("../ShellPanel")
	turn_manager.turn_changed.connect(_on_turn_changed)
	shell_panel.instruction_count_changed.connect(_on_instruction_count_changed)
	_on_turn_changed(turn_manager.turn_count, turn_manager.max_turns)
	_on_instruction_count_changed(0, shell_panel.max_instruction_lines)

func _on_turn_changed(current: int, max_turns: int) -> void:
	if max_turns > 0:
		turn_label.text = "Turn %d / %d" % [current, max_turns]
	else:
		turn_label.text = "Turn %d" % current

func _on_instruction_count_changed(used: int, max_lines: int) -> void:
	for child in pips_container.get_children():
		child.queue_free()
	if max_lines <= 0:
		return

	var fill_color := Color.GREEN
	if used >= max_lines:
		fill_color = Color.RED
	elif used >= ceil(max_lines * 2.0 / 3.0):
		fill_color = Color.ORANGE
	elif used >= ceil(max_lines / 3.0):
		fill_color = Color.GREEN

	for i in max_lines:
		var pip = ColorRect.new()
		pip.custom_minimum_size = Vector2(16, 16)
		pip.color = fill_color if i < used else Color.DARK_GRAY
		pips_container.add_child(pip)
