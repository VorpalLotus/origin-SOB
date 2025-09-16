# ============================================================================
# AbilityTargetingCoordinator.gd - Cleaned up without validator dependency
# ============================================================================
extends Node
class_name AbilityTargetingCoordinator

# Core system dependencies
@export var ability_menu: AbilitySelectionMenu
@export var ability_executor: AbilityExecutor
@export var battle_event_bus: BattleEventBus
@export var tile_manager: TileManager
@export var battle_registry: BattleRegistry
@export var input_handler: InputHandler

# Targeting strategy handlers (exported for scene setup)
@export var single_target_handler: SingleTargetHandler
@export var multi_target_handler: MultiTargetHandler
@export var template_target_handler: TemplateTargetHandler
@export var self_target_handler: SelfTargetHandler

# ============================================================================
# CORE STATE
# ============================================================================
var input_token: InputHandler.InputToken = null
var current_targeting_unit: String = ""
var current_targeting_ability: String = ""
var current_ability_resource: ActiveAbility = null
var targeting_active: bool = false

# Current active handler
var active_handler: TargetingHandler = null

# ============================================================================
# SIGNALS
# ============================================================================
signal targeting_started(unit_id: String, ability_id: String, valid_targets: Array[String])
signal targeting_canceled(unit_id: String, ability_id: String)
signal targeting_completed(unit_id: String)
@warning_ignore("unused_signal")
signal target_highlighted(target_id: String)
@warning_ignore("unused_signal")
signal target_unhighlighted(target_id: String)
@warning_ignore("unused_signal")
signal tile_highlighted(tile_pos: Vector2i)
@warning_ignore("unused_signal")
signal tile_unhighlighted(tile_pos: Vector2i)
signal valid_targets_updated(valid_targets: Array[String])
@warning_ignore("unused_signal")
signal template_preview_updated(affected_tiles: Array[Vector2i])
@warning_ignore("unused_signal")
signal multi_target_confirmed(targets: Array[String])
# Add this to AbilityTargetingCoordinator.gd after the export variables:

# ============================================================================
# MAIN TARGETING FLOW
# ============================================================================

func start_targeting_mode(unit_id: String, ability_id: String) -> bool:
	"""Start targeting mode with appropriate strategy"""
	if targeting_active:
		end_targeting_mode()
	
	print("AbilityTargetingCoordinator: Starting targeting mode - %s using %s" % [unit_id, ability_id])
	
	# Get ability resource
	current_ability_resource = _get_ability_resource(unit_id, ability_id)
	if not current_ability_resource:
		print("ERROR: Could not find ability resource for %s" % ability_id)
		return false
	
	# Select appropriate handler
	active_handler = _get_handler_for_ability(current_ability_resource)
	if not active_handler:
		print("ERROR: No handler available for ability type: %s" % current_ability_resource.target_type)
		return false
	
	# Request input token
	if not _request_input_token():
		print("ERROR: Could not acquire input token for targeting")
		return false
	
	# Set core state
	current_targeting_unit = unit_id
	current_targeting_ability = ability_id
	targeting_active = true
	
	# Let handler setup its specific targeting
	var success = active_handler.start_targeting(unit_id, ability_id, current_ability_resource)
	if not success:
		print("ERROR: Handler failed to start targeting")
		end_targeting_mode()
		return false
	
	# Emit core signals
	var valid_targets = active_handler.get_valid_targets()
	targeting_started.emit(unit_id, ability_id, valid_targets)
	valid_targets_updated.emit(valid_targets)
	
	print("AbilityTargetingCoordinator: Targeting mode active - %s (%d valid targets)" % [
		current_ability_resource.target_type, 
		valid_targets.size()
	])
	
	return true

func _get_handler_for_ability(ability: ActiveAbility) -> TargetingHandler:
	"""Get the appropriate handler for the ability type"""
	match ability.target_type:
		"single":
			return single_target_handler
		"multi":
			return multi_target_handler
		"template":
			return template_target_handler
		"self":
			return self_target_handler
		_:
			push_error("Unknown target type: %s" % ability.target_type)
			return null

func end_targeting_mode() -> void:
	if not targeting_active and (ability_menu == null or not ability_menu.is_open()):
		return

	print("AbilityTargetingCoordinator: Ending targeting mode")

	# Close menu defensively (won’t loop; targeting_active flips before signal)
	if ability_menu and ability_menu.is_open():
		ability_menu.close_menu()

	var unit_to_signal := current_targeting_unit
	var ability_to_signal := current_targeting_ability

	targeting_active = false

	if active_handler:
		active_handler.cleanup()
		active_handler = null

	_cleanup_targeting_state()

	if unit_to_signal != "" or ability_to_signal != "":
		print("AbilityTargetingCoordinator: Emitting targeting_canceled for %s using %s" % [unit_to_signal, ability_to_signal])
		targeting_canceled.emit(unit_to_signal, ability_to_signal)

# ============================================================================
# INPUT HANDLING
# ============================================================================
func handle_input(event: InputEvent) -> void:
	"""Handle input events - only process keyboard events since InputHandler handles mouse clicks"""
	if not targeting_active or not input_token:
		return
	
	# Handle mouse clicks with modifiers for template targeting
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# For template targeting, allow C + Click to force tile targeting
		if current_ability_resource and current_ability_resource.target_type == "template":
			if Input.is_key_pressed(KEY_C) and input_handler:
				var tile_pos = input_handler.screen_to_tile(event.position)
				handle_tile_clicked(tile_pos)
				return
	
	# Handle keyboard events
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				handle_escape_pressed()
			KEY_ENTER, KEY_SPACE:
				handle_confirm_pressed()
func handle_tile_clicked(tile_pos: Vector2i) -> void:
	if not active_handler or not targeting_active or not input_token:
		return
	active_handler.handle_tile_clicked(tile_pos)

func handle_unit_clicked(unit_id: String) -> void:
	if not targeting_active:
		start_ability_selection_for_unit(unit_id)
		return
	
	if not active_handler or not input_token:
		return
	active_handler.handle_unit_clicked(unit_id)

func handle_tile_hover(tile_pos: Vector2i) -> void:
	if not active_handler or not targeting_active:
		return
	active_handler.handle_tile_hover(tile_pos)

func handle_escape_pressed():
	"""Handle escape key"""
	if targeting_active:
		# Let active handler handle escape first
		if active_handler and active_handler.handle_escape():
			return  # Handler handled it
		
		# Otherwise end targeting mode
		end_targeting_mode()
	else:
		if ability_menu:
			ability_menu.close_menu()

func handle_confirm_pressed():
	"""Handle enter/space key"""
	if targeting_active and active_handler:
		active_handler.handle_confirm()

# ============================================================================
# EXECUTION COORDINATION
# ============================================================================

func execute_ability_with_targets(targets: Array[String]):
	"""Execute ability with targets - keep token until execution completes"""
	if not ability_executor:
		print("ERROR: No ability executor available")
		return
	
	print("AbilityTargetingCoordinator: Executing %s on targets: %s" % [current_targeting_ability, targets])
	
	# Execute and wait for completion
	var result = await ability_executor.execute_ability(
		current_targeting_unit,
		current_targeting_ability,
		targets
	)
	
	# Handle completion and cleanup
	_handle_execution_completion(result)
func execute_template_ability(template_data: Dictionary):
	"""Execute template ability with unit list - FIXED TO USE TEMPLATE METHOD"""
	if not ability_executor:
		print("ERROR: No ability executor available")
		return
	
	print("AbilityTargetingCoordinator: Executing template ability %s" % current_targeting_ability)
	print("Template data: %s" % template_data)
	
	# Extract data from template_data
	var target_tile = template_data.get("target_tile", Vector2i.ZERO)
	var affected_units = template_data.get("affected_units", [])
	
	print("AbilityTargetingCoordinator: Template execution - tile: %s, units: %s" % [target_tile, affected_units])
	
	# FIXED: Call the template-specific executor method instead of generic execute_ability
	var result = await ability_executor.execute_template_at_tile(
		current_targeting_unit,
		current_ability_resource,
		target_tile,
		affected_units
	)
	
	_handle_execution_completion(result)

func _handle_execution_completion(result: Dictionary):
	"""Handle execution completion"""
	var success = result.get("success", false)
	
	print("AbilityTargetingCoordinator: Execution %s" % ("succeeded" if success else "failed"))
	
	# Emit completion signal if successful and we had active targeting
	if success and targeting_active:
		targeting_completed.emit(current_targeting_unit)
	
	# Clean up targeting state and release token
	end_targeting_mode()

# ============================================================================
# TOKEN MANAGEMENT
# ============================================================================

func _request_input_token() -> bool:
	"""Request input token from InputHandler"""
	if not input_handler:
		push_error("AbilityTargetingCoordinator: InputHandler not available")
		return false
	
	var mode_type = "ability"
	if current_ability_resource and current_ability_resource.target_type == "template":
		mode_type = "aoe"
	
	input_token = input_handler.request_input_token(self, mode_type)
	if not input_token:
		push_warning("AbilityTargetingCoordinator: Failed to acquire input token")
		return false
	
	print("AbilityTargetingCoordinator: Acquired input token (%s)" % mode_type)
	return true

func _release_input_token() -> void:
	"""Release our input token"""
	if input_token and input_handler:
		input_handler.release_input_token(input_token)
		print("AbilityTargetingCoordinator: Released input token")
	input_token = null

func on_input_revoked() -> void:
	"""Called by InputHandler when our token is revoked"""
	# DEBUG: Check execution state
	var is_executing = ability_executor and ability_executor.is_executing_ability()
	print("DEBUG: Input revoked - is_executing: %s" % is_executing)
	if ability_executor:
		print("DEBUG: Executor status: %s" % ability_executor.get_execution_status())
	
	# If we're executing, ignore the revocation - we'll cleanup when done
	if is_executing:
		print("AbilityTargetingCoordinator: Input revocation deferred - execution in progress")
		return
	
	print("AbilityTargetingCoordinator: Input token revoked - cleaning up")
	end_targeting_mode()
func update_hover_tile(tile: Vector2i) -> void:
	"""Called by InputHandler when mouse hovers over a new tile"""
	handle_tile_hover(tile)

func clear_hover_tile() -> void:
	"""Called by InputHandler when mouse leaves viewport"""
	if active_handler:
		active_handler.clear_hover()

# ============================================================================
# MENU INTEGRATION
# ============================================================================

func start_ability_selection_for_unit(unit_id: String):
	"""Start the ability selection process"""
	print("AbilityTargetingCoordinator: Starting ability selection for %s" % unit_id)
	
	if ability_menu:
		ability_menu.show_for_unit(unit_id)

func _on_menu_targeting_started(unit_id: String, ability_id: String):  
	start_targeting_mode(unit_id, ability_id)

func _on_menu_ability_selected(unit_id: String, ability_id: String) -> void:
	var ability: ActiveAbility = _get_ability_resource(unit_id, ability_id)
	if ability == null:
		print("ERROR: No ability resource for %s" % ability_id)
		return

	# Selection made → hide the menu; coordinator owns lifetime
	if ability_menu and ability_menu.is_open():
		ability_menu.close_menu()

	match ability.target_type:
		"self":
			print("AbilityTargetingCoordinator: Executing self ability %s for %s" % [ability_id, unit_id])
			var result: Dictionary = await ability_executor.execute_ability(unit_id, ability_id, [unit_id])
			print("AbilityTargetingCoordinator: Menu execution %s" % ("succeeded" if result.get("success", false) else "failed"))
			# No targeting mode was started; nothing else to clean
		_:
			start_targeting_mode(unit_id, ability_id)

func _on_menu_ability_canceled(unit_id: String) -> void:
	if ability_menu and ability_menu.is_open():
		ability_menu.close_menu()
	end_targeting_mode()


func _on_menu_closed():
	# Only end targeting if we're not actively targeting
	# (Menu can close when targeting starts for non-self abilities)
	if not targeting_active:
		end_targeting_mode()

# ============================================================================
# HELPER METHODS
# ============================================================================

func _cleanup_targeting_state() -> void:
	"""Clean up all targeting state and release token"""
	current_targeting_unit = ""
	current_targeting_ability = ""
	current_ability_resource = null
	_release_input_token()

func _get_ability_resource(unit_id: String, ability_id: String) -> ActiveAbility:
	"""Get the ability resource to check its properties"""
	if not battle_registry:
		return null
	
	var cached_abilities = battle_registry.get_unit_cached_active_abilities(unit_id)
	for ability in cached_abilities:
		if ability.ability_id == ability_id:
			return ability
	
	return null

func _get_units_on_tiles(tiles: Array[Vector2i]) -> Array[String]:
	"""Get all units on the specified tiles - FACTION AGNOSTIC"""
	var units: Array[String] = []
	
	if not tile_manager:
		return units
	
	for tile_pos in tiles:
		var unit_at_tile = tile_manager.get_unit_at_tile(tile_pos)
		if not unit_at_tile.is_empty() and unit_at_tile not in units:
			units.append(unit_at_tile)
	
	print("AbilityTargetingCoordinator: Collected %d units from %d tiles: %s" % [
		units.size(), tiles.size(), units
	])
	return units

# ============================================================================
# PUBLIC QUERY API
# ============================================================================

func is_targeting_active() -> bool:
	return targeting_active and input_token != null

func get_current_targets() -> Array[String]:
	if active_handler:
		return active_handler.get_selected_targets()
	return []

func get_targeting_ability_type() -> String:
	if current_ability_resource:
		return current_ability_resource.target_type
	return ""

func get_valid_targets() -> Array[String]:
	if active_handler:
		return active_handler.get_valid_targets()
	return []

func get_targeting_info() -> Dictionary:
	return {
		"is_active": is_targeting_active(),
		"has_token": input_token != null,
		"unit_id": current_targeting_unit,
		"ability_id": current_targeting_ability,
		"target_type": get_targeting_ability_type(),
		"valid_targets": get_valid_targets(),
		"selected_targets": get_current_targets()
	}
