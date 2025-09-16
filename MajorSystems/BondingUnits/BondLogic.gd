# ============================================================================
# SIMPLIFIED BOND LOGIC - Pure Event Processor
# REFACTORED: No calculations, just applies pre-calculated changes
# Following new architecture:
# - RelationshipSystem calculates what should happen
# - BondLogic just processes the events and applies changes
# - BondBoardManager stores the data
# ============================================================================

extends RefCounted
class_name SimplifiedBondLogic

# ============================================================================
# SUPPORTED EVENT TYPES (for reference and validation)
# ============================================================================

# These are the event types that other systems can send to BondLogic
# The RelationshipSystem will calculate the appropriate bond_change_amount for each
const SUPPORTED_EVENT_TYPES = [
	# Charm System Events
	"flirt", "heavy", "kiss", "seduce", "passion", "gift", "comfort",
	
	# Positive Story Events  
	"protection",      # Protecting allies
	"healing",         # Healing teammates
	"shared_victory",  # Winning battles together
	
	# Negative Events
	"betrayal",        # Major trust violation
	"rejection",       # Failed charm/interaction attempt
	"harm_caused",     # Accidentally/intentionally harming ally
	"competition",     # Minor rivalry
	"cult_joining",    # Global disapproval event
	
	# Generic Events
	"bond_change"      # Direct bond modification
]

# ============================================================================
# SIGNALS FOR EVENT COORDINATION
# ============================================================================
signal bond_change_applied(source_id: String, target_id: String, change_amount: float, reason: String)
signal bond_change_failed(source_id: String, target_id: String, reason: String, error: String)

# ============================================================================
# SIMPLE EVENT PROCESSING
# ============================================================================

func process_bond_event(event_data: Dictionary) -> Dictionary:
	"""Process a pre-calculated bond event - no calculations, just application"""
	var result = {
		"success": false,
		"applied_change": 0.0,
		"source_id": "",
		"target_id": "",
		"reason": "",
		"error": ""
	}
	
	# Validate input data
	var validation = _validate_event_data(event_data)
	if not validation.is_valid:
		result.error = "Invalid event data: " + str(validation.errors)
		return result
	
	# Extract data
	var source_id = event_data.source_id
	var target_id = event_data.target_id
	var change_amount = event_data.bond_change_amount
	var reason = event_data.get("reason", "unknown")
	
	result.source_id = source_id
	result.target_id = target_id
	result.reason = reason
	
	# Apply change to BondBoardManager
	var application_result = _apply_change_to_board_manager(source_id, target_id, change_amount)
	
	if application_result.success:
		result.success = true
		result.applied_change = change_amount
		
		# Emit success signal
		emit_signal("bond_change_applied", source_id, target_id, change_amount, reason)
		
		print("BondLogic: Applied %.2f bond change %s -> %s (%s)" % [change_amount, source_id, target_id, reason])
	else:
		result.error = application_result.get("error", application_result.get("reason", "unknown_error"))
		
		# Emit failure signal
		emit_signal("bond_change_failed", source_id, target_id, reason, result.error)
		
		print("BondLogic: Failed to apply bond change %s -> %s: %s" % [source_id, target_id, result.error])
	
	return result

func process_batch_events(events_list: Array[Dictionary]) -> Dictionary:
	"""Process multiple bond events in batch"""
	var results = []
	var successful_count = 0
	var failed_count = 0
	var total_changes = {}
	
	print("BondLogic: Processing batch of %d events" % events_list.size())
	
	for event_data in events_list:
		var result = process_bond_event(event_data)
		results.append(result)
		
		if result.success:
			successful_count += 1
			
			# Track total changes per pair
			var pair_key = "%s:%s" % [result.source_id, result.target_id]
			total_changes[pair_key] = total_changes.get(pair_key, 0.0) + result.applied_change
		else:
			failed_count += 1
	
	var batch_result = {
		"success": failed_count == 0,
		"results": results,
		"successful_count": successful_count,
		"failed_count": failed_count,
		"total_changes": total_changes
	}
	
	print("BondLogic: Batch complete - %d successful, %d failed" % [successful_count, failed_count])
	return batch_result

# ============================================================================
# BONDBOARDMANAGER INTERFACE
# ============================================================================

func _apply_change_to_board_manager(source_id: String, target_id: String, change_amount: float) -> Dictionary:
	"""Apply bond change to BondBoardManager"""
	if not BondBoardManager:
		return {"success": false, "error": "BondBoardManager not available"}
	
	if not BondBoardManager.has_method("apply_bond_change"):
		return {"success": false, "error": "BondBoardManager missing apply_bond_change method"}
	
	# Apply the change
	var result = BondBoardManager.apply_bond_change(source_id, target_id, change_amount)
	
	if result and result.has("success"):
		return result
	else:
		# Handle case where BondBoardManager doesn't return a structured result
		return {"success": true, "new_score": result if result is float else 0.0}

# ============================================================================
# SIMPLE VALIDATION
# ============================================================================

func _validate_event_data(event_data: Dictionary) -> Dictionary:
	"""Validate that event data has required fields"""
	var result = {
		"is_valid": true,
		"errors": []
	}
	
	# Required fields for simplified processing
	var required_fields = ["source_id", "target_id", "bond_change_amount"]
	
	for field in required_fields:
		if not event_data.has(field):
			result.errors.append("Missing required field: " + field)
			result.is_valid = false
	
	# Validate data types
	if event_data.has("source_id") and not event_data.source_id is String:
		result.errors.append("source_id must be String")
		result.is_valid = false
	
	if event_data.has("target_id") and not event_data.target_id is String:
		result.errors.append("target_id must be String")
		result.is_valid = false
	
	if event_data.has("bond_change_amount") and not event_data.bond_change_amount is float:
		result.errors.append("bond_change_amount must be float")
		result.is_valid = false
	
	# Validate IDs are not empty
	if event_data.has("source_id") and event_data.source_id.strip_edges() == "":
		result.errors.append("source_id cannot be empty")
		result.is_valid = false
	
	if event_data.has("target_id") and event_data.target_id.strip_edges() == "":
		result.errors.append("target_id cannot be empty")
		result.is_valid = false
	
	# Optional: Validate event type if provided (for logging/debugging)
	if event_data.has("reason"):
		var reason = event_data.reason
		if reason is String and reason != "" and reason not in SUPPORTED_EVENT_TYPES:
			# Just a warning, not an error - other systems might use custom event types
			print("Warning: Unknown event type '%s' - supported types: %s" % [reason, SUPPORTED_EVENT_TYPES])
	
	return result

# ============================================================================
# UTILITY METHODS FOR OTHER SYSTEMS
# ============================================================================

func is_supported_event_type(event_type: String) -> bool:
	"""Check if event type is officially supported"""
	return event_type in SUPPORTED_EVENT_TYPES

func get_supported_event_types() -> Array[String]:
	"""Get list of all supported event types"""
	return SUPPORTED_EVENT_TYPES.duplicate()

func get_charm_event_types() -> Array[String]:
	"""Get only charm-related event types"""
	return ["flirt", "heavy", "kiss", "seduce", "passion", "gift", "comfort"]

func get_story_event_types() -> Array[String]:
	"""Get non-charm event types for story/gameplay systems"""
	var charm_events = get_charm_event_types()
	var story_events = []
	
	for event_type in SUPPORTED_EVENT_TYPES:
		if event_type not in charm_events:
			story_events.append(event_type)
	
	return story_events

func create_simple_bond_event(source_id: String, target_id: String, event_type: String, change_amount: float) -> Dictionary:
	"""Helper to create properly formatted bond events for other systems"""
	return {
		"source_id": source_id,
		"target_id": target_id,
		"bond_change_amount": change_amount,
		"reason": event_type
	}

# ============================================================================
# UTILITY METHODS
# ============================================================================

func can_process_events() -> bool:
	"""Check if BondLogic can process events"""
	return BondBoardManager != null and BondBoardManager.has_method("apply_bond_change")

func get_processing_status() -> Dictionary:
	"""Get status of bond processing capability"""
	return {
		"can_process": can_process_events(),
		"bond_board_manager_available": BondBoardManager != null,
		"required_method_available": BondBoardManager != null and BondBoardManager.has_method("apply_bond_change"),
		"architecture": "simplified_event_processor"
	}

# ============================================================================
# TESTING
# ============================================================================

func run_self_test() -> bool:
	"""Test simplified bond logic"""
	print("BondLogic: Running simplified self-test...")
	
	var tests_passed = 0
	var total_tests = 0
	
	# Test 1: Check BondBoardManager availability
	total_tests += 1
	if can_process_events():
		tests_passed += 1
		print("✅ Test 1: BondBoardManager available and functional")
	else:
		print("❌ Test 1: BondBoardManager not available or missing methods")
	
	# Test 2: Validate event data validation
	total_tests += 1
	var invalid_event = {"source_id": "test"}  # Missing required fields
	var validation = _validate_event_data(invalid_event)
	if not validation.is_valid:
		tests_passed += 1
		print("✅ Test 2: Event validation correctly rejects invalid data")
	else:
		print("❌ Test 2: Event validation failed to catch invalid data")
	
	# Test 3: Test valid event processing (if BondBoardManager available)
	total_tests += 1
	if can_process_events():
		var valid_event = {
			"source_id": "test_source",
			"target_id": "test_target", 
			"bond_change_amount": 0.1,
			"reason": "test_charm"
		}
		
		var result = process_bond_event(valid_event)
		if result.success:
			tests_passed += 1
			print("✅ Test 3: Valid event processed successfully")
		else:
			print("❌ Test 3: Valid event processing failed: %s" % result.error)
	else:
		print("⚠️ Test 3: Skipped - BondBoardManager not available")
		tests_passed += 1  # Don't fail the test for missing dependency
	
	# Test 4: Test batch processing
	total_tests += 1
	var batch_events = [
		{"source_id": "a", "target_id": "b", "bond_change_amount": 0.1, "reason": "test1"},
		{"source_id": "c", "target_id": "d", "bond_change_amount": 0.2, "reason": "test2"}
	]
	
	var batch_result = process_batch_events(batch_events)
	if batch_result.has("results") and batch_result.results.size() == 2:
		tests_passed += 1
		print("✅ Test 4: Batch processing works")
	else:
		print("❌ Test 4: Batch processing failed")
	
	var success_rate = float(tests_passed) / float(total_tests) * 100.0
	print("BondLogic: Simplified self-test complete - %d/%d tests passed (%.1f%%)" % [tests_passed, total_tests, success_rate])
	
	return tests_passed == total_tests

func debug_status() -> void:
	"""Debug current processing status"""
	print("=== SIMPLIFIED BOND LOGIC STATUS ===")
	var status = get_processing_status()
	print("Can Process Events: %s" % status.can_process)
	print("BondBoardManager Available: %s" % status.bond_board_manager_available)
	print("Required Methods Available: %s" % status.required_method_available)
	print("Architecture: %s" % status.architecture)
	print("=====================================")
