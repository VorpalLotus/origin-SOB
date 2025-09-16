# ============================================================================
# CHARM HEART DATA - Pure Configuration Resource
# @role         Configuration Resource Only
# @purpose      Handle immutable charm configuration data
# @singleton    false (Resource instance shared via @export)
# @scope        System-wide configuration constants
# @depends_on   NOTHING - pure configuration resource
# @architecture Resource-based configuration system
# ============================================================================

extends Resource
class_name CharmHeartData

# ============================================================================
# IMMUTABLE CONFIGURATION - Cannot be changed at runtime
# ============================================================================

# Charm costs - CONST makes these immutable
const CHARM_COSTS: Dictionary = {
	"flirt": 1,
	"heavy": 2,
	"kiss": 3,
	"seduce": 4,
	"passion": 6,  # Most expensive - used to remove enemy units from map
	"gift": 2,
	"comfort": 1
}

# Heart system configuration - CONST makes these immutable
const DEFAULT_COST: int = 1
const MIN_HEARTS: int = 1
const MAX_HEARTS_ABSOLUTE: int = 15
const XP_PER_UPGRADE: float = 1.0
const MIN_XP: float = 0.0
const MAX_XP_SINGLE_ADDITION: float = 10.0
const DEFAULT_MAX_HEARTS: int = 5
const DEFAULT_HEART_CAP: int = 10

# Bond level requirements - CONST makes these immutable
const BOND_LEVEL_REQUIREMENTS: Dictionary = {
	"flirt": 0,
	"comfort": 0,
	"gift": 1,
	"heavy": 1,
	"kiss": 2,
	"seduce": 3,
	"passion": 4
}

# Interaction types - CONST makes these immutable
const INTERACTION_TYPES: Dictionary = {
	"comfort": "platonic",
	"gift": "platonic", 
	"flirt": "platonic",
	"heavy": "platonic",
	"kiss": "sexual",
	"seduce": "sexual",
	"passion": "sexual"
}

# Unit type restrictions - CONST makes these immutable
const UNIT_TYPE_RESTRICTIONS: Dictionary = {
	"passion": {
		"player_to_enemy": true,
		"player_to_ally": false,
		"enemy_to_player": false,
		"enemy_to_enemy": true,
		"ally_to_ally": true
	},
	"default": {
		"player_to_enemy": false,
		"player_to_ally": true,
		"enemy_to_player": false,
		"enemy_to_enemy": true,
		"ally_to_ally": true
	}
}

# Charm descriptions - CONST makes these immutable
const CHARM_DESCRIPTIONS: Dictionary = {
	"flirt": "Light flirtation - basic charm interaction",
	"heavy": "Heavy flirtation - more intense charm attempt",
	"kiss": "Romantic kiss - intimate bonding",
	"seduce": "Seduction attempt - passionate interaction",
	"passion": "Intense passion - removes enemy units from map",
	"gift": "Give gift - item-based bonding",
	"comfort": "Offer comfort - supportive interaction"
}

# ============================================================================
# OPTIONAL: Inspector-visible display (read-only)
# ============================================================================

# These are for inspector visibility only - they mirror the const values
# but cannot change the actual behavior since the const values are used
@export_group("Charm Costs (Display Only - Read from Constants)")
@export var _display_charm_costs: Dictionary = CHARM_COSTS

@export_group("System Config (Display Only - Read from Constants)")
@export var _display_default_cost: int = DEFAULT_COST
@export var _display_min_hearts: int = MIN_HEARTS
@export var _display_max_hearts_absolute: int = MAX_HEARTS_ABSOLUTE
@export var _display_default_max_hearts: int = DEFAULT_MAX_HEARTS

# ============================================================================
# VALIDATION IN _INIT TO PREVENT TAMPERING
# ============================================================================

func _init():
	"""Validate constants on initialization - prevents runtime modification"""
	_validate_configuration()
	
	# Ensure display values match constants (in case someone tries to change them)
	_display_charm_costs = CHARM_COSTS
	_display_default_cost = DEFAULT_COST
	_display_min_hearts = MIN_HEARTS
	_display_max_hearts_absolute = MAX_HEARTS_ABSOLUTE
	_display_default_max_hearts = DEFAULT_MAX_HEARTS

func _validate_configuration() -> void:
	"""Validate that the configuration constants are reasonable"""
	# Runtime validation for actual values (not redundant since we check real data)
	if CHARM_COSTS.is_empty():
		push_error("CharmHeartData: CHARM_COSTS is empty")
		return
	
	# Validate all charm costs are positive (runtime check of actual dictionary contents)
	for charm_type in CHARM_COSTS:
		var cost = CHARM_COSTS[charm_type]
		if cost <= 0:
			push_error("CharmHeartData: Invalid cost for %s: %d (must be positive)" % [charm_type, cost])
			return
	
	# Validate bond requirements exist for all charm types
	for charm_type in CHARM_COSTS:
		if not BOND_LEVEL_REQUIREMENTS.has(charm_type):
			push_warning("CharmHeartData: Missing bond requirement for %s" % charm_type)
		if not INTERACTION_TYPES.has(charm_type):
			push_warning("CharmHeartData: Missing interaction type for %s" % charm_type)
		if not CHARM_DESCRIPTIONS.has(charm_type):
			push_warning("CharmHeartData: Missing description for %s" % charm_type)
	
	print("CharmHeartData: Configuration validation passed")

# ============================================================================
# PUBLIC API - Configuration Getters (Uses CONST values - immutable)
# ============================================================================

func get_cost(charm_type: String) -> int:
	"""Get heart cost for charm type - uses immutable CONST"""
	return CHARM_COSTS.get(charm_type, DEFAULT_COST)

func get_all_charm_types() -> Array[String]:
	"""Get list of all available charm types - uses immutable CONST"""
	var result: Array[String] = []
	for key in CHARM_COSTS.keys():
		result.append(key)
	return result

func is_valid_charm_type(charm_type: String) -> bool:
	"""Check if charm type is valid - uses immutable CONST"""
	return CHARM_COSTS.has(charm_type)

func get_affordable_charm_types(available_hearts: int) -> Array[String]:
	"""Get all charm types that can be afforded - uses immutable CONST"""
	var affordable: Array[String] = []
	for charm_type in CHARM_COSTS:
		if CHARM_COSTS[charm_type] <= available_hearts:
			affordable.append(charm_type)
	return affordable

func get_bond_level_requirement(charm_type: String) -> int:
	"""Bond level required for each charm type - uses immutable CONST"""
	return BOND_LEVEL_REQUIREMENTS.get(charm_type, 0)

func get_interaction_type(charm_type: String) -> String:
	"""Classify charms as platonic or sexual - uses immutable CONST"""
	return INTERACTION_TYPES.get(charm_type, "unknown")

func get_charm_description(charm_type: String) -> String:
	"""Get description of what a charm type does - uses immutable CONST"""
	return CHARM_DESCRIPTIONS.get(charm_type, "Unknown charm type")

func can_charm_unit_type(source_unit_type: String, target_unit_type: String, charm_type: String) -> bool:
	"""Check if source unit type can use charm on target unit type - uses immutable CONST"""
	var restrictions = UNIT_TYPE_RESTRICTIONS.get(charm_type, UNIT_TYPE_RESTRICTIONS.get("default", {}))
	
	var key = "%s_to_%s" % [source_unit_type, target_unit_type]
	return restrictions.get(key, false)

func get_invalid_charm_reason(source_unit_type: String, target_unit_type: String, charm_type: String) -> String:
	"""Get reason why charm cannot be used between unit types - uses immutable CONST"""
	if can_charm_unit_type(source_unit_type, target_unit_type, charm_type):
		return ""
	
	if source_unit_type == "player" and target_unit_type == "enemy":
		if charm_type != "passion":
			return "Players can only use 'passion' on enemies"
		else:
			return "Unknown restriction"
	
	if source_unit_type == "enemy" and target_unit_type == "player":
		return "Enemies cannot charm players"
	
	return "Invalid unit type combination: %s -> %s with %s" % [source_unit_type, target_unit_type, charm_type]

# ============================================================================
# CONFIGURATION GETTERS (return CONST values)
# ============================================================================

func get_default_cost() -> int:
	return DEFAULT_COST

func get_min_hearts() -> int:
	return MIN_HEARTS

func get_max_hearts_absolute() -> int:
	return MAX_HEARTS_ABSOLUTE

func get_xp_per_upgrade() -> float:
	return XP_PER_UPGRADE

func get_min_xp() -> float:
	return MIN_XP

func get_max_xp_single_addition() -> float:
	return MAX_XP_SINGLE_ADDITION

func get_default_max_hearts() -> int:
	return DEFAULT_MAX_HEARTS

func get_default_heart_cap() -> int:
	return DEFAULT_HEART_CAP

# ============================================================================
# DEBUG AND STATUS METHODS
# ============================================================================

func get_system_status() -> Dictionary:
	"""Get status of the charm system - shows CONST values"""
	return {
		"total_charm_types": CHARM_COSTS.size(),
		"cost_range": {
			"min": _get_min_cost(),
			"max": _get_max_cost()
		},
		"default_cost": DEFAULT_COST,
		"heart_config": {
			"min_hearts": MIN_HEARTS,
			"max_hearts_absolute": MAX_HEARTS_ABSOLUTE,
			"default_max": DEFAULT_MAX_HEARTS,
			"default_cap": DEFAULT_HEART_CAP
		},
		"system_type": "resource_based_immutable_const"
	}

func _get_min_cost() -> int:
	var min_cost = 999
	for cost in CHARM_COSTS.values():
		if cost < min_cost:
			min_cost = cost
	return min_cost

func _get_max_cost() -> int:
	var max_cost = 0
	for cost in CHARM_COSTS.values():
		if cost > max_cost:
			max_cost = cost
	return max_cost

func debug_charm_costs() -> void:
	"""Debug output of all charm costs - shows CONST values"""
	print("=== CHARM HEART COSTS (IMMUTABLE CONST) ===")
	var sorted_costs = []
	for charm_type in CHARM_COSTS:
		sorted_costs.append([charm_type, CHARM_COSTS[charm_type]])
	
	sorted_costs.sort_custom(func(a, b): return a[1] < b[1])
	
	for cost_data in sorted_costs:
		var charm_type = cost_data[0]
		var cost = cost_data[1]
		print("  %s: %d hearts (IMMUTABLE)" % [charm_type, cost])
	
	print("===========================================")
