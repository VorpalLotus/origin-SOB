## ============================================================================
## EQUIPMENT MENU MANAGER - Fixed Implementation
## ============================================================================
## Handles all equipment menu operations and coordinates between UI and business logic
## Integrates with: EventBus, InputHandlerNode, MenuManager, UnitEquipmentCoordinator
## ============================================================================
#
#extends Node
#class_name EquipmentMenuManager
#
## ============================================================================
## EXPORTED PROPERTIES - Set in Inspector
## ============================================================================
#@export var army_equipment_menu_scene: PackedScene
#@export var unit_equipment_menu_scene: PackedScene
#
## ============================================================================
## DEPENDENCIES - Found automatically
## ============================================================================
#var menu_manager: MenuManager
#var equipment_coordinator: UnitEquipmentCoordinator
#var army_manager: Node
#var army_inventory: Node
#var input_handler: InputHandlerNode
#
## ============================================================================
## MENU INSTANCES
## ============================================================================
#var army_equipment_menu_instance: Control
#var unit_equipment_menu_instance: Control
#
## ============================================================================
## STATE TRACKING
## ============================================================================
#var is_army_menu_open: bool = false
#var is_unit_menu_open: bool = false
#var current_unit_id: String = ""
#
## Alternative paths if scenes not assigned in inspector
#const ARMY_EQUIPMENT_MENU_PATH = "res://UI/Menus/ArmyEquipmentMenu.tscn"
#const UNIT_EQUIPMENT_MENU_PATH = "res://UI/Menus/UnitEquipmentMenu.tscn"
#
## ============================================================================
## SIGNALS
## ============================================================================
#signal army_equipment_menu_opened()
#signal army_equipment_menu_closed()
#signal unit_equipment_menu_opened(unit_id: String)
#signal unit_equipment_menu_closed()
#
## ============================================================================
## INITIALIZATION
## ============================================================================
#func _ready():
	#"""Initialize the equipment menu manager"""
	#_find_dependencies()
	#_load_scenes()
	#_setup_input_handling()
	#_connect_signals()
	#print("✅ EquipmentMenuManager: Initialized")
#
#func _find_dependencies():
	#"""Find all required dependencies"""
	## Find MenuManager
	#menu_manager = get_node_or_null("/root/MenuManager")
	#if not menu_manager:
		#menu_manager = get_tree().get_first_node_in_group("menu_manager")
	#
	## Find UnitEquipmentCoordinator
	#equipment_coordinator = get_node_or_null("/root/UnitEquipmentCoordinator")
	#if not equipment_coordinator:
		#equipment_coordinator = get_tree().get_first_node_in_group("equipment_coordinator")
	#
	## Find ArmyManager
	#army_manager = get_node_or_null("/root/ArmyManager")
	#
	## Find ArmyInventory
	#army_inventory = get_node_or_null("/root/ArmyInventory")
	#
	## Find InputHandlerNode
	#input_handler = InputHandlerNode.find_in_scene(self)
	#
	## Report status
	#print("EquipmentMenuManager Dependencies:")
	#print("  MenuManager: %s" % ("✅" if menu_manager else "❌"))
	#print("  EquipmentCoordinator: %s" % ("✅" if equipment_coordinator else "❌"))
	#print("  ArmyManager: %s" % ("✅" if army_manager else "❌"))
	#print("  ArmyInventory: %s" % ("✅" if army_inventory else "❌"))
	#print("  InputHandler: %s" % ("✅" if input_handler else "❌"))
#
#func _load_scenes():
	#"""Load menu scenes if not assigned in inspector"""
	#if not army_equipment_menu_scene:
		#if ResourceLoader.exists(ARMY_EQUIPMENT_MENU_PATH):
			#army_equipment_menu_scene = load(ARMY_EQUIPMENT_MENU_PATH)
		#else:
			#print("❌ Could not load ArmyEquipmentMenu from %s" % ARMY_EQUIPMENT_MENU_PATH)
	#
	#if not unit_equipment_menu_scene:
		#if ResourceLoader.exists(UNIT_EQUIPMENT_MENU_PATH):
			#unit_equipment_menu_scene = load(UNIT_EQUIPMENT_MENU_PATH)
		#else:
			#print("⚠️ UnitEquipmentMenu scene not found at %s" % UNIT_EQUIPMENT_MENU_PATH)
#
#func _setup_input_handling():
	#"""Setup input handling with InputHandlerNode"""
	#if input_handler:
		#input_handler.register_input_consumer(self, 60)  # Higher priority for menu management
#
#func _connect_signals():
	#"""Connect to EventBus and other signals"""
	## EventBus signals - check if signals exist before connecting
	#if EventBus.has_signal("equipment_requested") and not EventBus.equipment_requested.is_connected(open_unit_equipment_menu):
		#EventBus.equipment_requested.connect(open_unit_equipment_menu)
	#
	#if EventBus.has_signal("army_equipment_requested") and not EventBus.army_equipment_requested.is_connected(open_army_equipment_menu):
		#EventBus.army_equipment_requested.connect(open_army_equipment_menu)
	#
	## Equipment coordinator signals
	#if equipment_coordinator:
		#if equipment_coordinator.has_signal("equipment_changed") and not equipment_coordinator.equipment_changed.is_connected(_on_equipment_changed):
			#equipment_coordinator.equipment_changed.connect(_on_equipment_changed)
		#if equipment_coordinator.has_signal("equipment_operation_failed") and not equipment_coordinator.equipment_operation_failed.is_connected(_on_operation_failed):
			#equipment_coordinator.equipment_operation_failed.connect(_on_operation_failed)
#
#func _exit_tree():
	#"""Cleanup when exiting"""
	## Properly clean up menu instances
	#close_all_menus()
	#
	## Disconnect from EventBus
	#if EventBus.has_signal("equipment_requested") and EventBus.equipment_requested.is_connected(open_unit_equipment_menu):
		#EventBus.equipment_requested.disconnect(open_unit_equipment_menu)
	#
	#if EventBus.has_signal("army_equipment_requested") and EventBus.army_equipment_requested.is_connected(open_army_equipment_menu):
		#EventBus.army_equipment_requested.disconnect(open_army_equipment_menu)
	#
	## Unregister from input handler
	#if input_handler and is_instance_valid(input_handler):
		#input_handler.unregister_input_consumer(self)
#
## ============================================================================
## INPUT HANDLER INTEGRATION
## ============================================================================
#func get_input_priority_for_state(state: InputHandlerNode.InputState) -> int:
	#"""Return input priority based on current state"""
	#match state:
		#InputHandlerNode.InputState.NORMAL:
			#return 60  # High priority for menu hotkeys
		#InputHandlerNode.InputState.MENU_OPEN:
			#if is_army_menu_open or is_unit_menu_open:
				#return 100  # Highest priority when our menus are open
			#else:
				#return 0  # Don't interfere with other menus
		#_:
			#return 0
#
#func handle_input_event(event: InputEvent) -> bool:
	#"""Handle input events"""
	#if not event is InputEventKey or not event.pressed:
		#return false
	#
	#var key_event = event as InputEventKey
	#
	#match key_event.keycode:
		#KEY_E:
			#if is_army_menu_open:
				#close_army_equipment_menu()
			#else:
				#open_army_equipment_menu()
			#return true
		#
		#KEY_ESCAPE:
			#if is_army_menu_open:
				#close_army_equipment_menu()
				#return true
			#elif is_unit_menu_open:
				#close_unit_equipment_menu()
				#return true
	#
	#return false
#
## ============================================================================
## ARMY EQUIPMENT MENU MANAGEMENT
## ============================================================================
#func open_army_equipment_menu() -> bool:
	#"""Open the army equipment menu"""
	#if is_army_menu_open:
		#print("⚠️ Army equipment menu is already open")
		#return false
	#
	#if not army_equipment_menu_scene:
		#print("❌ Army equipment menu scene not loaded")
		#return false
	#
	## Check with MenuManager if available
	#if menu_manager and not menu_manager.can_open_menu(MenuManager.MenuType.EQUIPMENT_ARMY):
		#print("❌ MenuManager blocked army equipment menu opening")
		#return false
	#
	## Close unit menu if open
	#if is_unit_menu_open:
		#close_unit_equipment_menu()
	#
	## Create menu instance
	#army_equipment_menu_instance = army_equipment_menu_scene.instantiate()
	#if not army_equipment_menu_instance:
		#print("❌ Failed to instantiate army equipment menu")
		#return false
	#
	## Add to scene tree
	#get_tree().current_scene.add_child(army_equipment_menu_instance)
	#
	## Setup the menu if it has setup methods
	#if army_equipment_menu_instance.has_method("setup_dependencies"):
		#army_equipment_menu_instance.setup_dependencies(army_manager, army_inventory, equipment_coordinator)
	#
	## Connect menu signals
	#_connect_army_menu_signals()
	#
	## Update state
	#is_army_menu_open = true
	#
	## Notify MenuManager
	#if menu_manager:
		#menu_manager.open_menu(MenuManager.MenuType.EQUIPMENT_ARMY)
	#
	## Notify InputHandler
	#if input_handler:
		#input_handler.menu_opened("Army Equipment")
	#
	## Emit signal
	#army_equipment_menu_opened.emit()
	#
	#print("✅ Army equipment menu opened")
	#return true
#
#func close_army_equipment_menu():
	#"""Close the army equipment menu"""
	#if not is_army_menu_open:
		#return
	#
	## Disconnect signals first
	#if army_equipment_menu_instance:
		#_disconnect_army_menu_signals()
		#
		## Remove from scene
		#army_equipment_menu_instance.queue_free()
		#army_equipment_menu_instance = null
	#
	## Update state
	#is_army_menu_open = false
	#
	## Notify MenuManager
	#if menu_manager:
		#menu_manager.close_menu(MenuManager.MenuType.EQUIPMENT_ARMY)
	#
	## Notify InputHandler
	#if input_handler:
		#input_handler.menu_closed("Army Equipment")
	#
	## Emit signal
	#army_equipment_menu_closed.emit()
	#
	#print("✅ Army equipment menu closed")
#
#func toggle_army_equipment_menu():
	#"""Toggle the army equipment menu"""
	#if is_army_menu_open:
		#close_army_equipment_menu()
	#else:
		#open_army_equipment_menu()
#
## ============================================================================
## UNIT EQUIPMENT MENU MANAGEMENT
## ============================================================================
#func open_unit_equipment_menu(unit_id: String) -> bool:
	#"""Open equipment menu for a specific unit"""
	#if not unit_id or unit_id.is_empty():
		#print("❌ Invalid unit_id for equipment menu")
		#return false
	#
	#if is_unit_menu_open and current_unit_id == unit_id:
		#print("⚠️ Unit equipment menu already open for %s" % unit_id)
		#return false
	#
	## Validate unit exists
	#if army_manager and army_manager.has_method("has_unit") and not army_manager.has_unit(unit_id):
		#print("❌ Unit %s not found in army" % unit_id)
		#return false
	#
	#if not unit_equipment_menu_scene:
		#print("⚠️ Unit equipment menu scene not available, opening army menu instead")
		#return open_army_equipment_menu()
	#
	## Check with MenuManager
	#if menu_manager and not menu_manager.can_open_menu(MenuManager.MenuType.EQUIPMENT_UNIT):
		#print("❌ MenuManager blocked unit equipment menu opening")
		#return false
	#
	## Close existing menus
	#close_all_menus()
	#
	## Create menu instance
	#unit_equipment_menu_instance = unit_equipment_menu_scene.instantiate()
	#if not unit_equipment_menu_instance:
		#print("❌ Failed to instantiate unit equipment menu")
		#return false
	#
	## Add to scene tree
	#get_tree().current_scene.add_child(unit_equipment_menu_instance)
	#
	## Setup for specific unit
	#if unit_equipment_menu_instance.has_method("setup_for_unit"):
		#unit_equipment_menu_instance.setup_for_unit(unit_id, army_manager, army_inventory, equipment_coordinator)
	#
	## Connect signals
	#_connect_unit_menu_signals()
	#
	## Update state
	#is_unit_menu_open = true
	#current_unit_id = unit_id
	#
	## Notify systems
	#if menu_manager:
		#menu_manager.open_menu(MenuManager.MenuType.EQUIPMENT_UNIT)
	#
	#if input_handler:
		#input_handler.menu_opened("Unit Equipment")
	#
	## Emit signal
	#unit_equipment_menu_opened.emit(unit_id)
	#
	#print("✅ Unit equipment menu opened for %s" % unit_id)
	#return true
#
#func close_unit_equipment_menu():
	#"""Close the unit equipment menu"""
	#if not is_unit_menu_open:
		#return
	#
	## Store unit ID before clearing
	#var closed_unit_id = current_unit_id
	#
	## Disconnect signals first
	#if unit_equipment_menu_instance:
		#_disconnect_unit_menu_signals()
		#
		## Remove from scene
		#unit_equipment_menu_instance.queue_free()
		#unit_equipment_menu_instance = null
	#
	## Update state
	#is_unit_menu_open = false
	#current_unit_id = ""
	#
	## Notify systems
	#if menu_manager:
		#menu_manager.close_menu(MenuManager.MenuType.EQUIPMENT_UNIT)
	#
	#if input_handler:
		#input_handler.menu_closed("Unit Equipment")
	#
	## Emit signal
	#unit_equipment_menu_closed.emit()
	#
	#print("✅ Unit equipment menu closed for %s" % closed_unit_id)
#
## ============================================================================
## MENU SIGNAL MANAGEMENT
## ============================================================================
#func _connect_army_menu_signals():
	#"""Connect signals for army equipment menu"""
	#if not army_equipment_menu_instance:
		#return
	#
	## Connect close button if it exists
	#var close_button = army_equipment_menu_instance.get_node_or_null("VBoxContainer/HeaderContainer/CloseButton")
	#if close_button and close_button.has_signal("pressed") and not close_button.pressed.is_connected(close_army_equipment_menu):
		#close_button.pressed.connect(close_army_equipment_menu)
	#
	## Connect menu-specific signals
	#if army_equipment_menu_instance.has_signal("menu_closed") and not army_equipment_menu_instance.menu_closed.is_connected(close_army_equipment_menu):
		#army_equipment_menu_instance.menu_closed.connect(close_army_equipment_menu)
	#
	#if army_equipment_menu_instance.has_signal("unit_equipment_requested") and not army_equipment_menu_instance.unit_equipment_requested.is_connected(open_unit_equipment_menu):
		#army_equipment_menu_instance.unit_equipment_requested.connect(open_unit_equipment_menu)
#
#func _disconnect_army_menu_signals():
	#"""Disconnect signals for army equipment menu"""
	#if not army_equipment_menu_instance:
		#return
	#
	## Find and disconnect specific signals we know about
	#var close_button = army_equipment_menu_instance.get_node_or_null("VBoxContainer/HeaderContainer/CloseButton")
	#if close_button and close_button.has_signal("pressed") and close_button.pressed.is_connected(close_army_equipment_menu):
		#close_button.pressed.disconnect(close_army_equipment_menu)
	#
	#if army_equipment_menu_instance.has_signal("menu_closed") and army_equipment_menu_instance.menu_closed.is_connected(close_army_equipment_menu):
		#army_equipment_menu_instance.menu_closed.disconnect(close_army_equipment_menu)
	#
	#if army_equipment_menu_instance.has_signal("unit_equipment_requested") and army_equipment_menu_instance.unit_equipment_requested.is_connected(open_unit_equipment_menu):
		#army_equipment_menu_instance.unit_equipment_requested.disconnect(open_unit_equipment_menu)
#
#func _connect_unit_menu_signals():
	#"""Connect signals for unit equipment menu"""
	#if not unit_equipment_menu_instance:
		#return
	#
	## Connect close button
	#var close_button = unit_equipment_menu_instance.get_node_or_null("VBoxContainer/HeaderContainer/CloseButton")
	#if close_button and close_button.has_signal("pressed") and not close_button.pressed.is_connected(close_unit_equipment_menu):
		#close_button.pressed.connect(close_unit_equipment_menu)
	#
	## Connect menu-specific signals
	#if unit_equipment_menu_instance.has_signal("menu_closed") and not unit_equipment_menu_instance.menu_closed.is_connected(close_unit_equipment_menu):
		#unit_equipment_menu_instance.menu_closed.connect(close_unit_equipment_menu)
#
#func _disconnect_unit_menu_signals():
	#"""Disconnect signals for unit equipment menu"""
	#if not unit_equipment_menu_instance:
		#return
	#
	## Find and disconnect specific signals we know about
	#var close_button = unit_equipment_menu_instance.get_node_or_null("VBoxContainer/HeaderContainer/CloseButton")
	#if close_button and close_button.has_signal("pressed") and close_button.pressed.is_connected(close_unit_equipment_menu):
		#close_button.pressed.disconnect(close_unit_equipment_menu)
	#
	#if unit_equipment_menu_instance.has_signal("menu_closed") and unit_equipment_menu_instance.menu_closed.is_connected(close_unit_equipment_menu):
		#unit_equipment_menu_instance.menu_closed.disconnect(close_unit_equipment_menu)
#
## ============================================================================
## EQUIPMENT SYSTEM EVENT HANDLERS
## ============================================================================
#func _on_equipment_changed(unit_id: String, slot_type: String, old_item, new_item):
	#"""Handle equipment changes from coordinator"""
	## Refresh the current menu if it's displaying this unit
	#if is_unit_menu_open and current_unit_id == unit_id:
		#if unit_equipment_menu_instance and unit_equipment_menu_instance.has_method("refresh_equipment_display"):
			#unit_equipment_menu_instance.refresh_equipment_display()
	#
	## Always refresh army menu if it's open (shows all units)
	#if is_army_menu_open:
		#if army_equipment_menu_instance and army_equipment_menu_instance.has_method("refresh_display"):
			#army_equipment_menu_instance.refresh_display()
#
#func _on_operation_failed(unit_id: String, operation: String, reason: String):
	#"""Handle failed equipment operations"""
	#print("❌ Equipment operation failed: %s for %s - %s" % [operation, unit_id, reason])
	#
	## Show error in current menu if available
	#var current_menu = null
	#if is_unit_menu_open:
		#current_menu = unit_equipment_menu_instance
	#elif is_army_menu_open:
		#current_menu = army_equipment_menu_instance
	#
	#if current_menu and current_menu.has_method("show_error_message"):
		#current_menu.show_error_message("Equipment Error", "%s failed: %s" % [operation, reason])
#
## ============================================================================
## UTILITY METHODS
## ============================================================================
#func close_all_menus():
	#"""Close all equipment menus"""
	#if is_army_menu_open:
		#close_army_equipment_menu()
	#if is_unit_menu_open:
		#close_unit_equipment_menu()
#
#func is_any_menu_open() -> bool:
	#"""Check if any equipment menu is open"""
	#return is_army_menu_open or is_unit_menu_open
#
#func get_current_menu_type() -> String:
	#"""Get the type of currently open menu"""
	#if is_army_menu_open:
		#return "army"
	#elif is_unit_menu_open:
		#return "unit"
	#else:
		#return "none"
#
#func get_current_unit_id() -> String:
	#"""Get the unit ID for currently open unit menu"""
	#return current_unit_id if is_unit_menu_open else ""
#
## ============================================================================
## PUBLIC API - Alternative access methods
## ============================================================================
#func open_equipment_for_unit(unit_id: String) -> bool:
	#"""Public API method for opening unit equipment"""
	#return open_unit_equipment_menu(unit_id)
#
#func open_army_equipment() -> bool:
	#"""Public API method for opening army equipment"""
	#return open_army_equipment_menu()
#
#func close_equipment_menus():
	#"""Public API method for closing all equipment menus"""
	#close_all_menus()
#
## ============================================================================
## DEBUG AND STATUS
## ============================================================================
#func get_manager_status() -> Dictionary:
	#"""Get status information for debugging"""
	#return {
		#"army_menu_open": is_army_menu_open,
		#"unit_menu_open": is_unit_menu_open,
		#"current_unit_id": current_unit_id,
		#"army_menu_instance_valid": army_equipment_menu_instance != null,
		#"unit_menu_instance_valid": unit_equipment_menu_instance != null,
		#"dependencies": {
			#"menu_manager": menu_manager != null,
			#"equipment_coordinator": equipment_coordinator != null,
			#"army_manager": army_manager != null,
			#"army_inventory": army_inventory != null,
			#"input_handler": input_handler != null
		#}
	#}
#
#func debug_print_status():
	#"""Print debug status information"""
	#var status = get_manager_status()
	#print("=== EQUIPMENT MENU MANAGER STATUS ===")
	#print("Army Menu Open: %s" % status.army_menu_open)
	#print("Unit Menu Open: %s" % status.unit_menu_open)
	#print("Current Unit: %s" % status.current_unit_id)
	#print("Dependencies: %s" % status.dependencies)
	#print("======================================")
