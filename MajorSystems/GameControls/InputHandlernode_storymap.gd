# ============================================================================
# INPUT HANDLER NODE - For adding to scenes
# ============================================================================
# Add this as a Node in your scene and set its script to this file this is for the story map not the BattleMaP!!!!
#this need to allow for menu acess from the button c for charature 


extends Node
class_name InputHandlerNode
#
## ============================================================================
## INPUT STATES
## ============================================================================
#enum InputState {
	#NORMAL,           # Normal gameplay input
	#MENU_OPEN,        # Action menu is open
	#TARGET_SELECTION, # Selecting targets for actions
	#DIALOGUE,         # In dialogue
	#PAUSED           # Game is paused
#}
#var current_state: InputState = InputState.NORMAL
#var input_consumers: Array[Dictionary] = []
#var registration_counter: int = 0
#
## Debug settings
#var debug_registration: bool = true    # Log registration/unregistration
#var debug_state_changes: bool = true   # Log state changes
#var debug_input_handling: bool = false # Log individual input events (usually spam)
#var debug_unhandled_input: bool = false # Log unhandled input events
#
## Signals for other nodes to connect to
#signal state_changed(old_state: InputState, new_state: InputState)
#signal input_processed(event: InputEvent, handler_name: String)
#
## ============================================================================
## NODE LIFECYCLE
## ============================================================================
#func _ready():
	#"""Initialize the input handler"""
	## Set processing to handle input events
	#set_process_input(true)
	#set_process_unhandled_input(true)
	#print("🎮 InputHandlerNode: Ready - Node name: %s" % name)
#
#func _exit_tree():
	#"""Clean up when exiting"""
	#input_consumers.clear()
	#registration_counter = 0
	#print("🎮 InputHandlerNode: Cleaned up")
#
## ============================================================================
## INPUT REGISTRATION - FIXED VERSION
## ============================================================================
#func register_input_consumer(node: Node, priority: int = 0) -> void:
	#"""Register a node that wants to consume input"""
	#var consumer_data = {
		#"node": node,
		#"priority": priority,
		#"enabled": true,
		#"registration_order": registration_counter
	#}
	#registration_counter += 1
	#
	#input_consumers.append(consumer_data)
	#
	## ALWAYS sort after registration
	#_sort_consumers()
	#
	#if debug_registration:
		#print("🎮 InputHandlerNode[%s]: Registered %s with priority %d" % [name, node.name, priority])
#
#func unregister_input_consumer(node: Node) -> void:
	#"""Unregister an input consumer"""
	#var node_name = node.name if is_instance_valid(node) else "INVALID_NODE"
	#input_consumers = input_consumers.filter(func(consumer): return consumer.node != node)
	#
	## ALWAYS sort after unregistration
	#_sort_consumers()
	#
	#if debug_registration:
		#print("🎮 InputHandlerNode[%s]: Unregistered %s" % [name, node_name])
#
#func _sort_consumers() -> void:
	#"""Sort consumers by priority (higher first), then by registration order"""
	#input_consumers.sort_custom(func(a, b): 
		#if a.priority != b.priority:
			#return a.priority > b.priority
		#return a.registration_order < b.registration_order  # Earlier registration wins ties
	#)
#
## ============================================================================
## INPUT STATE MANAGEMENT
## ============================================================================
#func set_input_state(state: InputState, source: String = "") -> void:
	#"""Set the current input state"""
	#var old_state = current_state
	#current_state = state
	#
	#if debug_state_changes:
		#print("🎮 InputHandlerNode[%s]: State changed %s -> %s (by %s)" % [
			#name,
			#InputState.keys()[old_state], 
			#InputState.keys()[state], 
			#source
		#])
	#
	## Emit signal and notify consumers
	#state_changed.emit(old_state, state)
	#_notify_state_change(old_state, state)
#
#func get_input_state() -> InputState:
	#"""Get current input state"""
	#return current_state
#
#func _notify_state_change(old_state: InputState, new_state: InputState) -> void:
	#"""Notify all consumers of state change"""
	#for consumer_data in input_consumers:
		#var consumer = consumer_data.node
		#if is_instance_valid(consumer) and consumer.has_method("on_input_state_changed"):
			#consumer.on_input_state_changed(old_state, new_state)
#
## ============================================================================
## INPUT PROCESSING - FIXED PRIORITY SYSTEM
## ============================================================================
#func _input(event: InputEvent) -> void:
	#"""Central input processing with proper priority handling"""
	#_handle_input_event(event)
#
#func _unhandled_input(event: InputEvent) -> void:
	#"""Handle unhandled input events"""
	#_handle_input_event(event)
#
#func _handle_input_event(event: InputEvent) -> void:
	#"""Core input handling logic"""
	#if not should_process_input():
		#return
	#
	## Skip mouse motion events to prevent spam
	#if event is InputEventMouseMotion:
		#return
	#
	## Get all eligible consumers for current state
	#var eligible_consumers = _get_eligible_consumers()
	#if eligible_consumers.is_empty():
		#if debug_unhandled_input and _is_important_input(event):
			#print("🎮 InputHandlerNode[%s]: No eligible consumers for input" % name)
		#return
	#
	## Find the highest priority among eligible consumers
	#var max_priority = -INF
	#for consumer_data in eligible_consumers:
		#var priority = _get_consumer_priority_for_state(consumer_data.node, current_state)
		#if priority > max_priority:
			#max_priority = priority
	#
	## Only allow highest-priority consumers to handle input
	#for consumer_data in eligible_consumers:
		#var consumer = consumer_data.node
		#var priority = _get_consumer_priority_for_state(consumer, current_state)
		#
		## Only process if this consumer has the highest priority
		#if priority == max_priority:
			#var handled = false
			#
			#if consumer.has_method("handle_input_event"):
				#handled = consumer.handle_input_event(event)
			#
			#if handled:
				#get_viewport().set_input_as_handled()
				#input_processed.emit(event, consumer.name)
				#
				## Only log if debug enabled and it's an important input
				#if debug_input_handling and _is_important_input(event):
					#print("🎮 InputHandlerNode[%s]: Input handled by %s (priority %d)" % [name, consumer.name, priority])
				#return
	#
	## Only log unhandled input for important events if debug enabled
	#if debug_unhandled_input and _is_important_input(event):
		#print("🎮 InputHandlerNode[%s]: Input not handled by any consumer" % name)
#
#func _is_important_input(event: InputEvent) -> bool:
	#"""Check if an input event is worth logging"""
	#if event is InputEventKey:
		#return event.pressed  # Only log key presses, not releases
	#elif event is InputEventMouseButton:
		#return event.pressed  # Only log mouse button presses
	#elif event is InputEventJoypadButton:
		#return event.pressed  # Only log joypad button presses
	#return false
#
#func _get_eligible_consumers() -> Array[Dictionary]:
	#"""Get all consumers eligible to handle input in current state"""
	#var eligible: Array[Dictionary] = []
	#
	#for consumer_data in input_consumers:
		#if not consumer_data.enabled:
			#continue
			#
		#var consumer = consumer_data.node
		#if not is_instance_valid(consumer):
			#continue
		#
		## Check if consumer should handle input in current state
		#var priority = _get_consumer_priority_for_state(consumer, current_state)
		#if priority > 0:
			#eligible.append(consumer_data)
	#
	#return eligible
#
#func _get_consumer_priority_for_state(consumer: Node, state: InputState) -> int:
	#"""Get consumer's priority for the current state"""
	#if consumer.has_method("get_input_priority_for_state"):
		#return consumer.get_input_priority_for_state(state)
	#return 0
#
#func should_process_input() -> bool:
	#"""Check if we should process input at all"""
	#return current_state != InputState.PAUSED
#
## ============================================================================
## DEBUG CONTROL METHODS
## ============================================================================
#func set_debug_flags(registration: bool = true, state_changes: bool = true, 
					 #input_handling: bool = false, unhandled_input: bool = false) -> void:
	#"""Set debug output flags"""
	#debug_registration = registration
	#debug_state_changes = state_changes
	#debug_input_handling = input_handling
	#debug_unhandled_input = unhandled_input
	#
	#print("🎮 InputHandlerNode[%s]: Debug flags updated - Registration:%s StateChanges:%s InputHandling:%s UnhandledInput:%s" % [
		#name, registration, state_changes, input_handling, unhandled_input
	#])
#
#func enable_verbose_debug() -> void:
	#"""Enable all debug output"""
	#set_debug_flags(true, true, true, true)
#
#func disable_debug() -> void:
	#"""Disable all debug output"""
	#set_debug_flags(false, false, false, false)
#
#func enable_minimal_debug() -> void:
	#"""Enable only essential debug output"""
	#set_debug_flags(true, true, false, false)
#
## ============================================================================
## CONVENIENCE METHODS
## ============================================================================
#func menu_opened(menu_name: String = "") -> void:
	#"""Called when a menu opens"""
	#set_input_state(InputState.MENU_OPEN, menu_name)
#
#func menu_closed(menu_name: String = "") -> void:
	#"""Called when a menu closes"""
	#set_input_state(InputState.NORMAL, menu_name)
#
#func target_selection_started(source_system: String = "") -> void:
	#"""Called when target selection starts"""
	#set_input_state(InputState.TARGET_SELECTION, source_system)
#
#func target_selection_ended(source_system: String = "") -> void:
	#"""Called when target selection ends"""
	#set_input_state(InputState.NORMAL, source_system)
#
#func dialogue_started(source_system: String = "") -> void:
	#"""Called when dialogue starts"""
	#set_input_state(InputState.DIALOGUE, source_system)
#
#func dialogue_ended(source_system: String = "") -> void:
	#"""Called when dialogue ends"""
	#set_input_state(InputState.NORMAL, source_system)
#
## ============================================================================
## SCENE ACCESS HELPERS
## ============================================================================
#func get_input_handler() -> InputHandlerNode:
	#"""Get reference to this input handler (for consistency with autoload pattern)"""
	#return self
#
## Static method to find an InputHandlerNode in the scene tree
#static func find_in_scene(node: Node) -> InputHandlerNode:
	#"""Find an InputHandlerNode in the current scene tree"""
	#var scene_root = node.get_tree().current_scene
	#if scene_root:
		#return _find_input_handler_recursive(scene_root)
	#return null
#
#static func _find_input_handler_recursive(node: Node) -> InputHandlerNode:
	#"""Recursively search for InputHandlerNode"""
	#if node is InputHandlerNode:
		#return node as InputHandlerNode
	#
	#for child in node.get_children():
		#var result = _find_input_handler_recursive(child)
		#if result:
			#return result
	#
	#return null
#
## ============================================================================
## DEBUG
## ============================================================================
#func get_debug_info() -> Dictionary:
	#"""Get debug information"""
	#var eligible = _get_eligible_consumers()
	#var max_priority = -INF
	#
	## Calculate max priority
	#for consumer_data in eligible:
		#var priority = _get_consumer_priority_for_state(consumer_data.node, current_state)
		#if priority > max_priority:
			#max_priority = priority
	#
	#return {
		#"node_name": name,
		#"current_state": InputState.keys()[current_state],
		#"consumer_count": input_consumers.size(),
		#"eligible_count": eligible.size(),
		#"max_priority": max_priority,
		#"debug_flags": {
			#"registration": debug_registration,
			#"state_changes": debug_state_changes,
			#"input_handling": debug_input_handling,
			#"unhandled_input": debug_unhandled_input
		#},
		#"consumers": input_consumers.map(func(c): 
			#var priority = _get_consumer_priority_for_state(c.node, current_state) if is_instance_valid(c.node) else 0
			#return "%s (reg:%d, base:%d, state:%d)" % [
				#c.node.name if is_instance_valid(c.node) else "INVALID",
				#c.priority,
				#c.priority,
				#priority
			#])
	#}
#
#func print_debug_info() -> void:
	#"""Print debug information"""
	#var info = get_debug_info()
	#print("=== INPUT HANDLER NODE DEBUG [%s] ===" % info.node_name)
	#print("State: %s" % info.current_state)
	#print("Total Consumers: %d" % info.consumer_count)
	#print("Eligible Consumers: %d" % info.eligible_count)
	#print("Max Priority: %d" % info.max_priority)
	#print("Debug Flags: %s" % info.debug_flags)
	#print("Consumers:")
	#for consumer_info in info.consumers:
		#print("  %s" % consumer_info)
	#print("======================================")
