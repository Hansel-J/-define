extends Control

@export var turret_node: Node2D

func _get_drag_data(at_position: Vector2):
	var preview = Label.new()
	preview.text = "Turret"
	set_drag_preview(preview)
	return {"type": "turret_ref", "node": turret_node}
