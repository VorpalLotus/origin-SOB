# StatBonus.gd
# Resource for defining stat bonuses in passive abilities
# Matches the performance-optimized integer key pattern used throughout the stats system
extends Resource
class_name StatBonus

# ============================================================================
# CORE STAT BONUS DATA (Uses enum for readability, converts to int internally)
# ============================================================================
@export var stat_key: StatKeys.Key = StatKeys.Key.POWER
@export var value: float = 0.0
@export var modifier_type: StatModifier.Op = StatModifier.Op.ADD

# ============================================================================
# ADDITIONAL PROPERTIES
# ============================================================================
@export var description: String = ""
@export var is_conditional: bool = false
@export var condition_description: String = ""

# ============================================================================
# VALIDATION & UTILITY
# ============================================================================
func is_valid() -> bool:
	"""Check if this stat bonus is valid"""
	return value != 0.0 and int(stat_key) >= 0 and int(stat_key) < StatKeys.Key.size()

func get_stat_name() -> String:
	"""Get human-readable stat name"""
	return StatKeys.key_to_name(int(stat_key))

func get_modifier_type_name() -> String:
	"""Get human-readable modifier type"""
	match modifier_type:
		StatModifier.Op.ADD:
			return "Flat"
		StatModifier.Op.MUL:
			return "Multiplier"
		StatModifier.Op.OVERRIDE:
			return "Override"
		_:
			return "Unknown"

func get_display_text() -> String:
	"""Get formatted display text for UI"""
	var sign = "+" if value > 0 else ""
	var suffix = ""
	
	match modifier_type:
		StatModifier.Op.MUL:
			suffix = "x"
		StatModifier.Op.OVERRIDE:
			suffix = " (override)"
	
	return "%s%s%s %s" % [sign, value, suffix, get_stat_name()]

# ============================================================================
# CONVERSION TO STATMODIFIER
# ============================================================================
func to_stat_modifier(source_id: String, duration: int = -1, priority: int = 0, stacks: int = 1) -> StatModifier:
	"""Convert this StatBonus to a StatModifier"""
	var modifier = StatModifier.new()
	modifier.stat_key = int(stat_key)  # Convert enum to int for StatModifier
	modifier.op = modifier_type
	modifier.value = value
	modifier.source_id = source_id
	modifier.duration_turns = duration
	modifier.priority = priority
	modifier.stacks = stacks
	return modifier

# ============================================================================
# DEBUG
# ============================================================================
func get_debug_info() -> Dictionary:
	"""Get debug information"""
	return {
		"stat_key": int(stat_key),
		"stat_name": get_stat_name(),
		"value": value,
		"modifier_type": modifier_type,
		"modifier_type_name": get_modifier_type_name(),
		"display_text": get_display_text(),
		"is_valid": is_valid(),
		"is_conditional": is_conditional
	}
