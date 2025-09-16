## =============================================================================
## MapAdapter.gd - Simplified utility for coordinate conversion and queries
## NO pathfinding, NO movement validation, NO footprint operations
## =============================================================================
#extends Node
#class_name MapAdapter
#
## =============================================================================
## DEPENDENCIES - Data sources only
## =============================================================================
#@export var tilemap_layer: TileMapLayer  # Terrain data
#@export var tile_manager: TileManager    # Unit occupancy
#
## =============================================================================
## COORDINATE SYSTEM
## =============================================================================
#@export var tile_size: Vector2 = Vector2(256, 256)
#@export var map_origin: Vector2 = Vector2.ZERO
#
## =============================================================================
## INITIALIZATION
## =============================================================================
#func _ready() -> void:
	#name = "MapAdapter"
	#add_to_group("map_adapters")
	#print("MapAdapter: Simplified utility ready for coordinate conversion and queries")
#
## =============================================================================
## COORDINATE CONVERSION - Core responsibility
## =============================================================================
#func to_grid(world_pos: Vector2) -> Vector2i:
	#"""Convert world position to grid coordinates"""
	#var relative_pos = world_pos - map_origin
	#var grid_x = int(floor(relative_pos.x / tile_size.x))
	#var grid_y = int(floor(relative_pos.y / tile_size.y))
	#return Vector2i(grid_x, grid_y)
#
#func to_world(grid_pos: Vector2i) -> Vector2:
	#"""Convert grid coordinates to world position (tile center)"""
	#var world_x = grid_pos.x * tile_size.x + tile_size.x * 0.5
	#var world_y = grid_pos.y * tile_size.y + tile_size.y * 0.5
	#return Vector2(world_x, world_y) + map_origin
#
#func tile_to_world_corner(grid_pos: Vector2i) -> Vector2:
	#"""Convert grid coordinates to world position (top-left corner)"""
	#var world_x = grid_pos.x * tile_size.x
	#var world_y = grid_pos.y * tile_size.y
	#return Vector2(world_x, world_y) + map_origin
#
#func get_tile_size() -> Vector2:
	#"""Get tile size"""
	#return tile_size
#
#func set_tile_size(new_size: Vector2) -> void:
	#"""Set tile size"""
	#tile_size = new_size
#
#func set_map_origin(new_origin: Vector2) -> void:
	#"""Set map origin"""
	#map_origin = new_origin
#
## =============================================================================
## BASIC TILE QUERIES - Simple delegation to data sources
## =============================================================================
#func has_terrain_tile(tile_pos: Vector2i) -> bool:
	#"""Check if terrain tile exists at position"""
	#if not tilemap_layer:
		#return false
	#return tilemap_layer.get_cell_source_id(tile_pos) != -1
#
#func get_terrain_data(tile_pos: Vector2i) -> TileData:
	#"""Get terrain tile data"""
	#if not tilemap_layer:
		#return null
	#return tilemap_layer.get_cell_tile_data(tile_pos)
#
#func get_terrain_custom_data(tile_pos: Vector2i, property_name: String, default_value = null):
	#"""Get custom terrain property"""
	#var tile_data = get_terrain_data(tile_pos)
	#if not tile_data:
		#return default_value
	#
	#var custom_value = tile_data.get_custom_data(property_name)
	#return custom_value if custom_value != null else default_value
#
#func is_terrain_passable(tile_pos: Vector2i) -> bool:
	#"""Check if terrain is passable - simple query only"""
	#var tile_data = get_terrain_data(tile_pos)
	#if not tile_data:
		#return false
	#
	## Check custom passable property
	#var passable = tile_data.get_custom_data("passable")
	#if passable != null:
		#return passable
	#
	## Check navigation polygon
	#var nav_polygon = tile_data.get_navigation_polygon(0)
	#if nav_polygon:
		#return nav_polygon.get_polygon_count() > 0
	#
	## Default: assume passable if terrain exists
	#return true
#
#func get_terrain_movement_cost(tile_pos: Vector2i) -> int:
	#"""Get terrain movement cost - simple query only"""
	#var tile_data = get_terrain_data(tile_pos)
	#if not tile_data:
		#return 999
	#
	#var cost = tile_data.get_custom_data("movement_cost")
	#if cost != null and cost is int:
		#return cost
	#
	#return 1  # Default cost
#
## =============================================================================
## UNIT OCCUPANCY QUERIES - Simple delegation to TileManager
## =============================================================================
#func get_unit_at_tile(tile_pos: Vector2i) -> String:
	#"""Get unit occupying tile"""
	#if not tile_manager:
		#return ""
	#return tile_manager.get_unit_at_tile(tile_pos)
#
#func is_tile_occupied(tile_pos: Vector2i) -> bool:
	#"""Check if tile is occupied"""
	#if not tile_manager:
		#return false
	#return tile_manager.is_tile_occupied(tile_pos)
#
#func get_unit_footprint(unit_id: String) -> Array[Vector2i]:
	#"""Get unit footprint"""
	#if not tile_manager:
		#return []
	#return tile_manager.get_unit_footprint(unit_id)
#
#func get_all_units() -> Array[String]:
	#"""Get all unit IDs"""
	#if not tile_manager:
		#return []
	#return tile_manager.get_all_unit_ids()
#
## =============================================================================
## MAP BOUNDS QUERIES - Simple delegation to terrain
## =============================================================================
#func get_all_terrain_tiles() -> Array[Vector2i]:
	#"""Get all terrain tiles"""
	#if not tilemap_layer:
		#return []
	#return tilemap_layer.get_used_cells()
#
#func get_terrain_bounds() -> Rect2i:
	#"""Get bounds of terrain tiles"""
	#var tiles = get_all_terrain_tiles()
	#if tiles.is_empty():
		#return Rect2i()
	#
	#var min_x = tiles[0].x
	#var max_x = tiles[0].x
	#var min_y = tiles[0].y
	#var max_y = tiles[0].y
	#
	#for tile in tiles:
		#min_x = min(min_x, tile.x)
		#max_x = max(max_x, tile.x)
		#min_y = min(min_y, tile.y)
		#max_y = max(max_y, tile.y)
	#
	#return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
#
## =============================================================================
## AREA CALCULATION UTILITIES - Pure math operations
## =============================================================================
#func get_tiles_in_diamond(center: Vector2i, radius: int, include_center: bool = true) -> Array[Vector2i]:
	#"""Get diamond-shaped area (pure calculation)"""
	#var tiles: Array[Vector2i] = []
	#
	#for x in range(-radius, radius + 1):
		#for y in range(-radius, radius + 1):
			#if abs(x) + abs(y) <= radius:
				#if not include_center and x == 0 and y == 0:
					#continue
				#tiles.append(center + Vector2i(x, y))
	#
	#return tiles
#
#func get_tiles_in_square(center: Vector2i, radius: int, include_center: bool = true) -> Array[Vector2i]:
	#"""Get square-shaped area (pure calculation)"""
	#var tiles: Array[Vector2i] = []
	#
	#for x in range(-radius, radius + 1):
		#for y in range(-radius, radius + 1):
			#if not include_center and x == 0 and y == 0:
				#continue
			#tiles.append(center + Vector2i(x, y))
	#
	#return tiles
#
#func get_tiles_in_ring(center: Vector2i, inner_radius: int, outer_radius: int) -> Array[Vector2i]:
	#"""Get ring-shaped area (pure calculation)"""
	#var tiles: Array[Vector2i] = []
	#
	#for x in range(-outer_radius, outer_radius + 1):
		#for y in range(-outer_radius, outer_radius + 1):
			#var distance = abs(x) + abs(y)
			#if distance >= inner_radius and distance <= outer_radius:
				#tiles.append(center + Vector2i(x, y))
	#
	#return tiles
#
#func get_tiles_in_line(start: Vector2i, end: Vector2i, max_length: int = 20) -> Array[Vector2i]:
	#"""Get line of tiles (pure calculation)"""
	#var tiles: Array[Vector2i] = []
	#
	#if start == end:
		#return [start]
	#
	#var diff = end - start
	#var steps = max(abs(diff.x), abs(diff.y))
	#steps = min(steps, max_length)
	#
	#for i in range(steps + 1):
		#var t = float(i) / float(steps)
		#var x = int(round(start.x + diff.x * t))
		#var y = int(round(start.y + diff.y * t))
		#var tile = Vector2i(x, y)
		#
		#if tile not in tiles:
			#tiles.append(tile)
	#
	#return tiles
#
#func get_adjacent_tiles(tile: Vector2i, include_diagonals: bool = false) -> Array[Vector2i]:
	#"""Get adjacent tiles (pure calculation)"""
	#var adjacent: Array[Vector2i] = []
	#
	## Cardinal directions
	#adjacent.append(tile + Vector2i(0, 1))   # Down
	#adjacent.append(tile + Vector2i(1, 0))   # Right  
	#adjacent.append(tile + Vector2i(0, -1))  # Up
	#adjacent.append(tile + Vector2i(-1, 0))  # Left
	#
	#if include_diagonals:
		#adjacent.append(tile + Vector2i(1, 1))   # Down-Right
		#adjacent.append(tile + Vector2i(1, -1))  # Up-Right
		#adjacent.append(tile + Vector2i(-1, 1))  # Down-Left
		#adjacent.append(tile + Vector2i(-1, -1)) # Up-Left
	#
	#return adjacent
#
## =============================================================================
## DISTANCE CALCULATIONS - Pure math utilities
## =============================================================================
#func get_manhattan_distance(a: Vector2i, b: Vector2i) -> int:
	#"""Get Manhattan distance between tiles"""
	#return abs(a.x - b.x) + abs(a.y - b.y)
#
#func get_chebyshev_distance(a: Vector2i, b: Vector2i) -> int:
	#"""Get Chebyshev (chess king) distance between tiles"""
	#return max(abs(a.x - b.x), abs(a.y - b.y))
#
#func get_euclidean_distance(a: Vector2i, b: Vector2i) -> float:
	#"""Get Euclidean distance between tiles"""
	#var diff = b - a
	#return sqrt(diff.x * diff.x + diff.y * diff.y)
#
## =============================================================================
## FILTERING UTILITIES - Apply queries to tile lists
## =============================================================================
#func filter_tiles_with_terrain(tiles: Array[Vector2i]) -> Array[Vector2i]:
	#"""Filter tiles to only include those with terrain"""
	#var filtered: Array[Vector2i] = []
	#for tile in tiles:
		#if has_terrain_tile(tile):
			#filtered.append(tile)
	#return filtered
#
#func filter_tiles_passable(tiles: Array[Vector2i]) -> Array[Vector2i]:
	#"""Filter tiles to only include passable terrain"""
	#var filtered: Array[Vector2i] = []
	#for tile in tiles:
		#if has_terrain_tile(tile) and is_terrain_passable(tile):
			#filtered.append(tile)
	#return filtered
#
#func filter_tiles_unoccupied(tiles: Array[Vector2i]) -> Array[Vector2i]:
	#"""Filter tiles to only include unoccupied ones"""
	#var filtered: Array[Vector2i] = []
	#for tile in tiles:
		#if not is_tile_occupied(tile):
			#filtered.append(tile)
	#return filtered
#
#func filter_tiles_available_for_unit(tiles: Array[Vector2i], unit_id: String = "") -> Array[Vector2i]:
	#"""Filter tiles available for unit placement"""
	#var filtered: Array[Vector2i] = []
	#for tile in tiles:
		#if has_terrain_tile(tile) and is_terrain_passable(tile):
			#var occupant = get_unit_at_tile(tile)
			#if occupant.is_empty() or occupant == unit_id:
				#filtered.append(tile)
	#return filtered
#
## =============================================================================
## RANDOM SELECTION UTILITIES
## =============================================================================
#func get_random_terrain_tile() -> Vector2i:
	#"""Get random tile with terrain"""
	#var terrain_tiles = get_all_terrain_tiles()
	#if terrain_tiles.is_empty():
		#return Vector2i(-1, -1)
	#return terrain_tiles[randi() % terrain_tiles.size()]
#
#func get_random_passable_tile() -> Vector2i:
	#"""Get random passable terrain tile"""
	#var terrain_tiles = get_all_terrain_tiles()
	#var passable_tiles: Array[Vector2i] = []
	#
	#for tile in terrain_tiles:
		#if is_terrain_passable(tile):
			#passable_tiles.append(tile)
	#
	#if passable_tiles.is_empty():
		#return Vector2i(-1, -1)
	#
	#return passable_tiles[randi() % passable_tiles.size()]
#
#func get_random_available_tile() -> Vector2i:
	#"""Get random available tile (passable and unoccupied)"""
	#var terrain_tiles = get_all_terrain_tiles()
	#var available_tiles: Array[Vector2i] = []
	#
	#for tile in terrain_tiles:
		#if is_terrain_passable(tile) and not is_tile_occupied(tile):
			#available_tiles.append(tile)
	#
	#if available_tiles.is_empty():
		#return Vector2i(-1, -1)
	#
	#return available_tiles[randi() % available_tiles.size()]
#
## =============================================================================
## DEBUG AND INFORMATION
## =============================================================================
#func debug_tile_info(tile: Vector2i) -> Dictionary:
	#"""Get debug information about a tile"""
	#return {
		#"position": tile,
		#"world_center": to_world(tile),
		#"world_corner": tile_to_world_corner(tile),
		#"has_terrain": has_terrain_tile(tile),
		#"terrain_passable": is_terrain_passable(tile),
		#"terrain_cost": get_terrain_movement_cost(tile),
		#"occupied": is_tile_occupied(tile),
		#"unit_at": get_unit_at_tile(tile)
	#}
#
#func debug_state() -> void:
	#"""Print debug information"""
	#print("=== MAP ADAPTER DEBUG ===")
	#print("Role: Coordinate conversion and basic queries only")
	#print("Tile Size: %s" % tile_size)
	#print("Map Origin: %s" % map_origin)
	#print("TileMapLayer: %s" % (tilemap_layer != null))
	#print("TileManager: %s" % (tile_manager != null))
	#
	#if tilemap_layer:
		#var terrain_tiles = get_all_terrain_tiles()
		#print("Terrain tiles: %d" % terrain_tiles.size())
		#print("Terrain bounds: %s" % get_terrain_bounds())
	#
	#if tile_manager:
		#var units = get_all_units()
		#print("Units tracked: %d" % units.size())
	#
	#print("========================")
