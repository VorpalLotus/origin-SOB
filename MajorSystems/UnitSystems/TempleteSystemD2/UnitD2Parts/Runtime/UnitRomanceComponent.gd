extends RefCounted
class_name UnitRomanceComponent

# ============================================================================
# RUNTIME ROMANCE DATA - Pure data container
# ============================================================================
var unit_id: String = ""

# Sexual & Romantic Orientation
var orientation: int = 2  # BI default

# Anatomy (static, but could change via transformation/magic)
var has_penis: bool = true
var has_vagina: bool = true
var penis_size: float = 1.0
var genital_depth: float = 1.0
var stamina: float = 0.5
var is_monogamous: bool = true 

# Unit type flags
var is_bonded_pair: bool = false
var is_bonded_group: bool = false

# Represents these characters (for combo units)
var represents_characters: Array[String] = []

# Traits & personality (merged from UnitTraitsComponent)
var tags: Array[String] = []
var personal_preferences: Array[String] = []  # Simplified to string IDs
var beauty_type: String = ""
var personality_type: String = ""

# ============================================================================
# 🎯 STANDARD TEMPLATE INITIALIZATION INTERFACE
# ============================================================================

func initialize_from_template(template_data: Dictionary) -> bool:
	"""STANDARD INTERFACE: Initialize from template data provided by GameUnitState"""
	print("🏗️ UnitRomanceComponent: Initializing %s from template" % unit_id)
	
	# Copy all romance data directly from template
	orientation = int(template_data.get("orientation", 2))
	has_penis = template_data.get("has_penis", true)
	has_vagina = template_data.get("has_vagina", true)
	penis_size = float(template_data.get("penis_size", 1.0))
	genital_depth = float(template_data.get("genital_depth", 1.0))
	stamina = float(template_data.get("stamina", 0.5))
	is_monogamous = template_data.get("is_monogamous", true)
	
	# Unit type flags
	is_bonded_pair = template_data.get("is_bonded_pair", false)
	is_bonded_group = template_data.get("is_bonded_group", false)
	
	# Characters represented (for combo units)
	represents_characters = template_data.get("represents_characters", []).duplicate()
	
	# Traits and personality
	tags = template_data.get("tags", []).duplicate()
	personal_preferences = template_data.get("personal_preferences", []).duplicate()  # Already converted to string IDs by template
	beauty_type = template_data.get("beauty_type", "")
	personality_type = template_data.get("personality_type", "")
	
	print("💕 UnitRomanceComponent: Initialized for %s - Orientation: %d, Beauty: %s, Personality: %s" % [unit_id, orientation, beauty_type, personality_type])
	return true

# ============================================================================
# BASIC TRAIT HELPERS - Simple data access only
# ============================================================================

func has_tag(tag: String) -> bool:
	"""Check if unit has a specific tag"""
	return tags.has(tag)

func has_personal_preferences(personal_preferences_id: String) -> bool:
	"""Check if unit has a specific personal_preferences"""
	return personal_preferences.has(personal_preferences_id)

func add_tag(tag: String) -> void:
	"""Add a tag if not already present"""
	if not tags.has(tag):
		tags.append(tag)

func remove_tag(tag: String) -> void:
	"""Remove a tag"""
	tags.erase(tag)

func add_personal_preferences(personal_preferences_id: String) -> void:
	"""Add a personal_preferences if not already present"""
	if not personal_preferences.has(personal_preferences_id):
		personal_preferences.append(personal_preferences_id)

func remove_personal_preferences(personal_preferences_id: String) -> void:
	"""Remove a personal_preferences"""
	personal_preferences.erase(personal_preferences_id)

# ============================================================================
# DEBUG AND UTILITY
# ============================================================================

func debug_info() -> String:
	"""Get debug information about this component"""
	return "Romance: Orient:%d Beauty:%s Personality:%s Tags:%d personal_preferences:%d" % [orientation, beauty_type, personality_type, tags.size(), personal_preferences.size()]

func get_component_type() -> String:
	"""Get component type for GameUnitState"""
	return "romance"

func validate_component() -> bool:
	"""Validate component data integrity"""
	var valid = true
	
	if orientation < 0 or orientation > 3:
		print("❌ UnitRomanceComponent: Invalid orientation %d for unit %s" % [orientation, unit_id])
		valid = false
	
	if stamina < 0.0 or stamina > 1.0:
		print("❌ UnitRomanceComponent: Invalid stamina %.2f for unit %s" % [stamina, unit_id])
		valid = false
	
	return valid

# ============================================================================
# STATIC HELPER METHODS
# ============================================================================

static func create_default_component(target_unit_id: String) -> UnitRomanceComponent:
	"""Create a component with default values"""
	var component = UnitRomanceComponent.new()
	component.unit_id = target_unit_id
	return component

static func create_component_from_template(target_unit_id: String, template_data: Dictionary) -> UnitRomanceComponent:
	"""Create component from template data"""
	var component = UnitRomanceComponent.new()
	component.unit_id = target_unit_id
	component.initialize_from_template(template_data)
	return component
