# === EventBusStateHelpers.gd ===
# GlobalGameState integration and state management helpers
class_name EventBusStateHelpers
extends RefCounted

var event_bus: Node

func _initialize():
	"""Initialize state helpers"""
	print("🌍 EventBus State Helpers initialized")

# ============================================================================
# RECRUITMENT FLOW HELPERS
# ============================================================================
func emit_recruitment_flow(unit_id: String, source: String = "manual", auto_confirm: bool = true):
	"""Complete recruitment flow with GlobalGameState integration"""
	event_bus.unit_recruitment_requested.emit(unit_id, source)
	
	if auto_confirm:
		# Let GlobalGameState handle the actual recruitment
		await event_bus.get_tree().process_frame
		event_bus.unit_recruitment_confirmed.emit(unit_id, source)

func emit_army_composition_update(change_type: String, unit_id: String = "", additional_data: Dictionary = {}):
	"""Emit army composition change for GlobalGameState tracking"""
	var composition_data = {
		"change_type": change_type,
		"unit_id": unit_id,
		"timestamp": Time.get_unix_time_from_system(),
		"additional_data": additional_data
	}
	event_bus.army_composition_changed.emit(composition_data, change_type)

func emit_deployment_status_change(unit_id: String, deployable: bool, reason: String = ""):
	"""Emit deployment status change"""
	event_bus.unit_deployment_changed.emit(unit_id, deployable)
	event_bus.unit_deployment_status_changed.emit(unit_id, deployable, reason)
	
	print("🎯 EventBus: Deployment status - %s: %s (%s)" % [unit_id, "deployable" if deployable else "non-deployable", reason])

# ============================================================================
# STORY PROGRESSION HELPERS
# ============================================================================
func emit_chapter_progression_flow(new_chapter: int, old_chapter: int = 0):
	"""Complete chapter progression with proper event flow"""
	if old_chapter > 0:
		event_bus.chapter_transition_started.emit(old_chapter, new_chapter)
	
	await event_bus.get_tree().process_frame
	event_bus.chapter_changed.emit(new_chapter)
	event_bus.chapter_transition_completed.emit(new_chapter)
	
	print("📖 EventBus: Chapter progression %d → %d" % [old_chapter, new_chapter])

func emit_story_progression_update(chapter: int, flags: Dictionary):
	"""Emit story progression update"""
	event_bus.story_progression_updated.emit(chapter, flags)
	print("📖 EventBus: Story progression updated - Chapter %d, %d flags" % [chapter, flags.size()])

func emit_map_progression_update(completed_maps: Array[String], available_maps: Array[String]):
	"""Emit map progression update"""
	event_bus.map_progression_updated.emit(completed_maps, available_maps)
	print("🗺️ EventBus: Map progression - %d completed, %d available" % [completed_maps.size(), available_maps.size()])

# ============================================================================
# SAVE/LOAD HELPERS
# ============================================================================
func emit_save_load_flow(operation: String, data: Dictionary = {}):
	"""Emit save/load operations"""
	match operation:
		"save_requested":
			event_bus.save_state_requested.emit(data.get("save_type", "manual"), data.get("metadata", {}))
		"load_requested":
			event_bus.load_state_requested.emit(data.get("save_slot", ""))
		"save_validated":
			event_bus.save_state_validated.emit(data.get("valid", false), data.get("issues", []))
		"state_loaded":
			event_bus.game_state_loaded.emit(data)
		"state_saved":
			event_bus.game_state_saved.emit(data)

func emit_system_synchronization(system_name: String, sync_data: Dictionary):
	"""Emit system synchronization request"""
	event_bus.systems_sync_requested.emit(sync_data)
	event_bus.system_state_changed.emit(system_name, sync_data)
	print("🔄 EventBus: System sync - %s" % system_name)

# ============================================================================
# GLOBALGAMESTATE QUERY HELPERS
# ============================================================================
func request_recruitment_status(unit_id: String) -> bool:
	"""Helper to check recruitment status via GlobalGameState"""
	if GlobalGameState and GlobalGameState.has_method("is_unit_recruited"):
		return GlobalGameState.is_unit_recruited(unit_id)
	return false

func request_unit_stats() -> Dictionary:
	"""Helper to get unit statistics from GlobalGameState"""
	if GlobalGameState and GlobalGameState.has_method("get_recruitment_stats"):
		return GlobalGameState.get_recruitment_stats()
	return {}

func request_game_status() -> Dictionary:
	"""Helper to get game status from GlobalGameState"""
	if GlobalGameState and GlobalGameState.has_method("get_game_status"):
		return GlobalGameState.get_game_status()
	return {}

func validate_unit_for_action(unit_id: String, action_type: String) -> Dictionary:
	"""Validate if unit can perform action based on GlobalGameState"""
	var result = {
		"valid": false,
		"reason": "",
		"unit_state": {}
	}
	
	if not GlobalGameState:
		result.reason = "GlobalGameState not available"
		return result
	
	# Check basic recruitment status
	if not GlobalGameState.is_unit_recruited(unit_id):
		result.reason = "Unit not recruited"
		return result
	
	# Check if dead
	if GlobalGameState.is_unit_dead(unit_id):
		result.reason = "Unit is dead"
		return result
	
	# Check deployability for deployment actions
	if action_type in ["deploy", "battle_action"] and not GlobalGameState.is_unit_deployable(unit_id):
		result.reason = "Unit not deployable"
		return result
	
	# Action is valid
	result.valid = true
	result.unit_state = {
		"recruited": true,
		"alive": true,
		"deployable": GlobalGameState.is_unit_deployable(unit_id)
	}
	
	return result

# ============================================================================
# SYSTEM COORDINATION HELPERS
# ============================================================================
func emit_system_ready_notification(system_name: String, capabilities: Array[String] = []):
	"""Notify other systems that a system is ready"""
	event_bus.system_state_changed.emit(system_name, {
		"status": "ready",
		"capabilities": capabilities,
		"timestamp": Time.get_unix_time_from_system()
	})

func emit_cross_system_validation(validation_type: String, data: Dictionary) -> bool:
	"""Emit validation request across systems"""
	var validation_data = {
		"type": validation_type,
		"data": data,
		"timestamp": Time.get_unix_time_from_system()
	}
	
	event_bus.systems_sync_requested.emit(validation_data)
	return true

func connect_globalgamestate_signals():
	"""Connect to GlobalGameState signals if available"""
	if GlobalGameState:
		# Connect to any local GlobalGameState signals that still exist
		if GlobalGameState.has_signal("battle_state_changed"):
			GlobalGameState.battle_state_changed.connect(_on_globalgamestate_battle_changed)
		
		print("🔗 EventBus: Connected to GlobalGameState signals")

func _on_globalgamestate_battle_changed(active: bool):
	"""Handle GlobalGameState battle state change"""
	var state = "started" if active else "ended"
	var battle_id = GlobalGameState.get_current_battle_id() if GlobalGameState else ""
	if event_bus.Battle:
		event_bus.Battle.emit_state_transition(state, battle_id)
