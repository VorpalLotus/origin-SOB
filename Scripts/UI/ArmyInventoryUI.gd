# === ARMY EQUIPMENT MENU - FIXED FOR MENUMANAGER ===
# Equipment management interface for all army units
# Integrates with ArmyManager (unit data) and ArmyInventory (available items)

extends Control
class_name ArmyEquipmentMenu

# =============================================================================
# NODE REFERENCES - These would be set up in the scene
# =============================================================================
@onready var unit_list: VBoxContainer = $HSplitContainer/LeftPanel/ScrollContainer/UnitList
@onready var inventory_list: VBoxContainer = $HSplitContainer/RightPanel/InventoryContainer/ScrollContainer/InventoryList
@onready var stats_container: HBoxContainer = $VBoxContainer/StatsContainer
@onready var bulk_actions_container: HBoxContainer = $VBoxContainer/BulkActionsContainer

# Labels for stats
@onready var total_units_label: Label = $VBoxContainer/StatsContainer/TotalUnitsCard/ValueLabel
@onready var equipped_items_label: Label = $VBoxContainer/StatsContainer/EquippedItemsCard/ValueLabel
@onready var unequipped_units_label: Label = $VBoxContainer/StatsContainer/UnequippedUnitsCard/ValueLabel
@onready var divinity_label: Label = $VBoxContainer/StatsContainer/DivinityCard/ValueLabel

# Confirmation dialog
@onready var confirmation_dialog: AcceptDialog = $ConfirmationDialog

# ADDED: Close button reference (if exists in scene)
@onready var close_button: Button = $CloseButton

# =============================================================================
# STATE
# =============================================================================
var army_manager: Node
var army_inventory: Node
var equipment_coordinator: UnitEquipmentCoordinator  # ADDED: Missing coordinator reference
var selected_unit_id: String = ""
var pending_confirmation_action: Callable
@export var unit_equipment_list_item: PackedScene

# Unit equipment display components (created dynamically)
var unit_equipment_displays: Dictionary = {}

# =============================================================================
# SIGNALS
# =============================================================================
signal equipment_changed(unit_id: String)
signal menu_closed()  # FIXED: This should notify MenuManager instead

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	print("ArmyEquipmentMenu: Initializing...")
	
	# CRITICAL: Set process mode to work when paused
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	
	_find_dependencies()
	_setup_ui()
	_connect_signals()
	
	print("ArmyEquipmentMenu: Initialization complete")

func _find_dependencies():
	"""Find required manager dependencies - fixed for autoloaders"""
	print("ArmyEquipmentMenu: Finding dependencies...")
	
	# ArmyManager is an autoloader - reference directly
	army_manager = ArmyManager
	if army_manager:
		print("Found ArmyManager autoloader")
	else:
		push_error("ArmyEquipmentMenu: ArmyManager autoloader not found")
	
	# Try ArmyInventory as autoloader first, then node paths
	army_inventory = ArmyInventory
	if not army_inventory:
		# Try node paths as fallback
		var inventory_paths = [
			"/root/ArmyInventory",
			"/root/GameManager/ArmyInventory",
		]
		
		for path in inventory_paths:
			army_inventory = get_node_or_null(path)
			if army_inventory:
				print("Found ArmyInventory at: %s" % path)
				break
	else:
		print("Found ArmyInventory autoloader")
	
	if not army_inventory:
		push_error("ArmyEquipmentMenu: ArmyInventory not found")
	
	# ADDED: Find equipment coordinator
	equipment_coordinator = get_node_or_null("/root/UnitEquipmentCoordinator")
	if equipment_coordinator:
		print("Found UnitEquipmentCoordinator")
	else:
		print("Warning: UnitEquipmentCoordinator not found")
	
	print("ArmyEquipmentMenu: Dependencies found")

func _setup_ui():
	"""Setup the UI components"""
	# Ensure proper process mode
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	
	_setup_bulk_actions()
	
	# Don't auto-refresh here, let it be called explicitly
	print("ArmyEquipmentMenu: UI setup complete")

func _connect_signals():
	"""Connect UI signals - FIXED FOR MENUMANAGER"""
	# ADDED: Connect close button properly
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
	
	# Connect to EventBus signals
	if EventBus.has_signal("equipment_equipped"):
		EventBus.equipment_equipped.connect(_on_equipment_changed)
	if EventBus.has_signal("equipment_unequipped"):
		EventBus.equipment_unequipped.connect(_on_equipment_changed)

# =============================================================================
# REQUIRED MENUMANAGER INTERFACE METHODS
# =============================================================================

# REQUIRED: UnifiedUIManager expects this method
func setup_dependencies(army_mgr: Node, army_inv: Node, equip_coord: Node):
	"""Setup dependencies - called by UnifiedUIManager"""
	print("ArmyEquipmentMenu: setup_dependencies() called")
	army_manager = army_mgr
	army_inventory = army_inv
	equipment_coordinator = equip_coord
	
	print("Dependencies set: ArmyManager=%s, ArmyInventory=%s, Coordinator=%s" % [
		army_manager != null, army_inventory != null, equipment_coordinator != null
	])

# ALTERNATIVE: UnifiedUIManager also looks for this method
func refresh_display():
	"""Refresh the entire display - called by UnifiedUIManager"""
	print("ArmyEquipmentMenu: refresh_display() called")
	
	if not army_manager or not army_inventory:
		print("Missing dependencies, attempting to find them...")
		_find_dependencies()
		
		if not army_manager or not army_inventory:
			print("Still missing dependencies after retry")
			return
	
	_update_stats()
	_update_unit_list()
	_update_inventory_list()
	
	print("ArmyEquipmentMenu: refresh_display() complete")

# OPTIONAL: Cleanup method
func cleanup():
	"""Called when menu closes"""
	# Clear any temporary state
	selected_unit_id = ""
	pending_confirmation_action = Callable()
	
	# Hide confirmation dialog if open
	if confirmation_dialog and confirmation_dialog.visible:
		confirmation_dialog.hide()
	
	print("ArmyEquipmentMenu: Cleanup complete")

# =============================================================================
# CLOSE BUTTON HANDLING - FIXED FOR MENUMANAGER
# =============================================================================
func _on_close_pressed():
	"""Handle close button press - properly integrated with MenuManager"""
	print("ArmyEquipmentMenu: Close button pressed")
	
	# Method 1: Use EventBus to request close (recommended)
	if EventBus.has_signal("menu_close_requested"):
		EventBus.menu_close_requested.emit()
	else:
		# Method 2: Try to get MenuManager directly
		var menu_manager = get_node_or_null("/root/MenuManager")
		if menu_manager:
			menu_manager.close_current_menu()
		else:
			# Last resort: close directly but warn
			print("Warning: MenuManager not found, closing directly")
			hide()
	
	# Still emit your signal for any listeners
	menu_closed.emit()

# =============================================================================
# REST OF THE ORIGINAL CODE WITH MINOR FIXES
# =============================================================================

func _setup_bulk_actions():
	"""Setup bulk action buttons"""
	if not bulk_actions_container:
		return
	
	# Clear existing buttons
	for child in bulk_actions_container.get_children():
		child.queue_free()
	
	# Remove All Equipment button
	var remove_all_btn = Button.new()
	remove_all_btn.text = "Remove All Equipment"
	remove_all_btn.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	remove_all_btn.pressed.connect(_on_remove_all_equipment_pressed)
	bulk_actions_container.add_child(remove_all_btn)
	
	# Refresh Display button
	var refresh_btn = Button.new()
	refresh_btn.text = "Refresh Display"
	refresh_btn.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	refresh_btn.pressed.connect(refresh_display)
	bulk_actions_container.add_child(refresh_btn)

# =============================================================================
# DISPLAY MANAGEMENT
# =============================================================================

func _update_stats():
	"""Update the stats display"""
	if not army_manager:
		print("Cannot update stats: army_manager not available")
		return
	
	var recruited_units = army_manager.get_recruited_units()
	var equipped_count = _count_equipped_items()
	var unequipped_count = _count_unequipped_units()
	var divinity = 0
	
	if army_inventory and army_inventory.has_method("get_Divinity"):
		divinity = army_inventory.get_Divinity()
	
	# Update labels with null checks
	if total_units_label:
		total_units_label.text = str(recruited_units.size())
	else:
		print("Warning: total_units_label not found")
		
	if equipped_items_label:
		equipped_items_label.text = str(equipped_count)
	else:
		print("Warning: equipped_items_label not found")
		
	if unequipped_units_label:
		unequipped_units_label.text = str(unequipped_count)
	else:
		print("Warning: unequipped_units_label not found")
		
	if divinity_label:
		divinity_label.text = str(divinity)
	else:
		print("Warning: divinity_label not found")

func _update_unit_list():
	"""Update the list of units with their equipment"""
	print("=== UPDATING UNIT LIST ===")
	print("unit_list node: %s" % (unit_list != null))
	print("army_manager: %s" % (army_manager != null))
	
	if not unit_list:
		push_error("ArmyEquipmentMenu: unit_list node not found!")
		return
		
	if not army_manager:
		push_error("ArmyEquipmentMenu: army_manager not available!")
		return
	
	# Clear existing items first
	print("Clearing existing children...")
	for child in unit_list.get_children():
		child.queue_free()
	
	# Wait for cleanup
	await get_tree().process_frame
	
	var recruited_units = army_manager.get_recruited_units()
	print("Found %d recruited units: %s" % [recruited_units.size(), str(recruited_units)])
	
	if recruited_units.is_empty():
		print("No units found - adding 'no units' label")
		var no_units_label = Label.new()
		no_units_label.text = "No recruited units found"
		no_units_label.add_theme_color_override("font_color", Color.GRAY)
		unit_list.add_child(no_units_label)
		return
	
	# Check PackedScene assignment
	print("unit_equipment_list_item assigned: %s" % (unit_equipment_list_item != null))
	
	if not unit_equipment_list_item:
		print("Using fallback unit items (no PackedScene)")
		_create_fallback_unit_items(recruited_units)
	else:
		print("Using PackedScene unit items")
		_create_packaged_unit_items(recruited_units)
	
	# Final verification
	var final_child_count = unit_list.get_child_count()
	print("Final child count: %d" % final_child_count)
	print("=== UNIT LIST UPDATE COMPLETE ===")

func _create_fallback_unit_items(recruited_units: Array):
	"""Create simple fallback unit items - guaranteed to work"""
	print("Creating fallback unit items for %d units" % recruited_units.size())
	
	for unit_id in recruited_units:
		print("Creating fallback item for: %s" % unit_id)
		
		# Main container
		var container = VBoxContainer.new()
		container.name = "FallbackItem_" + unit_id
		container.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
		
		# Header row
		var header_row = HBoxContainer.new()
		
		# Get unit data safely
		var unit_name = unit_id
		var unit_data = army_manager.get_unit_display_data(unit_id)
		if unit_data.has("name"):
			unit_name = unit_data.name
		
		# Unit label with styling
		var unit_label = Label.new()
		unit_label.text = "[%s]" % unit_name
		unit_label.custom_minimum_size.x = 120
		unit_label.add_theme_color_override("font_color", Color.CYAN)
		header_row.add_child(unit_label)
		
		# Status
		var status_label = Label.new()
		if army_manager.has_method("is_alive"):
			var is_alive = army_manager.is_alive(unit_id)
			status_label.text = "ALIVE" if is_alive else "DEAD"
			status_label.add_theme_color_override("font_color", 
				Color.GREEN if is_alive else Color.RED)
		else:
			status_label.text = "UNKNOWN"
			status_label.add_theme_color_override("font_color", Color.YELLOW)
		header_row.add_child(status_label)
		
		# Equipment button
		var equip_button = Button.new()
		equip_button.text = "Manage Equipment"
		equip_button.custom_minimum_size.x = 120
		equip_button.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
		equip_button.pressed.connect(_on_unit_equipment_requested.bind(unit_id))
		header_row.add_child(equip_button)
		
		container.add_child(header_row)
		
		# Equipment summary row
		var summary_row = HBoxContainer.new()
		var summary_label = Label.new()
		summary_label.text = "    Equipment: " + _get_unit_equipment_summary(unit_id)
		summary_label.add_theme_color_override("font_color", Color.GRAY)
		summary_row.add_child(summary_label)
		container.add_child(summary_row)
		
		# Separator
		var separator = HSeparator.new()
		container.add_child(separator)
		
		# Add to list
		unit_list.add_child(container)
		print("Added fallback item for %s (visible: %s)" % [unit_id, container.visible])

func _create_packaged_unit_items(recruited_units: Array):
	"""Create unit items using PackedScene with process mode fix"""
	print("Creating packaged unit items for %d units" % recruited_units.size())
	
	for unit_id in recruited_units:
		print("Creating packaged item for: %s" % unit_id)
		
		var list_item = unit_equipment_list_item.instantiate()
		
		if not list_item:
			push_error("Failed to instantiate unit_equipment_list_item for %s" % unit_id)
			continue
		
		# CRITICAL: Set process mode for pause compatibility
		list_item.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
		
		# Add to tree first
		unit_list.add_child(list_item)
		print("Added to tree: %s" % unit_id)
		
		# Setup after adding to tree
		if list_item.has_method("setup_unit"):
			list_item.setup_unit(unit_id, army_manager)
			print("Setup completed for: %s" % unit_id)
		else:
			push_error("unit_equipment_list_item missing setup_unit() method")
			list_item.queue_free()
			continue
		
		# Connect signals
		if list_item.has_signal("equipment_requested"):
			list_item.equipment_requested.connect(_on_unit_equipment_requested)
			print("Connected signals for: %s" % unit_id)

func _get_unit_equipment_summary(unit_id: String) -> String:
	"""Get a summary of unit's equipment"""
	var equipment_comp = army_manager.get_unit_component(unit_id, "equipment")
	if not equipment_comp:
		return "(No equipment component)"
	
	var equipped_count = 0
	if equipment_comp.get("equipped_blood_item"):
		equipped_count += 1
	
	if equipment_comp.has("equipped_accessories"):
		for accessory in equipment_comp.equipped_accessories:
			if accessory:
				equipped_count += 1
	
	return "(%d items equipped)" % equipped_count

func _on_unit_equipment_requested(unit_id: String):
	"""Handle when a unit equipment list item requests to open equipment menu"""
	print("ArmyEquipmentMenu: Equipment requested for unit: %s" % unit_id)
	
	# Emit signal to open unit equipment menu
	if EventBus.has_signal("equipment_requested"):
		EventBus.equipment_requested.emit(unit_id)

# [Rest of the methods remain the same - just adding the interface fixes]
# =============================================================================
# REMAINING METHODS (same as original, just showing key ones)
# =============================================================================

func _update_inventory_list():
	"""Update the inventory list with better error handling"""
	if not inventory_list:
		print("Cannot update inventory: inventory_list not found")
		return
		
	if not army_inventory:
		print("Cannot update inventory: army_inventory not available")
		return
	
	# Clear existing inventory display
	for child in inventory_list.get_children():
		child.queue_free()
	
	await get_tree().process_frame
	
	# Check if inventory methods exist
	var blood_items = []
	var accessories = []
	var ability_books = []
	
	if army_inventory.has_method("get_all_blood_items"):
		blood_items = army_inventory.get_all_blood_items()
	else:
		print("Warning: army_inventory missing get_all_blood_items()")
	
	if army_inventory.has_method("get_all_accessories"):
		accessories = army_inventory.get_all_accessories()
	else:
		print("Warning: army_inventory missing get_all_accessories()")
	
	if army_inventory.has_method("get_all_ability_books"):
		ability_books = army_inventory.get_all_ability_books()
	else:
		print("Warning: army_inventory missing get_all_ability_books()")
	
	# Add inventory sections
	_add_inventory_section("Blood Items", blood_items)
	_add_inventory_section("Accessories", accessories)
	_add_inventory_section("Ability Books", ability_books)

func _add_inventory_section(section_name: String, items: Array):
	"""Add a section to the inventory display"""
	if not inventory_list:
		return
	
	# Section header
	var header_label = Label.new()
	header_label.text = "%s (%d)" % [section_name, items.size()]
	header_label.add_theme_color_override("font_color", Color.YELLOW)
	inventory_list.add_child(header_label)
	
	# Items
	for item in items:
		var item_container = _create_inventory_item_display(item)
		inventory_list.add_child(item_container)
	
	# Separator
	var separator = HSeparator.new()
	inventory_list.add_child(separator)

func _create_inventory_item_display(item) -> Control:
	"""Create display for an inventory item"""
	var container = HBoxContainer.new()
	
	# Item name
	var item_label = Label.new()
	if item.has("name"):
		item_label.text = "  " + item.name
	elif item.has("book"):
		item_label.text = "  %s x%d" % [item.book.name, item.quantity]
	else:
		item_label.text = "  " + str(item)
	
	container.add_child(item_label)
	
	return container

# =============================================================================
# UTILITY METHODS
# =============================================================================
func _count_equipped_items() -> int:
	"""Count total equipped items across all units"""
	if not army_manager:
		return 0
	
	var count = 0
	var recruited_units = army_manager.get_recruited_units()
	
	for unit_id in recruited_units:
		var equipment_comp = army_manager.get_unit_component(unit_id, "equipment")
		if equipment_comp:
			if equipment_comp.equipped_blood_item:
				count += 1
			for accessory in equipment_comp.equipped_accessories:
				if accessory:
					count += 1
	
	return count

func _count_unequipped_units() -> int:
	"""Count units with no equipment"""
	if not army_manager:
		return 0
	
	var count = 0
	var recruited_units = army_manager.get_recruited_units()
	
	for unit_id in recruited_units:
		var equipment_comp = army_manager.get_unit_component(unit_id, "equipment")
		if equipment_comp:
			var has_equipment = equipment_comp.equipped_blood_item != null
			for accessory in equipment_comp.equipped_accessories:
				if accessory:
					has_equipment = true
					break
			
			if not has_equipment:
				count += 1
	
	return count

# =============================================================================
# EVENT HANDLERS
# =============================================================================
func _on_remove_all_equipment_pressed():
	"""Handle remove all equipment button"""
	var message = "Remove ALL equipment from ALL units?\nThis will return all items to inventory."
	_show_confirmation_dialog(message, _remove_all_equipment)

func _on_equipment_changed(unit_id: String, slot: String = "", item = null):
	"""Handle equipment change events from EventBus"""
	# Refresh the display when equipment changes
	call_deferred("refresh_display")

# =============================================================================
# CONFIRMATION DIALOG
# =============================================================================
func _show_confirmation_dialog(message: String, action: Callable):
	"""Show confirmation dialog for dangerous actions"""
	if not confirmation_dialog:
		return
	
	confirmation_dialog.dialog_text = message
	pending_confirmation_action = action
	
	# Connect the confirmed signal if not already connected
	if not confirmation_dialog.confirmed.is_connected(_on_confirmation_confirmed):
		confirmation_dialog.confirmed.connect(_on_confirmation_confirmed)
	
	confirmation_dialog.popup_centered()

func _on_confirmation_confirmed():
	"""Handle confirmation dialog confirmed"""
	if pending_confirmation_action.is_valid():
		pending_confirmation_action.call()
		pending_confirmation_action = Callable()

# =============================================================================
# BULK OPERATIONS
# =============================================================================
func _remove_all_equipment():
	"""Remove all equipment from all units"""
	if not army_manager:
		return
	
	var recruited_units = army_manager.get_recruited_units()
	var items_removed = 0
	
	for unit_id in recruited_units:
		var removed_count = _remove_unit_equipment_internal(unit_id)
		items_removed += removed_count
	
	print("ArmyEquipmentMenu: Removed %d items from %d units" % [items_removed, recruited_units.size()])
	refresh_display()

func _remove_unit_equipment_internal(unit_id: String) -> int:
	"""Internal method to remove equipment and return to inventory"""
	var equipment_comp = army_manager.get_unit_component(unit_id, "equipment")
	if not equipment_comp:
		return 0
	
	var items_removed = 0
	
	# Remove blood item
	if equipment_comp.equipped_blood_item:
		var item = equipment_comp.equipped_blood_item
		if army_inventory.add_blood_item(item):
			equipment_comp.equipped_blood_item = null
			items_removed += 1
	
	# Remove accessories
	for i in range(equipment_comp.equipped_accessories.size()):
		var accessory = equipment_comp.equipped_accessories[i]
		if accessory:
			if army_inventory.add_accessory(accessory):
				equipment_comp.equipped_accessories[i] = null
				items_removed += 1
	
	# Emit equipment change event
	equipment_changed.emit(unit_id)
	
	return items_removed

# =============================================================================
# DEBUG METHODS
# =============================================================================
func debug_menu_state():
	"""Debug current menu state"""
	print("=== ARMY EQUIPMENT MENU DEBUG ===")
	print("Visible: %s" % visible)
	print("Process Mode: %s" % process_mode)
	print("Dependencies:")
	print("  army_manager: %s" % (army_manager != null))
	print("  army_inventory: %s" % (army_inventory != null))
	print("  equipment_coordinator: %s" % (equipment_coordinator != null))
	print("Node References:")
	print("  unit_list: %s" % (unit_list != null))
	print("  inventory_list: %s" % (inventory_list != null))
	print("  close_button: %s" % (close_button != null))
	if unit_list:
		print("  unit_list children: %d" % unit_list.get_child_count())
	print("===================================")

func _input(event):
	"""Debug input handler"""
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F9:
				debug_menu_state()
			KEY_F6:
				test_autoloader_access()
			KEY_F7:
				force_refresh_with_autoloaders()
			KEY_F8:
				print("=== QUICK STATUS ===")
				print("Visible: %s" % visible)
				print("Process mode: %s" % process_mode)
				print("Game paused: %s" % get_tree().paused)
				print("unit_list: %s" % (unit_list != null))
				print("army_manager: %s" % (army_manager != null))
				if unit_list:
					print("unit_list children: %d" % unit_list.get_child_count())
				print("==================")

func test_autoloader_access():
	"""Test if autoloaders are accessible"""
	print("=== TESTING AUTOLOADER ACCESS ===")
	
	print("ArmyManager autoloader: %s" % (ArmyManager != null))
	if ArmyManager:
		print("ArmyManager path: %s" % ArmyManager.get_path())
		print("ArmyManager has get_recruited_units(): %s" % ArmyManager.has_method("get_recruited_units"))
		var units = ArmyManager.get_recruited_units()
		print("Recruited units: %s" % str(units))
	
	print("ArmyInventory autoloader: %s" % (ArmyInventory != null))
	if ArmyInventory:
		print("ArmyInventory path: %s" % ArmyInventory.get_path())
	
	print("Current army_manager reference: %s" % (army_manager != null))
	print("Current army_inventory reference: %s" % (army_inventory != null))
	
	print("================================")

func force_refresh_with_autoloaders():
	"""Force refresh using direct autoloader access"""
	print("=== FORCE REFRESH WITH AUTOLOADERS ===")
	
	# Direct assignment
	army_manager = ArmyManager
	army_inventory = ArmyInventory
	
	print("Assigned autoloaders directly")
	print("army_manager: %s" % (army_manager != null))
	print("army_inventory: %s" % (army_inventory != null))
	
	if army_manager and unit_list:
		print("Forcing unit list update...")
		_update_unit_list()
	else:
		print("Cannot update - missing references")
	
	print("=================================")
