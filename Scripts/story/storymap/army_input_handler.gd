## ============================================================================
## ARMY ROSTER INPUT CONSUMER - FIXED VERSION
## ============================================================================
## Add this script to a Node that manages the Army Roster UI
## This handles the 'C' key input to open/close the roster
#
#extends Node
#class_name ArmyRosterInputConsumer
#
## ============================================================================
## EXPORTED PROPERTIES
## ============================================================================
#@export var army_roster_scene: Control
#@export var ui_layer: int = 10  # Layer for the UI (higher = on top)
#@export var menu_manager: MenuManager
## ============================================================================
## REFERENCES
## ============================================================================
#var input_handler: InputHandlerNode
#var army_roster_ui: ArmyRosterUI
#var ui_canvas_layer: CanvasLayer
#
## ============================================================================
## STATE
## ============================================================================
#var is_roster_open: bool = false
#
## ============================================================================
## INITIALIZATION
## ============================================================================
#func _ready():
	#print("ArmyRosterInputConsumer: Initializing...")
	#
	## CRITICAL: Set process mode for pause handling
	#process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	#
	## Validate the exported scene
	#_validate_scene_setup()
	## Find and register with the input handler
	#call_deferred("_setup_menu_manager_integration")
#
#func _validate_scene_setup():
	#"""Validate that the army roster scene is properly assigned"""
	#if not army_roster_scene:
		#push_error("ArmyRosterInputConsumer: army_roster_scene is not assigned! Please assign ArmyRosterUI.tscn in the inspector.")
		#return
	#
	#print("ArmyRosterInputConsumer: Army roster scene loaded successfully")
#
#func _create_ui_canvas_layer():
	#"""Create the CanvasLayer for UI elements - FIXED with deferred call"""
	#ui_canvas_layer = CanvasLayer.new()
	#ui_canvas_layer.name = "ArmyRosterUILayer"
	#ui_canvas_layer.layer = ui_layer
	#ui_canvas_layer.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	#
	## FIXED: Use call_deferred to add child safely
	#get_tree().current_scene.call_deferred("add_child", ui_canvas_layer)
	#
	#print("ArmyRosterInputConsumer: UI CanvasLayer created (layer %d)" % ui_layer)
#func _setup_menu_manager_integration():
	#"""Connect to MenuManager"""
	#menu_manager = get_node_or_null("/root/MenuManager")
	#if menu_manager and army_roster_ui:
		## Register the roster UI as a menu
		#menu_manager.register_menu(MenuManager.MenuType.INVENTORY, army_roster_ui, self)
#
#func _exit_tree():
	#"""Clean up when exiting"""
	#if input_handler:
		#input_handler.unregister_input_consumer(self)
	#
	## Clean up canvas layer
	#if ui_canvas_layer and is_instance_valid(ui_canvas_layer):
		#ui_canvas_layer.queue_free()
#
## ============================================================================
## ARMY ROSTER MANAGEMENT
## ============================================================================
#func _toggle_army_roster():
	#"""Toggle the army roster open/closed"""
	#if is_roster_open:
		#_close_army_roster()
	#else:
		#_open_army_roster()
#
#func _open_army_roster():
	#"""Open roster through MenuManager"""
	#if menu_manager:
		#return menu_manager.open_menu(MenuManager.MenuType.INVENTORY)
	#else:
		## Fallback to old method
		#if is_roster_open:
			#return
	#
	## Create the army roster UI if it doesn't exist
	#if not army_roster_ui:
		#_create_army_roster_ui()
	#
	#if army_roster_ui:
		## Pause the game
		#get_tree().paused = true
		#
		## Show the roster
		#army_roster_ui.show_roster()
		#is_roster_open = true
		#
		## Notify input handler that a menu is open
		#if input_handler:
			#input_handler.menu_opened("ArmyRoster")
		#
		#print("ArmyRosterInputConsumer: Army roster opened and game paused")
	#else:
		#print("ArmyRosterInputConsumer: Failed to create army roster UI")
#
#func _close_army_roster():
	#"""Close roster through MenuManager"""
	#if menu_manager:
		#menu_manager.close_menu(MenuManager.MenuType.INVENTORY)
	#else:
		#if not is_roster_open:
			#return
	#
	#print("ArmyRosterInputConsumer: Closing army roster...")
	#
	#if army_roster_ui:
		#army_roster_ui.hide_roster()
	#
	#is_roster_open = false
	#
	## Unpause the game
	#get_tree().paused = false
	#
	## Notify input handler that menu is closed
	#if input_handler:
		#input_handler.menu_closed("ArmyRoster")
	#
	#print("ArmyRosterInputConsumer: Army roster closed and game unpaused")
#
#func _create_army_roster_ui():
	#"""Create the army roster UI instance on the CanvasLayer"""
	#print("ArmyRosterInputConsumer: Creating army roster UI on CanvasLayer...")
	#
	## Validate we have the scene and canvas layer
	#if not army_roster_scene:
		#push_error("Cannot create army roster UI: no scene assigned!")
		#return
	#
	#if not ui_canvas_layer or not is_instance_valid(ui_canvas_layer):
		#push_error("Cannot create army roster UI: CanvasLayer not available!")
		#return
	#
	## Instantiate the scene
	#army_roster_ui = army_roster_scene.instantiate() as ArmyRosterUI
	#if not army_roster_ui:
		#push_error("Failed to instantiate army roster from scene")
		#return
	#
	## FIXED: Set process mode for UI elements
	#army_roster_ui.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	#
	## Add to the CanvasLayer (not the main scene)
	#ui_canvas_layer.add_child(army_roster_ui)
	#print("ArmyRosterInputConsumer: Army roster UI instantiated on CanvasLayer (layer %d)" % ui_layer)
	#
	## Connect signals
	#if army_roster_ui.has_signal("roster_closed"):
		#army_roster_ui.roster_closed.connect(_on_roster_closed)
	#else:
		#push_warning("Army roster UI doesn't have roster_closed signal")
	#
	#if army_roster_ui.has_signal("unit_selected"):
		#army_roster_ui.unit_selected.connect(_on_unit_selected)
	#else:
		#push_warning("Army roster UI doesn't have unit_selected signal")
	#
	## Set up UI positioning (optional - centers on screen)
	#_setup_ui_positioning()
	#
	## Initially hide it
	#army_roster_ui.hide()
	#
	#print("ArmyRosterInputConsumer: Army roster UI created and configured")
#
#func _setup_ui_positioning():
	#"""Set up UI positioning on the canvas layer"""
	#if not army_roster_ui:
		#return
	#
	## Center the UI on screen
	#army_roster_ui.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	#
	## Alternative: Full screen
	## army_roster_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#
	#print("ArmyRosterInputConsumer: UI positioning configured")
#
## ============================================================================
## EVENT HANDLERS
## ============================================================================
#func _on_roster_closed():
	#"""Handle when roster is closed via its own close button"""
	#_close_army_roster()
#
#func _on_unit_selected(unit_id: String):
	#"""Handle when a unit is selected in the roster"""
	#print("ArmyRosterInputConsumer: Unit selected: %s" % unit_id)
#
## ============================================================================
## PUBLIC API
## ============================================================================
#func force_close_roster():
	#"""Force close the roster (useful for external systems)"""
	#_close_army_roster()
#
#func is_army_roster_open() -> bool:
	#"""Check if army roster is currently open"""
	#return is_roster_open
#
#func get_army_roster_ui() -> ArmyRosterUI:
	#"""Get the current army roster UI instance (may be null)"""
	#return army_roster_ui
#
#func get_ui_canvas_layer() -> CanvasLayer:
	#"""Get the UI canvas layer"""
	#return ui_canvas_layer
#
#func set_ui_layer(layer: int):
	#"""Change the UI layer at runtime"""
	#ui_layer = layer
	#if ui_canvas_layer:
		#ui_canvas_layer.layer = layer
	#print("ArmyRosterInputConsumer: UI layer changed to %d" % layer)
#
## ============================================================================
## DEBUG
## ============================================================================
#func get_debug_info() -> Dictionary:
	#"""Get debug information"""
	#return {
		#"is_roster_open": is_roster_open,
		#"has_input_handler": input_handler != null,
		#"has_army_roster_ui": army_roster_ui != null,
		#"has_canvas_layer": ui_canvas_layer != null,
		#"canvas_layer_valid": is_instance_valid(ui_canvas_layer) if ui_canvas_layer else false,
		#"ui_layer": ui_layer,
		#"army_roster_valid": is_instance_valid(army_roster_ui) if army_roster_ui else false,
		#"army_roster_visible": army_roster_ui.visible if army_roster_ui and is_instance_valid(army_roster_ui) else false,
		#"scene_assigned": army_roster_scene != null,
		#"scene_path": army_roster_scene.resource_path if army_roster_scene else "None"
	#}
