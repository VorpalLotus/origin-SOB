## ============================================================================
## CHARM HEART MANAGER - Heart Logic and Validation
## @role         Logic Controller for Heart Management
## @purpose      Handle all charm heart business logic, validation, and operations
## @singleton    false (Can be instantiated as needed)
## @scope        Heart management and charm validation logic
## @depends_on   CharmHeartData (configuration resource)
## @architecture Logic manager that operates on heart data using config
## ============================================================================
#
#extends RefCounted
#class_name CharmHeartManager
#
## ============================================================================
## SIGNALS - For communication with other systems
## ============================================================================
#signal charm_failed_insufficient_hearts(charmer_id: String, charm_type: String, required: int, available: int)
#signal hearts_used(unit_id: String, charm_type: String, cost: int, remaining: int)
#
## ============================================================================
## DEPENDENCIES
## ============================================================================
#var charm_data: CharmHeartData
#var type_matrix: TypeMatrix
#
## ============================================================================
## INITIALIZATION
## ============================================================================
#
#func _init(charm_heart_data: CharmHeartData = null):
	#"""Initialize with charm data configuration"""
	#if charm_heart_data:
		#charm_data = charm_heart_data
	#else:
		#charm_data = CharmHeartData.new()
#
## ============================================================================
## HEART VALIDATION AND MANAGEMENT LOGIC
## ============================================================================
#
#func can_unit_afford_charm(battle_registry: Node, unit_id: String, charm_type: String) -> bool:
	#"""Check if unit can afford specific charm type"""
	#if not battle_registry:
		#return false
	#
	#var hearts_component = battle_registry.get_unit_component(unit_id, "charm_hearts")
	#if not hearts_component:
		#return false
	#
	#var required_cost = charm_data.get_cost(charm_type)
	#return hearts_component.can_afford_cost(required_cost)
#
#func can_unit_afford_any_charm(battle_registry: Node, unit_id: String) -> bool:
	#"""Check if unit has any hearts available for charm actions"""
	#if not battle_registry:
		#return false
	#
	#var hearts_component = battle_registry.get_unit_component(unit_id, "charm_hearts")
	#if not hearts_component:
		#return false
	#
	#return hearts_component.get_current_hearts() > 0
#
#func get_unit_heart_info(battle_registry: Node, unit_id: String) -> Dictionary:
	#"""Get comprehensive heart information for unit"""
	#if not battle_registry:
		#return _get_empty_heart_info()
	#
	#var hearts_component = battle_registry.get_unit_component(unit_id, "charm_hearts")
	#if not hearts_component:
		#return _get_empty_heart_info()
	#
	#var current_hearts = hearts_component.get_current_hearts()
	#
	#return {
		#"current": current_hearts,
		#"max": hearts_component.get_max_hearts(),
		#"affordable_charms": charm_data.get_affordable_charm_types(current_hearts),
		#"heart_info": hearts_component.get_heart_info(),
		#"can_charm": current_hearts > 0
	#}
#
#func _get_empty_heart_info() -> Dictionary:
	#return {
		#"current": 0,
		#"max": 0,
		#"affordable_charms": [],
		#"heart_info": {},
		#"can_charm": false
	#}
#
#func attempt_use_hearts(battle_registry: Node, unit_id: String, charm_type: String) -> Dictionary:
	#"""Attempt to use hearts for charm action, returns detailed result"""
	#var result = {
		#"success": false,
		#"reason": "",
		#"cost": 0,
		#"remaining": 0,
		#"unit_id": unit_id,
		#"charm_type": charm_type
	#}
	#
	#if not battle_registry:
		#result.reason = "no_battle_registry"
		#return result
	#
	#var hearts_component = battle_registry.get_unit_component(unit_id, "charm_hearts")
	#if not hearts_component:
		#result.reason = "no_hearts_component"
		#return result
	#
	#var cost = charm_data.get_cost(charm_type)
	#var available = hearts_component.get_current_hearts()
	#
	#result.cost = cost
	#result.remaining = available
	#
	#if not hearts_component.can_afford_cost(cost):
		#result.reason = "insufficient_hearts"
		#emit_signal("charm_failed_insufficient_hearts", unit_id, charm_type, cost, available)
		#return result
	#
	## Use the hearts
	#var use_success = hearts_component.use_hearts_cost(cost)
	#if use_success:
		#result.success = true
		#result.remaining = hearts_component.get_current_hearts()
		#result.reason = "success"
		#emit_signal("hearts_used", unit_id, charm_type, cost, result.remaining)
	#else:
		#result.reason = "hearts_component_failed"
	#
	#return result
#
#func validate_charm_attempt(battle_registry: Node, source_id: String, target_id: String, charm_type: String) -> Dictionary:
	#"""Comprehensive validation of charm attempt"""
	#var result = {
		#"valid": false,
		#"reasons": [],
		#"source_id": source_id,
		#"target_id": target_id,
		#"charm_type": charm_type
	#}
	#
	## Check if charm type exists
	#if not charm_data.is_valid_charm_type(charm_type):
		#result.reasons.append("invalid_charm_type")
		#return result
	#
	## Check heart cost
	#if not can_unit_afford_charm(battle_registry, source_id, charm_type):
		#result.reasons.append("insufficient_hearts")
	#
	## Check unit type restrictions
	#if battle_registry:
		#var source_type = _get_unit_type(battle_registry, source_id)
		#var target_type = _get_unit_type(battle_registry, target_id)
		#
		#if not charm_data.can_charm_unit_type(source_type, target_type, charm_type):
			#result.reasons.append("invalid_unit_type_combination")
	#
	## Check bond level requirements
	#if battle_registry and battle_registry.has_method("get_bond_level"):
		#var bond_level = battle_registry.get_bond_level(source_id, target_id)
		#var required_level = charm_data.get_bond_level_requirement(charm_type)
		#if bond_level < required_level:
			#result.reasons.append("insufficient_bond_level")
	#
	#result.valid = result.reasons.is_empty()
	#return result
#
#func _get_unit_type(battle_registry: Node, unit_id: String) -> String:
	#"""Helper to determine unit type from battle registry"""
	#if not battle_registry:
		#return "unknown"
	#
	#if battle_registry.is_player_unit(unit_id):
		#return "player"
	#elif battle_registry.is_enemy_unit(unit_id):
		#return "enemy"
	#else:
		#return "ally"
#
## ============================================================================
## CHARM VALIDATION HELPERS
## ============================================================================
#
#func get_charm_validation_errors(battle_registry: Node, source_id: String, target_id: String, charm_type: String) -> Array[String]:
	#"""Get list of validation error messages"""
	#var validation = validate_charm_attempt(battle_registry, source_id, target_id, charm_type)
	#var errors: Array[String] = []
	#
	#for reason in validation.reasons:
		#match reason:
			#"invalid_charm_type":
				#errors.append("Unknown charm type: %s" % charm_type)
			#"insufficient_hearts":
				#var cost = charm_data.get_cost(charm_type)
				#var heart_info = get_unit_heart_info(battle_registry, source_id)
				#errors.append("Need %d hearts, have %d" % [cost, heart_info.current])
			#"invalid_unit_type_combination":
				#var source_type = _get_unit_type(battle_registry, source_id)
				#var target_type = _get_unit_type(battle_registry, target_id)
				#var reason_text = charm_data.get_invalid_charm_reason(source_type, target_type, charm_type)
				#errors.append(reason_text)
			#"insufficient_bond_level":
				#var required = charm_data.get_bond_level_requirement(charm_type)
				#errors.append("Requires bond level %d" % required)
			#_:
				#errors.append("Unknown validation error: %s" % reason)
	#
	#return errors
#
#func can_charm_be_used(battle_registry: Node, source_id: String, target_id: String, charm_type: String) -> bool:
	#"""Simple boolean check if charm can be used"""
	#var validation = validate_charm_attempt(battle_registry, source_id, target_id, charm_type)
	#return validation.valid
#
#func get_charm_cost_for_unit(unit_id: String, charm_type: String) -> int:
	#"""Get the heart cost for a specific charm type"""
	#return charm_data.get_cost(charm_type)
#
## ============================================================================
## HEART CALCULATION HELPERS
## ============================================================================
#
#func calculate_hearts_after_charm(battle_registry: Node, unit_id: String, charm_type: String) -> int:
	#"""Calculate how many hearts unit would have after using charm"""
	#var heart_info = get_unit_heart_info(battle_registry, unit_id)
	#var cost = charm_data.get_cost(charm_type)
	#return max(0, heart_info.current - cost)
#
#func get_most_expensive_affordable_charm(battle_registry: Node, unit_id: String) -> String:
	#"""Get the most expensive charm the unit can afford"""
	#var heart_info = get_unit_heart_info(battle_registry, unit_id)
	#var affordable = heart_info.affordable_charms
	#
	#if affordable.is_empty():
		#return ""
	#
	#var most_expensive = ""
	#var highest_cost = 0
	#
	#for charm_type in affordable:
		#var cost = charm_data.get_cost(charm_type)
		#if cost > highest_cost:
			#highest_cost = cost
			#most_expensive = charm_type
	#
	#return most_expensive
#
#func get_cheapest_charm() -> String:
	#"""Get the cheapest charm type available"""
	#var all_charms = charm_data.get_all_charm_types()
	#var cheapest = ""
	#var lowest_cost = 999
	#
	#for charm_type in all_charms:
		#var cost = charm_data.get_cost(charm_type)
		#if cost < lowest_cost:
			#lowest_cost = cost
			#cheapest = charm_type
	#
	#return cheapest
#
## ============================================================================
## BATCH OPERATIONS
## ============================================================================
#
#func validate_multiple_charm_attempts(battle_registry: Node, charm_attempts: Array) -> Dictionary:
	#"""Validate multiple charm attempts at once"""
	#var results = {
		#"valid_attempts": [],
		#"invalid_attempts": [],
		#"total_heart_cost": 0
	#}
	#
	#for attempt in charm_attempts:
		#if not attempt.has_all(["source_id", "target_id", "charm_type"]):
			#continue
		#
		#var validation = validate_charm_attempt(
			#battle_registry, 
			#attempt.source_id, 
			#attempt.target_id, 
			#attempt.charm_type
		#)
		#
		#if validation.valid:
			#results.valid_attempts.append(attempt)
			#results.total_heart_cost += charm_data.get_cost(attempt.charm_type)
		#else:
			#validation.attempt = attempt
			#results.invalid_attempts.append(validation)
	#
	#return results
#
#func can_unit_afford_charm_sequence(battle_registry: Node, unit_id: String, charm_types: Array[String]) -> bool:
	#"""Check if unit can afford a sequence of charms"""
	#var total_cost = 0
	#for charm_type in charm_types:
		#total_cost += charm_data.get_cost(charm_type)
	#
	#var heart_info = get_unit_heart_info(battle_registry, unit_id)
	#return heart_info.current >= total_cost
#
## ============================================================================
## STATUS AND DEBUGGING
## ============================================================================
#
#func get_manager_status() -> Dictionary:
	#"""Get status of the heart manager"""
	#return {
		#"has_charm_data": charm_data != null,
		#"has_type_matrix": type_matrix != null,
		#"manager_type": "heart_logic_manager_with_attraction",
		#"total_signals": 2,  # charm_failed_insufficient_hearts, hearts_used
		#"config_status": charm_data.get_system_status() if charm_data else {},
		#"attraction_enabled": type_matrix != null
	#}
#
#func debug_unit_heart_status(battle_registry: Node, unit_id: String) -> void:
	#"""Debug output for unit heart status"""
	#print("=== UNIT HEART STATUS: %s ===" % unit_id)
	#
	#var heart_info = get_unit_heart_info(battle_registry, unit_id)
	#print("Current Hearts: %d / %d" % [heart_info.current, heart_info.max])
	#print("Can Charm: %s" % heart_info.can_charm)
	#
	#print("Affordable Charms:")
	#for charm_type in heart_info.affordable_charms:
		#var cost = charm_data.get_cost(charm_type)
		#print("  - %s (cost: %d)" % [charm_type, cost])
	#
	#print("=====================================")
#
#func debug_charm_validation(battle_registry: Node, source_id: String, target_id: String, charm_type: String) -> void:
	#"""Debug output for charm validation"""
	#print("=== CHARM VALIDATION DEBUG ===")
	#print("Source: %s -> Target: %s" % [source_id, target_id])
	#print("Charm Type: %s" % charm_type)
	#
	#var validation = validate_charm_attempt(battle_registry, source_id, target_id, charm_type)
	#print("Valid: %s" % validation.valid)
	#
	#if not validation.valid:
		#print("Errors:")
		#var errors = get_charm_validation_errors(battle_registry, source_id, target_id, charm_type)
		#for error in errors:
			#print("  - %s" % error)
	#
	#print("===============================")
