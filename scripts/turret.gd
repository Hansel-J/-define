extends Node2D
@export var tilemap: TileMapLayer

var gridPosition: Vector2i = Vector2i.ZERO
var facing: int = 0 #(0=up,1=right,2=down,3=left)
const TILE_SIZE = 96
const DIRECTIONS = [Vector2i(0,-1), Vector2i(1,0), Vector2i(0,1), Vector2i(-1,0)]

#const GRID_MIN := Vector2i(0, 0)
#const GRID_MAX := Vector2i(5, 0)  # subject to change

var enemy_group := "enemy"
var is_destroyed := false

func _ready() -> void:
	add_to_group("player")
	_sync_grid_position()
	
func _sync_grid_position() -> void:
	gridPosition = Vector2i(round(position.x / TILE_SIZE), round(position.y / TILE_SIZE))

func is_within_bounds(pos: Vector2i) -> bool:
	if tilemap == null:
		print("No tilemap assigned - movement unrestricted")
		return true
	var offset = Vector2((pos - gridPosition) * TILE_SIZE)
	var global_target = global_position + offset
	var map_coords = tilemap.local_to_map(tilemap.to_local(global_target))
	var source_id = tilemap.get_cell_source_id(map_coords)
	print("Checking tile at ", map_coords, " - source_id: ", source_id)
	return source_id != -1

func move(steps: int) -> void:
	for i in steps:
		if not is_within_bounds(gridPosition + DIRECTIONS[facing]):
			break
		gridPosition += DIRECTIONS[facing]
		position = gridPosition * TILE_SIZE
		await get_tree().create_timer(0.5).timeout

func turn(degrees: int) -> void:
	var steps = degrees / 90
	facing = wrapi(facing + steps, 0, 4)
	rotation_degrees = facing * 90
	await get_tree().create_timer(0.5).timeout

func shoot() -> void:
	var dir = DIRECTIONS[facing]
	for target in get_tree().get_nodes_in_group(enemy_group):
		if target.is_destroyed:
			continue
		var diff = target.gridPosition - gridPosition
		var hit = false
		if dir.x != 0:
			hit = diff.y == 0 and diff.x != 0 and sign(diff.x) == sign(dir.x)
		else:
			hit = diff.x == 0 and diff.y != 0 and sign(diff.y) == sign(dir.y)
		if hit:
			target.destroy()
			print(name, " hit ", target.name)
			await get_tree().create_timer(0.5).timeout
			return
	print(name, " fired, no target hit")
	await get_tree().create_timer(0.5).timeout

func destroy() -> void:
	is_destroyed = true
	queue_free()
