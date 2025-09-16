## ============================================================================
## SIMPLE TILEMAP GRID - Clean terrain data provider for Godot 4.4
## ============================================================================
## Purpose: Read terrain and effects data from TileMapLayers
## Architecture: Simple data accessor, no game logic
#class_name TileMapGrid
#extends Node2D
#
## --- CONFIG - Two layers maximum -----------------------------------------
#@export var terrain_layer: TileMapLayer    # Required: terrain with gameplay properties
#@export var effects_layer: TileMapLayer     # Optional: items, teleporters, actionables
#
## Fallback tile size (only used if terrain_layer missing)
#@export var fallback_tile_size: Vector2i = Vector2i(256, 256)
#
#func _ready() -> void:
	#name = "TileMapGrid"
	#add_to_group("tile_grids")
	#if terrain_layer == null:
		#push_warning("TileMapGrid: No terrain_layer assigned - grid will not function")
#
## --- CORE TERRAIN API ------------------------------------------------------
#
#func has_terrain(coord: Vector2i) -> bool:
	#"""Check if coordinate has terrain tile"""
	#if not terrain_layer:
		#return false
	#return terrain_layer.get_cell_source_id(coord) != -1
#
#func is_passable(coord: Vector2i) -> bool:
	#"""Check if terrain tile is passable for movement"""
	#if not terrain_layer:
		#return false
	#
	#var tile_data = terrain_layer.get_cell_tile_data(coord)
	#if not tile_data:
		#return false
	#
	## Must have explicit passable property
	#if tile_data.has_custom_data("passable"):
		#return bool(tile_data.get_custom_data("passable"))
	#
	## Default to impassable if no data
	#return false
#
## --- TERRAIN PROPERTIES ----------------------------------------------------
#
#func get_tile_type(coord: Vector2i) -> String:
	#"""Get terrain type string"""
	#return _get_terrain_property(coord, "type", "")
#
#func get_defense_bonus(coord: Vector2i) -> int:
	#"""Get terrain defense bonus"""
	#return _get_terrain_property(coord, "defense_bonus", 0)
#
#func is_healing_zone(coord: Vector2i) -> bool:
	#"""Check if terrain provides healing"""
	#return _get_terrain_property(coord, "is_healing_zone", false)
#
#func is_hazard(coord: Vector2i) -> bool:
	#"""Check if terrain is hazardous"""
	#return _get_terrain_property(coord, "is_hazard", false)
#
#func is_objective(coord: Vector2i) -> bool:
	#"""Check if terrain is an objective"""
	#return _get_terrain_property(coord, "is_objective", false)
#
#func _get_terrain_property(coord: Vector2i, property: String, default_value: Variant) -> Variant:
	#"""Get custom property from terrain tile"""
	#if not terrain_layer:
		#return default_value
	#
	#var tile_data = terrain_layer.get_cell_tile_data(coord)
	#if tile_data and tile_data.has_custom_data(property):
		#return tile_data.get_custom_data(property)
	#
	#return default_value
#
## --- EFFECTS LAYER API -----------------------------------------------------
#
#func has_effect(coord: Vector2i) -> bool:
	#"""Check if coordinate has effects tile"""
	#if not effects_layer:
		#return false
	#return effects_layer.get_cell_source_id(coord) != -1
#
#func get_item_object(coord: Vector2i) -> Variant:
	#"""Get item object from effects layer"""
	#return _get_effects_property(coord, "is_item", null)
#
#func is_actionable(coord: Vector2i) -> bool:
	#"""Check if effects tile is actionable"""
	#return _get_effects_property(coord, "is_actionable", false)
#
#func get_teleport_object(coord: Vector2i) -> Variant:
	#"""Get teleport object from effects layer"""
	#return _get_effects_property(coord, "teleport", null)
#
#func _get_effects_property(coord: Vector2i, property: String, default_value: Variant) -> Variant:
	#"""Get custom property from effects tile"""
	#if not effects_layer:
		#return default_value
	#
	#var tile_data = effects_layer.get_cell_tile_data(coord)
	#if tile_data and tile_data.has_custom_data(property):
		#return tile_data.get_custom_data(property)
	#
	#return default_value
#
## --- COORDINATE CONVERSION --------------------------------------------------
#
#func world_to_map(world_pos: Vector2) -> Vector2i:
	#"""Convert world position to map coordinate"""
	#if terrain_layer:
		#return terrain_layer.local_to_map(terrain_layer.to_local(world_pos))
	#
	## Fallback calculation
	#return Vector2i(int(world_pos.x) / fallback_tile_size.x, int(world_pos.y) / fallback_tile_size.y)
#
#func map_to_world(coord: Vector2i) -> Vector2:
	#"""Convert map coordinate to world position (center of tile)"""
	#if terrain_layer:
		#return terrain_layer.to_global(terrain_layer.map_to_local(coord))
	#
	## Fallback calculation
	#return Vector2(
		#coord.x * fallback_tile_size.x + fallback_tile_size.x * 0.5,
		#coord.y * fallback_tile_size.y + fallback_tile_size.y * 0.5
	#)
#
## --- MOVEMENT HELPERS -------------------------------------------------------
#
#func get_tile_size() -> Vector2i:
	#"""Get tile size from terrain layer or fallback"""
	#if terrain_layer and terrain_layer.tile_set:
		#return terrain_layer.tile_set.tile_size
	#return fallback_tile_size
#
## --- AREA QUERIES -----------------------------------------------------------
#
#func get_terrain_in_area(center: Vector2i, radius: int) -> Array[Vector2i]:
	#"""Get all coordinates with terrain in square area"""
	#var coords: Array[Vector2i] = []
	#
	#for x in range(center.x - radius, center.x + radius + 1):
		#for y in range(center.y - radius, center.y + radius + 1):
			#var coord = Vector2i(x, y)
			#if has_terrain(coord):
				#coords.append(coord)
	#
	#return coords
#
#func get_passable_in_area(center: Vector2i, radius: int) -> Array[Vector2i]:
	#"""Get all passable coordinates in square area"""
	#var coords: Array[Vector2i] = []
	#
	#for x in range(center.x - radius, center.x + radius + 1):
		#for y in range(center.y - radius, center.y + radius + 1):
			#var coord = Vector2i(x, y)
			#if is_passable(coord):
				#coords.append(coord)
	#
	#return coords
#
#func get_effects_in_area(center: Vector2i, radius: int) -> Array[Vector2i]:
	#"""Get all coordinates with effects in square area"""
	#var coords: Array[Vector2i] = []
	#
	#for x in range(center.x - radius, center.x + radius + 1):
		#for y in range(center.y - radius, center.y + radius + 1):
			#var coord = Vector2i(x, y)
			#if has_effect(coord):
				#coords.append(coord)
	#
	#return coords
#
## --- BATCH OPERATIONS -------------------------------------------------------
#
#func are_all_passable(coords: Array[Vector2i]) -> bool:
	#"""Check if all coordinates are passable"""
	#for coord in coords:
		#if not is_passable(coord):
			#return false
	#return true
#
#func filter_passable(coords: Array[Vector2i]) -> Array[Vector2i]:
	#"""Filter array to only passable coordinates"""
	#var passable: Array[Vector2i] = []
	#for coord in coords:
		#if is_passable(coord):
			#passable.append(coord)
	#return passable
#
#func get_path_length(coords: Array[Vector2i]) -> int:
	#"""Get movement cost for coordinate path (count of passable tiles)"""
	#var count = 0
	#for coord in coords:
		#if is_passable(coord):
			#count += 1
	#return count
#
## --- VALIDATION & DEBUG -----------------------------------------------------
#
#func validate_setup() -> Dictionary:
	#"""Validate grid configuration"""
	#var issues: Array[String] = []
	#
	#if not terrain_layer:
		#issues.append("No terrain_layer assigned")
	#elif not terrain_layer.enabled:
		#issues.append("Terrain layer is disabled")
	#
	#if effects_layer and not effects_layer.enabled:
		#issues.append("Effects layer assigned but disabled")
	#
	#return {
		#"valid": issues.is_empty(),
		#"issues": issues,
		#"has_terrain": terrain_layer != null,
		#"has_effects": effects_layer != null
	#}
#
#func debug_tile(coord: Vector2i) -> void:
	#"""Print comprehensive tile information"""
	#print("=== TILE DEBUG: %s ===" % coord)
	#
	## Terrain data
	#print("TERRAIN:")
	#print("  Has Terrain: %s" % has_terrain(coord))
	#if has_terrain(coord):
		#print("  Type: '%s'" % get_tile_type(coord))
		#print("  Passable: %s" % is_passable(coord))
		#print("  Defense Bonus: %d" % get_defense_bonus(coord))
		#print("  Healing Zone: %s" % is_healing_zone(coord))
		#print("  Hazard: %s" % is_hazard(coord))
		#print("  Objective: %s" % is_objective(coord))
	#
	## Effects data
	#print("EFFECTS:")
	#print("  Has Effect: %s" % has_effect(coord))
	#if has_effect(coord):
		#var item = get_item_object(coord)
		#var teleport = get_teleport_object(coord)
		#print("  Actionable: %s" % is_actionable(coord))
		#print("  Has Item: %s" % (item != null))
		#print("  Has Teleport: %s" % (teleport != null))
	#
	## Coordinate info
	#var world_pos = map_to_world(coord)
	#print("COORDINATES:")
	#print("  World Position: %s" % world_pos)
	#
	#print("=====================")
#
#func debug_layers() -> void:
	#"""Print layer configuration"""
	#print("=== TILEMAP LAYERS ===")
	#
	#if terrain_layer:
		#print("Terrain Layer: %s (enabled: %s)" % [terrain_layer.name, terrain_layer.enabled])
		#if terrain_layer.tile_set:
			#print("  Tile Size: %s" % terrain_layer.tile_set.tile_size)
	#else:
		#print("Terrain Layer: MISSING")
	#
	#if effects_layer:
		#print("Effects Layer: %s (enabled: %s)" % [effects_layer.name, effects_layer.enabled])
	#else:
		#print("Effects Layer: None")
	#
	#print("Fallback Tile Size: %s" % fallback_tile_size)
	#print("======================")
#
## --- COMPATIBILITY ALIASES --------------------------------------------------
#
#func tile_to_world(coord: Vector2i) -> Vector2:
	#"""Alias for map_to_world"""
	#return map_to_world(coord)
#
#func world_to_tile(world_pos: Vector2) -> Vector2i:
	#"""Alias for world_to_map"""
	#return world_to_map(world_pos)
