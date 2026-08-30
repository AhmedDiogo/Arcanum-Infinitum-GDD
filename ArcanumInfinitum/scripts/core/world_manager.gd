extends Node

## World Manager - Singleton
## 
## Manages the 13 Planes of Existence, procedural generation,
## location data, and world state persistence.

signal plane_changed(old_plane: int, new_plane: int)
signal location_entered(location_id: String)
signal world_generated

# Plane IDs (1-13 as per GDD)
enum Planes {
	MATERIAL = 1,
	ETHEREAL = 2,
	SHADOW = 3,
	ELEMENTAL_FIRE = 4,
	ELEMENTAL_WATER = 5,
	ELEMENTAL_EARTH = 6,
	ELEMENTAL_AIR = 7,
	CELESTIAL = 8,
	FIENDISH = 9,
	ASTRAL = 10,
	TEMPORAL = 11,
	DREAM = 12,
	VOID = 13
}

# Current world state
var current_plane: int = Planes.MATERIAL
var active_locations: Dictionary = {}  # location_id -> LocationData
var discovered_locations: Array = []
var world_seed: int = 0
var is_world_generated: bool = false

# Plane configurations
var plane_configs: Dictionary = {}

func _ready() -> void:
	_initialize_plane_configs()

func initialize() -> void:
	print("[WorldManager] Initializing...")
	world_seed = randi()
	is_world_generated = false

func _initialize_plane_configs() -> void:
	# Define all 13 planes with their properties
	plane_configs = {
		Planes.MATERIAL: {
			"name": "Material Plane",
			"description": "The physical realm where mortals dwell.",
			"danger_level": 1,
			"magic_abundance": 3,
			"allowed_races": ["Human", "Elf", "Dwarf", "Orc", "Halfling"],
			"environment_type": "diverse"
		},
		Planes.ETHEREAL: {
			"name": "Ethereal Plane",
			"description": "A misty realm of spirits and echoes.",
			"danger_level": 3,
			"magic_abundance": 5,
			"allowed_races": ["Spirit", "Phantom", "Ethereal Being"],
			"environment_type": "ethereal"
		},
		Planes.SHADOW: {
			"name": "Shadow Plane",
			"description": "A dark reflection of the Material Plane.",
			"danger_level": 4,
			"magic_abundance": 4,
			"allowed_races": ["Shadow Creature", "Dark Elf", "Umbra"],
			"environment_type": "shadow"
		},
		Planes.ELEMENTAL_FIRE: {
			"name": "Elemental Plane of Fire",
			"description": "An inferno of eternal flames.",
			"danger_level": 5,
			"magic_abundance": 5,
			"allowed_races": ["Fire Elemental", "Efreeti", "Flame Spirit"],
			"environment_type": "fire"
		},
		Planes.ELEMENTAL_WATER: {
			"name": "Elemental Plane of Water",
			"description": "An endless ocean of pure water.",
			"danger_level": 4,
			"magic_abundance": 5,
			"allowed_races": ["Water Elemental", "Marid", "Aquatic Spirit"],
			"environment_type": "water"
		},
		Planes.ELEMENTAL_EARTH: {
			"name": "Elemental Plane of Earth",
			"description": "A realm of stone, crystal, and metal.",
			"danger_level": 4,
			"magic_abundance": 4,
			"allowed_races": ["Earth Elemental", "Dao", "Crystal Being"],
			"environment_type": "earth"
		},
		Planes.ELEMENTAL_AIR: {
			"name": "Elemental Plane of Air",
			"description": "An infinite sky of winds and clouds.",
			"danger_level": 3,
			"magic_abundance": 5,
			"allowed_races": ["Air Elemental", "Djinni", "Wind Spirit"],
			"environment_type": "air"
		},
		Planes.CELESTIAL: {
			"name": "Celestial Plane",
			"description": "The divine realm of angels and deities.",
			"danger_level": 5,
			"magic_abundance": 5,
			"allowed_races": ["Angel", "Celestial", "Divine Being"],
			"environment_type": "celestial"
		},
		Planes.FIENDISH: {
			"name": "Fiendish Plane",
			"description": "The abyssal realm of demons and devils.",
			"danger_level": 5,
			"magic_abundance": 5,
			"allowed_races": ["Demon", "Devil", "Fiend"],
			"environment_type": "fiendish"
		},
		Planes.ASTRAL: {
			"name": "Astral Plane",
			"description": "A silvery void connecting all planes.",
			"danger_level": 4,
			"magic_abundance": 5,
			"allowed_races": ["Astral Construct", "Githyanki", "Mind Flayer"],
			"environment_type": "astral"
		},
		Planes.TEMPORAL: {
			"name": "Temporal Plane",
			"description": "A realm where time flows unpredictably.",
			"danger_level": 5,
			"magic_abundance": 5,
			"allowed_races": ["Time Walker", "Chronomancer", "Temporal Entity"],
			"environment_type": "temporal"
		},
		Planes.DREAM: {
			"name": "Dream Plane",
			"description": "The collective subconscious of all dreaming beings.",
			"danger_level": 3,
			"magic_abundance": 5,
			"allowed_races": ["Dream Spirit", "Nightmare", "Oneiromancer"],
			"environment_type": "dream"
		},
		Planes.VOID: {
			"name": "The Void",
			"description": "The empty space between all existence.",
			"danger_level": 5,
			"magic_abundance": 0,
			"allowed_races": ["Void Entity", "Eldritch Horror"],
			"environment_type": "void"
		}
	}

func generate_world(config: Dictionary = {}) -> void:
	print("[WorldManager] Generating world with seed: ", config.get("seed", world_seed))
	
	if config.has("seed"):
		world_seed = config["seed"]
	
	seed(world_seed)
	
	# Generate starting locations for the Material Plane
	_generate_plane_locations(current_plane)
	
	is_world_generated = true
	world_generated.emit()
	
	print("[WorldManager] World generation complete.")

func _generate_plane_locations(plane_id: int) -> void:
	var plane_config = plane_configs.get(plane_id, {})
	var num_locations = randi_range(5, 15)  # Generate 5-15 locations per plane
	
	for i in range(num_locations):
		var location_id = "plane_%d_loc_%d" % [plane_id, i]
		var location_data = _procedural_generate_location(plane_id, location_id)
		active_locations[location_id] = location_data

func _procedural_generate_location(plane_id: int, location_id: String) -> Dictionary:
	var plane_config = plane_configs.get(plane_id, {})
	
	return {
		"id": location_id,
		"plane": plane_id,
		"name": _generate_location_name(plane_id),
		"description": _generate_location_description(plane_id),
		"type": _get_random_location_type(),
		"danger_level": plane_config.get("danger_level", 3),
		"coordinates": {
			"x": randi_range(-1000, 1000),
			"y": randi_range(-1000, 1000),
			"z": randi_range(-1000, 1000)
		},
		"exits": [],  # Will be populated with connections to other locations
		"npcs": [],
		"enemies": [],
		"loot": [],
		"quests": [],
		"is_discovered": false
	}

func _generate_location_name(plane_id: int) -> String:
	var prefixes = ["Ancient", "Forgotten", "Mystic", "Cursed", "Sacred", "Hidden", "Lost", "Eternal"]
	var suffixes = ["Keep", "Sanctum", "Ruins", "Temple", "Cavern", "Tower", "Village", "Citadel"]
	
	var prefix = prefixes[randi() % prefixes.size()]
	var suffix = suffixes[randi() % suffixes.size()]
	
	return "%s %s" % [prefix, suffix]

func _generate_location_description(plane_id: int) -> String:
	var descriptions = [
		"A place steeped in ancient magic and mystery.",
		"Remnants of a long-forgotten civilization.",
		"A nexus of planar energy converges here.",
		"Danger lurks in every shadow.",
		"The air hums with arcane power."
	]
	return descriptions[randi() % descriptions.size()]

func _get_random_location_type() -> String:
	var types = ["city", "dungeon", "wilderness", "temple", "ruins", "cave", "tower", "fortress"]
	return types[randi() % types.size()]

func travel_to_plane(plane_id: int) -> bool:
	if plane_id < 1 or plane_id > 13:
		print("[WorldManager] Invalid plane ID: ", plane_id)
		return false
	
	if plane_id == current_plane:
		return true
	
	var old_plane = current_plane
	current_plane = plane_id
	
	# Generate locations for the new plane if not already generated
	if not active_locations.any(func(loc): return loc.plane == plane_id):
		_generate_plane_locations(plane_id)
	
	plane_changed.emit(old_plane, current_plane)
	print("[WorldManager] Traveled to plane: ", plane_configs.get(plane_id, {}).get("name", "Unknown"))
	
	return true

func enter_location(location_id: String) -> bool:
	if not active_locations.has(location_id):
		print("[WorldManager] Location not found: ", location_id)
		return false
	
	var location = active_locations[location_id]
	location["is_discovered"] = true
	
	if location_id not in discovered_locations:
		discovered_locations.append(location_id)
	
	location_entered.emit(location_id)
	print("[WorldManager] Entered location: ", location["name"])
	
	return true

func get_current_plane_info() -> Dictionary:
	return plane_configs.get(current_plane, {})

func get_location(location_id: String) -> Dictionary:
	return active_locations.get(location_id, {})

func get_nearby_locations(radius: int = 100) -> Array:
	var nearby = []
	for loc_id in active_locations:
		var loc = active_locations[loc_id]
		if loc.plane == current_plane:
			nearby.append(loc)
	return nearby

func save_to_dict() -> Dictionary:
	return {
		"current_plane": current_plane,
		"world_seed": world_seed,
		"discovered_locations": discovered_locations,
		"active_locations": active_locations,
		"is_world_generated": is_world_generated
	}

func restore_from_save(data: Dictionary) -> void:
	current_plane = data.get("current_plane", Planes.MATERIAL)
	world_seed = data.get("world_seed", 0)
	discovered_locations = data.get("discovered_locations", [])
	active_locations = data.get("active_locations", {})
	is_world_generated = data.get("is_world_generated", false)
	
	print("[WorldManager] World state restored.")
