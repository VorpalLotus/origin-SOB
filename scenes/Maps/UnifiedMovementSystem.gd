# ==============================================================================
# UNIFIED MOVEMENT SYSTEM - Refactored for InputHandler Token System
# ==============================================================================
# INTEGRATION CHANGES:
# - Removed direct input handling (_input, mouse tracking)
# - Added proper token request/release cycle
# - Implements InputHandler's expected interface (handle_input, on_input_revoked)
# - Uses InputHandler's coordinate conversion services
# - Proper cleanup on token revocation
# ==============================================================================

extends Node
class_name UnifiedMovementSystem

# Signals - unchanged
signal targeting_started(unit_id: String)
signal targeting_ended(unit_id: String)
signal movement_completed(unit_id: String, from_tiles: Array[Vector2i], to_tiles: Array[Vector2i])
signal movement_tiles_calculated(unit_id: String, reachable_tiles: Array[Vector2i])

# Dependencies
@export var tile_manager: TileManager  # TileManager for spatial authority
@export var highlight_manager: HighlightManager  # HighlightManager for visual feedback
@export var battle_events: BattleEventBus  # BattleEventBus for event notifications
@export var battle_registry: BattleRegistry # BattleRegistry for unit stats
@export var player_turn_coordinator: PlayerTurnCoordinator  # PlayerTurnCoordinator for state validation
@export var input_handler: InputHandler  # InputHandler for token-based input
@export var action_controller: ActionController
# Token-based input state
var input_token: InputHandler.InputToken = null

# Movement state - simplified
var is_targeting_active: bool = false
var active_unit_id: String = ""

# Movement data - unchanged
var _range: int = 0
var _current_footprint: Array[Vector2i] = []
var _reachable_positions: Dictionary = {}  # endpoint -> FootprintPosition
var _reachable_tiles: Array[Vector2i] = []

# Pathfinding fields - unchanged
var _parents: Dictionary = {}       # Vector2i origin(min) -> parent origin(min)
var _g_cost: Dictionary = {}        # Vector2i origin(min) -> int cost
var _start_origin: Vector2i
var _footprint_side: int = 1        # square size (w==h)

# Preview state - simplified (no direct mouse tracking)
var _last_preview_path: Array[Vector2i] = []
var _last_preview_tiles: Array[Vector2i] = []

class FootprintPosition:
	var footprint_origin: Vector2i
	var footprint_tiles: Array[Vector2i] = []
	var path: Array[Vector2i] = []  # Path of origin tiles
	var cost: int = 0

# ==============================================================================
# INPUT HANDLER INTEGRATION - New token-based system
# ==============================================================================

func handle_input(event: InputEvent) -> void:
	"""Handle input events forwarded from InputHandler when we own the token"""
	if not is_targeting_active or not input_token:
		return
	
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_handle_left_click(event)
			MOUSE_BUTTON_RIGHT:
				_handle_right_click()
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				_handle_escape_key()
			KEY_ENTER, KEY_SPACE:
				_handle_confirm_key()

func on_input_revoked() -> void:
	"""Called by InputHandler when our token is revoked"""
	print("UnifiedMovementSystem: Input token revoked - cleaning up")
	_cleanup_targeting_state()

func update_hover_tile(tile: Vector2i) -> void:
	"""Called by InputHandler when mouse hovers over a new tile"""
	if is_targeting_active:
		_preview_movement_to_tile(tile)
		#print("🖱️ Hover tile for movement: %s" % [tile])


func clear_hover_tile() -> void:
	"""Called by InputHandler when mouse leaves viewport or stops hovering"""
	if is_targeting_active:
		_clear_preview_visuals()

# ==============================================================================
# TOKEN MANAGEMENT - New system
# ==============================================================================

func _request_input_token() -> bool:
	"""Request input token from InputHandler"""
	if not input_handler:
		push_error("UnifiedMovementSystem: InputHandler not available")
		return false
	
	input_token = input_handler.request_input_token(self, "movement")
	if not input_token:
		push_warning("UnifiedMovementSystem: Failed to acquire input token")
		return false
	
	print("UnifiedMovementSystem: Acquired input token")
	return true

func _release_input_token() -> void:
	"""Release our input token"""
	if input_token and input_handler:
		input_handler.release_input_token(input_token)
		print("UnifiedMovementSystem: Released input token")
	input_token = null

# ==============================================================================
# MOVEMENT TARGETING API - Refactored for token system
# ==============================================================================

func start_movement_targeting(unit_id: String) -> bool:
	"""Start movement targeting with token acquisition"""
	if unit_id.is_empty():
		push_warning("UnifiedMovementSystem.start_movement_targeting: empty unit_id")
		return false
	
	if tile_manager == null:
		push_error("UnifiedMovementSystem: tile_manager is required")
		return false
	
	# Clean up any existing targeting first
	if is_targeting_active:
		cancel_movement_targeting()
	
	# Try to acquire input token
	if not _request_input_token():
		return false
	
	active_unit_id = unit_id
	
	if not _refresh_unit_footprint(unit_id):
		push_error("Failed to get footprint for unit: " + unit_id)
		_release_input_token()
		return false
	
	_range = _get_move_range(unit_id)
	_calculate_reachable_positions()
	_show_highlights()
	
	# Notify coordinator of targeting start
	if player_turn_coordinator and player_turn_coordinator.has_method("set_active_unit"):
		player_turn_coordinator.set_active_unit(unit_id)
	
	is_targeting_active = true
	emit_signal("movement_tiles_calculated", unit_id, _reachable_tiles)
	emit_signal("targeting_started", unit_id)
	return true

func cancel_movement_targeting() -> void:
	"""Cancel movement targeting and release token"""
	if not is_targeting_active:
		return
	
	print("UnifiedMovementSystem: Cancelling movement targeting")
	
	# Notify coordinator of cancellation
	if player_turn_coordinator and player_turn_coordinator.has_method("on_movement_canceled"):
		player_turn_coordinator.on_movement_canceled(active_unit_id)
	
	_cleanup_targeting_state()

func _cleanup_targeting_state() -> void:
	"""Clean up all targeting state and release token"""
	_clear_highlights()
	_reset_preview_cache()
	
	# Release token
	_release_input_token()
	
	# Reset state
	if is_targeting_active:
		emit_signal("targeting_ended", active_unit_id)
	
	is_targeting_active = false
	active_unit_id = ""

# Backward compatibility wrapper
func start_targeting_unit(unit_id: String, movement_range: int) -> void:
	"""Legacy API - delegates to start_movement_targeting"""
	_range = movement_range  # Override with explicit range if provided
	start_movement_targeting(unit_id)

func cancel_targeting() -> void:
	"""Legacy API - delegates to cancel_movement_targeting"""
	cancel_movement_targeting()

# ==============================================================================
# INPUT EVENT HANDLERS - Refactored to use InputHandler services
# ==============================================================================

func _handle_left_click(event: InputEventMouseButton) -> void:
	"""Handle left mouse click during movement targeting"""
	var tile_clicked = _get_tile_from_mouse_event(event)
	if tile_clicked == Vector2i(-999, -999):
		return
	
	# Validate with PlayerTurnCoordinator if available
	if not _can_execute_movement():
		print("UnifiedMovementSystem: Movement blocked by coordinator")
		return
	
	if try_move_to_tile(tile_clicked):
		print("UnifiedMovementSystem: Movement executed to tile %s" % tile_clicked)
	else:
		print("UnifiedMovementSystem: Invalid movement target: %s" % tile_clicked)

func _handle_right_click() -> void:
	"""Handle right mouse click - cancel targeting"""
	cancel_movement_targeting()

func _handle_escape_key() -> void:
	"""Handle escape key - cancel targeting"""
	cancel_movement_targeting()

func _handle_confirm_key() -> void:
	"""Handle confirm key - execute movement to current hover tile"""
	# Get current hover tile from InputHandler
	var hover_tile = input_handler.get_tile_at_mouse() if input_handler else Vector2i(-999, -999)
	
	if hover_tile != Vector2i(-999, -999) and is_tile_reachable(hover_tile):
		if _can_execute_movement():
			try_move_to_tile(hover_tile)

func _get_tile_from_mouse_event(event: InputEventMouseButton) -> Vector2i:
	"""Get tile coordinates from mouse event using InputHandler service"""
	if input_handler:
		return input_handler.screen_to_tile(event.position)
	
	# Fallback: return invalid tile
	push_warning("UnifiedMovementSystem: InputHandler coordinate service unavailable")
	return Vector2i(-999, -999)
func _reshow_menu_after_movement(unit_id: String) -> void:
	"""Reshow the action menu after movement if unit can still act"""
	if not player_turn_coordinator:
		return
	
	# Check if unit can still perform actions
	if player_turn_coordinator.can_unit_act(unit_id):
		# Use ActionController to reshow menu
		if action_controller and action_controller.has_method("reshow_menu_for_unit"):
			print("UnifiedMovementSystem: Reshowing menu for %s after movement" % unit_id)
			action_controller.reshow_menu_for_unit(unit_id)
# ==============================================================================
# HOVER AND PREVIEW SYSTEM - Simplified for InputHandler integration
# ==============================================================================

func _preview_movement_to_tile(target_tile: Vector2i) -> void:
	"""Preview movement - called by InputHandler hover system"""
	if not is_targeting_active:
		return
	if not _reachable_positions.has(target_tile):
		_clear_preview_visuals()
		return
	
	var fp: FootprintPosition = _reachable_positions[target_tile] as FootprintPosition
	var path_origins: Array[Vector2i] = fp.path
	var dest_tiles: Array[Vector2i] = fp.footprint_tiles
	
	# Build corridor tiles (union of footprints along the path)
	var corridor := _corridor_tiles(path_origins, _footprint_side)
	
	_clear_preview_visuals()
	_last_preview_path = corridor.duplicate()
	_last_preview_tiles = dest_tiles.duplicate()
	
	if highlight_manager:
		highlight_manager.set_path_tiles(corridor)
		highlight_manager.set_preview_tiles(dest_tiles)

func _clear_preview_visuals() -> void:
	"""Clear preview visuals"""
	if highlight_manager:
		highlight_manager.clear_path_tiles()
		highlight_manager.clear_preview_tiles()

# ==============================================================================
# MOVEMENT EXECUTION - Enhanced validation
# ==============================================================================

func try_move_to_tile(target_tile: Vector2i) -> bool:
	"""Execute movement with enhanced validation and coordination"""
	if not is_targeting_active or active_unit_id.is_empty():
		return false
	if not _reachable_positions.has(target_tile):
		return false
	if not input_token:
		push_warning("UnifiedMovementSystem: No input token - cannot execute movement")
		return false
	
	# Enhanced validation
	if not _can_execute_movement():
		print("UnifiedMovementSystem: Movement execution blocked")
		return false
	
	var fp: FootprintPosition = _reachable_positions[target_tile] as FootprintPosition
	var from_tiles := _current_footprint.duplicate()
	var to_tiles := fp.footprint_tiles.duplicate()
	
	# Apply movement using TileManager's set_unit_footprint
	var applied := false
	if tile_manager and tile_manager.has_method("set_unit_footprint"):
		applied = tile_manager.set_unit_footprint(active_unit_id, to_tiles)
	else:
		push_error("UnifiedMovementSystem: TileManager must implement set_unit_footprint")
		return false
	
	if not applied:
		push_warning("UnifiedMovementSystem: Failed to move unit %s" % active_unit_id)
		return false
	
	# Notify coordinator of successful movement
	if player_turn_coordinator and player_turn_coordinator.has_method("on_unit_moved"):
		player_turn_coordinator.on_unit_moved(active_unit_id, from_tiles, to_tiles)
	
	emit_signal("movement_completed", active_unit_id, from_tiles, to_tiles)
	
	# Calculate direction for battle events
	var dir := _calculate_movement_direction(fp.path)
	
	if battle_events and battle_events.has_signal("unit_moved"):
		battle_events.emit_signal("unit_moved", active_unit_id, from_tiles, to_tiles, dir)
	
	# Clean up after successful movement
	_cleanup_targeting_state()
	return applied

func _can_execute_movement() -> bool:
	"""Enhanced movement validation"""
	if not player_turn_coordinator:
		return true  # Fallback to allowing movement
	
	# Check multiple conditions atomically
	return (player_turn_coordinator.can_unit_move(active_unit_id) and 
			player_turn_coordinator.can_process_input() and
			not active_unit_id.is_empty() and
			is_targeting_active and
			input_token != null)

# ==============================================================================
# QUERY API - Enhanced with token validation
# ==============================================================================

func is_tile_reachable(tile: Vector2i) -> bool:
	"""Check if tile is reachable (enhanced with token validation)"""
	if not input_token or not is_targeting_active:
		return false
	if not _reachable_positions.has(tile):
		return false
	
	# Additional validation with coordinator
	if player_turn_coordinator and not player_turn_coordinator.can_unit_move(active_unit_id):
		return false
	
	return true

func get_reachable_tiles() -> Array[Vector2i]:
	"""Get all tiles reachable by movement"""
	return _reachable_tiles.duplicate()

func get_active_unit() -> String:
	"""Get currently active unit for targeting"""
	return active_unit_id

func is_movement_targeting_active() -> bool:
	"""Check if movement targeting is currently active"""
	return is_targeting_active and input_token != null

# ==============================================================================
# PATHFINDING AND REACHABILITY - Core algorithm unchanged
# ==============================================================================

func _refresh_unit_footprint(unit_id: String) -> bool:
	_current_footprint.clear()
	if tile_manager == null:
		return false
	
	var tiles: Array[Vector2i] = []
	if tile_manager.has_method("get_unit_footprint"):
		tiles = tile_manager.get_unit_footprint(unit_id)
	else:
		push_error("UnifiedMovementSystem: TileManager must implement get_unit_footprint(unit_id)")
		return false
	
	if tiles.is_empty():
		push_warning("UnifiedMovementSystem: Unit %s has no footprint tiles" % unit_id)
		return false
	
	_current_footprint = tiles.duplicate()
	
	var b = _get_footprint_bounds(_current_footprint)
	var w = b.max_x - b.min_x + 1
	var h = b.max_y - b.min_y + 1
	_footprint_side = max(w, h)
	_start_origin = Vector2i(b.min_x, b.min_y)
	return true

func _calculate_reachable_positions() -> void:
	_reachable_positions.clear()
	_reachable_tiles.clear()
	_parents.clear()
	_g_cost.clear()
	
	if _current_footprint.is_empty() or _range <= 0:
		return
	
	var s: int = _footprint_side
	var start: Vector2i = _start_origin
	var effective_range: int = _range
	
	_parents[start] = Vector2i(-999999, -999999)
	_g_cost[start] = 0
	
	var q: Array[Vector2i] = [start]
	
	while not q.is_empty():
		var cur: Vector2i = q.pop_front()
		var cur_cost: int = int(_g_cost[cur])
		
		var fp := FootprintPosition.new()
		fp.footprint_origin = cur
		fp.footprint_tiles = _footprint_tiles_at(cur, s)
		fp.path = _reconstruct_path(cur)
		fp.cost = cur_cost
		
		for tile in fp.footprint_tiles:
			if not _reachable_positions.has(tile):
				_reachable_positions[tile] = fp
				_reachable_tiles.append(tile)
		
		if cur_cost >= effective_range:
			continue
		
		for dir in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
			var nxt: Vector2i = cur + dir
			var nxt_cost: int = cur_cost + 1
			if _g_cost.has(nxt) and nxt_cost >= int(_g_cost[nxt]):
				continue
			if not _footprint_clear_at(nxt, s):
				continue
			_g_cost[nxt] = nxt_cost
			_parents[nxt] = cur
			q.append(nxt)

# ==============================================================================
# HELPER FUNCTIONS - Core logic unchanged
# ==============================================================================

func _get_move_range(unit_id: String) -> int:
	if _range > 0:
		return _range
	
	if battle_registry:
		if battle_registry.has_method("get_movement_range"):
			return int(battle_registry.get_movement_range(unit_id))
		if battle_registry.has_method("get_unit_stat"):
			return int(battle_registry.get_unit_stat(unit_id, "move", 3))
	return 3

func _calculate_movement_direction(path: Array[Vector2i]) -> String:
	"""Calculate movement direction from path"""
	var dir := "west"  # default
	if path.size() >= 2:
		var a := path[path.size()-2]
		var b := path[path.size()-1]
		var d := b - a
		if d.x > 0: dir = "right"
		elif d.x < 0: dir = "left"
		elif d.y > 0: dir = "down"
		elif d.y < 0: dir = "up"
	return dir

func _footprint_tiles_at(origin_min: Vector2i, side: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(origin_min.y, origin_min.y + side):
		for x in range(origin_min.x, origin_min.x + side):
			out.append(Vector2i(x, y))
	return out

func _corridor_tiles(path_origins: Array[Vector2i], s: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var seen := {}
	for o in path_origins:
		for t in _footprint_tiles_at(o, s):
			if not seen.has(t):
				seen[t] = true
				out.append(t)
	return out

func _footprint_clear_at(origin_min: Vector2i, side: int) -> bool:
	var tiles := _footprint_tiles_at(origin_min, side)
	
	if tile_manager and tile_manager.has_method("can_unit_move_to_footprint"):
		return bool(tile_manager.can_unit_move_to_footprint(active_unit_id, tiles))
	
	return _are_tiles_clear(tiles, active_unit_id)

func _are_tiles_clear(tiles: Array[Vector2i], exclude_unit_id: String = "") -> bool:
	if tile_manager == null:
		return true
	
	if tile_manager.has_method("are_all_passable_for_unit"):
		return tile_manager.are_all_passable_for_unit(tiles, exclude_unit_id)
	
	for tile in tiles:
		if tile_manager.has_method("is_tile_passable_for_unit"):
			if not tile_manager.is_tile_passable_for_unit(tile, exclude_unit_id):
				return false
		elif tile_manager.has_method("is_tile_passable"):
			if not tile_manager.is_tile_passable(tile):
				return false
	
	return true

func _reconstruct_path(dest_origin: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not _g_cost.has(dest_origin):
		return out
	var cur := dest_origin
	while cur != Vector2i(-999999, -999999):
		out.append(cur)
		cur = _parents.get(cur, Vector2i(-999999, -999999))
	out.reverse()
	return out

func _get_footprint_bounds(tiles: Array[Vector2i]) -> Dictionary:
	if tiles.is_empty():
		return {"min_x": 0, "max_x": 0, "min_y": 0, "max_y": 0}
	
	var min_x := tiles[0].x
	var max_x := tiles[0].x
	var min_y := tiles[0].y
	var max_y := tiles[0].y
	
	for tile in tiles:
		min_x = min(min_x, tile.x)
		max_x = max(max_x, tile.x)
		min_y = min(min_y, tile.y)
		max_y = max(max_y, tile.y)
	
	return {"min_x": min_x, "max_x": max_x, "min_y": min_y, "max_y": max_y}

# ==============================================================================
# HIGHLIGHT MANAGEMENT - Core logic unchanged
# ==============================================================================

func _show_highlights() -> void:
	if highlight_manager == null:
		return
	
	var all_highlight_tiles: Array[Vector2i] = []
	var seen := {}
	
	for tile in _reachable_tiles:
		if _reachable_positions.has(tile):
			var fp: FootprintPosition = _reachable_positions[tile]
			for ft in fp.footprint_tiles:
				if not seen.has(ft):
					seen[ft] = true
					all_highlight_tiles.append(ft)
			
			var corridor := _corridor_tiles(fp.path, _footprint_side)
			for ct in corridor:
				if not seen.has(ct):
					seen[ct] = true
					all_highlight_tiles.append(ct)
	
	if highlight_manager.has_method("set_base_highlights"):
		var base_color: Color = highlight_manager.movement_color
		base_color.a = highlight_manager.base_alpha
		highlight_manager.set_base_highlights(all_highlight_tiles, base_color)
	elif highlight_manager.has_method("set_movement_tiles"):
		highlight_manager.set_movement_tiles(all_highlight_tiles)

func _clear_highlights() -> void:
	if highlight_manager:
		if highlight_manager.has_method("clear_all_base_highlights"):
			highlight_manager.clear_all_base_highlights()
		else:
			if highlight_manager.has_method("clear_movement_tiles"):
				highlight_manager.clear_movement_tiles()
			if highlight_manager.has_method("clear_path_tiles"):
				highlight_manager.clear_path_tiles()
			if highlight_manager.has_method("clear_preview_tiles"):
				highlight_manager.clear_preview_tiles()
			if highlight_manager.has_method("clear_hover_tile"):
				highlight_manager.clear_hover_tile()

func _reset_preview_cache() -> void:
	_last_preview_path.clear()
	_last_preview_tiles.clear()

# ==============================================================================
# DEBUG SYSTEM - Added token status
# ==============================================================================

func debug_movement_state() -> void:
	print("=== UNIFIED MOVEMENT SYSTEM DEBUG ===")
	print("Is Targeting Active: %s" % is_targeting_active)
	print("Active Unit: %s" % active_unit_id)
	print("Has Input Token: %s" % (input_token != null))
	print("Movement Range: %s" % _range)
	print("Reachable Tiles Count: %s" % _reachable_tiles.size())
	print("Current Footprint: %s" % _current_footprint)
	print("Can Execute Movement: %s" % _can_execute_movement())
	print("=====================================")
