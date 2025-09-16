# UnitEquipComponent.gd
# 🎯 WHAT THIS DOES: Stores currently equipped items data and listens to equipment events
# 🚫 WHAT THIS DOES NOT DO: Inventory storage, equipment logic, validation
# 🌳 DEPENDENCY TREE:
#    ↑ Used by: GameUnitState (as component data)
#    ↓ Depends on: BloodItem, ItemData classes
#should have logic for inilizlign
extends RefCounted
class_name UnitEquipComponent

# =============================================================================
# UNIT IDENTITY
# =============================================================================
var unit_id: String = ""

# =============================================================================
# EQUIPPED ITEMS DATA - What the unit currently has equipped
# =============================================================================
# Primary equipment slot
var equipped_blood_item: BloodItem = null
# Accessory slots (limited to 2)
var equipped_accessories: Array[ItemData] = []
# Equipment-derived data (calculated elsewhere, stored here)
var passive_abilities: Array[String] = []      # From equipped items
var equipment_tags: Array[String] = []         # Combined tags from gear
var equipped_item = null  
# =============================================================================
# INITIALIZATION
# =============================================================================
func _init():
	# Initialize with empty accessory slots
	equipped_accessories = [null, null]
	# Connect to EventBus for equipment changes
	_connect_to_equipment_events()

func _connect_to_equipment_events():
	"""Connect to EventBus equipment events for this unit"""
	EventBus.equipment_equipped.connect(_on_equipment_equipped)
	EventBus.equipment_unequipped.connect(_on_equipment_unequipped)
	EventBus.equipment_passives_updated.connect(_on_passives_updated)
	EventBus.equipment_tags_updated.connect(_on_tags_updated)

# =============================================================================
# EVENTBUS HANDLERS - Pure state mutations from equipment events
# =============================================================================

func _on_equipment_equipped(target_unit_id: String, slot: String, item):
	# Only handle events for this unit
	if target_unit_id != unit_id:
		return
	
	match slot:
		"blood_item":
			equipped_blood_item = item
		"accessory_1":
			if equipped_accessories.size() > 0:
				equipped_accessories[0] = item
		"accessory_2":
			if equipped_accessories.size() > 1:
				equipped_accessories[1] = item

func _on_equipment_unequipped(target_unit_id: String, slot: String):
	# Only handle events for this unit
	if target_unit_id != unit_id:
		return
	
	match slot:
		"blood_item":
			equipped_blood_item = null
		"accessory_1":
			if equipped_accessories.size() > 0:
				equipped_accessories[0] = null
		"accessory_2":
			if equipped_accessories.size() > 1:
				equipped_accessories[1] = null

func _on_passives_updated(target_unit_id: String, new_passives: Array[String]):
	# Only handle events for this unit
	if target_unit_id != unit_id:
		return
	
	passive_abilities = new_passives

func _on_tags_updated(target_unit_id: String, new_tags: Array[String]):
	# Only handle events for this unit
	if target_unit_id != unit_id:
		return
	
	equipment_tags = new_tags

# =============================================================================
# SIMPLE QUERIES - No complex logic, just data access
# =============================================================================
func has_blood_item() -> bool:
	return equipped_blood_item != null

func get_equipped_accessory_count() -> int:
	var count = 0
	for accessory in equipped_accessories:
		if accessory != null:
			count += 1
	return count

func is_accessory_slot_empty(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= equipped_accessories.size():
		return false
	return equipped_accessories[slot_index] == null

func get_all_equipped_items() -> Array:
	var items = []
	if equipped_blood_item:
		items.append(equipped_blood_item)
	for accessory in equipped_accessories:
		if accessory:
			items.append(accessory)
	return items

func get_unit_id() -> String:
	return unit_id

#
# =============================================================================
# GETTER FUNCTIONS - Add these to your existing queries section
# =============================================================================

func get_equipped_blood_item() -> BloodItem:
	"""Get the equipped blood item (null if none)"""
	return equipped_blood_item

func get_equipped_accessories() -> Array[ItemData]:
	"""Get copy of equipped accessories array"""
	return equipped_accessories.duplicate()

func get_equipped_accessory(slot_index: int) -> ItemData:
	"""Get accessory from specific slot (null if empty/invalid slot)"""
	if slot_index < 0 or slot_index >= equipped_accessories.size():
		return null
	return equipped_accessories[slot_index]

func get_passive_abilities() -> Array[String]:
	"""Get copy of passive abilities from equipment"""
	return passive_abilities.duplicate()

func get_equipment_tags() -> Array[String]:
	"""Get copy of equipment tags"""
	return equipment_tags.duplicate()

func has_passive_ability(ability_name: String) -> bool:
	"""Check if unit has specific passive ability from equipment"""
	return ability_name in passive_abilities

func has_equipment_tag(tag_name: String) -> bool:
	"""Check if unit has specific equipment tag"""
	return tag_name in equipment_tags

func get_equipment_summary() -> Dictionary:
	"""Get complete equipment summary for display/serialization"""
	return {
		"blood_item": equipped_blood_item,
		"accessories": equipped_accessories.duplicate(),
		"passive_abilities": passive_abilities.duplicate(),
		"equipment_tags": equipment_tags.duplicate(),
		"total_equipped_items": get_all_equipped_items().size()
	}

func is_fully_equipped() -> bool:
	"""Check if all equipment slots are filled"""
	return has_blood_item() and get_equipped_accessory_count() == 2

func get_empty_accessory_slots() -> Array[int]:
	"""Get indices of empty accessory slots"""
	var empty_slots: Array[int] = []
	for i in range(equipped_accessories.size()):
		if equipped_accessories[i] == null:
			empty_slots.append(i)
	return empty_slots
