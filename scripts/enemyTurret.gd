extends "res://scripts/turret.gd"

func _ready() -> void:
	add_to_group("enemy")
	enemy_group = "player"
	_sync_grid_position()

func has_line_of_fire(target: Node) -> bool:
	var diff = target.gridPosition - gridPosition
	if diff.x != 0 and diff.y != 0:
		return false
	var distance = abs(diff.x) + abs(diff.y)
	return distance > 0 and distance <= shoot_range

func face_target(target: Node) -> void:
	var diff = target.gridPosition - gridPosition
	if abs(diff.x) > abs(diff.y):
		facing = 1 if diff.x > 0 else 3
	else:
		facing = 2 if diff.y > 0 else 0
	rotation_degrees = facing * 90

func decide_action(target: Node) -> void:
	if is_destroyed:
		return
	face_target(target)
	if has_line_of_fire(target):
		await shoot()
	else:
		await move(1)
