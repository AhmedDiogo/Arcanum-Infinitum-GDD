extends Node

## Quest Manager - Singleton
## 
## Manages quest tracking, quest chains, objectives,
## rewards distribution, and quest state persistence.

signal quest_accepted(quest_id: String)
signal quest_completed(quest_id: String)
signal quest_failed(quest_id: String)
signal objective_updated(quest_id: String, objective_index: int)
signal quest_progress_changed(quest_id: String, progress_data: Dictionary)

enum QuestState {
	NOT_STARTED,
	ACTIVE,
	COMPLETED,
	FAILED,
	TURNED_IN
}

enum ObjectiveType {
	KILL_ENEMIES,
	COLLECT_ITEMS,
	DELIVER_ITEM,
	VISIT_LOCATION,
	TALK_TO_NPC,
	EXPLORE_AREA,
	SOLVE_PUZZLE,
	DEFEND_LOCATION,
	ESCORT_NPC,
	SURVIVE_WAVES
}

# Quest database (loaded from JSON files)
var quest_database: Dictionary = {}

# Active quests per player/entity
var active_quests: Dictionary = {}  # entity_id -> [quest_data]
var completed_quests: Dictionary = {}  # entity_id -> [quest_id]

func _ready() -> void:
	_initialize_quest_database()
	print("[QuestManager] Quest system initialized.")

func _initialize_quest_database() -> void:
	# Define quest templates
	# In production, this would load from JSON data files
	
	quest_database = {
		# Starter Quests (Material Plane)
		"quest_001": {
			"id": "quest_001",
			"title": "A Hero's Beginning",
			"description": "Speak with the village elder to learn about your destiny.",
			"level_requirement": 1,
			"quest_giver": "village_elder",
			"state": QuestState.NOT_STARTED,
			"objectives": [
				{
					"type": ObjectiveType.TALK_TO_NPC,
					"description": "Talk to Village Elder",
					"target_id": "village_elder",
					"current": 0,
					"required": 1,
					"is_completed": false
				}
			],
			"rewards": {
				"xp": 100,
				"gold": 500,
				"items": ["health_potion"],
				"reputation": {"village_guardians": 10}
			},
			"next_quest": "quest_002",
			"chain_id": "starter_chain"
		},
		"quest_002": {
			"id": "quest_002",
			"title": "Goblin Menace",
			"description": "The village is being raided by goblins. Defeat 10 of them.",
			"level_requirement": 2,
			"quest_giver": "village_elder",
			"state": QuestState.NOT_STARTED,
			"prerequisites": ["quest_001"],
			"objectives": [
				{
					"type": ObjectiveType.KILL_ENEMIES,
					"description": "Defeat Goblins",
					"enemy_type": "goblin",
					"current": 0,
					"required": 10,
					"is_completed": false
				}
			],
			"rewards": {
				"xp": 250,
				"gold": 1000,
				"items": ["iron_sword"],
				"reputation": {"village_guardians": 25}
			},
			"next_quest": "quest_003",
			"chain_id": "starter_chain"
		},
		"quest_003": {
			"id": "quest_003",
			"title": "The Missing Caravan",
			"description": "A trade caravan has gone missing. Investigate their last known location.",
			"level_requirement": 3,
			"quest_giver": "merchant_guild",
			"state": QuestState.NOT_STARTED,
			"prerequisites": ["quest_002"],
			"objectives": [
				{
					"type": ObjectiveType.VISIT_LOCATION,
					"description": "Visit Last Known Location",
					"location_id": "caravan_site_001",
					"current": 0,
					"required": 1,
					"is_completed": false
				},
				{
					"type": ObjectiveType.COLLECT_ITEMS,
					"description": "Find Clues",
					"item_type": "clue_scroll",
					"current": 0,
					"required": 3,
					"is_completed": false
				}
			],
			"rewards": {
				"xp": 500,
				"gold": 2500,
				"items": ["map_fragment"],
				"reputation": {"merchant_guild": 50}
			},
			"next_quest": "",
			"chain_id": "caravan_mystery"
		},
		
		# Mid-Tier Quests
		"quest_010": {
			"id": "quest_010",
			"title": "Elemental Imbalance",
			"description": "The elemental planes are destabilizing. Investigate the source.",
			"level_requirement": 10,
			"quest_giver": "archmage_council",
			"state": QuestState.NOT_STARTED,
			"objectives": [
				{
					"type": ObjectiveType.VISIT_LOCATION,
					"description": "Travel to Elemental Plane of Fire",
					"location_id": "elemental_fire_plane",
					"plane_id": 4,
					"current": 0,
					"required": 1,
					"is_completed": false
				},
				{
					"type": ObjectiveType.KILL_ENEMIES,
					"description": "Defeat Corrupted Elementals",
					"enemy_type": "corrupted_elemental",
					"current": 0,
					"required": 5,
					"is_completed": false
				},
				{
					"type": ObjectiveType.SOLVE_PUZZLE,
					"description": "Seal the Elemental Rift",
					"puzzle_id": "rift_seal_001",
					"current": 0,
					"required": 1,
					"is_completed": false
				}
			],
			"rewards": {
				"xp": 2000,
				"gold": 10000,
				"items": ["elemental_crystal"],
				"reputation": {"archmage_council": 100}
			},
			"next_quest": "quest_011",
			"chain_id": "elemental_crisis"
		},
		
		# High-Tier Quests (Endgame)
		"quest_050": {
			"id": "quest_050",
			"title": "The Void Awakens",
			"description": "An ancient evil stirs in the Void. Only the bravest heroes can face it.",
			"level_requirement": 50,
			"quest_giver": "celestial_being",
			"state": QuestState.NOT_STARTED,
			"prerequisites": ["quest_010", "quest_020", "quest_030"],
			"objectives": [
				{
					"type": ObjectiveType.TRAVEL_TO_PLANE,
					"description": "Journey to The Void",
					"plane_id": 13,
					"current": 0,
					"required": 1,
					"is_completed": false
				},
				{
					"type": ObjectiveType.DEFEAT_BOSS,
					"description": "Defeat the Void Lord",
					"boss_id": "void_lord_zargoth",
					"current": 0,
					"required": 1,
					"is_completed": false
				},
				{
					"type": ObjectiveType.SURVIVE_WAVES,
					"description": "Survive Void Assault",
					"wave_count": 10,
					"current": 0,
					"required": 10,
					"is_completed": false
				}
			],
			"rewards": {
				"xp": 50000,
				"gold": 100000,
				"items": ["void_weapon_legendary", "aestrum_currency"],
				"titles": ["Void Walker", "Plane Savior"],
				"reputation": {"all_factions": 500}
			},
			"next_quest": "",
			"chain_id": "omniversal_saga",
			"is_epic": true
		}
	}

func accept_quest(entity_id: String, quest_id: String) -> bool:
	if not quest_database.has(quest_id):
		print("[QuestManager] Quest not found: ", quest_id)
		return false
	
	var quest_template = quest_database[quest_id]
	
	# Check level requirement
	var player_level = _get_entity_level(entity_id)
	if player_level < quest_template.get("level_requirement", 1):
		print("[QuestManager] Level requirement not met for quest: ", quest_id)
		return false
	
	# Check prerequisites
	var prerequisites = quest_template.get("prerequisites", [])
	for prereq_id in prerequisites:
		if not is_quest_completed(entity_id, prereq_id):
			print("[QuestManager] Prerequisite quest not completed: ", prereq_id)
			return false
	
	# Check if already active or completed
	if is_quest_active(entity_id, quest_id) or is_quest_completed(entity_id, quest_id):
		print("[QuestManager] Quest already active or completed.")
		return false
	
	# Create quest instance
	var quest_instance = quest_template.duplicate(true)
	quest_instance["state"] = QuestState.ACTIVE
	quest_instance["accepted_time"] = Time.get_unix_time_from_system()
	
	# Add to active quests
	if not active_quests.has(entity_id):
		active_quests[entity_id] = []
	
	active_quests[entity_id].append(quest_instance)
	
	quest_accepted.emit(quest_id)
	print("[QuestManager] Quest accepted: %s by %s" % [quest_template["title"], entity_id])
	
	return true

func update_objective(entity_id: String, quest_id: String, objective_type: ObjectiveType, target_id: String = "", amount: int = 1) -> void:
	if not is_quest_active(entity_id, quest_id):
		return
	
	var quest = _get_active_quest(entity_id, quest_id)
	if quest == null:
		return
	
	var objectives = quest.get("objectives", [])
	
	for i in range(objectives.size()):
		var objective = objectives[i]
		
		if objective.get("type") != objective_type:
			continue
		
		if objective.get("is_completed", false):
			continue
		
		# Check if this objective matches the update
		var is_match = false
		
		match objective_type:
			ObjectiveType.KILL_ENEMIES:
				is_match = objective.get("enemy_type", "") == target_id
			ObjectiveType.COLLECT_ITEMS:
				is_match = objective.get("item_type", "") == target_id
			ObjectiveType.TALK_TO_NPC, ObjectiveType.DELIVER_ITEM:
				is_match = objective.get("target_id", "") == target_id
			ObjectiveType.VISIT_LOCATION:
				is_match = objective.get("location_id", "") == target_id
			ObjectiveType.EXPLORE_AREA:
				is_match = true  # Area exploration usually doesn't need specific target
			ObjectiveType.DEFEND_LOCATION:
				is_match = objective.get("location_id", "") == target_id
			ObjectiveType.ESCORT_NPC:
				is_match = objective.get("npc_id", "") == target_id
			ObjectiveType.SURVIVE_WAVES:
				is_match = true
			ObjectiveType.SOLVE_PUZZLE:
				is_match = objective.get("puzzle_id", "") == target_id
		
		if is_match:
			objective["current"] = min(objective.get("required", 1), objective.get("current", 0) + amount)
			
			if objective["current"] >= objective.get("required", 1):
				objective["is_completed"] = true
			
			objective_updated.emit(quest_id, i)
			
			# Check if all objectives are complete
			if _check_all_objectives_complete(quest):
				complete_quest(entity_id, quest_id)
			
			quest_progress_changed.emit(quest_id, {
				"objective_index": i,
				"current": objective["current"],
				"required": objective["required"],
				"is_completed": objective["is_completed"]
			})

func _check_all_objectives_complete(quest: Dictionary) -> bool:
	for objective in quest.get("objectives", []):
		if not objective.get("is_completed", false):
			return false
	return true

func complete_quest(entity_id: String, quest_id: String) -> bool:
	var quest = _get_active_quest(entity_id, quest_id)
	if quest == null:
		return false
	
	quest["state"] = QuestState.COMPLETED
	quest["completed_time"] = Time.get_unix_time_from_system()
	
	quest_completed.emit(quest_id)
	print("[QuestManager] Quest completed: ", quest.get("title", quest_id))
	
	return true

func turn_in_quest(entity_id: String, quest_id: String) -> bool:
	var quest = _get_active_quest(entity_id, quest_id)
	if quest == null or quest.get("state") != QuestState.COMPLETED:
		return false
	
	# Distribute rewards
	_distribute_rewards(entity_id, quest.get("rewards", {}))
	
	# Move to completed quests
	if not completed_quests.has(entity_id):
		completed_quests[entity_id] = []
	
	completed_quests[entity_id].append(quest_id)
	
	# Remove from active quests
	var quest_list = active_quests.get(entity_id, [])
	for i in range(quest_list.size()):
		if quest_list[i].get("id") == quest_id:
			quest_list.remove_at(i)
			break
	
	quest["state"] = QuestState.TURNED_IN
	
	# Auto-accept next quest in chain if available
	var next_quest = quest.get("next_quest", "")
	if next_quest != "":
		accept_quest(entity_id, next_quest)
	
	print("[QuestManager] Quest turned in: ", quest.get("title", quest_id))
	return true

func _distribute_rewards(entity_id: String, rewards: Dictionary) -> void:
	# Experience
	var xp_reward = rewards.get("xp", 0)
	if xp_reward > 0:
		_add_xp(entity_id, xp_reward)
	
	# Gold
	var gold_reward = rewards.get("gold", 0)
	if gold_reward > 0 and EconomyManager:
		EconomyManager.add_currency(entity_id, EconomyManager.CurrencyType.GOLD, gold_reward)
	
	# Items
	var item_rewards = rewards.get("items", [])
	for item_id in item_rewards:
		_player_add_item(entity_id, item_id, 1)
	
	# Reputation
	var reputation_rewards = rewards.get("reputation", {})
	for faction in reputation_rewards:
		var amount = reputation_rewards[faction]
		_modify_reputation(entity_id, faction, amount)
	
	# Titles
	var title_rewards = rewards.get("titles", [])
	for title in title_rewards:
		_unlock_title(entity_id, title)
	
	print("[QuestManager] Rewards distributed for quest completion.")

func fail_quest(entity_id: String, quest_id: String) -> void:
	var quest = _get_active_quest(entity_id, quest_id)
	if quest == null:
		return
	
	quest["state"] = QuestState.FAILED
	
	quest_failed.emit(quest_id)
	print("[QuestManager] Quest failed: ", quest.get("title", quest_id))

func is_quest_active(entity_id: String, quest_id: String) -> bool:
	var quest_list = active_quests.get(entity_id, [])
	for quest in quest_list:
		if quest.get("id") == quest_id:
			return quest.get("state") == QuestState.ACTIVE
	return false

func is_quest_completed(entity_id: String, quest_id: String) -> bool:
	var completed_list = completed_quests.get(entity_id, [])
	return quest_id in completed_list

func _get_active_quest(entity_id: String, quest_id: String) -> Dictionary:
	var quest_list = active_quests.get(entity_id, [])
	for quest in quest_list:
		if quest.get("id") == quest_id:
			return quest
	return null

func get_active_quests(entity_id: String) -> Array:
	return active_quests.get(entity_id, []).duplicate()

func get_completed_quests(entity_id: String) -> Array:
	return completed_quests.get(entity_id, []).duplicate()

func get_quest_by_id(quest_id: String) -> Dictionary:
	return quest_database.get(quest_id, {})

func get_quests_by_giver(npc_id: String) -> Array:
	var quests = []
	for quest_id in quest_database:
		var quest = quest_database[quest_id]
		if quest.get("quest_giver", "") == npc_id:
			quests.append(quest)
	return quests

func get_quests_by_level_range(min_level: int, max_level: int) -> Array:
	var quests = []
	for quest_id in quest_database:
		var quest = quest_database[quest_id]
		var req_level = quest.get("level_requirement", 1)
		if req_level >= min_level and req_level <= max_level:
			quests.append(quest)
	return quests

# Placeholder functions - would interface with other systems
func _get_entity_level(entity_id: String) -> int:
	return 1  # Default

func _add_xp(entity_id: String, amount: int) -> void:
	print("[QuestManager] %s gained %d XP" % [entity_id, amount])

func _player_add_item(entity_id: String, item_id: String, quantity: int) -> void:
	print("[QuestManager] %s received %d x %s" % [entity_id, quantity, item_id])

func _modify_reputation(entity_id: String, faction: String, amount: int) -> void:
	print("[QuestManager] %s reputation with %s changed by %d" % [entity_id, faction, amount])

func _unlock_title(entity_id: String, title: String) -> void:
	print("[QuestManager] %s unlocked title: %s" % [entity_id, title])

func save_quests_to_dict(entity_id: String) -> Dictionary:
	return {
		"active_quests": active_quests.get(entity_id, []).duplicate(),
		"completed_quests": completed_quests.get(entity_id, []).duplicate()
	}

func load_quests_from_dict(entity_id: String, data: Dictionary) -> void:
	active_quests[entity_id] = data.get("active_quests", [])
	completed_quests[entity_id] = data.get("completed_quests", [])
