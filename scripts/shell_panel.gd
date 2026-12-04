extends Control
signal program_ready(program)
signal compile_failed(detail: String)
signal instruction_count_changed(used: int, max_lines: int)

## Names the wrapper emits itself; a player function may not reuse them.
const WRAPPER_RESERVED_NAMES := ["run", "scan_enemies", "turret_lookup"]

const GDSCRIPT_KEYWORDS := [
	"and", "as", "await", "break", "class", "class_name", "const", "continue",
	"elif", "else", "enum", "extends", "false", "for", "func", "if", "in", "is",
	"match", "not", "null", "or", "pass", "preload", "return", "self", "signal",
	"static", "super", "true", "var", "void", "while",
]

## Constructs that only make sense at the top of a file, not in a player program.
const DISALLOWED_TOP_LEVEL := [
	"extends", "class_name", "class", "signal", "@export", "@onready", "@tool",
]

const ACTION_METHODS := ["move", "turn", "shoot"]

@onready var turn_manager = get_tree().current_scene.find_child("TurnManager", true, false)
@onready var textEdit = $VBoxContainer/TextEdit

@export var max_instruction_lines := 5  # 0 = unlimited, set per level

var next_letter_index := 0
var pending_turret_node: Node2D = null
var pending_default_name: String = ""
var total_lines_used := 0
var _line_map: Array[int] = []  # generated line index -> player line (1-based), 0 = internal

var _call_regex := RegEx.new()
var _func_header_regex := RegEx.new()
var _loop_header_regex := RegEx.new()
var _if_header_regex := RegEx.new()
var _wall_loop_regex := RegEx.new()
var _identifier_regex := RegEx.new()

func _ready() -> void:
	_compile_regexes()
	program_ready.connect(turn_manager._on_program_ready)
	textEdit.text_changed.connect(_on_text_changed)
	compile_failed.connect(_on_compile_failed)
	$VBoxContainer/HBoxContainer2/runButton.pressed.connect(_on_run_pressed)
	$VBoxContainer/HBoxContainer/moveTemplateButton.pressed.connect(_on_move_pressed)
	$VBoxContainer/HBoxContainer/shootTemplateButton.pressed.connect(_on_shoot_pressed)
	$VBoxContainer/HBoxContainer/turnTemplateButton.pressed.connect(_on_turn_pressed)
	$NamePromptDialog.confirmed.connect(_on_name_prompt_confirmed)
	
	$VBoxContainer/HBoxContainer2/helpButton.pressed.connect(_on_help_button_pressed)
	$VBoxContainer/HBoxContainer2/hintButton.pressed.connect(_on_hint_button_pressed)
	$OverlayLayer/HelpPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/CloseButton.pressed.connect(_on_help_panel_closed)
	$OverlayLayer/HintPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/CloseButton.pressed.connect(_on_hint_panel_closed)
	
	# Hide them on start
	$OverlayLayer/HelpPanel.visible = false
	$OverlayLayer/HintPanel.visible = false
	
	# Connect visibility changed to pause the timer
	$OverlayLayer/HelpPanel.visibility_changed.connect(_on_panel_visibility_changed)
	$OverlayLayer/HintPanel.visibility_changed.connect(_on_panel_visibility_changed)
	
	var level_num = turn_manager.level_number
	

func _compile_regexes() -> void:
	# Exactly one call per line, optionally followed by a trailing comment.
	_call_regex.compile("^(\\t*)([A-Za-z_][A-Za-z0-9_]*(?:\\.[A-Za-z_][A-Za-z0-9_]*)?)\\s*\\(.*\\)\\s*(#.*)?$")
	_func_header_regex.compile("^func\\s+([A-Za-z_][A-Za-z0-9_]*)\\s*\\(")
	_loop_header_regex.compile("^\\s*(for\\s+[A-Za-z_][A-Za-z0-9_]*\\s+in\\s+.+|while\\s+.+):\\s*$")
	_if_header_regex.compile("^\\s*if\\s+.+:\\s*$")
	# A while whose condition asks the turret about the tile in front of it, e.g.
	# "while not A.wall_ahead():". A for-loop counting tiles does not count.
	_wall_loop_regex.compile("^\\s*while\\s+.*wall_ahead\\s*\\(\\s*\\).*:\\s*$")
	_identifier_regex.compile("^[A-Za-z_][A-Za-z0-9_]*$")

# --- template buttons -------------------------------------------------------

func _on_move_pressed() -> void:
	$click.play()
	textEdit.insert_text_at_caret("subject.move(distance)\n")

func _on_turn_pressed() -> void:
	$click.play()
	textEdit.insert_text_at_caret("subject.turn(angle)\n")

func _on_shoot_pressed() -> void:
	$click.play()
	textEdit.insert_text_at_caret("subject.shoot()\n")

# --- run --------------------------------------------------------------------

func _on_run_pressed() -> void:
	$click.play()
	# Wait one frame so the audio engine can process the sound before the heavy compilation starts
	textEdit.clear_highlight()
	await get_tree().process_frame
	
	$VBoxContainer/ErrorLabel.text = ""
	$VBoxContainer/ErrorLabel.visible = false
	turn_manager.get_node("Timer").stop()

	var used_lines := _count_active_lines()
	if max_instruction_lines > 0 and used_lines > max_instruction_lines:
		_report_error("Too many instructions: %d used, the limit is %d." % [used_lines, max_instruction_lines])
		return

	var raw_lines: Array[String] = []
	for line in textEdit.text.split("\n"):
		raw_lines.append(line)

	var lines := _normalize_indentation(raw_lines)

	var turret_names: Array[String] = []
	for turret_name in turn_manager.turret_lookup.keys():
		turret_names.append(str(turret_name))

	var turret_error := _validate_turret_names(turret_names)
	if turret_error != "":
		_report_error(turret_error)
		return

	var func_names := _collect_function_names(lines)
	var func_error := _validate_function_names(func_names, turret_names)
	if func_error != "":
		_report_error(func_error)
		return
	
	var method_error := _validate_method_calls(lines, turret_names)
	if method_error != "":
		_report_error(method_error)
		return
	
	var undef_error := _validate_undefined_turrets(lines, turret_names, func_names)
	if undef_error != "":
		_report_error(undef_error)
		return
	
	var placeholder_error := _validate_placeholders(lines, turret_names, func_names)
	if placeholder_error != "":
		_report_error(placeholder_error)
		return
	
	var empty_arg_error := _validate_empty_args(lines, turret_names)
	if empty_arg_error != "":
		_report_error(empty_arg_error)
		return
	
	var loop_error := _validate_while_loops(lines)
	if loop_error != "":
		_report_error(loop_error)
		return
	
	var split := _split_program(lines)
	if not split["ok"]:
		_report_error(split["error"])
		return

	var built := _build_source(split["blocks"], split["run_items"], turret_names, func_names)
	_line_map = built["line_map"]

	var script := GDScript.new()
	script.source_code = built["code"]
	var err := script.reload()

	if err != OK:
		_report_compile_failure(built["lines"])
		return

	# Assigned, not latched: the requirement must be satisfied by the program that
	# actually finishes the level, not by some earlier one. TurnManager's win check
	# reads these flags after run() returns.
	#turn_manager.player_used_if = _contains_meaningful_if_statement(lines)
	#turn_manager.player_used_loop = _contains_loop(lines)
	#turn_manager.player_used_nested_loop = _contains_nested_loop(lines)
	#turn_manager.player_used_wall_loop = _contains_wall_loop(lines)
	#turn_manager.player_used_function = _functions_are_all_called(lines, func_names)
	#turn_manager.player_used_param_function = _has_param_function(lines)
	#turn_manager.objectives_updated.emit()

	# Assigned with 'or' so once a player uses a construct, it stays true for the level.
	turn_manager.player_used_if = turn_manager.player_used_if or _contains_meaningful_if_statement(lines)
	turn_manager.player_used_loop = turn_manager.player_used_loop or _contains_loop(lines)
	turn_manager.player_used_nested_loop = turn_manager.player_used_nested_loop or _contains_nested_loop(lines)
	turn_manager.player_used_wall_loop = turn_manager.player_used_wall_loop or _contains_wall_loop(lines)
	turn_manager.player_used_function = turn_manager.player_used_function or _functions_are_all_called(lines, func_names)
	turn_manager.player_used_param_function = turn_manager.player_used_param_function or _has_param_function(lines)
	
	# Add the lines just used to the aggregate total
	total_lines_used += used_lines
	instruction_count_changed.emit(total_lines_used, max_instruction_lines)
	
	turn_manager.objectives_updated.emit()
	
	var program = script.new()
	program.highlight_line.connect(textEdit.highlight_line) 
	program_ready.emit(program)

# --- #define ----------------------------------------------------------------

func register_turret_name(turret_node: Node2D) -> void:
	var letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var default_name = letters[next_letter_index % letters.length()]
	next_letter_index += 1
	pending_turret_node = turret_node
	pending_default_name = default_name
	$NamePromptDialog/NameLineEdit.text = default_name
	$NamePromptDialog.popup_centered()

func _on_name_prompt_confirmed() -> void:
	var chosen_name = $NamePromptDialog/NameLineEdit.text.strip_edges()
	if chosen_name == "":
		chosen_name = pending_default_name
	turn_manager.turret_lookup[chosen_name] = pending_turret_node
	pending_turret_node.set_display_name(chosen_name)
	textEdit.insert_text_at_caret("#define turret as %s\n" % chosen_name)
	textEdit.register_variable_name(chosen_name)

# --- line budget ------------------------------------------------------------

func _count_active_lines() -> int:
	var count = 0
	for line in textEdit.text.split("\n"):
		var trimmed = line.strip_edges()
		if trimmed != "" and not trimmed.begins_with("#"):
			count += 1
	return count

func _on_text_changed() -> void:
	instruction_count_changed.emit(total_lines_used + _count_active_lines(), max_instruction_lines)
	$VBoxContainer/ErrorLabel.text = ""
	$VBoxContainer/ErrorLabel.visible = false

# --- indentation ------------------------------------------------------------
#
# Everything downstream (splitting, auto-await, requirement detection) assumes tab
# indentation, so the player's text is normalised once, up front. Leading whitespace
# is the only thing rewritten; string contents are never touched.

func _normalize_indentation(raw: Array[String]) -> Array[String]:
	var space_unit := _detect_space_unit(raw)
	var out: Array[String] = []
	for line in raw:
		out.append(_normalize_line(line, space_unit))
	return out

## Guesses the width of one indent level for players who type spaces instead of tabs.
func _detect_space_unit(raw: Array[String]) -> int:
	var unit := 0
	for line in raw:
		var spaces := 0
		var i := 0
		while i < line.length() and (line[i] == " " or line[i] == "\t"):
			if line[i] == " ":
				spaces += 1
			i += 1
		if spaces > 0 and (unit == 0 or spaces < unit):
			unit = spaces
	return unit if unit > 0 else 4

func _normalize_line(line: String, space_unit: int) -> String:
	var depth := 0
	var pending_spaces := 0
	var i := 0
	while i < line.length():
		var ch := line[i]
		if ch == "\t":
			depth += 1
			pending_spaces = 0
			i += 1
		elif ch == " ":
			pending_spaces += 1
			if pending_spaces >= space_unit:
				depth += 1
				pending_spaces = 0
			i += 1
		else:
			break
	if pending_spaces > 0:
		depth += 1
	return "\t".repeat(depth) + line.substr(i)

func _indent_depth(line: String) -> int:
	var depth := 0
	while depth < line.length() and line[depth] == "\t":
		depth += 1
	return depth

# --- splitting --------------------------------------------------------------

func _collect_function_names(lines: Array[String]) -> Array[String]:
	var names: Array[String] = []
	for line in lines:
		if _indent_depth(line) != 0:
			continue
		var m := _func_header_regex.search(line)
		if m != null:
			names.append(m.get_string(1))
	return names

func _validate_turret_names(names: Array[String]) -> String:
	var seen := {}
	for n in names:
		if _identifier_regex.search(n) == null:
			return "The turret name \"%s\" is not a valid GDScript variable name. Re-#define it using letters, digits and underscores only, and don't start with a digit." % n
		if n in WRAPPER_RESERVED_NAMES or n in GDSCRIPT_KEYWORDS:
			return "The turret name \"%s\" is a reserved word in GDScript. Re-#define it as something else." % n
		if seen.has(n):
			return "Two of your turrets are both called \"%s\". Each name has to be unique." % n
		seen[n] = true
	return ""

func _validate_function_names(names: Array[String], turret_names: Array[String]) -> String:
	var seen := {}
	for n in names:
		if n.begins_with("_"):
			return "The function name \"%s\" starts with an underscore. Those names belong to Godot's own callbacks; pick a normal name." % n
		if n in WRAPPER_RESERVED_NAMES or n in GDSCRIPT_KEYWORDS:
			return "\"%s\" is already taken by the game. Pick a different function name." % n
		if n in turret_names:
			return "Your function \"%s\" has the same name as one of your turrets. Rename one of them." % n
		if seen.has(n):
			return "The function \"%s\" is defined twice." % n
		seen[n] = true
	return ""

func _looks_like_func_header(trimmed: String) -> bool:
	if not trimmed.begins_with("func"):
		return false
	return trimmed.length() == 4 or trimmed[4] == " " or trimmed[4] == "\t"

func _disallowed_construct(trimmed: String) -> String:
	if trimmed.begins_with("static func"):
		return "static func"
	for word in DISALLOWED_TOP_LEVEL:
		if trimmed == word or trimmed.begins_with(word + " ") or trimmed.begins_with(word + "\t"):
			return word
	return ""

## Splits the program into player `func` blocks (class level) and everything else
## (run body). Comments and blank lines never end a block.
func _split_program(lines: Array[String]) -> Dictionary:
	var blocks: Array = []
	var run_items: Array = []
	var current: Dictionary = {}

	for i in lines.size():
		var line: String = lines[i]
		var trimmed: String = line.strip_edges()
		var depth := _indent_depth(line)
		var is_blank := trimmed == ""
		var is_comment := trimmed.begins_with("#")

		if not current.is_empty():
			var nested_header := not is_blank and not is_comment and _looks_like_func_header(trimmed)
			if nested_header:
				return {
					"ok": false,
					"error": "Line %d: a function can't be defined inside another function. Move it to the far left, with no indentation above it." % (i + 1),
				}
			if is_blank or is_comment or depth > 0:
				if not is_blank and not is_comment:
					current["has_statement"] = true
				current["body"].append({"raw": line, "no": i + 1})
				continue
			# A real statement back at column zero closes the function.
			blocks.append(current)
			current = {}

		if _looks_like_func_header(trimmed):
			if depth > 0:
				return {
					"ok": false,
					"error": "Line %d: a function definition has to start at the very left edge. Remove the Tab in front of \"func\"." % (i + 1),
				}
			current = {"header": line, "no": i + 1, "body": [], "has_statement": false}
			continue

		var construct := _disallowed_construct(trimmed)
		if construct != "":
			return {
				"ok": false,
				"error": "Line %d: \"%s\" isn't allowed in your program. Write normal statements and \"func\" definitions only." % [i + 1, construct],
			}

		run_items.append({"raw": line, "no": i + 1})

	if not current.is_empty():
		blocks.append(current)

	for block in blocks:
		if not block["has_statement"]:
			return {
				"ok": false,
				"error": "Line %d: this function has no statements. Indent its body with Tab, right under the \"func\" line." % int(block["no"]),
			}

	return {"ok": true, "blocks": blocks, "run_items": run_items}

# --- emission ---------------------------------------------------------------

func _build_source(blocks: Array, run_items: Array, turret_names: Array[String], func_names: Array[String]) -> Dictionary:
	var out: Array[String] = []
	var map: Array[int] = []

	_emit(out, map, 'extends "res://scripts/playerProgramBase.gd"', 0)
	_emit(out, map, "", 0)

	if turret_names.size() > 0:
		for n in turret_names:
			_emit(out, map, "var %s" % n, 0)
		_emit(out, map, "", 0)

	for block in blocks:
		_emit(out, map, str(block["header"]), int(block["no"]))
		for entry in block["body"]:
			_emit_player_line(out, map, str(entry["raw"]), int(entry["no"]), func_names, 0)
		_emit(out, map, "", 0)

	_emit(out, map, "func run() -> void:", 0)
	for n in turret_names:
		_emit(out, map, "\t%s = turret_lookup[\"%s\"]" % [n, n], 0)

	var trimmed_items := _trim_blank_edges(run_items)
	if trimmed_items.is_empty():
		_emit(out, map, "\tpass", 0)
	for item in trimmed_items:
		_emit_player_line(out, map, str(item["raw"]), int(item["no"]), func_names, 1)

	var packed := PackedStringArray(out)
	return {"code": "\n".join(packed) + "\n", "lines": out, "line_map": map}

func _emit(lines: Array[String], map: Array[int], text: String, player_line: int) -> void:
	lines.append(text)
	map.append(player_line)

## Emits one line of player code, auto-awaited, shifted by `extra_depth` tabs.
func _emit_player_line(lines: Array[String], map: Array[int], raw: String, player_line: int, func_names: Array[String], extra_depth: int) -> void:
	if raw.strip_edges() == "":
		_emit(lines, map, "", player_line)
		return
	var text_lines := _auto_await(raw, func_names, extra_depth, player_line) 
	for text in text_lines:
		_emit(lines, map, text, player_line)

func _trim_blank_edges(items: Array) -> Array:
	var start := 0
	var end := items.size()
	while start < end and str(items[start]["raw"]).strip_edges() == "":
		start += 1
	while end > start and str(items[end - 1]["raw"]).strip_edges() == "":
		end -= 1
	var out: Array = []
	for i in range(start, end):
		out.append(items[i])
	return out

## Inserts `await` in front of turret actions and calls to the player's own
## functions, so each action finishes before the next line runs. Lines holding
## more than a single call (assignments, conditions) are left alone on purpose.
func _auto_await(line: String, func_names: Array[String], extra_depth: int, player_line: int) -> Array[String]:
	var m := _call_regex.search(line)
	if m == null:
		return ["\t".repeat(extra_depth) + line]

	var indent := m.get_string(1)
	var callee := m.get_string(2)
	if callee.begins_with("await"):
		return ["\t".repeat(extra_depth) + line]

	var should_await := false
	var parts := callee.split(".")
	if parts.size() == 2 and parts[1] in ACTION_METHODS:
		should_await = true
	elif parts.size() == 1 and parts[0] in func_names:
		should_await = true

	if not should_await:
		return ["\t".repeat(extra_depth) + line]

	var total_indent := "\t".repeat(extra_depth) + indent
	return [
		total_indent + "if PlayerProgramBase.total_actions >= PlayerProgramBase.MAX_ACTIONS:",
		total_indent + "\treturn",
		total_indent + "highlight_line.emit(%d)" % player_line, # NEW: Inject the signal
		total_indent + "await " + line.substr(indent.length())
	]

# --- requirement detection --------------------------------------------------

## True when there is an if-statement with a block, AND the condition actually
## checks something that isn't a literal (like `if true:` or `if 1 == 1:`).
func _contains_meaningful_if_statement(lines: Array[String]) -> bool:
	for i in lines.size():
		if _if_header_regex.search(lines[i]) == null:
			continue
			
		var base := _indent_depth(lines[i])
		var j := i + 1
		var has_block := false
		while j < lines.size():
			var next_trimmed := lines[j].strip_edges()
			if next_trimmed == "" or next_trimmed.begins_with("#"):
				j += 1
				continue
			if _indent_depth(lines[j]) > base:
				has_block = true
			break
			
		if not has_block:
			continue
			
		# Extract the condition between "if " and ":"
		var m := _if_header_regex.search(lines[i])
		if m != null:
			var condition := m.get_string().strip_edges()
			condition = condition.substr(2, condition.length() - 3).strip_edges() # removes "if " and ":"
			if _condition_is_meaningful(condition):
				return true
	return false

## Checks if the condition contains at least one variable or function call.
func _condition_is_meaningful(cond: String) -> bool:
	# Replace operators and brackets with spaces to isolate words
	var cleaned := cond.replace("(", " ").replace(")", " ").replace("=", " ").replace("!", " ").replace("<", " ").replace(">", " ").replace("+", " ").replace("-", " ").replace("*", " ").replace("/", " ").replace("%", " ").replace("&", " ").replace("|", " ")
	
	# Split into words
	for word in cleaned.split(" "):
		var w := word.strip_edges()
		if w == "":
			continue
		if w.is_valid_int() or w.is_valid_float():
			continue
		if w in ["true", "false", "and", "or", "not", "null"]:
			continue
		if "\"" in w or "'" in w:
			continue # It's a string literal
		return true # Found a variable or function name!
		
	return false
	
func _contains_loop(lines: Array[String]) -> bool:
	for line in lines:
		if _loop_header_regex.search(line) != null:
			return true
	return false

## The L6 construct: a while loop whose stop condition reads the tile ahead of the
## turret, so the same program works in corridors of different lengths.
func _contains_wall_loop(lines: Array[String]) -> bool:
	for line in lines:
		if _wall_loop_regex.search(line) != null:
			return true
	return false

## A loop counts as nested only when it sits inside another loop that is still
## open. Comparing against every loop seen so far would treat a function's loop
## followed by a top-level loop as nested.
func _contains_nested_loop(lines: Array[String]) -> bool:
	var open_loop_depths: Array[int] = []
	for line in lines:
		var trimmed := line.strip_edges()
		if trimmed == "" or trimmed.begins_with("#"):
			continue
		var depth := _indent_depth(line)
		while not open_loop_depths.is_empty() and depth <= open_loop_depths[open_loop_depths.size() - 1]:
			open_loop_depths.pop_back()
		if _loop_header_regex.search(line) != null:
			if not open_loop_depths.is_empty():
				return true
			open_loop_depths.append(depth)
	return false

## True when the player defined at least one function and every function they
## defined is called somewhere other than its own header line. Defining a helper
## and never calling it does not count.
func _functions_are_all_called(lines: Array[String], func_names: Array[String]) -> bool:
	if func_names.is_empty():
		return false
	var called := {}
	for line in lines:
		var trimmed := line.strip_edges()
		if trimmed == "" or trimmed.begins_with("#") or _looks_like_func_header(trimmed):
			continue
		for n in func_names:
			# Matches "n(" as a real call, not "n =" or "n.x".
			var needle := n + "("
			var idx := trimmed.find(needle)
			while idx != -1:
				var before_ok := idx == 0 or not _is_identifier_char(trimmed[idx - 1])
				if before_ok:
					called[n] = true
					break
				idx = trimmed.find(needle, idx + 1)
	for n in func_names:
		if not called.has(n):
			return false
	return true

## True when at least one function header has a non-empty argument list.
func _has_param_function(lines: Array[String]) -> bool:
	for line in lines:
		if _indent_depth(line) != 0:
			continue
		var trimmed := line.strip_edges()
		if not _looks_like_func_header(trimmed):
			continue
		var open := trimmed.find("(")
		var close := trimmed.rfind(")")
		if open == -1 or close == -1 or close <= open + 1:
			continue
		var args := trimmed.substr(open + 1, close - open - 1).strip_edges()
		if args != "":
			return true
	return false

func _is_identifier_char(ch: String) -> bool:
	return (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_"

func _validate_while_loops(lines: Array[String]) -> String:
	var while_regex := RegEx.new()
	while_regex.compile("^\\s*while\\s+(.+):\\s*$")
	for i in lines.size():
		var m := while_regex.search(lines[i])
		if m != null:
			var cond := m.get_string(1)
			if not _condition_is_meaningful(cond):
				return "Line %d: the while loop condition does nothing. It must check a variable or a turret (like A.wall_ahead())." % (i + 1)
			
			var base_indent := _indent_depth(lines[i])
			var j := i + 1
			var has_action := false
			while j < lines.size():
				var trimmed := lines[j].strip_edges()
				if trimmed == "":
					j += 1
					continue
				if _indent_depth(lines[j]) <= base_indent:
					break
				# ONLY allow lines that are actual game commands
				if "(" in trimmed and not trimmed.begins_with("#"):
					for action in ["move", "turn", "shoot", "scan_enemies", "wall_ahead", "await"]:
						if action in trimmed:
							has_action = true
							break
				j += 1
				
			if not has_action:
				return "Line %d: this while loop has no actions inside it. Add a move, turn, shoot, or function call so the game doesn't freeze." % (i + 1)
	return ""

func _on_compile_failed(detail: String) -> void:
	$VBoxContainer/ErrorLabel.text = detail
	$VBoxContainer/ErrorLabel.visible = true

func _validate_undefined_turrets(lines: Array[String], turret_names: Array[String], func_names: Array[String]) -> String:
	for i in lines.size():
		var line := lines[i]
		if line.strip_edges().begins_with("#"): continue
		
		var m := _call_regex.search(line)
		if m != null:
			var callee := m.get_string(2)
			var parts := callee.split(".")
			if parts.size() == 2:
				var prefix := parts[0]
				# If the prefix (e.g., "b") isn't a turret name, a function, or a built-in class
				if prefix not in turret_names and prefix not in func_names and prefix not in ["PlayerProgramBase", "Engine", "self"]:
					return "Baris %d: Turret '%s' belum didefinisikan. Apakah Anda sudah menyeret turret ke panel shell dan memberinya nama?" % [i + 1, prefix]
	return ""

func _validate_placeholders(lines: Array[String], turret_names: Array[String], func_names: Array[String]) -> String:
	for i in lines.size():
		var line := lines[i]
		if line.strip_edges().begins_with("#"): continue
		
		# Catch the most common template mistakes
		if "angle" in line and not "var angle" in line:
			return "Line %d: 'angle' is not a number. Replace 'angle' with a real number, like A.turn(90)." % (i + 1)
		if "distance" in line and not "var distance" in line:
			return "Line %d: 'distance' is not a number. Replace 'distance' with a real number, like A.move(3)." % (i + 1)
		if "subject" in line:
			return "Line %d: 'subject' is not a real turret. Replace 'subject' with the name you gave your turret (e.g., A)." % (i + 1)
			
	return ""

func _validate_empty_args(lines: Array[String], turret_names: Array[String]) -> String:
	for i in lines.size():
		var line := lines[i].strip_edges()
		if line.begins_with("#"): continue
		
		for t_name in turret_names:
			var regex := RegEx.new()
			# Matches "A.move()" or "A.turn()" with optional spaces inside the parentheses
			regex.compile("\\b" + t_name + "\\.(move|turn)\\s*\\(\\s*\\)")
			var match = regex.search(line)
			
			if match != null:
				var method_name := match.get_string(1)
				return "Baris %d: aksi '%s' membutuhkan angka di dalam tanda kurung. Coba tambahkan angka, seperti %s.%s(1)." % [i + 1, method_name, t_name, method_name]
				
	return ""

## Checks if the player typed A.mov() instead of A.move()
func _validate_method_calls(lines: Array[String], turret_names: Array[String]) -> String:
	var allowed_methods := ["move", "turn", "shoot", "wall_ahead", "scan_enemies"]
	for i in lines.size():
		var line := lines[i].strip_edges()
		if line.begins_with("#"):
			continue
			
		for t_name in turret_names:
			var regex := RegEx.new()
			# \b ensures we match the exact turret name (e.g., "A." and not "Alpha.")
			regex.compile("\\b" + t_name + "\\.([A-Za-z_][A-Za-z0-9_]*)\\s*\\(")
			var matches := regex.search_all(line)
			
			for m in matches:
				var method := m.get_string(1)
				if method not in allowed_methods:
					return "Baris %d: turret '%s' tidak memiliki aksi bernama '%s'. Coba 'move', 'turn', 'shoot', atau 'wall_ahead'." % [i + 1, t_name, method]
	return ""

# --- reporting --------------------------------------------------------------

func _report_error(message: String) -> void:
	print("[#define] " + message)
	compile_failed.emit(message)
	
	if turn_manager and turn_manager.currentPhase == turn_manager.Phase.Interact:
		turn_manager.get_node("Timer").start()


func _report_compile_failure(code_lines: Array[String]) -> void:
	_report_error("Your program did not compile. Recheck your spelling, incorrect indentation, or syntax errors.")

func _on_exit_button_pressed() -> void:
	$click.play()
	await get_tree().create_timer(0.1).timeout
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_reset_button_pressed() -> void:
	$specialClick.play()
	await get_tree().create_timer(0.1).timeout
	get_tree().reload_current_scene()

func _on_help_button_pressed() -> void:
	$specialClick.play()
	$OverlayLayer/HelpPanel.visible = true

func _on_hint_button_pressed() -> void:
	$specialClick.play()
	
	var brief = get_tree().current_scene.find_child("LevelBrief", true, false)
	if brief and brief.hint != "":
		var hint_label = $OverlayLayer/HintPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HintText
		if hint_label:
			hint_label.text = brief.hint
	
		var hint_img = $OverlayLayer/HintPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HintImage
		if hint_img:
			hint_img.texture = brief.hint_image
			# Hide the image if the texture is empty
			hint_img.visible = (brief.hint_image != null)
	
	$OverlayLayer/HintPanel.visible = true

func _on_help_panel_closed() -> void:
	$click.play()
	$OverlayLayer/HelpPanel.visible = false

func _on_hint_panel_closed() -> void:
	$click.play()
	$OverlayLayer/HintPanel.visible = false

func _on_panel_visibility_changed() -> void:
	if not turn_manager: return
	var timer = turn_manager.get_node("Timer")
	if not timer: return
	
	# Pause the timer if EITHER panel is visible
	if $OverlayLayer/HelpPanel.visible or $OverlayLayer/HintPanel.visible:
		timer.paused = true
	else:
		timer.paused = false
