## ============================================================================
## CHARM ACTION HANDLER - Pure delegation to CharmSystemCoordinator
## ============================================================================
## Simple bridge between ActionController and CharmSystemCoordinator
## No logic of its own - just forwards calls and signals
## ============================================================================
#
#extends Node
#class_name CharmActionHandler
#
## ============================================================================
## DEPENDENCIES
## ============================================================================
#@export var charm_system_coordinator: CharmSystemCoordinator
#
## ============================================================================
## SIGNALS - For ActionController compatibility
## ============================================================================
#signal targeting_started(unit_id: String)
#signal targeting_ended(unit_id: String)
#signal action_completed(unit_id: String, action_type: String, success: bool)
#signal action_cancelled(unit_id: String, action_type: String)
#
## ============================================================================
## INITIALIZATION
## ============================================================================
#func _ready() -> void:
	#_connect_coordinator_signals()
#
#func _connect_coordinator_signals() -> void:
	#"""Connect to CharmSystemCoordinator signals"""
	#if charm_system_coordinator:
		## Forward all signals
		#charm_system_coordinator.targeting_started.connect(targeting_started.emit)
		#charm_system_coordinator.targeting_ended.connect(targeting_ended.emit)
		#charm_system_coordinator.action_completed.connect(action_completed.emit)
		#charm_system_coordinator.action_cancelled.connect(action_cancelled.emit)
		#print("CharmActionHandler: Connected to CharmSystemCoordinator signals")
	#else:
		#push_error("CharmActionHandler: No CharmSystemCoordinator configured")
#
## ============================================================================
## MAIN API - Pure delegation
## ============================================================================
#func start_charm_targeting(unit_id: String) -> bool:
	#"""Start charm targeting - delegate to coordinator"""
	#if charm_system_coordinator:
		#return charm_system_coordinator.start_charm_session(unit_id)
	#else:
		#push_error("CharmActionHandler: No CharmSystemCoordinator available")
		#return false
#
#func cancel_charm_targeting() -> void:
	#"""Cancel charm targeting - delegate to coordinator"""
	#if charm_system_coordinator:
		#charm_system_coordinator.cancel_current_session()
#
#func handle_unit_clicked(unit_id: String) -> void:
	#"""Forward unit click to coordinator"""
	#if charm_system_coordinator:
		#charm_system_coordinator.handle_unit_clicked(unit_id)
#
## ============================================================================
## STATUS QUERIES - Delegate
## ============================================================================
#func is_charm_targeting_active() -> bool:
	#"""Check if charm targeting is currently active"""
	#return charm_system_coordinator.is_charm_targeting_active() if charm_system_coordinator else false
#
#func get_current_unit_id() -> String:
	#"""Get current unit ID"""
	#return charm_system_coordinator.get_current_unit_id() if charm_system_coordinator else ""
#
## ============================================================================
## LEGACY COMPATIBILITY - ActionController interface
## ============================================================================
#func start_action(unit_id: String) -> bool:
	#"""Legacy compatibility - ActionController expects this method"""
	#return start_charm_targeting(unit_id)
#
#func cancel_action() -> void:
	#"""Legacy compatibility - ActionController expects this method"""
	#cancel_charm_targeting()
#
## ============================================================================
## INPUT HANDLER INTERFACE - Delegate if needed
## ============================================================================
#func handle_input(event: InputEvent) -> void:
	#"""Delegate input handling to coordinator"""
	#if charm_system_coordinator:
		#charm_system_coordinator.handle_input(event)
#
#func on_input_revoked() -> void:
	#"""Delegate input revocation to coordinator"""
	#if charm_system_coordinator:
		#charm_system_coordinator.on_input_revoked()
#
#func update_hover_tile(tile: Vector2i) -> void:
	#"""Delegate hover updates to coordinator"""
	#if charm_system_coordinator:
		#charm_system_coordinator.update_hover_tile(tile)
#
#func clear_hover_tile() -> void:
	#"""Delegate hover clearing to coordinator"""
	#if charm_system_coordinator:
		#charm_system_coordinator.clear_hover_tile()
#
## ============================================================================
## DEBUGGING
## ============================================================================
#func debug_status() -> void:
	#"""Print debug information"""
	#print("=== CHARM ACTION HANDLER DEBUG ===")
	#print("Has Coordinator: %s" % (charm_system_coordinator != null))
	#if charm_system_coordinator:
		#charm_system_coordinator.debug_session()
	#print("=================================")
