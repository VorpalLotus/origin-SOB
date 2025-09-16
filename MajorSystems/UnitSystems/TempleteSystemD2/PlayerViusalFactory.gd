# PlayerVisualFactory.gd - PLAYER VISUAL CREATION SYSTEM
# RESPONSIBILITIES:
# - Create player unit visuals from BattleRegistry battle copies
# - Handle deployment zone positioning for player units
# - Work WITH existing BattleRegistry, not replace it
# - Focus purely on visual creation for player units
#this system should need to await the fully deployment systems i think it may fire too soon before units are in registry maybe i should consoladate to a single factory.
extends Node
class_name PlayerVisualFactory

# ============================================================================
# SIGNALS
# ============================================================================
signal player_visual_created(unit_id: String, visual_node: Node)
signal player_visual_failed(unit_id: String, reason: String)
signal deployment_visuals_completed(deployed_count: int)

# ============================================================================
# EXPORTS
# ============================================================================
@export var base_unit_scene: PackedScene
@export var units_parent_path: NodePath = ^"../Units"
@export var tile_size: Vector2 = Vector2(256, 256)

# ============================================================================
# DEPENDENCIES - Player visual specific
# ============================================================================
var battle_registry: BattleRegistry # (should be using this to find the Identtity component in gameunitstate by unit_id that houses all data on where to find viusals, if not could use armymanager but at this point temp data is hosued in battleregistry (hofully)
var unit_node_registry: UnitNodeRegistry
var tile_manager: TileManager
var units_parent: Node2D #need to make this a inspetor frendly way to find the BattleUnit node2d

# ============================================================================
# STATE - Player visuals only
# ============================================================================
var player_visuals: Dictionary = {}  # unit_id -> visual_node

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	print("👑 PlayerVisualFactory: Initializing player visual creation system...")
	await _setup_dependencies()

func _setup_dependencies() -> void:
	"""Setup dependencies for player visual creation"""
	# Get autoloaded singletons
	unit_node_registry = UnitNodeRegistry
	
	# Find battle registry
	battle_registry = _find_battle_registry()
	if not battle_registry:
		push_error("❌ PlayerVisualFactory: BattleRegistry not found")
	
	# Find systems in scene
	tile_manager = _find_node_by_type("TileManager")
	
	_validate_setup()

func _ensure_units_parent() -> Node2D:
	"""Ensure units parent exists - create only when needed"""
	if units_parent and is_instance_valid(units_parent):
		return units_parent
	
	# Try to find existing first
	units_parent = get_node_or_null(units_parent_path)
	if units_parent:
		return units_parent
	
	# Create new one
	var parent = Node2D.new()
	parent.name = "Units"
	
	# Use call_deferred to avoid "Parent node is busy" error
	get_parent().call_deferred("add_child", parent)
	await get_tree().process_frame
	
	units_parent = parent
	return parent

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

func _find_battle_registry() -> BattleRegistry:
	"""Find battle registry in scene"""
	# Try parent first
	var registry = get_parent().find_child("BattleRegistry", false, false) as BattleRegistry
	if registry:
		return registry
	
	# Search in scene tree
	return _search_for_type(get_tree().current_scene, "BattleRegistry") as BattleRegistry

func _validate_setup() -> void:
	"""Validate required dependencies for player visual creation"""
	var missing: Array[String] = []
	
	if not battle_registry: missing.append("BattleRegistry")
	if not unit_node_registry: missing.append("UnitNodeRegistry")
	if not base_unit_scene: missing.append("base_unit_scene")
	
	if missing.size() > 0:
		push_error("❌ PlayerVisualFactory: Missing: %s" % str(missing))
	else:
		print("✅ PlayerVisualFactory: Setup complete")

# ============================================================================
# MAIN ENTRY POINTS - Visual creation from deployment
# ============================================================================
func create_player_visuals_from_deployment(deployment_assignments: Dictionary) -> bool:
	"""Create all player visuals from deployment assignments - MAIN ENTRY POINT"""
	print("👑 PlayerVisualFactory: Creating visuals for %d player deployments" % deployment_assignments.size())
	
	# Ensure units parent exists
	await _ensure_units_parent()
	
	# Clear previous visuals
	_clear_player_visuals()
	
	# Create visual for each deployment
	var created_count = 0
	for zone_id in deployment_assignments:
		var unit_id = deployment_assignments[zone_id]
		var position = _get_zone_position(zone_id)
		
		if await _create_single_player_visual(unit_id, position):
			created_count += 1
	
	deployment_visuals_completed.emit(created_count)
	
	var success = created_count > 0
	if success:
		print("✅ PlayerVisualFactory: Created %d player visuals" % created_count)
	else:
		print("❌ PlayerVisualFactory: No player visuals created")
	
	return success

func create_player_visual_by_id(unit_id: String, spawn_position: Vector2i) -> Node:
	"""Create single player visual by unit ID"""
	await _ensure_units_parent()
	
	var visual = await _create_single_player_visual(unit_id, spawn_position)
	return visual

# ============================================================================
# PLAYER VISUAL CREATION - Core functionality
# ============================================================================
func _create_single_player_visual(unit_id: String, spawn_position: Vector2i) -> Node:
	"""Create visual for single player unit from BattleRegistry"""
	# Get battle copy from BattleRegistry (NOT ArmyManager)
	var unit_state = battle_registry.get_unit_state(unit_id)
	if not unit_state:
		_emit_visual_failed(unit_id, "no_battle_state_in_registry")
		return null
	
	# Validate this is actually a player unit
	if not battle_registry.is_player_unit(unit_id):
		_emit_visual_failed(unit_id, "not_player_unit")
		return null
	
	# Update position in battle registry
	if not _update_player_position_in_registry(unit_id, spawn_position):
		_emit_visual_failed(unit_id, "position_update_failed")
		return null
	
	# Create the visual
	var visual = await _create_player_visual_node(unit_state, unit_id)
	if visual:
		player_visuals[unit_id] = visual
		player_visual_created.emit(unit_id, visual)
		print("✅ PlayerVisualFactory: Created visual for player: %s" % unit_id)
	else:
		_emit_visual_failed(unit_id, "visual_creation_failed")
	
	return visual

func _create_player_visual_node(unit_state: GameUnitState, unit_id: String) -> Node:
	"""Create visual node for player unit"""
	# Ensure units parent exists
	if not units_parent or not is_instance_valid(units_parent):
		await _ensure_units_parent()
	
	# Remove existing visual if present
	if unit_node_registry.has_unit_node(unit_id):
		var old_visual = unit_node_registry.get_unit_node(unit_id)
		if old_visual:
			old_visual.queue_free()
		unit_node_registry.unregister_node(unit_id)
	
	# Instantiate visual
	var visual = base_unit_scene.instantiate() as BaseGameUnitNode
	if not visual:
		push_error("❌ PlayerVisualFactory: Failed to create visual for %s" % unit_id)
		return null
	
	# Add to scene
	units_parent.add_child(visual)
	
	# Setup visual for player - using single-unit container
	var display_name = _get_player_display_name(unit_state)
	var unit_size = _get_player_unit_size(unit_state)
	
	visual.setup_for_battle(unit_id, display_name, unit_size, battle_registry, false, "")
	
	# Setup sprite/animation for player
	await _setup_player_visual_sprite(visual, unit_state)
	
	# Position visual
	_position_player_visual(visual, unit_state)
	
	# Register
	unit_node_registry.register_node(unit_id, visual)
	_register_player_with_tiles(unit_id, unit_state)
	
	return visual

func _setup_player_visual_sprite(visual: BaseGameUnitNode, unit_state: GameUnitState) -> void:
	"""Setup sprite/animation for player visual using unit state identity component"""
	# Get identity component from the single-unit container
	var identity_comp = unit_state.get_identity_component()
	
	if not identity_comp:
		_setup_player_fallback_sprite(visual, unit_state.unit_id)
		return
	
	# Set footprint size if available
	var position_comp = unit_state.get_position_component()
	if position_comp:
		visual.set_unitd2_footprint_size(position_comp.footprint_size)
	
	# Try to build sprite frames from identity component animation paths
	var sprite_frames = await _build_player_sprite_frames_from_identity(identity_comp)
	if sprite_frames and sprite_frames.get_animation_names().size() > 0:
		visual.use_animated_sprite(sprite_frames, "idle", "down")
	elif identity_comp.icon:
		visual.use_static_sprite_fallback(identity_comp.icon)
	elif identity_comp.portrait:
		visual.use_static_sprite_fallback(identity_comp.portrait)
	else:
		_setup_player_fallback_sprite(visual, unit_state.unit_id)

func _build_player_sprite_frames_from_identity(identity_comp: UnitIdentityComponent) -> SpriteFrames:
	"""Build SpriteFrames from identity component animation paths"""
	var frames = SpriteFrames.new()
	
	# Load essential animations from identity component
	var animations = {
		"idle": identity_comp.anim_idle_walk_path,
		"walk": identity_comp.anim_idle_walk_path,
		"attack": identity_comp.anim_attack_path,
		"charm": identity_comp.anim_charm_path,
		"cast": identity_comp.anim_cast_path,
		"defend": identity_comp.anim_defend_path,
		"item": identity_comp.anim_item_path
	}
	
	for anim_name in animations:
		var path = animations[anim_name]
		if not path.is_empty() and ResourceLoader.exists(path):
			await _add_animation(frames, anim_name, path)
	
	# Fallback to icon if no animations loaded
	if frames.get_animation_names().size() == 0 and identity_comp.icon:
		frames.add_animation("idle")
		frames.add_frame("idle", identity_comp.icon)
	
	return frames

func _add_animation(frames: SpriteFrames, name: String, path: String) -> void:
	"""Add animation from path to SpriteFrames"""
	var resource = await _load_resource_async(path)
	if not resource:
		return
	
	frames.add_animation(name)
	
	if resource is SpriteFrames:
		var source_anims = resource.get_animation_names()
		if source_anims.size() > 0:
			var source_name = source_anims[0]
			for i in resource.get_frame_count(source_name):
				var frame = resource.get_frame_texture(source_name, i)
				var duration = resource.get_frame_duration(source_name, i)
				frames.add_frame(name, frame, duration)
			
			frames.set_animation_speed(name, resource.get_animation_speed(source_name))
			frames.set_animation_loop(name, resource.get_animation_loop(source_name))
	
	elif resource is Texture2D:
		frames.add_frame(name, resource)

func _load_resource_async(path: String) -> Resource:
	"""Load resource asynchronously"""
	if ResourceLoader.has_cached(path):
		return ResourceLoader.load(path)
	
	# For now, use synchronous loading
	# In a full implementation, you'd use ResourceLoader.load_threaded_request()
	return ResourceLoader.load(path)

# ============================================================================
# BATTLE REGISTRY INTEGRATION
# ============================================================================
func _update_player_position_in_registry(unit_id: String, position: Vector2i) -> bool:
	"""Update player unit position in BattleRegistry"""
	var unit_state = battle_registry.get_unit_state(unit_id)
	if not unit_state:
		return false
	
	# Use single-unit container - no unit_id parameter needed
	var pos_comp = unit_state.get_position_component()
	if not pos_comp:
		return false
	
	pos_comp.tile_position = position
	pos_comp.is_deployed = position != Vector2i(-1, -1)
	pos_comp.movement_points_remaining = pos_comp.base_movement_range
	return true

# ============================================================================
# PLAYER-SPECIFIC UTILITIES - USING SINGLE-UNIT CONTAINERS
# ============================================================================
func _get_player_display_name(unit_state: GameUnitState) -> String:
	"""Get player display name from single-unit container"""
	# Try identity component first (has smart display logic)
	var identity_comp = unit_state.get_identity_component()
	if identity_comp:
		var display_name = identity_comp.get_display_name()
		if display_name != "Unknown Unit":
			return display_name
	
	# Try stats component
	var stats_comp = unit_state.get_stats_component()
	if stats_comp and "name" in stats_comp and not stats_comp.name.is_empty():
		return stats_comp.name
	
	# Fallback to unit ID
	return unit_state.unit_id

func _get_player_unit_size(unit_state: GameUnitState) -> Vector2i:
	"""Get player unit size from single-unit container"""
	# Try position component first
	var pos_comp = unit_state.get_position_component()
	if pos_comp and pos_comp.footprint_size != Vector2i.ZERO:
		return pos_comp.footprint_size
	
	# Default size
	return Vector2i(1, 1)

func _setup_player_fallback_sprite(visual: BaseGameUnitNode, unit_id: String) -> void:
	"""Setup fallback sprite for player"""
	var sprite_service = get_node_or_null("/root/UnitSpriteService")
	if sprite_service and sprite_service.has_method("get_unit_sprite"):
		var sprite = sprite_service.get_unit_sprite(unit_id)
		if sprite:
			visual.use_static_sprite_fallback(sprite)
			return
	
	# Last resort - create a colored rectangle
	print("⚠️ PlayerVisualFactory: Using colored fallback for '%s'" % unit_id)

# ============================================================================
# DEPLOYMENT ZONE INTEGRATION
# ============================================================================
func _get_zone_position(zone_id: String) -> Vector2i:
	"""Get position from deployment zone"""
	var zone = _find_deployment_zone(zone_id)
	if zone and zone.has_method("get_center_tile"):
		return zone.get_center_tile()
	
	print("❌ PlayerVisualFactory: Zone not found: %s" % zone_id)
	return Vector2i(-999, -999)

func _find_deployment_zone(zone_id: String) -> DeploymentZone:
	"""Find deployment zone by ID"""
	return _search_for_zone(get_tree().current_scene, zone_id)

func _search_for_zone(node: Node, zone_id: String) -> DeploymentZone:
	"""Recursively search for deployment zone"""
	if node is DeploymentZone and node.id == zone_id:
		return node
	
	for child in node.get_children():
		var result = _search_for_zone(child, zone_id)
		if result:
			return result
	
	return null

# ============================================================================
# POSITIONING AND REGISTRATION - USING SINGLE-UNIT CONTAINERS
# ============================================================================
func _position_player_visual(visual: BaseGameUnitNode, unit_state: GameUnitState) -> void:
	"""Position player visual based on unit state"""
	var pos_comp = unit_state.get_position_component()
	if not pos_comp:
		return
	
	var footprint = _get_footprint_tiles(pos_comp)
	visual.set_footprint_tiles(footprint)
	visual.global_position = _tile_to_world(pos_comp.tile_position)

func _get_footprint_tiles(pos_comp: UnitPositionComponent) -> Array[Vector2i]:
	"""Get player unit footprint tiles"""
	var tiles: Array[Vector2i] = []
	var base = pos_comp.tile_position
	var size = pos_comp.footprint_size
	
	for x in size.x:
		for y in size.y:
			tiles.append(base + Vector2i(x, y))
	
	return tiles

func _tile_to_world(tile_pos: Vector2i) -> Vector2:
	"""Convert tile to world position"""
	if tile_manager and tile_manager.has_method("tile_to_world"):
		return tile_manager.tile_to_world(tile_pos)
	
	return Vector2(tile_pos) * tile_size + tile_size * 0.5

func _register_player_with_tiles(unit_id: String, unit_state: GameUnitState) -> void:
	"""Register player unit with tile system"""
	if not tile_manager or not tile_manager.has_method("set_unit_footprint"):
		return
	
	var pos_comp = unit_state.get_position_component()
	if pos_comp and pos_comp.is_deployed:
		var footprint = _get_footprint_tiles(pos_comp)
		tile_manager.set_unit_footprint(unit_id, footprint)

# ============================================================================
# HELPER METHODS
# ============================================================================
func _emit_visual_failed(unit_id: String, reason: String) -> void:
	"""Emit visual creation failed signal with error logging"""
	push_error("💥 PlayerVisualFactory: %s - %s" % [reason, unit_id])
	player_visual_failed.emit(unit_id, reason)

# ============================================================================
# CLEANUP AND QUERIES
# ============================================================================
func _clear_player_visuals() -> void:
	"""Clear all player visuals"""
	for unit_id in player_visuals:
		var visual = player_visuals[unit_id]
		if visual and is_instance_valid(visual):
			visual.queue_free()
		unit_node_registry.unregister_node(unit_id)
	
	player_visuals.clear()

func get_player_visual(unit_id: String) -> Node:
	"""Get player visual by unit ID"""
	return player_visuals.get(unit_id)

func has_player_visual(unit_id: String) -> bool:
	"""Check if player visual exists"""
	return player_visuals.has(unit_id)

func get_deployed_player_count() -> int:
	"""Get number of deployed player visuals"""
	return player_visuals.size()

func get_player_visual_status() -> Dictionary:
	"""Get player visual factory status"""
	return {
		"player_visuals": player_visuals.size(),
		"battle_registry_available": battle_registry != null,
		"units_parent_valid": units_parent != null and is_instance_valid(units_parent)
	}

# ============================================================================
# BATTLE REGISTRY HELPERS
# ============================================================================
func get_all_player_units_from_registry() -> Array[String]:
	"""Get all player units from BattleRegistry"""
	if battle_registry:
		return battle_registry.get_player_units()
	return []

func is_unit_in_battle_registry(unit_id: String) -> bool:
	"""Check if unit exists in BattleRegistry"""
	if battle_registry:
		return battle_registry.is_player_unit(unit_id)
	return false
signal initialized
#this needs to be added
#func initialize_for_combat():
	## Setup visual components
	#create_unit_pools()
	#setup_materials()
	## When done
	#initialized.emit()

# ============================================================================
# DEBUG AND VALIDATION
# ============================================================================
func debug_unit_components(unit_id: String) -> void:
	"""Debug helper to check unit components"""
	print("=== DEBUG UNIT COMPONENTS: %s ===" % unit_id)
	
	var unit_state = battle_registry.get_unit_state(unit_id) if battle_registry else null
	if not unit_state:
		print("❌ No unit state in battle registry")
		return
	
	print("Unit ID in container: %s" % unit_state.unit_id)
	
	# Check identity component
	var identity_comp = unit_state.get_identity_component()
	if identity_comp:
		print("✅ Identity Component:")
		print("  Display Name: %s" % identity_comp.get_display_name())
		print("  Unit Name: %s" % identity_comp.unit_name)
		print("  Unit Title: %s" % identity_comp.unit_title)
		print("  Bloodline: %s" % identity_comp.get_bloodline_name())
		print("  Has Portrait: %s" % (identity_comp.portrait != null))
		print("  Has Icon: %s" % (identity_comp.icon != null))
		print("  Animation Paths:")
		print("    idle/Walk: %s" % identity_comp.anim_idle_walk_path)
		print("    Attack: %s" % identity_comp.anim_attack_path)
		print("    Charm: %s" % identity_comp.anim_charm_path)
	else:
		print("❌ No identity component")
	
	# Check position component
	var pos_comp = unit_state.get_position_component()
	if pos_comp:
		print("✅ Position Component:")
		print("  Tile Position: %s" % pos_comp.tile_position)
		print("  Footprint Size: %s" % pos_comp.footprint_size)
		print("  Is Deployed: %s" % pos_comp.is_deployed)
	else:
		print("❌ No position component")
	
	print("=================================")
