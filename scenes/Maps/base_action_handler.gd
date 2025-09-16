## =============================================================================
## BaseActionHandler.gd - FIXED: Removed Authority Violations
## =============================================================================
#extends Node
#class_name BaseActionHandler
#
## =============================================================================
## CORE SIGNALS - All action handlers should emit these
## =============================================================================
#signal action_started(unit_id: String, action_type: String)
#signal action_completed(unit_id: String, action_type: String, success: bool)
#signal action_canceled(unit_id: String, action_type: String)
#signal targeting_started(unit_id: String, action_type: String)
#signal targeting_ended(unit_id: String, action_type: String)
#
## =============================================================================
## BASIC STATE
## =============================================================================
#var is_active: bool = false
#var current_unit_id: String = ""
#var action_type: String = ""
#
## =============================================================================
## ABSTRACT INTERFACE - Subclasses must implement
## =============================================================================
#func start_action(unit_id: String) -> bool:
	#"""Start the action - OVERRIDE IN SUBCLASSES"""
	#push_warning("BaseActionHandler: start_action not implemented in " + get_script().get_path().get_file())
	#return false
#
#func cancel_action() -> void:
	#"""Cancel the action - OVERRIDE IN SUBCLASSES"""
	#push_warning("BaseActionHandler: cancel_action not implemented in " + get_script().get_path().get_file())
#
#func execute_action() -> bool:
	#"""Execute the action - OVERRIDE IN SUBCLASSES"""
	#push_warning("BaseActionHandler: execute_action not implemented in " + get_script().get_path().get_file())
	#return false
#
## =============================================================================
## INPUT HANDLING - Simple interface for subclasses
## =============================================================================
#func handle_tile_click(tile_pos: Vector2i) -> bool:
	#"""Handle tile click - OVERRIDE IN SUBCLASSES if needed"""
	#return false
#
#func handle_unit_click(unit_id: String) -> bool:
	#"""Handle unit click - OVERRIDE IN SUBCLASSES if needed"""
	#return false
#
#func handle_cancel_input() -> bool:
	#"""Handle cancel input - OVERRIDE IN SUBCLASSES if needed"""
	#if is_active:
		#cancel_action()
		#return true
	#return false
#
#func handle_confirm_input() -> bool:
	#"""Handle confirm input - OVERRIDE IN SUBCLASSES if needed"""
	#if is_active:
		#return execute_action()
	#return false
#
## =============================================================================
## STANDARD ACTION LIFECYCLE - Helper methods for subclasses
## =============================================================================
#func begin_action(unit_id: String, action_name: String) -> bool:
	#"""Standard action start with validation"""
	#if not _validate_unit_id(unit_id):
		#return false
	#
	#if is_active:
		#print("BaseActionHandler: Action already active for %s" % current_unit_id)
		#return false
	#
	#current_unit_id = unit_id
	#action_type = action_name
	#is_active = true
	#
	#action_started.emit(unit_id, action_name)
	#print("BaseActionHandler: Started %s action for %s" % [action_name, unit_id])
	#return true
#
#func complete_action(success: bool = true) -> void:
	#"""Standard action completion"""
	#var unit_id = current_unit_id
	#var action_name = action_type
	#
	#_cleanup_state()
	#
	#action_completed.emit(unit_id, action_name, success)
	#print("BaseActionHandler: Completed %s action for %s (success: %s)" % [action_name, unit_id, success])
#
#func cancel_action_with_cleanup() -> void:
	#"""Standard action cancellation with cleanup"""
	#var unit_id = current_unit_id
	#var action_name = action_type
	#
	#_cleanup_state()
	#
	#action_canceled.emit(unit_id, action_name)
	#print("BaseActionHandler: Canceled %s action for %s" % [action_name, unit_id])
#
#func begin_targeting(unit_id: String, action_name: String) -> bool:
	#"""Start targeting phase of action"""
	#if not begin_action(unit_id, action_name):
		#return false
	#
	#targeting_started.emit(unit_id, action_name)
	#print("BaseActionHandler: Started targeting for %s action" % action_name)
	#return true
#
#func end_targeting() -> void:
	#"""End targeting phase"""
	#if is_active:
		#targeting_ended.emit(current_unit_id, action_type)
		#print("BaseActionHandler: Ended targeting for %s action" % action_type)
#
## =============================================================================
## STATE MANAGEMENT
## =============================================================================
#func is_action_active() -> bool:
	#"""Check if action is currently active"""
	#return is_active
#
#func get_current_unit() -> String:
	#"""Get current unit ID"""
	#return current_unit_id
#
#func get_action_type() -> String:
	#"""Get current action type"""
	#return action_type
#
#func _cleanup_state() -> void:
	#"""Internal state cleanup"""
	#is_active = false
	#current_unit_id = ""
	#action_type = ""
#
## =============================================================================
## VALIDATION HELPERS
## =============================================================================
#func _validate_unit_id(unit_id: String) -> bool:
	#"""Basic unit ID validation"""
	#if unit_id.is_empty():
		#print("BaseActionHandler: Empty unit ID provided")
		#return false
	#return true
#
#func _validate_dependencies(required_exports: Array[String]) -> bool:
	#"""Validate that required @export variables are set"""
	#var missing: Array[String] = []
	#
	#for export_name in required_exports:
		#var export_value = get(export_name)
		#if not export_value:
			#missing.append(export_name)
	#
	#if not missing.is_empty():
		#print("BaseActionHandler: Missing dependencies: %s" % ", ".join(missing))
		#return false
	#
	#return true
#
## =============================================================================
## COMMON UTILITIES - Available to all subclasses
## =============================================================================
#func find_node_of_type(type: String) -> Node:
	#"""Find a node of specific type in the scene"""
	#var scene_root = get_tree().current_scene
	#if not scene_root:
		#return null
	#
	#return _search_children_for_type(scene_root, type)
#
#func _search_children_for_type(node: Node, type: String) -> Node:
	#"""Recursively search for node of type"""
	#if node.get_class() == type or (node.get_script() and node.get_script().get_global_name() == type):
		#return node
	#
	#for child in node.get_children():
		#var result = _search_children_for_type(child, type)
		#if result:
			#return result
	#
	#return null
#
#func find_nodes_in_group(group_name: String) -> Array[Node]:
	#"""Find all nodes in a group"""
	#return get_tree().get_nodes_in_group(group_name)
#
## =============================================================================
## REMOVED: SPATIAL VALIDATION HELPERS
## =============================================================================
## BaseActionHandler should NOT provide spatial validation
## Subclasses must access TileManager DIRECTLY:
##
## REMOVED: is_valid_target_tile()
## REMOVED: is_valid_target_unit() 
## REMOVED: get_valid_target_tiles()
## REMOVED: get_valid_target_units()
##
## Use instead in subclasses:
## var tile_manager = find_node_of_type("TileManager")
## tile_manager.is_valid_tile_coordinate(tile_pos)
## tile_manager.get_unit_at_tile(tile_pos) != ""
## tile_manager.get_tiles_in_range(center, range)
## tile_manager.get_units_in_area(center, range)
#
## =============================================================================
## REMOVED: INPUT CONTROL VIOLATIONS  
## =============================================================================
## BaseActionHandler should NOT control InputHandler
## InputHandler is the sole input authority and should control BaseActionHandler
##
## REMOVED: var input_handler: Node = null
## REMOVED: request_input_handling() 
## REMOVED: release_input_handling()
##
## InputHandler should:
## 1. Monitor action_started signals
## 2. Activate appropriate input modes
## 3. Route input to active action handlers
## 4. Deactivate when actions complete
#
## =============================================================================
## DEBUG HELPERS
## =============================================================================
#func debug_state() -> void:
	#"""Print debug information"""
	#print("=== %s DEBUG ===" % get_script().get_path().get_file())
	#print("Active: %s" % is_active)
	#print("Unit: %s" % current_unit_id)
	#print("Action Type: %s" % action_type)
	#print("========================")
#
## =============================================================================
## EXAMPLE IMPLEMENTATION - Shows how to use the fixed base class
## =============================================================================
#"""
#Example Attack Action Handler (FIXED):
#
#extends BaseActionHandler
#class_name AttackActionHandler
#
#@export var battle_registry: BattleRegistry
#@export var highlight_manager: HighlightManager
#
#var target_tiles: Array[Vector2i] = []
#var tile_manager: TileManager = null
#
#func _ready():
	## Get TileManager directly - no wrapper methods
	#tile_manager = find_node_of_type("TileManager")
	#if not tile_manager:
		#push_error("AttackActionHandler: TileManager required")
#
#func start_action(unit_id: String) -> bool:
	#if not _validate_dependencies(["battle_registry"]):
		#return false
	#
	#if not tile_manager:
		#push_error("AttackActionHandler: No TileManager available")
		#return false
	#
	#if not begin_targeting(unit_id, "attack"):
		#return false
	#
	## Calculate attack range using TileManager directly
	#target_tiles = _calculate_attack_range(unit_id)
	#
	## Show highlights
	#if highlight_manager:
		#highlight_manager.show_attack_tiles(target_tiles)
	#
	## InputHandler will detect action via action_started signal
	## NO input activation calls here
	#
	#return true
#
#func handle_tile_click(tile_pos: Vector2i) -> bool:
	#if not is_active:
		#return false
	#
	## Validate using TileManager directly
	#if not tile_manager.is_valid_tile_coordinate(tile_pos):
		#return false
	#
	#if tile_pos not in target_tiles:
		#return false
	#
	## Execute attack
	#var success = _execute_attack(current_unit_id, tile_pos)
	#complete_action(success)
	#return success
#
#func cancel_action() -> void:
	#if highlight_manager:
		#highlight_manager.clear_layer("attack")
	#
	## InputHandler will detect cancellation via action_canceled signal
	#cancel_action_with_cleanup()
#
#func _calculate_attack_range(unit_id: String) -> Array[Vector2i]:
	## Use TileManager directly for spatial queries
	#var unit_pos = tile_manager.get_unit_position(unit_id)
	#if unit_pos == Vector2i(-1, -1):
		#return []
	#
	#var range = 2  # Example range
	#return tile_manager.get_tiles_in_range(unit_pos, range)
#
#func _execute_attack(unit_id: String, target_tile: Vector2i) -> bool:
	## Use TileManager directly for target queries
	#var target_unit = tile_manager.get_unit_at_tile(target_tile)
	#if target_unit.is_empty():
		#return false
	#
	## Execute attack logic here
	#print("Attacking %s at %s" % [target_unit, target_tile])
	#return true
#"""
