extends Node
signal objectives_updated

@export var objective_descriptions: Array[String] = ["Defeat all enemy turrets"]
@export var require_if_statement: bool = false
var player_used_if := false
@export var require_loop: bool = false
var player_used_loop := false
@export var require_nested_loop: bool = false
var player_used_nested_loop := false
@export var require_wall_loop: bool = false
var player_used_wall_loop := false
@export var require_function: bool = false
var player_used_function := false
@export var require_param_function: bool = false
var player_used_param_function := false
@export var level_number: int = 1
@export var max_actions: int = 50
var cap_tripped: bool = false

enum Phase{Observe, Interact, Execute, enemyTurn}
var currentPhase = Phase.Observe
var pending_program = null
var turret_lookup := {}
var turn_count := 0

func _ready() -> void:
	turret_lookup = {}
	$Timer.timeout.connect(_on_timer_timeout)
	advancePhase()
	
		# Hide the real map on start if a Blueprint exists
	var bp = get_tree().current_scene.find_child("Blueprint", true, false)
	var map = get_tree().current_scene.find_child("levelMap", true, false)
	if bp and map:
		if map is CanvasItem: map.visible = false # Safety check added
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is CanvasItem: e.visible = false

func advancePhase():
	match currentPhase:
		Phase.Observe:
			turn_count += 1
			turn_changed.emit(turn_count, max_turns)
			if max_turns > 0 and turn_count > max_turns:
				show_feedback(false)
				return
			currentPhase = Phase.Interact
			$Timer.start()
			print("Interact")
		Phase.Interact:
			currentPhase = Phase.Execute
			print("Execute")
			
			# 1. Tell dynamic builders (Level 6, 9, 10) to generate and reveal
			get_tree().call_group("builder", "reveal") 
			
			# 2. Handle static maps (Level 1, 2, 3, 4, 5, 7, 8) and hide the blueprint
			var bp = get_tree().current_scene.find_child("Blueprint", true, false)
			var map = get_tree().current_scene.find_child("levelMap", true, false)
			var turret = get_tree().current_scene.find_child("Turret", true, false)
			if bp:
				bp.queue_free()
				if map is CanvasItem: map.visible = true # Safety check added
				if turret is CanvasItem: turret.visible = true # Safety check added
				for e in get_tree().get_nodes_in_group("enemy"):
					if e is CanvasItem: e.visible = true
			
			# 3. Run the player's program
			if pending_program:
				PlayerProgramBase.total_actions = 0
				PlayerProgramBase.MAX_ACTIONS = max_actions
				cap_tripped = false
				
				await pending_program.run()
				
				if cap_tripped:
					show_feedback(false, "Program aborted: action limit reached (%d). Check for infinite loops!" % max_actions)
					return
					
			# 4. Move to the next phase (checking for win conditions)
			advancePhase()
		#Phase.Execute:
			#if count_alive("enemy") == 0:
				#show_feedback(true)
				#return
			#currentPhase = Phase.enemyTurn
			#print("enemy turn")
			#await runEnemyTurn()
			#advancePhase()
		Phase.Execute:
			if count_alive("enemy") == 0:
				var if_ok = not require_if_statement or player_used_if
				var loop_ok = not require_loop or player_used_loop
				var nested_ok = not require_nested_loop or player_used_nested_loop
				var wall_ok = not require_wall_loop or player_used_wall_loop
				var func_ok = not require_function or player_used_function
				var param_ok = not require_param_function or player_used_param_function
				
				if if_ok and loop_ok and nested_ok and wall_ok and func_ok and param_ok:
					SaveManager.unlock_level(level_number + 1)
					show_feedback(true)
					return
				else:
					var missing = []
					if not if_ok:
						missing.append("an if-statement")
					if not loop_ok:
						missing.append("a loop")
					if not nested_ok:
						missing.append("a nested loop")
					if not wall_ok:
						missing.append("a while loop that checks the wall ahead")
					if not func_ok:
						missing.append("a function that you actually call")
					if not param_ok:
						missing.append("a function that takes a parameter")
					
					var reason = "You must still use: " + ", ".join(missing)
					print("All enemies defeated, but you must still use: ", ", ".join(missing))
					# Fail immediately if enemies are dead but conditions are missing
					show_feedback(false, reason)
					return
					
			currentPhase = Phase.enemyTurn
			print("enemy turn")
			await runEnemyTurn()
			advancePhase()
		Phase.enemyTurn:
			if count_alive("player") == 0:
				show_feedback(false)
				return
			currentPhase = Phase.Observe
			print("Observe")
			advancePhase()

func _on_timer_timeout() -> void:
	if currentPhase != Phase.Interact:
		return
	print("Time's up! Turn skipped")
	
	get_tree().call_group("builder", "reveal")
		
	pending_program = null
	currentPhase = Phase.enemyTurn
	advancePhase()

func runEnemyTurn() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy) or enemy.is_destroyed:
			continue
		var target = _nearest_player_turret(enemy)
		if target == null:
			continue
		await enemy.decide_action(target)
		await get_tree().create_timer(0.2).timeout

## Greedy targeting: the closest living player turret by grid distance.
## Resolved fresh for each enemy, so an enemy earlier in the turn can kill a
## turret without the later ones acting on a freed node.
func _nearest_player_turret(from: Node) -> Node:
	var best: Node = null
	var best_distance := INF
	for candidate in get_tree().get_nodes_in_group("player"):
		if not is_instance_valid(candidate) or candidate.is_destroyed:
			continue
		var diff: Vector2i = candidate.gridPosition - from.gridPosition
		var distance : int = abs(diff.x) + abs(diff.y)
		if distance < best_distance:
			best = candidate
			best_distance = distance
	return best

func show_feedback(won: bool, reason: String = "") -> void:
	var overlay = get_tree().current_scene.find_child("feedbackOverlay", true, false)
	var shell_panel = get_tree().current_scene.find_child("ShellPanel", true, false)
	
	var lines_used = shell_panel._count_active_lines() if shell_panel else 0
	var max_lines = shell_panel.max_instruction_lines if shell_panel else 0
	
	overlay.show_result(won, reason, turn_count, max_turns, lines_used, max_lines)

func _on_program_ready(program) -> void:
	program.turret_lookup = turret_lookup
	pending_program = program
	advancePhase()

func count_alive(group_name: String) -> int:
	var alive = 0
	for node in get_tree().get_nodes_in_group(group_name):
		if not node.is_destroyed:
			alive += 1
	return alive

signal turn_changed(current: int, max_turns: int)
@export var max_turns := 0  # 0 = unlimited
