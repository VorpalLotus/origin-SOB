# ============================================================================
# SelfTargetHandler.gd - Fixed implementation for self-targeting abilities
# ============================================================================
extends TargetingHandler
class_name SelfTargetHandler

func start_targeting(unit_id: String, ability_id: String, ability: ActiveAbility) -> bool:
	"""Start self-targeting mode"""
	# Call parent to set up basic state properly
	if not super.start_targeting(unit_id, ability_id, ability):
		return false
	
	# Validate that this is actually a self-targeting ability
	if ability.target_type != "self":
		print("ERROR: SelfTargetHandler called for non-self ability: %s" % ability.target_type)
		return false
	
	# Set up valid targets (just the caster)
	valid_targets = [unit_id]
	
	print("SelfTargetHandler: Self-targeting ability %s - executing immediately on %s" % [ability_id, unit_id])
	
	# Self-target abilities execute immediately since there's no choice to make
	# Use call_deferred to avoid potential issues with immediate execution during targeting setup
	call_deferred("_execute_self_target")
	
	return true

func _execute_self_target():
	"""Execute the self-targeting ability"""
	if coordinator:
		coordinator.execute_ability_with_targets([current_unit_id])

# ============================================================================
# INPUT HANDLING - Self-targeting doesn't need most of these
# ============================================================================

func handle_tile_clicked(tile_pos: Vector2i) -> void:
	"""Self-target abilities don't handle tile clicks"""
	# Could show feedback that this ability doesn't use tile targeting
	if battle_event_bus and battle_event_bus.has_signal("invalid_tile_clicked"):
		battle_event_bus.invalid_tile_clicked.emit(tile_pos, "This ability targets yourself")

func handle_unit_clicked(unit_id: String) -> void:
	"""Self-target abilities don't handle unit clicks"""
	# Could show feedback that this ability doesn't use unit targeting
	if battle_event_bus and battle_event_bus.has_signal("invalid_target_clicked"):
		battle_event_bus.invalid_target_clicked.emit(unit_id, "This ability targets yourself")

func handle_tile_hover(tile_pos: Vector2i) -> void:
	"""Self-target abilities don't handle hover"""
	pass

func clear_hover() -> void:
	"""No hover state to clear"""
	pass

func handle_escape() -> bool:
	"""Self-target abilities execute immediately, so escape should end targeting"""
	return false  # Let coordinator handle ending targeting

func handle_confirm() -> void:
	"""Self-target abilities execute immediately, so confirm does nothing"""
	pass

# ============================================================================
# QUERY METHODS
# ============================================================================

func get_valid_targets() -> Array[String]:
	"""Self-target abilities only target the caster"""
	return [current_unit_id] if current_unit_id != "" else []

func get_selected_targets() -> Array[String]:
	"""Self-target abilities automatically select the caster"""
	return [current_unit_id] if current_unit_id != "" else []

func get_valid_tiles() -> Array[Vector2i]:
	"""Self-target abilities don't use tile targeting"""
	return []

# ============================================================================
# CLEANUP
# ============================================================================

func cleanup():
	"""Clean up self-target state"""
	# Call parent cleanup
	super.cleanup()
	
	print("SelfTargetHandler: Cleanup completed")
