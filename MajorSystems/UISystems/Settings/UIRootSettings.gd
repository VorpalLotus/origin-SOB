# ============================================================================
# UIRoot.gd - General UI Manager (Godot 4 Compatible)
# ============================================================================
extends Control
class_name UIRoot

## === INPUT HANDLER REFERENCE ===
#var input_handler: InputHandlerNode = null
#
## === UI STATE MANAGEMENT ===
#var active_menus: Array[Control] = []
#var ui_state_stack: Array[String] = []
#var is_ui_transitioning: bool = false
#
## === SPAM PROTECTION ===
#var last_action_time: float = 0.0
#var min_action_interval: float = 0.1  # 100ms cooldown between UI actions
#
## === DEBUG ===
#var debug_ui_operations: bool = true
#
## Signals for compatibility with other systems
#signal ui_element_shown(ui_element: Control, ui_name: String)
#signal ui_element_hidden(ui_element: Control, ui_name: String)
#signal all_ui_closed()
#
## ============================================================================
## NODE LIFECYCLE
## ============================================================================
#
#func _ready() -> void:
	#"""Initialize UIRoot and find InputHandler"""
	## Add to ui_root group for easy finding
	#add_to_group("ui_root")
	#
	#_find_input_handler()
	#
	#if debug_ui_operations:
		#print("🎮 UIRoot: Ready - InputHandler found: %s" % (input_handler != null))
#
#func _find_input_handler() -> void:
	#"""Find InputHandlerNode in the scene tree"""
	## Wait until we're properly in the scene tree
	#if not is_inside_tree():
		#call_deferred("_find_input_handler")
		#return
	#
	## Try multiple methods to find InputHandler
	#
	## Method 1: Use the static find method
	#if get_tree() and get_tree().current_scene:
		#input_handler = InputHandlerNode.find_in_scene(self)
		#if input_handler:
			#if debug_ui_operations:
				#print("✅ UIRoot: Found InputHandlerNode via static method: %s" % input_handler.name)
			#return
	#
	## Method 2: Look for InputHandlerNode class directly in scene tree
	#var scene_root = get_tree().current_scene if get_tree() else null
	#if scene_root:
		#input_handler = _find_input_handler_recursive(scene_root)
		#if input_handler:
			#if debug_ui_operations:
				#print("✅ UIRoot: Found InputHandlerNode via recursive search: %s" % input_handler.name)
			#return
	#
	## Method 3: Look in groups
	#var input_handlers = get_tree().get_nodes_in_group("input_handler")
	#for handler in input_handlers:
		#if handler is InputHandlerNode:
			#input_handler = handler
			#if debug_ui_operations:
				#print("✅ UIRoot: Found InputHandlerNode in group: %s" % input_handler.name)
			#return
	#
	#if debug_ui_operations:
		#print("⚠️ UIRoot: No InputHandlerNode found in scene tree")
#
#func _find_input_handler_recursive(node: Node) -> InputHandlerNode:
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
## GENERAL UI MANAGEMENT
## ============================================================================
#
#func show_ui_element(ui_element: Control, ui_name: String = "") -> void:
	#"""Show a UI element and manage state"""
	#if not ui_element or not is_instance_valid(ui_element):
		#print("❌ UIRoot: Cannot show invalid UI element")
		#return
	#
	#if not _can_perform_ui_action("show"):
		#return
	#
	#var element_name = ui_name if ui_name != "" else ui_element.name
	#
	## Ensure the UI element is a child of this UIRoot
	#if ui_element.get_parent() != self:
		#if ui_element.get_parent():
			#ui_element.get_parent().remove_child(ui_element)
		#add_child(ui_element)
	#
	## Add to active menus if not already there
	#if ui_element not in active_menus:
		#active_menus.append(ui_element)
	#
	## Show the element
	#if ui_element.has_method("show_menu") or ui_element.has_method("show_ui"):
		#if ui_element.has_method("show_menu"):
			#ui_element.show_menu()
		#else:
			#ui_element.show_ui()
	#else:
		#ui_element.visible = true
		#ui_element.show()  # Godot 4 explicit show
	#
	## Bring to front
	#_bring_ui_to_front(ui_element)
	#
	## Update UI state
	#_push_ui_state(element_name)
	#
	## Emit signal
	#ui_element_shown.emit(ui_element, element_name)
	#
	#if debug_ui_operations:
		#print("✅ UIRoot: Showed UI element: %s" % element_name)
#
#func hide_ui_element(ui_element: Control, ui_name: String = "") -> void:
	#"""Hide a UI element and manage state"""
	#if not ui_element or not is_instance_valid(ui_element):
		#return
	#
	#if not _can_perform_ui_action("hide"):
		#return
	#
	#var element_name = ui_name if ui_name != "" else ui_element.name
	#
	## Remove from active menus
	#if ui_element in active_menus:
		#active_menus.erase(ui_element)
	#
	## Hide the element
	#if ui_element.has_method("hide_menu") or ui_element.has_method("hide_ui"):
		#if ui_element.has_method("hide_menu"):
			#ui_element.hide_menu()
		#else:
			#ui_element.hide_ui()
	#elif ui_element.has_method("hide"):
		#ui_element.hide()
	#else:
		#ui_element.visible = false
		#ui_element.hide()  # Godot 4 explicit hide
	#
	## Update UI state
	#_pop_ui_state(element_name)
	#
	## Emit signal
	#ui_element_hidden.emit(ui_element, element_name)
	#
	#if debug_ui_operations:
		#print("✅ UIRoot: Hid UI element: %s" % element_name)
#
#func close_all_ui() -> void:
	#"""Close all active UI elements"""
	#if debug_ui_operations:
		#print("🎮 UIRoot: Closing all UI elements")
	#
	## Hide all active menus
	#for ui_element in active_menus.duplicate():  # Duplicate to avoid modification during iteration
		#hide_ui_element(ui_element)
	#
	## Clear state
	#active_menus.clear()
	#ui_state_stack.clear()
	#_notify_input_handler_normal_state()
	#
	## Emit signal
	#all_ui_closed.emit()
#
#func get_top_ui_element() -> Control:
	#"""Get the topmost UI element"""
	#if active_menus.is_empty():
		#return null
	#return active_menus[-1]
#
#func is_any_ui_open() -> bool:
	#"""Check if any UI is currently open"""
	#return not active_menus.is_empty()
#
## ============================================================================
## UI STATE MANAGEMENT
## ============================================================================
#
#func _push_ui_state(ui_name: String) -> void:
	#"""Push a UI state onto the stack"""
	#ui_state_stack.append(ui_name)
	#_update_input_handler_state()
#
#func _pop_ui_state(ui_name: String) -> void:
	#"""Pop a UI state from the stack"""
	## Remove the UI from the stack (might not be at the top)
	#var index = ui_state_stack.find(ui_name)
	#if index >= 0:
		#ui_state_stack.remove_at(index)
	#
	#_update_input_handler_state()
#
#func _update_input_handler_state() -> void:
	#"""Update InputHandler based on current UI state"""
	## Make sure we're in the scene tree before trying to find InputHandler
	#if not is_inside_tree():
		#call_deferred("_update_input_handler_state")
		#return
	#
	#if not input_handler:
		#_find_input_handler()
	#
	#if not input_handler:
		#return
	#
	#if ui_state_stack.is_empty():
		#input_handler.set_input_state(InputHandlerNode.InputState.NORMAL, "UIRoot")
	#else:
		## Determine appropriate state based on top UI
		#var top_ui = ui_state_stack[-1]
		#
		## You can customize this logic based on your UI types
		#if top_ui.to_lower().contains("menu"):
			#input_handler.set_input_state(InputHandlerNode.InputState.MENU_OPEN, "UIRoot")
		#elif top_ui.to_lower().contains("dialogue") or top_ui.to_lower().contains("dialog"):
			#input_handler.set_input_state(InputHandlerNode.InputState.DIALOGUE, "UIRoot")
		#else:
			#input_handler.set_input_state(InputHandlerNode.InputState.MENU_OPEN, "UIRoot")
#
## ============================================================================
## HELPER METHODS
## ============================================================================
#
#func _can_perform_ui_action(action: String) -> bool:
	#"""Check if a UI action can be safely performed"""
	#
	## Spam protection
	#var current_time = Time.get_ticks_msec() / 1000.0  # Godot 4 compatible time
	#
	#if current_time - last_action_time < min_action_interval:
		#if debug_ui_operations:
			#print("🎮 UIRoot: %s action ignored - too soon (%.3fs ago)" % [action, current_time - last_action_time])
		#return false
	#
	#last_action_time = current_time
	#
	## Check if transitioning
	#if is_ui_transitioning:
		#if debug_ui_operations:
			#print("🎮 UIRoot: %s action blocked - UI transitioning" % action)
		#return false
	#
	#return true
#
#func _bring_ui_to_front(ui_element: Control) -> void:
	#"""Bring UI element to front safely"""
	#if ui_element and is_instance_valid(ui_element):
		#if ui_element.has_method("move_to_front"):
			#ui_element.move_to_front()
		#else:
			## Godot 4 compatible method to bring to front
			#var parent = ui_element.get_parent()
			#if parent and parent.has_method("move_child"):
				#parent.move_child(ui_element, parent.get_child_count() - 1)
#
## ============================================================================
## INPUT HANDLER COMMUNICATION
## ============================================================================
#
#func _notify_input_handler_normal_state() -> void:
	#"""Notify InputHandler to return to normal state"""
	## Make sure we're in the scene tree
	#if not is_inside_tree():
		#call_deferred("_notify_input_handler_normal_state")
		#return
	#
	#if not input_handler:
		#_find_input_handler()
	#
	#if input_handler:
		#input_handler.set_input_state(InputHandlerNode.InputState.NORMAL, "UIRoot")
#
#func get_input_handler() -> InputHandlerNode:
	#"""Get reference to InputHandler, finding it if necessary"""
	#if not input_handler:
		#_find_input_handler()
	#return input_handler
#
## ============================================================================
## COMPATIBILITY METHODS FOR OTHER SCRIPTS
## ============================================================================
#
#func add_child_ui(ui_element: Control) -> void:
	#"""Add UI element as child (for scripts that expect this method)"""
	#if ui_element and is_instance_valid(ui_element):
		#add_child(ui_element)
#
#func show_settings_menu() -> void:
	#"""Legacy method - does nothing but prevents errors"""
	#print("⚠️ UIRoot: show_settings_menu() called but no settings menu configured")
#
#func hide_settings_menu() -> void:
	#"""Legacy method - does nothing but prevents errors"""
	#print("⚠️ UIRoot: hide_settings_menu() called but no settings menu configured")
#
#func toggle_settings_menu() -> void:
	#"""Legacy method - does nothing but prevents errors"""
	#print("⚠️ UIRoot: toggle_settings_menu() called but no settings menu configured")
#
#func is_settings_menu_open() -> bool:
	#"""Legacy method - always returns false"""
	#return false
#
#func force_cleanup_settings_menu() -> void:
	#"""Legacy method - does nothing but prevents errors"""
	#print("⚠️ UIRoot: force_cleanup_settings_menu() called but no settings menu configured")
#
## ============================================================================
## CONVENIENCE METHODS FOR SPECIFIC UI TYPES
## ============================================================================
#
#func show_menu(menu: Control, menu_name: String = "") -> void:
	#"""Show a menu specifically"""
	#show_ui_element(menu, menu_name if menu_name != "" else "Menu")
#
#func hide_menu(menu: Control, menu_name: String = "") -> void:
	#"""Hide a menu specifically"""
	#hide_ui_element(menu, menu_name if menu_name != "" else "Menu")
#
#func show_dialogue(dialogue: Control, dialogue_name: String = "") -> void:
	#"""Show a dialogue specifically"""
	#show_ui_element(dialogue, dialogue_name if dialogue_name != "" else "Dialogue")
#
#func hide_dialogue(dialogue: Control, dialogue_name: String = "") -> void:
	#"""Hide a dialogue specifically"""
	#hide_ui_element(dialogue, dialogue_name if dialogue_name != "" else "Dialogue")
#
## ============================================================================
## DEBUG AND MONITORING
## ============================================================================
#
#func get_ui_debug_info() -> Dictionary:
	#"""Get debug information about UI state"""
	#return {
		#"active_menus_count": active_menus.size(),
		#"active_menus": active_menus.map(func(ui): return ui.name if is_instance_valid(ui) else "INVALID"),
		#"ui_state_stack": ui_state_stack,
		#"current_ui_state": ui_state_stack[-1] if not ui_state_stack.is_empty() else "NORMAL",
		#"is_transitioning": is_ui_transitioning,
		#"input_handler_found": input_handler != null,
		#"input_handler_name": input_handler.name if input_handler else "null",
		#"any_ui_open": is_any_ui_open()
	#}
#
#func print_ui_debug_info() -> void:
	#"""Print debug information"""
	#var info = get_ui_debug_info()
	#print("=== UIRoot DEBUG ===")
	#for key in info:
		#print("  %s: %s" % [key, info[key]])
	#print("====================")
#
## ============================================================================
## CONFIGURATION
## ============================================================================
#
#func set_action_cooldown(seconds: float) -> void:
	#"""Set minimum time between UI actions"""
	#min_action_interval = max(0.0, seconds)
	#if debug_ui_operations:
		#print("🎮 UIRoot: Action cooldown set to %.3fs" % min_action_interval)
#
#func set_debug_enabled(enabled: bool) -> void:
	#"""Enable/disable debug output"""
	#debug_ui_operations = enabled
	#print("🎮 UIRoot: Debug output %s" % ("enabled" if enabled else "disabled"))
#
#func set_input_handler(handler: InputHandlerNode) -> void:
	#"""Manually set InputHandler reference"""
	#input_handler = handler
	#if debug_ui_operations:
		#print("🎮 UIRoot: InputHandler manually set to: %s" % (handler.name if handler else "null"))
