extends Node

## Audio Manager - Singleton
## 
## Centralized audio system for managing music, SFX, and ambient sounds.
## Supports volume control, fading, and audio state persistence.

signal music_changed(track_name: String)
signal sfx_played(sfx_name: String)
signal volume_changed(bus_name: String, volume: float)

# Audio bus indices (must match project.godot settings)
const BUS_MASTER := 0
const BUS_MUSIC := 1
const BUS_SFX := 2
const BUS_AMBIENT := 3
const BUS_VOICE := 4

# Current state
var current_music_track: String = ""
var is_music_playing: bool = false
var is_muted: bool = false
var previous_volumes: Dictionary = {}

# Audio library (to be populated with actual resources)
var music_library: Dictionary = {}
var sfx_library: Dictionary = {}
var ambient_library: Dictionary = {}

func _ready() -> void:
	_initialize_audio_buses()
	_load_audio_libraries()

func _initialize_audio_buses() -> void:
	# Set default volumes (in dB)
	set_volume(BUS_MUSIC, -10.0)
	set_volume(BUS_SFX, -5.0)
	set_volume(BUS_AMBIENT, -15.0)
	set_volume(BUS_VOICE, -3.0)
	
	# Store default volumes
	for bus_idx in range(AudioServer.bus_count):
		var bus_name = AudioServer.get_bus_name(bus_idx)
		previous_volumes[bus_name] = AudioServer.get_bus_volume_db(bus_idx)

func _load_audio_libraries() -> void:
	# Placeholder for loading audio resources
	# In production, these would be preloaded or loaded on-demand
	print("[AudioManager] Audio libraries initialized.")
	
	# Example structure:
	# music_library = {
	# 	"main_theme": preload("res://assets/audio/music/main_theme.ogg"),
	# 	"combat_theme": preload("res://assets/audio/music/combat_theme.ogg"),
	# 	"exploration_ambient": preload("res://assets/audio/music/exploration.ogg")
	# }
	#
	# sfx_library = {
	# 	"ui_click": preload("res://assets/audio/sfx/ui_click.wav"),
	# 	"sword_swing": preload("res://assets/audio/sfx/sword_swing.wav"),
	# 	"spell_cast": preload("res://assets/audio/sfx/spell_cast.wav")
	# }
	#
	# ambient_library = {
	# 	"forest": preload("res://assets/audio/ambient/forest.ogg"),
	# 	"cave": preload("res://assets/audio/ambient/cave.ogg"),
	# 	"city": preload("res://assets/audio/ambient/city.ogg")
	# }

func play_music(track_name: String, fade_in_time: float = 1.0) -> void:
	if track_name == current_music_track and is_music_playing:
		return
	
	stop_music(fade_in_time / 2.0)
	
	if not music_library.has(track_name):
		print("[AudioManager] Music track not found: ", track_name)
		return
	
	var stream = music_library[track_name]
	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = AudioServer.get_bus_name(BUS_MUSIC)
	player.volume_db = -80.0  # Start silent for fade-in
	add_child(player)
	
	player.play()
	current_music_track = track_name
	is_music_playing = true
	
	# Fade in
	var tween = create_tween()
	tween.tween_property(player, "volume_db", AudioServer.get_bus_volume_db(BUS_MUSIC), fade_in_time)
	
	music_changed.emit(track_name)
	print("[AudioManager] Playing music: ", track_name)

func stop_music(fade_out_time: float = 1.0) -> void:
	if not is_music_playing:
		return
	
	for child in get_children():
		if child is AudioStreamPlayer and child.bus == AudioServer.get_bus_name(BUS_MUSIC):
			var tween = create_tween()
			tween.tween_property(child, "volume_db", -80.0, fade_out_time)
			await tween.finished
			child.stop()
			child.queue_free()
	
	is_music_playing = false
	current_music_track = ""
	print("[AudioManager] Music stopped.")

func pause_music() -> void:
	for child in get_children():
		if child is AudioStreamPlayer and child.bus == AudioServer.get_bus_name(BUS_MUSIC):
			child.stream_paused = true
	is_music_playing = false

func resume_music() -> void:
	for child in get_children():
		if child is AudioStreamPlayer and child.bus == AudioServer.get_bus_name(BUS_MUSIC):
			child.stream_paused = false
	is_music_playing = true

func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not sfx_library.has(sfx_name):
		print("[AudioManager] SFX not found: ", sfx_name)
		return
	
	var stream = sfx_library[sfx_name]
	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = AudioServer.get_bus_name(BUS_SFX)
	player.volume_db = volume_db
	player.pitch_scale = pitch
	add_child(player)
	
	player.play()
	sfx_played.emit(sfx_name)
	
	# Auto-clean after playback
	player.finished.connect(func(): player.queue_free())

func play_ambient(ambient_name: String, fade_in_time: float = 2.0) -> void:
	if not ambient_library.has(ambient_name):
		print("[AudioManager] Ambient sound not found: ", ambient_name)
		return
	
	# Stop current ambient
	stop_ambient(fade_in_time / 2.0)
	
	var stream = ambient_library[ambient_name]
	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = AudioServer.get_bus_name(BUS_AMBIENT)
	player.volume_db = -80.0  # Start silent
	player.loop = true
	add_child(player)
	
	player.play()
	
	# Fade in
	var tween = create_tween()
	tween.tween_property(player, "volume_db", AudioServer.get_bus_volume_db(BUS_AMBIENT), fade_in_time)
	
	print("[AudioManager] Playing ambient: ", ambient_name)

func stop_ambient(fade_out_time: float = 1.0) -> void:
	for child in get_children():
		if child is AudioStreamPlayer and child.bus == AudioServer.get_bus_name(BUS_AMBIENT):
			var tween = create_tween()
			tween.tween_property(child, "volume_db", -80.0, fade_out_time)
			await tween.finished
			child.stop()
			child.queue_free()
	
	print("[AudioManager] Ambient stopped.")

func set_volume(bus_index: int, volume_db: float) -> void:
	if bus_index < 0 or bus_index >= AudioServer.bus_count:
		return
	
	AudioServer.set_bus_volume_db(bus_index, volume_db)
	var bus_name = AudioServer.get_bus_name(bus_index)
	volume_changed.emit(bus_name, volume_db)
	
	print("[AudioManager] Volume set for %s: %.2f dB" % [bus_name, volume_db])

func get_volume(bus_index: int) -> float:
	if bus_index < 0 or bus_index >= AudioServer.bus_count:
		return -80.0
	return AudioServer.get_bus_volume_db(bus_index)

func set_master_volume(volume_db: float) -> void:
	set_volume(BUS_MASTER, volume_db)

func set_music_volume(volume_db: float) -> void:
	set_volume(BUS_MUSIC, volume_db)

func set_sfx_volume(volume_db: float) -> void:
	set_volume(BUS_SFX, volume_db)

func set_ambient_volume(volume_db: float) -> void:
	set_volume(BUS_AMBIENT, volume_db)

func set_voice_volume(volume_db: float) -> void:
	set_volume(BUS_VOICE, volume_db)

func toggle_mute() -> void:
	is_muted = !is_muted
	
	if is_muted:
		# Store current volumes and mute all
		for bus_idx in range(AudioServer.bus_count):
			var bus_name = AudioServer.get_bus_name(bus_idx)
			previous_volumes[bus_name] = AudioServer.get_bus_volume_db(bus_idx)
			AudioServer.set_bus_volume_db(bus_idx, -80.0)
	else:
		# Restore previous volumes
		for bus_idx in range(AudioServer.bus_count):
			var bus_name = AudioServer.get_bus_name(bus_idx)
			if previous_volumes.has(bus_name):
				AudioServer.set_bus_volume_db(bus_idx, previous_volumes[bus_name])
	
	print("[AudioManager] Mute: ", "ON" if is_muted else "OFF")

func set_mute(muted: bool) -> void:
	if is_muted != muted:
		toggle_mute()

func get_audio_state() -> Dictionary:
	var state = {}
	for bus_idx in range(AudioServer.bus_count):
		var bus_name = AudioServer.get_bus_name(bus_idx)
		state[bus_name] = AudioServer.get_bus_volume_db(bus_idx)
	state["is_muted"] = is_muted
	state["current_music"] = current_music_track
	return state

func restore_audio_state(state: Dictionary) -> void:
	for bus_name in state:
		if bus_name == "is_muted":
			set_mute(state[bus_name])
		elif bus_name == "current_music":
			pass  # Music will be restored by game state
		else:
			var bus_idx = AudioServer.get_bus_index(bus_name)
			if bus_idx >= 0:
				set_volume(bus_idx, state[bus_name])
