# ============================================================================
# UNIT CHARM HEARTS TEMPLATE - For UnitD2 templates
# ============================================================================

extends Resource
class_name UnitCharmHeartsTemplate

# ============================================================================
# TEMPLATE DATA - What gets saved in .tres files
# ============================================================================

@export_group("Heart Configuration")
@export var starting_hearts: int = 3
@export var max_hearts: int = 5
@export var heart_capacity: int = 10
@export var initial_heart_exp: float = 0.0

@export_group("Special Traits")
@export var heart_bonus_from_traits: int = 0  # +/- hearts from character traits
@export var heart_regen_rate: float = 0.0     # Future: hearts per turn regen
@export var charm_specialization: bool = false # Future: charm-focused unit

# ============================================================================
# CONVERSION TO RUNTIME DATA
# ============================================================================

func to_runtime_data() -> Dictionary:
	"""Convert template data to runtime component format"""
	return {
		"current_hearts": starting_hearts + heart_bonus_from_traits,
		"max_hearts": max_hearts,
		"heart_cap": heart_capacity,
		"heart_exp": initial_heart_exp
	}

func get_effective_starting_hearts() -> int:
	"""Get starting hearts with trait bonuses applied"""
	return max(1, starting_hearts + heart_bonus_from_traits)

# ============================================================================
# VALIDATION
# ============================================================================

func validate_template() -> bool:
	"""Validate template data"""
	if starting_hearts < 1 or starting_hearts > 15:
		return false
	
	if max_hearts < starting_hearts:
		return false
	
	if heart_capacity < max_hearts:
		return false
	
	if initial_heart_exp < 0:
		return false
	
	return true

# ============================================================================
# HELPER METHODS
# ============================================================================

func get_template_summary() -> String:
	"""Get summary of template for debugging"""
	return "Hearts: %d/%d (Cap: %d, Exp: %.1f)" % [
		get_effective_starting_hearts(), max_hearts, heart_capacity, initial_heart_exp
	]
