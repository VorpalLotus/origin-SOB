#@tool
## === SINGLETON: PlacementValidator.gd ===
## @role         Placement Logic Validator
## @purpose      Determines if units can be placed on tiles with detailed validation
## @singleton    true
## @depends_on   TileManager (for tile data and footprints)
## @emits        None (pure validation logic)
## @never_mods   Map state, unit positions, visuals, UI
## @testable     true
## @lazy_init    false
## @only_does:
##   - Validate tile passability for unit sizes
##   - Check for blocking units/items/terrain
##   - Return detailed placement failure reasons
##   - Support custom placement rules
## @never_does:
##   - Place or remove units
##   - Handle visuals or UI
##   - Track selected units or turns
##   - Modify any game state
#
#extends Node
#
## ============================================================================
## PLACEMENT VALIDATION RESULTS
## ============================================================================
#
#enum ValidationResult {
	#VALID,
	#INVALID_TILE_OUT_OF_BOUNDS,
	#INVALID_TILE_BLOCKED,
	#INVALID_TILE_OCCUPIED_BY_UNIT,
	#INVALID_TILE_OCCUPIED_BY_ITEM,
	#INVALID_TILE_IMPASSABLE_TERRAIN,
	#INVALID_TILE_ELEVATION_MISMATCH,
	#INVALID_TILE_CUSTOM_RULE_VIOLATION,
	#INVALID_FOOTPRINT_TOO_LARGE,
	#INVALID_PARTIAL_PLACEMENT
#}
#
## Custom placement rules that can be added at runtime
#var _custom_rules: Array[Callable] = []
#
## Validation settings
#var allow_partial_placements: bool = false
#var check_elevation: bool = true
#var max_elevation_difference: int = 1
#
## ============================================================================
## SINGLETON INITIALIZATION
## ============================================================================
#
#func _ready() -> void:
	#print("🧱 PlacementValidator singleton initialized")
	#_setup_default_rules()
#
## ============================================================================
## PRIMARY VALIDATION API
## ============================================================================
#
#func is_valid_placement(center: Vector2i, unit_size: int = 1, ignore_units: Array[Vector2i] = []) -> bool:
	#"""Check if a unit can be placed at the given center position"""
	#var result = validate_placement_detailed(center, unit_size, ignore_units)
	#return result.is_valid
#
#func validate_placement_detailed(center: Vector2i, unit_size: int = 1, ignore_units: Array[Vector2i] = []) -> Dictionary:
	#"""Perform detailed validation and return comprehensive results"""
	#var footprint := _get_footprint_tiles(center, unit_size)
	#
	#if footprint.is_empty():
		#return _create_result(false, ValidationResult.INVALID_FOOTPRINT_TOO_LARGE, "Invalid footprint size", [])
	#
	#var invalid_tiles: Array[Vector2i] = []
	#var validation_details: Array[Dictionary] = []
	#
	#for tile in footprint:
		#var tile_result = _validate_single_tile(tile, ignore_units)
		#if not tile_result.is_valid:
			#invalid_tiles.append(tile)
			#validation_details.append(tile_result)
	#
	## Check if placement is valid
	#var is_valid = invalid_tiles.is_empty()
	#if not is_valid and allow_partial_placements:
		## Allow partial placement if at least 50% of tiles are valid
		#var valid_ratio = float(footprint.size() - invalid_tiles.size()) / float(footprint.size())
		#is_valid = valid_ratio >= 0.5
	#
	#var primary_result = ValidationResult.VALID if is_valid else (
		#ValidationResult.INVALID_PARTIAL_PLACEMENT if not invalid_tiles.is_empty() else ValidationResult.INVALID_TILE_OUT_OF_BOUNDS
	#)
	#
	#return _create_result(is_valid, primary_result, _get_result_message(primary_result), invalid_tiles, validation_details)
#
#func get_invalid_tiles(center: Vector2i, unit_size: int = 1, ignore_units: Array[Vector2i] = []) -> Array[Vector2i]:
	#"""Get array of tiles that prevent valid placement"""
	#var footprint := _get_footprint_tiles(center, unit_size)
	#return footprint.filter(func(tile): return not _is_tile_valid(tile, ignore_units))
#
#func get_placement_score(center: Vector2i, unit_size: int = 1) -> float:
	#"""Get placement quality score (0.0 = invalid, 1.0 = perfect)"""
	#var footprint := _get_footprint_tiles(center, unit_size)
	#if footprint.is_empty():
		#return 0.0
	#
	#var valid_tiles = 0
	#var total_score = 0.0
	#
	#for tile in footprint:
		#var tile_score = _get_tile_placement_score(tile)
		#if tile_score > 0.0:
			#valid_tiles += 1
		#total_score += tile_score
	#
	#return total_score / float(footprint.size())
#
## ============================================================================
## PLACEMENT RULE MANAGEMENT
## ============================================================================
#
#func add_custom_rule(rule_callable: Callable, rule_name: String = "") -> void:
	#"""Add a custom placement validation rule"""
	#if not _custom_rules.has(rule_callable):
		#_custom_rules.append(rule_callable)
		#print("🔧 Added custom placement rule: %s" % rule_name if rule_name else "unnamed")
#
#func remove_custom_rule(rule_callable: Callable) -> bool:
	#"""Remove a custom placement validation rule"""
	#var index = _custom_rules.find(rule_callable)
	#if index >= 0:
		#_custom_rules.remove_at(index)
		#print("🔧 Removed custom placement rule")
		#return true
	#return false
#
#func clear_custom_rules() -> void:
	#"""Remove all custom placement rules"""
	#var count = _custom_rules.size()
	#_custom_rules.clear()
	#print("🔧 Cleared %d custom placement rules" % count)
#
## ============================================================================
## SPECIALIZED VALIDATION METHODS
## ============================================================================
#
#func can_place_unit_type(center: Vector2i, unit_type: String, unit_size: int = 1) -> bool:
	#"""Check placement for specific unit type with type-specific rules"""
	## Basic placement check first
	#if not is_valid_placement(center, unit_size):
		#return false
	#
	## Apply unit-type specific rules
	#match unit_type.to_lower():
		#"flying":
			#return _check_flying_unit_placement(center, unit_size)
		#"aquatic":
			#return _check_aquatic_unit_placement(center, unit_size)
		#"large_boss":
			#return _check_boss_placement(center, unit_size)
		#_:
			#return true
#
#func get_valid_placement_area(center: Vector2i, search_radius: int = 3, unit_size: int = 1) -> Array[Vector2i]:
	#"""Find all valid placement positions within radius of center"""
	#var valid_positions: Array[Vector2i] = []
	#
	#for x in range(center.x - search_radius, center.x + search_radius + 1):
		#for y in range(center.y - search_radius, center.y + search_radius + 1):
			#var test_pos = Vector2i(x, y)
			#if is_valid_placement(test_pos, unit_size):
				#valid_positions.append(test_pos)
	#
	#return valid_positions
#
#func find_nearest_valid_placement(target: Vector2i, unit_size: int = 1, max_search_radius: int = 10) -> Vector2i:
	#"""Find the nearest valid placement position to target"""
	## Check target position first
	#if is_valid_placement(target, unit_size):
		#return target
	#
	## Spiral search outward
	#for radius in range(1, max_search_radius + 1):
		#var valid_positions = get_valid_placement_area(target, radius, unit_size)
		#if not valid_positions.is_empty():
			## Return closest by Manhattan distance
			#valid_positions.sort_custom(func(a, b): 
				#return _manhattan_distance(target, a) < _manhattan_distance(target, b)
			#)
			#return valid_positions[0]
	#
	#return Vector2i(-1, -1)  # No valid position found
#
## ============================================================================
## CORE VALIDATION LOGIC
## ============================================================================
#
#func _validate_single_tile(tile: Vector2i, ignore_units: Array[Vector2i] = []) -> Dictionary:
	#"""Validate a single tile and return detailed result"""
	## Check bounds first
	#if not _is_tile_in_bounds(tile):
		#return _create_tile_result(false, ValidationResult.INVALID_TILE_OUT_OF_BOUNDS, "Tile out of bounds")
	#
	## Get tile data
	#var tile_data = _get_tile_data(tile)
	#if not tile_data:
		#return _create_tile_result(false, ValidationResult.INVALID_TILE_OUT_OF_BOUNDS, "No tile data available")
	#
	## Check if tile is blocked
	#if tile_data.get("blocked", false):
		#return _create_tile_result(false, ValidationResult.INVALID_TILE_BLOCKED, "Tile is blocked")
	#
	## Check for occupying units (unless ignored)
	#if tile_data.has("unit") and tile_data.unit != null and not ignore_units.has(tile):
		#return _create_tile_result(false, ValidationResult.INVALID_TILE_OCCUPIED_BY_UNIT, "Tile occupied by unit")
	#
	## Check for items
	#if tile_data.has("item") and tile_data.item != null:
		#return _create_tile_result(false, ValidationResult.INVALID_TILE_OCCUPIED_BY_ITEM, "Tile occupied by item")
	#
	## Check terrain passability
	#if tile_data.has("terrain_type") and not _is_terrain_passable(tile_data.terrain_type):
		#return _create_tile_result(false, ValidationResult.INVALID_TILE_IMPASSABLE_TERRAIN, "Terrain impassable")
	#
	## Check elevation if enabled
	#if check_elevation and not _is_elevation_valid(tile, tile_data):
		#return _create_tile_result(false, ValidationResult.INVALID_TILE_ELEVATION_MISMATCH, "Elevation mismatch")
	#
	## Check custom rules
	#for rule in _custom_rules:
		#var rule_result = rule.call(tile, tile_data)
		#if not rule_result:
			#return _create_tile_result(false, ValidationResult.INVALID_TILE_CUSTOM_RULE_VIOLATION, "Custom rule violation")
	#
	#return _create_tile_result(true, ValidationResult.VALID, "Valid placement")
#
#func _is_tile_valid(tile: Vector2i, ignore_units: Array[Vector2i] = []) -> bool:
	#"""Quick tile validation check"""
	#var result = _validate_single_tile(tile, ignore_units)
	#return result.is_valid
#
#func _get_tile_placement_score(tile: Vector2i) -> float:
	#"""Get quality score for placing on this tile (0.0-1.0)"""
	#if not _is_tile_valid(tile):
		#return 0.0
	#
	#var score = 1.0
	#var tile_data = _get_tile_data(tile)
	#
	#if tile_data:
		## Reduce score for less favorable terrain
		#if tile_data.has("terrain_type"):
			#match tile_data.terrain_type:
				#"swamp", "rough": score -= 0.2
				#"difficult": score -= 0.1
		#
		## Bonus for strategic positions
		#if tile_data.get("is_high_ground", false):
			#score += 0.1
	#
	#return clamp(score, 0.0, 1.0)
#
## ============================================================================
## SPECIALIZED PLACEMENT CHECKS
## ============================================================================
#
#func _check_flying_unit_placement(center: Vector2i, unit_size: int) -> bool:
	#"""Special rules for flying units"""
	## Flying units can ignore most terrain restrictions
	#var footprint := _get_footprint_tiles(center, unit_size)
	#
	#for tile in footprint:
		#var tile_data = _get_tile_data(tile)
		#if not tile_data or tile_data.get("blocked", false):
			#return false
		## Flying units can ignore terrain and elevation
	#
	#return true
#
#func _check_aquatic_unit_placement(center: Vector2i, unit_size: int) -> bool:
	#"""Special rules for aquatic units"""
	#var footprint := _get_footprint_tiles(center, unit_size)
	#
	#for tile in footprint:
		#var tile_data = _get_tile_data(tile)
		#if not tile_data:
			#return false
		#
		## Aquatic units need water terrain
		#var terrain = tile_data.get("terrain_type", "")
		#if terrain != "water" and terrain != "deep_water":
			#return false
	#
	#return true
#
#func _check_boss_placement(center: Vector2i, unit_size: int) -> bool:
	#"""Special rules for boss units"""
	## Boss units need extra clearance
	#var extended_footprint := _get_footprint_tiles(center, unit_size + 2)
	#
	#for tile in extended_footprint:
		#if not _is_tile_in_bounds(tile):
			#return false
		#
		#var tile_data = _get_tile_data(tile)
		#if tile_data and tile_data.get("unit") != null:
			#return false  # No units in extended area
	#
	#return true
#
## ============================================================================
## HELPER METHODS
## ============================================================================
#
#func _get_footprint_tiles(center: Vector2i, unit_size: int) -> Array[Vector2i]:
	#"""Get footprint tiles from TileManager singleton - FIXED for Vector2i"""
	#if TileManager:
		## Convert int unit_size to Vector2i (assuming square units)
		#var size_vector = Vector2i(unit_size, unit_size)
		#return TileManager.get_footprint_tiles(center, size_vector)
	#else:
		## Fallback implementation if TileManager not available
		#var tiles: Array[Vector2i] = []
		#for x in range(unit_size):
			#for y in range(unit_size):
				#tiles.append(center + Vector2i(x, y))
		#return tiles
		#
#func _get_tile_data(tile: Vector2i) -> Dictionary:
	#if TileManager:
		#var tile_obj = TileManager.get_tile_data(tile)
		#if tile_obj and tile_obj is BattleTile:
			#return {
				#"blocked": tile_obj.blocked,
				#"unit": tile_obj.unit,
				#"item": tile_obj.item,
				#"terrain_type": tile_obj.terrain_type,
				#"elevation": tile_obj.elevation,
			#}
		#else:
			#push_warning("⚠️ TileManager returned unexpected value for %s" % str(tile))
	#
	## Fallback mock
	#return {
		#"blocked": false,
		#"unit": null,
		#"item": null,
		#"terrain_type": "grass",
		#"elevation": 0
	#}
#
#func _is_tile_in_bounds(tile: Vector2i) -> bool:
	#"""Check if tile is within map bounds using TileManager singleton"""
	#if TileManager:
		#return TileManager.is_tile_in_bounds(tile)
	#else:
		## Fallback bounds check when TileManager not available (assuming 100x100 map)
		#return tile.x >= 0 and tile.y >= 0 and tile.x < 100 and tile.y < 100
#
#func _is_terrain_passable(terrain_type: String) -> bool:
	#"""Check if terrain type is passable for standard units"""
	#match terrain_type.to_lower():
		#"wall", "void", "lava", "deep_pit":
			#return false
		#_:
			#return true
#
#func _is_elevation_valid(tile: Vector2i, tile_data: Dictionary) -> bool:
	#"""Check if elevation difference is acceptable"""
	#if not check_elevation:
		#return true
	#
	#var base_elevation = tile_data.get("elevation", 0)
	#var footprint := _get_footprint_tiles(tile, 1)
	#
	#for neighbor_tile in footprint:
		#var neighbor_data = _get_tile_data(neighbor_tile)
		#if neighbor_data:
			#var neighbor_elevation = neighbor_data.get("elevation", 0)
			#if abs(base_elevation - neighbor_elevation) > max_elevation_difference:
				#return false
	#
	#return true
#
#func _manhattan_distance(a: Vector2i, b: Vector2i) -> int:
	#"""Calculate Manhattan distance between two points"""
	#return abs(a.x - b.x) + abs(a.y - b.y)
#
## ============================================================================
## RESULT CREATION HELPERS
## ============================================================================
#
#func _create_result(is_valid: bool, result_type: ValidationResult, message: String, invalid_tiles: Array[Vector2i] = [], details: Array[Dictionary] = []) -> Dictionary:
	#"""Create a standardized validation result"""
	#return {
		#"is_valid": is_valid,
		#"result_type": result_type,
		#"message": message,
		#"invalid_tiles": invalid_tiles,
		#"details": details,
		#"timestamp": Time.get_unix_time_from_system()
	#}
#
#func _create_tile_result(is_valid: bool, result_type: ValidationResult, message: String) -> Dictionary:
	#"""Create a tile-specific validation result"""
	#return {
		#"is_valid": is_valid,
		#"result_type": result_type,
		#"message": message
	#}
#
#func _get_result_message(result_type: ValidationResult) -> String:
	#"""Get human-readable message for validation result"""
	#match result_type:
		#ValidationResult.VALID:
			#return "Placement is valid"
		#ValidationResult.INVALID_TILE_OUT_OF_BOUNDS:
			#return "One or more tiles are out of bounds"
		#ValidationResult.INVALID_TILE_BLOCKED:
			#return "One or more tiles are blocked"
		#ValidationResult.INVALID_TILE_OCCUPIED_BY_UNIT:
			#return "One or more tiles are occupied by units"
		#ValidationResult.INVALID_TILE_OCCUPIED_BY_ITEM:
			#return "One or more tiles contain items"
		#ValidationResult.INVALID_TILE_IMPASSABLE_TERRAIN:
			#return "One or more tiles have impassable terrain"
		#ValidationResult.INVALID_TILE_ELEVATION_MISMATCH:
			#return "Elevation differences too large"
		#ValidationResult.INVALID_TILE_CUSTOM_RULE_VIOLATION:
			#return "Custom placement rule violation"
		#ValidationResult.INVALID_FOOTPRINT_TOO_LARGE:
			#return "Unit footprint is too large"
		#ValidationResult.INVALID_PARTIAL_PLACEMENT:
			#return "Partial placement not sufficient"
		#_:
			#return "Unknown validation error"
#
## ============================================================================
## DEFAULT RULES SETUP
## ============================================================================
#
#func _setup_default_rules() -> void:
	#"""Setup default placement validation rules"""
	## Example custom rule: No placement near map edges
	#var edge_rule = func(tile: Vector2i, tile_data: Dictionary) -> bool:
		#return tile.x > 2 and tile.y > 2 and tile.x < 97 and tile.y < 97
	#
	## Uncomment to enable edge restriction
	## add_custom_rule(edge_rule, "edge_restriction")
#
## ============================================================================
## SINGLETON SELF-TEST AND STATUS METHODS
## ============================================================================
#
#func run_self_test() -> bool:
	#"""Test all placement validation functionality"""
	#print("🧪 Running PlacementValidator self-test...")
	#
	#var tests_passed = 0
	#var total_tests = 0
	#
	## Test 1: Basic valid placement
	#total_tests += 1
	#if is_valid_placement(Vector2i(10, 10), 1):
		#tests_passed += 1
		#print("✅ Basic valid placement works")
	#else:
		#print("❌ Basic valid placement failed")
	#
	## Test 2: Detailed validation
	#total_tests += 1
	#var detailed_result = validate_placement_detailed(Vector2i(5, 5), 2)
	#if detailed_result.has("is_valid") and detailed_result.has("result_type"):
		#tests_passed += 1
		#print("✅ Detailed validation works")
	#else:
		#print("❌ Detailed validation failed")
	#
	## Test 3: Custom rules
	#total_tests += 1
	#var test_rule = func(tile: Vector2i, tile_data: Dictionary) -> bool: return tile.x < 50
	#add_custom_rule(test_rule, "test_rule")
	#var rule_count_before = _custom_rules.size()
	#remove_custom_rule(test_rule)
	#
	#if _custom_rules.size() == rule_count_before - 1:
		#tests_passed += 1
		#print("✅ Custom rule management works")
	#else:
		#print("❌ Custom rule management failed")
	#
	## Test 4: Placement scoring
	#total_tests += 1
	#var score = get_placement_score(Vector2i(20, 20), 1)
	#if score >= 0.0 and score <= 1.0:
		#tests_passed += 1
		#print("✅ Placement scoring works")
	#else:
		#print("❌ Placement scoring failed")
	#
	#var success = tests_passed == total_tests
	#print("🧪 PlacementValidator self-test: %d/%d tests passed %s" % [tests_passed, total_tests, "✅" if success else "❌"])
	#return success
#
#func log_status() -> void:
	#"""Log current singleton status"""
	#print("📊 PlacementValidator Status:")
	#print("  🧱 Custom rules active: %d" % _custom_rules.size())
	#print("  🔧 Allow partial placements: %s" % ("✅" if allow_partial_placements else "❌"))
	#print("  🏔️ Check elevation: %s" % ("✅" if check_elevation else "❌"))
	#print("  📏 Max elevation diff: %d" % max_elevation_difference)
	#print("  🎯 Validation methods: 8")
	#print("  🔍 Specialized checks: 3 (flying, aquatic, boss)")
#
## ============================================================================
## USAGE EXAMPLES (Documentation)
## ============================================================================
#"""
#✅ CORRECT USAGE:
#
## Basic placement validation (from SpawnSystem, MovementSystem)
#if PlacementValidator.is_valid_placement(target_pos, unit.size):
	#spawn_unit_at(target_pos)
#
## Detailed validation with reasons (for UI feedback)
#var result = PlacementValidator.validate_placement_detailed(pos, unit_size)
#if not result.is_valid:
	#show_placement_error(result.message, result.invalid_tiles)
#
## Find valid positions for AI
#var valid_positions = PlacementValidator.get_valid_placement_area(center, 5, unit_size)
#var best_pos = PlacementValidator.find_nearest_valid_placement(target, unit_size)
#
## Custom rules for special scenarios
#var no_water_rule = func(tile, data): return data.get("terrain_type") != "water"
#PlacementValidator.add_custom_rule(no_water_rule, "no_water_placement")
#
## Specialized unit types
#if PlacementValidator.can_place_unit_type(pos, "flying", unit_size):
	#spawn_flying_unit(pos)
#
#❌ INCORRECT USAGE:
#
## DON'T let PlacementValidator modify game state
#PlacementValidator.place_unit_at(pos, unit)  # → Use SpawnSystem
#
## DON'T mix validation with visuals
#PlacementValidator.show_valid_tiles()  # → Use UI/Visual system
#
## DON'T use for movement validation
#PlacementValidator.can_move_to(pos)  # → Use MovementSystem
#"""
