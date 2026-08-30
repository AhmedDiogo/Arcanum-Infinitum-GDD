extends Control

## Main Menu UI
## 
## Handles the main menu interface with options for:
## - New Game
## - Load Game
## - Continue (if save exists)
## - Settings
## - Credits
## - Quit

@onready var new_game_button: Button = $VBoxContainer/NewGameButton
@onready var load_game_button: Button = $VBoxContainer/LoadGameButton
@onready var continue_button: Button = $VBoxContainer/ContinueButton
@onready var settings_button: Button = $VBoxContainer/SettingsButton
@onready var credits_button: Button = $VBoxContainer/CreditsButton
@onready var quit_button: Button = $VBoxContainer/QuitButton

@onready var title_label: Label = $VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $VBoxContainer/SubtitleLabel
@onready var version_label: Label = $VBoxContainer/VersionLabel

var has_continue_save: bool = false

func _ready() -> void:
	_setup_ui()
	_check_for_saves()
	_apply_theme()

func _setup_ui() -> void:
	# Connect button signals
	new_game_button.pressed.connect(_on_new_game_pressed)
	load_game_button.pressed.connect(_on_load_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	
	# Set initial button states
	continue_button.disabled = not has_continue_save
	
	# Set version text
	version_label.text = "v%s" % GameManager.game_version if GameManager else "v0.1.0"

func _check_for_saves() -> void:
	if SaveManager:
		has_continue_save = SaveManager.has_save(0)  # Check auto-save slot
	else:
		has_continue_save = false

func _apply_theme() -> void:
	# Apply custom styling to match the game's aesthetic
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.15, 0.9)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.4, 0.3, 0.6, 0.8)
	
	add_theme_stylebox_override("panel", style)

func _on_new_game_pressed() -> void:
	print("[MainMenu] New Game selected.")
	
	if GameManager:
		GameManager.start_new_game({
			"name": "Hero",
			"race": "Human",
			"class": "Warrior",
			"level": 1
		})

func _on_load_game_pressed() -> void:
	print("[MainMenu] Load Game selected.")
	# Would open save selection UI
	if SaveManager and SaveManager.has_save(0):
		if GameManager:
			GameManager.load_game(0)

func _on_continue_pressed() -> void:
	if not has_continue_save:
		return
	
	print("[MainMenu] Continue selected.")
	if GameManager:
		GameManager.load_game(0)  # Load auto-save

func _on_settings_pressed() -> void:
	print("[MainMenu] Settings selected.")
	# Would open settings UI
	# get_tree().change_scene_to_file("res://scenes/ui/settings.tscn")

func _on_credits_pressed() -> void:
	print("[MainMenu] Credits selected.")
	# Would open credits UI
	# get_tree().change_scene_to_file("res://scenes/ui/credits.tscn")

func _on_quit_pressed() -> void:
	print("[MainMenu] Quit selected.")
	if GameManager:
		GameManager.quit_game()
	else:
		get_tree().quit()

func _input(event: InputEvent) -> void:
	# Allow Escape to quit from main menu
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_quit_pressed()
