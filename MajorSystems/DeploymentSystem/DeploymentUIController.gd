# =============================================================================
# DEPLOYMENT UI CONTROLLER - Updated for New DeploymentSystem API
# =============================================================================

class_name DeploymentUIController
extends Control

# =============================================================================
# UI COMPONENTS
# =============================================================================
@onready var unit_picker_panel: Panel
@onready var unit_list: ItemList
@onready var zone_info_label: Label
@onready var confirm_button: Button
@onready var cancel_button: Button
@onready var remove_button: Button
@onready var completion_panel: Panel
@onready var complete_deployment_button: Button
@onready var deployment_status_label: Label

# =============================================================================
# STATE
# =============================================================================
var deployment_system: DeploymentSystem
var army_manager: Node
var battle_events: BattleEventBus
var sprite_service: UnitSpriteService
var current_zone_id: String = ""
var available_units: Array[String] = []
var is_picker_open: bool = false

# =============================================================================
# SIGNALS
# =============================================================================
signal unit_selected_for_zone(unit_id: String, zone_id: String)
signal unit_picker_closed()
signal zone_cleared(zone_id: String)

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	name = "DeploymentUIController"
	_setup_ui()
	print("🎨 DeploymentUIController: UI ready")

func _setup_ui():
	"""Set up UI components programmatically if not in scene"""
	if not unit_picker_panel:
		_create_ui_components()
	
	# Connect signals
	if confirm_button:
		confirm_button.pressed.connect(_on_confirm_pressed)
	if cancel_button:
		cancel_button.pressed.connect(_on_cancel_pressed)
	if remove_button:
		remove_button.pressed.connect(_on_remove_pressed)
	if unit_list:
		unit_list.item_selected.connect(_on_unit_selected)
	if complete_deployment_button:
		complete_deployment_button.pressed.connect(_on_complete_deployment_pressed)
	
	# Hide picker initially
	_hide_picker()

func _create_ui_components():
	"""Create UI components programmatically"""
	# Main panel
	unit_picker_panel = Panel.new()
	unit_picker_panel.focus_mode = Control.FOCUS_CLICK
	add_child(unit_picker_panel)
	unit_picker_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	unit_picker_panel.size = Vector2(400, 300)
	
	# Layout container
	var vbox = VBoxContainer.new()
	unit_picker_panel.add_child(vbox)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 10)
	
	# Zone info label
	zone_info_label = Label.new()
	vbox.add_child(zone_info_label)
	zone_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_info_label.text = "Select Unit for Zone"
	
	# Unit list
	unit_list = ItemList.new()
	vbox.add_child(unit_list)
	unit_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	# Button container
	var hbox = HBoxContainer.new()
	vbox.add_child(hbox)
	hbox.add_theme_constant_override("separation", 10)
	
	# Buttons
	confirm_button = Button.new()
	hbox.add_child(confirm_button)
	confirm_button.text = "Deploy"
	confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	remove_button = Button.new()
	hbox.add_child(remove_button)
	remove_button.text = "Remove"
	remove_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	cancel_button = Button.new()
	hbox.add_child(cancel_button)
	cancel_button.text = "Cancel"
	cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	# Create completion panel
	_create_completion_panel()

func _create_completion_panel():
	"""Create deployment completion panel"""
	completion_panel = Panel.new()
	add_child(completion_panel)
	completion_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	completion_panel.size = Vector2(300, 120)
	completion_panel.position.x -= 320  # Offset from right edge
	completion_panel.position.y += 20   # Offset from top
	
	var vbox = VBoxContainer.new()
	completion_panel.add_child(vbox)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 10)
	
	# Status label
	deployment_status_label = Label.new()
	vbox.add_child(deployment_status_label)
	deployment_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deployment_status_label.text = "No units deployed"
	
	# Complete button
	complete_deployment_button = Button.new()
	vbox.add_child(complete_deployment_button)
	complete_deployment_button.text = "Start Battle"
	complete_deployment_button.disabled = true

# =============================================================================
# DEPENDENCY INJECTION
# =============================================================================
func inject_systems(systems: Dictionary):
	"""Inject system dependencies"""
	deployment_system = systems.get("deployment_system")
	army_manager = systems.get("army_manager")
	battle_events = systems.get("battle_events")
	sprite_service = systems.get("sprite_service")
	
	# Connect to deployment system signals
	if deployment_system:
		if deployment_system.has_signal("deployment_status_changed"):
			if not deployment_system.deployment_status_changed.is_connected(_on_deployment_status_changed):
				deployment_system.deployment_status_changed.connect(_on_deployment_status_changed)
	
	print("🔗 DeploymentUIController: Systems injected - Deployment:%s Army:%s Events:%s Sprite:%s" % [
		deployment_system != null, army_manager != null, battle_events != null, sprite_service != null
	])

# =============================================================================
# UNIT PICKER INTERFACE
# =============================================================================
func open_unit_picker(zone_id: String, filtered_units: Array[String]):
	"""Open unit picker for specific zone with filtered unit list"""
	current_zone_id = zone_id
	available_units = filtered_units.duplicate()
	
	# Update UI
	_populate_unit_list()
	_update_zone_info()
	_show_picker()
	
	is_picker_open = true
	
	print("🎨 DeploymentUIController: Opened picker for zone %s (%d units)" % [
		zone_id, available_units.size()
	])

func _populate_unit_list():
	"""Populate the unit list with available units"""
	if not unit_list:
		return
	
	unit_list.clear()
	
	# Check if zone is currently occupied
	var zone_occupant = ""
	if deployment_system:
		zone_occupant = deployment_system.get_zone_occupant(current_zone_id)
	
	# Add available units
	for unit_id in available_units:
		var display_name = _get_unit_display_name(unit_id)
		var is_gated = deployment_system.is_unit_gated(unit_id) if deployment_system else false
		
		# Show gating status
		if is_gated:
			display_name += " (Deployed)"
		
		unit_list.add_item(display_name)
		
		# Store unit_id as metadata
		var item_index = unit_list.get_item_count() - 1
		unit_list.set_item_metadata(item_index, unit_id)
		
		# Disable gated units (except if they're in this zone)
		if is_gated and zone_occupant != unit_id:
			unit_list.set_item_disabled(item_index, true)
	
	# Update button states
	if confirm_button:
		confirm_button.disabled = true  # Enable when selection is made
	
	if remove_button:
		remove_button.disabled = zone_occupant.is_empty()

func _get_unit_display_name(unit_id: String) -> String:
	"""Get display name for unit in list"""
	if not army_manager:
		return unit_id
	
	# Try to get unit display data
	if army_manager.has_method("get_unit_display_data"):
		var display_data = army_manager.get_unit_display_data(unit_id)
		if display_data and display_data.has("name"):
			var name = display_data.name
			var level = display_data.get("level", 1)
			return "%s (Lv.%d)" % [name, level]
	
	return unit_id

func _update_zone_info():
	"""Update zone information display"""
	if not zone_info_label:
		return
	
	var zone = deployment_system.get_zone(current_zone_id) if deployment_system else null
	if zone:
		var occupant = deployment_system.get_zone_occupant(current_zone_id)
		var zone_data = zone.get_zone_data()
		var tile_count = zone_data.get("tile_count", 0)
		
		if occupant.is_empty():
			zone_info_label.text = "Select Unit for %s (%d tiles)" % [
				current_zone_id, tile_count
			]
		else:
			var occupant_name = _get_unit_display_name(occupant)
			zone_info_label.text = "Zone %s occupied by %s\nSelect new unit to replace" % [
				current_zone_id, occupant_name
			]
	else:
		zone_info_label.text = "Zone: %s" % current_zone_id

func _show_picker():
	"""Show the unit picker"""
	if unit_picker_panel:
		unit_picker_panel.visible = true
		unit_picker_panel.grab_focus()

func _hide_picker():
	"""Hide the unit picker"""
	if unit_picker_panel:
		unit_picker_panel.visible = false
	
	current_zone_id = ""
	available_units.clear()
	is_picker_open = false

# =============================================================================
# DEPLOYMENT STATUS MANAGEMENT
# =============================================================================
func _on_deployment_status_changed(is_ready: bool, deployed_count: int):
	"""Handle deployment status changes from DeploymentSystem"""
	_update_completion_panel(is_ready, deployed_count)

func _update_completion_panel(is_ready: bool, deployed_count: int):
	"""Update the completion panel"""
	if not deployment_status_label or not complete_deployment_button:
		return
	
	# Update status text
	var status_text = "Units deployed: %d" % deployed_count
	if is_ready:
		status_text += "\nReady to start battle!"
	else:
		status_text += "\nDeploy more units"
	
	deployment_status_label.text = status_text
	
	# Update button state
	complete_deployment_button.disabled = not is_ready

func set_completion_enabled(enabled: bool):
	"""Set completion button enabled state (called by DeploymentSystem)"""
	if complete_deployment_button:
		complete_deployment_button.disabled = not enabled

# =============================================================================
# EVENT HANDLERS
# =============================================================================
func _on_unit_selected(index: int):
	"""Handle unit selection in list"""
	if confirm_button:
		confirm_button.disabled = false

func _on_confirm_pressed():
	"""Handle confirm button press"""
	if not unit_list or unit_list.get_selected_items().is_empty():
		return
	
	var selected_index = unit_list.get_selected_items()[0]
	var selected_unit_id = unit_list.get_item_metadata(selected_index)
	
	if selected_unit_id and not selected_unit_id.is_empty():
		_deploy_unit_to_zone(selected_unit_id, current_zone_id)

func _on_remove_pressed():
	"""Handle remove button press"""
	if current_zone_id.is_empty():
		return
	
	_remove_unit_from_zone(current_zone_id)

func _on_cancel_pressed():
	"""Handle cancel button press"""
	_close_picker()

func _on_complete_deployment_pressed():
	"""Handle complete deployment button press"""
	if deployment_system and deployment_system.can_complete_deployment():
		deployment_system.complete_deployment()

# =============================================================================
# DEPLOYMENT ACTIONS - Updated for New DeploymentSystem API
# =============================================================================
func _deploy_unit_to_zone(unit_id: String, zone_id: String):
	"""Deploy selected unit to zone"""
	if not deployment_system:
		push_error("❌ DeploymentUIController: No deployment system")
		return
	
	# Use assign_unit_to_zone method from updated DeploymentSystem
	if deployment_system.assign_unit_to_zone(unit_id, zone_id):
		print("✅ DeploymentUIController: Deployed %s to %s" % [unit_id, zone_id])
		unit_selected_for_zone.emit(unit_id, zone_id)
		_close_picker()
	else:
		push_warning("⚠️ DeploymentUIController: Failed to deploy %s to %s" % [unit_id, zone_id])
		# Could show error message to user here

func _remove_unit_from_zone(zone_id: String):
	"""Remove unit from zone"""
	if not deployment_system:
		return
	
	# Use remove_unit_from_zone method from updated DeploymentSystem
	if deployment_system.remove_unit_from_zone(zone_id):
		print("🗑️ DeploymentUIController: Removed unit from %s" % zone_id)
		zone_cleared.emit(zone_id)
		_close_picker()
	else:
		push_warning("⚠️ DeploymentUIController: Failed to remove unit from %s" % zone_id)

func _close_picker():
	"""Close the unit picker"""
	_hide_picker()
	unit_picker_closed.emit()

# =============================================================================
# UTILITY METHODS
# =============================================================================
func update_picker_if_open():
	"""Update picker if currently open (for live updates)"""
	if is_picker_open and not current_zone_id.is_empty():
		# Refresh available units using correct method
		if deployment_system:
			var updated_units = deployment_system.get_available_units_for_zone(current_zone_id)
			if updated_units != available_units:
				available_units = updated_units
				_populate_unit_list()

func get_picker_state() -> Dictionary:
	"""Get current picker state for debugging"""
	return {
		"is_open": is_picker_open,
		"current_zone": current_zone_id,
		"available_units_count": available_units.size(),
		"has_selection": unit_list.get_selected_items().size() > 0 if unit_list else false,
		"deployment_ready": complete_deployment_button.disabled if complete_deployment_button else false
	}

# =============================================================================
# GATING SYSTEM INTEGRATION
# =============================================================================
func show_gated_units_info():
	"""Show information about gated units"""
	if not deployment_system:
		return
	
	var gated_units = deployment_system.get_deployed_units()
	print("🔒 Gated units: %s" % gated_units)
	
	# Could show this in UI if needed

func force_ungate_unit(unit_id: String):
	"""Force ungate a unit (admin function)"""
	if deployment_system:
		deployment_system.force_ungate_unit(unit_id)
		update_picker_if_open()

# =============================================================================
# CLEANUP
# =============================================================================
func cleanup():
	"""Clean up UI controller"""
	_hide_picker()
	
	# Disconnect signals
	if deployment_system and deployment_system.has_signal("deployment_status_changed"):
		if deployment_system.deployment_status_changed.is_connected(_on_deployment_status_changed):
			deployment_system.deployment_status_changed.disconnect(_on_deployment_status_changed)
	
	print("🧹 DeploymentUIController: Cleaned up")

# =============================================================================
# ADDITIONAL UI FEATURES
# =============================================================================
func create_deployment_overview_ui() -> Control:
	"""Create overview UI showing all zones and their status"""
	var overview_panel = Panel.new()
	overview_panel.size = Vector2(300, 400)
	
	var vbox = VBoxContainer.new()
	overview_panel.add_child(vbox)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	# Title
	var title_label = Label.new()
	vbox.add_child(title_label)
	title_label.text = "Deployment Overview"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Zone list
	var zone_list = ItemList.new()
	vbox.add_child(zone_list)
	zone_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	# Populate with current deployment status
	if deployment_system:
		var status = deployment_system.get_deployment_status()
		var assignments = status.get("assignments", {})
		
		for zone_id in assignments:
			var unit_id = assignments[zone_id]
			var unit_name = _get_unit_display_name(unit_id)
			zone_list.add_item("%s: %s" % [zone_id, unit_name])
	
	# Action buttons
	var button_hbox = HBoxContainer.new()
	vbox.add_child(button_hbox)
	
	var clear_all_button = Button.new()
	button_hbox.add_child(clear_all_button)
	clear_all_button.text = "Clear All"
	clear_all_button.pressed.connect(_on_clear_all_pressed)
	
	var start_battle_button = Button.new()
	button_hbox.add_child(start_battle_button)
	start_battle_button.text = "Start Battle"
	start_battle_button.pressed.connect(_on_start_battle_pressed)
	start_battle_button.disabled = not deployment_system.can_complete_deployment() if deployment_system else true
	
	return overview_panel

func _on_clear_all_pressed():
	"""Handle clear all button"""
	if deployment_system:
		deployment_system.clear_all_deployments()

func _on_start_battle_pressed():
	"""Handle start battle button"""
	if deployment_system:
		deployment_system.complete_deployment()

# =============================================================================
# DEBUG METHODS
# =============================================================================
func debug_ui_state():
	"""Debug UI state"""
	print("=== DEPLOYMENT UI DEBUG ===")
	print("Picker open: %s" % is_picker_open)
	print("Current zone: %s" % current_zone_id)
	print("Available units: %d" % available_units.size())
	
	if deployment_system:
		var status = deployment_system.get_deployment_status()
		print("Deployment status: %s" % status)
	
	print("===========================")

func refresh_all_ui():
	"""Refresh all UI components"""
	if is_picker_open:
		update_picker_if_open()
	
	if deployment_system:
		var status = deployment_system.get_deployment_status()
		_update_completion_panel(
			status.get("is_ready", false),
			status.get("zones_assigned", 0)
		)
