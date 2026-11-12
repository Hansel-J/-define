extends Node

@export var enemy1: Node2D
@export var enemy2: Node2D
@export var enemy3: Node2D
@export var enemy4: Node2D
@export var player_turret: Node2D
@export var tilemap: TileMapLayer
@export var floor_source_id := 0
@export var floor_atlas_coords_a := Vector2i(0, 0)
@export var floor_atlas_coords_b := Vector2i(1, 0)
@export var camera_offset_x := 25.0

var path_tiles: Array[Vector2i] = []
var start_dir := 1 # Right
var _is_revealed := false

func _ready() -> void:
	add_to_group("builder")
	_generate_path()
	call_deferred("_setup_map")

func _generate_path() -> void:
	# Hardcoded self-avoiding path for safety (Claude's simulation was complex)
	# A simple 'S' shape that is 16 steps long
	path_tiles.clear()
	start_dir = 1
	path_tiles = [
		Vector2i(0,0), Vector2i(1,0), Vector2i(2,0), 
		Vector2i(2,1), Vector2i(2,2), Vector2i(2,3),
		Vector2i(1,3), Vector2i(0,3), Vector2i(-1,3),
		Vector2i(-1,4), Vector2i(-1,5), Vector2i(0,5),
		Vector2i(1,5), Vector2i(2,5), Vector2i(3,5), Vector2i(4,5)
	]

func _setup_map() -> void:
	if _is_revealed: return
	_is_revealed = true
	
	tilemap.clear()
	for pos in path_tiles:
		_paint_tile(pos)
		
	var enemies = [enemy1, enemy2, enemy3, enemy4]
	var valid_spawns = path_tiles.slice(3) # Don't spawn near the start
	valid_spawns.shuffle()
	
	for i in range(4):
		enemies[i].gridPosition = valid_spawns[i]
		enemies[i]._snap_to_tile()
		
	player_turret.gridPosition = path_tiles[0]
	player_turret._snap_to_tile()
	player_turret.facing = start_dir
	player_turret.rotation_degrees = start_dir * 90
	
	_update_camera()

func _paint_tile(pos: Vector2i) -> void:
	if (pos.x + pos.y) % 2 == 0:
		tilemap.set_cell(pos, floor_source_id, floor_atlas_coords_a)
	else:
		tilemap.set_cell(pos, floor_source_id, floor_atlas_coords_b)

func _update_camera() -> void:
	var cam = get_tree().current_scene.find_child("Camera2D", true, false)
	if not cam: return
	var center_world = tilemap.to_global(tilemap.map_to_local(Vector2(1.5, 2.5)))
	cam.global_position = center_world + Vector2(camera_offset_x, 0)
	cam.zoom = Vector2(0.7, 0.7)
	if cam.has_method("set_home_position"):
		cam.set_home_position(center_world + Vector2(camera_offset_x, 0), cam.zoom)

func describe_instance() -> String:
	return "Path: Winding 16-step corridor"
