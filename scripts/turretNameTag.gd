extends Label

var turret_node: Node2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_color_override("font_color", Color.WHITE)
	add_theme_font_size_override("font_size", 24)
	custom_minimum_size = Vector2(60, 30)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _get_drag_data(_at_position: Vector2):
	var preview = Label.new()
	preview.text = text if text != "" else "Turret"
	set_drag_preview(preview)
	return {"type": "turret_ref", "node": turret_node}
