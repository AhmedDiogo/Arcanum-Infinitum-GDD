extends Node

## Save Manager - Singleton
## 
## Handles all save/load operations, managing multiple save slots,
## auto-save functionality, and data serialization.

signal game_saved(slot: int)
signal game_loaded(slot: int)
signal save_error(message: String)

const SAVE_DIR := "user://saves/"
const MAX_SAVE_SLOTS := 10
const AUTO_SAVE_SLOT := 99

var save_slots_metadata: Array[Dictionary] = []

func _ready() -> void:
	_ensure_save_directory_exists()
	_refresh_save_slots_metadata()

func initialize() -> void:
	print("[SaveManager] Initialized with %d save slots." % MAX_SAVE_SLOTS)
	_refresh_save_slots_metadata()

func _ensure_save_directory_exists() -> void:
	var dir = DirAccess.open("user://")
	if not dir.dir_exists(SAVE_DIR):
		dir.make_dir_recursive(SAVE_DIR)
		print("[SaveManager] Created save directory: ", SAVE_DIR)

func _refresh_save_slots_metadata() -> void:
	save_slots_metadata.clear()
	
	for slot in range(MAX_SAVE_SLOTS):
		var metadata = _get_slot_metadata(slot)
		save_slots_metadata.append(metadata)

func _get_slot_metadata(slot: int) -> Dictionary:
	var file_path = "%ssave_%d.dat" % [SAVE_DIR, slot]
	
	if not FileAccess.file_exists(file_path):
		return {
			"slot": slot,
			"exists": false,
			"timestamp": 0,
			"playtime": 0,
			"character_name": "",
			"level": 0,
			"plane": "Material Plane"
		}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return {"slot": slot, "exists": false}
	
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(json_string)
	if error != OK:
		return {"slot": slot, "exists": false}
	
	var data = json.get_data()
	if not data is Dictionary:
		return {"slot": slot, "exists": false}
	
	return {
		"slot": slot,
		"exists": true,
		"timestamp": data.get("timestamp", 0),
		"playtime": data.get("playtime", 0),
		"character_name": data.get("player", {}).get("name", "Unknown"),
		"level": data.get("player", {}).get("level", 1),
		"plane": _get_plane_name(data.get("current_plane", 1))
	}

func _get_plane_name(plane_id: int) -> String:
	var plane_names = {
		1: "Material Plane",
		2: "Ethereal Plane",
		3: "Shadow Plane",
		4: "Elemental Plane of Fire",
		5: "Elemental Plane of Water",
		6: "Elemental Plane of Earth",
		7: "Elemental Plane of Air",
		8: "Celestial Plane",
		9: "Fiendish Plane",
		10: "Astral Plane",
		11: "Temporal Plane",
		12: "Dream Plane",
		13: "The Void"
	}
	return plane_names.get(plane_id, "Unknown Plane")

func save_game(slot: int, data: Dictionary) -> bool:
	if slot < 0 or slot >= MAX_SAVE_SLOTS:
		save_error.emit("Invalid save slot: %d" % slot)
		return false
	
	var file_path = "%ssave_%d.dat" % [SAVE_DIR, slot]
	var json_string = JSON.stringify(data, "\t")
	
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		var error_msg = "Failed to open file for writing: %s" % file_path
		print("[SaveManager] ", error_msg)
		save_error.emit(error_msg)
		return false
	
	file.store_string(json_string)
	file.close()
	
	print("[SaveManager] Game saved to slot %d" % slot)
	game_saved.emit(slot)
	_refresh_save_slots_metadata()
	
	return true

func load_game(slot: int) -> Dictionary:
	if slot < 0 or slot >= MAX_SAVE_SLOTS:
		print("[SaveManager] Invalid save slot: %d" % slot)
		return {}
	
	var file_path = "%ssave_%d.dat" % [SAVE_DIR, slot]
	
	if not FileAccess.file_exists(file_path):
		print("[SaveManager] No save file found in slot %d" % slot)
		return {}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		print("[SaveManager] Failed to open save file: %s" % file_path)
		return {}
	
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(json_string)
	if error != OK:
		print("[SaveManager] Failed to parse save data: ", json.get_error_message())
		return {}
	
	var data = json.get_data()
	if not data is Dictionary:
		print("[SaveManager] Invalid save data format")
		return {}
	
	print("[SaveManager] Game loaded from slot %d" % slot)
	game_loaded.emit(slot)
	
	return data

func delete_save(slot: int) -> bool:
	if slot < 0 or slot >= MAX_SAVE_SLOTS:
		return false
	
	var file_path = "%ssave_%d.dat" % [SAVE_DIR, slot]
	
	if FileAccess.file_exists(file_path):
		var error = DirAccess.remove_absolute(file_path)
		if error != OK:
			print("[SaveManager] Failed to delete save file: ", file_path)
			return false
		print("[SaveManager] Save deleted from slot %d" % slot)
	
	_refresh_save_slots_metadata()
	return true

func get_save_slot_metadata(slot: int) -> Dictionary:
	if slot < 0 or slot >= MAX_SAVE_SLOTS:
		return {}
	return save_slots_metadata[slot] if slot < save_slots_metadata.size() else {}

func get_all_save_slots() -> Array[Dictionary]:
	return save_slots_metadata.duplicate()

func has_save(slot: int) -> bool:
	if slot < 0 or slot >= MAX_SAVE_SLOTS:
		return false
	var metadata = _get_slot_metadata(slot)
	return metadata.get("exists", false)

func auto_save(data: Dictionary) -> bool:
	return save_game(AUTO_SAVE_SLOT, data)

func get_auto_save_data() -> Dictionary:
	return load_game(AUTO_SAVE_SLOT)

func format_timestamp(timestamp: int) -> String:
	if timestamp == 0:
		return "No save"
	
	var datetime = Time.get_datetime_dict_from_unix_time(timestamp)
	return "%04d-%02d-%02d %02d:%02d" % [
		datetime["year"],
		datetime["month"],
		datetime["day"],
		datetime["hour"],
		datetime["minute"]
	]

func format_playtime(seconds: int) -> String:
	var hours = int(seconds / 3600)
	var minutes = int((seconds % 3600) / 60)
	var secs = int(seconds % 60)
	return "%dh %dm %ds" % [hours, minutes, secs]
