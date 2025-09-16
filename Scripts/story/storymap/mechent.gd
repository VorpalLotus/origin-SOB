# ============================================================================
# MERCHANT AREA2D - Interactive Merchant on Story Map
# ============================================================================
extends Area2D
class_name MerchantArea2D

@export_group("Merchant Identity")
@export var merchant_id: String = ""        # Unique merchant identifier
@export var display_name: String = ""       # Display name for UI
@export var portrait_texture: Texture2D     # Portrait for previews
@export var greeting: String = "Welcome to my shop!"  # Greeting text

@export_group("Merchant Inventory")
@export var inventory_tier: Resource        # MerchantInventoryTier resource

@export_group("Visual Components")
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hover_effect: AnimationPlayer = $HoverEffect

@export_group("Interaction Settings")
@export var hover_scale: float = 1.1
@export var interaction_enabled: bool = true

# ============================================================================
# SIGNALS
# ============================================================================
signal merchant_selected(merchant_id: String, inventory_tier: Resource)
signal merchant_hovered(merchant_id: String)
signal merchant_unhovered(merchant_id: String)

# ============================================================================
# STATE
# ============================================================================
var is_hovered: bool = false
var original_scale: Vector2

# ============================================================================
# SETUP
# ============================================================================
func _ready():
	_setup_interaction()
	_validate_setup()
	original_scale = scale

func _setup_interaction():
	"""Setup interaction detection"""
	input_pickable = true
	
	# Connect mouse events
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func _validate_setup():
	"""Validate merchant setup"""
	if merchant_id == "":
		push_warning("MerchantArea2D: merchant_id is empty!")
	
	if not inventory_tier:
		push_warning("MerchantArea2D: inventory_tier not assigned for merchant: %s" % merchant_id)
	elif not (inventory_tier is MerchantInventoryTier):
		push_error("MerchantArea2D: inventory_tier must be a MerchantInventoryTier resource!")
	
	if not collision_shape:
		push_error("MerchantArea2D: CollisionShape2D child not found!")

# ============================================================================
# INPUT HANDLING
# ============================================================================
func _input_event(viewport, event, shape_idx):
	"""Handle click input"""
	if not interaction_enabled:
		return
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_on_merchant_clicked()

func _on_merchant_clicked():
	"""Handle merchant click"""
	print("🏪 MerchantArea2D: Clicked merchant %s" % merchant_id)
	
	# Validate before emitting
	if merchant_id == "":
		push_error("Cannot select merchant: merchant_id is empty")
		return
	
	if not inventory_tier:
		push_error("Cannot select merchant: no inventory_tier assigned")
		return
	
	# Emit signal for MerchantSystem to handle
	merchant_selected.emit(merchant_id, inventory_tier)

# ============================================================================
# HOVER EFFECTS
# ============================================================================
func _on_mouse_entered():
	"""Handle mouse enter"""
	if not interaction_enabled:
		return
	
	is_hovered = true
	_play_hover_enter_effect()
	merchant_hovered.emit(merchant_id)

func _on_mouse_exited():
	"""Handle mouse exit"""
	if not interaction_enabled:
		return
	
	is_hovered = false
	_play_hover_exit_effect()
	merchant_unhovered.emit(merchant_id)

func _play_hover_enter_effect():
	"""Play hover enter visual effect"""
	# Scale effect
	var tween = create_tween()
	tween.tween_property(self, "scale", original_scale * hover_scale, 0.1)
	
	# Animation player effect (if available)
	if hover_effect and hover_effect.has_animation("hover_enter"):
		hover_effect.play("hover_enter")
	
	# Change cursor
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _play_hover_exit_effect():
	"""Play hover exit visual effect"""
	# Scale back to normal
	var tween = create_tween()
	tween.tween_property(self, "scale", original_scale, 0.1)
	
	# Animation player effect (if available)
	if hover_effect and hover_effect.has_animation("hover_exit"):
		hover_effect.play("hover_exit")
	
	# Reset cursor
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

# ============================================================================
# MERCHANT INFO
# ============================================================================
func get_merchant_info() -> Dictionary:
	"""Get merchant information for previews"""
	return {
		"id": merchant_id,
		"name": display_name if display_name != "" else merchant_id,
		"portrait": portrait_texture,
		"greeting": greeting,
		"inventory": inventory_tier,
		"has_inventory": inventory_tier != null,
		"item_count": _get_inventory_item_count()
	}

func _get_inventory_item_count() -> int:
	"""Get total item count in inventory"""
	if not inventory_tier or not (inventory_tier is MerchantInventoryTier):
		return 0
	
	var tier = inventory_tier as MerchantInventoryTier
	if tier.has_method("get_total_item_count"):
		return tier.get_total_item_count()
	
	return 0

# ============================================================================
# AVAILABILITY MANAGEMENT
# ============================================================================
func set_interaction_enabled(enabled: bool):
	"""Enable/disable merchant interaction"""
	interaction_enabled = enabled
	
	# Visual feedback
	if enabled:
		modulate = Color.WHITE
		if animated_sprite:
			animated_sprite.modulate = Color.WHITE
	else:
		modulate = Color(0.7, 0.7, 0.7, 0.8)  # Grayed out
		if animated_sprite:
			animated_sprite.modulate = Color(0.7, 0.7, 0.7, 0.8)
	
	# Reset hover effects if disabled while hovered
	if not enabled and is_hovered:
		_play_hover_exit_effect()
		is_hovered = false

func is_interaction_enabled() -> bool:
	"""Check if interaction is enabled"""
	return interaction_enabled

# ============================================================================
# VALIDATION
# ============================================================================
func is_valid_merchant() -> bool:
	"""Check if this merchant is properly configured"""
	if merchant_id == "":
		return false
	
	if not inventory_tier:
		return false
	
	if not (inventory_tier is MerchantInventoryTier):
		return false
	
	var tier = inventory_tier as MerchantInventoryTier
	if not tier.is_valid():
		return false
	
	return true

# ============================================================================
# DEBUG
# ============================================================================
func debug_merchant_info():
	"""Debug merchant configuration"""
	print("=== MERCHANT AREA DEBUG ===")
	print("Merchant ID: %s" % merchant_id)
	print("Display Name: %s" % display_name)
	print("Has Portrait: %s" % ("✅" if portrait_texture else "❌"))
	print("Has Inventory: %s" % ("✅" if inventory_tier else "❌"))
	print("Inventory Valid: %s" % ("✅" if inventory_tier and inventory_tier.is_valid() else "❌"))
	print("Item Count: %d" % _get_inventory_item_count())
	print("Interaction Enabled: %s" % ("✅" if interaction_enabled else "❌"))
	print("Valid Merchant: %s" % ("✅" if is_valid_merchant() else "❌"))
	print("============================")

# ============================================================================
# SCENE HELPERS (For manual setup)
# ============================================================================
func setup_merchant(p_merchant_id: String, p_display_name: String, p_inventory: MerchantInventoryTier):
	"""Programmatically setup merchant (useful for dynamic creation)"""
	merchant_id = p_merchant_id
	display_name = p_display_name
	inventory_tier = p_inventory
	
	_validate_setup()
	print("🏪 Merchant setup complete: %s" % merchant_id)
