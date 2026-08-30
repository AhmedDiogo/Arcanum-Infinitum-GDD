extends Node

## Arcanum Infinitum: The Omniversal Chronicles
## Core Game Manager - Singleton
## 
## Manages global game state, transitions between game modes,
## and coordinates all major systems.

signal game_state_changed(old_state: GameState, new_state: GameState)
signal scene_transition_started
signal scene_transition_completed

enum GameState {
	NONE,
	BOOT,
	MAIN_MENU,
	LOADING,
	EXPLORATION,
	COMBAT,
	DIALOGUE,
	CUTSCENE,
	PAUSE,
	GAME_OVER
}

var current_state: GameState = GameState.NONE
var previous_state: GameState = GameState.NONE
var game_version: String = "0.1.0"
var is_debug_mode: bool = false

# Configuration
var max_fps: int = 60
var text_speed: float = 0.03  # seconds per character
var auto_save_interval: int = 300  # 5 minutes in seconds

# Runtime data
var session_start_time: int = 0
var total_playtime: int = 0
var current_plane_id: int = 0  # Current plane of existence (1-13)

func _ready() -> void:
	Engine.max_fps = max_fps
	session_start_time = Time.get_unix_time_from_system()
	initialize_game()

func initialize_game() -> void:
	change_state(GameState.BOOT)
	await get_tree().create_timer(0.5).timeout
	change_state(GameState.MAIN_MENU)

func change_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	
	previous_state = current_state
	current_state = new_state
	
	match current_state:
		GameState.BOOT:
			_on_boot_enter()
		GameState.MAIN_MENU:
			_on_main_menu_enter()
		GameState.LOADING:
			_on_loading_enter()
		GameState.EXPLORATION:
			_on_exploration_enter()
		GameState.COMBAT:
			_on_combat_enter()
		GameState.DIALOGUE:
			_on_dialogue_enter()
		GameState.CUTSCENE:
			_on_cutscene_enter()
		GameState.PAUSE:
			_on_pause_enter()
		GameState.GAME_OVER:
			_on_game_over_enter()
	
	game_state_changed.emit(previous_state, current_state)

func _on_boot_enter() -> void:
	print("[GameManager] Boot sequence initiated...")
	# Initialize all core systems
	_initialize_core_systems()

func _initialize_core_systems() -> void:
	# Localization Manager initialization (must be first for other systems)
	if LocalizationManager:
		LocalizationManager.initialize()
	
	# World Manager initialization
	if WorldManager:
		WorldManager.initialize()
	
	# Save Manager initialization
	if SaveManager:
		SaveManager.initialize()
	
	# Economy Manager initialization
	if EconomyManager:
		EconomyManager.initialize()
	
	# Quest Manager initialization
	if QuestManager:
		QuestManager.initialize()
	
	# Magic Manager initialization
	if MagicManager:
		MagicManager.initialize()
	
	# Dialogue Manager initialization
	if DialogueManager:
		DialogueManager.initialize()
	
	print("[GameManager] Core systems initialized.")

func _on_main_menu_enter() -> void:
	print("[GameManager] Main Menu loaded.")
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_loading_enter() -> void:
	print("[GameManager] Loading state entered.")

func _on_exploration_enter() -> void:
	print("[GameManager] Exploration mode started.")
	get_tree().paused = false

func _on_combat_enter() -> void:
	print("[GameManager] Combat mode started.")
	if CombatManager:
		CombatManager.start_combat()

func _on_dialogue_enter() -> void:
	print("[GameManager] Dialogue mode started.")
	get_tree().paused = false  # Dialogues can happen in real-time or paused

func _on_cutscene_enter() -> void:
	print("[GameManager] Cutscene started.")
	get_tree().paused = true

func _on_pause_enter() -> void:
	print("[GameManager] Game paused.")
	get_tree().paused = true

func _on_game_over_enter() -> void:
	print("[GameManager] Game Over.")
	get_tree().paused = true

func resume_game() -> void:
	if previous_state != GameState.NONE:
		change_state(previous_state)
	else:
		change_state(GameState.EXPLORATION)

func start_new_game(player_data: Dictionary = {}) -> void:
	print("[GameManager] Starting new game...")
	change_state(GameState.LOADING)
	
	# Initialize world with default or provided player data
	var world_config = {
		"player_data": player_data,
		"starting_plane": 1,  # Material Plane
		"difficulty": "normal"
	}
	
	WorldManager.generate_world(world_config)
	
	await get_tree().create_timer(2.0).timeout
	change_state(GameState.EXPLORATION)

func load_game(save_slot: int = 0) -> bool:
	print("[GameManager] Loading game from slot %d..." % save_slot)
	change_state(GameState.LOADING)
	
	var save_data = SaveManager.load_game(save_slot)
	if save_data.is_empty():
		print("[GameManager] No save data found in slot %d" % save_slot)
		change_state(GameState.MAIN_MENU)
		return false
	
	# Restore game state from save data
	_restore_game_state(save_data)
	
	change_state(GameState.EXPLORATION)
	return true

func _restore_game_state(save_data: Dictionary) -> void:
	WorldManager.restore_from_save(save_data.get("world", {}))
	# Restore other managers as needed
	print("[GameManager] Game state restored.")

func save_game(slot: int = 0) -> bool:
	print("[GameManager] Saving game to slot %d..." % slot)
	
	var save_data = {
		"version": game_version,
		"timestamp": Time.get_unix_time_from_system(),
		"playtime": total_playtime + (Time.get_unix_time_from_system() - session_start_time),
		"world": WorldManager.save_to_dict(),
		"current_plane": current_plane_id
	}
	
	return SaveManager.save_game(slot, save_data)

func quit_game() -> void:
	print("[GameManager] Quitting game...")
	save_game(0)  # Auto-save on quit
	get_tree().quit()

func toggle_debug_mode() -> void:
	is_debug_mode = !is_debug_mode
	print("[GameManager] Debug mode: ", "ON" if is_debug_mode else "OFF")

func get_current_state_name() -> String:
	return GameState.keys()[current_state]
