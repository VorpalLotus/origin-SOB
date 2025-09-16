# =============================================================================
# UnitActionMenu.gd - Fixed for Exhausted Unit Handling
# =============================================================================
extends PopupMenu
class_name UnitActionMenu

# =============================================================================
# DEPENDENCIES
# =============================================================================
@export var player_turn_coordinator: PlayerTurnCoordinator
@export var ability_selection_menu: AbilitySelectionMenu
@export var charm_selection_menu: CharmSelectionMenu
@export var battle_registry: BattleRegistry
# =============================================================================
# STATE
# =============================================================================
var current_unit_id: String = ""

# =============================================================================
# SIGNALS
# =============================================================================
signal action_selected(action_type: String)
signal charm_action_canceled(reason: String, context: Dictionary)
# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready() -> void:
	name = "UnitActionMenu"
	
	# Connect menu signals
	id_pressed.connect(_on_menu_item_selected)
	popup_hide.connect(_on_menu_hidden)
	
	# Build the standard menu once (will be updated when shown)
	_build_standard_menu()

func _build_standard_menu() -> void:
	"""Build the standard action menu with separate Wait and Cancel options"""
	clear()
	
	# PopupMenu assigns IDs automatically starting from 0
	add_item("Move")        # ID 0
	add_item("Ability")     # ID 1
	add_item("Charm")       # ID 2
	add_item("Special")     # ID 3
	add_item("Item")        # ID 4
	add_separator()         # ID 5
	add_item("End Turn")    # ID 6 - Actually ends the unit's turn
	add_item("Cancel")      # ID 7 - Just closes menu


# =============================================================================
# EXHAUSTED UNIT HANDLING
# =============================================================================
func _is_unit_exhausted(unit_id: String) -> bool:
	"""Check if unit has exhausted all their actions"""
	if not player_turn_coordinator:
		return false
	
	# Check coordinator state
	var unit_state = player_turn_coordinator.get_unit_state(unit_id)
	if unit_state == PlayerTurnCoordinator.UnitState.EXHAUSTED:
		return true
	
	# Also check action availability
	var can_move = player_turn_coordinator.can_unit_move(unit_id)
	var can_act = player_turn_coordinator.can_unit_act(unit_id)
	
	# Unit is exhausted if they can't do anything
	return not can_move and not can_act
func _build_exhausted_menu() -> void:
	"""Build menu for exhausted units - all options grayed out"""
	clear()
	
	add_item("Move (Turn Complete)")        # ID 0
	add_item("Ability (Turn Complete)")     # ID 1
	add_item("Charm (Turn Complete)")       # ID 2
	add_item("Special (Turn Complete)")     # ID 3
	add_item("Item (Turn Complete)")        # ID 4
	add_separator()                         # ID 5
	add_item("End Turn (Turn Complete)")    # ID 6
	add_item("Cancel")                      # ID 7 - Still works even when exhausted
	
	# Disable all items except Cancel
	for i in range(get_item_count()):
		if not is_item_separator(i) and i != 7:  # Don't disable Cancel
			set_item_disabled(i, true)

func _update_menu_for_unit(unit_id: String) -> void:
	"""Update menu items based on unit's action state"""
	if not player_turn_coordinator:
		print("UnitActionMenu: No PlayerTurnCoordinator - showing all options")
		return
	
	# Check if unit is exhausted first
	if _is_unit_exhausted(unit_id):
		print("UnitActionMenu: Unit %s is exhausted - showing disabled menu" % unit_id)
		_build_exhausted_menu()
		return
	
	# Normal menu building for active units
	_build_standard_menu()
	
	# Use the new separation methods
	var can_move = player_turn_coordinator.can_unit_move(unit_id)
	var can_act = player_turn_coordinator.can_unit_act(unit_id)
	
	# Check if unit has usable abilities
	var has_abilities = _unit_has_usable_abilities(unit_id)
	var has_charm_hearts = _unit_has_charm_hearts(unit_id) #needs to get the info from the regisrty
	print("DEBUG: Unit %s state - can_move: %s, can_act: %s, has_abilities: %s" % [unit_id, can_move, can_act, has_abilities])
	
	# Update menu items based on state
	_set_menu_item_state(0, "Move", can_move)
	_set_menu_item_state(1, "Ability", can_act and has_abilities)
	_set_menu_item_state(2, "Charm", can_act and has_charm_hearts)
	_set_menu_item_state(3, "Special", can_act)
	_set_menu_item_state(4, "Item", can_act)
	_set_menu_item_state(6, "End Turn", can_act)
	# Cancel (ID 7) is always available - no need to set state


func _on_menu_item_selected(item_id: int) -> void:
	"""Handle menu item selection with separate Wait and Cancel handling"""
	print("DEBUG: Menu selection received, item_id: %d" % item_id)
	
	# Handle Cancel immediately - always works
	if item_id == 7:
		print("DEBUG: Cancel selected - closing menu")
		hide()
		return
	
	# Check if unit is exhausted for other actions
	if not current_unit_id.is_empty() and _is_unit_exhausted(current_unit_id):
		print("DEBUG: Cannot act - unit %s is exhausted" % current_unit_id)
		# Emit appropriate cancellation reason before hiding menu
		_emit_exhausted_unit_feedback(item_id)
		hide()
		return
	
	# Check if item is disabled and provide feedback
	if is_item_disabled(item_id):
		print("DEBUG: Attempted to select disabled item: %d" % item_id)
		_handle_disabled_item_feedback(item_id)
		return
	
	var action_type: String = ""
	match item_id:
		0: action_type = "move"
		1: action_type = "ability"
		2: action_type = "charm"
		3: action_type = "special"
		4: action_type = "item"
		6: 
			# Show confirmation for End Turn
			_show_end_turn_confirmation()
			return
		_: 
			print("DEBUG: Unknown menu item ID: %d" % item_id)
			return
	
	hide()  # Close menu immediately for other actions
	
	if not action_type.is_empty():
		print("DEBUG: Emitting action_selected: %s" % action_type)
		action_selected.emit(action_type)
	else:
		print("DEBUG: Cannot emit - empty action_type")

func _emit_exhausted_unit_feedback(item_id: int) -> void:
	"""Emit appropriate feedback signal when exhausted unit tries to act"""
	match item_id:
		2: # Charm action specifically
			charm_action_canceled.emit("turn_complete", {
				"unit_id": current_unit_id,
				"reason": "Unit has exhausted all actions this turn"
			})
		_: # For other actions, we could add more signals if needed
			print("DEBUG: Exhausted unit tried to perform action %d" % item_id)
			# Could emit other action-specific canceled signals here if they exist

func _handle_disabled_item_feedback(item_id: int) -> void:
	"""Provide feedback when disabled items are clicked"""
	match item_id:
		0: # Moves
			# Could emit move feedback if needed
			pass
		1: # Ability
			# Could emit ability feedback if needed
			pass
		2: # Charm
			var has_charm_hearts = _unit_has_charm_hearts(current_unit_id)
			var can_act = player_turn_coordinator.can_unit_act(current_unit_id) if player_turn_coordinator else false
			
			if not can_act:
				charm_action_canceled.emit("turn_complete", {
					"unit_id": current_unit_id,
					"reason": "Unit has already acted this turn"
				})
			elif not has_charm_hearts:
				charm_action_canceled.emit("no_hearts", {
					"unit_id": current_unit_id,
					"current_hearts": 0
				})
		3: # Special
			# Could emit special feedback if needed
			pass
		4: # Item
			# Could emit item feedback if needed
			pass
		6: # End Turn
			# Could emit end turn feedback if needed
			pass
# =============================================================================
# SMART MENU BUILDING - Enhanced with exhaustion check
# =============================================================================
func _show_end_turn_confirmation() -> void:
	"""Show confirmation dialog for ending turn"""
	var confirmation = ConfirmationDialog.new()
	confirmation.dialog_text = "End this unit's turn?"
	confirmation.ok_button_text = "End Turn"
	confirmation.cancel_button_text = "Keep Acting"
	
	get_tree().current_scene.add_child(confirmation)
	confirmation.popup_centered()
	
	# Handle the confirmation without blocking
	confirmation.confirmed.connect(_on_end_turn_confirmed, CONNECT_ONE_SHOT)
	confirmation.canceled.connect(_on_end_turn_canceled, CONNECT_ONE_SHOT)


func _set_menu_item_state(item_id: int, item_text: String, enabled: bool) -> void:
	"""Set menu item enabled/disabled state with visual indicator"""
	if item_id >= get_item_count():
		return
	
	set_item_disabled(item_id, not enabled)
	
	if enabled:
		set_item_text(item_id, item_text)
	else:
		# Different disabled text based on the reason
		if item_text == "Move":
			set_item_text(item_id, item_text + " (Used)")
		elif item_text == "Ability":
			set_item_text(item_id, item_text + " (No abilities)")
		elif item_text == "Charm":
			set_item_text(item_id, item_text + " (No charm hearts)")
		else:
			set_item_text(item_id, item_text + " (Turn Complete)")

# =============================================================================
# EVENT HANDLERS - Enhanced with exhaustion handling
# =============================================================================

func _show_wait_confirmation() -> void:
	"""Show confirmation dialog for wait action"""
	var confirmation = ConfirmationDialog.new()
	confirmation.dialog_text = "End turn and wait?"
	confirmation.ok_button_text = "Wait"
	confirmation.cancel_button_text = "Cancel"
	
	get_tree().current_scene.add_child(confirmation)
	confirmation.popup_centered()
	
	var result = await confirmation.confirmed
	confirmation.queue_free()
	
	if result:
		print("DEBUG: Wait confirmed, emitting wait action")
		hide()  # Close menu after confirmation
		action_selected.emit("wait")
	else:
		print("DEBUG: Wait canceled by user")
		# Menu stays open if canceled
		
func _unit_has_usable_abilities(unit_id: String) -> bool:
	"""Check if unit has any usable abilities - using direct battle registry access"""
	# Try ability_selection_menu first (most accurate)
	if ability_selection_menu and ability_selection_menu.has_method("has_usable_abilities"):
		return ability_selection_menu.has_usable_abilities(unit_id)
	
	# Use direct battle_registry access instead of going through coordinator
	if not battle_registry:
		print("UnitActionMenu: No battle_registry available for ability check")
		return true  # Default assumption
	
	var equipped_abilities = battle_registry.get_unit_equipped_active_ids(unit_id)
	if equipped_abilities.is_empty():
		return false
	
	# Check if any ability is usable
	for ability_id in equipped_abilities:
		var status = battle_registry.get_unit_ability_status(unit_id, ability_id)
		if status.get("can_use", false):
			return true
	
	return false

func _unit_has_charm_hearts(unit_id: String) -> bool:
	"""Check if unit has charm hearts available for charm actions - using direct battle registry access"""
	# Use direct battle_registry access instead of going through coordinator
	if not battle_registry:
		print("UnitActionMenu: No battle_registry available for charm hearts check")
		return false
	
	# Use the correct BattleRegistry method
	var current_hearts = battle_registry.get_unit_current_hearts(unit_id)
	print("UnitActionMenu: Unit %s has %d charm hearts" % [unit_id, current_hearts])
	
	return current_hearts > 0
	
func _on_menu_hidden() -> void:
	"""Handle menu being hidden"""
	current_unit_id = ""

# =============================================================================
# PUBLIC API - Enhanced with exhaustion checks
# =============================================================================
func show_for_unit_centered(unit_id: String) -> void:
	"""Show menu for unit centered on screen"""
	if not should_show_menu_for_unit(unit_id):
		print("UnitActionMenu: Not showing menu for exhausted unit %s" % unit_id)
		return
	
	current_unit_id = unit_id
	
	# Update menu based on unit's current action state
	_update_menu_for_unit(unit_id)
	
	# Center on screen instead of mouse position
	popup_centered()
	print("UnitActionMenu: Showing menu for %s centered" % unit_id)

func should_show_menu_for_unit(unit_id: String) -> bool:
	"""Check if menu should be shown for this unit - enhanced with exhaustion check"""
	if not player_turn_coordinator:
		return true  # Default to true if no coordinator
	
	# Don't show menu for exhausted units
	if _is_unit_exhausted(unit_id):
		return false
	
	# Show menu if unit can move OR can act
	var can_move = player_turn_coordinator.can_unit_move(unit_id)
	var can_act = player_turn_coordinator.can_unit_act(unit_id)
	
	return can_move or can_act

func close_menu() -> void:
	"""Force close the menu"""
	hide()

		
func is_menu_open() -> bool:
	"""Check if menu is currently visible"""
	return visible
func _on_end_turn_confirmed() -> void:
	print("DEBUG: End Turn confirmed, emitting wait action")
	hide()
	action_selected.emit("wait")

func _on_end_turn_canceled() -> void:
	print("DEBUG: End Turn canceled by user")
	# Menu stays open, do nothing
