# ============================================================================
# CustomActionButton - Enhanced Button with PNG Texture and Hover Effects|
#this is likly legacy 
# ============================================================================

extends Button
class_name CustomActionButton

# === Hover State ===
var hovering := false

# === Texture Resources ===
@export var normal_texture: Texture2D
@export var hover_texture: Texture2D
@export var pressed_texture: Texture2D
@export var disabled_texture: Texture2D

# === Visual Effects ===
@export var hover_shader_material: ShaderMaterial
@export var use_hover_animation: bool = true
@export var hover_scale: float = 1.1
@export var animation_speed: float = 0.2

# === Internal State ===
var original_scale: Vector2
var tween: Tween

# ============================================================================
# INITIALIZATION
# ============================================================================

func _ready():
	# Store original scale
	original_scale = scale
	
	# Connect hover signals
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	
	# Setup initial appearance
	_setup_button_style()
	
	print("✅ CustomActionButton initialized: %s" % text)

func _setup_button_style():
	"""Setup button appearance with custom textures"""
	
	# Remove default button styling to use custom textures
	flat = true
	
	# Apply custom textures if provided
	if normal_texture:
		icon = normal_texture
		expand_icon = true
		icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Set custom minimum size based on texture
	if normal_texture:
		custom_minimum_size = normal_texture.get_size()
	
	# Apply shader material for hover effects
	if hover_shader_material:
		material = hover_shader_material

# ============================================================================
# HOVER PROCESSING
# ============================================================================

func _process(delta):
	"""Handle hover shader animation"""
	if hovering and material and use_hover_animation:
		# Update shader time parameter for animated effects
		if material.has_method("set_shader_parameter"):
			material.set_shader_parameter("time", Time.get_ticks_msec() / 1000.0)

# ============================================================================
# HOVER HANDLERS
# ============================================================================

func _on_mouse_entered():
	"""Handle mouse enter - start hover effects"""
	hovering = true
	
	# Change texture if hover texture is provided
	if hover_texture:
		icon = hover_texture
	
	# Scale animation
	if use_hover_animation:
		_animate_scale(hover_scale)
	
	# Visual feedback
	modulate = Color(1.2, 1.2, 1.2, 1.0)  # Slightly brighter
	
	#print("🖱️ Button hover started: %s" % text)

func _on_mouse_exited():
	"""Handle mouse exit - end hover effects"""
	hovering = false
	
	# Restore normal texture
	if normal_texture:
		icon = normal_texture
	
	# Scale animation back to normal
	if use_hover_animation:
		_animate_scale(1.0)
	
	# Reset visual feedback
	modulate = Color.WHITE
	
	#print("🖱️ Button hover ended: %s" % text)

# ============================================================================
# ANIMATION HELPERS
# ============================================================================

func _animate_scale(target_scale: float):
	"""Animate button scale for hover effect"""
	if tween:
		tween.kill()
	
	tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	
	var target_vector = original_scale * target_scale
	tween.tween_property(self, "scale", target_vector, animation_speed)

# ============================================================================
# STATE MANAGEMENT
# ============================================================================

func _on_button_state_changed():
	"""Handle button state changes (pressed, disabled, etc.)"""
	if disabled:
		if disabled_texture:
			icon = disabled_texture
		modulate = Color(0.5, 0.5, 0.5, 1.0)
		hovering = false
	elif button_pressed:
		if pressed_texture:
			icon = pressed_texture
		_animate_scale(0.95)  # Slightly smaller when pressed
	else:
		# Normal state
		if hovering and hover_texture:
			icon = hover_texture
		elif normal_texture:
			icon = normal_texture
		
		modulate = Color.WHITE if not hovering else Color(1.2, 1.2, 1.2, 1.0)

# Override built-in state change detection
func _notification(what):
	match what:
		NOTIFICATION_MOUSE_ENTER:
			_on_mouse_entered()
		NOTIFICATION_MOUSE_EXIT:
			_on_mouse_exited()

# ============================================================================
# PUBLIC API
# ============================================================================

func set_button_textures(normal: Texture2D, hover: Texture2D = null, pressed: Texture2D = null, disabled_tex: Texture2D = null):
	"""Set all button textures programmatically"""
	normal_texture = normal
	hover_texture = hover
	pressed_texture = pressed
	disabled_texture = disabled_tex
	
	_setup_button_style()

func set_hover_material(shader_material: ShaderMaterial):
	"""Set hover shader material"""
	hover_shader_material = shader_material
	material = shader_material

func enable_hover_animation(enabled: bool):
	"""Enable/disable hover animation"""
	use_hover_animation = enabled

func set_hover_scale(scale_factor: float):
	"""Set hover scale factor"""
	hover_scale = scale_factor

# ============================================================================
# CONVENIENCE FACTORY METHODS
# ============================================================================

static func create_action_button(button_text: String, normal_tex: Texture2D) -> CustomActionButton:
	"""Factory method to create a basic action button"""
	var button = CustomActionButton.new()
	button.text = button_text
	button.normal_texture = normal_tex
	button._setup_button_style()
	return button

static func create_menu_button(button_text: String, normal_tex: Texture2D, hover_tex: Texture2D) -> CustomActionButton:
	"""Factory method to create a menu button with hover"""
	var button = CustomActionButton.new()
	button.text = button_text
	button.normal_texture = normal_tex
	button.hover_texture = hover_tex
	button._setup_button_style()
	return button

# ============================================================================
# INTEGRATION WITH UNITACTIONMENU
# ============================================================================

func setup_for_action_menu(action_type: String, icon_texture: Texture2D):
	"""Configure button specifically for action menu use"""
	text = action_type.capitalize()
	normal_texture = icon_texture
	
	# Action menu specific settings
	use_hover_animation = true
	hover_scale = 1.05
	animation_speed = 0.15
	
	# Set consistent size for action menu
	custom_minimum_size = Vector2(240, 40)
	
	_setup_button_style()
	
	print("🎮 Action button configured: %s" % action_type)
