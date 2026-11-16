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
@export var hidden_instance := true

var spacings := [3, 2, 4]
var _is_revealed := false
var blueprint_node: Node2D

func _ready() -> void:
	add_to_group("builder")
	var options = [2, 3, 4, 2, 3, 4]
	options.shuffle()
	spacings = [options[0], options[1], options[2]]
	
	if hidden_instance:
		_build_fixed_part.call_deferred()
	else:
		reveal.call_deferred()

func _build_fixed_part() -> void:
	tilemap.visible = false
	player_turret.visible = true
	var enemies = [enemy1, enemy2, enemy3, enemy4, enemy5, enemy6]
	for e in enemies:
		if e: e.visible = false
		
	player_turret.gridPosition = Vector2i(0, 0)
	player_turret._snap_to_tile()
	player_turret.facing = 1
	player_turret.rotation_degrees = 90
	
	var s1 = spacings[0]
	var s2 = spacings[1]
	var s3 = spacings[2]
	
	# Generate Blueprint
	var r0 = "."
	for i in range(s1 - 1): r0 += "?"
	r0 += "E"
	for i in range(s2 - 1): r0 += "?"
	r0 += "E"
	for i in range(s3 - 1): r0 += "?"
	r0 += "E"
	
	var r1 = "#".repeat(s1) + "E" + "#".repeat(s2 - 1) + "E" + "#".repeat(s3 - 1) + "E"
	
	blueprint_node = Node2D.new()
	blueprint_node.set_script(load("res://scripts/worldBlueprint.gd"))
	blueprint_node.name = "Blueprint"
	blueprint_node.z_index = -1
	blueprint_node.set_rows([r0, r1])
	
	get_tree().current_scene.add_child(blueprint_node)
	blueprint_node.position = tilemap.to_global(tilemap.map_to_local(Vector2(0, 0)))
	_update_camera()

func reveal() -> void:
	if _is_revealed: return
	_is_revealed = true
	
	if is_instance_valid(blueprint_node):
		blueprint_node.queue_free()
		
	tilemap.visible = true
	enemy1.visible = true
	enemy2.visible = true
	enemy3.visible = true
	enemy4.visible = true
	enemy5.visible = true
	enemy6.visible = true
	
	var curr_x = 0
	var total_width = spacings[0] + spacings[1] + spacings[2]
	
	for x in range(total_width + 1):
		_paint_tile(Vector2i(x, 0))
		
	var enemies = [enemy1, enemy2, enemy3, enemy4, enemy5, enemy6]
	var enemy_idx = 0
	
	for i in range(3):
		curr_x += spacings[i]
		_paint_tile(Vector2i(curr_x, 1))
		
		enemies[enemy_idx].gridPosition = Vector2i(curr_x, 0)
		enemies[enemy_idx]._snap_to_tile()
		enemy_idx += 1
		
		enemies[enemy_idx].gridPosition = Vector2i(curr_x, 1)
		enemies[enemy_idx]._snap_to_tile()
		enemy_idx += 1
		
	player_turret.gridPosition = Vector2i(0, 0)
	player_turret._snap_to_tile()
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
	var center_grid_x = (min_x + max_x) / 2.0
	var center_world = tilemap.to_global(tilemap.map_to_local(Vector2(center_grid_x, 0.5)))
	var target_pos = center_world + Vector2(camera_offset_x, 0)
	
	cam.global_position = target_pos
	var map_width_px = (max_x - min_x + 1) * 96.0
	var target_zoom = min(450.0 / map_width_px, 400.0 / 200.0)
	target_zoom = clamp(target_zoom, 0.4, 1.0)
	cam.zoom = Vector2(target_zoom, target_zoom)
	
	if cam.has_method("set_home_position"):
		cam.set_home_position(target_pos, Vector2(target_zoom, target_zoom))

func describe_instance() -> String:
	return "Spacings: %d, %d, %d" % [spacings[0], spacings[1], spacings[2]]
