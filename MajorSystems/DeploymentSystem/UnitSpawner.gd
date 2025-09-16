# ============================================================================
# FLEXIBLE UnitSpawner.gd — Spawn Visual Nodes from Scene Templates
# ============================================================================
# PURPOSE: Instantiate unit visual nodes from PackedScene and place them in battle
# DOES: Creates new visual nodes, connects them to data, positions on tiles
# DOESN'T: Find existing nodes - it CREATES them!
# ============================================================================
extends Node
class_name UnitSpawner

# === Core Setup ===
@export var base_unit_scene: PackedScene  # Template scene to instantiate from

# === Possible Parent Paths (in priority order) ===
@export var possible_parent_paths: Array[String] = [
	"../Units",           # Relative to UnitSpawner
	"Units",              # Child of current parent
	"/root/BattleMap/Units",  # Absolute battle path
	"/root/WorldMap/Units",   # Absolute world path
	"../",                # Parent node as fallback
]

# === Dependencies ===
var units_parent_node: Node
var tile_manager: Node
var visual_registry: Node

# === Context Detection ===
var current_context: String = "unknown"

# ============================================================================
# INITIALIZATION
# ============================================================================

func _ready() -> void:
	_detect_context()
	_setup_dependencies()

func _detect_context() -> void:
	"""Detect what context we're running in"""
	var parent = get_parent()
	var current = parent
	
	while current:
		match current.get_class():
			"BattleMap":
				current_context = "battle"
				break
			"WorldMap":
				current_context = "world"
				break
			"DeploymentSystem":
				current_context = "deployment"
				break
		current = current.get_parent()
	
	print("🎯 UnitSpawner: Detected context '%s'" % current_context)

func _setup_dependencies():
	"""Find required dependencies with smart parent detection"""
	units_parent_node = _find_or_create_units_parent()
	tile_manager = _find_tile_manager()
	visual_registry = get_node_or_null("/root/UnitNodeRegistry")
	
	_validate_setup()

func _find_or_create_units_parent() -> Node:
	"""Find or create the parent node where spawned units will live"""
	
	# Try context-specific paths first
	var context_paths = _get_context_specific_paths()
	for path in context_paths:
		var parent = get_node_or_null(path)
		if parent:
			print("✅ UnitSpawner: Found context parent at '%s'" % path)
			return parent
	
	# Try configured possible paths
	for path in possible_parent_paths:
		var parent = get_node_or_null(path)
		if parent:
			print("✅ UnitSpawner: Found parent at '%s'" % path)
			return parent
	
	# Create Units node if needed
	return _create_units_parent()

func _get_context_specific_paths() -> Array[String]:
	"""Get paths specific to current context"""
	match current_context:
		"battle":
			return ["../BattleUnits", "../Units", "/root/BattleMap/Units"]
		"world":
			return ["../WorldUnits", "../Units", "/root/WorldMap/Units"]
		"deployment":
			return ["../DeploymentUnits", "../../Units", "../Units"]
		_:
			return ["../Units", "Units"]

func _create_units_parent() -> Node:
	"""Create Units parent node where spawned visuals will live"""
	var target_parent = get_parent()
	
	# Don't create under system nodes - go up one level
	if target_parent.get_class() in ["DeploymentSystem", "CombatSystem"]:
		target_parent = target_parent.get_parent()
	
	if not target_parent:
		push_error("UnitSpawner: No valid parent for Units container")
		return null
	
	# Create context-appropriate Units node
	var units_node = Node2D.new()
	match current_context:
		"battle":
			units_node.name = "BattleUnits"
		"world":
			units_node.name = "WorldUnits"
		"deployment":
			units_node.name = "DeploymentUnits"
		_:
			units_node.name = "SpawnedUnits"
	
	target_parent.add_child(units_node)
	print("🔧 UnitSpawner: Created '%s' container at %s" % [units_node.name, units_node.get_path()])
	return units_node

func _find_tile_manager() -> Node:
	"""Find TileManager for positioning"""
	var possible_paths = [
		"../TileManager",
		"/root/TileManager", 
		"/root/BattleMap/TileManager",
		"../../TileManager"
	]
	
	for path in possible_paths:
		var manager = get_node_or_null(path)
		if manager:
			print("✅ UnitSpawner: Found TileManager at '%s'" % path)
			return manager
	
	print("⚠️ UnitSpawner: TileManager not found - using fallback positioning")
	return null

func _validate_setup():
	"""Validate setup and warn about missing components"""
	if not base_unit_scene:
		push_error("UnitSpawner: base_unit_scene not assigned - cannot spawn units!")
		return
	
	if not units_parent_node:
		push_error("UnitSpawner: Could not find or create units parent")
		return
	
	if not visual_registry:
		push_warning("UnitSpawner: UnitNodeRegistry not found - spawned units won't be registered")
	
	print("✅ UnitSpawner: Ready to spawn units from %s into %s" % [
		base_unit_scene.resource_path.get_file() if base_unit_scene else "none",
		units_parent_node.name
	])

# ============================================================================
# DEPENDENCY INJECTION
# ============================================================================

func set_services(services: Dictionary):
	"""Override auto-detection with injected dependencies"""
	if services.has("UnitsParent"):
		units_parent_node = services.UnitsParent
		print("🔗 UnitSpawner: Units parent overridden via injection")
	
	if services.has("TileManager"):
		tile_manager = services.TileManager
		print("🔗 UnitSpawner: TileManager overridden via injection")
	
	if services.has("UnitNodeRegistry"):
		visual_registry = services.UnitNodeRegistry

# ============================================================================
# CORE API - SPAWN NEW VISUALS FROM SCENE TEMPLATE
# ============================================================================

func spawn_unit_visual(unit_id: String, tiles: Array[Vector2i]) -> Node:
	"""MAIN JOB: Instantiate new visual node from scene template and place it"""
	if unit_id.is_empty() or tiles.is_empty():
		push_error("UnitSpawner: Invalid spawn parameters - unit_id: '%s', tiles: %d" % [unit_id, tiles.size()])
		return null
	
	if not base_unit_scene:
		push_error("UnitSpawner: No base_unit_scene configured")
		return null
	
	if not units_parent_node:
		push_error("UnitSpawner: No parent node available for spawning")
		return null
	
	# Check if unit already spawned
	if _is_unit_already_spawned(unit_id):
		push_warning("UnitSpawner: Unit '%s' already spawned - despawning old instance" % unit_id)
		despawn_unit_visual(unit_id)
	
	print("🎬 UnitSpawner: Spawning new visual for '%s' on %d tiles" % [unit_id, tiles.size()])
	
	# 1. INSTANTIATE new visual from scene template
	var visual = base_unit_scene.instantiate()
	if not visual:
		push_error("UnitSpawner: Failed to instantiate base_unit_scene")
		return null
	
	# 2. Set up the visual identity
	visual.name = "%s_%s" % [unit_id, current_context]
	visual.set_meta("unit_id", unit_id)
	visual.set_meta("spawn_context", current_context)
	visual.set_meta("spawn_tiles", tiles)
	
	# 3. Add to scene tree
	units_parent_node.add_child(visual)
	
	# 4. Connect visual to data sources (let it pull what it needs)
	_setup_visual_data_connection(visual, unit_id)
	
	# 5. Position it on the tiles
	_position_visual_on_tiles(visual, tiles)
	
	# 6. Register with tile system
	_register_unit_on_tiles(unit_id, tiles)
	
	# 7. Register with visual registry
	_register_visual(unit_id, visual)
	
	print("✅ UnitSpawner: Successfully spawned '%s' at %s" % [unit_id, visual.get_path()])
	return visual

func spawn_unit_on_tiles(unit_id: String, tiles: Array[Vector2i]) -> bool:
	"""Legacy method name for compatibility"""
	var visual = spawn_unit_visual(unit_id, tiles)
	return visual != null

func despawn_unit_visual(unit_id: String) -> bool:
	"""Remove spawned visual and clean up references"""
	var visual = _find_spawned_visual(unit_id)
	if not visual:
		print("⚠️ UnitSpawner: Unit '%s' not found for despawning" % unit_id)
		return false
	
	# Get tiles before cleanup
	var tiles = visual.get_meta("spawn_tiles", []) as Array[Vector2i]
	
	print("🗑️ UnitSpawner: Despawning '%s'" % unit_id)
	
	# Unregister from tile system
	_unregister_unit_from_tiles(unit_id, tiles)
	
	# Unregister from visual registry
	_unregister_visual(unit_id)
	
	# Remove from scene tree
	visual.queue_free()
	
	return true

func despawn_unit(unit_id: String) -> bool:
	"""Legacy method name for compatibility"""
	return despawn_unit_visual(unit_id)

# ============================================================================
# VISUAL SETUP AND DATA CONNECTION
# ============================================================================

func _setup_visual_data_connection(visual: Node, unit_id: String):
	"""Connect spawned visual to data sources"""
	# The visual needs to know its unit ID to pull data
	if visual.has_method("set_unit_id"):
		visual.set_unit_id(unit_id)
	
	# If visual has setup method, call it
	if visual.has_method("setup_unit"):
		visual.setup_unit(unit_id)
	elif visual.has_method("initialize"):
		visual.initialize(unit_id)
	
	# The visual should handle its own data loading from ArmyManager, etc.
	print("🔗 UnitSpawner: Connected visual to data for unit '%s'" % unit_id)

func _position_visual_on_tiles(visual: Node, tiles: Array[Vector2i]):
	"""Position spawned visual at tile coordinates"""
	if not (visual is Node2D):
		push_warning("UnitSpawner: Spawned visual is not Node2D - cannot position")
		return
	
	# Convert tiles to world position
	var world_pos = _tiles_to_world_position(tiles)
	
	# Set visual position
	(visual as Node2D).global_position = world_pos
	
	# Tell visual about its footprint if it supports it
	if visual.has_method("set_footprint_tiles"):
		visual.set_footprint_tiles(tiles)
	elif visual.has_method("set_tiles"):
		visual.set_tiles(tiles)
	
	print("📍 UnitSpawner: Positioned visual at world pos %s (tiles: %s)" % [world_pos, tiles])

func _tiles_to_world_position(tiles: Array[Vector2i]) -> Vector2:
	"""Convert tiles to world position using TileManager"""
	if tiles.is_empty():
		return Vector2.ZERO
	
	# Use TileManager if available
	if tile_manager:
		if tile_manager.has_method("tiles_to_world_center"):
			return tile_manager.tiles_to_world_center(tiles)
		elif tile_manager.has_method("tile_to_world"):
			return tile_manager.tile_to_world(tiles[0])
		elif tile_manager.has_method("map_to_local"):
			return tile_manager.map_to_local(tiles[0])
	
	# Fallback: assume 64x64 tiles
	var center = Vector2.ZERO
	for tile in tiles:
		center += Vector2(tile)
	center /= tiles.size()
	return center * 64 + Vector2(32, 32)

# ============================================================================
# TILE SYSTEM INTEGRATION
# ============================================================================

func _register_unit_on_tiles(unit_id: String, tiles: Array[Vector2i]):
	"""Register unit placement with TileManager"""
	if not tile_manager:
		print("⚠️ UnitSpawner: No TileManager - unit placement not registered")
		return
	
	if tile_manager.has_method("set_unit_footprint"):
		tile_manager.set_unit_footprint(unit_id, tiles)
	elif tile_manager.has_method("place_unit"):
		tile_manager.place_unit(unit_id, tiles)
	elif tile_manager.has_method("occupy_tiles"):
		tile_manager.occupy_tiles(tiles, unit_id)
	
	print("📍 UnitSpawner: Registered '%s' on %d tiles with TileManager" % [unit_id, tiles.size()])

func _unregister_unit_from_tiles(unit_id: String, tiles: Array[Vector2i]):
	"""Unregister unit from tile system"""
	if not tile_manager:
		return
	
	if tile_manager.has_method("remove_unit_by_id"):
		tile_manager.remove_unit_by_id(unit_id)
	elif tile_manager.has_method("clear_unit"):
		tile_manager.clear_unit(unit_id)
	elif tile_manager.has_method("free_tiles"):
		tile_manager.free_tiles(tiles)
	
	print("📍 UnitSpawner: Unregistered '%s' from TileManager" % unit_id)

# ============================================================================
# VISUAL REGISTRY INTEGRATION
# ============================================================================

func _register_visual(unit_id: String, visual: Node):
	"""Register spawned visual in global registry"""
	if not visual_registry:
		return
	
	if visual_registry.has_method("register_node"):
		visual_registry.register_node(unit_id, visual)
	elif visual_registry.has_method("register_unit_node"):
		visual_registry.register_unit_node(unit_id, visual)
	
	print("📋 UnitSpawner: Registered '%s' visual in registry" % unit_id)

func _unregister_visual(unit_id: String):
	"""Unregister visual from global registry"""
	if not visual_registry:
		return
	
	if visual_registry.has_method("unregister_node"):
		visual_registry.unregister_node(unit_id)
	elif visual_registry.has_method("unregister_unit_node"):
		visual_registry.unregister_unit_node(unit_id)
	
	print("📋 UnitSpawner: Unregistered '%s' from visual registry" % unit_id)

# ============================================================================
# SPAWNED VISUAL LOOKUP
# ============================================================================

func _find_spawned_visual(unit_id: String) -> Node:
	"""Find spawned visual by unit ID"""
	# Try registry first
	if visual_registry:
		if visual_registry.has_method("get_unit_node"):
			var visual = visual_registry.get_unit_node(unit_id)
			if visual:
				return visual
		elif visual_registry.has_method("get_valid_unit_node"):
			var visual = visual_registry.get_valid_unit_node(unit_id)
			if visual:
				return visual
	
	# Fallback: search in units parent
	if units_parent_node:
		for child in units_parent_node.get_children():
			var child_unit_id = child.get_meta("unit_id", "")
			if child_unit_id == unit_id:
				return child
	
	return null

func _is_unit_already_spawned(unit_id: String) -> bool:
	"""Check if unit is already spawned"""
	return _find_spawned_visual(unit_id) != null

func get_unit_visual(unit_id: String) -> Node:
	"""Public method to get spawned visual"""
	return _find_spawned_visual(unit_id)

func has_visual(unit_id: String) -> bool:
	"""Check if unit has spawned visual"""
	return _is_unit_already_spawned(unit_id)

# ============================================================================
# BATCH OPERATIONS
# ============================================================================

func spawn_multiple_units(unit_data: Array) -> Array[Node]:
	"""Spawn multiple units from array of {unit_id, tiles}"""
	var results: Array[Node] = []
	
	for data in unit_data:
		var unit_id = data.get("unit_id", "")
		var tiles = data.get("tiles", [])
		
		if unit_id.is_empty() or tiles.is_empty():
			push_warning("UnitSpawner: Skipping invalid unit data: %s" % data)
			continue
		
		var visual = spawn_unit_visual(unit_id, tiles)
		if visual:
			results.append(visual)
	
	print("✅ UnitSpawner: Batch spawned %d/%d units" % [results.size(), unit_data.size()])
	return results

func despawn_all_in_context(context: String = "") -> int:
	"""Despawn all units in current or specified context"""
	var target_context = context if not context.is_empty() else current_context
	var despawned = 0
	
	if not units_parent_node:
		return 0
	
	# Get list of units to despawn (to avoid modifying collection while iterating)
	var units_to_despawn: Array[String] = []
	for child in units_parent_node.get_children():
		var unit_context = child.get_meta("spawn_context", "")
		if unit_context == target_context:
			var unit_id = child.get_meta("unit_id", "")
			if not unit_id.is_empty():
				units_to_despawn.append(unit_id)
	
	# Despawn them
	for unit_id in units_to_despawn:
		if despawn_unit_visual(unit_id):
			despawned += 1
	
	print("🧹 UnitSpawner: Despawned %d units from '%s' context" % [despawned, target_context])
	return despawned

func despawn_all() -> int:
	"""Despawn all spawned units"""
	return despawn_all_in_context("")

# ============================================================================
# DEBUG & STATUS
# ============================================================================

func get_status() -> Dictionary:
	"""Comprehensive status for debugging"""
	var spawned_count = 0
	var context_breakdown = {}
	var spawned_units: Array[String] = []
	
	if units_parent_node:
		spawned_count = units_parent_node.get_child_count()
		
		for child in units_parent_node.get_children():
			var unit_id = child.get_meta("unit_id", "unknown")
			var context = child.get_meta("spawn_context", "unknown")
			
			spawned_units.append(unit_id)
			context_breakdown[context] = context_breakdown.get(context, 0) + 1
	
	return {
		"context": current_context,
		"has_scene": base_unit_scene != null,
		"scene_path": base_unit_scene.resource_path if base_unit_scene else "none",
		"parent_node": units_parent_node.name if units_parent_node else "none", 
		"parent_path": units_parent_node.get_path() if units_parent_node else "none",
		"has_tile_manager": tile_manager != null,
		"has_registry": visual_registry != null,
		"spawned_count": spawned_count,
		"spawned_units": spawned_units,
		"context_breakdown": context_breakdown,
		"possible_paths": possible_parent_paths
	}
