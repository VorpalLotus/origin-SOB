# =============================================================================
# 🎭 UNIT STATUS COMPONENT - Pure status data container
# =============================================================================
class_name UnitStatusComponent
extends RefCounted

var active_statuses: Dictionary = {}  # status_id -> {duration: int, stacks: int, source: String, applied_turn: int}
var immunities: Array[String] = []
var resistances: Dictionary = {}  # status_type -> resistance_percentage
var status_history: Array[Dictionary] = []
var max_stacks_per_status: Dictionary = {}
var unit_id: String = ""

signal status_applied(status_id: String, duration: int, stacks: int)
signal status_removed(status_id: String, reason: String)
signal status_expired(status_id: String)

# =============================================================================
# STATUS MANAGEMENT
# =============================================================================
func add_status(status_id: String, duration: int, stacks: int = 1, source: String = "", current_turn: int = 0) -> bool:
	if immunities.has(status_id):
		return false
	
	var resistance = resistances.get(status_id, 0.0)
	duration = int(duration * (1.0 - resistance))
	
	if duration <= 0:
		return false
	
	if active_statuses.has(status_id):
		var current = active_statuses[status_id]
		var max_stacks = max_stacks_per_status.get(status_id, 999)
		current.stacks = min(current.stacks + stacks, max_stacks)
		current.duration = max(current.duration, duration)
	else:
		active_statuses[status_id] = {
			"duration": duration,
			"stacks": stacks,
			"source": source,
			"applied_turn": current_turn
		}
	
	status_history.append({
		"action": "applied",
		"status_id": status_id,
		"duration": duration,
		"stacks": stacks,
		"source": source,
		"turn": current_turn
	})
	
	status_applied.emit(status_id, duration, stacks)
	return true

func remove_status(status_id: String, reason: String = "manual", current_turn: int = 0) -> bool:
	if not active_statuses.has(status_id):
		return false
	
	active_statuses.erase(status_id)
	
	status_history.append({
		"action": "removed",
		"status_id": status_id,
		"reason": reason,
		"turn": current_turn
	})
	
	status_removed.emit(status_id, reason)
	return true

func tick_status_durations(current_turn: int = 0) -> Array[String]:
	var expired_statuses: Array[String] = []  # Fix: Explicitly type the array
	
	for status_id in active_statuses.keys():
		var status_data = active_statuses[status_id]
		status_data.duration -= 1
		
		if status_data.duration <= 0:
			expired_statuses.append(status_id)
	
	for status_id in expired_statuses:
		remove_status(status_id, "expired", current_turn)
		status_expired.emit(status_id)
	
	return expired_statuses
# =============================================================================
# BASIC STATUS QUERIES - Only what the component directly stores
# =============================================================================
func has_status(status_id: String) -> bool:
	return active_statuses.has(status_id)

func get_status_stacks(status_id: String) -> int:
	return active_statuses.get(status_id, {}).get("stacks", 0)

func get_status_duration(status_id: String) -> int:
	return active_statuses.get(status_id, {}).get("duration", 0)

func get_status_source(status_id: String) -> String:
	return active_statuses.get(status_id, {}).get("source", "")

func get_status_applied_turn(status_id: String) -> int:
	return active_statuses.get(status_id, {}).get("applied_turn", 0)

func get_all_active_statuses() -> Dictionary:
	return active_statuses.duplicate()

func get_active_status_ids() -> Array[String]:
	var ids: Array[String] = []
	for key in active_statuses.keys():
		ids.append(key)
	return ids

func get_active_status_count() -> int:
	return active_statuses.size()

func has_any_active_statuses() -> bool:
	return active_statuses.size() > 0

# =============================================================================
# IMMUNITY AND RESISTANCE MANAGEMENT
# =============================================================================
func add_immunity(status_id: String) -> void:
	if not immunities.has(status_id):
		immunities.append(status_id)

func remove_immunity(status_id: String) -> void:
	immunities.erase(status_id)

func has_immunity(status_id: String) -> bool:
	return immunities.has(status_id)

func get_all_immunities() -> Array[String]:
	return immunities.duplicate()

func add_resistance(status_id: String, percentage: float) -> void:
	resistances[status_id] = clamp(percentage, 0.0, 1.0)

func remove_resistance(status_id: String) -> void:
	resistances.erase(status_id)

func get_resistance(status_id: String) -> float:
	return resistances.get(status_id, 0.0)

func get_all_resistances() -> Dictionary:
	return resistances.duplicate()

func set_max_stacks(status_id: String, max_stacks: int) -> void:
	max_stacks_per_status[status_id] = max_stacks

func get_max_stacks(status_id: String) -> int:
	return max_stacks_per_status.get(status_id, 999)

func get_all_max_stack_rules() -> Dictionary:
	return max_stacks_per_status.duplicate()

# =============================================================================
# HISTORY AND TRACKING
# =============================================================================
func get_status_history() -> Array[Dictionary]:
	return status_history.duplicate()

func get_recent_history(count: int = 5) -> Array[Dictionary]:
	var start_index = max(0, status_history.size() - count)
	return status_history.slice(start_index)

func clear_history() -> void:
	status_history.clear()

func was_status_applied_this_turn(status_id: String, turn: int) -> bool:
	return get_status_applied_turn(status_id) == turn

func get_history_for_status(status_id: String) -> Array[Dictionary]:
	var filtered_history: Array[Dictionary] = []
	for entry in status_history:
		if entry.get("status_id", "") == status_id:
			filtered_history.append(entry)
	return filtered_history

# =============================================================================
# UTILITY METHODS
# =============================================================================
func clear_all_statuses(current_turn: int = 0) -> void:
	var all_ids = get_active_status_ids()
	for status_id in all_ids:
		remove_status(status_id, "cleared", current_turn)

func get_statuses_by_source(source: String) -> Array[String]:
	var matching: Array[String] = []
	for status_id in active_statuses.keys():
		if active_statuses[status_id].source == source:
			matching.append(status_id)
	return matching

func get_statuses_applied_on_turn(turn: int) -> Array[String]:
	var matching: Array[String] = []
	for status_id in active_statuses.keys():
		if active_statuses[status_id].applied_turn == turn:
			matching.append(status_id)
	return matching

func get_statuses_expiring_in_turns(turns: int) -> Array[String]:
	var expiring: Array[String] = []
	for status_id in active_statuses.keys():
		if active_statuses[status_id].duration <= turns:
			expiring.append(status_id)
	return expiring

# =============================================================================
# SERIALIZATION
# =============================================================================
func serialize() -> Dictionary:
	return {
		"active_statuses": active_statuses,
		"immunities": immunities,
		"resistances": resistances,
		"status_history": status_history,
		"max_stacks_per_status": max_stacks_per_status,
		"unit_id": unit_id
	}

func deserialize(data: Dictionary) -> void:
	active_statuses = data.get("active_statuses", {})
	immunities = data.get("immunities", [])
	resistances = data.get("resistances", {})
	status_history = data.get("status_history", [])
	max_stacks_per_status = data.get("max_stacks_per_status", {})
	unit_id = data.get("unit_id", "")

# =============================================================================
# DEBUG AND INSPECTION
# =============================================================================
func get_component_summary() -> Dictionary:
	return {
		"unit_id": unit_id,
		"active_status_count": get_active_status_count(),
		"active_status_ids": get_active_status_ids(),
		"immunity_count": immunities.size(),
		"resistance_count": resistances.size(),
		"history_entries": status_history.size()
	}

func print_status_summary() -> void:
	print("=== Unit Status Component Summary ===")
	print("Unit ID: ", unit_id)
	print("Active Statuses: ", get_active_status_count())
	for status_id in get_active_status_ids():
		var data = active_statuses[status_id]
		print("  - %s: %d turns, %d stacks (from %s)" % [status_id, data.duration, data.stacks, data.source])
	print("Immunities: ", immunities)
	print("Resistances: ", resistances)
