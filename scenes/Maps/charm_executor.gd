# ============================================================================
# CHARM EXECUTOR - Executes charm actions (NO input token management)
# @role         Action executor for charm interactions
# @purpose      Execute charm actions, apply ego boosts, handle passion damage
# @scope        Charm execution and effect application
# @depends_on   BattleRegistry, DamageManager, CharmHeartData, relationship system
# ============================================================================

extends Node
class_name CharmExecutor

# ============================================================================
# DEPENDENCIES
# ============================================================================
@export var battle_registry: BattleRegistry
@export var damage_manager: DamageManager
@export var charm_data: CharmHeartData
@export var relationship_system: RelationshipSystem
@export var battle_event_bus: BattleEventBus
# ============================================================================
# CHARM EGO BOOST VALUES
# ============================================================================
const CHARM_EGO_BOOSTS = {
	"flirt": 1,      # Low risk, low ego boost
	"comfort": 1,    # Low risk, low ego boost
	"heavy": 2,      # Medium risk, medium ego boost
	"gift": 2,       # Medium risk, medium ego boost
	"kiss": 3,       # High risk, high ego boost
	"seduce": 3,     # High risk, high ego boost
	"passion": 0     # this is only for enemies and damage dealing power
}

# ============================================================================
# SIGNALS
# ============================================================================
signal charm_execution_complete(result: Dictionary)
signal ego_boost_applied(unit_id: String, charm_type: String, ego_boost: int)
signal passion_damage_dealt(attacker_id: String, target_id: String, damage: int)
signal play_charm_animation(unit_id: String, animation_name: String)
# Add this method to CharmExecutor
func _emit_heart_change_signal(unit_id: String, old_hearts: int, new_hearts: int, max_hearts: int):
	if battle_event_bus and battle_event_bus.has_signal("unit_hearts_changed"):
		battle_event_bus.unit_hearts_changed.emit(unit_id, old_hearts, new_hearts, max_hearts)
		print("CharmExecutor: Emitted heart change signal for %s - %d->%d/%d" % [unit_id, old_hearts, new_hearts, max_hearts])
	else:
		print("CharmExecutor: Warning - BattleEventBus not assigned or missing signal")
# ============================================================================
# EXECUTION API - Simplified (no token management)
# ============================================================================
func execute_charm(caster_id: String, target_id: String, charm_type: String, input_token: InputHandler.InputToken = null) -> Dictionary:
	print("DEBUG: CharmExecutor.execute_charm() called with relationship_system: %s" % relationship_system)
	"""Execute a charm action with full validation and effect application"""
	print("CharmExecutor: Executing %s from %s to %s" % [charm_type, caster_id, target_id])
	
	# Validate inputs
	var validation_result = _validate_execution_inputs(caster_id, target_id, charm_type)
	if not validation_result.valid:
		return _create_failure_result(caster_id, target_id, charm_type, validation_result.reason)
	
	# Get the cost from configuration
	var cost = charm_data.get_cost(charm_type)
	
	# Get the unit's heart component from battle registry
	var heart_component = battle_registry.get_unit_component(caster_id, "charm_hearts")
	if not heart_component:
		return _create_failure_result(caster_id, target_id, charm_type, "no_charm_hearts_component")
	
	# Track heart values for visual updates
	var old_hearts = heart_component.get_current_hearts()
	var max_hearts = heart_component.get_max_hearts() if heart_component.has_method("get_max_hearts") else 0
	
	# Check if they can afford it
	if not heart_component.can_afford_cost(cost):
		return _create_failure_result(caster_id, target_id, charm_type, "insufficient_hearts")
	
	# Use the hearts
	if not heart_component.use_hearts_cost(cost):
		return _create_failure_result(caster_id, target_id, charm_type, "failed_to_use_hearts")
	
	# Get new heart count and emit visual update signal
	var new_hearts = heart_component.get_current_hearts()
	_emit_heart_change_signal(caster_id, old_hearts, new_hearts, max_hearts)
	
	var heart_result = {
		"success": true,
		"cost": cost,
		"remaining": new_hearts,
		"old_hearts": old_hearts,
		"max_hearts": max_hearts
	}
	
	# Process charm interaction through relationship system
	var charm_result = {
		"source_id": caster_id,
		"target_id": target_id,
		"charm_type": charm_type
	}
	
	var relationship_result = relationship_system.process_charm_result(charm_result)
	var charm_success = relationship_result.charm_success
	
	print("CharmExecutor: Charm %s - relationship result: %s" % [charm_type, "SUCCESS" if charm_success else "FAILURE"])
	print("CharmExecutor: Hearts used - %d cost, %d->%d remaining" % [cost, old_hearts, new_hearts])
	
	# ANIMATION SIGNALS - Emit animations based on results
	_emit_charm_animations(caster_id, target_id, charm_type, charm_success)
	
	# Apply ego boosts on success
	var ego_results = []
	if charm_success:
		ego_results = _apply_ego_boosts(caster_id, target_id, charm_type)
		
		# Handle special passion damage for enemies
		if charm_type == "passion" and _is_enemy_target(caster_id, target_id):
			var damage_result = _apply_passion_damage(caster_id, target_id)
			relationship_result["passion_damage"] = damage_result
	
	# Create comprehensive result
	var execution_result = {
		"success": true,
		"charm_success": charm_success,
		"caster_id": caster_id,
		"target_id": target_id,
		"charm_type": charm_type,
		"heart_cost": heart_result.cost,
		"remaining_hearts": heart_result.remaining,
		"old_hearts": heart_result.old_hearts,
		"max_hearts": heart_result.max_hearts,
		"relationship_result": relationship_result,
		"ego_boosts": ego_results,
		"execution_time": Time.get_ticks_msec()
	}
	
	# Emit completion signal (CharmSystemCoordinator handles all cleanup)
	charm_execution_complete.emit(execution_result)
	
	print("CharmExecutor: Charm execution complete - %s %s" % [charm_type, "succeeded" if charm_success else "failed"])
	return execution_result

# Add this new helper function
func _emit_charm_animations(caster_id: String, target_id: String, charm_type: String, charm_success: bool):
	"""Emit animation signals based on charm execution results"""
	
	# Caster always plays their charm animation
	if has_signal("play_charm_animation"):
		play_charm_animation.emit(caster_id, charm_type)
		print("CharmExecutor: Caster animation - %s plays %s" % [caster_id, charm_type])
	
	# Target animation based on success/failure
	if charm_success:
		# Success: target plays comfort animation
		if has_signal("play_charm_animation"):
			play_charm_animation.emit(target_id, "comfort")
			print("CharmExecutor: Target success animation - %s plays comfort" % target_id)
	else:
		# Failure: target plays betrayal animation  
		if has_signal("play_charm_animation"):
			play_charm_animation.emit(target_id, "betrayal")
			print("CharmExecutor: Target failure animation - %s plays betrayal" % target_id)

# ============================================================================
# EGO BOOST APPLICATION
# ============================================================================

func _apply_ego_boosts(caster_id: String, target_id: String, charm_type: String) -> Array[Dictionary]:
	"""Apply ego boosts to both caster and target based on charm level"""
	var ego_boost = CHARM_EGO_BOOSTS.get(charm_type, 1)
	var results: Array[Dictionary] = []  # Explicitly type the array
	# Apply ego boost to caster
	var caster_result = _apply_ego_boost_to_unit(caster_id, charm_type, ego_boost)
	if caster_result.success:
		results.append(caster_result)
		ego_boost_applied.emit(caster_id, charm_type, ego_boost)
	
	# Apply ego boost to target
	var target_result = _apply_ego_boost_to_unit(target_id, charm_type, ego_boost)
	if target_result.success:
		results.append(target_result)
		ego_boost_applied.emit(target_id, charm_type, ego_boost)
	
	print("CharmExecutor: Applied ego boost +%d to %s and %s" % [ego_boost, caster_id, target_id])
	return results #traying to return array of type array expected return type array(dictionary

func _apply_ego_boost_to_unit(unit_id: String, charm_type: String, ego_boost: int) -> Dictionary:
	"""Apply ego boost to a specific unit"""
	var stats_node = battle_registry.get_unit_component(unit_id, "stats")
	if not stats_node:
		return {
			"success": false,
			"unit_id": unit_id,
			"reason": "no_stats_component"
		}
	
	# Create temporary ego modifier
	var ego_modifier = StatModifier.create_add(
		StatKeys.Key.EGO,
		ego_boost,
		"charm_" + charm_type,
		3  # Lasts 3 turns
	)
	
	var success = stats_node.add_modifier(ego_modifier)
	
	return {
		"success": success,
		"unit_id": unit_id,
		"charm_type": charm_type,
		"ego_boost": ego_boost,
		"modifier": ego_modifier
	}

# ============================================================================
# PASSION DAMAGE HANDLING
# ============================================================================

func _apply_passion_damage(attacker_id: String, target_id: String) -> Dictionary:
	"""Apply passion damage (33% of target's current HP) to enemy targets"""
	var target_stats = battle_registry.get_unit_component(target_id, "stats")
	if not target_stats:
		return {
			"success": false,
			"reason": "no_target_stats"
		}
	
	# Calculate 33% of current HP
	var current_hp = target_stats.stats.current_hp if target_stats.has_method("get_combat_stats") else target_stats.current_hp
	var damage_amount = max(1, int(current_hp * 0.33))  # Minimum 1 damage
	
	# Create damage context for DamageManager
	var damage_context = {
		"damage_type": "passion",
		"damage_category": "charm",
		"ability": "passion_charm",
		"charm_action": true,
		"calculation_details": {
			"base_hp": current_hp,
			"percentage": 33,
			"raw_damage": current_hp * 0.33,
			"final_damage": damage_amount
		}
	}
	
	print("CharmExecutor: Applying passion damage - %d damage (33%% of %d HP)" % [damage_amount, current_hp])
	
	# Apply damage through DamageManager
	var damage_result
	if damage_manager and damage_manager.has_method("apply_damage"):
		damage_result = damage_manager.apply_damage(attacker_id, target_id, damage_amount, damage_context)
	else:
		# Fallback: apply damage directly to stats
		damage_result = target_stats.take_damage_with_shield_from_attacker(damage_amount, attacker_id, damage_context)
		damage_result["success"] = true
		damage_result["damage"] = damage_amount
		damage_result["target_id"] = target_id
		damage_result["attacker_id"] = attacker_id
	
	# Emit passion damage signal
	passion_damage_dealt.emit(attacker_id, target_id, damage_amount)
	
	print("CharmExecutor: Passion damage applied - %d damage dealt to %s" % [damage_amount, target_id])
	return damage_result

# ============================================================================
# VALIDATION HELPERS
# ============================================================================

func _validate_execution_inputs(caster_id: String, target_id: String, charm_type: String) -> Dictionary:
	"""Validate all inputs for charm execution"""
	var result = {
		"valid": true,
		"reason": ""
	}
	
	# Check for required dependencies
	if not battle_registry:
		result.valid = false
		result.reason = "missing_battle_registry"
		return result
	
	if not charm_data:
		result.valid = false
		result.reason = "missing_charm_data"
		return result
	
	if not relationship_system:
		result.valid = false
		result.reason = "missing_relationship_system"
		return result
	
	# Check unit existence
	if not battle_registry.unit_exists(caster_id):
		result.valid = false
		result.reason = "caster_not_found"
		return result
	
	if not battle_registry.unit_exists(target_id):
		result.valid = false
		result.reason = "target_not_found"
		return result
	
	# Check charm type validity
	if not charm_data.is_valid_charm_type(charm_type):
		result.valid = false
		result.reason = "invalid_charm_type"
		return result
	
	return result

func _is_enemy_target(caster_id: String, target_id: String) -> bool:
	"""Check if target is an enemy relative to caster"""
	if not battle_registry:
		return false
	
	var caster_is_player = battle_registry.is_player_unit(caster_id)
	var target_is_enemy = battle_registry.is_enemy_unit(target_id)
	
	# Player casting on enemy, or enemy casting on player
	return (caster_is_player and target_is_enemy) or (not caster_is_player and battle_registry.is_player_unit(target_id))

# ============================================================================
# RESULT CREATION HELPERS
# ============================================================================

func _create_failure_result(caster_id: String, target_id: String, charm_type: String, reason: String, details: Dictionary = {}) -> Dictionary:
	"""Create a standardized failure result"""
	return {
		"success": false,
		"charm_success": false,
		"caster_id": caster_id,
		"target_id": target_id,
		"charm_type": charm_type,
		"reason": reason,
		"details": details,
		"execution_time": Time.get_ticks_msec()
	}

# ============================================================================
# BATCH EXECUTION SUPPORT
# ============================================================================

func execute_multiple_charms(charm_actions: Array[Dictionary]) -> Array[Dictionary]:
	"""Execute multiple charm actions in sequence (for combo systems)"""
	var results = []
	
	for action in charm_actions:
		if not action.has_all(["caster_id", "target_id", "charm_type"]):
			results.append(_create_failure_result("", "", "", "invalid_action_format"))
			continue
		
		# No token management here - caller handles that
		var result = execute_charm(action.caster_id, action.target_id, action.charm_type)
		results.append(result)
		
		# Stop on first failure
		if not result.success:
			break
	
	return results

# ============================================================================
# PREVIEW AND CALCULATION
# ============================================================================

func preview_charm_effects(caster_id: String, target_id: String, charm_type: String) -> Dictionary:
	"""Preview what would happen if charm were executed (without executing)"""
	var validation = _validate_execution_inputs(caster_id, target_id, charm_type)
	if not validation.valid:
		return {
			"can_execute": false,
			"reason": validation.reason
		}
	
	# Check hearts without consuming
	var can_afford = charm_data.can_unit_afford_charm(battle_registry, caster_id, charm_type)
	if not can_afford:
		return {
			"can_execute": false,
			"reason": "insufficient_hearts"
		}
	
	# Get success chance from relationship system
	var compatibility = relationship_system.get_compatibility_preview(caster_id, target_id)
	var ego_boost = CHARM_EGO_BOOSTS.get(charm_type, 1)
	
	var preview = {
		"can_execute": true,
		"heart_cost": charm_data.get_cost(charm_type),
		"success_chance": compatibility.success_rate,
		"ego_boost": ego_boost,
		"affects_both_units": true,
		"compatibility": compatibility.compatibility
	}
	
	# Add passion damage preview for enemies
	if charm_type == "passion" and _is_enemy_target(caster_id, target_id):
		var target_stats = battle_registry.get_unit_component(target_id, "stats")
		if target_stats:
			var current_hp = target_stats.stats.current_hp if target_stats.has_method("get_combat_stats") else target_stats.current_hp
			preview["passion_damage"] = max(1, int(current_hp * 0.33))
			preview["passion_damage_percentage"] = 33
	
	return preview

# ============================================================================
# STATUS AND DEBUGGING
# ============================================================================

func get_executor_status() -> Dictionary:
	"""Get current executor status"""
	return {
		"has_battle_registry": battle_registry != null,
		"has_damage_manager": damage_manager != null,
		"has_charm_data": charm_data != null,
		"has_relationship_system": relationship_system != null,
		"total_charm_types": CHARM_EGO_BOOSTS.size(),
		"executor_ready": _validate_dependencies()
	}

func _validate_dependencies() -> bool:
	"""Validate all required dependencies are present"""
	return (battle_registry != null and 
			charm_data != null and 
			relationship_system != null)

func debug_charm_execution(caster_id: String, target_id: String, charm_type: String) -> void:
	"""Debug information for charm execution"""
	print("=== CHARM EXECUTION DEBUG ===")
	print("Caster: %s -> Target: %s" % [caster_id, target_id])
	print("Charm Type: %s" % charm_type)
	
	var preview = preview_charm_effects(caster_id, target_id, charm_type)
	print("Can Execute: %s" % preview.get("can_execute", false))
	
	if preview.get("can_execute", false):
		print("Heart Cost: %d" % preview.heart_cost)
		print("Success Chance: %.1f%%" % (preview.success_chance * 100))
		print("Ego Boost: +%d" % preview.ego_boost)
		if preview.has("passion_damage"):
			print("Passion Damage: %d" % preview.passion_damage)
	else:
		print("Failure Reason: %s" % preview.get("reason", "unknown"))
	
	print("Dependencies: %s" % get_executor_status())
	print("=============================")

# ============================================================================
# LEGACY COMPATIBILITY
# ============================================================================
# Note: CharmInputManager now handles the input token parameter
# This executor just focuses on execution logic
