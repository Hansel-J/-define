extends Node2D

@export var rows: PackedStringArray = []
var cell_size := 64.0
var _draw_origin := Vector2.ZERO

func _ready() -> void:
	var map = get_tree().current_scene.find_child("Layer0", true, false)
	if map and map is CanvasItem:
		map.visible = false
		
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is CanvasItem:
			e.visible = false
			
	var turret = get_tree().current_scene.find_child("Turret", true, false)
	if turret:
		global_position = turret.global_position
		
	queue_redraw()

func set_rows(new_rows: PackedStringArray) -> void:
	rows = new_rows
	queue_redraw()

func _draw() -> void:
	if rows.is_empty(): return
	
	var max_cols := 0
	for r in rows:
		if r.length() > max_cols: max_cols = r.length()
	
	var padded_rows: Array[String] = []
	for r in rows:
		var padded = r + " ".repeat(max_cols - r.length())
		padded_rows.append(padded)
		
	var floor_grid: Array = []
	for r in padded_rows:
		var row_floats: Array[bool] = []
		for i in range(r.length()):
			var c = r[i]
			var is_floor = (c == "." or c == "E" or c in [">", "<", "^", "v", "?", "-"])
			row_floats.append(is_floor)
		floor_grid.append(row_floats)
	
	_draw_origin = Vector2(-cell_size / 2.0, -cell_size / 2.0)

	var font := ThemeDB.fallback_font
	var font_size := int(cell_size * 0.6)
	
	# PASS 1: Draw Backgrounds
	for y in padded_rows.size():
		for x in padded_rows[y].length():
			if floor_grid[y][x]:
				var pos := _draw_origin + Vector2(x * cell_size, y * cell_size)
				var rect := Rect2(pos, Vector2(cell_size, cell_size))
				if (x + y) % 2 == 0:
					draw_rect(rect, Color(0.2, 0.2, 0.2))
				else:
					draw_rect(rect, Color(0.15, 0.15, 0.15))

	# PASS 2: Draw Full Dashed Borders (4 per tile)
	for y in padded_rows.size():
		for x in padded_rows[y].length():
			if not floor_grid[y][x]: continue
			
			var pos := _draw_origin + Vector2(x * cell_size, y * cell_size)
			var p_tr = pos + Vector2(cell_size, 0)
			var p_bl = pos + Vector2(0, cell_size)
			var p_br = pos + Vector2(cell_size, cell_size)
			
			# Draw all 4 borders for every tile
			draw_dashed_line(pos, p_tr, Color("#94A3B8"), 2.0, 4.0) # Top
			draw_dashed_line(p_tr, p_br, Color("#94A3B8"), 2.0, 4.0) # Right
			draw_dashed_line(p_bl, p_br, Color("#94A3B8"), 2.0, 4.0) # Bottom
			draw_dashed_line(pos, p_bl, Color("#94A3B8"), 2.0, 4.0) # Left

	# PASS 3: Draw Text and Icons
	for y in padded_rows.size():
		for x in padded_rows[y].length():
			var ch := padded_rows[y][x]
			var pos := _draw_origin + Vector2(x * cell_size, y * cell_size)
			
			if ch == '?':
				draw_set_transform_matrix(Transform2D.IDENTITY)
				draw_set_transform(pos + Vector2(cell_size/2.0, cell_size/2.0), -rotation, Vector2.ONE)
				draw_string(font, Vector2(-cell_size/2.0, font_size * 0.4), "?", HORIZONTAL_ALIGNMENT_CENTER, cell_size, font_size * 1.5, Color("#94A3B8"))
				draw_set_transform_matrix(Transform2D.IDENTITY)
				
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
				draw_line(center, center + dir * (cell_size * 0.5), Color("#94A3B8"), cell_size * 0.15)
