extends Node2D
@export var tilemap: TileMapLayer
@export var shoot_range := 4
@export_range(0, 3) var start_facing := 0   # 0=up, 1=right, 2=down, 3=left
var gridPosition: Vector2i = Vector2i.ZERO
var facing: int = 0 #(0=up,1=right,2=down,3=left)
var body_facing: int = 0
@onready var body_sprite = get_node_or_null("Body")
const TILE_SIZE = 96  # fallback only, used if no tilemap is assigned
const DIRECTIONS = [Vector2i(0,-1), Vector2i(1,0), Vector2i(0,1), Vector2i(-1,0)]
const BULLET_SCENE = preload("res://scenes/bullet.tscn")

var enemy_group := "enemy"
var is_destroyed := false
@onready var name_tag = $CanvasLayer/NameTag
@onready var hover_area = get_node_or_null("HoverArea")

func _ready() -> void:
	add_to_group("player")
	facing = start_facing
	body_facing = start_facing
	rotation_degrees = facing * 90
	_sync_grid_position()
	if name_tag:
		name_tag.turret_node = self
		name_tag.text = "Drag turret"
		name_tag.modulate.a = 0.0
	if hover_area:
		hover_area.mouse_entered.connect(_on_hover_area_mouse_entered)
		hover_area.mouse_exited.connect(_on_hover_area_mouse_exited)
	print(name, " starts facing ", facing)   # TEMPORARY: delete after confirming it prints 1 on Level 5

func _on_hover_area_mouse_entered() -> void:
	if name_tag:
		name_tag.modulate.a = 1.0

func _on_hover_area_mouse_exited() -> void:
	if name_tag:
		name_tag.modulate.a = 0.0

func _sync_grid_position() -> void:
	if tilemap == null:
		gridPosition = Vector2i(round(position.x / TILE_SIZE), round(position.y / TILE_SIZE))
		return
	gridPosition = tilemap.local_to_map(tilemap.to_local(global_position))

func _process(delta: float) -> void:
	if name_tag:
		#name_tag.global_position = global_position + Vector2(-name_tag.size.x / 2.0, 30)
		var turret_origin = get_global_transform_with_canvas().origin
		#name_tag.global_position = turret_origin + Vector2(-name_tag.size.x / 2.0, 0)
		name_tag.global_position = turret_origin + Vector2(-name_tag.size.x / 2.0, -20)
		
func set_display_name(new_name: String) -> void:
	name_tag.text = new_name

func _snap_to_tile() -> void:
	if tilemap == null:
		position = gridPosition * TILE_SIZE
		return
	global_position = tilemap.to_global(tilemap.map_to_local(gridPosition))

func is_within_bounds(pos: Vector2i) -> bool:
	if tilemap == null:
		return true
	return tilemap.get_cell_source_id(pos) != -1

func is_tile_occupied(pos: Vector2i) -> bool:
	var all_turrets = get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("enemy")
	for t in all_turrets:
		if not t.is_destroyed and t.gridPosition == pos:
			return true
	return false

func move(steps: int) -> void:
	for i in steps:
		if PlayerProgramBase.total_actions >= PlayerProgramBase.MAX_ACTIONS:
			var tm = get_tree().current_scene.find_child("TurnManager", true, false)
			if tm: tm.cap_tripped = true
			return
		PlayerProgramBase.total_actions += 1
		
		var next_pos = gridPosition + DIRECTIONS[facing]
		if not is_within_bounds(next_pos) or is_tile_occupied(next_pos):
			break
			
		#If the body is lagging behind, rotate it to face the movement direction
		if body_sprite and body_facing != facing:
			body_facing = facing
			var tween = create_tween()
			tween.tween_property(body_sprite, "rotation_degrees", 0, 0.2)
			await tween.finished
			
		gridPosition += DIRECTIONS[facing]
		_snap_to_tile()
		$move.play()
		await get_tree().create_timer(0.5).timeout
	

func turn(degrees: int) -> void:
	if PlayerProgramBase.total_actions >= PlayerProgramBase.MAX_ACTIONS:
			var tm = get_tree().current_scene.find_child("TurnManager", true, false)
			if tm: tm.cap_tripped = true
			return
	PlayerProgramBase.total_actions += 1
	
	var steps = degrees / 90
	facing = wrapi(facing + steps, 0, 4)
	rotation_degrees = facing * 90
	
	if body_sprite:
		body_sprite.rotation_degrees = (body_facing - facing) * 90
	
	await get_tree().create_timer(0.5).timeout

func shoot() -> void:
	if PlayerProgramBase.total_actions >= PlayerProgramBase.MAX_ACTIONS:
		var tm = get_tree().current_scene.find_child("TurnManager", true, false)
		if tm: tm.cap_tripped = true
		return
	PlayerProgramBase.total_actions += 1
	
	var dir = DIRECTIONS[facing]
	var nearest_target = null
	var nearest_distance = INF

	for target in get_tree().get_nodes_in_group(enemy_group):
		if target.is_destroyed:
			continue
		var diff = target.gridPosition - gridPosition
		var aligned = false
		var distance = 0
		if dir.x != 0:
			aligned = diff.y == 0 and diff.x != 0 and sign(diff.x) == sign(dir.x)
			distance = abs(diff.x)
		else:
			aligned = diff.x == 0 and diff.y != 0 and sign(diff.y) == sign(dir.y)
			distance = abs(diff.y)

		if aligned and distance <= shoot_range and distance < nearest_distance:
			nearest_target = target
			nearest_distance = distance
	$shoot.play()

	# Spawn the bullet
	var bullet = BULLET_SCENE.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position
	bullet.rotation_degrees = rotation_degrees

	var target_pos = global_position
	if nearest_target:
		target_pos = nearest_target.global_position
		print(name, " firing at ", nearest_target.name)
	else:
		# If no target, shoot up to max range
		target_pos = global_position + (Vector2(dir) * TILE_SIZE * shoot_range)
		print(name, " fired, no target hit")

	# Tween the bullet to the target over 0.2 seconds
	var tween = create_tween()
	tween.tween_property(bullet, "global_position", target_pos, 0.2)
	await tween.finished

	# If there was a target, destroy it after the bullet arrives
	if nearest_target and is_instance_valid(nearest_target):
		$hit.play()
		nearest_target.destroy()
		
	bullet.queue_free()
	await get_tree().create_timer(0.3).timeout # Slight delay after impact

func wall_ahead() -> bool:
	return not is_within_bounds(gridPosition + DIRECTIONS[facing])

func destroy() -> void:
	is_destroyed = true
	queue_free()
