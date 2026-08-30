extends Node

## Magic Manager - Singleton
## 
## Manages spell systems, magic schools, spell casting,
## magical effects, and mana resource management.

signal spell_cast(caster_id: String, spell_data: Dictionary)
signal spell_effect_applied(effect_data: Dictionary)
signal mana_changed(entity_id: String, current_mana: int, max_mana: int)
signal school_learned(entity_id: String, school_id: String)

# Magic schools as defined in GDD
enum MagicSchool {
	NONE,
	ARCANE,          // General arcane magic
	FIRE,            // Pyromancy
	ICE,             // Cryomancy
	LIGHTNING,       // Electromancy
	EARTH,           // Geomancy
	HOLY,            // Divine light magic
	DARK,            // Shadow/Necromancy
	ENCHANTMENT,     // Mind-affecting magic
	ILLUSION,        // Deception magic
	ABJURATION,      // Protective magic
	CONJURATION,     // Summoning magic
	TRANSFORMATION,  // Polymorph/buff magic
	CHRONOMANCY      // Time magic (rare)
}

# Spell targeting types
enum TargetType {
	SELF,
	SINGLE_TARGET,
	AOE_CIRCLE,
	AOE_CONE,
	LINE,
	AUTO_TARGET
}

# Current state
var registered_spells: Dictionary = {}  # spell_id -> SpellData
var active_effects: Array = []  # Currently active magical effects
var magic_schools_unlocked: Array = []

func _ready() -> void:
	_initialize_spell_database()
	print("[MagicManager] Magic system initialized.")

func _initialize_spell_database() -> void:
	# Define base spells for each school
	# In production, this would load from JSON data files
	
	registered_spells = {
		# Arcane Spells
		"arcane_magic_missile": {
			"id": "arcane_magic_missile",
			"name": "Magic Missile",
			"school": MagicSchool.ARCANE,
			"tier": 1,
			"mana_cost": 5,
			"target_type": TargetType.SINGLE_TARGET,
			"range": 30,
			"effect": {
				"type": "damage",
				"damage_type": "arcane",
				"base_damage": 15,
				"damage_scaling": "intelligence"
			},
			"description": "Fires a bolt of pure arcane energy at the target."
		},
		"arcane_mana_shield": {
			"id": "arcane_mana_shield",
			"name": "Mana Shield",
			"school": MagicSchool.ARCANE,
			"tier": 2,
			"mana_cost": 20,
			"target_type": TargetType.SELF,
			"range": 0,
			"effect": {
				"type": "buff",
				"stat": "mana_shield",
				"value": 50,
				"duration": 60  # seconds
			},
			"description": "Converts mana into a protective shield."
		},
		
		# Fire Spells
		"fire_fireball": {
			"id": "fire_fireball",
			"name": "Fireball",
			"school": MagicSchool.FIRE,
			"tier": 2,
			"mana_cost": 25,
			"target_type": TargetType.AOE_CIRCLE,
			"range": 40,
			"aoe_radius": 5,
			"effect": {
				"type": "damage",
				"damage_type": "fire",
				"base_damage": 40,
				"damage_scaling": "intelligence",
				"apply_status": "burning"
			},
			"description": "Hurls a blazing sphere of fire that explodes on impact."
		},
		"fire_flame_strike": {
			"id": "fire_flame_strike",
			"name": "Flame Strike",
			"school": MagicSchool.FIRE,
			"tier": 3,
			"mana_cost": 35,
			"target_type": TargetType.AOE_CIRCLE,
			"range": 50,
			"aoe_radius": 8,
			"effect": {
				"type": "damage",
				"damage_type": "fire",
				"base_damage": 70,
				"damage_scaling": "intelligence"
			},
			"description": "Calls down a pillar of divine fire."
		},
		
		# Ice Spells
		"ice_frostbolt": {
			"id": "ice_frostbolt",
			"name": "Frostbolt",
			"school": MagicSchool.ICE,
			"tier": 1,
			"mana_cost": 8,
			"target_type": TargetType.SINGLE_TARGET,
			"range": 35,
			"effect": {
				"type": "damage",
				"damage_type": "ice",
				"base_damage": 12,
				"damage_scaling": "intelligence",
				"apply_status": "slowed"
			},
			"description": "Launches a bolt of frost that slows the target."
		},
		"ice_blizzard": {
			"id": "ice_blizzard",
			"name": "Blizzard",
			"school": MagicSchool.ICE,
			"tier": 4,
			"mana_cost": 50,
			"target_type": TargetType.AOE_CIRCLE,
			"range": 60,
			"aoe_radius": 15,
			"effect": {
				"type": "damage_over_time",
				"damage_type": "ice",
				"tick_damage": 15,
				"tick_interval": 2,
				"duration": 10,
				"apply_status": "slowed"
			},
			"description": "Summons a fierce blizzard in the target area."
		},
		
		# Lightning Spells
		"lightning_shock": {
			"id": "lightning_shock",
			"name": "Lightning Shock",
			"school": MagicSchool.LIGHTNING,
			"tier": 1,
			"mana_cost": 6,
			"target_type": TargetType.SINGLE_TARGET,
			"range": 30,
			"effect": {
				"type": "damage",
				"damage_type": "lightning",
				"base_damage": 18,
				"damage_scaling": "intelligence"
			},
			"description": "Strikes the target with a bolt of lightning."
		},
		"lightning_chain_lightning": {
			"id": "lightning_chain_lightning",
			"name": "Chain Lightning",
			"school": MagicSchool.LIGHTNING,
			"tier": 3,
			"mana_cost": 40,
			"target_type": TargetType.AUTO_TARGET,
			"range": 40,
			"max_targets": 5,
			"effect": {
				"type": "damage",
				"damage_type": "lightning",
				"base_damage": 35,
				"damage_scaling": "intelligence",
				"chain_reduction": 0.2  # 20% less damage per chain
			},
			"description": "Lightning arcs between multiple targets."
		},
		
		# Holy Spells
		"holy_heal": {
			"id": "holy_heal",
			"name": "Heal",
			"school": MagicSchool.HOLY,
			"tier": 1,
			"mana_cost": 15,
			"target_type": TargetType.SINGLE_TARGET,
			"range": 25,
			"effect": {
				"type": "heal",
				"base_heal": 30,
				"healing_scaling": "wisdom"
			},
			"description": "Restores health to a friendly target."
		},
		"holy_resurrection": {
			"id": "holy_resurrection",
			"name": "Resurrection",
			"school": MagicSchool.HOLY,
			"tier": 5,
			"mana_cost": 100,
			"target_type": TargetType.SINGLE_TARGET,
			"range": 10,
			"effect": {
				"type": "resurrect",
				"hp_percent": 50,
				"mana_percent": 50
			},
			"description": "Brings a fallen ally back to life."
		},
		
		# Dark Spells
		"dark_shadow_bolt": {
			"id": "dark_shadow_bolt",
			"name": "Shadow Bolt",
			"school": MagicSchool.DARK,
			"tier": 1,
			"mana_cost": 7,
			"target_type": TargetType.SINGLE_TARGET,
			"range": 30,
			"effect": {
				"type": "damage",
				"damage_type": "shadow",
				"base_damage": 16,
				"damage_scaling": "intelligence"
			},
			"description": "Hurls a bolt of shadow energy."
		},
		"dark_life_drain": {
			"id": "dark_life_drain",
			"name": "Life Drain",
			"school": MagicSchool.DARK,
			"tier": 2,
			"mana_cost": 20,
			"target_type": TargetType.SINGLE_TARGET,
			"range": 20,
			"effect": {
				"type": "drain",
				"damage": 25,
				"heal_caster_percent": 50
			},
			"description": "Drains life from the target and heals the caster."
		},
		
		# Abjuration Spells
		"abjuration_dispelling": {
			"id": "abjuration_dispelling",
			"name": "Dispel Magic",
			"school": MagicSchool.ABJURATION,
			"tier": 2,
			"mana_cost": 25,
			"target_type": TargetType.SINGLE_TARGET,
			"range": 30,
			"effect": {
				"type": "dispel",
				"max_tier": 3,
				"success_chance": 0.8
			},
			"description": "Removes magical effects from the target."
		},
		"abjuration_counterspell": {
			"id": "abjuration_count",
			"name": "Counterspell",
			"school": MagicSchool.ABJURATION,
			"tier": 3,
			"mana_cost": 30,
			"target_type": TargetType.AUTO_TARGET,
			"range": 40,
			"effect": {
				"type": "counter",
				"interrupt_spell": true,
				"success_chance": 0.9
			},
			"description": "Interrupts an enemy's spellcasting."
		}
	}

func cast_spell(caster_id: String, spell_id: String, target_id: String = "", parameters: Dictionary = {}) -> bool:
	if not registered_spells.has(spell_id):
		print("[MagicManager] Unknown spell: ", spell_id)
		return false
	
	var spell = registered_spells[spell_id]
	
	# Check if caster has enough mana
	var caster_mana = _get_entity_mana(caster_id)
	var caster_max_mana = _get_entity_max_mana(caster_id)
	
	if caster_mana < spell.mana_cost:
		print("[MagicManager] Not enough mana to cast %s" % spell.name)
		return false
	
	# Deduct mana
	_modify_entity_mana(caster_id, -spell.mana_cost)
	
	# Validate target
	if not _validate_target(spell, target_id):
		print("[MagicManager] Invalid target for spell.")
		# Refund mana
		_modify_entity_mana(caster_id, spell.mana_cost)
		return false
	
	# Cast the spell
	print("[MagicManager] %s casts %s" % [caster_id, spell.name])
	spell_cast.emit(caster_id, spell)
	
	# Apply spell effects
	_apply_spell_effects(caster_id, spell, target_id, parameters)
	
	return true

func _validate_target(spell: Dictionary, target_id: String) -> bool:
	match spell.target_type:
		TargetType.SELF:
			return true  # Always valid
		TargetType.SINGLE_TARGET:
			return target_id != ""
		TargetType.AOE_CIRCLE, TargetType.AOE_CONE:
			return target_id != ""  # Target represents center point
		TargetType.LINE:
			return target_id != ""  # Target represents endpoint
		TargetType.AUTO_TARGET:
			return true  # System will find targets
	return false

func _apply_spell_effects(caster_id: String, spell: Dictionary, target_id: String, parameters: Dictionary) -> void:
	var effect = spell.get("effect", {})
	
	match effect.get("type", ""):
		"damage":
			_apply_damage_effect(caster_id, spell, target_id, effect)
		"damage_over_time":
			_apply_dot_effect(caster_id, spell, target_id, effect)
		"heal":
			_apply_heal_effect(caster_id, spell, target_id, effect)
		"buff":
			_apply_buff_effect(caster_id, spell, target_id, effect)
		"debuff":
			_apply_debuff_effect(caster_id, spell, target_id, effect)
		"summon":
			_apply_summon_effect(caster_id, spell, effect)
		"teleport":
			_apply_teleport_effect(caster_id, spell, parameters)
		"resurrect":
			_apply_resurrect_effect(caster_id, spell, target_id, effect)
		"dispel":
			_apply_dispel_effect(caster_id, spell, target_id, effect)
		"drain":
			_apply_drain_effect(caster_id, spell, target_id, effect)

func _apply_damage_effect(caster_id: String, spell: Dictionary, target_id: String, effect: Dictionary) -> void:
	var base_damage = effect.get("base_damage", 0)
	var scaling_stat = effect.get("damage_scaling", "")
	var scaling_value = _get_entity_stat(caster_id, scaling_stat)
	var scaling_multiplier = 0.5  # 50% of stat value
	
	var final_damage = base_damage + int(scaling_value * scaling_multiplier)
	
	# Apply damage type modifiers
	var damage_type = effect.get("damage_type", "physical")
	final_damage = _apply_damage_modifiers(final_damage, damage_type, target_id)
	
	# Deal damage through CombatManager if available
	if CombatManager:
		CombatManager.take_action(CombatManager.ActionType.CAST_SPELL, target_id, {
			"spell_id": spell.id,
			"damage": final_damage,
			"damage_type": damage_type
		})
	
	spell_effect_applied.emit({
		"spell_id": spell.id,
		"target_id": target_id,
		"effect_type": "damage",
		"value": final_damage
	})

func _apply_heal_effect(caster_id: String, spell: Dictionary, target_id: String, effect: Dictionary) -> void:
	var base_heal = effect.get("base_heal", 0)
	var scaling_stat = effect.get("healing_scaling", "")
	var scaling_value = _get_entity_stat(caster_id, scaling_stat)
	var scaling_multiplier = 0.5
	
	var final_heal = base_heal + int(scaling_value * scaling_multiplier)
	
	# Would interface with entity health system
	print("[MagicManager] Healed %s for %d HP" % [target_id, final_heal])
	
	spell_effect_applied.emit({
		"spell_id": spell.id,
		"target_id": target_id,
		"effect_type": "heal",
		"value": final_heal
	})

func _apply_dot_effect(caster_id: String, spell: Dictionary, target_id: String, effect: Dictionary) -> void:
	var tick_damage = effect.get("tick_damage", 0)
	var tick_interval = effect.get("tick_interval", 1)
	var duration = effect.get("duration", 10)
	var num_ticks = int(duration / tick_interval)
	
	active_effects.append({
		"source_id": caster_id,
		"target_id": target_id,
		"spell_id": spell.id,
		"effect_type": "damage_over_time",
		"damage_type": effect.get("damage_type", "arcane"),
		"tick_damage": tick_damage,
		"tick_interval": tick_interval,
		"ticks_remaining": num_ticks,
		"status_effect": effect.get("apply_status", "")
	})
	
	print("[MagicManager] Applied DoT to %s (%d ticks)" % [target_id, num_ticks])

func _apply_buff_effect(caster_id: String, spell: Dictionary, target_id: String, effect: Dictionary) -> void:
	var duration = effect.get("duration", 60)
	
	active_effects.append({
		"source_id": caster_id,
		"target_id": target_id if target_id != "" else caster_id,
		"spell_id": spell.id,
		"effect_type": "buff",
		"stat": effect.get("stat", ""),
		"value": effect.get("value", 0),
		"duration_remaining": duration
	})
	
	print("[MagicManager] Applied buff to %s" % [target_id if target_id != "" else caster_id])

func _apply_debuff_effect(caster_id: String, spell: Dictionary, target_id: String, effect: Dictionary) -> void:
	var duration = effect.get("duration", 30)
	
	active_effects.append({
		"source_id": caster_id,
		"target_id": target_id,
		"spell_id": spell.id,
		"effect_type": "debuff",
		"stat": effect.get("stat", ""),
		"value": effect.get("value", 0),
		"duration_remaining": duration
	})
	
	print("[MagicManager] Applied debuff to %s" % [target_id])

func _apply_summon_effect(caster_id: String, spell: Dictionary, effect: Dictionary) -> void:
	var summon_type = effect.get("summon_type", "")
	var duration = effect.get("duration", 60)
	
	print("[MagicManager] Summoned %s for %d seconds" % [summon_type, duration])
	# Would create summon entity

func _apply_teleport_effect(caster_id: String, spell: Dictionary, parameters: Dictionary) -> void:
	var destination = parameters.get("destination", Vector3.ZERO)
	print("[MagicManager] Teleported %s to %s" % [caster_id, destination])
	# Would teleport entity

func _apply_resurrect_effect(caster_id: String, spell: Dictionary, target_id: String, effect: Dictionary) -> void:
	var hp_percent = effect.get("hp_percent", 50)
	var mana_percent = effect.get("mana_percent", 50)
	
	print("[MagicManager] Resurrected %s with %d%% HP" % [target_id, hp_percent])
	# Would resurrect target entity

func _apply_dispel_effect(caster_id: String, spell: Dictionary, target_id: String, effect: Dictionary) -> void:
	var max_tier = effect.get("max_tier", 3)
	var success_chance = effect.get("success_chance", 0.8)
	
	# Remove buffs/debuffs from target
	var removed_count = 0
	for i in range(active_effects.size() - 1, -1, -1):
		var eff = active_effects[i]
		if eff.target_id == target_id and eff.spell_id != spell.id:
			if randf() < success_chance:
				active_effects.remove_at(i)
				removed_count += 1
	
	print("[MagicManager] Dispeled %d effects from %s" % [removed_count, target_id])

func _apply_drain_effect(caster_id: String, spell: Dictionary, target_id: String, effect: Dictionary) -> void:
	var damage = effect.get("damage", 0)
	var heal_percent = effect.get("heal_caster_percent", 50)
	
	# Damage target
	_apply_damage_effect(caster_id, spell, target_id, {
		"base_damage": damage,
		"damage_type": "shadow"
	})
	
	# Heal caster
	var heal_amount = int(damage * (heal_percent / 100.0))
	_modify_entity_health(caster_id, heal_amount)
	
	print("[MagicManager] Drained %d from %s" % [damage, target_id])

func _apply_damage_modifiers(damage: int, damage_type: String, target_id: String) -> int:
	# Apply resistances/vulnerabilities
	# This would interface with entity stat system
	var resistance = _get_entity_resistance(target_id, damage_type)
	
	if resistance > 0:
		damage = int(damage * (1 - resistance / 100.0))
	elif resistance < 0:
		damage = int(damage * (1 + abs(resistance) / 100.0))
	
	return max(1, damage)

# Entity stat accessors (placeholders - would interface with entity system)
func _get_entity_mana(entity_id: String) -> int:
	return 100  # Default

func _get_entity_max_mana(entity_id: String) -> int:
	return 100

func _modify_entity_mana(entity_id: String, amount: int) -> void:
	mana_changed.emit(entity_id, _get_entity_mana(entity_id) + amount, _get_entity_max_mana(entity_id))

func _get_entity_health(entity_id: String) -> int:
	return 100

func _modify_entity_health(entity_id: String, amount: int) -> void:
	pass

func _get_entity_stat(entity_id: String, stat_name: String) -> int:
	match stat_name:
		"intelligence":
			return 20
		"wisdom":
			return 15
		"spell_power":
			return 30
	return 10

func _get_entity_resistance(entity_id: String, damage_type: String) -> int:
	return 0  # No resistance by default

func learn_spell(entity_id: String, spell_id: String) -> bool:
	if not registered_spells.has(spell_id):
		return false
	
	var spell = registered_spells[spell_id]
	print("[MagicManager] %s learned spell: %s" % [entity_id, spell.name])
	return true

func unlearn_spell(entity_id: String, spell_id: String) -> bool:
	print("[MagicManager] %s forgot spell: %s" % [entity_id, spell_id])
	return true

func unlock_magic_school(entity_id: String, school: MagicSchool) -> void:
	if school not in magic_schools_unlocked:
		magic_schools_unlocked.append(school)
		school_learned.emit(entity_id, MagicSchool.keys()[school])
		print("[MagicManager] %s unlocked school: %s" % [entity_id, MagicSchool.keys()[school]])

func get_spell_by_id(spell_id: String) -> Dictionary:
	return registered_spells.get(spell_id, {})

func get_spells_by_school(school: MagicSchool) -> Array:
	var spells = []
	for spell_id in registered_spells:
		var spell = registered_spells[spell_id]
		if spell.school == school:
			spells.append(spell)
	return spells

func get_available_spells(entity_id: String) -> Array:
	# Return spells the entity knows/can cast
	# Would interface with entity's known spells
	return []

func update_active_effects(delta: float) -> void:
	# Process duration-based effects
	for i in range(active_effects.size() - 1, -1, -1):
		var effect = active_effects[i]
		
		if effect.has("duration_remaining"):
			effect["duration_remaining"] -= delta
			if effect["duration_remaining"] <= 0:
				active_effects.remove_at(i)
				continue
		
		if effect.effect_type == "damage_over_time":
			effect["time_accumulated"] = effect.get("time_accumulated", 0) + delta
			if effect["time_accumulated"] >= effect.tick_interval:
				effect["time_accumulated"] = 0
				# Apply tick damage
				_apply_damage_effect(effect.source_id, registered_spells.get(effect.spell_id, {}), effect.target_id, {
					"base_damage": effect.tick_damage,
					"damage_type": effect.damage_type
				})
				
				effect["ticks_remaining"] -= 1
				if effect["ticks_remaining"] <= 0:
					active_effects.remove_at(i)
