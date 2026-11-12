extends Camera2D

@export var zoom_speed := 0.1
@export var zoom_min := 0.3
@export var zoom_max := 2.0

var is_dragging := false
var drag_start := Vector2.ZERO
var initial_position := Vector2.ZERO
var initial_zoom := Vector2.ONE

func _ready() -> void:
	# Store the starting position and zoom so we can reset to it later
	initial_position = global_position
	initial_zoom = zoom

func _unhandled_input(event: InputEvent) -> void:
	# Reset camera with R key or Home key
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_R or event.keycode == KEY_HOME:
			global_position = initial_position
			zoom = initial_zoom
			return

	# Zooming with Mouse Wheel (Inverted)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			var new_zoom = zoom.x + zoom_speed
			if new_zoom <= zoom_max:
				zoom = Vector2(new_zoom, new_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			var new_zoom = zoom.x - zoom_speed
			if new_zoom >= zoom_min:
				zoom = Vector2(new_zoom, new_zoom)
				
		# Panning with Right or Middle Mouse Button
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			is_dragging = event.pressed
			if is_dragging:
				drag_start = event.position
				
	# Handle the mouse drag motion
	elif event is InputEventMouseMotion and is_dragging:
		var delta = event.position - drag_start
		# Divide by zoom so panning speed matches the zoom level
		position -= delta / zoom.x
		drag_start = event.position

func set_home_position(new_pos: Vector2, new_zoom: Vector2) -> void:
	initial_position = new_pos
	initial_zoom = new_zoom
	global_position = new_pos
	zoom = new_zoom
