# =============================================================================
# INDIVIDUAL UNIT EQUIPMENT MENU MANAGER - UI Layer
# =============================================================================
# Handles ONLY presentation and user interactions
# Delegates all business logic to UnitEquipmentCoordinator
# Listens to EventBus for UI requests and coordinator events
# =============================================================================

extends Control
class_name IndividualUnitEquipmentMenuManager

# =============================================================================
# NODE REFERENCES
# =============================================================================
@onready var unit_portrait: TextureRect = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/HeaderContainer/PortraitRect
@onready var unit_name_label: Label = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/HeaderContainer/InfoContainer/NameLabel
@onready var unit_level_label: Label = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/HeaderContainer/InfoContainer/LevelLabel
@onready var unit_bloodline_label: Label = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/HeaderContainer/InfoContainer/BloodlineLabel
@onready var blood_item_slot: Button = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/EquipmentContainer/BloodItemSlot
@onready var accessory1_slot: Button = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/EquipmentContainer/Accessory1Slot
@onready var accessory2_slot: Button = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/EquipmentContainer/Accessory2Slot
@onready var base_stats_label: Label = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/StatsContainer/BaseStatsLabel
@onready var equipment_stats_label: Label = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/StatsContainer/EquipmentStatsLabel
@onready var total_stats_label: Label = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/StatsContainer/TotalStatsLabel
@onready var close_button: Button = $HSplitContainer/LeftPanel/UnitInfoPanel/UnitInfoContainer/CloseButton
@onready var inventory_container: VBoxContainer = $HSplitContainer/RightPanel/InventoryPanel/InventoryContainer

# =============================================================================
# DEPENDENCIES - Updated to export coordinator
# =============================================================================
@export_group("System References")
@export var equipment_coordinator: UnitEquipmentCoordinator
var army_manager: Node
var army_inventory: Node

# =============================================================================
# STATE
# =============================================================================
var current_unit_id: String = ""
var current_unit_data: Dictionary = {}

# =============================================================================
# SIGNALS
# =============================================================================
signal equipment_menu_closed()

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	_find_dependencies()
	_connect_ui_signals()
	_connect_event_bus()
	_connect_coordinator_signals()
	visible = false
	
	print("IndividualUnitEquipmentMenuManager: UI ready and listening")

func _find_dependencies():
	"""Find system dependencies"""
	army_manager = get_node_or_null("/root/ArmyManager")
	if not army_manager:
		army_manager = ArmyManager
	
	army_inventory = get_node_or_null("/root/ArmyInventory")
	
	if not equipment_coordinator:
		push_error("IndividualUnitEquipmentMenuManager: UnitEquipmentCoordinator not assigned in Inspector!")
		
func _connect_ui_signals():
	"""Connect UI element signals"""
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
	
	if blood_item_slot:
		blood_item_slot.pressed.connect(_on_blood_item_slot_pressed)
	if accessory1_slot:
		accessory1_slot.pressed.connect(_on_accessory_slot_pressed.bind(0))
	if accessory2_slot:
		accessory2_slot.pressed.connect(_on_accessory_slot_pressed.bind(1))

func _connect_event_bus():
	"""Connect to EventBus for UI requests"""
	if EventBus and EventBus.has_signal("equipment_requested"):
		if not EventBus.equipment_requested.is_connected(_on_equipment_ui_requested):
			EventBus.equipment_requested.connect(_on_equipment_ui_requested)
		print("IndividualUnitEquipmentMenuManager: Connected to EventBus.equipment_requested")

func _connect_coordinator_signals():
	"""Connect to coordinator for business events"""
	if equipment_coordinator:
		if not equipment_coordinator.equipment_changed.is_connected(_on_equipment_changed):
			equipment_coordinator.equipment_changed.connect(_on_equipment_changed)
		
		if not equipment_coordinator.equipment_operation_failed.is_connected(_on_equipment_operation_failed):
			equipment_coordinator.equipment_operation_failed.connect(_on_equipment_operation_failed)

# =============================================================================
# EVENTBUS HANDLERS
# =============================================================================
func _on_equipment_ui_requested(unit_id: String):
	"""Handle equipment UI request from EventBus"""
	print("IndividualUnitEquipmentMenuManager: Equipment UI requested for: %s" % unit_id)
	
	if unit_id.is_empty():
		print("IndividualUnitEquipmentMenuManager: Cannot open - empty unit_id")
		return
	
	# Close current menu if different unit
	if visible and current_unit_id != unit_id:
		close_menu()
	
	# Open for the requested unit
	open_for_unit(unit_id)

# =============================================================================
# COORDINATOR EVENT HANDLERS
# =============================================================================
func _on_equipment_changed(unit_id: String, slot_type: String, old_item, new_item):
	"""Handle equipment change from coordinator"""
	# Refresh display if this is our current unit
	if visible and current_unit_id == unit_id:
		_refresh_display()
		print("IndividualUnitEquipmentMenuManager: Equipment changed - %s slot %s" % [unit_id, slot_type])

func _on_equipment_operation_failed(unit_id: String, operation: String, reason: String):
	"""Handle equipment operation failure"""
	if visible and current_unit_id == unit_id:
		_show_error_message("Equipment operation failed: %s" % reason)
		print("IndividualUnitEquipmentMenuManager: Operation failed - %s: %s" % [operation, reason])

# =============================================================================
# UI MANAGEMENT
# =============================================================================
func open_for_unit(unit_id: String):
	"""Open equipment menu for specific unit"""
	if not army_manager:
		print("IndividualUnitEquipmentMenuManager: Cannot open - ArmyManager missing")
		return
	
	current_unit_id = unit_id
	
	# Get unit data for display
	var unit_data = army_manager.get_unit_display_data(unit_id)
	if unit_data.is_empty():
		print("IndividualUnitEquipmentMenuManager: No data found for unit: %s" % unit_id)
		return
	
	current_unit_data = unit_data
	_update_display(unit_data)
	visible = true
	
	print("IndividualUnitEquipmentMenuManager: Opened for unit %s" % unit_id)

func close_menu():
	"""Close the equipment menu"""
	visible = false
	var closed_unit_id = current_unit_id
	current_unit_id = ""
	current_unit_data.clear()
	
	equipment_menu_closed.emit()
	print("IndividualUnitEquipmentMenuManager: Closed for unit %s" % closed_unit_id)

# =============================================================================
# DISPLAY UPDATES
# =============================================================================
func _update_display(unit_data: Dictionary):
	"""Update complete display with unit data"""
	if unit_data.is_empty():
		_show_no_data_message()
		return
	
	_update_unit_info(unit_data)
	_update_equipment_slots(unit_data)
	_update_stats_display(unit_data)
	_update_inventory_display()

func _update_unit_info(unit_data: Dictionary):
	"""Update unit information section"""
	if unit_name_label:
		var name = unit_data.get("name", current_unit_id)
		if unit_data.has("identity") and unit_data.identity.has("unit_title"):
			var title = unit_data.identity.unit_title
			if not title.is_empty():
				name = "%s %s" % [title, name]
		unit_name_label.text = name
	
	if unit_level_label:
		var level = unit_data.get("level", 1)
		unit_level_label.text = "Level: %d" % level
	
	if unit_bloodline_label:
		var bloodline = "Unknown"
		if unit_data.has("identity"):
			bloodline = unit_data.identity.get("bloodline_name", "Unknown")
		unit_bloodline_label.text = "Bloodline: %s" % bloodline
	
	_update_portrait(unit_data)

func _update_portrait(unit_data: Dictionary):
	"""Update unit portrait"""
	if not unit_portrait:
		return
	
	var portrait_texture = null
	if unit_data.has("identity"):
		portrait_texture = unit_data.identity.get("portrait", null)
		if not portrait_texture:
			portrait_texture = unit_data.identity.get("icon", null)
	
	if portrait_texture:
		unit_portrait.texture = portrait_texture
	else:
		unit_portrait.texture = null
	
	unit_portrait.custom_minimum_size = Vector2(128, 128)
	unit_portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	unit_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

func _update_equipment_slots(unit_data: Dictionary):
	"""Update equipment slot buttons"""
	var equipment_data = unit_data.get("equipment", {})
	
	# Blood item slot
	if blood_item_slot:
		var blood_item = equipment_data.get("blood_item", null)
		if blood_item:
			blood_item_slot.text = str(blood_item.get("name", "Unknown Blood Item"))
			blood_item_slot.modulate = Color.WHITE
			blood_item_slot.tooltip_text = "Click to unequip: %s" % blood_item.name
		else:
			blood_item_slot.text = "No Blood Item"
			blood_item_slot.modulate = Color.GRAY
			blood_item_slot.tooltip_text = "No blood item equipped"
	
	# Accessory slots
	var accessories = equipment_data.get("accessories", [])
	
	if accessory1_slot:
		if accessories.size() > 0 and accessories[0] != null:
			accessory1_slot.text = str(accessories[0].get("name", "Unknown Accessory"))
			accessory1_slot.modulate = Color.WHITE
			accessory1_slot.tooltip_text = "Click to unequip: %s" % accessories[0].name
		else:
			accessory1_slot.text = "No Accessory"
			accessory1_slot.modulate = Color.GRAY
			accessory1_slot.tooltip_text = "No accessory equipped in slot 1"
	
	if accessory2_slot:
		if accessories.size() > 1 and accessories[1] != null:
			accessory2_slot.text = str(accessories[1].get("name", "Unknown Accessory"))
			accessory2_slot.modulate = Color.WHITE
			accessory2_slot.tooltip_text = "Click to unequip: %s" % accessories[1].name
		else:
			accessory2_slot.text = "No Accessory"
			accessory2_slot.modulate = Color.GRAY
			accessory2_slot.tooltip_text = "No accessory equipped in slot 2"

func _update_stats_display(unit_data: Dictionary):
	"""Update stats comparison display"""
	var base_stats = _get_unit_base_stats(unit_data)
	var equipment_stats = _get_equipment_stats(unit_data)
	var total_stats = _calculate_total_stats(base_stats, equipment_stats)
	
	if base_stats_label:
		base_stats_label.text = _format_stats_text("Base Stats", base_stats)
	
	if equipment_stats_label:
		equipment_stats_label.text = _format_stats_text("Equipment Bonus", equipment_stats)
	
	if total_stats_label:
		total_stats_label.text = _format_stats_text("Total Stats", total_stats)

func _update_inventory_display():
	"""Update inventory panel with available items"""
	if not inventory_container or not army_inventory:
		return
	
	# Clear existing items
	for child in inventory_container.get_children():
		child.queue_free()
	
	# Add blood items
	_add_inventory_section("Blood Items", army_inventory.get_all_blood_items(), "blood_item")
	
	# Add accessories
	_add_inventory_section("Accessories", army_inventory.get_all_accessories(), "accessory")

func _add_inventory_section(section_name: String, items: Array, item_type: String):
	"""Add inventory section with items"""
	if not inventory_container:
		return
	
	# Section header
	var header = Label.new()
	header.text = "%s (%d available)" % [section_name, items.size()]
	header.add_theme_color_override("font_color", Color.YELLOW)
	inventory_container.add_child(header)
	
	# Items
	for item in items:
		var item_button = _create_inventory_item_button(item, item_type)
		if item_button:
			inventory_container.add_child(item_button)
	
	# Separator
	var separator = HSeparator.new()
	inventory_container.add_child(separator)

func _create_inventory_item_button(item, item_type: String) -> Button:
	"""Create button for inventory item"""
	var button = Button.new()
	button.text = str(item.get("name", "Unknown Item"))
	button.pressed.connect(_on_inventory_item_selected.bind(item, item_type))
	button.tooltip_text = "Click to equip this %s" % item_type.replace("_", " ")
	return button

# =============================================================================
# UI EVENT HANDLERS - Just emit requests to coordinator
# =============================================================================
func _on_close_pressed():
	"""Handle close button"""
	close_menu()

func _on_blood_item_slot_pressed():
	"""Handle blood item slot click - request unequip through coordinator"""
	if equipment_coordinator:
		equipment_coordinator.unequip_blood_item(current_unit_id)

func _on_accessory_slot_pressed(slot_index: int):
	"""Handle accessory slot click - request unequip through coordinator"""
	if equipment_coordinator:
		equipment_coordinator.unequip_accessory(current_unit_id, slot_index)

func _on_inventory_item_selected(item, item_type: String):
	"""Handle inventory item selection - request equip through coordinator"""
	if not equipment_coordinator:
		return
	
	match item_type:
		"blood_item":
			equipment_coordinator.equip_blood_item(current_unit_id, item)
		"accessory":
			equipment_coordinator.equip_accessory(current_unit_id, item)

# =============================================================================
# UI UTILITY METHODS
# =============================================================================
func _refresh_display():
	"""Refresh display with current unit data"""
	if current_unit_id.is_empty() or not army_manager:
		return
	
	var unit_data = army_manager.get_unit_display_data(current_unit_id)
	current_unit_data = unit_data
	_update_display(unit_data)

func _show_error_message(message: String):
	"""Show error message to user (could be expanded to use proper UI)"""
	print("Equipment UI Error: %s" % message)
	# TODO: Show actual error dialog/toast

func _show_no_data_message():
	"""Show message when no unit data available"""
	if unit_name_label:
		unit_name_label.text = "No Unit Data"
	if unit_level_label:
		unit_level_label.text = "Level: ?"
	if unit_bloodline_label:
		unit_bloodline_label.text = "Bloodline: Unknown"

# =============================================================================
# DISPLAY CALCULATION HELPERS
# =============================================================================
func _get_unit_base_stats(unit_data: Dictionary) -> Dictionary:
	"""Get unit's base stats"""
	return unit_data.get("base_stats", {
		"hp": 100, "attack": 10, "defense": 5, "speed": 8
	})

func _get_equipment_stats(unit_data: Dictionary) -> Dictionary:
	"""Calculate equipment stat bonuses"""
	var equipment_stats = {"hp": 0, "attack": 0, "defense": 0, "speed": 0}
	
	if not unit_data.has("equipment"):
		return equipment_stats
	
	var equipment = unit_data.equipment
	
	# Blood item stats
	if equipment.has("blood_item") and equipment.blood_item:
		var blood_item = equipment.blood_item
		if blood_item.has("stats"):
			for stat_name in blood_item.stats:
				if equipment_stats.has(stat_name):
					equipment_stats[stat_name] += blood_item.stats[stat_name]
	
	# Accessory stats
	if equipment.has("accessories"):
		for accessory in equipment.accessories:
			if accessory and accessory.has("stats"):
				for stat_name in accessory.stats:
					if equipment_stats.has(stat_name):
						equipment_stats[stat_name] += accessory.stats[stat_name]
	
	return equipment_stats

func _calculate_total_stats(base_stats: Dictionary, equipment_stats: Dictionary) -> Dictionary:
	"""Calculate total stats (base + equipment)"""
	var total_stats = base_stats.duplicate()
	for stat_name in equipment_stats:
		if total_stats.has(stat_name):
			total_stats[stat_name] += equipment_stats[stat_name]
	return total_stats

func _format_stats_text(title: String, stats: Dictionary) -> String:
	"""Format stats for display"""
	var text = title + ":\n"
	for stat_name in stats:
		text += "  %s: %d\n" % [stat_name.capitalize(), stats[stat_name]]
	return text.trim_suffix("\n")
