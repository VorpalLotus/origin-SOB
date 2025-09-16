## ============================================================================
## UI DEVELOPER TOOLS - Debug and Validation Module for Godot 4
## ============================================================================
## Handles all debugging, validation, and developer utilities for UI system
## Keeps the main UICoordinator clean and focused
#
#extends Node
#class_name UIDeveloperTools
#
## ============================================================================
## VALIDATION SYSTEM
## ============================================================================
#
### Validate UICoordinator state comprehensively
#static func validate_ui_coordinator_state(coordinator: Node) -> Dictionary:
	#"""Comprehensive validation of UICoordinator state"""
	#var issues: Array[String] = []
	#var warnings: Array[String] = []
	#var info: Array[String] = []
	#
	## Check coordinator structure
	#if not coordinator:
		#issues.append("UICoordinator reference is null")
		#return _create_validation_result(issues, warnings, info, false)
	#
	## Check canvas layers
	#var ui_layer = coordinator.get("ui_layer_canvas")
	#var modal_layer = coordinator.get("modal_layer_canvas")
	#
	#if not ui_layer:
		#issues.append("UI layer canvas missing")
	#elif not is_instance_valid(ui_layer):
		#issues.append("UI layer canvas is invalid")
	#
	#if not modal_layer:
		#issues.append("Modal layer canvas missing")
	#elif not is_instance_valid(modal_layer):
		#issues.append("Modal layer canvas is invalid")
	#
	## Check active menus
	#var active_menus = coordinator.get("active_menus")
	#if active_menus == null:
		#issues.append("Active menus dictionary missing")
	#else:
		## Validate each active menu
		#for menu_type in active_menus.keys():
			#var menu = active_menus[menu_type]
			#var menu_validation = validate_menu_instance(menu, menu_type)
			#
			#if not menu_validation.valid:
				#for issue in menu_validation.issues:
					#issues.append("Menu %s: %s" % [menu_type, issue])
			#
			#for warning in menu_validation.warnings:
				#warnings.append("Menu %s: %s" % [menu_type, warning])
	#
	## Check focus stack
	#var focus_stack = coordinator.get("focus_stack")
	#if focus_stack != null:
		#for i in range(focus_stack.size()):
			#var menu = focus_stack[i]
			#if not is_instance_valid(menu):
				#warnings.append("Invalid menu in focus stack at index %d" % i)
	#
	## Check configuration consistency
	#var validation_config = validate_ui_configuration(coordinator)
	#issues.append_array(validation_config.issues)
	#warnings.append_array(validation_config.warnings)
	#
	#return _create_validation_result(issues, warnings, info, issues.is_empty())
#
### Validate individual menu instance
#static func validate_menu_instance(menu: Control, menu_type: String) -> Dictionary:
	#"""Validate individual menu instance"""
	#var issues: Array[String] = []
	#var warnings: Array[String] = []
	#var info: Array[String] = []
	#
	#if not menu:
		#issues.append("Menu instance is null")
		#return _create_validation_result(issues, warnings, info, false)
	#
	#if not is_instance_valid(menu):
		#issues.append("Menu instance is invalid")
		#return _create_validation_result(issues, warnings, info, false)
	#
	## Check if menu extends BaseMenu
	#if menu.has_method("get_script") and menu.get_script():
		#var script = menu.get_script()
		#if script.has_method("is_base_menu"):
			## Validate required methods are implemented properly
			#if not _test_method_implemented(menu, "reset_state"):
				#issues.append("reset_state() not properly implemented")
			#
			#if not _test_method_implemented(menu, "disconnect_signals"):
				#issues.append("disconnect_signals() not properly implemented")
			#
			#if not _test_method_implemented(menu, "set_input_enabled"):
				#issues.append("set_input_enabled() not properly implemented")
			#
			## Call menu's own validation
			#if menu.has_method("validate_menu_state") and not menu.validate_menu_state():
				#warnings.append("Menu failed its own validation")
			#
			#info.append("Menu extends BaseMenu (good!)")
		#else:
			#warnings.append("Menu does not extend BaseMenu")
	#
	## Check basic properties
	#if not menu.visible and menu.get_parent():
		#info.append("Menu is hidden (expected)")
	#
	#return _create_validation_result(issues, warnings, info, issues.is_empty())
#
### Validate UI configuration and rules
#static func validate_ui_configuration(coordinator: Node) -> Dictionary:
	#"""Validate UI configuration consistency"""
	#var issues: Array[String] = []
	#var warnings: Array[String] = []
	#var info: Array[String] = []
	#
	#var menu_categories = coordinator.get("menu_categories")
	#var allowed_overlaps = coordinator.get("allowed_overlaps") 
	#var lifecycle_config = coordinator.get("menu_lifecycle_config")
	#
	#if not menu_categories:
		#issues.append("Menu categories configuration missing")
		#return _create_validation_result(issues, warnings, info, false)
	#
	## Check for category conflicts
	#var all_menu_types: Array[String] = []
	#for category in menu_categories.values():
		#for menu_type in category:
			#if menu_type in all_menu_types:
				#issues.append("Menu type %s appears in multiple categories" % menu_type)
			#all_menu_types.append(menu_type)
	#
	## Check overlap rules reference valid menu types
	#if allowed_overlaps:
		#for overlap_rule in allowed_overlaps:
			#if overlap_rule.size() >= 2:
				#var first_menu = overlap_rule[0]
				#var second_menu = overlap_rule[1]
				#
				#if second_menu != "*" and first_menu not in all_menu_types:
					#warnings.append("Overlap rule references unknown menu type: %s" % first_menu)
	#
	## Check lifecycle configuration
	#if lifecycle_config:
		#var all_lifecycle_menus: Array[String] = []
		#for lifecycle_type in lifecycle_config.values():
			#all_lifecycle_menus.append_array(lifecycle_type)
		#
		## Warn about menus not in lifecycle config
		#for menu_type in all_menu_types:
			#if menu_type not in all_lifecycle_menus:
				#warnings.append("Menu type %s has no lifecycle configuration" % menu_type)
	#
	#return _create_validation_result(issues, warnings, info, issues.is_empty())
#
## ============================================================================
## DEBUG REPORTING SYSTEM
## ============================================================================
#
### Generate comprehensive debug report
#static func generate_debug_report(coordinator: Node) -> String:
	#"""Generate comprehensive debug report for UI system"""
	#var report: PackedStringArray = []
	#var separator = "============================================================"
	#
	#report.append(separator)
	#report.append("UI SYSTEM DEBUG REPORT")
	#report.append("Generated at: %s" % Time.get_datetime_string_from_system())
	#report.append(separator)
	#
	## System overview
	#report.append("\n## SYSTEM OVERVIEW")
	#report.append("UICoordinator: %s" % ("✅ Active" if coordinator else "❌ Missing"))
	#
	#if coordinator:
		#var active_menus = safe_get(coordinator, "active_menus", {})
		#report.append("Active menus: %d" % active_menus.size())
		#
		#var ui_layer = coordinator.get("ui_layer_canvas")
		#var modal_layer = coordinator.get("modal_layer_canvas")
		#report.append("UI layer children: %d" % (ui_layer.get_child_count() if ui_layer else 0))
		#report.append("Modal layer children: %d" % (modal_layer.get_child_count() if modal_layer else 0))
	#
	## Validation results
	#report.append("\n## VALIDATION RESULTS")
	#var validation = validate_ui_coordinator_state(coordinator)
	#
	#if validation.valid:
		#report.append("✅ System validation PASSED")
	#else:
		#report.append("❌ System validation FAILED")
	#
	#if not validation.issues.is_empty():
		#report.append("\n### Issues:")
		#for issue in validation.issues:
			#report.append("  ❌ %s" % issue)
	#
	#if not validation.warnings.is_empty():
		#report.append("\n### Warnings:")
		#for warning in validation.warnings:
			#report.append("  ⚠️ %s" % warning)
	#
	## Menu details
	#if coordinator:
		#var active_menus = safe_get(coordinator, "active_menus", {})
		#if not active_menus.is_empty():
			#report.append("\n## ACTIVE MENU DETAILS")
			#
			#for menu_type in active_menus.keys():
				#var menu = active_menus[menu_type]
				#report.append("\n### %s" % menu_type)
				#
				#if menu.has_method("get_debug_info"):
					#var debug_info = menu.get_debug_info()
					#for key in debug_info:
						#report.append("  %s: %s" % [key, str(debug_info[key])])
				#else:
					#report.append("  Type: %s" % menu.get_class())
					#report.append("  Visible: %s" % menu.visible)
					#report.append("  Position: %s" % menu.position)
					#report.append("  Size: %s" % menu.size)
	#
	## Configuration dump
	#report.append("\n## CONFIGURATION")
	#if coordinator:
		#var menu_categories = safe_get(coordinator, "menu_categories", {})
		#var allowed_overlaps = safe_get(coordinator, "allowed_overlaps", [])
		#var lifecycle_config = safe_get(coordinator, "menu_lifecycle_config", {})
		#
		#report.append("\n### Menu Categories:")
		#for category in menu_categories:
			#report.append("  %s: %s" % [category, str(menu_categories[category])])
		#
		#report.append("\n### Allowed Overlaps:")
		#for overlap in allowed_overlaps:
			#report.append("  %s" % str(overlap))
		#
		#report.append("\n### Lifecycle Configuration:")
		#for lifecycle in lifecycle_config:
			#report.append("  %s: %s" % [lifecycle, str(lifecycle_config[lifecycle])])
	#
	#report.append("\n" + separator)
	#report.append("END OF REPORT")
	#report.append(separator)
	#
	#return "\n".join(report)
#
### Print debug report to console
#static func print_debug_report(coordinator: Node):
	#"""Print debug report to console"""
	#var report = generate_debug_report(coordinator)
	#print(report)
#
### Save debug report to file
#static func save_debug_report(coordinator: Node, filepath: String = "user://ui_debug_report.txt") -> bool:
	#"""Save debug report to file"""
	#var report = generate_debug_report(coordinator)
	#
	#var file = FileAccess.open(filepath, FileAccess.WRITE)
	#if not file:
		#print("❌ Failed to save debug report to %s" % filepath)
		#return false
	#
	#file.store_string(report)
	#file.close()
	#
	#print("📄 Debug report saved to %s" % filepath)
	#return true
#
## ============================================================================
## PERFORMANCE MONITORING
## ============================================================================
#
### Monitor menu creation/destruction performance
#static var _menu_creation_times: Dictionary = {}
#static var _menu_destruction_times: Dictionary = {}
#
### Start timing menu creation
#static func start_menu_creation_timer(menu_type: String):
	#"""Start timing menu creation performance"""
	#_menu_creation_times[menu_type] = Time.get_ticks_msec()
#
### End timing menu creation
#static func end_menu_creation_timer(menu_type: String) -> float:
	#"""End timing menu creation and return duration in ms"""
	#var end_time = Time.get_ticks_msec()
	#var start_time = _menu_creation_times.get(menu_type, end_time)
	#var duration = end_time - start_time
	#
	#print("⏱️ Menu creation %s: %.2f ms" % [menu_type, duration])
	#return duration
#
### Start timing menu destruction
#static func start_menu_destruction_timer(menu_type: String):
	#"""Start timing menu destruction performance"""
	#_menu_destruction_times[menu_type] = Time.get_ticks_msec()
#
### End timing menu destruction  
#static func end_menu_destruction_timer(menu_type: String) -> float:
	#"""End timing menu destruction and return duration in ms"""
	#var end_time = Time.get_ticks_msec()
	#var start_time = _menu_destruction_times.get(menu_type, end_time)
	#var duration = end_time - start_time
	#
	#print("⏱️ Menu destruction %s: %.2f ms" % [menu_type, duration])
	#return duration
#
### Get performance statistics
#static func get_performance_stats() -> Dictionary:
	#"""Get performance statistics for UI operations"""
	#return {
		#"menu_creation_count": _menu_creation_times.size(),
		#"menu_destruction_count": _menu_destruction_times.size(),
		#"creation_times": _menu_creation_times.duplicate(),
		#"destruction_times": _menu_destruction_times.duplicate()
	#}
#
## ============================================================================
## TESTING UTILITIES
## ============================================================================
#
### Test menu lifecycle (Note: This returns a Callable that must be awaited)
#static func test_menu_lifecycle(coordinator: Node, menu_type: String) -> Callable:
	#"""Returns a Callable that performs the async menu lifecycle test"""
	#return func() -> Dictionary:
		#var results = {
			#"success": true,
			#"steps": [],
			#"errors": []
		#}
#
		#if not coordinator:
			#results.success = false
			#results.errors.append("No UICoordinator provided")
			#return results
#
		## Test menu creation
		#results.steps.append("Testing menu creation...")
		#var show_method = "show_" + menu_type.replace("_ui", "").replace("_menu", "")
		#if coordinator.has_method(show_method):
			#coordinator.call(show_method)
			#results.steps.append("✅ Menu creation succeeded")
		#else:
			#results.success = false
			#results.errors.append("No show method found for menu type: %s" % menu_type)
			#return results
#
		## Wait one frame using Godot 4 syntax
		#await coordinator.get_tree().process_frame
#
		#var active_menus = coordinator.get("active_menus")
		#if active_menus and menu_type in active_menus:
			#results.steps.append("✅ Menu registered in active menus")
			#var menu = active_menus[menu_type]
			#if menu.visible:
				#results.steps.append("✅ Menu is visible")
			#else:
				#results.errors.append("Menu created but not visible")
		#else:
			#results.success = false
			#results.errors.append("Menu not found in active menus after creation")
			#return results
#
		## Test menu closing
		#results.steps.append("Testing menu closing...")
		#coordinator.call("_close_menu", menu_type)
		#
		## Wait one frame using Godot 4 syntax
		#await coordinator.get_tree().process_frame
#
		#active_menus = coordinator.get("active_menus")
		#if active_menus and menu_type not in active_menus:
			#results.steps.append("✅ Menu properly removed from active menus")
		#else:
			#results.errors.append("Menu still in active menus after closing")
#
		#return results
#
#
## ============================================================================
## HELPER METHODS
## ============================================================================
#
### Create a string repeated n times (replacement for "string" * n)
#static func repeat_string(s: String, count: int) -> String:
	#"""Create a string repeated n times"""
	#var result = ""
	#for i in count:
		#result += s
	#return result
#
### Safe get with default value (Godot 4 compatible)
#static func safe_get(object: Object, property: String, default_value = null):
	#"""Safely get property with default value"""
	#var value = object.get(property)
	#return value if value != null else default_value
#
### Create validation result dictionary
#static func _create_validation_result(issues: Array[String], warnings: Array[String], 
		#info: Array[String], valid: bool) -> Dictionary:
	#"""Create standardized validation result"""
	#return {
		#"valid": valid,
		#"issues": issues,
		#"warnings": warnings,
		#"info": info
	#}
#
### Test if method is properly implemented (not just inherited stub)
#static func _test_method_implemented(object: Object, method_name: String) -> bool:
	#"""Test if method is properly implemented (basic heuristic)"""
	#if not object.has_method(method_name):
		#return false
	#
	## This is a basic test - in practice you might want more sophisticated checking
	## For now, we assume if the method exists and doesn't immediately error, it's implemented
	#return true
#
## ============================================================================
## DEVELOPER CONSOLE INTEGRATION
## ============================================================================
#
### Register debug commands (call this from UICoordinator._ready())
#static func register_debug_commands():
	#"""Register developer console commands for UI debugging"""
	## This would integrate with a developer console if you have one
	#print("🛠️ UIDeveloperTools: Debug commands available:")
	#print("  - UICoordinator.validate_state()")
	#print("  - UICoordinator.print_debug_report()")
	#print("  - UICoordinator.test_menu_lifecycle(menu_type)")
#
## ============================================================================
## FUTURE EXPANSION HOOKS
## ============================================================================
#
### Hook for automated UI testing
#static func run_automated_ui_tests(coordinator: Node) -> Dictionary:
	#"""Run automated UI tests (future implementation)"""
	## FUTURE: Implement automated UI testing suite
	#return {"implemented": false, "message": "Automated testing not yet implemented"}
#
### Hook for UI performance profiling
#static func start_ui_profiling():
	#"""Start UI performance profiling (future implementation)"""
	## FUTURE: Implement UI performance profiling
	#pass
#
### Hook for UI accessibility testing
#static func test_ui_accessibility(coordinator: Node) -> Dictionary:
	#"""Test UI accessibility compliance (future implementation)"""
	## FUTURE: Implement accessibility testing
	#return {"implemented": false, "message": "Accessibility testing not yet implemented"}
