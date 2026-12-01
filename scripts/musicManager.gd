extends Node

var menu_music: AudioStream = preload("res://assets/audio/syouki_takahashi-aqua-temple-189227 Menu_music.ogg") 
var level_music: AudioStream = preload("res://assets/audio/databend-liquid-dnb-jungle-gaming-549761 level music.ogg")

@export var fade_duration: float = 2.5 

var menu_player: AudioStreamPlayer
var level_player: AudioStreamPlayer
var current_tween: Tween

func _ready() -> void:
	menu_player = AudioStreamPlayer.new()
	menu_player.bus = "Music"
	menu_player.stream = menu_music
	add_child(menu_player)
	
	level_player = AudioStreamPlayer.new()
	level_player.bus = "Music"
	level_player.stream = level_music
	add_child(level_player)
	
	get_tree().tree_changed.connect(_on_tree_changed)
	await get_tree().process_frame
	_update_music()

func _on_tree_changed() -> void:
	if not is_inside_tree(): return
	await get_tree().process_frame
	_update_music()

func _update_music() -> void:
	var current_scene = get_tree().current_scene
	if not current_scene: return
	var path = current_scene.scene_file_path
	if path == "": return
	
	if "game.tscn" in path or "level_select.tscn" in path:
		_crossfade(menu_player, -10.6, level_player) # Pass manual tuning here
	elif "level" in path:
		_crossfade(level_player, -20.9, menu_player) # Pass manual tuning here

func _crossfade(target_player: AudioStreamPlayer, target_db: float, other_player: AudioStreamPlayer) -> void:
	# If already playing at the correct volume, do nothing
	if target_player.playing and is_equal_approx(target_player.volume_db, target_db):
		return
		
	if current_tween and current_tween.is_valid():
		current_tween.kill()
		
	if not target_player.playing:
		target_player.volume_db = -80.0
		target_player.play()
		
	current_tween = create_tween()
	current_tween.set_parallel(true)
	
	# Fade to the MANUAL tuning dB, not 0.0!
	current_tween.tween_property(target_player, "volume_db", target_db, fade_duration)
	
	if other_player.playing:
		current_tween.tween_property(other_player, "volume_db", -80.0, fade_duration)
		current_tween.chain().tween_callback(other_player.stop)
