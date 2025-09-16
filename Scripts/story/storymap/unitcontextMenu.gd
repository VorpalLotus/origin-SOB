# ============================================================================
# UNIT CONTEXT MENU - Simplified Control
# ============================================================================
extends Control
class_name UnitContextMenu

# ============================================================================
# UI REFERENCES
# ============================================================================
@onready var unit_name_label: Label = $VBox/UnitInfoContainer/UnitNameLabel
@onready var unit_class_label: Label = $VBox/UnitInfoContainer/UnitClassLabel
@onready var unit_portrait: TextureRect = $VBox/UnitInfoContainer/UnitPortrait

@onready var dialogue_button: Button = $VBox/ButtonContainer/DialogueButton
@onready var equipment_button: Button = $VBox/ButtonContainer/EquipmentButton
@onready var bond_button: Button = $VBox/ButtonContainer/BondButton
@onready var awakening_button: Button = $VBox/ButtonContainer/ScionAwakeningButton
@onready var close_button: Button = $VBox/ButtonContainer/CloseButton

# ============================================================================
# STATE
# ============================================================================
var current_unit_id: String = ""
var army_manager: Node

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("UnitContextMenu _ready() called!")
	_find_army_manager()
	_connect_signals()
	visible = false
	print("UnitContextMenu _ready() finished!")

func _find_army_manager():
	"""Find army manager"""
	army_manager = get_node_or_null("/root/ArmyManager")
	if not army_manager:
		army_manager = ArmyManager

func _connect_signals():
	"""Connect button signals"""
	if dialogue_button:
		dialogue_button.pressed.connect(_on_dialogue_pressed)
		print("✅ Connected dialogue button")
	if equipment_button:
		equipment_button.pressed.connect(_on_equipment_pressed)
	if bond_button:
		bond_button.pressed.connect(_on_bond_pressed)
	if awakening_button:
		awakening_button.pressed.connect(_on_awakening_pressed)
	if close_button:
		close_button.pressed.connect(_on_close_pressed)

# ============================================================================
# PUBLIC API
# ============================================================================
func show_menu_for_unit(unit_id: String) -> bool:
	"""Show menu for specific unit"""
	if unit_id.is_empty():
		print("UnitContextMenu: Cannot show menu - empty unit_id")
		return false
	
	current_unit_id = unit_id
	
	# Update display using army manager data
	_update_display()
	
	# Show menu
	visible = true
	move_to_front()
	
	print("UnitContextMenu: Opened for %s" % unit_id)
	return true

func close_menu():
	"""Close the menu - REMOVED redundant EventBus call"""
	visible = false
	current_unit_id = ""
	print("UnitContextMenu: Closed")

func cleanup():
	"""Cleanup method for UnifiedUIManager"""
	close_menu()

# ============================================================================
# DISPLAY UPDATE - Same pattern as UnitEquipmentListItem
# ============================================================================
func _update_display():
	"""Update display using army manager data"""
	print("UnitContextMenu: Updating display for unit: %s" % current_unit_id)
	
	if not army_manager:
		print("UnitContextMenu: No army manager, using fallback")
		_setup_fallback_display()
		return
	
	# Get unit data from ArmyManager (same as UnitEquipmentListItem)
	var unit_data = army_manager.get_unit_display_data(current_unit_id)
	
	if unit_data.is_empty():
		print("UnitContextMenu: No data found for unit %s, using fallback" % current_unit_id)
		_setup_fallback_display()
		return
	
	print("UnitContextMenu: Successfully got unit data, updating display")
	_update_name_display(unit_data)
	_update_class_display(unit_data)
	_update_portrait_display(unit_data)
	_update_button_availability(unit_data)

func _update_name_display(unit_data: Dictionary):
	"""Update unit name from identity data"""
	if not unit_name_label:
		return
		
	var display_name = unit_data.get("name", current_unit_id)
	
	# Add title if available (same as UnitEquipmentListItem)
	if unit_data.has("identity") and unit_data.identity.has("unit_title"):
		var title = unit_data.identity.unit_title
		if not title.is_empty():
			display_name = "%s %s" % [title, display_name]
	
	unit_name_label.text = display_name

func _update_class_display(unit_data: Dictionary):
	"""Update class/job display"""
	if not unit_class_label:
		return
	
	var job_name = "Unknown"
	var level = ""
	
	if unit_data.has("job"):
		job_name = unit_data.job.get("job_name", "Unknown")
	
	if unit_data.has("stats"):
		level = str(unit_data.stats.get("level", ""))
	
	if not level.is_empty():
		unit_class_label.text = "%s (Lv.%s)" % [job_name, level]
	else:
		unit_class_label.text = job_name

func _update_portrait_display(unit_data: Dictionary):
	"""Update portrait from identity data - same as UnitEquipmentListItem"""
	if not unit_portrait:
		return
	
	# Force exact size first
	unit_portrait.custom_minimum_size = Vector2(64, 64)
	unit_portrait.size = Vector2(64, 64)
	
	# Debug what we're actually getting
	print("UnitContextMenu: Portrait update for %s" % current_unit_id)
	print("  Has identity: %s" % unit_data.has("identity"))
	if unit_data.has("identity"):
		var identity_data = unit_data.identity
		print("  Portrait: %s" % str(identity_data.get("portrait", "null")))
		
		var portrait = identity_data.get("portrait", null)
		if portrait:
			unit_portrait.texture = portrait
			print("  Set portrait texture")
		else:
			# Try icon as fallback
			var icon = identity_data.get("icon", null)
			if icon:
				unit_portrait.texture = icon
				print("  Set icon texture as fallback")
			else:
				print("  No portrait or icon, using placeholder")
				_set_placeholder_portrait()
	else:
		print("  No identity data, using placeholder")
		_set_placeholder_portrait()
	
	# Same scaling as UnitEquipmentListItem
	unit_portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	unit_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

func _update_button_availability(unit_data: Dictionary):
	"""Update button availability based on unit state"""
	var is_alive = unit_data.get("lifecycle_status", "UNKNOWN") == "ALIVE"
	var is_available = unit_data.get("availability", "UNAVAILABLE") == "AVAILABLE"
	var unit_active = is_alive and is_available
	
	# Dialogue button - always available if unit is alive
	if dialogue_button:
		dialogue_button.disabled = not is_alive
		dialogue_button.tooltip_text = "Talk to this unit" if is_alive else "Unit is not alive"
	
	# Equipment button - check if unit can use equipment
	if equipment_button:
		var can_equip = unit_active and _unit_has_equipment_component()
		equipment_button.disabled = not can_equip
		equipment_button.tooltip_text = "Manage equipment" if can_equip else "Equipment not available"
	
	# Bond button - available if alive
	if bond_button:
		bond_button.disabled = not is_alive
		bond_button.tooltip_text = "View relationships" if is_alive else "Unit is not alive"
	
	# Awakening button - available if alive
	if awakening_button:
		awakening_button.disabled = not is_alive
		awakening_button.tooltip_text = "Scion awakening" if is_alive else "Unit is not alive"

func _unit_has_equipment_component() -> bool:
	"""Check if unit has equipment component"""
	if not army_manager:
		return false
	
	var equipment_comp = army_manager.get_unit_component(current_unit_id, "equipment")
	return equipment_comp != null

# ============================================================================
# FALLBACK DISPLAY
# ============================================================================
func _setup_fallback_display():
	"""Setup fallback display for units without data"""
	if unit_name_label:
		unit_name_label.text = "Unknown Unit: %s" % current_unit_id
	
	if unit_class_label:
		unit_class_label.text = "No data available"
	
	# Disable all buttons
	if dialogue_button:
		dialogue_button.disabled = true
		dialogue_button.tooltip_text = "No data available"
	
	if equipment_button:
		equipment_button.disabled = true
		equipment_button.tooltip_text = "No data available"
	
	if bond_button:
		bond_button.disabled = true
		bond_button.tooltip_text = "No data available"
	
	if awakening_button:
		awakening_button.disabled = true
		awakening_button.tooltip_text = "No data available"
	
	_set_placeholder_portrait()

func _set_placeholder_portrait():
	"""Set placeholder portrait - same as UnitEquipmentListItem"""
	if not unit_portrait:
		return
	
	unit_portrait.texture = null
	unit_portrait.custom_minimum_size = Vector2(64, 64)
	unit_portrait.size = Vector2(64, 64)
	unit_portrait.modulate = Color(0.3, 0.3, 0.3, 1.0)

# ============================================================================
# BUTTON HANDLERS - Through EventBus, let UnifiedUIManager handle menu transitions
# ============================================================================
func _on_dialogue_pressed():
	"""Handle dialogue button press"""
	print("UnitContextMenu: Starting dialogue for %s" % current_unit_id)
	
	# Get unit data for dialogue
	var unit_data = army_manager.get_unit_display_data(current_unit_id) if army_manager else {}
	
	var dialogue_data = {
		"character_info": {
			"Character name": unit_data.get("name", current_unit_id),
			"portrait_resource": unit_data.get("identity", {}).get("portrait", null),
			"emotion": "neutral"
		},
		"unit_id": current_unit_id
	}
	
	# Let UnifiedUIManager handle the menu transition
	EventBus.dialogue_requested.emit(dialogue_data)
	# Don't call close_menu() here - let UnifiedUIManager handle it

func _on_equipment_pressed():
	"""Handle equipment button press"""
	print("UnitContextMenu: Opening equipment for %s" % current_unit_id)
	# Let UnifiedUIManager handle the menu transition
	EventBus.equipment_requested.emit(current_unit_id)
	# Don't call close_menu() here - let UnifiedUIManager handle it

func _on_bond_pressed():
	"""Handle bond button press"""
	print("UnitContextMenu: Opening bonds for %s" % current_unit_id)
	if EventBus.has_signal("bond_menu_requested"):
		EventBus.bond_menu_requested.emit(current_unit_id)
	# Don't call close_menu() here - let UnifiedUIManager handle it

func _on_awakening_pressed():
	"""Handle awakening button press"""
	print("UnitContextMenu: Opening awakening for %s" % current_unit_id)
	if EventBus.has_signal("awakening_menu_requested"):
		EventBus.awakening_menu_requested.emit(current_unit_id)
	# Don't call close_menu() here - let UnifiedUIManager handle it

func _on_close_pressed():
	"""Handle close button press"""
	# Directly close via EventBus - this is the only button that should explicitly close
	EventBus.menu_close_requested.emit()

# ============================================================================
# INPUT HANDLING - Use unhandled input to avoid conflicts
# ============================================================================
func _unhandled_input(event: InputEvent):
	"""Handle ESC key to close menu - uses unhandled input to avoid conflicts with UnifiedUIManager"""
	if not visible:
		return
	
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			EventBus.menu_close_requested.emit()
			get_viewport().set_input_as_handled()
