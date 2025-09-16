# ============================================================================
# STEP 1: NEW SCENE ROOT - StoryMapScene.gd
# ============================================================================
# Simple scene root that coordinates major systems
extends Node2D
class_name StoryMapScene

# Core systems - assigned in Inspector
@export var menu_manager: MenuManager
@export var unified_ui_manager: UnifiedUIManager
@export var dialogue_manager: DialogueManager
@export var messenger_system: MessengerSystem
@export var placeholder_manager: PlaceholderManager

func _ready():
	# Let the UI manager handle input
	if unified_ui_manager:
		set_process_unhandled_input(true)

func _unhandled_input(event: InputEvent):
	if unified_ui_manager and unified_ui_manager.handle_input_event(event):
		get_viewport().set_input_as_handled()
