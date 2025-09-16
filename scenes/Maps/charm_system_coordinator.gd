# ============================================================================
# CHARM SYSTEM COORDINATOR - Single Token Authority
# ============================================================================
# The central authority for all charm operations and input token management
# CharmSelectionMenu is now a pure UI component with no token responsibility
# ============================================================================

extends Node
class_name CharmSystemCoordinator

# ============================================================================
# DEPENDENCIES
# ============================================================================
@export var charm_selection_menu: CharmSelectionMenu
@export var charm_executor: CharmExecutor
@export var animation_system: BattleAnimationManager 
@export var battle_event_bus: BattleEventBus
@export var input_handler: InputHandler
@export var highlight_manager: HighlightManager
@export var tile_manager: TileManager
@export var battle_registry: BattleRegistry
@export var charm_heart_data: CharmHeartData

# ============================================================================
# INPUT TOKEN STATE - Single Authority
# ============================================================================
var input_token: InputHandler.InputToken = null
var current_session: CharmSession = null

# ============================================================================
# SIGNALS
# ============================================================================
signal charm_session_started(unit_id: String)
signal charm_session_ended(unit_id: String, reason: String)
signal targeting_started(unit_id: String)
signal targeting_ended(unit_id: String)
signal action_completed(unit_id: String, action_type: String, success: bool)
signal action_canceled(unit_id: String, action_type: String)

# ============================================================================
# SESSION DATA CLASS
# ============================================================================
class CharmSession:
	var unit_id: String
	var start_time: int
	var is_targeting: bool = false
	var menu_active: bool = false
	var valid_targets: Array[String] = []
	
	func _init(p_unit_id: String):
		unit_id = p_unit_id
		start_time = Time.get_ticks_msec()

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	_validate_dependencies()
	_connect_menu_signals()

func _validate_dependencies() -> bool:
	var missing: Array[String] = []
	if not charm_selection_menu: missing.append("charm_selection_menu")
	if not charm_executor: missing.append("charm_executor")
	if not input_handler: missing.append("input_handler")
	if not battle_registry: missing.append("battle_registry")
	if not charm_heart_data: missing.append("charm_heart_data")
	if not tile_manager: missing.append("tile_manager")
	
	if not missing.is_empty():
		push_error("CharmSystemCoordinator: Missing dependencies: %s" % missing)
		return false
	return true

func _connect_menu_signals() -> void:
	"""Connect menu signals - menu is now a pure UI component"""
	if charm_selection_menu:
		charm_selection_menu.charm_execute_requested.connect(_on_charm_execute_requested)
		charm_selection_menu.charm_animation_requested.connect(_on_charm_animation_requested)
		charm_selection_menu.charm_mode_ended.connect(_on_charm_mode_ended)
		print("CharmSystemCoordinator: Connected menu signals")
	
	if charm_executor:
		charm_executor.charm_execution_complete.connect(_on_charm_execution_complete)
		# ADD THIS LINE:
		charm_executor.play_charm_animation.connect(_on_charm_executor_animation_request)
		print("CharmSystemCoordinator: Connected executor signals")

# ============================================================================
# PUBLIC API - Main entry points
# ============================================================================
func start_charm_session(unit_id: String) -> bool:
	"""Start a new charm session - MAIN ENTRY POINT"""
	if current_session:
		print("CharmSystemCoordinator: Ending existing session for %s" % current_session.unit_id)
		end_charm_session("new_session_requested")
	
	# Validate basic requirements
	if not _can_unit_charm(unit_id):
		return false
	
	# Request input token FIRST
	if not _acquire_input_token():
		return false
	
	# Calculate valid targets
	var valid_targets = _calculate_valid_targets(unit_id)
	if valid_targets.is_empty():
		_show_error_message("%s has no valid charm targets nearby!" % _get_unit_name(unit_id))
		_release_input_token()
		return false
	
	# Create session
	current_session = CharmSession.new(unit_id)
	current_session.valid_targets = valid_targets
	current_session.is_targeting = true
	
	# Configure menu as pure UI component (no token management)
	if not _setup_menu_for_session(unit_id, valid_targets):
		end_charm_session("menu_setup_failed")
		return false
	
	current_session.menu_active = true
	
	# Show highlights
	_show_initial_highlights(unit_id, valid_targets)
	
	# Emit signals
	charm_session_started.emit(unit_id)
	targeting_started.emit(unit_id)
	
	print("CharmSystemCoordinator: Started charm session for %s with %d targets" % [unit_id, valid_targets.size()])
	return true

func end_charm_session(reason: String = "user_requested") -> void:
	"""End current charm session - MAIN EXIT POINT"""
	if not current_session:
		return
	
	var unit_id = current_session.unit_id
	print("CharmSystemCoordinator: Ending charm session for %s - reason: %s" % [unit_id, reason])
	
	# Close menu
	if current_session.menu_active and charm_selection_menu:
		charm_selection_menu._cleanup_charm_mode_silently()  # Silent cleanup - no signals
	
	# Clear highlights
	if highlight_manager:
		highlight_manager.clear_all_targeting()
	
	# Emit signals for ActionController compatibility
	targeting_ended.emit(unit_id)
	
	# Determine completion vs cancellation
	match reason:
		"execution_complete":
			action_completed.emit(unit_id, "charm", true)
		"execution_failed":
			action_completed.emit(unit_id, "charm", false)
		_:  # All other reasons are cancellations
			action_canceled.emit(unit_id, "charm")
	
	# Release input token
	_release_input_token()
	
	# Emit our own signal
	charm_session_ended.emit(unit_id, reason)
	
	# Clear session
	current_session = null

func cancel_current_session() -> void:
	"""Cancel current session from external request"""
	end_charm_session("user_canceled")

# ============================================================================
# INPUT TOKEN MANAGEMENT - Single Authority
# ============================================================================
func _acquire_input_token() -> bool:
	"""Acquire input token"""
	if not input_handler:
		push_error("CharmSystemCoordinator: No input_handler available")
		return false
	
	# Use "action" mode since charm targeting is a form of action targeting
	input_token = input_handler.request_input_token(self, "action")
	if not input_token:
		push_warning("CharmSystemCoordinator: Failed to acquire input token")
		return false
	
	print("CharmSystemCoordinator: Acquired action token")
	return true

func _release_input_token() -> void:
	"""Release input token"""
	if input_token and input_handler:
		input_handler.release_input_token(input_token)
		print("CharmSystemCoordinator: Released input token")
		input_token = null

# ============================================================================
# INPUT HANDLER INTERFACE - Token Owner Responsibilities
# ============================================================================
func handle_input(event: InputEvent) -> void:
	"""Handle input events - we own the token"""
	if not current_session:
		return
	
	# Forward to menu for handling
	if charm_selection_menu:
		charm_selection_menu.handle_input(event)
	
	# Handle escape ourselves as backup
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		end_charm_session("escape_pressed")

func handle_unit_clicked(unit_id: String) -> void:
	"""Handle unit click during charm session"""
	if not current_session:
		return
	
	# Validate target
	if unit_id not in current_session.valid_targets:
		_show_error_message("Cannot charm %s: Invalid target" % _get_unit_name(unit_id))
		return
	
	# Forward to menu
	if charm_selection_menu:
		charm_selection_menu.handle_target_clicked(unit_id)

func handle_tile_clicked(tile: Vector2i) -> void:
	"""Handle tile click during charm session"""
	if not current_session:
		return
	
	# Find unit at tile
	var unit_at_tile = _get_unit_at_tile(tile)
	if not unit_at_tile.is_empty():
		handle_unit_clicked(unit_at_tile)

func on_input_revoked() -> void:
	"""Called by InputHandler when token is revoked"""
	print("CharmSystemCoordinator: Input token revoked")
	end_charm_session("token_revoked")

func update_hover_tile(tile: Vector2i) -> void:
	"""Called by InputHandler on mouse hover"""
	if current_session and current_session.is_targeting:
		_preview_target_at_tile(tile)

func clear_hover_tile() -> void:
	"""Called by InputHandler when mouse leaves"""
	if current_session and current_session.is_targeting and highlight_manager:
		highlight_manager.clear_preview_tiles()

# ============================================================================
# CHARM VALIDATION AND TARGET CALCULATION
# ============================================================================
func _can_unit_charm(unit_id: String) -> bool:
	"""Check if unit can charm at all"""
	if not battle_registry.is_unit_alive(unit_id):
		_show_error_message("Unit %s is not alive" % unit_id)
		return false
	
	if battle_registry.get_unit_current_hearts(unit_id) <= 0:
		_show_error_message("%s has no charm hearts remaining!" % _get_unit_name(unit_id))
		return false
	
	return true

func _calculate_valid_targets(caster_id: String) -> Array[String]:
	"""Calculate all valid targets based on spatial + charm compatibility"""
	var targets: Array[String] = []
	
	# Get spatial constraints
	var caster_footprint = tile_manager.get_unit_footprint(caster_id)
	if caster_footprint.is_empty():
		print("CharmSystemCoordinator: No footprint for caster %s" % caster_id)
		return targets
	
	# Get potential targets by type
	var potential_targets = _get_potential_targets_by_type(caster_id)
	print("CharmSystemCoordinator: Found %d potential targets by type" % potential_targets.size())
	
	# Filter by space AND charm compatibility
	for target_id in potential_targets:
		if _is_valid_charm_target(caster_id, target_id, caster_footprint):
			targets.append(target_id)
	
	print("CharmSystemCoordinator: Filtered to %d valid targets" % targets.size())
	return targets

func _get_potential_targets_by_type(caster_id: String) -> Array[String]:
	"""Get potential targets based on unit type rules"""
	if battle_registry.is_player_unit(caster_id):
		# Players can charm anyone
		return battle_registry.get_all_unit_ids()
	else:
		# Enemies typically target players
		return battle_registry.get_player_units()

func _is_valid_charm_target(caster_id: String, target_id: String, caster_footprint: Array[Vector2i]) -> bool:
	"""Check if target is valid for charming (space + charm rules)"""
	# Basic checks
	if target_id == caster_id or not battle_registry.is_unit_alive(target_id):
		return false
	
	# Spatial check (adjacency)
	var target_footprint = tile_manager.get_unit_footprint(target_id)
	if target_footprint.is_empty():
		return false
	
	if not _are_footprints_adjacent(caster_footprint, target_footprint):
		return false
	
	# Charm compatibility check - can ANY charm be used on this target?
	var valid_charms = _get_valid_charms_for_target(caster_id, target_id)
	return not valid_charms.is_empty()

func _are_footprints_adjacent(fp1: Array[Vector2i], fp2: Array[Vector2i]) -> bool:
	"""Check if footprints are adjacent (including diagonally)"""
	for tile1 in fp1:
		for tile2 in fp2:
			var dx = abs(tile1.x - tile2.x)
			var dy = abs(tile1.y - tile2.y)
			if dx <= 1 and dy <= 1 and not (dx == 0 and dy == 0):
				return true
	return false

func _get_valid_charms_for_target(caster_id: String, target_id: String) -> Array[String]:
	"""Get valid charm types for a specific target"""
	var valid_charms: Array[String] = []
	
	if not charm_heart_data:
		return valid_charms
	
	var all_charm_types = charm_heart_data.get_all_charm_types()
	var current_hearts = battle_registry.get_unit_current_hearts(caster_id)
	
	for charm_type in all_charm_types:
		var cost = charm_heart_data.get_cost(charm_type)
		if current_hearts >= cost:
			valid_charms.append(charm_type)
	
	return valid_charms

# ============================================================================
# MENU COORDINATION - Menu as Pure UI Component
# ============================================================================
func _setup_menu_for_session(unit_id: String, valid_targets: Array[String]) -> bool:
	"""Configure menu for current session"""
	if not charm_selection_menu:
		return false
	
	# Inject our calculated data into the menu
	charm_selection_menu.current_caster_id = unit_id
	charm_selection_menu.valid_targets_cache = valid_targets.duplicate()
	charm_selection_menu.charm_mode_active = true
	
	# Show initial menu
	charm_selection_menu._show_initial_menu(unit_id)
	
	return true

# ============================================================================
# HIGHLIGHT MANAGEMENT
# ============================================================================
func _show_initial_highlights(unit_id: String, valid_targets: Array[String]) -> void:
	"""Show initial targeting highlights"""
	if not highlight_manager:
		return
	
	var target_tiles: Array[Vector2i] = []
	
	for target_id in valid_targets:
		var unit_footprint = tile_manager.get_unit_footprint(target_id)
		target_tiles.append_array(unit_footprint)
	
	if not target_tiles.is_empty():
		highlight_manager.show_targeting(target_tiles)
		print("CharmSystemCoordinator: Showing highlights for %d targets" % valid_targets.size())

func _preview_target_at_tile(tile: Vector2i) -> void:
	"""Preview target at specific tile"""
	if not current_session:
		return
	
	var unit_at_tile = _get_unit_at_tile(tile)
	
	if unit_at_tile.is_empty() or unit_at_tile not in current_session.valid_targets:
		if highlight_manager:
			highlight_manager.clear_preview_tiles()
		return
	
	var unit_footprint = tile_manager.get_unit_footprint(unit_at_tile)
	if not unit_footprint.is_empty() and highlight_manager:
		highlight_manager.set_preview_tiles(unit_footprint)

func _get_unit_at_tile(tile: Vector2i) -> String:
	"""Get unit ID at specific tile"""
	if not battle_registry:
		return ""
	
	var units_at_tile = battle_registry.get_units_at_position(tile)
	return units_at_tile[0] if not units_at_tile.is_empty() else ""

# ============================================================================
# SIGNAL HANDLERS - Coordinate between menu and executor
# ============================================================================
func _on_charm_execute_requested(caster_id: String, target_id: String, charm_type: String) -> void:
	"""Handle charm execution request from menu - ACTUALLY EXECUTE"""
	print("CharmSystemCoordinator: Executing charm %s from %s to %s" % [charm_type, caster_id, target_id])
	
	# Call the executor
	if charm_executor:
		var result = charm_executor.execute_charm(caster_id, target_id, charm_type)
		print("CharmSystemCoordinator: Execution result: %s" % result.get("success", false))
	else:
		print("CharmSystemCoordinator: No charm_executor available!")
		end_charm_session("executor_missing")
		
func _on_charm_animation_requested(caster_id: String, target_id: String, charm_type: String) -> void:
	"""Handle charm animation request from menu"""
	print("CharmSystemCoordinator: Playing animation for %s from %s to %s" % [charm_type, caster_id, target_id])
	
	if animation_system and animation_system.has_method("play_charm_animation"):
		animation_system.play_charm_animation(caster_id, target_id, charm_type)

func _on_charm_mode_ended() -> void:
	"""Handle charm mode ending from menu"""
	print("CharmSystemCoordinator: Charm mode ended by menu")
	if current_session:
		current_session.menu_active = false
		end_charm_session("menu_closed")

func _on_charm_execution_complete(result: Dictionary) -> void:
	"""Handle charm execution completion"""
	print("CharmSystemCoordinator: Charm execution completed")
	var reason = "execution_complete" if result.get("success", false) else "execution_failed"
	end_charm_session(reason)
	
func _on_charm_executor_animation_request(unit_id: String, animation_name: String):
	"""Handle animation request from charm executor"""
	if animation_system:
		animation_system.play_animation_with_direction(unit_id, animation_name, "west")
		print("CharmSystemCoordinator: Forwarded animation %s for %s" % [animation_name, unit_id])
# ============================================================================
# EXECUTION RESULT HANDLING
# ============================================================================
func _handle_execution_result(result: Dictionary) -> void:
	"""Handle charm execution result"""
	if result.get("success", false):
		_handle_execution_success(result)
	else:
		_handle_execution_failure(result)

func _handle_execution_success(result: Dictionary) -> void:
	"""Handle successful charm execution"""
	var caster_name = _get_unit_name(result.get("caster_id", ""))
	var target_name = _get_unit_name(result.get("target_id", ""))
	var charm_type = result.get("charm_type", "charm")
	var charm_success = result.get("charm_success", false)
	
	var success_text = "succeeded" if charm_success else "failed"
	var message = "%s's %s on %s %s!" % [caster_name, charm_type, target_name, success_text]
	
	_show_battle_message(message)
	
	if battle_event_bus and battle_event_bus.has_signal("charm_executed"):
		battle_event_bus.charm_executed.emit(
			result.get("caster_id", ""),
			result.get("target_id", ""),
			charm_type,
			charm_success
		)

func _handle_execution_failure(result: Dictionary) -> void:
	"""Handle failed charm execution"""
	var caster_name = _get_unit_name(result.get("caster_id", ""))
	var reason = result.get("reason", "unknown error")
	var message = "%s's charm failed: %s" % [caster_name, reason]
	
	_show_battle_message(message)
	
	if battle_event_bus and battle_event_bus.has_signal("charm_failed"):
		battle_event_bus.charm_failed.emit(
			result.get("caster_id", ""),
			reason,
			result.get("details", {})
		)

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================
func _get_unit_name(unit_id: String) -> String:
	"""Get display name for unit"""
	if battle_registry and battle_registry.has_method("get_unit_display_name"):
		return battle_registry.get_unit_display_name(unit_id)
	elif battle_registry:
		var unit_state = battle_registry.get_unit_state(unit_id)
		if unit_state:
			var identity_comp = unit_state.get_identity_component()
			return identity_comp.get_display_name() if identity_comp else unit_id
	return unit_id

func _show_error_message(message: String) -> void:
	"""Show error message to user"""
	print("CharmSystemCoordinator: %s" % message)
	if battle_event_bus and battle_event_bus.has_signal("show_battle_message"):
		battle_event_bus.show_battle_message.emit(message)

func _show_battle_message(message: String) -> void:
	"""Show message to player"""
	if battle_event_bus and battle_event_bus.has_signal("show_battle_message"):
		battle_event_bus.show_battle_message.emit(message)
	else:
		print("CharmSystemCoordinator: %s" % message)

# ============================================================================
# PUBLIC QUERY API
# ============================================================================
func has_active_session() -> bool:
	"""Check if there's an active charm session"""
	return current_session != null

func get_current_unit_id() -> String:
	"""Get current session unit ID"""
	return current_session.unit_id if current_session else ""

func is_charm_targeting_active() -> bool:
	"""Legacy compatibility"""
	return has_active_session() and current_session.is_targeting

func get_all_potential_targets(unit_id: String) -> Array[String]:
	"""Get potential targets for a unit"""
	if current_session and current_session.unit_id == unit_id:
		return current_session.valid_targets.duplicate()
	else:
		return _calculate_valid_targets(unit_id)

# ============================================================================
# LEGACY COMPATIBILITY - ActionController interface
# ============================================================================
func start_action(unit_id: String) -> bool:
	"""Legacy compatibility - ActionController expects this method"""
	return start_charm_session(unit_id)

func cancel_action() -> void:
	"""Legacy compatibility - ActionController expects this method"""
	cancel_current_session()

func start_charm_targeting(unit_id: String) -> bool:
	"""CharmActionHandler compatibility"""
	return start_charm_session(unit_id)

func cancel_charm_targeting() -> void:
	"""CharmActionHandler compatibility"""
	cancel_current_session()

# ============================================================================
# DEBUGGING
# ============================================================================
func get_session_status() -> Dictionary:
	"""Get detailed session status"""
	if not current_session:
		return {
			"active": false,
			"has_token": input_token != null
		}
	
	return {
		"active": true,
		"unit_id": current_session.unit_id,
		"is_targeting": current_session.is_targeting,
		"menu_active": current_session.menu_active,
		"valid_targets_count": current_session.valid_targets.size(),
		"has_token": input_token != null,
		"session_duration": Time.get_ticks_msec() - current_session.start_time
	}

func debug_session() -> void:
	"""Print debug information"""
	print("=== CHARM SYSTEM COORDINATOR DEBUG ===")
	var status = get_session_status()
	for key in status:
		print("%s: %s" % [key, status[key]])
	if current_session:
		print("Valid Targets: %s" % current_session.valid_targets)
	print("=====================================")
