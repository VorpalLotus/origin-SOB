# TargetingTemplate.gd
extends Resource
class_name TargetingTemplate

enum PatternType {
	SINGLE,      # Just the target tile
	AOE_3X3,     # 3x3 square around target
	AOE_5X5,     # 5x5 square around target
	CROSS_SMALL, # + shape, 1 tile in each direction
	CROSS_LARGE, # + shape, 2 tiles in each direction
	LINE,        # Line from caster to target
	CONE_SMALL,  # Small cone toward target
	CONE_LARGE,  # Large cone toward target
	CIRCLE_SMALL, # Small circle around target
	CIRCLE_LARGE  # Large circle around target
}

@export var pattern_type: PatternType = PatternType.SINGLE

func get_affected_tiles(origin: Vector2i, target: Vector2i) -> Array[Vector2i]:
	match pattern_type:
		PatternType.SINGLE:
			return [target]
		
		PatternType.AOE_3X3:
			return _get_square_pattern(target, 1)  # radius 1 = 3x3
		
		PatternType.AOE_5X5:
			return _get_square_pattern(target, 2)  # radius 2 = 5x5
		
		PatternType.CROSS_SMALL:
			return _get_cross_pattern(target, 1)
		
		PatternType.CROSS_LARGE:
			return _get_cross_pattern(target, 2)
		
		PatternType.LINE:
			return _get_line_pattern(origin, target)
		
		PatternType.CONE_SMALL:
			return _get_cone_pattern(origin, target, 2, 1)  # range 2, width 1
		
		PatternType.CONE_LARGE:
			return _get_cone_pattern(origin, target, 3, 2)  # range 3, width 2
		
		PatternType.CIRCLE_SMALL:
			return _get_circle_pattern(target, 1)
		
		PatternType.CIRCLE_LARGE:
			return _get_circle_pattern(target, 2)
		
		_:
			return [target]

# ============================================================================
# PATTERN IMPLEMENTATIONS
# ============================================================================

func _get_square_pattern(center: Vector2i, radius: int) -> Array[Vector2i]:
	"""Create square AOE around center"""
	var tiles: Array[Vector2i] = []
	
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			tiles.append(center + Vector2i(x, y))
	
	return tiles

func _get_cross_pattern(center: Vector2i, size: int) -> Array[Vector2i]:
	"""Create cross/plus pattern"""
	var tiles: Array[Vector2i] = []
	
	# Add center
	tiles.append(center)
	
	# Add arms
	for i in range(1, size + 1):
		tiles.append(center + Vector2i(i, 0))   # right
		tiles.append(center + Vector2i(-i, 0))  # left
		tiles.append(center + Vector2i(0, i))   # down
		tiles.append(center + Vector2i(0, -i))  # up
	
	return tiles

func _get_line_pattern(origin: Vector2i, target: Vector2i) -> Array[Vector2i]:
	"""Create line from origin to target"""
	var tiles: Array[Vector2i] = []
	var diff = target - origin
	var steps = max(abs(diff.x), abs(diff.y))
	
	if steps == 0:
		return [target]
	
	for i in range(steps + 1):
		var t = float(i) / float(steps)
		var pos = Vector2i(
			roundi(origin.x + diff.x * t),
			roundi(origin.y + diff.y * t)
		)
		if pos not in tiles:
			tiles.append(pos)
	
	return tiles

func _get_cone_pattern(origin: Vector2i, target: Vector2i, cone_range: int, cone_width: int) -> Array[Vector2i]:
	"""Create cone pattern from origin toward target"""
	var tiles: Array[Vector2i] = []
	
	# Get direction vector
	var direction = target - origin
	if direction == Vector2i.ZERO:
		return [target]
	
	# Normalize direction to unit steps
	var dir_x = sign(direction.x)
	var dir_y = sign(direction.y)
	
	# Build cone tiles
	for range_step in range(1, cone_range + 1):
		var base_pos = origin + Vector2i(dir_x * range_step, dir_y * range_step)
		
		# Add center of cone at this range
		tiles.append(base_pos)
		
		# Add width tiles
		for width_step in range(1, cone_width + 1):
			# Perpendicular to direction
			if abs(dir_x) > abs(dir_y):  # Moving more horizontally
				tiles.append(base_pos + Vector2i(0, width_step))
				tiles.append(base_pos + Vector2i(0, -width_step))
			else:  # Moving more vertically
				tiles.append(base_pos + Vector2i(width_step, 0))
				tiles.append(base_pos + Vector2i(-width_step, 0))
	
	return tiles

func _get_circle_pattern(center: Vector2i, radius: int) -> Array[Vector2i]:
	"""Create circular pattern around center"""
	var tiles: Array[Vector2i] = []
	var radius_squared = radius * radius
	
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			if x * x + y * y <= radius_squared:
				tiles.append(center + Vector2i(x, y))
	
	return tiles

# ============================================================================
# UTILITY METHODS
# ============================================================================

func get_pattern_description() -> String:
	"""Get human-readable description of the pattern"""
	match pattern_type:
		PatternType.SINGLE:
			return "Single target"
		PatternType.AOE_3X3:
			return "3x3 area"
		PatternType.AOE_5X5:
			return "5x5 area"
		PatternType.CROSS_SMALL:
			return "Small cross"
		PatternType.CROSS_LARGE:
			return "Large cross"
		PatternType.LINE:
			return "Line to target"
		PatternType.CONE_SMALL:
			return "Small cone"
		PatternType.CONE_LARGE:
			return "Large cone"
		PatternType.CIRCLE_SMALL:
			return "Small circle"
		PatternType.CIRCLE_LARGE:
			return "Large circle"
		_:
			return "Unknown pattern"

func is_area_effect() -> bool:
	"""Check if this pattern affects multiple tiles"""
	return pattern_type != PatternType.SINGLE

func get_max_affected_tiles() -> int:
	"""Get approximate maximum number of tiles this pattern can affect"""
	match pattern_type:
		PatternType.SINGLE:
			return 1
		PatternType.AOE_3X3:
			return 9
		PatternType.AOE_5X5:
			return 25
		PatternType.CROSS_SMALL:
			return 5
		PatternType.CROSS_LARGE:
			return 9
		PatternType.LINE:
			return 10  # Estimate
		PatternType.CONE_SMALL:
			return 6
		PatternType.CONE_LARGE:
			return 12
		PatternType.CIRCLE_SMALL:
			return 5
		PatternType.CIRCLE_LARGE:
			return 13
		_:
			return 1
