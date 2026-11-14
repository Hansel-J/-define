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
var blueprint_node: Node2D

func _ready() -> void:
	add_to_group("builder")
	length = randi_range(5, 8)
	is_pockets = (randi() % 2 == 0)
	
	# Defer by one frame so add_child() doesn't fail
	if hidden_instance:
		_build_fixed_part.call_deferred()
	else:
		reveal.call_deferred()

func _build_fixed_part() -> void:
	# Hide the real world, but KEEP the player turret visible
	tilemap.visible = false
	player_turret.visible = true 
	
	if enemy1: enemy1.visible = false
	if enemy2: enemy2.visible = false
	if enemy3: enemy3.visible = false
	
	# SNAP THE TURRET TO (0,0)
	player_turret.gridPosition = Vector2i(0, 0)
	player_turret._snap_to_tile()
	player_turret.facing = 1
	player_turret.rotation_degrees = 90
	
	# Spawn the Blueprint in the world at the map center
	blueprint_node = Node2D.new()
	blueprint_node.set_script(load("res://scripts/worldBlueprint.gd"))
	blueprint_node.name = "Blueprint"
	blueprint_node.z_index = -1
	
	# Start with "." so the real turret covers it, instead of ">"
	var row1 = "."
	var row2 = ""
	for i in range(1, length):
		row1 += "?"
		row2 += "?"
		
	if is_pockets:
		blueprint_node.set_rows([row1, row2])
	else:
		blueprint_node.set_rows([row1])
		
	# Add it to the scene so the Camera2D can see it
	get_tree().current_scene.add_child(blueprint_node)
	
	# Place it at (0,0)
	blueprint_node.position = tilemap.to_global(tilemap.map_to_local(Vector2(0, 0)))
	_update_camera()

func reveal() -> void:
	if _is_revealed: return
	_is_revealed = true
	
	# Delete the blueprint and show the real world
	if is_instance_valid(blueprint_node):
		blueprint_node.queue_free()
		
	tilemap.visible = true
	player_turret.visible = true
	enemy1.visible = true
	enemy2.visible = true
	enemy3.visible = true
	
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
	
	# FIX: Calculate the exact center of the map (e.g., for length 8, center is 3.5)
	var map_center_x = (length - 1) / 2.0
	var map_center_y = 0.5 if is_pockets else 0.0
	var center_world = tilemap.to_global(tilemap.map_to_local(Vector2(map_center_x, map_center_y)))
	var target_pos = center_world + Vector2(camera_offset_x, 0)
	
	cam.global_position = target_pos
	
	# Zoom to fit
	var map_width_px = length * 96.0
	var target_zoom = min(450.0 / map_width_px, 1.0)
	cam.zoom = Vector2(target_zoom, target_zoom)
	
	if cam.has_method("set_home_position"):
		cam.set_home_position(target_pos, Vector2(target_zoom, target_zoom))

func describe_instance() -> String:
	return "Layout: %s | Length: %d" % ["Pockets" if is_pockets else "Straight", length]
