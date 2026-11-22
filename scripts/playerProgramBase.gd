extends RefCounted
class_name PlayerProgramBase

signal highlight_line(line_num: int)

var turret_lookup: Dictionary = {}

static var total_actions := 0
static var MAX_ACTIONS := 50

func scan_enemies() -> Array:
	var positions = []
	for enemy in Engine.get_main_loop().get_nodes_in_group("enemy"):
		if not enemy.is_destroyed:
			positions.append(enemy.gridPosition)
	return positions
