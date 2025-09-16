# ============================================================================= 
# PlayerTurnCoordinator.gd - Updated with Movement/Action Separation
# =============================================================================
extends Node
class_name PlayerTurnCoordinator

# =============================================================================
# DEPENDENCIES
# =============================================================================
@export var battle_registry: BattleRegistry
@export var battle_event_bus: Node
@export var battle_map: BattleMap 
# =============================================================================
# STATE MANAGEMENT ADDITIONS (ENHANCED)
# =============================================================================
enum UnitState {
	idle,
	ANIMATING, 
	EXHAUSTED
	# REMOVED: PROCESSING_ACTION, WAITING_FOR_INPUT
}

var unit_states: Dictionary = {}  # unit_id -> UnitState
var animating_units: Array[String] = []
var input_locked: bool = false
var pending_actions: Array[Dictionary] = []

# Processing state
var is_processing_effects: bool = false
var is_processing_animations: bool = false

# =============================================================================
# EXISTING STATE
# =============================================================================
var units_acted: Dictionary = {}
var actionable_units: Array[String] = []
var current_phase: String = ""
var battle_phase_ready: bool = false
# Action limits per phase (configurable)
var max_actions_per_phase: Dictionary = {
	"movement": 1,
	"action": 1,
	"free": -1  # -1 means unlimited
}

# =============================================================================
# ACTIVE UNIT STATE
# =============================================================================
var active_unit_id: String = ""

# =============================================================================
# SIGNALS
# =============================================================================
signal unit_action_tracked(unit_id: String, action_id: String, phase: String)
signal unit_exhausted(unit_id: String)
signal all_units_acted()

# New signals for state management
signal unit_state_changed(unit_id: String, old_state: UnitState, new_state: UnitState)
signal input_lock_changed(locked: bool)
signal pending_action_queued(action_data: Dictionary)

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready() -> void:
	print("PlayerTurnCoordinator: Starting up with enhanced state management...")
	_connect_battle_phase_signals()
	_connect_to_battle_event_bus()
	_connect_effects_events()

func _connect_to_battle_event_bus() -> void:
	if not battle_event_bus:
		push_warning("PlayerTurnCoordinator: No BattleEventBus assigned!")
		return

	if battle_event_bus.has_signal("unit_acted"):
		battle_event_bus.unit_acted.connect(_on_unit_acted)
		print("Connected to unit_acted signal")
	else:
		push_warning("PlayerTurnCoordinator: BattleEventBus missing unit_acted signal")

	if battle_event_bus.has_signal("unit_moved"):
		battle_event_bus.unit_moved.connect(_on_unit_moved)
		print("Connected to unit_moved signal")

	if battle_event_bus.has_signal("phase_ended"):
		battle_event_bus.phase_ended.connect(_on_phase_ended)
		print("Connected to phase_ended signal")
	else:
		push_warning("PlayerTurnCoordinator: BattleEventBus missing phase_ended signal")

	# ADD: Connection to executor's turn completion signal
	if battle_event_bus.has_signal("unit_turn_completed_by_action"):
		battle_event_bus.unit_turn_completed_by_action.connect(_on_unit_turn_completed_by_action)
		print("Connected to unit_turn_completed_by_action signal")
	else:
		push_warning("PlayerTurnCoordinator: BattleEventBus missing unit_turn_completed_by_action signal")


func _connect_effects_events():
	if not battle_event_bus:
		return
	# Connect to effects processing events
	if battle_event_bus.has_signal("effects_phase_started"):
		battle_event_bus.effects_phase_started.connect(_on_effects_processing_started)
	if battle_event_bus.has_signal("effects_phase_completed"):
		battle_event_bus.effects_phase_completed.connect(_on_effects_processing_completed)
func _connect_battle_phase_signals() -> void:
	if battle_event_bus and battle_event_bus.has_signal("combat_phase_started"):
		battle_event_bus.combat_phase_started.connect(_on_combat_phase_started)
	if battle_event_bus and battle_event_bus.has_signal("deployment_phase_activated"):
		battle_event_bus.deployment_phase_activated.connect(_on_deployment_phase_activated)

func _on_combat_phase_started() -> void:
	"""Combat phase started - now we can begin player turns"""
	battle_phase_ready = true
	print("PlayerTurnCoordinator: Combat phase started - ready for player actions")
	
	# Start the first player turn
	start_player_actions_phase()

func _on_deployment_phase_activated() -> void:
	"""Deployment phase started - not ready for unit actions yet"""
	battle_phase_ready = false
	print("PlayerTurnCoordinator: Deployment phase active - waiting for combat phase")

func can_process_input() -> bool:
	"""Enhanced check - must wait for combat phase"""
	return not input_locked and battle_phase_ready

# =============================================================================
# EVENT HANDLERS
# =============================================================================
func _on_unit_acted(unit_id: String, action_id: String, phase: String) -> void:
	print("Unit acted: %s performed %s in %s phase" % [unit_id, action_id, phase])
	if not battle_registry or not battle_registry.is_player_unit(unit_id):
		return
	_track_unit_action(unit_id, action_id, phase)

func _on_phase_ended(phase: String, faction: String) -> void:
	print("Phase ended: %s for faction: %s" % [phase, faction])
	if faction.to_lower() == "player":
		_reset_phase_actions(phase)
		clear_active_unit()

func _on_unit_moved(unit_id: String, from_footprint: Array[Vector2i], to_footprint: Array[Vector2i], _direction: String):
	# Only cares that movement happened, ignore spatial details
	"""Handle unit movement completion - track as movement only"""
	print("PlayerTurnCoordinator: Unit %s moved from %s to %s" % [unit_id, from_footprint, to_footprint])

	if not battle_registry or not battle_registry.is_player_unit(unit_id):
		return

	# Track movement in "movement" phase - does NOT end turn
	_track_unit_action(unit_id, "movement", "movement")
	# Note: Don't clear active unit here - unit can still act after moving

# =============================================================================
# UNIT STATE MANAGEMENT (ENHANCED)
# =============================================================================
func set_unit_state(unit_id: String, new_state: UnitState):
	"""Simplified unit state management"""
	var old_state = unit_states.get(unit_id, UnitState.idle)
	if old_state == new_state:
		return

	unit_states[unit_id] = new_state

	# Update animating units tracking
	if new_state == UnitState.ANIMATING and unit_id not in animating_units:
		animating_units.append(unit_id)
	elif new_state != UnitState.ANIMATING and unit_id in animating_units:
		animating_units.erase(unit_id)

	# Update processing state
	_update_processing_state()

	unit_state_changed.emit(unit_id, old_state, new_state)

	print("PlayerTurnCoordinator: %s state: %s → %s" % [
		unit_id, 
		UnitState.keys()[old_state], 
		UnitState.keys()[new_state]
	])

func get_unit_state(unit_id: String) -> UnitState:
	return unit_states.get(unit_id, UnitState.idle)

func _update_processing_state():
	"""Update global processing flags"""
	var new_animation_state = animating_units.size() > 0
	if new_animation_state != is_processing_animations:
		is_processing_animations = new_animation_state
		_update_input_lock()
func _on_unit_turn_completed_by_action(unit_id: String, action_type: String):
	if not battle_registry or not battle_registry.is_player_unit(unit_id):
		return
	
	print("PlayerTurnCoordinator: Unit %s completed turn via %s" % [unit_id, action_type])
	_mark_unit_turn_complete(unit_id)
	set_unit_state(unit_id, UnitState.EXHAUSTED)
	
	unit_exhausted.emit(unit_id)
	_check_all_units_acted()
# =============================================================================
# INPUT CONTROL INTEGRATION (ENHANCED)
# =============================================================================
func _update_input_lock():
	"""Update input lock based on animations/effects only"""
	var should_lock = is_processing_effects or is_processing_animations
	# REMOVED: _has_critical_processing() check

	if should_lock != input_locked:
		input_locked = should_lock
		input_lock_changed.emit(input_locked)
		print("PlayerTurnCoordinator: Input %s" % ("LOCKED" if input_locked else "UNLOCKED"))


# =============================================================================
# ENHANCED ACTION TRACKING WITH STATE
# =============================================================================
func _track_unit_action(unit_id: String, action_id: String, phase: String) -> void:
	"""Track unit action but DON'T auto-advance turn"""
	
	if not units_acted.has(unit_id):
		units_acted[unit_id] = []

	var action_data := {
		"action_id": action_id,
		"phase": phase,
		"timestamp": Time.get_unix_time_from_system()
	}
	(units_acted[unit_id] as Array).append(action_data)

	print("Tracked action: %s -> %s in %s" % [unit_id, action_id, phase])
	unit_action_tracked.emit(unit_id, action_id, phase)

	# FIXED: Allow units to be exhausted without ending turn
	var turn_ending_actions = ["item", "wait", "ability"]
	var should_exhaust_unit = action_id in turn_ending_actions

	if should_exhaust_unit:
		print("Unit %s completed their actions with %s" % [unit_id, action_id])
		_mark_unit_turn_complete(unit_id)
		set_unit_state(unit_id, UnitState.EXHAUSTED)
		unit_exhausted.emit(unit_id)
		# FIXED: Don't auto-clear active unit - let menu system handle it
	else:
		# Non-turn-ending actions (like movement) return unit to idle
		set_unit_state(unit_id, UnitState.idle)

	# CRITICAL FIX: Only check for turn end if ALL units are exhausted
	# Don't end turn just because one unit acted
	_check_if_all_units_exhausted()
# =============================================================================
# NEW TURN END LOGIC - Only end when ALL units exhausted or manual advance
# =============================================================================
func _check_if_all_units_exhausted() -> void:
	"""Check if ALL actionable units are exhausted - only then consider ending turn"""
	var total_actionable = actionable_units.size()
	var exhausted_count = get_exhausted_unit_count()
	
	print("PlayerTurnCoordinator: Turn progress - %d/%d units exhausted" % [exhausted_count, total_actionable])
	
	# FIXED: Only end turn if ALL units are exhausted
	if exhausted_count >= total_actionable and total_actionable > 0:
		print("PlayerTurnCoordinator: ALL units exhausted - ending turn automatically")
		all_units_acted.emit()
	else:
		var still_active = get_active_unit_count()
		print("PlayerTurnCoordinator: %d units can still act this turn" % still_active)

func force_end_turn() -> void:
	"""Manually end the turn - called by UI button or external system"""
	print("PlayerTurnCoordinator: Turn manually ended")
	
	# Exhaust any remaining non-exhausted units
	for unit_id in actionable_units:
		if get_unit_state(unit_id) != UnitState.EXHAUSTED:
			print("Force exhausting remaining unit: %s" % unit_id)
			_mark_unit_turn_complete(unit_id)
			set_unit_state(unit_id, UnitState.EXHAUSTED)
			unit_exhausted.emit(unit_id)
	
	all_units_acted.emit()

# =============================================================================
# ENHANCED QUERY METHODS
# =============================================================================
func is_unit_actionable(unit_id: String) -> bool:
	"""Enhanced actionability check - allows multiple units per turn"""
	# Basic checks
	if not actionable_units.has(unit_id):
		return false
	if not battle_registry or not battle_registry.is_player_unit(unit_id):
		return false
	if not battle_registry.is_unit_alive(unit_id):
		return false

	# State-based checks
	var unit_state = get_unit_state(unit_id)
	if unit_state in [UnitState.ANIMATING, UnitState.EXHAUSTED]:
		return false

	# FIXED: Active unit coordination - allow clicking other units even when one is active
	# This prevents simultaneous actions but allows switching between units
	if not active_unit_id.is_empty() and active_unit_id != unit_id:
		# Only block if the active unit is actually doing something critical
		var active_state = get_unit_state(active_unit_id)
		if active_state == UnitState.ANIMATING:
			return false  # Block during animations
		# Otherwise allow switching units (menus can close, targeting can cancel)

	return true

func can_unit_move(unit_id: String) -> bool:
	"""Simplified movement check"""
	if not is_unit_actionable(unit_id):
		return false
	return get_unit_actions_in_phase(unit_id, "movement") < max_actions_per_phase.get("movement", 1)

func can_unit_act(unit_id: String) -> bool:
	"""Simplified action check"""
	if not is_unit_actionable(unit_id):
		return false
	return not _is_unit_turn_complete(unit_id)
func can_any_unit_still_act() -> bool:
	"""Check if ANY unit can still take actions this turn"""
	for unit_id in actionable_units:
		if is_unit_actionable(unit_id) and get_unit_state(unit_id) != UnitState.EXHAUSTED:
			return true
	return false
func get_units_available_for_action() -> Array[String]:
	"""Get list of units that can still act (not exhausted)"""
	var available: Array[String] = []
	for unit_id in actionable_units:
		if is_unit_actionable(unit_id) and get_unit_state(unit_id) != UnitState.EXHAUSTED:
			available.append(unit_id)
	return available
func get_turn_status_for_ui() -> Dictionary:
	"""Get turn status information for UI display"""
	var progress = get_turn_progress_summary()
	var can_advance = can_any_unit_still_act()
	
	return {
		"turn_progress": progress,
		"can_manually_end_turn": can_advance,
		"turn_will_auto_end": not can_advance,
		"active_unit": active_unit_id,
		"phase": current_phase,
		"input_locked": input_locked
	}
func get_turn_progress_summary() -> Dictionary:
	"""Get detailed turn progress for UI display"""
	var total = actionable_units.size()
	var exhausted = get_exhausted_unit_count()
	var available = get_units_available_for_action()
	
	return {
		"total_units": total,
		"exhausted_count": exhausted,
		"available_count": available.size(),
		"available_units": available,
		"exhausted_units": get_exhausted_unit_list(),
		"can_end_turn_manually": available.size() > 0,
		"will_auto_end": available.size() == 0
	}

# =============================================================================
# ENHANCED ACTIVE UNIT COORDINATION METHODS
# =============================================================================
func can_start_unit_action(unit_id: String) -> bool:
	"""Check if a unit can start taking an action (for menu systems)"""
	return is_unit_actionable(unit_id) and active_unit_id.is_empty()

func reserve_unit_for_action(unit_id: String) -> bool:
	"""Enhanced reservation - allows switching between available units"""
	print("DEBUG: reserve_unit_for_action called for: %s" % unit_id)
	print("DEBUG: current active_unit_id: %s" % active_unit_id)
	print("DEBUG: unit state for %s: %s" % [unit_id, get_unit_state(unit_id)])
	
	# Check if unit can actually act
	if get_unit_state(unit_id) == UnitState.EXHAUSTED:
		print("DEBUG: Cannot reserve %s - unit is exhausted" % unit_id)
		return false
	
	if not is_unit_actionable(unit_id):
		print("DEBUG: Cannot reserve %s - unit not actionable" % unit_id)
		return false
	
	# Allow reserving the same unit
	if active_unit_id == unit_id:
		print("DEBUG: Unit %s is already active - allowing reservation" % unit_id)
		return true
	
	# Allow switching between units if current unit isn't doing something critical
	if active_unit_id != "":
		var active_state = get_unit_state(active_unit_id)
		if active_state == UnitState.ANIMATING:
			print("DEBUG: Cannot switch units - %s is animating" % active_unit_id)
			return false
		# Otherwise allow the switch (current menus/targeting will be canceled)
		print("DEBUG: Switching from %s to %s" % [active_unit_id, unit_id])
	
	# Set as active
	active_unit_id = unit_id
	print("DEBUG: Reserved unit %s for action" % unit_id)
	return true

func release_active_unit() -> void:
	"""Release the active unit (called by menu/targeting when done)"""
	print("PlayerTurnCoordinator: Releasing active unit %s" % active_unit_id)
	set_active_unit("")


# =============================================================================
# EFFECTS PROCESSING HANDLERS (ENHANCED)
# =============================================================================
func _on_effects_processing_started():
	"""Handle effects processing start"""
	is_processing_effects = true
	_update_input_lock()
	print("PlayerTurnCoordinator: Effects processing started - input locked")

func _on_effects_processing_completed():
	"""Handle effects processing completion"""
	is_processing_effects = false
	_update_input_lock()
	print("PlayerTurnCoordinator: Effects processing completed - checking input lock")

# =============================================================================
# ACTIVE UNIT MANAGEMENT (ENHANCED)
# =============================================================================
func set_active_unit(unit_id: String) -> void:
	"""Set active unit for coordination between systems"""
	if not unit_id.is_empty() and not actionable_units.has(unit_id):
		push_warning("PlayerTurnCoordinator: Setting non-actionable unit as active: %s" % unit_id)

	var old_active: String = active_unit_id
	active_unit_id = unit_id

	# SIMPLIFIED: Don't manage WAITING_FOR_INPUT states
	# Let other systems handle their own state needs

	if old_active != active_unit_id:
		if active_unit_id.is_empty():
			print("PlayerTurnCoordinator: No unit is currently acting")
		else:
			print("PlayerTurnCoordinator: Unit %s is now taking action" % active_unit_id)

func clear_active_unit() -> void:
	"""Clear the currently active unit"""
	set_active_unit("")

func get_active_unit() -> String:
	"""Get the currently active unit ID"""
	return active_unit_id

func is_unit_active(unit_id: String) -> bool:
	"""Check if this unit is currently taking an action"""
	return active_unit_id == unit_id

# =============================================================================
# PHASE MANAGEMENT (ENHANCED)
# =============================================================================
func start_player_actions_phase() -> void:
	"""Enhanced to check battle phase readiness"""
	if not battle_phase_ready:
		print("PlayerTurnCoordinator: Waiting for combat phase to start player actions")
		return
	
	if not battle_registry:
		push_warning("PlayerTurnCoordinator: No BattleRegistry available for unit management")
		actionable_units.clear()
		return
	
	print("PlayerTurnCoordinator: Starting player actions phase")
	current_phase = "action"
	
	# Get alive players once
	var alive_players: Array[String] = battle_registry.get_alive_player_units()
	print("DEBUG: alive_players actual value: %s (type: %s)" % [alive_players, typeof(alive_players)])
	
	if alive_players.is_empty():
		print("PlayerTurnCoordinator: No units available - waiting...")
		return
	
	# Reset unit states for new phase
	for unit_id in unit_states.keys():
		if unit_states[unit_id] == UnitState.EXHAUSTED:
			unit_states[unit_id] = UnitState.idle
	
	# Set actionable units and initialize states
	set_actionable_units(alive_players)
	for unit_id in alive_players:
		if not unit_states.has(unit_id):
			unit_states[unit_id] = UnitState.idle
	
	# Check if any units can actually act
	var acting_units: Array[String] = get_acting_units()
	if acting_units.is_empty():
		print("PlayerTurnCoordinator: No units can act - auto-completing phase")
		all_units_acted.emit()
	else:
		print("PlayerTurnCoordinator: %d units ready to act: %s" % [acting_units.size(), acting_units])
# =============================================================================
# ACTION TRACKING CORE (original helpers kept)
# =============================================================================
func _mark_unit_turn_complete(unit_id: String) -> void:
	"""Mark unit as having completed their entire turn"""
	if not units_acted.has(unit_id):
		units_acted[unit_id] = []

	var turn_complete_marker = {
		"action_id": "turn_complete",
		"phase": "complete",
		"timestamp": Time.get_unix_time_from_system()
	}
	(units_acted[unit_id] as Array).append(turn_complete_marker)

func _is_unit_turn_complete(unit_id: String) -> bool:
	"""Check if unit has completed their entire turn"""
	if not units_acted.has(unit_id):
		return false

	var actions = units_acted[unit_id]
	for action in actions:
		if action.has("action_id") and action["action_id"] == "turn_complete":
			return true

	return false

func _reset_phase_actions(phase: String) -> void:
	print("Resetting actions for phase: %s" % phase)
	for unit_id in units_acted.keys():
		var actions: Array = units_acted[unit_id]
		var remaining: Array = actions.filter(func(a): return a.has("phase") and a["phase"] != phase)
		units_acted[unit_id] = remaining
	print("Phase %s actions cleared" % phase)
func can_unit_receive_input_token(unit_id: String) -> bool:
	"""Check if unit can receive an input token right now"""
	return (is_unit_actionable(unit_id) and 
			not input_locked and 
			not is_processing_animations and 
			not is_processing_effects)

func notify_input_token_granted(unit_id: String, system_name: String) -> void:
	"""Called when InputHandler grants a token to a system for this unit"""
	if active_unit_id.is_empty():
		set_active_unit(unit_id)
		print("PlayerTurnCoordinator: Auto-set active unit %s for %s system" % [unit_id, system_name])

func notify_input_token_released(unit_id: String) -> void:
	"""Called when InputHandler releases a token"""
	if active_unit_id == unit_id:
		# Don't auto-clear - let the action system decide when to clear
		print("PlayerTurnCoordinator: Input token released for active unit %s" % unit_id)
# =============================================================================
# RESET AND CLEANUP (ENHANCED)
# =============================================================================
func reset_turn_actions() -> void:
	"""Simplified turn reset"""
	units_acted.clear()
	current_phase = ""
	active_unit_id = ""

	# Reset all unit states
	for unit_id in unit_states.keys():
		unit_states[unit_id] = UnitState.idle

	animating_units.clear()
	# REMOVED: pending_actions.clear()
	is_processing_effects = false
	is_processing_animations = false

	_update_input_lock()

	print("All turn actions and states reset")

# =============================================================================
# UNIT MANAGEMENT
# =============================================================================
func set_actionable_units(unit_ids: Array[String]) -> void:
	actionable_units = unit_ids.duplicate()
	print("Actionable units set: %s" % [actionable_units])

func add_actionable_unit(unit_id: String) -> void:
	if not actionable_units.has(unit_id):
		actionable_units.append(unit_id)
		print("Added actionable unit: %s" % unit_id)

func remove_actionable_unit(unit_id: String) -> void:
	actionable_units.erase(unit_id)
	print("Removed actionable unit: %s" % unit_id)
	if is_unit_active(unit_id):
		clear_active_unit()

func set_current_phase(phase: String) -> void:
	current_phase = phase
	print("Current phase set to: %s" % phase)

func refresh_actionable_units() -> void:
	if not battle_registry:
		push_warning("PlayerTurnCoordinator: Cannot refresh - no BattleRegistry")
		return
	var old_count: int = actionable_units.size()
	var alive_players: Array[String] = battle_registry.get_alive_player_units()
	set_actionable_units(alive_players)
	print("PlayerTurnCoordinator: Refreshed actionable units (%d -> %d)" % [old_count, actionable_units.size()])

	# If the active unit is no longer actionable, clear it
	if not active_unit_id.is_empty() and not actionable_units.has(active_unit_id):
		clear_active_unit()

# =============================================================================
# QUERY METHODS (existing helpers kept)
# =============================================================================
func has_unit_acted_this_turn(unit_id: String) -> bool:
	return units_acted.has(unit_id) and (units_acted[unit_id] as Array).size() > 0

func get_unit_actions_in_phase(unit_id: String, phase: String) -> int:
	if not units_acted.has(unit_id):
		return 0
	var count: int = 0
	for action in (units_acted[unit_id] as Array):
		if action.has("phase") and action["phase"] == phase:
			count += 1
	return count

func get_unit_action_history(unit_id: String) -> Array:
	return units_acted.get(unit_id, []).duplicate()

func get_acting_units() -> Array[String]:
	var acting: Array[String] = []
	for unit_id in actionable_units:
		if is_unit_actionable(unit_id):
			acting.append(unit_id)
	return acting

func mark_unit_acted(unit_id: String, action_id: String = "manual") -> void:
	_track_unit_action(unit_id, action_id, current_phase)
# =============================================================================
# PlayerTurnCoordinator.gd - ADD THESE METHODS FOR BETTER EXHAUSTION HANDLING
# =============================================================================

# ADD these query methods to your existing PlayerTurnCoordinator class:

func is_unit_exhausted(unit_id: String) -> bool:
	"""Public method to check if unit is exhausted - for external systems"""
	var unit_state = get_unit_state(unit_id)
	if unit_state == UnitState.EXHAUSTED:
		return true
	
	# Also check if unit simply can't do anything
	return not can_unit_move(unit_id) and not can_unit_act(unit_id)

func get_exhausted_unit_count() -> int:
	"""Get count of exhausted units"""
	var count = 0
	for unit_id in actionable_units:
		if is_unit_exhausted(unit_id):
			count += 1
	return count

func get_exhausted_unit_list() -> Array[String]:
	"""Get list of all exhausted units"""
	var exhausted: Array[String] = []
	for unit_id in actionable_units:
		if is_unit_exhausted(unit_id):
			exhausted.append(unit_id)
	return exhausted

func get_active_unit_count() -> int:
	"""Get count of units that can still take actions"""
	var count = 0
	for unit_id in actionable_units:
		if not is_unit_exhausted(unit_id):
			count += 1
	return count

func force_exhaust_unit(unit_id: String) -> void:
	"""Force a unit to exhausted state - for special cases"""
	print("PlayerTurnCoordinator: Force exhausting unit %s" % unit_id)
	_mark_unit_turn_complete(unit_id)
	set_unit_state(unit_id, UnitState.EXHAUSTED)
	
	if is_unit_active(unit_id):
		clear_active_unit()
	
	unit_exhausted.emit(unit_id)
	_check_all_units_acted()

func get_turn_summary() -> Dictionary:
	"""Get comprehensive turn summary including exhaustion data"""
	var total_actionable = actionable_units.size()
	var exhausted_count = get_exhausted_unit_count()
	var active_count = get_active_unit_count()
	
	return {
		"total_actionable": total_actionable,
		"exhausted_count": exhausted_count,
		"active_count": active_count,
		"exhausted_units": get_exhausted_unit_list(),
		"active_units": get_acting_units(),
		"turn_complete_percentage": (float(exhausted_count) / float(total_actionable)) * 100.0 if total_actionable > 0 else 0.0
	}

func debug_exhaustion_state() -> void:
	"""Debug exhaustion state for all units"""
	print("=== EXHAUSTION DEBUG ===")
	var summary = get_turn_summary()
	print("Total actionable: %d" % summary.total_actionable)
	print("Exhausted: %d" % summary.exhausted_count)
	print("Still active: %d" % summary.active_count)
	print("Turn completion: %.1f%%" % summary.turn_complete_percentage)
	
	print("\nUnit States:")
	for unit_id in actionable_units:
		var state = get_unit_state(unit_id)
		var state_name = UnitState.keys()[state]
		var can_move = can_unit_move(unit_id)
		var can_act = can_unit_act(unit_id)
		var exhausted = is_unit_exhausted(unit_id)
		
		print("  %s: %s (move:%s act:%s exhausted:%s)" % [
			unit_id, state_name, can_move, can_act, exhausted
		])
	
	print("======================")
func debug_turn_state() -> void:
	"""Debug the current turn state"""
	print("=== MULTI-UNIT TURN DEBUG ===")
	var progress = get_turn_progress_summary()
	
	print("Turn Progress:")
	print("  Total units: %d" % progress.total_units)
	print("  Exhausted: %d" % progress.exhausted_count)
	print("  Available: %d" % progress.available_count)
	print("  Can end manually: %s" % progress.can_end_turn_manually)
	print("  Will auto-end: %s" % progress.will_auto_end)
	
	print("\nUnit States:")
	for unit_id in actionable_units:
		var state = get_unit_state(unit_id)
		var state_name = UnitState.keys()[state]
		var is_active = (unit_id == active_unit_id)
		var can_act = is_unit_actionable(unit_id)
		
		print("  %s: %s %s %s" % [
			unit_id,
			state_name,
			"[ACTIVE]" if is_active else "",
			"[CAN_ACT]" if can_act else "[BLOCKED]"
		])
	
	print("============================")
# ENHANCE your existing _check_all_units_acted method with exhaustion tracking:
func _check_all_units_acted() -> void:
	"""Legacy method - redirect to new logic"""
	_check_if_all_units_exhausted()
# =============================================================================
# BULK QUERIES
# =============================================================================
func get_units_that_acted() -> Array[String]:
	var out: Array[String] = []
	for k in units_acted.keys():
		out.append(String(k))
	return out

func get_units_waiting_to_act() -> Array[String]:
	var waiting: Array[String] = []
	for unit_id in actionable_units:
		if is_unit_actionable(unit_id) and not has_unit_acted_this_turn(unit_id):
			waiting.append(unit_id)
	return waiting

func get_exhausted_units() -> Array[String]:
	var exhausted: Array[String] = []
	if not battle_registry:
		return exhausted
	for unit_id in actionable_units:
		if not is_unit_actionable(unit_id) and battle_registry.is_unit_alive(unit_id):
			exhausted.append(unit_id)
	return exhausted

# =============================================================================
# PLAYER UNIT TRACKING
# =============================================================================
func get_total_player_units() -> int:
	if not battle_registry:
		return 0
	return battle_registry.get_player_units().size()

func get_player_unit_action_progress() -> Dictionary:
	var total_units: int = get_total_player_units()
	var acted_units: int = 0
	var can_still_act: int = get_acting_units().size()

	if battle_registry:
		for unit_id in battle_registry.get_player_units():
			if has_unit_acted_this_turn(unit_id):
				acted_units += 1

	return {
		"total_player_units": total_units,
		"units_acted": acted_units,
		"actionable_units": actionable_units.size(),
		"can_still_act": can_still_act,
		"completion_percentage": (float(acted_units) / float(total_units)) * 100.0 if total_units > 0 else 0.0
	}

func are_all_player_units_actionable() -> bool:
	if not battle_registry:
		return false
	var living_players: Array[String] = []
	for unit_id in battle_registry.get_player_units():
		if battle_registry.is_unit_alive(unit_id):
			living_players.append(unit_id)
	for unit_id in living_players:
		if not actionable_units.has(unit_id):
			return false
	return true

# =============================================================================
# PHASE MANAGEMENT
# =============================================================================
func configure_phase_limits(phase_limits: Dictionary) -> void:
	max_actions_per_phase = phase_limits.duplicate()
	print("Phase limits configured: %s" % [max_actions_per_phase])

func get_phase_action_limit(phase: String) -> int:
	return int(max_actions_per_phase.get(phase, 1))

# =============================================================================
# STATUS AND DEBUG
# =============================================================================
func get_unit_status_summary() -> Dictionary:
	if not battle_registry:
		return {"error": "no_battle_registry"}

	var all_players: Array[String] = battle_registry.get_player_units()
	var alive_players: Array[String] = battle_registry.get_alive_player_units()
	var acting_units: Array[String] = get_acting_units()
	var acted_units_list: Array[String] = get_units_that_acted()

	return {
		"total_players": all_players.size(),
		"alive_players": alive_players.size(),
		"actionable_units": actionable_units.size(),
		"can_still_act": acting_units.size(),
		"units_acted": acted_units_list.size(),
		"waiting_to_act": get_units_waiting_to_act().size(),
		"exhausted": get_exhausted_units().size(),
		"all_players": all_players,
		"acting_units": acting_units,
	}

func print_detailed_action_summary() -> void:
	print("=== DETAILED ACTION SUMMARY ===")
	print("Current Phase: %s" % current_phase)
	print("Active Unit: %s" % (active_unit_id if not active_unit_id.is_empty() else "None"))

	var status: Dictionary = get_unit_status_summary()
	if status.has("error"):
		print("ERROR: %s" % status["error"])
		return

	print("Unit Counts:")
	print("  Total Players: %d" % int(status["total_players"]))
	print("  Alive Players: %d" % int(status["alive_players"]))
	print("  Actionable Units: %d" % int(status["actionable_units"]))
	print("  Can Still Act: %d" % int(status["can_still_act"]))
	print("  Units Acted: %d" % int(status["units_acted"]))
	print("  Waiting to Act: %d" % int(status["waiting_to_act"]))
	print("  Exhausted: %d" % int(status["exhausted"]))

	print("\nUnit Lists:")
	print("  All Players: %s" % status["all_players"])
	print("  Actionable: %s" % actionable_units)
	print("  Acting: %s" % status["acting_units"])
	print("  Acted: %s" % get_units_that_acted())

	print("\nValidation:")
	var validation: Dictionary = validate_unit_management()
	print("  Valid: %s" % [validation["valid"]])
	if not (validation["issues"] as Array).is_empty():
		print("  Issues: %s" % [validation["issues"]])
	if not (validation["warnings"] as Array).is_empty():
		print("  Warnings: %s" % [validation["warnings"]])
	print("===============================")

func validate_unit_management() -> Dictionary:
	var validation := {
		"valid": true,
		"issues": [],
		"warnings": []
	}

	if not battle_registry:
		validation["valid"] = false
		(validation["issues"] as Array).append("No BattleRegistry available")
		return validation

	var alive_players: Array[String] = battle_registry.get_alive_player_units()

	for unit_id in alive_players:
		if not actionable_units.has(unit_id):
			(validation["warnings"] as Array).append("Alive player '%s' not in actionable list" % unit_id)

	for unit_id in actionable_units:
		if not battle_registry.is_unit_alive(unit_id):
			(validation["issues"] as Array).append("Dead unit '%s' in actionable list" % unit_id)
			validation["valid"] = false
		if not battle_registry.is_player_unit(unit_id):
			(validation["issues"] as Array).append("Non-player unit '%s' in actionable list" % unit_id)
			validation["valid"] = false

	if current_phase.is_empty():
		(validation["warnings"] as Array).append("No current phase set")

	return validation

func auto_fix_unit_management() -> void:
	print("PlayerTurnCoordinator: Auto-fixing unit management...")
	var validation: Dictionary = validate_unit_management()
	if validation["valid"] and (validation["warnings"] as Array).is_empty():
		print("PlayerTurnCoordinator: No issues found")
		return
	refresh_actionable_units()
	var new_validation: Dictionary = validate_unit_management()
	if new_validation["valid"]:
		print("PlayerTurnCoordinator: Issues resolved")
	else:
		print("PlayerTurnCoordinator: Issues remain: %s" % [new_validation["issues"]])

# =============================================================================
# STATE DEBUGGING AND VALIDATION (ENHANCED ADDITIONS)
# =============================================================================
func get_state_debug_info() -> Dictionary:
	"""Get detailed state information for debugging"""
	return {
		"current_phase": current_phase,
		"active_unit": active_unit_id,
		"input_locked": input_locked,
		"is_processing_effects": is_processing_effects,
		"is_processing_animations": is_processing_animations,
		"animating_units": animating_units.duplicate(),
		"pending_actions_count": pending_actions.size(),
		"unit_states": _get_unit_states_summary(),
		"actionable_units": actionable_units.duplicate(),
		"acting_units": get_acting_units()
	}

func _get_unit_states_summary() -> Dictionary:
	"""Get human-readable unit states"""
	var summary = {}
	for unit_id in unit_states.keys():
		summary[unit_id] = UnitState.keys()[unit_states[unit_id]]
	return summary

func print_state_debug():
	"""Print detailed state information"""
	var debug_info = get_state_debug_info()
	print("=== PLAYER TURN COORDINATOR STATE DEBUG ===")
	for key in debug_info.keys():
		print("  %s: %s" % [key, debug_info[key]])
	print("==========================================")
