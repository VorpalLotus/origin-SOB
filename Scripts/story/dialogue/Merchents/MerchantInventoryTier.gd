# ============================================================================
# MERCHANT INVENTORY TIER RESOURCE - Simple Unlimited Stock
# ============================================================================
# Save as: MerchantInventoryTier.gd
@tool
extends Resource
class_name MerchantInventoryTier

# ============================================================================
# TIER INFO
# ============================================================================
@export_group("Tier Info")
@export var tier_name: String = ""  # "Basic Gear", "Advanced Equipment", etc.

@export_group("Available Items")
# Drag items directly into inspector - all have unlimited stock
@export var available_blood_items: Array[BloodItem] = []
@export var available_ability_books: Array[AbilityBook] = []
@export var available_accessories: Array[ItemData] = []

# Legacy support - can still use item IDs if needed
@export var additional_item_ids: Array[String] = []

@export_group("Display")
@export var tier_description: String = ""
@export var unlock_message: String = ""

# ============================================================================
# ITEM ACCESS METHODS
# ============================================================================
func get_all_items() -> Array:
	"""Get all items as Resource objects"""
	var all_items: Array = []
	
	# Add all dragged resources
	all_items.append_array(available_blood_items)
	all_items.append_array(available_ability_books)
	all_items.append_array(available_accessories)
	
	return all_items

func get_all_item_ids() -> Array[String]:
	"""Get all item IDs as strings (for backwards compatibility)"""
	var item_ids: Array[String] = []
	
	# Extract IDs from dragged resources
	for item in available_blood_items:
		if item and item.item_id != "":
			item_ids.append(item.item_id)
	
	for book in available_ability_books:
		if book and book.item_id != "":
			item_ids.append(book.item_id)
	
	for accessory in available_accessories:
		if accessory and accessory.item_id != "":
			item_ids.append(accessory.item_id)
	
	# Add any additional string IDs
	item_ids.append_array(additional_item_ids)
	
	return item_ids

func get_items_by_type(item_type: String) -> Array:
	"""Get items of specific type"""
	match item_type.to_lower():
		"blood_item", "blooditem":
			return available_blood_items.filter(func(item): return item != null)
		"ability_book", "abilitybook", "book":
			return available_ability_books.filter(func(item): return item != null)
		"accessory", "itemdata":
			return available_accessories.filter(func(item): return item != null)
		_:
			return []

func get_item_by_id(item_id: String) -> Resource:
	"""Find item by ID across all types"""
	# Check blood items
	for item in available_blood_items:
		if item and item.item_id == item_id:
			return item
	
	# Check ability books
	for book in available_ability_books:
		if book and book.item_id == item_id:
			return book
	
	# Check accessories
	for accessory in available_accessories:
		if accessory and accessory.item_id == item_id:
			return accessory
	
	return null

func has_item(item_id: String) -> bool:
	"""Check if tier contains item with given ID"""
	return get_item_by_id(item_id) != null or item_id in additional_item_ids

func can_purchase_item(item_id: String, quantity: int = 1, unit_id: String = "") -> Dictionary:
	"""Check if item can be purchased (always true for unlimited stock)"""
	var item = get_item_by_id(item_id)
	if not item:
		return {"can_purchase": false, "reason": "item_not_found"}
	
	return {"can_purchase": true, "reason": "unlimited_stock"}

func purchase_item(item_id: String, quantity: int = 1, unit_id: String = "") -> Dictionary:
	"""Purchase item (always succeeds for unlimited stock)"""
	var item = get_item_by_id(item_id)
	if not item:
		return {"success": false, "reason": "item_not_found", "item": null}
	
	return {
		"success": true, 
		"reason": "purchase_successful", 
		"item": item,
		"quantity": quantity
	}

# ============================================================================
# ITEM MANAGEMENT
# ============================================================================
func add_item(item: Resource) -> bool:
	"""Add an item to the appropriate array"""
	if not item:
		return false
	
	if item is BloodItem:
		if not (item as BloodItem) in available_blood_items:
			available_blood_items.append(item as BloodItem)
			return true
	elif item is AbilityBook:
		if not (item as AbilityBook) in available_ability_books:
			available_ability_books.append(item as AbilityBook)
			return true
	elif item is ItemData:
		if not (item as ItemData) in available_accessories:
			available_accessories.append(item as ItemData)
			return true
	
	return false

func remove_item(item: Resource) -> bool:
	"""Remove an item from the tier"""
	if not item:
		return false
	
	if item is BloodItem and item in available_blood_items:
		available_blood_items.erase(item)
		return true
	elif item is AbilityBook and item in available_ability_books:
		available_ability_books.erase(item)
		return true
	elif item is ItemData and item in available_accessories:
		available_accessories.erase(item)
		return true
	
	return false

func remove_item_by_id(item_id: String) -> bool:
	"""Remove item by ID"""
	var item = get_item_by_id(item_id)
	if item:
		return remove_item(item)
	
	# Check additional IDs
	if item_id in additional_item_ids:
		additional_item_ids.erase(item_id)
		return true
	
	return false

# ============================================================================
# UTILITY METHODS
# ============================================================================
func get_total_item_count() -> int:
	"""Get total number of items in this tier"""
	return (available_blood_items.size() + 
			available_ability_books.size() + 
			available_accessories.size() + 
			additional_item_ids.size())

func is_valid() -> bool:
	"""Check if tier is properly configured"""
	return (not tier_name.is_empty() and 
			get_total_item_count() > 0)

func get_rarity_distribution() -> Dictionary:
	"""Get count of items by rarity"""
	var distribution = {}
	
	for item in get_all_items():
		var rarity = "common"
		if item.has_method("get") and item.get("rarity"):
			rarity = item.rarity
		elif item.has_property("rarity"):
			rarity = item.rarity
		
		distribution[rarity] = distribution.get(rarity, 0) + 1
	
	return distribution

func get_items_by_rarity(rarity: String) -> Array:
	"""Get all items of specific rarity"""
	var items = []
	for item in get_all_items():
		var item_rarity = "common"
		if item.has_method("get") and item.get("rarity"):
			item_rarity = item.rarity
		elif item.has_property("rarity"):
			item_rarity = item.rarity
		
		if item_rarity.to_lower() == rarity.to_lower():
			items.append(item)
	
	return items

# ============================================================================
# DEBUG/EDITOR HELPERS
# ============================================================================
func _validate_property(property: Dictionary) -> void:
	"""Validate properties in editor"""
	if property.name == "tier_name" and tier_name.is_empty():
		property.hint_string = "Enter a descriptive name for this tier"

func get_debug_info() -> String:
	"""Get debug information about this tier"""
	var info = []
	info.append("Tier: %s" % tier_name)
	info.append("Blood Items: %d" % available_blood_items.size())
	info.append("Ability Books: %d" % available_ability_books.size())
	info.append("Accessories: %d" % available_accessories.size())
	info.append("Additional IDs: %d" % additional_item_ids.size())
	info.append("Total Items: %d" % get_total_item_count())
	info.append("Stock: Unlimited for all items")
	
	return "\n".join(info)

func get_inventory_summary() -> String:
	"""Get human-readable inventory summary"""
	var summary = []
	summary.append("=== %s ===" % tier_name)
	
	if available_blood_items.size() > 0:
		summary.append("Blood Items (%d):" % available_blood_items.size())
		for item in available_blood_items:
			if item:
				summary.append("  • %s (%s)" % [item.name, item.rarity])
	
	if available_ability_books.size() > 0:
		summary.append("Ability Books (%d):" % available_ability_books.size())
		for book in available_ability_books:
			if book:
				summary.append("  • %s (%s)" % [book.name, book.rarity])
	
	if available_accessories.size() > 0:
		summary.append("Accessories (%d):" % available_accessories.size())
		for accessory in available_accessories:
			if accessory:
				summary.append("  • %s (%s)" % [accessory.name, accessory.rarity])
	
	summary.append("Stock: Unlimited")
	return "\n".join(summary)

# ============================================================================
# SERIALIZATION
# ============================================================================
func serialize() -> Dictionary:
	"""Convert to dictionary for saving"""
	var data = {
		"tier_name": tier_name,
		"tier_description": tier_description,
		"unlock_message": unlock_message,
		"additional_item_ids": additional_item_ids
	}
	
	# Serialize resource arrays as item IDs for save compatibility
	data["blood_item_ids"] = []
	for item in available_blood_items:
		if item and item.item_id != "":
			data["blood_item_ids"].append(item.item_id)
	
	data["ability_book_ids"] = []
	for book in available_ability_books:
		if book and book.item_id != "":
			data["ability_book_ids"].append(book.item_id)
	
	data["accessory_ids"] = []
	for accessory in available_accessories:
		if accessory and accessory.item_id != "":
			data["accessory_ids"].append(accessory.item_id)
	
	return data

static func deserialize(data: Dictionary) -> MerchantInventoryTier:
	"""Create MerchantInventoryTier from dictionary data"""
	var tier = MerchantInventoryTier.new()
	
	tier.tier_name = data.get("tier_name", "")
	tier.tier_description = data.get("tier_description", "")
	tier.unlock_message = data.get("unlock_message", "")
	tier.additional_item_ids = data.get("additional_item_ids", [])
	
	# Note: Resource arrays would need to be populated by loading system
	# that has access to item databases/registries
	
	return tier
