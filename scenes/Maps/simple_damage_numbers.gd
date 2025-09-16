# ============================================================================
# SimpleDamageNumbers.gd - Self-contained damage number system
# ============================================================================
extends Node2D
class_name SimpleDamageNumbers

# ============================================================================
# CONFIGURATION
# ============================================================================
@export var damage_color: Color = Color.RED
@export var healing_color: Color = Color.GREEN
@export var critical_color: Color = Color.YELLOW
@export var miss_color: Color = Color.GRAY

@export var base_font_size: int = 24
@export var critical_font_size: int = 32

@export var float_height: float = 80.0
@export var float_duration: float = 1.5

# ============================================================================
# PUBLIC API
# ============================================================================
func show_damage(amount: int, world_pos: Vector2, is_critical: bool = false):
	"""Show damage number at world position"""
	var label = _create_floating_label(str(amount), world_pos)
	
	if is_critical:
		label.add_theme_color_override("font_color", critical_color)
		label.add_theme_font_size_override("font_size", critical_font_size)
	else:
		label.add_theme_color_override("font_color", damage_color)  
		label.add_theme_font_size_override("font_size", base_font_size)
	
	_animate_label(label)

func show_healing(amount: int, world_pos: Vector2, is_critical: bool = false):
	"""Show healing number at world position"""
	var label = _create_floating_label("+" + str(amount), world_pos)
	
	if is_critical:
		label.add_theme_color_override("font_color", healing_color.lightened(0.3))
		label.add_theme_font_size_override("font_size", critical_font_size)
	else:
		label.add_theme_color_override("font_color", healing_color)
		label.add_theme_font_size_override("font_size", base_font_size)
	
	_animate_label(label)

func show_miss(world_pos: Vector2):
	"""Show miss indicator"""
	var label = _create_floating_label("MISS", world_pos)
	label.add_theme_color_override("font_color", miss_color)
	label.add_theme_font_size_override("font_size", base_font_size)
	_animate_label(label)

func show_text(text: String, world_pos: Vector2, color: Color = Color.WHITE):
	"""Show custom text"""
	var label = _create_floating_label(text, world_pos)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", base_font_size)
	_animate_label(label)

# ============================================================================
# INTERNAL METHODS
# ============================================================================
func _create_floating_label(text: String, world_pos: Vector2) -> Label:
	"""Create a floating label"""
	var label = Label.new()
	add_child(label)
	
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Position with random offset
	var offset = Vector2(randf_range(-20, 20), randf_range(-10, 10))
	label.global_position = world_pos + offset
	
	# Shadow effect
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	
	# Start invisible
	label.modulate.a = 0.0
	
	# Ensure it's on top
	label.z_index = 100
	
	return label

func _animate_label(label: Label):
	"""Animate the floating label"""
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Fade in quickly
	tween.tween_property(label, "modulate:a", 1.0, 0.2)
	
	# Float upward
	var start_pos = label.global_position
	var end_pos = start_pos + Vector2(0, -float_height)
	tween.tween_property(label, "global_position", end_pos, float_duration)
	
	# Scale bounce
	tween.tween_property(label, "scale", Vector2(1.2, 1.2), 0.3)
	tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.2).set_delay(0.3)
	
	# Fade out at the end
	tween.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(float_duration - 0.5)
	
	# Clean up when done
	tween.tween_callback(label.queue_free).set_delay(float_duration)

# ============================================================================
# STATIC HELPERS
# ============================================================================
static func create_damage_numbers_node() -> SimpleDamageNumbers:
	"""Factory method to create damage numbers node"""
	return SimpleDamageNumbers.new()
