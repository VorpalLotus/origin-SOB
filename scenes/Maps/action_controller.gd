# =============================================================================
# ActionController.gd
# -----------------------------------------------------------------------------
# Purpose:
#   Central router for unit actions during a battle turn.
#   Starts actions (movement, ability, charm, item, wait),
#   tracks which unit/action is active, and listens for completion
#   or cancellation signals from the subsystems.
#
# Responsibilities:
#   - Forward start requests to the correct system
#   - Emit high-level signals: action_started, action_completed, action_failed
#   - Keep minimal state of the active action/unit
#   - Clear state once the subsystem reports completion/cancel
#   - Provide cancel, debug, and legacy wrapper methods
#
# Notes:
#   - This node contains no action logic itself; all execution happens
#     in the movement/ability/charm/item systems.
#   - Designed to keep turn flow consistent and menu re-entry simple.
# =============================================================================
extends Node
class_name ActionController

# =============================================================================
# DEPENDENCIES - Updated to use coordinator directly
# =============================================================================
@export var unified_movement_system: UnifiedMovementSystem  
@export var ability_targeting_coordinator: AbilityTargetingCoordinator  
@export var charm_system_coordinator: CharmSystemCoordinator  # CHANGED: Direct coordinator
@export var item_system: Node
@export var battle_event_bus: BattleEventBus
@export var input_handler: InputHandler

# =============================================================================
# SIGNALS
# =============================================================================
signal action_started(unit_id: String, action_type: String)
signal action_completed(unit_id: String, action_type: String)
signal action_failed(unit_id: String, action_type: String, reason: String)

# =============================================================================
# STATE TRACKING - Minimal
# =============================================================================
var active_action_type: String = ""
var active_unit_id: String = ""

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready() -> void:
	name = "ActionController"
	_connect_system_signals()
	print("ActionController: Router initialized with direct coordinator integration")

func _connect_system_signals() -> void:
	"""Connect to system completion signals"""
	# Movement system
	if unified_movement_system:
		if unified_movement_system.has_signal("movement_completed"):
			unified_movement_system.movement_completed.connect(_on_movement_completed)
		if unified_movement_system.has_signal("targeting_ended"):
			unified_movement_system.targeting_ended.connect(_on_movement_ended)
	
	# Ability system  
	if ability_targeting_coordinator:
		if ability_targeting_coordinator.has_signal("targeting_completed"):
			ability_targeting_coordinator.targeting_completed.connect(_on_ability_completed)
		if ability_targeting_coordinator.has_signal("targeting_canceled"):
			ability_targeting_coordinator.targeting_canceled.connect(_on_ability_canceled)
	
	# Charm system - UPDATED: Connect to coordinator directly
	if charm_system_coordinator:
		if charm_system_coordinator.has_signal("action_completed"):
			charm_system_coordinator.action_completed.connect(_on_charm_completed)
		if charm_system_coordinator.has_signal("action_canceled"):
			charm_system_coordinator.action_canceled.connect(_on_charm_canceled)
		if charm_system_coordinator.has_signal("targeting_ended"):
			charm_system_coordinator.targeting_ended.connect(_on_charm_targeting_ended)
		print("ActionController: Connected to CharmSystemCoordinator signals")

# =============================================================================
# ACTION ROUTING - Updated charm routing
# =============================================================================

func start_movement(unit_id: String) -> bool:
	"""Route movement request to movement system"""
	if not unified_movement_system:
		action_failed.emit(unit_id, "movement", "no_movement_system")
		return false
	
	var success = unified_movement_system.start_movement_targeting(unit_id)
	if success:
		_set_active_action(unit_id, "movement")
		action_started.emit(unit_id, "movement")
	else:
		action_failed.emit(unit_id, "movement", "system_failed")
	
	return success

func start_ability(unit_id: String) -> bool:
	"""Route ability request to ability system"""
	if not ability_targeting_coordinator:
		action_failed.emit(unit_id, "ability", "no_ability_system")
		return false
	
	ability_targeting_coordinator.start_ability_selection_for_unit(unit_id)
	_set_active_action(unit_id, "ability")
	action_started.emit(unit_id, "ability")
	return true

func start_charm(unit_id: String) -> bool:
	"""Route charm request to charm coordinator - UPDATED"""
	if not charm_system_coordinator:
		action_failed.emit(unit_id, "charm", "no_charm_coordinator")
		return false
	
	var success = charm_system_coordinator.start_charm_session(unit_id)
	if success:
		_set_active_action(unit_id, "charm")
		action_started.emit(unit_id, "charm")
	else:
		action_failed.emit(unit_id, "charm", "coordinator_failed")
	
	return success

func execute_wait(unit_id: String) -> bool:
	if battle_event_bus:
		battle_event_bus.unit_acted.emit(unit_id, "wait", "action")
		action_started.emit(unit_id, "wait")
		
		# Let the coordinator know this completes the turn
		if battle_event_bus.has_signal("unit_turn_completed_by_action"):
			battle_event_bus.unit_turn_completed_by_action.emit(unit_id, "wait")
		
		action_completed.emit(unit_id, "wait")
		return true
	else:
		action_failed.emit(unit_id, "wait", "no_battle_event_bus")
		return false

# =============================================================================
# STATE MANAGEMENT - Simple
# =============================================================================

func _set_active_action(unit_id: String, action_type: String) -> void:
	"""Set the currently active action"""
	active_unit_id = unit_id
	active_action_type = action_type
	print("ActionController: Active action set to %s for %s" % [action_type, unit_id])

func _clear_active_action() -> void:
	"""Clear the currently active action"""
	var old_type = active_action_type
	var old_unit = active_unit_id
	active_action_type = ""
	active_unit_id = ""
	if old_type != "":
		print("ActionController: Cleared active action %s for %s" % [old_type, old_unit])

# =============================================================================
# STATE QUERIES - Updated for coordinator
# =============================================================================

func is_any_action_active() -> bool:
	"""Check if any action is currently active"""
	return active_action_type != ""

func get_active_action_type() -> String:
	"""Get the type of currently active action"""
	return active_action_type

func get_active_unit() -> String:
	"""Get the unit with an active action"""
	return active_unit_id

func get_active_handler():
	"""Get the handler for the currently active action - UPDATED"""
	match active_action_type:
		"movement": return unified_movement_system
		"ability": return ability_targeting_coordinator
		"charm": return charm_system_coordinator  # CHANGED: Return coordinator
		"item": return item_system
		_: return null

# =============================================================================
# COMPLETION HANDLERS - Updated charm handlers
# =============================================================================

func _on_movement_completed(unit_id: String, from_tiles: Array[Vector2i], to_tiles: Array[Vector2i]) -> void:
	"""Handle movement completion"""
	print("ActionController: Movement completed for %s" % unit_id)
	action_completed.emit(unit_id, "movement")
	_clear_active_action()

func _on_movement_ended(unit_id: String) -> void:
	"""Handle movement targeting end (includes cancellation)"""
	print("ActionController: Movement ended for %s" % unit_id)
	_clear_active_action()

func _on_ability_completed(unit_id: String) -> void:
	"""Handle ability completion"""
	print("ActionController: Ability completed for %s" % unit_id)
	action_completed.emit(unit_id, "ability")
	_clear_active_action()

func _on_ability_canceled(unit_id: String, ability_id: String) -> void:
	"""Handle ability cancellation"""
	print("ActionController: Ability canceled for %s using %s" % [unit_id, ability_id])
	_clear_active_action()

func _on_charm_completed(unit_id: String, action_type: String, success: bool) -> void:
	"""Handle charm completion - UPDATED signal from coordinator"""
	print("ActionController: Charm completed for %s (success: %s)" % [unit_id, success])
	action_completed.emit(unit_id, "charm")
	_clear_active_action()

func _on_charm_canceled(unit_id: String, action_type: String) -> void:
	"""Handle charm cancellation - UPDATED signal from coordinator"""
	print("ActionController: Charm canceled for %s" % unit_id)
	_clear_active_action()

func _on_charm_targeting_ended(unit_id: String) -> void:
	"""Handle charm targeting end - UPDATED signal from coordinator"""
	print("ActionController: Charm targeting ended for %s" % unit_id)
	_clear_active_action()

# =============================================================================
# CANCELLATION - Updated for coordinator
# =============================================================================

func cancel_active_action() -> bool:
	"""Cancel the currently active action"""
	if active_action_type == "":
		return false
	
	print("ActionController: Cancelling active action %s for %s" % [active_action_type, active_unit_id])
	
	var success = false
	match active_action_type:
		"movement":
			if unified_movement_system:
				unified_movement_system.cancel_movement_targeting()
				success = true
		"ability":
			if ability_targeting_coordinator:
				ability_targeting_coordinator.handle_escape_pressed()
				success = true
		"charm":  # UPDATED: Cancel through coordinator
			if charm_system_coordinator:
				charm_system_coordinator.cancel_current_session()
				success = true
		"item":
			if item_system and item_system.has_method("cancel_action"):
				item_system.cancel_action()
				success = true
	
	# Note: _clear_active_action() will be called by completion handlers
	return success

# =============================================================================
# UTILITY METHODS
# =============================================================================

func reshow_menu_for_unit(unit_id: String) -> void:
	"""Reshow the action menu for a unit after an action completes"""
	if input_handler and input_handler.has_method("handle_unit_clicked"):
		print("ActionController: Reshowing menu for %s" % unit_id)
		input_handler.handle_unit_clicked(unit_id)

# =============================================================================
# DEBUG - Updated for coordinator
# =============================================================================

func debug_action_state() -> void:
	"""Debug output with coordinator info"""
	print("=== ACTION CONTROLLER DEBUG ===")
	print("Active Action Type: %s" % active_action_type)
	print("Active Unit: %s" % active_unit_id)
	print("Available Systems:")
	print("  Movement: %s" % ("Available" if unified_movement_system else "Missing"))
	print("  Ability: %s" % ("Available" if ability_targeting_coordinator else "Missing"))
	print("  Charm Coordinator: %s" % ("Available" if charm_system_coordinator else "Missing"))
	print("  Item: %s" % ("Available" if item_system else "Missing"))
	
	# Show coordinator status if available
	if charm_system_coordinator:
		var session_status = charm_system_coordinator.get_session_status()
		print("  Charm Session Active: %s" % session_status.get("active", false))
		if session_status.get("active", false):
			print("    Session Unit: %s" % session_status.get("unit_id", "unknown"))
			print("    Has Token: %s" % session_status.get("has_token", false))
	
	print("================================")

# =============================================================================
# LEGACY COMPATIBILITY - Keep same method names
# =============================================================================

func start_movement_action(unit_id: String) -> bool:
	"""Legacy wrapper"""
	return start_movement(unit_id)

func start_ability_action(unit_id: String) -> bool:
	"""Legacy wrapper"""
	return start_ability(unit_id)

func start_charm_action(unit_id: String) -> bool:
	"""Legacy wrapper"""
	return start_charm(unit_id)
