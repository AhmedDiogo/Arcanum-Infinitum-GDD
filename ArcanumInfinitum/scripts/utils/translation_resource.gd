extends Resource
class_name TranslationResource

## Custom translation resource for loading JSON translations

@export_file("*.json") var translation_file: String
var translations: Dictionary = {}

func _init() -> void:
	if translation_file != "":
		load_translations()

func load_translations() -> bool:
	if translation_file == "" or not ResourceLoader.exists(translation_file):
		return false
	
	var file = FileAccess.open(translation_file, FileAccess.READ)
	if not file:
		return false
	
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var parse_result = json.parse(json_string)
	if parse_result != OK:
		push_error("Failed to parse translation file: %s" % translation_file)
		return false
	
	translations = json.data
	return true

func get_translations() -> Dictionary:
	if translations.is_empty():
		load_translations()
	return translations.duplicate(true)

func get(key: String, default: String = "") -> String:
	if translations.is_empty():
		load_translations()
	return translations.get(key, default)
