# ============================================================================
# UNIT DIALOGUE SYSTEM - Fixed for Godot 4 Compatibility
# ============================================================================
extends Node
class_name UnitDialogueSystem

# ============================================================================
# DEPENDENCIES
# ============================================================================
@export var dialogue_ui: DialogueUI

# ============================================================================
# STATE
# ============================================================================
var current_dialogue_resource: UnitDialogueResource
var is_active: bool = false

# ============================================================================
# SIGNALS
# ============================================================================
signal dialogue_started(dialogue_resource: UnitDialogueResource)
signal dialogue_ended(dialogue_resource: UnitDialogueResource)
signal option_selected(option_data: Dictionary, dialogue_resource: UnitDialogueResource)

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	_connect_ui_signals()
	print("💬 UnitDialogueSystem: Initialized")

func _connect_ui_signals():
	"""Connect to dialogue UI signals"""
	if dialogue_ui:
		if not dialogue_ui.option_selected.is_connected(_on_ui_option_selected):
			dialogue_ui.option_selected.connect(_on_ui_option_selected)
		if not dialogue_ui.dialogue_closed.is_connected(_on_ui_dialogue_closed):
			dialogue_ui.dialogue_closed.connect(_on_ui_dialogue_closed)

# ============================================================================
# PUBLIC API
# ============================================================================
func start_dialogue_with_resource(dialogue_resource: UnitDialogueResource) -> bool:
	"""Start dialogue with a resource"""
	if is_active:
		print("❌ Dialogue already active")
		return false
	
	if not dialogue_resource or not dialogue_resource.is_valid():
		print("❌ Invalid dialogue resource")
		return false
	
	if not dialogue_ui:
		print("❌ No dialogue UI connected")
		return false
	
	# Store current dialogue
	current_dialogue_resource = dialogue_resource
	is_active = true
	
	# Process dialogue options
	var processed_options = _process_dialogue_options(dialogue_resource.base_options)
	
	# Build character info for UI - FIXED: Use correct key name
	var character_info = {
		"Character name": dialogue_resource.character_name,  # Fixed: Use "Character name" not "name"
		"portrait_resource": dialogue_resource.character_portrait,
		"emotion": "neutral"
	}
	
	# Process greeting text
	var greeting_text = _process_dynamic_content(dialogue_resource.greeting_text)
	
	# Show in UI
	dialogue_ui.show_dialogue_overlay(character_info, greeting_text, processed_options)
	
	# Emit signal
	dialogue_started.emit(dialogue_resource)
	print("💬 Started dialogue with: %s" % dialogue_resource.character_name)
	return true

func end_dialogue():
	"""End current dialogue"""
	if not is_active:
		return
	
	var ended_resource = current_dialogue_resource
	
	# Clear state
	current_dialogue_resource = null
	is_active = false
	
	# Hide UI
	if dialogue_ui:
		dialogue_ui.hide_overlay()
	
	# Emit signal
	dialogue_ended.emit(ended_resource)
	print("💬 Ended dialogue")

# ============================================================================
# UI EVENT HANDLERS
# ============================================================================
func _on_ui_option_selected(option_data: Dictionary, index: int):
	"""Handle when player selects an option from UI"""
	if not is_active or not current_dialogue_resource:
		print("❌ No active dialogue for option selection")
		return
	
	# Process response
	_handle_option_response(option_data)
	
	# Emit signal for other systems
	option_selected.emit(option_data, current_dialogue_resource)
	
	print("💬 Option selected: %s" % option_data.get("text", "Unknown"))

func _on_ui_dialogue_closed():
	"""Handle when UI signals dialogue should close"""
	end_dialogue()

func _handle_option_response(option_data: Dictionary):
	"""Show the response for a selected option"""
	# Check if there are response segments (multi-emotion responses)
	var response_segments = option_data.get("response_segments", [])
	if not response_segments.is_empty():
		_show_segmented_response(response_segments)
	else:
		# Simple single response
		var response_text = option_data.get("raw_response", "")
		if not response_text.is_empty():
			var processed_text = _process_dynamic_content(response_text)
			dialogue_ui.update_dialogue_text(processed_text)
			
			var emotion = option_data.get("response_emotion", "neutral")
			dialogue_ui.set_emotion(emotion)

func _show_segmented_response(segments: Array):
	"""Handle multi-emotion response segments"""
	if segments.is_empty():
		return
	
	var combined_text = ""
	var final_emotion = "neutral"
	
	for segment in segments:
		# FIXED: Access properties directly on DialogueSegment objects
		var segment_text = segment.text
		var segment_emotion = segment.emotion
		
		if not segment_text.is_empty():
			var processed_segment_text = _process_dynamic_content(segment_text)
			
			if not combined_text.is_empty():
				combined_text += "\n"
			combined_text += processed_segment_text
			
			final_emotion = segment_emotion
	
	# Show combined response
	if not combined_text.is_empty():
		dialogue_ui.update_dialogue_text(combined_text)
		dialogue_ui.set_emotion(final_emotion)

# ============================================================================
# DIALOGUE PROCESSING
# ============================================================================
func _process_dialogue_options(option_resources: Array) -> Array:
	"""Convert option resources to data arrays"""
	var processed_options = []
	
	for option_resource in option_resources:
		if not option_resource or not option_resource.is_valid():
			continue
		
		# Get the full data dictionary from the resource
		var option_data = option_resource.get_option_data()
		
		# Process dynamic content in the option text
		var option_text = option_data.get("text", "")
		if not option_text.is_empty():
			option_data["text"] = _process_dynamic_content(option_text)
		
		processed_options.append(option_data)
	
	return processed_options

# ============================================================================
# DYNAMIC CONTENT PROCESSING
# ============================================================================
func _process_dynamic_content(text: String) -> String:
	"""Process dynamic placeholders in text"""
	var processed_text = text
	
	# Handle {top_bonds} placeholder
	if "{top_bonds}" in processed_text:
		var bond_text = _get_top_bonds_text()
		processed_text = processed_text.replace("{top_bonds}", bond_text)
	
	# Handle {player_name} placeholder
	if "{player_name}" in processed_text:
		var player_name = _get_player_name()
		processed_text = processed_text.replace("{player_name}", player_name)
	
	# Handle {character_name} placeholder
	if "{character_name}" in processed_text:
		var char_name = current_dialogue_resource.character_name if current_dialogue_resource else "Unknown"
		processed_text = processed_text.replace("{character_name}", char_name)
	
	return processed_text

func _get_top_bonds_text() -> String:
	"""Get dynamic text about character's top bonds"""
	if not current_dialogue_resource:
		return "I don't have strong bonds yet"
	
	var unit_id = current_dialogue_resource.dialogue_id
	
	# Try to get relationship system - FIXED: Better node access
	var relationship_system = get_node_or_null("/root/RelationshipSystem")
	if not relationship_system:
		# Try as autoload
		if Engine.has_singleton("RelationshipSystem"):
			relationship_system = Engine.get_singleton("RelationshipSystem")
	
	if not relationship_system or not relationship_system.has_method("get_all_bonds_for_unit"):
		return "I don't have strong bonds yet"
	
	# Get bonds for this unit
	var all_bonds = relationship_system.call("get_all_bonds_for_unit", unit_id)
	if not all_bonds or all_bonds.is_empty():
		return "I don't have strong bonds yet"
	
	# Find high-level bonds (level 3+)
	var top_bonds = []
	for bond_data in all_bonds:
		var level = bond_data.get("level", 0)
		var other_unit = bond_data.get("other_unit_id", "")
		var bond_type = bond_data.get("bond_type", "friendship")
		
		if level >= 3 and not other_unit.is_empty():
			top_bonds.append({
				"unit": other_unit,
				"level": level,
				"type": bond_type
			})
	
	if top_bonds.is_empty():
		return "I don't have deep bonds yet"
	
	# Sort by level (highest first) - FIXED: Use Godot 4 syntax
	top_bonds.sort_custom(func(a, b): return a.level > b.level)
	
	# Build text (limit to top 3)
	var bond_texts = []
	var max_bonds = min(3, top_bonds.size())
	
	for i in range(max_bonds):
		var bond = top_bonds[i]
		var unit_name = _get_unit_display_name(bond.unit)
		
		match bond.level:
			5:
				if bond.type == "romantic":
					bond_texts.append("I'm deeply in love with " + unit_name)
				else:
					bond_texts.append("I trust " + unit_name + " completely")
			4:
				if bond.type == "romantic":
					bond_texts.append("I love " + unit_name)
				else:
					bond_texts.append("I consider " + unit_name + " a close friend")
			3:
				bond_texts.append("I care deeply for " + unit_name)
	
	# Join with proper grammar
	if bond_texts.size() == 1:
		return bond_texts[0]
	elif bond_texts.size() == 2:
		return bond_texts[0] + " and " + bond_texts[1]
	else:
		var last = bond_texts.pop_back()
		return ", ".join(bond_texts) + ", and " + last

func _get_unit_display_name(unit_id: String) -> String:
	"""Get display name for unit"""
	# Try UnitRegistry first
	var unit_registry = get_node_or_null("/root/UnitRegistry")
	if not unit_registry and Engine.has_singleton("UnitRegistry"):
		unit_registry = Engine.get_singleton("UnitRegistry")
	
	if unit_registry and unit_registry.has_method("get_unit_display_name"):
		return unit_registry.call("get_unit_display_name", unit_id)
	
	# Try getting from unit data directly
	if unit_registry and unit_registry.has_method("get_unit_by_id"):
		var unit_data = unit_registry.call("get_unit_by_id", unit_id)
		if unit_data and unit_data.has("name"):
			return unit_data.name
	
	# Fallback: clean up the ID
	return unit_id.replace("_", " ").capitalize()

func _get_player_name() -> String:
	"""Get player name for dialogue"""
	# Try global game state
	var global_state = get_node_or_null("/root/GlobalGameState")
	if not global_state and Engine.has_singleton("GlobalGameState"):
		global_state = Engine.get_singleton("GlobalGameState")
	
	if global_state and global_state.has_method("get_player_name"):
		return global_state.call("get_player_name")
	
	# Fallback
	return "God of Fate"

# ============================================================================
# QUERIES
# ============================================================================
func is_dialogue_active() -> bool:
	return is_active

func get_current_dialogue_id() -> String:
	return current_dialogue_resource.dialogue_id if current_dialogue_resource else ""

func get_current_character_name() -> String:
	return current_dialogue_resource.character_name if current_dialogue_resource else ""

# ============================================================================
# DEBUG HELPERS
# ============================================================================
func debug_current_state():
	print("=== UNIT DIALOGUE SYSTEM DEBUG ===")
	print("Active: %s" % is_active)
	if current_dialogue_resource:
		print("Character: %s (%s)" % [current_dialogue_resource.character_name, current_dialogue_resource.dialogue_id])
		print("Options: %d" % current_dialogue_resource.base_options.size())
		
		# Test dynamic content
		var test_text = "{character_name} says: {top_bonds}"
		var processed = _process_dynamic_content(test_text)
		print("Dynamic test: %s" % processed)
	else:
		print("No active dialogue")
	print("UI Connected: %s" % (dialogue_ui != null))
	if dialogue_ui:
		print("UI Signals Connected: %s" % (dialogue_ui.option_selected.is_connected(_on_ui_option_selected)))
	print("===================================")
