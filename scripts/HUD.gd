extends Control

@onready var turn_label = $MarginContainer/VBoxContainer/TurnLabel
@onready var timer_label = $MarginContainer/VBoxContainer/Timerlabel
@onready var pips_container = $MarginContainer/VBoxContainer/PipsContainer
@onready var objectives_container = $MarginContainer/VBoxContainer/ObjectivesContainer
var turn_manager_ref

func _ready() -> void:
	turn_manager_ref = get_tree().current_scene.find_child("TurnManager", true, false)
	var shell_panel = get_tree().current_scene.find_child("ShellPanel", true, false)
	turn_manager_ref.turn_changed.connect(_on_turn_changed)
	turn_manager_ref.objectives_updated.connect(_refresh_objectives)
	shell_panel.instruction_count_changed.connect(_on_instruction_count_changed)
	_on_turn_changed(turn_manager_ref.turn_count, turn_manager_ref.max_turns)
	_on_instruction_count_changed(0, shell_panel.max_instruction_lines)
	_build_objectives_list()

func _on_turn_changed(current: int, max_turns: int) -> void:
	if max_turns > 0:
		turn_label.text = "Giliran: %d / %d" % [current, max_turns]
	else:
		turn_label.text = "Giliran: %d" % current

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
		pip.custom_minimum_size = Vector2(8, 16)
		pip.color = fill_color if i < used else Color.DARK_GRAY
		pips_container.add_child(pip)

func _build_objectives_list() -> void:
	for child in objectives_container.get_children():
		child.queue_free()
	for desc in turn_manager_ref.objective_descriptions:
		var label = Label.new()
		label.text = "- " + desc
		label.add_theme_color_override("font_color", Color.BLACK)
		objectives_container.add_child(label)
	if turn_manager_ref.require_if_statement:
		var if_label = Label.new()
		if_label.name = "IfObjectiveLabel"
		if_label.text = "- Gunakan minimal satu if-statement"
		if_label.add_theme_color_override("font_color", Color.BLACK)
		objectives_container.add_child(if_label)
	if turn_manager_ref.require_loop:
		var loop_label = Label.new()
		loop_label.name = "LoopObjectiveLabel"
		loop_label.text = "- Gunakan minimal satu loop"
		loop_label.add_theme_color_override("font_color", Color.BLACK)
		objectives_container.add_child(loop_label)
	if turn_manager_ref.require_nested_loop:
		var nested_label = Label.new()
		nested_label.name = "NestedLoopObjectiveLabel"
		nested_label.text = "- Gunakan minimal satu nested loop"
		nested_label.add_theme_color_override("font_color", Color.BLACK)
		objectives_container.add_child(nested_label)

func _refresh_objectives() -> void:
	var if_label = objectives_container.get_node_or_null("IfObjectiveLabel")
	if if_label and turn_manager_ref.player_used_if:
		if_label.add_theme_color_override("font_color", Color.GREEN)
		if_label.text = "- Gunakan minimal satu if-statement"
	var loop_label = objectives_container.get_node_or_null("LoopObjectiveLabel")
	if loop_label and turn_manager_ref.player_used_loop:
		loop_label.add_theme_color_override("font_color", Color.GREEN)
		loop_label.text = "- Gunakan minimal satu loop"
	var nested_label = objectives_container.get_node_or_null("NestedLoopObjectiveLabel")
	if nested_label and turn_manager_ref.player_used_nested_loop:
		nested_label.add_theme_color_override("font_color", Color.GREEN)
		nested_label.text = "- Gunakan minimal satu nested loop"

func _process(_delta: float) -> void:
	if not is_instance_valid(turn_manager_ref): return
	
	var timer_node = turn_manager_ref.get_node("Timer")
	
	# The timer only runs during the Interact phase. If it's stopped, hide the label.
	if timer_node.is_stopped():
		timer_label.visible = false
	else:
		timer_label.visible = true
		# Format to 1 decimal place (e.g., "Time: 14.5s")
		timer_label.text = "Time: %.1fs" % timer_node.time_left
		
		# Make it flash red when there are 5 seconds or less left
		if timer_node.time_left <= 5.0:
			timer_label.modulate = Color.RED
		else:
			timer_label.modulate = Color.WHITE
