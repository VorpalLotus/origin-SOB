# =============================================================================
# AbilitySelectionMenu.gd - Clean Ability Selection Interface with Direct Access
# =============================================================================
extends PopupMenu
class_name AbilitySelectionMenu

# =============================================================================
# DEPENDENCIES - Direct export access
# =============================================================================
@export var battle_registry: BattleRegistry
@export var ability_coordinator: AbilityTargetingCoordinator

# =============================================================================
# STATE - Minimal, focused only on selection
# =============================================================================
var current_unit_id: String = ""
var current_abilities: Array[String] = []  # ability IDs in display order
var ability_status_cache: Dictionary = {}  # ability_id -> status info

# =============================================================================
# SIGNALS - Simple selection communication
# =============================================================================
signal ability_selected(unit_id: String, ability_id: String)
signal menu_canceled(unit_id: String)
signal menu_closed()

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready() -> void:
	name = "AbilitySelectionMenu"
	if not is_connected("index_pressed", Callable(self, "_on_ability_index_selected")):
		index_pressed.connect(_on_ability_index_selected)
	if not is_connected("popup_hide", Callable(self, "_on_menu_hidden")):
		popup_hide.connect(_on_menu_hidden)

# =============================================================================
# PUBLIC API
# =============================================================================
func show_for_unit(unit_id: String, screen_position: Vector2i = Vector2i.ZERO) -> bool:
	"""Show ability selection menu for specified unit (selection only)."""
	if not battle_registry:
		push_error("AbilitySelectionMenu: No BattleRegistry assigned")
		return false
	if not battle_registry.has_unit(unit_id):
		push_error("AbilitySelectionMenu: Unit %s not found in registry" % unit_id)
		return false

	current_unit_id = unit_id

	var equipped_abilities: Array[String] = battle_registry.get_unit_equipped_active_ids(unit_id)
	if equipped_abilities.is_empty():
		_show_no_abilities_message()
		return false

	if not _build_ability_menu(unit_id, equipped_abilities):
		return false

	position = screen_position if screen_position != Vector2i.ZERO else Vector2i(get_viewport().get_mouse_position())
	popup()
	return true

func close_menu() -> void:
	"""External systems may close the menu when appropriate."""
	hide()

func has_usable_abilities(unit_id: String) -> bool:
	"""Utility: does the unit have any usable abilities right now?"""
	if not battle_registry:
		return false
	var equipped_abilities: Array[String] = battle_registry.get_unit_equipped_active_ids(unit_id)
	if equipped_abilities.is_empty():
		return false
	for ability_id: String in equipped_abilities:
		var status: Dictionary = battle_registry.get_unit_ability_status(unit_id, ability_id)
		if status.get("can_use", false):
			return true
	return false

# =============================================================================
# MENU BUILDING
# =============================================================================
func _build_ability_menu(unit_id: String, ability_ids: Array[String]) -> bool:
	"""Build the ability selection menu."""
	clear()
	current_abilities.clear()
	ability_status_cache.clear()

	if ability_ids.is_empty():
		return false

	# Cache status
	for ability_id: String in ability_ids:
		var status: Dictionary = battle_registry.get_unit_ability_status(unit_id, ability_id)
		ability_status_cache[ability_id] = status

	# Sort: usable first
	var sorted_abilities: Array[String] = _sort_abilities_by_availability(ability_ids)

	# Populate
	for i in range(sorted_abilities.size()):
		var ability_id: String = sorted_abilities[i]
		var display_text: String = _get_ability_display_text(ability_id)
		var is_usable: bool = _is_ability_usable(ability_id)
		add_item(display_text)
		set_item_disabled(i, not is_usable)
		current_abilities.append(ability_id)

	# Add cancel option
	if not sorted_abilities.is_empty():
		add_separator()
		add_item("Cancel")

	return true

func _sort_abilities_by_availability(ability_ids: Array[String]) -> Array[String]:
	"""Sort abilities with usable ones first."""
	var usable: Array[String] = []
	var unusable: Array[String] = []
	for ability_id: String in ability_ids:
		if _is_ability_usable(ability_id):
			usable.append(ability_id)
		else:
			unusable.append(ability_id)
	usable.append_array(unusable)
	return usable

func _get_ability_display_text(ability_id: String) -> String:
	"""Generate display text for ability menu item."""
	var base_name: String = _get_ability_name(ability_id)
	var status: Dictionary = ability_status_cache.get(ability_id, {})
	var status_text := ""
	if not status.get("can_use", false):
		if status.get("on_cooldown", false):
			var cooldown: int = int(status.get("cooldown_turns", 0))
			status_text = " (Cooldown: %d)" % cooldown
		elif int(status.get("uses_remaining", -1)) == 0:
			status_text = " (No uses left)"
		else:
			status_text = " (Unavailable)"
	else:
		var uses: int = int(status.get("uses_remaining", -1))
		if uses >= 0:
			status_text = " (%d uses)" % uses
	return base_name + status_text

func _get_ability_name(ability_id: String) -> String:
	"""Get ability display name from cached abilities."""
	var cached_abilities = battle_registry.get_unit_cached_active_abilities(current_unit_id)
	for ability in cached_abilities:
		if ability.ability_id == ability_id:
			return ability.name if not ability.name.is_empty() else ability_id.capitalize().replace("_", " ")
	return ability_id.capitalize().replace("_", " ")

func _is_ability_usable(ability_id: String) -> bool:
	"""Check if ability can currently be used."""
	var status: Dictionary = ability_status_cache.get(ability_id, {})
	return status.get("can_use", false)

func _show_no_abilities_message() -> void:
	"""Show a message when unit has no abilities."""
	clear()
	add_item("No abilities available")
	set_item_disabled(0, true)
	add_separator()
	add_item("Close")
	position = Vector2i(get_viewport().get_mouse_position())
	popup()

# =============================================================================
# EVENT HANDLERS - Now with direct coordinator access
# =============================================================================
var _emit_lock: bool = false
func _on_ability_index_selected(item_index: int) -> void:
	print("DEBUG: _on_ability_index_selected called with item_index: %d" % item_index)
	print("DEBUG: current_unit_id: '%s'" % current_unit_id)
	print("DEBUG: current_abilities: %s" % [current_abilities])
	
	if _emit_lock:
		print("DEBUG: _emit_lock is true, returning early")
		return
	if is_item_separator(item_index):
		print("DEBUG: Item is separator, returning early")
		return
	
	# Store unit_id before any potential state clearing
	var unit_id = current_unit_id
	if unit_id.is_empty():
		print("DEBUG: current_unit_id is empty, returning early")
		push_warning("AbilitySelectionMenu: No current unit; ignoring selection.")
		return

	var item_text: String = get_item_text(item_index)
	print("DEBUG: Item text: '%s'" % item_text)
	
	if item_text == "Cancel" or item_text == "Close":
		print("DEBUG: Cancel/Close selected")
		_emit_lock = true
		menu_canceled.emit(unit_id)
		print("DEBUG: menu_canceled signal emitted for unit: %s" % unit_id)
		
		# Direct coordinator access for cancellation
		if ability_coordinator:
			print("DEBUG: Calling coordinator.handle_escape_pressed()")
			ability_coordinator.handle_escape_pressed()
		else:
			print("DEBUG: No ability_coordinator available")
		_emit_lock = false
		return

	if is_item_disabled(item_index):
		print("DEBUG: Item is disabled, returning early")
		return

	if item_index < 0 or item_index >= current_abilities.size():
		print("DEBUG: Invalid item index: %d, current_abilities.size(): %d" % [item_index, current_abilities.size()])
		push_error("AbilitySelectionMenu: Invalid item index: %d" % item_index)
		return

	var selected_ability_id: String = current_abilities[item_index]
	print("DEBUG: Selected ability_id: '%s' for unit: '%s'" % [selected_ability_id, unit_id])
	
	_emit_lock = true
	print("DEBUG: About to emit ability_selected signal")
	ability_selected.emit(unit_id, selected_ability_id)
	print("DEBUG: ability_selected signal emitted")
	
	# Direct coordinator access for ability selection
	if ability_coordinator:
		print("DEBUG: Calling coordinator._on_menu_ability_selected(%s, %s)" % [unit_id, selected_ability_id])
		ability_coordinator._on_menu_ability_selected(unit_id, selected_ability_id)
		print("DEBUG: coordinator._on_menu_ability_selected completed")
	else:
		print("DEBUG: No ability_coordinator available for direct call")
	
	_emit_lock = false
	print("DEBUG: _on_ability_index_selected completed")

func _on_menu_hidden() -> void:
	"""When something else hides us, delay state clearing until after all signals process"""
	print("DEBUG: _on_menu_hidden called, current_unit_id: '%s'" % current_unit_id)
	
	# DON'T clear state immediately - let the index_pressed signal process first
	# Use call_deferred to clear state after all current frame signals are processed
	call_deferred("_delayed_cleanup")
	
	print("DEBUG: _on_menu_hidden completed - cleanup deferred")

func _delayed_cleanup():
	"""Called after all signals are processed to safely clean up state"""
	print("DEBUG: _delayed_cleanup called, clearing state")
	
	var unit_id = current_unit_id
	
	menu_closed.emit()
	
	# Direct coordinator access for menu closure  
	if ability_coordinator and not unit_id.is_empty():
		print("DEBUG: Calling coordinator._on_menu_closed for unit: %s" % unit_id)
		ability_coordinator._on_menu_closed()
	
	_clear_state()
	print("DEBUG: _delayed_cleanup completed")


# =============================================================================
# STATE MANAGEMENT
# =============================================================================
func _clear_state() -> void:
	current_unit_id = ""
	current_abilities.clear()
	ability_status_cache.clear()

# =============================================================================
# UTILITY METHODS
# =============================================================================
func get_available_abilities() -> Array[String]:
	var available: Array[String] = []
	for ability_id: String in current_abilities:
		if _is_ability_usable(ability_id):
			available.append(ability_id)
	return available

func is_open() -> bool:
	return visible

func get_current_unit() -> String:
	return current_unit_id

# =============================================================================
# DEBUG
# =============================================================================
func debug_menu_state() -> void:
	print("=== ABILITY SELECTION MENU DEBUG ===")
	print("Current Unit: %s" % current_unit_id)
	print("Menu Open: %s" % visible)
	print("Abilities Count: %d" % current_abilities.size())
	print("Available Abilities: %s" % get_available_abilities())
	print("Coordinator Connected: %s" % (ability_coordinator != null))
	print("======================================")
