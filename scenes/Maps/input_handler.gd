# =============================================================================
# INPUT AUTHORITY CONTRACT (for InputHandler.gd)
# =============================================================================
# Role
# ----
# InputHandler is the single authority over input modes and routing.
# Exactly one system at a time may own input via a short-lived token.
#
# Modes
# -----
# enum InputMode { idle, MOVEMENT, ABILITY_TARGETING, ACTION, AOE_TARGETING }
# Token mode_type strings map as:
#   "movement" -> MOVEMENT
#   "ability"  -> ABILITY_TARGETING
#   "action"   -> ACTION
#   "aoe"      -> AOE_TARGETING
#
# Invariants (must always hold)
# -----------------------------
# 1) If current_mode == idle  => active_token == null
# 2) If current_mode != idle  => active_token != null and active_token.is_valid()
# 3) At most one active_token exists at a time.
# 4) Any preemption (new token, input lock, owner freed) clears token and snaps to idle.
#
# Responsibilities
# ----------------
# InputHandler:
#   - Grants/revokes exclusive input via request_input_token()/release_input_token()
#   - Routes all InputEvents to the token owner (or idle handlers if no token)
#   - Cleans UI/reservations on preemption/lock (_cleanup_ui_state)
#   - Converts screen -> tile coordinates (single source of truth)
#
# Subsystems (movement/targeting/actions/menus):
#   - MUST request a token before consuming pointer/keyboard for an exclusive flow
#   - MUST release the token when finished (success or cancel)
#   - SHOULD implement `func on_input_revoked():` to self-cleanup when preempted
#   - MAY implement `handle_input(event)`, `handle_unit_clicked(id)`, `update_hover_tile(tile)`
#
# Preemption & Lock
# -----------------
# - If a new token is requested, the old token is revoked (owner.on_input_revoked() if present),
#   UI is cleaned, mode -> idle, then the new token is granted and mode updates.
# - If PlayerTurnCoordinator locks input, the active token is revoked and mode -> idle.
#
# Routing Rules
# -------------
# - With a token: events go to owner.handle_input(event) (or fallback router by mode).
# - Without a token (idle): global shortcuts only (close menus, open unit menu, etc.).
#
# Public API (stable)
# -------------------
#   func request_input_token(system: Node, mode_type: String) -> InputToken
#   func release_input_token(token: InputToken) -> void
#   func get_current_mode() -> InputMode
#   func screen_to_tile(screen_pos: Vector2) -> Vector2i
#   func handle_unit_clicked(unit_id: String) -> void
#
# Quick Usage (subsystem side)
# ----------------------------
#   var tok := input_handler.request_input_token(self, "ability")
#   if tok == null: return  # could not acquire (locked/preempted)
#   # ... now safe to drive targeting UI ...
#   # on finish/cancel:
#   input_handler.release_input_token(tok)
#   # on preemption:
#   func on_input_revoked() -> void:
#       # clear highlights/state; must be idempotent
#
# Safety Notes
# ------------
# - Always defer heavy teardown in subsystems (`call_deferred`) to avoid nulling during callbacks.
# - Guard any BattleEventBus emits with has_signal(...) to avoid crashes during early integration.
# - Coordinate conversions must go through InputHandler to keep cursor → tile math consistent.
#
# Philosophy
# ----------
# Centralize authority (tokens), decentralize behavior (owners). No hidden flags, no guessing.
# If there is no valid token, we are idle; if we are not idle, someone holds a valid token.
# =============================================================================

# =============================================================================
# InputHandler.gd - Refactored Input Authority (FIXED)
# =============================================================================
extends Node
class_name InputHandler

# =============================================================================
# INPUT TOKEN SYSTEM - New authority-based approach
# =============================================================================
class InputToken:
	var owner_system: Node
	var mode_type: String
	var granted_time: int
	
	func _init(system: Node, mode: String):
		owner_system = system
		mode_type = mode
		granted_time = Time.get_ticks_msec()
	
	func is_valid() -> bool:
		return owner_system != null and is_instance_valid(owner_system)

enum InputMode { idle, MOVEMENT, ABILITY_TARGETING, ACTION, AOE_TARGETING }
var current_mode: InputMode = InputMode.idle
var active_token: InputToken = null

# =============================================================================
# DEPENDENCIES - Fixed to match ActionController expectations
# =============================================================================
@export var ability_targeting_coordinator: AbilityTargetingCoordinator
@export var terrain_layer: TileMapLayer
@export var battle_units_parent: Node
@export var unit_action_menu: UnitActionMenu
@export var ability_selection_menu: AbilitySelectionMenu
@export var unified_movement_system: UnifiedMovementSystem  # FIXED: consistent naming
@export var action_controller: ActionController
@export var camera_2d: Camera2D
@export var highlight_manager: HighlightManager
@export var click_sound: AudioStream
@export var battle_registry: BattleRegistry
@export var player_turn_coordinator: PlayerTurnCoordinator
@export var charm_selection_menu: CharmSelectionMenu
# =============================================================================
# CORE STATE - Simplified
# =============================================================================
var is_active: bool = true
var cached_unit_id: String = ""

# Mouse tracking
var mouse_in_viewport: bool = true
var last_hovered_tile: Vector2i = Vector2i.ZERO
var last_mouse_position: Vector2 = Vector2.ZERO

# Audio
var click_audio_player: AudioStreamPlayer

# =============================================================================
# INITIALIZATION - Enhanced validation
# =============================================================================
func _ready() -> void:
	name = "InputHandler"
	if not _validate_critical_dependencies():
		return
	
	_create_click_player()
	_connect_coordinator_signals()
	call_deferred("_setup_connections")
	
	print("InputHandler: Token-based input authority initialized")

func _validate_critical_dependencies() -> bool:
	var missing: Array[String] = []
	if not terrain_layer: missing.append("terrain_layer")
	if not player_turn_coordinator: missing.append("player_turn_coordinator")
	if not battle_registry: missing.append("battle_registry")
	if not unified_movement_system: missing.append("unified_movement_system")  # FIXED
	if not action_controller: missing.append("action_controller")
	
	if not missing.is_empty():
		push_error("InputHandler: Critical dependencies missing: %s" % missing)
		push_error("InputHandler: DISABLING input processing to prevent state corruption")
		is_active = false
		return false
	return true

func _connect_coordinator_signals() -> void:
	if player_turn_coordinator and not player_turn_coordinator.input_lock_changed.is_connected(_on_input_lock_changed):
		player_turn_coordinator.input_lock_changed.connect(_on_input_lock_changed)
	if player_turn_coordinator and not player_turn_coordinator.unit_exhausted.is_connected(_on_unit_exhausted):
		player_turn_coordinator.unit_exhausted.connect(_on_unit_exhausted)

func _on_input_lock_changed(locked: bool) -> void:
	if locked and active_token:
		print("InputHandler: Input locked - revoking active token")
		_revoke_active_token()
		_cleanup_ui_state()

func _on_unit_exhausted(unit_id: String) -> void:
	if active_token:
		var active_unit: String = ""
		if is_instance_valid(player_turn_coordinator):
			active_unit = player_turn_coordinator.get_active_unit()
		if active_unit == unit_id:
			_revoke_active_token()

# =============================================================================
# TOKEN-BASED INPUT AUTHORITY - New system
# =============================================================================
func request_input_token(system: Node, mode_type: String) -> InputToken:
	if active_token:
		print("InputHandler: Revoking token from %s (mode: %s)" % [active_token.owner_system.name, active_token.mode_type])
		_revoke_active_token()
		_cleanup_ui_state() # <— add this
	active_token = InputToken.new(system, mode_type)
	_update_mode_from_token()
	print("InputHandler: Granted %s token to %s" % [mode_type, system.name])
	return active_token


func release_input_token(token: InputToken) -> void:
	"""Release an input token"""
	if active_token == token:
		print("InputHandler: Token released by %s" % token.owner_system.name)
		active_token = null
		current_mode = InputMode.idle
	else:
		push_warning("InputHandler: Attempted to release invalid token")

func _revoke_active_token() -> void:
	"""Revoke the currently active token"""
	if active_token and active_token.is_valid():
		var token_owner = active_token.owner_system  # FIXED: renamed from 'owner'
		if token_owner.has_method("on_input_revoked"):
			token_owner.on_input_revoked()
	active_token = null
	current_mode = InputMode.idle

func _update_mode_from_token() -> void:
	"""Update mode based on active token"""
	if not active_token:
		current_mode = InputMode.idle
		return
	
	match active_token.mode_type:
		"movement": current_mode = InputMode.MOVEMENT
		"ability": current_mode = InputMode.ABILITY_TARGETING
		"action": current_mode = InputMode.ACTION
		"aoe": current_mode = InputMode.AOE_TARGETING
		_: current_mode = InputMode.idle

func _validate_token() -> bool:
	"""Validate active token is still valid"""
	if not active_token:
		return true
	
	if not active_token.is_valid():
		print("InputHandler: Active token invalid - clearing")
		active_token = null
		current_mode = InputMode.idle
		return false
	
	return true

# =============================================================================
# COORDINATE CONVERSION SERVICES - Centralized authority
# =============================================================================
func screen_to_tile(screen_pos: Vector2) -> Vector2i:
	"""Convert screen position to tile coordinates - PRIMARY SERVICE"""
	if not terrain_layer or not terrain_layer.tile_set:
		push_error("InputHandler: Cannot convert coordinates - terrain setup incomplete")
		return Vector2i(-999, -999)
	
	var cam := camera_2d if camera_2d else get_viewport().get_camera_2d()
	if not cam:
		push_error("InputHandler: Cannot convert coordinates - no camera available")
		return Vector2i(-999, -999)
	
	var world_pos := cam.get_canvas_transform().affine_inverse() * screen_pos
	var local_coord := terrain_layer.to_local(world_pos)
	return terrain_layer.local_to_map(local_coord)

func get_tile_at_mouse() -> Vector2i:
	"""Get tile at current mouse position - SERVICE METHOD"""
	if not mouse_in_viewport:
		return Vector2i(-999, -999)
	return screen_to_tile(last_mouse_position)

func get_tile_at_local_position(local_pos: Vector2) -> Vector2i:
	"""Legacy compatibility method - delegates to screen_to_tile"""
	return screen_to_tile(local_pos)

func is_mouse_in_viewport() -> bool:
	"""Check if mouse is in viewport"""
	return mouse_in_viewport

# =============================================================================
# MAIN INPUT ROUTING - Token-based
# =============================================================================
func _input(event: InputEvent) -> void:
	if not is_active:
		return
	
	if event is InputEventMouseMotion:
		_track_mouse_motion(event)
	
	# Validate token before processing
	if not _validate_token():
		return
	
	# Check global input lock
	if not _can_process_input():
		return
	
	# Route based on token ownership
	if active_token:
		_route_to_token_owner(event)
	else:
		_route_idle_input(event)

func _route_to_token_owner(event: InputEvent) -> void:
	"""Route input to the system that owns the current token"""
	var token_owner = active_token.owner_system  # FIXED: renamed from 'owner'
	
	# Add click sound for left clicks
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_play_click_sound()
	
	# Route to owner's input handler ONLY - no fallback routing
	if token_owner.has_method("handle_input"):
		token_owner.handle_input(event)
func _route_by_mode(event: InputEvent) -> void:
	"""Fallback routing based on current mode"""
	match current_mode:
		InputMode.MOVEMENT:
			if unified_movement_system:
				_route_movement_fallback(event)
		InputMode.ABILITY_TARGETING:
			if ability_targeting_coordinator:
				_route_ability_fallback(event)
		InputMode.ACTION:
			if action_controller:
				_route_action_fallback(event)

func _route_movement_fallback(event: InputEvent) -> void:
	"""Fallback movement input routing"""
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var tile := screen_to_tile(event.position)
			if unified_movement_system.has_method("try_move_to_tile"):
				unified_movement_system.try_move_to_tile(tile)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if unified_movement_system.has_method("cancel_movement_targeting"):
				unified_movement_system.cancel_movement_targeting()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if unified_movement_system.has_method("cancel_movement_targeting"):
			unified_movement_system.cancel_movement_targeting()

func _route_ability_fallback(event: InputEvent) -> void:
	"""Fallback ability input routing"""
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var tile := screen_to_tile(event.position)
		if ability_targeting_coordinator.has_method("handle_tile_clicked"):
			ability_targeting_coordinator.handle_tile_clicked(tile)
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				if ability_targeting_coordinator.has_method("handle_escape_pressed"):
					ability_targeting_coordinator.handle_escape_pressed()
			KEY_ENTER, KEY_SPACE:
				if ability_targeting_coordinator.has_method("handle_confirm_pressed"):
					ability_targeting_coordinator.handle_confirm_pressed()

func _route_action_fallback(event: InputEvent) -> void:
	"""Fallback action input routing"""
	var active_handler = action_controller.get_active_handler() if action_controller else null
	if not active_handler:
		return
	
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var tile := screen_to_tile(event.position)
			if active_handler.has_method("handle_tile_click"):
				active_handler.handle_tile_click(tile)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if active_handler.has_method("handle_cancel_input"):
				active_handler.handle_cancel_input()
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				if active_handler.has_method("handle_cancel_input"):
					active_handler.handle_cancel_input()

func _route_idle_input(event: InputEvent) -> void:
	"""Handle input when no system has a token"""
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				_handle_global_escape()
			KEY_ENTER, KEY_SPACE:
				_handle_global_confirm()
			KEY_SPACE:
				_handle_next_turn()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				var tile_clicked := screen_to_tile(event.position)
				if unit_action_menu and unit_action_menu.is_menu_open():
					unit_action_menu.close_menu()
			MOUSE_BUTTON_RIGHT:
				_handle_global_cancel()

# =============================================================================
# UNIT INTERACTION - Simplified with coordinator validation
# =============================================================================
func handle_unit_clicked(unit_id: String) -> void:
	if not _can_process_input():
		_handle_blocked_input("unit_click", {"unit_id": unit_id})
		return

	# If a system has input token, forward to them — and DO NOT fall through.
	if active_token:
		var token_owner := active_token.owner_system  # FIXED: renamed from 'owner'
		if token_owner.has_method("handle_unit_clicked"):
			token_owner.handle_unit_clicked(unit_id)
		else:
			# Explicitly block switching while an action owns input
			_handle_blocked_input("unit_click", {"unit_id": unit_id})
		return

	# No token -> normal idle selection/menu flow
	set_cached_unit_id(unit_id)
	if _is_player_unit(unit_id):
		if _is_unit_exhausted(unit_id):
			_handle_exhausted_unit_click(unit_id)
		elif _can_unit_receive_input(unit_id):
			_show_unit_action_menu(unit_id)
	elif _is_enemy_unit(unit_id):
		_show_enemy_info(unit_id)

# =============================================================================
# VALIDATION HELPERS - Coordinator integration
# =============================================================================
func _can_process_input() -> bool:
	return player_turn_coordinator.can_process_input()

func _can_unit_receive_input(unit_id: String) -> bool:
	if not player_turn_coordinator.can_process_input():
		return false
	return player_turn_coordinator.is_unit_actionable(unit_id)

func _is_unit_exhausted(unit_id: String) -> bool:
	if not player_turn_coordinator:
		return false
	return player_turn_coordinator.is_unit_exhausted(unit_id)

func _is_player_unit(unit_id: String) -> bool:
	return battle_registry.is_player_unit(unit_id)

func _is_enemy_unit(unit_id: String) -> bool:
	return battle_registry.is_enemy_unit(unit_id)

# =============================================================================
# MENU INTEGRATION - Enhanced with exhaustion handling
# =============================================================================
func _show_unit_action_menu(unit_id: String) -> void:
	if not _can_unit_receive_input(unit_id):
		return
	
	if not unit_action_menu:
		push_error("InputHandler: Cannot show menu - UnitActionMenu missing")
		return
	
	if player_turn_coordinator.reserve_unit_for_action(unit_id):
		if unit_action_menu.has_method("show_for_unit_centered"):
			unit_action_menu.show_for_unit_centered(unit_id)
		else:
			push_error("InputHandler: UnitActionMenu missing required method")
			player_turn_coordinator.release_active_unit()
	else:
		print("InputHandler: Cannot reserve unit %s for menu" % unit_id)

func _show_enemy_info(unit_id: String) -> void:
	if battle_registry:
		var stats_comp = battle_registry.get_unit_component(unit_id, "stats")
		if stats_comp:
			print("Enemy Info: %s HP: %d/%d" % [unit_id, stats_comp.current_hp, stats_comp.max_hp])

func _handle_blocked_input(action_type: String, data: Dictionary) -> void:
	match action_type:
		"unit_click":
			var unit_id: String = data.get("unit_id", "")
			if _is_player_unit(unit_id):
				if _is_unit_exhausted(unit_id):
					print("InputHandler: Unit %s has completed their turn" % unit_id)
				else:
					print("InputHandler: Unit %s is busy" % unit_id)
			elif _is_enemy_unit(unit_id):
				_show_enemy_info(unit_id)

# =============================================================================
# MENU EVENT HANDLERS - Coordinator integration
# =============================================================================
func _on_menu_action_selected(action_type: String) -> void:
	if cached_unit_id.is_empty() or not action_controller:
		return

	var ok := false
	match action_type:
		"move":
			ok = action_controller.start_movement(cached_unit_id)   # movement system now owns input
		"ability":
			ok = action_controller.start_ability(cached_unit_id)    # ability flow now owns input
		"charm":
			ok = action_controller.start_charm(cached_unit_id)
		"wait":
			ok = action_controller.execute_wait(cached_unit_id)
	if not ok:
		# If starting failed, explicitly free ownership
		player_turn_coordinator.release_active_unit()

func _on_menu_closed() -> void:
	print("InputHandler: Menu closed - releasing active unit")
	player_turn_coordinator.release_active_unit()
func _handle_next_turn() -> void:
	"""Handle space bar - advance turn if possible"""
	if player_turn_coordinator and player_turn_coordinator.can_any_unit_still_act():
		player_turn_coordinator.force_end_turn()
# =============================================================================
# GLOBAL INPUT HANDLERS
# =============================================================================
func _handle_global_escape() -> void:
	if unit_action_menu and unit_action_menu.is_menu_open():
		unit_action_menu.close_menu()
		player_turn_coordinator.release_active_unit()
	elif ability_selection_menu and ability_selection_menu.has_method("close"):
		ability_selection_menu.close()

func _handle_global_cancel() -> void:
	if unit_action_menu and unit_action_menu.is_menu_open():
		unit_action_menu.close_menu()
		player_turn_coordinator.release_active_unit()

func _handle_global_confirm() -> void:
	pass

# =============================================================================
# MOUSE TRACKING - Enhanced hover system
# =============================================================================
func _track_mouse_motion(event: InputEventMouseMotion) -> void:
	last_mouse_position = event.position
	var viewport_size := get_viewport().get_visible_rect().size
	var rect := Rect2(Vector2.ZERO, viewport_size)
	
	var was_in := mouse_in_viewport
	mouse_in_viewport = rect.has_point(event.position)
	
	if mouse_in_viewport != was_in and not mouse_in_viewport:
		_clear_hover_effects()
		return
	
	if not mouse_in_viewport:
		return
	
	var current_tile := screen_to_tile(event.position)
	if current_tile != last_hovered_tile:
		last_hovered_tile = current_tile
		
		# Update highlight manager
		if highlight_manager:
			highlight_manager.set_hover_tile(current_tile)
		
		# Notify active system of hover
		if active_token and active_token.owner_system.has_method("update_hover_tile"):
			active_token.owner_system.update_hover_tile(current_tile)

func _clear_hover_effects() -> void:
	if highlight_manager:
		highlight_manager.clear_hover_tile()
	
	if active_token and active_token.owner_system.has_method("clear_hover_tile"):
		active_token.owner_system.clear_hover_tile()
	
	last_hovered_tile = Vector2i(-999, -999)

# =============================================================================
# AUDIO SYSTEM
# =============================================================================
func _create_click_player():
	click_audio_player = AudioStreamPlayer.new()
	click_audio_player.name = "ClickPlayer"
	click_audio_player.volume_db = -10
	add_child(click_audio_player)

func _play_click_sound():
	if click_audio_player and click_sound:
		click_audio_player.stream = click_sound
		click_audio_player.play()

# =============================================================================
# CONNECTION SETUP - Simplified
# =============================================================================
func _setup_connections() -> void:
	_connect_unit_clicks()
	_connect_menu_signals()

func _connect_unit_clicks() -> void:
	if battle_units_parent:
		_connect_units_in_parent(battle_units_parent)

func _connect_units_in_parent(parent_node: Node) -> void:
	for u in parent_node.get_children():
		_connect_unit(u)
	if not parent_node.child_entered_tree.is_connected(_connect_unit):
		parent_node.child_entered_tree.connect(_connect_unit)

func _connect_unit(unit_node: Node) -> void:
	if unit_node.has_signal("unit_clicked") and unit_node.has_method("get_unit_id"):
		if not unit_node.unit_clicked.is_connected(_on_unit_clicked):
			unit_node.unit_clicked.connect(_on_unit_clicked)


func _connect_menu_signals() -> void:
	if unit_action_menu and unit_action_menu.has_signal("action_selected") \
	and not unit_action_menu.action_selected.is_connected(_on_menu_action_selected):
		unit_action_menu.action_selected.connect(_on_menu_action_selected)

func _on_unit_clicked(unit_id: String) -> void:
	handle_unit_clicked(unit_id)

# =============================================================================
# COORDINATOR EVENT HANDLERS
# =============================================================================
func _on_unit_state_changed(unit_id: String, old_state: int, new_state: int) -> void:
	if new_state == PlayerTurnCoordinator.UnitState.EXHAUSTED and cached_unit_id == unit_id:
		clear_cached_unit_id()
		print("InputHandler: Cleared cached unit %s (became exhausted)" % unit_id)

func _cleanup_ui_state() -> void:
	if ability_selection_menu and ability_selection_menu.has_method("close"):
		ability_selection_menu.close()
	if unit_action_menu and unit_action_menu.is_menu_open():
		unit_action_menu.close_menu()
	
	player_turn_coordinator.release_active_unit()
	_clear_hover_effects()
	print("InputHandler: UI state cleaned up")
# In InputHandler._handle_exhausted_unit_click():
func _handle_exhausted_unit_click(unit_id: String) -> void:
	var turn_summary = player_turn_coordinator.get_turn_summary()
	print("Unit %s has completed their turn (%d/%d units finished)" % [
		unit_id, 
		turn_summary.exhausted_count,
		turn_summary.total_actionable
	])
# =============================================================================
# PUBLIC API - Simplified
# =============================================================================
func set_cached_unit_id(unit_id: String) -> void:
	cached_unit_id = unit_id

func get_cached_unit_id() -> String:
	return cached_unit_id

func clear_cached_unit_id() -> void:
	cached_unit_id = ""

func set_active(active: bool) -> void:
	is_active = active
	if not active:
		_clear_hover_effects()

func close_menu() -> void:
	if unit_action_menu:
		unit_action_menu.close_menu()

func get_current_mode() -> InputMode:
	return current_mode

func is_in_mode(check_mode: InputMode) -> bool:
	return current_mode == check_mode

# =============================================================================
# DEBUG SYSTEM
# =============================================================================
func debug_input_state() -> void:
	print("=== TOKEN-BASED INPUT HANDLER DEBUG ===")
	print("Active: %s" % is_active)
	print("Mode: %s" % _get_mode_name(current_mode))
	print("Can Process: %s" % _can_process_input())
	
	if active_token:
		print("Active Token: %s (%s)" % [active_token.owner_system.name, active_token.mode_type])
		print("Token Valid: %s" % active_token.is_valid())
	else:
		print("No Active Token")
	
	print("Mouse In Viewport: %s" % mouse_in_viewport)
	print("Last Hovered Tile: %s" % last_hovered_tile)
	print("Cached Unit: %s" % cached_unit_id)
	print("==========================================")

func _get_mode_name(mode: InputMode) -> String:
	match mode:
		InputMode.idle: return "idle"
		InputMode.MOVEMENT: return "MOVEMENT"
		InputMode.ACTION: return "ACTION"
		InputMode.ABILITY_TARGETING: return "ABILITY_TARGETING"
		InputMode.AOE_TARGETING: return "AOE_TARGETING"
		_: return "UNKNOWN"
