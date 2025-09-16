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
# =============================================================================
# INVENTORY ITEM BUTTON - FIXED VERSION
# =============================================================================
# Represents a single item in the inventory UI
# Emits item data (id, metadata) on press for consumption by parent menus
# =============================================================================
extends Button
class_name InventoryItemButton

# =============================================================================
# NODE REFERENCES (Optional - can work without these)
# =============================================================================
@onready var item_icon: TextureRect = $HBoxContainer/ItemIcon
@onready var item_name_label: Label = $HBoxContainer/ItemInfo/NameLabel
@onready var item_stats_label: Label = $HBoxContainer/ItemInfo/StatsLabel

# =============================================================================
# PROPERTIES
# =============================================================================
var item_data = null
var item_type: String = ""

# =============================================================================
# SIGNALS
# =============================================================================
signal item_selected(item, item_type: String)
signal item_equipped(item, item_type: String)
signal item_used(item, item_type: String)

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	# Connect the button press signal
	pressed.connect(_on_button_pressed)
	
	# Set up button styling for better UX
	_setup_button_styling()

func _setup_button_styling():
	"""Set up basic button styling and behavior"""
	# Allow button to expand horizontally
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	# Set minimum height for better touch/click targets
	custom_minimum_size.y = 40
	
	# Enable text clipping
	clip_contents = true

# =============================================================================
# PUBLIC INTERFACE
# =============================================================================
func setup_item(item, type: String):
	"""Setup the button with item data and type"""
	item_data = item
	item_type = type
	
	if not item:
		_setup_empty_item()
		return
	
	# Update display based on available UI elements
	_update_item_display()

func get_item_data():
	"""Get the stored item data"""
	return item_data

func get_item_type() -> String:
	"""Get the item type"""
	return item_type

func is_valid_item() -> bool:
	"""Check if this button has valid item data"""
	return item_data != null

# =============================================================================
# DISPLAY METHODS
# =============================================================================
func _update_item_display():
	"""Update the button display with item information"""
	if not item_data:
		return
	
	var item_name = _get_item_name()
	var item_description = _get_item_description()
	
	# Method 1: Use child labels if they exist
	if item_name_label:
		item_name_label.text = item_name
	else:
		# Method 2: Fallback to button text
		text = item_name
	
	# Update stats label if available
	if item_stats_label:
		item_stats_label.text = item_description
	
	# Update icon if available
	if item_icon and item_data.has("icon"):
		item_icon.texture = item_data.icon
	
	# Update tooltip
	tooltip_text = _create_tooltip_text()

func _get_item_name() -> String:
	"""Extract item name from item data"""
	if not item_data:
		return "Unknown Item"
	
	# Try different possible name fields
	if item_data.has("name"):
		return str(item_data.name)
	elif item_data.has("display_name"):
		return str(item_data.display_name)
	elif item_data.has("id"):
		return str(item_data.id)
	else:
		return "Unknown Item"

func _get_item_description() -> String:
	"""Extract item description/stats for display"""
	if not item_data:
		return ""
	
	var description_parts = []
	
	# Add stats if available
	if item_data.has("stats"):
		var stats = item_data.stats
		for stat_name in stats:
			var value = stats[stat_name]
			description_parts.append("%s: +%s" % [stat_name.capitalize(), value])
	
	# Add rarity if available
	if item_data.has("rarity"):
		description_parts.append("Rarity: %s" % str(item_data.rarity))
	
	return " | ".join(description_parts)

func _create_tooltip_text() -> String:
	"""Create detailed tooltip text"""
	if not item_data:
		return "No item data"
	
	var tooltip_parts = []
	tooltip_parts.append("Name: %s" % _get_item_name())
	tooltip_parts.append("Type: %s" % item_type.replace("_", " ").capitalize())
	
	if item_data.has("description"):
		tooltip_parts.append("Description: %s" % str(item_data.description))
	
	if item_data.has("stats"):
		tooltip_parts.append("Stats: %s" % _get_item_description())
	
	tooltip_parts.append("Click to select this item")
	
	return "\n".join(tooltip_parts)

func _setup_empty_item():
	"""Setup display for empty/null item"""
	if item_name_label:
		item_name_label.text = "Empty Slot"
	else:
		text = "Empty Slot"
	
	if item_stats_label:
		item_stats_label.text = ""
	
	if item_icon:
		item_icon.texture = null
	
	tooltip_text = "No item in this slot"
	disabled = true

# =============================================================================
# EVENT HANDLERS
# =============================================================================
func _on_button_pressed():
	"""Handle button press - emit appropriate signals"""
	if not item_data:
		print("InventoryItemButton: Cannot select - no item data")
		return
	
	print("InventoryItemButton: Item selected - %s (%s)" % [_get_item_name(), item_type])
	
	# Emit the primary selection signal
	item_selected.emit(item_data, item_type)
	
	# Note: item_equipped and item_used signals can be emitted by parent systems
	# based on context (e.g., right-click menus, modifier keys, etc.)

# =============================================================================
# ADVANCED INTERACTION METHODS (for future use)
# =============================================================================
func _gui_input(event):
	"""Handle advanced input for context menus, etc."""
	if not item_data:
		return
	
	if event is InputEventMouseButton:
		var mouse_event = event as InputEventMouseButton
		
		if mouse_event.pressed:
			match mouse_event.button_index:
				MOUSE_BUTTON_LEFT:
					# Left click handled by pressed signal
					pass
				MOUSE_BUTTON_RIGHT:
					# Right click for context menu (future feature)
					_show_context_menu(mouse_event.global_position)
				MOUSE_BUTTON_MIDDLE:
					# Middle click for quick use (future feature)
					_quick_use_item()

func _show_context_menu(position: Vector2):
	"""Show context menu for item actions (future feature)"""
	# This could show options like "Equip", "Use", "Drop", etc.
	print("InventoryItemButton: Context menu requested for %s" % _get_item_name())

func _quick_use_item():
	"""Quick use item (future feature)"""
	print("InventoryItemButton: Quick use requested for %s" % _get_item_name())
	item_used.emit(item_data, item_type)

# =============================================================================
# UTILITY METHODS
# =============================================================================
func set_highlighted(highlighted: bool):
	"""Set visual highlight state"""
	if highlighted:
		modulate = Color(1.2, 1.2, 1.0, 1.0)  # Slight yellow tint
	else:
		modulate = Color.WHITE

func set_equipped_state(equipped: bool):
	"""Set visual state to show if item is equipped"""
	if equipped:
		modulate = Color(0.8, 1.0, 0.8, 1.0)  # Slight green tint
	else:
		modulate = Color.WHITE

func refresh_display():
	"""Refresh the button display"""
	if item_data:
		_update_item_display()
	else:
		_setup_empty_item()
