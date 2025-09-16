## ============================================================================
## BondDataProcessor - Clean Processing Component (IMPROVED)
## PURE DATA PROCESSING - PARENT REFERENCE PATTERN
## Following the architecture laws:
## - RelationshipSystem = Parent coordinator with all complex logic
## - BondLogic = Simple calculation helper
## - BondBoardManager = Direct data storage access (same system)
## - Parent reference for TypeMatrix access (clean delegation)
## ============================================================================
#
#extends RefCounted
#class_name BondDataProcessor
#
## === VALIDATION LEVELS ===
#enum ValidationLevel {
	#NONE,     # No validation - accept all events
	#BASIC,    # Basic validation - check event types and IDs
	#STRICT    # Strict validation - check locked bonds, enemy status, etc.
#}
#
## === DEPENDENCIES ===
#var bond_logic = null
#var parent_relationship_system = null  # Parent reference for complex operations
#var validation_level: ValidationLevel = ValidationLevel.STRICT
#
## ============================================================================
## INITIALIZATION - SIMPLIFIED
## ============================================================================
#
#func setup(parent_system):
	#"""Called by parent RelationshipSystem with parent reference"""
	#parent_relationship_system = parent_system
	#print("🔄 BondDataProcessor: Pure processing component initialized with parent reference")
#
#func set_bond_logic(logic_instance):
	#"""Set BondLogic dependency"""
	#bond_logic = logic_instance
	#print("🔗 BondDataProcessor: BondLogic dependency set")
#
#func set_validation_level(level: ValidationLevel) -> void:
	#"""Set bond validation level"""
	#validation_level = level
	#print("🔒 BondDataProcessor: Validation level set to %s" % ValidationLevel.keys()[level])
#
## ============================================================================
## PURE BOND EVENT PROCESSING - DELEGATES TO PARENT
## ============================================================================
#
#func process_bond_event(event_data: Dictionary) -> Dictionary:
	#"""Process single bond event with validation - DELEGATES TO PARENT"""
	#print("💫 BondDataProcessor: Processing bond event %s" % event_data.get("event_type", "unknown"))
	#
	## Validate event based on current validation level
	#var validation_result = _validate_bond_event(event_data)
	#if not validation_result.allowed:
		#print("🚫 BondDataProcessor: Event blocked - %s" % validation_result.reason)
		#
		#return {
			#"success": false,
			#"reason": validation_result.reason,
			#"bond_change": 0.0,
			#"blocked": true,
			#"block_reason": validation_result.reason,
			#"source_id": event_data.get("source_id", ""),
			#"target_id": event_data.get("target_id", ""),
			#"event_type": event_data.get("event_type", "")
		#}
	#
	## Enrich event data with parent's help
	#var enriched_event = _enrich_event_data(event_data)
	#
	## Calculate bond change using BondLogic
	#var calculation = bond_logic.calculate_bond_change(enriched_event) if bond_logic else {"success": false, "errors": ["no_bond_logic"]}
	#
	#if calculation.success:
		#print("✅ BondDataProcessor: Bond change calculated: %.2f" % calculation.bond_change)
		#
		## Get current state through parent
		#var old_level = _get_bond_level_through_parent(event_data.source_id, event_data.target_id)
		#var old_score = _get_bond_score_through_parent(event_data.source_id, event_data.target_id)
		#
		## Apply change through parent (parent handles BondBoardManager)
		#var apply_result = _apply_bond_change_through_parent(
			#event_data.source_id, 
			#event_data.target_id, 
			#calculation.bond_change
		#)
		#
		#if apply_result.success:
			## Get new state through parent
			#var new_level = _get_bond_level_through_parent(event_data.source_id, event_data.target_id)
			#var new_score = _get_bond_score_through_parent(event_data.source_id, event_data.target_id)
			#
			#return {
				#"success": true,
				#"bond_change": calculation.bond_change,
				#"event_type": calculation.event_type,
				#"source_id": event_data.source_id,
				#"target_id": event_data.target_id,
				#"old_level": old_level,
				#"new_level": new_level,
				#"old_score": old_score,
				#"new_score": new_score,
				#"level_changed": old_level != new_level,
				#"score_changed": abs(old_score - new_score) > 0.01,
				#"calculation_details": calculation,
				#"apply_result": apply_result
			#}
		#else:
			#return {
				#"success": false,
				#"reason": "apply_failed",
				#"apply_error": apply_result.get("reason", "unknown"),
				#"bond_change": 0.0,
				#"source_id": event_data.get("source_id", ""),
				#"target_id": event_data.get("target_id", ""),
				#"event_type": event_data.get("event_type", "")
			#}
	#else:
		#print("❌ BondDataProcessor: Bond calculation failed - %s" % str(calculation.errors))
		#
		#return {
			#"success": false,
			#"reason": "calculation_failed",
			#"errors": calculation.errors,
			#"bond_change": 0.0,
			#"source_id": event_data.get("source_id", ""),
			#"target_id": event_data.get("target_id", ""),
			#"event_type": event_data.get("event_type", ""),
			#"calculation_failed": true
		#}
#
#func process_batch_bond_events(events_list: Array[Dictionary]) -> Dictionary:
	#"""Process multiple bond events in batch"""
	#print("🎭 BondDataProcessor: Processing batch of %d bond events" % events_list.size())
	#
	#var successful_events: Array[Dictionary] = []
	#var failed_events: Array[Dictionary] = []
	#var blocked_events: Array[Dictionary] = []
	#var calculation_failed_events: Array[Dictionary] = []
	#
	#for event_data in events_list:
		#var result = process_bond_event(event_data)
		#
		#if result.success:
			#successful_events.append({
				#"source_id": result.source_id,
				#"target_id": result.target_id,
				#"bond_change": result.bond_change,
				#"event_type": result.event_type,
				#"old_level": result.old_level,
				#"new_level": result.new_level,
				#"old_score": result.old_score,
				#"new_score": result.new_score,
				#"level_changed": result.level_changed
			#})
		#else:
			#if result.get("blocked", false):
				#blocked_events.append({
					#"event_data": event_data,
					#"reason": result.reason,
					#"block_reason": result.block_reason
				#})
			#elif result.get("calculation_failed", false):
				#calculation_failed_events.append({
					#"event_data": event_data,
					#"reason": result.reason,
					#"errors": result.get("errors", [])
				#})
			#else:
				#failed_events.append({
					#"event_data": event_data,
					#"reason": result.reason
				#})
	#
	#var batch_result = {
		#"success": failed_events.size() == 0 and blocked_events.size() == 0 and calculation_failed_events.size() == 0,
		#"processed_count": successful_events.size(),
		#"failed_count": failed_events.size(),
		#"blocked_count": blocked_events.size(),
		#"calculation_failed_count": calculation_failed_events.size(),
		#"total_events": events_list.size(),
		#"successful_events": successful_events,
		#"failed_events": failed_events,
		#"blocked_events": blocked_events,
		#"calculation_failed_events": calculation_failed_events
	#}
	#
	#print("🎭 BondDataProcessor: Batch complete - %d processed, %d failed, %d blocked, %d calc-failed" % 
		#[batch_result.processed_count, batch_result.failed_count, batch_result.blocked_count, batch_result.calculation_failed_count])
	#
	#return batch_result
#
## ============================================================================
## PARENT DELEGATION METHODS - CLEAN INTERFACE
## ============================================================================
#
#func _get_bond_level_through_parent(unit_a: String, unit_b: String) -> int:
	#"""Get bond level through parent RelationshipSystem"""
	#if parent_relationship_system and parent_relationship_system.has_method("get_bond_level"):
		#return parent_relationship_system.get_bond_level(unit_a, unit_b)
	#
	#print("⚠️ BondDataProcessor: No parent available for bond level, returning 0")
	#return 0
#
#func _get_bond_score_through_parent(unit_a: String, unit_b: String) -> float:
	#"""Get bond score through parent RelationshipSystem"""
	#if parent_relationship_system and parent_relationship_system.has_method("get_bond_score"):
		#return parent_relationship_system.get_bond_score(unit_a, unit_b)
	#
	#print("⚠️ BondDataProcessor: No parent available for bond score, returning 0.0")
	#return 0.0
#
#func _apply_bond_change_through_parent(unit_a: String, unit_b: String, change: float) -> Dictionary:
	#"""Apply bond change through parent RelationshipSystem"""
	#if parent_relationship_system and parent_relationship_system.has_method("increment_bond_score"):
		#var new_score = parent_relationship_system.increment_bond_score(unit_a, unit_b, change)
		#return {
			#"success": true,
			#"new_score": new_score,
			#"change_applied": change
		#}
	#
	#print("⚠️ BondDataProcessor: No parent available for bond change")
	#return {
		#"success": false,
		#"reason": "no_parent_available"
	#}
#
#func _get_attraction_score_through_parent(unit_a: String, unit_b: String) -> float:
	#"""Get attraction score through parent RelationshipSystem"""
	#if parent_relationship_system and parent_relationship_system.has_method("get_attraction_score"):
		#return parent_relationship_system.get_attraction_score(unit_a, unit_b)
	#
	#return 1.0  # Neutral fallback
#
#func _check_sexual_compatibility_through_parent(unit_a: String, unit_b: String) -> bool:
	#"""Check sexual compatibility through parent RelationshipSystem"""
	#if parent_relationship_system and parent_relationship_system.has_method("is_sexually_compatible"):
		#return parent_relationship_system.is_sexually_compatible(unit_a, unit_b)
	#
	#return true  # Fallback to compatible
#
## ============================================================================
## EVENT DATA ENRICHMENT - SIMPLIFIED
## ============================================================================
#
#func _enrich_event_data(event_data: Dictionary) -> Dictionary:
	#"""Add contextual data to event using parent's capabilities"""
	#var enriched = event_data.duplicate()
	#
	## Add current bond level
	#enriched["current_bond_level"] = _get_bond_level_through_parent(event_data.source_id, event_data.target_id)
	#enriched["current_bond_score"] = _get_bond_score_through_parent(event_data.source_id, event_data.target_id)
	#
	## Add attraction score if parent can provide it
	#enriched["attraction_score"] = _get_attraction_score_through_parent(event_data.source_id, event_data.target_id)
	#
	## Add compatibility info if parent can provide it
	#enriched["sexually_compatible"] = _check_sexual_compatibility_through_parent(event_data.source_id, event_data.target_id)
	#
	#return enriched
#
## ============================================================================
## VALIDATION SYSTEM - DELEGATES TO PARENT WHEN NEEDED
## ============================================================================
#
#func _validate_bond_event(event_data: Dictionary) -> Dictionary:
	#"""Validate if bond event should be processed"""
	#var result = {"allowed": true, "reason": ""}
	#
	#match validation_level:
		#ValidationLevel.NONE:
			#return result
		#ValidationLevel.BASIC:
			#return _validate_bond_event_basic(event_data)
		#ValidationLevel.STRICT:
			#var basic_result = _validate_bond_event_basic(event_data)
			#if not basic_result.allowed:
				#return basic_result
			#return _validate_bond_event_strict(event_data)
	#
	#return result
#
#func _validate_bond_event_basic(event_data: Dictionary) -> Dictionary:
	#"""Basic validation - required fields only"""
	#var result = {"allowed": true, "reason": ""}
	#
	## Check required fields
	#if not event_data.has("source_id") or not event_data.has("target_id"):
		#result.allowed = false
		#result.reason = "missing_required_fields"
		#return result
	#
	#if not event_data.has("event_type"):
		#result.allowed = false
		#result.reason = "missing_event_type"
		#return result
	#
	## Check for self-interaction
	#if event_data.source_id == event_data.target_id:
		#result.allowed = false
		#result.reason = "self_interaction_not_allowed"
		#return result
	#
	## Check if units exist through ArmyManager
	#if not _unit_exists(event_data.source_id):
		#result.allowed = false
		#result.reason = "source_unit_not_found"
		#return result
	#
	#if not _unit_exists(event_data.target_id):
		#result.allowed = false
		#result.reason = "target_unit_not_found"
		#return result
	#
	#return result
#
#func _validate_bond_event_strict(event_data: Dictionary) -> Dictionary:
	#"""Strict validation - check locked bonds, compatibility, etc."""
	#var result = {"allowed": true, "reason": ""}
	#var event_type = event_data.get("event_type", "")
	#
	## Check for locked bonds (level 5+)
	#var current_level = _get_bond_level_through_parent(event_data.source_id, event_data.target_id)
	#if current_level >= 5:
		#var base_gain = bond_logic.get_base_gain_for_event(event_type) if bond_logic else 0.0
		#
		## Only allow very strong negative events to affect locked bonds
		#if base_gain > 0.0 or (base_gain < 0.0 and abs(base_gain) < 0.3):
			#result.allowed = false
			#result.reason = "bond_locked_at_max_level"
			#return result
	#
	## Check sexual compatibility for sexual events (delegate to parent)
	#if event_type in ["intimate_moment", "seduce", "kiss", "passion"]:
		#if not _check_sexual_compatibility_through_parent(event_data.source_id, event_data.target_id):
			#result.allowed = false
			#result.reason = "not_sexually_compatible"
			#return result
	#
	#return result
#
## ============================================================================
## STORY EVENT PROCESSORS - SIMPLIFIED
## ============================================================================
#
#func process_cult_joining_event(character_id: String) -> Dictionary:
	#"""Process global disapproval when character joins cult"""
	#if not _unit_exists(character_id):
		#return {"success": false, "reason": "character_not_found"}
	#
	#var all_units = _get_all_unit_ids()
	#var batch_events: Array[Dictionary] = []
	#
	#for other_unit in all_units:
		#if other_unit != character_id:
			#batch_events.append({
				#"event_type": "cult_joining",
				#"source_id": other_unit,
				#"target_id": character_id
			#})
	#
	#if batch_events.size() > 0:
		#var result = process_batch_bond_events(batch_events)
		#result["story_event_type"] = "cult_joining"
		#result["character_id"] = character_id
		#return result
	#
	#return {"success": true, "processed_count": 0, "story_event_type": "cult_joining"}
#
## ============================================================================
## UTILITY METHODS - MINIMAL ArmyManager ACCESS
## ============================================================================
#
#func _unit_exists(unit_id: String) -> bool:
	#"""Check if unit exists in ArmyManager"""
	#return ArmyManager and ArmyManager.has_method("unit_exists") and ArmyManager.unit_exists(unit_id)
#
#func _get_all_unit_ids() -> Array:
	#"""Get all unit IDs from ArmyManager"""
	#if ArmyManager and ArmyManager.has_method("get_all_unit_ids"):
		#return ArmyManager.get_all_unit_ids()
	#return []
#
## ============================================================================
## TESTING AND DEBUG
## ============================================================================
#
#func run_self_test() -> bool:
	#"""Test BondDataProcessor functionality"""
	#print("🧪 BondDataProcessor: Running self-test (parent reference pattern)...")
	#
	#var tests_passed = 0
	#var total_tests = 0
	#
	## Test 1: Parent reference
	#total_tests += 1
	#if parent_relationship_system:
		#tests_passed += 1
		#print("✅ Test 1: Parent reference available")
	#else:
		#print("❌ Test 1: No parent reference")
	#
	## Test 2: BondLogic dependency
	#total_tests += 1
	#if bond_logic:
		#tests_passed += 1
		#print("✅ Test 2: BondLogic dependency available")
	#else:
		#print("❌ Test 2: Missing BondLogic dependency")
	#
	## Test 3: Basic validation
	#total_tests += 1
	#var test_event = {
		#"event_type": "flirt",
		#"source_id": "test_a",
		#"target_id": "test_b"
	#}
	#
	#var validation = _validate_bond_event_basic(test_event)
	#if not validation.allowed and validation.reason == "source_unit_not_found":
		#tests_passed += 1
		#print("✅ Test 3: Basic validation correctly detects missing units")
	#else:
		#print("❌ Test 3: Basic validation failed")
	#
	## Test 4: Parent delegation methods exist
	#total_tests += 1
	#if has_method("_get_bond_level_through_parent") and has_method("_apply_bond_change_through_parent"):
		#tests_passed += 1
		#print("✅ Test 4: Parent delegation methods available")
	#else:
		#print("❌ Test 4: Parent delegation methods missing")
	#
	## Test 5: Result structure
	#total_tests += 1
	#var result = process_bond_event(test_event)
	#if result.has("success") and result.has("source_id") and result.has("target_id"):
		#tests_passed += 1
		#print("✅ Test 5: Result includes required coordination data")
	#else:
		#print("❌ Test 5: Result missing coordination data")
	#
	#var success = tests_passed == total_tests
	#print("🧪 BondDataProcessor: Self-test %s (%d/%d)" % ["PASSED" if success else "FAILED", tests_passed, total_tests])
	#return success
#
#func get_system_status() -> Dictionary:
	#"""Get current system status"""
	#return {
		#"has_parent": parent_relationship_system != null,
		#"has_bond_logic": bond_logic != null,
		#"validation_level": ValidationLevel.keys()[validation_level],
		#"architecture": "parent_reference_pattern",
		#"dependencies_resolved": parent_relationship_system != null and bond_logic != null
	#}
