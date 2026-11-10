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
@export var floor_atlas_coords_a := Vector2i(0, 9)
@export var floor_atlas_coords_b := Vector2i(0, 15)
@export var camera_offset_x := 25.0

var spacings := [3, 2, 4]

func _ready() -> void:
	add_to_group("builder")
	
	# Generate random spacings between 2 and 4
	var options = [2, 3, 4, 2, 3, 4]
	options.shuffle()
	spacings = [options[0], options[1], options[2]]
	
	call_deferred("_setup_map")

func _setup_map() -> void:
	tilemap.clear()
	var curr_x = 0
	var total_width = spacings[0] + spacings[1] + spacings[2]
	
	# Paint the main bridge
	for x in range(total_width + 1):
		_paint_tile(Vector2i(x, 0))
		
	# Place player
	player_turret.gridPosition = Vector2i(0, 0)
	player_turret._snap_to_tile()
	player_turret.facing = 1
	player_turret.rotation_degrees = 90
	
	var enemies = [enemy1, enemy2, enemy3, enemy4, enemy5, enemy6]
	var enemy_idx = 0
	
	for i in range(3):
		curr_x += spacings[i]
		# Paint pocket below the bridge
		_paint_tile(Vector2i(curr_x, 1))
		
		# Place top enemy (on the bridge)
		enemies[enemy_idx].gridPosition = Vector2i(curr_x, 0)
		enemies[enemy_idx]._snap_to_tile()
		enemy_idx += 1
		
		# Place bottom enemy (in the pocket)
		enemies[enemy_idx].gridPosition = Vector2i(curr_x, 1)
		enemies[enemy_idx]._snap_to_tile()
		enemy_idx += 1
		
	_update_camera()

func _paint_tile(pos: Vector2i) -> void:
	if (pos.x + pos.y) % 2 == 0:
		tilemap.set_cell(pos, floor_source_id, floor_atlas_coords_a)
	else:
		tilemap.set_cell(pos, floor_source_id, floor_atlas_coords_b)

func _update_camera() -> void:
	var cam = get_tree().current_scene.find_child("Camera2D", true, false)
	if not cam: return
	
	var min_x = 0
	var max_x = spacings[0] + spacings[1] + spacings[2]
	var min_y = 0
	var max_y = 1
	
	# Find the exact center in grid coordinates
	var center_grid_x = (min_x + max_x) / 2.0
	var center_grid_y = (min_y + max_y) / 2.0
	
	# Convert to world position and apply offset
	var center_world = tilemap.to_global(tilemap.map_to_local(Vector2(center_grid_x, center_grid_y)))
	cam.global_position = center_world + Vector2(camera_offset_x, 0)
	
	# Auto-zoom out if the map is too wide to fit
	var map_width_px = (max_x - min_x + 1) * 96.0
	var map_height_px = (max_y - min_y + 1) * 96.0
	var target_zoom = min(450.0 / map_width_px, 400.0 / map_height_px)
	
	# Clamp so it doesn't zoom in too much or out too far
	target_zoom = clamp(target_zoom, 0.4, 1.0)
	cam.zoom = Vector2(target_zoom, target_zoom)

func describe_instance() -> String:
	return "Spacings: %d, %d, %d" % [spacings[0], spacings[1], spacings[2]]
