# === EventBusDeploymentHelpers.gd ===
# Deployment phase related EventBus helper functions
class_name EventBusDeploymentHelpers
extends RefCounted

var event_bus: Node

func _initialize():
	"""Initialize deployment helpers"""
	print("🎯 EventBus Deployment Helpers initialized")

# ============================================================================
# DEPLOYMENT FLOW HELPERS
# ============================================================================
func emit_flow_start(available_units: Array, deployment_tiles: Array[Vector2i], battle_data):
	"""Start the complete deployment flow"""
	event_bus.deployment_phase.emit(available_units, deployment_tiles, {"battle_data": battle_data})

func emit_unit_deployment_complete(unit_id: String, tile_position: Vector2i, slot_index: int):
	"""Complete unit deployment with all necessary signals"""
	event_bus.unit_deployed.emit(unit_id, tile_position, slot_index)
	event_bus.unit_position_changed.emit(unit_id, tile_position)
	event_bus.unit_deployment_changed.emit(unit_id, true)

func emit_deployment_completion(final_state: Dictionary):
	"""Complete entire deployment phase"""
	event_bus.deployment_confirmed.emit(final_state)
	
	# Equipment is now locked for all deployed units
	for unit_data in final_state.get("deployed_units", []):
		var unit_id = unit_data.get("unit_id", "")
		if not unit_id.is_empty():
			var equipment = unit_data.get("equipment", {})
			event_bus.equipment_locked.emit(unit_id, equipment)

func emit_invalid_placement(unit_id: String, attempted_tile: Vector2i, violation_reason: String):
	"""Emit invalid unit placement attempt"""
	event_bus.unit_invalid_placement.emit(unit_id, attempted_tile, violation_reason)
	print("❌ EventBus: Invalid placement - %s at %s (%s)" % [unit_id, attempted_tile, violation_reason])

func emit_recruitment_offer(available_units: Array, recruitment_context: Dictionary):
	"""Emit recruitment offer for deployment"""
	event_bus.recruitment_offered.emit(available_units, recruitment_context)
	print("🎖️ EventBus: Recruitment offered - %d units available" % available_units.size())

# ============================================================================
# EQUIPMENT DEPLOYMENT HELPERS
# ============================================================================
func emit_equipment_change(unit_id: String, slot: String, old_item, new_item):
	"""Emit equipment change during deployment"""
	event_bus.equipment_changed.emit(unit_id, slot, old_item, new_item)
	if new_item:
		event_bus.equipment_equipped.emit(unit_id, slot, new_item)
	else:
		event_bus.equipment_unequipped.emit(unit_id, slot)

func emit_equipment_lock(unit_id: String, equipment_snapshot: Dictionary):
	"""Lock equipment for deployed unit"""
	event_bus.equipment_locked.emit(unit_id, equipment_snapshot)
	print("🔒 EventBus: Equipment locked for %s" % unit_id)

func emit_equipment_passives_update(unit_id: String, passives: Array[String]):
	"""Update equipment passives for deployed unit"""
	event_bus.equipment_passives_updated.emit(unit_id, passives)

func emit_equipment_tags_update(unit_id: String, tags: Array[String]):
	"""Update equipment tags for deployed unit"""
	event_bus.equipment_tags_updated.emit(unit_id, tags)

# ============================================================================
# POSITION AND STATE HELPERS
# ============================================================================
func emit_position_change(unit_id: String, new_position: Vector2i):
	"""Emit unit position change during deployment"""
	event_bus.unit_position_changed.emit(unit_id, new_position)

func emit_deployment_status_change(unit_id: String, is_deployed: bool):
	"""Emit deployment status change"""
	event_bus.unit_deployment_changed.emit(unit_id, is_deployed)
	
	var status = "deployed" if is_deployed else "undeployed"
	print("🎯 EventBus: Unit %s %s" % [unit_id, status])

func emit_turn_state_change(unit_id: String, can_move: bool, can_act: bool):
	"""Emit turn state change for deployed unit"""
	event_bus.unit_turn_state_changed.emit(unit_id, can_move, can_act)

# ============================================================================
# COMPLEX DEPLOYMENT FLOWS
# ============================================================================
func emit_full_unit_deployment_sequence(unit_id: String, tile_position: Vector2i, slot_index: int, equipment: Dictionary = {}):
	"""Emit complete unit deployment sequence with all related events"""
	# Basic deployment
	emit_unit_deployment_complete(unit_id, tile_position, slot_index)
	
	# Equipment handling
	if not equipment.is_empty():
		emit_equipment_lock(unit_id, equipment)
		
		# Emit passives and tags if available
		var passives = equipment.get("passives", [])
		var tags = equipment.get("tags", [])
		
		if passives.size() > 0:
			emit_equipment_passives_update(unit_id, passives)
		
		if tags.size() > 0:
			emit_equipment_tags_update(unit_id, tags)
	
	# Set initial turn state
	emit_turn_state_change(unit_id, true, true)
	
	print("✅ EventBus: Full deployment sequence completed for %s" % unit_id)

func emit_deployment_phase_transition(phase_from: String, phase_to: String, context: Dictionary = {}):
	"""Emit deployment phase transitions"""
	print("🔄 EventBus: Deployment phase %s → %s" % [phase_from, phase_to])
	
	match phase_to:
		"unit_selection":
			print("🎖️ EventBus: Starting unit selection phase")
		"positioning":
			print("🎯 EventBus: Starting unit positioning phase")
		"equipment_setup":
			print("⚙️ EventBus: Starting equipment setup phase")
		"confirmation":
			print("✅ EventBus: Starting deployment confirmation phase")
		"complete":
			print("🏁 EventBus: Deployment phase complete")

func emit_deployment_validation_results(validation_results: Dictionary):
	"""Emit deployment validation results"""
	var valid_units = validation_results.get("valid_units", [])
	var invalid_units = validation_results.get("invalid_units", [])
	var warnings = validation_results.get("warnings", [])
	
	print("🔍 EventBus: Deployment validation - %d valid, %d invalid, %d warnings" % [
		valid_units.size(), invalid_units.size(), warnings.size()
	])
	
	# Emit specific invalid placements
	for invalid_unit in invalid_units:
		var unit_id = invalid_unit.get("unit_id", "")
		var tile = invalid_unit.get("attempted_tile", Vector2i.ZERO)
		var reason = invalid_unit.get("reason", "Unknown violation")
		emit_invalid_placement(unit_id, tile, reason)

# ============================================================================
# RECRUITMENT INTEGRATION HELPERS
# ============================================================================
func emit_recruitment_deployment_flow(unit_id: String, source: String, auto_deploy: bool = false):
	"""Handle recruitment during deployment phase"""
	# Emit recruitment first
	event_bus.unit_recruitment_requested.emit(unit_id, source)
	
	if auto_deploy:
		# Auto-deployment logic can be handled by deployment system
		print("🎯 EventBus: Auto-deployment requested for %s" % unit_id)

func emit_unit_availability_change(newly_available: Array[String], newly_unavailable: Array[String]):
	"""Emit changes in unit availability for deployment"""
	if newly_available.size() > 0:
		print("🎉 EventBus: New units available for deployment: %s" % newly_available)
	
	if newly_unavailable.size() > 0:
		print("❌ EventBus: Units no longer available: %s" % newly_unavailable)

# ============================================================================
# DEPLOYMENT STATISTICS AND TRACKING
# ============================================================================
func emit_deployment_statistics(stats: Dictionary):
	"""Emit deployment phase statistics"""
	var deployed_count = stats.get("deployed_count", 0)
	var available_count = stats.get("available_count", 0)
	var max_deployment = stats.get("max_deployment", 0)
	
	print("📊 EventBus: Deployment stats - %d/%d deployed (max: %d)" % [
		deployed_count, max_deployment, available_count
	])

func emit_deployment_cost_analysis(cost_data: Dictionary):
	"""Emit deployment cost analysis (for games with deployment costs)"""
	var total_cost = cost_data.get("total_cost", 0)
	var budget = cost_data.get("budget", 0)
	var remaining = cost_data.get("remaining", 0)
	
	print("💰 EventBus: Deployment costs - %d/%d used (%d remaining)" % [
		total_cost, budget, remaining
	])

# ============================================================================
# ERROR HANDLING AND RECOVERY
# ============================================================================
func emit_deployment_error(error_type: String, error_data: Dictionary):
	"""Emit deployment errors for proper handling"""
	match error_type:
		"insufficient_units":
			print("❌ EventBus: Deployment error - not enough units available")
		"invalid_formation":
			print("❌ EventBus: Deployment error - invalid formation")
		"equipment_conflict":
			print("❌ EventBus: Deployment error - equipment conflicts detected")
		"budget_exceeded":
			print("❌ EventBus: Deployment error - deployment budget exceeded")
		_:
			print("❌ EventBus: Deployment error - %s" % error_type)

func emit_deployment_recovery(recovery_action: String, recovery_data: Dictionary):
	"""Emit deployment recovery actions"""
	match recovery_action:
		"auto_fix":
			print("🔧 EventBus: Auto-fixing deployment issues")
		"revert_changes":
			print("↩️ EventBus: Reverting deployment changes")
		"suggest_alternatives":
			print("💡 EventBus: Suggesting deployment alternatives")
		_:
			print("🔧 EventBus: Deployment recovery - %s" % recovery_action)
