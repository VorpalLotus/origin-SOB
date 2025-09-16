# ============================================================================
# STEP 2: SIMPLIFIED STORY MAP CONTROLLER - StoryMapController.gd
# ============================================================================
# Now focused only on map-specific logic
extends Node2D
class_name StoryMapController

# System references (assigned by scene root)
var menu_manager: MenuManager
var dialogue_manager: DialogueManager
var messenger_system: MessengerSystem
var placeholder_manager: PlaceholderManager

# Map-specific components
@export var camera: Camera2D
@export var bounds_rect: Area2D 

# Map state
var is_map_interactive: bool = true

func _ready():
	print("StoryMapController: Initializing map controller...")
	call_deferred("_setup_map_systems")

func _setup_map_systems():
	"""Setup map-specific systems after scene is ready"""
	_connect_to_systems()
	_setup_camera()

func _connect_to_systems():
	"""Connect to system signals"""
	if menu_manager:
		menu_manager.menu_opened.connect(_on_menu_opened)
		menu_manager.menu_closed.connect(_on_menu_closed)
	
	if placeholder_manager:
		placeholder_manager.unit_selected.connect(_on_unit_selected)
	
	if messenger_system:
		messenger_system.messenger_dialogue_started.connect(_on_dialogue_started)
		messenger_system.messenger_dialogue_closed.connect(_on_dialogue_ended)
	
	if dialogue_manager:
		dialogue_manager.dialogue_started.connect(_on_dialogue_started)
		dialogue_manager.dialogue_completed.connect(_on_dialogue_ended)

func _setup_camera():
	"""Setup camera system"""
	if camera:
		camera.enabled = true
		# Add camera movement logic here if needed
		print("StoryMapController: Camera system ready")

func _on_menu_opened(menu_type: MenuManager.MenuType, menu_node: Control):
	"""Handle menu opening - disable map interaction"""
	is_map_interactive = false
	if placeholder_manager:
		placeholder_manager.set_interaction_enabled(false)

func _on_menu_closed(menu_type: MenuManager.MenuType, menu_node: Control):
	"""Handle menu closing - re-enable map if no other menus open"""
	if menu_manager and not menu_manager.is_any_menu_open():
		is_map_interactive = true
		if placeholder_manager:
			placeholder_manager.set_interaction_enabled(true)

func _on_unit_selected(unit_id: String):
	"""Handle unit selection from placeholder manager"""
	if not is_map_interactive:
		return
	
	if dialogue_manager:
		dialogue_manager.start_unit_dialogue(unit_id)

func _on_dialogue_started(resource = null):
	"""Handle dialogue starting"""
	is_map_interactive = false
	if placeholder_manager:
		placeholder_manager.set_interaction_enabled(false)

func _on_dialogue_ended(resource = null):
	"""Handle dialogue ending"""
	is_map_interactive = true
	if placeholder_manager:
		placeholder_manager.set_interaction_enabled(true)

func get_camera() -> Camera2D:
	return camera

func force_close_all():
	"""Force close all systems"""
	if menu_manager:
		menu_manager.close_all_menus()
