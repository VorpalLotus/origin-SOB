# UnifiedVisualSpawner.gd - Fire-and-Forget Visual Creation System
# RESPONSIBILITIES:
# - Spawn ALL unit visuals (player + enemy) in one go during loading phase
#sets all innital values 
# - Read from TileManager (unit positions) + BattleRegistry (visual data)
# - Report ready to SystemCoordinator when done
# - NO tracking, NO cleanup - just spawn and exit

extends Node
class_name UnifiedVisualSpawner

# ============================================================================
# SIGNALS - SystemCoordinator Integration
# ============================================================================
signal initialized()  # Required by SystemCoordinator

# ============================================================================
# EXPORTS
# ============================================================================
@export var base_unit_scene: PackedScene
@export var battle_units_parent: Node2D  # Assign in inspector
@export var tile_size: Vector2 = Vector2(256, 256)

# ============================================================================
# DEPENDENCIES
# ============================================================================
@export var tile_manager: TileManager
var battle_registry: BattleRegistry

# ============================================================================
# STATE
# ============================================================================
var is_initialized: bool = false

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	print("UnifiedVisualSpawner: Starting up...")
	_setup_dependencies()

func _setup_dependencies() -> void:
	"""Find all required dependencies"""
	# Only find TileManager if not assigned in inspector
	if not tile_manager:
		tile_manager = _find_tile_manager()
	
	if not tile_manager:
		push_error("UnifiedVisualSpawner: TileManager not found")
		return
	
	# Find BattleRegistry
	battle_registry = _find_battle_registry()
	if not battle_registry:
		push_error("UnifiedVisualSpawner: BattleRegistry not found")
		return
	
	# battle_units_parent should be assigned in inspector as a sibling node
	if not battle_units_parent:
		push_error("UnifiedVisualSpawner: BattleUnits parent not assigned in inspector")
		push_error("    Please assign a sibling Node2D from the scene root as the parent for spawned visuals")
		return
	
	# Validate it's actually a Node2D
	if not battle_units_parent is Node2D:
		push_error("UnifiedVisualSpawner: battle_units_parent must be a Node2D")
		return
	
	# Validate setup
	_validate_setup()
	
func _find_tile_manager() -> TileManager:
	"""Find TileManager in scene"""
	var managers = get_tree().get_nodes_in_group("tile_managers")
	if managers.size() > 0:
		return managers[0] as TileManager
	
	# Search scene tree
	return _search_for_type(get_tree().current_scene, "TileManager") as TileManager

func _find_battle_registry() -> BattleRegistry:
	"""Find BattleRegistry in scene"""
	# Try autoload first
	var registry = get_node_or_null("/root/BattleRegistry")
	if registry:
		return registry as BattleRegistry
	
	# Search scene tree
	return _search_for_type(get_tree().current_scene, "BattleRegistry") as BattleRegistry

func _search_for_type(node: Node, type_name: String) -> Node:
	"""Recursively search for node of specific type"""
	if node.get_script() and node.get_script().get_global_name() == type_name:
		return node
	
	for child in node.get_children():
		var result = _search_for_type(child, type_name)
		if result:
			return result
	
	return null

func _validate_setup() -> void:
	"""Validate all dependencies are found"""
	var missing: Array[String] = []
	
	if not tile_manager: missing.append("TileManager")
	if not battle_registry: missing.append("BattleRegistry")
	if not base_unit_scene: missing.append("base_unit_scene")
	if not battle_units_parent: missing.append("battle_units_parent")
	
	if missing.size() > 0:
		push_error("UnifiedVisualSpawner: Missing dependencies: %s" % str(missing))
	else:
		print("UnifiedVisualSpawner: All dependencies found")

# ============================================================================
# SYSTEMCOORDINATOR INTERFACE
# ============================================================================
func initialize_for_combat() -> void:
	"""Called by SystemCoordinator during loading phase"""
	if is_initialized:
		print("UnifiedVisualSpawner: Already initialized")
		initialized.emit()
		return
	
	print("UnifiedVisualSpawner: Starting visual spawning for combat...")
	
	# Spawn all visuals from current TileManager + BattleRegistry state
	await _spawn_all_visuals()
	
	# Mark as done and report to coordinator
	is_initialized = true
	print("UnifiedVisualSpawner: Visual spawning complete - reporting to coordinator")
	initialized.emit()

# ============================================================================
# MAIN VISUAL SPAWNING LOGIC
# ============================================================================
func _spawn_all_visuals() -> void:
	"""Main spawning logic - read TileManager, create visuals"""
	print("UnifiedVisualSpawner: Starting visual creation...")
	
	# Get all units from TileManager (source of truth for positions)
	var unit_ids = tile_manager.get_all_unit_ids()
	if unit_ids.is_empty():
		print("UnifiedVisualSpawner: No units found in TileManager")
		return
	
	print("UnifiedVisualSpawner: Found %d units in TileManager" % unit_ids.size())
	
	# Clear any existing visuals first
	_clear_existing_visuals()
	
	# Create visual for each unit
	var created_count = 0
	var failed_count = 0
	var collision_issues = 0
	
	for unit_id in unit_ids:
		var result = await _create_visual_for_unit(unit_id)
		if result.success:
			created_count += 1
			
			# VALIDATE COLLISION AFTER CREATION
			var visual = result.visual as BaseGameUnitNode
			if visual and not visual.validate_collision_setup():
				collision_issues += 1
				print("Collision validation failed for %s, attempting fix..." % unit_id)
				visual.force_collision_reattach()
		else:
			failed_count += 1
			push_error("Failed to create visual for %s: %s" % [unit_id, result.error])
	
	print("UnifiedVisualSpawner: Created %d visuals, %d failed, %d collision issues" % [created_count, failed_count, collision_issues])
	
	# If too many failures, this might indicate broken game state
	if failed_count > 0:
		push_warning("UnifiedVisualSpawner: %d visual creation failures detected" % failed_count)
	if collision_issues > 0:
		push_warning("UnifiedVisualSpawner: %d collision setup issues detected" % collision_issues)

func _create_visual_for_unit(unit_id: String) -> Dictionary:
	"""Create visual for single unit - CORE LOGIC"""
	# Step 1: Get footprint from TileManager (authority for position)
	var footprint = tile_manager.get_unit_footprint(unit_id)
	if footprint.is_empty():
		return {"success": false, "error": "no_footprint_in_tile_manager"}
	
	# Step 2: Get GameUnitState from BattleRegistry (authority for data)
	var unit_state = battle_registry.get_unit_state(unit_id)
	if not unit_state:
		# FAIL FAST: This means game state is broken
		assert(false, "BROKEN GAME STATE: Unit '%s' exists in TileManager but not in BattleRegistry!" % unit_id)
		return {"success": false, "error": "unit_in_tiles_but_not_in_registry"}
	
	# Step 3: Get IdentityComponent for visual data
	var identity_comp = unit_state.get_identity_component()
	if not identity_comp:
		# This is also a broken state - every unit should have identity
		push_error("BROKEN STATE: Unit '%s' has no IdentityComponent!" % unit_id)
		return {"success": false, "error": "no_identity_component"}
	
	# Step 4: Create the visual node
	var visual = await _create_visual_node(unit_id, unit_state, identity_comp, footprint)
	if not visual:
		return {"success": false, "error": "visual_node_creation_failed"}
	
	print("Created visual for: %s" % unit_id)
	return {"success": true, "visual": visual}

func _create_visual_node(unit_id: String, unit_state: GameUnitState, identity_comp: UnitIdentityComponent, footprint: Array[Vector2i]) -> Node:
	"""Create and setup visual node - NO REGISTRY TRACKING"""
	# Instantiate base visual
	var visual = base_unit_scene.instantiate() as BaseGameUnitNode
	if not visual:
		push_error("Failed to instantiate base_unit_scene")
		return null
	
	# Add to scene FIRST (required for collision setup)
	battle_units_parent.add_child(visual)
	
	# Wait one frame to ensure _ready() is called
	await get_tree().process_frame
	
	# Setup visual using BaseGameUnitNode's interface
	var display_name = identity_comp.get_display_name()
	var unit_size = _get_unit_size_from_state(unit_state)
	var is_enemy = battle_registry.is_enemy_unit(unit_id)
	
	visual.setup_visual(unit_id, display_name, unit_size, is_enemy)
	
	# Setup sprite/animation from identity component
	await _setup_visual_sprite(visual, identity_comp)
	
	# Position visual using footprint (BaseGameUnitNode handles this)
	visual.set_tile_footprint(footprint)
	
	# Setup health and shield values from unit state
	_setup_health_and_shield(visual, unit_state, unit_id)
	
	# FINAL VALIDATION
	if not visual.validate_collision_setup():
		print("Initial collision validation failed for %s" % unit_id)
		visual.force_collision_reattach()
	
	# NO REGISTRY - Other systems will find visuals by querying the scene tree
	# or through BaseGameUnitNode's unit_id property if needed
	
	return visual

# ============================================================================
# HEALTH AND SHIELD SETUP - UPDATED
# ============================================================================
func _setup_health_and_shield(visual: BaseGameUnitNode, unit_state: GameUnitState, unit_id: String) -> void:
	"""Setup health, shield, and charm hearts from unit state"""
	print("Setting up health/shield/hearts for %s..." % unit_id)
	
	# Try to get stats from BattleStatsNode (preferred) or fallback to component
	var health_values = _extract_health_values(unit_state, unit_id)
	var shield_values = _extract_shield_values(unit_state, unit_id)
	
	# Set health values (always set at least some values for testing)
	if health_values.max_health > 0:
		visual.set_health_values(health_values.current_health, health_values.max_health)
		print("Set health: %d/%d for %s" % [health_values.current_health, health_values.max_health, unit_id])
	else:
		# Fallback test values if no stats found
		visual.set_health_values(80, 80)  # Use realistic fallback values
		print("Using fallback health 80/80 for %s" % unit_id)
	
	# Set shield values (only if unit has shields)
	if shield_values.max_shield > 0:
		visual.set_shield_values(shield_values.current_shield, shield_values.max_shield)
		print("Set shield: %d/%d for %s" % [shield_values.current_shield, shield_values.max_shield, unit_id])
	else:
		print("No shields for %s" % unit_id)
	
	# Set charm hearts (ONLY for player units)
	if battle_registry.is_player_unit(unit_id):
		var heart_values = _extract_heart_values(unit_state, unit_id)
		if heart_values.max_hearts > 0:
			visual.set_heart_values(heart_values.current_hearts, heart_values.max_hearts)
			print("Set charm hearts: %d/%d for player unit %s" % [heart_values.current_hearts, heart_values.max_hearts, unit_id])
		else:
			# Fallback test values for player units without charm hearts data
			visual.set_heart_values(3, 5)  # Default test values
			print("Using fallback charm hearts 3/5 for player unit %s" % unit_id)
	else:
		# Enemy units get no charm hearts
		visual.set_heart_values(0, 0)
		print("No charm hearts for enemy unit %s" % unit_id)
	
	# Debug container setup after a frame
	visual.call_deferred("_debug_pip_setup")

func _extract_heart_values(unit_state: GameUnitState, unit_id: String) -> Dictionary:
	"""Extract charm hearts using BattleRegistry accessors"""
	var result = {"current_hearts": 0, "max_hearts": 0}
	
	if battle_registry.is_player_unit(unit_id):
		result.current_hearts = battle_registry.get_unit_current_hearts(unit_id)
		result.max_hearts = battle_registry.get_unit_max_hearts(unit_id)
	
	return result
func _extract_health_values(unit_state: GameUnitState, unit_id: String) -> Dictionary:
	"""Extract health from BattleStatsNode ONLY - no fallbacks"""
	var result = {"current_health": 1, "max_health": 1}  # Default to 1 HP minimum
	
	var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
	
	if battle_stats_node and battle_stats_node.stats:
		result.current_health = battle_stats_node.stats.current_hp
		result.max_health = battle_stats_node.stats.max_hp
		print("Health from BattleStatsNode: %d/%d for %s" % [result.current_health, result.max_health, unit_id])
	else:
		# No BattleStatsNode or invalid stats - use 1 HP (unit exists but not battle-ready)
		print("No valid BattleStatsNode for %s - using 1 HP default" % unit_id)
	
	return result
	
func _extract_shield_values(unit_state: GameUnitState, unit_id: String) -> Dictionary:
	"""Extract shield values - ONLY from BattleStatsNode (no fallback possible)"""
	var result = {"current_shield": 0, "max_shield": 0}
	
	var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
	
	if battle_stats_node:
		result.current_shield = battle_stats_node.current_shield
		result.max_shield = battle_stats_node.max_shield_value
	# NO FALLBACK - shields only exist in BattleStatsNode
	
	return result

# ============================================================================
# VISUAL SETUP AND POSITIONING - UPDATED FOR NEW SYSTEM
# ============================================================================
func _setup_visual_sprite(visual: BaseGameUnitNode, identity_comp: UnitIdentityComponent) -> void:
	"""Setup sprite/animation for visual from identity component - UPDATED"""
	print("Setting up sprite for %s..." % visual.get_unit_id())
	
	# NEW: Try to get SpriteFrames directly from identity component
	var sprite_frames = identity_comp.get_sprite_frames_for_animator()
	
	if sprite_frames and sprite_frames.get_animation_names().size() > 0:
		# Use animated sprite with idle as default
		print("Using SpriteFrames for %s with animations: %s" % [visual.get_unit_id(), sprite_frames.get_animation_names()])
		visual.set_animated_sprite(sprite_frames)
		
		# Play idle animation if available
		if sprite_frames.has_animation("idle"):
			visual.play_animation("idle")
		elif sprite_frames.get_animation_names().size() > 0:
			# Play first available animation as fallback
			visual.play_animation(sprite_frames.get_animation_names()[0])
	# Wait a frame for sprite changes to take effect
	await get_tree().process_frame

func _create_fallback_texture(unit_id: String) -> Texture2D:
	"""Create colored fallback texture"""
	var image = Image.create(256, 256, false, Image.FORMAT_RGB8)
	
	# Color based on unit type
	var color = Color.BLUE  # Default player color
	if battle_registry.is_enemy_unit(unit_id):
		color = Color.RED
	
	image.fill(color)
	
	var texture = ImageTexture.new()
	texture.set_image(image)
	
	print("Using colored fallback texture for: %s" % unit_id)
	return texture

# ============================================================================
# UTILITY METHODS
# ============================================================================
func _get_unit_size_from_state(unit_state: GameUnitState) -> Vector2i:
	"""Get unit size from position component"""
	var pos_comp = unit_state.get_position_component()
	if pos_comp and pos_comp.footprint_size != Vector2i.ZERO:
		return pos_comp.footprint_size
	
	return Vector2i(1, 1)  # Default size

func _clear_existing_visuals() -> void:
	"""Clear any existing visuals in the battle units parent"""
	if not battle_units_parent:
		return
	
	var children = battle_units_parent.get_children()
	for child in children:
		if child is BaseGameUnitNode:
			child.queue_free()
	
	print("Cleared existing visuals")

# ============================================================================
# DEBUG AND STATUS
# ============================================================================
func get_spawner_status() -> Dictionary:
	"""Get current spawner status"""
	return {
		"is_initialized": is_initialized,
		"tile_manager_connected": tile_manager != null,
		"battle_registry_connected": battle_registry != null,
		"battle_units_parent_valid": battle_units_parent != null and is_instance_valid(battle_units_parent),
		"base_scene_loaded": base_unit_scene != null,
		"architecture": "unified_fire_and_forget_spriteframes"
	}

func debug_spawner_state() -> void:
	"""Debug current spawner state"""
	print("=== UNIFIED VISUAL SPAWNER DEBUG (SpriteFrames System) ===")
	print("Initialized: %s" % is_initialized)
	print("Dependencies:")
	print("  TileManager: %s" % (tile_manager != null))
	print("  BattleRegistry: %s" % (battle_registry != null))
	print("  BattleUnits Parent: %s" % (battle_units_parent != null))
	print("  Base Scene: %s" % (base_unit_scene != null))
	
	if tile_manager:
		var unit_ids = tile_manager.get_all_unit_ids()
		print("Units in TileManager: %d" % unit_ids.size())
		for unit_id in unit_ids:
			var footprint = tile_manager.get_unit_footprint(unit_id)
			print("  %s: %s" % [unit_id, footprint])
	
	if battle_registry:
		print("Units in BattleRegistry: %d" % battle_registry.get_all_unit_ids().size())
		for unit_id in battle_registry.get_all_unit_ids():
			var identity_comp = battle_registry.get_unit_component(unit_id, "identity")
			var sprite_frames_info = "None"
			if identity_comp and identity_comp.has_method("get_sprite_frames_for_animator"):
				var sprite_frames = identity_comp.get_sprite_frames_for_animator()
				if sprite_frames:
					sprite_frames_info = "%d animations (%s)" % [sprite_frames.get_animation_names().size(), sprite_frames.get_animation_names()]
			
			var battle_stats = battle_registry.get_battle_stats_node(unit_id)
			var has_stats = battle_stats != null and battle_stats.stats != null
			var hp_info = ""
			if has_stats:
				hp_info = " (HP: %d/%d)" % [battle_stats.stats.current_hp, battle_stats.stats.max_hp]
			print("  %s: SpriteFrames=%s, BattleStatsNode=%s%s" % [unit_id, sprite_frames_info, has_stats, hp_info])
	
	if battle_units_parent:
		print("Visual nodes in scene:")
		for child in battle_units_parent.get_children():
			if child is BaseGameUnitNode:
				var visual = child as BaseGameUnitNode
				print("  %s: collision_working=%s, health=%d/%d" % [
					visual.get_unit_id(), 
					visual.is_collision_working(),
					visual.current_health,
					visual.max_health
				])
	
	print("===========================================================")

func validate_all_spawned_collisions() -> void:
	"""Validate collision for all spawned visuals (debug method)"""
	if not battle_units_parent:
		print("No battle units parent to validate")
		return
	
	print("Validating all spawned collision systems...")
	var total = 0
	var working = 0
	
	for child in battle_units_parent.get_children():
		if child is BaseGameUnitNode:
			var visual = child as BaseGameUnitNode
			total += 1
			if visual.validate_collision_setup():
				working += 1
			else:
				print("Collision broken for %s, attempting fix..." % visual.get_unit_id())
				visual.force_collision_reattach()
				if visual.validate_collision_setup():
					working += 1
					print("Fixed collision for %s" % visual.get_unit_id())
	
	print("Collision validation: %d/%d working" % [working, total])

func debug_sprite_frames_setup() -> void:
	"""Debug SpriteFrames setup for all units"""
	if not battle_registry or not tile_manager:
		print("Cannot debug SpriteFrames setup - missing dependencies")
		return
	
	print("=== SPRITEFRAMES SETUP DEBUG ===")
	
	var unit_ids = tile_manager.get_all_unit_ids()
	for unit_id in unit_ids:
		print("\nDebugging SpriteFrames for: %s" % unit_id)
		
		var unit_state = battle_registry.get_unit_state(unit_id)
		if not unit_state:
			print("  No unit state found")
			continue
		
		var identity_comp = unit_state.get_identity_component()
		if not identity_comp:
			print("  No identity component found")
			continue
		
		if identity_comp.has_method("get_sprite_frames_for_animator"):
			var sprite_frames = identity_comp.get_sprite_frames_for_animator()
			if sprite_frames:
				var animations = sprite_frames.get_animation_names()
				print("  SpriteFrames found with %d animations: %s" % [animations.size(), animations])
				
				# Validate required animations
				var required = ["idle", "walk", "attack", "charm"]
				var missing = []
				for anim in required:
					if not sprite_frames.has_animation(anim):
						missing.append(anim)
				
				if missing.size() > 0:
					print("  MISSING required animations: %s" % missing)
				else:
					print("  All required animations present")
			else:
				print("  No SpriteFrames assigned")
		else:
			print("  Identity component missing SpriteFrames accessor method")
		
		# Check fallback options
		if identity_comp.icon:
			print("  Icon available as fallback")
		if identity_comp.portrait:
			print("  Portrait available as fallback")
	
	print("=================================")

# ============================================================================
# MANUAL TRIGGERING (for debugging)
# ============================================================================
func force_spawn_visuals() -> void:
	"""Force spawn visuals (for debugging)"""
	print("DEBUG: Force spawning visuals...")
	await _spawn_all_visuals()
	print("DEBUG: Force spawn complete")
	validate_all_spawned_collisions()

func force_debug_health_setup() -> void:
	"""Force debug health setup for all spawned visuals"""
	if not battle_units_parent:
		print("No battle units parent to debug")
		return
	
	print("DEBUG: Health setup for all visuals...")
	
	for child in battle_units_parent.get_children():
		if child is BaseGameUnitNode:
			var visual = child as BaseGameUnitNode
			var unit_id = visual.get_unit_id()
			var unit_state = battle_registry.get_unit_state(unit_id)
			
			if unit_state:
				print("Re-setting up health for %s" % unit_id)
				_setup_health_and_shield(visual, unit_state, unit_id)
			else:
				print("No unit state for %s" % unit_id)
	
	print("DEBUG: Health setup complete")
