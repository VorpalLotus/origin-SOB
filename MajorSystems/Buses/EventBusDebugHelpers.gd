# === EventBusDebugHelpers.gd ===
# Debug and testing related EventBus helper functions
class_name EventBusDebugHelpers
extends RefCounted

var event_bus: Node
var _debug_enabled: bool = false
var _connected_signals: Array[String] = []
var _event_counters: Dictionary = {}
var _event_history: Array[Dictionary] = []
var _max_history_size: int = 1000

func _initialize():
	"""Initialize debug helpers"""
	_debug_enabled = OS.is_debug_build()
	print("🐛 EventBus Debug Helpers initialized (debug: %s)" % _debug_enabled)

# ============================================================================
# SIGNAL CONNECTION HELPERS
# ============================================================================
func connect_event(signal_name: String, callable: Callable, flags: int = 0):
	"""Safe signal connection with error handling"""
	if event_bus.has_signal(signal_name):
		var signal_obj = event_bus.get(signal_name)
		if signal_obj and not signal_obj.is_connected(callable):
			signal_obj.connect(callable, flags)
			_connected_signals.append(signal_name)
		return true
	else:
		print("⚠️ EventBus: Signal '%s' not found" % signal_name)
		return false

func disconnect_event(signal_name: String, callable: Callable):
	"""Safe signal disconnection"""
	if event_bus.has_signal(signal_name):
		var signal_obj = event_bus.get(signal_name)
		if signal_obj and signal_obj.is_connected(callable):
			signal_obj.disconnect(callable)
			_connected_signals.erase(signal_name)
		return true
	return false

func get_connected_signals() -> Array[String]:
	"""Get list of connected signals"""
	return _connected_signals.duplicate()

# ============================================================================
# DEBUG LISTENERS
# ============================================================================
func connect_debug_listeners():
	"""Connect debug prints for all signals - useful during development"""
	if not _debug_enabled:
		return
	
	# Deployment flow
	connect_event("deployment_phase", _debug_print.bind("DEPLOYMENT_PHASE"))
	connect_event("unit_deployed", _debug_print.bind("UNIT_DEPLOYED"))
	connect_event("deployment_confirmed", _debug_print.bind("DEPLOYMENT_CONFIRMED"))
	
	# Battle flow
	connect_event("battle_start_requested", _debug_print.bind("BATTLE_START_REQUESTED"))
	connect_event("battle_started", _debug_print.bind("BATTLE_STARTED"))
	connect_event("battle_ended", _debug_print.bind("BATTLE_ENDED"))
	
	# Turn flow
	connect_event("turn_started", _debug_print.bind("TURN_STARTED"))
	connect_event("turn_ended", _debug_print.bind("TURN_ENDED"))
	
	# Combat
	connect_event("attack_cast", _debug_print.bind("ATTACK_CAST"))
	connect_event("unit_died", _debug_print.bind("UNIT_DIED"))
	connect_event("level_up", _debug_print.bind("LEVEL_UP"))
	
	# Bond system
	connect_event("bond_interaction_attempted", _debug_print.bind("BOND_INTERACTION"))
	connect_event("bond_interaction_blocked", _debug_print.bind("BOND_BLOCKED"))
	connect_event("sexual_compatibility_checked", _debug_print.bind("SEXUAL_COMPATIBILITY"))
	
	print("🐛 EventBus: Basic debug listeners connected (%d signals)" % _connected_signals.size())

func connect_globalgamestate_debug_listeners():
	"""Connect debug listeners specifically for GlobalGameState integration"""
	if not _debug_enabled:
		return
	
	# GlobalGameState specific events
	connect_event("battle_state_changed", _debug_print.bind("BATTLE_STATE_CHANGED"))
	connect_event("army_composition_changed", _debug_print.bind("ARMY_COMPOSITION_CHANGED"))
	connect_event("recruitment_stats_changed", _debug_print.bind("RECRUITMENT_STATS_CHANGED"))
	
	# Enhanced unit events
	connect_event("unit_recruitment_requested", _debug_print.bind("UNIT_RECRUITMENT_REQUESTED"))
	connect_event("unit_recruitment_confirmed", _debug_print.bind("UNIT_RECRUITMENT_CONFIRMED"))
	connect_event("unit_deployment_status_changed", _debug_print.bind("UNIT_DEPLOYMENT_STATUS_CHANGED"))
	
	# Story progression
	connect_event("story_progression_updated", _debug_print.bind("STORY_PROGRESSION_UPDATED"))
	connect_event("chapter_transition_started", _debug_print.bind("CHAPTER_TRANSITION_STARTED"))
	connect_event("chapter_transition_completed", _debug_print.bind("CHAPTER_TRANSITION_COMPLETED"))
	
	# System sync
	connect_event("systems_sync_requested", _debug_print.bind("SYSTEMS_SYNC_REQUESTED"))
	connect_event("system_state_changed", _debug_print.bind("SYSTEM_STATE_CHANGED"))
	
	print("🐛 EventBus: GlobalGameState debug listeners connected")

func connect_all_debug_listeners():
	"""Connect debug listeners for ALL EventBus signals"""
	if not _debug_enabled:
		return
	
	connect_debug_listeners()
	connect_globalgamestate_debug_listeners()
	
	# Additional comprehensive listeners
	_connect_comprehensive_listeners()
	
	print("🐛 EventBus: All debug listeners connected (%d total)" % _connected_signals.size())

func _connect_comprehensive_listeners():
	"""Connect listeners for additional signal categories"""
	# Equipment events
	connect_event("equipment_changed", _debug_print.bind("EQUIPMENT_CHANGED"))
	connect_event("equipment_locked", _debug_print.bind("EQUIPMENT_LOCKED"))
	
	# Pregnancy events
	connect_event("pregnancy_started", _debug_print.bind("PREGNANCY_STARTED"))
	connect_event("birth_occurred", _debug_print.bind("BIRTH_OCCURRED"))
	
	# Story events
	connect_event("story_flag_set", _debug_print.bind("STORY_FLAG_SET"))
	connect_event("chapter_changed", _debug_print.bind("CHAPTER_CHANGED"))
	
	# Map progression
	connect_event("map_completed", _debug_print.bind("MAP_COMPLETED"))
	connect_event("map_unlocked", _debug_print.bind("MAP_UNLOCKED"))

# ============================================================================
# DEBUG PRINTING AND LOGGING
# ============================================================================
func _debug_print(event_name: String, data = null):
	"""Internal debug print function with event tracking"""
	if not _debug_enabled:
		return
	
	# Update counters
	_event_counters[event_name] = _event_counters.get(event_name, 0) + 1
	
	# Add to history
	var event_record = {
		"event": event_name,
		"data": str(data),
		"timestamp": Time.get_unix_time_from_system(),
		"count": _event_counters[event_name]
	}
	_event_history.append(event_record)
	
	# Trim history if too large
	if _event_history.size() > _max_history_size:
		_event_history.pop_front()
	
	# Print the event
	print("[EventBus] %s: %s" % [event_name, str(data)])

func enable_debug_logging(enabled: bool = true):
	"""Enable or disable debug logging"""
	_debug_enabled = enabled
	print("🐛 EventBus: Debug logging %s" % ("enabled" if enabled else "disabled"))

func is_debug_enabled() -> bool:
	"""Check if debug logging is enabled"""
	return _debug_enabled

# ============================================================================
# EVENT STATISTICS AND ANALYSIS
# ============================================================================
func get_event_statistics() -> Dictionary:
	"""Get event firing statistics"""
	return {
		"total_events": _event_history.size(),
		"unique_events": _event_counters.size(),
		"event_counters": _event_counters.duplicate(),
		"connected_signals": _connected_signals.size(),
		"history_size": _event_history.size()
	}

func get_event_history(limit: int = 50) -> Array[Dictionary]:
	"""Get recent event history"""
	var start_index = max(0, _event_history.size() - limit)
	return _event_history.slice(start_index)

func get_most_frequent_events(limit: int = 10) -> Array[Dictionary]:
	"""Get most frequently fired events"""
	var sorted_events: Array[Dictionary] = []
	
	for event_name in _event_counters:
		sorted_events.append({
			"event": event_name,
			"count": _event_counters[event_name]
		})
	
	# Sort by count (descending)
	sorted_events.sort_custom(func(a, b): return a.count > b.count)
	
	return sorted_events.slice(0, min(limit, sorted_events.size()))

func print_event_statistics():
	"""Print detailed event statistics"""
	if not _debug_enabled:
		print("🐛 EventBus: Debug not enabled")
		return
	
	print("=== EVENTBUS DEBUG STATISTICS ===")
	print("Total Events Fired: %d" % _event_history.size())
	print("Unique Event Types: %d" % _event_counters.size())
	print("Connected Signals: %d" % _connected_signals.size())
	
	print("\nMost Frequent Events:")
	var frequent = get_most_frequent_events(5)
	for i in range(frequent.size()):
		var event_data = frequent[i]
		print("  %d. %s (%d times)" % [i + 1, event_data.event, event_data.count])
	
	print("\nRecent Events:")
	var recent = get_event_history(5)
	for event_record in recent:
		print("  %s: %s" % [event_record.event, event_record.data])
	
	print("================================")

# ============================================================================
# EVENT FILTERING AND MONITORING
# ============================================================================
func start_event_monitoring(event_filter: Array[String] = []):
	"""Start monitoring specific events"""
	if event_filter.is_empty():
		print("🔍 EventBus: Monitoring all events")
		connect_all_debug_listeners()
	else:
		print("🔍 EventBus: Monitoring events: %s" % event_filter)
		for event_name in event_filter:
			connect_event(event_name, _debug_print.bind(event_name.to_upper()))

func stop_event_monitoring():
	"""Stop all event monitoring"""
	_event_counters.clear()
	_event_history.clear()
	print("🔍 EventBus: Event monitoring stopped")

func clear_debug_data():
	"""Clear all debug data"""
	_event_counters.clear()
	_event_history.clear()
	print("🗑️ EventBus: Debug data cleared")

# ============================================================================
# EVENT VALIDATION AND TESTING
# ============================================================================
func validate_signal_exists(signal_name: String) -> bool:
	"""Validate that a signal exists on EventBus"""
	return event_bus.has_signal(signal_name)

func validate_all_signals(expected_signals: Array[String]) -> Dictionary:
	"""Validate that all expected signals exist"""
	var results = {
		"valid": [],
		"missing": [],
		"total_expected": expected_signals.size()
	}
	
	for signal_name in expected_signals:
		if validate_signal_exists(signal_name):
			results.valid.append(signal_name)
		else:
			results.missing.append(signal_name)
	
	return results

func test_signal_emission(signal_name: String, test_data = null) -> bool:
	"""Test signal emission (for debugging)"""
	if not validate_signal_exists(signal_name):
		print("❌ EventBus: Cannot test signal '%s' - does not exist" % signal_name)
		return false
	
	var signal_obj = event_bus.get(signal_name)
	if signal_obj == null:
		print("❌ EventBus: Failed to get signal object '%s'" % signal_name)
		return false
	
	# Emit the signal - Godot handles errors internally
	if test_data != null:
		signal_obj.emit(test_data)
	else:
		signal_obj.emit()
	
	print("✅ EventBus: Signal '%s' emitted successfully" % signal_name)
	return true

func run_signal_validation_test() -> bool:
	"""Run comprehensive signal validation test"""
	print("🧪 EventBus: Running signal validation test...")
	
	var core_signals = [
		"unit_died", "unit_recruited", "battle_started", "battle_ended",
		"deployment_confirmed", "bond_interaction_attempted", "level_up"
	]
	
	var results = validate_all_signals(core_signals)
	var success = results.missing.size() == 0
	
	print("✅ EventBus: Signal validation - %d/%d valid" % [results.valid.size(), results.total_expected])
	
	if results.missing.size() > 0:
		print("❌ Missing signals: %s" % results.missing)
	
	return success

# ============================================================================
# PERFORMANCE MONITORING
# ============================================================================
func start_performance_monitoring():
	"""Start monitoring EventBus performance"""
	if not _debug_enabled:
		return
	
	print("📊 EventBus: Performance monitoring started")
	# Could add timing information to event records

func get_performance_summary() -> Dictionary:
	"""Get performance summary"""
	var recent_events = get_event_history(100)
	if recent_events.is_empty():
		return {"events_per_second": 0.0, "total_events": 0}
	
	var oldest_time = recent_events[0].timestamp
	var newest_time = recent_events[-1].timestamp
	var time_span = newest_time - oldest_time
	
	if time_span <= 0:
		return {"events_per_second": 0.0, "total_events": recent_events.size()}
	
	return {
		"events_per_second": recent_events.size() / time_span,
		"total_events": _event_history.size(),
		"time_span": time_span
	}

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================
func export_debug_data() -> Dictionary:
	"""Export all debug data for external analysis"""
	return {
		"statistics": get_event_statistics(),
		"history": _event_history.duplicate(),
		"connected_signals": _connected_signals.duplicate(),
		"debug_enabled": _debug_enabled,
		"export_time": Time.get_unix_time_from_system()
	}

func import_debug_data(data: Dictionary) -> bool:
	"""Import debug data (for testing or analysis)"""
	if not data.has("statistics") or not data.has("history"):
		return false
	
	_event_counters = data.statistics.get("event_counters", {})
	_event_history = data.get("history", [])
	
	print("📥 EventBus: Debug data imported (%d events)" % _event_history.size())
	return true
