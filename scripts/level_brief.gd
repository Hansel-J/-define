extends VBoxContainer

@export var title: String = "Level Title"
@export_multiline var statement: String = ""
@export var diagram_rows: PackedStringArray
@export var example_rows: PackedStringArray
@export var example_caption: String = ""
@export_multiline var hint: String = ""
@export var hint_image: Texture2D

@onready var title_label = $MarginContainer/VBoxContainer/TitleLabel
@onready var statement_label = $MarginContainer/VBoxContainer/ScrollContainer/StatementLabel
@onready var diagram_node = $MarginContainer/VBoxContainer/Diagram
@onready var example_node = $MarginContainer/VBoxContainer/ExampleDiagram
@onready var example_caption_label = $MarginContainer/VBoxContainer/ExampleCaption

func _ready() -> void:
	title_label.text = title
	statement_label.text = statement
	
	diagram_node.set_rows(diagram_rows)
	example_node.set_rows(example_rows)
	
	example_caption_label.text = example_caption
	example_caption_label.visible = not example_caption.is_empty()
	example_node.visible = not example_rows.is_empty()
	
	var hint_dialog = get_tree().current_scene.find_child("HintDialog", true, false)
	if hint_dialog and hint != "":
		hint_dialog.get_node("HintText").text = hint
	
	# Wait for layout to calculate so the diagram sizes correctly
	await get_tree().process_frame
	diagram_node.queue_redraw()
	example_node.queue_redraw()
