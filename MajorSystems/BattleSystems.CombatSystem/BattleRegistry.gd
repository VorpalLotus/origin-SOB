# === BattleRegistry.gd (Clean Version) ===
# @role         Battle Data State Container + BattleStatsNode Manager
# @purpose      Manages temporary copies of GameUnitState for battles with reactive stats
# @architecture Pure data storage with automatic BattleStatsNode lifecycle management

extends Node
class_name BattleRegistry

# =============================================================================
# CORE STORAGE
# =============================================================================
var battle_unit_states: Dictionary = {}  # unit_id -> GameUnitState (battle copies)
var player_unit_ids: Array[String] = []
var enemy_unit_ids: Array[String] = []
var battle_started: bool = false
@export var tile_manager: TileManager 
@export var battle_event_bus: BattleEventBus
# =============================================================================
# BATTLE STATS NODE MANAGEMENT
# =============================================================================
@export var battle_stats_container: Node
var _battle_stats_nodes: Dictionary = {}  # unit_id -> BattleStatsNode
#the battle stat node is the athority of all current stats
#the battle stat node does not have this also is the athority all all non stat compoenents this is the athority of all things units 
# =============================================================================
#this regisrty is the athorthy of all units for lookup 
# UNIT REGISTRATION & BATTLE STATS CREATION
# =============================================================================

func register_player_unit(unit_id: String, unit_state: GameUnitState) -> void:
	"""Register player unit and create BattleStatsNode"""
	_register_unit(unit_id, unit_state, true)

func register_enemy_unit(unit_id: String, unit_state: GameUnitState) -> void:
	"""Register enemy unit and create BattleStatsNode"""
	_register_unit(unit_id, unit_state, false)
	
func _register_unit(unit_id: String, unit_state: GameUnitState, is_player: bool) -> void:
	"""Internal registration logic"""
	battle_unit_states[unit_id] = unit_state
	
	# Update faction lists
	if is_player:
		if not player_unit_ids.has(unit_id):
			player_unit_ids.append(unit_id)
		enemy_unit_ids.erase(unit_id)
	else:
		if not enemy_unit_ids.has(unit_id):
			enemy_unit_ids.append(unit_id)
		player_unit_ids.erase(unit_id)
	
	# DEBUG: Check charm component initialization state
	var charm_comp = unit_state.get_charm_hearts_component()
	if charm_comp:
		var is_initialized = false
		if "_initialized" in charm_comp:
			is_initialized = charm_comp._initialized
		
		var current_hearts = "unknown"
		var max_hearts = "unknown"
		
		if is_initialized:
			current_hearts = charm_comp.get_current_hearts() if charm_comp.has_method("get_current_hearts") else "no_method"
			max_hearts = charm_comp.get_max_hearts() if charm_comp.has_method("get_max_hearts") else "no_method"
		
		print("BattleRegistry: Unit %s charm component - initialized: %s, hearts: %s/%s" % [
			unit_id, is_initialized, current_hearts, max_hearts
		])
	else:
		print("BattleRegistry: Unit %s has NO charm component!" % unit_id)
	
	# Create BattleStatsNode and cache abilities
	_create_battle_stats_node(unit_id, unit_state)
	_cache_unit_abilities_for_battle(unit_id, unit_state)
	
	var faction = "player" if is_player else "enemy"
	print("%s BattleRegistry: Registered %s unit %s" % [
		"👤" if is_player else "🐉", faction, unit_id
	])
func unregister_unit(unit_id: String) -> void:
	"""Remove unit from registry and cleanup resources"""
	if not battle_unit_states.has(unit_id):
		return
	
	# Clear ability cache
	_clear_unit_ability_cache(unit_id)
	
	# Remove BattleStatsNode
	_remove_battle_stats_node(unit_id)
	
	# Remove from storage
	battle_unit_states.erase(unit_id)
	player_unit_ids.erase(unit_id)
	enemy_unit_ids.erase(unit_id)
	
	print("🗑️ BattleRegistry: Unregistered unit %s" % unit_id)
func set_tile_manager(tm: TileManager) -> void:
	"""Set the TileManager reference"""
	tile_manager = tm
	print("🗺️ BattleRegistry: Connected to TileManager")

# =============================================================================
# BATTLE STATS NODE LIFECYCLE
# =============================================================================
func _create_battle_stats_node(unit_id: String, unit_state: GameUnitState) -> BattleStatsNode:
	"""Create and configure BattleStatsNode"""
	if _battle_stats_nodes.has(unit_id):
		print("⚠️ BattleStatsNode already exists for %s" % unit_id)
		return _battle_stats_nodes[unit_id]
	
	if not battle_stats_container:
		push_error("❌ BattleRegistry: battle_stats_container not assigned!")
		return null
	
	var battle_node = BattleStatsNode.new()
	battle_node.unit_id = unit_id
	battle_node.name = "BattleStats_" + unit_id
	
	# Inject stats logic
	var stats_comp = unit_state.get_stats_component()
	if not stats_comp:
		push_error("❌ No stats component for unit %s" % unit_id)
		battle_node.queue_free()
		return null
	battle_node.stats = stats_comp
	
	# Inject the bus (preferred over autoload lookup) and let it self-connect
	if battle_event_bus:
		battle_node.battle_event_bus = battle_event_bus
	else:
		push_warning("BattleRegistry: battle_event_bus is not assigned; shield recharge won't fire.")
	
	# Initialize tracking before adding (safe either way)
	battle_node._initialize_tracking()
	
	# Add to scene and track
	battle_stats_container.add_child(battle_node)
	_battle_stats_nodes[unit_id] = battle_node
	
	# FIXED: Remove .bind(unit_id) since BattleStatsNode already emits unit_id as first parameter
	battle_node.hp_changed.connect(_on_unit_hp_changed)
	battle_node.stat_changed.connect(_on_unit_stat_changed)
	battle_node.shield_changed.connect(_on_unit_shield_changed)
	
	print("✅ BattleStatsNode created for %s" % unit_id)
	return battle_node

# And update the disconnect logic in _remove_battle_stats_node():
func _remove_battle_stats_node(unit_id: String) -> void:
	"""Remove BattleStatsNode and cleanup"""
	var battle_node = _battle_stats_nodes.get(unit_id)
	if not battle_node or not is_instance_valid(battle_node):
		_battle_stats_nodes.erase(unit_id)
		return
	
	# FIXED: Remove .bind() references in disconnect calls
	if battle_node.hp_changed.is_connected(_on_unit_hp_changed):
		battle_node.hp_changed.disconnect(_on_unit_hp_changed)
	if battle_node.stat_changed.is_connected(_on_unit_stat_changed):
		battle_node.stat_changed.disconnect(_on_unit_stat_changed)
	if battle_node.shield_changed.is_connected(_on_unit_shield_changed):
		battle_node.shield_changed.disconnect(_on_unit_shield_changed)
	
	battle_node.queue_free()
	_battle_stats_nodes.erase(unit_id)

# =============================================================================
# ABILITY CACHING FOR PERFORMANCE
# =============================================================================

func _cache_unit_abilities_for_battle(unit_id: String, unit_state: GameUnitState) -> void:
	"""Cache ability references for battle performance"""
	var abilities_comp = unit_state.get_abilities_component()
	if not abilities_comp:
		print("⚠️ No abilities component for %s - skipping cache" % unit_id)
		return
	
	if abilities_comp.has_method("cache_abilities_for_battle"):
		abilities_comp.cache_abilities_for_battle()
		print("⚡ Cached abilities for %s" % unit_id)
	else:
		print("📝 Component for %s doesn't support caching" % unit_id)

func _clear_unit_ability_cache(unit_id: String) -> void:
	"""Clear ability cache for a unit"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if abilities_comp and abilities_comp.has_method("clear_ability_cache"):
		abilities_comp.clear_ability_cache()

func clear_all_ability_caches() -> int:
	"""Clear ability caches for all units"""
	var cleared_count = 0
	for unit_id in battle_unit_states.keys():
		var abilities_comp = get_unit_component(unit_id, "abilities")
		if abilities_comp and abilities_comp.has_method("clear_ability_cache"):
			abilities_comp.clear_ability_cache()
			cleared_count += 1
	
	print("🧹 Cleared %d ability caches" % cleared_count)
	return cleared_count

# =============================================================================
# REACTIVE SYSTEM CALLBACKS
# =============================================================================

func _on_unit_hp_changed(unit_id: String, old_hp: int, new_hp: int, max_hp: int, died: bool, revived: bool) -> void:
	"""Handle HP changes for reactive systems"""
	print("💖 %s HP: %d→%d/%d died:%s revived:%s" % [unit_id, old_hp, new_hp, max_hp, died, revived])

func _on_unit_stat_changed(unit_id: String, stat_key: int, old_value: int, new_value: int) -> void:
	"""Handle stat changes for reactive systems"""
	var stat_name = StatKeys.key_to_name(stat_key) if StatKeys else str(stat_key)
	print("📊 %s %s: %d→%d" % [unit_id, stat_name, old_value, new_value])

# =============================================================================
# BATTLE STATS NODE ACCESS
# =============================================================================
func _on_unit_shield_changed(unit_id: String, old_shield: int, new_shield: int, max_shield: int, broken: bool, restored: bool) -> void:
	"""Handle shield changes for reactive systems"""
	print("🛡️ %s Shield: %d→%d/%d broken:%s restored:%s" % [unit_id, old_shield, new_shield, max_shield, broken, restored])

func get_battle_stats_node(unit_id: String) -> BattleStatsNode:
	"""Get BattleStatsNode for a unit"""
	return _battle_stats_nodes.get(unit_id, null)

func has_battle_stats_node(unit_id: String) -> bool:
	"""Check if unit has a valid BattleStatsNode"""
	var node = _battle_stats_nodes.get(unit_id)
	return node != null and is_instance_valid(node)

func get_all_battle_stats_nodes() -> Array[BattleStatsNode]:
	"""Get all valid BattleStatsNodes"""
	var nodes: Array[BattleStatsNode] = []
	for battle_node in _battle_stats_nodes.values():
		if is_instance_valid(battle_node):
			nodes.append(battle_node)
	return nodes

func initialize_all_battle_stats() -> void:
	"""Ensure all registered units have BattleStatsNodes"""
	if not battle_stats_container:
		push_error("❌ battle_stats_container not assigned!")
		return
	
	var created_count = 0
	for unit_id in battle_unit_states.keys():
		if not _battle_stats_nodes.has(unit_id):
			var unit_state = battle_unit_states[unit_id]
			if _create_battle_stats_node(unit_id, unit_state):
				created_count += 1
	
	print("✅ Created %d missing BattleStatsNodes" % created_count)

# =============================================================================
# UNIT STATE & COMPONENT ACCESS
# =============================================================================

func get_unit_state(unit_id: String) -> GameUnitState:
	"""Get unit's battle-specific GameUnitState"""
	return battle_unit_states.get(unit_id, null)

func has_unit(unit_id: String) -> bool:
	"""Check if unit exists in battle"""
	return battle_unit_states.has(unit_id)

func get_unit_component(unit_id: String, component_type: String):
	"""Get specific component from unit's GameUnitState"""
	var unit_state = get_unit_state(unit_id)
	if not unit_state:
		return null
	
	match component_type:
		"identity": return unit_state.get_identity_component()
		"stats": return unit_state.get_stats_component()
		"position": return unit_state.get_position_component()
		"abilities": return unit_state.get_abilities_component()
		"status": return unit_state.get_status_component()
		"runtime": return unit_state.get_runtime_component()
		"equipment": return unit_state.get_equipment_component()
		"romance": return unit_state.get_romance_component()
		"charm_hearts": return unit_state.get_charm_hearts_component()
		"bond": return unit_state.get_bond_component()
		"memory": return unit_state.get_memory_component()
		"pregnancy": return unit_state.get_pregnancy_component()
		"ai": return unit_state.get_ai_component()
		"faction": return unit_state.get_faction_component()
		"job": return unit_state.get_job_component()
		_:
			push_warning("Unknown component type: %s" % component_type)
			return null

# =============================================================================
# FACTION QUERIES
# =============================================================================

func is_player_unit(unit_id: String) -> bool:
	return player_unit_ids.has(unit_id)

func is_enemy_unit(unit_id: String) -> bool:
	return enemy_unit_ids.has(unit_id)

func get_player_units() -> Array[String]:
	return player_unit_ids.duplicate()

func get_enemy_units() -> Array[String]:
	return enemy_unit_ids.duplicate()

func get_units_by_faction(faction: String) -> Array[String]:
	"""Get units by faction name"""
	match faction.to_lower():
		"player": return get_player_units()
		"enemy": return get_enemy_units()
		_:
			# Search through units with faction components
			var result: Array[String] = []
			for unit_id in get_all_unit_ids():
				var faction_comp = get_unit_component(unit_id, "faction")
				if faction_comp and faction_comp.has_method("get_faction"):
					if faction_comp.get_faction() == faction:
						result.append(unit_id)
			return result

# =============================================================================
# UNIT QUERIES
# =============================================================================

func get_all_unit_ids() -> Array[String]:
	"""Get all registered unit IDs"""
	var unit_ids: Array[String] = []
	for key in battle_unit_states.keys():
		unit_ids.append(key as String)
	return unit_ids
# Add this to BattleRegistry.gd
func unit_exists(unit_id: String) -> bool:
	"""Check if unit exists in battle registry"""
	return has_unit(unit_id)  # You already have this method
	
func get_living_units() -> Array[String]:
	"""Get units with HP > 0"""
	var living: Array[String] = []
	for unit_id in battle_unit_states.keys():
		if is_unit_alive(unit_id):
			living.append(unit_id)
	return living

func get_alive_player_units() -> Array[String]:
	"""Get living player units"""
	var alive: Array[String] = []
	for unit_id in player_unit_ids:
		if is_unit_alive(unit_id):
			alive.append(unit_id)
	return alive

func get_alive_enemy_units() -> Array[String]:
	"""Get living enemy units"""
	var alive: Array[String] = []
	for unit_id in enemy_unit_ids:
		if is_unit_alive(unit_id):
			alive.append(unit_id)
	return alive

func get_alive_units_by_faction(faction: String) -> Array[String]:
	"""Get living units for faction"""
	match faction.to_lower():
		"player": return get_alive_player_units()
		"enemy": return get_alive_enemy_units()
		_:
			push_warning("Unknown faction: %s" % faction)
			return []

func get_units_at_position(position: Vector2i) -> Array[String]:
	"""Get units at specific tile position - updated to use TileManager"""
	if not tile_manager:
		push_warning("❌ BattleRegistry: tile_manager not assigned!")
		return []
	
	var unit_at_tile = tile_manager.get_unit_at_tile(position)
	if unit_at_tile.is_empty():
		return []
	
	# Only return living units
	if is_unit_alive(unit_at_tile):
		return [unit_at_tile]
	else:
		return []
func get_unit_tile_position_old(unit_id: String) -> Vector2i:
	"""DEPRECATED: Use get_unit_tile_position() instead"""
	push_warning("⚠️ get_unit_tile_position_old() is deprecated - position data should come from TileManager")
	var pos_comp = get_unit_component(unit_id, "position")
	return pos_comp.tile_position if pos_comp else Vector2i(-1, -1)

# =============================================================================
# CONVENIENCE ACCESSORS
# =============================================================================

func get_unit_display_name(unit_id: String) -> String:
	var identity_comp = get_unit_component(unit_id, "identity")
	return identity_comp.get_display_name() if identity_comp else unit_id

func get_unit_tile_position(unit_id: String) -> Vector2i:
	"""Get unit's tile position from TileManager (authoritative)"""
	if not tile_manager:
		push_warning("❌ BattleRegistry: tile_manager not assigned!")
		return Vector2i(-1, -1)
	
	var footprint = tile_manager.get_unit_footprint(unit_id)
	if footprint.is_empty():
		return Vector2i(-1, -1)
	
	# Return the first tile of the footprint (or center if you prefer)
	return footprint[0]
func get_unit_footprint(unit_id: String) -> Array[Vector2i]:
	"""Get unit's full footprint from TileManager"""
	if not tile_manager:
		push_warning("❌ BattleRegistry: tile_manager not assigned!")
		return []
	
	return tile_manager.get_unit_footprint(unit_id)
func get_unit_current_hp(unit_id: String) -> int:
	var stats_comp = get_unit_component(unit_id, "stats")
	return stats_comp.current_hp if stats_comp else 0

func is_unit_alive(unit_id: String) -> bool:
	return get_unit_current_hp(unit_id) > 0

# =============================================================================
# ABILITY SYSTEM INTEGRATION
# =============================================================================
func get_unit_equipped_active_ids(unit_id: String) -> Array[String]:
	print("=== BATTLE REGISTRY EQUIPPED ACTIVE TRACE ===")
	print("Requested unit_id: '%s'" % unit_id)
	
	var ab = get_unit_component(unit_id, "abilities")
	print("Abilities component: %s" % (ab != null))
	
	if not ab:
		print("No abilities component - returning empty array")
		print("=== END REGISTRY TRACE ===")
		return []
		
	print("Component type: %s" % ab.get_script().get_global_name() if ab.get_script() else "Unknown")
	
	# Check if component has the method
	if ab.has_method("get_equipped_active_abilities"):
		print("Using get_equipped_active_abilities() method")
		var result = ab.get_equipped_active_abilities()
		print("Method returned: %s (type: %s)" % [result, typeof(result)])
		var converted = _to_string_array(result)
		print("After conversion: %s" % str(converted))  # FIX: Use str()
		print("=== END REGISTRY TRACE ===")
		return converted
	else:
		print("Method not found, using direct property access")
		var prop = ab.get("equipped_active_abilities", [])
		print("Direct property: %s (type: %s)" % [prop, typeof(prop)])
		var converted = _to_string_array(prop)
		print("After conversion: %s" % str(converted))  # FIX: Use str()
		print("=== END REGISTRY TRACE ===")
		return converted
func get_unit_equipped_passive_ids(unit_id: String) -> Array[String]:
	var ab = get_unit_component(unit_id, "abilities")
	if not ab:
		return []
	if ab.has_method("get_equipped_passive_abilities"):
		return _to_string_array(ab.get_equipped_passive_abilities())
	return _to_string_array(ab.get("equipped_passive_abilities", []))

func get_unit_ability_status(unit_id: String, ability_id: String) -> Dictionary:
	"""Get comprehensive ability status for UI"""
	var ab = get_unit_component(unit_id, "abilities")
	if not ab or ability_id.is_empty():
		return {}
	
	var cooldown = ab.get_ability_cooldown(ability_id) if ab.has_method("get_ability_cooldown") else 0
	var uses = ab.get_ability_uses_remaining(ability_id) if ab.has_method("get_ability_uses_remaining") else -1
	var equipped = ab.has_ability_equipped(ability_id) if ab.has_method("has_ability_equipped") else false
	var can_use = ab.can_use_ability(ability_id) if ab.has_method("can_use_ability") else (cooldown <= 0 and uses != 0)
	
	return {
		"id": ability_id,
		"equipped": equipped,
		"on_cooldown": cooldown > 0,
		"cooldown_turns": cooldown,
		"uses_remaining": uses,
		"can_use": can_use,
	}

# High-performance cached ability access
func get_unit_cached_active_abilities(unit_id: String) -> Array[ActiveAbility]:
	"""Get cached active abilities (high performance)"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return []
	
	if abilities_comp.has_method("get_cached_active_abilities"):
		return abilities_comp.get_cached_active_abilities()
	
	# Fallback to ID lookup
	return lookup_active_abilities_by_ids(abilities_comp.get_equipped_active_abilities())

func get_unit_cached_passive_abilities(unit_id: String) -> Array[PassiveAbility]:
	"""Get cached passive abilities (high performance)"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return []
	
	if abilities_comp.has_method("get_cached_passive_abilities"):
		return abilities_comp.get_cached_passive_abilities()
	
	# Fallback to ID lookup
	return lookup_passive_abilities_by_ids(abilities_comp.get_equipped_passive_abilities())
	

func _to_string_array(value) -> Array[String]:
	"""Convert any array to string array"""
	var out: Array[String] = []
	if value is Array:
		for v in value:
			if v is String and not v.is_empty():
				out.append(v)
			elif v != null:
				var s = str(v)
				if not s.is_empty():
					out.append(s)
	return out
func lookup_active_abilities_by_ids(ability_ids: Array[String]) -> Array[ActiveAbility]:
	var out: Array[ActiveAbility] = []
	for id in ability_ids:
		var ab = DataManager.get_active_ability(id)  # Instance method call
		if ab: out.append(ab)
	return out

func lookup_passive_abilities_by_ids(ability_ids: Array[String]) -> Array[PassiveAbility]:
	var out: Array[PassiveAbility] = []
	for id in ability_ids:
		var ab = DataManager.get_passive_ability(id)  # Instance method call
		if ab: out.append(ab)
	return out

# =============================================================================
# BATTLE STATE MANAGEMENT
# =============================================================================

func start_battle() -> void:
	battle_started = true
	print("⚔️ Battle started with %d units" % battle_unit_states.size())

func end_battle() -> void:
	battle_started = false
	print("🏁 Battle ended")

func is_battle_active() -> bool:
	return battle_started

func clear_battle_data() -> void:
	"""Clear all battle data and cleanup resources"""
	# Clear ability caches
	clear_all_ability_caches()
	
	# Remove all BattleStatsNodes
	for unit_id in _battle_stats_nodes.keys():
		_remove_battle_stats_node(unit_id)
	_battle_stats_nodes.clear()
	
	# Clear battle data
	battle_unit_states.clear()
	player_unit_ids.clear()
	enemy_unit_ids.clear()
	battle_started = false
	
	print("🧹 Cleared all battle data and resources")

# =============================================================================
# VALIDATION & DEBUGGING
# =============================================================================

func validate_battle_stats_nodes() -> Dictionary:
	"""Validate BattleStatsNode integrity"""
	var issues: Array[String] = []
	var valid_count = 0
	
	for unit_id in battle_unit_states.keys():
		var battle_node = _battle_stats_nodes.get(unit_id)
		
		if not battle_node:
			issues.append("Missing BattleStatsNode for %s" % unit_id)
		elif not is_instance_valid(battle_node):
			issues.append("Invalid BattleStatsNode for %s" % unit_id)
		elif not battle_node.stats:
			issues.append("BattleStatsNode for %s has no stats component" % unit_id)
		else:
			valid_count += 1
	
	return {
		"valid": issues.is_empty(),
		"valid_count": valid_count,
		"total_count": battle_unit_states.size(),
		"issues": issues
	}

func debug_battle_stats_nodes() -> void:
	"""Debug BattleStatsNode status"""
	print("=== BATTLE STATS DEBUG ===")
	print("Container: %s" % (battle_stats_container != null))
	print("Total nodes: %d" % _battle_stats_nodes.size())
	
	for unit_id in _battle_stats_nodes.keys():
		var node = _battle_stats_nodes[unit_id]
		var valid = is_instance_valid(node)
		var has_stats = node.stats != null if valid else false
		var hp_info = ""
		
		if has_stats:
			hp_info = " (%d/%d HP)" % [node.stats.current_hp, node.stats.max_hp]
		
		print("  %s: valid=%s stats=%s%s" % [unit_id, valid, has_stats, hp_info])
	
	var validation = validate_battle_stats_nodes()
	print("Validation: %s" % ("PASSED" if validation.valid else "FAILED"))
	if not validation.valid:
		print("Issues: %s" % validation.issues)
	print("========================")

func get_ability_cache_status() -> Dictionary:
	"""Get ability caching status across all units"""
	var total = battle_unit_states.size()
	var cached = 0
	
	for unit_id in battle_unit_states.keys():
		var abilities_comp = get_unit_component(unit_id, "abilities")
		if abilities_comp and abilities_comp.has_method("is_abilities_cached"):
			if abilities_comp.is_abilities_cached():
				cached += 1
	
	return {
		"total_units": total,
		"cached_units": cached,
		"cache_percentage": (cached * 100.0 / total) if total > 0 else 0.0,
		"all_cached": cached == total
	}
# Add these methods to your BattleRegistry.gd to complete the ability caching system:

# =============================================================================
# MISSING ABILITY CACHING SUPPORT METHODS
# =============================================================================
# Add these methods to BattleRegistry.gd to support UnifiedMovementSystem

func get_movement_range(unit_id: String) -> int:
	"""Get unit's movement range for UnifiedMovementSystem"""
	var battle_stats = get_battle_stats_node(unit_id)
	if battle_stats and battle_stats.stats:
		return battle_stats.stats.get_final_stat(StatKeys.Key.MOVEMENT)
	return 3  # fallback
	
func get_hp(unit_id: StringName) -> int:
	var n := get_battle_stats_node(unit_id)
	return n.stats.current_hp if n and n.stats else 0
	
func get_unit_stat(unit_id: String, stat_name: String, default_value = 0):
	"""Get unit stat by name for UnifiedMovementSystem compatibility"""
	var battle_stats = get_battle_stats_node(unit_id)
	if not battle_stats or not battle_stats.stats:
		return default_value
	
	match stat_name:
		"move", "movement":
			return battle_stats.stats.get_final_stat(StatKeys.Key.MOVEMENT)
		"hp":
			return battle_stats.stats.get_final_stat(StatKeys.Key.HP)
		"power":
			return battle_stats.stats.get_final_stat(StatKeys.Key.POWER)
		"defense":
			return battle_stats.stats.get_final_stat(StatKeys.Key.DEFENSE)
		"magica":
			return battle_stats.stats.get_final_stat(StatKeys.Key.MAGICA)
		"intellect":
			return battle_stats.stats.get_final_stat(StatKeys.Key.INTELLECT)
		"ego":
			return battle_stats.stats.get_final_stat(StatKeys.Key.EGO)
		"speed":
			return battle_stats.stats.get_final_stat(StatKeys.Key.SPEED)
		"luck":
			return battle_stats.stats.get_final_stat(StatKeys.Key.LUCK)
		_:
			push_warning("BattleRegistry: Unknown stat name '%s'" % stat_name)
			return default_value
			
func is_unit_ability_caching_active(unit_id: String) -> bool:
	"""Check if unit has ability caching enabled and active"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return false
	
	if abilities_comp.has_method("is_abilities_cached"):
		return abilities_comp.is_abilities_cached()
	
	return false

func get_unit_learned_passive_ids(unit_id: String) -> Array[String]:
	"""Get learned passive ability IDs (used by PassiveAbilitiesManager fallback)"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return []
	
	if abilities_comp.has_method("get_learned_passive_abilities"):
		return abilities_comp.get_learned_passive_abilities()
	
	# Fallback to direct property access
	return _to_string_array(abilities_comp.get("learned_passive_abilities", []))

func get_unit_learned_active_ids(unit_id: String) -> Array[String]:
	"""Get learned active ability IDs"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return []
	
	if abilities_comp.has_method("get_learned_active_abilities"):
		return abilities_comp.get_learned_active_abilities()
	
	# Fallback to direct property access
	return _to_string_array(abilities_comp.get("learned_active_abilities", []))

func force_recache_unit_abilities(unit_id: String) -> bool:
	"""Force re-cache abilities for a specific unit"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return false
	
	# Clear existing cache
	if abilities_comp.has_method("clear_ability_cache"):
		abilities_comp.clear_ability_cache()
	
	# Re-cache
	if abilities_comp.has_method("cache_abilities_for_battle"):
		abilities_comp.cache_abilities_for_battle()
		print("🔄 Re-cached abilities for %s" % unit_id)
		return true
	
	return false

func get_unit_ability_cache_summary(unit_id: String) -> Dictionary:
	"""Get detailed cache summary for a unit"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return {"error": "No abilities component"}
	
	var is_cached = abilities_comp.is_abilities_cached() if abilities_comp.has_method("is_abilities_cached") else false
	var active_count = 0
	var passive_count = 0
	
	if is_cached:
		if abilities_comp.has_method("get_cached_active_abilities"):
			active_count = abilities_comp.get_cached_active_abilities().size()
		if abilities_comp.has_method("get_cached_passive_abilities"):
			passive_count = abilities_comp.get_cached_passive_abilities().size()
	
	return {
		"unit_id": unit_id,
		"is_cached": is_cached,
		"cached_active_count": active_count,
		"cached_passive_count": passive_count,
		"total_cached": active_count + passive_count,
		"equipped_active_ids": get_unit_equipped_active_ids(unit_id),
		"equipped_passive_ids": get_unit_equipped_passive_ids(unit_id)
	}
	

# ============================================================================
# ABILITY APPLICATION TRACKING METHODS
# ============================================================================

func get_unit_turns_applied(unit_id: String, ability_id: String, current_turn: int) -> int:
	"""Get how many turns an ability has been applied to a unit"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if abilities_comp and abilities_comp.has_method("get_turns_applied"):
		return abilities_comp.get_turns_applied(ability_id, current_turn)
	return 0

func can_unit_apply_ability(unit_id: String, ability_id: String, current_turn: int, turns_applied_for: int) -> bool:
	"""Check if a unit can still apply an ability based on turn limits"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if abilities_comp and abilities_comp.has_method("can_apply_ability"):
		return abilities_comp.can_apply_ability(ability_id, current_turn, turns_applied_for)
	return true  # Default to allowing if we can't check

func track_unit_ability_application(unit_id: String, ability_id: String, current_turn: int) -> void:
	"""Track that an ability was applied to a unit this turn"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if abilities_comp and abilities_comp.has_method("track_ability_application"):
		abilities_comp.track_ability_application(ability_id, current_turn)

func cleanup_expired_unit_abilities(unit_id: String, current_turn: int) -> void:
	"""Clean up expired ability applications for a specific unit"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if abilities_comp and abilities_comp.has_method("cleanup_expired_abilities"):
		abilities_comp.cleanup_expired_abilities(current_turn)

func reset_all_ability_applications() -> void:
	"""Reset ability application tracking for all units (e.g., at combat start)"""
	var all_units = get_all_unit_ids()
	for unit_id in all_units:
		var abilities_comp = get_unit_component(unit_id, "abilities")
		if abilities_comp and abilities_comp.has_method("reset_ability_applications"):
			abilities_comp.reset_ability_applications()
# =============================================================================
# CHARM HEARTS ACCESSORS
# =============================================================================

func get_unit_current_hearts(unit_id: String) -> int:
	var ch = get_unit_component(unit_id, "charm_hearts")
	return ch.get_current_hearts() if ch and ch.has_method("get_current_hearts") else 0

func get_unit_max_hearts(unit_id: String) -> int:
	var ch = get_unit_component(unit_id, "charm_hearts")
	return ch.get_max_hearts() if ch and ch.has_method("get_max_hearts") else 0

func get_unit_heart_info(unit_id: String) -> Dictionary:
	var ch = get_unit_component(unit_id, "charm_hearts")
	if ch == null:
		return {"current": 0, "max": 0, "affordable_charms": [], "heart_info": {}}
	return {
		"current": ch.get_current_hearts() if ch.has_method("get_current_hearts") else 0,
		"max": ch.get_max_hearts() if ch.has_method("get_max_hearts") else 0,
		"affordable_charms": ch.get_affordable_charm_types() if ch.has_method("get_affordable_charm_types") else [],
		"heart_info": ch.get_heart_info() if ch.has_method("get_heart_info") else {}
	}

# =============================================================================
# ENHANCED DEBUG METHODS
# =============================================================================

func debug_ability_caching_status() -> void:
	"""Debug ability caching across all units"""
	print("=== ABILITY CACHING STATUS ===")
	
	var total_units = battle_unit_states.size()
	var cached_units = 0
	var total_cached_abilities = 0
	
	for unit_id in battle_unit_states.keys():
		var summary = get_unit_ability_cache_summary(unit_id)
		var status_icon = "⚡" if summary.get("is_cached", false) else "📝"
		
		print("%s %s: %s (%d active, %d passive)" % [
			status_icon, 
			unit_id, 
			"CACHED" if summary.get("is_cached", false) else "UNCACHED",
			summary.get("cached_active_count", 0),
			summary.get("cached_passive_count", 0)
		])
		
		if summary.get("is_cached", false):
			cached_units += 1
			total_cached_abilities += summary.get("total_cached", 0)
	
	var cache_percentage = (cached_units * 100.0 / total_units) if total_units > 0 else 0.0
	
	print("Summary:")
	print("  Total units: %d" % total_units)
	print("  Cached units: %d (%.1f%%)" % [cached_units, cache_percentage])
	print("  Total cached abilities: %d" % total_cached_abilities)
	print("  Performance: %s" % ("OPTIMAL ✅" if cached_units == total_units else "SUBOPTIMAL ⚠️"))
	print("==============================")

func validate_ability_caching() -> Dictionary:
	"""Validate that all units have proper ability caching"""
	var issues: Array[String] = []
	var cached_count = 0
	var total_count = battle_unit_states.size()
	
	for unit_id in battle_unit_states.keys():
		var abilities_comp = get_unit_component(unit_id, "abilities")
		if not abilities_comp:
			issues.append("Unit %s has no abilities component" % unit_id)
			continue
		
		if not abilities_comp.has_method("cache_abilities_for_battle"):
			issues.append("Unit %s abilities component doesn't support caching" % unit_id)
			continue
		
		if not abilities_comp.has_method("is_abilities_cached"):
			issues.append("Unit %s abilities component missing is_abilities_cached()" % unit_id)
			continue
		
		if not abilities_comp.is_abilities_cached():
			issues.append("Unit %s abilities are not cached" % unit_id)
			continue
		
		cached_count += 1
	
	return {
		"valid": issues.is_empty(),
		"cached_count": cached_count,
		"total_count": total_count,
		"cache_percentage": (cached_count * 100.0 / total_count) if total_count > 0 else 0.0,
		"issues": issues,
		"performance_optimal": cached_count == total_count
	}
