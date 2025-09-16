#
## EquipmentMenuOpener.gd
## Attach this script to any node that should handle opening the Equipment Menu
## This version integrates with InputHandlerNode system
#
#extends Node
#
## Reference to the Army Equipment Menu scene
#@export var army_equipment_menu_scene: PackedScene
#@onready var army_equipment_menu_instance: Control = null
#
## Input handler reference
#var input_handler: InputHandlerNode = null
#
## Alternative: Load the scene from path
#const ARMY_EQUIPMENT_MENU_PATH = "res://UI/Menus/ArmyEquipmentMenu.tscn"
#
#func _ready():
	#"""Initialize the menu opener"""
	## Find the InputHandlerNode in the scene
	#input_handler = InputHandlerNode.find_in_scene(self)
	#if not input_handler:
		#print("❌ No InputHandlerNode found in scene! Equipment menu won't open.")
		#return
	#
	## Register with the input handler with medium priority
	#input_handler.register_input_consumer(self, 50)
	#
	## If no scene is assigned in inspector, try to load from path
	#if not army_equipment_menu_scene:
		#army_equipment_menu_scene = load(ARMY_EQUIPMENT_MENU_PATH)
	#
	#print("✅ Equipment Menu Opener ready. Press 'E' to open Army Equipment Menu.")
#
#func _exit_tree():
	#"""Clean up when exiting"""
	#if input_handler and is_instance_valid(input_handler):
		#input_handler.unregister_input_consumer(self)
#
## ============================================================================
## INPUT HANDLER INTEGRATION
## ============================================================================
#
#func get_input_priority_for_state(state: InputHandlerNode.InputState) -> int:
	#"""Return input priority for different states"""
	#match state:
		#InputHandlerNode.InputState.NORMAL:
			#return 50  # Medium priority in normal gameplay
		#InputHandlerNode.InputState.MENU_OPEN:
			## Only handle input if it's OUR menu that's open
			#if army_equipment_menu_instance and is_instance_valid(army_equipment_menu_instance):
				#return 100  # High priority when our menu is open
			#else:
				#return 0  # Don't handle input if other menus are open
		#_:
			#return 0  # Don't handle input in other states
#
#func handle_input_event(event: InputEvent) -> bool:
	#"""Handle input events from the InputHandlerNode"""
	#if not event is InputEventKey or not event.pressed:
		#return false
	#
	## Handle E key for equipment menu
	#if event.keycode == KEY_E:
		#toggle_equipment_menu()
		#return true
	#
	## Handle C key for character menu (mentioned in your comment)
	#if event.keycode == KEY_C:
		#open_character_menu()
		#return true
	#
	## Handle Escape key to close menu if it's open
	#if event.keycode == KEY_ESCAPE:
		#if army_equipment_menu_instance and is_instance_valid(army_equipment_menu_instance):
			#close_equipment_menu()
			#return true
	#
	#return false
#
#func on_input_state_changed(old_state: InputHandlerNode.InputState, new_state: InputHandlerNode.InputState):
	#"""Called when input state changes"""
	## You can add logic here if you need to react to state changes
	#pass
#
## ============================================================================
## MENU MANAGEMENT
## ============================================================================
#
#func toggle_equipment_menu():
	#"""Toggle the Army Equipment Menu on/off"""
	#if army_equipment_menu_instance and is_instance_valid(army_equipment_menu_instance):
		## Menu is open, close it
		#close_equipment_menu()
	#else:
		## Menu is closed, open it
		#open_equipment_menu()
#
#func open_equipment_menu():
	#"""Open the Army Equipment Menu"""
	#if not army_equipment_menu_scene:
		#print("❌ Army Equipment Menu scene not found!")
		#return
	#
	#if army_equipment_menu_instance and is_instance_valid(army_equipment_menu_instance):
		#print("⚠️ Equipment menu is already open!")
		#return
	#
	## Create instance of the menu
	#army_equipment_menu_instance = army_equipment_menu_scene.instantiate()
	#
	## Add to scene tree (add as child of current scene root or UI layer)
	#get_tree().current_scene.add_child(army_equipment_menu_instance)
	#
	## Connect the close button if it exists
	#var close_button = army_equipment_menu_instance.get_node_or_null("VBoxContainer/HeaderContainer/CloseButton")
	#if close_button:
		#close_button.pressed.connect(close_equipment_menu)
	#
	## Notify input handler that a menu is open
	#if input_handler:
		#input_handler.menu_opened("Equipment Menu")
	#
	#print("✅ Army Equipment Menu opened")
#
#func close_equipment_menu():
	#"""Close the Army Equipment Menu"""
	#if army_equipment_menu_instance and is_instance_valid(army_equipment_menu_instance):
		#army_equipment_menu_instance.queue_free()
		#army_equipment_menu_instance = null
		#
		## Notify input handler that menu is closed
		#if input_handler:
			#input_handler.menu_closed("Equipment Menu")
		#
		#print("✅ Army Equipment Menu closed")
#
#func open_character_menu():
	#"""Open character menu (C key) - placeholder for your implementation"""
	## TODO: Implement character menu opening
	#print("🔧 Character menu not implemented yet (C key pressed)")
	## You can add your character menu logic here similar to equipment menu
#
## ============================================================================
## ALTERNATIVE INPUT MAP APPROACH
## ============================================================================
#
## If you prefer using Input Map instead of direct key checking:
#func handle_input_event_with_input_map(event: InputEvent) -> bool:
	#"""Alternative input handling using Input Map actions"""
	#if Input.is_action_just_pressed("open_equipment_menu"):
		#toggle_equipment_menu()
		#return true
	#
	#if Input.is_action_just_pressed("open_character_menu"):
		#open_character_menu()
		#return true
	#
	#if Input.is_action_just_pressed("ui_cancel") and army_equipment_menu_instance:
		#close_equipment_menu()
		#return true
	#
	#return false
#
## To use Input Map approach:
## 1. Go to Project → Project Settings → Input Map
## 2. Add actions: "open_equipment_menu", "open_character_menu"
## 3. Assign keys: E for equipment, C for character
## 4. Replace handle_input_event() with handle_input_event_with_input_map()
#
## ============================================================================
## PRIORITY EXPLANATION
## ============================================================================
## Priority 50 in NORMAL state: Medium priority for gameplay input
## Priority 100 in MENU_OPEN state: High priority when our menu is open
## Priority 0 in other states: Don't interfere with dialogue, target selection, etc.
## 
## This ensures:
## - E/C keys work during normal gameplay
## - Escape key works when our menu is open
## - Other systems (dialogue, etc.) can take precedence when needed
