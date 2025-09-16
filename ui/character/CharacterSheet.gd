# === CHARACTER SHEET - WITH JOB DROPDOWN ===
# CharacterSheet.gd - Enhanced with job change functionality
# Displays comprehensive unit data from ArmyManager components

extends Control
class_name CharacterSheet

# =============================================================================
# NODE REFERENCES - AUTO-GENERATED
# =============================================================================
@onready var character_name_label: Label = $ScrollContainer/ContentContainer/HeaderContainer/NameLabel
@onready var character_portrait: TextureRect = $ScrollContainer/ContentContainer/HeaderContainer/PortraitRect

# Section containers
@onready var stats_list: VBoxContainer = $ScrollContainer/ContentContainer/StatsContainer/StatsList
@onready var identity_list: VBoxContainer = $ScrollContainer/ContentContainer/IdentityContainer/IdentityList
@onready var abilities_list: VBoxContainer = $ScrollContainer/ContentContainer/AbilitiesContainer/AbilitiesList
@onready var status_list: VBoxContainer = $ScrollContainer/ContentContainer/StatusContainer/StatusList

# Section labels for showing/hiding
@onready var stats_header: Label = $ScrollContainer/ContentContainer/StatsContainer/StatsHeader
@onready var identity_header: Label = $ScrollContainer/ContentContainer/IdentityContainer/IdentityHeader
@onready var abilities_header: Label = $ScrollContainer/ContentContainer/AbilitiesContainer/AbilitiesHeader
@onready var status_header: Label = $ScrollContainer/ContentContainer/StatusContainer/StatusHeader

# =============================================================================
# STATE
# =============================================================================
var unit_id: String = ""
var army_manager: Node
var unit_data: Dictionary = {}
#TODO add the current modified stats next to the base stats for compare needs to acount for current item and abilities
# Job dropdown reference (will be created dynamically)
var job_dropdown: OptionButton = null

# =============================================================================
# SIGNALS
# =============================================================================

signal equipment_requested(unit_id: String)
signal ability_management_requested(unit_id: String)
signal job_changed(unit_id: String, new_job_id: String)

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	_setup_headers()

func _setup_headers():
	"""Setup section headers"""
	if stats_header:
		stats_header.text = "Base Stats & Combat Info"
	if identity_header:
		identity_header.text = "Identity & Background"
	if abilities_header:
		abilities_header.text = "Abilities & Skills"
	if status_header:
		status_header.text = "Current Status & Notes"

func setup_character(target_unit_id: String, manager):
	"""Setup character sheet - fetches its own data from ArmyManager"""
	self.unit_id = target_unit_id
	self.army_manager = manager
	
	if not army_manager:
		print("❌ CharacterSheet: No army manager provided")
		return
	
	# Wait for @onready variables if needed
	if not character_name_label:
		call_deferred("setup_character", unit_id, army_manager)
		return
	
	# FETCH OUR OWN DATA from ArmyManager
	unit_data = army_manager.get_unit_display_data(unit_id)
	
	if unit_data.is_empty():
		print("⚠️ CharacterSheet: No data found for unit %s" % unit_id)
		_setup_fallback_display()
		return
	
	# Now we have our data, update the display
	_update_display()

func _setup_fallback_display():
	"""Setup fallback display for units without data"""
	character_name_label.text = "Unknown Unit: %s" % unit_id
	_add_label_to_section(stats_list, "No data available", Color.RED)

# =============================================================================
# DISPLAY UPDATE METHODS
# =============================================================================
func _update_display():
	"""Update all character information based on unit data"""
	_clear_all_sections()
	_update_header_info()
	_update_stats_section()
	_update_identity_section()
	_update_abilities_section()
	_update_status_section()

func _update_header_info():
	"""Update header information (name, portrait) - Fixed portrait sizing"""
	# Set character name
	var display_name = unit_data.get("name", unit_id)
	character_name_label.text = display_name
	
	# Set portrait with proper size constraints
	if character_portrait and unit_data.has("identity"):
		# Set container size constraints
		character_portrait.custom_minimum_size = Vector2(256, 384)
		
		var portrait = unit_data.identity.get("portrait", null)
		if portrait:
			character_portrait.texture = portrait
		else:
			var icon = unit_data.identity.get("icon", null)
			if icon:
				character_portrait.texture = icon
			else:
				_set_character_placeholder_portrait()
		
		# Proper scaling to fit within 256x384 container
		character_portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		character_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		
		print("Character portrait constrained to 256x384 for %s" % unit_id)

func _set_character_placeholder_portrait():
	"""Set placeholder for character portrait"""
	if not character_portrait:
		return
	
	character_portrait.texture = null
	character_portrait.custom_minimum_size = Vector2(256, 384)
	
	# TODO: Add bloodline color modulation
	character_portrait.modulate = Color(0.3, 0.3, 0.3, 1.0)

func _update_stats_section():
	"""Update stats and combat information - Enhanced with job dropdown"""
	if not stats_list:
		return
	
	# Level and Experience
	var level = unit_data.get("level", 1)
	_add_label_to_section(stats_list, "Level: %d" % level, Color.WHITE)
	
	if unit_data.has("exp"):
		var exp_data = unit_data.exp
		var current_exp = exp_data.get("current", 0)
		var next_level_exp = exp_data.get("next_level", 0)
		if next_level_exp > 0:
			_add_label_to_section(stats_list, "Experience: %d / %d" % [current_exp, next_level_exp], Color.CYAN)
		else:
			_add_label_to_section(stats_list, "Experience: %d" % current_exp, Color.CYAN)
	
	# Health Points
	if unit_data.has("hp"):
		var hp_data = unit_data.hp
		var current_hp = hp_data.get("current", 0)
		var max_hp = hp_data.get("max", 0)
		var hp_color = Color.GREEN if current_hp > 0 else Color.RED
		_add_label_to_section(stats_list, "Health: %d / %d" % [current_hp, max_hp], hp_color)
	
	# Base Stats (if available)
	if unit_data.has("stats"):
		var stats_data = unit_data.stats
		_add_stats_display(stats_data)
	
	# Job Information with Dropdown
	_add_job_section()
	
	# Charm Hearts
	if unit_data.has("charm_hearts"):
		var hearts_data = unit_data.charm_hearts
		var current_hearts = hearts_data.get("current", 0)
		var max_hearts = hearts_data.get("max", 0)
		var heart_cap = hearts_data.get("cap", 0)
		_add_label_to_section(stats_list, "Charm Hearts: %d / %d (Cap: %d)" % [current_hearts, max_hearts, heart_cap], Color.MAGENTA)
	
	# Add equipment button
	_add_button_to_section(stats_list, "Manage Equipment", _on_equipment_button_pressed)

func _add_job_section():
	"""Add job section with dropdown for job changing"""
	if not stats_list:
		return
	
	# Job header
	_add_label_to_section(stats_list, "Job Management:", Color.YELLOW)
	
	# Current job display
	var current_job_id = "Unknown"
	var default_job_id = "Unknown"
	
	if unit_data.has("job"):
		var job_data = unit_data.job
		current_job_id = job_data.get("current_job_id", "Unknown")
		default_job_id = job_data.get("default_job_id", "Unknown")
	
	_add_label_to_section(stats_list, "Current Job: %s" % current_job_id, Color.WHITE)
	if current_job_id != default_job_id:
		_add_label_to_section(stats_list, "Default Job: %s" % default_job_id, Color.GRAY)
	
	# Job dropdown
	_add_job_dropdown_to_section()
	
	# Reset to default button (if job has changed)
	if current_job_id != default_job_id:
		_add_button_to_section(stats_list, "Reset to Default Job", _on_reset_job_button_pressed)

func _add_job_dropdown_to_section():
	"""Add job selection dropdown to the stats section"""
	if not stats_list:
		return
	
	# Create container for dropdown with label
	var dropdown_container = HBoxContainer.new()
	var dropdown_label = Label.new()
	dropdown_label.text = "Change Job: "
	dropdown_label.custom_minimum_size.x = 100
	
	# Create the dropdown
	job_dropdown = OptionButton.new()
	job_dropdown.custom_minimum_size = Vector2(200, 30)
	
	# Populate dropdown with available jobs
	_populate_job_dropdown()
	
	# Connect the dropdown signal
	job_dropdown.item_selected.connect(_on_job_dropdown_selected)
	
	# Add to container
	dropdown_container.add_child(dropdown_label)
	dropdown_container.add_child(job_dropdown)
	
	# Add container to stats list
	stats_list.add_child(dropdown_container)

func _populate_job_dropdown():
	"""Populate the job dropdown with available jobs"""
	if not job_dropdown:
		return
	
	# Clear existing items
	job_dropdown.clear()
	
	# Get available jobs from JobManager
	var available_jobs = JobManager.get_all_job_ids()
	var current_job_id = ""
	
	if unit_data.has("job"):
		current_job_id = unit_data.job.get("current_job_id", "")
	
	# Add jobs to dropdown
	var current_index = 0
	for i in range(available_jobs.size()):
		var job_id = available_jobs[i]
		
		# Get display name using JobManager helper method
		var display_name = JobManager.get_job_display_name(job_id)
		
		job_dropdown.add_item(display_name)
		job_dropdown.set_item_metadata(i, job_id)
		
		# Set current selection
		if job_id == current_job_id:
			current_index = i
	
	# Set current selection
	job_dropdown.selected = current_index

func _add_stats_display(stats_data: Dictionary):
	"""Add detailed stats display matching actual StatKeys"""
	var stat_names = {
		StatKeys.Key.HP: "Health Points",
		StatKeys.Key.POWER: "Power",
		StatKeys.Key.DEFENSE: "Defense",
		StatKeys.Key.MAGICA: "Magica",
		StatKeys.Key.INTELLECT: "Intellect",
		StatKeys.Key.EGO: "Ego",
		StatKeys.Key.SPEED: "Speed",
		StatKeys.Key.LUCK: "Luck",
		StatKeys.Key.MOVEMENT: "Movement"
	}
	
	for stat_key in stat_names.keys():
		if stats_data.has(stat_key):
			var stat_value = stats_data[stat_key]
			var display_name = stat_names[stat_key]
			_add_label_to_section(stats_list, "%s: %s" % [display_name, str(stat_value)], Color.LIGHT_BLUE)

func _update_identity_section():
	"""Update identity and background information"""
	if not identity_list:
		return
	
	if not unit_data.has("identity"):
		_add_label_to_section(identity_list, "No identity data available", Color.GRAY)
		return
	
	var identity_data = unit_data.identity
	
	# Basic identity info
	var unit_name = identity_data.get("unit_name", "Unknown")
	var unit_title = identity_data.get("unit_title", "")
	_add_label_to_section(identity_list, "Name: %s" % unit_name, Color.WHITE)
	
	if not unit_title.is_empty():
		_add_label_to_section(identity_list, "Title: %s" % unit_title, Color.YELLOW)
	
	# Bloodline information
	var bloodline_name = identity_data.get("bloodline_name", "Unknown")
	_add_label_to_section(identity_list, "Bloodline: %s" % bloodline_name, Color.CYAN)
	
	# Recruitment status
	var is_recruitable = identity_data.get("is_recruitable", true)
	var recruitable_text = "Recruitable" if is_recruitable else "Not Recruitable"
	var recruitable_color = Color.GREEN if is_recruitable else Color.RED
	_add_label_to_section(identity_list, recruitable_text, recruitable_color)
	
	# Data validation
	var has_valid_data = identity_data.get("has_valid_data", false)
	var validation_text = "Data Valid" if has_valid_data else "Data Issues"
	var validation_color = Color.GREEN if has_valid_data else Color.ORANGE
	_add_label_to_section(identity_list, validation_text, validation_color)

func _update_abilities_section():
	"""Update abilities and skills information with management button"""
	if not abilities_list:
		return
	
	if not unit_data.has("abilities"):
		_add_label_to_section(abilities_list, "No abilities data available", Color.GRAY)
		_add_button_to_section(abilities_list, "Manage Abilities", _on_ability_button_pressed)
		return
	
	var abilities_data = unit_data.abilities
	
	# Active abilities
	var learned_active = abilities_data.get("learned_active", 0)
	var equipped_active = abilities_data.get("equipped_active", 0)
	_add_label_to_section(abilities_list, "Active Abilities: %d equipped / %d learned" % [equipped_active, learned_active], Color.RED)
	
	# Passive abilities
	var learned_passive = abilities_data.get("learned_passive", 0)
	var equipped_passive = abilities_data.get("equipped_passive", 0)
	_add_label_to_section(abilities_list, "Passive Abilities: %d equipped / %d learned" % [equipped_passive, learned_passive], Color.BLUE)
	
	# Ability slots usage
	_add_label_to_section(abilities_list, "Active Slots: %d / 2" % equipped_active, Color.ORANGE)
	_add_label_to_section(abilities_list, "Passive Slots: %d / 6" % equipped_passive, Color.ORANGE)
	
	# Add ability management button
	_add_button_to_section(abilities_list, "Manage Abilities", _on_ability_button_pressed)

func _update_status_section(): 
	"""Update current status and notes"""
	if not status_list:
		return
	
	# Lifecycle status
	var lifecycle_status = unit_data.get("lifecycle_status", "UNKNOWN")
	_add_label_to_section(status_list, "Status: %s" % lifecycle_status)
	
	# Availability
	var availability = unit_data.get("availability", "UNKNOWN")
	_add_label_to_section(status_list, "Availability: %s" % availability)
	
	# Special flags
	var is_recruited = unit_data.get("recruited", false)
	var recruited_text = "Recruited" if is_recruited else "Not Recruited"
	var recruited_color = Color.GREEN if is_recruited else Color.RED
	_add_label_to_section(status_list, recruited_text, recruited_color)
	
	var is_story_character = unit_data.get("story_character", false)
	if is_story_character:
		_add_label_to_section(status_list, "Story Character", Color.GOLD)
	
	# Notes
	var notes = unit_data.get("notes", "")
	if not notes.is_empty():
		_add_label_to_section(status_list, "Notes: %s" % notes, Color.GRAY)

# =============================================================================
# UI HELPER METHODS
# =============================================================================
func _clear_all_sections():
	"""Clear all section content"""
	_clear_section(stats_list)
	_clear_section(identity_list)
	_clear_section(abilities_list)
	_clear_section(status_list)
	
	# Reset job dropdown reference
	job_dropdown = null

func _clear_section(container: VBoxContainer):
	"""Clear section content"""
	if container:
		for child in container.get_children():
			child.queue_free()

func _add_label_to_section(container: VBoxContainer, text: String, color: Color = Color.WHITE):
	"""Helper to add labels to sections"""
	if not container:
		return
	
	var label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(label)

func _add_button_to_section(container: VBoxContainer, text: String, callback: Callable):
	"""Helper to add buttons to sections"""
	if not container:
		return
	
	var button = Button.new()
	button.text = text
	button.pressed.connect(callback)
	container.add_child(button)

# =============================================================================
# EVENT HANDLERS
# =============================================================================
func _on_equipment_button_pressed():
	"""Handle equipment management button press - Routes via signal"""
	equipment_requested.emit(unit_id)
	print("🎒 CharacterSheet: Equipment management requested for %s" % unit_id)
#TODO add a close to the current menus 
func _on_ability_button_pressed():
	"""Handle ability management button press - Routes via signal"""
	ability_management_requested.emit(unit_id)
	print("⚡ CharacterSheet: Ability management requested for %s" % unit_id)
#TODO add a close to the upper menu this logic should posably live inside the armyui not this menu maybe it shoud emit to the upper menu that then sends the signal and close out the full menu
func _on_job_dropdown_selected(index: int):
	"""Handle job dropdown selection"""
	if not job_dropdown:
		return
	
	var selected_job_id = job_dropdown.get_item_metadata(index)
	if not selected_job_id:
		print("⚠️ CharacterSheet: No job ID found for dropdown index %d" % index)
		return
	
	var current_job_id = ""
	if unit_data.has("job"):
		current_job_id = unit_data.job.get("current_job_id", "")
	
	# Don't change if it's the same job
	if selected_job_id == current_job_id:
		return
	
	print("💼 CharacterSheet: Job change requested for %s: %s → %s" % [unit_id, current_job_id, selected_job_id])
	
	# Attempt to change the job using JobIntegrator
	var unit_state = army_manager.get_unit_state(unit_id)
	if unit_state:
		var success = JobIntegrator.change_job(unit_state, selected_job_id)
		if success:
			# Emit signal for other systems
			job_changed.emit(unit_id, selected_job_id)
			
			# Refresh the display to show the change
			refresh_display()
			
			print("✅ CharacterSheet: Job changed successfully for %s" % unit_id)
		else:
			print("❌ CharacterSheet: Failed to change job for %s" % unit_id)
			# Reset dropdown to current job
			_populate_job_dropdown()
	else:
		print("❌ CharacterSheet: No unit state found for %s" % unit_id)
		# Reset dropdown to current job
		_populate_job_dropdown()

func _on_reset_job_button_pressed():
	"""Handle reset to default job button press"""
	var unit_state = army_manager.get_unit_state(unit_id)
	if unit_state:
		var success = JobIntegrator.reset_to_default_job(unit_state)
		if success:
			print("🔄 CharacterSheet: Reset %s to default job" % unit_id)
			
			# Get the new job ID for the signal
			var job_comp = unit_state.get_job_component()
			if job_comp:
				job_changed.emit(unit_id, job_comp.get_current_job())
			
			# Refresh the display
			refresh_display()
		else:
			print("❌ CharacterSheet: Failed to reset job for %s" % unit_id)

# =============================================================================
# PUBLIC API
# =============================================================================
func refresh_display():
	"""Refresh display with current data"""
	if army_manager and not unit_id.is_empty():
		unit_data = army_manager.get_unit_display_data(unit_id)
		_update_display()

func get_unit_id() -> String:
	"""Get the unit ID this sheet displays"""
	return unit_id

func get_unit_data() -> Dictionary:
	"""Get the current unit data"""
	return unit_data.duplicate()
