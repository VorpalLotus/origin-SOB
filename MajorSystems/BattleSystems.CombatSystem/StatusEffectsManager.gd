# ============================================================================
# STATUS EFFECTS MANAGER - Effects Processing Only
# ============================================================================
# Role: Process existing status effects for all units during turn phases
# Responsibilities:
#   - Apply periodic damage/healing from EXISTING status effects
#   - Tick status durations at appropriate times
#   - Query status effects for other systems
#   - Does NOT apply new status effects - that's for other systems
# ============================================================================

extends Node
class_name StatusEffectsManager

# ============================================================================
# SIGNALS - Required by EffectsManager integration contract
# ============================================================================
signal status_effect_expired(unit_id: String, effect_id: String)
signal processing_completed(phase: String)  # REQUIRED by EffectsManager

# ============================================================================
# DEPENDENCIES - Managed via @export vars per contract
# ============================================================================
@export var battle_registry: BattleRegistry
@export var damage_manager: DamageManager

# ============================================================================
# STATUS EFFECT TEMPLATES - Simple dictionary approach
# ============================================================================
const EFFECT_TEMPLATES = {
	"burn": {
		"name": "Burn",
		"damage_per_turn": 3,
		"damage_type": "fire",
		"triggers_on": "turn_end",
		"base_duration": 3
	},
	"bleed": {
		"name": "Bleeding", 
		"damage_per_turn": 4,
		"damage_type": "physical",
		"triggers_on": "turn_end",
		"base_duration": 2
	},
	"poison": {
		"name": "Poison",
		"damage_per_turn": 2,
		"damage_percent": 0.05,  # 5% of max HP
		"damage_type": "poison",
		"triggers_on": "turn_end",
		"base_duration": 4
	},
	"regen": {
		"name": "Regeneration",
		"healing_per_turn": 5,
		"triggers_on": "turn_start", 
		"base_duration": 3
	},
	"frozen": {
		"name": "Frozen",
		"prevents_actions": true,
		"prevents_movement": true,
		"triggers_on": "never",
		"base_duration": 1
	},
	"stunned": {
		"name": "Stunned",
		"prevents_actions": true,
		"prevents_movement": true,
		"triggers_on": "never",
		"base_duration": 1
	},
	"slowed": {
		"name": "Slowed",
		"speed_multiplier": 0.5,
		"triggers_on": "never",
		"base_duration": 3
	}
}

# ============================================================================
# PROCESSING STATE - Required for debugging integration
# ============================================================================
var processing_active: bool = false
var effects_applied_this_phase: int = 0

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	name = "StatusEffectsManager"
	print("StatusEffectsManager: Ready (effects processing only)")

# ============================================================================
# TURN CONTEXT - TurnManager is single source of truth
# ============================================================================
func _get_current_turn() -> int:
	"""Get current turn from TurnManager (single source of truth)"""
	var turn_manager = get_tree().get_first_node_in_group("turn_manager")
	if turn_manager and turn_manager.has_method("get_current_turn"):
		return turn_manager.get_current_turn()
	return 0

# ============================================================================
# MAIN PROCESSING ENTRY POINTS - Required by EffectsManager contract
# ============================================================================
func process_effects_phase() -> void:
	"""REQUIRED: Process existing status effects for all living units"""
	if processing_active:
		print("StatusEffectsManager: Already processing")
		processing_completed.emit("effects")
		return
	
	# Validate dependencies per contract
	if not battle_registry:
		push_error("StatusEffectsManager: BattleRegistry is null - cannot process effects")
		processing_completed.emit("effects")
		return
	
	processing_active = true
	effects_applied_this_phase = 0
	
	var living_units = _get_living_units()
	
	# Handle no living units gracefully per contract
	if living_units.is_empty():
		print("StatusEffectsManager: No living units - skipping effects processing")
		processing_active = false
		processing_completed.emit("effects")
		return
	
	var current_turn = _get_current_turn()
	print("StatusEffectsManager: Processing existing effects for %d units (turn %d)" % [living_units.size(), current_turn])
	
	# Process periodic effects AND tick durations in unified phase
	for unit_id in living_units:
		_process_unit_periodic_effects(unit_id)
		_tick_unit_status_durations(unit_id, current_turn)
	
	print("StatusEffectsManager: Completed effects processing - applied %d periodic effects" % effects_applied_this_phase)
	processing_active = false
	processing_completed.emit("effects")  # REQUIRED signal emission

# ============================================================================
# PERIODIC EFFECT PROCESSING - Core responsibility
# ============================================================================
func _process_unit_periodic_effects(unit_id: String) -> void:
	"""Process periodic effects (DoT/HoT) for a single unit"""
	var status_component = _get_status_component(unit_id)
	if not status_component:
		return
	
	var active_statuses = status_component.get_all_active_statuses()
	
	for status_id in active_statuses.keys():
		var status_data = active_statuses[status_id]
		_process_periodic_effect(unit_id, status_id, status_data)

func _process_periodic_effect(unit_id: String, status_id: String, status_data: Dictionary) -> void:
	"""Process a single periodic status effect (DoT/HoT)"""
	var template = EFFECT_TEMPLATES.get(status_id, {})
	if template.is_empty():
		return
	
	var trigger_phase = template.get("triggers_on", "never")
	# Only process effects that have periodic triggers
	if trigger_phase == "never":
		return
	
	var stacks = status_data.get("stacks", 1)
	
	# Apply damage effects
	if template.has("damage_per_turn"):
		var damage = template.damage_per_turn * stacks
		_apply_damage(unit_id, damage, template.get("damage_type", "physical"), status_id)
		effects_applied_this_phase += 1
	
	# Apply percentage damage effects
	if template.has("damage_percent"):
		var percent_damage = _calculate_percent_damage(unit_id, template.damage_percent, stacks)
		if percent_damage > 0:
			_apply_damage(unit_id, percent_damage, template.get("damage_type", "physical"), status_id)
			effects_applied_this_phase += 1
	
	# Apply healing effects
	if template.has("healing_per_turn"):
		var healing = template.healing_per_turn * stacks
		_apply_healing(unit_id, healing, status_id)
		effects_applied_this_phase += 1

func _tick_unit_status_durations(unit_id: String, current_turn: int) -> void:
	"""Tick status durations for a unit using provided turn context"""
	var status_component = _get_status_component(unit_id)
	if not status_component:
		return
	
	var expired_effects = status_component.tick_status_durations(current_turn)
	
	for effect_id in expired_effects:
		print("StatusEffectsManager: %s expired on %s at turn %d" % [effect_id, unit_id, current_turn])
		status_effect_expired.emit(unit_id, effect_id)

# ============================================================================
# DAMAGE AND HEALING APPLICATION
# ============================================================================
func _apply_damage(target_id: String, damage: int, damage_type: String, source_effect: String) -> void:
	"""Apply damage through DamageManager or directly"""
	if damage <= 0:
		return
	
	print("🔥 StatusEffectsManager: %s deals %d %s damage to %s" % [source_effect, damage, damage_type, target_id])
	
	if damage_manager:
		# Use DamageManager for consistent damage handling and death events
		var damage_context = {
			"damage_type": "true",  # Status effects bypass defenses
			"damage": damage,
			"source": "status_effect_" + source_effect,
			"damage_category": damage_type
		}
		
		# Pass target_id as both attacker and target for status effects
		damage_manager.calculate_damage(target_id, target_id, damage_context)
	else:
		# Fallback to direct damage
		_apply_damage_direct(target_id, damage)
func _apply_damage_direct(target_id: String, damage: int) -> void:
	"""Fallback direct damage application"""
	var battle_stats = battle_registry.get_battle_stats_node(target_id)
	if battle_stats:
		battle_stats.take_damage_with_shield(damage)
		print("StatusEffectsManager: Applied %d direct damage to %s" % [damage, target_id])

func _apply_healing(target_id: String, healing: int, source_effect: String) -> void:
	"""Apply healing directly to unit"""
	if healing <= 0:
		return
	
	var battle_stats = battle_registry.get_battle_stats_node(target_id)
	if battle_stats:
		var result = battle_stats.heal(healing)
		if result.change > 0:
			print("StatusEffectsManager: Healed %d HP on %s from %s" % [result.change, target_id, source_effect])

func _calculate_percent_damage(unit_id: String, percent: float, stacks: int) -> int:
	"""Calculate percentage-based damage"""
	var battle_stats = battle_registry.get_battle_stats_node(unit_id)
	if not battle_stats or not battle_stats.stats:
		return 0
	
	var max_hp = battle_stats.stats.max_hp
	var damage = int(max_hp * percent * stacks)
	
	print("StatusEffectsManager: %s taking %d%% max HP damage (%d damage)" % 
		[unit_id, percent * 100 * stacks, damage])
	
	return damage

# ============================================================================
# QUERY API FOR OTHER SYSTEMS - Read-only status information
# ============================================================================
func get_unit_status_effects(unit_id: String) -> Dictionary:
	"""Get all active status effects for a unit"""
	var status_component = _get_status_component(unit_id)
	if status_component:
		return status_component.get_all_active_statuses()
	return {}

func has_status_effect(unit_id: String, effect_id: String) -> bool:
	"""Check if unit has a specific status effect"""
	var status_component = _get_status_component(unit_id)
	if status_component:
		return status_component.has_status(effect_id)
	return false

func can_unit_act(unit_id: String) -> bool:
	"""Check if unit can take actions (not stunned/frozen)"""
	var active_statuses = get_unit_status_effects(unit_id)
	
	for status_id in active_statuses.keys():
		var template = EFFECT_TEMPLATES.get(status_id, {})
		if template.get("prevents_actions", false):
			return false
	
	return true

func can_unit_move(unit_id: String) -> bool:
	"""Check if unit can move (not stunned/frozen/immobilized)"""
	var active_statuses = get_unit_status_effects(unit_id)
	
	for status_id in active_statuses.keys():
		var template = EFFECT_TEMPLATES.get(status_id, {})
		if template.get("prevents_movement", false):
			return false
	
	return true

func get_unit_speed_multiplier(unit_id: String) -> float:
	"""Get combined speed multiplier from all status effects"""
	var multiplier = 1.0
	var active_statuses = get_unit_status_effects(unit_id)
	
	# If stunned or frozen, speed is 0
	if not can_unit_act(unit_id):
		return 0.0
	
	for status_id in active_statuses.keys():
		var template = EFFECT_TEMPLATES.get(status_id, {})
		var speed_mult = template.get("speed_multiplier", 1.0)
		multiplier *= speed_mult
	
	return multiplier

func get_status_summary(unit_id: String) -> Dictionary:
	"""Get a summary of unit's status effects"""
	var statuses = get_unit_status_effects(unit_id)
	var summary = {
		"total_effects": statuses.size(),
		"can_act": can_unit_act(unit_id),
		"can_move": can_unit_move(unit_id),
		"speed_multiplier": get_unit_speed_multiplier(unit_id),
		"active_effects": []
	}
	
	for status_id in statuses.keys():
		var status_data = statuses[status_id]
		var template = EFFECT_TEMPLATES.get(status_id, {})
		summary.active_effects.append({
			"id": status_id,
			"name": template.get("name", status_id),
			"duration": status_data.get("duration", 0),
			"stacks": status_data.get("stacks", 1),
			"source": status_data.get("source", "")
		})
	
	return summary

# ============================================================================
# HELPER METHODS
# ============================================================================
func _get_living_units() -> Array[String]:
	"""Get all living units from battle registry"""
	if not battle_registry:
		return []
	
	return battle_registry.get_living_units()

func _get_status_component(unit_id: String) -> UnitStatusComponent:
	"""Get status component for a unit"""
	if not battle_registry:
		return null
	
	return battle_registry.get_unit_component(unit_id, "status")

func _is_unit_alive(unit_id: String) -> bool:
	"""Check if unit is alive"""
	if not battle_registry:
		return false
	
	return battle_registry.is_unit_alive(unit_id)

# ============================================================================
# UTILITY METHODS
# ============================================================================
func get_effect_template(effect_id: String) -> Dictionary:
	"""Get effect template by ID"""
	return EFFECT_TEMPLATES.get(effect_id, {})

func get_all_effect_ids() -> Array[String]:
	"""Get all available effect IDs"""
	var ids: Array[String] = []
	for key in EFFECT_TEMPLATES.keys():
		ids.append(key)
	return ids

func validate_effect_id(effect_id: String) -> bool:
	"""Check if effect ID is valid"""
	return EFFECT_TEMPLATES.has(effect_id)

# ============================================================================
# DEBUG AND STATUS - Required by EffectsManager integration
# ============================================================================
func debug_status_effects() -> void:
	"""Debug all unit status effects"""
	print("=== STATUS EFFECTS DEBUG ===")
	print("Processing active: %s" % processing_active)
	print("Current turn: %d" % _get_current_turn())
	
	var living_units = _get_living_units()
	print("Living units: %d" % living_units.size())
	
	for unit_id in living_units:
		var summary = get_status_summary(unit_id)
		if summary.total_effects > 0:
			print("Unit %s: %d effects, can_act=%s, can_move=%s, speed=%.1fx" % 
				[unit_id, summary.total_effects, summary.can_act, summary.can_move, summary.speed_multiplier])
			
			for effect in summary.active_effects:
				print("  - %s (%d turns, %d stacks)" % [effect.name, effect.duration, effect.stacks])
	
	print("============================")

func get_system_status() -> Dictionary:
	"""Get system status information"""
	return {
		"processing_active": processing_active,
		"has_battle_registry": battle_registry != null,
		"has_damage_manager": damage_manager != null,
		"available_effects": StatusEffectDefinitions.get_all_effect_ids().size(),
		"living_units": _get_living_units().size() if battle_registry else 0,
		"current_turn": _get_current_turn()
	}

func is_processing_status_effects() -> bool:
	"""REQUIRED: Check if currently processing status effects (for EffectsManager integration)"""
	return processing_active
