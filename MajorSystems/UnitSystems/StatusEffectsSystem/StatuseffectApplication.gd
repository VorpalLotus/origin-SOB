# ============================================================================
# StatusEffectApplication.gd - Inspector-Friendly Status Effect Reference
# ============================================================================
extends Resource
class_name StatusEffectApplication

# ============================================================================
# EFFECT REFERENCE
# ============================================================================
@export_enum("burn", "hot", "bleed", "charmed", "webbed", "confused", "frozen", "acid", "shock", "alert", "immobilized", "slowed")
var effect_id: String = "burn"

# ============================================================================
# APPLICATION PARAMETERS
# ============================================================================
@export_group("Application Settings")
@export var duration_override: int = -1          # -1 = use template default
@export var stacks: int = 1
@export var chance: float = 1.0                  # 0.0-1.0, chance to apply
@export var power_scaling: float = 1.0           # multiplier for effect strength

# NEW: Add applier_id property to track who applied this effect
@export var applier_id: String = ""              # Unit ID of who applied this effect

# ============================================================================
# CONDITIONAL APPLICATION
# ============================================================================
@export_group("Conditions")
@export var only_on_critical: bool = false       # only apply on crit hits
@export var requires_target_below_hp_pct: float = 1.0 # only apply if target < X% HP
@export var can_be_blocked_by_immunity: bool = true   # can be blocked by immunity passives

# ============================================================================
# HELPER METHODS
# ============================================================================
func should_apply(is_critical: bool, target_hp_pct: float, target_has_immunity: bool = false) -> bool:
	"""Check if this effect should be applied based on conditions"""
	
	# Check critical requirement
	if only_on_critical and not is_critical:
		return false
	
	# Check HP threshold requirement
	if target_hp_pct > requires_target_below_hp_pct:
		return false
	
	# Check immunity (can be overridden by setting can_be_blocked_by_immunity = false)
	if can_be_blocked_by_immunity and target_has_immunity:
		return false
	
	# Check random chance
	return randf() <= chance

func get_effective_duration() -> int:
	"""Get the duration to use (override or template default)"""
	if duration_override > 0:
		return duration_override
	
	# Would need to look up template default duration
	# For now, return a reasonable default
	return 3

func get_effective_stacks() -> int:
	"""Get number of stacks to apply"""
	return max(1, stacks)

# NEW: Builder pattern method for setting applier
func with_applier(new_applier_id: String) -> StatusEffectApplication:
	"""Create a copy with applier_id set - builder pattern"""
	var copy = duplicate()
	copy.applier_id = new_applier_id
	return copy

func to_dictionary() -> Dictionary:
	"""Convert to dictionary format for compatibility"""
	return {
		"effect_id": effect_id,
		"duration": get_effective_duration(),
		"stacks": get_effective_stacks(),
		"chance": chance,
		"power_scaling": power_scaling,
		"applier_id": applier_id,  # NEW: Include applier_id in dictionary
		"conditions": {
			"only_on_critical": only_on_critical,
			"requires_target_below_hp_pct": requires_target_below_hp_pct,
			"can_be_blocked_by_immunity": can_be_blocked_by_immunity
		}
	}

# NEW: Static method to create from template with applier
static func create_with_applier(template: StatusEffectApplication, applier: String) -> StatusEffectApplication:
	"""Factory method to create application with specific applier"""
	var instance = template.duplicate()
	instance.applier_id = applier
	return instance
