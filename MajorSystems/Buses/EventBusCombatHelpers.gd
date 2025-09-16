# === EventBusCombatHelpers.gd ===
# Combat-related EventBus helper functions (Enhanced with New Combat System Integration)
class_name EventBusCombatHelpers
extends RefCounted

var event_bus: Node

func _initialize():
	"""Initialize combat helpers"""
	print("⚔️ EventBus Combat Helpers initialized with enhanced combat system integration")

# ============================================================================
# EXISTING COMBAT FLOW HELPERS (Preserved)
# ============================================================================

func emit_combat_chain(attacker, target, damage: int, damage_type: String = "physical"):
	"""Emit a standard attack sequence"""
	event_bus.unit_damaged.emit(target, damage, attacker, damage_type)
	if target.hp <= 0:
		event_bus.unit_died.emit(target.id, "combat", attacker.id)
		event_bus.exp_gained.emit(attacker.id, target.exp_value, "kill", "combat")

func emit_level_up_chain(unit_id, new_level: int, old_level: int, gained_stats: Dictionary, learned_skills: Array = []):
	"""Emit level up and any learned skills"""
	event_bus.level_up.emit(unit_id, old_level, new_level, gained_stats)
	for skill_id in learned_skills:
		event_bus.skill_learned.emit(unit_id, skill_id, new_level)

func emit_target_selection_flow(source_unit_id: String, category: String, valid_targets: Array[String]):
	"""Emit complete target selection sequence"""
	event_bus.target_selection_started.emit(source_unit_id, category)
	event_bus.valid_targets_highlighted.emit(valid_targets, category)

func emit_action_menu_flow(unit_id: String, action_type: String):
	"""Emit action menu interaction"""
	event_bus.unit_action_requested.emit(action_type, unit_id)

func emit_turn_transition(unit_id: String, from_phase: String, to_phase: String):
	"""Emit turn phase transition"""
	event_bus.turn_phase_changed.emit(unit_id, from_phase, to_phase)
	if to_phase == "action":
		event_bus.action_phase_started.emit(unit_id)
	elif from_phase == "action":
		event_bus.action_phase_ended.emit(unit_id)

func emit_unit_death_consequences(unit_id: String, cause: String, battle_context: Dictionary = {}):
	"""Emit unit death with full consequence chain"""
	# Primary death event
	event_bus.unit_died.emit(unit_id, cause, battle_context.get("attacker", ""))
	
	# Army composition update
	if event_bus.has_signal("army_composition_changed"):
		event_bus.army_composition_changed.emit()
	
	print("💀 EventBus: Unit death consequences processed - %s" % unit_id)

func emit_unit_revival_flow(unit_id: String, method: String, context: Dictionary = {}):
	"""Complete unit revival flow"""
	if event_bus.has_signal("unit_revived"):
		event_bus.unit_revived.emit(unit_id, method)
	
	# Army composition update
	if event_bus.has_signal("army_composition_changed"):
		event_bus.army_composition_changed.emit()
	
	print("✨ EventBus: Unit revival processed - %s (%s)" % [unit_id, method])

func emit_victory_condition_flow(condition_type: String, progress: Dictionary = {}):
	"""Emit victory condition progress and completion"""
	if event_bus.has_signal("victory_achieved"):
		event_bus.victory_achieved.emit(condition_type)

func emit_defeat_condition_flow(condition_type: String, reason: String = ""):
	"""Emit defeat condition detection"""
	if event_bus.has_signal("defeat_detected"):
		event_bus.defeat_detected.emit(condition_type)
	print("💀 EventBus: Defeat condition triggered - %s" % condition_type)

# ============================================================================
# FACTION-BASED TURN MANAGEMENT HELPERS (Enhanced)
# ============================================================================

func emit_faction_turn_flow(faction: String, available_units: Array[String]):
	"""Emit complete faction turn start flow"""
	if event_bus.has_signal("faction_turn_started"):
		event_bus.faction_turn_started.emit(faction, available_units)
	
	print("🎯 EventBus: %s faction turn started (%d units)" % [faction, available_units.size()])

func emit_faction_turn_end_flow(faction: String, reason: String):
	"""Emit complete faction turn end flow"""
	if event_bus.has_signal("faction_turn_ended"):
		event_bus.faction_turn_ended.emit(faction, reason)
	
	print("🔚 EventBus: %s faction turn ended (%s)" % [faction, reason])

func emit_turn_skip_flow(faction: String, reason: String):
	"""Emit turn skip flow"""
	if event_bus.has_signal("faction_turn_skipped"):
		event_bus.faction_turn_skipped.emit(faction, reason)
	print("⏩ EventBus: %s turn skipped (%s)" % [faction, reason])

func emit_round_transition_flow(old_round: int, new_round: int):
	"""Emit round transition flow"""
	if event_bus.has_signal("round_completed"):
		event_bus.round_completed.emit(new_round)
	print("🔄 EventBus: Round %d → %d" % [old_round, new_round])

func emit_unit_action_completion_flow(unit_id: String, action_type: String, target_pos: Vector2i = Vector2i(-1, -1), target_unit: String = ""):
	"""Emit unit action completion with turn system integration"""
	if event_bus.has_signal("unit_action_executed"):
		event_bus.unit_action_executed.emit(unit_id, action_type, target_pos, target_unit)
	
	if event_bus.has_signal("unit_turn_completed_by_action"):
		event_bus.unit_turn_completed_by_action.emit(unit_id, action_type)
	
	if event_bus.has_signal("unit_acted"):
		event_bus.unit_acted.emit(unit_id, action_type, "action")
	
	print("⚡ EventBus: Unit %s completed %s action" % [unit_id, action_type])

# ============================================================================
# NEW: STATUS EFFECT FLOW HELPERS
# ============================================================================

func emit_status_application_flow(target_id: String, effect_id: String, duration: int, source_id: String, effect_data: Dictionary = {}):
	"""Emit complete status effect application flow"""
	if event_bus.has_signal("status_applied"):
		event_bus.status_applied.emit(target_id, effect_id, duration, source_id)
	
	print("🌟 EventBus: Status %s applied to %s for %d turns" % [effect_id, target_id, duration])

func emit_status_removal_flow(target_id: String, effect_id: String, reason: String, effect_data: Dictionary = {}):
	"""Emit complete status effect removal flow"""
	if event_bus.has_signal("status_removed"):
		event_bus.status_removed.emit(target_id, effect_id, reason)
	
	print("🗑️ EventBus: Status %s removed from %s (%s)" % [effect_id, target_id, reason])

func emit_status_expiration_flow(target_id: String, effect_id: String, final_tick_effects: Dictionary = {}):
	"""Emit status effect expiration flow"""
	if event_bus.has_signal("status_expired"):
		event_bus.status_expired.emit(target_id, effect_id)
	
	print("⏰ EventBus: Status %s expired on %s" % [effect_id, target_id])

func emit_turn_effects_processing_flow(unit_id: String, effects_processed: Array, total_damage: int = 0, total_healing: int = 0):
	"""Emit turn-based status effect processing flow"""
	if event_bus.has_signal("turn_effects_processed"):
		event_bus.turn_effects_processed.emit(unit_id, effects_processed)
	
	# Emit individual damage/healing if any occurred
	if total_damage > 0:
		if event_bus.has_signal("unit_damaged"):
			event_bus.unit_damaged.emit(unit_id, total_damage, "status_effects", "status")
	
	if total_healing > 0:
		if event_bus.has_signal("unit_healed"):
			event_bus.unit_healed.emit(unit_id, total_healing, "status_effects")
	
	print("⚡ EventBus: Turn effects processed for %s (%d effects)" % [unit_id, effects_processed.size()])

# ============================================================================
# NEW: ACTION VALIDATION FLOW HELPERS
# ============================================================================

func emit_action_validation_flow(unit_id: String, action_type: String, validation_result: Dictionary):
	"""Emit action validation flow"""
	var is_valid = validation_result.get("valid", false)
	var reason = validation_result.get("reason", "unknown")
	
	if is_valid:
		if event_bus.has_signal("action_validation_performed"):
			event_bus.action_validation_performed.emit(unit_id, action_type, validation_result)
		print("✅ EventBus: Action validation passed - %s can %s" % [unit_id, action_type])
	else:
		if event_bus.has_signal("action_validation_failed"):
			event_bus.action_validation_failed.emit(unit_id, action_type, reason)
		print("❌ EventBus: Action validation failed - %s cannot %s (%s)" % [unit_id, action_type, reason])

func emit_batch_validation_flow(validation_results: Array):
	"""Emit batch action validation results"""
	var passed = 0
	var failed = 0
	
	for result in validation_results:
		if typeof(result) == TYPE_DICTIONARY:
			var unit_id = result.get("unit_id", "")
			var action_type = result.get("action_type", "")
			var validation = result.get("validation", {})
			
			emit_action_validation_flow(unit_id, action_type, validation)
			
			if validation.get("valid", false):
				passed += 1
			else:
				failed += 1
	
	print("📊 EventBus: Batch validation completed - %d passed, %d failed" % [passed, failed])

# ============================================================================
# NEW: COMBAT RESOLUTION FLOW HELPERS
# ============================================================================

func emit_combat_action_resolution_flow(action_data: Dictionary, result: Dictionary):
	"""Emit combat action resolution flow"""
	var success = result.get("success", false)
	var action_type = action_data.get("type", "unknown")
	var unit_id = action_data.get("unit_id", "")
	
	if success:
		if event_bus.has_signal("combat_action_resolved"):
			event_bus.combat_action_resolved.emit(action_data, result)
		print("✅ EventBus: Combat action resolved - %s %s succeeded" % [unit_id, action_type])
	else:
		var reason = result.get("reason", "unknown")
		if event_bus.has_signal("combat_action_failed"):
			event_bus.combat_action_failed.emit(action_data, reason)
		print("❌ EventBus: Combat action failed - %s %s failed (%s)" % [unit_id, action_type, reason])

func emit_batch_action_resolution_flow(batch_results: Dictionary):
	"""Emit batch action resolution results"""
	var successful = batch_results.get("successful", 0)
	var failed = batch_results.get("failed", 0)
	var results = batch_results.get("results", [])
	
	for i in range(results.size()):
		var result = results[i]
		var action_data = {"type": "batch_action_%d" % i, "unit_id": "batch"}
		emit_combat_action_resolution_flow(action_data, result)
	
	print("📊 EventBus: Batch actions completed - %d successful, %d failed" % [successful, failed])

# ============================================================================
# NEW: MOVEMENT FLOW HELPERS
# ============================================================================

func emit_movement_completion_flow(unit_id: String, from_pos: Vector2i, to_pos: Vector2i, movement_type: String = "normal"):
	"""Emit complete movement flow"""
	# Basic movement events
	if event_bus.has_signal("unit_moved"):
		event_bus.unit_moved.emit(unit_id, from_pos, to_pos)
	
	if event_bus.has_signal("unit_position_changed"):
		event_bus.unit_position_changed.emit(unit_id, to_pos)
	
	# Special movement types
	if movement_type != "normal" and event_bus.has_signal("forced_movement_applied"):
		event_bus.forced_movement_applied.emit(unit_id, from_pos, to_pos, movement_type)
	
	print("🚶 EventBus: Movement completed - %s moved %s → %s (%s)" % [unit_id, from_pos, to_pos, movement_type])

func emit_movement_failure_flow(unit_id: String, target_pos: Vector2i, reason: String, attempted_from: Vector2i = Vector2i(-1, -1)):
	"""Emit movement failure flow"""
	if event_bus.has_signal("movement_failed"):
		event_bus.movement_failed.emit(unit_id, reason)
	
	print("🚫 EventBus: Movement failed - %s cannot reach %s (%s)" % [unit_id, target_pos, reason])

func emit_forced_movement_flow(unit_id: String, from_pos: Vector2i, to_pos: Vector2i, force_type: String, source_id: String = ""):
	"""Emit forced movement flow (push, teleport, etc.)"""
	if event_bus.has_signal("forced_movement_applied"):
		event_bus.forced_movement_applied.emit(unit_id, from_pos, to_pos, force_type)
	
	# Also emit regular movement
	emit_movement_completion_flow(unit_id, from_pos, to_pos, force_type)
	
	print("⚡ EventBus: Forced movement - %s %s from %s to %s" % [unit_id, force_type, from_pos, to_pos])

# ============================================================================
# ENHANCED COMBAT ACTION FLOWS (Updated with New System)
# ============================================================================

func emit_ability_use_complete_flow(user_id: String, ability_id: String, targets: Array[String], results: Dictionary):
	"""Enhanced ability use chain with new system integration"""
	# Ability casting
	if event_bus.has_signal("attack_cast"):
		event_bus.attack_cast.emit(user_id, ability_id, targets)
	
	# Process results for each target
	for target_id in targets:
		var target_result = results.get(target_id, {})
		
		# Damage
		if target_result.get("damaged", false):
			if event_bus.has_signal("unit_damaged"):
				event_bus.unit_damaged.emit(target_id, target_result.damage, user_id, target_result.get("damage_type", "ability"))
		
		# Healing
		if target_result.get("healed", false):
			if event_bus.has_signal("unit_healed"):
				event_bus.unit_healed.emit(target_id, target_result.heal_amount, user_id)
		
		# Status effects
		if target_result.get("status_applied", false):
			emit_status_application_flow(target_id, target_result.status_id, target_result.duration, user_id)
	
	# Action completion (NEW: integrates with validation and resolution)
	var action_data = {
		"type": "ability",
		"unit_id": user_id,
		"ability_id": ability_id,
		"targets": targets
	}
	emit_combat_action_resolution_flow(action_data, {"success": true, "results": results})
	
	# Turn completion
	emit_unit_action_completion_flow(user_id, "ability", Vector2i(-1, -1), "")
	
	print("✨ EventBus: Complete ability flow - %s used %s on %d targets" % [user_id, ability_id, targets.size()])

func emit_attack_complete_flow(attacker_id: String, target_id: String, damage_data: Dictionary, attack_type: String = "basic"):
	"""Enhanced attack chain with new system integration"""
	# Attack casting
	if event_bus.has_signal("attack_cast"):
		event_bus.attack_cast.emit(attacker_id, attack_type, target_id)
	
	# Damage resolution
	if damage_data.get("damage", 0) > 0:
		if event_bus.has_signal("unit_damaged"):
			event_bus.unit_damaged.emit(target_id, damage_data.damage, attacker_id, damage_data.get("damage_category", "physical"))
	
	# Critical hit
	if damage_data.get("critical", false):
		if event_bus.has_signal("critical_hit"):
			event_bus.critical_hit.emit(attacker_id, target_id, damage_data.get("crit_multiplier", 1.5))
	
	# Action resolution (NEW)
	var action_data = {
		"type": "attack",
		"unit_id": attacker_id,
		"target_id": target_id
	}
	emit_combat_action_resolution_flow(action_data, {"success": true, "damage_data": damage_data})
	
	# Turn completion
	emit_unit_action_completion_flow(attacker_id, "attack", Vector2i(-1, -1), target_id)
	
	print("⚔️ EventBus: Complete attack flow - %s attacked %s for %d damage" % [attacker_id, target_id, damage_data.get("damage", 0)])

# ============================================================================
# ARMY MANAGEMENT INTEGRATION HELPERS
# ============================================================================

func emit_army_composition_change_flow(change_type: String, unit_id: String, additional_data: Dictionary = {}):
	"""Emit army composition change flow"""
	if event_bus.has_signal("army_composition_changed"):
		event_bus.army_composition_changed.emit()
	
	if event_bus.has_signal("unit_deployment_changed"):
		var is_deployed = change_type == "deployment" and additional_data.get("deployed", false)
		event_bus.unit_deployment_changed.emit(unit_id, is_deployed)
	
	print("🏛️ EventBus: Army composition changed - %s (%s)" % [change_type, unit_id])

func emit_deployment_flow(unit_id: String, tile_position: Vector2i, deployment_slot: int, deployment_state: Dictionary = {}):
	"""Emit unit deployment flow"""
	if event_bus.has_signal("unit_deployed"):
		event_bus.unit_deployed.emit(unit_id, tile_position, deployment_slot)
	
	if event_bus.has_signal("unit_deployment_changed"):
		event_bus.unit_deployment_changed.emit(unit_id, true)
	
	emit_army_composition_change_flow("deployment", unit_id, {"deployed": true, "position": tile_position})
	
	print("🎯 EventBus: Unit deployed - %s at %s (slot %d)" % [unit_id, tile_position, deployment_slot])

# ============================================================================
# CONVENIENCE METHODS FOR COMMON PATTERNS (Enhanced)
# ============================================================================

func emit_wait_action_complete_flow(unit_id: String):
	"""Emit complete wait action flow (NEW: with validation and resolution)"""
	# Action resolution
	var action_data = {"type": "wait", "unit_id": unit_id}
	emit_combat_action_resolution_flow(action_data, {"success": true, "reason": "wait_completed"})
	
	# Turn completion
	emit_unit_action_completion_flow(unit_id, "wait")
	
	print("⏸️ EventBus: Complete wait flow - %s waited (turn ended)" % unit_id)

func emit_end_turn_request_flow(faction: String, requester: String = "player"):
	"""Emit end turn request flow"""
	if event_bus.has_signal("end_turn_requested"):
		event_bus.end_turn_requested.emit(faction)
	print("🔚 EventBus: End turn requested for %s by %s" % [faction, requester])

func emit_combat_system_ready_flow(battle_context: Dictionary):
	"""Emit combat system initialization complete flow"""
	if event_bus.has_signal("combat_phase_started"):
		event_bus.combat_phase_started.emit()
	
	print("⚔️ EventBus: Combat system ready for battle")

# ============================================================================
# INTEGRATION VALIDATION HELPERS
# ============================================================================

func validate_signal_availability() -> Dictionary:
	"""Validate that all expected signals are available in EventBus"""
	var required_signals = [
		# Core combat
		"unit_damaged", "unit_died", "unit_healed", "attack_cast",
		# Status effects (NEW)
		"status_applied", "status_removed", "status_expired", "turn_effects_processed",
		# Action validation (NEW)
		"action_validation_performed", "action_validation_failed",
		# Combat resolution (NEW)
		"combat_action_resolved", "combat_action_failed",
		# Movement (NEW)
		"movement_failed", "forced_movement_applied",
		# Turn management
		"faction_turn_started", "faction_turn_ended", "unit_action_executed",
		# Army management
		"army_composition_changed", "unit_deployment_changed"
	]
	
	var missing_signals = []
	var available_signals = []
	
	for signal_name in required_signals:
		if event_bus.has_signal(signal_name):
			available_signals.append(signal_name)
		else:
			missing_signals.append(signal_name)
	
	return {
		"total_checked": required_signals.size(),
		"available": available_signals.size(),
		"missing": missing_signals.size(),
		"missing_signals": missing_signals,
		"all_available": missing_signals.is_empty()
	}

# ============================================================================
# DEBUG AND TESTING HELPERS
# ============================================================================

func test_all_combat_flows():
	"""Test all combat flow helpers (for debugging)"""
	print("🧪 EventBus Combat Helpers: Testing all flows...")
	
	# Test basic flows
	emit_faction_turn_flow("player", ["unit_1", "unit_2"])
	emit_status_application_flow("unit_1", "poison", 3, "unit_2")
	emit_action_validation_flow("unit_1", "attack", {"valid": true, "reason": "test"})
	emit_combat_action_resolution_flow({"type": "test", "unit_id": "unit_1"}, {"success": true})
	emit_movement_completion_flow("unit_1", Vector2i(0, 0), Vector2i(1, 1))
	
	print("🧪 EventBus Combat Helpers: Flow testing completed")
