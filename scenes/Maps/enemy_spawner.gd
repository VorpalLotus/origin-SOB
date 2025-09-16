# EnemySpawner.gd - Enemy Unit Factory for Battle
# ARCHITECTURE: Mimics GameUnitFactory pattern but targets BattleRegistry
# RESPONSIBILITIES: Create enemy GameUnitState instances from spawn points
# SCOPE: Battle-specific enemy creation (not army management)

extends Node
class_name EnemySpawner

# ============================================================================
# SIGNALS - SystemCoordinator Integration
# ============================================================================
signal initialized()  # Required by SystemCoordinator

# ============================================================================
# EXPORTS
# ============================================================================
@export var battle_events: BattleEventBus
@export var spawn_at_ready: bool = true
@export var spawn_delay: float = 0.5

# ============================================================================
# DEPENDENCIES
# ============================================================================
var battle_registry: BattleRegistry
var tile_manager: TileManager
var spawn_points: Array[EnemySpawnPoint] = []

# ============================================================================
# STATE
# ============================================================================
var is_initialized: bool = false
var created_enemies: Array[String] = []  # Track created instance IDs

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	print("👹 EnemySpawner: Starting up (Factory Pattern)...")
	_setup_dependencies()

func _setup_dependencies() -> void:
	"""Find required dependencies"""
	battle_registry = _find_battle_registry()
	if not battle_registry:
		push_error("❌ EnemySpawner: BattleRegistry not found")
		return
	
	tile_manager = _find_tile_manager()
	if not tile_manager:
		push_error("❌ EnemySpawner: TileManager not found")
		return
	
	_find_spawn_points()
	
	print("✅ EnemySpawner: Dependencies found - %d spawn points" % spawn_points.size())
	
	if spawn_at_ready:
		call_deferred("create_all_enemies_immediately")

func _find_battle_registry() -> BattleRegistry:
	"""Find battle registry"""
	var registry = get_node_or_null("/root/BattleRegistry")
	if registry:
		return registry as BattleRegistry
	
	var nodes = get_tree().get_nodes_in_group("battle_registry")
	if nodes.size() > 0:
		return nodes[0] as BattleRegistry
	
	return _search_for_type(get_tree().current_scene, "BattleRegistry") as BattleRegistry

func _find_tile_manager() -> TileManager:
	"""Find tile manager"""
	var managers = get_tree().get_nodes_in_group("tile_managers")
	if managers.size() > 0:
		return managers[0] as TileManager
	
	return _search_for_type(get_tree().current_scene, "TileManager") as TileManager

func _search_for_type(node: Node, type_name: String) -> Node:
	"""Recursively search for node of specific type"""
	if node.get_script() and node.get_script().get_global_name() == type_name:
		return node
	
	for child in node.get_children():
		var result = _search_for_type(child, type_name)
		if result:
			return result
	
	return null

func _find_spawn_points() -> void:
	"""Find all enemy spawn points and reset them for new battle"""
	spawn_points.clear()
	var nodes = get_tree().get_nodes_in_group("enemy_spawn_points")
	
	for node in nodes:
		if node is EnemySpawnPoint:
			node.reset_spawn()
			if node.can_spawn():
				spawn_points.append(node)
	
	print("👹 Found and reset %d enemy spawn points" % spawn_points.size())

# ============================================================================
# SYSTEMCOORDINATOR INTERFACE
# ============================================================================
func initialize_for_combat() -> void:
	"""Called by SystemCoordinator during loading phase"""
	if is_initialized:
		print("⚠️ EnemySpawner: Already initialized")
		initialized.emit()
		return
	
	print("🚀 EnemySpawner: Starting enemy creation...")
	
	_find_spawn_points()
	_clear_previous_data()
	
	await _create_all_enemies()
	
	is_initialized = true
	print("✅ EnemySpawner: Enemy creation complete - reporting to coordinator")
	initialized.emit()

# ============================================================================
# CORE CREATION API - CLEAN FACTORY PATTERN
# ============================================================================
func create_enemy_from_spawn_point(spawn_point: EnemySpawnPoint) -> GameUnitState:
	"""Create enemy GameUnitState from spawn point - CLEAN STANDARD INTERFACE"""
	if not spawn_point or not spawn_point.can_spawn():
		_emit_creation_failed("", "invalid_spawn_point")
		return null
	
	var template = spawn_point.get_enemy_template()
	if not template:
		_emit_creation_failed("", "no_template_assigned")
		return null
	
	var tile_pos = spawn_point.get_tile_position()
	var instance_id = "%s_%d" % [template.unit_id, Time.get_ticks_msec()]
	
	print("👹 Creating enemy: %s at %s" % [instance_id, tile_pos])
	
	# Create unit container
	var game_unit_state = GameUnitState.new(instance_id)
	
	# ONE STANDARD METHOD CALL - Factory doesn't know component details
	if not game_unit_state.initialize_from_template(template):
		_emit_creation_failed(instance_id, "initialization_failed")
		return null
	
	# Apply enemy-specific overrides
	if not _apply_enemy_overrides(game_unit_state, template, tile_pos):
		_emit_creation_failed(instance_id, "enemy_overrides_failed")
		return null
	
	# External system finalization
	if not _finalize_enemy_creation(game_unit_state, template, spawn_point):
		_emit_creation_failed(instance_id, "finalization_failed")
		return null
	
	spawn_point.mark_spawned()
	created_enemies.append(instance_id)
	
	print("✅ EnemySpawner: Created enemy: %s" % instance_id)
	return game_unit_state

func _apply_enemy_overrides(game_unit_state: GameUnitState, template: UnitD2, tile_pos: Vector2i) -> bool:
	"""Apply enemy-specific overrides to unit state"""
	# Override position component with spawn position - use correct property names
	var pos_comp = game_unit_state.get_position_component()
	if pos_comp:
		# Use the actual UnitPositionComponent properties
		pos_comp.set_map_position(tile_pos)  # This sets map_x, map_y and deployment_status
		pos_comp.footprint_size = template.footprint_size if template.footprint_size != Vector2i.ZERO else Vector2i(1, 1)
		
		# Note: TileManager will be the authoritative source for actual position via footprint
		# This component just stores basic state for other systems to reference
	
	# Override faction to enemy
	var faction_comp = game_unit_state.get_faction_component()
	if faction_comp and faction_comp.has_method("set_faction"):
		faction_comp.set_faction("enemy")
	
	return true

func _finalize_enemy_creation(game_unit_state: GameUnitState, template: UnitD2, spawn_point: EnemySpawnPoint) -> bool:
	"""Handle external system registration - battle-specific"""
	var instance_id = game_unit_state.unit_id
	
	# Register with BattleRegistry (enemy-specific registration)
	battle_registry.register_enemy_unit(instance_id, game_unit_state)
	
	# Register footprint with TileManager - expects Array[Vector2i]
	var footprint = _calculate_footprint(spawn_point.get_tile_position(), template)
	print("👹 Setting footprint for %s: %s" % [instance_id, footprint])
	
	if not tile_manager.set_unit_footprint(instance_id, footprint):
		push_error("Failed to set footprint for %s with footprint: %s" % [instance_id, footprint])
		return false
	
	# Use ComponentFinalizer if it exists for cross-system setup
	if ComponentFinalizer:
		return ComponentFinalizer.finalize_unit_components(instance_id, game_unit_state, template)
	
	return true

# ============================================================================
# BATCH CREATION - FACTORY PATTERN
# ============================================================================
func _create_all_enemies() -> void:
	"""Create all enemies from spawn points"""
	if spawn_points.is_empty():
		print("⚠️ EnemySpawner: No enemy spawn points found")
		return
	
	print("🏗️ EnemySpawner: Creating %d enemies" % spawn_points.size())
	
	if spawn_delay > 0:
		await get_tree().create_timer(spawn_delay).timeout
	
	var created_count = 0
	var failed_count = 0
	
	for spawn_point in spawn_points:
		var enemy_unit = create_enemy_from_spawn_point(spawn_point)
		if enemy_unit:
			created_count += 1
		else:
			failed_count += 1
	
	print("✅ EnemySpawner: Created %d enemies, %d failed" % [created_count, failed_count])
	
	# Notify battle events
	if battle_events:
		battle_events.enemy_spawning_completed.emit(created_count, _get_creation_summary())

func create_all_enemies_immediately() -> void:
	"""Immediate creation for testing"""
	print("🚀 EnemySpawner: Immediate enemy creation for testing...")
	await _create_all_enemies()

func create_enemies_from_templates(enemy_templates: Array[Dictionary]) -> Dictionary:
	"""Create multiple enemies from template data - {template: UnitD2, position: Vector2i}"""
	var results = {}
	
	for enemy_data in enemy_templates:
		var template = enemy_data.get("template") as UnitD2
		var position = enemy_data.get("position", Vector2i.ZERO)
		
		if not template:
			continue
		
		var instance_id = "%s_%d" % [template.unit_id, Time.get_ticks_msec()]
		var game_unit_state = GameUnitState.new(instance_id)
		
		var success = false
		if game_unit_state.initialize_from_template(template):
			if _apply_enemy_overrides(game_unit_state, template, position):
				# Register directly since no spawn point - ensure footprint is Array[Vector2i]
				battle_registry.register_enemy_unit(instance_id, game_unit_state)
				var footprint = _calculate_footprint(position, template)
				print("👹 Manual enemy footprint: %s -> %s" % [instance_id, footprint])
				tile_manager.set_unit_footprint(instance_id, footprint)
				created_enemies.append(instance_id)
				success = true
		
		results[instance_id] = {
			"success": success,
			"unit": game_unit_state if success else null
		}
	
	return results

# ============================================================================
# UTILITY METHODS
# ============================================================================
func _calculate_footprint(base_pos: Vector2i, template: UnitD2) -> Array[Vector2i]:
	"""Calculate enemy footprint tiles - TileManager expects Array[Vector2i]"""
	var footprint: Array[Vector2i] = []
	var size = template.footprint_size if template.footprint_size != Vector2i.ZERO else Vector2i(1, 1)
	
	# Create array of all tiles this unit occupies
	for x in size.x:
		for y in size.y:
			footprint.append(base_pos + Vector2i(x, y))
	
	return footprint

func _emit_creation_failed(instance_id: String, reason: String) -> void:
	"""Emit creation failed with error logging"""
	push_error("💥 EnemySpawner: %s - %s" % [reason, instance_id])

func _get_creation_summary() -> Dictionary:
	"""Get creation summary by template"""
	var summary = {}
	
	for instance_id in created_enemies:
		var unit_state = battle_registry.get_unit_state(instance_id) if battle_registry else null
		if unit_state:
			var identity_comp = unit_state.get_identity_component()
			var template_id = identity_comp.unit_name if identity_comp else "unknown"
			summary[template_id] = summary.get(template_id, 0) + 1
	
	return summary

# ============================================================================
# QUERIES AND STATUS
# ============================================================================
func get_created_enemy_ids() -> Array[String]:
	"""Get all created enemy instance IDs"""
	return created_enemies.duplicate()

func get_created_enemy_count() -> int:
	"""Get number of created enemies"""
	return created_enemies.size()

func get_spawner_status() -> Dictionary:
	"""Get current spawner status"""
	return {
		"is_initialized": is_initialized,
		"created_count": created_enemies.size(),
		"spawn_points_total": spawn_points.size(),
		"spawn_points_used": _count_used_spawn_points(),
		"has_battle_registry": battle_registry != null,
		"has_tile_manager": tile_manager != null,
		"architecture": "factory_pattern"
	}

func _count_used_spawn_points() -> int:
	"""Count how many spawn points have been used"""
	var used = 0
	for point in spawn_points:
		if point.is_spawned:
			used += 1
	return used

# ============================================================================
# CLEANUP AND RESET
# ============================================================================
func _clear_previous_data() -> void:
	"""Clear previous battle data"""
	created_enemies.clear()
	is_initialized = false
	print("🧹 EnemySpawner: Cleared previous battle data")

func clear_all_enemies() -> void:
	"""Clear created enemies from BattleRegistry - keep TileManager for visuals"""
	for instance_id in created_enemies:
		if battle_registry and battle_registry.has_method("unregister_unit"):
			battle_registry.unregister_unit(instance_id)
	
	for point in spawn_points:
		point.reset_spawn()
	
	created_enemies.clear()
	print("🧹 Cleared enemy data from BattleRegistry (kept TileManager for visuals)")

func reset_for_new_battle() -> void:
	"""Reset spawner for completely new battle"""
	for instance_id in created_enemies:
		if battle_registry and battle_registry.has_method("unregister_unit"):
			battle_registry.unregister_unit(instance_id)
		
		if tile_manager:
			tile_manager.remove_unit(instance_id)
	
	_clear_previous_data()
	_find_spawn_points()
	print("🔄 EnemySpawner: Full reset for new battle")

# ============================================================================
# DEBUG
# ============================================================================
func debug_created_enemies() -> void:
	"""Debug all created enemies"""
	print("=== CREATED ENEMIES DEBUG ===")
	print("Total: %d" % created_enemies.size())
	
	for instance_id in created_enemies:
		var unit_state = battle_registry.get_unit_state(instance_id) if battle_registry else null
		var footprint = tile_manager.get_unit_footprint(instance_id) if tile_manager else []
		
		print("%s:" % instance_id)
		print("  In BattleRegistry: %s" % (unit_state != null))
		print("  In TileManager: %s (footprint: %s)" % [footprint.size() > 0, footprint])
		
		if unit_state:
			var pos_comp = unit_state.get_position_component()
			if pos_comp:
				print("  Position: %s (deployed: %s)" % [pos_comp.tile_position, pos_comp.is_deployed])
	
	print("==============================")

func get_architecture_info() -> Dictionary:
	"""Get spawner architecture info"""
	return {
		"architecture_type": "factory_pattern",
		"pattern": "Mimics GameUnitFactory for battle context",
		"responsibilities": [
			"Create enemy GameUnitState from spawn points",
			"Register to BattleRegistry (not ArmyManager)",
			"Register footprints to TileManager",
			"Report to SystemCoordinator"
		],
		"factory_methods": [
			"create_enemy_from_spawn_point()",
			"create_enemies_from_templates()",
			"_apply_enemy_overrides()",
			"_finalize_enemy_creation()"
		],
		"target_registry": "BattleRegistry (battle-scoped)",
		"visual_system": "UnifiedVisualSpawner handles all visuals"
	}
