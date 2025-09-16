# ============================================================================
# TILE EFFECTS MANAGER - Event-Driven Movement Response System
# ============================================================================
# Role: Apply tile effects immediately when units move onto/off tiles
# Responsibilities:
#   - Respond to movement events from TileManager
#   - Apply effects while units occupy tiles (continuous)
#   - Remove effects when units leave tiles
#   - Work with unit footprints for multi-tile units
#   - Apply damage via DamageManager, status via StatusEffectsManager
#   - Manage stat modifiers via BattleStatsNode
# ============================================================================

extends Node
class_name TileEffectsManager

# ============================================================================
# SIGNALS - Movement response events
# ============================================================================
signal unit_entered_effect_tile(unit_id: String, tile_coord: Vector2i, effect_type: String)
signal unit_exited_effect_tile(unit_id: String, tile_coord: Vector2i, effect_type: String)
signal tile_effect_applied(unit_id: String, effect_type: String, value: int)
signal tile_effect_removed(unit_id: String, effect_type: String)

# ============================================================================
# DEPENDENCIES - Movement-based system
# ============================================================================
@export var tile_manager: TileManager           # Spatial authority & movement events
@export var battle_registry: BattleRegistry     # Unit data
@export var damage_manager: DamageManager       # Damage application
@export var status_effects_manager: StatusEffectsManager  # Status application
@export var battle_events: BattleEventBus       # Event coordination

# ============================================================================
# STATE TRACKING - Active effects per unit
# ============================================================================
var active_tile_effects: Dictionary = {}  # unit_id -> {tile_coord -> [effect_data]}
var unit_footprint_effects: Dictionary = {}  # unit_id -> {effect_type -> modifier_id}

# ============================================================================
# EFFECT DATA STRUCTURE
# ============================================================================
class ActiveTileEffect:
	var effect_type: String
	var source_tile: Vector2i
	var modifier_id: String = ""  # For stat modifiers
	var status_id: String = ""    # For status effects
	var value: int = 0
	
	func _init(type: String, tile: Vector2i, val: int = 0):
		effect_type = type
		source_tile = tile
		value = val

# ============================================================================
# INITIALIZATION - Connect to movement system
# ============================================================================
func _ready() -> void:
	name = "TileEffectsManager"
	print("TileEffectsManager: Event-driven movement response system ready")
	call_deferred("_connect_movement_events")

func _connect_movement_events() -> void:
	"""Connect to movement events from TileManager"""
	if tile_manager:
		# Connect to unit movement events
		if tile_manager.has_signal("unit_moved"):
			tile_manager.unit_moved.connect(_on_unit_moved)
		if tile_manager.has_signal("unit_positioned"):
			tile_manager.unit_positioned.connect(_on_unit_positioned)
		if tile_manager.has_signal("unit_removed"):
			tile_manager.unit_removed.connect(_on_unit_removed)
		
		print("TileEffectsManager: Connected to TileManager movement events")
	else:
		print("TileEffectsManager: WARNING - No TileManager reference for movement events")

# ============================================================================
# MOVEMENT EVENT HANDLERS - Core functionality
# ============================================================================
func _on_unit_moved(unit_id: String, from_tiles: Array[Vector2i], to_tiles: Array[Vector2i]) -> void:
	"""Handle unit movement - remove old effects, apply new effects"""
	print("TileEffectsManager: Unit %s moved from %s to %s" % [unit_id, from_tiles, to_tiles])
	
	# Remove effects from old tiles
	for tile_coord in from_tiles:
		_remove_tile_effects_for_unit(unit_id, tile_coord)
	
	# Apply effects from new tiles
	for tile_coord in to_tiles:
		_apply_tile_effects_for_unit(unit_id, tile_coord)

func _on_unit_positioned(unit_id: String, tiles: Array[Vector2i]) -> void:
	"""Handle unit initial positioning - apply effects"""
	print("TileEffectsManager: Unit %s positioned on %s" % [unit_id, tiles])
	
	for tile_coord in tiles:
		_apply_tile_effects_for_unit(unit_id, tile_coord)

func _on_unit_removed(unit_id: String, tiles: Array[Vector2i]) -> void:
	"""Handle unit removal - clean up all effects"""
	print("TileEffectsManager: Unit %s removed from %s" % [unit_id, tiles])
	
	for tile_coord in tiles:
		_remove_tile_effects_for_unit(unit_id, tile_coord)
	
	# Clean up tracking data
	active_tile_effects.erase(unit_id)
	unit_footprint_effects.erase(unit_id)

# ============================================================================
# TILE EFFECT APPLICATION - Per tile, per unit
# ============================================================================
func _apply_tile_effects_for_unit(unit_id: String, tile_coord: Vector2i) -> void:
	"""Apply all tile effects for unit on specific tile"""
	if not tile_manager or not tile_manager.has_terrain(tile_coord):
		return
	
	# Initialize tracking if needed
	if not active_tile_effects.has(unit_id):
		active_tile_effects[unit_id] = {}
	if not unit_footprint_effects.has(unit_id):
		unit_footprint_effects[unit_id] = {}
	
	var applied_effects: Array[ActiveTileEffect] = []
	
	# Check for different tile effect types
	if tile_manager.is_hazard(tile_coord):
		var effect = _apply_hazard_effect(unit_id, tile_coord)
		if effect:
			applied_effects.append(effect)
	
	if tile_manager.is_healing_zone(tile_coord):
		var effect = _apply_healing_zone_effect(unit_id, tile_coord)
		if effect:
			applied_effects.append(effect)
	
	var defense_bonus = tile_manager.get_defense_bonus(tile_coord)
	if defense_bonus > 0:
		var effect = _apply_defense_bonus_effect(unit_id, tile_coord, defense_bonus)
		if effect:
			applied_effects.append(effect)
	
	# Store applied effects for this tile
	if not applied_effects.is_empty():
		active_tile_effects[unit_id][tile_coord] = applied_effects
		print("TileEffectsManager: Applied %d effects to %s on tile %s" % 
			[applied_effects.size(), unit_id, tile_coord])

func _apply_hazard_effect(unit_id: String, tile_coord: Vector2i) -> ActiveTileEffect:
	"""Apply hazard damage or status effect"""
	var effect = ActiveTileEffect.new("hazard", tile_coord, 1)
	
	# Apply damage immediately via DamageManager
	if damage_manager:
		var damage_context = {
			"damage_type": "environmental",
			"damage": 1,
			"source": "tile_hazard_" + str(tile_coord),
			"damage_category": "environmental"
		}
		damage_manager.calculate_generic_damage("tile_hazard", unit_id, damage_context)
		print("TileEffectsManager: Applied hazard damage to %s at %s" % [unit_id, tile_coord])
	else:
		# Fallback: apply damage directly
		var battle_stats = battle_registry.get_battle_stats_node(unit_id)
		if battle_stats:
			battle_stats.take_damage_with_shield(1)
	
	unit_entered_effect_tile.emit(unit_id, tile_coord, "hazard")
	tile_effect_applied.emit(unit_id, "hazard_damage", 1)
	return effect

func _apply_healing_zone_effect(unit_id: String, tile_coord: Vector2i) -> ActiveTileEffect:
	"""Apply healing zone regeneration status"""
	var effect = ActiveTileEffect.new("healing_zone", tile_coord, 2)
	
	# Apply regeneration status via StatusEffectsManager
	if status_effects_manager:
		var success = status_effects_manager.apply_status_effect(
			unit_id, "regen", -1, "tile_healing_" + str(tile_coord), 1
		)
		if success:
			effect.status_id = "regen"
			print("TileEffectsManager: Applied healing zone regen to %s at %s" % [unit_id, tile_coord])
	else:
		# Fallback: apply healing directly
		var battle_stats = battle_registry.get_battle_stats_node(unit_id)
		if battle_stats:
			battle_stats.heal(2)
	
	unit_entered_effect_tile.emit(unit_id, tile_coord, "healing_zone")
	tile_effect_applied.emit(unit_id, "healing_zone", 2)
	return effect

func _apply_defense_bonus_effect(unit_id: String, tile_coord: Vector2i, bonus: int) -> ActiveTileEffect:
	"""Apply defense bonus via stat modifier"""
	var effect = ActiveTileEffect.new("defense_bonus", tile_coord, bonus)
	
	# Apply stat modifier via BattleStatsNode using proper StatModifier
	var battle_stats = battle_registry.get_battle_stats_node(unit_id)
	if battle_stats:
		# Use StatModifier factory method for proper initialization
		var source_id = "tile_defense_" + str(tile_coord)
		var modifier = StatModifier.create_add(
			StatKeys.Key.DEFENSE,  # Use StatKeys.Key enum
			bonus,                 # Defense bonus amount
			source_id,            # Source identifier
			-1                    # Infinite duration while on tile
		)
		
		var success = battle_stats.add_modifier(modifier)
		if success:
			effect.modifier_id = modifier.get_source_id()
			# Track for removal
			var effect_key = "defense_bonus_" + str(tile_coord)
			unit_footprint_effects[unit_id][effect_key] = modifier.get_source_id()
			
			print("TileEffectsManager: Applied +%d defense bonus to %s at %s" % 
				[bonus, unit_id, tile_coord])
		else:
			print("TileEffectsManager: Failed to apply defense modifier to %s" % unit_id)
	
	unit_entered_effect_tile.emit(unit_id, tile_coord, "defense_bonus")
	tile_effect_applied.emit(unit_id, "defense_bonus", bonus)
	return effect

# ============================================================================
# TILE EFFECT REMOVAL - When leaving tiles
# ============================================================================
func _remove_tile_effects_for_unit(unit_id: String, tile_coord: Vector2i) -> void:
	"""Remove all tile effects when unit leaves tile"""
	if not active_tile_effects.has(unit_id):
		return
	
	if not active_tile_effects[unit_id].has(tile_coord):
		return
	
	var effects_to_remove: Array[ActiveTileEffect] = active_tile_effects[unit_id][tile_coord]
	
	for effect in effects_to_remove:
		_remove_single_tile_effect(unit_id, effect)
	
	# Clean up tracking
	active_tile_effects[unit_id].erase(tile_coord)
	if active_tile_effects[unit_id].is_empty():
		active_tile_effects.erase(unit_id)
	
	print("TileEffectsManager: Removed %d effects from %s leaving %s" % 
		[effects_to_remove.size(), unit_id, tile_coord])

func _remove_single_tile_effect(unit_id: String, effect: ActiveTileEffect) -> void:
	"""Remove a specific tile effect"""
	match effect.effect_type:
		"hazard":
			# Hazard damage is instant, nothing to remove
			pass
		
		"healing_zone":
			# Remove regeneration status
			if status_effects_manager and not effect.status_id.is_empty():
				status_effects_manager.remove_status_effect(unit_id, effect.status_id, "left_tile")
		
		"defense_bonus":
			# Remove stat modifier
			if not effect.modifier_id.is_empty():
				var battle_stats = battle_registry.get_battle_stats_node(unit_id)
				if battle_stats:
					battle_stats.remove_modifier_by_source(effect.modifier_id)
					
					# Clean up tracking
					if unit_footprint_effects.has(unit_id):
						var effect_key = "defense_bonus_" + str(effect.source_tile)
						unit_footprint_effects[unit_id].erase(effect_key)
	
	unit_exited_effect_tile.emit(unit_id, effect.source_tile, effect.effect_type)
	tile_effect_removed.emit(unit_id, effect.effect_type)

# ============================================================================
# TICKER INTEGRATION - For turn-based scheduling if needed
# ============================================================================
func process_effects_phase() -> void:
	"""Called by TileEffectTicker if turn-based processing is needed"""
	print("TileEffectsManager: Turn-based processing requested - applying current tile effects")
	
	if not tile_manager or not battle_registry:
		print("TileEffectsManager: Missing dependencies for turn processing")
		return
	
	var living_units = battle_registry.get_living_units()
	var total_effects = 0
	
	for unit_id in living_units:
		var footprint = tile_manager.get_unit_footprint(unit_id)
		for tile_coord in footprint:
			# Apply ongoing effects (like healing zones doing periodic healing)
			_process_ongoing_tile_effects(unit_id, tile_coord)
			total_effects += 1
	
	print("TileEffectsManager: Processed %d tile positions during turn phase" % total_effects)

func _process_ongoing_tile_effects(unit_id: String, tile_coord: Vector2i) -> void:
	"""Process ongoing effects that trigger during turn phases"""
	if not tile_manager or not tile_manager.has_terrain(tile_coord):
		return
	
	# Example: Healing zones could provide additional healing during turn phase
	if tile_manager.is_healing_zone(tile_coord):
		var battle_stats = battle_registry.get_battle_stats_node(unit_id)
		if battle_stats:
			var heal_result = battle_stats.heal(1)
			if heal_result.change > 0:
				print("TileEffectsManager: Turn-phase healing +%d for %s at %s" % 
					[heal_result.change, unit_id, tile_coord])

# ============================================================================
# UTILITY AND STATUS METHODS
# ============================================================================
func get_unit_active_tile_effects(unit_id: String) -> Dictionary:
	"""Get all active tile effects for a unit"""
	return active_tile_effects.get(unit_id, {})

func has_unit_tile_effect(unit_id: String, effect_type: String) -> bool:
	"""Check if unit has specific tile effect type active"""
	if not active_tile_effects.has(unit_id):
		return false
	
	for tile_coord in active_tile_effects[unit_id].keys():
		var effects: Array[ActiveTileEffect] = active_tile_effects[unit_id][tile_coord]
		for effect in effects:
			if effect.effect_type == effect_type:
				return true
	
	return false

func get_total_active_effects() -> int:
	"""Get total count of active tile effects"""
	var total = 0
	for unit_id in active_tile_effects.keys():
		for tile_coord in active_tile_effects[unit_id].keys():
			total += active_tile_effects[unit_id][tile_coord].size()
	return total

# ============================================================================
# DEBUG AND STATUS
# ============================================================================
func debug_tile_effects() -> void:
	"""Debug all active tile effects"""
	print("=== TILE EFFECTS DEBUG ===")
	print("Total active effects: %d" % get_total_active_effects())
	print("Units with tile effects: %d" % active_tile_effects.size())
	
	for unit_id in active_tile_effects.keys():
		print("Unit %s:" % unit_id)
		for tile_coord in active_tile_effects[unit_id].keys():
			var effects: Array[ActiveTileEffect] = active_tile_effects[unit_id][tile_coord]
			print("  Tile %s: %d effects" % [tile_coord, effects.size()])
			for effect in effects:
				print("    - %s (value: %d)" % [effect.effect_type, effect.value])
	
	print("==========================")

func clear_all_tile_effects() -> void:
	"""Clear all tile effects - for testing/debugging"""
	print("TileEffectsManager: Clearing all active tile effects")
	
	# Remove all active effects properly
	for unit_id in active_tile_effects.keys():
		for tile_coord in active_tile_effects[unit_id].keys():
			var effects: Array[ActiveTileEffect] = active_tile_effects[unit_id][tile_coord]
			for effect in effects:
				_remove_single_tile_effect(unit_id, effect)
	
	# Clear tracking data
	active_tile_effects.clear()
	unit_footprint_effects.clear()
	
	print("TileEffectsManager: All tile effects cleared")

func get_system_status() -> Dictionary:
	"""Get system status for monitoring"""
	return {
		"has_tile_manager": tile_manager != null,
		"has_battle_registry": battle_registry != null,
		"has_damage_manager": damage_manager != null,
		"has_status_manager": status_effects_manager != null,
		"active_effects": get_total_active_effects(),
		"units_with_effects": active_tile_effects.size()
	}
