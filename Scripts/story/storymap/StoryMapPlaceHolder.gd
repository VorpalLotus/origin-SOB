# ============================================================================
# UNIT STORY MAP PLACEHOLDER - Simplified for EventBus + Scene UI
# ============================================================================
extends Area2D
class_name UnitStoryMapPlaceholder

# ============================================================================
# DIRECT RESOURCE REFERENCE
# ============================================================================
@export_group("Dialogue Setup")
@export var unit_dialogue_resource: UnitDialogueResource
@export var fallback_unit_id: String = ""

@export_group("Context Menu Setup")
@export var show_context_menu_on_click: bool = true

# ============================================================================
# UI ELEMENTS
# ============================================================================
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hover_effect: AnimationPlayer = $HoverEffect

# ============================================================================
# STATE
# ============================================================================
var is_highlighted: bool = false

# ============================================================================
# SIGNALS - Keep for backwards compatibility
# ============================================================================
signal unit_placeholder_selected(dialogue_resource: UnitDialogueResource)
signal unit_placeholder_hovered(placeholder: UnitStoryMapPlaceholder)
signal unit_placeholder_unhovered(placeholder: UnitStoryMapPlaceholder)
signal unit_availability_check_requested(placeholder: UnitStoryMapPlaceholder)

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	add_to_group("unit_story_map_placeholder")
	_validate_setup()
	_setup_input_handling()
	call_deferred("_request_availability_check")

func _validate_setup():
	"""Validate setup"""
	if not unit_dialogue_resource:
		if not fallback_unit_id.is_empty():
			print("Unit placeholder %s has no dialogue resource, using fallback ID: %s" % [name, fallback_unit_id])
		else:
			print("Unit placeholder %s has no dialogue resource or fallback ID!" % name)
			return
	
	if unit_dialogue_resource and not unit_dialogue_resource.is_valid():
		print("Unit placeholder %s has invalid dialogue resource!" % name)
		return
	
	var unit_name = get_unit_name()
	print("Unit placeholder ready: %s (Context menu: %s)" % [unit_name, show_context_menu_on_click])

func _setup_input_handling():
	"""Setup mouse input"""
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	input_event.connect(_on_input_event)

func _request_availability_check():
	"""Request availability check from parent scene"""
	await get_tree().process_frame
	unit_availability_check_requested.emit(self)

# ============================================================================
# AVAILABILITY VALIDATION
# ============================================================================
func is_available() -> bool:
	"""Check if unit is available for dialogue"""
	if not has_valid_dialogue_data():
		return false
	return _validate_unit_availability()

func has_valid_dialogue_data() -> bool:
	"""Check if we have valid dialogue data"""
	return unit_dialogue_resource != null and unit_dialogue_resource.is_valid()

func _validate_unit_availability() -> bool:
	"""Validate unit availability through army manager"""
	var unit_id = get_unit_id()
	if unit_id.is_empty():
		return false
	
	var army_manager = _find_army_manager()
	if not army_manager:
		print("No army manager found, assuming unit %s available" % unit_id)
		return true
	
	if not army_manager.has_method("has_unit"):
		print("Army manager missing has_unit method")
		return true
	
	var has_unit = army_manager.has_unit(unit_id)
	if not has_unit:
		return false
	
	if army_manager.has_method("is_unit_alive"):
		return army_manager.is_unit_alive(unit_id)
	
	return true

func _find_army_manager() -> Node:
	"""Find army manager in various ways"""
	var army_manager = get_tree().get_first_node_in_group("army_manager")
	if army_manager:
		return army_manager
	
	army_manager = get_node_or_null("/root/ArmyManager")
	if army_manager:
		return army_manager
	
	return null

# ============================================================================
# EXTERNAL CONTROL
# ============================================================================
func set_enabled(enabled: bool):
	"""Enable/disable this placeholder"""
	visible = enabled
	collision_shape.disabled = not enabled
	
	if not enabled:
		is_highlighted = false
	
	_update_visuals()

# ============================================================================
# VISUAL MANAGEMENT
# ============================================================================
func _update_visuals():
	"""Update visual state"""
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	
	var sprite_frames = animated_sprite.sprite_frames
	
	if is_highlighted:
		if sprite_frames.has_animation("hover_in"):
			animated_sprite.play("hover_in")
		elif sprite_frames.has_animation("hover"):
			animated_sprite.play("hover")
		elif sprite_frames.has_animation("idle"):
			animated_sprite.play("idle")
	else:
		if sprite_frames.has_animation("hover_out"):
			animated_sprite.play("hover_out")
		elif sprite_frames.has_animation("idle"):
			animated_sprite.play("idle")

func set_highlighted(highlighted: bool):
	"""Set highlight state"""
	is_highlighted = highlighted
	_update_visuals()
	
	if hover_effect:
		if highlighted and hover_effect.has_animation("hover_in"):
			hover_effect.play("hover_in")
		elif not highlighted and hover_effect.has_animation("hover_out"):
			hover_effect.play("hover_out")

# ============================================================================
# INPUT HANDLING - Simplified EventBus only
# ============================================================================
func _on_mouse_entered():
	"""Handle mouse enter"""
	if visible:
		set_highlighted(true)
		unit_placeholder_hovered.emit(self)

func _on_mouse_exited():
	"""Handle mouse exit"""
	set_highlighted(false)
	unit_placeholder_unhovered.emit(self)

func _on_input_event(viewport: Node, event: InputEvent, shape_idx: int):
	"""Handle click - EventBus only"""
	if event is InputEventMouseButton and event.pressed:
		if not visible or not has_valid_dialogue_data():
			return
		
		var unit_name = get_unit_name()
		var unit_id = get_unit_id()
		
		if event.button_index == MOUSE_BUTTON_LEFT:
			print("Unit clicked: %s" % unit_name)
			
			if show_context_menu_on_click:
				# Always use EventBus for context menu
				EventBus.unit_context_menu_requested.emit(unit_id)
			else:
				# Direct dialogue through EventBus
				_start_dialogue_via_eventbus()


# ============================================================================
# MENU ACTIONS - All through EventBus
# ============================================================================
func _start_dialogue_via_eventbus():
	"""Start dialogue using EventBus"""
	if not has_valid_dialogue_data():
		return
	
	# Prepare dialogue data for UnifiedUIManager
	var dialogue_data = {
		"character_info": {
			"Character name": unit_dialogue_resource.character_name,
			"portrait_resource": unit_dialogue_resource.character_portrait,
			"emotion": "neutral"
		},
		"dialogue_resource": unit_dialogue_resource
	}
	
	# Use EventBus to request dialogue
	EventBus.dialogue_requested.emit(dialogue_data)

# ============================================================================
# DIRECT ACTION METHODS - Updated to use EventBus
# ============================================================================
func start_dialogue_directly():
	"""Start dialogue directly using EventBus"""
	_start_dialogue_via_eventbus()

func open_equipment_directly():
	"""Open equipment directly using EventBus"""
	var unit_id = get_unit_id()
	if unit_id.is_empty():
		return
	
	EventBus.equipment_requested.emit(unit_id)

func open_army_roster():
	"""Open army roster using EventBus"""
	EventBus.army_roster_requested.emit()

# ============================================================================
# CONTEXT MENU OPTIONS - Can be called by context menu
# ============================================================================
func get_available_actions() -> Array[Dictionary]:
	"""Get available actions for context menu"""
	var actions = []
	
	# Always available: Talk
	actions.append({
		"id": "dialogue",
		"text": "Talk",
		"icon": null,
		"action": start_dialogue_directly
	})
	
	# Equipment menu
	actions.append({
		"id": "equipment", 
		"text": "Equipment",
		"icon": null,
		"action": open_equipment_directly
	})
	
	# Army roster
	actions.append({
		"id": "roster",
		"text": "Army Roster", 
		"icon": null,
		"action": open_army_roster
	})
	
	return actions

# ============================================================================
# PUBLIC API
# ============================================================================
func get_unit_id() -> String:
	"""Get the unit ID"""
	if unit_dialogue_resource:
		return unit_dialogue_resource.dialogue_id
	return fallback_unit_id

func get_unit_name() -> String:
	"""Get the unit display name"""
	if unit_dialogue_resource:
		return unit_dialogue_resource.character_name
	return fallback_unit_id.replace("_", " ").capitalize()

func get_unit_info() -> Dictionary:
	"""Get basic unit info for UI"""
	return {
		"id": get_unit_id(),
		"name": get_unit_name(),
		"enabled": visible,
		"has_dialogue": has_valid_dialogue_data(),
		"context_menu_enabled": show_context_menu_on_click,
		"available_actions": get_available_actions()
	}

func get_dialogue_resource() -> UnitDialogueResource:
	"""Get the dialogue resource directly"""
	return unit_dialogue_resource

# ============================================================================
# CONFIGURATION METHODS
# ============================================================================
func enable_context_menu(enabled: bool):
	"""Enable/disable context menu at runtime"""
	show_context_menu_on_click = enabled
	print("Unit %s: Context menu %s" % [get_unit_name(), "enabled" if enabled else "disabled"])

# ============================================================================
# EDITOR HELPERS
# ============================================================================
func _get_configuration_warnings():
	"""Show warnings in editor if setup is incorrect"""
	var warnings = []
	
	if not unit_dialogue_resource and fallback_unit_id.is_empty():
		warnings.append("Unit placeholder needs either a UnitDialogueResource or a fallback_unit_id")
	
	if unit_dialogue_resource and not unit_dialogue_resource.is_valid():
		warnings.append("UnitDialogueResource is not valid")
	
	if not animated_sprite:
		warnings.append("Missing AnimatedSprite2D child node")
	
	if not collision_shape:
		warnings.append("Missing CollisionShape2D child node")
	
	return warnings
