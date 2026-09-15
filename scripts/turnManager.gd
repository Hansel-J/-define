extends Node

enum Phase{Observe, Interact, Execute, enemyTurn}
var currentPhase = Phase.Observe
var pending_commands = []
var turret_lookup := {}

func _ready() -> void:
	turret_lookup = {"A": get_node("../Turret")}
	advancePhase()

func advancePhase():
	match currentPhase:
		Phase.Observe:
			currentPhase = Phase.Interact
			print("Interact")
		Phase.Interact:
			currentPhase = Phase.Execute
			print("Execute")
			await runExecution()
			advancePhase()
		Phase.Execute:
			if get_tree().get_nodes_in_group("enemy").is_empty():
				show_feedback(true)
				return
			currentPhase = Phase.enemyTurn
			print("enemy turn")
			await runEnemyTurn()
			advancePhase()
		Phase.enemyTurn:
			if get_tree().get_nodes_in_group("player").is_empty():
				show_feedback(false)
				return
			currentPhase = Phase.Observe
			print("Observe")
			advancePhase()

func runExecution() -> void:
	for cmd in pending_commands:
		var turret = turret_lookup.get(cmd["turret"])
		if turret == null or not is_instance_valid(turret):
			print("Unknown turret: ", cmd["turret"])
			continue
		match cmd["cmd"]:
			"move":
				turret.move(cmd["value"])
			"turn":
				turret.turn(cmd["value"])
			"shoot":
				turret.shoot()
		await get_tree().create_timer(0.4).timeout

func runEnemyTurn() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy):
			continue
		var target = turret_lookup.values()[0]
		enemy.decide_action(target)
		await get_tree().create_timer(0.4).timeout

func show_feedback(won: bool) -> void:
	var overlay = get_node("../feedbackOverlay")
	overlay.show_result(won)

func _on_commands_ready(commands: Array) -> void:
	pending_commands = commands
	advancePhase()
