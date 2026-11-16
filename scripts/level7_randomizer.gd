extends Node

@export var enemy1: Node2D
@export var enemy2: Node2D

# Add your valid spawn locations here in the Inspector
@export var spawn_points: Array[Vector2i] = [
	Vector2i(11, 5), 
	Vector2i(11, 7), 
	Vector2i(11, 9)
]

func _ready() -> void:
	add_to_group("builder")
	if spawn_points.size() < 2:
		print("ERROR: You need at least 2 spawn points in the array!")
		return
		
	# Duplicate the array so we don't modify the Inspector values
	var available_spawns = spawn_points.duplicate()
	available_spawns.shuffle()
	
	var spawn_pos1 = available_spawns[0]
	var spawn_pos2 = available_spawns[1]
	
	# Move the enemies to their new grid positions
	if enemy1:
		enemy1.gridPosition = spawn_pos1
		enemy1._snap_to_tile()
		
	if enemy2:
		enemy2.gridPosition = spawn_pos2
		enemy2._snap_to_tile()

func describe_instance() -> String:
	var p1 = enemy1.gridPosition if enemy1 else Vector2i.ZERO
	var p2 = enemy2.gridPosition if enemy2 else Vector2i.ZERO
	return "Enemies spawned at %s and %s" % [p1, p2]
