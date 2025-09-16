## ============================================================================
## BASE MENU - Interface Contract for UICoordinator Integration
## ============================================================================
## All menus managed by UICoordinator should extend this base class
## This enforces the contract and provides common boilerplate functionality
#
#extends Control
#class_name BaseMenu
#
## ============================================================================
## DI INTEGRATION - Lazy loading of dependencies
## ============================================================================
#var _ui_coordinator_cached: UICoordinator = null
#
### Get UICoordinator reference lazily (only resolve when first needed)
#func get_ui_coordinator() -> UICoordinator:
	#"""Get UICoordinator reference safely with lazy loading"""
	#if not _ui_coordinator_cached:
		#_ui_coordinator_cached = DI.resolve("UICoordinator")
		#if not _ui_coordinator_cached:
			#push_warning("BaseMenu: UICoordinator not available in DI container")
	#return _ui_coordinator_cached
#
### Get EventBus reference safely
#func get_event_bus():
	#"""Get EventBus reference safely"""
	#var event_bus = DI.resolve("EventBus")
	#if not event_bus:
		## Fallback to autoload if still available during migration
		#event_bus = get_node_or_null("/root/EventBus")
	#return event_bus
#
## ============================================================================
## LIFECYCLE CONTRACT - MUST BE IMPLEMENTED BY ALL MENUS
## ============================================================================
#
### Called by UICoordinator when menu needs to reset to clean state
### REQUIRED: All menus must implement this
#func reset_state():
	#push_error("BaseMenu: reset_state() must be implemented by %s" % get_script().get_path())
#
### Called by UICoordinator when menu is being closed/destroyed
### REQUIRED: All menus must implement this to prevent memory leaks
#func disconnect_signals():
	#push_error("BaseMenu: disconnect_signals() must be implemented by %s" % get_script().get_path())
#
### Called by UICoordinator to enable/disable input for modal management
### REQUIRED: All menus must implement this
#func set_input_enabled(enabled: bool):
	#push_error("BaseMenu: set_input_enabled() must be implemented by %s" % get_script().get_path())
#
## ============================================================================
## OPTIONAL HOOKS - MENUS CAN OVERRIDE THESE FOR CUSTOM BEHAVIOR
## ============================================================================
#
### Called when menu is about to be shown
### OPTIONAL: Override for custom show logic
#func on_menu_show():
	#pass
#
### Called when menu is about to be hidden
### OPTIONAL: Override for custom hide logic
#func on_menu_hide():
	#pass
#
### Called when menu should refresh its display (e.g., data changed externally)
### OPTIONAL: Override if menu needs refresh capability
#func refresh_display():
	#pass
#
### Called to validate menu state for debugging
### OPTIONAL: Override for custom validation
#func validate_menu_state() -> bool:
	#return true
#
### Called to get menu state for debugging
### OPTIONAL: Override for custom debug info
#func get_menu_state() -> Dictionary:
	#return {
		#"class_name": get_script().get_path().get_file(),
		#"visible": visible,
		#"input_enabled": "not_implemented"
	#}
#
### Called when context should be applied to menu
### OPTIONAL: Override for context handling from UICoordinator
#func apply_context(context: Dictionary):
	#"""Apply context from UICoordinator - override for custom context handling"""
	#pass
#
## ============================================================================
## CONFIGURATION CONTRACT - MENUS SHOULD OVERRIDE THESE
## ============================================================================
#
### Return the lifecycle type for this menu
### OPTIONAL: Override to specify lifecycle ("transient", "persistent", "heavy")
#func get_lifecycle_type() -> String:
	#return "persistent"  # Safe default
#
### Return which category this menu belongs to for conflict resolution
### OPTIONAL: Override to specify category ("management", "character", etc.)
#func get_menu_category() -> String:
	#return "management"  # Safe default
#
### Return whether this menu can overlap with others
### OPTIONAL: Override to allow overlapping (like notifications)
#func can_overlap_with_others() -> bool:
	#return false  # Safe default
#
### Return array of menu types this can overlap with
### OPTIONAL: Override for specific overlap rules
#func get_allowed_overlaps() -> Array[String]:
	#return []
#
## ============================================================================
## COMMON BOILERPLATE - PROVIDED BY BASE CLASS
## ============================================================================
#
### Enhanced hide that calls hooks
#func hide_menu():
	#on_menu_hide()
	#hide()
#
### Enhanced show that calls hooks  
#func show_menu():
	#on_menu_show()
	#show()
#
### Common signal connection tracking
#var _tracked_connections: Array[Dictionary] = []
#
### Helper to connect signals with automatic tracking for cleanup
#func connect_signal_tracked(object: Object, signal_name: String, callable: Callable):
	#"""Connect signal with automatic tracking for disconnect_signals()"""
	#if object and object.has_signal(signal_name):
		#object.get(signal_name).connect(callable)
		#_tracked_connections.append({
			#"object": object,
			#"signal": signal_name,
			#"callable": callable
		#})
#
### Helper implementation for disconnect_signals() - call this in your override
#func _disconnect_tracked_signals():
	#"""Disconnect all tracked signals - call this in your disconnect_signals() implementation"""
	#for connection in _tracked_connections:
		#var object = connection["object"]
		#var signal_name = connection["signal"]
		#var callable = connection["callable"]
		#
		#if is_instance_valid(object) and object.has_signal(signal_name):
			#var signal_obj = object.get(signal_name)
			#if signal_obj.is_connected(callable):
				#signal_obj.disconnect(callable)
	#
	#_tracked_connections.clear()
#
### Common input state management
#var _input_enabled: bool = true
#
### Helper implementation for set_input_enabled() - call this in your override
#func _set_base_input_enabled(enabled: bool):
	#"""Base input enabling - call this in your set_input_enabled() implementation"""
	#_input_enabled = enabled
	#mouse_filter = Control.MOUSE_FILTER_PASS if enabled else Control.MOUSE_FILTER_IGNORE
#
### Check if input is currently enabled
#func is_input_enabled() -> bool:
	#return _input_enabled
#
## ============================================================================
## INTEGRATION HELPERS
## ============================================================================
#
### Show notification through UICoordinator if available
#func show_notification(message: String, duration: float = 3.0, type: String = "info"):
	#"""Show notification through UICoordinator system"""
	#var ui_coordinator = get_ui_coordinator()
	#if ui_coordinator and ui_coordinator.has_method("show_notification"):
		#ui_coordinator.show_notification(message, duration, type)
	#else:
		## Fallback
		#print("📢 %s: %s" % [get_script().get_path().get_file(), message])
#
## ============================================================================
## VALIDATION HELPERS
## ============================================================================
#
### Validate that required UI components are assigned
#func validate_required_components(required_components: Array[Array]) -> bool:
	#"""
	#Validate required UI components are assigned
	#Pass array of [component_name, component_reference] pairs
	#"""
	#var is_valid = true
	#
	#for component in required_components:
		#if component.size() != 2:
			#continue
			#
		#var name = component[0]
		#var node = component[1]
		#
		#if not node:
			#print("❌ %s: Missing required component: %s" % [get_script().get_path().get_file(), name])
			#is_valid = false
	#
	#if is_valid:
		#print("✅ %s: All required components assigned" % get_script().get_path().get_file())
	#
	#return is_valid
#
## ============================================================================
## FUTURE EXPANSION HOOKS
## ============================================================================
#
### Called when menu should save its state (for future save/load system)
### FUTURE: Override when save/load is implemented
#func save_menu_state() -> Dictionary:
	#return {}
#
### Called when menu should load its state (for future save/load system)
### FUTURE: Override when save/load is implemented
#func load_menu_state(state: Dictionary):
	#pass
#
### Called when theme changes (for future theming system)
### FUTURE: Override when theming is implemented
#func on_theme_changed(theme_data: Dictionary):
	#pass
#
### Called when accessibility settings change (for future accessibility)
### FUTURE: Override when accessibility features are implemented
#func on_accessibility_changed(accessibility_data: Dictionary):
	#pass
#
### Called when menu should handle a global hotkey (for future hotkey system)
### FUTURE: Override when global hotkeys are implemented
#func handle_global_hotkey(hotkey: String) -> bool:
	#return false  # Not handled
#
### Called when menu should update for localization (for future i18n)
### FUTURE: Override when internationalization is implemented
#func on_language_changed(language_code: String):
	#pass
#
### Called when menu navigation returns to this menu
### OPTIONAL: Override for custom behavior when navigating back
#func on_return_navigation():
	#"""Called when UICoordinator navigates back to this menu"""
	#pass
#
## ============================================================================
## DEBUG CONTRACT
## ============================================================================
#
### Get comprehensive debug information
#func get_debug_info() -> Dictionary:
	#"""Get debug information - combines base info with menu-specific info"""
	#var base_info = {
		#"class_name": get_script().get_path().get_file(),
		#"visible": visible,
		#"input_enabled": _input_enabled,
		#"lifecycle_type": get_lifecycle_type(),
		#"menu_category": get_menu_category(),
		#"can_overlap": can_overlap_with_others(),
		#"allowed_overlaps": get_allowed_overlaps(),
		#"tracked_connections": _tracked_connections.size(),
		#"validation_passed": validate_menu_state(),
		#"ui_coordinator_available": get_ui_coordinator() != null,
		#"event_bus_available": get_event_bus() != null
	#}
	#
	## Merge with menu-specific state
	#var menu_state = get_menu_state()
	#for key in menu_state:
		#base_info[key] = menu_state[key]
	#
	#return base_info
#
### Print debug information
#func debug_print_state():
	#"""Print comprehensive debug information"""
	#var info = get_debug_info()
	#print("=== %s DEBUG ===" % get_script().get_path().get_file())
	#for key in info:
		#print("  %s: %s" % [key, str(info[key])])
	#print("========================")
#
## ============================================================================
## DOCUMENTATION
## ============================================================================
#
### REQUIRED METHODS TO IMPLEMENT:
### 
### func reset_state():
###     """Reset menu to clean initial state"""
###     # Clear all state variables
###     # Clear UI caches  
###     # Reset input state
###     _set_base_input_enabled(true)
###     # Call _disconnect_tracked_signals() if using signal tracking
### 
### func disconnect_signals():
###     """Clean up external signal connections"""
###     # Disconnect EventBus signals
###     # Disconnect other external signals
###     _disconnect_tracked_signals()  # Disconnect tracked signals
### 
### func set_input_enabled(enabled: bool):
###     """Enable/disable input for modal management"""
###     _set_base_input_enabled(enabled)
###     # Update menu-specific interactive elements
###
### OPTIONAL METHODS TO OVERRIDE:
###
### func get_lifecycle_type() -> String:
###     return "persistent"  # or "transient", "heavy"
###
### func get_menu_category() -> String:
###     return "management"  # or "character", "story", "utility"
###
### func validate_menu_state() -> bool:
###     return validate_required_components([
###         ["main_container", main_container],
###         ["important_button", important_button]
###     ])
###
### func get_menu_state() -> Dictionary:
###     return {
###         "custom_state": my_custom_state,
###         "data_loaded": data_loaded
###     }
###
### func apply_context(context: Dictionary):
###     """Handle context from UICoordinator"""
###     if context.has("unit_id"):
###         display_unit(context.unit_id)
###     if context.has("refresh_data") and context.refresh_data:
###         refresh_display()
#
## ============================================================================
## TODO MIGRATION CHECKLIST FOR BaseMenu:
## ============================================================================
## ✓ Replace direct DI.resolve() call with lazy loading getter
## ✓ Add get_ui_coordinator() method with caching
## ✓ Update get_event_bus() to use DI with autoload fallback
## ✓ Add apply_context() method for UICoordinator integration
## ✓ Add on_return_navigation() hook for navigation system
## ✓ Update debug info to show DI availability
## □ Update all existing menus that extend BaseMenu to use get_ui_coordinator()
## □ Test that all menu operations work with lazy loading
## ============================================================================
