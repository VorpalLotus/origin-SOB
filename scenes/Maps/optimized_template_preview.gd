# Optimized preview system with object pooling
extends Node2D
class_name OptimizedTemplatePreview

@export var preview_outline_width: float = 6.0
@export var preview_outline_color: Color = Color.YELLOW
@export var preview_fill_color: Color = Color(1.0, 1.0, 0.0, 0.15)
@export var invalid_outline_color: Color = Color.RED
@export var invalid_fill_color: Color = Color(1.0, 0.0, 0.0, 0.15)

# Object pooling for performance
var preview_pool: Array[Node2D] = []
var active_previews: Array[Node2D] = []
var max_pool_size: int = 50

func _ready():
	# Pre-allocate preview objects
	_initialize_preview_pool()

func _initialize_preview_pool():
	"""Pre-create preview objects for reuse"""
	for i in range(max_pool_size):
		var preview = _create_pooled_preview()
		preview.visible = false
		add_child(preview)
		preview_pool.append(preview)

func _create_pooled_preview() -> Node2D:
	"""Create a reusable preview object"""
	var container = Node2D.new()
	
	# Create filled background
	var fill_rect = ColorRect.new()
	fill_rect.size = Vector2(256, 256)
	fill_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(fill_rect)
	
	# Create outline
	var outline = Line2D.new()
	outline.width = preview_outline_width
	outline.joint_mode = Line2D.LINE_JOINT_ROUND
	outline.end_cap_mode = Line2D.LINE_CAP_ROUND
	
	# Pre-set rectangle points
	var tile_size = Vector2(256, 256)
	outline.add_point(Vector2(0, 0))
	outline.add_point(Vector2(tile_size.x, 0))
	outline.add_point(Vector2(tile_size.x, tile_size.y))
	outline.add_point(Vector2(0, tile_size.y))
	outline.add_point(Vector2(0, 0))
	
	container.add_child(outline)
	return container

func show_template_preview(affected_tiles: Array, is_valid: bool):
	"""Show preview using pooled objects"""
	clear_preview()
	
	var outline_color = preview_outline_color if is_valid else invalid_outline_color
	var fill_color = preview_fill_color if is_valid else invalid_fill_color
	
	for i in range(min(affected_tiles.size(), preview_pool.size())):
		var tile_coord = affected_tiles[i]
		var preview = preview_pool[i]
		
		# Update position
		var tile_size = Vector2(256, 256)
		var world_pos = Vector2(
			tile_coord.x * tile_size.x,
			tile_coord.y * tile_size.y
		)
		preview.position = world_pos
		
		# Update colors
		var fill_rect = preview.get_child(0) as ColorRect
		var outline = preview.get_child(1) as Line2D
		
		fill_rect.color = fill_color
		outline.default_color = outline_color
		
		# Show and track
		preview.visible = true
		active_previews.append(preview)

func clear_preview():
	"""Hide all active previews"""
	for preview in active_previews:
		preview.visible = false
	active_previews.clear()
