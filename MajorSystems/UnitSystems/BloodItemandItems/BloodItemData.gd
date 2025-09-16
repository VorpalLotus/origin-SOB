extends Node
# === COMPONENT: BloodItemData.gd ===
# @role         Blood Item Equipment Slot
# @purpose      Store what blood item is equipped, nothing else
# @only_does:   Hold equipped item ID, basic equip/unequip, validation
# @never_does:  Save/load, factory methods, bloodline logic, debugging

class_name BloodItemData

# ============================================================================
# CORE DATA (Just the essentials)
# ============================================================================
@export var equipped_item_id: String = ""

# ============================================================================
# BASIC OPERATIONS (With safety checks)
# ============================================================================
func equip_item(item_id: String) -> bool:
	"""Equip item with validation"""
	if item_id == null or item_id.strip_edges().is_empty():
		push_warning("BloodItemData: Cannot equip empty item ID")
		return false
	
	# Safety: Don't allow path traversal or invalid characters
	if item_id.contains("..") or item_id.contains("/") or item_id.contains("\\"):
		push_warning("BloodItemData: Invalid item ID format: %s" % item_id)
		return false
	
	equipped_item_id = item_id
	return true

func unequip_item() -> String:
	"""Remove equipped item and return old ID"""
	var old_item = equipped_item_id
	equipped_item_id = ""
	return old_item

func clear_slot() -> void:
	"""Empty the equipment slot"""
	equipped_item_id = ""

# ============================================================================
# SIMPLE QUERIES (No complex logic)
# ============================================================================
func has_equipped_item() -> bool:
	"""Check if anything is equipped"""
	return not equipped_item_id.is_empty()

func get_equipped_item_id() -> String:
	"""Get ID of equipped item (defensive copy)"""
	return equipped_item_id

func is_empty() -> bool:
	"""Check if slot is empty"""
	return equipped_item_id.is_empty()

# ============================================================================
# VALIDATION (Safety checks)
# ============================================================================
func validate() -> bool:
	"""Validate component data"""
	# Empty slot is valid
	if equipped_item_id.is_empty():
		return true
	
	# Check for obvious problems
	if equipped_item_id.length() > 64:
		push_warning("BloodItemData: Item ID too long: %s" % equipped_item_id)
		return false
	
	# Check for invalid characters
	if equipped_item_id.contains("..") or equipped_item_id.contains("/"):
		push_warning("BloodItemData: Invalid item ID: %s" % equipped_item_id)
		return false
	
	return true

# ============================================================================
# UTILITY FUNCTIONS (Minimal helpers)
# ============================================================================
func equals(other: BloodItemData) -> bool:
	"""Compare with another blood item slot"""
	if not other or not is_instance_valid(other):
		return false
	
	return equipped_item_id == other.equipped_item_id

func copy_from(other: BloodItemData) -> bool:
	"""Copy data from another slot with validation"""
	if not other or not is_instance_valid(other):
		return false
	
	if not other.validate():
		push_warning("BloodItemData: Cannot copy from invalid slot")
		return false
	
	equipped_item_id = other.equipped_item_id
	return true

func duplicate_slot() -> BloodItemData:
	"""Create a copy of this slot"""
	var copy = BloodItemData.new()
	copy.equipped_item_id = equipped_item_id
	return copy
