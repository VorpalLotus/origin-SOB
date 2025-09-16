# ZoneToTileTranslator.gd - COMPLETE Zone to Tile Transfer
# RESPONSIBILITIES:
# - Read ONLY deployed units from DeploymentSystem.zone_assignments
# - Transfer pre-configured zone tiles (Vector2i arrays) to TileManager
# - Handle ALL tile footprint management and registration
# - Run during loading phase after PlayerDataLoader
# - Complete tile management solution

extends Node
class_name ZoneToTileTranslator

# ============================================================================
# ZONE DATA PRESERVATION
# ============================================================================
var preserved_zone_data: Dictionary = {}  # zone_id -> zone_tiles

func preserve_zone_data_before_cleanup() -> void:
	"""Preserve zone tile data before DeploymentSystem cleans up"""
	if not deployment_system:
		return
	
	preserved_zone_data.clear()
	var zone_assignments = deployment_system.zone_assignments
	
	for zone_id in zone_assignments:
		var zone = deployment_system.get_zone(zone_id)
		if zone and not zone.tiles.is_empty():
			preserved_zone_data[zone_id] = zone.tiles.duplicate()
			print("💾 ZoneToTileTranslator: Preserved %d tiles for zone %s" % [zone.tiles.size(), zone_id])

func _get_zone_tiles_from_completion_data(zone_id: String) -> Array[Vector2i]:
	"""Get zone tiles from preserved data or fallback methods"""
	# Try preserved data first
	if preserved_zone_data.has(zone_id):
		return preserved_zone_data[zone_id].duplicate()
	
	# Try to get from deployment system (if zones still exist)
	if deployment_system:
		var zone = deployment_system.get_zone(zone_id)
		if zone and not zone.tiles.is_empty():
			return zone.tiles.duplicate()
	
	# Try to get from deployment completion event data (if available)
	# This would require the BattleEventBus to preserve this data
	
	print("⚠️ ZoneToTileTranslator: No tile data available for zone %s" % zone_id)
	return []

# ============================================================================
# SIGNALS - SystemCoordinator Integration
# ============================================================================
signal initialized()  # Required by SystemCoordinator

# ============================================================================
# DEPENDENCIES
# ============================================================================
var deployment_system: DeploymentSystem
var tile_manager: TileManager
# NO battle_registry - we get unit data from ArmyManager only

# ============================================================================
# STATE
# ============================================================================
var is_initialized: bool = false

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	print("🔄 ZoneToTileTranslator: Starting up...")
	_setup_dependencies()

func _setup_dependencies() -> void:
	"""Find required dependencies"""
	# Find DeploymentSystem
	deployment_system = _find_node_by_type("DeploymentSystem")
	if not deployment_system:
		push_error("❌ ZoneToTileTranslator: DeploymentSystem not found")
		return
	
	# Find TileManager
	tile_manager = _find_tile_manager()
	if not tile_manager:
		push_error("❌ ZoneToTileTranslator: TileManager not found")
		return
	
	print("✅ ZoneToTileTranslator: Dependencies found")

func _find_node_by_type(type_name: String) -> Node:
	"""Find node by class name in scene tree"""
	var scene_root = get_tree().current_scene
	return _search_for_type(scene_root, type_name)

func _search_for_type(node: Node, type_name: String) -> Node:
	"""Recursively search for node of specific type"""
	if node.get_script() and node.get_script().get_global_name() == type_name:
		return node
	
	for child in node.get_children():
		var result = _search_for_type(child, type_name)
		if result:
			return result
	
	return null

func _find_tile_manager() -> TileManager:
	"""Find TileManager in scene"""
	var managers = get_tree().get_nodes_in_group("tile_managers")
	if managers.size() > 0:
		return managers[0] as TileManager
	
	return _search_for_type(get_tree().current_scene, "TileManager") as TileManager

# ============================================================================
# SYSTEMCOORDINATOR INTERFACE
# ============================================================================
func initialize_for_combat() -> void:
	"""Called by SystemCoordinator - translate zones to tile manager"""
	if is_initialized:
		print("⚠️ ZoneToTileTranslator: Already initialized")
		initialized.emit()
		return
	
	print("🚀 ZoneToTileTranslator: Starting zone to tile translation...")
	
	# Preserve zone data before potential cleanup
	preserve_zone_data_before_cleanup()
	
	# Do the translation work
	await _translate_zones_to_tiles()
	
	# Mark as done and report to coordinator
	is_initialized = true
	print("✅ ZoneToTileTranslator: Translation complete - reporting to coordinator")
	initialized.emit()

# ============================================================================
# MAIN TRANSLATION LOGIC
# ============================================================================
func _translate_zones_to_tiles() -> void:
	"""Main translation logic - ONLY deployed units to tile manager"""
	print("🔄 ZoneToTileTranslator: Reading final zone assignments...")
	
	# Get ONLY the deployed zone assignments (zone_id -> unit_id)
	var zone_assignments = deployment_system.zone_assignments
	if zone_assignments.is_empty():
		print("⚠️ ZoneToTileTranslator: No units deployed in zones")
		return
	
	print("📋 ZoneToTileTranslator: Found %d deployed units" % zone_assignments.size())
	
	# Clear tile manager first (clean slate)
	if tile_manager.has_method("clear_all_units"):
		tile_manager.clear_all_units()
	
	# Transfer each deployed unit
	var placed_count = 0
	var failed_count = 0
	
	for zone_id in zone_assignments:
		var unit_id = zone_assignments[zone_id]
		var success = await _transfer_unit_from_zone(unit_id, zone_id)
		if success:
			placed_count += 1
		else:
			failed_count += 1
	
	print("✅ ZoneToTileTranslator: Transferred %d units, %d failed" % [placed_count, failed_count])

func _transfer_unit_from_zone(unit_id: String, zone_id: String) -> bool:
	"""Transfer a deployed unit's zone tiles to tile manager with proper footprint"""
	# Get zone tiles from the deployment completion data (zones may be cleaned up)
	var zone_tiles = _get_zone_tiles_from_completion_data(zone_id)
	if zone_tiles.is_empty():
		print("❌ ZoneToTileTranslator: Zone '%s' has no tile data available" % zone_id)
		return false
	
	# Calculate the actual unit footprint within the zone
	var unit_footprint = _calculate_unit_footprint(unit_id, zone_tiles)
	
	# Transfer the calculated footprint to tile manager
	var success = _place_unit_footprint_in_tile_manager(unit_id, unit_footprint)
	if success:
		print("✅ ZoneToTileTranslator: %s → footprint %s" % [unit_id, unit_footprint])
	else:
		print("❌ ZoneToTileTranslator: Failed to transfer %s footprint" % unit_id)
	
	return success

func _calculate_unit_footprint(unit_id: String, zone_tiles: Array) -> Array[Vector2i]:
	"""Calculate the actual unit footprint within the zone tiles"""
	# Get unit footprint size from battle registry or fallback
	var unit_footprint_size = _get_unit_footprint_size(unit_id)
	
	if unit_footprint_size == Vector2i(1, 1):
		# Single tile unit - use zone center
		var center_tile = _get_zone_center_tile(zone_tiles)
		return [center_tile]
	
	# Multi-tile unit - fit footprint within zone
	return _fit_footprint_in_zone(unit_footprint_size, zone_tiles)

func _get_unit_footprint_size(unit_id: String) -> Vector2i:
	"""Get unit footprint size from ArmyManager only"""
	# Get from ArmyManager (the source of truth for player units)
	if ArmyManager:
		var position_comp = ArmyManager.get_unit_component(unit_id, "position")
		if position_comp:
			if position_comp.has_method("get_footprint_size"):
				var size = position_comp.get_footprint_size()
				print("📏 ZoneToTileTranslator: Unit %s footprint size: %s" % [unit_id, size])
				return size
			elif "footprint_size" in position_comp:
				var size = position_comp.footprint_size
				print("📏 ZoneToTileTranslator: Unit %s footprint size: %s" % [unit_id, size])
				return size
	
	# Final fallback
	print("⚠️ ZoneToTileTranslator: Could not determine footprint size for %s, using 1x1" % unit_id)
	return Vector2i(1, 1)

func _get_zone_center_tile(zone_tiles: Array) -> Vector2i:
	"""Get center tile of zone tiles"""
	if zone_tiles.is_empty():
		return Vector2i.ZERO
	
	var sum_x = 0
	var sum_y = 0
	for tile in zone_tiles:
		if tile is Vector2i:
			sum_x += tile.x
			sum_y += tile.y
		elif tile is Vector2:
			sum_x += int(tile.x)
			sum_y += int(tile.y)
	
	return Vector2i(sum_x / zone_tiles.size(), sum_y / zone_tiles.size())

func _fit_footprint_in_zone(footprint_size: Vector2i, zone_tiles: Array) -> Array[Vector2i]:
	"""Fit a unit footprint within zone tiles"""
	if zone_tiles.is_empty():
		return []
	
	# Convert zone tiles to Vector2i array
	var converted_tiles: Array[Vector2i] = []
	for tile in zone_tiles:
		if tile is Vector2i:
			converted_tiles.append(tile)
		elif tile is Vector2:
			converted_tiles.append(Vector2i(tile.x, tile.y))
	
	if converted_tiles.is_empty():
		return []
	
	# For single tile, just return center
	if footprint_size == Vector2i(1, 1):
		return [_get_zone_center_tile(converted_tiles)]
	
	# For larger footprints, try to fit a rectangle
	var zone_bounds = _get_zone_bounds(converted_tiles)
	var zone_min = zone_bounds["min"]
	var zone_max = zone_bounds["max"]
	
	# Calculate available space
	var available_width = zone_max.x - zone_min.x + 1
	var available_height = zone_max.y - zone_min.y + 1
	
	# Check if footprint fits
	if footprint_size.x > available_width or footprint_size.y > available_height:
		print("⚠️ ZoneToTileTranslator: Footprint %s too large for zone bounds, using available tiles" % footprint_size)
		# Return as many tiles as possible, starting from zone center
		var center = _get_zone_center_tile(converted_tiles)
		var result: Array[Vector2i] = [center]
		
		# Add adjacent tiles if available
		var required_tiles = footprint_size.x * footprint_size.y
		for tile in converted_tiles:
			if tile != center and result.size() < required_tiles:
				result.append(tile)
		
		return result
	
	# Calculate footprint position (centered if possible)
	var start_x = zone_min.x + (available_width - footprint_size.x) / 2
	var start_y = zone_min.y + (available_height - footprint_size.y) / 2
	
	# Generate footprint tiles
	var footprint: Array[Vector2i] = []
	for y in range(footprint_size.y):
		for x in range(footprint_size.x):
			var tile_pos = Vector2i(start_x + x, start_y + y)
			# Only include tiles that are actually in the zone
			if tile_pos in converted_tiles:
				footprint.append(tile_pos)
	
	# If we couldn't generate enough tiles, fall back to zone center
	if footprint.is_empty():
		footprint = [_get_zone_center_tile(converted_tiles)]
	
	return footprint

func _get_zone_bounds(tiles: Array[Vector2i]) -> Dictionary:
	"""Get bounding box of zone tiles"""
	if tiles.is_empty():
		return {"min": Vector2i.ZERO, "max": Vector2i.ZERO}
	
	var min_tile = tiles[0]
	var max_tile = tiles[0]
	
	for tile in tiles:
		min_tile.x = min(min_tile.x, tile.x)
		min_tile.y = min(min_tile.y, tile.y)
		max_tile.x = max(max_tile.x, tile.x)
		max_tile.y = max(max_tile.y, tile.y)
	
	return {"min": min_tile, "max": max_tile}

func _place_unit_footprint_in_tile_manager(unit_id: String, footprint: Array[Vector2i]) -> bool:
	"""Transfer exact footprint to tile manager"""
	if not tile_manager or footprint.is_empty():
		print("❌ ZoneToTileTranslator: Cannot place footprint - TileManager: %s, Footprint empty: %s" % [tile_manager != null, footprint.is_empty()])
		return false
	
	print("🔄 ZoneToTileTranslator: Attempting to place %s with footprint: %s" % [unit_id, footprint])
	
	# Try tile manager methods for footprint placement
	if tile_manager.has_method("set_unit_footprint"):
		print("  📍 Using set_unit_footprint method")
		var result = tile_manager.set_unit_footprint(unit_id, footprint)
		print("  📍 set_unit_footprint result: %s" % result)
		return result
	elif tile_manager.has_method("place_unit_at_tiles"):
		print("  📍 Using place_unit_at_tiles method")
		var result = tile_manager.place_unit_at_tiles(unit_id, footprint)
		print("  📍 place_unit_at_tiles result: %s" % result)
		return result
	elif tile_manager.has_method("place_unit_at_tile"):
		print("  📍 Using place_unit_at_tile method with first tile: %s" % footprint[0])
		var result = tile_manager.place_unit_at_tile(unit_id, footprint[0])
		print("  📍 place_unit_at_tile result: %s" % result)
		return result
	elif tile_manager.has_method("set_tile_occupant"):
		print("  📍 Using set_tile_occupant method for each tile")
		for tile_pos in footprint:
			tile_manager.set_tile_occupant(tile_pos, unit_id)
			print("    📍 Set occupant for tile %s" % tile_pos)
		return true
	else:
		print("❌ ZoneToTileTranslator: No compatible placement method in TileManager")
		print("❌ Available methods: %s" % tile_manager.get_method_list())
		return false

# ============================================================================
# ENHANCED ZONE MANAGEMENT
# ============================================================================
func get_deployment_tiles_for_unit(unit_id: String) -> Array[Vector2i]:
	"""Get deployment tiles for a specific unit from DeploymentSystem"""
	if not deployment_system:
		print("⚠️ ZoneToTileTranslator: No DeploymentSystem available")
		return []
	
	var zone_assignments = deployment_system.zone_assignments
	
	# Find which zone this unit is assigned to
	for zone_id in zone_assignments:
		if zone_assignments[zone_id] == unit_id:
			# Get the actual zone object to get its tiles
			var zone = deployment_system.get_zone(zone_id)
			if zone and not zone.tiles.is_empty():
				print("📍 ZoneToTileTranslator: Unit %s deployed to zone %s with tiles: %s" % [unit_id, zone_id, zone.tiles])
				return zone.tiles.duplicate()
			else:
				print("⚠️ ZoneToTileTranslator: Zone %s found but no tiles available" % zone_id)
				return []
	
	print("⚠️ ZoneToTileTranslator: Unit %s not found in deployment assignments" % unit_id)
	return []

func register_unit_footprint_with_tile_manager(unit_id: String) -> bool:
	"""Register a specific unit's footprint with TileManager"""
	# Get deployment tiles from DeploymentSystem assignments
	var deployment_tiles = get_deployment_tiles_for_unit(unit_id)
	if deployment_tiles.is_empty():
		print("⚠️ ZoneToTileTranslator: No deployment tiles for %s" % unit_id)
		return false
	
	# Calculate actual footprint
	var unit_footprint = _calculate_unit_footprint(unit_id, deployment_tiles)
	
	# Register footprint with TileManager
	var success = _place_unit_footprint_in_tile_manager(unit_id, unit_footprint)
	if success:
		print("📍 ZoneToTileTranslator: Registered %s footprint: %s" % [unit_id, unit_footprint])
	else:
		print("❌ ZoneToTileTranslator: Failed to register footprint for %s" % unit_id)
	
	return success

# ============================================================================
# PUBLIC API
# ============================================================================
func manually_translate_zones() -> int:
	"""Manually trigger translation (for testing)"""
	print("🔧 ZoneToTileTranslator: Manual translation triggered")
	await _translate_zones_to_tiles()
	
	# Count transferred units
	if tile_manager and tile_manager.has_method("get_all_unit_ids"):
		return tile_manager.get_all_unit_ids().size()
	
	return 0

func get_translator_status() -> Dictionary:
	"""Get current translator status"""
	return {
		"is_initialized": is_initialized,
		"deployment_system_found": deployment_system != null,
		"tile_manager_found": tile_manager != null,
		"army_manager_available": ArmyManager != null,
		"architecture": "army_manager_only_tile_manager"
	}

func register_single_unit(unit_id: String) -> bool:
	"""Register a single unit for testing purposes"""
	return register_unit_footprint_with_tile_manager(unit_id)

# ============================================================================
# DEBUG
# ============================================================================
func debug_translation_data() -> void:
	"""Debug current translation data"""
	print("=== ZONE TO TILE TRANSLATOR DEBUG ===")
	print("Initialized: %s" % is_initialized)
	print("Dependencies:")
	print("  DeploymentSystem: %s" % (deployment_system != null))
	print("  TileManager: %s" % (tile_manager != null))
	print("  ArmyManager: %s" % (ArmyManager != null))
	
	if deployment_system:
		var zone_assignments = deployment_system.zone_assignments
		print("Deployed units: %d" % zone_assignments.size())
		for zone_id in zone_assignments:
			var unit_id = zone_assignments[zone_id]
			var zone_tiles = _get_zone_tiles_from_completion_data(zone_id)
			var unit_footprint_size = _get_unit_footprint_size(unit_id)
			var calculated_footprint = _calculate_unit_footprint(unit_id, zone_tiles)
			
			print("  %s in %s:" % [unit_id, zone_id])
			print("    Zone tiles: %s (%d total)" % [zone_tiles, zone_tiles.size()])
			print("    Unit footprint size: %s" % unit_footprint_size)
			print("    Calculated footprint: %s" % calculated_footprint)
	
	if tile_manager and tile_manager.has_method("get_all_unit_ids"):
		var tile_units = tile_manager.get_all_unit_ids()
		print("Units in TileManager: %d" % tile_units.size())
		for unit_id in tile_units:
			if tile_manager.has_method("get_unit_footprint"):
				var footprint = tile_manager.get_unit_footprint(unit_id)
				print("  %s: %s" % [unit_id, footprint])
			elif tile_manager.has_method("get_unit_position"):
				var position = tile_manager.get_unit_position(unit_id)
				print("  %s: position %s" % [unit_id, position])
	
	print("=====================================")

func validate_translation_readiness() -> Dictionary:
	"""Validate system readiness for translation"""
	var issues: Array[String] = []
	var warnings: Array[String] = []
	
	if not deployment_system:
		issues.append("DeploymentSystem not found")
	if not tile_manager:
		issues.append("TileManager not found")
	if not ArmyManager:
		warnings.append("ArmyManager not found - cannot get unit footprint sizes")
	
	if deployment_system:
		var zone_assignments = deployment_system.zone_assignments
		if zone_assignments.is_empty():
			issues.append("No units deployed")
		
		for zone_id in zone_assignments:
			var unit_id = zone_assignments[zone_id]
			var zone_tiles = _get_zone_tiles_from_completion_data(zone_id)
			
			if zone_tiles.is_empty():
				issues.append("Zone %s has no tiles" % zone_id)
			
			var footprint_size = _get_unit_footprint_size(unit_id)
			if footprint_size == Vector2i(0, 0):
				warnings.append("Could not determine footprint size for %s" % unit_id)
	
	return {
		"is_ready": issues.is_empty(),
		"issues": issues,
		"warnings": warnings,
		"can_proceed": issues.is_empty()
	}
