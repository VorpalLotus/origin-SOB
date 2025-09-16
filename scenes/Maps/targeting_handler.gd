# ============================================================================
# TargetingHandler.gd - Fixed base class for targeting strategies
# ============================================================================
extends Node
class_name TargetingHandler

# Dependencies injected by coordinator
@export var coordinator: AbilityTargetingCoordinator
@export var tile_manager: TileManager
@export var battle_registry: BattleRegistry
@export var battle_event_bus: BattleEventBus
@export var highlight_manager: HighlightManager
@export var unit_visual_controller: UnitVisualController
@export var damage_manager: DamageManager
# Handler state
var valid_targets: Array[String] = []
var valid_tiles: Array[Vector2i] = []
var selected_targets: Array[String] = []
var highlighted_targets: Array[String] = []
var highlighted_tiles: Array[Vector2i] = []
@export var range_highlight_color: Color = Color.GREEN
@export var range_highlight_alpha: float = 0.4
# Current ability being targeted
var current_ability: ActiveAbility
var current_unit_id: String

func setup_dependencies(coord: AbilityTargetingCoordinator, validator, tiles, registry, events, visual_ctrl, dmg_mgr):
	"""Called by coordinator to inject dependencies"""
	coordinator = coord
	tile_manager = tiles
	battle_registry = registry
	battle_event_bus = events
	unit_visual_controller = visual_ctrl
	damage_manager = dmg_mgr
# ============================================================================
# ABSTRACT INTERFACE - Override in specific handlers
# ============================================================================

func start_targeting(unit_id: String, ability_id: String, ability: ActiveAbility) -> bool:
	"""Start targeting for this handler type - BASE IMPLEMENTATION"""
	current_ability = ability
	current_unit_id = unit_id
	
	# Validate that we have required dependencies
	if not current_ability:
		push_error("TargetingHandler: No ability provided to start_targeting")
		return false
	
	if not coordinator:
		push_error("TargetingHandler: No coordinator available")
		return false
	
	if not battle_registry:
		push_error("TargetingHandler: No battle_registry available")
		return false
	
	if not tile_manager:
		push_error("TargetingHandler: No tile_manager available")
		return false
	
	# Build valid tiles/targets lists (subclasses should override if needed)
	_build_valid_tiles_and_targets()
	
	# Show range preview for all targeting types
	_show_range_preview()
	
	# Base class setup successful - subclasses should call super then do their specific setup
	print("TargetingHandler: Base setup complete for %s using %s" % [unit_id, ability_id])
	return true
func handle_tile_clicked(tile_pos: Vector2i) -> void:
	"""Handle tile click - override in subclasses"""
	pass

func handle_unit_clicked(unit_id: String) -> void:
	"""Handle unit click - override in subclasses"""
	pass

func handle_tile_hover(tile_pos: Vector2i) -> void:
	"""Handle tile hover - override in subclasses"""
	pass

func clear_hover() -> void:
	"""Clear hover effects - override in subclasses if needed"""
	pass

func handle_escape() -> bool:
	"""Handle escape key - return true if handled, false to end targeting"""
	return false

func handle_confirm() -> void:
	"""Handle confirm key - override in subclasses"""
	pass

func cleanup() -> void:
	"""Clean up when targeting ends"""
	_clear_all_damage_previews()  # ADD THIS LINE
	_clear_all_highlights()
	_clear_range_preview()
	valid_targets.clear()
	valid_tiles.clear()
	selected_targets.clear()
	current_ability = null
	current_unit_id = ""
# ============================================================================
# PUBLIC INTERFACE FOR COORDINATOR
# ============================================================================

func get_valid_targets() -> Array[String]:
	"""Get valid targets for this handler"""
	return valid_targets.duplicate()

func get_valid_tiles() -> Array[Vector2i]:
	"""Get valid tiles for this handler"""
	return valid_tiles.duplicate()

func get_selected_targets() -> Array[String]:
	"""Get currently selected targets"""
	return selected_targets.duplicate()
# ============================================================================
# RANGE HIGHLIGHTING - NEW BASE FUNCTIONALITY
# ============================================================================

func _build_valid_tiles_and_targets():
	"""Build lists of valid tiles and targets - can be overridden by subclasses"""
	_build_valid_targets_list()
	_build_valid_tiles_list()

func _build_valid_targets_list():
	"""Build list of valid targets using self-validation"""
	valid_targets.clear()
	
	# Get all units in battle
	var all_units = battle_registry.get_all_unit_ids()
	
	for unit_id in all_units:
		if _is_valid_target(unit_id):
			valid_targets.append(unit_id)
	
	print("TargetingHandler: Found %d valid targets" % valid_targets.size())

func _build_valid_tiles_list():
	"""Build list of valid tiles using self-validation"""
	valid_tiles.clear()
	
	var caster_footprint = tile_manager.get_unit_footprint(current_unit_id)
	if caster_footprint.is_empty():
		return
	
	var min_range = _get_ability_min_range()
	var max_range = _get_ability_max_range()
	
	valid_tiles = _get_tiles_in_range(caster_footprint, min_range, max_range)
	
	print("TargetingHandler: Found %d valid tiles" % valid_tiles.size())

func _show_range_preview():
	"""Show valid range highlighting for all targeting types"""
	if not highlight_manager:
		print("TargetingHandler: No highlight manager available for range preview")
		return
	
	# Show range based on targeting type
	match current_ability.target_type:
		"single", "multi":
			_show_target_range_preview()
		"template", "self":
			_show_tile_range_preview()
		_:
			# Default to tile range for unknown types
			_show_tile_range_preview()

func _show_target_range_preview():
	"""Show range preview for target-based abilities"""
	if valid_targets.is_empty():
		return
	
	# Highlight valid target positions
	var target_tiles: Array[Vector2i] = []
	for target_id in valid_targets:
		var target_footprint = tile_manager.get_unit_footprint(target_id)
		for tile in target_footprint:
			if tile not in target_tiles:
				target_tiles.append(tile)
	
	if not target_tiles.is_empty():
		var color = range_highlight_color
		color.a = range_highlight_alpha
		highlight_manager.set_base_highlights(target_tiles, color)
		print("TargetingHandler: Target range highlights shown: %d tiles" % target_tiles.size())

func _show_tile_range_preview():
	"""Show range preview for tile-based abilities"""
	if valid_tiles.is_empty():
		return
	
	var color = range_highlight_color
	color.a = range_highlight_alpha
	highlight_manager.set_base_highlights(valid_tiles, color)
	print("TargetingHandler: Tile range highlights shown: %d tiles" % valid_tiles.size())

func _clear_range_preview():
	"""Clear range preview highlighting"""
	if highlight_manager and highlight_manager.has_method("clear_base_highlights"):
		highlight_manager.clear_base_highlights()
		print("TargetingHandler: Range highlights cleared")
	else:
		print("TargetingHandler: No highlight manager or clear method available")
# ============================================================================
# SELF-VALIDATION METHODS - Handlers do their own validation
# ============================================================================

func _is_valid_target(target_id: String) -> bool:
	"""Check if target is valid - handlers can override for specific rules"""
	if not _is_target_in_range(target_id):
		return false
	
	if not _is_target_valid_faction(target_id):
		return false
	
	return true

func _is_target_in_range(target_id: String) -> bool:
	"""Check if target is in range - uses ability methods"""
	var caster_footprint = tile_manager.get_unit_footprint(current_unit_id)
	var target_footprint = tile_manager.get_unit_footprint(target_id)
	
	if caster_footprint.is_empty() or target_footprint.is_empty():
		return false
	
	var distance = _calculate_footprint_distance(caster_footprint, target_footprint)
	
	# Use ability's own range checking if available
	if current_ability.has_method("can_target_at_distance"):
		return current_ability.can_target_at_distance(distance)
	
	# Fallback range check
	var max_range = _get_ability_max_range()
	var min_range = _get_ability_min_range()
	
	return distance >= min_range and distance <= max_range

func _is_target_valid_faction(target_id: String) -> bool:
	"""Check if target faction is valid - uses ability rules"""
	var caster_is_player = battle_registry.is_player_unit(current_unit_id)
	var target_is_player = battle_registry.is_player_unit(target_id)
	var is_self = (target_id == current_unit_id)
	
	# Use ability's own faction targeting if available
	if current_ability.has_method("can_target_faction"):
		return current_ability.can_target_faction(caster_is_player, target_is_player, is_self)
	
	# Simple fallback rules
	if is_self:
		return current_ability.target_type == "self" or current_ability.provides_healing
	elif current_ability.deals_damage:
		return caster_is_player != target_is_player  # Target enemies
	elif current_ability.provides_healing:
		return caster_is_player == target_is_player   # Target allies
	else:
		return true  # Status effects can target anyone

func _is_tile_in_range(tile_pos: Vector2i) -> bool:
	"""Check if tile is in range"""
	if not tile_manager.is_valid_tile_coordinate(tile_pos):
		return false
	
	var caster_footprint = tile_manager.get_unit_footprint(current_unit_id)
	if caster_footprint.is_empty():
		return false
	
	var distance = _calculate_footprint_distance(caster_footprint, [tile_pos])
	
	# Use ability's range checking
	if current_ability.has_method("can_target_at_distance"):
		return current_ability.can_target_at_distance(distance)
	
	# Fallback
	var max_range = _get_ability_max_range()
	var min_range = _get_ability_min_range()
	return distance >= min_range and distance <= max_range

# ============================================================================
# SELF-VALIDATION UTILITIES - Math helpers
# ============================================================================

func _calculate_footprint_distance(from_footprint: Array[Vector2i], to_footprint: Array[Vector2i]) -> int:
	"""Calculate minimum Manhattan distance between footprints"""
	var min_distance = 999999
	
	for from_tile in from_footprint:
		for to_tile in to_footprint:
			var distance = abs(from_tile.x - to_tile.x) + abs(from_tile.y - to_tile.y)
			min_distance = min(min_distance, distance)
	
	return min_distance

func _get_ability_max_range() -> int:
	"""Get ability's maximum range"""
	if current_ability.has_method("get_effective_max_range"):
		return current_ability.get_effective_max_range()
	
	if current_ability.has("max_range"):
		return current_ability.max_range
	
	return 5  # Default

func _get_ability_min_range() -> int:
	"""Get ability's minimum range"""
	if current_ability.has_method("get_effective_min_range"):
		return current_ability.get_effective_min_range()
	
	if current_ability.has("min_range"):
		return current_ability.min_range
	
	return 0  # Default

func _get_tiles_in_range(caster_footprint: Array[Vector2i], min_range: int, max_range: int) -> Array[Vector2i]:
	"""Get all tiles within range from footprint"""
	var tiles_in_range: Array[Vector2i] = []
	var checked_tiles = {}
	
	# Get bounds to limit search
	var search_radius = max_range + 2
	
	for base_tile in caster_footprint:
		for x in range(-search_radius, search_radius + 1):
			for y in range(-search_radius, search_radius + 1):
				var tile = base_tile + Vector2i(x, y)
				
				# Skip if already checked
				if checked_tiles.has(tile):
					continue
				checked_tiles[tile] = true
				
				# Check if valid and in range
				if not tile_manager.is_valid_tile_coordinate(tile):
					continue
				
				var distance = _calculate_footprint_distance(caster_footprint, [tile])
				if distance >= min_range and distance <= max_range:
					tiles_in_range.append(tile)
	
	return tiles_in_range

func _get_unit_center_tile(unit_id: String) -> Vector2i:
	"""Get center tile of unit"""
	var footprint = tile_manager.get_unit_footprint(unit_id)
	if footprint.is_empty():
		return Vector2i.ZERO
	
	var sum = Vector2i.ZERO
	for tile in footprint:
		sum += tile
	
	return sum / footprint.size()

# ============================================================================
# COMMON HELPER METHODS
# ============================================================================

func _clear_all_highlights():
	"""Clear all highlights"""
	_clear_target_highlights()
	_clear_tile_highlights()

func _clear_target_highlights():
	"""Clear target highlights"""
	for target_id in highlighted_targets:
		coordinator.target_unhighlighted.emit(target_id)
	highlighted_targets.clear()

func _clear_tile_highlights():
	"""Clear tile highlights"""
	for tile_pos in highlighted_tiles:
		coordinator.tile_unhighlighted.emit(tile_pos)
	highlighted_tiles.clear()

func _highlight_valid_targets():
	"""Highlight all valid targets"""
	_clear_target_highlights()
	for target_id in valid_targets:
		highlighted_targets.append(target_id)
		coordinator.target_highlighted.emit(target_id)

func _show_invalid_target_feedback(target_id: String):
	"""Show feedback for invalid target selection"""
	var reason = _get_invalid_target_reason(target_id)
	print("Invalid target feedback: %s - %s" % [target_id, reason])
	
	if battle_event_bus:
		battle_event_bus.invalid_target_clicked.emit(target_id, reason)

func _show_invalid_tile_feedback(tile_pos: Vector2i):
	"""Show feedback for invalid tile selection"""
	var reason = "Tile out of range"
	if current_ability and current_ability.has_method("get_range_description"):
		reason = "Tile out of range (%s)" % current_ability.get_range_description()
	
	print("Invalid tile feedback: %s - %s" % [tile_pos, reason])
	
	if battle_event_bus:
		battle_event_bus.invalid_tile_clicked.emit(tile_pos, reason)

func _get_invalid_target_reason(target_id: String) -> String:
	"""Get specific reason why target is invalid - self-contained"""
	if not battle_registry.is_unit_alive(target_id):
		return "Target is not alive"
	
	if not _is_target_in_range(target_id):
		if current_ability.has_method("get_range_description"):
			return "Target is out of range (%s)" % current_ability.get_range_description()
		else:
			return "Target is out of range"
	
	var caster_is_player = battle_registry.is_player_unit(current_unit_id)
	var target_is_player = battle_registry.is_player_unit(target_id)
	
	if current_ability.deals_damage and caster_is_player == target_is_player:
		return "Cannot attack allies"
	
	if current_ability.provides_healing and caster_is_player != target_is_player:
		return "Cannot heal enemies"
	
	return "Invalid target"
func _get_ability_damage_range(target_id: String) -> Dictionary:
	"""Get damage/heal range using actual DamageManager calculations"""
	if not current_ability or not battle_registry:
		return {"min_damage": 0, "max_damage": 0, "min_heal": 0, "max_heal": 0, "type": "none"}
	
	var result = {"min_damage": 0, "max_damage": 0, "min_heal": 0, "max_heal": 0, "type": "none"}
	
	# Handle damage abilities
	if current_ability.deals_damage:
		result = _calculate_damage_preview(target_id)
	elif current_ability.provides_healing:
		result = _calculate_healing_preview(target_id)
	
	return result

# In TargetingHandler.gd - Update the _calculate_damage_preview method:

func _calculate_damage_preview(target_id: String) -> Dictionary:
	"""Calculate damage preview using DamageManager simulation WITHOUT applying damage"""
	var result = {"min_damage": 0, "max_damage": 0, "type": "damage"}
	
	if not damage_manager:
		return _get_simple_damage_estimate(target_id)
	
	# Create a special preview context
	var context = {
		"damage_type": "ability", 
		"ability_id": current_ability.ability_id,
		"preview_only": true  # Flag for preview mode
	}
	
	# Sample multiple calculations
	var damage_samples = []
	for i in range(5):  # Reduced samples for performance
		
		# Call the NEW preview-only method instead
		var calc_result = damage_manager.calculate_damage_preview_only(current_unit_id, target_id, context)
		
		if calc_result.success:
			damage_samples.append(calc_result.damage)
	
	if not damage_samples.is_empty():
		result.min_damage = damage_samples.min() 
		result.max_damage = damage_samples.max()
		
		# Show single value if range is small
		if result.max_damage - result.min_damage <= 2:
			result.min_damage = result.max_damage
	
	return result
	

func _calculate_healing_preview(target_id: String) -> Dictionary:
	"""Calculate healing preview - simplified since healing is usually straightforward"""
	var result = {"min_heal": 0, "max_heal": 0, "type": "heal"}
	
	# Get caster stats for healing calculation
	var caster_stats_node = battle_registry.get_battle_stats_node(current_unit_id)
	if not caster_stats_node or not caster_stats_node.stats:
		return result
	
	var caster_power = caster_stats_node.stats.get_final_stat(StatKeys.Key.POWER)
	
	# Simple healing calculation (adjust based on your healing system)
	if current_ability.has("base_healing"):
		var base_heal = current_ability.base_healing
		var power_bonus = int(caster_power * 0.3)  # Adjust scaling as needed
		
		result.min_heal = base_heal + power_bonus - 2  # Variance estimate
		result.max_heal = base_heal + power_bonus + 2
		result.min_heal = max(1, result.min_heal)
	
	return result

func _get_simple_damage_estimate(target_id: String) -> Dictionary:
	"""Fallback method when DamageManager isn't available"""
	var result = {"min_damage": 0, "max_damage": 0, "type": "damage"}
	
	# Get basic stats
	var caster_power = battle_registry.get_unit_stat(current_unit_id, "power", 10)
	var target_defense = battle_registry.get_unit_stat(target_id, "defense", 5)
	
	# Very basic calculation
	if current_ability.has("base_damage"):
		var base = current_ability.base_damage
		var attack_bonus = caster_power / 3
		var defense_penalty = target_defense / 4
		
		var estimate = base + attack_bonus - defense_penalty
		estimate = max(1, estimate)
		
		result.min_damage = max(1, estimate - 3)
		result.max_damage = estimate + 3
	
	return result
func _show_damage_previews_for_units(unit_ids: Array[String]) -> void:
	"""Show damage previews for an array of units"""
	_clear_all_damage_previews()
	
	for unit_id in unit_ids:
		if _is_valid_target(unit_id):
			var damage_info = _get_ability_damage_range(unit_id)
			
			match damage_info.type:
				"damage":
					if damage_info.min_damage == damage_info.max_damage:
						unit_visual_controller.show_single_damage_on_unit(unit_id, damage_info.min_damage)
					else:
						unit_visual_controller.show_damage_preview_on_unit(unit_id, damage_info.min_damage, damage_info.max_damage)
				"heal":
					unit_visual_controller.show_heal_preview_on_unit(unit_id, damage_info.min_heal, damage_info.max_heal)
func _clear_all_damage_previews() -> void:
	"""Clear all damage previews"""
	if not unit_visual_controller:
		print("TargetingHandler: No UnitVisualController reference for damage preview cleanup")
		return
	
	unit_visual_controller.hide_all_damage_previews()
