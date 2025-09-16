# ============================================================================
# ValidationService - CLEANED UP - Focus on Placement Validation Only
# ============================================================================
# Role: Foundation utility for tile placement validation
# Dependencies: UnitRegistry, TileManager (only what's needed for placement)

extends Node
class_name ValidationService

# ============================================================================
# INJECTED DEPENDENCIES - SIMPLIFIED
# ============================================================================
var unit_registry: Node
var tile_manager: Node  
var dependencies_ready: bool = false

# ============================================================================
# DEPENDENCY INJECTION - SIMPLIFIED
# ============================================================================

func inject_dependencies(deps: Array):
	"""Inject core dependencies for placement validation"""
	print("🔧 ValidationService: inject_dependencies called with %d dependencies" % deps.size())
	
	if deps.size() >= 2:
		unit_registry = deps[0]
		tile_manager = deps[1]
		dependencies_ready = true
		print("✅ ValidationService: Core dependencies injected (UnitRegistry, TileManager)")
	else:
		push_error("ValidationService: Expected UnitRegistry and TileManager, got %d dependencies" % deps.size())

# ============================================================================
# CORE PURPOSE: PLACEMENT VALIDATION
# ============================================================================

func validate_placement(center: Vector2i, unit_size: int = 1, ignore_units: Array[Vector2i] = []) -> Dictionary:
	"""Comprehensive placement validation with detailed results"""
	if not dependencies_ready:
		return _create_error_result("ValidationService not ready")
	
	var footprint = _get_footprint_tiles(center, unit_size)
	if footprint.is_empty():
		return _create_error_result("Invalid footprint size")
	
	var invalid_tiles: Array[Vector2i] = []
	var validation_details: Array[Dictionary] = []
	
	for tile in footprint:
		var tile_result = _validate_single_tile(tile, ignore_units)
		if not tile_result.is_valid:
			invalid_tiles.append(tile)
			validation_details.append(tile_result)
	
	var is_valid = invalid_tiles.is_empty()
	return {
		"is_valid": is_valid,
		"invalid_tiles": invalid_tiles,
		"details": validation_details,
		"message": "Placement valid" if is_valid else "Placement blocked",
		"footprint": footprint
	}

func is_valid_placement(center: Vector2i, unit_size: int = 1, ignore_units: Array[Vector2i] = []) -> bool:
	"""Quick placement validation check"""
	var result = validate_placement(center, unit_size, ignore_units)
	return result.get("is_valid", false)

func find_valid_placement_near(target: Vector2i, unit_size: int = 1, max_radius: int = 10) -> Vector2i:
	"""Find nearest valid placement position"""
	if is_valid_placement(target, unit_size):
		return target
	
	for radius in range(1, max_radius + 1):
		for x in range(target.x - radius, target.x + radius + 1):
			for y in range(target.y - radius, target.y + radius + 1):
				var test_pos = Vector2i(x, y)
				if is_valid_placement(test_pos, unit_size):
					return test_pos
	
	return Vector2i(-1, -1)  # No valid position found

# ============================================================================
# MINIMAL SYSTEM CHECKS - SIMPLIFIED
# ============================================================================

func basic_systems_ready() -> bool:
	"""Simple check that core placement systems are available"""
	return dependencies_ready and tile_manager != null and unit_registry != null

# ============================================================================
# PRIVATE HELPER METHODS - KEEP THESE (Core to placement)
# ============================================================================

func _validate_single_tile(tile: Vector2i, ignore_units: Array[Vector2i] = []) -> Dictionary:
	"""Validate single tile for placement"""
	# Check bounds
	if not tile_manager or not tile_manager.has_method("is_valid_coordinate"):
		return {"is_valid": false, "reason": "Cannot check tile bounds"}
	
	if not tile_manager.is_valid_coordinate(tile):
		return {"is_valid": false, "reason": "Tile out of bounds"}
	
	# Get tile data
	var tile_obj = tile_manager.get_tile(tile)
	if not tile_obj:
		return {"is_valid": false, "reason": "No tile data"}
	
	# Check if blocked
	if tile_obj.has_method("is_blocked") and tile_obj.is_blocked():
		return {"is_valid": false, "reason": "Tile blocked"}
	
	# Check for units (unless ignored)
	if tile_obj.has_method("has_unit") and tile_obj.has_unit() and not ignore_units.has(tile):
		return {"is_valid": false, "reason": "Tile occupied by unit"}
	
	return {"is_valid": true, "reason": "Valid"}

func _get_footprint_tiles(center: Vector2i, unit_size: int) -> Array[Vector2i]:
	"""Get footprint tiles for unit placement"""
	if tile_manager and tile_manager.has_method("get_footprint_tiles"):
		return tile_manager.get_footprint_tiles(center, Vector2i(unit_size, unit_size))
	
	# Fallback
	var tiles: Array[Vector2i] = []
	for x in range(unit_size):
		for y in range(unit_size):
			tiles.append(center + Vector2i(x, y))
	return tiles

func _create_error_result(message: String) -> Dictionary:
	"""Create standardized error result"""
	return {
		"is_valid": false,
		"message": message,
		"error": message
	}

# ============================================================================
# MINIMAL DEBUG - SIMPLIFIED
# ============================================================================

func get_status() -> String:
	"""Simple status check"""
	if not dependencies_ready:
		return "dependencies_not_ready"
	if not tile_manager:
		return "missing_tile_manager"
	if not unit_registry:
		return "missing_unit_registry"
	return "ready"

func get_debug_info() -> Dictionary:
	"""Minimal debug information"""
	return {
		"dependencies_ready": dependencies_ready,
		"has_unit_registry": unit_registry != null,
		"has_tile_manager": tile_manager != null,
		"status": get_status()
	}
