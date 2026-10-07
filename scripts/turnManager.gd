extends Node
signal objectives_updated

@export var objective_descriptions: Array[String] = ["Defeat all enemy turrets"]
@export var require_if_statement: bool = false
var player_used_if := false
@export var require_loop: bool = false
var player_used_loop := false

enum Phase{Observe, Interact, Execute, enemyTurn}
var currentPhase = Phase.Observe
var pending_program = null
var turret_lookup := {}
var turn_count := 0
func _ready() -> void:
	turret_lookup = {}
	$Timer.timeout.connect(_on_timer_timeout)	
	advancePhase()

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
			if pending_program:
				await pending_program.run()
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
				if if_ok and loop_ok:
					show_feedback(true)
					return
				else:
					var missing = []
					if not if_ok:
						missing.append("an if-statement")
					if not loop_ok:
						missing.append("a loop")
					print("All enemies defeated, but you must still use: ", ", ".join(missing))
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
	pending_program = null
	currentPhase = Phase.enemyTurn
	advancePhase()

func runEnemyTurn() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy):
			continue
		var target = turret_lookup.values()[0]
		await enemy.decide_action(target)
		await get_tree().create_timer(0.2).timeout

func show_feedback(won: bool) -> void:
	var overlay = get_node("../feedbackOverlay")
	overlay.show_result(won)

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
@export var max_turns := 3  # 0 = unlimited
