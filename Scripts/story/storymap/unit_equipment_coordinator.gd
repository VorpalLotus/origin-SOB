# =============================================================================
# UNIT EQUIPMENT COORDINATOR - Service Layer
# =============================================================================
# Handles all equipment business logic and validation
# Used by UI, cutscenes, AI, scripted events, etc.
# Pure service - no UI dependencies
# =============================================================================

extends Node
class_name UnitEquipmentCoordinator

# =============================================================================
# SIGNALS - Business events that UI can listen to
# =============================================================================
signal equipment_changed(unit_id: String, slot_type: String, old_item, new_item)
signal equipment_operation_failed(unit_id: String, operation: String, reason: String)

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_connect_event_bus()

func _connect_event_bus():
	"""Connect to EventBus for equipment requests"""
	if EventBus:
		# Listen for equipment operation requests
		if EventBus.has_signal("equip_item_requested"):
			EventBus.equip_item_requested.connect(_on_equip_item_requested)
		if EventBus.has_signal("unequip_item_requested"):
			EventBus.unequip_item_requested.connect(_on_unequip_item_requested)

# =============================================================================
# PUBLIC API - Pure business logic
# =============================================================================
func equip_blood_item(unit_id: String, item) -> bool:
	"""Equip blood item to unit"""
	var validation = _validate_equip_operation(unit_id, item, "blood_item")
	if not validation.valid:
		equipment_operation_failed.emit(unit_id, "equip_blood_item", validation.reason)
		return false
	
	# Get current equipped item for event
	var old_item = _get_equipped_blood_item(unit_id)
	
	# Unequip current item first if exists
	if old_item:
		if not _unequip_blood_item_internal(unit_id):
			equipment_operation_failed.emit(unit_id, "equip_blood_item", "Failed to unequip current item")
			return false
	
	# Equip new item
	var success = ArmyManager.equip_blood_item(unit_id, item)
	if success:
		ArmyInventory.remove_blood_item(item)
		equipment_changed.emit(unit_id, "blood_item", old_item, item)
		return true
	else:
		equipment_operation_failed.emit(unit_id, "equip_blood_item", "ArmyManager operation failed")
		return false

func unequip_blood_item(unit_id: String) -> bool:
	"""Unequip blood item from unit"""
	if not _validate_unit(unit_id):
		equipment_operation_failed.emit(unit_id, "unequip_blood_item", "Invalid unit")
		return false
	
	var old_item = _get_equipped_blood_item(unit_id)
	if not old_item:
		equipment_operation_failed.emit(unit_id, "unequip_blood_item", "No blood item equipped")
		return false
	
	return _unequip_blood_item_internal(unit_id)

func equip_accessory(unit_id: String, item, slot_index: int = -1) -> bool:
	"""Equip accessory to unit (auto-find slot if slot_index is -1)"""
	var validation = _validate_equip_operation(unit_id, item, "accessory")
	if not validation.valid:
		equipment_operation_failed.emit(unit_id, "equip_accessory", validation.reason)
		return false
	
	# Auto-find slot if not specified
	if slot_index == -1:
		slot_index = _find_empty_accessory_slot(unit_id)
		if slot_index == -1:
			equipment_operation_failed.emit(unit_id, "equip_accessory", "No empty accessory slots")
			return false
	
	# Validate slot
	if not _validate_accessory_slot(unit_id, slot_index):
		equipment_operation_failed.emit(unit_id, "equip_accessory", "Invalid accessory slot")
		return false
	
	# Get current equipped item for event
	var old_item = _get_equipped_accessory(unit_id, slot_index)
	
	# Unequip current item if exists
	if old_item:
		if not _unequip_accessory_internal(unit_id, slot_index):
			equipment_operation_failed.emit(unit_id, "equip_accessory", "Failed to unequip current item")
			return false
	
	# Equip new item
	var success = ArmyManager.equip_accessory(unit_id, item, slot_index)
	if success:
		# Remove from inventory using ArmyInventory's API
		if not ArmyInventory.remove_accessory(item):
			# Rollback if we can't remove from inventory
			ArmyManager.unequip_accessory(unit_id, slot_index)
			equipment_operation_failed.emit(unit_id, "equip_accessory", "Failed to remove item from inventory")
			return false
		
		equipment_changed.emit(unit_id, "accessory_%d" % slot_index, old_item, item)
		return true
	else:
		equipment_operation_failed.emit(unit_id, "equip_accessory", "ArmyManager operation failed")
		return false

func unequip_accessory(unit_id: String, slot_index: int) -> bool:
	"""Unequip accessory from specific slot"""
	if not _validate_unit(unit_id):
		equipment_operation_failed.emit(unit_id, "unequip_accessory", "Invalid unit")
		return false
	
	if not _validate_accessory_slot(unit_id, slot_index):
		equipment_operation_failed.emit(unit_id, "unequip_accessory", "Invalid accessory slot")
		return false
	
	var old_item = _get_equipped_accessory(unit_id, slot_index)
	if not old_item:
		equipment_operation_failed.emit(unit_id, "unequip_accessory", "No accessory in slot %d" % slot_index)
		return false
	
	return _unequip_accessory_internal(unit_id, slot_index)

# =============================================================================
# QUERY API - For UI and other systems
# =============================================================================
func get_unit_equipment_data(unit_id: String) -> Dictionary:
	"""Get complete equipment data for unit"""
	if not _validate_unit(unit_id):
		return {}
	
	return ArmyManager.get_unit_display_data(unit_id).get("equipment", {})

func can_equip_item(unit_id: String, item, item_type: String) -> Dictionary:
	"""Check if item can be equipped (returns validation result)"""
	return _validate_equip_operation(unit_id, item, item_type)

func get_available_equipment_slots(unit_id: String) -> Dictionary:
	"""Get info about available equipment slots"""
	if not _validate_unit(unit_id):
		return {}
	
	return {
		"blood_item_available": _get_equipped_blood_item(unit_id) == null,
		"empty_accessory_slots": _get_empty_accessory_slots(unit_id),
		"max_accessory_slots": 2
	}

# =============================================================================
# EVENTBUS HANDLERS
# =============================================================================
func _on_equip_item_requested(unit_id: String, item, item_type: String, slot_index: int = -1):
	"""Handle equip requests from EventBus"""
	match item_type:
		"blood_item":
			equip_blood_item(unit_id, item)
		"accessory":
			equip_accessory(unit_id, item, slot_index)
		_:
			equipment_operation_failed.emit(unit_id, "equip_item", "Unknown item type: %s" % item_type)

func _on_unequip_item_requested(unit_id: String, item_type: String, slot_index: int = -1):
	"""Handle unequip requests from EventBus"""
	match item_type:
		"blood_item":
			unequip_blood_item(unit_id)
		"accessory":
			unequip_accessory(unit_id, slot_index)
		_:
			equipment_operation_failed.emit(unit_id, "unequip_item", "Unknown item type: %s" % item_type)

# =============================================================================
# INTERNAL OPERATIONS
# =============================================================================
func _unequip_blood_item_internal(unit_id: String) -> bool:
	"""Internal blood item unequip operation"""
	var old_item = _get_equipped_blood_item(unit_id)
	if not old_item:
		return false
	
	var success = ArmyManager.unequip_blood_item(unit_id)
	if success:
		ArmyInventory.add_blood_item(old_item)
		equipment_changed.emit(unit_id, "blood_item", old_item, null)
		return true
	return false

func _unequip_accessory_internal(unit_id: String, slot_index: int) -> bool:
	"""Internal accessory unequip operation"""
	var old_item = _get_equipped_accessory(unit_id, slot_index)
	if not old_item:
		return false
	
	var success = ArmyManager.unequip_accessory(unit_id, slot_index)
	if success:
		ArmyInventory.add_accessory(old_item)
		equipment_changed.emit(unit_id, "accessory_%d" % slot_index, old_item, null)
		return true
	return false

# =============================================================================
# VALIDATION
# =============================================================================
func _validate_equip_operation(unit_id: String, item, item_type: String) -> Dictionary:
	"""Validate equipment operation"""
	var result = {"valid": false, "reason": ""}
	
	if not _validate_unit(unit_id):
		result.reason = "Invalid unit"
		return result
	
	if not item:
		result.reason = "Invalid item"
		return result
	
	# Check if item exists in inventory
	match item_type:
		"blood_item":
			if not ArmyInventory.has_blood_item(item):
				result.reason = "Blood item not in inventory"
				return result
		"accessory":
			if not ArmyInventory.has_accessory(item):
				result.reason = "Accessory not in inventory"
				return result
		_:
			result.reason = "Unknown item type"
			return result
	
	result.valid = true
	return result

func _validate_unit(unit_id: String) -> bool:
	"""Validate unit exists and is alive"""
	if unit_id.is_empty():
		return false
	
	if ArmyManager.has_method("has_unit"):
		if not ArmyManager.has_unit(unit_id):
			return false
	
	if ArmyManager.has_method("is_alive"):
		if not ArmyManager.is_alive(unit_id):
			return false
	
	return true

func _validate_accessory_slot(unit_id: String, slot_index: int) -> bool:
	"""Validate accessory slot index"""
	return slot_index >= 0 and slot_index < 2  # Assuming 2 accessory slots

# =============================================================================
# UTILITY QUERIES
# =============================================================================
func _get_equipped_blood_item(unit_id: String):
	"""Get currently equipped blood item"""
	var equipment_comp = ArmyManager.get_unit_component(unit_id, "equipment")
	if not equipment_comp:
		return null
	
	return equipment_comp.get("equipped_blood_item", null)

func _get_equipped_accessory(unit_id: String, slot_index: int):
	"""Get equipped accessory in specific slot"""
	var equipment_comp = ArmyManager.get_unit_component(unit_id, "equipment")
	if not equipment_comp:
		return null
	
	var accessories = equipment_comp.get("equipped_accessories", [])
	if accessories.size() <= slot_index:
		return null
	
	return accessories[slot_index]

func _find_empty_accessory_slot(unit_id: String) -> int:
	"""Find first empty accessory slot"""
	for i in range(2):  # Assuming 2 accessory slots
		if not _get_equipped_accessory(unit_id, i):
			return i
	return -1

func _get_empty_accessory_slots(unit_id: String) -> Array:
	"""Get list of empty accessory slot indices"""
	var empty_slots = []
	for i in range(2):  # Assuming 2 accessory slots
		if not _get_equipped_accessory(unit_id, i):
			empty_slots.append(i)
	return empty_slots

# =============================================================================
# DEBUG
# =============================================================================
func debug_unit_equipment(unit_id: String):
	"""Debug equipment state for unit"""
	print("=== UNIT EQUIPMENT DEBUG: %s ===" % unit_id)
	
	if not _validate_unit(unit_id):
		print("Unit is invalid or dead")
		return
	
	var equipment_data = get_unit_equipment_data(unit_id)
	print("Blood Item: %s" % str(equipment_data.get("blood_item", "None")))
	
	var accessories = equipment_data.get("accessories", [])
	for i in range(2):
		if accessories.size() > i and accessories[i]:
			print("Accessory Slot %d: %s" % [i, accessories[i].name])
		else:
			print("Accessory Slot %d: Empty" % i)
	
	var slots_info = get_available_equipment_slots(unit_id)
	print("Available slots: %s" % str(slots_info))
	print("================================")
