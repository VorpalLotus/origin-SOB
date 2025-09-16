## ============================================================================
## CATEGORIZED DATA MANAGER - Reusable System Template not sure im using this for anything
## ============================================================================
#extends Node
#class_name CategorizedDataManagerTemplate
## Autoload: [YourManagerName]
#
## === SYSTEM: [YourManagerName].gd ===
## @role         Centralized [DataType] Authority
## @purpose      Manages categorized [data_type] for [domain_specific_purpose]
## @singleton    true
## @depends_on   None (independent system)
## @emits        data_changed, data_changed_detailed, milestone_reached
## @never_mods   save files directly, UI elements, [other_domain] state
## @testable     true
## @lazy_init    false
## @only_does:
##   - Store and manage categorized [data_type] ([category1], [category2], [category3])
##   - Track [progression_type] milestones and trigger events
##   - Provide [data_type] query APIs for other systems
##   - Handle bulk [data_type] operations for save/load
##   - Manage [specific_feature] progression tracking
##   - Validate [data_type] conditions and dependencies
## @never_does:
##   - Handle save/load file operations directly
##   - Modify UI elements or visual state
##   - Control [other_domain] flow or [entity] statistics
##   - Manage scene transitions or gameplay mechanics
##   - Handle input events or user interactions
#
## ============================================================================
## TEMPLATE USAGE INSTRUCTIONS:
## 
## 1. Replace placeholders:
##    - [YourManagerName] → InventoryManager, SettingsManager, etc.
##    - [DataType] → Items, Settings, Achievements, etc.
##    - [domain_specific_purpose] → inventory management, user preferences, etc.
##    - [data_type] → items, settings, achievements, etc.
##    - [category1], [category2] → weapons, armor, consumables, etc.
##    - [progression_type] → achievement, unlock, milestone, etc.
##    - [specific_feature] → item collections, setting profiles, etc.
##    - [other_domain] → battle, UI, scene, etc.
##    - [entity] → unit, player, item, etc.
##
## 2. Customize categories in the "Data Categories" section
## 3. Implement domain-specific methods in the "Domain-Specific Methods" section
## 4. Update milestone_map with your specific triggers
## 5. Add custom query helpers for your use case
## ============================================================================
#
## === Data Categories ===
#var category_1_data: Dictionary = {}      # [Description of category 1]
#var category_2_data: Dictionary = {}      # [Description of category 2]  
#var category_3_data: Dictionary = {}      # [Description of category 3]
#var category_4_data: Dictionary = {}      # [Description of category 4]
#var category_5_data: Dictionary = {}      # [Description of category 5]
#
## === Event Signals ===
#signal data_changed(category: String, key: String, old_value, new_value)
#signal data_changed_detailed(category: String, key: String, old_value, new_value, source: String)
#signal milestone_reached(milestone: String)
#
## === Milestone Configuration (Data-Driven) ===
#var milestone_map = {
	## Example: "first_item_collected": "collector_achievement",
	## Example: "settings_customized": "personalization_complete",
	## Add your domain-specific milestones here
#}
#
## ============================================================================
## INITIALIZATION - System setup
## ============================================================================
#func _ready():
	#print("🎯 [YourManagerName] initialized")
	#setup_default_data()
#
#func setup_default_data():
	#"""Setup default data values for new instances"""
	## Set up defaults for each category
	#set_category_1_data("initialized", true)
	#set_category_2_data("version", "1.0")
	## Add your default data setup here
	#
	#print("✅ [YourManagerName]: Default data configured")
#
## ============================================================================
## CATEGORY 1 DATA METHODS
## ============================================================================
#func set_category_1_data(key: String, value, source := "system") -> void:
	#"""Set data in category 1"""
	#var old_value = category_1_data.get(key)
	#category_1_data[key] = value
	#data_changed.emit("category_1", key, old_value, value)
	#data_changed_detailed.emit("category_1", key, old_value, value, source)
	#
	## Check for milestones
	#_check_milestones("category_1", key, value)
	#print("📊 Category1: %s = %s (source: %s)" % [key, value, source])
#
#func get_category_1_data(key: String, default_value = null):
	#"""Get data from category 1"""
	#return category_1_data.get(key, default_value)
#
#func has_category_1_data(key: String) -> bool:
	#"""Check if category 1 has specific key"""
	#return category_1_data.has(key)
#
#func increment_category_1_data(key: String, amount = 1, source := "system"):
	#"""Increment numeric data in category 1"""
	#var current = get_category_1_data(key, 0)
	#set_category_1_data(key, current + amount, source)
#
## ============================================================================
## CATEGORY 2 DATA METHODS
## ============================================================================
#func set_category_2_data(key: String, value, source := "system") -> void:
	#"""Set data in category 2"""
	#var old_value = category_2_data.get(key)
	#category_2_data[key] = value
	#data_changed.emit("category_2", key, old_value, value)
	#data_changed_detailed.emit("category_2", key, old_value, value, source)
	#
	#_check_milestones("category_2", key, value)
	#print("📊 Category2: %s = %s (source: %s)" % [key, value, source])
#
#func get_category_2_data(key: String, default_value = null):
	#"""Get data from category 2"""
	#return category_2_data.get(key, default_value)
#
#func has_category_2_data(key: String) -> bool:
	#"""Check if category 2 has specific key"""
	#return category_2_data.has(key)
#
## ============================================================================
## [ADD MORE CATEGORY METHODS AS NEEDED]
## Copy the pattern above for categories 3, 4, 5, etc.
## ============================================================================
#
## ============================================================================
## MILESTONE DETECTION - Progress tracking
## ============================================================================
#func _check_milestones(category: String, key: String, value):
	#"""Check for milestone triggers (data-driven)"""
	#var milestone_key = "%s_%s" % [category, key]
	#
	## Simple boolean milestones
	#if milestone_map.has(milestone_key) and value == true:
		#var milestone = milestone_map[milestone_key]
		#if milestone is String:
			#milestone_reached.emit(milestone)
			#print("🎉 Milestone reached: %s" % milestone)
	#
	## Value-based milestones
	#if milestone_map.has(milestone_key) and milestone_map[milestone_key] is Dictionary:
		#var value_map = milestone_map[milestone_key]
		#if value_map.has(value):
			#milestone_reached.emit(value_map[value])
			#print("🎉 Milestone reached: %s" % value_map[value])
#
## ============================================================================
## BULK OPERATIONS - Save/load integration
## ============================================================================
#func get_all_data() -> Dictionary:
	#"""Get all data for saving"""
	#return {
		#"category_1_data": category_1_data,
		#"category_2_data": category_2_data,
		#"category_3_data": category_3_data,
		#"category_4_data": category_4_data,
		#"category_5_data": category_5_data
	#}
#
#func set_all_data(data: Dictionary) -> void:
	#"""Restore all data from save with null safety"""
	#if data.has("category_1_data") and typeof(data.category_1_data) == TYPE_DICTIONARY:
		#category_1_data = data.category_1_data.duplicate()
	#if data.has("category_2_data") and typeof(data.category_2_data) == TYPE_DICTIONARY:
		#category_2_data = data.category_2_data.duplicate()
	#if data.has("category_3_data") and typeof(data.category_3_data) == TYPE_DICTIONARY:
		#category_3_data = data.category_3_data.duplicate()
	#if data.has("category_4_data") and typeof(data.category_4_data) == TYPE_DICTIONARY:
		#category_4_data = data.category_4_data.duplicate()
	#if data.has("category_5_data") and typeof(data.category_5_data) == TYPE_DICTIONARY:
		#category_5_data = data.category_5_data.duplicate()
	#
	#print("✅ Restored all data categories with null safety")
#
#func save_to_dict() -> Dictionary:
	#"""Modular save method for external tools"""
	#return {
		#"category_1": category_1_data.duplicate(),
		#"category_2": category_2_data.duplicate(),
		#"category_3": category_3_data.duplicate(),
		#"category_4": category_4_data.duplicate(),
		#"category_5": category_5_data.duplicate()
	#}
#
#func load_from_dict(data: Dictionary) -> void:
	#"""Modular load method with type safety"""
	#for key in data:
		#if typeof(data[key]) != TYPE_DICTIONARY:
			#print("⚠️ Skipping invalid data category: %s (not a dictionary)" % key)
			#continue
			#
		#match key:
			#"category_1": category_1_data = data[key].duplicate()
			#"category_2": category_2_data = data[key].duplicate()
			#"category_3": category_3_data = data[key].duplicate()
			#"category_4": category_4_data = data[key].duplicate()
			#"category_5": category_5_data = data[key].duplicate()
			#_: print("⚠️ Unknown data category: %s" % key)
	#
	#print("✅ Loaded data from modular format")
#
## ============================================================================
## CATEGORY-SPECIFIC RESET FUNCTIONS
## ============================================================================
#func clear_all_data():
	#"""Clear all data (for reset)"""
	#category_1_data.clear()
	#category_2_data.clear()
	#category_3_data.clear()
	#category_4_data.clear()
	#category_5_data.clear()
	#setup_default_data()
	#print("🧹 All data cleared and reset to defaults")
#
#func clear_category_1_data():
	#"""Clear only category 1 data"""
	#category_1_data.clear()
	#print("🧹 Category 1 data cleared")
#
#func clear_category_2_data():
	#"""Clear only category 2 data"""
	#category_2_data.clear()
	#print("🧹 Category 2 data cleared")
#
## [Add clear methods for other categories]
#
## ============================================================================
## DOMAIN-SPECIFIC METHODS
## Implement your specific business logic here
## ============================================================================
#
## Example domain-specific method pattern:
#func domain_specific_operation(param1: String, param2 = null, source := "system") -> bool:
	#"""Perform domain-specific operation"""
	## Your custom logic here
	## Use the category methods above to store results
	#set_category_1_data("operation_result", true, source)
	#return true
#
## Example query helper pattern:
#func is_condition_met(condition_name: String) -> bool:
	#"""Check if a specific condition is met"""
	#return get_category_1_data(condition_name, false)
#
## Example complex operation pattern:
#func process_complex_data(input_data: Dictionary) -> Dictionary:
	#"""Process complex data and return results"""
	#var result = {}
	#
	#for key in input_data:
		#var processed_value = input_data[key] # Process as needed
		#set_category_2_data(key, processed_value, "complex_processor")
		#result[key] = processed_value
	#
	#return result
#
## ============================================================================
## CONDITIONAL CHECKING - Generic condition system
## ============================================================================
#func check_conditions(conditions: Array[Dictionary]) -> bool:
	#"""Check if all conditions are met. Format: [{key: "name", value: true, category: "category_1"}]"""
	#for condition in conditions:
		#var category = condition.get("category", "category_1")
		#var key = condition.get("key", "")
		#var required_value = condition.get("value", true)
		#
		#var actual_value = null
		#match category:
			#"category_1": actual_value = get_category_1_data(key)
			#"category_2": actual_value = get_category_2_data(key)
			## Add other categories as needed
			#_: 
				#print("⚠️ Unknown category in condition: %s" % category)
				#return false
		#
		#if actual_value != required_value:
			#return false
	#
	#return true
#
## ============================================================================
## MILESTONE CONFIGURATION HELPERS
## ============================================================================
#func add_milestone(data_key: String, milestone_name: String):
	#"""Add a new milestone mapping at runtime"""
	#milestone_map[data_key] = milestone_name
#
#func add_value_milestone(data_key: String, value, milestone_name: String):
	#"""Add a value-based milestone"""
	#if not milestone_map.has(data_key):
		#milestone_map[data_key] = {}
	#elif not milestone_map[data_key] is Dictionary:
		#var old_milestone = milestone_map[data_key]
		#milestone_map[data_key] = {true: old_milestone}
	#
	#milestone_map[data_key][value] = milestone_name
#
#func remove_milestone(data_key: String):
	#"""Remove a milestone mapping"""
	#milestone_map.erase(data_key)
#
## ============================================================================
## DEBUG AND VALIDATION - Development helpers
## ============================================================================
#func debug_all_data():
	#"""Debug output for all categories"""
	#print("=== ALL DATA DEBUG ===")
	#print("Category 1 (%d):" % category_1_data.size())
	#for key in category_1_data:
		#print("  %s: %s" % [key, category_1_data[key]])
	#
	#print("Category 2 (%d):" % category_2_data.size())
	#for key in category_2_data:
		#print("  %s: %s" % [key, category_2_data[key]])
	#
	## Add debug output for other categories
	#print("========================")
#
#func validate_data_integrity() -> bool:
	#"""Validate data integrity across categories"""
	#var is_valid = true
	#
	## Add your validation logic here
	## Example: Check required keys exist
	#if not has_category_1_data("initialized"):
		#print("❌ Missing required initialization flag")
		#is_valid = false
	#
	#if is_valid:
		#print("✅ Data integrity validation passed")
	#else:
		#print("❌ Data integrity validation failed")
	#
	#return is_valid
#
#func get_data_summary() -> Dictionary:
	#"""Get summary statistics about stored data"""
	#return {
		#"category_1_count": category_1_data.size(),
		#"category_2_count": category_2_data.size(),
		#"category_3_count": category_3_data.size(),
		#"category_4_count": category_4_data.size(),
		#"category_5_count": category_5_data.size(),
		#"total_entries": category_1_data.size() + category_2_data.size() + category_3_data.size() + category_4_data.size() + category_5_data.size(),
		#"milestones_configured": milestone_map.size()
	#}
#
## ============================================================================
## PROPER USAGE EXAMPLES (for documentation)
## ============================================================================
##"""
##✅ CORRECT USAGE:
##
### Data management (by domain systems)
##YourManager.set_category_1_data("key_name", value, "source_system")
##YourManager.increment_category_1_data("counter", 1, "incrementor_system")
##
### Data queries (by conditional systems, UI)
##var data_value = YourManager.get_category_1_data("key_name")
##var condition_met = YourManager.is_condition_met("unlock_condition")
##
### Bulk operations (by save/load systems)
##var save_data = YourManager.get_all_data()
##YourManager.set_all_data(loaded_data)
##
### Conditional checking (by systems requiring validation)
##var conditions = [
	##{"key": "requirement_1", "value": true, "category": "category_1"},
	##{"key": "level", "value": 5, "category": "category_2"}
##]
##var requirements_met = YourManager.check_conditions(conditions)
##
### Event handling (by other systems)
##YourManager.data_changed.connect(_on_data_changed)
##YourManager.milestone_reached.connect(_on_milestone_reached)
##
##❌ INCORRECT USAGE:
##
### DON'T handle save/load files directly
##YourManager.save_to_file()              # → Use SaveSystem
##YourManager.load_from_file()            # → Use SaveSystem
##
### DON'T control UI or visuals
##YourManager.update_display()            # → Use UIManager
##YourManager.show_notification()         # → Use NotificationSystem
##
### DON'T handle unrelated domain logic
##YourManager.spawn_entity()              # → Use appropriate domain system
##YourManager.start_process()             # → Use ProcessManager
##"""
