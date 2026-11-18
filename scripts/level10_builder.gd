extends Node

@export var enemy1: Node2D
@export var enemy2: Node2D
@export var enemy3: Node2D
@export var enemy4: Node2D
@export var enemy5: Node2D
@export var enemy6: Node2D
@export var player_turret: Node2D
@export var tilemap: TileMapLayer
@export var floor_source_id := 0
@export var floor_atlas_coords_a := Vector2i(0, 0)
@export var floor_atlas_coords_b := Vector2i(1, 0)
@export var camera_offset_x := 25.0
@export var hidden_instance := true

# A true 7x7 Spiral Maze
var path_tiles: Array[Vector2i] = [
	# Outer Loop (d=6)
	Vector2i(0,0), Vector2i(1,0), Vector2i(2,0), Vector2i(3,0), Vector2i(4,0), Vector2i(5,0), Vector2i(6,0),
	Vector2i(6,1), Vector2i(6,2), Vector2i(6,3), Vector2i(6,4), Vector2i(6,5), Vector2i(6,6),
	Vector2i(5,6), Vector2i(4,6), Vector2i(3,6), Vector2i(2,6), Vector2i(1,6), Vector2i(0,6),
	
	# Inner Loop 1 (d=5)
	Vector2i(0,5), Vector2i(0,4), Vector2i(0,3), Vector2i(0,2), Vector2i(0,1),
	Vector2i(1,1), Vector2i(2,1), Vector2i(3,1), Vector2i(4,1), Vector2i(5,1),
	
	# Inner Loop 2 (d=4)
	Vector2i(5,2), Vector2i(5,3), Vector2i(5,4), Vector2i(5,5),
	Vector2i(4,5), Vector2i(3,5), Vector2i(2,5), Vector2i(1,5),
	
	# Inner Loop 3 (d=3)
	Vector2i(1,4), Vector2i(1,3), Vector2i(1,2),
	Vector2i(2,2), Vector2i(3,2), Vector2i(4,2),
	
	# Inner Loop 4 (d=2)
	Vector2i(4,3), Vector2i(4,4),
	Vector2i(3,4), Vector2i(2,4),
	
	# Center (d=1)
	Vector2i(2,3), Vector2i(3,3)
]

var _is_revealed := false
var blueprint_node: Node2D

func _ready() -> void:
	add_to_group("builder")
	if hidden_instance:
		_build_fixed_part.call_deferred()
	else:
		reveal.call_deferred()

func _build_fixed_part() -> void:
	tilemap.visible = false
	player_turret.visible = true 
	
	if enemy1: enemy1.visible = false
	if enemy2: enemy2.visible = false
	if enemy3: enemy3.visible = false
	if enemy4: enemy4.visible = false
	if enemy5: enemy5.visible = false
	if enemy6: enemy6.visible = false
	
	player_turret.gridPosition = path_tiles[0]
	player_turret._snap_to_tile()
	player_turret.facing = 1
	player_turret.rotation_degrees = 90
	
	# Generate ASCII blueprint
	var min_x = 999
	var max_x = -999
	var min_y = 999
	var max_y = -999
	for pos in path_tiles:
		min_x = min(min_x, pos.x)
		max_x = max(max_x, pos.x)
		min_y = min(min_y, pos.y)
		max_y = max(max_y, pos.y)
		
	var w = max_x - min_x + 1
	var h = max_y - min_y + 1
	var grid = []
	
	for y in range(h):
		var row_str = ""
		for x in range(w):
			row_str += "#"
		grid.append(row_str)
		
	for pos in path_tiles:
		var gx = pos.x - min_x
		var gy = pos.y - min_y
		var row_arr = grid[gy].split("")
		row_arr[gx] = "?"
		grid[gy] = "".join(row_arr)
		
	# Set the start tile to "."
	var start_gx = path_tiles[0].x - min_x
	var start_gy = path_tiles[0].y - min_y
	var start_row_arr = grid[start_gy].split("")
	start_row_arr[start_gx] = "."
	grid[start_gy] = "".join(start_row_arr)
		
	blueprint_node = Node2D.new()
	blueprint_node.set_script(load("res://scripts/worldBlueprint.gd"))
	blueprint_node.name = "Blueprint"
	blueprint_node.z_index = -1
	blueprint_node.set_rows(PackedStringArray(grid))
	
	get_tree().current_scene.add_child(blueprint_node)
	
	# Align blueprint to turret
	var offset_x = start_gx * 64
	var offset_y = start_gy * 64
	blueprint_node.position = player_turret.global_position - Vector2(offset_x, offset_y)
	_update_camera()

func reveal() -> void:
	if _is_revealed: return
	_is_revealed = true
	
	if is_instance_valid(blueprint_node):
		blueprint_node.queue_free()
		
	tilemap.visible = true
	tilemap.clear()
	for pos in path_tiles:
		_paint_tile(pos)
		
	# 1. Get all valid path tiles, excluding the start (index 0 and 1) and the center (last index)
	var valid_spawns = path_tiles.slice(2, path_tiles.size() - 1)
	valid_spawns.shuffle()
	
	# 2. Pick the first 5 random tiles, and add the center tile at the end
	var final_spawns = [
		valid_spawns[0], valid_spawns[1], valid_spawns[2], 
		valid_spawns[3], valid_spawns[4],
		path_tiles[-1] # The center is always the last tile in the array
	]
	
	var enemies = [enemy1, enemy2, enemy3, enemy4, enemy5, enemy6]
	
	for i in range(6):
		if enemies[i]:
			enemies[i].visible = true
			enemies[i].gridPosition = final_spawns[i]
			enemies[i]._snap_to_tile()
		
	player_turret.gridPosition = path_tiles[0]
	player_turret._snap_to_tile()
	player_turret.facing = 1
	player_turret.rotation_degrees = 90
	
	_update_camera()

func _paint_tile(pos: Vector2i) -> void:
	if (pos.x + pos.y) % 2 == 0:
		tilemap.set_cell(pos, floor_source_id, floor_atlas_coords_a)
	else:
		tilemap.set_cell(pos, floor_source_id, floor_atlas_coords_b)

func _update_camera() -> void:
	var cam = get_tree().current_scene.find_child("Camera2D", true, false)
	if not cam: return
	var center_world = tilemap.to_global(tilemap.map_to_local(Vector2(3, 3)))
	var target_pos = center_world + Vector2(camera_offset_x, 0)
	
	cam.global_position = target_pos
	cam.zoom = Vector2(0.65, 0.65) # Zoomed out to see the whole 7x7 spiral
	
	if cam.has_method("set_home_position"):
		cam.set_home_position(target_pos, Vector2(0.65, 0.65))

func describe_instance() -> String:
	return "Spiral Maze: 7x7"
