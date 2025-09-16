# UnitTagComponent.gd
# 🎯 WHAT THIS DOES: Stores simple tags and unit type classification only
# 🚫 WHAT THIS DOES NOT DO: Complex state management, meta data, calculations
# 🌳 DEPENDENCY TREE:
#    ↑ Used by: GameUnitState (as component data)
#    ↓ Depends on: Base Godot types only

extends RefCounted
class_name UnitTagComponent

# =============================================================================
# SIMPLE TAG DATA - Just the essentials
# =============================================================================

# General purpose tags for gameplay systems
var tags: Array[String] = []
var unit_id: String = ""
# Unit type for combat/interaction rules
var unit_type: String = "humanoid"  # "humanoid", "beast", "construct", "dragon", etc.

# =============================================================================
# INITIALIZATION
# =============================================================================

func _init():
	tags = []
	unit_type = "humanoid"

# =============================================================================
# SIMPLE QUERIES - Basic tag checking
# =============================================================================

func has_tag(tag: String) -> bool:
	"""Check if unit has a specific tag"""
	return tags.has(tag)

func has_any_tags(tag_list: Array[String]) -> bool:
	"""Check if unit has any of the specified tags"""
	for tag in tag_list:
		if tags.has(tag):
			return true
	return false

func has_all_tags(tag_list: Array[String]) -> bool:
	"""Check if unit has all of the specified tags"""
	for tag in tag_list:
		if not tags.has(tag):
			return false
	return true

func get_all_tags() -> Array[String]:
	"""Get copy of all tags"""
	return tags.duplicate()

func get_tag_count() -> int:
	"""Get total number of tags"""
	return tags.size()

# =============================================================================
# TAG MANAGEMENT - Used by GameUnitState mutations
# =============================================================================

func add_tag(tag: String) -> bool:
	"""Add a tag if not already present, returns true if added"""
	if tags.has(tag):
		return false
	tags.append(tag)
	return true

func remove_tag(tag: String) -> bool:
	"""Remove a tag if present, returns true if removed"""
	var index = tags.find(tag)
	if index != -1:
		tags.remove_at(index)
		return true
	return false

func clear_all_tags() -> void:
	"""Remove all tags"""
	tags.clear()

# =============================================================================
# SIMPLE HELPERS
# =============================================================================

func is_unit_type(type: String) -> bool:
	"""Check if unit is of specific type"""
	return unit_type == type
