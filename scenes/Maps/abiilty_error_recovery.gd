# Enhanced error recovery for ability execution
extends Node
class_name AbilityErrorRecovery

signal recovery_attempted(unit_id: String, ability_id: String, error_type: String)
signal recovery_completed(unit_id: String, success: bool)

# Track system states for recovery
var system_snapshots: Dictionary = {}
var recovery_attempts: Dictionary = {}
var max_recovery_attempts: int = 3

# System references for cleanup
@export var highlight_manager: HighlightManager
@export var animation_coordinator: AbilityAnimationCoordinator
@export var battle_registry: BattleRegistry
@export var battle_event_bus: BattleEventBus

func create_system_snapshot(unit_id: String, ability_id: String) -> String:
	"""Create snapshot of system state before execution"""
	var snapshot_id = "%s_%s_%d" % [unit_id, ability_id, Time.get_ticks_msec()]
	
	system_snapshots[snapshot_id] = {
		"unit_id": unit_id,
		"ability_id": ability_id,
		"timestamp": Time.get_ticks_msec(),
		"unit_state": _capture_unit_state(unit_id),
		"ui_state": _capture_ui_state(),
		"animation_state": _capture_animation_state()
	}
	
	return snapshot_id

func _capture_unit_state(unit_id: String) -> Dictionary:
	"""Capture current unit state"""
	var state = {}
	
	if battle_registry:
		var battle_stats = battle_registry.get_battle_stats_node(unit_id)
		if battle_stats:
			state["hp"] = battle_stats.stats.current_hp
			state["position"] = battle_stats.get_position() if battle_stats.has_method("get_position") else Vector2i.ZERO
		
		var abilities_comp = battle_registry.get_unit_component(unit_id, "abilities")
		if abilities_comp:
			state["ability_uses"] = abilities_comp.get_ability_uses() if abilities_comp.has_method("get_ability_uses") else {}
	
	return state

func _capture_ui_state() -> Dictionary:
	"""Capture UI state for restoration"""
	var state = {}
	
	if highlight_manager:
		state["has_highlights"] = highlight_manager.has_active_highlights() if highlight_manager.has_method("has_active_highlights") else false
	
	return state

func _capture_animation_state() -> Dictionary:
	"""Capture animation coordinator state"""
	var state = {}
	
	if animation_coordinator:
		state["is_playing"] = animation_coordinator.is_animation_playing() if animation_coordinator.has_method("is_animation_playing") else false
	
	return state

func attempt_recovery(snapshot_id: String, error_type: String) -> bool:
	"""Attempt to recover from execution error"""
	if snapshot_id not in system_snapshots:
		print("ErrorRecovery: No snapshot found for %s" % snapshot_id)
		return false
	
	var snapshot = system_snapshots[snapshot_id]
	var unit_id = snapshot.unit_id
	var ability_id = snapshot.ability_id
	
	# Track recovery attempts
	var attempt_key = "%s_%s" % [unit_id, ability_id]
	recovery_attempts[attempt_key] = recovery_attempts.get(attempt_key, 0) + 1
	
	if recovery_attempts[attempt_key] > max_recovery_attempts:
		print("ErrorRecovery: Max recovery attempts exceeded for %s" % attempt_key)
		return false
	
	recovery_attempted.emit(unit_id, ability_id, error_type)
	
	# Perform recovery steps
	var recovery_success = true
	
	match error_type:
		"animation_failed":
			recovery_success = _recover_from_animation_failure(snapshot)
		"cost_deduction_failed":
			recovery_success = _recover_from_cost_failure(snapshot)
		"effect_application_failed":
			recovery_success = _recover_from_effect_failure(snapshot)
		"ui_cleanup_failed":
			recovery_success = _recover_from_ui_failure(snapshot)
		_:
			recovery_success = _generic_recovery(snapshot)
	
	# Clean up snapshot after recovery
	if recovery_success:
		system_snapshots.erase(snapshot_id)
		recovery_attempts.erase(attempt_key)
	
	recovery_completed.emit(unit_id, recovery_success)
	return recovery_success

func _recover_from_animation_failure(snapshot: Dictionary) -> bool:
	"""Recover from animation system failure"""
	print("ErrorRecovery: Attempting animation recovery...")
	
	# Stop any stuck animations
	if animation_coordinator:
		if animation_coordinator.has_method("force_stop_all_animations"):
			animation_coordinator.force_stop_all_animations()
		elif animation_coordinator.has_method("reset"):
			animation_coordinator.reset()
	
	# Reset visual states
	_reset_visual_systems()
	
	# Allow turn to continue without animation
	if battle_event_bus:
		battle_event_bus.unit_turn_completed_by_action.emit(snapshot.unit_id, "ability_recovered")
	
	return true

func _recover_from_cost_failure(snapshot: Dictionary) -> bool:
	"""Recover from cost deduction failure"""
	print("ErrorRecovery: Attempting cost recovery...")
	
	# Restore unit state to snapshot
	var unit_state = snapshot.unit_state
	if battle_registry:
		var battle_stats = battle_registry.get_battle_stats_node(snapshot.unit_id)
		if battle_stats and "hp" in unit_state:
			# Restore HP if it was modified
			var current_hp = battle_stats.stats.current_hp
			var snapshot_hp = unit_state.hp
			if current_hp != snapshot_hp:
				battle_stats.set_hp(snapshot_hp)
	
	return true

func _recover_from_effect_failure(snapshot: Dictionary) -> bool:
	"""Recover from effect application failure"""
	print("ErrorRecovery: Attempting effect recovery...")
	
	# Could implement effect rollback here if needed
	# For now, just ensure clean state
	_reset_visual_systems()
	
	return true

func _recover_from_ui_failure(snapshot: Dictionary) -> bool:
	"""Recover from UI cleanup failure"""
	print("ErrorRecovery: Attempting UI recovery...")
	
	_reset_visual_systems()
	return true

func _generic_recovery(snapshot: Dictionary) -> bool:
	"""Generic recovery for unknown errors"""
	print("ErrorRecovery: Attempting generic recovery...")
	
	# Full system reset
	_reset_visual_systems()
	
	# Ensure turn progression
	if battle_event_bus:
		battle_event_bus.unit_turn_completed_by_action.emit(snapshot.unit_id, "ability_recovered")
	
	return true

func _reset_visual_systems():
	"""Reset all visual systems to clean state"""
	# Clear highlights
	if highlight_manager:
		if highlight_manager.has_method("clear_all"):
			highlight_manager.clear_all()
		elif highlight_manager.has_method("clear_all_targeting"):
			highlight_manager.clear_all_targeting()
	
	# Reset animations
	if animation_coordinator:
		if animation_coordinator.has_method("reset"):
			animation_coordinator.reset()

func cleanup_old_snapshots(max_age_ms: int = 60000):
	"""Clean up old snapshots to prevent memory leaks"""
	var current_time = Time.get_ticks_msec()
	var to_remove = []
	
	for snapshot_id in system_snapshots:
		var snapshot = system_snapshots[snapshot_id]
		if current_time - snapshot.timestamp > max_age_ms:
			to_remove.append(snapshot_id)
	
	for snapshot_id in to_remove:
		system_snapshots.erase(snapshot_id)
		print("ErrorRecovery: Cleaned up old snapshot %s" % snapshot_id)

func _ready():
	# Clean up old snapshots periodically
	var timer = Timer.new()
	timer.wait_time = 30.0  # Every 30 seconds
	timer.timeout.connect(func(): cleanup_old_snapshots())
	timer.autostart = true
	add_child(timer)
