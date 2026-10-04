extends Node

@export var tilemap: TileMapLayer
@export var enemy_turret: Node2D
@export var left_exit_tile: Vector2i
@export var right_exit_tile: Vector2i
@export var left_enemy_position: Vector2i
@export var right_enemy_position: Vector2i

func _ready() -> void:
	var block_left = randi() % 2 == 0
	if block_left:
		tilemap.set_cell(left_exit_tile, -1)
		enemy_turret.gridPosition = right_enemy_position
	else:
		tilemap.set_cell(right_exit_tile, -1)
		enemy_turret.gridPosition = left_enemy_position
	enemy_turret._snap_to_tile()
