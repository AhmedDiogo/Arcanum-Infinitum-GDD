extends Control

## Settings Menu UI
## 
## Handles game settings including:
## - Graphics settings
## - Audio settings  
## - Language selection
## - Gameplay options

@onready var tab_container: TabContainer = $MarginContainer/VBoxContainer/TabContainer
@onready var language_option_button: OptionButton = $MarginContainer/VBoxContainer/TabContainer/LanguageTab/LanguageOptionButton
@onready var master_volume_slider: HSlider = $MarginContainer/VBoxContainer/TabContainer/AudioTab/MasterVolumeSlider
@onready var music_volume_slider: HSlider = $MarginContainer/VBoxContainer/TabContainer/AudioTab/MusicVolumeSlider
@onready var sfx_volume_slider: HSlider = $MarginContainer/VBoxContainer/TabContainer/AudioTab/SFXVolumeSlider
@onready var fullscreen_check: CheckBox = $MarginContainer/VBoxContainer/TabContainer/GraphicsTab/FullscreenCheck
@onready var apply_button: Button = $MarginContainer/VBoxContainer/ButtonContainer/ApplyButton
@onready var back_button: Button = $MarginContainer/VBoxContainer/ButtonContainer/BackButton

var original_settings: Dictionary = {}

func _ready() -> void:
_setup_ui()
_load_settings()
_populate_languages()
_apply_translations()

func _setup_ui() -> void:
apply_button.pressed.connect(_on_apply_pressed)
back_button.pressed.connect(_on_back_pressed)

master_volume_slider.value_changed.connect(_on_master_volume_changed)
music_volume_slider.value_changed.connect(_on_music_volume_changed)
sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)
fullscreen_check.toggled.connect(_on_fullscreen_toggled)

func _populate_languages() -> void:
if not LocalizationManager:
return

language_option_button.clear()
var languages = LocalizationManager.get_available_languages()

for i in range(languages.size()):
var lang = languages[i]
var lang_name = LocalizationManager.get_language_name(lang)
language_option_button.add_item(lang_name, i)

if lang == LocalizationManager.current_language:
language_option_button.select(i)

language_option_button.item_selected.connect(_on_language_selected)

func _load_settings() -> void:
# Load current settings
if AudioManager:
master_volume_slider.value = AudioManager.get_volume("master")
music_volume_slider.value = AudioManager.get_volume("music")
sfx_volume_slider.value = AudioManager.get_volume("sfx")

fullscreen_check.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

# Store original settings for cancel functionality
original_settings = {
"master_volume": master_volume_slider.value,
"music_volume": music_volume_slider.value,
"sfx_volume": sfx_volume_slider.value,
"fullscreen": fullscreen_check.button_pressed,
"language": LocalizationManager.current_language if LocalizationManager else 0
}

func _apply_translations() -> void:
if not LocalizationManager:
return

# Update all text elements with translations
if tab_container:
tab_container.set_tab_title(0, LocalizationManager.t("graphics"))
tab_container.set_tab_title(1, LocalizationManager.t("audio"))
tab_container.set_tab_title(2, LocalizationManager.t("language"))
tab_container.set_tab_title(3, LocalizationManager.t("gameplay"))

func _on_language_selected(index: int) -> void:
if not LocalizationManager:
return

var languages = LocalizationManager.get_available_languages()
if index < languages.size():
LocalizationManager.set_language(languages[index])
_apply_translations()
# Re-populate language list to show names in current language
_populate_languages()

func _on_master_volume_changed(value: float) -> void:
if AudioManager:
AudioManager.set_volume("master", value)

func _on_music_volume_changed(value: float) -> void:
if AudioManager:
AudioManager.set_volume("music", value)

func _on_sfx_volume_changed(value: float) -> void:
if AudioManager:
AudioManager.set_volume("sfx", value)

func _on_fullscreen_toggled(pressed: bool) -> void:
if pressed:
DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
else:
DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _on_apply_pressed() -> void:
# Save settings
SaveManager.save_settings({
"master_volume": master_volume_slider.value,
"music_volume": music_volume_slider.value,
"sfx_volume": sfx_volume_slider.value,
"fullscreen": fullscreen_check.button_pressed,
"language": LocalizationManager.current_language if LocalizationManager else 0
})

print("[Settings] Settings applied and saved.")

func _on_back_pressed() -> void:
# Return to main menu
get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _input(event: InputEvent) -> void:
if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
_on_back_pressed()
