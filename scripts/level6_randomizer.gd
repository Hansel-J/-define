extends Node

@export var hidden_instance := true
@export var tilemap: TileMapLayer
@export var enemy1: Node2D
@export var enemy2: Node2D
@export var enemy3: Node2D
@export var player_turret: Node2D
@export var floor_source_id := 0
@export var floor_atlas_coords_a := Vector2i(0, 9)
@export var floor_atlas_coords_b := Vector2i(0, 15)
@export var camera_offset_x := 150.0 

var lengths: Array[int] = []
var _is_revealed := false
var blueprint_node: Node2D

func _ready() -> void:
	add_to_group("builder")
	var available = [3, 4, 5, 6, 7]
	available.shuffle()
	lengths = [available[0], available[1], available[2]]
	
	lengths.sort()
	lengths.reverse()
	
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
	
	var a = lengths[0]
	var b = lengths[1]
	var c = lengths[2]
	
	var path_coords = []
	for x in range(a): path_coords.append(Vector2i(x, 0))
	path_coords.append(Vector2i(a-1, 1))
	for x in range(a-b, a): path_coords.append(Vector2i(x, 2))
	path_coords.append(Vector2i(a-b, 3))
	for x in range(a-b, a-b+c): path_coords.append(Vector2i(x, 4))
	
	var max_x = 0
	for p in path_coords: max_x = max(max_x, p.x)
	
	var grid = []
	for y in range(5):
		var row = ""
		for x in range(max_x + 1):
			var pos = Vector2i(x, y)
			if pos in path_coords:
				if pos == Vector2i(0, 0):
					row += "."
				else:
					row += "?"
			else:
				row += "#"
		grid.append(row)
	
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
		
	if tilemap: tilemap.visible = true
	if enemy1: enemy1.visible = true
	if enemy2: enemy2.visible = true
	if enemy3: enemy3.visible = true
	
	var a = lengths[0]
	var b = lengths[1]
	var c = lengths[2]
	
	if tilemap: tilemap.clear() # CLEAR ANY REMAINING TILES
	
	for x in range(a): _paint_tile(Vector2i(x, 0))
	_paint_tile(Vector2i(a-1, 1))
	for x in range(a - b, a): _paint_tile(Vector2i(x, 2))
	_paint_tile(Vector2i(a-b, 3))
	for x in range(a - b, a - b + c): _paint_tile(Vector2i(x, 4))
		
	if enemy1:
		enemy1.gridPosition = Vector2i(a-1, 0)
		enemy1._snap_to_tile()
	if enemy2:
		enemy2.gridPosition = Vector2i(a-b, 2)
		enemy2._snap_to_tile()
	if enemy3:
		enemy3.gridPosition = Vector2i(a-b+c-1, 4)
		enemy3._snap_to_tile()
		
	if player_turret:
		player_turret.gridPosition = Vector2i(0, 0)
		player_turret._snap_to_tile()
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
	var a = lengths[0]
	var b = lengths[1]
	var c = lengths[2]
	var min_x = 0
	var max_x = max(a - 1, a - b + c - 1)
	var center_grid_x = (min_x + max_x) / 2.0
	var center_grid_y = 2.0
	var center_world = tilemap.to_global(tilemap.map_to_local(Vector2(center_grid_x, center_grid_y)))
	var target_pos = center_world + Vector2(camera_offset_x, 0)
	
	cam.global_position = target_pos
	var map_width_px = (max_x - min_x + 1) * 96.0
	var target_zoom = min(450.0 / map_width_px, 400.0 / (5 * 96.0))
	target_zoom = clamp(target_zoom, 0.4, 1.0)
	cam.zoom = Vector2(target_zoom, target_zoom)
	
	if cam.has_method("set_home_position"):
		cam.set_home_position(target_pos, Vector2(target_zoom, target_zoom))

func describe_instance() -> String:
	return "Lengths: %d, %d, %d" % [lengths[0], lengths[1], lengths[2]]
