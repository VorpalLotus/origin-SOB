# ============================================================================
# UNIT CHARM HEARTS COMPONENT - Template-driven per-unit heart storage
# Following proper architecture:
# - Part of GameUnitState component system
# - Initialized ONLY from templates (no defaults)
# - EventBus emissions for all changes
# - Serializable for save/load
# - TEMPLATE INITIALIZATION COMPATIBLE
# ============================================================================

extends RefCounted
class_name UnitCharmHeartsComponent

# ============================================================================
# COMPONENT DATA - Per unit instance
# ============================================================================

# Heart data for this specific unit (initialized from template)
var current_hearts: int = 0
var max_hearts: int = 0
var heart_exp: float = 0.0
var heart_cap: int = 0

# Unit reference (for EventBus emissions)
var unit_id: String = ""

# Template validation flag
var _initialized: bool = false

# ============================================================================
# STANDARD TEMPLATE INITIALIZATION INTERFACE
# ============================================================================

func initialize_from_template(template_data: Dictionary) -> bool:
	"""STANDARD INTERFACE: Initialize from template data provided by GameUnitState"""
	print("UnitCharmHeartsComponent: Initializing %s from template" % unit_id)
	
	# Extract charm hearts template data
	var charm_hearts_data = template_data.get("charm_hearts", {})
	
	if charm_hearts_data.is_empty():
		print("ERROR: UnitCharmHeartsComponent: No charm_hearts template data for %s" % unit_id)
		return false
	
	# Initialize heart parameters directly from template
	current_hearts = int(charm_hearts_data.get("current_hearts", 0))
	max_hearts = int(charm_hearts_data.get("max_hearts", 0))
	heart_exp = float(charm_hearts_data.get("heart_exp", 0.0))
	heart_cap = int(charm_hearts_data.get("heart_cap", 0))
	
	# Validate template data
	if not _validate_template_data():
		print("ERROR: UnitCharmHeartsComponent: Invalid template data for %s" % unit_id)
		return false
	
	# Always start with current hearts at max for new units
	current_hearts = max_hearts
	
	_initialized = true
	print("UnitCharmHeartsComponent: Initialized for %s - Hearts: %d/%d, Cap: %d, Exp: %.1f" % [unit_id, current_hearts, max_hearts, heart_cap, heart_exp])
	return true

func _validate_template_data() -> bool:
	"""Validate that template data is reasonable"""
	if max_hearts <= 0:
		print("ERROR: UnitCharmHeartsComponent: max_hearts must be > 0, got %d" % max_hearts)
		return false
	
	if heart_cap < max_hearts:
		print("ERROR: UnitCharmHeartsComponent: heart_cap (%d) must be >= max_hearts (%d)" % [heart_cap, max_hearts])
		return false
	
	if heart_exp < 0:
		print("ERROR: UnitCharmHeartsComponent: heart_exp must be >= 0, got %.1f" % heart_exp)
		return false
	
	return true

# ============================================================================
# HEART OPERATIONS - BATTLE REGISTRY COMPATIBLE
# ============================================================================

func get_current_hearts() -> int:
	"""Get current hearts for this unit"""
	_assert_initialized()
	return current_hearts

func get_max_hearts() -> int:
	"""Get maximum hearts for this unit"""
	_assert_initialized()
	return max_hearts

func get_heart_exp() -> float:
	"""Get heart experience for this unit"""
	_assert_initialized()
	return heart_exp

func get_heart_cap() -> int:
	"""Get heart capacity for this unit"""
	_assert_initialized()
	return heart_cap

func modify_current_hearts(amount: int) -> int:
	"""Modify current hearts by amount - returns actual change"""
	_assert_initialized()
	
	var old_hearts = current_hearts
	current_hearts = clamp(current_hearts + amount, 0, max_hearts)
	var actual_change = current_hearts - old_hearts
	
	if actual_change != 0:
		# Emit EventBus signal
		if EventBus and EventBus.has_signal("unit_hearts_changed"):
			EventBus.unit_hearts_changed.emit(unit_id, old_hearts, current_hearts)
		
		print("UnitCharmHeartsComponent: Unit %s hearts modified by %d (%d -> %d)" % [unit_id, amount, old_hearts, current_hearts])
	
	return actual_change

func can_afford_cost(cost: int) -> bool:
	"""Check if unit can afford a specific heart cost"""
	_assert_initialized()
	
	if cost < 0:
		print("ERROR: UnitCharmHeartsComponent: Invalid cost %d for unit %s" % [cost, unit_id])
		return false
	
	var can_afford_result = current_hearts >= cost
	print("UnitCharmHeartsComponent: Unit %s can afford cost %d: %s" % [unit_id, cost, can_afford_result])
	return can_afford_result

func use_hearts_cost(cost: int) -> bool:
	"""Use hearts for a specific cost - returns true if successful"""
	_assert_initialized()
	
	if not can_afford_cost(cost):
		print("UnitCharmHeartsComponent: Unit %s cannot afford cost %d" % [unit_id, cost])
		return false
	
	var old_hearts = current_hearts
	current_hearts = max(0, current_hearts - cost)
	
	# Emit EventBus signal
	if EventBus and EventBus.has_signal("unit_hearts_used"):
		EventBus.unit_hearts_used.emit(unit_id, cost, old_hearts, current_hearts)
	
	print("UnitCharmHeartsComponent: Unit %s used %d hearts (%d -> %d)" % [unit_id, cost, old_hearts, current_hearts])
	return true

func refill_hearts() -> bool:
	"""Refill hearts to maximum - typically called at battle start"""
	_assert_initialized()
	
	if current_hearts >= max_hearts:
		print("UnitCharmHeartsComponent: Unit %s hearts already full (%d/%d)" % [unit_id, current_hearts, max_hearts])
		return false
	
	var old_hearts = current_hearts
	current_hearts = max_hearts
	
	# Emit EventBus signal
	if EventBus and EventBus.has_signal("unit_hearts_refilled"):
		EventBus.unit_hearts_refilled.emit(unit_id, old_hearts, current_hearts)
	
	print("UnitCharmHeartsComponent: Unit %s hearts refilled (%d -> %d)" % [unit_id, old_hearts, current_hearts])
	return true

func set_hearts(new_hearts: int) -> void:
	"""Set current hearts directly (for loading/debugging)"""
	_assert_initialized()
	
	var old_hearts = current_hearts
	current_hearts = clamp(new_hearts, 0, max_hearts)
	
	if old_hearts != current_hearts:
		# Emit EventBus signal
		if EventBus and EventBus.has_signal("unit_hearts_changed"):
			EventBus.unit_hearts_changed.emit(unit_id, old_hearts, current_hearts)
		
		print("UnitCharmHeartsComponent: Unit %s hearts set (%d -> %d)" % [unit_id, old_hearts, current_hearts])

func add_heart_exp(amount: float, xp_per_upgrade: float, max_absolute_cap: int) -> int:
	"""Add heart experience and return number of level ups"""
	_assert_initialized()
	
	if amount <= 0 or xp_per_upgrade <= 0:
		return 0
	
	var old_exp = heart_exp
	var old_cap = heart_cap
	
	# Add experience
	heart_exp += amount
	
	# Calculate level ups
	var upgrades = 0
	while heart_exp >= xp_per_upgrade and heart_cap < max_absolute_cap:
		heart_exp -= xp_per_upgrade
		heart_cap += 1
		max_hearts = min(heart_cap, max_absolute_cap)
		upgrades += 1
	
	# Emit signals if there were changes
	if upgrades > 0:
		if EventBus and EventBus.has_signal("unit_heart_level_up"):
			EventBus.unit_heart_level_up.emit(unit_id, old_cap, heart_cap, upgrades)
		
		print("UnitCharmHeartsComponent: Unit %s gained %d heart upgrades! Cap: %d -> %d" % [unit_id, upgrades, old_cap, heart_cap])
	
	if old_exp != heart_exp:
		if EventBus and EventBus.has_signal("unit_heart_exp_changed"):
			EventBus.unit_heart_exp_changed.emit(unit_id, old_exp, heart_exp)
	
	return upgrades

# ============================================================================
# QUERY METHODS - BATTLEREGISTRY COMPATIBLE
# ============================================================================

func get_heart_info() -> Dictionary:
	"""Get comprehensive heart information"""
	_assert_initialized()
	
	var percentage = float(current_hearts) / float(max_hearts) if max_hearts > 0 else 0.0
	
	return {
		"current": current_hearts,
		"max": max_hearts,
		"cap": heart_cap,
		"exp": heart_exp,
		"percentage": percentage
	}

func get_hearts_percentage() -> float:
	"""Get hearts as percentage (0.0 to 1.0)"""
	_assert_initialized()
	return float(current_hearts) / float(max_hearts) if max_hearts > 0 else 0.0

func is_hearts_full() -> bool:
	"""Check if hearts are at maximum"""
	_assert_initialized()
	return current_hearts >= max_hearts

func is_hearts_empty() -> bool:
	"""Check if hearts are depleted"""
	_assert_initialized()
	return current_hearts <= 0

# ============================================================================
# LEGACY COMPATIBILITY METHODS (DEPRECATED)
# ============================================================================

func can_afford(charm_type: String) -> bool:
	"""DEPRECATED: Use external cost lookup + can_afford_cost() instead"""
	print("WARNING: UnitCharmHeartsComponent.can_afford() is deprecated. Use external cost lookup + can_afford_cost()")
	# This should be handled by the calling system:
	# var cost = charm_data.get_cost(charm_type)
	# return component.can_afford_cost(cost)
	return false

func use_hearts(charm_type: String) -> bool:
	"""DEPRECATED: Use external cost lookup + use_hearts_cost() instead"""
	print("WARNING: UnitCharmHeartsComponent.use_hearts() is deprecated. Use external cost lookup + use_hearts_cost()")
	# This should be handled by the calling system:
	# var cost = charm_data.get_cost(charm_type)
	# return component.use_hearts_cost(cost)
	return false

func get_affordable_charm_types() -> Array[String]:
	"""DEPRECATED: Use external charm data system for this logic"""
	print("WARNING: UnitCharmHeartsComponent.get_affordable_charm_types() is deprecated. Use external charm system.")
	# This should be handled by the calling system:
	# return charm_data.get_affordable_charm_types(component.get_current_hearts())
	return []

# ============================================================================
# DEBUG AND UTILITY
# ============================================================================

func debug_info() -> String:
	"""Get debug information about this component"""
	if not _initialized:
		return "Hearts: NOT_INITIALIZED"
	return "Hearts: %d/%d (Cap: %d, Exp: %.1f)" % [current_hearts, max_hearts, heart_cap, heart_exp]

func get_component_type() -> String:
	"""Get component type for GameUnitState"""
	return "charm_hearts"

func validate_component() -> bool:
	"""Validate component data integrity"""
	if not _initialized:
		print("ERROR: UnitCharmHeartsComponent: Component not initialized for unit %s" % unit_id)
		return false
	
	var valid = true
	
	if current_hearts < 0 or current_hearts > max_hearts:
		print("ERROR: UnitCharmHeartsComponent: Invalid current_hearts %d for unit %s" % [current_hearts, unit_id])
		valid = false
	
	if max_hearts <= 0:
		print("ERROR: UnitCharmHeartsComponent: Invalid max_hearts %d for unit %s" % [max_hearts, unit_id])
		valid = false
	
	if heart_cap < max_hearts:
		print("ERROR: UnitCharmHeartsComponent: Invalid heart_cap %d for unit %s (max_hearts: %d)" % [heart_cap, unit_id, max_hearts])
		valid = false
	
	if heart_exp < 0:
		print("ERROR: UnitCharmHeartsComponent: Invalid heart_exp %.1f for unit %s" % [heart_exp, unit_id])
		valid = false
	
	return valid

func _assert_initialized() -> void:
	"""Assert that component is properly initialized"""
	if not _initialized:
		print("ERROR: UnitCharmHeartsComponent: Attempted to use uninitialized component for unit %s" % unit_id)

# ============================================================================
# BATTLE SYSTEM INTEGRATION
# ============================================================================

func on_battle_start() -> void:
	"""Called when battle starts - refill hearts"""
	refill_hearts()
	print("UnitCharmHeartsComponent: Battle started for %s, hearts refilled" % unit_id)

func on_battle_end() -> void:
	"""Called when battle ends - component state is preserved"""
	print("UnitCharmHeartsComponent: Battle ended for %s" % unit_id)

# ============================================================================
# SERIALIZATION SUPPORT
# ============================================================================

func to_save_data() -> Dictionary:
	"""Convert component to save data"""
	_assert_initialized()
	
	return {
		"current_hearts": current_hearts,
		"max_hearts": max_hearts,
		"heart_exp": heart_exp,
		"heart_cap": heart_cap
	}

func from_save_data(save_data: Dictionary) -> bool:
	"""Load component from save data"""
	current_hearts = int(save_data.get("current_hearts", 0))
	max_hearts = int(save_data.get("max_hearts", 0))
	heart_exp = float(save_data.get("heart_exp", 0.0))
	heart_cap = int(save_data.get("heart_cap", 0))
	
	_initialized = true
	
	if not validate_component():
		print("ERROR: UnitCharmHeartsComponent: Failed to load valid save data for %s" % unit_id)
		_initialized = false
		return false
	
	print("UnitCharmHeartsComponent: Loaded from save data for %s" % unit_id)
	return true

# ============================================================================
# STATIC HELPER METHODS
# ============================================================================

static func create_component_from_template(target_unit_id: String, template_data: Dictionary) -> UnitCharmHeartsComponent:
	"""Create component from template data"""
	var component = UnitCharmHeartsComponent.new()
	component.unit_id = target_unit_id
	
	if not component.initialize_from_template(template_data):
		print("ERROR: Failed to create UnitCharmHeartsComponent from template for %s" % target_unit_id)
		return null
	
	return component

static func create_component_from_hearts_template(target_unit_id: String, hearts_template: UnitCharmHeartsTemplate) -> UnitCharmHeartsComponent:
	"""Create component from UnitCharmHeartsTemplate resource"""
	if not hearts_template:
		print("ERROR: No hearts template provided for %s" % target_unit_id)
		return null
	
	if not hearts_template.validate_template():
		print("ERROR: Invalid hearts template for %s" % target_unit_id)
		return null
	
	var template_data = {
		"charm_hearts": hearts_template.to_runtime_data()
	}
	
	return create_component_from_template(target_unit_id, template_data)
