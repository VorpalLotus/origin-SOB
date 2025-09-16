extends Resource
class_name UnitAITemplate
# Simple AI template for turn-based tactical combat

# ============================================================================
# CORE AI BEHAVIOR
# ============================================================================
@export_enum("defensive", "aggressive", "balanced", "afraid") 
var ai_type: String = "balanced"

@export var retreat_hp_threshold: int = 2  # HP% when AI retreats
@export var uses_abilities: bool = true     # Whether AI uses special abilities

# ============================================================================
# VALIDATION
# ============================================================================
func is_valid() -> bool:
	var valid_types = ["defensive", "aggressive", "balanced", "afraid"]
	if not valid_types.has(ai_type):
		print("❌ UnitAITemplate: Invalid ai_type '%s'" % ai_type)
		return false
	
	if retreat_hp_threshold < 0 or retreat_hp_threshold > 100:
		print("❌ UnitAITemplate: Invalid retreat_hp_threshold '%d'" % retreat_hp_threshold)
		return false
	
	return true

# ============================================================================
# CONVERSION TO RUNTIME DATA
# ============================================================================
func to_runtime_data() -> Dictionary:
	"""Convert template to runtime component data"""
	return {
		"ai_type": ai_type,
		"retreat_hp_threshold": retreat_hp_threshold,
		"uses_abilities": uses_abilities
	}

# ============================================================================
# DEBUG
# ============================================================================
func print_info():
	print("AI Type: %s" % ai_type)
	print("Retreat Threshold: %d%%" % retreat_hp_threshold)
	print("Uses Abilities: %s" % uses_abilities)
