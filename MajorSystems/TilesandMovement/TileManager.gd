# ============================================================================
# SIMPLIFIED TILE MANAGER - Direct TileMapLayer Authority
# ============================================================================
# KEEPS: Unit occupancy tracking, terrain queries, validation
# REMOVES: Custom coordinate system, manual calculations
# DELEGATES: All coordinate conversion to TileMapLayer
#tiles are alway 256x256 that is what all viusals are built in.
#the only thing that should get the world postions is the tilemanager and the inputhandler
extends Node
class_name TileManager

# ============================================================================
# TILEMAP AUTHORITY - Single source of coordinate truth
# ============================================================================
@export var terrain_layer: TileMapLayer    # Required: THE coordinate authority
@export var effects_layer: TileMapLayer    # Optional: items, teleporters, actionables

# REMOVED: Custom coordinate system properties
# @export var tile_size: Vector2 = Vector2(256, 256)  # DELETE
# @export var grid_origin: Vector2 = Vector2.ZERO     # DELETE

# ============================================================================
# UNIT TRACKING DATA - Still TileManager's responsibility
# ============================================================================
var unit_footprints: Dictionary = {}  # unit_id -> Array[Vector2i] (AUTHORITY)
var tile_units: Dictionary = {}       # Vector2i -> String (for fast lookup)

# ============================================================================
# SIGNALS
# ============================================================================
signal unit_footprint_set(unit_id: String, footprint: Array[Vector2i])
signal unit_footprint_cleared(unit_id: String, old_footprint: Array[Vector2i])

# ============================================================================
# INITIALIZATION - Validation focused
# ============================================================================
func _ready():
	name = "TileManager"
	add_to_group("tile_managers")
	
	if not terrain_layer:
		push_error("TileManager: terrain_layer REQUIRED - this is the coordinate authority")
		set_process(false)
		return
	
	if not terrain_layer.tile_set:
		push_error("TileManager: terrain_layer must have a TileSet assigned")
		set_process(false)
		return
	
	print("TileManager: Ready with TileMapLayer coordinate authority")
	print("  Tile size: %s" % get_tile_size())

# ============================================================================
# COORDINATE CONVERSION - Pure TileMapLayer delegation
# ============================================================================
func world_to_tile(world_pos: Vector2) -> Vector2i:
	"""Convert world position to tile coordinate - TILEMAP AUTHORITY"""
	if not terrain_layer:
		push_error("TileManager: No terrain_layer for coordinate conversion")
		return Vector2i.ZERO
	
	return terrain_layer.local_to_map(terrain_layer.to_local(world_pos))

func tile_to_world(tile_pos: Vector2i) -> Vector2:
	"""Convert tile coordinate to world position - TILEMAP AUTHORITY"""
	if not terrain_layer:
		push_error("TileManager: No terrain_layer for coordinate conversion")
		return Vector2.ZERO
	
	return terrain_layer.to_global(terrain_layer.map_to_local(tile_pos))

func get_tile_size() -> Vector2:
	"""Get tile size from TileMapLayer - TILEMAP AUTHORITY"""
	if not terrain_layer or not terrain_layer.tile_set:
		push_error("TileManager: No terrain_layer or tile_set")
		return Vector2(256, 256)  # Safe fallback
	
	return Vector2(terrain_layer.tile_set.tile_size)

func get_tile_bounds() -> Rect2i:
	"""Get the bounds of the tilemap"""
	if not terrain_layer:
		return Rect2i()
	
	return terrain_layer.get_used_rect()

# ============================================================================
# EFFECTS LAYER QUERIES - Restored functionality
# ============================================================================
func has_effect(coord: Vector2i) -> bool:
	"""Check if coordinate has effects tile"""
	if not effects_layer:
		return false
	return effects_layer.get_cell_source_id(coord) != -1

func get_item_object(coord: Vector2i) -> Variant:
	"""Get item object from effects layer"""
	return _get_effects_property(coord, "is_item", null)

func is_actionable(coord: Vector2i) -> bool:
	"""Check if effects tile is actionable"""
	return _get_effects_property(coord, "is_actionable", false)

func get_teleport_object(coord: Vector2i) -> Variant:
	"""Get teleport object from effects layer"""
	return _get_effects_property(coord, "teleport", null)

func _get_effects_property(coord: Vector2i, property: String, default_value: Variant) -> Variant:
	"""Get custom property from effects tile"""
	if not effects_layer:
		return default_value
	
	var tile_data = effects_layer.get_cell_tile_data(coord)
	if tile_data and tile_data.has_custom_data(property):
		return tile_data.get_custom_data(property)
	
	return default_value

# ============================================================================
# TERRAIN QUERIES - Unchanged, still TileManager's job
# ============================================================================
func has_terrain(coord: Vector2i) -> bool:
	"""Check if coordinate has terrain tile"""
	if not terrain_layer:
		return false
	return terrain_layer.get_cell_source_id(coord) != -1

func is_terrain_passable(coord: Vector2i) -> bool:
	"""Check if terrain tile is passable (ignoring units)"""
	if not terrain_layer:
		return false
	
	var tile_data = terrain_layer.get_cell_tile_data(coord)
	if not tile_data:
		return false
	
	if tile_data.has_custom_data("passable"):
		return bool(tile_data.get_custom_data("passable"))
	
	return false

func get_tile_type(coord: Vector2i) -> String:
	"""Get terrain type string"""
	return _get_terrain_property(coord, "type", "")

func get_defense_bonus(coord: Vector2i) -> int:
	"""Get terrain defense bonus"""
	return _get_terrain_property(coord, "defense_bonus", 0)

func is_healing_zone(coord: Vector2i) -> bool:
	"""Check if terrain provides healing"""
	return _get_terrain_property(coord, "is_healing_zone", false)

func is_hazard(coord: Vector2i) -> bool:
	"""Check if terrain is hazardous"""
	return _get_terrain_property(coord, "is_hazard", false)

func is_objective(coord: Vector2i) -> bool:
	"""Check if terrain is an objective"""
	return _get_terrain_property(coord, "is_objective", false)

func _get_terrain_property(coord: Vector2i, property: String, default_value: Variant) -> Variant:
	"""Get custom property from terrain tile"""
	if not terrain_layer:
		return default_value
	
	var tile_data = terrain_layer.get_cell_tile_data(coord)
	if tile_data and tile_data.has_custom_data(property):
		return tile_data.get_custom_data(property)
	
	return default_value

# ============================================================================
# UNIT OCCUPANCY TRACKING - Still TileManager's core responsibility
# ============================================================================
func set_unit_footprint(unit_id: String, footprint: Array[Vector2i]) -> bool:
	"""Set unit footprint - AUTHORITATIVE for unit positions"""
	if unit_id.is_empty() or footprint.is_empty():
		push_error("TileManager: Invalid unit_id or empty footprint")
		return false
	
	# Validate footprint can be placed
	if not can_unit_move_to_footprint(unit_id, footprint):
		print("TileManager: Cannot place unit %s at footprint %s" % [unit_id, footprint])
		return false
	
	# Store old footprint for signal
	var old_footprint = unit_footprints.get(unit_id, [])
	
	# Clear existing footprint if any
	_clear_unit_tiles(unit_id)
	
	# Set new footprint
	unit_footprints[unit_id] = footprint.duplicate()
	for tile in footprint:
		tile_units[tile] = unit_id
	
	# Emit signals
	if old_footprint.is_empty():
		unit_footprint_set.emit(unit_id, footprint)
		print("TileManager: Set initial footprint for %s: %s" % [unit_id, footprint])
	else:
		unit_footprint_set.emit(unit_id, footprint)
		print("TileManager: Updated footprint for %s from %s to %s" % [unit_id, old_footprint, footprint])
	
	return true

func get_unit_footprint(unit_id: String) -> Array[Vector2i]:
	"""Get unit footprint - AUTHORITATIVE"""
	var footprint = unit_footprints.get(unit_id, [])
	var typed_footprint: Array[Vector2i] = []
	typed_footprint.assign(footprint)
	return typed_footprint

func remove_unit(unit_id: String) -> bool:
	"""Remove unit completely"""
	if not unit_footprints.has(unit_id):
		return false
	
	var old_footprint = unit_footprints[unit_id].duplicate()
	_clear_unit_tiles(unit_id)
	unit_footprints.erase(unit_id)
	
	unit_footprint_cleared.emit(unit_id, old_footprint)
	print("TileManager: Removed unit %s" % unit_id)
	return true

func _clear_unit_tiles(unit_id: String) -> void:
	"""Internal: Clear unit from tile_units lookup"""
	var footprint = unit_footprints.get(unit_id, [])
	for tile in footprint:
		tile_units.erase(tile)

# ============================================================================
# OCCUPANCY QUERIES - Unchanged
# ============================================================================
func get_unit_at_tile(tile: Vector2i) -> String:
	"""Get unit ID occupying this tile"""
	return tile_units.get(tile, "")

func is_tile_occupied(tile: Vector2i) -> bool:
	"""Check if tile is occupied by a unit"""
	return tile_units.has(tile)
func get_all_unit_ids() -> Array[String]:
	"""Get all tracked unit IDs"""
	var ids: Array[String] = []
	ids.assign(unit_footprints.keys())
	return ids

func get_unit_count() -> int:
	"""Get number of tracked units"""
	return unit_footprints.size()

func has_unit(unit_id: String) -> bool:
	"""Check if unit is being tracked"""
	return unit_footprints.has(unit_id)

# ============================================================================
# VALIDATION - Simplified using direct tilemap queries
# ============================================================================
func is_valid_tile_coordinate(tile: Vector2i) -> bool:
	"""Check if tile coordinate exists and has terrain"""
	return has_terrain(tile)

func is_tile_passable(coord: Vector2i) -> bool:
	"""Check if tile is passable (terrain + not occupied)"""
	return is_terrain_passable(coord) and not is_tile_occupied(coord)

func is_tile_passable_for_unit(coord: Vector2i, unit_id: String) -> bool:
	"""Check if tile is passable for specific unit (allows own tiles)"""
	if not is_terrain_passable(coord):
		return false
	
	var occupant = get_unit_at_tile(coord)
	return occupant.is_empty() or occupant == unit_id

func can_unit_move_to_footprint(unit_id: String, footprint: Array[Vector2i]) -> bool:
	"""Check if unit can move to entire footprint"""
	for tile in footprint:
		if not is_tile_passable_for_unit(tile, unit_id):
			return false
	return true

# ============================================================================
# AREA QUERIES - Now using tilemap bounds + restored functionality
# ============================================================================
func get_passable_tiles_in_area(center: Vector2i, radius: int) -> Array[Vector2i]:
	"""Get all passable tiles in area (terrain passable + not occupied)"""
	var tiles: Array[Vector2i] = []
	var bounds = get_tile_bounds()
	
	for x in range(max(center.x - radius, bounds.position.x), min(center.x + radius + 1, bounds.end.x)):
		for y in range(max(center.y - radius, bounds.position.y), min(center.y + radius + 1, bounds.end.y)):
			var coord = Vector2i(x, y)
			if is_tile_passable(coord):
				tiles.append(coord)
	
	return tiles

func get_units_in_area(center: Vector2i, radius: int) -> Array[String]:
	"""Get units within radius of center tile"""
	var units: Array[String] = []
	
	for unit_id in unit_footprints.keys():
		var footprint = unit_footprints[unit_id]
		for tile in footprint:
			var distance = abs(center.x - tile.x) + abs(center.y - tile.y)
			if distance <= radius:
				if unit_id not in units:
					units.append(unit_id)
				break
	
	return units

func get_terrain_in_area(center: Vector2i, radius: int) -> Array[Vector2i]:
	"""Get all coordinates with terrain in area - RESTORED"""
	var coords: Array[Vector2i] = []
	var bounds = get_tile_bounds()
	
	for x in range(max(center.x - radius, bounds.position.x), min(center.x + radius + 1, bounds.end.x)):
		for y in range(max(center.y - radius, bounds.position.y), min(center.y + radius + 1, bounds.end.y)):
			var coord = Vector2i(x, y)
			if has_terrain(coord):
				coords.append(coord)
	
	return coords

# ============================================================================
# BULK VALIDATION - RESTORED: For movement systems and performance
# ============================================================================
func are_all_passable(coords: Array[Vector2i]) -> bool:
	"""Check if all coordinates are passable"""
	for coord in coords:
		if not is_tile_passable(coord):
			return false
	return true

func filter_passable_tiles(coords: Array[Vector2i]) -> Array[Vector2i]:
	"""Filter array to only passable coordinates"""
	var passable: Array[Vector2i] = []
	for coord in coords:
		if is_tile_passable(coord):
			passable.append(coord)
	return passable

func are_all_passable_for_unit(coords: Array[Vector2i], unit_id: String) -> bool:
	"""Check if all coordinates are passable for specific unit"""
	for coord in coords:
		if not is_tile_passable_for_unit(coord, unit_id):
			return false
	return true

# ============================================================================
# DEBUG - Updated for simplified system
# ============================================================================
func debug_state() -> void:
	"""Print debug information"""
	print("=== UNIFIED TILE MANAGER DEBUG ===")
	print("Architecture: Direct TileMapLayer Authority")
	print("Terrain Layer: %s" % (terrain_layer != null))
	if terrain_layer:
		print("  Has TileSet: %s" % (terrain_layer.tile_set != null))
		print("  Tile Size: %s" % get_tile_size())
		print("  Used Rect: %s" % get_tile_bounds())
	
	print("Units tracked: %d" % unit_footprints.size())
	print("Tiles occupied: %d" % tile_units.size())
	
	if unit_footprints.size() > 0:
		print("Unit footprints:")
		for unit_id in unit_footprints.keys():
			var footprint = unit_footprints[unit_id]
			print("  %s: %s (%d tiles)" % [unit_id, footprint, footprint.size()])
	
	print("===================================")

func validate_coordinate_system() -> bool:
	"""Validate coordinate conversion is working"""
	if not terrain_layer:
		return false
	
	# Test round-trip conversion
	var test_tiles = [Vector2i(0, 0), Vector2i(5, 5), Vector2i(-3, 7)]
	
	for test_tile in test_tiles:
		var world_pos = tile_to_world(test_tile)
		var converted_back = world_to_tile(world_pos)
		
		if converted_back != test_tile:
			push_error("TileManager: Coordinate round-trip failed for %s" % test_tile)
			return false
	
	print("TileManager: Coordinate system validated")
	return true
