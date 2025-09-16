# ============================================================================
# SingleTargetHandler.gd - Single target selection and immediate execution
# ============================================================================
extends TargetingHandler
class_name SingleTargetHandler

# ============================================================================
# TARGETING INITIALIZATION
# ============================================================================
func start_targeting(unit_id: String, ability_id: String, ability: ActiveAbility) -> bool:
	"""Initialize single target mode"""
	# Call parent first to set current_unit_id properly
	if not super.start_targeting(unit_id, ability_id, ability):
		return false
	
	# Find valid targets using base class validation
	_find_valid_targets()
	
	if valid_targets.is_empty():
		print("SingleTargetHandler: No valid targets found for %s" % ability_id)
		return false
	
	print("SingleTargetHandler: Found %d valid targets for %s" % [valid_targets.size(), ability_id])
	return true

func _find_valid_targets() -> void:
	"""Build valid target list using base class validation"""
	valid_targets.clear()
	
	if not battle_registry:
		push_error("SingleTargetHandler: No battle_registry available")
		return
	
	# Get all living units
	var all_units = battle_registry.get_living_units()
	print("SingleTargetHandler: Checking %d living units for validity" % all_units.size())
	
	# Use base class validation which handles factions correctly
	for unit_id in all_units:
		if _is_valid_target(unit_id):
			valid_targets.append(unit_id)
			print("SingleTargetHandler: Valid target found: %s" % unit_id)
		else:
			var reason = _get_invalid_target_reason(unit_id)
			print("SingleTargetHandler: Invalid target %s: %s" % [unit_id, reason])
	
	print("SingleTargetHandler: Final valid targets: %s" % [valid_targets])
	
	# Update coordinator with valid targets
	if coordinator:
		coordinator.valid_targets_updated.emit(valid_targets)

# ============================================================================
# INPUT HANDLING
# ============================================================================
func handle_tile_hover(tile_pos: Vector2i) -> void:
	"""Handle tile hover - show damage preview"""
	_add_damage_range_preview_on_hover(tile_pos)

func handle_tile_clicked(tile_pos: Vector2i) -> void:
	"""Handle tile click - check if there's a unit on the tile"""
	if not tile_manager:
		return
	
	var unit_at_tile = tile_manager.get_unit_at_tile(tile_pos)
	if unit_at_tile.is_empty():
		print("SingleTargetHandler: No unit at clicked tile %s" % tile_pos)
		return
	
	# Route to unit click handling
	handle_unit_clicked(unit_at_tile)

func handle_unit_clicked(unit_id: String) -> void:
	"""Handle unit click - validate and execute immediately"""
	if not _is_valid_target(unit_id):
		_show_invalid_target_feedback(unit_id)
		return
	
	_clear_all_damage_previews()
	print("SingleTargetHandler: Valid target selected: %s - executing immediately" % unit_id)
	
	# Single target - execute immediately
	coordinator.execute_ability_with_targets([unit_id])

# ============================================================================
# DAMAGE PREVIEW SYSTEM
# ============================================================================
func _add_damage_range_preview_on_hover(tile_pos: Vector2i) -> void:
	"""Show damage range when hovering over valid targets"""
	if not tile_manager:
		return
	
	# Check if there's a unit at this tile
	var unit_at_tile = tile_manager.get_unit_at_tile(tile_pos)
	if unit_at_tile.is_empty():
		_clear_all_damage_previews()
		return
	
	# Only show preview for valid targets
	if not valid_targets.has(unit_at_tile):
		_clear_all_damage_previews()
		return
	
	# Show preview for this single unit
	_show_damage_previews_for_units([unit_at_tile])

func _clear_damage_range_previews() -> void:
	"""Clear all damage previews"""
	_clear_all_damage_previews()

# ============================================================================
# PUBLIC INTERFACE
# ============================================================================
func get_valid_targets() -> Array[String]:
	"""Get current valid targets"""
	return valid_targets.duplicate()

func get_selected_targets() -> Array[String]:
	"""Single target handlers don't have selected targets until execution"""
	return []
