extends Control

@export var rows: PackedStringArray = []
var cell_size := 32.0
var _draw_origin := Vector2.ZERO

func _ready() -> void:
	custom_minimum_size.y = rows.size() * 32.0
	custom_minimum_size.x = 300

func set_rows(new_rows: PackedStringArray) -> void:
	rows = new_rows
	custom_minimum_size.y = rows.size() * 32.0
	queue_redraw()

func _draw() -> void:
	if rows.is_empty(): return
	
	var max_cols := 0
	for r in rows:
		if r.length() > max_cols: max_cols = r.length()
	
	# Auto-fit cell size based on width
	var avail_width := size.x
	cell_size = min(40.0, avail_width / max_cols)
	
	var grid_w := max_cols * cell_size
	var grid_h := rows.size() * cell_size
	_draw_origin = Vector2((size.x - grid_w) / 2.0, (size.y - grid_h) / 2.0)

	var font := ThemeDB.fallback_font
	var font_size := int(cell_size * 0.6)

	for y in rows.size():
		var row := rows[y]
		for x in row.length():
			var ch := row[x]
			var pos := _draw_origin + Vector2(x * cell_size, y * cell_size)
			var rect := Rect2(pos, Vector2(cell_size, cell_size))
			
			# Floor checkerboard
			if ch == '.' or ch == 'E' or ch in ['>', '<', '^', 'v']:
				if (x + y) % 2 == 0:
					draw_rect(rect, Color(0.2, 0.2, 0.2))
				else:
					draw_rect(rect, Color(0.15, 0.15, 0.15))
					
			if ch == '?':
				# Dashed outline
				draw_dashed_line(pos, pos + Vector2(cell_size, 0), Color.WHITE, 1.0, 4.0)
				draw_dashed_line(pos + Vector2(cell_size, 0), pos + Vector2(cell_size, cell_size), Color.WHITE, 1.0, 4.0)
				draw_dashed_line(pos + Vector2(cell_size, cell_size), pos + Vector2(0, cell_size), Color.WHITE, 1.0, 4.0)
				draw_dashed_line(pos + Vector2(0, cell_size), pos, Color.WHITE, 1.0, 4.0)
				draw_string(font, pos + Vector2(cell_size*0.25, cell_size*0.75), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size * 1.5, Color.WHITE)
				
			if ch == 'E':
				draw_circle(pos + Vector2(cell_size/2, cell_size/2), cell_size * 0.4, Color.RED)
				
			if ch in ['>', '<', '^', 'v']:
				var center := pos + Vector2(cell_size/2, cell_size/2)
				draw_circle(center, cell_size * 0.4, Color.SKY_BLUE)
				# Draw barrel
				var dir := Vector2.ZERO
				if ch == '>': dir = Vector2.RIGHT
				elif ch == '<': dir = Vector2.LEFT
				elif ch == '^': dir = Vector2.UP
				elif ch == 'v': dir = Vector2.DOWN
				draw_line(center, center + dir * (cell_size * 0.5), Color.WHITE, cell_size * 0.15)
