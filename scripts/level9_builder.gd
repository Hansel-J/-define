extends Node

@export var enemy1: Node2D
@export var enemy2: Node2D
@export var enemy3: Node2D
@export var player_turret: Node2D
@export var tilemap: TileMapLayer
@export var floor_source_id := 0
@export var floor_atlas_coords_a := Vector2i(3, 9)
@export var floor_atlas_coords_b := Vector2i(3, 11)
@export var camera_offset_x := 25.0
@export var hidden_instance := true

var length := 5
var _is_revealed := false
var blueprint_node: Node2D
var grid: Array[String] = []

func _ready() -> void:
	add_to_group("builder")
	length = randi_range(6, 9) # Slightly longer to fit the staircase
	
	# Generate the 3-layer staircase grid
	var row0 = "."
	var row1 = "#"
	var row2 = "##"
	
	for i in range(1, length):
		row0 += "?"
		row1 += "?"
		
	for i in range(2, length):
		row2 += "?"
		
	grid = [row0, row1, row2]
	
	if hidden_instance:
		_build_fixed_part.call_deferred()
	else:
		reveal.call_deferred()

func _build_fixed_part() -> void:
	if tilemap: tilemap.visible = false
	if player_turret: player_turret.visible = true
	
	if enemy1: enemy1.visible = false
	if enemy2: enemy2.visible = false
	if enemy3: enemy3.visible = false
	
	if player_turret:
		player_turret.gridPosition = Vector2i(0, 0)
		player_turret._snap_to_tile()
		player_turret.facing = 1
		player_turret.rotation_degrees = 90
	
	blueprint_node = Node2D.new()
	blueprint_node.set_script(load("res://scripts/worldBlueprint.gd"))
	blueprint_node.name = "Blueprint"
	blueprint_node.z_index = -1
	blueprint_node.set_rows(PackedStringArray(grid))
	
	get_tree().current_scene.add_child(blueprint_node)
	
	if tilemap:
		blueprint_node.position = tilemap.to_global(tilemap.map_to_local(Vector2(0, 0)))
		_update_camera()

func reveal() -> void:
	if _is_revealed: return
	_is_revealed = true
	
	if is_instance_valid(blueprint_node):
		blueprint_node.queue_free()
		
	if tilemap:
		tilemap.visible = true
		tilemap.clear()
		
		# Paint the map using the EXACT SAME grid used for the blueprint
		for y in range(grid.size()):
			for x in range(grid[y].length()):
				if grid[y][x] != "#":
					_paint_tile(Vector2i(x, y))
			
	if enemy1: enemy1.visible = true
	if enemy2: enemy2.visible = true
	if enemy3: enemy3.visible = true
		
	# Find all valid spawn tiles (any ? in the grid)
	var valid_spawns = []
	for y in range(grid.size()):
		for x in range(grid[y].length()):
			if grid[y][x] == "?":
				valid_spawns.append(Vector2i(x, y))
				
	valid_spawns.shuffle()
	
	# Place 3 enemies randomly in the pockets
	var enemies = [enemy1, enemy2, enemy3]
	for i in range(3):
		enemies[i].gridPosition = valid_spawns[i]
		enemies[i]._snap_to_tile()
		
	if player_turret:
		player_turret.gridPosition = Vector2i(0, 0)
		player_turret._snap_to_tile()
		player_turret.facing = 1
		player_turret.rotation_degrees = 90
		
	_update_camera()

func _paint_tile(pos: Vector2i) -> void:
	if not tilemap: return
	if (pos.x + pos.y) % 2 == 0:
		tilemap.set_cell(pos, floor_source_id, floor_atlas_coords_a)
	else:
		tilemap.set_cell(pos, floor_source_id, floor_atlas_coords_b)

func _update_camera() -> void:
	var cam = get_tree().current_scene.find_child("Camera2D", true, false)
	if not cam or not tilemap: return
	
	var center_grid_x = (length - 1) / 2.0
	var center_grid_y = 1.0 # Center vertically between the 3 rows
	var center_world = tilemap.to_global(tilemap.map_to_local(Vector2(center_grid_x, center_grid_y)))
	var target_pos = center_world + Vector2(camera_offset_x, 0)
	
	cam.global_position = target_pos
	var target_zoom = min(450.0 / (length * 96.0), 1.0)
	cam.zoom = Vector2(target_zoom, target_zoom)
	
	if cam.has_method("set_home_position"):
		cam.set_home_position(target_pos, Vector2(target_zoom, target_zoom))

func describe_instance() -> String:
	return "Staircase length: %d" % length
