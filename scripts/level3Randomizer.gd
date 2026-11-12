extends Node

@export var tilemap: TileMapLayer
@export var enemy_turret: Node2D
@export var hidden_instance := true

@export var top_exit_tile: Vector2i
@export var left_exit_tile: Vector2i
@export var right_exit_tile: Vector2i

@export var top_enemy_position: Vector2i
@export var left_enemy_position: Vector2i
@export var right_enemy_position: Vector2i

var open_index := 0
var _is_revealed := false

func _ready() -> void:
	add_to_group("builder")
	open_index = randi() % 3
	
	var blueprint = get_tree().current_scene.find_child("Blueprint", true, false)
	if blueprint:
		# Assuming turret is in the middle and exits are up, left, right
		blueprint.set_rows(["?", ">?", "?"]) 
		
	if hidden_instance:
		_build_fixed_part()
	else:
		reveal()

func _build_fixed_part() -> void:
	var exit_tiles = [top_exit_tile, left_exit_tile, right_exit_tile]
	for i in exit_tiles.size():
		tilemap.set_cell(exit_tiles[i], -1)
	if enemy_turret: enemy_turret.visible = false

func reveal() -> void:
	if _is_revealed: return
	_is_revealed = true
	
	var blueprint = get_tree().current_scene.find_child("Blueprint", true, false)
	if blueprint:
		blueprint.visible = false
		
	var exit_tiles = [top_exit_tile, left_exit_tile, right_exit_tile]
	var enemy_positions = [top_enemy_position, left_enemy_position, right_enemy_position]

	for i in exit_tiles.size():
		if i != open_index:
			tilemap.set_cell(exit_tiles[i], -1)

	if enemy_turret:
		enemy_turret.visible = true
		enemy_turret.gridPosition = enemy_positions[open_index]
		enemy_turret._snap_to_tile()

func describe_instance() -> String:
	return "Open path: %d" % open_index
