# === EventBusBattleHelpers.gd ===
# Battle flow related EventBus helper functions
class_name EventBusBattleHelpers
extends RefCounted

var event_bus: Node

func _initialize():
	"""Initialize battle helpers"""
	print("⚔️ EventBus Battle Helpers initialized")

# ============================================================================
# BATTLE FLOW HELPERS
# ============================================================================
func emit_initialization_sequence(battle_data):
	"""Emit complete battle initialization sequence"""
	event_bus.battle_start_requested.emit()
	# Battle systems respond and then emit battle_started

func emit_enhanced_initialization(battle_data: Dictionary):
	"""Enhanced battle initialization with GlobalGameState coordination"""
	var map_id = battle_data.get("map_id", "")
	var deployment_data = battle_data.get("deployment", {})
	
	# Request battle start
	event_bus.battle_start_requested.emit()
	
	# If deployment is included, handle it
	if not deployment_data.is_empty():
		# Use deployment helper
		if event_bus.Deployment:
			event_bus.Deployment.emit_flow_start(
				deployment_data.get("available_units", []),
				deployment_data.get("deployment_tiles", []),
				battle_data
			)

func emit_state_transition(new_state: String, battle_id: String, additional_context: Dictionary = {}):
	"""Emit battle state change with context"""
	event_bus.battle_state_changed.emit(new_state, battle_id)
	
	match new_state:
		"started":
			print("⚔️ EventBus: Battle state -> STARTED (%s)" % battle_id)
		"ended":
			print("🏁 EventBus: Battle state -> ENDED (%s)" % battle_id)
		"paused":
			print("⏸️ EventBus: Battle state -> PAUSED (%s)" % battle_id)

func emit_completion_flow(map_id: String, victory: bool, battle_data: Dictionary):
	"""Emit complete battle completion sequence"""
	event_bus.battle_completed.emit(map_id, victory, battle_data)
	if victory:
		print("🏆 EventBus: Battle completed successfully - %s" % map_id)
	else:
		print("💀 EventBus: Battle failed - %s" % map_id)

func emit_enhanced_completion(map_id: String, victory: bool, battle_data: Dictionary):
	"""Enhanced battle completion with progression tracking"""
	# Primary completion event
	event_bus.battle_completed.emit(map_id, victory, battle_data)
	
	# Battle state transition
	emit_state_transition("ended", battle_data.get("battle_id", map_id))
	
	# Map progression update if victory
	if victory:
		var completed_maps = battle_data.get("completed_maps", [])
		var available_maps = battle_data.get("newly_available_maps", [])
		if not completed_maps.is_empty() or not available_maps.is_empty():
			event_bus.map_progression_updated.emit(completed_maps, available_maps)
	
	# Army composition update with casualties
	var casualties = battle_data.get("casualties", [])
	if casualties.size() > 0:
		var composition_data = {
			"change_type": "battle_casualties",
			"unit_id": "",
			"timestamp": Time.get_unix_time_from_system(),
			"additional_data": {
				"map_id": map_id,
				"victory": victory,
				"casualties": casualties
			}
		}
		event_bus.army_composition_changed.emit(composition_data, "battle_casualties")

func emit_ready(battle_state: Dictionary):
	"""Signal that battle is ready to begin"""
	event_bus.battle_start_requested.emit()
	# BattleManager will respond and emit battle_started

# ============================================================================
# BATTLE PHASE HELPERS
# ============================================================================
func emit_phase_change(old_phase: String, new_phase: String):
	"""Emit battle phase transition"""
	event_bus.battle_phase_changed.emit(old_phase, new_phase)
	print("🔄 EventBus: Battle phase %s → %s" % [old_phase, new_phase])

func emit_combat_phase_start():
	"""Signal combat phase has started"""
	event_bus.combat_phase_started.emit()
	print("⚔️ EventBus: Combat phase started")

# ============================================================================
# FAILURE HANDLING
# ============================================================================
func emit_initialization_failure(reason: String):
	"""Handle battle initialization failure"""
	event_bus.battle_initialization_failed.emit(reason)
	print("💥 EventBus: Battle initialization failed - %s" % reason)
