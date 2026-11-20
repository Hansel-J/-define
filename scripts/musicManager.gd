extends Node

# Replace the paths below with your actual file names!
# Look in your FileSystem to get the exact spelling.
var menu_music: AudioStream = preload("res://assets/audio/syouki_takahashi-aqua-temple-189227 Menu_music.ogg") 
var level_music: AudioStream = preload("res://assets/audio/databend-liquid-dnb-jungle-gaming-549761 level music.ogg")

@export var fade_duration: float = 2.5 

var menu_player: AudioStreamPlayer
var level_player: AudioStreamPlayer
var current_tween: Tween

func _ready() -> void:
	# Setup Menu Player
	menu_player = AudioStreamPlayer.new()
	menu_player.bus = "Menu music"
	menu_player.stream = menu_music
	menu_player.volume_db = -80.0 # Start silent
	add_child(menu_player)
	
	# Setup Level Player
	level_player = AudioStreamPlayer.new()
	level_player.bus = "Level music"
	level_player.stream = level_music
	level_player.volume_db = -80.0 # Start silent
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
		_crossfade(menu_player, level_player)
	elif "level" in path:
		_crossfade(level_player, menu_player)

## Fades in the target player and fades out the other
func _crossfade(target_player: AudioStreamPlayer, other_player: AudioStreamPlayer) -> void:
	# If the target is already playing at full volume (0.0 dB), do nothing
	if target_player.playing and target_player.volume_db >= -1.0:
		return
		
	if current_tween and current_tween.is_valid():
		current_tween.kill()
		
	if not target_player.playing:
		target_player.volume_db = -80.0
		target_player.play()
		
	current_tween = create_tween()
	current_tween.set_parallel(true)
	
	# Fade IN the new track to 0.0 dB (The bus handles the actual final volume)
	current_tween.tween_property(target_player, "volume_db", 0.0, fade_duration)
	
	# Fade OUT the old track
	if other_player.playing:
		current_tween.tween_property(other_player, "volume_db", -80.0, fade_duration)
		current_tween.chain().tween_callback(other_player.stop)
