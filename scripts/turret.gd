extends Node2D

var gridPosition: Vector2i = Vector2i.ZERO
var facing: int = 0 #(0=up,1=right,2=down,3=left)
const TILE_SIZE = 64 #subject to change
const DIRECTIONS = [Vector2i(0,-1), Vector2i(1,0), Vector2i(0,1), Vector2i(-1,0)]
var enemy_group := "enemy"   # overridden to "player" in enemyTurret.gd
var is_destroyed := false


# Called when the node enters the scene tree for the first time.
func _ready() -> void: #test movement and features
	add_to_group("player")
	gridPosition = Vector2i(round(position.x / TILE_SIZE), round(position.y / TILE_SIZE))
	#await get_tree().create_timer(1).timeout;
	#move(1);
	#await get_tree().create_timer(1).timeout;
	#turn(270);
	#await get_tree().create_timer(1).timeout;
	#shoot();

func move(steps: int):
	for i in steps:
		gridPosition += DIRECTIONS[facing];
		position = gridPosition * TILE_SIZE;

func turn(degrees: int): 
	var steps = floor(degrees/90);
	facing =wrapi(facing + steps, 0, 4);
	rotation_degrees = facing * 90;

func shoot():
	#facing: int = 0 #(0=up,1=right,2=down,3=left)
	var turretDirection
	if facing == 0:
		turretDirection = "up";
	elif facing == 1:
		turretDirection = "right";
	elif facing == 2:
		turretDirection = "down";
	elif facing == 3:
		turretDirection = "left";
	print(name, ' fired facing ', turretDirection ,'/n');
	for target in get_tree().get_nodes_in_group(enemy_group):
		if target.is_destroyed:
			continue
		if gridPosition.x == target.gridPosition.x or gridPosition.y == target.gridPosition.y:
			target.destroy()
			print(name, " hit ", target.name)
			return
	print(name, " fired, no target hit")

func destroy() -> void:
	is_destroyed = true
	queue_free()
	
func snapToGrid() -> void:
	position = gridPosition * TILE_SIZE;

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
