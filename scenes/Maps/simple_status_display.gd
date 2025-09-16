# ============================================================================
# SimpleStatusDisplay.gd - Self-contained status effect display
# ============================================================================
extends HBoxContainer
class_name SimpleStatusDisplay

# ============================================================================
# CONFIGURATION
# ============================================================================
@export var icon_size: int = 24
@export var max_icons: int = 8
@export var show_tooltips: bool = true

# ============================================================================
# STATE
# ============================================================================
var status_icons: Dictionary = {}
var tooltip_label: Label

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	if show_tooltips:
		_create_tooltip()


func _create_tooltip():
	"""Create simple tooltip system"""
	tooltip_label = Label.new()
	# Use call_deferred to add child after parent is ready
	get_parent().add_child.call_deferred(tooltip_label)
	tooltip_label.add_theme_color_override("font_color", Color.WHITE)
	tooltip_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	tooltip_label.add_theme_constant_override("shadow_offset_x", 1)
	tooltip_label.add_theme_constant_override("shadow_offset_y", 1)
	tooltip_label.z_index = 1000
	tooltip_label.visible = false

# ============================================================================
# PUBLIC API
# ============================================================================
func add_status_effect(effect_id: String, data: Dictionary):
	"""Add or update a status effect"""
	if status_icons.has(effect_id):
		_update_icon(effect_id, data)
	else:
		_create_icon(effect_id, data)

func remove_status_effect(effect_id: String):
	"""Remove a status effect"""
	if not status_icons.has(effect_id):
		return
		
	var icon = status_icons[effect_id]
	icon.queue_free()
	status_icons.erase(effect_id)

func update_status_effect(effect_id: String, data: Dictionary):
	"""Update existing status effect"""
	if status_icons.has(effect_id):
		_update_icon(effect_id, data)

func clear_all_effects():
	"""Remove all status effects"""
	for effect_id in status_icons.keys():
		remove_status_effect(effect_id)

# ============================================================================
# ICON MANAGEMENT
# ============================================================================
func _create_icon(effect_id: String, data: Dictionary):
	"""Create new status icon"""
	if status_icons.size() >= max_icons:
		return # Too many icons
	
	var icon_container = Control.new()
	add_child(icon_container)
	icon_container.custom_minimum_size = Vector2(icon_size, icon_size)
	
	# Background
	var bg = ColorRect.new()
	icon_container.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = _get_effect_color(data.get("type", "neutral"))
	
	# Icon (placeholder colored square)
	var icon_rect = ColorRect.new()
	icon_container.add_child(icon_rect)
	icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE)
	icon_rect.position = Vector2(2, 2)
	icon_rect.size = Vector2(icon_size - 4, icon_size - 4)
	icon_rect.color = _get_effect_icon_color(effect_id)
	
	# Duration label
	var duration_label = Label.new()
	icon_container.add_child(duration_label)
	duration_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	duration_label.add_theme_font_size_override("font_size", 8)
	duration_label.add_theme_color_override("font_color", Color.WHITE)
	duration_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Stack label  
	var stack_label = Label.new()
	icon_container.add_child(stack_label)
	stack_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	stack_label.add_theme_font_size_override("font_size", 10)
	stack_label.add_theme_color_override("font_color", Color.YELLOW)
	stack_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Store references
	var icon_data = {
		"container": icon_container,
		"bg": bg,
		"icon": icon_rect,
		"duration_label": duration_label,
		"stack_label": stack_label,
		"data": data.duplicate()
	}
	
	status_icons[effect_id] = icon_data
	
	# Setup tooltips if enabled
	if show_tooltips:
		icon_container.mouse_entered.connect(_on_icon_mouse_entered.bind(effect_id))
		icon_container.mouse_exited.connect(_on_icon_mouse_exited)
	
	_update_icon(effect_id, data)

func _update_icon(effect_id: String, data: Dictionary):
	"""Update existing icon with new data"""
	if not status_icons.has(effect_id):
		return
		
	var icon_data = status_icons[effect_id]
	icon_data.data = data.duplicate()
	
	# Update duration
	var duration = data.get("duration", -1)
	if duration > 0:
		icon_data.duration_label.text = str(duration)
		icon_data.duration_label.visible = true
		
		# Color code by urgency
		if duration <= 1:
			icon_data.duration_label.add_theme_color_override("font_color", Color.RED)
		elif duration <= 3:
			icon_data.duration_label.add_theme_color_override("font_color", Color.ORANGE)
		else:
			icon_data.duration_label.add_theme_color_override("font_color", Color.WHITE)
	else:
		icon_data.duration_label.visible = false
	
	# Update stacks
	var stacks = data.get("stacks", 1)
	if stacks > 1:
		icon_data.stack_label.text = str(stacks)
		icon_data.stack_label.visible = true
	else:
		icon_data.stack_label.visible = false
	
	# Update colors based on type
	icon_data.bg.color = _get_effect_color(data.get("type", "neutral"))
	
	# Pulse animation for updates
	_pulse_icon(icon_data.container)

# ============================================================================
# VISUAL HELPERS
# ============================================================================
func _get_effect_color(effect_type: String) -> Color:
	"""Get background color for effect type"""
	match effect_type:
		"buff":
			return Color.GREEN * 0.3
		"debuff":
			return Color.RED * 0.3
		"neutral":
			return Color.BLUE * 0.3
		_:
			return Color.GRAY * 0.3

func _get_effect_icon_color(effect_id: String) -> Color:
	"""Get icon color based on effect ID (simple hash-based coloring)"""
	var hash = effect_id.hash()
	var r = (hash & 0xFF) / 255.0
	var g = ((hash >> 8) & 0xFF) / 255.0  
	var b = ((hash >> 16) & 0xFF) / 255.0
	return Color(r, g, b).lightened(0.3)

func _pulse_icon(container: Control):
	"""Simple pulse animation"""
	var tween = create_tween()
	tween.tween_property(container, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(container, "scale", Vector2.ONE, 0.1)

# ============================================================================
# TOOLTIP SYSTEM
# ============================================================================
func _on_icon_mouse_entered(effect_id: String):
	"""Show tooltip for effect"""
	if not show_tooltips or not tooltip_label:
		return
		
	if not status_icons.has(effect_id):
		return
		
	var data = status_icons[effect_id].data
	var tooltip_text = _generate_tooltip_text(effect_id, data)
	
	tooltip_label.text = tooltip_text
	tooltip_label.global_position = get_global_mouse_position() + Vector2(10, 10)
	tooltip_label.visible = true

func _on_icon_mouse_exited():
	"""Hide tooltip"""
	if tooltip_label:
		tooltip_label.visible = false

func _generate_tooltip_text(effect_id: String, data: Dictionary) -> String:
	"""Generate tooltip text"""
	var text = ""
	
	var name = data.get("name", effect_id.capitalize())
	var type = data.get("type", "effect").capitalize()
	text += "%s (%s)\n" % [name, type]
	
	var description = data.get("description", "")
	if not description.is_empty():
		text += description + "\n"
	
	var duration = data.get("duration", -1)
	if duration > 0:
		text += "Duration: %d turns\n" % duration
	elif duration == -1:
		text += "Permanent\n"
	
	var stacks = data.get("stacks", 1)
	if stacks > 1:
		text += "Stacks: %d" % stacks
	
	return text.strip_edges()

# ============================================================================
# UTILITY
# ============================================================================
func get_effect_count() -> int:
	"""Get number of active effects"""
	return status_icons.size()

func has_effect(effect_id: String) -> bool:
	"""Check if effect is active"""
	return status_icons.has(effect_id)

func get_effect_data(effect_id: String) -> Dictionary:
	"""Get data for specific effect"""
	if status_icons.has(effect_id):
		return status_icons[effect_id].data.duplicate()
	return {}
