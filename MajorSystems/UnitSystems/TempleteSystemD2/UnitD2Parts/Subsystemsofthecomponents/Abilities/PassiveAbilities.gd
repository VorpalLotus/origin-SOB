# PassiveAbility.gd - Simplified and consolidated version
extends Resource
class_name PassiveAbility

# =========================
# CORE IDENTITY
# =========================
@export_group("Core Identity")
@export var ability_name: String = ""
@export var ability_id: String = ""
@export var description: String = ""
@export var icon: Texture2D
@export var version: int = 1

# =========================
# APPLICATION TIMING
# =========================
@export_group("Application Timing")
@export var apply_on_combat_start: bool = true
@export var apply_each_turn: bool = false
@export var turns_applied_for: int = 1 
# =========================
# UNIFIED STAT BONUSES
# =========================
@export_group("Stat Bonuses")
@export var stat_bonuses: Array[StatBonus] = []  # Now handles ALL stat bonuses including conditional ones

@export_subgroup("Stacking Control")
@export var allow_stat_stacking: bool = true
@export var stat_stack_behavior: PassiveAbilityEnums.StackBehavior = PassiveAbilityEnums.StackBehavior.ADD_TO_EXISTING

# =========================
# UNIFIED REGENERATION SYSTEM (replaces separate HP healing)
# =========================
@export_group("Regeneration")
@export var has_regeneration: bool = false
@export var regen_amount: int = 0
@export var regen_type: PassiveAbilityEnums.RegenType = PassiveAbilityEnums.RegenType.FLAT_HP
@export var regen_triggers: Array[PassiveAbilityEnums.RegenTrigger] = [PassiveAbilityEnums.RegenTrigger.PER_TURN]

# =========================
# UNIFIED ACTION/MOVEMENT BONUSES
# =========================
@export_group("Action Economy")
@export var movement_bonus: int = 0  # 0 = no bonus
@export var action_bonus: int = 0    # 0 = no bonus, replaces grants_extra_actions bool

# =========================
# SPECIAL TRIGGERED EFFECTS
# =========================
@export_group("Special Effects")
@export var prevents_death: bool = false
@export var death_prevention_threshold: int = 1
@export var death_prevention_uses: int = 1

# =========================
# CUSTOM EFFECT DATA
# =========================
@export_group("Custom Effects")
@export var special_effects: Array[Dictionary] = []
@export var modifier_effects: Array[Dictionary] = []

# =========================
# EQUIP RULES & TAGS
# =========================
@export_group("Tags & Equip Rules")
@export var tags: Array[String] = []
@export var requires_tags: Array[String] = []
@export var forbids_tags: Array[String] = []
@export var slot_type: String = "general"
@export var is_unique: bool = false
@export var exclusive_with: Array[String] = []
@export var required_with: Array[String] = []

# =========================
# AVAILABILITY & UNLOCK
# =========================
@export_group("Availability")
@export_enum("Learned", "Bloodline", "Item", "Innate", "Temporary")
var availability_type: String = "Learned"
@export var availability_data: Dictionary = {}
@export var has_unlock_requirements: bool = false
@export var required_level: int = 1
@export var required_abilities: Array[String] = []
@export var required_stats: Dictionary = {}

# =========================
# VISUAL & AUDIO
# =========================
@export_group("Presentation")
@export var ui_color: Color = Color.WHITE
@export var show_in_status: bool = true
@export var status_icon: Texture2D = null

# =========================
# STATUS PROTECTION
# =========================
@export_group("Status Protection")
@export var status_immunities: Array[PassiveAbilityEnums.Status] = []
@export var status_resistances: Array[PassiveAbilityEnums.Status] = []
@export var status_resistance_values: Array[float] = []

# =========================
# DAMAGE PROTECTION
# =========================
@export_group("Damage Protection")
@export var physical_protection: PassiveAbilityEnums.ProtectionLevel = PassiveAbilityEnums.ProtectionLevel.NONE
@export_range(0.0, 1.0) var physical_resistance_value: float = 0.5

@export var magic_protection: PassiveAbilityEnums.ProtectionLevel = PassiveAbilityEnums.ProtectionLevel.NONE
@export_range(0.0, 1.0) var magic_resistance_value: float = 0.5

@export var true_protection: PassiveAbilityEnums.ProtectionLevel = PassiveAbilityEnums.ProtectionLevel.NONE
@export_range(0.0, 1.0) var true_resistance_value: float = 0.5

@export var void_protection: PassiveAbilityEnums.ProtectionLevel = PassiveAbilityEnums.ProtectionLevel.NONE
@export_range(0.0, 1.0) var void_resistance_value: float = 0.5

@export var bloodline_protection: PassiveAbilityEnums.ProtectionLevel = PassiveAbilityEnums.ProtectionLevel.NONE
@export_range(0.0, 1.0) var bloodline_resistance_value: float = 0.5

# =========================
# CONDITIONAL LOGIC
# =========================
@export_group("Conditional Logic")
@export var has_conditions: bool = false
@export var condition_type: String = ""
@export var condition_value: Variant = null

# =========================
# BALANCE & TESTING
# =========================
@export_group("Balance")
@export var is_disabled: bool = false
@export var disable_reason: String = ""
@export var balance_notes: String = ""
@export var debug_logging: bool = false
@export var test_only: bool = false

# =========================
# SIMPLIFIED ACCESS METHODS
# =========================
func is_valid() -> bool:
	return ability_id != "" and ability_name != "" and not is_disabled

func has_tag(tag: String) -> bool:
	return tag in tags

func get_applicable_stat_bonuses(unit_stats: Dictionary = {}, battle_context: Dictionary = {}) -> Array[StatBonus]:
	"""Get stat bonuses that should apply based on conditions"""
	var applicable_bonuses: Array[StatBonus] = []
	
	# If the passive has conditions, check if they're met
	var conditions_met = true
	if has_conditions:
		conditions_met = _evaluate_condition(unit_stats, battle_context)
	
	# Only return bonuses if conditions are met
	if conditions_met:
		for bonus in stat_bonuses:
			# Individual bonuses can also be conditional
			if not bonus.has_method("is_conditional") or not bonus.is_conditional or conditions_met:
				applicable_bonuses.append(bonus)
	
	return applicable_bonuses

func get_base_stat_bonuses() -> Array[StatBonus]:
	"""Get only unconditional stat bonuses"""
	var base_bonuses: Array[StatBonus] = []
	
	for bonus in stat_bonuses:
		if not bonus.has_method("is_conditional") or not bonus.is_conditional:
			base_bonuses.append(bonus)
	
	return base_bonuses

func grants_movement_bonus() -> bool:
	return movement_bonus > 0

func grants_action_bonus() -> bool:
	return action_bonus > 0

func grants_regeneration() -> bool:
	return has_regeneration and regen_amount > 0

# =========================
# CONDITION EVALUATION
# =========================
func _evaluate_condition(unit_stats: Dictionary = {}, battle_context: Dictionary = {}) -> bool:
	"""Evaluate whether conditions for this passive ability are met"""
	if not has_conditions:
		return true
	
	match condition_type:
		"health_below":
			if unit_stats.has("current_hp") and unit_stats.has("max_hp"):
				var health_percentage = float(unit_stats.current_hp) / float(unit_stats.max_hp)
				return health_percentage < condition_value
		"health_above":
			if unit_stats.has("current_hp") and unit_stats.has("max_hp"):
				var health_percentage = float(unit_stats.current_hp) / float(unit_stats.max_hp)
				return health_percentage > condition_value
		"stat_above":
			if condition_value is Dictionary and condition_value.has("stat") and condition_value.has("value"):
				var stat_key = condition_value.stat
				if unit_stats.has(stat_key):
					return unit_stats[stat_key] > condition_value.value
		"stat_below":
			if condition_value is Dictionary and condition_value.has("stat") and condition_value.has("value"):
				var stat_key = condition_value.stat
				if unit_stats.has(stat_key):
					return unit_stats[stat_key] < condition_value.value
		"battle_turn":
			if battle_context.has("turn_number"):
				return battle_context.turn_number >= condition_value
		"enemy_count":
			if battle_context.has("enemy_count"):
				return battle_context.enemy_count >= condition_value
		_:
			# Unknown condition type, assume false for safety
			return false
	
	# If we can't evaluate the condition (missing data), assume false
	return false

# =========================
# MIGRATION HELPERS (for converting old data)
# =========================
func migrate_from_old_format(old_data: Dictionary) -> void:
	"""Helper to migrate from the old redundant format"""
	
	# Migrate HP bonus to stat bonus
	if old_data.get("grants_hp_bonus", false):
		var hp_bonus = StatBonus.new()
		hp_bonus.stat_key = old_data.get("hp_bonus_stat", StatKeys.Key.HP)
		hp_bonus.bonus_amount = old_data.get("hp_bonus_amount", 0)
		stat_bonuses.append(hp_bonus)
	
	# Migrate healing to regeneration
	if old_data.get("heals_per_turn", false):
		has_regeneration = true
		regen_amount = old_data.get("heal_amount", 0)
		regen_type = PassiveAbilityEnums.RegenType.FLAT_HP
		regen_triggers = [PassiveAbilityEnums.RegenTrigger.PER_TURN]
	
	if old_data.get("heal_on_kill", false):
		if not has_regeneration:
			has_regeneration = true
			regen_amount = old_data.get("heal_amount", 0)
			regen_type = PassiveAbilityEnums.RegenType.FLAT_HP
		if PassiveAbilityEnums.RegenTrigger.ON_KILL not in regen_triggers:
			regen_triggers.append(PassiveAbilityEnums.RegenTrigger.ON_KILL)
	
	# Migrate movement
	if old_data.get("grants_extra_movement", false):
		movement_bonus = old_data.get("movement_bonus", 1)
	
	# Migrate conditional bonuses
	if old_data.get("has_conditions", false):
		has_conditions = true
		condition_type = old_data.get("condition_type", "")
		condition_value = old_data.get("condition_value")
		
		var conditional_bonuses = old_data.get("conditional_stat_bonuses", [])
		for bonus in conditional_bonuses:
			if bonus is StatBonus:
				# Add condition info to the bonus if it has these properties
				if bonus.has_method("set_condition_type"):
					bonus.set_condition_type(condition_type)
				if bonus.has_method("set_condition_value"):
					bonus.set_condition_value(condition_value)
				stat_bonuses.append(bonus)
