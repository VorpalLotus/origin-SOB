# ============================================================================
# HIGHLIGHT MANAGER - Brightness Modulation System
# ============================================================================
# Uses brightness/dimming effects instead of layered overlays
# More efficient - modulates existing highlights rather than creating new ones
# Updated to be fully compatible with UnifiedMovementSystem expectations

extends Node
class_name HighlightManager

# ============================================================================
# CONFIGURATION
# ============================================================================
@export var tile_size: Vector2 = Vector2(256, 256)
@export var grid_origin: Vector2 = Vector2.ZERO

# Brightness modulation factors
@export var hover_brightness: float = 1.5    # Brighten hover by 50%
@export var preview_brightness: float = 1.4  # Brighten preview by 40%
@export var path_brightness: float = 1.3     # Brighten path by 30%
@export var confirm_brightness: float = 1.6  # Brighten confirmation by 60%
@export var dim_factor: float = 0.7          # Dim non-active tiles by 30%
@export var base_alpha: float = 0.35  # default translucency for base highlights

# ============================================================================
# STATE
# ============================================================================
# Base highlights - these are the persistent tile highlights
var base_highlights: Dictionary = {}  # Vector2i -> Color
var highlight_overlays: Dictionary = {} # Vector2i -> ColorRect
var hover_overlay: ColorRect = null 
# Modulation state - what's currently brightened/dimmed
var hover_tile: Vector2i = Vector2i(-999999, -999999)  # Invalid default
var preview_tiles: Array[Vector2i] = []  # Tiles with preview brightness
var path_tiles: Array[Vector2i] = []  # Tiles with path brightness
var confirm_tiles: Array[Vector2i] = []  # Tiles with confirmation brightness
var dimmed_tiles: Array[Vector2i] = []  # Tiles that are dimmed
var preview_alpha: float = 1.0
var path_alpha: float = 1.0
var hover_alpha: float = 1.0

# ============================================================================
# COLORS
# ============================================================================
@export_group("Base Colors")
@export var movement_color: Color = Color.BLUE
@export var selection_color: Color = Color.YELLOW
@export var target_color: Color = Color.RED
@export var danger_color: Color = Color(1.0, 0.2, 0.2, 0.7)
@export var ability_range_color: Color = Color.GREEN
@export var blocked_color: Color = Color(0.5, 0.5, 0.5, 0.5)
@export var path_color: Color = Color.CYAN
@export var hover_color: Color = Color(0.0, 1.0, 0.0, 0.3)  # Green at 30% opacity
# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	print("HighlightManager: Brightness modulation system ready")

# ============================================================================
# COORDINATE CONVERSION
# ============================================================================
func _tile_to_world(coord: Vector2i) -> Vector2:
	"""Convert tile coordinate to world position (tile center)"""
	var world_x = coord.x * tile_size.x + tile_size.x * 0.5
	var world_y = coord.y * tile_size.y + tile_size.y * 0.5
	return Vector2(world_x, world_y) + grid_origin

# ============================================================================
# BASE HIGHLIGHT API - Persistent highlights
# ============================================================================
func set_base_highlights(coords: Array[Vector2i], color: Color) -> void:
	clear_all_base_highlights()
	for coord in coords:
		var c := Color(color.r, color.g, color.b, color.a if color.a > 0.0 else base_alpha)
		base_highlights[coord] = c
		_create_highlight_overlay(coord, c)
	_refresh_all_modulations()

func add_base_highlights(coords: Array[Vector2i], color: Color) -> void:
	"""Add to existing base highlights without clearing"""
	for coord in coords:
		base_highlights[coord] = color
		_create_highlight_overlay(coord, color)
	
	# Refresh modulations to account for new tiles
	_refresh_all_modulations()

func remove_base_highlights(coords: Array[Vector2i]) -> void:
	"""Remove specific base highlights"""
	for coord in coords:
		if base_highlights.has(coord):
			base_highlights.erase(coord)
			_destroy_highlight_overlay(coord)

func clear_all_base_highlights() -> void:
	"""Clear all base highlights"""
	for coord in base_highlights.keys():
		_destroy_highlight_overlay(coord)
	base_highlights.clear()
	
	# Also clear modulations since there are no base tiles
	_clear_all_modulations()

# ============================================================================
# UNIFIED MOVEMENT SYSTEM COMPATIBILITY
# ============================================================================
# These methods ensure full compatibility with UnifiedMovementSystem

func set_movement_tiles(coords: Array[Vector2i]) -> void:
	"""Set movement highlight tiles - expected by UnifiedMovementSystem"""
	set_base_highlights(coords, movement_color)

func clear_movement_tiles() -> void:
	"""Clear movement highlights - expected by UnifiedMovementSystem"""
	clear_all_base_highlights()

func set_preview_tiles(coords: Array[Vector2i]) -> void:
	"""Set preview brightness on multiple tiles (for footprint previews)"""
	_clear_preview_tiles()
	preview_tiles = coords.duplicate()
	for coord in preview_tiles:
		if base_highlights.has(coord):
			_update_overlay_color(coord, _calculate_final_color(coord))

func clear_preview_tiles() -> void:
	"""Clear all preview brightness"""
	_clear_preview_tiles()

func set_path_tiles(coords: Array[Vector2i]) -> void:
	"""Set path brightness on multiple tiles"""
	# Clear previous path brightness
	_clear_path_brightness()
	
	# Set new path brightness
	path_tiles = coords.duplicate()
	for coord in path_tiles:
		_apply_path_brightness(coord)

func clear_path_tiles() -> void:
	"""Clear all path brightness"""
	_clear_path_brightness()
	path_tiles.clear()

func set_hover_tile(coord: Vector2i) -> void:
	"""Set green hover on any tile (independent of base highlights)"""
	if hover_tile == coord:
		return
	
	# Clear previous hover overlay
	_clear_hover_overlay()
	
	# Create new green hover overlay
	hover_tile = coord
	_create_hover_overlay(coord)

func clear_hover_tile() -> void:
	"""Clear green hover overlay"""
	_clear_hover_overlay()
	hover_tile = Vector2i(-999999, -999999)

func _create_hover_overlay(coord: Vector2i) -> void:
	"""Create independent green hover overlay"""
	hover_overlay = ColorRect.new()
	hover_overlay.color = hover_color
	hover_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_overlay.size = tile_size
	
	var world_pos = _tile_to_world(coord)
	hover_overlay.position = world_pos - (tile_size * 0.5)
	hover_overlay.name = "green_hover"
	
	add_child(hover_overlay)

func _clear_hover_overlay() -> void:
	"""Remove green hover overlay"""
	if hover_overlay and is_instance_valid(hover_overlay):
		hover_overlay.queue_free()
		hover_overlay = null
func set_preview_with_opacity(coords: Array[Vector2i], opacity: float, kind: String) -> void:
	"""Set preview with opacity - expected by UnifiedMovementSystem"""
	opacity = clamp(opacity, 0.0, 1.0)
	match kind.to_lower():
		"path":
			path_alpha = opacity
			set_path_tiles(coords)              # populates path_tiles (and recolors)
		"destination", "preview":
			preview_alpha = opacity
			set_preview_tiles(coords)           # populates preview_tiles (and recolors)
		"hover":
			hover_alpha = opacity
			if coords.size() > 0:
				# For hover, we expect a single tile
				set_hover_tile(coords[0])
			else:
				# Clear hover if no tiles provided
				clear_hover_tile()
		_:
			preview_alpha = opacity
			set_preview_tiles(coords)

# ============================================================================
# BRIGHTNESS MODULATION API
# ============================================================================
func set_confirm_tiles(coords: Array[Vector2i]) -> void:
	"""Set confirmation brightness on multiple tiles"""
	_clear_confirm_tiles()
	confirm_tiles = coords.duplicate()
	for coord in confirm_tiles:
		if base_highlights.has(coord):
			_update_overlay_color(coord, _calculate_final_color(coord))

func clear_confirm_tiles() -> void:
	"""Clear all confirmation brightness"""
	_clear_confirm_tiles()

func set_dimmed_tiles(coords: Array[Vector2i]) -> void:
	"""Dim specific tiles (useful for showing non-optimal moves)"""
	# Clear previous dimming
	_clear_dimming()
	
	# Apply new dimming
	dimmed_tiles = coords.duplicate()
	for coord in dimmed_tiles:
		_apply_dimming(coord)

func clear_dimmed_tiles() -> void:
	"""Clear all dimming effects"""
	_clear_dimming()
	dimmed_tiles.clear()

# ============================================================================
# BRIGHTNESS APPLICATION - Internal methods
# ============================================================================
func _apply_hover_brightness(coord: Vector2i) -> void:
	"""Apply hover brightness to tile"""
	if not base_highlights.has(coord):
		return  # Can't brighten what doesn't exist
	
	var base_color = base_highlights[coord]
	var brightened_color = _brighten_color(base_color, hover_brightness)
	_update_overlay_color(coord, brightened_color)

func _clear_hover_brightness() -> void:
	"""Remove hover brightness from current hover tile"""
	if _has_valid_hover() and base_highlights.has(hover_tile):
		# Check if tile has other modulations
		var final_color = _calculate_final_color(hover_tile)
		_update_overlay_color(hover_tile, final_color)

func _clear_preview_tiles() -> void:
	for coord in preview_tiles:
		if base_highlights.has(coord):
			_update_overlay_color(coord, _calculate_final_color(coord))
	preview_tiles.clear()
	preview_alpha = 1.0

func _clear_confirm_tiles() -> void:
	"""Remove confirmation brightness from all confirmation tiles"""
	for coord in confirm_tiles:
		if base_highlights.has(coord):
			var final_color = _calculate_final_color(coord)
			_update_overlay_color(coord, final_color)
	confirm_tiles.clear()

func _apply_path_brightness(coord: Vector2i) -> void:
	"""Apply path brightness to tile"""
	if not base_highlights.has(coord):
		return
	
	var final_color = _calculate_final_color(coord)
	_update_overlay_color(coord, final_color)

func _clear_path_brightness() -> void:
	"""Remove path brightness from all path tiles"""
	for coord in path_tiles:
		if base_highlights.has(coord):
			var final_color = _calculate_final_color(coord)
			_update_overlay_color(coord, final_color)

func _apply_dimming(coord: Vector2i) -> void:
	"""Apply dimming to tile"""
	if not base_highlights.has(coord):
		return
	
	var final_color = _calculate_final_color(coord)
	_update_overlay_color(coord, final_color)

func _clear_dimming() -> void:
	"""Remove dimming from all dimmed tiles"""
	for coord in dimmed_tiles:
		if base_highlights.has(coord):
			var final_color = _calculate_final_color(coord)
			_update_overlay_color(coord, final_color)

# ============================================================================
# COLOR CALCULATION - The core brightness logic
# ============================================================================
func _calculate_final_color(coord: Vector2i) -> Color:
	if not base_highlights.has(coord):
		return Color.TRANSPARENT

	var base_color: Color = base_highlights[coord]
	var rgb := base_color
	var a := base_color.a

	# Priority order (same as before)
	if coord in confirm_tiles:
		rgb = _brighten_color(base_color, confirm_brightness)
		# keep a as-is (confirmation usually wants strong visibility)
	elif coord == hover_tile:
		rgb = _brighten_color(base_color, hover_brightness)
		a *= hover_alpha
	elif coord in preview_tiles:
		rgb = _brighten_color(base_color, preview_brightness)
		a *= preview_alpha
	elif coord in path_tiles:
		rgb = _brighten_color(base_color, path_brightness)
		a *= path_alpha
	elif coord in dimmed_tiles:
		rgb = _dim_color(base_color, dim_factor)
		# keep a as-is (dimming is a color dim, not alpha dim)

	return Color(rgb.r, rgb.g, rgb.b, clamp(a, 0.0, 1.0))

func _brighten_color(color: Color, factor: float) -> Color:
	"""Brighten color by factor (1.0 = no change, >1.0 = brighter)"""
	return Color(
		min(color.r * factor, 1.0),
		min(color.g * factor, 1.0),
		min(color.b * factor, 1.0),
		color.a  # Keep alpha unchanged
	)

func _dim_color(color: Color, factor: float) -> Color:
	"""Dim color by factor (1.0 = no change, <1.0 = dimmer)"""
	return Color(
		color.r * factor,
		color.g * factor,
		color.b * factor,
		color.a  # Keep alpha unchanged
	)

# ============================================================================
# OVERLAY MANAGEMENT - Physical ColorRect management
# ============================================================================
func _create_highlight_overlay(coord: Vector2i, color: Color) -> void:
	"""Create visual overlay for tile"""
	# Remove existing if any
	_destroy_highlight_overlay(coord)
	
	# Create new overlay
	var overlay = ColorRect.new()
	overlay.color = color
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.size = tile_size
	
	# Position at tile center
	var world_pos = _tile_to_world(coord)
	overlay.position = world_pos - (tile_size * 0.5)
	overlay.name = "highlight_%d_%d" % [coord.x, coord.y]
	
	add_child(overlay)
	highlight_overlays[coord] = overlay
	print("Creating highlight for tile:", coord)

func _update_overlay_color(coord: Vector2i, color: Color) -> void:
	if highlight_overlays.has(coord):
		var overlay = highlight_overlays[coord]
		if overlay and is_instance_valid(overlay):
			overlay.color = color

func _destroy_highlight_overlay(coord: Vector2i) -> void:
	"""Remove visual overlay"""
	if highlight_overlays.has(coord):
		var overlay = highlight_overlays[coord]
		if overlay and is_instance_valid(overlay):
			overlay.queue_free()
		highlight_overlays.erase(coord)

func _refresh_all_modulations() -> void:
	"""Refresh all modulation effects after base highlights change"""
	# Reapply all modulations to ensure correct colors
	for coord in base_highlights.keys():
		var final_color = _calculate_final_color(coord)
		_update_overlay_color(coord, final_color)

func set_movement_tiles_with_opacity(tiles_with_opacity: Array) -> void:
	# tiles_with_opacity: Array of { "tile": Vector2i, "opacity": float }
	clear_all_base_highlights()
	for item in tiles_with_opacity:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var t: Vector2i = item.get("tile", Vector2i(-999999, -999999))
		var op: float = clamp(float(item.get("opacity", 1.0)), 0.0, 1.0)
		if t.x == -999999:
			continue
		var c := Color(movement_color.r, movement_color.g, movement_color.b, op)
		base_highlights[t] = c
		_create_highlight_overlay(t, c)
	_refresh_all_modulations()

func _clear_all_modulations() -> void:
	"""Clear all modulation state"""
	hover_tile = Vector2i(-999999, -999999)
	preview_tiles.clear()
	path_tiles.clear()
	confirm_tiles.clear()
	dimmed_tiles.clear()

# ============================================================================
# CONVENIENCE METHODS - For common use cases
# ============================================================================
func show_movement_range(tiles: Array[Vector2i]) -> void:
	"""Show movement range as base highlights"""
	set_base_highlights(tiles, movement_color)

func show_selection(tiles: Array[Vector2i]) -> void:
	"""Show selection as base highlights"""
	set_base_highlights(tiles, selection_color)

func show_targeting(tiles: Array[Vector2i]) -> void:
	"""Show targeting as base highlights"""
	set_base_highlights(tiles, target_color)

func preview_path(tiles: Array[Vector2i]) -> void:
	"""Preview path by brightening tiles"""
	set_path_tiles(tiles)

func preview_hover(tile: Vector2i) -> void:
	"""Preview hover by brightening tile"""
	set_hover_tile(tile)

func dim_non_optimal_moves(tiles: Array[Vector2i]) -> void:
	"""Dim tiles that are valid but not optimal"""
	set_dimmed_tiles(tiles)

# ============================================================================
# LAYER COMPATIBILITY API - For existing code that uses layer names
# ============================================================================
func set_layer(layer_name: String, coords: Array[Vector2i], color: Color) -> void:
	"""Compatibility method - maps layer names to appropriate modulation types"""
	match layer_name.to_lower():
		"movement":
			set_base_highlights(coords, movement_color)
		"selection", "preview":
			set_preview_tiles(coords)
		"path":
			set_path_tiles(coords)
		"targeting", "target":
			set_base_highlights(coords, target_color)
		"confirm", "confirmation":
			set_confirm_tiles(coords)
		_:
			set_base_highlights(coords, color)

func clear_layer(layer_name: String) -> void:
	"""Compatibility method"""
	match layer_name.to_lower():
		"path":
			clear_path_tiles()
		"hover":
			clear_hover_tile()
		"selection", "preview":
			clear_preview_tiles()
		"confirm", "confirmation":
			clear_confirm_tiles()
		"movement":
			clear_all_base_highlights()
		_:
			clear_all_base_highlights()

# ============================================================================
# QUERIES
# ============================================================================
func has_base_highlight(coord: Vector2i) -> bool:
	"""Check if tile has base highlight"""
	return base_highlights.has(coord)

func get_base_color(coord: Vector2i) -> Color:
	"""Get base color of tile"""
	return base_highlights.get(coord, Color.TRANSPARENT)

func get_current_color(coord: Vector2i) -> Color:
	"""Get current visual color (including modulations)"""
	return _calculate_final_color(coord)

func is_hovering(coord: Vector2i) -> bool:
	"""Check if tile is currently hovered"""
	return hover_tile == coord and _has_valid_hover()

func is_in_path(coord: Vector2i) -> bool:
	"""Check if tile is in current path"""
	return coord in path_tiles

func is_dimmed(coord: Vector2i) -> bool:
	"""Check if tile is currently dimmed"""
	return coord in dimmed_tiles

func get_hover_tile() -> Vector2i:
	"""Get currently hovered tile"""
	return hover_tile if _has_valid_hover() else Vector2i(-999999, -999999)

func has_hover() -> bool:
	"""Check if any tile is hovered"""
	return _has_valid_hover()

func get_base_highlight_count() -> int:
	"""Get number of base highlighted tiles"""
	return base_highlights.size()

func is_in_preview(coord: Vector2i) -> bool:
	"""Check if tile is in current preview"""
	return coord in preview_tiles

func is_confirmed(coord: Vector2i) -> bool:
	"""Check if tile is in current confirmation"""
	return coord in confirm_tiles

func get_preview_count() -> int:
	"""Get number of preview-brightened tiles"""
	return preview_tiles.size()

func get_confirm_count() -> int:
	"""Get number of confirmation-brightened tiles"""
	return confirm_tiles.size()

func get_path_count() -> int:
	"""Get number of path-brightened tiles"""
	return path_tiles.size()

# ============================================================================
# HELPER METHODS
# ============================================================================
func _has_valid_hover() -> bool:
	"""Check if hover state is valid"""
	return hover_tile != Vector2i(-999999, -999999)

# ============================================================================
# CONFIGURATION
# ============================================================================
func set_tile_size(new_size: Vector2) -> void:
	"""Set tile size"""
	tile_size = new_size

func set_brightness_factors(hover: float, preview: float, path: float, confirm: float, dim: float) -> void:
	"""Configure brightness modulation factors"""
	hover_brightness = hover
	preview_brightness = preview
	path_brightness = path
	confirm_brightness = confirm
	dim_factor = dim
	
	# Refresh all modulations with new factors
	_refresh_all_modulations()
func clear_all_targeting():
	clear_all_base_highlights()
	clear_preview_tiles()
	clear_path_tiles()  # if used
	clear_hover_tile()  # if used

# ============================================================================
# DEBUG
# ============================================================================
func debug_state() -> void:
	"""Debug current state"""
	print("=== HIGHLIGHT MANAGER DEBUG (Brightness System) ===")
	print("Base highlights: %d" % base_highlights.size())
	print("Visual overlays: %d" % highlight_overlays.size())
	print("Hover tile: %s (valid: %s)" % [hover_tile, _has_valid_hover()])
	print("Preview tiles: %d" % preview_tiles.size())
	print("Path tiles: %d" % path_tiles.size())
	print("Confirm tiles: %d" % confirm_tiles.size())
	print("Dimmed tiles: %d" % dimmed_tiles.size())
	print("Brightness factors: hover=%.2f, preview=%.2f, path=%.2f, confirm=%.2f, dim=%.2f" % [hover_brightness, preview_brightness, path_brightness, confirm_brightness, dim_factor])
	
	var color_counts = {}
	for coord in base_highlights:
		var color_str = str(base_highlights[coord])
		color_counts[color_str] = color_counts.get(color_str, 0) + 1
	
	print("Base colors in use:")
	for color_str in color_counts:
		print("  %s: %d tiles" % [color_str, color_counts[color_str]])
	
	print("====================================================")

func debug_tile(coord: Vector2i) -> void:
	"""Debug specific tile"""
	print("=== TILE DEBUG: %s ===" % coord)
	print("Has base highlight: %s" % has_base_highlight(coord))
	if has_base_highlight(coord):
		print("Base color: %s" % get_base_color(coord))
		print("Current color: %s" % get_current_color(coord))
	print("Is hovering: %s" % is_hovering(coord))
	print("Is in preview: %s" % is_in_preview(coord))
	print("Is in path: %s" % is_in_path(coord))
	print("Is confirmed: %s" % is_confirmed(coord))
	print("Is dimmed: %s" % is_dimmed(coord))
	print("World position: %s" % _tile_to_world(coord))
	print("========================")
