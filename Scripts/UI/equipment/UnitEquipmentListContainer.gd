# =============================================================================
# ITEM/EQUIPMENT UI FLOW
# =============================================================================
# Hierarchy:
#   UnitEquipmentListContainer
#       └── UnitEquipmentListItems (preview card for each unit's loadout)
#            • Displays a unit's equipped items
#            • Emits a signal when clicked to open that unit's equipment menu
#
#   UnitEquipmentMenu (per-unit controller)
#       • Handles selecting/changing personal equipment for one unit
#       • Also handles "using" an item on the unit
#       • Owns InventoryItemButton nodes
#
#   InventoryItemButton
#       • Represents a single item in the inventory UI
#       • Emits item data (id, metadata) on press
#
# Flow:
#   - Player clicks a UnitEquipmentListItem → signal to open UnitEquipmentMenu
#   - Inside UnitEquipmentMenu, InventoryItemButtons emit their item_id/data
#   - UnitEquipmentMenu consumes that signal to equip, unequip, or use items
#   - Visual updates bubble back up to UnitEquipmentListContainer
#
# In short:
# List container → opens per-unit menu → per-unit menu owns item buttons → 
# item buttons emit item data on interaction → menu applies logic to unit.
# =============================================================================
extends Control
class_name UnitEquipmentListContainer

# =============================================================================
# NODE REFERENCES
# =============================================================================
@onready var scroll_container: ScrollContainer = $VBoxContainer/ScrollContainer
@onready var unit_list_container: VBoxContainer = $VBoxContainer/ScrollContainer/UnitListContainer
@onready var unequip_all_button: Button = $VBoxContainer/HeaderContainer/HBoxContainer/ButtonContainer/UnequipAllButton
@onready var refresh_button: Button = $VBoxContainer/HeaderContainer/HBoxContainer/ButtonContainer/RefreshButton
@onready var status_label: Label = $VBoxContainer/HeaderContainer/HBoxContainer/StatusLabel

# =============================================================================
# EXPORTS AND DEPENDENCIES
# =============================================================================
@export var unit_list_item_scene: PackedScene  # Assign UnitEquipmentListItem.tscn in inspector
var army_manager: Node
var equipment_manager: Node  # Add reference to your equipment system

# =============================================================================
# PROPERTIES
# =============================================================================
var unit_list_items: Dictionary = {}  # unit_id -> UnitEquipmentListItem instance
var selected_unit_id: String = ""
var is_refreshing: bool = false

# =============================================================================
# SIGNALS
# =============================================================================
signal unit_selected_for_equipment(unit_id: String)
signal all_units_unequipped()

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	_find_dependencies()
	_connect_signals()
	call_deferred("refresh_unit_list")

func _find_dependencies():
	# Since ArmyManager is autoloaded, reference it directly
	army_manager = ArmyManager
	equipment_manager = get_node_or_null("/root/EquipmentManager")
	
	if not army_manager:
		_update_status("ERROR: ArmyManager autoload not found")
		push_error("UnitEquipmentListContainer: ArmyManager autoload not found")
	
	if not equipment_manager:
		_update_status("WARNING: EquipmentManager not found - unequip all disabled")
		if unequip_all_button:
			unequip_all_button.disabled = true

func _connect_signals():
	"""Connect UI and system signals"""
	if unequip_all_button:
		unequip_all_button.pressed.connect(_on_unequip_all_pressed)
	
	if refresh_button:
		refresh_button.pressed.connect(_on_refresh_pressed)
	
	# Connect to EventBus for equipment changes if available
	if EventBus.has_signal("equipment_equipped"):
		EventBus.equipment_equipped.connect(_on_equipment_changed)
	if EventBus.has_signal("equipment_unequipped"):
		EventBus.equipment_unequipped.connect(_on_equipment_changed)

# =============================================================================
# UNIT LIST MANAGEMENT
# =============================================================================
func refresh_unit_list():
	"""Refresh the complete unit list from ArmyManager"""
	if is_refreshing:
		return
	
	if not army_manager:
		_update_status("Cannot refresh: ArmyManager missing")
		return
	
	if not unit_list_item_scene:
		_update_status("Cannot refresh: unit_list_item_scene not assigned")
		return
	
	is_refreshing = true
	_update_status("Refreshing unit list...")
	
	# Clear existing items
	_clear_unit_list()
	
	# Get recruited units from ArmyManager
	var recruited_units = army_manager.get_recruited_units()
	
	if recruited_units.is_empty():
		_update_status("No units in army")
		is_refreshing = false
		return
	
	# Create list items for each unit
	var created_count = 0
	for unit_id in recruited_units:
		if _create_unit_list_item(unit_id):
			created_count += 1
	
	_update_status("Loaded %d units" % created_count)
	is_refreshing = false

func _create_unit_list_item(unit_id: String) -> bool:
	"""Create and setup a unit list item"""
	if not unit_list_item_scene:
		return false
	
	# Instantiate the scene
	var item_instance = unit_list_item_scene.instantiate()
	if not item_instance:
		push_error("Failed to instantiate unit list item scene")
		return false
	
	# Add to container
	unit_list_container.add_child(item_instance)
	
	# Setup the item with army manager
	item_instance.setup_unit(unit_id, army_manager)
	
	# Connect item signals
	item_instance.equipment_requested.connect(_on_unit_equipment_requested)
	
	# Store reference
	unit_list_items[unit_id] = item_instance
	
	return true

func _clear_unit_list():
	"""Clear all existing unit list items"""
	# Remove all child nodes
	for child in unit_list_container.get_children():
		child.queue_free()
	
	# Clear references
	unit_list_items.clear()
	selected_unit_id = ""

func _refresh_single_unit(unit_id: String):
	"""Refresh a single unit's display"""
	if unit_list_items.has(unit_id):
		unit_list_items[unit_id].refresh_display()

# =============================================================================
# SELECTION MANAGEMENT
# =============================================================================
func set_selected_unit(unit_id: String):
	"""Set the currently selected unit with visual feedback"""
	# Deselect previous unit
	if not selected_unit_id.is_empty() and unit_list_items.has(selected_unit_id):
		unit_list_items[selected_unit_id].set_selected(false)
	
	# Select new unit
	selected_unit_id = unit_id
	if unit_list_items.has(unit_id):
		unit_list_items[unit_id].set_selected(true)
		_scroll_to_unit(unit_id)

func _scroll_to_unit(unit_id: String):
	"""Scroll to make the selected unit visible"""
	if not unit_list_items.has(unit_id) or not scroll_container:
		return
	
	var item = unit_list_items[unit_id]
	var item_position = item.position.y
	var container_height = scroll_container.size.y
	var scroll_position = max(0, item_position - container_height / 2)
	
	scroll_container.scroll_vertical = int(scroll_position)

# =============================================================================
# UNEQUIP ALL FUNCTIONALITY
# =============================================================================
func unequip_all_units():
	"""Unequip all equipment from all units in the army"""
	if not equipment_manager:
		_update_status("Cannot unequip: EquipmentManager missing")
		return
	
	if not army_manager:
		_update_status("Cannot unequip: ArmyManager missing")
		return
	
	_update_status("Unequipping all units...")
	unequip_all_button.disabled = true
	
	var recruited_units = army_manager.get_recruited_units()
	var successful_unequips = 0
	
	# Unequip each unit
	for unit_id in recruited_units:
		if _unequip_unit_all_items(unit_id):
			successful_unequips += 1
	
	# Refresh all displays
	for unit_id in unit_list_items.keys():
		_refresh_single_unit(unit_id)
	
	_update_status("Unequipped %d/%d units" % [successful_unequips, recruited_units.size()])
	unequip_all_button.disabled = false
	
	# Emit completion signal
	all_units_unequipped.emit()

func _unequip_unit_all_items(unit_id: String) -> bool:
	"""Unequip all items from a single unit"""
	if not equipment_manager:
		return false
	
	var success = true
	
	# Unequip blood item (adjust method name as needed)
	if equipment_manager.has_method("unequip_blood_item"):
		var result = equipment_manager.unequip_blood_item(unit_id)
		success = success and result
	elif equipment_manager.has_method("unequip_item"):
		# Alternative method name
		var result = equipment_manager.unequip_item(unit_id, "blood_item")
		success = success and result
	
	# Unequip accessories (adjust method names as needed)
	if equipment_manager.has_method("unequip_accessory"):
		# Unequip both accessory slots
		var result1 = equipment_manager.unequip_accessory(unit_id, 0)
		var result2 = equipment_manager.unequip_accessory(unit_id, 1)
		success = success and result1 and result2
	elif equipment_manager.has_method("unequip_item"):
		# Alternative method approach
		var result1 = equipment_manager.unequip_item(unit_id, "accessory_1")
		var result2 = equipment_manager.unequip_item(unit_id, "accessory_2")
		success = success and result1 and result2
	
	return success

# =============================================================================
# EVENT HANDLERS
# =============================================================================
func _on_unit_equipment_requested(unit_id: String):
	"""Handle when a unit requests equipment management"""
	set_selected_unit(unit_id)
	unit_selected_for_equipment.emit(unit_id)
	_update_status("Selected unit: %s for equipment" % unit_id)

func _on_unequip_all_pressed():
	"""Handle unequip all button press with confirmation"""
	_show_unequip_confirmation()

func _on_refresh_pressed():
	"""Handle refresh button press"""
	refresh_unit_list()

func _on_equipment_changed(unit_id: String, slot: String = "", item = null):
	"""Handle equipment change events - REMOVED since equipment only changes through this menu"""
	pass

# Add this new method for manual refresh after equipment changes
func refresh_after_equipment_change(unit_id: String = ""):
	"""Call this after making equipment changes through this menu"""
	if unit_id.is_empty():
		# Refresh all units
		refresh_unit_list()
	else:
		# Refresh specific unit
		_refresh_single_unit(unit_id)

# =============================================================================
# CONFIRMATION DIALOG
# =============================================================================
func _show_unequip_confirmation():
	"""Show confirmation dialog for unequip all operation"""
	var dialog = AcceptDialog.new()
	dialog.title = "Confirm Unequip All"
	dialog.dialog_text = "Are you sure you want to unequip all equipment from all units?\n\nThis action cannot be undone."
	
	# Add buttons
	dialog.add_cancel_button("Cancel")
	var confirm_button = dialog.add_button("Unequip All", true, "confirm")
	
	# Connect signals
	dialog.custom_action.connect(_on_unequip_confirmation)
	dialog.confirmed.connect(_on_unequip_confirmation.bind("confirm"))
	
	# Show dialog
	add_child(dialog)
	dialog.popup_centered()

func _on_unequip_confirmation(action: String = "confirm"):
	"""Handle unequip confirmation result"""
	if action == "confirm":
		unequip_all_units()

# =============================================================================
# UTILITY METHODS
# =============================================================================
func _update_status(message: String):
	"""Update status label and print to console"""
	if status_label:
		status_label.text = message
	print("UnitEquipmentListContainer: %s" % message)

func get_unit_count() -> int:
	"""Get number of units currently displayed"""
	return unit_list_items.size()

func get_selected_unit_id() -> String:
	"""Get the currently selected unit ID"""
	return selected_unit_id

func has_units() -> bool:
	"""Check if any units are currently displayed"""
	return not unit_list_items.is_empty()

# =============================================================================
# OPTIONAL FILTERING METHODS
# =============================================================================
func filter_by_availability(available_only: bool = true):
	"""Filter to show only available units"""
	if not army_manager:
		return
	
	for unit_id in unit_list_items.keys():
		var item = unit_list_items[unit_id]
		if available_only:
			item.visible = army_manager.is_available(unit_id)
		else:
			item.visible = true

func filter_by_name(search_term: String):
	"""Filter units by name search"""
	if search_term.is_empty():
		# Show all units
		for item in unit_list_items.values():
			item.visible = true
		return
	
	search_term = search_term.to_lower()
	
	for unit_id in unit_list_items.keys():
		var item = unit_list_items[unit_id]
		var unit_data = army_manager.get_unit_display_data(unit_id)
		var unit_name = unit_data.get("name", "").to_lower()
		
		item.visible = unit_name.contains(search_term)
