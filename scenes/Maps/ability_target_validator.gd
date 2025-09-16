## ============================================================================
## AbilityTargetValidator.gd - Pure Utility Class (No State Management)
## ============================================================================
#extends Node
#class_name AbilityTargetValidator
#
## ============================================================================
## DEPENDENCIES
## ============================================================================
#@export var battle_registry: BattleRegistry
#@export var tile_manager: TileManager
#
## ============================================================================
## CONSTANTS
## ============================================================================
#const DEFAULT_ABILITY_RANGE = 5
#const DEFAULT_MAX_TARGETS = 3
#
## ============================================================================
## CORE VALIDATION API
## ============================================================================
#func get_valid_targets(unit_id: String, ability: ActiveAbility) -> Array[String]:
	#"""Get all valid targets for an ability"""
	#match ability.target_type:
		#"self":
			#return [unit_id] if can_target_self(unit_id, ability) else []
		#"single":
			#return get_single_valid_targets(unit_id, ability)
		#"multi":
			#return get_multi_valid_targets(unit_id, ability)
		#"template":
			#return get_template_valid_targets(unit_id, ability)
		#_:
			#push_warning("Unknown target type: %s" % ability.target_type)
			#return []
#
#func is_valid_target(caster_id: String, ability: ActiveAbility, target_id: String) -> bool:
	#"""Check if a specific target is valid for ability"""
	#
	## Check target exists and is alive
	#if not battle_registry.is_unit_alive(target_id):
		#return false
	#
	## Check faction targeting rules
	#if not _check_faction_targeting(caster_id, ability, target_id):
		#return false
	#
	## Check range - CORE RANGE VALIDATION
	#if not is_target_in_range(caster_id, target_id, ability):
		#return false
	#
	## Check line of sight if required
	#if ability.targeting_template and ability.targeting_template.requires_line_of_sight:
		#if not has_line_of_sight(caster_id, target_id):
			#return false
	#
	#return true
#
#func is_target_in_range(caster_id: String, target_id: String, ability: ActiveAbility) -> bool:
	#"""Check if target is within ability range - USES RESOURCE METHODS"""
	#var caster_footprint = tile_manager.get_unit_footprint(caster_id)
	#var target_footprint = tile_manager.get_unit_footprint(target_id)
	#
	#if caster_footprint.is_empty() or target_footprint.is_empty():
		#return false
	#
	#var distance = calculate_footprint_distance(caster_footprint, target_footprint)
	#
	## Use ability's range methods for clean integration
	#if ability.has_method("can_target_at_distance"):
		#return ability.can_target_at_distance(distance)
	#
	## Fallback to manual range checking
	#var min_range = ability.min_range if ability.has("min_range") else 0
	#var max_range = _get_ability_range(ability)
	#
	## Handle unlimited range
	#if ability.range_type == "unlimited":
		#return distance >= min_range
	#
	#return distance >= min_range and distance <= max_range
#
## ============================================================================
## RANGE UTILITIES - ENHANCED FOR ABILITY SYSTEM
## ============================================================================
#func get_tiles_in_ability_range(caster_id: String, ability: ActiveAbility) -> Array[Vector2i]:
	#"""Get all tiles within ability range - USES RESOURCE METHODS"""
	#var caster_footprint = tile_manager.get_unit_footprint(caster_id)
	#if caster_footprint.is_empty():
		#return []
	#
	## Use ability's range methods for consistent behavior
	#var min_range = ability.get_effective_min_range() if ability.has_method("get_effective_min_range") else 0
	#var max_range = ability.get_effective_max_range() if ability.has_method("get_effective_max_range") else _get_ability_range(ability)
	#
	#return get_tiles_in_range(caster_footprint, min_range, max_range)
#
#func calculate_footprint_distance(from_footprint: Array[Vector2i], to_footprint: Array[Vector2i]) -> int:
	#"""Calculate minimum Manhattan distance between footprints"""
	#var min_distance = 999999
	#
	#for from_tile in from_footprint:
		#for to_tile in to_footprint:
			#var distance = abs(from_tile.x - to_tile.x) + abs(from_tile.y - to_tile.y)
			#min_distance = min(min_distance, distance)
	#
	#return min_distance
#
#func get_tiles_in_range(footprint: Array[Vector2i], min_range: int, max_range: int) -> Array[Vector2i]:
	#"""Get all tiles within range from footprint"""
	#var tiles_in_range: Array[Vector2i] = []
	#var checked_tiles = {}
	#
	## Get bounds to limit search
	#var search_radius = max_range + 2
	#
	#for base_tile in footprint:
		#for x in range(-search_radius, search_radius + 1):
			#for y in range(-search_radius, search_radius + 1):
				#var tile = base_tile + Vector2i(x, y)
				#
				## Skip if already checked
				#if checked_tiles.has(tile):
					#continue
				#checked_tiles[tile] = true
				#
				## Check if valid and in range
				#if not tile_manager.is_valid_tile_coordinate(tile):
					#continue
				#
				#var distance = calculate_footprint_distance(footprint, [tile])
				#if distance >= min_range and distance <= max_range:
					#tiles_in_range.append(tile)
	#
	#return tiles_in_range
#
## ============================================================================
## TARGET TYPE HANDLERS
## ============================================================================
#func get_single_valid_targets(caster_id: String, ability: ActiveAbility) -> Array[String]:
	#"""Get valid targets for single-target ability"""
	#var valid_targets: Array[String] = []
	#
	## Check all units
	#for unit_id in battle_registry.get_living_units():
		#if unit_id == caster_id and not can_target_self(caster_id, ability):
			#continue
		#
		#if is_valid_target(caster_id, ability, unit_id):
			#valid_targets.append(unit_id)
	#
	#return valid_targets
#
#func get_multi_valid_targets(caster_id: String, ability: ActiveAbility) -> Array[String]:
	#"""Get valid targets for multi-target ability"""
	#return get_single_valid_targets(caster_id, ability)
#
#func get_template_valid_targets(caster_id: String, ability: ActiveAbility) -> Array[String]:
	#"""Get valid targets for template-based ability"""
	#if not ability.targeting_template:
		#push_warning("No targeting template for template-type ability")
		#return get_single_valid_targets(caster_id, ability)
	#
	## For now, return single targets until template system is implemented
	#return get_single_valid_targets(caster_id, ability)
#
#func can_target_self(caster_id: String, ability: ActiveAbility) -> bool:
	#"""Check if ability can target self"""
	#if ability.target_type == "self":
		#return true
	#
	#if ability.targeting_template:
		#return ability.targeting_template.can_target_self
	#
	## Default based on ability type
	#return ability.provides_healing
#
## ============================================================================
## RANGE HELPERS FOR ABILITY SYSTEM
## ============================================================================
#func _get_ability_range(ability: ActiveAbility) -> int:
	#"""Get maximum range for ability - USES RESOURCE METHODS"""
	#if ability.has_method("get_effective_max_range"):
		#return ability.get_effective_max_range()
	#
	## Fallback for older ability resources
	#if ability.has("max_range"):
		#return ability.max_range
	#
	#if ability.targeting_template:
		#return ability.targeting_template.max_range
	#
	#return DEFAULT_ABILITY_RANGE
#
## ============================================================================
## FACTION TARGETING
## ============================================================================
#func _check_faction_targeting(caster_id: String, ability: ActiveAbility, target_id: String) -> bool:
	#"""Check if target faction is valid for ability"""
	#var caster_is_player = battle_registry.is_player_unit(caster_id)
	#var target_is_player = battle_registry.is_player_unit(target_id)
	#
	## Check based on ability type and template settings
	#if ability.targeting_template:
		#var template = ability.targeting_template
		#
		#if target_id == caster_id:
			#return template.can_target_self
		#elif caster_is_player == target_is_player:
			#return template.can_target_allies
		#else:
			#return template.can_target_enemies
	#
	## Default rules based on ability effects
	#if ability.deals_damage:
		## Damage abilities target enemies by default
		#return caster_is_player != target_is_player
	#elif ability.provides_healing:
		## Healing abilities target allies by default
		#return caster_is_player == target_is_player
	#else:
		## Status effects could go either way
		#return true
#
## ============================================================================
## LINE OF SIGHT (unchanged from original)
## ============================================================================
#func has_line_of_sight(from_unit: String, to_unit: String) -> bool:
	#var from_footprint = tile_manager.get_unit_footprint(from_unit)
	#var to_footprint = tile_manager.get_unit_footprint(to_unit)
	#
	#if from_footprint.is_empty() or to_footprint.is_empty():
		#return false
	#
	#var from_center = _get_footprint_center(from_footprint)
	#var to_center = _get_footprint_center(to_footprint)
	#
	#return check_line_of_sight_tiles(from_center, to_center)
#
#func check_line_of_sight_tiles(from: Vector2i, to: Vector2i) -> bool:
	#var tiles = get_line_tiles(from, to)
	#
	#for tile in tiles:
		#if tile == from or tile == to:
			#continue
		#
		#if not tile_manager.is_terrain_passable(tile):
			#return false
		#
		#var occupant = tile_manager.get_unit_at_tile(tile)
		#if not occupant.is_empty():
			#var from_footprint = tile_manager.get_unit_footprint(occupant)
			#if tile in from_footprint:
				#continue
			#return false
	#
	#return true
#
#func get_line_tiles(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	#var tiles: Array[Vector2i] = []
	#
	#var dx = abs(to.x - from.x)
	#var dy = abs(to.y - from.y)
	#var sx = 1 if from.x < to.x else -1
	#var sy = 1 if from.y < to.y else -1
	#var err = dx - dy
	#var current = from
	#
	#while true:
		#tiles.append(current)
		#
		#if current == to:
			#break
		#
		#var err2 = 2 * err
		#if err2 > -dy:
			#err -= dy
			#current.x += sx
		#if err2 < dx:
			#err += dx
			#current.y += sy
	#
	#return tiles
#
## ============================================================================
## UTILITY METHODS
## ============================================================================
#func _get_footprint_center(footprint: Array[Vector2i]) -> Vector2i:
	#if footprint.is_empty():
		#return Vector2i.ZERO
	#
	#var sum = Vector2i.ZERO
	#for tile in footprint:
		#sum += tile
	#
	#return sum / footprint.size()
#
## ============================================================================
## DEBUG UTILITIES
## ============================================================================
#func debug_ability_targeting(caster_id: String, ability: ActiveAbility) -> Dictionary:
	#"""Debug targeting information for ability"""
	#var debug_info = {
		#"ability_id": ability.ability_id,
		#"target_type": ability.target_type,
		#"range_type": ability.range_type,
		#"min_range": ability.min_range if ability.has("min_range") else 0,
		#"max_range": ability.max_range if ability.has("max_range") else _get_ability_range(ability),
		#"valid_targets": [],
		#"tiles_in_range": []
	#}
	#
	#debug_info.valid_targets = get_valid_targets(caster_id, ability)
	#debug_info.tiles_in_range = get_tiles_in_ability_range(caster_id, ability)
	#
	#print("=== TARGETING DEBUG: %s ===" % ability.name)
	#print("Target Type: %s, Range Type: %s" % [debug_info.target_type, debug_info.range_type])
	#print("Range: %d-%d" % [debug_info.min_range, debug_info.max_range])
	#print("Valid Targets (%d): %s" % [debug_info.valid_targets.size(), debug_info.valid_targets])
	#print("Tiles in Range: %d" % debug_info.tiles_in_range.size())
	#
	#return debug_info
