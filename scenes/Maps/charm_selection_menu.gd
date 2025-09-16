extends PopupMenu
class_name CharmSelectionMenu

# =============================================================================
# DEPENDENCIES - Reduced since coordinator handles most logic
# =============================================================================
@export var battle_registry: BattleRegistry
@export var charm_heart_data: CharmHeartData
@export var charm_executor: CharmExecutor
# =============================================================================
# STATE - Pure UI state only (no token management)
# =============================================================================
var current_caster_id: String = ""
var charm_mode_active: bool = false
var valid_targets_cache: Array[String] = []
var menu_data: Array[Dictionary] = []
var _processing_selection: bool = false
var _executing_charm: bool = false
# =============================================================================
# SIGNALS - Clean interface for execution and animation
# =============================================================================
signal charm_execute_requested(caster_id: String, target_id: String, charm_type: String)
signal charm_animation_requested(caster_id: String, target_id: String, charm_type: String)
signal charm_mode_ended()

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready() -> void:
	name = "CharmSelectionMenu"
	id_pressed.connect(_on_menu_item_selected)
	popup_hide.connect(_on_menu_hidden)
	
	if not charm_heart_data:
		push_warning("CharmSelectionMenu: No CharmHeartData provided")

# =============================================================================
# INPUT HANDLING - Coordinator owns the token, we just handle UI
# =============================================================================
func handle_input(event: InputEvent) -> void:
	"""Handle input events forwarded from coordinator"""
	if not charm_mode_active:
		return
	
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				handle_escape_pressed()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			handle_escape_pressed()

func handle_target_clicked(target_id: String) -> void:
	"""Handle target click forwarded from coordinator"""
	if not charm_mode_active:
		return
	
	if target_id not in valid_targets_cache:
		print("CharmSelectionMenu: Invalid target %s - coordinator should filter these" % target_id)
		return
	
	print("CharmSelectionMenu: Target clicked: %s" % target_id)
	_show_charm_menu_for_target(current_caster_id, target_id)

func handle_escape_pressed() -> void:
	"""Handle escape key - notify coordinator"""
	close_charm_mode()

# =============================================================================
# PUBLIC API FOR COORDINATOR - Simplified
# =============================================================================
func setup_for_session(caster_id: String, valid_targets: Array[String]) -> bool:
	"""Set up menu for charm session - called by coordinator"""
	if not _validate_dependencies() or caster_id.is_empty():
		print("CharmSelectionMenu: Invalid setup parameters")
		return false
	
	# Check if unit can charm at all
	if battle_registry.get_unit_current_hearts(caster_id) <= 0:
		print("CharmSelectionMenu: %s has no charm hearts remaining!" % _get_unit_name(caster_id))
		return false
	
	# Set up state
	current_caster_id = caster_id
	valid_targets_cache = valid_targets.duplicate()
	charm_mode_active = true
	
	# Show appropriate initial menu
	_show_initial_menu(caster_id)
	
	print("CharmSelectionMenu: Set up for %s with %d targets" % [caster_id, valid_targets.size()])
	return true

func close_charm_mode() -> void:
	"""Close charm mode and notify coordinator"""
	if charm_mode_active:
		print("CharmSelectionMenu: Closing charm mode")
		charm_mode_ended.emit()
		charm_mode_active = false
	
	_cleanup_state()
	hide()
	
func _cleanup_charm_mode_silently() -> void:
	"""Cleanup charm mode without emitting signals (for coordinator cleanup)"""
	charm_mode_active = false
	_cleanup_state()
	hide()

func _cleanup_state() -> void:
	"""Clean up internal state"""
	current_caster_id = ""
	valid_targets_cache.clear()
	menu_data.clear()
	_processing_selection = false  # Reset processing flag
# =============================================================================
# TARGET CALCULATION HELPERS - Simplified since coordinator handles validation
# =============================================================================
func _get_valid_charms_for_target(caster_id: String, target_id: String) -> Array[String]:
	"""Get valid charm types for a specific target - fixed to use new architecture"""
	var valid_charms: Array[String] = []
	
	if not charm_heart_data:
		print("CharmSelectionMenu: No charm_heart_data available")
		return valid_charms
	
	# Get all possible charm types from the data
	var all_charm_types = charm_heart_data.get_all_charm_types()
	print("CharmSelectionMenu: Found %d total charm types: %s" % [all_charm_types.size(), all_charm_types])
	
	# Get caster's current hearts using BattleRegistry (correct)
	var current_hearts = battle_registry.get_unit_current_hearts(caster_id)
	print("CharmSelectionMenu: Caster %s has %d hearts" % [caster_id, current_hearts])
	
	# Check if caster can afford each charm using the new architecture
	for charm_type in all_charm_types:
		var cost = charm_heart_data.get_cost(charm_type)
		print("CharmSelectionMenu: Checking %s (cost: %d) against %d hearts" % [charm_type, cost, current_hearts])
		
		if current_hearts >= cost:
			valid_charms.append(charm_type)
			print("CharmSelectionMenu: Added %s to valid charms" % charm_type)
		else:
			print("CharmSelectionMenu: Cannot afford %s (need %d, have %d)" % [charm_type, cost, current_hearts])
	
	print("CharmSelectionMenu: Final valid charms for %s: %s" % [target_id, valid_charms])
	return valid_charms

# =============================================================================
# MENU BUILDING - Context-aware
# =============================================================================
func _show_initial_menu(caster_id: String) -> void:
	"""Show appropriate initial menu based on target count"""
	if valid_targets_cache.size() == 1:
		# Only one target - go straight to charm selection
		print("CharmSelectionMenu: Single target, showing charm menu directly")
		_show_charm_menu_for_target(caster_id, valid_targets_cache[0])
	else:
		# Multiple targets - show target selection menu
		print("CharmSelectionMenu: Multiple targets, showing target selection")
		_show_target_selection_menu(caster_id)

func _show_target_selection_menu(caster_id: String) -> void:
	"""Show menu to select target"""
	clear()
	menu_data.clear()
	
	var heart_info = battle_registry.get_unit_heart_info(caster_id)
	var item_id = 0
	
	add_item("=== Choose Target (♥%d/%d) ===" % [heart_info.current, heart_info.max])
	set_item_disabled(item_id, true)
	menu_data.append({"type": "header"})
	item_id += 1
	
	# Add each valid target
	for target_id in valid_targets_cache:
		var target_name = _get_unit_name(target_id)
		var valid_charms = _get_valid_charms_for_target(caster_id, target_id)
		var affordable_charms = _count_affordable_charms(valid_charms, heart_info.current)
		
		var text = "%s (%d charms available)" % [target_name, affordable_charms]
		add_item(text)
		set_item_disabled(item_id, affordable_charms == 0)
		
		menu_data.append({
			"type": "target_select",
			"target_id": target_id,
			"valid_charms": valid_charms,
			"affordable_count": affordable_charms
		})
		item_id += 1
	
	add_separator()
	menu_data.append({"type": "separator"})
	item_id += 1
	
	add_item("Cancel")
	menu_data.append({"type": "cancel"})
	
	popup_centered()

func _show_charm_menu_for_target(caster_id: String, target_id: String) -> void:
	"""Show charm selection for specific target"""
	clear()
	menu_data.clear()
	
	var heart_info = battle_registry.get_unit_heart_info(caster_id)
	var target_name = _get_unit_name(target_id)
	var valid_charms = _get_valid_charms_for_target(caster_id, target_id)
	var item_id = 0
	
	add_item("=== Charm Target %s | Your Hearts: ♥%d/%d ===" % [target_name, heart_info.current, heart_info.max])
	set_item_disabled(item_id, true)
	menu_data.append({"type": "header"})
	item_id += 1
	
	if valid_charms.is_empty():
		add_item("No valid charms for this target")
		set_item_disabled(item_id, true)
		menu_data.append({"type": "info"})
		item_id += 1
	else:
		# Sort charms by cost
		valid_charms.sort_custom(func(a, b): 
			return charm_heart_data.get_cost(a) < charm_heart_data.get_cost(b)
		)
		
		for charm_type in valid_charms:
			var cost = charm_heart_data.get_cost(charm_type)
			var can_afford = heart_info.current >= cost
			var description = charm_heart_data.get_charm_description(charm_type) if charm_heart_data else ""
			
			var text = "%s (♥%d)" % [charm_type.capitalize(), cost]
			if not can_afford:
				text += " — Need %d more" % (cost - heart_info.current)
			elif description:
				text += " — %s" % description
			
			add_item(text)
			set_item_disabled(item_id, not can_afford)
			
			menu_data.append({
				"type": "charm_execute",
				"charm_type": charm_type,
				"target_id": target_id,
				"cost": cost,
				"can_afford": can_afford
			})
			item_id += 1
	
	add_separator()
	menu_data.append({"type": "separator"})
	item_id += 1
	
	# Back option if multiple targets
	if valid_targets_cache.size() > 1:
		add_item("← Back to Target Selection")
		menu_data.append({"type": "back_to_targets"})
		item_id += 1
	
	add_item("Cancel")
	menu_data.append({"type": "cancel"})
	
	popup_centered()

# =============================================================================
# MENU EVENT HANDLING - Clean execution
# =============================================================================
func _on_menu_item_selected(item_id: int) -> void:
	if item_id >= menu_data.size():
		return
	
	# Set flag to indicate we're processing a selection
	_processing_selection = true
	
	var data = menu_data[item_id]
	print("CharmSelectionMenu: Menu item selected: %s" % data.type)
	
	match data.type:
		"target_select":
			if data.affordable_count > 0:
				_show_charm_menu_for_target(current_caster_id, data.target_id)
			else:
				_show_error_message("No affordable charms for %s" % _get_unit_name(data.target_id))
			# Clear flag after showing new menu
			_processing_selection = false
		
		"charm_execute":
			if data.can_afford:
				_execute_charm(data.charm_type, data.target_id)
				# Don't clear flag here - let the execution complete first
			else:
				var heart_info = battle_registry.get_unit_heart_info(current_caster_id)
				_show_error_message("Not enough hearts for %s (need %d, have %d)" % [
					data.charm_type, 
					data.cost, 
					heart_info.current
				])
				_processing_selection = false
		
		"back_to_targets":
			_show_target_selection_menu(current_caster_id)
			_processing_selection = false
		
		"cancel":
			_processing_selection = false
			close_charm_mode()

func _execute_charm(charm_type: String, target_id: String) -> void:
	print("CharmSelectionMenu: Executing %s from %s to %s" % [charm_type, current_caster_id, target_id])
	
	_executing_charm = true

	print("CharmSelectionMenu: Emitting charm_animation_requested")
	charm_animation_requested.emit(current_caster_id, target_id, charm_type)

	print("CharmSelectionMenu: Emitting charm_execute_requested")
	charm_execute_requested.emit(current_caster_id, target_id, charm_type)
	
	charm_mode_active = false
	_cleanup_state()

	print("CharmSelectionMenu: Deferring menu hide")
	call_deferred("hide")


func _on_menu_hidden() -> void:
	if _executing_charm:
		print("CharmSelectionMenu: Menu closed after charm execution, no signal needed")
		_executing_charm = false  # Reset the flag
		return

	if _processing_selection:
		# Prevent charm_mode_ended signal from firing during transitions
		print("CharmSelectionMenu: Menu closed during item selection, ignoring")
		_processing_selection = false
		return

	if charm_mode_active:
		print("CharmSelectionMenu: Menu closed without charm execution, signaling coordinator")
		close_charm_mode()
	else:
		print("CharmSelectionMenu: Menu closed after charm execution or cancellation")

# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================
func _count_affordable_charms(charm_types: Array[String], current_hearts: int) -> int:
	"""Count how many charms the unit can afford"""
	var count = 0
	for charm_type in charm_types:
		var cost = charm_heart_data.get_cost(charm_type)
		if current_hearts >= cost:
			count += 1
	return count

func _get_unit_name(unit_id: String) -> String:
	"""Get display name for unit"""
	if battle_registry and battle_registry.has_method("get_unit_display_name"):
		return battle_registry.get_unit_display_name(unit_id)
	elif battle_registry:
		var unit_state = battle_registry.get_unit_state(unit_id)
		if unit_state:
			var identity_comp = unit_state.get_identity_component()
			return identity_comp.get_display_name() if identity_comp else unit_id
	return unit_id

func _show_error_message(message: String) -> void:
	"""Show error message to user"""
	print("CharmSelectionMenu: %s" % message)
	# Coordinator will handle battle messages

# =============================================================================
# PUBLIC QUERY API - For coordinator
# =============================================================================
func is_charm_mode_active() -> bool:
	"""Check if charm mode is currently active"""
	return charm_mode_active

func get_current_caster() -> String:
	"""Get current caster ID"""
	return current_caster_id if charm_mode_active else ""

func get_valid_target_count() -> int:
	"""Get number of valid targets for current caster"""
	return valid_targets_cache.size() if charm_mode_active else 0

func get_all_potential_targets(caster_id: String) -> Array[String]:
	"""Get all potential targets for highlighting - coordinator handles calculation"""
	if charm_mode_active and caster_id == current_caster_id:
		return valid_targets_cache.duplicate()
	else:
		# Return empty array - coordinator should handle this
		return []

# =============================================================================
# VALIDATION - Simplified
# =============================================================================
func _validate_dependencies() -> bool:
	if not battle_registry:
		push_error("CharmSelectionMenu: BattleRegistry not assigned")
		return false
	
	if not charm_heart_data:
		push_error("CharmSelectionMenu: CharmHeartData not assigned")
		return false
	
	if not charm_executor:
		push_error("CharmSelectionMenu: CharmExecutor not assigned")
		return false
	
	return true
# =============================================================================
# DEBUG
# =============================================================================
func debug_charm_mode() -> void:
	"""Debug current charm mode state"""
	print("=== CharmSelectionMenu Debug ===")
	print("Active: %s" % charm_mode_active)
	print("Caster: %s" % current_caster_id)
	print("Valid Targets: %s" % valid_targets_cache)
	print("Menu Items: %d" % menu_data.size())
	print("Dependencies: BR=%s, CHD=%s" % [
		battle_registry != null, 
		charm_heart_data != null
	])
	print("===============================")

# =============================================================================
# LEGACY COMPATIBILITY - Keep these for transition period
# =============================================================================
func start_charm_mode(unit_id: String) -> bool:
	"""Legacy method - coordinator should call setup_for_session instead"""
	push_warning("CharmSelectionMenu.start_charm_mode is deprecated - use coordinator.start_charm_session")
	return false

func handle_unit_clicked(unit_id: String) -> void:
	"""Legacy method - coordinator handles this now"""
	handle_target_clicked(unit_id)

func handle_tile_clicked(tile: Vector2i) -> void:
	"""Legacy method - coordinator handles tile->unit conversion"""
	push_warning("CharmSelectionMenu.handle_tile_clicked is deprecated - coordinator handles this")

func cancel_action() -> void:
	"""Legacy compatibility"""
	close_charm_mode()

func start_action(unit_id: String) -> bool:
	"""Legacy compatibility"""
	push_warning("CharmSelectionMenu.start_action is deprecated - use coordinator")
	return false
