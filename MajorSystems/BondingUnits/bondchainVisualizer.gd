# ============================================================================
# BOND CHAIN VISUALIZER - Fire Emblem Style Support System
# ============================================================================
# Displays available bond conversations in a chain format
# Each selection leads to the next conversation level
# Similar to Fire Emblem support conversation progression
# ============================================================================

extends Control
class_name BondChainVisualizer

# ============================================================================
# SIGNALS
# ============================================================================
signal bond_menu_selection(unit_a: String, unit_b: String)
signal bond_chain_closed()

# ============================================================================
# SCENE REFERENCES
# ============================================================================
@export_group("UI References")
@export var title_label: Label
@export var close_button: Button
@export var back_button: Button
@export var unit_portrait_a: TextureRect
@export var unit_portrait_b: TextureRect
@export var unit_name_a: Label
@export var unit_name_b: Label
@export var conversation_list: VBoxContainer
@export var scroll_container: ScrollContainer
@export var no_conversations_label: Label

# ============================================================================
# CONFIGURATION
# ============================================================================
@export_group("Visual Settings")
@export var conversation_button_scene: PackedScene
@export var show_locked_conversations: bool = true
@export var highlight_next_available: bool = true

# ============================================================================
# STATE
# ============================================================================
var army_manager: Node
var bond_data_storage: Node
var current_unit_a: String = ""
var current_unit_b: String = ""
var available_conversations: Array[Dictionary] = []
var conversation_buttons: Array[ConversationButton] = []

# Conversation states
enum ConversationState {
	LOCKED,        # Not yet available
	AVAILABLE,     # Can be viewed now
	COMPLETED      # Already seen
}

# ============================================================================
# CONVERSATION BUTTON CLASS
# ============================================================================
class ConversationButton extends Button:
	var unit_a: String
	var unit_b: String
	var target_level: int
	var current_level: int
	var state: ConversationState
	var is_next_conversation: bool = false
	
	signal conversation_selected(unit_a: String, unit_b: String, target_level: int)
	
	func setup(unit_a_id: String, unit_b_id: String, target_level_val: int, current_level_val: int):
		unit_a = unit_a_id
		unit_b = unit_b_id
		target_level = target_level_val
		current_level = current_level_val
		
		# Determine conversation state based on specific progression
		if current_level >= target_level:
			state = ConversationState.COMPLETED
		elif _can_unlock_conversation(target_level, current_level):
			state = ConversationState.AVAILABLE
			is_next_conversation = true
		else:
			state = ConversationState.LOCKED
		
		_update_appearance()
		pressed.connect(_on_pressed)
	
	func _can_unlock_conversation(target_level: int, current_level: int) -> bool:
		"""Check if conversation can be unlocked based on progression rules"""
		match target_level:
			1: return current_level >= 0  # Always available at start
			3: return current_level >= 1  # Need to complete level 1 first
			5: return current_level >= 3  # Need to complete level 3 first
			_: return current_level >= (target_level - 1)
	
	func _update_appearance():
		custom_minimum_size = Vector2(400, 60)
		
		# Set text based on conversation level
		var level_name = _get_level_name(target_level)
		text = "%s Conversation" % level_name
		
		# Add status indicator
		match state:
			ConversationState.AVAILABLE:
				text += " ★ AVAILABLE"
				modulate = Color(1.0, 1.0, 0.8, 1.0)  # Light yellow
				disabled = false
			ConversationState.COMPLETED:
				text += " ✓ COMPLETED"
				modulate = Color(0.8, 1.0, 0.8, 1.0)  # Light green
				disabled = false
			ConversationState.LOCKED:
				text += " 🔒 LOCKED"
				modulate = Color(0.6, 0.6, 0.6, 1.0)  # Gray
				disabled = true
		
		# Highlight next available conversation
		if is_next_conversation and state == ConversationState.AVAILABLE:
			modulate = Color(1.0, 0.9, 0.5, 1.0)  # Golden highlight
			add_theme_color_override("font_color", Color.BLACK)
		
		# Set tooltip
		tooltip_text = _generate_tooltip()
	
	func _get_level_name(level: int) -> String:
		match level:
			1: return "Bond Level 1"
			3: return "Bond Level 3"
			5: return "Bond Level 5"
			_: return "Bond Level %d" % level
	
	func _generate_tooltip() -> String:
		var tooltip = "%s ↔ %s\n" % [unit_a, unit_b]
		tooltip += "Target Level: %s (%d)\n" % [_get_level_name(target_level), target_level]
		tooltip += "Current Level: %s (%d)\n" % [_get_level_name(current_level), current_level]
		
		match state:
			ConversationState.AVAILABLE:
				tooltip += "\nClick to view this conversation!"
			ConversationState.COMPLETED:
				tooltip += "\nYou can replay this conversation."
			ConversationState.LOCKED:
				var bond_storage = get_node("/root/BondDataStorage")
				if bond_storage:
					var needed_score = bond_storage.get_level_threshold(target_level - 1)
					var current_score = bond_storage.get_bond_score(unit_a, unit_b)
					tooltip += "\nNeed %.1f bond score to unlock.\nCurrent: %.1f" % [needed_score, current_score]
		
		return tooltip
	
	func _on_pressed():
		conversation_selected.emit(unit_a, unit_b, target_level)

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("BondChainVisualizer: Initializing Fire Emblem style system...")
	_setup_ui()
	_connect_signals()
	_find_dependencies()

func _setup_ui():
	"""Setup UI components"""
	if title_label:
		title_label.text = "Support Conversations"
	
	if no_conversations_label:
		no_conversations_label.text = "No conversations available between these units."
		no_conversations_label.visible = false

func _connect_signals():
	"""Connect UI signals"""
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
	
	if back_button:
		back_button.pressed.connect(_on_back_pressed)

func _find_dependencies():
	"""Find required dependencies"""
	army_manager = get_node_or_null("/root/ArmyManager")
	if not army_manager:
		army_manager = ArmyManager
	
	bond_data_storage = get_node_or_null("/root/BondDataStorage")
	if not bond_data_storage:
		push_error("BondChainVisualizer: BondDataStorage autoload not found!")
	
	if not army_manager:
		print("BondChainVisualizer: Warning - ArmyManager not found")

# ============================================================================
# MAIN DISPLAY LOGIC
# ============================================================================
func show_bond_chain(unit_a: String, unit_b: String):
	"""Show bond conversation chain for two units"""
	current_unit_a = unit_a
	current_unit_b = unit_b
	
	_update_unit_display()
	_build_conversation_list()
	
	visible = true
	print("BondChainVisualizer: Showing conversations for %s ↔ %s" % [unit_a, unit_b])

func _update_unit_display():
	"""Update the unit portraits and names"""
	if unit_name_a:
		unit_name_a.text = current_unit_a
	
	if unit_name_b:
		unit_name_b.text = current_unit_b
	
	# TODO: Set portraits if you have unit portrait system
	# if unit_portrait_a and army_manager.has_method("get_unit_portrait"):
	#     unit_portrait_a.texture = army_manager.get_unit_portrait(current_unit_a)
	# if unit_portrait_b and army_manager.has_method("get_unit_portrait"):
	#     unit_portrait_b.texture = army_manager.get_unit_portrait(current_unit_b)

func _build_conversation_list():
	"""Build the list of available conversations"""
	_clear_conversation_list()
	
	if not bond_data_storage:
		print("BondChainVisualizer: BondDataStorage not available")
		return
	
	var current_bond_level = bond_data_storage.get_bond_level(current_unit_a, current_unit_b)
	var conversation_levels = [1, 3, 5]  # Only show conversations for these levels
	
	# Create conversation buttons for specific levels only
	for target_level in conversation_levels:
		var conversation_data = _create_conversation_data(target_level, current_bond_level)
		available_conversations.append(conversation_data)
		
		var conv_button = ConversationButton.new()
		conv_button.setup(current_unit_a, current_unit_b, target_level, current_bond_level)
		conv_button.conversation_selected.connect(_on_conversation_selected)
		
		conversation_buttons.append(conv_button)
		conversation_list.add_child(conv_button)
	
	# Show/hide no conversations label
	var has_available = available_conversations.any(func(conv): return conv.state == ConversationState.AVAILABLE)
	if no_conversations_label:
		no_conversations_label.visible = not has_available and available_conversations.size() == 0

func _create_conversation_data(target_level: int, current_level: int) -> Dictionary:
	"""Create conversation data structure"""
	var state = ConversationState.LOCKED
	
	if current_level >= target_level:
		state = ConversationState.COMPLETED
	elif current_level >= (target_level - 1):
		state = ConversationState.AVAILABLE
	
	return {
		"target_level": target_level,
		"current_level": current_level,
		"state": state,
		"unit_a": current_unit_a,
		"unit_b": current_unit_b
	}

func _clear_conversation_list():
	"""Clear the conversation list"""
	for button in conversation_buttons:
		if is_instance_valid(button):
			button.queue_free()
	
	conversation_buttons.clear()
	available_conversations.clear()

# ============================================================================
# EVENT HANDLERS
# ============================================================================
func _on_conversation_selected(unit_a: String, unit_b: String, target_level: int):
	"""Handle conversation selection"""
	print("BondChainVisualizer: Conversation selected - %s ↔ %s (Level %d)" % [unit_a, unit_b, target_level])
	
	# Emit the signal as requested
	bond_menu_selection.emit(unit_a, unit_b)
	
	# Optionally close the visualizer after selection
	# Uncomment if you want it to close automatically:
	# call_deferred("_close_after_selection")

func _close_after_selection():
	"""Close visualizer after a short delay"""
	await get_tree().create_timer(0.1).timeout
	_on_close_pressed()

func _on_close_pressed():
	"""Handle close button press"""
	bond_chain_closed.emit()
	visible = false
	current_unit_a = ""
	current_unit_b = ""
	_clear_conversation_list()

func _on_back_pressed():
	"""Handle back button press (could go to unit selection)"""
	# Implement unit selection screen or close
	_on_close_pressed()

# ============================================================================
# CONVERSATION PROGRESSION SYSTEM
# ============================================================================
func refresh_after_conversation():
	"""Refresh display after a conversation has been viewed"""
	if current_unit_a.is_empty() or current_unit_b.is_empty():
		return
	
	# Rebuild the conversation list with updated bond levels
	_build_conversation_list()
	print("BondChainVisualizer: Refreshed after conversation")

func get_next_available_conversation() -> Dictionary:
	"""Get the next available conversation data"""
	for conv_data in available_conversations:
		if conv_data.state == ConversationState.AVAILABLE:
			return conv_data
	return {}

func has_available_conversations() -> bool:
	"""Check if there are any available conversations"""
	return available_conversations.any(func(conv): return conv.state == ConversationState.AVAILABLE)

# ============================================================================
# FIRE EMBLEM STYLE FEATURES
# ============================================================================
func show_conversation_preview(target_level: int) -> String:
	"""Generate preview text for conversation (Fire Emblem style)"""
	if not bond_data_storage:
		return "Bond system unavailable."
	
	var current_level = bond_data_storage.get_bond_level(current_unit_a, current_unit_b)
	
	if current_level < target_level - 1:
		return "This conversation is not yet available. Build more bond between %s and %s first." % [current_unit_a, current_unit_b]
	elif current_level >= target_level:
		return "You have already seen this conversation. You can replay it if desired."
	else:
		return "%s and %s are ready for their next conversation!" % [current_unit_a, current_unit_b]

func get_conversation_requirements(target_level: int) -> Dictionary:
	"""Get requirements to unlock a conversation level"""
	if not bond_data_storage:
		return {"error": "Bond system unavailable"}
	
	var required_score = bond_data_storage.get_level_threshold(target_level)
	var current_score = bond_data_storage.get_bond_score(current_unit_a, current_unit_b)
	
	return {
		"required_score": required_score,
		"current_score": current_score,
		"score_needed": max(0.0, required_score - current_score),
		"is_unlocked": current_score >= required_score
	}

# ============================================================================
# PUBLIC API
# ============================================================================
func set_units_and_show(unit_a: String, unit_b: String):
	"""Public method to set units and show the chain"""
	show_bond_chain(unit_a, unit_b)

func hide_bond_chain():
	"""Hide the bond chain"""
	visible = false

func get_current_units() -> Array[String]:
	"""Get currently displayed units"""
	return [current_unit_a, current_unit_b]

# ============================================================================
# INTEGRATION HELPERS
# ============================================================================
func integrate_with_menu_manager(menu_manager: MenuManager, menu_type: MenuManager.MenuType):
	"""Helper to integrate with the existing menu system"""
	if menu_manager:
		menu_manager.register_menu(menu_type, self)
		bond_chain_closed.connect(func(): menu_manager.close_menu(menu_type))

# ============================================================================
# DEBUG
# ============================================================================
func debug_conversation_chain():
	"""Print debug information"""
	print("=== BOND CHAIN DEBUG ===")
	print("Current Units: %s ↔ %s" % [current_unit_a, current_unit_b])
	print("Available Conversations: %d" % available_conversations.size())
	print("Conversation Buttons: %d" % conversation_buttons.size())
	
	if bond_data_storage:
		var current_level = bond_data_storage.get_bond_level(current_unit_a, current_unit_b)
		var current_score = bond_data_storage.get_bond_score(current_unit_a, current_unit_b)
		print("Current Bond Level: %d (Score: %.2f)" % [current_level, current_score])
	else:
		print("BondDataStorage not available")
	
	for i in range(available_conversations.size()):
		var conv = available_conversations[i]
		var state_name = ["LOCKED", "AVAILABLE", "COMPLETED"][conv.state]
		print("  Level %d: %s" % [conv.target_level, state_name])
	
	print("========================")
