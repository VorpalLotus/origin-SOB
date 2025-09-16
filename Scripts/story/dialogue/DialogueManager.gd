# ============================================================================
# DIALOGUE MANAGER - Context Menu Integration
# ============================================================================
extends Node
class_name DialogueManager

# ============================================================================
# SIGNALS
# ============================================================================
signal dialogue_started(dialogue_resource: UnitDialogueResource)
signal dialogue_completed(dialogue_resource: UnitDialogueResource)
signal dialogue_option_selected(option_data: Dictionary, dialogue_resource: UnitDialogueResource)

# ============================================================================
# EXPORTED PROPERTIES
# ============================================================================
@export_group("System References")
@export var unit_dialogue_system: UnitDialogueSystem
@export var dialogue_ui: DialogueUI

# ============================================================================
# SYSTEM REFERENCES
# ============================================================================
var menu_manager: MenuManager
var placeholder_manager: PlaceholderManager

# ============================================================================
# STATE
# ============================================================================
var is_active: bool = false
var current_dialogue_resource: UnitDialogueResource

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	if EventBus.has_signal("dialogue_requested"):
		EventBus.dialogue_requested.connect(_on_dialogue_requested)
	_setup_dialogue_system()  # Add this line


func _setup_dialogue_system():
	"""Setup dialogue system connections"""
	if unit_dialogue_system:
		if not unit_dialogue_system.dialogue_started.is_connected(_on_dialogue_started):
			unit_dialogue_system.dialogue_started.connect(_on_dialogue_started)
		if not unit_dialogue_system.dialogue_ended.is_connected(_on_dialogue_ended):
			unit_dialogue_system.dialogue_ended.connect(_on_dialogue_ended)
		if not unit_dialogue_system.option_selected.is_connected(_on_option_selected):
			unit_dialogue_system.option_selected.connect(_on_option_selected)
		
		print("DialogueManager: Connected to UnitDialogueSystem")
	else:
		print("DialogueManager: UnitDialogueSystem not assigned")
	
	# Register with MenuManager
	if menu_manager and dialogue_ui:
		menu_manager.register_menu(MenuManager.MenuType.DIALOGUE, dialogue_ui, self)
		print("DialogueManager: Registered with MenuManager")

# ============================================================================
# PUBLIC API - Updated for context menu usage
# ============================================================================
func start_unit_dialogue(unit_id: String) -> bool:
	"""Start dialogue for a specific unit - called by context menu"""
	if unit_id.is_empty():
		print("DialogueManager: Cannot start dialogue - empty unit_id")
		return false
	
	if menu_manager and not menu_manager.can_open_menu(MenuManager.MenuType.DIALOGUE):
		print("DialogueManager: Cannot start dialogue - higher priority menu open")
		return false
	
	if is_active:
		print("DialogueManager: Dialogue already active")
		return false
	
	# Get dialogue resource using multiple strategies
	var dialogue_resource = _get_dialogue_resource_for_unit(unit_id)
	if not dialogue_resource:
		print("DialogueManager: No dialogue resource found for unit: %s" % unit_id)
		return false
	
	# Open through MenuManager
	if menu_manager:
		if not menu_manager.open_menu(MenuManager.MenuType.DIALOGUE):
			print("DialogueManager: Failed to open dialogue menu")
			return false
	
	# Start dialogue
	if unit_dialogue_system:
		var success = unit_dialogue_system.start_dialogue_with_resource(dialogue_resource)
		if success:
			current_dialogue_resource = dialogue_resource
			print("DialogueManager: Started dialogue with %s" % dialogue_resource.character_name)
		else:
			if menu_manager:
				menu_manager.close_menu(MenuManager.MenuType.DIALOGUE)
		return success
	
	print("DialogueManager: UnitDialogueSystem not available")
	if menu_manager:
		menu_manager.close_menu(MenuManager.MenuType.DIALOGUE)
	return false
func _on_dialogue_requested(unit_id: String):
	start_unit_dialogue(unit_id)
func can_start_dialogue_for_unit(unit_id: String) -> bool:
	"""Check if dialogue can be started for a specific unit - called by context menu"""
	if unit_id.is_empty():
		return false
	
	if is_active:
		return false
	
	if menu_manager and not menu_manager.can_open_menu(MenuManager.MenuType.DIALOGUE):
		return false
	
	# Check if unit has dialogue resource
	var dialogue_resource = _get_dialogue_resource_for_unit(unit_id)
	return dialogue_resource != null and dialogue_resource.is_valid()

func end_current_dialogue():
	"""End current dialogue"""
	if not is_active:
		return
	
	if unit_dialogue_system:
		unit_dialogue_system.end_dialogue()
	
	if menu_manager:
		menu_manager.close_menu(MenuManager.MenuType.DIALOGUE)

# ============================================================================
# DIALOGUE RESOURCE LOOKUP - Multi-strategy approach
# ============================================================================
func _get_dialogue_resource_for_unit(unit_id: String) -> UnitDialogueResource:
	"""Get dialogue resource using multiple strategies"""
	
	# Strategy 1: Find placeholder with matching unit_id
	var dialogue_resource = _get_resource_from_placeholder(unit_id)
	if dialogue_resource:
		return dialogue_resource
	
	# Strategy 2: Try to load from a dialogue resource registry
	dialogue_resource = _get_resource_from_registry(unit_id)
	if dialogue_resource:
		return dialogue_resource
	
	# Strategy 3: Try to dynamically create from unit data
	dialogue_resource = _create_dynamic_dialogue_resource(unit_id)
	if dialogue_resource:
		return dialogue_resource
	
	# No resource found
	print("DialogueManager: No dialogue resource found for unit: %s" % unit_id)
	return null

func _get_resource_from_placeholder(unit_id: String) -> UnitDialogueResource:
	"""Get dialogue resource from unit placeholder"""
	var placeholders = get_tree().get_nodes_in_group("unit_story_map_placeholder")
	
	for placeholder in placeholders:
		if placeholder.has_method("get_unit_id") and placeholder.get_unit_id() == unit_id:
			if placeholder.has_method("get_dialogue_resource"):
				var resource = placeholder.get_dialogue_resource()
				if resource and resource.is_valid():
					print("DialogueManager: Found dialogue resource in placeholder for %s" % unit_id)
					return resource
	
	return null

func _get_resource_from_registry(unit_id: String) -> UnitDialogueResource:
	"""Get dialogue resource from a dialogue registry (if you have one)"""
	# Check if you have a DialogueRegistry autoload or manager
	var dialogue_registry = get_node_or_null("/root/DialogueRegistry")
	if dialogue_registry and dialogue_registry.has_method("get_dialogue_resource"):
		var resource = dialogue_registry.get_dialogue_resource(unit_id)
		if resource and resource.is_valid():
			print("DialogueManager: Found dialogue resource in registry for %s" % unit_id)
			return resource
	
	return null

func _create_dynamic_dialogue_resource(unit_id: String) -> UnitDialogueResource:
	"""Create a basic dialogue resource dynamically from unit data"""
	# Get unit data
	var unit_data = _get_unit_data(unit_id)
	if unit_data.is_empty():
		return null
	
	# Create basic dialogue resource
	var resource = UnitDialogueResource.new()
	resource.dialogue_id = unit_id
	resource.character_name = unit_data.get("name", unit_id.replace("_", " ").capitalize())
	resource.greeting_text = "Hello there! What can I do for you?"
	
	# Add basic options - you'll need to adjust this based on your actual dialogue option structure
	# For now, just leave empty options array since we don't know your exact option format
	resource.base_options = []
	
	if resource.is_valid():
		print("DialogueManager: Created dynamic dialogue resource for %s" % unit_id)
		return resource
	
	return null

func _get_unit_data(unit_id: String) -> Dictionary:
	"""Get unit data from army manager or registry"""
	# Try ArmyManager first
	var army_manager = get_node_or_null("/root/ArmyManager")
	if not army_manager:
		army_manager = ArmyManager
	
	if army_manager and army_manager.has_method("get_unit_display_data"):
		var data = army_manager.get_unit_display_data(unit_id)
		if not data.is_empty():
			return data
	
	# Try UnitRegistry
	var unit_registry = get_node_or_null("/root/UnitRegistry")
	if unit_registry and unit_registry.has_method("get_unit_by_id"):
		var unit = unit_registry.get_unit_by_id(unit_id)
		if unit:
			return unit
	
	# Return basic data
	return {
		"id": unit_id,
		"name": unit_id.replace("_", " ").capitalize()
	}

# ============================================================================
# EVENT HANDLERS
# ============================================================================
func _on_dialogue_started(dialogue_resource: UnitDialogueResource):
	"""Handle dialogue started"""
	is_active = true
	current_dialogue_resource = dialogue_resource
	
	print("DialogueManager: Dialogue started with %s" % dialogue_resource.character_name)
	dialogue_started.emit(dialogue_resource)

func _on_dialogue_ended(dialogue_resource: UnitDialogueResource):
	"""Handle dialogue ended"""
	is_active = false
	var ended_resource = current_dialogue_resource
	current_dialogue_resource = null
	
	print("DialogueManager: Dialogue completed")
	dialogue_completed.emit(ended_resource)
	
	if menu_manager:
		menu_manager.close_menu(MenuManager.MenuType.DIALOGUE)

func _on_option_selected(option_data: Dictionary, dialogue_resource: UnitDialogueResource):
	"""Handle option selected"""
	print("DialogueManager: Option selected - %s" % option_data.get("text", "Unknown"))
	dialogue_option_selected.emit(option_data, dialogue_resource)
	
	# Handle special option effects
	_handle_special_option_effects(option_data, dialogue_resource)

func _handle_special_option_effects(option_data: Dictionary, dialogue_resource: UnitDialogueResource):
	"""Handle special effects from dialogue options"""
	var option_type = option_data.get("type", "")
	
	match option_type:
		"unlock":
			var unlock_id = option_data.get("unlock_id", "")
			if not unlock_id.is_empty():
				print("DialogueManager: Triggering unlock %s for unit %s" % [unlock_id, dialogue_resource.dialogue_id])
				if EventBus and EventBus.has_signal("special_unlock_triggered"):
					EventBus.special_unlock_triggered.emit(dialogue_resource.dialogue_id, unlock_id)
		
		"purchase":
			if EventBus and EventBus.has_signal("dialogue_purchase_requested"):
				EventBus.dialogue_purchase_requested.emit(option_data, dialogue_resource.dialogue_id)
		
		"relationship":
			var relationship_change = option_data.get("relationship_change", 0)
			if relationship_change != 0:
				print("DialogueManager: Relationship change: %+d for %s" % [relationship_change, dialogue_resource.dialogue_id])
				if EventBus and EventBus.has_signal("relationship_changed"):
					EventBus.relationship_changed.emit(dialogue_resource.dialogue_id, "player", relationship_change)

# ============================================================================
# SYSTEM INTEGRATION
# ============================================================================
func set_placeholder_manager(manager: PlaceholderManager):
	"""Set placeholder manager reference"""
	placeholder_manager = manager
	print("DialogueManager: PlaceholderManager reference set")

func set_menu_manager(manager: MenuManager):
	"""Set menu manager reference"""
	menu_manager = manager
	
	if dialogue_ui:
		menu_manager.register_menu(MenuManager.MenuType.DIALOGUE, dialogue_ui, self)
	
	print("DialogueManager: MenuManager reference set")

# ============================================================================
# QUERIES - Updated for context menu
# ============================================================================
func is_dialogue_active() -> bool:
	"""Check if dialogue is currently active"""
	return is_active

func get_current_dialogue_resource() -> UnitDialogueResource:
	"""Get current dialogue resource"""
	return current_dialogue_resource

func get_current_character_name() -> String:
	"""Get current character name"""
	return current_dialogue_resource.character_name if current_dialogue_resource else ""

func can_start_dialogue() -> bool:
	"""Check if dialogue can be started in general"""
	if is_active:
		return false
	
	if menu_manager:
		return menu_manager.can_open_menu(MenuManager.MenuType.DIALOGUE)
	
	return true

func has_dialogue_for_unit(unit_id: String) -> bool:
	"""Check if a specific unit has dialogue available - for context menu button state"""
	if unit_id.is_empty():
		return false
	
	var dialogue_resource = _get_dialogue_resource_for_unit(unit_id)
	return dialogue_resource != null and dialogue_resource.is_valid()

# ============================================================================
# CONTEXT MENU INTEGRATION HELPERS
# ============================================================================
func get_dialogue_preview(unit_id: String) -> String:
	"""Get a preview of what the unit might say - for context menu tooltips"""
	var dialogue_resource = _get_dialogue_resource_for_unit(unit_id)
	if not dialogue_resource:
		return "No dialogue available"
	
	var greeting = dialogue_resource.greeting_text
	if greeting.length() > 50:
		return greeting.substr(0, 47) + "..."
	return greeting

func validate_unit_dialogue_availability(unit_id: String) -> Dictionary:
	"""Get detailed info about dialogue availability for this unit"""
	var result = {
		"available": false,
		"reason": "",
		"resource_found": false,
		"preview": ""
	}
	
	if unit_id.is_empty():
		result.reason = "Empty unit ID"
		return result
	
	var dialogue_resource = _get_dialogue_resource_for_unit(unit_id)
	if not dialogue_resource:
		result.reason = "No dialogue resource found"
		return result
	
	result.resource_found = true
	
	if not dialogue_resource.is_valid():
		result.reason = "Invalid dialogue resource"
		return result
	
	if is_active:
		result.reason = "Dialogue already active"
		return result
	
	if menu_manager and not menu_manager.can_open_menu(MenuManager.MenuType.DIALOGUE):
		result.reason = "Higher priority menu open"
		return result
	
	result.available = true
	result.preview = dialogue_resource.greeting_text
	return result

# ============================================================================
# DEBUG
# ============================================================================
func debug_dialogue_resources(unit_id: String = ""):
	"""Debug dialogue resource loading"""
	print("=== DIALOGUE RESOURCE DEBUG ===")
	
	if unit_id.is_empty():
		print("No unit_id provided for testing")
		return
	
	print("Testing dialogue resource loading for: %s" % unit_id)
	
	# Test all strategies
	print("\n1. Testing placeholder strategy:")
	var placeholder_resource = _get_resource_from_placeholder(unit_id)
	if placeholder_resource:
		print("  ✓ Found in placeholder: %s" % placeholder_resource.character_name)
	else:
		print("  ✗ Not found in placeholder")
	
	print("\n2. Testing registry strategy:")
	var registry_resource = _get_resource_from_registry(unit_id)
	if registry_resource:
		print("  ✓ Found in registry: %s" % registry_resource.character_name)
	else:
		print("  ✗ Not found in registry")
	
	print("\n3. Testing dynamic creation:")
	var dynamic_resource = _create_dynamic_dialogue_resource(unit_id)
	if dynamic_resource:
		print("  ✓ Created dynamically: %s" % dynamic_resource.character_name)
	else:
		print("  ✗ Could not create dynamically")
	
	print("\n4. Final availability check:")
	var availability = validate_unit_dialogue_availability(unit_id)
	print("  Available: %s" % availability.available)
	print("  Reason: %s" % availability.reason)
	if availability.preview:
		print("  Preview: %s" % availability.preview)
	
	print("===============================")
