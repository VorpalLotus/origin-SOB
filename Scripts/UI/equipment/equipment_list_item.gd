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
class_name UnitEquipmentListItem

# =============================================================================
# NODE REFERENCES - AUTO-GENERATED
# =============================================================================
@onready var background_panel: Panel = $BackgroundPanel
@onready var portrait_rect: TextureRect = $HBoxContainer/PortraitRect
@onready var name_label: Label = $HBoxContainer/InfoContainer/NameLabel
@onready var bloodline_label: Label = $HBoxContainer/InfoContainer/BloodlineLabel
@onready var accessory_1: Label = $HBoxContainer/InfoContainer/Accessory1
@onready var accessory_2: Label = $HBoxContainer/InfoContainer/Accessory2
@onready var blood_item: Label = $HBoxContainer/InfoContainer/BloodItem
@onready var select_button: Button = $HBoxContainer/SelectButton

# =============================================================================
# PROPERTIES
# =============================================================================
var unit_id: String = ""
var army_manager: Node
var unit_data: Dictionary = {}  # Added missing variable declaration

# =============================================================================
# SIGNALS
# =============================================================================
signal equipment_requested(unit_id: String)

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	"""Initialize UI components and connect signals"""
	if select_button:
		select_button.pressed.connect(_on_select_pressed)
	
	# Set up initial styling
	_setup_initial_styling()

func _setup_initial_styling():
	"""Set up initial visual styling for the item"""
	if background_panel:
		# Add hover effects or selection styling here if needed
		pass
	
	if portrait_rect:
		portrait_rect.custom_minimum_size = Vector2(64, 64)
		portrait_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

# =============================================================================
# PUBLIC INTERFACE
# =============================================================================
func setup_unit(unit_id: String, army_manager: Node):
	"""Initialize the list item with unit data"""
	self.unit_id = unit_id
	self.army_manager = army_manager
	
	if not army_manager:
		print("❌ UnitListItem: No army manager provided for %s" % unit_id)
		_setup_fallback_display()
		return
	
	# Get unit data from ArmyManager
	unit_data = army_manager.get_unit_display_data(unit_id)
	
	if unit_data.is_empty():
		print("⚠️ UnitListItem: No data found for unit %s" % unit_id)
		_setup_fallback_display()
		return
	
	_update_display()

func get_unit_id() -> String:
	"""Get the unit ID this item represents"""
	return unit_id

func refresh_display():
	"""Refresh the display with current unit data"""
	if army_manager and not unit_id.is_empty():
		unit_data = army_manager.get_unit_display_data(unit_id)
		_update_display()

func set_selected(selected: bool):
	"""Set the visual selection state of this item"""
	if background_panel:
		if selected:
			modulate = Color(1.2, 1.2, 1.0, 1.0)  # Slight yellow tint
		else:
			modulate = Color.WHITE

# =============================================================================
# DISPLAY UPDATE METHODS
# =============================================================================
func _update_display():
	"""Update display based on unit data from ArmyManager"""
	if unit_data.is_empty():
		_setup_fallback_display()
		return
	
	# Update all display components
	_update_name_display()
	_update_bloodline_display()
	_update_equipment_display()
	_update_portrait_display()
	_update_visual_state()

func _update_name_display():
	"""Update unit name from identity data"""
	if not name_label:
		return
		
	var display_name = unit_data.get("name", unit_id)
	
	# Add title if available
	if unit_data.has("identity") and unit_data.identity.has("unit_title"):
		var title = unit_data.identity.unit_title
		if not title.is_empty():
			display_name = "%s %s" % [title, display_name]
	
	name_label.text = display_name

func _update_bloodline_display():
	"""Update bloodline information"""
	if not bloodline_label:
		return
		
	var bloodline_name = "Unknown"
	
	if unit_data.has("identity"):
		bloodline_name = unit_data.identity.get("bloodline_name", "Unknown")
		if bloodline_name.is_empty():
			bloodline_name = "No Bloodline"
	
	bloodline_label.text = "Bloodline: %s" % bloodline_name

func _update_equipment_display():
	"""Update equipment information display"""
	_update_blood_item_display()
	_update_accessory_1_display()
	_update_accessory_2_display()

# In UnitEquipmentListItem
func _update_blood_item_display():
	if not blood_item:
		return
		
	var blood_item_name = "None"
	
	# Get equipment component directly
	if army_manager:
		var equipment_comp = army_manager.get_unit_component(unit_id, "equipment")
		if equipment_comp and equipment_comp.equipped_blood_item:
			blood_item_name = str(equipment_comp.equipped_blood_item.get("name", "Unknown Item"))
	
	blood_item.text = "Blood Item: %s" % blood_item_name

func _update_accessory_1_display():
	"""Update first accessory display"""
	if not accessory_1:
		return
		
	var accessory_name = "None"
	
	if unit_data.has("equipment") and unit_data.equipment.has("accessories"):
		var accessories = unit_data.equipment.accessories
		if accessories.size() > 0 and accessories[0] != null:
			# Assuming ItemData has a name property
			accessory_name = str(accessories[0].get("name", "Unknown Item"))
	
	accessory_1.text = "Accessory 1: %s" % accessory_name

func _update_accessory_2_display():
	"""Update second accessory display"""
	if not accessory_2:
		return
		
	var accessory_name = "None"
	
	if unit_data.has("equipment") and unit_data.equipment.has("accessories"):
		var accessories = unit_data.equipment.accessories
		if accessories.size() > 1 and accessories[1] != null:
			# Assuming ItemData has a name property
			accessory_name = str(accessories[1].get("name", "Unknown Item"))
	
	accessory_2.text = "Accessory 2: %s" % accessory_name

func _update_portrait_display():
	"""Update portrait from identity data - FORCED to 64x64"""
	if not portrait_rect:
		return
	
	# Force exact size first
	portrait_rect.custom_minimum_size = Vector2(64, 64)
	portrait_rect.size = Vector2(64, 64)
	
	if unit_data.has("identity"):
		var portrait = unit_data.identity.get("portrait", null)
		if portrait:
			portrait_rect.texture = portrait
		else:
			# Try icon as fallback
			var icon = unit_data.identity.get("icon", null)
			if icon:
				portrait_rect.texture = icon
			else:
				_set_placeholder_portrait()
	else:
		_set_placeholder_portrait()
	
	# Use STRETCH_KEEP_ASPECT_CENTERED for proper scaling
	portrait_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

func _update_visual_state():
	"""Update visual state based on unit status"""
	if not unit_data.has("lifecycle_status"):
		return
	
	var lifecycle_status = unit_data.lifecycle_status
	var availability = unit_data.get("availability", "AVAILABLE")
	
	# Adjust visual appearance based on status
	match lifecycle_status:
		"DEAD":
			modulate = Color(0.5, 0.5, 0.5, 0.8)  # Grayed out
			if select_button:
				select_button.disabled = true
				select_button.text = "Dead"
		"DESTROYED":
			modulate = Color(0.3, 0.3, 0.3, 0.6)  # Very grayed out
			if select_button:
				select_button.disabled = true
				select_button.text = "Destroyed"
		"ALIVE":
			modulate = Color.WHITE
			if select_button:
				select_button.disabled = (availability != "AVAILABLE")
				select_button.text = "Select" if availability == "AVAILABLE" else "Unavailable"

# =============================================================================
# FALLBACK AND ERROR HANDLING
# =============================================================================
func _setup_fallback_display():
	"""Setup fallback display for units without data"""
	if name_label:
		name_label.text = "Unknown Unit: %s" % str(unit_id) if unit_id else "Unknown Unit"
	
	if bloodline_label:
		bloodline_label.text = "No data available"
	
	if blood_item:
		blood_item.text = "Blood Item: Unknown"
	
	if accessory_1:
		accessory_1.text = "Accessory 1: Unknown"
	
	if accessory_2:
		accessory_2.text = "Accessory 2: Unknown"
	
	if select_button:
		select_button.text = "No Data"
		select_button.disabled = true
	
	# Set error styling
	modulate = Color.GRAY
	
	_set_placeholder_portrait()

func _set_placeholder_portrait():
	"""Set a placeholder portrait at 64x64"""
	if not portrait_rect:
		return
	
	portrait_rect.texture = null
	portrait_rect.custom_minimum_size = Vector2(64, 64)
	portrait_rect.size = Vector2(64, 64)
	
	# Optional: Create a simple colored background for placeholder
	portrait_rect.modulate = Color(0.3, 0.3, 0.3, 1.0)  # Dark gray

# =============================================================================
# EVENT HANDLERS
# =============================================================================
func _on_select_pressed():
	"""Handle select button press"""
	if unit_id.is_empty():
		print("⚠️ UnitEquipmentListItem: Cannot select unit with empty ID")
		return
	
	equipment_requested.emit(unit_id)
	print("📋 UnitEquipmentListItem: Equipment requested for unit: %s" % unit_id)

# =============================================================================
# UTILITY METHODS
# =============================================================================
func is_unit_available() -> bool:
	"""Check if the unit is available for equipment changes"""
	if unit_data.is_empty():
		return false
	
	var lifecycle_status = unit_data.get("lifecycle_status", "UNKNOWN")
	var availability = unit_data.get("availability", "UNAVAILABLE")
	
	return lifecycle_status == "ALIVE" and availability == "AVAILABLE"

func get_unit_equipment_summary() -> Dictionary:
	"""Get a summary of the unit's current equipment"""
	if not unit_data.has("equipment"):
		return {}
	
	return unit_data.equipment.duplicate()

func has_valid_data() -> bool:
	"""Check if this item has valid unit data"""
	return not unit_data.is_empty() and unit_data.has("unit_id")
