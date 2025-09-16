# Modified TemplateTargetHandler with dynamic area preview and object pooling
extends TargetingHandler
class_name TemplateTargetHandler

var current_template: TargetingTemplate
var caster_position: Vector2i
var last_preview_tile: Vector2i = Vector2i(-999999, -999999)

# Dynamic preview system
var template_preview_container: Node2D = null
var current_preview_nodes: Array[Node2D] = []

# Object pooling for performance optimization
var preview_pool: Array[Node2D] = []
var pool_index: int = 0
var max_pool_size: int = 30  # Reasonable size for most templates

# Preview styling
@export var preview_outline_width: float = 6.0
@export var preview_outline_color: Color = Color.YELLOW
@export var preview_fill_color: Color = Color(1.0, 1.0, 0.0, 0.15)
@export var invalid_outline_color: Color = Color.RED
@export var invalid_fill_color: Color = Color(1.0, 0.0, 0.0, 0.15)

func start_targeting(unit_id: String, ability_id: String, ability: ActiveAbility) -> bool:
	"""Start template targeting mode"""
	# Call parent first (this now handles range highlighting)
	if not super.start_targeting(unit_id, ability_id, ability):
		return false
	
	# Verify this is a template ability
	if not current_ability.uses_template_targeting():
		print("TemplateTargetHandler: Ability %s is not a template ability" % _get_ability_name())
		return false
	
	# Get the template
	current_template = current_ability.get_targeting_template()
	if not current_template:
		print("TemplateTargetHandler: No template found for ability %s" % _get_ability_name())
		return false
	
	# Get caster position
	caster_position = _get_unit_center_tile(unit_id)
	if caster_position == Vector2i.ZERO:
		print("TemplateTargetHandler: Could not find caster position for %s" % unit_id)
		return false
	
	# Create preview container
	_setup_preview_container()
	
	# NOTE: Base class already built valid_tiles and showed range preview
	if valid_tiles.is_empty():
		print("TemplateTargetHandler: No valid tiles for template ability %s" % _get_ability_name())
		return false
	
	return true

func _setup_preview_container():
	"""Create container for dynamic template previews with object pooling"""
	if template_preview_container:
		template_preview_container.queue_free()
	
	template_preview_container = Node2D.new()
	template_preview_container.name = "TemplatePreview"
	
	# Add to scene tree - find appropriate parent
	var scene_root = get_tree().current_scene
	if scene_root:
		scene_root.add_child(template_preview_container)
	else:
		add_child(template_preview_container)
	
	# Initialize object pool
	_initialize_preview_pool()

func _initialize_preview_pool():
	"""Pre-create preview objects for reuse"""
	preview_pool.clear()
	pool_index = 0
	
	for i in range(max_pool_size):
		var preview = _create_pooled_preview_object()
		preview.visible = false
		template_preview_container.add_child(preview)
		preview_pool.append(preview)

func _create_pooled_preview_object() -> Node2D:
	"""Create a reusable preview object - optimized structure"""
	var container = Node2D.new()
	container.name = "PooledPreview"
	
	var tile_size = Vector2(256, 256)  # Match your coordinate system
	
	# Create filled background
	var fill_rect = ColorRect.new()
	fill_rect.size = tile_size
	fill_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(fill_rect)
	
	# Create outline
	var outline = Line2D.new()
	outline.width = preview_outline_width
	outline.joint_mode = Line2D.LINE_JOINT_ROUND
	outline.end_cap_mode = Line2D.LINE_CAP_ROUND
	
	# Pre-set rectangle points
	outline.add_point(Vector2(0, 0))
	outline.add_point(Vector2(tile_size.x, 0))
	outline.add_point(Vector2(tile_size.x, tile_size.y))
	outline.add_point(Vector2(0, tile_size.y))
	outline.add_point(Vector2(0, 0))
	
	container.add_child(outline)
	return container

func cleanup():
	"""Clean up when targeting ends"""
	_clear_all_damage_previews()  # ADD THIS LINE
	_cleanup_template_preview()
	super.cleanup()

func _cleanup_template_preview():
	"""Remove all template preview elements"""
	_clear_current_preview()
	
	# Clear pool references
	preview_pool.clear()
	pool_index = 0
	
	if template_preview_container and is_instance_valid(template_preview_container):
		template_preview_container.queue_free()
		template_preview_container = null

func handle_tile_hover(tile_pos: Vector2i) -> void:
	if tile_pos == last_preview_tile:
		return
	
	if last_preview_tile != Vector2i(-999999, -999999):
		_clear_current_preview()
	
	last_preview_tile = tile_pos
	
	if not current_template:
		return
	
	var in_range = _is_tile_in_range(tile_pos)
	
	# Show template area preview for both valid and invalid tiles
	_show_dynamic_template_preview(tile_pos, in_range)
	
	# ADD THIS: Show damage previews on all units in template area
	_show_template_area_damage_previews(tile_pos, in_range)

func _show_template_area_damage_previews(tile_pos: Vector2i, in_range: bool) -> void:
	"""Show damage previews on ALL units in template area"""
	if not in_range:
		_clear_all_damage_previews()
		return
	
	# Get all units that would be affected by the template
	var affected_units = _get_units_in_template_area(tile_pos)
	
	# Show damage preview for all affected units simultaneously
	_show_damage_previews_for_units(affected_units)
	
func _show_dynamic_template_preview(target_tile: Vector2i, is_valid: bool):
	"""Create dynamic area preview for template at target position - OPTIMIZED"""
	if not current_template or not template_preview_container:
		return
	
	var affected_tiles = current_template.get_affected_tiles(caster_position, target_tile)
	if affected_tiles.is_empty():
		return
	
	# Choose colors based on validity
	var outline_color = preview_outline_color if is_valid else invalid_outline_color
	var fill_color = preview_fill_color if is_valid else invalid_fill_color
	
	# Use pooled objects instead of creating new ones
	var tiles_to_show = min(affected_tiles.size(), preview_pool.size())
	
	for i in range(tiles_to_show):
		var tile_coord = affected_tiles[i]
		var preview_node = preview_pool[i]
		
		# Update position
		_update_preview_node_position(preview_node, tile_coord)
		
		# Update colors
		_update_preview_node_colors(preview_node, outline_color, fill_color)
		
		# Show and track
		preview_node.visible = true
		current_preview_nodes.append(preview_node)

func _update_preview_node_position(preview_node: Node2D, tile_coord: Vector2i):
	"""Update preview node position for tile coordinate"""
	var tile_size = Vector2(256, 256)
	var world_pos = Vector2(
		tile_coord.x * tile_size.x + tile_size.x * 0.5,
		tile_coord.y * tile_size.y + tile_size.y * 0.5
	)
	preview_node.position = world_pos - (tile_size * 0.5)

func _update_preview_node_colors(preview_node: Node2D, outline_color: Color, fill_color: Color):
	"""Update preview node colors"""
	var fill_rect = preview_node.get_child(0) as ColorRect
	var outline = preview_node.get_child(1) as Line2D
	
	if fill_rect:
		fill_rect.color = fill_color
	if outline:
		outline.default_color = outline_color

func _create_tile_area_preview(tile_coord: Vector2i, outline_color: Color, fill_color: Color) -> Node2D:
	"""Create outlined area preview for a single tile - LEGACY FALLBACK"""
	# This method is kept for compatibility but shouldn't be called in optimized version
	var container = Node2D.new()
	
	# Calculate world position - match your coordinate system
	var tile_size = Vector2(256, 256)  # Should match your actual tile size
	var world_pos = Vector2(
		tile_coord.x * tile_size.x + tile_size.x * 0.5,
		tile_coord.y * tile_size.y + tile_size.y * 0.5
	)
	
	container.position = world_pos - (tile_size * 0.5)
	
	# Create filled background
	var fill_rect = ColorRect.new()
	fill_rect.size = tile_size
	fill_rect.color = fill_color
	fill_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(fill_rect)
	
	# Create outline
	var outline = Line2D.new()
	outline.width = preview_outline_width
	outline.default_color = outline_color
	outline.joint_mode = Line2D.LINE_JOINT_ROUND
	outline.end_cap_mode = Line2D.LINE_CAP_ROUND
	
	# Create rectangle outline
	outline.add_point(Vector2(0, 0))
	outline.add_point(Vector2(tile_size.x, 0))
	outline.add_point(Vector2(tile_size.x, tile_size.y))
	outline.add_point(Vector2(0, tile_size.y))
	outline.add_point(Vector2(0, 0))  # Close the rectangle
	
	container.add_child(outline)
	
	return container

func _clear_current_preview():
	"""Clear current template preview nodes - OPTIMIZED"""
	# Instead of queue_free, just hide the pooled nodes
	for node in current_preview_nodes:
		if is_instance_valid(node):
			node.visible = false
	current_preview_nodes.clear()

func clear_hover() -> void:
	"""Clear hover effects"""
	_clear_current_preview()
	last_preview_tile = Vector2i(-999999, -999999)

func _show_template_preview(target_tile: Vector2i):
	"""Legacy method - now redirects to dynamic preview"""
	_show_dynamic_template_preview(target_tile, true)

func _clear_template_preview():
	"""Legacy method - now redirects to current preview clear"""
	_clear_current_preview()

func handle_tile_clicked(tile_pos: Vector2i) -> void:
	"""Handle tile click - execute template ability at position (even if no units)"""
	if not _is_tile_in_range(tile_pos):
		_show_invalid_tile_feedback(tile_pos)
		return
	
	# Get affected units for executor (may be empty)
	var affected_units = _get_units_in_template_area(tile_pos)
	
	# Execute template ability regardless of whether units are found
	_execute_template_at_position(tile_pos, affected_units)

func _execute_template_at_position(target_tile_pos: Vector2i, affected_units: Array[String]):
	"""Execute template ability at position - works with or without units"""
	if not current_template or not coordinator:
		return
	
	# Create execution data for coordinator
	var template_execution_data = {
		"type": "template",
		"target_tile": target_tile_pos,
		"affected_tiles": current_template.get_affected_tiles(caster_position, target_tile_pos),
		"affected_units": affected_units,  # Can be empty array
		"template": current_template,
		"caster_position": caster_position
	}
	
	# Execute through coordinator - this should handle empty unit arrays
	coordinator.execute_template_ability(template_execution_data)

func _get_ability_name() -> String:
	"""Get ability name/ID for logging"""
	if not current_ability:
		return "UNKNOWN_ABILITY"
	
	if current_ability.has_method("get_id"):
		return current_ability.get_id()
	elif "ability_id" in current_ability:
		return current_ability.ability_id
	elif "id" in current_ability:
		return current_ability.id
	elif "name" in current_ability:
		return current_ability.name
	else:
		return current_ability.get_class()

func _build_valid_tiles_list():
	"""Build list of valid tiles using self-validation"""
	valid_tiles.clear()
	
	var caster_footprint = tile_manager.get_unit_footprint(current_unit_id)
	if caster_footprint.is_empty():
		return
	
	var min_range = _get_ability_min_range()
	var max_range = _get_ability_max_range()
	
	valid_tiles = _get_tiles_in_range(caster_footprint, min_range, max_range)

func _show_range_preview():
	"""Show valid range for template targeting using highlight manager"""
	if valid_tiles.is_empty() or not coordinator:
		return
	
	if highlight_manager:
		# Use bright green for range with high visibility
		var range_color = Color.GREEN
		range_color.a = 0.4
		highlight_manager.set_base_highlights(valid_tiles, range_color)
	else:
		print("TemplateTargetHandler: No highlight manager available for range preview")

func _is_tile_in_range(tile_pos: Vector2i) -> bool:
	"""Check if tile is within range for template ability"""
	# First check cached valid tiles (most efficient)
	if tile_pos in valid_tiles:
		return true
	
	# Fallback: calculate distance directly
	var caster_footprint = tile_manager.get_unit_footprint(current_unit_id)
	if caster_footprint.is_empty():
		return false
	
	var distance = _calculate_footprint_distance(caster_footprint, [tile_pos])
	
	# Use ability's range checking
	if current_ability.has_method("can_target_at_distance"):
		return current_ability.can_target_at_distance(distance)
	
	# Manual fallback
	var min_range = _get_ability_min_range()
	var max_range = _get_ability_max_range()
	return distance >= min_range and distance <= max_range

func _get_units_in_template_area(target_tile: Vector2i) -> Array[String]:
	"""Get all units affected by template at target position - FACTION AGNOSTIC"""
	if not current_template or not tile_manager:
		return []
	
	# Calculate affected tiles
	var affected_tiles = current_template.get_affected_tiles(caster_position, target_tile)
	
	# Collect all units on affected tiles (regardless of faction)
	var affected_units: Array[String] = []
	
	for tile_pos in affected_tiles:
		var unit_at_tile = tile_manager.get_unit_at_tile(tile_pos)
		if not unit_at_tile.is_empty() and unit_at_tile not in affected_units:
			# Only add unit if it's not the caster OR if the ability affects the caster
			if unit_at_tile != current_unit_id or current_ability.affects_caster:
				affected_units.append(unit_at_tile)
	
	return affected_units

func _execute_with_units(target_tile_pos: Vector2i, affected_units: Array[String]):
	"""Legacy method - now redirects to new method"""
	_execute_template_at_position(target_tile_pos, affected_units)

func handle_unit_clicked(unit_id: String) -> void:
	"""Handle unit click - use unit center to avoid multi-tile issues"""
	if not tile_manager:
		return
	
	var unit_center = _get_unit_center_tile(unit_id)
	if unit_center == Vector2i.ZERO:
		print("TemplateTargetHandler: Could not find center position for unit %s" % unit_id)
		return
	
	handle_tile_clicked(unit_center)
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
