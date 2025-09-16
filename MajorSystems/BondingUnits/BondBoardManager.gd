# ============================================================================
# BondDataStorage - Pure Bond Data Storage (Autoload)
# ============================================================================
# Role: Pure data storage with no validation or business logic
# Purpose: Store and retrieve bond scores/levels with convenience methods
# Architecture: Simple key-value storage with level calculation utilities
# ============================================================================

extends Node
# Autoload: BondDataStorage

# ============================================================================
# CONSTANTS
# ============================================================================
const BOND_LEVEL_THRESHOLDS = [
	0.0,   # Level 0: 0.0+
	0.5,   # Level 1: 0.5+
	1.5,   # Level 2: 1.5+
	3.0,   # Level 3: 3.0+
	5.0,   # Level 4: 5.0+ (sexual content unlocked)
	8.0,   # Level 5: 8.0+ (locked/bonded pair)
]

const MAX_BOND_LEVEL = 5
const MIN_BOND_SCORE = 0.0
const MAX_BOND_SCORE = 15.0
const SEXUAL_UNLOCK_LEVEL = 4
const LOCKED_BOND_LEVEL = 5

# ============================================================================
# PURE DATA STORAGE
# ============================================================================
var bond_storage: Dictionary = {}  # unit_id_a:unit_id_b -> bond_data

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("BondDataStorage: Pure data storage initialized")

# ============================================================================
# CORE DATA OPERATIONS - NO VALIDATION
# ============================================================================
func get_bond_score(unit_a: String, unit_b: String) -> float:
	"""Get bond score between units (returns 0.0 if not found)"""
	var bond_key = _get_bond_key(unit_a, unit_b)
	var bond_data = bond_storage.get(bond_key, _create_default_bond_data())
	return bond_data.score

func set_bond_score(unit_a: String, unit_b: String, score: float) -> Dictionary:
	"""Set bond score and return change details"""
	var clamped_score = clamp(score, MIN_BOND_SCORE, MAX_BOND_SCORE)
	var bond_key = _get_bond_key(unit_a, unit_b)
	var bond_data = bond_storage.get(bond_key, _create_default_bond_data())
	
	# Store old values
	var old_score = bond_data.score
	var old_level = calculate_level_from_score(old_score)
	
	# Update score
	bond_data.score = clamped_score
	bond_data.last_modified = Time.get_unix_time_from_system()
	bond_storage[bond_key] = bond_data
	
	# Calculate new values
	var new_level = calculate_level_from_score(clamped_score)
	
	return {
		"success": true,
		"old_score": old_score,
		"new_score": clamped_score,
		"old_level": old_level,
		"new_level": new_level,
		"level_changed": old_level != new_level
	}

func apply_bond_change(unit_a: String, unit_b: String, change: float) -> Dictionary:
	"""Apply change to existing bond score"""
	var current_score = get_bond_score(unit_a, unit_b)
	var new_score = current_score + change
	return set_bond_score(unit_a, unit_b, new_score)

# ============================================================================
# CONVENIENCE ACCESSORS
# ============================================================================
func get_bond_level(unit_a: String, unit_b: String) -> int:
	"""Get bond level between units"""
	var score = get_bond_score(unit_a, unit_b)
	return calculate_level_from_score(score)

func bond_exists(unit_a: String, unit_b: String) -> bool:
	"""Check if bond data exists"""
	var bond_key = _get_bond_key(unit_a, unit_b)
	return bond_storage.has(bond_key)

func get_bond_data(unit_a: String, unit_b: String) -> Dictionary:
	"""Get full bond data structure"""
	var bond_key = _get_bond_key(unit_a, unit_b)
	return bond_storage.get(bond_key, _create_default_bond_data()).duplicate()

# ============================================================================
# QUERY METHODS
# ============================================================================
func get_all_bonds_for_unit(unit_id: String) -> Array[Dictionary]:
	"""Get all bonds involving a specific unit"""
	var bonds: Array[Dictionary] = []
	
	for bond_key in bond_storage:
		var parts = bond_key.split(":")
		if parts.size() != 2:
			continue
		
		var unit_a = parts[0]
		var unit_b = parts[1]
		
		if unit_a == unit_id or unit_b == unit_id:
			var other_unit = unit_b if unit_a == unit_id else unit_a
			var bond_data = bond_storage[bond_key]
			
			bonds.append({
				"other_unit": other_unit,
				"score": bond_data.score,
				"level": calculate_level_from_score(bond_data.score),
				"last_modified": bond_data.last_modified
			})
	
	# Sort by score (highest first)
	bonds.sort_custom(func(a, b): return a.score > b.score)
	return bonds

func get_bonds_by_level(target_level: int) -> Array[Dictionary]:
	"""Get all bonds at specific level"""
	var bonds: Array[Dictionary] = []
	
	for bond_key in bond_storage:
		var bond_data = bond_storage[bond_key]
		var level = calculate_level_from_score(bond_data.score)
		
		if level == target_level:
			var parts = bond_key.split(":")
			if parts.size() == 2:
				bonds.append({
					"unit_a": parts[0],
					"unit_b": parts[1],
					"score": bond_data.score,
					"level": level,
					"last_modified": bond_data.last_modified
				})
	
	return bonds

func get_all_bonds() -> Dictionary:
	"""Get all bond data"""
	return bond_storage.duplicate()

# ============================================================================
# DATA MANAGEMENT
# ============================================================================
func remove_bond(unit_a: String, unit_b: String) -> bool:
	"""Remove specific bond"""
	var bond_key = _get_bond_key(unit_a, unit_b)
	if bond_storage.has(bond_key):
		bond_storage.erase(bond_key)
		return true
	return false

func remove_unit_bonds(unit_id: String) -> int:
	"""Remove all bonds involving a specific unit"""
	var removed_count = 0
	var keys_to_remove: Array[String] = []
	
	for bond_key in bond_storage:
		var parts = bond_key.split(":")
		if parts.size() == 2 and (parts[0] == unit_id or parts[1] == unit_id):
			keys_to_remove.append(bond_key)
	
	for key in keys_to_remove:
		bond_storage.erase(key)
		removed_count += 1
	
	return removed_count

func clear_all_bonds() -> void:
	"""Clear all bond data"""
	bond_storage.clear()

func get_bond_count() -> int:
	"""Get total number of bonds"""
	return bond_storage.size()

# ============================================================================
# UTILITY METHODS
# ============================================================================
func calculate_level_from_score(score: float) -> int:
	"""Calculate bond level from score using thresholds"""
	for level in range(BOND_LEVEL_THRESHOLDS.size() - 1, -1, -1):
		if score >= BOND_LEVEL_THRESHOLDS[level]:
			return level
	return 0

func get_level_threshold(level: int) -> float:
	"""Get score threshold for specific level"""
	if level >= 0 and level < BOND_LEVEL_THRESHOLDS.size():
		return BOND_LEVEL_THRESHOLDS[level]
	return MAX_BOND_SCORE

func is_sexual_level(level: int) -> bool:
	"""Check if level unlocks sexual content"""
	return level >= SEXUAL_UNLOCK_LEVEL

func is_bonded_level(level: int) -> bool:
	"""Check if level represents bonded pair"""
	return level >= LOCKED_BOND_LEVEL

# ============================================================================
# INTERNAL HELPERS
# ============================================================================
func _get_bond_key(unit_a: String, unit_b: String) -> String:
	"""Generate consistent bond key for unit pair"""
	if unit_a < unit_b:
		return "%s:%s" % [unit_a, unit_b]
	else:
		return "%s:%s" % [unit_b, unit_a]

func _create_default_bond_data() -> Dictionary:
	"""Create default bond data structure"""
	return {
		"score": MIN_BOND_SCORE,
		"last_modified": Time.get_unix_time_from_system(),
		"created": Time.get_unix_time_from_system()
	}

# ============================================================================
# SAVE/LOAD SYSTEM
# ============================================================================
func save_bonds() -> Dictionary:
	"""Save all bond data"""
	return {
		"version": 3,
		"timestamp": Time.get_unix_time_from_system(),
		"bond_count": bond_storage.size(),
		"bonds": bond_storage.duplicate(true)
	}

func load_bonds(save_data: Dictionary) -> bool:
	"""Load bond data from save"""
	if not save_data.has("bonds"):
		return false
	
	var loaded_bonds = save_data["bonds"]
	if loaded_bonds is Dictionary:
		bond_storage = loaded_bonds.duplicate(true)
		_validate_loaded_data()
		return true
	
	return false

func _validate_loaded_data() -> void:
	"""Clean up any malformed data"""
	var invalid_keys: Array[String] = []
	
	for bond_key in bond_storage:
		var bond_data = bond_storage[bond_key]
		
		# Validate key format
		var parts = bond_key.split(":")
		if parts.size() != 2:
			invalid_keys.append(bond_key)
			continue
		
		# Validate data structure
		if not bond_data is Dictionary:
			invalid_keys.append(bond_key)
			continue
		
		# Ensure required fields
		if not bond_data.has("score"):
			bond_data["score"] = MIN_BOND_SCORE
		
		if not bond_data.has("last_modified"):
			bond_data["last_modified"] = Time.get_unix_time_from_system()
		
		if not bond_data.has("created"):
			bond_data["created"] = bond_data["last_modified"]
		
		# Clamp score
		bond_data["score"] = clamp(bond_data["score"], MIN_BOND_SCORE, MAX_BOND_SCORE)
	
	# Remove invalid entries
	for invalid_key in invalid_keys:
		bond_storage.erase(invalid_key)

# ============================================================================
# DEBUG AND STATISTICS
# ============================================================================
func get_storage_stats() -> Dictionary:
	"""Get storage statistics"""
	var level_counts = [0, 0, 0, 0, 0, 0]
	var total_score = 0.0
	
	for bond_data in bond_storage.values():
		var level = calculate_level_from_score(bond_data.score)
		level_counts[level] += 1
		total_score += bond_data.score
	
	return {
		"total_bonds": bond_storage.size(),
		"bonds_by_level": level_counts,
		"average_score": total_score / max(bond_storage.size(), 1),
		"sexual_relationships": level_counts[4] + level_counts[5] if level_counts.size() > 5 else 0,
		"bonded_pairs": level_counts[5] if level_counts.size() > 5 else 0
	}
