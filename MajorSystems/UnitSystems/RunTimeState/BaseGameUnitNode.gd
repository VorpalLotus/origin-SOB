# BaseGameUnitNode.gd - PURE VISUAL CONTAINER with Dynamic Collision
# NO spawning, NO animation logic, NO state management
# Just displays what it's told to display

extends Node2D
class_name BaseGameUnitNode

# === CONSTANTS ===
const TILE_SIZE: int = 256
const HALF_TILE: float = TILE_SIZE / 2.0

# === REQUIRED VISUAL COMPONENTS (from scene template) ===
@export var name_label: Label
@export var health_container: Control           # Container for health pips
@export var shield_container: Control           # Container for shield pips
@export var health_text_label: Label            # For current HP number
@export var shield_text_label: Label            # For current shield number
@export var hearts_container: Control 
@export var hearts_text_label: Label            # FIXED: Added missing hearts text label declaration

# === DYNAMIC COMPONENTS (created at runtime) ===
var sprite_body_animated: AnimatedSprite2D = null
var collision_area: Area2D = null
var collision_shape: CollisionShape2D = null

# === VISUAL STATE ONLY ===
var unit_id: String = ""
var display_name: String = ""
var unit_size: Vector2i = Vector2i(1, 1)
var tile_footprint: Array[Vector2i] = []
var footprint_center: Vector2 = Vector2.ZERO
var is_selected: bool = false
var is_enemy: bool = false
var current_hearts: int = 0    # NEW: Current charm hearts
var max_hearts: int = 0   
var show_hearts_numbers: bool = true

# === SETUP STATE ===
var is_setup_complete: bool = false

# === PIP MANAGEMENT ===
var health_pips: Array[TextureRect] = []
var shield_pips: Array[TextureRect] = []
var current_health: int = 0
var max_health: int = 0
var current_shield: int = 0
var max_shield: int = 0
var heart_pips: Array = []  

# === VISUAL EFFECTS ===
var visual_effects: Array[String] = []
var damage_preview_label: Label = null
var is_showing_damage_preview: bool = false
# === SIMPLE SIGNALS ===
signal unit_clicked(unit_id: String)
signal unit_hovered(unit_id: String)

# ============================================================================
# LIFECYCLE - MINIMAL (Deferred collision setup)
# ============================================================================
func _ready() -> void:
	# DON'T setup collision yet - wait for setup_visual()
	_setup_default_footprint()
	
	print("👁️ Visual Node Ready (collision deferred): %s" % unit_id)

func _exit_tree() -> void:
	_cleanup_connections()

# ============================================================================
# FACTORY SETUP - Just visual configuration (NOW sets up collision)
# ============================================================================
func setup_visual(id: String, display_name_in: String, size: Vector2i, enemy: bool = false) -> void:
	"""Setup visual appearance - called by visual factories"""
	unit_id = id
	display_name = display_name_in
	unit_size = size
	is_enemy = enemy
	name = unit_id
	
	# Setup collision with proper unit_id
	_setup_collision_area()
	
	# Create number labels if they don't exist
	_create_number_labels()
	
	_setup_default_footprint()
	_position_ui_elements()
	_update_visual_state()
	is_setup_complete = true
	
	print("👁️ Visual setup complete: %s (%dx%d) - collision enabled" % [unit_id, unit_size.x, unit_size.y])

func _create_number_labels() -> void:
	"""Create simple number labels"""
	if not health_text_label:
		health_text_label = Label.new()
		health_text_label.name = "HPNumber"
		health_text_label.text = "0"
		health_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		health_text_label.add_theme_font_size_override("font_size", 14)
		health_text_label.add_theme_color_override("font_outline_color", Color.BLACK)
		health_text_label.add_theme_constant_override("outline_size", 1)
		add_child(health_text_label)
	
	if not shield_text_label:
		shield_text_label = Label.new()
		shield_text_label.name = "ShieldNumber"
		shield_text_label.text = "0"
		shield_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		shield_text_label.add_theme_font_size_override("font_size", 12)
		shield_text_label.add_theme_color_override("font_color", Color.CYAN)
		shield_text_label.add_theme_color_override("font_outline_color", Color.BLACK)
		shield_text_label.add_theme_constant_override("outline_size", 1)
		shield_text_label.visible = false
		add_child(shield_text_label)
	
	# FIXED: Create hearts label if it doesn't exist
	if not hearts_text_label:
		hearts_text_label = Label.new()
		hearts_text_label.name = "HeartsNumber"
		hearts_text_label.text = "0"
		hearts_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hearts_text_label.add_theme_font_size_override("font_size", 12)
		hearts_text_label.add_theme_color_override("font_color", Color.PINK)
		hearts_text_label.add_theme_color_override("font_outline_color", Color.BLACK)
		hearts_text_label.add_theme_constant_override("outline_size", 1)
		hearts_text_label.visible = false
		add_child(hearts_text_label)

func set_heart_values(current: int, maximum: int) -> void:
	"""Set charm heart values and update pips and text"""
	current_hearts = current
	max_hearts = maximum
	_update_heart_pips()
	
	# Update hearts number
	if hearts_text_label:
		if current_hearts > 0 or max_hearts > 0:
			hearts_text_label.text = str(current_hearts)
			hearts_text_label.visible = true
		else:
			hearts_text_label.visible = false

# ============================================================================
# COLLISION SETUP - Matches active sprite size (FIXED TIMING)
# ============================================================================
func _setup_collision_area() -> void:
	"""Setup collision area - now called AFTER unit_id is set"""
	if collision_area:
		print("⚠️ Collision already exists for %s, skipping setup" % unit_id)
		return
	
	collision_area = Area2D.new()
	collision_area.name = "CollisionArea_%s" % unit_id  # Better naming
	
	collision_shape = CollisionShape2D.new()
	collision_shape.name = "CollisionShape"
	collision_area.add_child(collision_shape)
	
	# Connect signals
	collision_area.input_event.connect(_on_collision_input)
	collision_area.mouse_entered.connect(_on_mouse_entered)
	
	# Start attached to static sprite
	_attach_collision_to_active_sprite()
	
	print("🔲 Collision setup complete for %s" % unit_id)

func _attach_collision_to_active_sprite() -> void:
	""""Start attached to animated sprite when available"""
	if not collision_area:
		print("❌ No collision_area to attach for %s" % unit_id)
		return
	
	var active_sprite = get_current_sprite()
	if not active_sprite:
		print("❌ No active sprite found for %s" % unit_id)
		return
	
	# Remove from current parent if attached
	var current_parent = collision_area.get_parent()
	if current_parent:
		current_parent.remove_child(collision_area)
		print("🔄 Moved collision from %s for %s" % [current_parent.name, unit_id])
	
	# Add to active sprite
	active_sprite.add_child(collision_area)
	
	# Update collision shape to match sprite
	_update_collision_to_sprite_size(active_sprite)
	
	print("✅ Collision attached to %s for %s" % [active_sprite.get_class(), unit_id])

func _update_heart_pips() -> void:
	"""Update charm heart pip display using heart emoji"""
	if not hearts_container:
		return
	
	# Clear existing pips
	_clear_pips(heart_pips)
	heart_pips.clear()
	
	if max_hearts <= 0:
		return
	
	# Create heart emoji labels for each heart
	var heart_spacing = 16  # Spacing between hearts
	var start_x = -(max_hearts * heart_spacing) / 2.0
	
	for i in max_hearts:
		var heart_label = _create_heart_emoji_pip(i < current_hearts)
		heart_label.position = Vector2(start_x + i * heart_spacing, 0)
		hearts_container.add_child(heart_label)
		heart_pips.append(heart_label)  # Store as TextureRect for compatibility
	
	print("💖 %s: Heart pips updated %d/%d" % [unit_id, current_hearts, max_hearts])

func _create_heart_emoji_pip(filled: bool) -> Label:
	"""Create a single heart pip using heart emoji"""
	var heart_label = Label.new()
	heart_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heart_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heart_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Different heart emoji options:
	if filled:
		# Choose your preferred filled heart:
		heart_label.text = "♥"   # Classic solid heart
		# heart_label.text = "💖"  # Sparkling heart emoji (might be too big)
		# heart_label.text = "❤"   # Red heart emoji
		# heart_label.text = "🖤"  # Black heart emoji
		heart_label.add_theme_color_override("font_color", Color.RED)
	else:
		# Choose your preferred empty heart:
		heart_label.text = "♡"   # White heart outline
		# heart_label.text = "🤍"  # White heart emoji
		# heart_label.text = "💔"  # Broken heart (for dramatic effect)
		heart_label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))  # Gray
	
	# Style the heart
	heart_label.add_theme_font_size_override("font_size", 14)
	heart_label.add_theme_color_override("font_outline_color", Color.BLACK)
	heart_label.add_theme_constant_override("outline_size", 1)
	
	# Set size to contain the emoji properly
	heart_label.size = Vector2(16, 16)
	
	return heart_label

func _update_collision_to_sprite_size(sprite: CanvasItem) -> void:
	if not collision_shape or not sprite:
		print("❌ Missing collision_shape or sprite for %s" % unit_id)
		return
	
	var sprite_size: Vector2
	
	if sprite is AnimatedSprite2D:
		var anim_sprite = sprite as AnimatedSprite2D
		if anim_sprite.sprite_frames and anim_sprite.sprite_frames.get_animation_names().size() > 0:
			var anim_name = anim_sprite.sprite_frames.get_animation_names()[0]
			if anim_sprite.sprite_frames.get_frame_count(anim_name) > 0:
				var frame_texture = anim_sprite.sprite_frames.get_frame_texture(anim_name, 0)
				if frame_texture:
					sprite_size = frame_texture.get_size() * anim_sprite.scale
				else:
					sprite_size = Vector2(256, 256)
					print("⚠️ No frame texture for animated sprite %s, using fallback" % unit_id)
			else:
				sprite_size = Vector2(256, 256)
				print("⚠️ No frames in animation for %s, using fallback size" % unit_id)
		else:
			sprite_size = Vector2(256, 256)
			print("⚠️ No sprite_frames for animated sprite %s, using fallback" % unit_id)
	else:
		sprite_size = Vector2(256, 256)
		print("⚠️ Unexpected sprite type for %s, using fallback size" % unit_id)
	
	# Create rectangle shape matching sprite
	var rect_shape = RectangleShape2D.new()
	rect_shape.size = sprite_size
	collision_shape.shape = rect_shape
	collision_shape.position = Vector2.ZERO
# ============================================================================
# SPRITE MANAGEMENT - Pure visual swapping (IMPROVED ERROR HANDLING)
# ============================================================================
func set_animated_sprite(sprite_frames: SpriteFrames) -> void:
	"""Set sprite frames - preserve AnimatedSprite2D node and collision"""
	if not sprite_frames:
		push_error("Null sprite_frames passed to set_animated_sprite for %s" % unit_id)
		return
	
	# If we already have an AnimatedSprite2D, just change its sprite_frames
	if sprite_body_animated and is_instance_valid(sprite_body_animated):
		sprite_body_animated.sprite_frames = sprite_frames
		print("Updated sprite_frames for existing AnimatedSprite2D on %s" % unit_id)
		return
	
	# First time: create new AnimatedSprite2D with collision
	sprite_body_animated = AnimatedSprite2D.new()
	sprite_body_animated.sprite_frames = sprite_frames
	sprite_body_animated.centered = true
	add_child(sprite_body_animated)
	
	_attach_collision_to_active_sprite()
	print("Created new AnimatedSprite2D with collision for %s" % unit_id)

func get_current_sprite() -> CanvasItem:
	return sprite_body_animated

# ============================================================================
# SIMPLE ANIMATION COMMANDS - No logic, just execution
# ============================================================================
func play_animation(animation_name: String) -> void:
	"""Play animation if animated sprite exists - NO state management"""
	if sprite_body_animated and sprite_body_animated.sprite_frames:
		if sprite_body_animated.sprite_frames.has_animation(animation_name):
			sprite_body_animated.play(animation_name)
			print("🎬 %s: Playing animation '%s'" % [unit_id, animation_name])
		else:
			print("⚠️ Animation '%s' not found for %s" % [animation_name, unit_id])
	else:
		print("⚠️ No animated sprite available for %s" % unit_id)

func stop_animation() -> void:
	"""Stop current animation"""
	if sprite_body_animated:
		sprite_body_animated.stop()

func pause_animation() -> void:
	"""Pause current animation"""
	if sprite_body_animated:
		sprite_body_animated.pause()

# ============================================================================
# POSITIONING - Visual only
# ============================================================================
func set_world_position(world_pos: Vector2) -> void:
	"""Set world position directly"""
	global_position = world_pos

func set_tile_footprint(tiles: Array[Vector2i]) -> void:
	"""Set tile footprint and update visual position - collision not affected"""
	tile_footprint = tiles.duplicate()
	_calculate_footprint_center()
	_update_visual_position()
	_update_depth_sorting()
	# Note: Collision stays matched to sprite, not footprint

func _setup_default_footprint() -> void:
	"""Setup default footprint based on unit size"""
	if tile_footprint.is_empty() and unit_size.x > 0 and unit_size.y > 0:
		var fp: Array[Vector2i] = []
		for x in range(unit_size.x):
			for y in range(unit_size.y):
				fp.append(Vector2i(x, y))
		set_tile_footprint(fp)

func _calculate_footprint_center() -> void:
	"""Calculate center point of footprint"""
	if tile_footprint.is_empty():
		footprint_center = Vector2.ZERO
		return
	
	var min_tile := tile_footprint[0]
	var max_tile := tile_footprint[0]
	for t in tile_footprint:
		min_tile.x = min(min_tile.x, t.x)
		min_tile.y = min(min_tile.y, t.y)
		max_tile.x = max(max_tile.x, t.x)
		max_tile.y = max(max_tile.y, t.y)
	
	var center_tile := Vector2(min_tile + max_tile) / 2.0
	footprint_center = center_tile * float(TILE_SIZE) + Vector2(HALF_TILE, HALF_TILE)

func _update_visual_position() -> void:
	"""Update visual position from footprint center"""
	global_position = footprint_center

func _update_depth_sorting() -> void:
	"""Update z-index for depth sorting"""
	if tile_footprint.is_empty():
		return
	
	var bottom_y := tile_footprint[0].y
	for t in tile_footprint:
		bottom_y = maxi(bottom_y, t.y)
	z_index = (bottom_y + 1) * TILE_SIZE

# ============================================================================
# INPUT HANDLING - Collision-based (IMPROVED VALIDATION)
# ============================================================================
func _on_collision_input(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	"""Handle input events from collision area"""
	if not is_setup_complete:
		print("⚠️ Input received before setup complete for %s" % unit_id)
		return
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		#print("🖱️ Click detected on %s" % unit_id)
		unit_clicked.emit(unit_id)

func _on_mouse_entered() -> void:
	"""Handle mouse hover start"""
	if is_setup_complete:
		#print("🖱️ Hover start on %s" % unit_id)
		unit_hovered.emit(unit_id)


# ============================================================================
# VALIDATION AND DEBUG METHODS
# ============================================================================
func validate_collision_setup() -> bool:
	"""Validate that collision is properly set up"""
	if not collision_area:
		print("❌ %s: No collision_area" % unit_id)
		return false
	
	if not collision_shape:
		print("❌ %s: No collision_shape" % unit_id)
		return false
	
	if not collision_shape.shape:
		print("❌ %s: No collision shape assigned" % unit_id)
		return false
	
	var parent = collision_area.get_parent()
	if not parent:
		print("❌ %s: Collision not attached to any sprite" % unit_id)
		return false
	
	var active_sprite = get_current_sprite()
	if parent != active_sprite:
		print("❌ %s: Collision attached to wrong sprite (%s vs %s)" % [unit_id, parent.name, active_sprite.name if active_sprite else "null"])
		return false
	
	print("✅ %s: Collision validation passed" % unit_id)
	return true

func force_collision_reattach() -> void:
	"""Force reattach collision to current sprite (debug method)"""
	if collision_area:
		print("🔧 %s: Force reattaching collision..." % unit_id)
		_attach_collision_to_active_sprite()
		validate_collision_setup()
	else:
		print("❌ %s: No collision to reattach" % unit_id)

# ============================================================================
# PIP MANAGEMENT - Fire Emblem Style Health/Shield
# ============================================================================
func set_health_values(current: int, maximum: int) -> void:
	"""Set health values and update pips and text"""
	current_health = current
	max_health = maximum
	_update_health_pips()
	
	# Update health number
	if health_text_label:
		health_text_label.text = str(current_health)

func set_shield_values(current: int, maximum: int) -> void:
	"""Set shield values and update pips and text"""
	current_shield = current
	max_shield = maximum
	_update_shield_pips()
	
	# Update shield number
	if shield_text_label:
		if current_shield > 0:
			shield_text_label.text = str(current_shield)
			shield_text_label.visible = true
		else:
			shield_text_label.visible = false
			
func _update_health_pips() -> void:
	"""Update health pip display"""
	if not health_container:
		return
	
	# Clear existing pips
	_clear_pips(health_pips)
	health_pips.clear()
	
	# Create pips for max health
	var pip_size = Vector2(6, 6)
	var pip_spacing = 8
	var start_x = -(max_health * pip_spacing) / 2.0
	
	for i in max_health:
		var pip = _create_pip(pip_size, Color.RED if i < current_health else Color(0.3, 0.1, 0.1))
		pip.position = Vector2(start_x + i * pip_spacing, 0)
		health_container.add_child(pip)
		health_pips.append(pip)
	
	print("💖 %s: Health pips updated %d/%d" % [unit_id, current_health, max_health])

func _update_shield_pips() -> void:
	"""Update shield pip display"""
	if not shield_container:
		return
	
	# Clear existing pips
	_clear_pips(shield_pips)
	shield_pips.clear()
	
	if max_shield <= 0:
		return
	
	# Create pips for max shield
	var pip_size = Vector2(5, 5)
	var pip_spacing = 7
	var start_x = -(max_shield * pip_spacing) / 2.0
	
	for i in max_shield:
		var pip = _create_pip(pip_size, Color.CYAN if i < current_shield else Color(0.1, 0.2, 0.3))
		pip.position = Vector2(start_x + i * pip_spacing, 0)
		shield_container.add_child(pip)
		shield_pips.append(pip)
	
	print("🛡️ %s: Shield pips updated %d/%d" % [unit_id, current_shield, max_shield])

func _create_pip(size: Vector2, color: Color) -> TextureRect:
	"""Create a single pip (small colored square)"""
	var pip = TextureRect.new()
	pip.size = size
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Create a simple colored texture
	var image = Image.create(int(size.x), int(size.y), false, Image.FORMAT_RGB8)
	image.fill(color)
	var texture = ImageTexture.new()
	texture.set_image(image)
	pip.texture = texture
	
	return pip

func _clear_pips(pip_array: Array) -> void:
	"""Clear pip array - works with both TextureRect and Label"""
	for pip in pip_array:
		if is_instance_valid(pip):
			pip.queue_free()

func animate_heart_change(old_hearts: int, new_hearts: int) -> void:
	"""Animate heart change (works with heart emoji labels)"""
	if old_hearts == new_hearts:
		return
	
	# Simple flash effect on changed hearts
	var min_change = min(old_hearts, new_hearts)
	var max_change = max(old_hearts, new_hearts)
	
	for i in range(min_change, max_change):
		if i < heart_pips.size():
			var heart_label = heart_pips[i] as Label
			if heart_label:
				# Flash the heart
				var tween = create_tween()
				tween.tween_property(heart_label, "modulate", Color.WHITE, 0.2)
				
				# Update the heart emoji and color
				tween.tween_callback(func():
					if i < new_hearts:
						heart_label.text = "♥"  # Filled
						heart_label.add_theme_color_override("font_color", Color.RED)
					else:
						heart_label.text = "♡"  # Empty
						heart_label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))
				)
				
				tween.tween_property(heart_label, "modulate", Color(1, 1, 1, 1), 0.2)
	
	# Animate the text label
	if hearts_text_label:
		var text_tween = create_tween()
		text_tween.tween_property(hearts_text_label, "scale", Vector2(1.3, 1.3), 0.1)
		text_tween.tween_property(hearts_text_label, "scale", Vector2(1.0, 1.0), 0.2)
		text_tween.tween_callback(func(): hearts_text_label.text = str(current_hearts))

func animate_health_change(old_health: int, new_health: int) -> void:
	"""Animate health change (optional visual feedback)"""
	if old_health == new_health:
		return
	
	# Simple flash effect on changed pips
	var min_change = min(old_health, new_health)
	var max_change = max(old_health, new_health)
	
	for i in range(min_change, max_change):
		if i < health_pips.size():
			var pip = health_pips[i]
			var tween = create_tween()
			tween.tween_property(pip, "modulate", Color.WHITE, 0.2)
			tween.tween_property(pip, "modulate", Color.RED if i < new_health else Color(0.3, 0.1, 0.1), 0.2)

# ============================================================================
# UI ELEMENTS - Visual positioning only
# ============================================================================
func set_display_name(name_text: String) -> void:
	"""Set display name"""
	display_name = name_text
	if name_label:
		name_label.text = name_text

func _position_ui_elements() -> void:
	"""Position UI elements relative to unit size"""
	var footprint_w := unit_size.x * TILE_SIZE
	var footprint_h := unit_size.y * TILE_SIZE
	var bottom_offset := footprint_h / 2 + 15
	var left_offset := -footprint_w / 2 - 30  # Left side of footprint, with some padding
	
	# Position health container
	if health_container:
		health_container.position = Vector2(-40, bottom_offset)
	
	# Position health number on LEFT SIDE of footprint
	if health_text_label:
		health_text_label.position = Vector2(left_offset, -footprint_h / 3)  # Upper left
	
	# Position shield container
	if shield_container:
		var shield_y := bottom_offset + 15
		shield_container.position = Vector2(-40, shield_y)
		
		# Position shield number on LEFT SIDE of footprint
		if shield_text_label:
			shield_text_label.position = Vector2(left_offset, 0)  # Middle left
	
	# NEW: Position hearts container
	if hearts_container:
		var hearts_y := bottom_offset + 30  # Below shield pips
		hearts_container.position = Vector2(-40, hearts_y)
		
		# Position hearts number on LEFT SIDE of footprint
		if hearts_text_label:
			hearts_text_label.position = Vector2(left_offset, footprint_h / 3)  # Lower left
	
	# Position name label (moved further down)
	if name_label:
		var name_y := bottom_offset + 50  # Adjusted for hearts
		name_label.position = Vector2(-name_label.size.x / 2.0, name_y)

# ============================================================================
# VISUAL EFFECTS - Simple modulation
# ============================================================================
func set_selected(selected: bool) -> void:
	"""Set selection state"""
	is_selected = selected
	_update_visual_modulation()

func add_visual_effect(effect_name: String) -> void:
	"""Add visual effect"""
	if not visual_effects.has(effect_name):
		visual_effects.append(effect_name)
		_update_visual_modulation()

func remove_visual_effect(effect_name: String) -> void:
	"""Remove visual effect"""
	if visual_effects.has(effect_name):
		visual_effects.erase(effect_name)
		_update_visual_modulation()

func clear_visual_effects() -> void:
	"""Clear all visual effects"""
	visual_effects.clear()
	_update_visual_modulation()

func _update_visual_modulation() -> void:
	"""Update sprite color modulation based on effects"""
	var sprite = get_current_sprite()
	if not sprite:
		return

	var base_color := Color.WHITE
	
	# Selection effect
	if is_selected:
		base_color = Color(1.2, 1.2, 1.0)
	
	# Visual effects
	if visual_effects.has("damaged"):
		base_color = base_color * Color(1.3, 0.8, 0.8)
	if visual_effects.has("healed"):
		base_color = base_color * Color(0.8, 1.3, 0.8)
	if visual_effects.has("dead"):
		base_color = base_color * Color(0.5, 0.5, 0.5)
	if visual_effects.has("poisoned"):
		base_color = base_color * Color(0.8, 1.0, 0.8)
	if visual_effects.has("burning"):
		base_color = base_color * Color(1.2, 0.7, 0.7)
	
	sprite.modulate = base_color

func _update_visual_state() -> void:
	"""Update all visual elements"""
	_update_visual_modulation()
	_position_ui_elements()
func show_damage_range_preview(min_damage: int, max_damage: int) -> void:
	"""Show floating damage range text like '2-12'"""
	if not damage_preview_label:
		_create_damage_preview_label()
	
	var damage_text = str(min_damage) + "-" + str(max_damage)
	damage_preview_label.text = damage_text
	damage_preview_label.add_theme_color_override("font_color", Color.RED)
	damage_preview_label.visible = true
	is_showing_damage_preview = true
	
	# Position above the unit
	var unit_height = unit_size.y * TILE_SIZE / 2
	damage_preview_label.position = Vector2(-damage_preview_label.get_theme_font_size("font_size"), -unit_height - 60)
	
	print("Showing damage preview: %s on %s" % [damage_text, unit_id])

func show_heal_range_preview(min_heal: int, max_heal: int) -> void:
	"""Show floating heal range text like '3-8'"""
	if not damage_preview_label:
		_create_damage_preview_label()
	
	var heal_text = str(min_heal) + "-" + str(max_heal)
	damage_preview_label.text = heal_text
	damage_preview_label.add_theme_color_override("font_color", Color.GREEN)
	damage_preview_label.visible = true
	is_showing_damage_preview = true
	
	# Position above the unit
	var unit_height = unit_size.y * TILE_SIZE / 2
	damage_preview_label.position = Vector2(-damage_preview_label.get_theme_font_size("font_size"), -unit_height - 60)
	
	print("Showing heal preview: %s on %s" % [heal_text, unit_id])

func show_single_damage_preview(damage: int) -> void:
	"""Show single damage value like '7'"""
	if not damage_preview_label:
		_create_damage_preview_label()
	
	damage_preview_label.text = str(damage)
	damage_preview_label.add_theme_color_override("font_color", Color.RED)
	damage_preview_label.visible = true
	is_showing_damage_preview = true
	
	# Position above the unit
	var unit_height = unit_size.y * TILE_SIZE / 2
	damage_preview_label.position = Vector2(-damage_preview_label.get_theme_font_size("font_size") / 2, -unit_height - 60)
	
	print("Showing single damage preview: %s on %s" % [damage, unit_id])

func hide_damage_preview() -> void:
	"""Hide the damage preview"""
	if damage_preview_label:
		damage_preview_label.visible = false
	is_showing_damage_preview = false

func _create_damage_preview_label() -> void:
	"""Create the damage preview label"""
	if damage_preview_label:
		return
		
	damage_preview_label = Label.new()
	damage_preview_label.name = "DamagePreview"
	damage_preview_label.z_index = 200  # Above everything else
	damage_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	damage_preview_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	damage_preview_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Style the label
	damage_preview_label.add_theme_font_size_override("font_size", 18)
	damage_preview_label.add_theme_color_override("font_outline_color", Color.BLACK)
	damage_preview_label.add_theme_constant_override("outline_size", 2)
	
	# Make it slightly transparent
	damage_preview_label.modulate.a = 0.9
	damage_preview_label.visible = false
	
	add_child(damage_preview_label)
# ============================================================================
# SIMPLE GETTERS - No state management
# ============================================================================
func get_unit_id() -> String:
	return unit_id

func get_display_name() -> String:
	return display_name

func get_unit_size() -> Vector2i:
	return unit_size

func get_tile_footprint() -> Array[Vector2i]:
	return tile_footprint.duplicate()

func is_enemy_unit() -> bool:
	return is_enemy

func has_animated_sprite() -> bool:
	return sprite_body_animated != null and is_instance_valid(sprite_body_animated)

func has_visual_effect(effect_name: String) -> bool:
	return visual_effects.has(effect_name)

func is_collision_working() -> bool:
	"""Check if collision is properly set up and working"""
	return validate_collision_setup()

# ============================================================================
# CLEANUP
# ============================================================================
func _cleanup_connections() -> void:
	"""Clean up connections and references"""
	if collision_area:
		if collision_area.input_event.is_connected(_on_collision_input):
			collision_area.input_event.disconnect(_on_collision_input)
		if collision_area.mouse_entered.is_connected(_on_mouse_entered):
			collision_area.mouse_entered.disconnect(_on_mouse_entered)

		if sprite_body_animated:
			sprite_body_animated.queue_free()
			sprite_body_animated = null
	# Clean up pips
	_clear_pips(health_pips)
	_clear_pips(shield_pips)
	

# ============================================================================
# DEBUG
# ============================================================================
func debug_visual_state() -> void:
	"""Debug visual state"""
	print("=== VISUAL NODE DEBUG: %s ===" % unit_id)
	print("Display Name: %s" % display_name)
	print("Unit Size: %s" % unit_size)
	print("Is Enemy: %s" % is_enemy)
	print("Is Selected: %s" % is_selected)
	print("Visual Effects: %s" % visual_effects)
	print("Has Animated Sprite: %s" % has_animated_sprite())
	print("Footprint: %s" % tile_footprint)
	print("World Position: %s" % global_position)
	print("Setup Complete: %s" % is_setup_complete)
	
	# Collision debug
	print("Has Collision Area: %s" % (collision_area != null))
	if collision_area:
		print("Collision Signals Connected: %s" % collision_area.input_event.is_connected(_on_collision_input))
	if collision_shape and collision_shape.shape:
		print("Collision Size: %s" % collision_shape.shape.size)
	
	print("Collision Working: %s" % validate_collision_setup())
	print("==============================")

func _debug_pip_setup() -> void:
	"""Debug method to check pip setup"""
	print("=== PIP DEBUG for %s ===" % unit_id)
	print("Health container exists: %s" % (health_container != null))
	print("Shield container exists: %s" % (shield_container != null))
	print("Hearts container exists: %s" % (hearts_container != null))
	
	if health_container:
		print("Health container position: %s" % health_container.position)
		print("Health container visible: %s" % health_container.visible)
		print("Health pips count: %d" % health_pips.size())
		print("Current/Max health: %d/%d" % [current_health, max_health])
	
	if shield_container:
		print("Shield container position: %s" % shield_container.position)
		print("Shield container visible: %s" % shield_container.visible)
		print("Shield pips count: %d" % shield_pips.size())
		print("Current/Max shield: %d/%d" % [current_shield, max_shield])
	
	if hearts_container:
		print("Hearts container position: %s" % hearts_container.position)
		print("Hearts container visible: %s" % hearts_container.visible)
		print("Heart pips count: %d" % heart_pips.size())
		print("Current/Max hearts: %d/%d" % [current_hearts, max_hearts])
	
	print("Setup complete: %s" % is_setup_complete)
	print("========================")
