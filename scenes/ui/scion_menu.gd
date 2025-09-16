# ============================================================================
# SCION MENU - Character Creation/Management
# ============================================================================
# Handles scion portrait display and dyonic choice between fate/bloodline
# Expected method: setup_for_scion(scion_id, army_manager, army_inventory, equipment_coordinator)
# ============================================================================

extends Control
class_name ScionMenu

# ============================================================================
# NODE REFERENCES
# ============================================================================
@onready var scion_portrait: TextureRect = $HSplitContainer/LeftPanel/ScionInfo/PortraitContainer/ScionPortrait
@onready var scion_name_label: Label = $HSplitContainer/LeftPanel/ScionInfo/ScionNameLabel
@onready var scion_details_label: RichTextLabel = $HSplitContainer/LeftPanel/ScionInfo/ScionDetailsLabel
@onready var close_button: Button = $HSplitContainer/LeftPanel/CloseButton

# Dyonic Choice Section
@onready var choice_panel: Panel = $HSplitContainer/RightPanel/ChoicePanel
@onready var choice_title_label: Label = $HSplitContainer/RightPanel/ChoicePanel/VBoxContainer/ChoiceTitleLabel
@onready var choice_description_label: RichTextLabel = $HSplitContainer/RightPanel/ChoicePanel/VBoxContainer/ChoiceDescriptionLabel
@onready var fate_button: Button = $HSplitContainer/RightPanel/ChoicePanel/VBoxContainer/ChoiceButtons/FateButton
@onready var bloodline_button: Button = $HSplitContainer/RightPanel/ChoicePanel/VBoxContainer/ChoiceButtons/BloodlineButton

# Status Section
@onready var status_panel: Panel = $HSplitContainer/RightPanel/StatusPanel
@onready var status_label: RichTextLabel = $HSplitContainer/RightPanel/StatusPanel/StatusLabel

# ============================================================================
# SYSTEM REFERENCES
# ============================================================================
var army_manager: Node
var army_inventory: Node
var equipment_coordinator: Node

# ============================================================================
# STATE
# ============================================================================
var current_scion_id: String = ""
var current_scion_data: Dictionary = {}
var choice_made: bool = false
var selected_path: String = ""  # "fate" or "bloodline"

# ============================================================================
# SIGNALS
# ============================================================================
signal scion_menu_closed()
signal scion_fate_chosen(scion_id: String, choice_data: Dictionary)
signal scion_bloodline_chosen(scion_id: String, choice_data: Dictionary)
signal scion_choice_confirmed(scion_id: String, path: String, choice_data: Dictionary)

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	_connect_ui_signals()
	visible = false
	print("ScionMenu: Initialized")

func _connect_ui_signals():
	"""Connect UI element signals"""
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
	
	if fate_button:
		fate_button.pressed.connect(_on_fate_chosen)
	
	if bloodline_button:
		bloodline_button.pressed.connect(_on_bloodline_chosen)

# ============================================================================
# MAIN SETUP METHOD (Expected by UnifiedUIManager)
# ============================================================================
func setup_for_scion(scion_id: String, army_manager_ref: Node = null, army_inventory_ref: Node = null, equipment_coordinator_ref: Node = null):
	"""Setup method expected by UnifiedUIManager"""
	# Store system references (optional for scion menu)
	army_manager = army_manager_ref
	army_inventory = army_inventory_ref
	equipment_coordinator = equipment_coordinator_ref
	
	# Setup for specific scion
	_open_for_scion(scion_id)

# ============================================================================
# SCION SETUP
# ============================================================================
func _open_for_scion(scion_id: String):
	"""Open scion menu for specific scion"""
	current_scion_id = scion_id
	
	# Get scion data
	current_scion_data = _get_scion_data(scion_id)
	if current_scion_data.is_empty():
		print("ScionMenu: No data found for scion: %s" % scion_id)
		_setup_placeholder_data()
	
	_update_display()
	visible = true
	print("ScionMenu: Opened for scion %s" % scion_id)

func _get_scion_data(scion_id: String) -> Dictionary:
	"""Get scion data from army manager or other source"""
	# TODO: This depends on your scion data structure
	if army_manager and army_manager.has_method("get_scion_data"):
		return army_manager.get_scion_data(scion_id)
	elif army_manager and army_manager.has_method("get_unit_data"):
		# Maybe scions are stored as special units
		return army_manager.get_unit_data(scion_id)
	else:
		print("ScionMenu: Cannot access scion data - method not found")
		return {}

func _setup_placeholder_data():
	"""Setup placeholder data for testing"""
	current_scion_data = {
		"name": "Unnamed Scion",
		"portrait": null,
		"bloodline": "Unknown",
		"fate_points": 0,
		"description": "A mysterious scion awaiting their destiny.",
		"choice_available": true,
		"choice_made": false
	}

# ============================================================================
# DISPLAY UPDATES
# ============================================================================
func _update_display():
	"""Update complete display"""
	_update_scion_info()
	_update_choice_panel()
	_update_status_panel()

func _update_scion_info():
	"""Update scion information display"""
	if scion_name_label:
		var scion_name = current_scion_data.get("name", current_scion_id)
		scion_name_label.text = scion_name
	
	if scion_portrait:
		_update_portrait()
	
	if scion_details_label:
		_update_details()

func _update_portrait():
	"""Update scion portrait"""
	var portrait_texture = current_scion_data.get("portrait", null)
	
	if portrait_texture:
		scion_portrait.texture = portrait_texture
	else:
		# TODO: Set default/placeholder portrait
		scion_portrait.texture = null
	
	# Configure portrait display
	scion_portrait.custom_minimum_size = Vector2(200, 200)
	scion_portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	scion_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

func _update_details():
	"""Update scion details text"""
	var details_text = ""
	
	# Bloodline information
	var bloodline = current_scion_data.get("bloodline", "Unknown")
	details_text += "[b]Bloodline:[/b] %s\n\n" % bloodline
	
	# Description
	var description = current_scion_data.get("description", "No description available.")
	details_text += "%s\n\n" % description
	
	# Current stats/info
	var fate_points = current_scion_data.get("fate_points", 0)
	details_text += "[b]Fate Points:[/b] %d\n" % fate_points
	
	# Choice status
	var choice_made_status = current_scion_data.get("choice_made", false)
	if choice_made_status:
		var chosen_path = current_scion_data.get("chosen_path", "Unknown")
		details_text += "[b]Path Chosen:[/b] %s\n" % chosen_path.capitalize()
	else:
		details_text += "[color=yellow][b]Awaiting Path Choice[/b][/color]\n"
	
	scion_details_label.text = details_text

func _update_choice_panel():
	"""Update the dyonic choice panel"""
	if not choice_panel:
		return
	
	var choice_available = current_scion_data.get("choice_available", true)
	var choice_already_made = current_scion_data.get("choice_made", false)
	
	if choice_already_made:
		_show_choice_completed()
	elif choice_available:
		_show_choice_options()
	else:
		_show_choice_unavailable()

func _show_choice_options():
	"""Show available choice options"""
	choice_panel.visible = true
	
	if choice_title_label:
		choice_title_label.text = "Choose Your Path"
	
	if choice_description_label:
		var description_text = ""
		description_text += "[center][b]The Dyonic Choice[/b][/center]\n\n"
		description_text += "Every scion must choose their path forward. This choice will shape their destiny and abilities.\n\n"
		description_text += "[b]Fate:[/b] Embrace the threads of destiny and cosmic will.\n"
		description_text += "[b]Bloodline:[/b] Draw power from ancestral heritage and lineage.\n\n"
		description_text += "[color=red][i]This choice cannot be undone.[/i][/color]"
		choice_description_label.text = description_text
	
	# Enable choice buttons
	if fate_button:
		fate_button.disabled = false
		fate_button.text = "Choose Fate"
		fate_button.modulate = Color.CYAN
	
	if bloodline_button:
		bloodline_button.disabled = false
		bloodline_button.text = "Choose Bloodline"
		bloodline_button.modulate = Color.GOLD

func _show_choice_completed():
	"""Show that choice has already been made"""
	choice_panel.visible = true
	
	if choice_title_label:
		choice_title_label.text = "Path Chosen"
	
	if choice_description_label:
		var chosen_path = current_scion_data.get("chosen_path", "Unknown")
		var description_text = ""
		description_text += "[center][b]Path of %s[/b][/center]\n\n" % chosen_path.capitalize()
		description_text += "This scion has already chosen their path and cannot change it.\n\n"
		description_text += _get_path_description(chosen_path)
		choice_description_label.text = description_text
	
	# Disable choice buttons
	if fate_button:
		fate_button.disabled = true
		fate_button.text = "Fate (Chosen)" if current_scion_data.get("chosen_path") == "fate" else "Fate"
		fate_button.modulate = Color.GRAY
	
	if bloodline_button:
		bloodline_button.disabled = true
		bloodline_button.text = "Bloodline (Chosen)" if current_scion_data.get("chosen_path") == "bloodline" else "Bloodline"
		bloodline_button.modulate = Color.GRAY

func _show_choice_unavailable():
	"""Show that choice is not yet available"""
	choice_panel.visible = true
	
	if choice_title_label:
		choice_title_label.text = "Path Locked"
	
	if choice_description_label:
		choice_description_label.text = "[center][color=red][b]Choice Not Available[/b][/color][/center]\n\nThis scion must meet certain requirements before they can choose their path."
	
	# Disable choice buttons
	if fate_button:
		fate_button.disabled = true
		fate_button.text = "Fate (Locked)"
		fate_button.modulate = Color.GRAY
	
	if bloodline_button:
		bloodline_button.disabled = true
		bloodline_button.text = "Bloodline (Locked)"
		bloodline_button.modulate = Color.GRAY

func _update_status_panel():
	"""Update status information panel"""
	if not status_label:
		return
	
	var status_text = ""
	status_text += "[b]Scion Status[/b]\n\n"
	
	# TODO: Add actual status information based on your game logic
	status_text += "[b]Level:[/b] %d\n" % current_scion_data.get("level", 1)
	status_text += "[b]Experience:[/b] %d\n" % current_scion_data.get("experience", 0)
	status_text += "[b]Power Source:[/b] %s\n\n" % _get_power_source_text()
	
	# Requirements for choice (if not made)
	if not current_scion_data.get("choice_made", false):
		status_text += "[b]Choice Requirements:[/b]\n"
		status_text += _get_choice_requirements_text()
	
	status_label.text = status_text

# ============================================================================
# CHOICE HANDLERS
# ============================================================================
func _on_fate_chosen():
	"""Handle fate choice selection"""
	if current_scion_data.get("choice_made", false):
		print("ScionMenu: Choice already made for %s" % current_scion_id)
		return
	
	selected_path = "fate"
	_confirm_choice("fate")

func _on_bloodline_chosen():
	"""Handle bloodline choice selection"""
	if current_scion_data.get("choice_made", false):
		print("ScionMenu: Choice already made for %s" % current_scion_id)
		return
	
	selected_path = "bloodline"
	_confirm_choice("bloodline")

func _confirm_choice(path: String):
	"""Confirm the dyonic choice"""
	var choice_data = _prepare_choice_data(path)
	
	# Emit specific signal for the chosen path
	match path:
		"fate":
			scion_fate_chosen.emit(current_scion_id, choice_data)
		"bloodline":
			scion_bloodline_chosen.emit(current_scion_id, choice_data)
	
	# Emit general choice signal
	scion_choice_confirmed.emit(current_scion_id, path, choice_data)
	
	# Update local state (this would normally be done by the system responding to signals)
	current_scion_data["choice_made"] = true
	current_scion_data["chosen_path"] = path
	choice_made = true
	
	# Refresh display
	_update_display()
	
	print("ScionMenu: %s chose path of %s" % [current_scion_id, path])

func _prepare_choice_data(path: String) -> Dictionary:
	"""Prepare data package for choice confirmation"""
	return {
		"scion_id": current_scion_id,
		"chosen_path": path,
		"timestamp": Time.get_unix_time_from_system(),
		"scion_level": current_scion_data.get("level", 1),
		"bloodline": current_scion_data.get("bloodline", "Unknown"),
		"fate_points": current_scion_data.get("fate_points", 0)
	}

# ============================================================================
# HELPER METHODS
# ============================================================================
func _get_path_description(path: String) -> String:
	"""Get description text for a chosen path"""
	match path:
		"fate":
			return "The scion has embraced the cosmic threads of destiny, gaining power from fate itself."
		"bloodline":
			return "The scion draws strength from their ancestral heritage and genetic legacy."
		_:
			return "Path description not available."

func _get_power_source_text() -> String:
	"""Get power source description"""
	if current_scion_data.get("choice_made", false):
		var path = current_scion_data.get("chosen_path", "Unknown")
		return path.capitalize()
	else:
		return "Undetermined"

func _get_choice_requirements_text() -> String:
	"""Get requirements text for making the choice"""
	# TODO: Implement actual requirements based on your game logic
	var requirements = []
	
	# Example requirements (replace with your actual logic)
	var min_level = 5
	var current_level = current_scion_data.get("level", 1)
	if current_level < min_level:
		requirements.append("• Reach level %d (currently %d)" % [min_level, current_level])
	
	var required_story_flag = "scion_awakening_complete"
	# TODO: Check actual story flags
	# if not StoryManager.has_flag(required_story_flag):
	#     requirements.append("• Complete scion awakening quest")
	
	if requirements.is_empty():
		return "[color=green]All requirements met![/color]"
	else:
		return "\n".join(requirements)

# ============================================================================
# UI EVENT HANDLERS
# ============================================================================
func _on_close_pressed():
	"""Handle close button"""
	_close_menu()

# ============================================================================
# MENU MANAGEMENT
# ============================================================================
func _close_menu():
	"""Close the scion menu"""
	visible = false
	current_scion_id = ""
	current_scion_data.clear()
	choice_made = false
	selected_path = ""
	
	scion_menu_closed.emit()
	print("ScionMenu: Closed")

# ============================================================================
# CLEANUP
# ============================================================================
func cleanup():
	"""Cleanup method for UnifiedUIManager"""
	_close_menu()

# ============================================================================
# DEBUG HELPERS
# ============================================================================
func debug_scion_state():
	"""Debug print current scion state"""
	print("=== SCION MENU DEBUG ===")
	print("Current Scion ID: %s" % current_scion_id)
	print("Choice Made: %s" % choice_made)
	print("Selected Path: %s" % selected_path)
	print("Scion Data: %s" % current_scion_data)
	print("========================")

# ============================================================================
# PUBLIC API FOR EXTERNAL SYSTEMS
# ============================================================================
func force_choice_available(available: bool):
	"""Force choice availability (for testing/admin)"""
	current_scion_data["choice_available"] = available
	_update_display()

func simulate_choice_requirements_met():
	"""Simulate that all choice requirements are met (for testing)"""
	current_scion_data["level"] = 10
	current_scion_data["choice_available"] = true
	_update_display()
