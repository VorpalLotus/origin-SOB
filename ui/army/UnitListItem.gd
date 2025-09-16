# === UNIT LIST ITEM - FIXED FOR MENUMANAGER ===
# UnitListItem.gd - Individual unit display in roster
# Displays unit data from ArmyManager

extends Control
class_name UnitListItem

# =============================================================================
# NODE REFERENCES - AUTO-GENERATED
# =============================================================================
@onready var background_panel: Panel = $BackgroundPanel
@onready var portrait_rect: TextureRect = $HBoxContainer/PortraitRect
@onready var name_label: Label = $HBoxContainer/InfoContainer/NameLabel
@onready var bloodline_label: Label = $HBoxContainer/InfoContainer/BloodlineLabel
@onready var status_label: Label = $HBoxContainer/InfoContainer/StatusLabel
@onready var level_label: Label = $HBoxContainer/InfoContainer/LevelLabel
@onready var select_button: Button = $SelectButton

# =============================================================================
# STATE
# =============================================================================
var unit_id: String = ""
var army_manager: Node
var is_dead: bool = false
var unit_data: Dictionary = {}

# =============================================================================
# SIGNALS
# =============================================================================
signal unit_clicked(unit_id: String)

# =============================================================================
# INITIALIZATION - FIXED FOR MENUMANAGER
# =============================================================================
func _ready():
	# CRITICAL: Set process mode for pause compatibility
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	
	# Connect button if it exists
	if select_button:
		select_button.pressed.connect(_on_select_pressed)
		# Also ensure button has correct process mode
		select_button.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	
	print("UnitListItem: _ready() complete with process mode set")

# =============================================================================
# SETUP - ENHANCED ERROR HANDLING
# =============================================================================
func setup_unit(unit_id: String, army_manager: Node):
	"""Setup unit display with enhanced error handling"""
	print("UnitListItem: setup_unit() called for %s" % unit_id)
	
	self.unit_id = unit_id
	self.army_manager = army_manager
	
	# Validate inputs
	if unit_id.is_empty():
		push_error("UnitListItem: Empty unit_id provided")
		_setup_error_display("Empty unit ID")
		return
	
	if not army_manager:
		push_error("UnitListItem: No army manager provided for %s" % unit_id)
		_setup_error_display("No army manager")
		return
	
	# Validate army manager has required methods
	if not army_manager.has_method("get_unit_display_data"):
		push_error("UnitListItem: ArmyManager missing get_unit_display_data() method")
		_setup_error_display("Invalid army manager")
		return
	
	# Get unit data
	print("UnitListItem: Getting unit display data...")
	unit_data = army_manager.get_unit_display_data(unit_id)
	print("UnitListItem: Unit data received: %s" % ("valid" if not unit_data.is_empty() else "empty"))
	
	if unit_data.is_empty():
		print("Warning: No data found for unit %s" % unit_id)
		_setup_fallback_display()
		return
	
	print("UnitListItem: Updating display...")
	_update_display()
	print("UnitListItem: setup_unit() complete for %s" % unit_id)

func _setup_error_display(error_message: String):
	"""Setup display for error cases"""
	if name_label:
		name_label.text = "ERROR: %s" % error_message
		name_label.add_theme_color_override("font_color", Color.RED)
	
	if bloodline_label:
		bloodline_label.text = "Cannot load unit data"
		bloodline_label.add_theme_color_override("font_color", Color.RED)
	
	if status_label:
		status_label.text = "Error state"
		status_label.add_theme_color_override("font_color", Color.RED)
	
	if level_label:
		level_label.text = "Lv. ?"
	
	if select_button:
		select_button.text = "Error"
		select_button.disabled = true
		select_button.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	
	# Set error styling
	modulate = Color(1.0, 0.5, 0.5, 1.0)  # Reddish tint

func _setup_fallback_display():
	"""Setup fallback display for units without data"""
	print("UnitListItem: Setting up fallback display for %s" % unit_id)
	
	if name_label:
		name_label.text = "Unknown Unit: %s" % str(unit_id) if unit_id else "Unknown Unit"
		name_label.add_theme_color_override("font_color", Color.YELLOW)
	
	if bloodline_label:
		bloodline_label.text = "No data available"
		bloodline_label.add_theme_color_override("font_color", Color.GRAY)
	
	if status_label:
		status_label.text = "Unknown status"
		status_label.add_theme_color_override("font_color", Color.GRAY)
	
	if level_label:
		level_label.text = "Lv. ?"
	
	if select_button:
		select_button.text = "No Data"
		select_button.disabled = true
		select_button.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	
	# Set warning styling
	modulate = Color.GRAY
	print("UnitListItem: Fallback display complete")

# =============================================================================
# DISPLAY UPDATE - ENHANCED WITH SAFETY CHECKS
# =============================================================================
func _update_display():
	"""Update display based on unit data from ArmyManager"""
	if unit_data.is_empty():
		print("Warning: Attempting to update display with empty unit data")
		return
	
	print("UnitListItem: Updating display components...")
	
	# Update basic info with error handling
	_update_name_display()
	_update_bloodline_display()
	_update_status_display()
	_update_level_display()
	_update_portrait_display()
	_update_visual_state()
	
	print("UnitListItem: Display update complete")

func _update_name_display():
	"""Update unit name from identity data"""
	if not name_label:
		print("Warning: name_label not found")
		return
	
	var display_name = unit_data.get("name", unit_id)
	
	# Add title if available
	if unit_data.has("identity") and unit_data.identity.has("unit_title"):
		var title = unit_data.identity.unit_title
		if not title.is_empty():
			display_name = "%s %s" % [title, display_name]
	
	name_label.text = display_name
	# Reset color in case it was changed by error states
	name_label.remove_theme_color_override("font_color")

func _update_bloodline_display():
	"""Update bloodline information"""
	if not bloodline_label:
		print("Warning: bloodline_label not found")
		return
	
	var bloodline_name = "Unknown"
	
	if unit_data.has("identity"):
		bloodline_name = unit_data.identity.get("bloodline_name", "Unknown")
		if bloodline_name.is_empty():
			bloodline_name = "No Bloodline"
	
	bloodline_label.text = "Bloodline: %s" % bloodline_name
	# Reset color in case it was changed by error states
	bloodline_label.remove_theme_color_override("font_color")

func _update_status_display():
	"""Update status information"""
	if not status_label:
		print("Warning: status_label not found")
		return
	
	var status_parts = []
	
	# Lifecycle status
	var lifecycle = unit_data.get("lifecycle_status", "UNKNOWN")
	match lifecycle:
		"ALIVE":
			status_parts.append("Alive")
			is_dead = false
		"DEAD":
			status_parts.append("Dead")
			is_dead = true
		"DESTROYED":
			status_parts.append("Destroyed")
			is_dead = true
		_:
			status_parts.append("Unknown")
			is_dead = false  # Assume alive if unknown
	
	# Availability status
	var availability = unit_data.get("availability", "UNKNOWN")
	match availability:
		"AVAILABLE":
			if lifecycle == "ALIVE":
				status_parts.append("Ready")
		"DEPLOYED":
			status_parts.append("Deployed")
		"STORY_LOCKED":
			status_parts.append("Story Locked")
		"UNAVAILABLE":
			status_parts.append("Unavailable")
	
	# Story character flag
	if unit_data.get("story_character", false):
		status_parts.append("Story")
	
	status_label.text = " | ".join(status_parts)
	# Reset color in case it was changed by error states
	status_label.remove_theme_color_override("font_color")

func _update_level_display():
	"""Update level information"""
	if not level_label:
		print("Warning: level_label not found")
		return
	
	var level = unit_data.get("level", 1)
	level_label.text = "Lv. %d" % level

func _update_portrait_display():
	"""Update portrait from identity data - FIXED sizing and stretch mode"""
	if not portrait_rect:
		print("Warning: portrait_rect not found")
		return
	
	# Force exact size first
	portrait_rect.custom_minimum_size = Vector2(64, 64)
	portrait_rect.size = Vector2(64, 64)
	
	if unit_data.has("identity"):
		var portrait = unit_data.identity.get("portrait", null)
		if portrait:
			portrait_rect.texture = portrait
			print("UnitListItem: Portrait texture set for %s" % unit_id)
		else:
			# Try icon as fallback
			var icon = unit_data.identity.get("icon", null)
			if icon:
				portrait_rect.texture = icon
				print("UnitListItem: Icon texture set as fallback for %s" % unit_id)
			else:
				_set_placeholder_portrait()
	else:
		_set_placeholder_portrait()
	
	# FIXED: Use correct stretch mode for proper scaling
	portrait_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	
	# Reset modulate in case placeholder changed it
	portrait_rect.modulate = Color.WHITE

func _set_placeholder_portrait():
	"""Set a placeholder portrait at 64x64"""
	if not portrait_rect:
		return
	
	portrait_rect.texture = null
	portrait_rect.custom_minimum_size = Vector2(64, 64)
	portrait_rect.size = Vector2(64, 64)
	
	# Optional: Create a simple colored background for placeholder
	portrait_rect.modulate = Color(0.3, 0.3, 0.3, 1.0)  # Dark gray
	print("UnitListItem: Placeholder portrait set for %s" % unit_id)

func _update_visual_state():
	"""Update visual state based on unit status"""
	if not background_panel:
		print("Warning: background_panel not found")
		# Continue without background styling
	
	# Update overall visual state
	if is_dead:
		modulate = Color(0.6, 0.6, 0.6, 1.0)  # Grayed out
		if select_button:
			select_button.disabled = true
			select_button.text = "Dead"
			select_button.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	else:
		modulate = Color.WHITE
		if select_button:
			select_button.disabled = false
			select_button.text = "Select"
			select_button.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	
	# Story character highlighting
	if unit_data.get("story_character", false) and background_panel:
		background_panel.modulate = Color(1.1, 1.1, 0.9, 1.0)  # Slight golden tint

# =============================================================================
# INTERACTION - ENHANCED FOR MENUMANAGER
# =============================================================================
func _on_select_pressed():
	"""Handle select button press"""
	print("UnitListItem: Select button pressed for %s (dead: %s)" % [unit_id, is_dead])
	
	if not is_dead and not unit_id.is_empty():
		print("UnitListItem: Emitting unit_clicked signal for %s" % unit_id)
		unit_clicked.emit(unit_id)
	else:
		print("UnitListItem: Select ignored - unit is dead or invalid")

func set_selected(selected: bool):
	"""Set visual selection state"""
	if background_panel:
		if selected:
			background_panel.modulate = Color(0.8, 0.8, 1.2, 1.0)  # Highlight
		else:
			background_panel.modulate = Color.WHITE
	else:
		# Fallback: use main modulate if no background panel
		if selected:
			modulate = Color(0.9, 0.9, 1.1, 1.0)
		# Don't reset main modulate for unselected - might interfere with dead state

# =============================================================================
# PUBLIC API
# =============================================================================
func get_unit_id() -> String:
	"""Get the unit ID this item represents"""
	return unit_id

func is_unit_dead() -> bool:
	"""Check if the unit is dead"""
	return is_dead

func get_unit_level() -> int:
	"""Get unit level"""
	return unit_data.get("level", 1)

func get_unit_name() -> String:
	"""Get unit display name"""
	return unit_data.get("name", unit_id)

func is_valid() -> bool:
	"""Check if this unit item is properly set up"""
	return not unit_id.is_empty() and army_manager != null and not unit_data.is_empty()

# =============================================================================
# DEBUG METHODS
# =============================================================================
func debug_unit_item():
	"""Debug the current state of this unit item"""
	print("=== UNIT LIST ITEM DEBUG: %s ===" % unit_id)
	print("Process Mode: %s" % process_mode)
	print("Valid: %s" % is_valid())
	print("Dead: %s" % is_dead)
	print("Unit Data Keys: %s" % unit_data.keys())
	print("Node References:")
	print("  background_panel: %s" % (background_panel != null))
	print("  portrait_rect: %s" % (portrait_rect != null))
	print("  name_label: %s" % (name_label != null))
	print("  bloodline_label: %s" % (bloodline_label != null))
	print("  status_label: %s" % (status_label != null))
	print("  level_label: %s" % (level_label != null))
	print("  select_button: %s" % (select_button != null))
	if select_button:
		print("  select_button disabled: %s" % select_button.disabled)
		print("  select_button process_mode: %s" % select_button.process_mode)
	print("===================================")

# Add debug input if needed
func _input(event):
	"""Debug input handler"""
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F10:
			debug_unit_item()
