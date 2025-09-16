# ============================================================================
# MENU MANAGER - Fixed Pause/Unpause Logic
# ============================================================================
extends Node
class_name MenuManager

# ============================================================================
# MENU TYPES WITH PRIORITIES
# ============================================================================
enum MenuType {
	NONE = 0,
	ARMY_ROSTER = 10,           # Key: C
	EQUIPMENT_ARMY = 20,        # Key: E  
	UNIT_EQUIPMENT_LIST = 30,   # Key: U
	EQUIPMENT_UNIT = 40,        # Signal: equipment_requested
	MERCHANT_SHOP = 50,         # Signal: merchant_selected
	MESSENGER_UI = 60,          # Signal: story_map_messenger_selected
	ABILITY_MENU = 70,          # Signal: ability_menu_requested 
	SCION_MENU = 80,            # Signal: scion_menu_requested 
	UNIT_CONTEXT_MENU = 90,     # Signal: unit_context_menu_requested
	DIALOGUE = 100,             # Signal: dialogue_requested
	SETTINGS = 110              # Settings menu
}

# ============================================================================
# STATE
# ============================================================================
var current_menu: MenuType = MenuType.NONE
var menu_registry: Dictionary = {}  # MenuType -> {node: Control, manager: Node}

# ============================================================================
# SIGNALS
# ============================================================================
signal menu_opened(menu_type: MenuType)
signal menu_closed(menu_type: MenuType)

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("MenuManager: Simple menu system initialized")

# ============================================================================
# REGISTRATION
# ============================================================================
func register_menu(menu_type: MenuType, menu_node: Control, manager_node: Node = null):
	"""Register a menu with the system"""
	menu_registry[menu_type] = {
		"node": menu_node,
		"manager": manager_node
	}
	print("MenuManager: Registered %s menu" % get_menu_name(menu_type))

func unregister_menu(menu_type: MenuType):
	"""Unregister a menu"""
	if menu_type in menu_registry:
		menu_registry.erase(menu_type)

# ============================================================================
# CORE MENU OPERATIONS
# ============================================================================
func can_open_menu(menu_type: MenuType) -> bool:
	"""Check if a menu can be opened given current priority"""
	if menu_type == MenuType.NONE:
		return false
	
	# Can always open if no menu is active
	if current_menu == MenuType.NONE:
		return true
	
	# Can open if new menu has higher or equal priority
	return (menu_type as int) >= (current_menu as int)

func open_menu(menu_type: MenuType) -> bool:
	"""Open a menu if priority allows"""
	if not can_open_menu(menu_type):
		return false
	
	# Close current menu if different
	if current_menu != MenuType.NONE and current_menu != menu_type:
		close_menu(current_menu)
	
	# Set new menu as current
	current_menu = menu_type
	
	# Handle pause state
	_update_pause_state()
	
	menu_opened.emit(menu_type)
	print("MenuManager: Opened %s menu" % get_menu_name(menu_type))
	return true

func close_menu(menu_type: MenuType):
	"""Close a specific menu"""
	if current_menu == menu_type:
		current_menu = MenuType.NONE
		_update_pause_state()
		menu_closed.emit(menu_type)
		print("MenuManager: Closed %s menu" % get_menu_name(menu_type))

func close_current_menu():
	"""Close whatever menu is currently open"""
	if current_menu != MenuType.NONE:
		close_menu(current_menu)

# ============================================================================
# INPUT HANDLING
# ============================================================================
func _input(event: InputEvent):
	"""Handle escape key to close menus"""
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			close_current_menu()

# ============================================================================
# PAUSE MANAGEMENT - FIXED
# ============================================================================
func _update_pause_state():
	"""Update game pause based on menu type"""
	var should_pause = false
	
	# FIXED: Explicitly handle NONE case and all menu types
	match current_menu:
		MenuType.NONE:
			should_pause = false  # FIX: Explicitly unpause when no menu is open
		MenuType.ARMY_ROSTER, MenuType.EQUIPMENT_ARMY, MenuType.UNIT_EQUIPMENT_LIST, MenuType.EQUIPMENT_UNIT, MenuType.MERCHANT_SHOP, MenuType.ABILITY_MENU, MenuType.SCION_MENU, MenuType.SETTINGS:
			should_pause = true   # These menus pause the game
		MenuType.DIALOGUE, MenuType.UNIT_CONTEXT_MENU, MenuType.MESSENGER_UI:
			should_pause = false  # These don't pause the game
		_:
			should_pause = false  # Default: don't pause for unknown menus
	
	# ENHANCED: Add debug logging to track pause state changes
	var was_paused = get_tree().paused
	get_tree().paused = should_pause
	
	if was_paused != should_pause:
		print("MenuManager: Pause state changed from %s to %s (Menu: %s)" % [was_paused, should_pause, get_menu_name(current_menu)])

# ============================================================================
# QUERIES
# ============================================================================
func is_menu_open(menu_type: MenuType) -> bool:
	"""Check if specific menu is open"""
	return current_menu == menu_type

func is_any_menu_open() -> bool:
	"""Check if any menu is open"""
	return current_menu != MenuType.NONE

func get_current_menu() -> MenuType:
	"""Get currently open menu"""
	return current_menu

func should_block_input() -> bool:
	"""Check if input should be blocked - all menus block input during intermission"""
	return current_menu != MenuType.NONE

# ============================================================================
# HELPER METHODS
# ============================================================================
func get_menu_name(menu_type: MenuType) -> String:
	"""Get string name of menu type"""
	match menu_type:
		MenuType.NONE: return "NONE"
		MenuType.ARMY_ROSTER: return "ARMY_ROSTER"
		MenuType.EQUIPMENT_ARMY: return "EQUIPMENT_ARMY"
		MenuType.UNIT_EQUIPMENT_LIST: return "UNIT_EQUIPMENT_LIST"
		MenuType.EQUIPMENT_UNIT: return "EQUIPMENT_UNIT"
		MenuType.MERCHANT_SHOP: return "MERCHANT_SHOP"
		MenuType.MESSENGER_UI: return "MESSENGER_UI"
		MenuType.ABILITY_MENU: return "ABILITY_MENU"
		MenuType.SCION_MENU: return "SCION_MENU"
		MenuType.UNIT_CONTEXT_MENU: return "UNIT_CONTEXT_MENU"
		MenuType.DIALOGUE: return "DIALOGUE"
		MenuType.SETTINGS: return "SETTINGS"
		_: return "UNKNOWN"

func debug_state():
	"""Print current state for debugging"""
	print("MenuManager State:")
	print("  Current: %s" % get_menu_name(current_menu))
	print("  Game Paused: %s" % get_tree().paused)
	print("  Registered Menus: %d" % menu_registry.size())
	print("  Menu Registry:")
	for menu_type in menu_registry:
		var menu_info = menu_registry[menu_type]
		var node_status = "✅" if menu_info.node else "❌"
		print("    %s: %s" % [get_menu_name(menu_type), node_status])

# ============================================================================
# ADDITIONAL DEBUG METHOD
# ============================================================================
func force_unpause():
	"""Force unpause the game - useful for debugging stuck pause states"""
	print("MenuManager: Force unpausing game")
	current_menu = MenuType.NONE
	get_tree().paused = false
	print("MenuManager: Game unpaused, current_menu set to NONE")

# ============================================================================
# MENU ACCESS PATTERNS
# ============================================================================
func get_key_based_menus() -> Array[MenuType]:
	"""Get list of menus that can be opened via keyboard shortcuts"""
	return [
		MenuType.ARMY_ROSTER,      # C
		MenuType.EQUIPMENT_ARMY,   # E
		MenuType.UNIT_EQUIPMENT_LIST  # U
	]

func get_signal_based_menus() -> Array[MenuType]:
	"""Get list of menus that are opened via signals"""
	return [
		MenuType.EQUIPMENT_UNIT,
		MenuType.MERCHANT_SHOP,
		MenuType.MESSENGER_UI,
		MenuType.ABILITY_MENU,
		MenuType.SCION_MENU,
		MenuType.UNIT_CONTEXT_MENU,
		MenuType.DIALOGUE
	]

func get_pausing_menus() -> Array[MenuType]:
	"""Get list of menus that pause the game"""
	return [
		MenuType.ARMY_ROSTER,
		MenuType.EQUIPMENT_ARMY,
		MenuType.UNIT_EQUIPMENT_LIST,
		MenuType.EQUIPMENT_UNIT,
		MenuType.MERCHANT_SHOP,
		MenuType.ABILITY_MENU,
		MenuType.SCION_MENU,
		MenuType.SETTINGS
	]

func get_non_pausing_menus() -> Array[MenuType]:
	"""Get list of menus that don't pause the game"""
	return [
		MenuType.DIALOGUE,
		MenuType.UNIT_CONTEXT_MENU,
		MenuType.MESSENGER_UI
	]
