# ============================================================================
# MERCHANT SYSTEM - Business Logic Only (UI removed)
# ============================================================================
# Handles: Pricing, transactions, inventory validation, merchant area connections
# UI Management: Moved to UnifiedUIManager
# ============================================================================

extends Node
class_name MerchantSystem

# ============================================================================
# PRICING SETTINGS
# ============================================================================
@export_group("Pricing Settings")
@export var buy_price_multiplier: float = 1.0
@export var sell_price_multiplier: float = 0.6
@export var rarity_price_multipliers: Dictionary = {
	Rarity.Type.COMMON: 1.0,
	Rarity.Type.RARE: 2.0,
	Rarity.Type.EPIC: 4.0,
	Rarity.Type.LEGENDARY: 8.0
}

@export_group("Transaction Settings")
@export var allow_selling_to_merchants: bool = true
@export var auto_connect_delay: float = 0.5

# ============================================================================
# SYSTEM STATE - Business logic only
# ============================================================================
var connected_areas: Array[MerchantArea2D] = []
var active_merchant_data: Dictionary = {}  # Store current merchant info for transactions

# ============================================================================
# SIGNALS - Business events only
# ============================================================================
signal merchant_interaction_started(merchant_id: String)
signal merchant_interaction_ended(merchant_id: String) 
signal item_purchased(item: Resource, merchant_id: String, price: int)
signal item_sold(item: Resource, merchant_id: String, price: int)
signal transaction_failed(reason: String)

# ============================================================================
# SETUP - Find merchant areas only
# ============================================================================
func _ready():
	_validate_army_inventory()
	get_tree().create_timer(auto_connect_delay).timeout.connect(_connect_to_merchant_areas)
	_connect_to_event_bus()
	print("MerchantSystem: Business logic initialized")

func _validate_army_inventory() -> bool:
	"""Validate army inventory is available"""
	return ArmyInventory != null

func _connect_to_event_bus():
	"""Connect to transaction events from UI"""
	# UI will send these events when player interacts with shop
	if EventBus.has_signal("item_purchase_requested"):
		EventBus.item_purchase_requested.connect(_on_item_purchase_requested)
	if EventBus.has_signal("item_sell_requested"):
		EventBus.item_sell_requested.connect(_on_item_sell_requested)

func _connect_to_merchant_areas():
	"""Find and connect to all MerchantArea2D nodes"""
	var merchant_areas = _find_merchant_areas()
	
	for area in merchant_areas:
		_connect_merchant_area(area)
	
	print("MerchantSystem: Connected to %d merchant areas" % connected_areas.size())

func _find_merchant_areas() -> Array[MerchantArea2D]:
	"""Find all MerchantArea2D nodes in the scene tree"""
	var areas: Array[MerchantArea2D] = []
	_recursive_find_merchant_areas(get_tree().root, areas)
	return areas

func _recursive_find_merchant_areas(node: Node, areas: Array[MerchantArea2D]):
	"""Recursively search for MerchantArea2D nodes"""
	if node is MerchantArea2D:
		areas.append(node as MerchantArea2D)
	
	for child in node.get_children():
		_recursive_find_merchant_areas(child, areas)

func _connect_merchant_area(area: MerchantArea2D):
	"""Connect to a specific merchant area"""
	if area in connected_areas or not area.is_valid_merchant():
		return
	
	# Connect selection signal - this will trigger UI through EventBus
	if not area.merchant_selected.is_connected(_on_merchant_area_selected):
		area.merchant_selected.connect(_on_merchant_area_selected)
	
	connected_areas.append(area)
	print("MerchantSystem: Connected to merchant: %s" % area.merchant_id)

# ============================================================================
# MERCHANT AREA EVENTS - Trigger UI through EventBus
# ============================================================================
func _on_merchant_area_selected(merchant_id: String, inventory_tier: Resource):
	"""Handle merchant area selection - trigger UI"""
	print("Merchant area selected: %s" % merchant_id)
	
	if not _validate_merchant_interaction(merchant_id, inventory_tier):
		return
	
	# Store merchant data for transactions
	active_merchant_data = {
		"merchant_id": merchant_id,
		"inventory_tier": inventory_tier
	}
	
	# Trigger UI through EventBus (UnifiedUIManager will handle)
	EventBus.merchant_selected.emit(merchant_id, inventory_tier)
	
	# Business signal
	merchant_interaction_started.emit(merchant_id)

func _validate_merchant_interaction(merchant_id: String, inventory_tier: Resource) -> bool:
	"""Validate merchant interaction"""
	if not inventory_tier or not (inventory_tier is MerchantInventoryTier):
		_show_error("Invalid inventory tier for merchant: " + merchant_id)
		return false
	
	if not inventory_tier.is_valid():
		_show_error("Inventory tier validation failed")
		return false
	
	if not _validate_army_inventory():
		_show_error("Army inventory not available")
		return false
	
	return true

# ============================================================================
# PRICING SYSTEM - Pure business logic
# ============================================================================
func calculate_buy_price(item: Resource) -> int:
	"""Calculate buy price for an item"""
	var base_price = _get_item_base_value(item)
	var rarity_multiplier = _get_rarity_multiplier(item)
	var final_price = int(base_price * rarity_multiplier * buy_price_multiplier)
	return max(final_price, 1)

func calculate_sell_price(item: Resource) -> int:
	"""Calculate sell price for an item"""
	var base_price = _get_item_base_value(item)
	var rarity_multiplier = _get_rarity_multiplier(item)
	var final_price = int(base_price * rarity_multiplier * sell_price_multiplier)
	return max(final_price, 1)

func get_item_display_price(item: Resource, is_buying: bool) -> int:
	"""Get display price for UI"""
	if is_buying:
		return calculate_buy_price(item)
	else:
		return calculate_sell_price(item)

func _get_item_base_value(item: Resource) -> int:
	"""Get base value from item"""
	if not item or not "base_value" in item:
		return 100
	return item.base_value

func _get_rarity_multiplier(item: Resource) -> float:
	"""Get rarity multiplier for item"""
	if not item or not "rarity" in item:
		return 1.0
	
	var rarity_enum: Rarity.Type
	
	if typeof(item.rarity) == TYPE_STRING:
		rarity_enum = Rarity.string_to_rarity(item.rarity)
	elif typeof(item.rarity) == TYPE_INT:
		rarity_enum = Rarity.clamp_legacy_index(item.rarity)
	else:
		rarity_enum = item.rarity
	
	return rarity_price_multipliers.get(rarity_enum, 1.0)

# ============================================================================
# TRANSACTION HANDLING - Core business logic
# ============================================================================
func _on_item_purchase_requested(item: Resource, merchant_id: String):
	"""Handle item purchase request from UI"""
	if not _validate_active_merchant(merchant_id):
		return
	
	var price = calculate_buy_price(item)
	_execute_purchase(item, merchant_id, price)

func _on_item_sell_requested(item: Resource, merchant_id: String):
	"""Handle item sell request from UI"""
	if not allow_selling_to_merchants:
		transaction_failed.emit("Selling not allowed at this merchant")
		return
	
	if not _validate_active_merchant(merchant_id):
		return
	
	var price = calculate_sell_price(item)
	_execute_sale(item, merchant_id, price)

func _execute_purchase(item: Resource, merchant_id: String, price: int):
	"""Execute item purchase transaction"""
	var army_inv = ArmyInventory
	
	# Validate currency
	if not army_inv.has_Divinity(price):
		transaction_failed.emit("Not enough Divinity (%d needed, %d available)" % [price, army_inv.get_Divinity()])
		return
	
	# Validate inventory space
	if not _can_add_item_to_inventory(item, army_inv):
		transaction_failed.emit("Inventory full")
		return
	
	# Create new item instance
	var purchased_item = _create_item_instance(item)
	if not purchased_item:
		transaction_failed.emit("Failed to create item")
		return
	
	# Execute transaction
	if army_inv.spend_Divinity(price) and _add_item_to_inventory(purchased_item, army_inv):
		# Success - emit business signals
		item_purchased.emit(purchased_item, merchant_id, price)
		if EventBus.has_signal("item_purchased"):
			EventBus.item_purchased.emit(purchased_item, merchant_id, "player")
		
		# Tell UI to refresh
		if EventBus.has_signal("merchant_transaction_completed"):
			EventBus.merchant_transaction_completed.emit("purchase", purchased_item, price)
		
		print("Purchased %s for %d Divinity" % [_get_item_name(purchased_item), price])
	else:
		transaction_failed.emit("Purchase failed")

func _execute_sale(item: Resource, merchant_id: String, price: int):
	"""Execute item sale transaction"""
	var army_inv = ArmyInventory
	
	if _remove_item_from_inventory(item, army_inv) and army_inv.add_Divinity(price):
		# Success - emit business signals
		item_sold.emit(item, merchant_id, price)
		if EventBus.has_signal("equipment_changed"):
			EventBus.equipment_changed.emit("player", "inventory", item, null)
		
		# Tell UI to refresh
		if EventBus.has_signal("merchant_transaction_completed"):
			EventBus.merchant_transaction_completed.emit("sale", item, price)
		
		print("Sold %s for %d Divinity" % [_get_item_name(item), price])
	else:
		transaction_failed.emit("Sale failed. The item may no longer be in your inventory.")

func _validate_active_merchant(merchant_id: String) -> bool:
	"""Validate we have an active merchant for transactions"""
	if active_merchant_data.is_empty():
		transaction_failed.emit("No active merchant")
		return false
	
	if active_merchant_data.get("merchant_id", "") != merchant_id:
		transaction_failed.emit("Merchant ID mismatch")
		return false
	
	return true

# ============================================================================
# INVENTORY INTEGRATION - Keep all business logic
# ============================================================================
func _can_add_item_to_inventory(item: Resource, army_inv: ArmyInventory) -> bool:
	"""Check if item can be added to army inventory"""
	if item is AbilityBook:
		return true
	
	var space_info = army_inv.get_space_info()
	return not space_info.equipment_space_full

func _add_item_to_inventory(item: Resource, army_inv: ArmyInventory) -> bool:
	"""Add item to army inventory"""
	if item is BloodItem:
		return army_inv.add_blood_item(item as BloodItem)
	elif item is AbilityBook:
		return army_inv.add_ability_book(item as AbilityBook, 1)
	elif item is ItemData:
		return army_inv.add_accessory(item as ItemData)
	
	return false

func _remove_item_from_inventory(item: Resource, army_inv: ArmyInventory) -> bool:
	"""Remove item from army inventory"""
	if item is BloodItem:
		return army_inv.remove_blood_item(item as BloodItem)
	elif item is AbilityBook:
		return army_inv.remove_ability_book(item.item_id, 1)
	elif item is ItemData:
		return army_inv.remove_accessory(item as ItemData)
	
	return false

func _create_item_instance(template: Resource) -> Resource:
	"""Create a new item instance from template"""
	if template is AbilityBook:
		return template
	
	if template.has_method("duplicate"):
		var new_item = template.duplicate(true)
		if "equipped_by_unit_id" in new_item:
			new_item.equipped_by_unit_id = ""
		return new_item
	
	return template

# ============================================================================
# UTILITY METHODS
# ============================================================================
func end_merchant_interaction():
	"""End current merchant interaction"""
	var merchant_id = active_merchant_data.get("merchant_id", "")
	active_merchant_data.clear()
	merchant_interaction_ended.emit(merchant_id)

func get_current_currency() -> int:
	"""Get current player currency"""
	return ArmyInventory.get_Divinity() if _validate_army_inventory() else 0

func can_afford_item(item: Resource) -> bool:
	"""Check if player can afford item"""
	var price = calculate_buy_price(item)
	return get_current_currency() >= price

func _get_item_name(item: Resource) -> String:
	"""Get item name safely"""
	if not item or not "name" in item:
		return "Unknown Item"
	return item.name

func _show_error(message: String):
	"""Show error message"""
	print("MerchantSystem Error: %s" % message)
	transaction_failed.emit(message)

# ============================================================================
# PUBLIC API FOR UI
# ============================================================================
func get_active_merchant_id() -> String:
	"""Get currently active merchant ID"""
	return active_merchant_data.get("merchant_id", "")

func get_active_merchant_inventory() -> Resource:
	"""Get active merchant inventory"""
	return active_merchant_data.get("inventory_tier", null)

# ============================================================================
# MERCHANT AREA MANAGEMENT
# ============================================================================
func set_merchant_interactions_enabled(enabled: bool):
	"""Enable/disable all merchant area interactions"""
	for area in connected_areas:
		if is_instance_valid(area):
			area.set_interaction_enabled(enabled)

func add_merchant_area(area: MerchantArea2D):
	"""Manually add a merchant area"""
	if area and area not in connected_areas:
		_connect_merchant_area(area)

func remove_merchant_area(area: MerchantArea2D):
	"""Remove a merchant area"""
	if area in connected_areas:
		if area.merchant_selected.is_connected(_on_merchant_area_selected):
			area.merchant_selected.disconnect(_on_merchant_area_selected)
		connected_areas.erase(area)
