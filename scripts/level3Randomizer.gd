extends Node

@export var tilemap: TileMapLayer
@export var enemy_turret: Node2D

@export var top_exit_tile: Vector2i
@export var left_exit_tile: Vector2i
@export var right_exit_tile: Vector2i

@export var top_enemy_position: Vector2i
@export var left_enemy_position: Vector2i
@export var right_enemy_position: Vector2i

func _ready() -> void:
	var exit_tiles = [top_exit_tile, left_exit_tile, right_exit_tile]
	var enemy_positions = [top_enemy_position, left_enemy_position, right_enemy_position]

	var open_index = randi() % 3

	for i in exit_tiles.size():
		if i != open_index:
			tilemap.set_cell(exit_tiles[i], -1)

	enemy_turret.gridPosition = enemy_positions[open_index]
	enemy_turret._snap_to_tile()
