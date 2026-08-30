extends Node

## Economy Manager - Singleton
## 
## Manages in-game economy, currency systems, vendor interactions,
## item trading, and economic balance across the 13 planes.

signal currency_changed(entity_id: String, currency_type: String, amount: int)
signal transaction_completed(transaction_data: Dictionary)
signal vendor_refreshed(vendor_id: String)
signal market_price_updated(item_id: String, new_price: int)

# Currency types as per GDD
enum CurrencyType {
	GOLD,       // Standard gold coins
	SILVER,     // Silver coins (100 silver = 1 gold)
	COPPER,     // Copper coins (100 copper = 1 silver)
	PLATINUM,   // Platinum coins (100 gold = 1 platinum)
	GEMSTONE,   // Precious gems (variable value)
	PLANE_CRYSTAL,  // Planar crystals (rare currency from different planes)
	AESTRUM       // Ancient/celestial currency (endgame)
}

# Conversion rates
var currency_conversion_rates = {
	CurrencyType.COPPER: 1,
	CurrencyType.SILVER: 100,      # 1 silver = 100 copper
	CurrencyType.GOLD: 10000,      # 1 gold = 100 silver = 10,000 copper
	CurrencyType.PLATINUM: 1000000, # 1 platinum = 100 gold
	CurrencyType.GEMSTONE: 50000,   # Base gem value in copper
	CurrencyType.PLANE_CRYSTAL: 250000, # Rare planar currency
	CurrencyType.AESTRUM: 10000000   # Endgame currency
}

# Economic state
var global_market_prices: Dictionary = {}  # item_id -> base_price
var vendor_inventories: Dictionary = {}  # vendor_id -> inventory_data
var player_currencies: Dictionary = {}  # entity_id -> {currency_type: amount}
var economic_multipliers: Dictionary = {}  # plane_id -> price_multiplier

func _ready() -> void:
	_initialize_economy()
	print("[EconomyManager] Economy system initialized.")

func initialize() -> void:
	_initialize_economy()
	_load_vendor_templates()

func _initialize_economy() -> void:
	# Set base market prices for common items
	global_market_prices = {
		"health_potion": 5000,        # 50 silver (in copper)
		"mana_potion": 6000,          # 60 silver
		"iron_sword": 25000,          # 2.5 gold
		"steel_sword": 75000,         # 7.5 gold
		"magic_staff": 150000,        # 15 gold
		"leather_armor": 40000,       # 4 gold
		"chain_mail": 120000,         # 12 gold
		"plate_armor": 300000,        # 30 gold
		"bread": 50,                  # 5 copper
		"meat": 150,                  # 15 copper
		"cheese": 200,                # 2 silver
		"torch": 25,                  # 2-3 copper
		"rope": 100,                  # 1 silver
		"lockpick": 500,              # 5 silver
		"healing_scroll": 3000,       # 30 silver
		"teleport_scroll": 50000,     # 5 gold
		"identification_scroll": 1000 # 10 silver
	}
	
	# Set economic multipliers per plane
	economic_multipliers = {
		1: 1.0,    # Material Plane - standard prices
		2: 1.5,    # Ethereal Plane - higher due to scarcity
		3: 1.8,    # Shadow Plane - dangerous, expensive
		4: 2.0,    # Fire Plane - very expensive
		5: 1.7,    # Water Plane
		6: 1.6,    # Earth Plane - good for metals/armors
		7: 1.8,    # Air Plane
		8: 3.0,    # Celestial Plane - premium divine goods
		9: 2.5,    # Fiendish Plane - dark arts premium
		10: 2.2,   # Astral Plane
		11: 5.0,   # Temporal Plane - extremely rare items
		12: 1.5,   # Dream Plane - unusual economy
		13: 10.0   # The Void - nearly impossible to trade
	}

func _load_vendor_templates() -> void:
	# Define vendor templates
	vendor_inventories = {
		"general_merchant": {
			"name": "General Merchant",
			"type": "general",
			"gold_available": 50000,  # 5 gold in copper
			"inventory": [
				{"item_id": "health_potion", "quantity": 10, "price_modifier": 1.0},
				{"item_id": "mana_potion", "quantity": 8, "price_modifier": 1.0},
				{"item_id": "bread", "quantity": 50, "price_modifier": 1.0},
				{"item_id": "meat", "quantity": 30, "price_modifier": 1.0},
				{"item_id": "torch", "quantity": 20, "price_modifier": 1.0},
				{"item_id": "rope", "quantity": 10, "price_modifier": 1.0}
			],
			"buys_items": true,
			"buy_price_modifier": 0.5  # Vendors buy at 50% of sell price
		},
		"weaponsmith": {
			"name": "Weaponsmith",
			"type": "weapons",
			"gold_available": 200000,  # 20 gold
			"inventory": [
				{"item_id": "iron_sword", "quantity": 5, "price_modifier": 1.0},
				{"item_id": "steel_sword", "quantity": 3, "price_modifier": 1.2},
				{"item_id": "iron_axe", "quantity": 4, "price_modifier": 1.0},
				{"item_id": "steel_dagger", "quantity": 8, "price_modifier": 0.9},
				{"item_id": "bow", "quantity": 3, "price_modifier": 1.1},
				{"item_id": "arrows", "quantity": 100, "price_modifier": 1.0}
			],
			"buys_items": true,
			"buy_price_modifier": 0.6
		},
		"armorer": {
			"name": "Armorer",
			"type": "armor",
			"gold_available": 300000,  # 30 gold
			"inventory": [
				{"item_id": "leather_armor", "quantity": 4, "price_modifier": 1.0},
				{"item_id": "chain_mail", "quantity": 2, "price_modifier": 1.1},
				{"item_id": "plate_armor", "quantity": 1, "price_modifier": 1.3},
				{"item_id": "leather_helmet", "quantity": 6, "price_modifier": 1.0},
				{"item_id": "shield", "quantity": 5, "price_modifier": 1.0}
			],
			"buys_items": true,
			"buy_price_modifier": 0.55
		},
		"mage_tower": {
			"name": "Mage Tower Vendor",
			"type": "magic",
			"gold_available": 500000,  # 50 gold
			"inventory": [
				{"item_id": "magic_staff", "quantity": 2, "price_modifier": 1.2},
				{"item_id": "mana_potion", "quantity": 15, "price_modifier": 0.9},
				{"item_id": "healing_scroll", "quantity": 10, "price_modifier": 1.0},
				{"item_id": "teleport_scroll", "quantity": 3, "price_modifier": 1.5},
				{"item_id": "identification_scroll", "quantity": 20, "price_modifier": 1.0},
				{"item_id": "spell_component_pouch", "quantity": 5, "price_modifier": 1.0}
			],
			"buys_items": true,
			"buy_price_modifier": 0.4  # Magic items have poor resale
		},
		"black_market": {
			"name": "Black Market Dealer",
			"type": "illegal",
			"gold_available": 1000000,  # 100 gold
			"inventory": [
				{"item_id": "poison", "quantity": 5, "price_modifier": 2.0},
				{"item_id": "lockpick", "quantity": 15, "price_modifier": 1.5},
				{"item_id": "disguise_kit", "quantity": 3, "price_modifier": 1.8},
				{"item_id": "stolen_goods", "quantity": 10, "price_modifier": 0.3},
				{"item_id": "dark_artifact", "quantity": 1, "price_modifier": 5.0}
			],
			"buys_items": true,
			"buy_price_modifier": 0.3,  # No questions asked, low prices
			"reputation_required": -50  # Requires negative reputation
		}
	}

func get_item_base_price(item_id: String) -> int:
	return global_market_prices.get(item_id, 100)  # Default 1 silver

func get_item_price(item_id: String, plane_id: int = 1, vendor_id: String = "") -> int:
	var base_price = get_item_base_price(item_id)
	
	# Apply plane multiplier
	var plane_multiplier = economic_multipliers.get(plane_id, 1.0)
	var price = int(base_price * plane_multiplier)
	
	# Apply vendor modifier if applicable
	if vendor_id != "" and vendor_inventories.has(vendor_id):
		var vendor = vendor_inventories[vendor_id]
		for item in vendor.get("inventory", []):
			if item.get("item_id") == item_id:
				price = int(price * item.get("price_modifier", 1.0))
				break
	
	return price

func get_currency_amount(entity_id: String, currency_type: CurrencyType) -> int:
	if not player_currencies.has(entity_id):
		player_currencies[entity_id] = {
			CurrencyType.GOLD: 10000,  # Start with 1 gold (in copper)
			CurrencyType.SILVER: 0,
			CurrencyType.COPPER: 0,
			CurrencyType.PLATINUM: 0,
			CurrencyType.GEMSTONE: 0,
			CurrencyType.PLANE_CRYSTAL: 0,
			CurrencyType.AESTRUM: 0
		}
	
	return player_currencies[entity_id].get(currency_type, 0)

func add_currency(entity_id: String, currency_type: CurrencyType, amount: int) -> void:
	if not player_currencies.has(entity_id):
		player_currencies[entity_id] = {}
	
	var current = player_currencies[entity_id].get(currency_type, 0)
	player_currencies[entity_id][currency_type] = current + amount
	
	currency_changed.emit(entity_id, CurrencyType.keys()[currency_type], player_currencies[entity_id][currency_type])
	print("[EconomyManager] %s received %d %s" % [entity_id, amount, CurrencyType.keys()[currency_type]])

func remove_currency(entity_id: String, currency_type: CurrencyType, amount: int) -> bool:
	if not player_currencies.has(entity_id):
		return false
	
	var current = player_currencies[entity_id].get(currency_type, 0)
	if current < amount:
		return false
	
	player_currencies[entity_id][currency_type] = current - amount
	
	currency_changed.emit(entity_id, CurrencyType.keys()[currency_type], player_currencies[entity_id][currency_type])
	print("[EconomyManager] %s spent %d %s" % [entity_id, amount, CurrencyType.keys()[currency_type]])
	
	return true

func convert_to_copper(amount: int, from_currency: CurrencyType) -> int:
	return amount * currency_conversion_rates.get(from_currency, 1)

func convert_from_copper(copper_amount: int, to_currency: CurrencyType) -> int:
	return int(copper_amount / currency_conversion_rates.get(to_currency, 1))

func has_enough_currency(entity_id: String, cost: int, currency_type: CurrencyType = CurrencyType.GOLD) -> bool:
	var total_copper = get_total_copper_value(entity_id)
	return total_copper >= cost

func get_total_copper_value(entity_id: String) -> int:
	if not player_currencies.has(entity_id):
		return 0
	
	var total = 0
	for currency_type in player_currencies[entity_id]:
		total += player_currencies[entity_id][currency_type] * currency_conversion_rates.get(currency_type, 1)
	
	return total

func purchase_item(entity_id: String, vendor_id: String, item_id: String, quantity: int = 1) -> bool:
	if not vendor_inventories.has(vendor_id):
		print("[EconomyManager] Vendor not found: ", vendor_id)
		return false
	
	var vendor = vendor_inventories[vendor_id]
	var item_data = null
	
	for item in vendor.get("inventory", []):
		if item.get("item_id") == item_id:
			item_data = item
			break
	
	if item_data == null:
		print("[EconomyManager] Item not available from vendor: ", item_id)
		return false
	
	if item_data.get("quantity", 0) < quantity:
		print("[EconomyManager] Not enough stock available.")
		return false
	
	# Get current plane (default to Material Plane)
	var current_plane = WorldManager.current_plane if WorldManager else 1
	
	# Calculate total cost
	var unit_price = get_item_price(item_id, current_plane, vendor_id)
	var total_cost = unit_price * quantity
	
	# Check if player can afford
	if not has_enough_currency(entity_id, total_cost, CurrencyType.GOLD):
		print("[EconomyManager] Cannot afford: %d copper needed" % total_cost)
		return false
	
	# Deduct currency (prefer larger denominations first)
	_deduct_currency_smart(entity_id, total_cost)
	
	# Add item to player inventory
	_player_add_item(entity_id, item_id, quantity)
	
	# Remove from vendor inventory
	item_data["quantity"] -= quantity
	
	# Add gold to vendor
	vendor["gold_available"] += total_cost
	
	transaction_completed.emit({
		"type": "purchase",
		"entity_id": entity_id,
		"vendor_id": vendor_id,
		"item_id": item_id,
		"quantity": quantity,
		"total_cost": total_cost
	})
	
	print("[EconomyManager] Purchased %d x %s for %d copper" % [quantity, item_id, total_cost])
	return true

func sell_item(entity_id: String, vendor_id: String, item_id: String, quantity: int = 1) -> bool:
	if not vendor_inventories.has(vendor_id):
		return false
	
	var vendor = vendor_inventories[vendor_id]
	
	if not vendor.get("buys_items", false):
		print("[EconomyManager] Vendor does not buy items.")
		return false
	
	# Check if player has the item
	if not _player_has_item(entity_id, item_id, quantity):
		print("[EconomyManager] Player doesn't have enough of this item.")
		return false
	
	# Calculate sell price (vendor buys at reduced rate)
	var base_price = get_item_base_price(item_id)
	var buy_modifier = vendor.get("buy_price_modifier", 0.5)
	var unit_price = int(base_price * buy_modifier)
	var total_value = unit_price * quantity
	
	# Remove item from player
	_player_remove_item(entity_id, item_id, quantity)
	
	# Add currency to player
	add_currency(entity_id, CurrencyType.GOLD, convert_from_copper(total_value, CurrencyType.GOLD))
	
	# Add item to vendor inventory (or increase their gold if they resell immediately)
	var existing_item = null
	for item in vendor.get("inventory", []):
		if item.get("item_id") == item_id:
			existing_item = item
			break
	
	if existing_item:
		existing_item["quantity"] += quantity
	else:
		vendor["inventory"].append({
			"item_id": item_id,
			"quantity": quantity,
			"price_modifier": 1.0
		})
	
	transaction_completed.emit({
		"type": "sale",
		"entity_id": entity_id,
		"vendor_id": vendor_id,
		"item_id": item_id,
		"quantity": quantity,
		"total_value": total_value
	})
	
	print("[EconomyManager] Sold %d x %s for %d copper" % [quantity, item_id, total_value])
	return true

func _deduct_currency_smart(entity_id: String, total_copper_cost: int) -> void:
	# Smart currency deduction: use largest denominations first
	var remaining = total_copper_cost
	
	# Try to deduct from platinum first
	var platinum_rate = currency_conversion_rates[CurrencyType.PLATINUM]
	var platinum_count = min(get_currency_amount(entity_id, CurrencyType.PLATINUM), int(remaining / platinum_rate))
	if platinum_count > 0:
		remove_currency(entity_id, CurrencyType.PLATINUM, platinum_count)
		remaining -= platinum_count * platinum_rate
	
	# Then gold
	var gold_rate = currency_conversion_rates[CurrencyType.GOLD]
	var gold_count = min(get_currency_amount(entity_id, CurrencyType.GOLD), int(remaining / gold_rate))
	if gold_count > 0:
		remove_currency(entity_id, CurrencyType.GOLD, gold_count)
		remaining -= gold_count * gold_rate
	
	# Then silver
	var silver_rate = currency_conversion_rates[CurrencyType.SILVER]
	var silver_count = min(get_currency_amount(entity_id, CurrencyType.SILVER), int(remaining / silver_rate))
	if silver_count > 0:
		remove_currency(entity_id, CurrencyType.SILVER, silver_count)
		remaining -= silver_count * silver_rate
	
	# Finally copper
	if remaining > 0:
		remove_currency(entity_id, CurrencyType.COPPER, remaining)

func _player_add_item(entity_id: String, item_id: String, quantity: int) -> void:
	# Placeholder - would interface with inventory system
	print("[EconomyManager] Added %d x %s to player inventory" % [quantity, item_id])

func _player_remove_item(entity_id: String, item_id: String, quantity: int) -> void:
	# Placeholder - would interface with inventory system
	print("[EconomyManager] Removed %d x %s from player inventory" % [quantity, item_id])

func _player_has_item(entity_id: String, item_id: String, quantity: int) -> bool:
	# Placeholder - would check inventory system
	return true

func refresh_vendor_inventory(vendor_id: String) -> void:
	if not vendor_inventories.has(vendor_id):
		return
	
	var vendor = vendor_inventories[vendor_id]
	
	# Restock items (simple implementation - could be more sophisticated)
	for item in vendor.get("inventory", []):
		var max_stock = randi_range(5, 20)
		item["quantity"] = min(max_stock, item.get("quantity", 0) + randi_range(3, 10))
	
	vendor_refreshed.emit(vendor_id)
	print("[EconomyManager] Vendor %s inventory refreshed." % vendor_id)

def update_market_price(item_id: String, new_price: int) -> void:
	global_market_prices[item_id] = new_price
	market_price_updated.emit(item_id, new_price)
	print("[EconomyManager] Market price updated for %s: %d copper" % [item_id, new_price])

func get_vendor_info(vendor_id: String) -> Dictionary:
	return vendor_inventories.get(vendor_id, {})

func get_all_vendors() -> Array:
	return vendor_inventories.keys()

func get_economy_state() -> Dictionary:
	return {
		"market_prices": global_market_prices.duplicate(),
		"vendor_count": vendor_inventories.size(),
		"currency_rates": currency_conversion_rates.duplicate()
	}
