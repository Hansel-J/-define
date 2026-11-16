extends Node2D

@export var rows: PackedStringArray = []
var cell_size := 64.0
var _draw_origin := Vector2.ZERO

func _ready() -> void:
	# 1. Hide the map and enemies
	var map = get_tree().current_scene.find_child("Layer0", true, false)
	if map and map is CanvasItem:
		map.visible = false
		
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is CanvasItem:
			e.visible = false
			
	# 2. Snap the Blueprint to the Turret's exact position
	var turret = get_tree().current_scene.find_child("Turret", true, false)
	if turret:
		global_position = turret.global_position
		
	# 3. Force the blueprint to draw
	queue_redraw()

func set_rows(new_rows: PackedStringArray) -> void:
	rows = new_rows
	queue_redraw()

func _draw() -> void:
	if rows.is_empty(): return
	
	var max_cols := 0
	for r in rows:
		if r.length() > max_cols: max_cols = r.length()
	
	var grid_w := max_cols * cell_size
	var grid_h := rows.size() * cell_size
	
	_draw_origin = Vector2(-cell_size / 2.0, -cell_size / 2.0)

	var font := ThemeDB.fallback_font
	var font_size := int(cell_size * 0.6)

	for y in rows.size():
		var row := rows[y]
		for x in row.length():
			var ch := row[x]
			var pos := _draw_origin + Vector2(x * cell_size, y * cell_size)
			var rect := Rect2(pos, Vector2(cell_size, cell_size))
			
			if ch == '.' or ch == 'E' or ch in ['>', '<', '^', 'v']:
				if (x + y) % 2 == 0:
					draw_rect(rect, Color(0.2, 0.2, 0.2))
				else:
					draw_rect(rect, Color(0.15, 0.15, 0.15))
					
			# Handle both ? and - for dashed boxes
						# Handle both ? and - for dashed boxes
			if ch == '?' or ch == '-':
				draw_dashed_line(pos, pos + Vector2(cell_size, 0), Color.WHITE, 2.0, 4.0)
				draw_dashed_line(pos + Vector2(cell_size, 0), pos + Vector2(cell_size, cell_size), Color.WHITE, 2.0, 4.0)
				draw_dashed_line(pos + Vector2(cell_size, cell_size), pos + Vector2(0, cell_size), Color.WHITE, 2.0, 4.0)
				draw_dashed_line(pos + Vector2(0, cell_size), pos, Color.WHITE, 2.0, 4.0)
				
				# Only draw the question mark if it's ?
				if ch == '?':
					# 1. Move the drawing origin to the center of this specific tile
					# 2. Rotate it by the negative of the node's rotation (-rotation)
					draw_set_transform(pos + Vector2(cell_size/2.0, cell_size/2.0), -rotation, Vector2.ONE)
					
					# 3. Draw the text centered at the new origin
					draw_string(font, Vector2(-cell_size/2.0, font_size * 0.4), "?", HORIZONTAL_ALIGNMENT_CENTER, cell_size, font_size * 1.5, Color.WHITE)
					
					# 4. Reset the transform back to normal for the next tile
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				
			if ch == 'E':
				draw_circle(pos + Vector2(cell_size/2, cell_size/2), cell_size * 0.4, Color.RED)
				
			if ch in ['>', '<', '^', 'v']:
				var center := pos + Vector2(cell_size/2, cell_size/2)
				draw_circle(center, cell_size * 0.4, Color.SKY_BLUE)
				var dir := Vector2.ZERO
				if ch == '>': dir = Vector2.RIGHT
				elif ch == '<': dir = Vector2.LEFT
				elif ch == '^': dir = Vector2.UP
				elif ch == 'v': dir = Vector2.DOWN
				draw_line(center, center + dir * (cell_size * 0.5), Color.WHITE, cell_size * 0.15)
