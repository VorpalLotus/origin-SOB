# ============================================================================
# DAMAGE MANAGER - Fixed to Use BattleStatsNode Architecture the sorce of all damage 
# ============================================================================
class_name DamageManager
extends Node

# ============================================================================
# SIGNALS - Emit to parent CombatSystem
# ============================================================================
signal damage_calculated(attacker_id: String, target_id: String, damage_data: Dictionary)
signal damage_applied(target_id: String, damage_amount: int, attacker_id: String)
signal unit_defeated(defeated_unit_id: String, attacker_id: String, damage_result: Dictionary)


# ============================================================================
# SYSTEM DEPENDENCIES - Injected by CombatSystem
# ============================================================================
@export var combat_system: CombatSystem
@export var battle_registry: BattleRegistry
@export var battle_events: BattleEventBus

# ============================================================================
# GLOBAL DAMAGE RULES (Applied to all damage)
# ============================================================================
const BASE_VARIANCE_RANGE = 2  # ±2 flat damage variance
const DEFAULT_CRIT_MULTIPLIER = 1.5
const BASIC_ATTACK_CRIT_MULTIPLIER = 1.3
const MINIMUM_DAMAGE = 0

# ============================================================================
# INITIALIZATION - Scene-based setup
# ============================================================================
func _ready():
	print("🔢 DamageManager: Awaiting dependency injection...")

func set_services(services: Dictionary):
	"""Dependency injection from CombatSystem"""
	combat_system = services.get("CombatSystem")
	battle_registry = services.get("BattleRegistry")
	battle_events = services.get("BattleEventBus")
	
	print("🔢 DamageManager: Dependencies injected")
	_connect_to_events()

func _connect_to_events():
	"""Connect to relevant battle events"""
	if battle_events:
		if battle_events.has_signal("unit_status_changed"):
			battle_events.unit_status_changed.connect(_on_unit_status_changed)
	
	print("✅ DamageManager: Event connections established")

func initialize_for_battle(_battle_context: Dictionary) -> bool:
	"""Initialize damage system for battle"""
	print("🔢 DamageManager: Initializing for battle")
	return combat_system != null and combat_system.is_system_ready()

# ============================================================================
# MAIN DAMAGE PIPELINE
# ============================================================================
func calculate_damage(attacker_id: String, target_id: String, damage_context: Dictionary) -> Dictionary:
	"""Main damage pipeline - orchestrates the calculation process"""
	
	# 1. Validate inputs
	var validation = _validate_damage_request(attacker_id, target_id, damage_context)
	if not validation.valid:
		return _create_failed_result(attacker_id, target_id, validation.reason)
	
	# 2. Route to appropriate calculation method
	var damage_type = damage_context.get("damage_type", "ability")
	
	match damage_type:
		"ability":
			return _calculate_ability_damage(attacker_id, target_id, damage_context)
		"basic_attack":
			return _calculate_basic_attack_damage(attacker_id, target_id, damage_context)
		_:
			return _calculate_generic_damage(attacker_id, target_id, damage_context)

# ============================================================================
# ABILITY DAMAGE PIPELINE - UPDATED TO USE BATTLESTATSNODE
# ============================================================================
func _calculate_ability_damage(attacker_id: String, target_id: String, context: Dictionary) -> Dictionary:
	"""Calculate ability damage - uses BattleStatsNode for current battle stats"""
	
	var ability_id = context.get("ability_id", "")
	if ability_id.is_empty():
		return _create_failed_result(attacker_id, target_id, "missing_ability_id")
	
	# 1. Get ability from DataManager
	var ability = _get_active_ability(ability_id)
	if not ability:
		return _create_failed_result(attacker_id, target_id, "ability_not_found")
	
	if not ability.deals_damage:
		return _create_failed_result(attacker_id, target_id, "ability_does_not_deal_damage")
	
	# 2. Get BattleStatsNodes for real-time battle stats
	var attacker_battle_stats = _get_battle_stats_node(attacker_id)
	var target_battle_stats = _get_battle_stats_node(target_id)
	
	if not attacker_battle_stats or not target_battle_stats:
		return _create_failed_result(attacker_id, target_id, "battle_stats_unavailable")
	
	# 3. Get UnitStatsComponents from BattleStatsNodes
	var attacker_stats = attacker_battle_stats.stats
	var target_stats = target_battle_stats.stats
	
	if not attacker_stats or not target_stats:
		return _create_failed_result(attacker_id, target_id, "stats_components_unavailable")
	
	# 4. Calculate base damage using ability properties
	var base_damage = ability.get_base_damage()
	var attack_stat_key = StatKeys.name_to_key(ability.attack_stat)
	var attack_stat_value = attacker_stats.get_final_stat(attack_stat_key)
	var attack_bonus = int(attack_stat_value * ability.scaling_factor)
	
	var calculated_damage = base_damage + attack_bonus
	
	# 5. Apply defense if not ignored
	if not ability.ignore_defense and ability.damage_type != "true":
		var defense_stat_key = StatKeys.name_to_key(ability.defense_stat)
		var defense_stat_value = target_stats.get_final_stat(defense_stat_key)
		var defense_reduction = int(defense_stat_value * 0.5)  # Global defense scaling
		calculated_damage = max(MINIMUM_DAMAGE, calculated_damage - defense_reduction)
	
	# 6. Apply bloodline effectiveness
	var bloodline_modifier = _calculate_bloodline_effectiveness(attacker_id, target_id, ability)
	calculated_damage = int(calculated_damage * bloodline_modifier)
	
	# 7. Apply damage type modifiers
	var type_modifier = _get_damage_type_modifier(ability.damage_type, target_stats)
	calculated_damage = int(calculated_damage * type_modifier)
	
	# 8. Apply variance (10% by default)
	var variance_multiplier = 1.0 + randf_range(-0.1, 0.1)
	calculated_damage = int(calculated_damage * variance_multiplier)
	
	# 9. Apply flat variance
	calculated_damage += randi_range(-BASE_VARIANCE_RANGE, BASE_VARIANCE_RANGE)
	
	# 10. HANDLE CRITICAL HIT - RESPECT ABILITY EXECUTOR'S DECISION
	var is_critical = false
	var crit_source = "none"
	
	# Check if AbilityExecutor forced a critical result
	if context.has("force_critical"):
		is_critical = context.get("force_critical", false)
		crit_source = "ability_executor"
		print("🎯 DamageManager: Using AbilityExecutor's critical determination: %s" % is_critical)
	else:
		# Fallback: Roll our own critical (for basic attacks, etc.)
		var total_crit_chance = ability.crit_chance
		var luck_stat = attacker_stats.get_final_stat(StatKeys.Key.LUCK)
		total_crit_chance += luck_stat / 100.0  # Luck bonus
		
		is_critical = randf() < total_crit_chance
		crit_source = "damage_manager_fallback"
		
		if is_critical:
			print("🎯 DamageManager: Fallback critical roll succeeded (%.1f%% chance)" % (total_crit_chance * 100))
	
	# Apply critical multiplier
	if is_critical:
		calculated_damage = int(calculated_damage * DEFAULT_CRIT_MULTIPLIER)
	
	# 11. Ensure minimum damage
	calculated_damage = max(MINIMUM_DAMAGE, calculated_damage)
	
	# 12. Create result
	var result = {
		"damage": calculated_damage,
		"type": "ability",
		"damage_category": ability.damage_type,
		"critical": is_critical,
		"attacker": attacker_id,
		"target": target_id,
		"ability": ability_id,
		"success": true,
		"calculation_details": {
			"base_damage": base_damage,
			"attack_bonus": attack_bonus,
			"bloodline_modifier": bloodline_modifier,
			"type_modifier": type_modifier,
			"critical_hit": is_critical,
			"critical_source": crit_source,
			"attack_stat": ability.attack_stat,
			"defense_stat": ability.defense_stat,
			"ignored_defense": ability.ignore_defense,
			"ability_name": ability.name,
			"ui_category": ability.ui_category
		}
	}
	
	# 13. Apply damage using BattleStatsNode
	_apply_damage_to_target(target_id, result)
	damage_calculated.emit(attacker_id, target_id, result)
	
	return result

# ============================================================================
# BASIC ATTACK PIPELINE - Updated to use BattleStatsNode
# ============================================================================
func _calculate_basic_attack_damage(attacker_id: String, target_id: String, context: Dictionary) -> Dictionary:
	"""Calculate basic attack damage using BattleStatsNode"""
	
	# Get BattleStatsNodes for current battle state
	var attacker_battle_stats = _get_battle_stats_node(attacker_id)
	var target_battle_stats = _get_battle_stats_node(target_id)
	
	if not attacker_battle_stats or not target_battle_stats:
		return _create_failed_result(attacker_id, target_id, "battle_stats_unavailable")
	
	var attacker_stats = attacker_battle_stats.stats
	var target_stats = target_battle_stats.stats
	
	if not attacker_stats or not target_stats:
		return _create_failed_result(attacker_id, target_id, "stats_components_unavailable")
	
	# Basic attack calculation using enum keys
	var base_damage = context.get("base_damage", 5)
	var attack_power = attacker_stats.get_final_stat(StatKeys.Key.POWER)
	var defense = target_stats.get_final_stat(StatKeys.Key.DEFENSE)
	
	var final_damage = base_damage + int(attack_power * 0.5) - int(defense * 0.3)
	final_damage = max(MINIMUM_DAMAGE, final_damage)
	
	# Apply flat variance
	final_damage += randi_range(-BASE_VARIANCE_RANGE, BASE_VARIANCE_RANGE)
	
	# Handle critical for basic attacks
	var is_critical = false
	var crit_source = "none"
	
	# Check for forced critical from context
	if context.has("force_critical"):
		is_critical = context.get("force_critical", false)
		crit_source = "forced"
	else:
		# Basic attacks can crit based on luck
		var luck_stat = attacker_stats.get_final_stat(StatKeys.Key.LUCK)
		is_critical = randf() < (luck_stat / 100.0)
		crit_source = "luck_roll"
	
	if is_critical:
		final_damage = int(final_damage * BASIC_ATTACK_CRIT_MULTIPLIER)
	
	var result = {
		"damage": final_damage,
		"type": "basic_attack",
		"damage_category": "physical",
		"critical": is_critical,
		"attacker": attacker_id,
		"target": target_id,
		"success": true,
		"calculation_details": {
			"base_damage": base_damage,
			"attack_power": attack_power,
			"defense": defense,
			"critical_source": crit_source
		}
	}
	
	_apply_damage_to_target(target_id, result)
	damage_calculated.emit(attacker_id, target_id, result)
	
	return result

# ============================================================================
# GENERIC DAMAGE PIPELINE
# ============================================================================
func _calculate_generic_damage(attacker_id: String, target_id: String, context: Dictionary) -> Dictionary:
	"""Calculate generic/Bloodline damage"""
	var damage_amount = context.get("damage", 10)
	var is_critical = context.get("force_critical", false)
	
	var result = {
		"damage": damage_amount,
		"type": "generic",
		"damage_category": "Bloodline",
		"critical": is_critical,
		"attacker": attacker_id,
		"target": target_id,
		"success": true
	}
	
	_apply_damage_to_target(target_id, result)
	damage_calculated.emit(attacker_id, target_id, result)
	
	return result

# ============================================================================
# BLOODLINE EFFECTIVENESS - Updated to use BattleRegistry properly
# ============================================================================
func _calculate_bloodline_effectiveness(attacker_id: String, target_id: String, ability: ActiveAbility) -> float:
	"""Calculate bloodline effectiveness"""
	
	# Get bloodlines from BattleRegistry
	var attacker_bloodline = _get_unit_bloodline(attacker_id)
	var target_bloodline = _get_unit_bloodline(target_id)
	
	if attacker_bloodline.is_empty() or target_bloodline.is_empty():
		return 1.0
	
	# Check if ability ignores bloodline effectiveness
	if ability.damage_type in ["true", "neutral", "pure", "force", "Bloodline"]:
		return 1.0
	
	# Use BloodlineMatrix for base effectiveness
	return BloodlineMatrix.get_bloodline_effectiveness(attacker_bloodline, target_bloodline)

# ============================================================================
# DAMAGE TYPE MODIFIERS - Uses BattleStatsNode stats
# ============================================================================
func _get_damage_type_modifier(damage_type: String, target_stats_comp: UnitStatsComponent) -> float:
	"""Apply damage type specific effects"""
	match damage_type:
		"magic":
			var magic_resist = target_stats_comp.get_derived_stat("magic_resistance")
			return 1.0 - (magic_resist / 100.0)
		"true":
			return 1.0  # True damage ignores all modifiers
		"void":
			return 1.0  # Void damage has special rules
		_:
			return 1.0  # Physical and other types use base calculation

# ============================================================================
# HELPER METHODS - FIXED TO USE BATTLESTATSNODE ARCHITECTURE
# ============================================================================
func _validate_damage_request(attacker_id: String, target_id: String, _context: Dictionary) -> Dictionary:
	"""Validate damage request using BattleStatsNode"""
	var result = {"valid": false, "reason": ""}
	
	if attacker_id.is_empty() or target_id.is_empty():
		result.reason = "invalid_unit_ids"
		return result
	
	if not battle_registry:
		result.reason = "battle_registry_unavailable"
		return result
	
	# Check if units exist and are alive using BattleStatsNode
	if not _is_unit_alive(attacker_id):
		result.reason = "attacker_dead_or_missing"
		return result
	
	if not _is_unit_alive(target_id):
		result.reason = "target_dead_or_missing"
		return result
	
	result.valid = true
	return result

func _is_unit_alive(unit_id: String) -> bool:
	"""Check if unit exists and is alive using BattleStatsNode"""
	if not battle_registry:
		return false
	
	var battle_stats_node = _get_battle_stats_node(unit_id)
	if not battle_stats_node:
		return false
	
	var stats_comp = battle_stats_node.stats
	if not stats_comp:
		return false
	
	return stats_comp.current_hp > 0

func _get_battle_stats_node(unit_id: String) -> BattleStatsNode:
	"""Get BattleStatsNode for unit"""
	if not battle_registry:
		return null
	
	return battle_registry.get_battle_stats_node(unit_id)

func _get_active_ability(ability_id: String) -> ActiveAbility:
	"""Get active ability through DataManager"""
	return preload("res://Data/DataManager.gd").get_active_ability(ability_id)

func _get_unit_bloodline(unit_id: String) -> String:
	"""Get unit's bloodline from BattleRegistry"""
	if not battle_registry:
		return ""
	
	var unit_state = battle_registry.get_unit_state(unit_id)
	if not unit_state:
		return ""
	
	var identity_comp = unit_state.get_identity_component()
	if not identity_comp:
		return ""
	
	# Check for bloodline_id property
	if "bloodline_id" in identity_comp:
		return identity_comp.bloodline_id
	
	return ""

func _apply_damage_to_target(target_id: String, damage_result: Dictionary):
	"""Apply damage to target using BattleStatsNode with shield support"""
	var damage_amount = damage_result.damage
	var attacker_id = damage_result.attacker
	
	if not battle_registry:
		print("❌ DamageManager: Cannot apply damage - no BattleRegistry")
		return
	
	var battle_stats_node = _get_battle_stats_node(target_id)
	if not battle_stats_node:
		print("❌ DamageManager: Cannot apply damage to %s - no BattleStatsNode" % target_id)
		return
	
	# Use shield-aware damage method with proper context
	var full_damage_result = battle_stats_node.take_damage_with_shield_from_attacker(damage_amount, attacker_id, damage_result)
	
	# Emit damage applied with breakdown
	damage_applied.emit(target_id, damage_amount, attacker_id)
	
	# Notify battle events of damage dealt
	if battle_events and battle_events.has_signal("unit_damaged"):
		battle_events.unit_damaged.emit(target_id, damage_amount, attacker_id, damage_result.get("damage_category", "physical"))
	
	# Log damage breakdown
	if full_damage_result.shield_damage > 0:
		print("🛡️ DamageManager: %s took %d shield + %d HP damage (shield broken: %s)" % 
			[target_id, full_damage_result.shield_damage, full_damage_result.hp_damage, full_damage_result.shield_broken])
	else:
		print("💔 DamageManager: %s took %d HP damage" % [target_id, full_damage_result.hp_damage])
	
	# Check for counter attack BEFORE checking for death
	if not full_damage_result.died and _should_counter_attack(target_id, damage_result):
		_execute_counter_attack(target_id, attacker_id, damage_result)
	
	# NOTE: unit_defeated signal now comes directly from BattleStatsNode, not here
func _create_failed_result(attacker_id: String, target_id: String, reason: String) -> Dictionary:
	"""Create failed damage result"""
	return {
		"damage": 0,
		"type": "failed",
		"damage_category": "none",
		"critical": false,
		"attacker": attacker_id,
		"target": target_id,
		"success": false,
		"error_reason": reason
	}

# ============================================================================
# COUNTER ATTACK SYSTEM - Updated to use BattleStatsNode
# ============================================================================
func _should_counter_attack(defender_id: String, damage_result: Dictionary) -> bool:
	"""Check if the defender should counter attack"""
	
	# Only counter attack from ability damage
	if damage_result.type != "ability":
		return false
	
	# Get the ability that was used against us
	var ability_id = damage_result.get("ability", "")
	if ability_id.is_empty():
		return false
	
	var ability = preload("res://Data/DataManager.gd").get_active_ability(ability_id)
	if not ability:
		return false
	
	# Check if the ability triggers counter attacks
	if not ability.can_trigger_counter():
		return false
	
	# Make sure defender is still alive and capable
	if not _is_unit_alive(defender_id):
		return false
	
	# Make sure attacker is still alive
	var attacker_id = damage_result.attacker
	if not _is_unit_alive(attacker_id):
		return false
	
	print("⚔️ Counter Attack: %s will counter %s's %s" % [defender_id, attacker_id, ability.name])
	return true
func _execute_counter_attack(defender_id: String, original_attacker_id: String, original_damage: Dictionary):
	"""Execute a counter attack using BattleStatsNode"""
	
	var defender_battle_stats = _get_battle_stats_node(defender_id)
	if not defender_battle_stats:
		print("❌ Counter Attack: Cannot get BattleStatsNode for %s" % defender_id)
		return
	
	var defender_stats = defender_battle_stats.stats
	if not defender_stats:
		print("❌ Counter Attack: Cannot get stats component for %s" % defender_id)
		return
	
	# Simple counter attack: 1x Power stat as damage
	var power_stat = defender_stats.get_final_stat(StatKeys.Key.POWER)
	var counter_damage = max(1, power_stat)  # Minimum 1 damage
	
	# Create counter attack damage result
	var counter_result = {
		"damage": counter_damage,
		"type": "counter_attack",
		"damage_category": "physical",
		"critical": false,  # Counter attacks don't crit for simplicity
		"attacker": defender_id,
		"target": original_attacker_id,
		"success": true,
		"calculation_details": {
			"base_damage": power_stat,
			"attack_type": "counter_attack",
			"original_ability": original_damage.get("ability", "unknown")
		}
	}
	
	# Apply the counter attack damage
	_apply_damage_to_target(original_attacker_id, counter_result)
	
	# Emit counter attack specific events
	damage_calculated.emit(defender_id, original_attacker_id, counter_result)
	
	if battle_events and battle_events.has_signal("counter_attack_executed"):
		battle_events.counter_attack_executed.emit(defender_id, original_attacker_id, counter_result)
	
	print("⚔️ Counter Attack: %s deals %d counter damage to %s" % [defender_id, counter_damage, original_attacker_id])

# ============================================================================
# EVENT HANDLERS
# ============================================================================
func _on_unit_status_changed(_unit_id: String, _status_change: Dictionary):
	"""Handle unit status changes that might affect damage calculations"""
	# Future expansion for status effects that modify damage
	pass

# ============================================================================
# PUBLIC API METHODS
# ============================================================================
func calculate_ability_damage(attacker_id: String, target_id: String, ability_id: String, context: Dictionary = {}) -> Dictionary:
	"""Public API method for ability damage calculation"""
	context["damage_type"] = "ability"
	context["ability_id"] = ability_id
	return calculate_damage(attacker_id, target_id, context)

func calculate_basic_attack_damage(attacker_id: String, target_id: String, context: Dictionary = {}) -> Dictionary:
	"""Public API method for basic attack damage calculation"""
	context["damage_type"] = "basic_attack"
	return calculate_damage(attacker_id, target_id, context)

func calculate_ability_damage_with_crit(attacker_id: String, target_id: String, ability_id: String, force_critical: bool, context: Dictionary = {}) -> Dictionary:
	"""Calculate ability damage with forced critical state"""
	context["damage_type"] = "ability"
	context["ability_id"] = ability_id
	context["force_critical"] = force_critical
	return calculate_damage(attacker_id, target_id, context)
func calculate_damage_preview(attacker_id: String, target_id: String, damage_context: Dictionary) -> Dictionary:
	"""Calculate damage for preview without applying it to units"""
	
	# Set preview mode flag
	damage_context["preview_mode"] = true
	
	# Use the pure calculation method instead of calling itself
	return calculate_damage_preview_only(attacker_id, target_id, damage_context)

func calculate_damage_preview_only(attacker_id: String, target_id: String, context: Dictionary) -> Dictionary:
	"""Calculate damage for preview ONLY - never applies actual damage"""
	
	var ability_id = context.get("ability_id", "")
	var ability = _get_active_ability(ability_id)
	if not ability or not ability.deals_damage:
		return {"success": false, "damage": 0}
	
	# Get stats (same as real calculation)
	var attacker_stats = _get_battle_stats_node(attacker_id)
	var target_stats = _get_battle_stats_node(target_id)
	if not attacker_stats or not target_stats:
		return {"success": false, "damage": 0}
	
	var attacker_stats_comp = attacker_stats.stats
	var target_stats_comp = target_stats.stats
	if not attacker_stats_comp or not target_stats_comp:
		return {"success": false, "damage": 0}
	
	# PURE CALCULATION - same math as real damage but NO damage application
	var base_damage = ability.get_base_damage()
	var attack_stat_key = StatKeys.name_to_key(ability.attack_stat)
	var attack_value = attacker_stats_comp.get_final_stat(attack_stat_key)
	var attack_bonus = int(attack_value * ability.scaling_factor)
	
	var calculated_damage = base_damage + attack_bonus
	
	# Defense calculation
	if not ability.ignore_defense:
		var defense_stat_key = StatKeys.name_to_key(ability.defense_stat)
		var defense_value = target_stats_comp.get_final_stat(defense_stat_key)
		var defense_reduction = int(defense_value * 0.5)
		calculated_damage = max(MINIMUM_DAMAGE, calculated_damage - defense_reduction)
	
	# Bloodline and type modifiers
	var bloodline_modifier = _calculate_bloodline_effectiveness(attacker_id, target_id, ability)
	calculated_damage = int(calculated_damage * bloodline_modifier)
	
	var type_modifier = _get_damage_type_modifier(ability.damage_type, target_stats_comp)
	calculated_damage = int(calculated_damage * type_modifier)
	
	# Variance
	var variance = 1.0 + randf_range(-0.1, 0.1)
	calculated_damage = int(calculated_damage * variance)
	calculated_damage += randi_range(-BASE_VARIANCE_RANGE, BASE_VARIANCE_RANGE)
	
	# Critical
	var is_critical = randf() < ability.crit_chance
	if is_critical:
		calculated_damage = int(calculated_damage * DEFAULT_CRIT_MULTIPLIER)
	
	calculated_damage = max(MINIMUM_DAMAGE, calculated_damage)
	
	# Return ONLY the calculation result - NO damage application, NO signals
	return {
		"success": true,
		"damage": calculated_damage,
		"critical": is_critical
	}
# ============================================================================
# SYSTEM INTEGRATION
# ============================================================================
func is_system_ready() -> bool:
	"""Check if damage system is ready"""
	return combat_system != null and battle_registry != null

func get_system_dependencies() -> Dictionary:
	"""Get current dependency status"""
	return {
		"combat_system": combat_system != null,
		"battle_registry": battle_registry != null,
		"battle_events": battle_events != null
	}

# ============================================================================
# STATUS AND DEBUG
# ============================================================================
func get_status() -> String:
	"""Get component status"""
	if not combat_system:
		return "missing_combat_system"
	if not battle_registry:
		return "missing_battle_registry"
	if not combat_system.is_system_ready():
		return "combat_system_not_ready"
	return "active"

func validate_component_integrity() -> bool:
	"""Validate component integrity"""
	var issues = []
	
	if not combat_system:
		issues.append("Missing CombatSystem reference")
	
	if not battle_registry:
		issues.append("Missing BattleRegistry reference")
	
	if combat_system and not combat_system.is_system_ready():
		issues.append("CombatSystem not ready")
	
	if issues.size() > 0:
		print("❌ DamageManager: Integrity issues: %s" % issues)
		return false
	
	print("✅ DamageManager: Component integrity validation passed")
	return true

func debug_damage_system():
	"""Debug information about damage system state"""
	print("=== DAMAGE MANAGER DEBUG ===")
	print("System Status: %s" % get_status())
	print("Dependencies: %s" % get_system_dependencies())
	
	if battle_registry:
		var all_units = battle_registry.get_all_unit_ids()
		print("Units in Registry: %d" % all_units.size())
		
		for unit_id in all_units:
			var battle_stats_node = _get_battle_stats_node(unit_id)
			if battle_stats_node and battle_stats_node.stats:
				var stats = battle_stats_node.stats
				var alive = stats.current_hp > 0
				print("  %s: %s (HP: %d/%d)" % [unit_id, "alive" if alive else "dead", 
					stats.current_hp, stats.max_hp])
			else:
				print("  %s: NO_BATTLE_STATS_NODE" % unit_id)
	print("=============================")

# ============================================================================
# CRITICAL HIT COORDINATION API
# ============================================================================
func should_use_forced_critical(context: Dictionary) -> bool:
	"""Check if this damage calculation should use a forced critical result"""
	return context.has("force_critical")

func get_critical_source(result: Dictionary) -> String:
	"""Get the source of the critical hit determination"""
	return result.get("calculation_details", {}).get("critical_source", "unknown")
