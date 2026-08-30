extends Node

## Combat Manager - Singleton
## 
## Manages turn-based tactical combat system, initiative tracking,
## action resolution, and combat state management.

signal combat_started(encounter_data: Dictionary)
signal combat_turn_changed(current_turn: int, entity_id: String)
signal entity_turn_started(entity_id: String)
signal entity_turn_ended(entity_id: String)
signal combat_action_taken(action_data: Dictionary)
signal combat_ended(victory: bool)

enum CombatState {
	NONE,
	STARTING,
	IN_PROGRESS,
	VICTORY,
	DEFEAT,
	FLED
}

enum ActionType {
	ATTACK,
	DEFEND,
	USE_ITEM,
	CAST_SPELL,
	SPECIAL_ABILITY,
	FLEE
}

var current_state: CombatState = CombatState.NONE
var current_encounter: Dictionary = {}
var combatants: Array = []  # All entities in combat
var initiative_order: Array = []  # Sorted by initiative
var current_turn_index: int = 0
var current_entity_id: String = ""
var combat_round: int = 0

# Configuration
var base_initiative: int = 10
var action_points_max: int = 3
var is_turn_based: bool = true

func _ready() -> void:
	print("[CombatManager] Combat system initialized.")

func start_combat(encounter_data: Dictionary = {}) -> void:
	if current_state != CombatState.NONE:
		print("[CombatManager] Combat already in progress.")
		return
	
	current_state = CombatState.STARTING
	current_encounter = encounter_data
	combat_round = 0
	combatants.clear()
	initiative_order.clear()
	
	# Add player party to combatants
	_add_player_party_to_combat()
	
	# Add enemies from encounter
	_add_enemies_to_combat(encounter_data.get("enemies", []))
	
	# Roll initiative for all combatants
	_roll_initiative()
	
	# Sort by initiative (highest first)
	initiative_order.sort_custom(func(a, b): return a.initiative > b.initiative)
	
	current_state = CombatState.IN_PROGRESS
	combat_started.emit(encounter_data)
	
	print("[CombatManager] Combat started with %d combatants." % combatants.size())
	
	# Start first turn
	_start_next_turn()

func _add_player_party_to_combat() -> void:
	# Placeholder - would get actual player party data
	var player_data = {
		"id": "player",
		"type": "player",
		"name": "Hero",
		"initiative_bonus": 2,
		"hp": 100,
		"max_hp": 100,
		"action_points": action_points_max,
		"is_alive": true
	}
	combatants.append(player_data)

func _add_enemies_to_combat(enemies: Array) -> void:
	for enemy in enemies:
		var enemy_data = {
			"id": enemy.get("id", "enemy_%d" % combatants.size()),
			"type": "enemy",
			"name": enemy.get("name", "Unknown Enemy"),
			"initiative_bonus": enemy.get("initiative_bonus", 0),
			"hp": enemy.get("hp", 50),
			"max_hp": enemy.get("max_hp", 50),
			"action_points": action_points_max,
			"is_alive": true,
			"ai_type": enemy.get("ai_type", "basic")
		}
		combatants.append(enemy_data)

func _roll_initiative() -> void:
	for combatant in combatants:
		var initiative_roll = randi_range(1, 20)  # d20 roll
		combatant["initiative"] = initiative_roll + combatant.get("initiative_bonus", 0)
		combatant["current_ap"] = action_points_max

func _start_next_turn() -> void:
	if current_turn_index >= initiative_order.size():
		# End of round, start new round
		current_turn_index = 0
		combat_round += 1
		_reset_round()
	
	# Get current entity
	var current_entity = initiative_order[current_turn_index]
	current_entity_id = current_entity["id"]
	
	# Skip dead entities
	if not current_entity.get("is_alive", true):
		current_turn_index += 1
		_start_next_turn()
		return
	
	# Reset action points for this entity
	current_entity["current_ap"] = action_points_max
	
	entity_turn_started.emit(current_entity_id)
	combat_turn_changed.emit(combat_round, current_entity_id)
	
	print("[CombatManager] Turn %d: %s's turn" % [combat_round, current_entity["name"]])
	
	# If AI-controlled, execute AI action
	if current_entity.get("type", "") == "enemy":
		await _execute_ai_action(current_entity)

func _reset_round() -> void:
	for combatant in initiative_order:
		if combatant.get("is_alive", true):
			combatant["current_ap"] = action_points_max

func end_combat(victory: bool) -> void:
	current_state = CombatState.VICTORY if victory else CombatState.DEFEAT
	
	# Distribute rewards if victorious
	if victory:
		_distribute_rewards()
	
	combat_ended.emit(victory)
	print("[CombatManager] Combat ended. Victory: ", victory)
	
	# Return to exploration mode after delay
	await get_tree().create_timer(2.0).timeout
	if GameManager:
		GameManager.change_state(GameManager.GameState.EXPLORATION)

func _distribute_rewards() -> void:
	var xp_reward = current_encounter.get("xp_reward", 100)
	var gold_reward = current_encounter.get("gold_reward", 50)
	var loot_table = current_encounter.get("loot_table", [])
	
	print("[CombatManager] Rewards: %d XP, %d Gold" % [xp_reward, gold_reward])
	# Would interface with player/economy systems

func take_action(action_type: ActionType, target_id: String = "", parameters: Dictionary = {}) -> bool:
	var current_entity = _get_entity_by_id(current_entity_id)
	
	if current_entity == null or not current_entity.get("is_alive", true):
		return false
	
	var ap_cost = _get_action_ap_cost(action_type)
	
	if current_entity.get("current_ap", 0) < ap_cost:
		print("[CombatManager] Not enough action points.")
		return false
	
	# Deduct AP
	current_entity["current_ap"] -= ap_cost
	
	# Execute action based on type
	var success = false
	match action_type:
		ActionType.ATTACK:
			success = _resolve_attack(current_entity, target_id, parameters)
		ActionType.DEFEND:
			success = _resolve_defend(current_entity, parameters)
		ActionType.USE_ITEM:
			success = _resolve_use_item(current_entity, parameters)
		ActionType.CAST_SPELL:
			success = _resolve_cast_spell(current_entity, target_id, parameters)
		ActionType.SPECIAL_ABILITY:
			success = _resolve_special_ability(current_entity, target_id, parameters)
		ActionType.FLEE:
			success = _resolve_flee(current_entity)
	
	if success:
		combat_action_taken.emit({
			"actor_id": current_entity_id,
			"action_type": ActionType.keys()[action_type],
			"target_id": target_id,
			"parameters": parameters
		})
	
	# Check if turn should end (no AP left or chose to end)
	if current_entity.get("current_ap", 0) <= 0 or action_type == ActionType.FLEE:
		end_current_turn()
	elif success:
		# Allow player to choose another action if they have AP
		if current_entity.get("type", "") == "player":
			print("[CombatManager] %s has %d AP remaining." % [current_entity["name"], current_entity["current_ap"]])
		else:
			end_current_turn()
	
	return success

func _execute_ai_action(entity: Dictionary) -> void:
	# Basic AI logic - can be expanded with different AI types
	var ai_type = entity.get("ai_type", "basic")
	
	await get_tree().create_timer(0.5).timeout  # Simulate thinking time
	
	# Find a valid target (prefer living enemies)
	var target = _find_ai_target(entity)
	
	if target == null:
		# No valid targets, skip turn
		end_current_turn()
		return
	
	# Decide action based on HP and situation
	var hp_percent = entity.get("hp", 1) / float(entity.get("max_hp", 1))
	
	if hp_percent < 0.3 and randf() < 0.3:
		# Low HP, might try to defend or use healing item
		take_action(ActionType.DEFEND, "", {})
	elif randf() < 0.8:
		# Most likely to attack
		take_action(ActionType.ATTACK, target["id"], {})
	else:
		# Sometimes defend
		take_action(ActionType.DEFEND, "", {})

func _find_ai_target(entity: Dictionary) -> Dictionary:
	for combatant in initiative_order:
		if combatant.get("type", "") == "player" and combatant.get("is_alive", true):
			return combatant
	return null

func end_current_turn() -> void:
	entity_turn_ended.emit(current_entity_id)
	current_turn_index += 1
	
	# Check for combat end conditions
	if _check_victory_condition():
		end_combat(true)
		return
	elif _check_defeat_condition():
		end_combat(false)
		return
	
	_start_next_turn()

func _check_victory_condition() -> bool:
	# Victory if all enemies are dead
	for combatant in initiative_order:
		if combatant.get("type", "") == "enemy" and combatant.get("is_alive", true):
			return false
	return true

func _check_defeat_condition() -> bool:
	# Defeat if all player characters are dead/unconscious
	for combatant in initiative_order:
		if combatant.get("type", "") == "player" and combatant.get("is_alive", true):
			return false
	return true

func _get_entity_by_id(entity_id: String) -> Dictionary:
	for combatant in combatants:
		if combatant.get("id", "") == entity_id:
			return combatant
	return {}

func _get_action_ap_cost(action_type: ActionType) -> int:
	match action_type:
		ActionType.ATTACK:
			return 1
		ActionType.DEFEND:
			return 1
		ActionType.USE_ITEM:
			return 1
		ActionType.CAST_SPELL:
			return 2
		ActionType.SPECIAL_ABILITY:
			return 2
		ActionType.FLEE:
			return 1
	return 1

func _resolve_attack(attacker: Dictionary, target_id: String, parameters: Dictionary) -> bool:
	var target = _get_entity_by_id(target_id)
	if target.is_empty():
		return false
	
	# Calculate hit chance (base 95%, modified by stats)
	var hit_chance = parameters.get("hit_chance", 95)
	var roll = randi_range(1, 100)
	
	if roll > hit_chance:
		print("[CombatManager] %s's attack missed!" % attacker["name"])
		return true  # Action was taken, just missed
	
	# Calculate damage
	var base_damage = parameters.get("damage", 10)
	var damage_modifier = parameters.get("modifier", 0)
	var final_damage = max(1, base_damage + damage_modifier)
	
	# Apply damage to target
	target["hp"] = max(0, target.get("hp", 0) - final_damage)
	
	if target.get("hp", 0) <= 0:
		target["is_alive"] = false
		print("[CombatManager] %s was defeated!" % target["name"])
	else:
		print("[CombatManager] %s dealt %d damage to %s." % [attacker["name"], final_damage, target["name"]])
	
	return true

func _resolve_defend(defender: Dictionary, parameters: Dictionary) -> bool:
	# Grant defensive bonus until next turn
	defender["defense_bonus"] = defender.get("defense_bonus", 0) + 5
	print("[CombatManager] %s takes a defensive stance." % defender["name"])
	return true

func _resolve_use_item(user: Dictionary, parameters: Dictionary) -> bool:
	var item_id = parameters.get("item_id", "")
	var target_id = parameters.get("target_id", user["id"])
	
	print("[CombatManager] %s uses item: %s" % [user["name"], item_id])
	# Would interface with inventory system
	return true

func _resolve_cast_spell(caster: Dictionary, target_id: String, parameters: Dictionary) -> bool:
	var spell_id = parameters.get("spell_id", "")
	print("[CombatManager] %s casts spell: %s" % [caster["name"], spell_id])
	# Would interface with MagicManager
	return true

func _resolve_special_ability(user: Dictionary, target_id: String, parameters: Dictionary) -> bool:
	var ability_id = parameters.get("ability_id", "")
	print("[CombatManager] %s uses ability: %s" % [user["name"], ability_id])
	return true

func _resolve_flee(entity: Dictionary) -> bool:
	# Flee success based on speed/initiative vs enemies
	var flee_chance = 50  # Base 50%
	var roll = randi_range(1, 100)
	
	if roll <= flee_chance:
		entity["is_alive"] = false  # Remove from combat
		print("[CombatManager] %s successfully fled!" % entity["name"])
		
		# Check if entire party fled
		if _check_all_players_fled():
			end_combat(false)  # Fleeing counts as defeat
			return true
		return true
	else:
		print("[CombatManager] %s failed to flee!" % entity["name"])
		return false

func _check_all_players_fled() -> bool:
	for combatant in initiative_order:
		if combatant.get("type", "") == "player" and combatant.get("is_alive", true):
			return false
	return true

func get_combat_state() -> Dictionary:
	return {
		"state": current_state,
		"round": combat_round,
		"current_turn_index": current_turn_index,
		"current_entity_id": current_entity_id,
		"combatants": combatants.duplicate(),
		"initiative_order": initiative_order.duplicate()
	}
