extends Node

enum Phase{Observe, Interact, Execute, enemyTurn};
var currentPhase = Phase.Observe;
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
			currentPhase = Phase.enemyTurn
			print("enemy turn")
			# run_enemy_turn() will go here once enemyTurret.gd is wired in
			advancePhase()
		Phase.enemyTurn:
			# check_win_lose() will go here eventually
			currentPhase = Phase.Observe
			print("Observe")
			advancePhase()

func runExecution() -> void:
	for cmd in pending_commands:
		var turret = turret_lookup.get(cmd["turret"])
		if turret == null:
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

func _on_commands_ready(commands: Array) -> void:
	pending_commands = commands
	advancePhase()
