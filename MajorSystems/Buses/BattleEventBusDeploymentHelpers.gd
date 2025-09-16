class_name BattleEventBusDeploymentHelpers
extends RefCounted

## Deployment Helper for BattleEventBus
## Handles unit deployment, zone management, and validation sequences

var battle_event_bus: BattleEventBus

func _init(event_bus: BattleEventBus = null):
	battle_event_bus = event_bus

func initialize(event_bus: BattleEventBus):
	"""Initialize with event bus reference"""
	battle_event_bus = event_bus

func emit_deployment_sequence(zones: Array, eligible_units: Array[String]):
	"""Emit complete deployment start sequence"""
	if not battle_event_bus:
		push_error("[BattleEventBusDeploymentHelpers] No battle_event_bus reference set")
		return
	
	battle_event_bus.deployment_started.emit(zones)
	battle_event_bus.deployment_phase.emit(eligible_units, [], {})
	battle_event_bus.deployment_units_updated.emit(eligible_units)
	
	print("[DeploymentHelpers] Deployment sequence started: %d zones, %d eligible units" % [zones.size(), eligible_units.size()])

func emit_unit_deployment_success(unit_id: String, zone_id: String, tiles: Array):
	"""Emit successful unit deployment"""
	if not battle_event_bus:
		push_error("[BattleEventBusDeploymentHelpers] No battle_event_bus reference set")
		return
	
	battle_event_bus.unit_deployed.emit(unit_id, zone_id, tiles)
	battle_event_bus.deployment_units_updated.emit([])  # Trigger refresh
	
	print("[DeploymentHelpers] Unit deployed successfully: %s to zone %s (%d tiles)" % [unit_id, zone_id, tiles.size()])

func emit_deployment_failure(unit_id: String, zone_id: String, reason: String, position: Vector2i = Vector2i(-1, -1)):
	"""Emit deployment failure with details"""
	if not battle_event_bus:
		push_error("[BattleEventBusDeploymentHelpers] No battle_event_bus reference set")
		return
	
	battle_event_bus.deployment_validation_failed.emit(unit_id, zone_id, reason)
	
	if position != Vector2i(-1, -1):
		battle_event_bus.deployment_failed.emit(reason, unit_id, position)
		battle_event_bus.unit_invalid_placement.emit(unit_id, position, reason)
	
	print("[DeploymentHelpers] Deployment failed: %s to zone %s - %s" % [unit_id, zone_id, reason])

func emit_deployment_completion(assignments: Dictionary):
	"""Emit deployment completion sequence"""
	if not battle_event_bus:
		push_error("[BattleEventBusDeploymentHelpers] No battle_event_bus reference set")
		return
	
	battle_event_bus.deployment_confirmed.emit(assignments)
	battle_event_bus.deployment_completed.emit(assignments)
	
	# Lock equipment for deployed units
	for unit_id in assignments.values():
		if unit_id is String:
			battle_event_bus.equipment_locked.emit(unit_id, {})
	
	print("[DeploymentHelpers] Deployment completed: %d unit assignments" % assignments.size())

func emit_deployment_cancellation():
	"""Emit deployment cancellation sequence"""
	if not battle_event_bus:
		push_error("[BattleEventBusDeploymentHelpers] No battle_event_bus reference set")
		return
	
	battle_event_bus.deployment_cancelled.emit()
	print("[DeploymentHelpers] Deployment cancelled")

func emit_zone_interaction_sequence(zone_id: String, interaction_type: String):
	"""Emit zone interaction sequence (click, hover, etc.)"""
	if not battle_event_bus:
		push_error("[BattleEventBusDeploymentHelpers] No battle_event_bus reference set")
		return
	
	match interaction_type:
		"click":
			battle_event_bus.deployment_zone_clicked.emit(zone_id)
		"hover":
			battle_event_bus.deployment_zone_hovered.emit(zone_id)
		"unhover":
			battle_event_bus.deployment_zone_unhovered.emit(zone_id)
	
	print("[DeploymentHelpers] Zone interaction: %s %s" % [zone_id, interaction_type])

func emit_unit_removal_sequence(unit_id: String, zone_id: String):
	"""Emit unit removal from deployment sequence"""
	if not battle_event_bus:
		push_error("[BattleEventBusDeploymentHelpers] No battle_event_bus reference set")
		return
	
	battle_event_bus.unit_removed_from_deployment.emit(unit_id, zone_id)
	battle_event_bus.deployment_units_updated.emit([])  # Trigger refresh
	
	print("[DeploymentHelpers] Unit removed from deployment: %s from zone %s" % [unit_id, zone_id])

func emit_deployment_validation_sequence(unit_id: String, zone_id: String, is_valid: bool, reason: String = ""):
	"""Emit deployment validation sequence"""
	if not battle_event_bus:
		push_error("[BattleEventBusDeploymentHelpers] No battle_event_bus reference set")
		return
	
	if is_valid:
		print("[DeploymentHelpers] Deployment validation passed: %s -> %s" % [unit_id, zone_id])
	else:
		battle_event_bus.deployment_validation_failed.emit(unit_id, zone_id, reason)
		print("[DeploymentHelpers] Deployment validation failed: %s -> %s (%s)" % [unit_id, zone_id, reason])

func emit_equipment_lock_sequence(unit_assignments: Dictionary):
	"""Emit equipment locking for multiple units"""
	if not battle_event_bus:
		push_error("[BattleEventBusDeploymentHelpers] No battle_event_bus reference set")
		return
	
	for unit_id in unit_assignments.values():
		if unit_id is String:
			# Get current equipment snapshot (would need to be provided by calling code)
			var equipment_snapshot = _get_unit_equipment_snapshot(unit_id)
			battle_event_bus.equipment_locked.emit(unit_id, equipment_snapshot)
	
	print("[DeploymentHelpers] Equipment locked for %d deployed units" % unit_assignments.size())

# ============================================================================
# PRIVATE HELPER METHODS
# ============================================================================

func _get_unit_equipment_snapshot(unit_id: String) -> Dictionary:
	"""Get equipment snapshot for unit (basic implementation)"""
	# This would typically interface with your unit management system
	# Return empty dict as placeholder - calling code should provide this data
	return {
		"unit_id": unit_id,
		"timestamp": Time.get_ticks_msec(),
		"equipment": {}
	}
