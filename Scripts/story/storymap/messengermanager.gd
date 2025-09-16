
# ============================================================================
# STEP 5: FOCUSED MESSENGER SYSTEM - MessengerSystem.gd (Simplified)
# ============================================================================
# Remove the UI creation logic, focus on coordination
extends Node
class_name MessengerSystem

signal messenger_dialogue_started(messenger_id: String)
signal messenger_dialogue_closed()

var menu_manager: MenuManager
@export var messenger_ui: MessengerUI

var registered_messengers: Dictionary = {}
var is_active: bool = false

func _ready():
	print("MessengerSystem: Initializing messenger coordination...")
	call_deferred("_setup_messenger_system")

func _setup_messenger_system():
	"""Setup messenger system"""
	_auto_register_messengers()
	
	if menu_manager and messenger_ui:
		menu_manager.register_menu(MenuManager.MenuType.DIALOGUE, messenger_ui, self)

func _auto_register_messengers():
	"""Find and register messengers"""
	var messengers = get_tree().get_nodes_in_group("story_map_messenger")
	for messenger in messengers:
		if messenger.has_method("get_messenger_id"):
			var messenger_id = messenger.get_messenger_id()
			registered_messengers[messenger_id] = messenger
	
	print("MessengerSystem: Registered %d messengers" % registered_messengers.size())

func start_messenger_interaction(messenger_id: String):
	"""Start messenger interaction"""
	if not menu_manager or not menu_manager.can_open_menu(MenuManager.MenuType.DIALOGUE):
		print("MessengerSystem: Cannot start messenger - higher priority menu open")
		return
	
	if not messenger_id in registered_messengers:
		print("MessengerSystem: Unknown messenger: %s" % messenger_id)
		return
	
	var messenger = registered_messengers[messenger_id]
	if messenger_ui:
		messenger_ui.show_messenger_dialogue(messenger)
	
	is_active = true
	messenger_dialogue_started.emit(messenger_id)

func end_messenger_interaction():
	"""End messenger interaction"""
	if messenger_ui:
		messenger_ui.hide_messenger_dialogue()
	
	is_active = false
	messenger_dialogue_closed.emit()

# ============================================================================
# SETUP INSTRUCTIONS
# ============================================================================

# NEW SCENE STRUCTURE:
# 
# StoryMapScene (Node2D) - Root with StoryMapScene.gd
# ├── MenuManager
# ├── InputHandler
# ├── StoryMapController (Node2D) - Simplified controller
# │   ├── Camera2D
# │   └── CameraBounds
# ├── Systems/ (Node)
# │   ├── DialogueManager
# │   ├── MessengerSystem
# │   └── PlaceholderManager
# └── UI/ (CanvasLayer)
#     ├── DialogueUI
#     └── MessengerUI
#
# MIGRATION STEPS:
# 1. Create new scene with StoryMapScene as root
# 2. Move Camera2D and CameraBounds under simplified StoryMapController
# 3. Create separate nodes for each manager
# 4. Assign all references in Inspector
# 5. Test each system independently
# 6. Remove old monolithic StoryMapController
