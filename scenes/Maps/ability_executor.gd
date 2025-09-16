# ============================================================================
# AbilityExecutor.gd - EXECUTION ONLY (No Internal Targeting Logic)
# ============================================================================
# IMPORTANT: This system uses BattleStatsNode for all HP/stats operations
# to ensure proper visual updates and signal emission. Direct component access
# is avoided to maintain proper event flow to UI systems.
# ============================================================================
extends Node
class_name AbilityExecutor

# ============================================================================
# DEPENDENCIES
# ============================================================================
@export var battle_registry: BattleRegistry
@export var battle_event_bus: BattleEventBus
@export var tile_manager: TileManager
@export var damage_manager: DamageManager
@export var animation_coordinator: AbilityAnimationCoordinator
@export var status_manager: StatusEffectsManager
@export var status_applicator: StatusEffectApplicator
@export var highlight_manager: HighlightManager

# ============================================================================
# STATE - MINIMAL EXECUTION STATE
# ============================================================================
var current_execution: Dictionary = {}
var is_executing: bool = false

# ============================================================================
# SIGNALS
# ============================================================================
signal execution_started(unit_id: String, ability_id: String)
signal execution_completed(unit_id: String, ability_id: String, results: Dictionary)
signal execution_failed(unit_id: String, ability_id: String, reason: String)

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("AbilityExecutor: Initializing...")

# ============================================================================
# PUBLIC API - SIMPLIFIED TO EXECUTION ONLY
# ============================================================================
func execute_ability(unit_id: String, ability_id: String, targets: Array = []) -> Dictionary:
	"""Main entry point for ability execution - TARGETS MUST BE PROVIDED"""
	if is_executing:
		print("AbilityExecutor: Already executing, request ignored")
		return _create_error_result("already_executing")
	
	# Get cached ability from registry
	var ability = _get_cached_ability(unit_id, ability_id)
	if not ability:
		return _create_error_result("ability_not_found")
	
	# Handle self-target abilities if no targets provided
	if targets.is_empty() and ability.target_type == "self":
		targets = [unit_id]
	
	# FIXED: Allow empty targets for template abilities (they can affect terrain)
	if targets.is_empty() and not (ability.target_type == "template" or ability.uses_template_targeting()):
		return _create_error_result("no_targets_provided")
	
	# Validate execution
	var validation = _validate_execution(unit_id, ability, targets)
	if not validation.valid:
		execution_failed.emit(unit_id, ability_id, validation.reason)
		return _create_error_result(validation.reason)
	
	# Execute ability sequence - THIS CANNOT BE canceled ONCE STARTED
	return await _execute_ability_sequence(unit_id, ability, targets)
func execute_template_at_tile(caster_id: String, ability: ActiveAbility, tile: Vector2i, units_in_area: Array = []) -> Dictionary:
	if is_executing:
		return _create_error_result("already_executing")
	
	if not ability.uses_template_targeting():
		return _create_error_result("not_a_template_ability")
	
	is_executing = true
	current_execution = {
		"unit_id": caster_id,
		"ability": ability,
		"ability_id": ability.ability_id,
		"target_tile": tile,
		"targets": units_in_area,
		"start_time": Time.get_ticks_msec()
	}
	
	execution_started.emit(caster_id, ability.ability_id)
	
	var is_critical = _roll_critical(caster_id, ability)
	
	# SIMPLE CHANGE: Pass the tile to the animation coordinator
	if animation_coordinator:
		await animation_coordinator.coordinate_ability_animation(caster_id, ability, units_in_area, is_critical, tile)
	else:
		await get_tree().create_timer(1.0).timeout
	
	# Rest of the method stays the same...
	var results = {}
	if ability.deals_damage and not units_in_area.is_empty():
		results = _apply_ability_effects(caster_id, ability, units_in_area, is_critical)
	
	if ability.applies_status_effects:
		_apply_status_effects(caster_id, ability, units_in_area)
	
	if highlight_manager and highlight_manager.has_method("clear_all_targeting"):
		highlight_manager.clear_all_targeting()
	
	_handle_template_tile_effects(tile, ability)
	_mark_ability_used(caster_id, ability)
	
	is_executing = false
	current_execution.clear()
	
	execution_completed.emit(caster_id, ability.ability_id, results)
	battle_event_bus.unit_turn_completed_by_action.emit(caster_id, "ability")
	
	return {
		"success": true,
		"targets": units_in_area,
		"results": results,
		"critical": is_critical,
		"target_tile": tile
		}
func _handle_template_tile_effects(tile: Vector2i, ability: ActiveAbility) -> void:
	# Examples:
	# - Create hazard on terrain
	# - Summon object
	# - Create smoke cloud, trap, etc.
	# - Trigger global event
	print("Handling tile-only effect for template: %s at tile %s" % [ability.ability_id, tile])

# ============================================================================
# EXECUTION SEQUENCE - CORE LOGIC (NON-CANCELLABLE)
# ============================================================================
func _execute_ability_sequence(unit_id: String, ability: ActiveAbility, targets: Array) -> Dictionary:
	"""Core ability execution sequence - RUNS TO COMPLETION, NO CANCELLATION"""
	
	# Mark execution as started - BLOCKS ALL OTHER EXECUTION ATTEMPTS
	is_executing = true
	current_execution = {
		"unit_id": unit_id,
		"ability": ability,
		"ability_id": ability.ability_id,
		"targets": targets,
		"start_time": Time.get_ticks_msec()
	}
	
	execution_started.emit(unit_id, ability.ability_id)
	print("AbilityExecutor: Starting NON-CANCELLABLE execution of %s by %s" % [ability.ability_id, unit_id])
	
	# 1. Deduct costs (must succeed or execution fails)
	if not _deduct_ability_costs(unit_id, ability):
		_complete_execution_with_error("cost_deduction_failed")
		return _create_error_result("cost_deduction_failed")
	
	# 2. Emit cast event
	battle_event_bus.attack_cast.emit(unit_id, ability.ability_id, _get_target_position(targets[0]))
	
	# 3. Determine critical (once for all targets)
	var is_critical = _roll_critical(unit_id, ability)
	
	# 4. Play animations - WAIT FOR COMPLETION
	if animation_coordinator:
		await animation_coordinator.coordinate_ability_animation(unit_id, ability, targets, is_critical)
	else:
		# Fallback timing - still wait
		await get_tree().create_timer(1.0).timeout
		print("⚠️ AbilityExecutor: No animation_coordinator assigned!")
	
	# 5. Calculate and apply effects - SIMPLIFIED
	var results = _apply_ability_effects(unit_id, ability, targets, is_critical)
	
	# 6. Apply status effects
	if ability.applies_status_effects:
		_apply_status_effects(unit_id, ability, targets)
	
	# 7. FIXED: Clear any lingering targeting highlights (range, template, previews)
	if highlight_manager and highlight_manager.has_method("clear_all_targeting"):
		highlight_manager.clear_all_targeting()
	
	# 8. Mark ability usage
	_mark_ability_used(unit_id, ability)
	
	# 9. Emit completion event for other systems
	battle_event_bus.attack_resolved.emit(unit_id, targets, results)
	
	# 10. Clean up execution state BEFORE emitting signals
	is_executing = false
	var execution_result = {
		"success": true,
		"ability_id": ability.ability_id,
		"targets": targets,
		"results": results,
		"critical": is_critical
	}
	current_execution.clear()
	
	# 11. Emit executor-specific completion signal
	execution_completed.emit(unit_id, ability.ability_id, results)
	
	# 12. End unit's turn
	battle_event_bus.unit_turn_completed_by_action.emit(unit_id, "ability")
	
	print("AbilityExecutor: Unit %s completed ability %s - execution finished" % [unit_id, ability.ability_id])
	
	return execution_result

func _complete_execution_with_error(reason: String) -> Dictionary:
	"""Complete execution with error state - SIGNAL and RETURN error"""
	var unit_id = current_execution.get("unit_id", "")
	var ability_id = current_execution.get("ability_id", "")
	
	is_executing = false
	current_execution.clear()
	
	print("AbilityExecutor: Execution failed - %s" % reason)
	
	# Signal error for other systems (UI, audio, logs)
	execution_failed.emit(unit_id, ability_id, reason)
	
	# Return error to coordinator
	return _create_error_result(reason)

# ============================================================================
# COST MANAGEMENT - FIXED TO USE BATTLESTATSNODE
# ============================================================================
func _deduct_ability_costs(unit_id: String, ability: ActiveAbility) -> bool:
	"""Deduct ability costs before execution"""
	
	# Check and deduct health cost - FIXED: Use BattleStatsNode
	if ability.costs_health:
		var battle_stats = _get_battle_stats_node(unit_id)
		if not battle_stats:
			push_error("AbilityExecutor: No BattleStatsNode found for %s" % unit_id)
			return false
		
		# Validate won't kill unit
		if battle_stats.stats.current_hp <= ability.health_cost:
			push_warning("Cannot use ability - would kill unit")
			return false
		
		# Deduct health through BattleStatsNode (triggers proper visual updates)
		var result = battle_stats.modify_hp(-ability.health_cost)
		print("AbilityExecutor: Health cost deducted - %s: %d->%d (cost: %d)" % [
			unit_id, result.old_hp, result.new_hp, ability.health_cost
		])
	
	# Deduct uses if limited
	if ability.uses_per_battle > 0:
		var abilities_comp = battle_registry.get_unit_component(unit_id, "abilities")
		if abilities_comp and abilities_comp.has_method("decrement_ability_uses"):
			abilities_comp.decrement_ability_uses(ability.ability_id)
	
	return true

func _get_battle_stats_node(unit_id: String) -> BattleStatsNode:
	"""Get BattleStatsNode for unit - uses BattleRegistry's direct method"""
	if not battle_registry:
		push_error("AbilityExecutor: No BattleRegistry assigned!")
		return null
	
	# Use BattleRegistry's built-in method (it manages the nodes)
	return battle_registry.get_battle_stats_node(unit_id)

# ============================================================================
# EFFECT APPLICATION - SIMPLIFIED HEALING
# ============================================================================
func _apply_ability_effects(unit_id: String, ability: ActiveAbility, targets: Array, is_critical: bool) -> Dictionary:
	"""Apply damage, healing, and other effects - SIMPLIFIED"""
	var results = {}
	
	for target_id in targets:
		var target_result = {}
		
		# Apply damage - pass critical flag to damage manager
		if ability.deals_damage and damage_manager:
			var damage_context = {
				"ability_id": ability.ability_id,
				"damage_type": "ability",
				"force_critical": is_critical
			}
			
			var damage_result = damage_manager.calculate_ability_damage(
				unit_id, target_id, ability.ability_id, damage_context
			)
			
			target_result["damage"] = damage_result.damage
			target_result["damage_details"] = damage_result
			target_result["critical"] = is_critical
		
		# Apply healing - SIMPLIFIED: Just use base amount
		if ability.provides_healing:
			var heal_amount = _calculate_simple_healing(ability, is_critical)
			var target_battle_stats = _get_battle_stats_node(target_id)
			if target_battle_stats:
				var result = target_battle_stats.modify_hp(heal_amount)
				target_result["healing"] = heal_amount
				target_result["healing_critical"] = is_critical
				print("AbilityExecutor: Simple healing applied - %s: %d->%d (+%d)" % [
					target_id, result.old_hp, result.new_hp, heal_amount
				])
			else:
				push_error("AbilityExecutor: No BattleStatsNode found for healing target %s" % target_id)
		
		results[target_id] = target_result
	
	return results

func _calculate_simple_healing(ability: ActiveAbility, is_critical: bool = false) -> int:
	var base_healing = ability.healing_amount
	
	# All healing abilities can crit (since they already rolled for it)
	if is_critical:
		base_healing = int(base_healing * 1.5)
	
	return base_healing

# ============================================================================
# STATUS EFFECTS - FIXED TO USE BATTLESTATSNODE FOR HP CHECKS
# ============================================================================
func _apply_status_effects(caster_id: String, ability: ActiveAbility, targets: Array):
	"""Apply status effects to targets using StatusEffectApplicator"""
	if not ability.status_effects or ability.status_effects.is_empty():
		return
	
	if not status_applicator:
		print("⚠️ AbilityExecutor: No StatusEffectApplicator assigned - status effects skipped")
		return
	
	var is_critical = current_execution.get("critical", false)
	var application_results: Array[Dictionary] = []
	
	for target_id in targets:
		# Get target HP percentage for conditional effects
		var target_hp_pct = 1.0
		var target_battle_stats = _get_battle_stats_node(target_id)
		if target_battle_stats:
			target_hp_pct = target_battle_stats.get_hp_percentage()
		
		for effect_template in ability.status_effects:
			# Create a copy of the template with the applier set
			var effect_application = effect_template.duplicate()
			effect_application.applier_id = caster_id
			
			# Set critical context for conditional effects
			if effect_template.only_on_critical and not is_critical:
				continue  # Skip this effect
			
			# Apply through StatusEffectApplicator (handles all validation)
			var result = status_applicator.apply_status_effect(target_id, effect_application)
			application_results.append(result)
			
			# Log result
			if result.success:
				print("✅ AbilityExecutor: Applied %s to %s via StatusEffectApplicator" % 
					[effect_template.effect_id, target_id])
			else:
				print("❌ AbilityExecutor: Failed to apply %s to %s: %s" % 
					[effect_template.effect_id, target_id, result.get("blocked_reason", "unknown")])
	
	# Emit batch completion event if any applications were processed
	if not application_results.is_empty():
		if battle_event_bus and battle_event_bus.has_signal("ability_status_effects_processed"):
			battle_event_bus.ability_status_effects_processed.emit(caster_id, ability.ability_id, application_results)

func _check_immunity_passive(unit_id: String, effect_id: String) -> bool:
	"""Check if unit has immunity to status effect"""
	var immunity_ability_id = "immunity_" + effect_id
	
	var abilities_comp = battle_registry.get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return false
	
	if abilities_comp.has_method("has_passive_ability_equipped"):
		return abilities_comp.has_passive_ability_equipped(immunity_ability_id)
	
	return false

# ============================================================================
# CRITICAL HIT - FIXED TO USE BATTLESTATSNODE
# ============================================================================
func _roll_critical(unit_id: String, ability: ActiveAbility) -> bool:
	"""Roll for critical hit"""
	var crit_chance = ability.crit_chance
	
	# Add luck bonus - FIXED: Use BattleStatsNode
	var battle_stats = _get_battle_stats_node(unit_id)
	if battle_stats:
		var luck = battle_stats.get_final_stat(StatKeys.Key.LUCK)
		crit_chance += luck / 100.0 #wait the abilitie also has crict chance in it
	else:
		push_warning("AbilityExecutor: No BattleStatsNode found for crit calculation on %s" % unit_id)
	
	var rolled_critical = randf() < crit_chance
	
	if rolled_critical:
		print("🎯 AbilityExecutor: Critical hit rolled for %s using %s (%.1f%% chance)" % [unit_id, ability.ability_id, crit_chance * 100])
	
	return rolled_critical

# ============================================================================
# VALIDATION - FIXED TO USE BATTLESTATSNODE
# ============================================================================
func _validate_execution(unit_id: String, ability: ActiveAbility, targets: Array) -> Dictionary:
	"""Validate ability can be executed - NO TARGET VALIDATION (coordinator handles that)"""
	var result = {"valid": false, "reason": ""}
	
	# Check unit exists and is alive
	if not battle_registry.is_unit_alive(unit_id):
		result.reason = "unit_not_alive"
		return result
	
	# Check ability status
	var ability_status = battle_registry.get_unit_ability_status(unit_id, ability.ability_id)
	if not ability_status.get("can_use", false):
		if ability_status.get("on_cooldown", false):
			result.reason = "on_cooldown"
		elif ability_status.get("uses_remaining", -1) == 0:
			result.reason = "no_uses_remaining"
		else:
			result.reason = "cannot_use"
		return result
	
	# Check health cost won't kill - FIXED: Use BattleStatsNode
	if ability.costs_health:
		var battle_stats = _get_battle_stats_node(unit_id)
		if not battle_stats:
			result.reason = "no_battle_stats"
			return result
		
		if battle_stats.stats.current_hp <= ability.health_cost:
			result.reason = "insufficient_health"
			return result
	
	# Targets are assumed valid since coordinator provides them
	result.valid = true
	return result

# ============================================================================
# HELPER METHODS
# ============================================================================
func _get_cached_ability(unit_id: String, ability_id: String) -> ActiveAbility:
	"""Get cached ability from registry"""
	var cached_abilities = battle_registry.get_unit_cached_active_abilities(unit_id)
	for ability in cached_abilities:
		if ability.ability_id == ability_id:
			return ability
	return null

func _get_target_position(target_id: String) -> Vector2i:
	"""Get position of target"""
	if tile_manager:
		var footprint = tile_manager.get_unit_footprint(target_id)
		if not footprint.is_empty():
			return footprint[0]
	return Vector2i(-1, -1)

func _mark_ability_used(unit_id: String, ability: ActiveAbility):
	"""Mark ability as used for tracking"""
	var abilities_comp = battle_registry.get_unit_component(unit_id, "abilities")
	if abilities_comp and abilities_comp.has_method("mark_ability_used"):
		abilities_comp.mark_ability_used(ability.ability_id)

func _create_error_result(reason: String) -> Dictionary:
	"""Create error result dictionary"""
	return {
		"success": false,
		"error": reason,
		"ability_id": current_execution.get("ability_id", ""),
		"targets": [],
		"results": {}
	}

# ============================================================================
# QUERY METHODS - FIXED TO USE BATTLESTATSNODE
# ============================================================================
func is_ability_ready(unit_id: String, ability_id: String) -> bool:
	"""Check if ability is ready to use"""
	var status = battle_registry.get_unit_ability_status(unit_id, ability_id)
	return status.get("can_use", false)

func get_ability_cooldown(unit_id: String, ability_id: String) -> int:
	"""Get remaining cooldown for ability"""
	var status = battle_registry.get_unit_ability_status(unit_id, ability_id)
	return status.get("cooldown_turns", 0)

func can_afford_ability(unit_id: String, ability_id: String) -> bool:
	"""Check if unit can afford ability costs - FIXED: Use BattleStatsNode"""
	var ability = _get_cached_ability(unit_id, ability_id)
	if not ability:
		return false
	
	if ability.costs_health:
		var battle_stats = _get_battle_stats_node(unit_id)
		if not battle_stats or battle_stats.stats.current_hp <= ability.health_cost:
			return false
	
	return true

func is_executing_ability() -> bool:
	"""Check if currently executing an ability"""
	return is_executing

# ============================================================================
# NON-CANCELLABLE EXECUTION STATUS
# ============================================================================
func get_execution_status() -> Dictionary:
	"""Get current execution status - useful for debugging"""
	if not is_executing:
		return {"executing": false}
	
	return {
		"executing": true,
		"unit_id": current_execution.get("unit_id", ""),
		"ability_id": current_execution.get("ability_id", ""),
		"targets": current_execution.get("targets", []),
		"elapsed_ms": Time.get_ticks_msec() - current_execution.get("start_time", 0)
	}
