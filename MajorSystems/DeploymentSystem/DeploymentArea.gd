# DeploymentZone.gd - Clean Deployment Zone
# RESPONSIBILITIES:
# 1. Define deployment area (list of tiles)
# 2. Handle deployment UI/interaction
# 3. Show unit previews
# 4. Convert coordinates via TileManager (read-only)
# 
# DOES NOT: Store data in TileManager, manage unit footprints

extends Area2D
class_name DeploymentZone

# ============================================================================
# CORE ZONE DATA
# ============================================================================
@export var id: String = ""
@export var tiles: Array[Vector2i] = []  # Deployment area definition

# ============================================================================
# EASY ZONE DEFINITION - Inspector Helpers (Manual Definition Only)
# ============================================================================
@export_group("Zone Definition Helpers")
@export var origin_tile: Vector2i = Vector2i(0, 0)
@export var zone_width: int = 1
@export var zone_height: int = 1
@export var manual_generate_rectangle: bool = false : set = _on_manual_generate_changed

# ============================================================================
# DEPENDENCIES - Read-only access
# ============================================================================
@export var tile_manager: TileManager  # For coordinate conversion only

# ============================================================================
# VISUAL SETTINGS
# ============================================================================
@export_group("Zone Visuals")
@export var show_zone_outline: bool = true
@export var show_individual_tiles: bool = false
@export var show_zone_fill: bool = true

@export_subgroup("Colors")
@export var zone_outline_color: Color = Color(0.3, 0.7, 1.0, 0.8)
@export var zone_fill_color: Color = Color(0.2, 0.5, 0.8, 0.3)
@export var tile_border_color: Color = Color(0.4, 0.8, 1.0, 0.6)
@export var hover_color: Color = Color(0.5, 0.9, 1.0, 0.5)
@export var highlight_color: Color = Color(0.9, 0.9, 0.2, 0.6)
@export var invalid_color: Color = Color(0.8, 0.2, 0.2, 0.4)

@export_subgroup("Border Settings")
@export var border_width: float = 3.0
@export var tile_border_width: float = 10.0

@export_group("Unit Preview")
@export var preview_scale: Vector2 = Vector2(1, 1)
@export var preview_alpha: float = 0.85

# ============================================================================
# STATE
# ============================================================================
var assigned_unit_id: String = ""
var is_deployment_active: bool = true
var is_hovered: bool = false
var is_highlighted: bool = false
var is_valid_target: bool = true

# ============================================================================
# COMPONENTS
# ============================================================================
var unit_preview_sprite: AnimatedSprite2D = null
var sprite_service: UnitSpriteService = null
var battle_event_bus: BattleEventBus

# ============================================================================
# SIGNALS
# ============================================================================
signal zone_clicked(zone_id: String)
signal zone_hover_started(zone_id: String)
signal zone_hover_ended(zone_id: String)

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	if id.is_empty():
		id = name
	
	add_to_group("deployment_zones")
	z_index = 1
	
	# Setup for input
	input_pickable = true
	monitoring = false
	monitorable = false
	
	# Connect signals
	input_event.connect(_on_zone_input)
	mouse_entered.connect(_on_zone_hover_start)
	mouse_exited.connect(_on_zone_hover_end)
	
	# Create unit preview
	_create_unit_preview()
	
	# Connect to loading phase signals
	_connect_loading_signals()
	
	# Validate setup
	_validate_zone_setup()
	
	print("🎯 DeploymentZone '%s' ready with %d tiles" % [id, tiles.size()])

func _validate_zone_setup() -> void:
	"""Validate zone configuration"""
	var issues: Array[String] = []
	
	if tiles.is_empty():
		issues.append("No tiles defined")
	
	if not tile_manager:
		issues.append("No TileManager assigned for coordinate conversion")
	
	if issues.size() > 0:
		push_error("❌ Zone '%s' issues: %s" % [id, issues])
	else:
		print("✅ Zone '%s' validated: %d tiles, TileManager connected" % [id, tiles.size()])

func _connect_loading_signals() -> void:
	"""Connect to cleanup signals"""
	if battle_event_bus:
		if battle_event_bus.has_signal("battle_loading_started"):
			if not battle_event_bus.battle_loading_started.is_connected(_on_loading_started):
				battle_event_bus.battle_loading_started.connect(_on_loading_started)
		
		if battle_event_bus.has_signal("deployment_completed"):
			if not battle_event_bus.deployment_completed.is_connected(_on_deployment_completed):
				battle_event_bus.deployment_completed.connect(_on_deployment_completed)

# ============================================================================
# ZONE DEFINITION HELPERS
# ============================================================================
func _on_manual_generate_changed(value: bool) -> void:
	"""Manually generate rectangular zone when button is pressed"""
	if value and Engine.is_editor_hint():
		generate_rectangle_zone(origin_tile, zone_width, zone_height)
		manual_generate_rectangle = false  # Reset button
		print("🔧 Manual zone generation complete in editor")

func generate_rectangle_zone(origin: Vector2i, width: int, height: int) -> void:
	"""Generate a rectangular zone from origin"""
	print("🔧 Generating rectangle: origin=%s, width=%d, height=%d" % [origin, width, height])
	tiles.clear()
	
	for y in range(height):
		for x in range(width):
			var new_tile = Vector2i(origin.x + x, origin.y + y)
			tiles.append(new_tile)
	
	print("✅ Generated %dx%d zone at %s: %d tiles" % [width, height, origin, tiles.size()])
	queue_redraw()

func add_tile(tile: Vector2i) -> void:
	"""Add a single tile to the zone"""
	if tile not in tiles:
		tiles.append(tile)
		print("➕ Added tile %s to zone '%s'" % [tile, id])
		queue_redraw()

func remove_tile(tile: Vector2i) -> void:
	"""Remove a tile from the zone"""
	tiles.erase(tile)
	print("➖ Removed tile %s from zone '%s'" % [tile, id])
	queue_redraw()

func clear_tiles() -> void:
	"""Clear all tiles"""
	tiles.clear()
	print("🧹 Cleared all tiles from zone '%s'" % id)
	queue_redraw()

# ============================================================================
# COORDINATE CONVERSION - Read-only via TileManager
# ============================================================================
func tile_to_world_position(tile_coord: Vector2i) -> Vector2:
	"""Convert tile coordinate to world position"""
	if not tile_manager:
		push_error("❌ DeploymentZone '%s': Cannot convert coordinates without TileManager!" % id)
		return Vector2.ZERO
	
	return tile_manager.tile_to_world(tile_coord)

func world_to_tile_position(world_pos: Vector2) -> Vector2i:
	"""Convert world position to tile coordinate"""
	if not tile_manager:
		push_error("❌ DeploymentZone '%s': Cannot convert coordinates without TileManager!" % id)
		return Vector2i.ZERO
	
	return tile_manager.world_to_tile(world_pos)

func get_tile_size() -> Vector2:
	"""Get tile size from TileManager"""
	if not tile_manager:
		return Vector2(256, 256)  # Fallback to TileManager default
	return tile_manager.get_tile_size()

func _get_tile_rect_local(tile_coord: Vector2i) -> Rect2:
	"""Get tile rectangle in local coordinates"""
	if not tile_manager:
		return Rect2()
	
	var world_pos = tile_manager.tile_to_world(tile_coord)
	var local_pos = to_local(world_pos)
	var tile_size = tile_manager.get_tile_size()
	
	# Adjust for tile center positioning - TileManager returns center, we need top-left
	local_pos.x -= tile_size.x * 0.5
	local_pos.y -= tile_size.y * 0.5
	
	return Rect2(local_pos, tile_size)

func _get_zone_bounds_local() -> Rect2:
	"""Get zone bounding rectangle in local coordinates"""
	if tiles.is_empty() or not tile_manager:
		return Rect2()
	
	var min_coord = tiles[0]
	var max_coord = tiles[0]
	
	for tile in tiles:
		min_coord.x = min(min_coord.x, tile.x)
		min_coord.y = min(min_coord.y, tile.y)
		max_coord.x = max(max_coord.x, tile.x)
		max_coord.y = max(max_coord.y, tile.y)
	
	# Get world positions for bounds
	var world_min = tile_manager.tile_to_world(min_coord)
	var world_max = tile_manager.tile_to_world(max_coord)
	var tile_size = tile_manager.get_tile_size()
	
	# Adjust for tile positioning - TileManager returns centers
	world_min.x -= tile_size.x * 0.5
	world_min.y -= tile_size.y * 0.5
	world_max.x += tile_size.x * 0.5
	world_max.y += tile_size.y * 0.5
	
	# Convert to local coordinates
	var local_min = to_local(world_min)
	var local_max = to_local(world_max)
	var local_size = local_max - local_min
	
	return Rect2(local_min, local_size)

func get_center_tile() -> Vector2i:
	"""Get center tile of the zone"""
	if tiles.is_empty():
		return Vector2i.ZERO
	
	var sum_x = 0
	var sum_y = 0
	for tile in tiles:
		sum_x += tile.x
		sum_y += tile.y
	
	return Vector2i(sum_x / tiles.size(), sum_y / tiles.size())

func get_deployment_tiles() -> Array[Vector2i]:
	"""Get tiles available for deployment"""
	return tiles.duplicate()

# ============================================================================
# UNIT ASSIGNMENT - No TileManager Storage
# ============================================================================
func assign_unit_preview(unit_id: String) -> void:
	"""Assign unit preview (visual only - no data storage in TileManager)"""
	assigned_unit_id = unit_id
	
	if unit_id.is_empty():
		clear_assignment()
		return
	
	# Try to get SpriteFrames for preview
	var sprite_frames: SpriteFrames = null
	if sprite_service and sprite_service.has_method("get_unit_sprite_frames"):
		sprite_frames = sprite_service.get_unit_sprite_frames(unit_id)
	
	if sprite_frames and unit_preview_sprite:
		unit_preview_sprite.sprite_frames = sprite_frames
		
		# Try different idle animation names
		if sprite_frames.has_animation("idle"):
			unit_preview_sprite.play("idle")
		elif sprite_frames.has_animation("idle"):
			unit_preview_sprite.play("idle")
		elif sprite_frames.has_animation("idle"):
			unit_preview_sprite.play("idle")
		else:
			var animations = sprite_frames.get_animation_names()
			if animations.size() > 0:
				unit_preview_sprite.play(animations[0])
		
		unit_preview_sprite.visible = true
		unit_preview_sprite.modulate = Color(1, 1, 1, preview_alpha)
		
		# Position preview at zone center
		var center_tile = get_center_tile()
		var world_pos = tile_to_world_position(center_tile)
		unit_preview_sprite.global_position = world_pos
	else:
		_fallback_to_icon(unit_id)
	
	print("👁️ DeploymentZone '%s': Showing preview for %s" % [id, unit_id])

func _fallback_to_icon(unit_id: String) -> void:
	"""Fallback to static icon"""
	var icon: Texture2D = null
	if sprite_service and sprite_service.has_method("get_unit_icon"):
		icon = sprite_service.get_unit_icon(unit_id)
	
	if icon and unit_preview_sprite:
		unit_preview_sprite.stop()
		unit_preview_sprite.sprite_frames = null
		
		var temp_frames = SpriteFrames.new()
		temp_frames.add_animation("static")
		temp_frames.add_frame("static", icon)
		
		unit_preview_sprite.sprite_frames = temp_frames
		unit_preview_sprite.play("static")
		unit_preview_sprite.visible = true
		unit_preview_sprite.modulate = Color(1, 1, 1, preview_alpha)
		
		# Position at center
		var center_tile = get_center_tile()
		var world_pos = tile_to_world_position(center_tile)
		unit_preview_sprite.global_position = world_pos

func clear_assignment() -> void:
	"""Clear assignment (visual only)"""
	assigned_unit_id = ""
	if unit_preview_sprite:
		unit_preview_sprite.stop()
		unit_preview_sprite.visible = false
		unit_preview_sprite.sprite_frames = null
	
	print("🧹 DeploymentZone '%s': Cleared assignment" % id)

func _create_unit_preview() -> void:
	"""Create unit preview sprite"""
	unit_preview_sprite = AnimatedSprite2D.new()
	unit_preview_sprite.name = "UnitPreview"
	unit_preview_sprite.scale = preview_scale
	unit_preview_sprite.z_index = 2
	unit_preview_sprite.visible = false
	add_child(unit_preview_sprite)

# ============================================================================
# VISUAL DRAWING
# ============================================================================
func _draw() -> void:
	if not show_zone_outline or not is_deployment_active or tiles.is_empty() or not tile_manager:
		return
	
	# Choose colors based on state
	var fill_color = _get_current_fill_color()
	var border_color = _get_current_border_color()
	var tile_border = _get_current_tile_border_color()
	
	# Draw tiles
	for tile_coord in tiles:
		var tile_rect = _get_tile_rect_local(tile_coord)
		
		# Fill tile
		if show_zone_fill:
			draw_rect(tile_rect, fill_color)
		
		# Individual tile borders
		if show_individual_tiles:
			draw_rect(tile_rect, tile_border, false, tile_border_width)
	
	# Draw zone outline
	var zone_bounds = _get_zone_bounds_local()
	if zone_bounds.size != Vector2.ZERO:
		draw_rect(zone_bounds, border_color, false, border_width)

func _get_current_fill_color() -> Color:
	if not is_valid_target:
		return invalid_color
	elif is_highlighted:
		return highlight_color
	elif is_hovered:
		return hover_color
	else:
		return zone_fill_color

func _get_current_border_color() -> Color:
	if not is_valid_target:
		return invalid_color
	elif is_highlighted:
		return highlight_color * Color(1.2, 1.2, 1.2)
	elif is_hovered:
		return hover_color * Color(1.2, 1.2, 1.2)
	else:
		return zone_outline_color

func _get_current_tile_border_color() -> Color:
	if not is_valid_target:
		return invalid_color
	elif is_highlighted:
		return highlight_color * Color(1.1, 1.1, 1.1)
	elif is_hovered:
		return hover_color * Color(1.1, 1.1, 1.1)
	else:
		return tile_border_color

# ============================================================================
# INPUT HANDLING
# ============================================================================
func _on_zone_input(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if not is_deployment_active:
		return
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		zone_clicked.emit(id)

func _on_zone_hover_start() -> void:
	if not is_deployment_active:
		return
	
	is_hovered = true
	queue_redraw()
	zone_hover_started.emit(id)

func _on_zone_hover_end() -> void:
	is_hovered = false
	queue_redraw()
	zone_hover_ended.emit(id)

# ============================================================================
# STATE MANAGEMENT
# ============================================================================
func set_valid_target(valid: bool) -> void:
	is_valid_target = valid
	queue_redraw()

func set_highlighted(highlighted: bool) -> void:
	is_highlighted = highlighted
	queue_redraw()

func has_assignment() -> bool:
	return not assigned_unit_id.is_empty()

func get_assigned_unit() -> String:
	return assigned_unit_id

func activate_for_deployment() -> void:
	is_deployment_active = true
	show_zone_outline = true
	input_pickable = true
	queue_redraw()

func deactivate_deployment() -> void:
	"""Deactivate deployment visuals"""
	is_deployment_active = false
	queue_redraw()

# ============================================================================
# DEPENDENCY INJECTION
# ============================================================================
func set_sprite_service(service: UnitSpriteService) -> void:
	sprite_service = service

func set_event_bus(bus: BattleEventBus) -> void:
	battle_event_bus = bus
	_connect_loading_signals()

# ============================================================================
# LOADING PHASE CLEANUP
# ============================================================================
func _on_loading_started() -> void:
	"""Clean up when loading phase starts"""
	print("🧹 DeploymentZone '%s': Loading started, cleaning up visuals" % id)
	_cleanup_visuals_for_loading()
	
func _on_deployment_completed(assignments: Dictionary) -> void:
	"""Cleanup when deployment completes"""
	print("🧹 DeploymentZone '%s': Deployment completed, cleaning up visuals" % id)
	_cleanup_visuals_for_loading()

func _cleanup_visuals_for_loading() -> void:
	"""Hide deployment UI and prepare for combat"""
	show_zone_outline = false
	deactivate_deployment()
	
	if unit_preview_sprite:
		unit_preview_sprite.visible = false
		unit_preview_sprite.stop()
	
	input_pickable = false
	is_hovered = false
	is_highlighted = false
	
	queue_redraw()
	
	print("✅ DeploymentZone '%s': Visual cleanup complete" % id)

# ============================================================================
# RESET FOR NEW DEPLOYMENT
# ============================================================================
func reset_for_new_deployment() -> void:
	"""Reset zone for new deployment phase"""
	clear_assignment()
	activate_for_deployment()
	set_valid_target(true)
	set_highlighted(false)
	is_hovered = false
	print("🔄 DeploymentZone '%s': Reset for new deployment" % id)

# ============================================================================
# PUBLIC API
# ============================================================================
func get_zone_data() -> Dictionary:
	"""Get zone data for deployment system"""
	return {
		"id": id,
		"tiles": tiles.duplicate(),
		"assigned_unit_id": assigned_unit_id,
		"has_assignment": has_assignment(),
		"is_active": is_deployment_active,
		"center_tile": get_center_tile(),
		"tile_count": tiles.size()
	}

func get_deployment_footprint() -> Array[Vector2i]:
	"""Get tiles that would be occupied if unit is deployed here"""
	# For now, return the zone's tiles
	# Could be enhanced to calculate actual unit footprint within zone
	return get_deployment_tiles()

# ============================================================================
# DEBUG
# ============================================================================
func debug_zone() -> void:
	"""Debug zone information"""
	print("=== DEPLOYMENT ZONE DEBUG ===")
	print("ID: %s" % id)
	print("Tiles: %s (%d total)" % [tiles, tiles.size()])
	print("Assigned unit: %s" % assigned_unit_id)
	print("Active: %s" % is_deployment_active)
	print("TileManager connected: %s" % (tile_manager != null))
	print("Center tile: %s" % get_center_tile())
	
	if tile_manager:
		var center_world = tile_to_world_position(get_center_tile())
		print("Center world position: %s" % center_world)
	
	print("=============================")

func get_debug_info() -> Dictionary:
	"""Get debug information"""
	return {
		"id": id,
		"tile_count": tiles.size(),
		"assigned_unit": assigned_unit_id,
		"is_active": is_deployment_active,
		"tile_manager_connected": tile_manager != null,
		"sprite_service_connected": sprite_service != null,
		"center_tile": get_center_tile(),
		"architecture": "coordinate_reader_only"
	}
