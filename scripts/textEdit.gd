extends TextEdit

func _can_drop_data(_at_position: Vector2, data) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data.get("type") == "turret_ref"

func _drop_data(_at_position: Vector2, data) -> void:
	var turret_node = data.get("node")
	if turret_node == null:
		return
	get_parent().register_turret_name(turret_node)
