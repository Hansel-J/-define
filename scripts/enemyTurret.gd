#extends "res://scripts/turret.gd"
#func hasLineofFire(target: Node) -> bool:
	#return gridPosition.x == target.gridPosition.x or gridPosition.y == target.gridPosition.y;
#
#func decideAction(playerTurret: Node):
	#if hasLineofFire(playerTurret):
		##faceandShoot(playerTurret);
		#pass
	#else:
		##moveOneTileToward(playerTurret);
		#pass
#
#func moveOneTileToward():
	#pass;
	#
extends "res://scripts/turret.gd"

func _ready() -> void:
	add_to_group("enemy")
	enemy_group = "player"

func has_line_of_fire(target: Node) -> bool:
	return gridPosition.x == target.gridPosition.x or gridPosition.y == target.gridPosition.y
	# wall-blocking check comes later once a level layout exists

func face_target(target: Node) -> void:
	var diff = target.gridPosition - gridPosition
	if abs(diff.x) > abs(diff.y):
		facing = 1 if diff.x > 0 else 3   # right or left
	else:
		facing = 2 if diff.y > 0 else 0   # down or up
	rotation_degrees = facing * 90

func decide_action(target: Node) -> void:
	face_target(target)
	if has_line_of_fire(target):
		shoot()
	else:
		move(1)
