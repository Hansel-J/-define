extends Node

@export var enemy1: Node2D
@export var enemy2: Node2D
@export var enemy3: Node2D
@export var player_turret: Node2D
@export var tilemap: TileMapLayer
@export var floor_source_id := 0
@export var floor_atlas_coords_a := Vector2i(0, 0)
@export var floor_atlas_coords_b := Vector2i(1, 0)
@export var camera_offset_x := 25.0
@export var hidden_instance := true

var length := 5
var is_pockets := false
var _is_revealed := false

func _ready() -> void:
	add_to_group("builder")
	length = randi_range(5, 8)
	is_pockets = (randi() % 2 == 0)
	
	var blueprint = get_tree().current_scene.find_child("Blueprint", true, false)
	if blueprint:
		var row1 = ">"
		var row2 = ""
		for i in range(1, length):
			row1 += "?"
			row2 += "?"
		
		if is_pockets:
			blueprint.set_rows([row1, row2])
		else:
			blueprint.set_rows([row1])
			
	if hidden_instance:
		_build_fixed_part()
	else:
		reveal()

func _build_fixed_part() -> void:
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
	
	var blueprint = get_tree().current_scene.find_child("Blueprint", true, false)
	if blueprint:
		blueprint.visible = false
	
	tilemap.clear()
	
	# Main corridor
	for x in range(length):
		_paint_tile(Vector2i(x, 0))
		
	if is_pockets:
		for x in range(1, length):
			_paint_tile(Vector2i(x, 1))
			
	var enemies = [enemy1, enemy2, enemy3]
	var valid_cols = []
	for x in range(1, length):
		valid_cols.append(x)
	valid_cols.shuffle()
	
	for i in range(3):
		var col = valid_cols[i]
		if is_pockets:
			enemies[i].gridPosition = Vector2i(col, 1)
		else:
			enemies[i].gridPosition = Vector2i(col, 0)
		enemies[i].visible = true
		enemies[i]._snap_to_tile()
		
	player_turret.gridPosition = Vector2i(0, 0)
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
	var center_world = tilemap.to_global(tilemap.map_to_local(Vector2(length / 2.0, 0.5)))
	var target_pos = center_world + Vector2(camera_offset_x, 0)
	
	cam.global_position = target_pos
	
	var map_width_px = length * 96.0
	var target_zoom = min(450.0 / map_width_px, 400.0 / 200.0)
	target_zoom = clamp(target_zoom, 0.4, 1.0)
	cam.zoom = Vector2(target_zoom, target_zoom)
	
	if cam.has_method("set_home_position"):
		cam.set_home_position(target_pos, Vector2(target_zoom, target_zoom))

func describe_instance() -> String:
	return "Layout: %s | Length: %d" % ["Pockets" if is_pockets else "Straight", length]
