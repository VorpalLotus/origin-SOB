# ============================================================================
# BondLogicManager - Bond Business Logic & Event Processing
# ============================================================================
# Role: Handles bond logic, validation, events, and milestone detection
# Purpose: Business logic layer between systems and pure data storage
# Architecture: Coordinates with BondDataStorage and emits EventBus signals
# ============================================================================

extends Node
class_name BondLogicManager

# ============================================================================
# SIGNALS
# ============================================================================
signal bond_changed(unit_a: String, unit_b: String, old_score: float, new_score: float, old_level: int, new_level: int)
signal bond_milestone_reached(unit_a: String, unit_b: String, milestone_type: String, level: int)
signal sexual_content_unlocked(unit_a: String, unit_b: String)
signal bonded_pair_formed(unit_a: String, unit_b: String)

# ============================================================================
# DEPENDENCIES
# ============================================================================
var bond_storage: Node  # BondDataStorage autoload reference

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	_connect_to_event_bus()
	print("BondLogicManager: Business logic layer initialized")

func _connect_to_event_bus():
	"""Connect to EventBus for automatic processing"""
	if EventBus and EventBus.has_signal("bond_increased"):
		EventBus.bond_increased.connect(_on_bond_increase_requested)
		print("BondLogicManager: Connected to EventBus bond_increased signal")

# ============================================================================
# MAIN BOND PROCESSING API
# ============================================================================
func process_bond_change(source_id: String, target_id: String, change_amount: float, reason: String = "unknown") -> Dictionary:
	"""Process bond change with full validation and milestone detection"""
	print("BondLogicManager: Processing bond change %s -> %s: %.2f (%s)" % [source_id, target_id, change_amount, reason])
	
	# Validate units
	if not _validate_bond_participants(source_id, target_id):
		return _create_failure_result(source_id, target_id, "invalid_participants")
	
	# Apply change through storage
	var result = bond_storage.apply_bond_change(source_id, target_id, change_amount)
	
	if result.success:
		# Emit our own signals
		bond_changed.emit(source_id, target_id, result.old_score, result.new_score, result.old_level, result.new_level)
		
		# Check for milestones
		if result.level_changed:
			_check_and_emit_milestones(source_id, target_id, result.old_level, result.new_level)
		
		# Emit EventBus signals for other systems
		_emit_event_bus_signals(source_id, target_id, result, reason)
		
		print("BondLogicManager: Successfully processed bond change - new score: %.2f (level %d)" % [result.new_score, result.new_level])
	
	return result

func set_bond_level(source_id: String, target_id: String, target_level: int, reason: String = "manual") -> Dictionary:
	"""Set bond to specific level with validation"""
	if not _validate_bond_participants(source_id, target_id):
		return _create_failure_result(source_id, target_id, "invalid_participants")
	
	var required_score = bond_storage.get_level_threshold(target_level)
	var result = bond_storage.set_bond_score(source_id, target_id, required_score)
	
	if result.success and result.level_changed:
		_check_and_emit_milestones(source_id, target_id, result.old_level, result.new_level)
		_emit_event_bus_signals(source_id, target_id, result, reason)
	
	return result

# ============================================================================
# MILESTONE DETECTION AND EVENTS
# ============================================================================
func _check_and_emit_milestones(unit_a: String, unit_b: String, old_level: int, new_level: int):
	"""Check for milestone events and emit appropriate signals"""
	
	# First interaction milestone (0 -> 1+)
	if old_level == 0 and new_level >= 1:
		bond_milestone_reached.emit(unit_a, unit_b, "first_interaction", new_level)
		
		# EventBus first interaction bonus
		if EventBus and EventBus.has_signal("first_interaction_bonus_applied"):
			EventBus.first_interaction_bonus_applied.emit(unit_a, unit_b, 0.1)
		
		print("BondLogicManager: First interaction milestone - %s <-> %s" % [unit_a, unit_b])
	
	# Sexual content unlock (3 -> 4+)
	if old_level < bond_storage.SEXUAL_UNLOCK_LEVEL and new_level >= bond_storage.SEXUAL_UNLOCK_LEVEL:
		sexual_content_unlocked.emit(unit_a, unit_b)
		bond_milestone_reached.emit(unit_a, unit_b, "sexual_unlocked", new_level)
		
		# EventBus bonded unit unlock
		if EventBus and EventBus.has_signal("bonded_unit_unlocked"):
			EventBus.bonded_unit_unlocked.emit(unit_a, [unit_b])
		
		print("BondLogicManager: Sexual content unlocked - %s <-> %s" % [unit_a, unit_b])
	
	# Bonded pair formation (4 -> 5)
	if old_level < bond_storage.LOCKED_BOND_LEVEL and new_level >= bond_storage.LOCKED_BOND_LEVEL:
		bonded_pair_formed.emit(unit_a, unit_b)
		bond_milestone_reached.emit(unit_a, unit_b, "bonded_pair", new_level)
		
		# EventBus bonded pair
		if EventBus and EventBus.has_signal("bonded_unit_unlocked"):
			EventBus.bonded_unit_unlocked.emit("%s_x_%s" % [unit_a, unit_b], [unit_a, unit_b])
		
		print("BondLogicManager: Bonded pair formed - %s <-> %s" % [unit_a, unit_b])

func _emit_event_bus_signals(unit_a: String, unit_b: String, result: Dictionary, reason: String):
	"""Emit EventBus signals for other systems"""
	if not EventBus:
		return
	
	# Score change signal
	if abs(result.old_score - result.new_score) > 0.01:
		if EventBus.has_signal("unit_bond_score_changed"):
			EventBus.unit_bond_score_changed.emit(unit_a, unit_b, result.new_score)
	
	# Level change signals
	if result.level_changed:
		if result.new_level > result.old_level and EventBus.has_signal("unit_bond_level_up"):
			EventBus.unit_bond_level_up.emit(unit_a, unit_b, result.new_level, result.old_level)
		elif result.new_level < result.old_level and EventBus.has_signal("unit_bond_level_down"):
			EventBus.unit_bond_level_down.emit(unit_a, unit_b, result.new_level, result.old_level)

# ============================================================================
# VALIDATION LOGIC
# ============================================================================
func _validate_bond_participants(unit_a: String, unit_b: String) -> bool:
	"""Validate that units can have bonds"""
	# Basic string validation
	if unit_a.is_empty() or unit_b.is_empty():
		return false
	
	# No self-bonding
	if unit_a == unit_b:
		return false
	
	# Context-aware unit existence check
	return _units_exist_in_current_context(unit_a, unit_b)

func _units_exist_in_current_context(unit_a: String, unit_b: String) -> bool:
	"""Check if units exist in ArmyManager (persistent data authority)"""
	# Always use ArmyManager as the source of truth for unit existence
	# since bonds are persistent data that affects the army roster
	if ArmyManager and ArmyManager.has_method("unit_exists"):
		return ArmyManager.unit_exists(unit_a) and ArmyManager.unit_exists(unit_b)
	
	# If ArmyManager not available, we cannot validate
	print("BondLogicManager: Warning - ArmyManager not available for unit validation")
	return false

# ============================================================================
# QUERY METHODS WITH VALIDATION
# ============================================================================
func get_bond_info(unit_a: String, unit_b: String) -> Dictionary:
	"""Get comprehensive bond information"""
	var score = bond_storage.get_bond_score(unit_a, unit_b)
	var level = bond_storage.get_bond_level(unit_a, unit_b)
	
	return {
		"unit_a": unit_a,
		"unit_b": unit_b,
		"score": score,
		"level": level,
		"sexual_unlocked": bond_storage.is_sexual_level(level),
		"is_bonded_pair": bond_storage.is_bonded_level(level),
		"next_threshold": bond_storage.get_level_threshold(level + 1),
		"progress_to_next": _calculate_progress_to_next_level(score, level)
	}

func _calculate_progress_to_next_level(current_score: float, current_level: int) -> float:
	"""Calculate progress to next level as percentage"""
	if current_level >= bond_storage.MAX_BOND_LEVEL:
		return 1.0
	
	var current_threshold = bond_storage.get_level_threshold(current_level)
	var next_threshold = bond_storage.get_level_threshold(current_level + 1)
	
	if next_threshold <= current_threshold:
		return 1.0
	
	return clamp((current_score - current_threshold) / (next_threshold - current_threshold), 0.0, 1.0)

func get_sexual_relationships() -> Array[Dictionary]:
	"""Get all units with sexual content unlocked"""
	return bond_storage.get_bonds_by_level(bond_storage.SEXUAL_UNLOCK_LEVEL) + \
		   bond_storage.get_bonds_by_level(bond_storage.LOCKED_BOND_LEVEL)

func get_bonded_pairs() -> Array[Dictionary]:
	"""Get all bonded pairs (level 5)"""
	return bond_storage.get_bonds_by_level(bond_storage.LOCKED_BOND_LEVEL)

# ============================================================================
# EVENT BUS INTEGRATION
# ============================================================================
func _on_bond_increase_requested(unit_a: String, unit_b: String, amount: float, source: String):
	"""Handle EventBus bond increase requests"""
	process_bond_change(unit_a, unit_b, amount, source)

# ============================================================================
# UNIT LIFECYCLE MANAGEMENT
# ============================================================================
func remove_unit_bonds(unit_id: String) -> int:
	"""Remove all bonds for a unit (called on unit destruction)"""
	var removed_count = bond_storage.remove_unit_bonds(unit_id)
	if removed_count > 0:
		print("BondLogicManager: Removed %d bonds for unit %s" % [removed_count, unit_id])
	return removed_count

# ============================================================================
# UTILITY METHODS
# ============================================================================
func _create_failure_result(unit_a: String, unit_b: String, reason: String) -> Dictionary:
	"""Create standardized failure result"""
	return {
		"success": false,
		"old_score": 0.0,
		"new_score": 0.0,
		"old_level": 0,
		"new_level": 0,
		"level_changed": false,
		"reason": reason,
		"unit_a": unit_a,
		"unit_b": unit_b
	}

# ============================================================================
# DEBUG AND TESTING
# ============================================================================
func debug_bond_system() -> void:
	"""Debug bond system status"""
	print("=== BOND LOGIC MANAGER DEBUG ===")
	print("Storage reference: %s" % (bond_storage != null))
	print("EventBus reference: %s" % (EventBus != null))
	
	if bond_storage:
		var stats = bond_storage.get_storage_stats()
		print("Total bonds: %d" % stats.total_bonds)
		print("Sexual relationships: %d" % stats.sexual_relationships)
		print("Bonded pairs: %d" % stats.bonded_pairs)
		print("Average score: %.2f" % stats.average_score)
	
	print("Validation context:")
	print("  BattleRegistry: %s" % (BattleRegistry != null))
	print("  ArmyManager: %s" % (ArmyManager != null))
	print("================================")

func force_emit_milestone_check(unit_a: String, unit_b: String):
	"""Force milestone check for testing"""
	var level = bond_storage.get_bond_level(unit_a, unit_b)
	_check_and_emit_milestones(unit_a, unit_b, max(0, level - 1), level)
