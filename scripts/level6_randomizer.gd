extends Node

@export var hidden_instance := false
@export var tilemap: TileMapLayer
@export var enemy1: Node2D
@export var enemy2: Node2D
@export var enemy3: Node2D
@export var player_turret: Node2D
@export var floor_source_id := 0
@export var floor_atlas_coords_a := Vector2i(0, 9) # Blue tile
@export var floor_atlas_coords_b := Vector2i(0, 15) # White tile

# NEW: Camera offset to account for the UI panels on the left and right
@export var camera_offset_x := 150.0 

var lengths: Array[int] = []
var _is_revealed := false

func _ready() -> void:
	add_to_group("builder")
	print("Level6Builder: _ready() called")
	var available = [3, 4, 5, 6, 7]
	available.shuffle()
	lengths = [available[0], available[1], available[2]]
	print("Generated lengths: ", lengths)
	call_deferred("_setup_map")

func _setup_map() -> void:
	print("Level6Builder: _setup_map() called")
	if tilemap == null:
		print("ERROR: Tilemap is null!")
	if player_turret == null:
		print("ERROR: Player turret is null!")
		
	if hidden_instance:
		_build_fixed_part()
	else:
		reveal()

## Paints a tile, alternating between two atlas coordinates for a checkerboard effect
func _paint_tile(pos: Vector2i) -> void:
	if (pos.x + pos.y) % 2 == 0:
		tilemap.set_cell(pos, floor_source_id, floor_atlas_coords_a)
	else:
		tilemap.set_cell(pos, floor_source_id, floor_atlas_coords_b)

func _build_fixed_part() -> void:
	print("Building fixed part (hidden instance)")
	tilemap.clear()
	_paint_tile(Vector2i(0, 0))
	
	player_turret.gridPosition = Vector2i(0, 0)
	player_turret._snap_to_tile()
	player_turret.facing = 1
	player_turret.rotation_degrees = 90
	
	if enemy1: enemy1.visible = false
	if enemy2: enemy2.visible = false
	if enemy3: enemy3.visible = false
	
	_update_camera()

func reveal() -> void:
	if _is_revealed: return
	_is_revealed = true
	print("Revealing map! Lengths: ", lengths)
	
	tilemap.clear()
	var a = lengths[0]
	var b = lengths[1]
	var c = lengths[2]
	
	# Build Corridor A (Row 0)
	for x in range(a):
		_paint_tile(Vector2i(x, 0))
	_paint_tile(Vector2i(a-1, 1))
	
	# Build Corridor B (Row 2)
	for x in range(a - b, a):
		_paint_tile(Vector2i(x, 2))
	_paint_tile(Vector2i(a-b, 3))
	
	# Build Corridor C (Row 4)
	for x in range(a - b, a - b + c):
		_paint_tile(Vector2i(x, 4))
		
	if enemy1:
		enemy1.visible = true
		enemy1.gridPosition = Vector2i(a-1, 0)
		enemy1._snap_to_tile()
	
	if enemy2:
		enemy2.visible = true
		enemy2.gridPosition = Vector2i(a-b, 2)
		enemy2._snap_to_tile()
	
	if enemy3:
		enemy3.visible = true
		enemy3.gridPosition = Vector2i(a-b+c-1, 4)
		enemy3._snap_to_tile()
	
	player_turret.gridPosition = Vector2i(0, 0)
	player_turret._snap_to_tile()
	player_turret.facing = 1
	player_turret.rotation_degrees = 90
	
	_update_camera()

#Calculates the bounding box of the generated map and centers the camera
func _update_camera() -> void:
	var cam = get_tree().current_scene.find_child("Camera2D", true, false)
	if not cam: return
	
	var a = lengths[0]
	var b = lengths[1]
	var c = lengths[2]
	
	# Find the minimum and maximum X/Y coordinates of the generated map
	var min_x = 0
	var max_x = max(a - 1, a - b + c - 1)
	var min_y = 0
	var max_y = 4
	
	# Find the exact center in grid coordinates
	var center_grid_x = (min_x + max_x) / 2.0
	var center_grid_y = (min_y + max_y) / 2.0
	
	# Convert the grid center to world position
	var center_world = tilemap.to_global(tilemap.map_to_local(Vector2(center_grid_x, center_grid_y)))
	
	# Apply the camera position plus our small horizontal offset
	cam.global_position = center_world + Vector2(camera_offset_x, 0)
	
	# Auto-zoom out if the map is too wide to fit in the ~500px playable area
	var map_width_px = (max_x - min_x + 1) * 96.0  # Assuming 96px tiles
	var map_height_px = (max_y - min_y + 1) * 96.0
	var target_zoom = min(450.0 / map_width_px, 400.0 / map_height_px)
	
	# Clamp so it doesn't zoom in too much or out too far
	target_zoom = clamp(target_zoom, 0.4, 1.0)
	cam.zoom = Vector2(target_zoom, target_zoom)
	
	# NEW: Save this as the reset point for the R key
	if cam.has_method("set_home_position"):
		cam.set_home_position(cam.global_position, Vector2(target_zoom, target_zoom))

func describe_instance() -> String:
	return "Lengths: %d, %d, %d" % [lengths[0], lengths[1], lengths[2]]
