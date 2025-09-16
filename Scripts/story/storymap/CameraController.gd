extends Camera2D
class_name CameraController2D
# CameraController2D - All-in-one camera with bounds detection

# === ZOOM SETTINGS ===
@export var zoom_min: float = 0.2
@export var zoom_max: float = 2.5
@export var zoom_step: float = 0.1
@export var default_zoom: float = 0.8

# === EDGE SCROLL SETTINGS ===
@export var edge_scroll_enabled: bool = true
@export var edge_scroll_margin: int = 32
@export var edge_scroll_speed: float = 600.0

# === SMOOTH MOVEMENT ===
@export var camera_follow_speed: float = 6.0
@export var snap_threshold: float = 128.0

# === BOUNDS SETTINGS ===
@export var bounds_node: Node  # Drag your bounds node here!
@export var enable_bounds: bool = true
@export var bounds_margin: float = 400.0

# === AUTO-FIND SETTINGS ===
@export var auto_find_bounds: bool = true
@export var bounds_node_name: String = "CameraBounds"

# === FALLBACK SETTINGS ===
@export var default_world_size: Vector2 = Vector2(4096, 4096)

# === STATE ===
var is_locked: bool = false
var locked_unit: Node = null
var current_bounds: Rect2 = Rect2()

# ============================================================================
# INITIALIZATION
# ============================================================================

func _ready():
	"""Initialize camera controller"""
	print("📹 CameraController2D starting up...")
	
	# Set up this camera
	zoom = Vector2(default_zoom, default_zoom)
	enabled = true
	make_current()
	
	# Set up bounds
	_setup_bounds()
	
	print("📹 CameraController2D ready!")
	print("📹 Bounds: %s" % current_bounds)

func _setup_bounds():
	"""Set up camera bounds"""
	if bounds_node:
		print("🎯 Using assigned bounds node: %s" % bounds_node.name)
		_update_bounds_from_node(bounds_node)
	elif auto_find_bounds:
		_auto_find_bounds()
	else:
		_set_default_bounds()

func _auto_find_bounds():
	"""Try to automatically find bounds node"""
	print("🔍 Auto-searching for bounds...")
	
	# Method 1: Search by name
	if bounds_node_name != "":
		var found_node = _find_node_by_name(get_tree().current_scene, bounds_node_name)
		if found_node:
			bounds_node = found_node
			print("✅ Found bounds by name: %s" % found_node.name)
			_update_bounds_from_node(found_node)
			return
	
	# Method 2: Search for CollisionShape2D nodes
	var collision_nodes = _find_all_collision_shapes()
	for node in collision_nodes:
		if node.name.to_lower().contains("bound") or node.name.to_lower().contains("camera"):
			bounds_node = node
			print("✅ Found bounds CollisionShape2D: %s" % node.name)
			_update_bounds_from_node(node)
			return
	
	# Method 3: Use first CollisionShape2D found
	if not collision_nodes.is_empty():
		bounds_node = collision_nodes[0]
		print("✅ Using first CollisionShape2D as bounds: %s" % bounds_node.name)
		_update_bounds_from_node(bounds_node)
		return
	
	# Method 4: Look for groups
	var group_names = ["bounds", "camera_bounds", "world_bounds"]
	for group_name in group_names:
		var nodes = get_tree().get_nodes_in_group(group_name)
		if not nodes.is_empty():
			bounds_node = nodes[0]
			print("✅ Found bounds in group '%s': %s" % [group_name, bounds_node.name])
			_update_bounds_from_node(bounds_node)
			return
	
	# No bounds found
	print("⚠️ No bounds found, using default")
	_set_default_bounds()

func _find_node_by_name(root: Node, target_name: String) -> Node:
	"""Recursively find node by name"""
	if root.name == target_name:
		return root
	
	for child in root.get_children():
		var result = _find_node_by_name(child, target_name)
		if result:
			return result
	
	return null

func _find_all_collision_shapes() -> Array[CollisionShape2D]:
	"""Find all CollisionShape2D nodes in scene"""
	var collision_shapes: Array[CollisionShape2D] = []
	_collect_collision_shapes(get_tree().current_scene, collision_shapes)
	return collision_shapes

func _collect_collision_shapes(node: Node, collection: Array[CollisionShape2D]):
	"""Recursively collect CollisionShape2D nodes"""
	if node is CollisionShape2D:
		collection.append(node)
	
	for child in node.get_children():
		_collect_collision_shapes(child, collection)

func _set_default_bounds():
	"""Set default world bounds centered on camera position"""
	current_bounds = Rect2(
		global_position - default_world_size / 2,
		default_world_size
	)
	print("📐 Default bounds set: %s" % current_bounds)

# ============================================================================
# BOUNDS DETECTION
# ============================================================================

func _update_bounds_from_node(node: Node):
	"""Update bounds from the specified node"""
	print("🔍 Getting bounds from: %s (%s)" % [node.name, node.get_class()])
	
	current_bounds = _extract_bounds_from_node(node)
	
	# Validate bounds
	if current_bounds.size.x <= 0 or current_bounds.size.y <= 0:
		print("⚠️ Invalid bounds detected, using default")
		_set_default_bounds()
	else:
		print("✅ Valid bounds set: %s" % current_bounds)

func _extract_bounds_from_node(node: Node) -> Rect2:
	"""Extract bounds from any node type"""
	
	# Custom bounds
	if node.has_method("get_bounds"):
		var bounds = node.get_bounds()
		if bounds is Rect2:
			print("✅ Using custom get_bounds() method")
			return bounds
	
	if node.get("bounds") != null:
		var bounds = node.get("bounds")
		if bounds is Rect2:
			print("✅ Using bounds property")
			return bounds
	
	# CollisionShape2D
	if node is CollisionShape2D:
		print("✅ Processing CollisionShape2D")
		return _get_collision_bounds(node)
	
	# Area2D
	if node is Area2D:
		print("✅ Processing Area2D")
		return _get_area2d_bounds(node)
	
	# Physics bodies
	if node is StaticBody2D or node is RigidBody2D:
		print("✅ Processing physics body")
		return _get_physics_body_bounds(node)
	
	# Node with collision children
	for child in node.get_children():
		if child is CollisionShape2D:
			print("✅ Found CollisionShape2D child")
			return _get_collision_bounds(child)
	
	# Control node
	if node.has_method("get_rect"):
		var rect = node.get_rect()
		var bounds = Rect2(node.global_position + rect.position, rect.size)
		print("✅ Using Control rect")
		return bounds
	
	# Fallback
	print("⚠️ Using fallback bounds")
	var fallback_size = Vector2(2048, 2048)
	return Rect2(
		node.global_position - fallback_size / 2,
		fallback_size
	)

func _get_collision_bounds(collision: CollisionShape2D) -> Rect2:
	"""Get bounds from CollisionShape2D"""
	if not collision.shape:
		print("❌ CollisionShape2D has no shape!")
		return Rect2()
	
	print("📐 Shape type: %s" % collision.shape.get_class())
	print("📐 Global position: %s" % collision.global_position)
	
	if collision.shape is RectangleShape2D:
		var rect_shape = collision.shape as RectangleShape2D
		var size = rect_shape.size
		var position = collision.global_position - size / 2
		var bounds = Rect2(position, size)
		
		print("📐 Rectangle size: %s" % size)
		print("📐 Calculated bounds: %s" % bounds)
		return bounds
	
	elif collision.shape is CircleShape2D:
		var circle = collision.shape as CircleShape2D
		var diameter = circle.radius * 2
		var size = Vector2(diameter, diameter)
		return Rect2(collision.global_position - size / 2, size)
	
	elif collision.shape is CapsuleShape2D:
		var capsule = collision.shape as CapsuleShape2D
		var size = Vector2(capsule.radius * 2, capsule.height)
		return Rect2(collision.global_position - size / 2, size)
	
	else:
		print("⚠️ Unsupported shape: %s" % collision.shape.get_class())
		return Rect2()

func _get_area2d_bounds(area: Area2D) -> Rect2:
	"""Get bounds from Area2D"""
	var shapes = area.get_shape_owners()
	if shapes.is_empty():
		return Rect2()
	
	var owner_id = shapes[0]
	var shape = area.shape_owner_get_shape(owner_id, 0)
	if shape and shape is RectangleShape2D:
		var rect_shape = shape as RectangleShape2D
		return Rect2(
			area.global_position - rect_shape.size / 2,
			rect_shape.size
		)
	
	return Rect2()

func _get_physics_body_bounds(body) -> Rect2:
	"""Get bounds from physics body with collision children"""
	for child in body.get_children():
		if child is CollisionShape2D:
			var collision_bounds = _get_collision_bounds(child)
			# Offset by parent position
			collision_bounds.position += body.global_position
			return collision_bounds
	
	return Rect2()

# ============================================================================
# CAMERA CONTROL API
# ============================================================================

func follow_unit(unit: Node):
	"""Start following a unit"""
	locked_unit = unit
	is_locked = true
	print("📹 Following: %s" % unit.name)

func snap_to_unit(unit: Node):
	"""Instantly snap camera to unit"""
	if unit.has_method("get_global_position"):
		global_position = unit.global_position
		print("📹 Snapped to: %s" % unit.name)

func snap_to_position(pos: Vector2):
	"""Snap camera to position"""
	global_position = pos
	print("📹 Snapped to position: %s" % pos)

func unlock():
	"""Stop following unit"""
	is_locked = false
	locked_unit = null
	print("📹 Camera unlocked")

func set_zoom_level(zoom_value: float):
	"""Set camera zoom level"""
	zoom_value = clamp(zoom_value, zoom_min, zoom_max)
	zoom = Vector2(zoom_value, zoom_value)

func adjust_zoom(amount: float):
	"""Adjust zoom by amount"""
	set_zoom_level(zoom.x + amount)

func center_on_bounds():
	"""Center camera on bounds"""
	if current_bounds != Rect2():
		snap_to_position(current_bounds.get_center())

func zoom_to_fit_bounds():
	"""Zoom to fit bounds in view"""
	if current_bounds == Rect2():
		return
	
	var viewport_size = get_viewport().get_visible_rect().size
	var zoom_x = viewport_size.x / current_bounds.size.x
	var zoom_y = viewport_size.y / current_bounds.size.y
	var target_zoom = min(zoom_x, zoom_y, zoom_max) * 0.9
	
	center_on_bounds()
	set_zoom_level(target_zoom)
	print("📹 Zoomed to fit bounds")

func set_bounds_node_reference(node: Node):
	"""Manually set the bounds node"""
	bounds_node = node
	_update_bounds_from_node(node)

# ============================================================================
# INPUT AND MOVEMENT
# ============================================================================

func _unhandled_input(event: InputEvent):
	"""Handle camera input"""
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			adjust_zoom(-zoom_step)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			adjust_zoom(zoom_step)
			get_viewport().set_input_as_handled()
	
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		var drag_speed = 2.0 / zoom.x
		global_position -= event.relative * drag_speed
		unlock()
		get_viewport().set_input_as_handled()

func _process(delta):
	"""Handle camera movement"""
	# Unit following
	if is_locked and locked_unit and is_instance_valid(locked_unit):
		var target_pos = locked_unit.global_position
		var distance = global_position.distance_to(target_pos)
		
		if distance < snap_threshold:
			global_position = target_pos
		else:
			global_position = lerp(
				global_position,
				target_pos,
				delta * camera_follow_speed
			)
	
	# Edge scrolling (when not following)
	elif edge_scroll_enabled and not is_locked:
		_handle_edge_scrolling(delta)
	
	# Apply bounds
	if enable_bounds and current_bounds != Rect2():
		_apply_bounds()

func _handle_edge_scrolling(delta: float):
	"""Handle edge scrolling"""
	var viewport_size = get_viewport().get_visible_rect().size
	var mouse_pos = get_viewport().get_mouse_position()
	var move = Vector2.ZERO
	
	if mouse_pos.x < edge_scroll_margin:
		move.x -= 1
	elif mouse_pos.x > viewport_size.x - edge_scroll_margin:
		move.x += 1
	
	if mouse_pos.y < edge_scroll_margin:
		move.y -= 1
	elif mouse_pos.y > viewport_size.y - edge_scroll_margin:
		move.y += 1
	
	if move != Vector2.ZERO:
		var speed_modifier = 1.0 / zoom.x
		global_position += move.normalized() * edge_scroll_speed * speed_modifier * delta

func _apply_bounds():
	"""Keep camera within bounds"""
	var viewport_size = get_viewport().get_visible_rect().size
	var camera_size = viewport_size / zoom
	
	# Expand bounds by margin
	var extended_bounds = Rect2(
		current_bounds.position - Vector2(bounds_margin, bounds_margin),
		current_bounds.size + Vector2(bounds_margin * 2, bounds_margin * 2)
	)
	
	# Calculate limits
	var min_pos = extended_bounds.position + camera_size / 2
	var max_pos = extended_bounds.end - camera_size / 2
	
	# Apply constraints
	if extended_bounds.size.x > camera_size.x:
		global_position.x = clamp(global_position.x, min_pos.x, max_pos.x)
	
	if extended_bounds.size.y > camera_size.y:
		global_position.y = clamp(global_position.y, min_pos.y, max_pos.y)

# ============================================================================
# UTILITY
# ============================================================================

func get_bounds() -> Rect2:
	return current_bounds

func get_camera_bounds() -> Rect2:
	"""Get current camera view bounds"""
	var viewport_size = get_viewport().get_visible_rect().size
	var camera_size = viewport_size / zoom
	return Rect2(global_position - camera_size / 2, camera_size)

func is_position_visible(pos: Vector2) -> bool:
	"""Check if position is visible"""
	return get_camera_bounds().has_point(pos)

func debug_info():
	"""Print debug information"""
	print("=== CAMERA2D CONTROLLER DEBUG ===")
	print("Camera Position: %s" % global_position)
	print("Camera Zoom: %s" % zoom)
	print("Bounds Node: %s" % (bounds_node.name if bounds_node else "None"))
	print("Current Bounds: %s" % current_bounds)
	print("Following: %s" % ("Yes" if is_locked else "No"))
	if is_locked and locked_unit:
		print("Following Unit: %s" % locked_unit.name)
	print("==================================")

func debug_bounds_constraint():
	"""Debug why bounds constraint might not be working"""
	print("=== BOUNDS CONSTRAINT DEBUG ===")
	var viewport_size = get_viewport().get_visible_rect().size
	var camera_size = viewport_size / zoom
	
	print("Viewport size: %s" % viewport_size)
	print("Camera zoom: %s" % zoom)
	print("Camera view size: %s" % camera_size)
	print("Original bounds: %s" % current_bounds)
	print("Bounds margin: %s" % bounds_margin)
	
	var extended_bounds = Rect2(
		current_bounds.position - Vector2(bounds_margin, bounds_margin),
		current_bounds.size + Vector2(bounds_margin * 2, bounds_margin * 2)
	)
	print("Extended bounds: %s" % extended_bounds)
	
	var min_pos = extended_bounds.position + camera_size / 2
	var max_pos = extended_bounds.end - camera_size / 2
	print("Calculated min pos: %s" % min_pos)
	print("Calculated max pos: %s" % max_pos)
	
	print("X constraint active: %s (extended width: %.1f vs camera width: %.1f)" % [
		extended_bounds.size.x > camera_size.x,
		extended_bounds.size.x,
		camera_size.x
	])
	print("Y constraint active: %s (extended height: %.1f vs camera height: %.1f)" % [
		extended_bounds.size.y > camera_size.y,
		extended_bounds.size.y,
		camera_size.y
	])
	
	if extended_bounds.size.x <= camera_size.x:
		print("❌ X bounds too small - camera view is wider than bounds!")
	if extended_bounds.size.y <= camera_size.y:
		print("❌ Y bounds too small - camera view is taller than bounds!")
	
	print("===============================")
