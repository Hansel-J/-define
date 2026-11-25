extends CodeEdit

@export var keyword_color: Color = Color("c9a0f5")   # pale purple
@export var variable_color: Color = Color("89cff0")  # baby blue
@export var number_color: Color = Color("f5deb3")
@export var function_color: Color = Color("f5a9a9")
@export var symbol_color: Color = Color("cccccc")
@export var default_text_color: Color = Color("f8fafc")

var highlighter := CodeHighlighter.new()

func _ready() -> void:
	syntax_highlighter = highlighter
	highlighter.number_color = number_color
	highlighter.symbol_color = symbol_color
	highlighter.function_color = function_color
	add_theme_color_override("font_color", default_text_color)
	
	# Ensure text after a dot is readable instead of black
	highlighter.member_variable_color = default_text_color
	
	# Set colors for specific syntax types
	highlighter.number_color = number_color
	highlighter.symbol_color = symbol_color
	highlighter.function_color = function_color
	
	var keywords = ["if", "else", "elif", "for", "in", "while", "var", "func", "return", "and", "or", "not", "true", "false"]
	for kw in keywords:
		highlighter.add_keyword_color(kw, keyword_color)

func register_variable_name(var_name: String) -> void:
	highlighter.add_member_keyword_color(var_name, variable_color)

func _can_drop_data(_at_position: Vector2, data) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data.get("type") == "turret_ref"

func _drop_data(_at_position: Vector2, data) -> void:
	var turret_node = data.get("node")
	if turret_node == null:
		return
	get_parent().get_parent().register_turret_name(turret_node)

var current_highlight := -1

func highlight_line(line_num: int) -> void:
	# Clear previous highlight
	if current_highlight != -1:
		set_line_background_color(current_highlight, Color(0, 0, 0, 0)) # Transparent
		
	# Apply new highlight (CodeEdit uses 0-based index, our code is 1-based)
	current_highlight = line_num - 1
	
	if current_highlight >= 0 and current_highlight < get_line_count():
		# A soft yellow highlight to match the "cheerful" UI theory
		set_line_background_color(current_highlight, Color(1.0, 0.8, 0.2, 0.3)) 
		
		# Scroll to the line so the player can always see it
		scroll_vertical = current_highlight * get_line_height()
		set_caret_line(current_highlight)

func clear_highlight() -> void:
	if current_highlight != -1 and current_highlight < get_line_count():
		set_line_background_color(current_highlight, Color(0, 0, 0, 0))
		current_highlight = -1
