extends Node

@export var tilemap: TileMapLayer
@export var player_turret: Node2D
@export var enemy_turret: Node2D

@export var top_exit_tile: Vector2i
@export var left_exit_tile: Vector2i
@export var right_exit_tile: Vector2i

@export var top_enemy_position: Vector2i
@export var left_enemy_position: Vector2i
@export var right_enemy_position: Vector2i

@export var hidden_instance := true

var open_index := 0
var _is_revealed := false
var blueprint_node: Node2D

func _ready() -> void:
	add_to_group("builder")
	open_index = randi() % 3
	
	if hidden_instance:
		_build_fixed_part.call_deferred()
	else:
		reveal.call_deferred()

func _build_fixed_part() -> void:
	tilemap.visible = false
	player_turret.visible = true
	enemy_turret.visible = false
	
	var grid = []
	for y in range(9):
		var row = ""
		for x in range(9):
			if x == 4 and y == 8:
				row += "." # Turret starts at bottom center
			elif (x == 4 and y == 3) or (x == 3 and y == 4) or (x == 5 and y == 4):
				row += "?" # The 3 possible exits
			elif (x == 4 and y >= 0 and y <= 7) or (y == 4 and x >= 0 and x <= 8):
				row += "-" # The rest of the cross
			else:
				row += "#" # Walls
		grid.append(row)
	
	blueprint_node = Node2D.new()
	blueprint_node.set_script(load("res://scripts/worldBlueprint.gd"))
	blueprint_node.name = "Blueprint"
	blueprint_node.z_index = -1
	blueprint_node.set_rows(PackedStringArray(grid))
	
	get_tree().current_scene.add_child(blueprint_node)
	blueprint_node.global_position = player_turret.global_position + Vector2(-4 * 64, -8 * 64)

func reveal() -> void:
	if _is_revealed: return
	_is_revealed = true
	
	if is_instance_valid(blueprint_node):
		blueprint_node.queue_free()
		
	tilemap.visible = true
	player_turret.visible = true
	enemy_turret.visible = true
	
	var exit_tiles = [top_exit_tile, left_exit_tile, right_exit_tile]
	var enemy_positions = [top_enemy_position, left_enemy_position, right_enemy_position]

	for i in exit_tiles.size():
		if i != open_index:
			tilemap.set_cell(exit_tiles[i], -1)

	enemy_turret.gridPosition = enemy_positions[open_index]
	enemy_turret._snap_to_tile()

func describe_instance() -> String:
	return "Open path: %d" % open_index
