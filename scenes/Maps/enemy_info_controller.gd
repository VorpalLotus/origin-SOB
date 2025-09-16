## =============================================================================
## EnemyInfoController.gd - Handles enemy-specific interactions and info
## =============================================================================
#extends Node
#class_name EnemyInfoController
#
## =============================================================================
## DEPENDENCIES
## =============================================================================
#@export var enemy_info_popup: PopupMenu
#@export var battle_registry: BattleRegistry
#var action_controller: ActionController
#var selection_router: SelectionRouter
#
## =============================================================================
## STATE
## =============================================================================
#var current_enemy_id: String = ""
#var is_popup_open: bool = false
#
## =============================================================================
## SIGNALS
## =============================================================================
#signal enemy_inspect_requested(unit_id: String)
#signal enemy_target_requested(unit_id: String)
#
## =============================================================================
## INITIALIZATION
## =============================================================================
#func _ready() -> void:
	#print("👹 EnemyInfoController: Ready for enemy interactions")
	#_setup_enemy_popup()
#
#func set_dependencies(deps: Dictionary) -> void:
	#"""Dependency injection"""
	#action_controller = deps.get("ActionController")
	#selection_router = deps.get("SelectionRouter")
	#
	#print("✅ EnemyInfoController: Dependencies set")
#
#func _setup_enemy_popup() -> void:
	#"""Setup the simple enemy info popup menu"""
	#if not enemy_info_popup:
		#print("⚠️ EnemyInfoController: No enemy_info_popup assigned")
		#return
	#
	## Clear and setup dumb menu items
	#enemy_info_popup.clear()
	#enemy_info_popup.add_item("👁️ Inspect")
	#enemy_info_popup.add_item("🎯 Target")
	#
	## Connect to dumb button press
	#enemy_info_popup.id_pressed.connect(_on_popup_item_pressed)
	#
	#print("✅ EnemyInfoController: Popup setup complete")
#
## =============================================================================
## ENEMY INFO DISPLAY
## =============================================================================
#func show_enemy_info(unit_id: String, screen_position: Vector2i) -> void:
	#"""Show enemy info popup at screen position"""
	#if not enemy_info_popup or not battle_registry:
		#return
	#
	#if not battle_registry.has_unit(unit_id) or not battle_registry.is_enemy_unit(unit_id):
		#print("⚠️ EnemyInfoController: Invalid enemy unit %s" % unit_id)
		#return
	#
	## Close other interfaces first
	#if selection_router:
		#selection_router.close_all_menus()
	#
	#current_enemy_id = unit_id
	#
	## Position and show popup
	#enemy_info_popup.position = screen_position + Vector2i(10, 10)
	#enemy_info_popup.popup()
	#is_popup_open = true
	#
	#print("👹 EnemyInfoController: Showing enemy info for %s" % unit_id)
#
#func close() -> void:
	#"""Close the enemy info popup"""
	#if enemy_info_popup and enemy_info_popup.visible:
		#enemy_info_popup.hide()
	#
	#is_popup_open = false
	#current_enemy_id = ""
	#print("👹 EnemyInfoController: Popup closed")
#
## =============================================================================
## POPUP HANDLERS - Dumb menu just routes actions
## =============================================================================
#func _on_popup_item_pressed(id: int) -> void:
	#"""Handle enemy popup menu selection"""
	#match id:
		#0: # Inspect
			#_handle_inspect_action()
		#1: # Target
			#_handle_target_action()
		#_:
			#print("⚠️ EnemyInfoController: Unknown menu item %d" % id)
	#
	#close()
#
#func _handle_inspect_action() -> void:
	#"""Handle inspect enemy action - just emit signal"""
	#print("👁️ EnemyInfoController: Inspect enemy %s" % current_enemy_id)
	#
	#enemy_inspect_requested.emit(current_enemy_id)
	#
	## Simple inspection implementation
	#_show_enemy_details(current_enemy_id)
#
#func _handle_target_action() -> void:
	#"""Handle target enemy action - delegate to action handlers"""
	#print("🎯 EnemyInfoController: Target enemy %s" % current_enemy_id)
	#
	#enemy_target_requested.emit(current_enemy_id)
	#
	## This should probably start targeting mode for the current player unit
	#_start_targeting_enemy(current_enemy_id)
#
## =============================================================================
## ENEMY ACTIONS - Simple implementations that could be expanded
## =============================================================================
#func _show_enemy_details(enemy_id: String) -> void:
	#"""Show detailed enemy information"""
	#print("📊 EnemyInfoController: Showing details for enemy %s" % enemy_id)
	#
	#if not battle_registry:
		#return
	#
	## Could show a detailed info panel here
	## For now, just log some basic info
	#var enemy_name = battle_registry.get_unit_name(enemy_id) if battle_registry.has_method("get_unit_name") else enemy_id
	#var enemy_health = battle_registry.get_unit_health(enemy_id) if battle_registry.has_method("get_unit_health") else "Unknown"
	#
	#print("  Name: %s" % enemy_name)
	#print("  Health: %s" % enemy_health)
	#
	## Could emit a signal here for a detailed info UI
	## detailed_enemy_info_requested.emit(enemy_id)
#
#func _start_targeting_enemy(enemy_id: String) -> void:
	#"""Start targeting mode for attacking this enemy"""
	#print("🎯 EnemyInfoController: Starting targeting for enemy %s" % enemy_id)
	#
	## This should probably get the current player unit from selection router
	## and start an attack targeting mode
	#
	#var selected_unit = ""
	#if selection_router:
		#selected_unit = selection_router.get_selected_unit_id()
	#
	#if selected_unit.is_empty():
		#print("⚠️ EnemyInfoController: No player unit selected for targeting")
		#return
	#
	## Get an appropriate action handler (attack, ability, etc.)
	#var attack_handler = action_controller.get_handler("ability") if action_controller else null
	#if attack_handler and attack_handler.has_method("start_targeting_enemy"):
		#attack_handler.start_targeting_enemy(selected_unit, enemy_id)
	#else:
		#print("⚠️ EnemyInfoController: No attack handler available")
#
## =============================================================================
## PUBLIC API
## =============================================================================
#func is_open() -> bool:
	#"""Check if enemy popup is currently open"""
	#return is_popup_open
#
#func get_current_enemy() -> String:
	#"""Get currently selected enemy ID"""
	#return current_enemy_id
