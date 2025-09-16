# ============================================================================
# UNIFIED UI MANAGER - Refactored to use MenuManager
# ============================================================================
# Handles UI node management and setup logic
# Delegates menu state management to MenuManager
# ============================================================================

extends Node
class_name UnifiedUIManager

# ============================================================================
# UI NODE REFERENCES
# ============================================================================
@export_group("UI References")
@export var army_roster_ui: Control
@export var army_equipment_ui: Control
@export var unit_equipment_list_ui: Control
@export var unit_equipment_ui: Control
@export var merchant_shop_ui: Control
@export var messenger_ui: Control
@export var ability_menu_ui: Control
@export var scion_menu_ui: Control
@export var unit_context_menu_ui: Control
@export var dialogue_ui: Control
@export var settings_ui: Control

@export_group("System References")
@export var menu_manager: MenuManager

# Node path fallbacks
const UI_PATHS = {
	MenuManager.MenuType.ARMY_ROSTER: "UI/ArmyRosterUI",
	MenuManager.MenuType.EQUIPMENT_ARMY: "UI/ArmyEquipmentUI",
	MenuManager.MenuType.UNIT_EQUIPMENT_LIST: "UI/UnitEquipmentListUI",
	MenuManager.MenuType.EQUIPMENT_UNIT: "UI/UnitEquipmentUI",
	MenuManager.MenuType.MERCHANT_SHOP: "UI/MerchantShopUI",
	MenuManager.MenuType.MESSENGER_UI: "UI/MessengerUI",
	MenuManager.MenuType.ABILITY_MENU: "UI/AbilityMenuUI",
	MenuManager.MenuType.SCION_MENU: "UI/ScionMenuUI",
	MenuManager.MenuType.UNIT_CONTEXT_MENU: "UI/UnitContextMenuUI",
	MenuManager.MenuType.DIALOGUE: "UI/DialogueUI",
	MenuManager.MenuType.SETTINGS: "UI/SettingsUI"
}

# ============================================================================
# STATE
# ============================================================================
var ui_nodes: Dictionary = {}
var menu_data: Dictionary = {}

# Dependencies
var army_manager: Node
var army_inventory: Node
var equipment_coordinator: Node

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	_find_dependencies()
	_find_ui_nodes()
	_setup_menu_manager()
	_connect_to_event_bus()
	_hide_all_menus()
	print("UnifiedUIManager: Initialized with MenuManager integration")

func _find_dependencies():
	"""Find system dependencies"""
	army_manager = get_node_or_null("/root/ArmyManager")
	army_inventory = get_node_or_null("/root/ArmyInventory")
	equipment_coordinator = get_node_or_null("/root/UnitEquipmentCoordinator")

func _find_ui_nodes():
	"""Find UI nodes from exports or paths"""
	ui_nodes[MenuManager.MenuType.ARMY_ROSTER] = army_roster_ui
	ui_nodes[MenuManager.MenuType.EQUIPMENT_ARMY] = army_equipment_ui
	ui_nodes[MenuManager.MenuType.UNIT_EQUIPMENT_LIST] = unit_equipment_list_ui
	ui_nodes[MenuManager.MenuType.EQUIPMENT_UNIT] = unit_equipment_ui
	ui_nodes[MenuManager.MenuType.MERCHANT_SHOP] = merchant_shop_ui
	ui_nodes[MenuManager.MenuType.MESSENGER_UI] = messenger_ui
	ui_nodes[MenuManager.MenuType.ABILITY_MENU] = ability_menu_ui
	ui_nodes[MenuManager.MenuType.SCION_MENU] = scion_menu_ui
	ui_nodes[MenuManager.MenuType.UNIT_CONTEXT_MENU] = unit_context_menu_ui
	ui_nodes[MenuManager.MenuType.DIALOGUE] = dialogue_ui
	ui_nodes[MenuManager.MenuType.SETTINGS] = settings_ui
	
	# Fill in missing with node paths
	for menu_type in UI_PATHS:
		if not ui_nodes[menu_type]:
			ui_nodes[menu_type] = get_node_or_null(UI_PATHS[menu_type])
	
	# Report status
	for menu_type in ui_nodes:
		var status = "✅" if ui_nodes[menu_type] else "❌"
		var menu_name = ""
		for key in MenuManager.MenuType:
			if MenuManager.MenuType[key] == menu_type:
				menu_name = key
				break
		print("UI Node %s: %s" % [menu_name, status])

func _setup_menu_manager():
	"""Register all menus with MenuManager and connect signals"""
	if not menu_manager:
		menu_manager = get_node_or_null("MenuManager")
		if not menu_manager:
			push_error("UnifiedUIManager: MenuManager not found!")
			return
	
	# Register all UI nodes with MenuManager
	for menu_type in ui_nodes:
		if ui_nodes[menu_type]:
			menu_manager.register_menu(menu_type, ui_nodes[menu_type], self)
	
	# Connect MenuManager signals
	menu_manager.menu_opened.connect(_on_menu_opened)
	menu_manager.menu_closed.connect(_on_menu_closed)

func _connect_to_event_bus():
	"""Connect to EventBus for signal-based menu requests"""
	# Signal-based menus
	if EventBus.has_signal("equipment_requested"):
		EventBus.equipment_requested.connect(_on_equipment_requested)
	
	if EventBus.has_signal("merchant_selected"):
		EventBus.merchant_selected.connect(_on_merchant_selected)
	
	if EventBus.has_signal("story_map_messenger_selected"):
		EventBus.story_map_messenger_selected.connect(_on_messenger_selected)
	
	if EventBus.has_signal("unit_context_menu_requested"):
		EventBus.unit_context_menu_requested.connect(_on_context_menu_requested)
	
	# TODO: Add when implemented
	# if EventBus.has_signal("ability_menu_requested"):
	#     EventBus.ability_menu_requested.connect(_on_ability_menu_requested)
	# 
	# if EventBus.has_signal("scion_menu_requested"):
	#     EventBus.scion_menu_requested.connect(_on_scion_menu_requested)
	
	if EventBus.has_signal("dialogue_requested"):
		EventBus.dialogue_requested.connect(_on_dialogue_requested)
	
	# Close signals
	if EventBus.has_signal("menu_close_requested"):
		if menu_manager:
			EventBus.menu_close_requested.connect(menu_manager.close_current_menu)
		else:
			EventBus.menu_close_requested.connect(close_current_menu)
	
	if EventBus.has_signal("close_all_menus"):
		if menu_manager:
			EventBus.close_all_menus.connect(menu_manager.close_current_menu)
		else:
			EventBus.close_all_menus.connect(close_current_menu)

func _hide_all_menus():
	"""Hide all menus at start"""
	for menu_node in ui_nodes.values():
		if menu_node and is_instance_valid(menu_node):
			menu_node.visible = false
			menu_node.process_mode = Node.PROCESS_MODE_WHEN_PAUSED

# ============================================================================
# EVENTBUS SIGNAL HANDLERS
# ============================================================================
func _on_equipment_requested(unit_id: String):
	"""Handle equipment UI request"""
	_request_menu_open(MenuManager.MenuType.EQUIPMENT_UNIT, {"unit_id": unit_id})

func _on_merchant_selected(merchant_id: String, inventory):
	"""Handle merchant shop request"""
	_request_menu_open(MenuManager.MenuType.MERCHANT_SHOP, {"merchant_id": merchant_id, "inventory": inventory})

func _on_messenger_selected(messenger_id: String):
	"""Handle messenger UI request"""
	_request_menu_open(MenuManager.MenuType.MESSENGER_UI, {"messenger_id": messenger_id})

func _on_context_menu_requested(unit_id: String):
	"""Handle unit context menu request"""
	_request_menu_open(MenuManager.MenuType.UNIT_CONTEXT_MENU, {"unit_id": unit_id})

func _on_dialogue_requested(dialogue_data: Dictionary):
	"""Handle dialogue request"""
	_request_menu_open(MenuManager.MenuType.DIALOGUE, dialogue_data)

# TODO: Implement when menus are ready
# func _on_ability_menu_requested(unit_id: String):
#     _request_menu_open(MenuManager.MenuType.ABILITY_MENU, {"unit_id": unit_id})
# 
# func _on_scion_menu_requested(scion_id: String):
#     _request_menu_open(MenuManager.MenuType.SCION_MENU, {"scion_id": scion_id})

# ============================================================================
# MENU MANAGEMENT
# ============================================================================
func _request_menu_open(menu_type: MenuManager.MenuType, data: Dictionary = {}):
	"""Request menu open through MenuManager"""
	if menu_manager.open_menu(menu_type):
		menu_data[menu_type] = data
		_setup_menu(menu_type, data)
		_show_menu(menu_type)

func _on_menu_opened(menu_type: MenuManager.MenuType):
	"""Handle menu opened signal from MenuManager"""

func _on_menu_closed(menu_type: MenuManager.MenuType):
	"""Handle menu closed signal from MenuManager"""
	_hide_menu(menu_type)
	_cleanup_menu(menu_type)
	if menu_data.has(menu_type):
		menu_data.erase(menu_type)


# ============================================================================
# UI MANAGEMENT
# ============================================================================
func _setup_menu(menu_type: MenuManager.MenuType, data: Dictionary):
	"""Setup menu with data"""
	var menu_node = ui_nodes.get(menu_type)
	if not menu_node:
		return
	
	match menu_type:
		MenuManager.MenuType.ARMY_ROSTER:
			if menu_node.has_method("refresh_roster"):
				menu_node.refresh_roster()
		
		MenuManager.MenuType.EQUIPMENT_ARMY:
			if menu_node.has_method("setup_dependencies"):
				menu_node.setup_dependencies(army_manager, army_inventory, equipment_coordinator)
			elif menu_node.has_method("refresh_display"):
				menu_node.refresh_display()
		
		MenuManager.MenuType.UNIT_EQUIPMENT_LIST:
			if menu_node.has_method("refresh_unit_list"):
				menu_node.refresh_unit_list()
		
		MenuManager.MenuType.EQUIPMENT_UNIT:
			var unit_id = data.get("unit_id", "")
			if menu_node.has_method("setup_for_unit"):
				menu_node.setup_for_unit(unit_id, army_manager, army_inventory, equipment_coordinator)
		
		MenuManager.MenuType.MERCHANT_SHOP:
			var merchant_id = data.get("merchant_id", "")
			var inventory = data.get("inventory")
			if menu_node.has_method("set_inventory"):
				menu_node.set_inventory(inventory, merchant_id)
			if menu_node.has_method("update_currency_display") and army_inventory:
				menu_node.update_currency_display(army_inventory.get_Divinity())
		
		MenuManager.MenuType.MESSENGER_UI:
			var messenger_id = data.get("messenger_id", "")
			if menu_node.has_method("setup_for_messenger"):
				menu_node.setup_for_messenger(messenger_id)
		
		MenuManager.MenuType.UNIT_CONTEXT_MENU:
			var unit_id = data.get("unit_id", "")
			if menu_node.has_method("show_menu_for_unit"):
				menu_node.show_menu_for_unit(unit_id)
		
		MenuManager.MenuType.DIALOGUE:
			if menu_node.has_method("show_dialogue_overlay"):
				var character_info = data.get("character_info", {})
				var dialogue_text = data.get("dialogue_text", "")
				var options = data.get("options", [])
				menu_node.show_dialogue_overlay(character_info, dialogue_text, options)
		
		# TODO: Implement when menus are ready
		# MenuManager.MenuType.ABILITY_MENU:
		#     var unit_id = data.get("unit_id", "")
		#     if menu_node.has_method("setup_for_unit"):
		#         menu_node.setup_for_unit(unit_id)
		# 
		# MenuManager.MenuType.SCION_MENU:
		#     var scion_id = data.get("scion_id", "")
		#     if menu_node.has_method("setup_for_scion"):
		#         menu_node.setup_for_scion(scion_id)

func _show_menu(menu_type: MenuManager.MenuType):
	"""Show menu UI"""
	var menu_node = ui_nodes.get(menu_type)
	if menu_node:
		menu_node.visible = true
		menu_node.move_to_front()

func _hide_menu(menu_type: MenuManager.MenuType):
	"""Hide menu UI"""
	var menu_node = ui_nodes.get(menu_type)
	if menu_node:
		menu_node.visible = false

func _cleanup_menu(menu_type: MenuManager.MenuType):
	"""Cleanup when closing menu"""
	var menu_node = ui_nodes.get(menu_type)
	if not menu_node:
		return
	
	if menu_node.has_method("cleanup"):
		menu_node.cleanup()
	elif menu_node.has_method("hide_overlay"):
		menu_node.hide_overlay()

# ============================================================================
# INPUT HANDLING - Key-based menus
# ============================================================================
func handle_input_event(event: InputEvent) -> bool:
	"""Handle input events - primarily for key-based menus"""
	if not event is InputEventKey or not event.pressed:
		return false
	
	# Let MenuManager handle escape first
	if event.keycode == KEY_ESCAPE:
		return false  # MenuManager will handle this
	
	# Handle key-based menu toggles
	match event.keycode:
		KEY_C:
			_toggle_menu(MenuManager.MenuType.ARMY_ROSTER)
			return true
		KEY_E:
			_toggle_menu(MenuManager.MenuType.EQUIPMENT_ARMY)
			return true
		KEY_U:
			_toggle_menu(MenuManager.MenuType.UNIT_EQUIPMENT_LIST)
			return true
	
	return false

func _toggle_menu(menu_type: MenuManager.MenuType):
	"""Toggle a menu on/off"""
	if menu_manager.is_menu_open(menu_type):
		menu_manager.close_menu(menu_type)
	else:
		_request_menu_open(menu_type)

# ============================================================================
# PUBLIC API
# ============================================================================
func is_menu_open(menu_type: MenuManager.MenuType) -> bool:
	"""Check if specific menu is open"""
	return menu_manager.is_menu_open(menu_type)

func is_any_menu_open() -> bool:
	"""Check if any menu is open"""
	return menu_manager.is_any_menu_open()

func get_current_menu() -> MenuManager.MenuType:
	"""Get currently open menu"""
	return menu_manager.get_current_menu()

func close_current_menu():
	"""Close the currently open menu"""
	menu_manager.close_current_menu()

# ============================================================================
# DEBUG
# ============================================================================
func debug_menu_status():
	"""Debug current menu status"""
	print("=== UNIFIED UI MANAGER STATUS ===")
	print("Current Menu: %s" % MenuManager.MenuType.keys()[get_current_menu()])
	print("Game Paused: %s" % get_tree().paused)
	print("Registered UI Nodes: %d" % ui_nodes.size())
	menu_manager.debug_state()
	print("===================================")
