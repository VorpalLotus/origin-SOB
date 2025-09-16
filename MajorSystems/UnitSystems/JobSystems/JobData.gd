# ============================================================================
# SYSTEM: JobData.gd (Simplified - Just Growth Rates)
# ============================================================================
extends Resource
class_name JobData
# ============================================================================
# CORE IDENTITY (same as before)
# ============================================================================
@export var job_id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var icon: Texture2D
# ============================================================================
# GROWTH RATES ONLY - Now using StatKeys enum
# ============================================================================
@export var growth_rates: Dictionary = {
	StatKeys.Key.HP: 0.5, 
	StatKeys.Key.POWER: 0.3, 
	StatKeys.Key.DEFENSE: 0.3, 
	StatKeys.Key.MAGICA: 0.3,
	StatKeys.Key.INTELLECT: 0.3, 
	StatKeys.Key.EGO: 0.3, 
	StatKeys.Key.SPEED: 0.3, 
	StatKeys.Key.LUCK: 0.1,
	StatKeys.Key.MOVEMENT: 0.1
}
# ============================================================================
# SIMPLIFIED ACCESSORS - Updated for enum keys
# ============================================================================
func get_growth_rate_modifier(stat_key: int) -> float:
	return growth_rates.get(stat_key, 0.0)

func get_growth_rate_by_name(stat_name: String) -> float:
	var stat_key = StatKeys.name_to_key(stat_name)
	return growth_rates.get(stat_key, 0.0)

func get_all_growth_rates() -> Dictionary:
	return growth_rates.duplicate()
# ============================================================================
# HELPER METHODS
# ============================================================================
func has(property_name: String) -> bool:
	"""Check if a property exists and has a meaningful value"""
	match property_name:
		"display_name":
			return display_name != ""
		"description":
			return description != ""
		"job_id":
			return job_id != ""
		"icon":
			return icon != null
		"growth_rates":
			return not growth_rates.is_empty()
		_:
			return false

func has_growth_rate(stat_key: int) -> bool:
	"""Check if a specific growth rate exists"""
	return growth_rates.has(stat_key)

func has_growth_rate_by_name(stat_name: String) -> bool:
	"""Check if a specific growth rate exists by stat name"""
	var stat_key = StatKeys.name_to_key(stat_name)
	return growth_rates.has(stat_key)
