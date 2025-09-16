# grid_toggle.gd
extends Node2D
class_name GridToggle
## Stationary grid overlay that draws over the entire world map
## Press 'G' to toggle. Should be placed in world space, NOT under camera.

@export_group("Grid Settings")
@export var tile_size: int = 256  # Match your deployment zone tile size
@export var grid_color: Color = Color(0.3, 0.3, 0.3, 0.5)  # Semi-transparent gray
@export var line_thickness: float = 1.0

@export_group("Grid Bounds")
@export var grid_width_tiles: int = 50   # How many tiles wide
@export var grid_height_tiles: int = 50  # How many tiles tall
@export var grid_offset: Vector2 = Vector2.ZERO  # World position offset

@export_group("Toggle Settings")
@export var toggle_key: String = "toggle_grid"  # Input map action name
@export var start_visible: bool = false

# Grid visibility state
var is_grid_visible: bool = false

func _ready() -> void:
	# Set initial visibility
	is_grid_visible = start_visible
	
	# Make sure we're in the right layer for drawing
	z_index = -10  # Draw behind most things
	
	# Set up input action if it doesn't exist
	_setup_input_action()
	
	print("🔲 GridToggle ready: %dx%d tiles, size=%d, visible=%s" % [
		grid_width_tiles, grid_height_tiles, tile_size, is_grid_visible
	])

func _setup_input_action() -> void:
	"""Setup the input action for grid toggle"""
	if not InputMap.has_action(toggle_key):
		print("⚠️ Input action '%s' not found. Add it to Input Map or use existing action." % toggle_key)
		print("   Using 'ui_accept' as fallback for testing")

func _unhandled_input(event: InputEvent) -> void:
	var should_toggle := false

	if InputMap.has_action(toggle_key) and event.is_action_pressed(toggle_key):
		should_toggle = true
	elif event is InputEventKey and event.pressed and event.keycode == KEY_G:
		should_toggle = true

	if should_toggle:
		toggle_grid()
		get_viewport().set_input_as_handled()  # stop further propagation


func toggle_grid() -> void:
	"""Toggle grid visibility"""
	is_grid_visible = not is_grid_visible
	queue_redraw()
	print("🔲 Grid visibility: %s" % ("ON" if is_grid_visible else "OFF"))

func set_grid_visible(visible: bool) -> void:
	"""Set grid visibility directly"""
	if is_grid_visible != visible:
		is_grid_visible = visible
		queue_redraw()

func _draw() -> void:
	"""Draw the stationary grid"""
	if not is_grid_visible:
		return
	
	# Calculate grid bounds in world space
	var start_x = grid_offset.x
	var start_y = grid_offset.y
	var end_x = start_x + (grid_width_tiles * tile_size)
	var end_y = start_y + (grid_height_tiles * tile_size)
	
	# Draw vertical lines
	for i in range(grid_width_tiles + 1):
		var x = start_x + (i * tile_size)
		draw_line(
			Vector2(x, start_y),
			Vector2(x, end_y),
			grid_color,
			line_thickness
		)
	
	# Draw horizontal lines
	for i in range(grid_height_tiles + 1):
		var y = start_y + (i * tile_size)
		draw_line(
			Vector2(start_x, y),
			Vector2(end_x, y),
			grid_color,
			line_thickness
		)

# =============================================================================
# UTILITY METHODS
# =============================================================================

func snap_to_grid(world_pos: Vector2) -> Vector2:
	"""Snap a world position to the nearest grid point"""
	var snapped_x = round((world_pos.x - grid_offset.x) / tile_size) * tile_size + grid_offset.x
	var snapped_y = round((world_pos.y - grid_offset.y) / tile_size) * tile_size + grid_offset.y
	return Vector2(snapped_x, snapped_y)

func world_to_grid_coord(world_pos: Vector2) -> Vector2i:
	"""Convert world position to grid coordinates"""
	var grid_x = int((world_pos.x - grid_offset.x) / tile_size)
	var grid_y = int((world_pos.y - grid_offset.y) / tile_size)
	return Vector2i(grid_x, grid_y)

func grid_coord_to_world(grid_coord: Vector2i) -> Vector2:
	"""Convert grid coordinates to world position (center of tile)"""
	var world_x = grid_offset.x + (grid_coord.x * tile_size) + (tile_size * 0.5)
	var world_y = grid_offset.y + (grid_coord.y * tile_size) + (tile_size * 0.5)
	return Vector2(world_x, world_y)

func is_within_grid_bounds(grid_coord: Vector2i) -> bool:
	"""Check if grid coordinate is within bounds"""
	return (grid_coord.x >= 0 and grid_coord.x < grid_width_tiles and
			grid_coord.y >= 0 and grid_coord.y < grid_height_tiles)

func get_grid_bounds() -> Rect2:
	"""Get world-space bounds of the grid"""
	return Rect2(
		grid_offset,
		Vector2(grid_width_tiles * tile_size, grid_height_tiles * tile_size)
	)

# =============================================================================
# DEBUG HELPERS
# =============================================================================

func debug_print_grid_info() -> void:
	"""Print grid configuration info"""
	print("=== GridToggle Debug ===")
	print("  Tile size: %d" % tile_size)
	print("  Grid size: %dx%d tiles" % [grid_width_tiles, grid_height_tiles])
	print("  World size: %dx%d pixels" % [grid_width_tiles * tile_size, grid_height_tiles * tile_size])
	print("  Offset: %s" % grid_offset)
	print("  Visible: %s" % is_grid_visible)
	print("  Bounds: %s" % get_grid_bounds())
	print("======================")

# =============================================================================
# CONFIGURATION WARNINGS
# =============================================================================

func _get_configuration_warnings() -> PackedStringArray:
	"""Provide editor warnings for configuration issues"""
	var warnings: PackedStringArray = []
	
	if tile_size <= 0:
		warnings.append("Tile size must be greater than 0")
	
	if grid_width_tiles <= 0 or grid_height_tiles <= 0:
		warnings.append("Grid dimensions must be greater than 0")
	
	if not InputMap.has_action(toggle_key):
		warnings.append("Input action '%s' not found in Input Map" % toggle_key)
	
	return warnings
