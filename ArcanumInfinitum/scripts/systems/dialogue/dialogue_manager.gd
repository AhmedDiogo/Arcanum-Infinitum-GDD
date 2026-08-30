extends Node

## Dialogue Manager - Singleton
## 
## Manages all dialogue interactions, branching conversations,
## NPC dialogue trees, and player choice handling.

signal dialogue_started(npc_id: String)
signal dialogue_line_displayed(line_data: Dictionary)
signal dialogue_choice_presented(choices: Array)
signal dialogue_ended(npc_id: String)
signal quest_updated(quest_id: String)

enum DialogueState {
	IDLE,
	DISPLAYING,
	WAITING_FOR_CHOICE,
	WAITING_FOR_INPUT,
	ENDING
}

var current_state: DialogueState = DialogueState.IDLE
var current_npc_id: String = ""
var current_dialogue_tree: Dictionary = {}
var current_node_id: String = ""
var displayed_text: String = ""
var available_choices: Array = []

# Configuration
var text_speed: float = 0.03  # seconds per character
var auto_advance_delay: float = 1.5  # seconds after line completes
var is_typewriter_effect: bool = true

# Dialogue database (loaded from JSON files)
var dialogue_database: Dictionary = {}

func _ready() -> void:
	_load_dialogue_templates()

func _load_dialogue_templates() -> void:
	# Placeholder for loading dialogue data from JSON files
	# In production: dialogue_database = load_dialogue_files()
	print("[DialogueManager] Dialogue system initialized.")

func start_dialogue(npc_id: String, dialogue_id: String = "") -> bool:
	if current_state != DialogueState.IDLE:
		print("[DialogueManager] Already in dialogue.")
		return false
	
	if not dialogue_database.has(npc_id):
		print("[DialogueManager] NPC not found: ", npc_id)
		return false
	
	current_npc_id = npc_id
	
	# Use provided dialogue_id or default to first dialogue
	if dialogue_id == "":
		dialogue_id = dialogue_database[npc_id].get("default_dialogue", "start")
	
	if not dialogue_database[npc_id].has(dialogue_id):
		print("[DialogueManager] Dialogue not found: ", dialogue_id)
		return false
	
	current_dialogue_tree = dialogue_database[npc_id][dialogue_id]
	current_node_id = current_dialogue_tree.get("start_node", "start")
	
	current_state = DialogueState.DISPLAYING
	dialogue_started.emit(npc_id)
	
	_display_current_node()
	return true

func _display_current_node() -> void:
	var node_data = current_dialogue_tree.get(current_node_id, {})
	
	if node_data.is_empty():
		end_dialogue()
		return
	
	# Get speaker name
	var speaker = node_data.get("speaker", "Unknown")
	
	# Get dialogue text
	var text = node_data.get("text", "...")
	
	# Store for display
	displayed_text = text
	
	# Emit signal for UI to handle typewriter effect
	dialogue_line_displayed.emit({
		"speaker": speaker,
		"text": text,
		"is_complete": not is_typewriter_effect
	})
	
	# Check if this node has choices
	var choices = node_data.get("choices", [])
	
	if choices.size() > 0:
		available_choices = choices
		current_state = DialogueState.WAITING_FOR_CHOICE
		_prepare_choices_for_display(choices)
	else:
		# No choices, auto-advance or wait for input
		current_state = DialogueState.WAITING_FOR_INPUT
		
		# Auto-advance if next_node is specified
		var next_node = node_data.get("next_node", "")
		if next_node != "":
			await get_tree().create_timer(auto_advance_delay).timeout
			advance_to_node(next_node)

func _prepare_choices_for_display(choices: Array) -> void:
	var formatted_choices = []
	
	for choice in choices:
		formatted_choices.append({
			"id": choice.get("id", ""),
			"text": choice.get("text", "???"),
			"condition": choice.get("condition", null),
			"next_node": choice.get("next_node", "")
		})
	
	dialogue_choice_presented.emit(formatted_choices)

func select_choice(choice_index: int) -> void:
	if current_state != DialogueState.WAITING_FOR_CHOICE:
		return
	
	if choice_index < 0 or choice_index >= available_choices.size():
		return
	
	var choice = available_choices[choice_index]
	
	# Check if choice is available (conditions met)
	if not _check_condition(choice.get("condition")):
		print("[DialogueManager] Choice condition not met.")
		return
	
	# Execute any effects associated with this choice
	_execute_effects(choice.get("effects", []))
	
	# Move to next node
	var next_node = choice.get("next_node", "")
	if next_node != "":
		advance_to_node(next_node)
	else:
		end_dialogue()

func advance_dialogue() -> void:
	match current_state:
		DialogueState.DISPLAYING:
			# Complete typewriter effect instantly
			pass
		DialogueState.WAITING_FOR_INPUT:
			var node_data = current_dialogue_tree.get(current_node_id, {})
			var next_node = node_data.get("next_node", "")
			if next_node != "":
				advance_to_node(next_node)
			else:
				end_dialogue()
		DialogueState.WAITING_FOR_CHOICE:
			# Do nothing, player must choose
			pass

func advance_to_node(node_id: String) -> void:
	current_node_id = node_id
	current_state = DialogueState.DISPLAYING
	_display_current_node()

func end_dialogue() -> void:
	var npc_id = current_npc_id
	current_state = DialogueState.IDLE
	current_npc_id = ""
	current_dialogue_tree = {}
	current_node_id = ""
	displayed_text = ""
	available_choices = []
	
	dialogue_ended.emit(npc_id)
	print("[DialogueManager] Dialogue ended.")

func _check_condition(condition: Variant) -> bool:
	if condition == null:
		return true
	
	# Condition formats:
	# {"type": "stat_check", "stat": "charisma", "value": 15}
	# {"type": "quest_completed", "quest_id": "quest_001"}
	# {"type": "item_owned", "item_id": "item_key"}
	# {"type": "faction_reputation", "faction": "guild", "min_value": 50}
	
	match condition.get("type", ""):
		"stat_check":
			var stat = condition.get("stat", "")
			var required_value = condition.get("value", 0)
			var player_value = _get_player_stat(stat)
			return player_value >= required_value
		
		"quest_completed":
			var quest_id = condition.get("quest_id", "")
			return QuestManager.is_quest_completed(quest_id) if QuestManager else false
		
		"item_owned":
			var item_id = condition.get("item_id", "")
			return _player_has_item(item_id)
		
		"faction_reputation":
			var faction = condition.get("faction", "")
			var min_value = condition.get("min_value", 0)
			return _get_faction_reputation(faction) >= min_value
	
	return true

func _execute_effects(effects: Array) -> void:
	for effect in effects:
		# Effect formats:
		# {"type": "add_item", "item_id": "item_001", "quantity": 1}
		# {"type": "remove_item", "item_id": "item_001", "quantity": 1}
		# {"type": "update_quest", "quest_id": "quest_001", "objective": "talk_to_npc"}
		# {"type": "change_reputation", "faction": "guild", "amount": 10}
		
		match effect.get("type", ""):
			"add_item":
				var item_id = effect.get("item_id", "")
				var quantity = effect.get("quantity", 1)
				_player_add_item(item_id, quantity)
			
			"remove_item":
				var item_id = effect.get("item_id", "")
				var quantity = effect.get("quantity", 1)
				_player_remove_item(item_id, quantity)
			
			"update_quest":
				var quest_id = effect.get("quest_id", "")
				var objective = effect.get("objective", "")
				if QuestManager:
					QuestManager.update_objective(quest_id, objective)
			
			"change_reputation":
				var faction = effect.get("faction", "")
				var amount = effect.get("amount", 0)
				_modify_faction_reputation(faction, amount)

# Placeholder functions - would interface with player/inventory systems
func _get_player_stat(stat_name: String) -> int:
	# Would retrieve from Player entity
	return 10  # Default value

func _player_has_item(item_id: String) -> bool:
	# Would check inventory
	return false

func _player_add_item(item_id: String, quantity: int) -> void:
	# Would add to inventory
	print("[DialogueManager] Added %d of %s" % [quantity, item_id])

func _player_remove_item(item_id: String, quantity: int) -> void:
	# Would remove from inventory
	print("[DialogueManager] Removed %d of %s" % [quantity, item_id])

func _get_faction_reputation(faction: String) -> int:
	# Would retrieve from reputation system
	return 0

func _modify_faction_reputation(faction: String, amount: int) -> void:
	# Would modify reputation
	print("[DialogueManager] Faction %s reputation changed by %d" % [faction, amount])

func register_dialogue(npc_id: String, dialogue_data: Dictionary) -> void:
	"""Register dialogue data for an NPC (called when loading JSON files)"""
	if not dialogue_database.has(npc_id):
		dialogue_database[npc_id] = {}
	
	for dialogue_id in dialogue_data:
		dialogue_database[npc_id][dialogue_id] = dialogue_data[dialogue_id]
	
	print("[DialogueManager] Registered dialogue for NPC: ", npc_id)

func get_current_dialogue_state() -> Dictionary:
	return {
		"state": current_state,
		"npc_id": current_npc_id,
		"node_id": current_node_id,
		"displayed_text": displayed_text,
		"available_choices": available_choices
	}

func skip_typewriter() -> void:
	# Called when player clicks to skip typewriter effect
	if current_state == DialogueState.DISPLAYING:
		dialogue_line_displayed.emit({
			"speaker": current_dialogue_tree.get(current_node_id, {}).get("speaker", "Unknown"),
			"text": displayed_text,
			"is_complete": true
		})
