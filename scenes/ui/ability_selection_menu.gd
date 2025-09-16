# ============================================================================
# ABILITY MANAGEMENT MENU - Unit Ability Management
# ============================================================================
# Handles equipping/unequipping abilities and learning from ability books
# Expected method: setup_for_unit(unit_id: String)
# Data passed via EventBus.ability_menu_requested.emit(unit_id)
# ============================================================================

extends Control
class_name AbilityManagementMenu  # Fixed typo

# ============================================================================
# NODE REFERENCES
# ============================================================================
@onready var unit_name_label: Label = $HSplitContainer/LeftPanel/UnitInfo/UnitNameLabel
@onready var active_abilities_container: VBoxContainer = $HSplitContainer/LeftPanel/ActiveAbilities/ScrollContainer/ActiveList
@onready var passive_abilities_container: VBoxContainer = $HSplitContainer/LeftPanel/PassiveAbilities/ScrollContainer/PassiveList
@onready var learned_abilities_container: VBoxContainer = $HSplitContainer/RightPanel/LearnedAbilities/ScrollContainer/LearnedList
@onready var ability_books_container: VBoxContainer = $HSplitContainer/RightPanel/AbilityBooks/ScrollContainer/BooksList
@onready var close_button: Button = $HSplitContainer/LeftPanel/CloseButton
@onready var ability_info_panel: Panel = $HSplitContainer/RightPanel/AbilityInfo
@onready var ability_info_label: RichTextLabel = $HSplitContainer/RightPanel/AbilityInfo/AbilityInfoLabel

# ============================================================================
# SYSTEM REFERENCES (Auto-injected by UnifiedUIManager)
# ============================================================================
var army_manager: Node
var army_inventory: Node
var equipment_coordinator: Node

# ============================================================================
# STATE
# ============================================================================
var current_unit_id: String = ""
var current_unit_abilities: UnitAbilitiesComponent
var selected_ability_id: String = ""

# ============================================================================
# SIGNALS
# ============================================================================
signal menu_closed()  # Required by MenuManager

# ============================================================================
# INITIALIZATION (MenuManager Interface)
# ============================================================================
func _ready():
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED  # Required for pause handling
	_connect_ui_signals()
	visible = false
	print("AbilityManagementMenu: Initialized")

func _connect_ui_signals():
	"""Connect UI element signals"""
	if close_button:
		close_button.pressed.connect(_on_close_pressed)

# ============================================================================
# REQUIRED INTERFACE METHOD (Expected by UnifiedUIManager)
# ============================================================================
func setup_for_unit(unit_id: String):
	"""Setup method expected by UnifiedUIManager for signal-based menu"""
	# Get system references from autoloads/singletons
	army_manager = get_node_or_null("/root/ArmyManager")
	army_inventory = get_node_or_null("/root/ArmyInventory") 
	equipment_coordinator = get_node_or_null("/root/EquipmentCoordinator")
	
	if not army_manager:
		print("AbilityManagementMenu: Warning - ArmyManager not found")
	if not army_inventory:
		print("AbilityManagementMenu: Warning - ArmyInventory not found")
	if not equipment_coordinator:
		print("AbilityManagementMenu: Warning - EquipmentCoordinator not found")
	
	# Setup for specific unit
	_open_for_unit(unit_id)

# ============================================================================
# UNIT SETUP
# ============================================================================
func _open_for_unit(unit_id: String):
	"""Open ability menu for specific unit"""
	if not army_manager:
		print("AbilityManagementMenu: Cannot open - ArmyManager missing")
		return
	
	current_unit_id = unit_id
	
	# Get unit abilities component
	current_unit_abilities = _get_unit_abilities_component(unit_id)
	if not current_unit_abilities:
		print("AbilityManagementMenu: No abilities component for unit: %s" % unit_id)
		return
	
	_update_display()
	print("AbilityManagementMenu: Opened for unit %s" % unit_id)

func _get_unit_abilities_component(unit_id: String) -> UnitAbilitiesComponent:
	"""Get unit's abilities component"""
	# Try multiple methods to get unit abilities
	if army_manager and army_manager.has_method("get_unit_abilities"):
		return army_manager.get_unit_abilities(unit_id)
	elif army_manager and army_manager.has_method("get_unit_component"):
		return army_manager.get_unit_component(unit_id, "abilities")
	elif army_manager and army_manager.has_method("get_unit"):
		var unit = army_manager.get_unit(unit_id)
		if unit and unit.has_method("get_component"):
			return unit.get_component("abilities")
	
	print("AbilityManagementMenu: Cannot access unit abilities - method not found")
	return null

# ============================================================================
# DISPLAY UPDATES
# ============================================================================
func _update_display():
	"""Update complete display"""
	_update_unit_info()
	_update_equipped_abilities()
	_update_learned_abilities()
	_update_ability_books()
	_clear_ability_info()

func _update_unit_info():
	"""Update unit information display"""
	if unit_name_label:
		var unit_name = _get_unit_name(current_unit_id)
		unit_name_label.text = "Abilities: %s" % unit_name

func _get_unit_name(unit_id: String) -> String:
	"""Get unit display name"""
	if army_manager and army_manager.has_method("get_unit_display_name"):
		return army_manager.get_unit_display_name(unit_id)
	elif army_manager and army_manager.has_method("get_unit_data"):
		var unit_data = army_manager.get_unit_data(unit_id)
		return unit_data.get("name", unit_id)
	elif army_manager and army_manager.has_method("get_unit"):
		var unit = army_manager.get_unit(unit_id)
		if unit and unit.has("name"):
			return unit.name
		elif unit and unit.has("unit_name"):
			return unit.unit_name
	return unit_id

func _update_equipped_abilities():
	"""Update equipped abilities display"""
	_clear_container(active_abilities_container)
	_clear_container(passive_abilities_container)
	
	if not current_unit_abilities:
		return
	
	# Active abilities
	var equipped_active = current_unit_abilities.get_equipped_active_abilities()
	var max_active = current_unit_abilities.MAX_ACTIVE_ABILITIES if current_unit_abilities.has("MAX_ACTIVE_ABILITIES") else 4
	
	# Add equipped active abilities
	for ability_id in equipped_active:
		var button = _create_equipped_ability_button(ability_id, "active")
		active_abilities_container.add_child(button)
	
	# Add empty slots
	for i in range(equipped_active.size(), max_active):
		var empty_button = _create_empty_slot_button("active", i)
		active_abilities_container.add_child(empty_button)
	
	# Passive abilities
	var equipped_passive = current_unit_abilities.get_equipped_passive_abilities()
	var max_passive = current_unit_abilities.MAX_PASSIVE_ABILITIES if current_unit_abilities.has("MAX_PASSIVE_ABILITIES") else 4
	
	# Add equipped passive abilities
	for ability_id in equipped_passive:
		var button = _create_equipped_ability_button(ability_id, "passive")
		passive_abilities_container.add_child(button)
	
	# Add empty slots
	for i in range(equipped_passive.size(), max_passive):
		var empty_button = _create_empty_slot_button("passive", i)
		passive_abilities_container.add_child(empty_button)

func _update_learned_abilities():
	"""Update learned abilities display"""
	_clear_container(learned_abilities_container)
	
	if not current_unit_abilities:
		return
	
	# Get all learned abilities that aren't equipped
	var learned_active = current_unit_abilities.get_learned_active_abilities()
	var learned_passive = current_unit_abilities.get_learned_passive_abilities()
	var equipped_abilities = current_unit_abilities.get_all_equipped_abilities()
	
	# Add unequipped active abilities
	for ability_id in learned_active:
		if not ability_id in equipped_abilities:
			var button = _create_learned_ability_button(ability_id, "active")
			learned_abilities_container.add_child(button)
	
	# Add unequipped passive abilities
	for ability_id in learned_passive:
		if not ability_id in equipped_abilities:
			var button = _create_learned_ability_button(ability_id, "passive")
			learned_abilities_container.add_child(button)

func _update_ability_books():
	"""Update ability books display"""
	_clear_container(ability_books_container)
	
	if not army_inventory:
		return
	
	var ability_books = _get_ability_books_from_inventory()
	
	for book in ability_books:
		var button = _create_ability_book_button(book)
		ability_books_container.add_child(button)

func _get_ability_books_from_inventory() -> Array:
	"""Get ability books from army inventory"""
	if army_inventory and army_inventory.has_method("get_items_by_type"):
		return army_inventory.get_items_by_type("ability_book")
	elif army_inventory and army_inventory.has_method("get_ability_books"):
		return army_inventory.get_ability_books()
	elif army_inventory and army_inventory.has_method("get_all_items"):
		# Filter manually if no specific method exists
		var all_items = army_inventory.get_all_items()
		var books = []
		for item in all_items:
			if item.has("type") and item.type == "ability_book":
				books.append(item)
			elif item.get_script() and item.get_script().get_global_name() == "AbilityBook":
				books.append(item)
		return books
	else:
		print("AbilityManagementMenu: Cannot access ability books - method not found")
		return []

# ============================================================================
# BUTTON CREATION
# ============================================================================
func _create_equipped_ability_button(ability_id: String, ability_type: String) -> Button:
	"""Create button for equipped ability"""
	var button = Button.new()
	var ability_name = _get_ability_name(ability_id)
	
	button.text = ability_name
	button.custom_minimum_size = Vector2(200, 40)
	button.tooltip_text = "Click to unequip: %s" % ability_name
	
	# Color coding
	if ability_type == "active":
		button.modulate = Color.LIGHT_BLUE
	else:
		button.modulate = Color.LIGHT_GREEN
	
	button.pressed.connect(_on_equipped_ability_pressed.bind(ability_id, ability_type))
	button.mouse_entered.connect(_on_ability_hovered.bind(ability_id))
	
	return button

func _create_empty_slot_button(ability_type: String, slot_index: int) -> Button:
	"""Create button for empty ability slot"""
	var button = Button.new()
	button.text = "Empty Slot"
	button.custom_minimum_size = Vector2(200, 40)
	button.modulate = Color.GRAY
	button.tooltip_text = "Empty %s ability slot" % ability_type
	button.disabled = true
	
	return button

func _create_learned_ability_button(ability_id: String, ability_type: String) -> Button:
	"""Create button for learned but unequipped ability"""
	var button = Button.new()
	var ability_name = _get_ability_name(ability_id)
	
	button.text = ability_name
	button.custom_minimum_size = Vector2(200, 40)
	button.tooltip_text = "Click to equip: %s" % ability_name
	
	# Check if can equip
	var can_equip = false
	if ability_type == "active":
		can_equip = current_unit_abilities.can_equip_active_ability() if current_unit_abilities.has_method("can_equip_active_ability") else _has_empty_active_slot()
	else:
		can_equip = current_unit_abilities.can_equip_passive_ability() if current_unit_abilities.has_method("can_equip_passive_ability") else _has_empty_passive_slot()
	
	if not can_equip:
		button.modulate = Color.GRAY
		button.disabled = true
		button.tooltip_text = "No available %s slots" % ability_type
	
	button.pressed.connect(_on_learned_ability_pressed.bind(ability_id, ability_type))
	button.mouse_entered.connect(_on_ability_hovered.bind(ability_id))
	
	return button

func _create_ability_book_button(book) -> Button:
	"""Create button for ability book"""
	var button = Button.new()
	var book_name = book.name if book.has("name") else str(book)
	button.text = book_name
	button.custom_minimum_size = Vector2(200, 40)
	
	var book_desc = book.description if book.has("description") else "Ability book"
	button.tooltip_text = "Click to learn: %s" % book_desc
	
	# Check if can learn
	var can_learn = _can_learn_from_book(book)
	if not can_learn.can_teach:
		button.modulate = Color.GRAY
		button.disabled = true
		button.tooltip_text = _get_book_restriction_text(can_learn.reason)
	else:
		button.modulate = Color.YELLOW
	
	button.pressed.connect(_on_ability_book_pressed.bind(book))
	button.mouse_entered.connect(_on_book_hovered.bind(book))
	
	return button

# ============================================================================
# HELPER METHODS FOR ABILITY SLOTS
# ============================================================================
func _has_empty_active_slot() -> bool:
	"""Check if there's an empty active ability slot"""
	if not current_unit_abilities:
		return false
	var equipped_active = current_unit_abilities.get_equipped_active_abilities()
	var max_active = current_unit_abilities.MAX_ACTIVE_ABILITIES if current_unit_abilities.has("MAX_ACTIVE_ABILITIES") else 4
	return equipped_active.size() < max_active

func _has_empty_passive_slot() -> bool:
	"""Check if there's an empty passive ability slot"""
	if not current_unit_abilities:
		return false
	var equipped_passive = current_unit_abilities.get_equipped_passive_abilities()
	var max_passive = current_unit_abilities.MAX_PASSIVE_ABILITIES if current_unit_abilities.has("MAX_PASSIVE_ABILITIES") else 4
	return equipped_passive.size() < max_passive

# ============================================================================
# UI EVENT HANDLERS
# ============================================================================
func _on_equipped_ability_pressed(ability_id: String, ability_type: String):
	"""Handle clicking equipped ability (unequip)"""
	if current_unit_abilities.unequip_ability(ability_id):
		_update_display()
		print("AbilityManagementMenu: Unequipped %s" % ability_id)

func _on_learned_ability_pressed(ability_id: String, ability_type: String):
	"""Handle clicking learned ability (equip)"""
	var success = false
	
	if ability_type == "active":
		success = current_unit_abilities.equip_active_ability(ability_id)
	else:
		success = current_unit_abilities.equip_passive_ability(ability_id)
	
	if success:
		_update_display()
		print("AbilityManagementMenu: Equipped %s" % ability_id)

func _on_ability_book_pressed(book):
	"""Handle clicking ability book (learn ability)"""
	var can_learn = _can_learn_from_book(book)
	if not can_learn.can_teach:
		print("AbilityManagementMenu: Cannot learn from book - %s" % can_learn.reason)
		return
	
	# Learn the ability
	var learned = false
	var ability_id = book.ability_id if book.has("ability_id") else ""
	if ability_id.is_empty():
		print("AbilityManagementMenu: Book has no ability_id")
		return
		
	var ability_type = _get_ability_type(ability_id)
	
	if ability_type == "active":
		learned = current_unit_abilities.learn_active_ability(ability_id, true)
	elif ability_type == "passive":
		learned = current_unit_abilities.learn_passive_ability(ability_id, true)
	
	if learned:
		# Remove book from inventory
		_consume_ability_book(book)
		_update_display()
		print("AbilityManagementMenu: Learned %s from book" % ability_id)

func _on_ability_hovered(ability_id: String):
	"""Handle hovering over ability"""
	_show_ability_info(ability_id)

func _on_book_hovered(book):
	"""Handle hovering over ability book"""
	_show_book_info(book)

func _on_close_pressed():
	"""Handle close button - let MenuManager handle it"""
	hide()

# ============================================================================
# ABILITY INFO DISPLAY
# ============================================================================
func _show_ability_info(ability_id: String):
	"""Show ability information in info panel"""
	if not ability_info_label:
		return
	
	var ability_data = _get_ability_data(ability_id)
	if ability_data.is_empty():
		return
	
	var info_text = "[b]%s[/b]\n\n" % ability_data.get("name", ability_id)
	info_text += "%s\n\n" % ability_data.get("description", "No description")
	
	# Add stats/effects if available
	if ability_data.has("effects"):
		info_text += "[b]Effects:[/b]\n"
		for effect in ability_data.effects:
			info_text += "• %s\n" % effect
	
	ability_info_label.text = info_text

func _show_book_info(book):
	"""Show ability book information"""
	if not ability_info_label:
		return
	
	var book_name = book.name if book.has("name") else str(book)
	var book_desc = book.description if book.has("description") else "No description"
	var ability_id = book.ability_id if book.has("ability_id") else "Unknown"
	
	var info_text = "[b]%s[/b]\n\n" % book_name
	info_text += "%s\n\n" % book_desc
	info_text += "[b]Teaches:[/b] %s\n" % ability_id
	
	if book.has_method("get_requirements_text"):
		info_text += "[b]Requirements:[/b] %s\n" % book.get_requirements_text()
	
	ability_info_label.text = info_text

func _clear_ability_info():
	"""Clear ability info display"""
	if ability_info_label:
		ability_info_label.text = "Hover over an ability or book to see details"

# ============================================================================
# HELPER METHODS
# ============================================================================
func _get_ability_name(ability_id: String) -> String:
	"""Get display name for ability"""
	# Access autoloader instance methods directly since static methods are causing issues
	if DataManager.has_method("get_active_ability"):
		var active_ability = DataManager.get_active_ability(ability_id)
		if active_ability:
			return active_ability.name
	
	if DataManager.has_method("get_passive_ability"):
		var passive_ability = DataManager.get_passive_ability(ability_id)
		if passive_ability:
			return passive_ability.ability_name if passive_ability.has("ability_name") else passive_ability.name
	
	# Fallback to capitalized ID
	return ability_id.capitalize()

func _get_ability_type(ability_id: String) -> String:
	"""Get ability type (active/passive)"""
	if DataManager.has_method("get_ability_type"):
		return DataManager.get_ability_type(ability_id)
	return "unknown"

func _get_ability_data(ability_id: String) -> Dictionary:
	"""Get ability data for display"""
	var ability_type = _get_ability_type(ability_id)
	
	if ability_type == "active" and DataManager.has_method("get_active_ability"):
		var active_ability = DataManager.get_active_ability(ability_id)
		if active_ability:
			return {
				"name": active_ability.name,
				"description": active_ability.description,
				"type": "active",
				"effects": _extract_ability_effects(active_ability)
			}
	elif ability_type == "passive" and DataManager.has_method("get_passive_ability"):
		var passive_ability = DataManager.get_passive_ability(ability_id)
		if passive_ability:
			return {
				"name": passive_ability.ability_name if passive_ability.has("ability_name") else passive_ability.name,
				"description": passive_ability.description if passive_ability.has("description") else "Passive ability",
				"type": "passive",
				"effects": _extract_passive_effects(passive_ability)
			}
	
	return {"name": ability_id.capitalize(), "description": "No data available", "type": "unknown"}

func _extract_ability_effects(ability) -> Array:
	"""Extract effects from active ability for display"""
	var effects = []
	
	if ability.has("damage_amount") and ability.damage_amount > 0:
		effects.append("Damage: %d" % ability.damage_amount)
	if ability.has("healing_amount") and ability.healing_amount > 0:
		effects.append("Healing: %d" % ability.healing_amount)
	if ability.has("target_type"):
		effects.append("Target: %s" % ability.target_type)
	if ability.has("range_value") and ability.range_value > 0:
		effects.append("Range: %d" % ability.range_value)
	
	return effects

func _extract_passive_effects(ability) -> Array:
	"""Extract effects from passive ability for display"""
	var effects = []
	
	if ability.has("stat_modifiers"):
		for stat in ability.stat_modifiers:
			var modifier = ability.stat_modifiers[stat]
			if modifier != 0:
				effects.append("%s: %+d" % [stat.capitalize(), modifier])
	
	if ability.has("effect_description"):
		effects.append(ability.effect_description)
	
	return effects

func _can_learn_from_book(book) -> Dictionary:
	"""Check if unit can learn from ability book"""
	# Default implementation - override if you have more complex logic
	if not current_unit_abilities:
		return {"can_teach": false, "reason": "no_abilities_component"}
	
	if not book.has("ability_id"):
		return {"can_teach": false, "reason": "no_ability_configured"}
	
	var ability_id = book.ability_id
	var known_abilities = current_unit_abilities.get_all_learned_abilities()
	
	if ability_id in known_abilities:
		return {"can_teach": false, "reason": "already_known"}
	
	# If book has can_teach_to_unit method, use it
	if book.has_method("can_teach_to_unit"):
		var completed_arcs = _get_completed_arcs()
		return book.can_teach_to_unit(current_unit_id, known_abilities, completed_arcs)
	
	# Default: can learn
	return {"can_teach": true, "reason": ""}

func _get_completed_arcs() -> Array[String]:
	"""Get completed story arcs"""
	var completed_arcs: Array[String] = []
	
	if army_manager and army_manager.has_method("get_completed_arcs"):
		completed_arcs = army_manager.get_completed_arcs()
	elif get_node_or_null("/root/StoryManager"):
		var story_manager = get_node("/root/StoryManager")
		if story_manager.has_method("get_completed_arcs"):
			completed_arcs = story_manager.get_completed_arcs()
	elif get_node_or_null("/root/GameState"):
		var game_state = get_node("/root/GameState")
		if game_state.has_method("get_completed_arcs"):
			completed_arcs = game_state.get_completed_arcs()
	
	return completed_arcs

func _get_book_restriction_text(reason: String) -> String:
	"""Get user-friendly text for book restrictions"""
	match reason:
		"already_known":
			return "Already knows this ability"
		"missing_prerequisite":
			return "Missing prerequisite ability"
		"arc_not_completed":
			return "Required story arc not completed"
		"ability_not_found":
			return "Ability data not found"
		"no_ability_configured":
			return "Book has no ability configured"
		"no_abilities_component":
			return "Unit cannot learn abilities"
		_:
			return "Cannot learn this ability"

func _consume_ability_book(book):
	"""Remove ability book from inventory after use"""
	if army_inventory and army_inventory.has_method("remove_item"):
		army_inventory.remove_item(book)
	elif army_inventory and army_inventory.has_method("consume_ability_book"):
		army_inventory.consume_ability_book(book)
	elif army_inventory and army_inventory.has_method("remove_by_id") and book.has("id"):
		army_inventory.remove_by_id(book.id)
	else:
		print("AbilityManagementMenu: Cannot consume book - method not found")

func _clear_container(container: VBoxContainer):
	"""Clear all children from container"""
	if not container:
		return
	
	for child in container.get_children():
		child.queue_free()

# ============================================================================
# CLEANUP (MenuManager Interface)
# ============================================================================
func cleanup():
	"""Cleanup method for UnifiedUIManager"""
	current_unit_id = ""
	current_unit_abilities = null
	selected_ability_id = ""
	_clear_ability_info()
	
	# Clear all containers
	_clear_container(active_abilities_container)
	_clear_container(passive_abilities_container)
	_clear_container(learned_abilities_container)
	_clear_container(ability_books_container)
