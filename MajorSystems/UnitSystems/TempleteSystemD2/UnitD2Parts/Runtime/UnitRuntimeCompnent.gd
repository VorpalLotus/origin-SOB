# =============================================================================
# ⏰ UNIT RUNTIME COMPONENT - Pure runtime state container
# =============================================================================

extends RefCounted
class_name UnitRuntimeComponent

# ============================================================================
# RUNTIME TURN STATE - Not saved, resets each battle
# ============================================================================
var unit_id: String = ""

# Core Turn State
var can_move: bool = true
var can_act: bool = true
var has_moved_this_turn: bool = false
var has_acted_this_turn: bool = false
var actions_taken_this_turn: int = 0
var max_actions_per_turn: int = 1

# Status Effects
var is_stunned: bool = false

# Temporary Data (cleared each turn)
var temp_stat_modifiers: Dictionary = {}  # stat_name -> modifier_value
var turn_start_hp: int = 0

# ============================================================================
# NO TEMPLATE INITIALIZATION - Pure runtime component
# ============================================================================
# This component starts with default values and doesn't need template data

# ============================================================================
# TURN MANAGEMENT
# ============================================================================

func set_turn_state(move: bool, act: bool) -> void:
	"""Manually set the unit's ability to move and act"""
	var old_move = can_move
	var old_act = can_act
	
	can_move = move
	can_act = act
	
	# Emit EventBus signals if available
	if old_move != can_move and EventBus and EventBus.has_signal("unit_turn_state_changed"):
		EventBus.unit_turn_state_changed.emit(unit_id, "can_move", can_move)
	if old_act != can_act and EventBus and EventBus.has_signal("unit_turn_state_changed"):
		EventBus.unit_turn_state_changed.emit(unit_id, "can_act", can_act)

func mark_moved() -> void:
	"""Mark that the unit has used its move for the turn"""
	if not can_move:
		return
		
	has_moved_this_turn = true
	can_move = false
	
	# Emit EventBus signal if available
	if EventBus and EventBus.has_signal("unit_moved"):
		EventBus.unit_moved.emit(unit_id)
	
	print("🚶 UnitRuntimeComponent: %s marked as moved" % unit_id)

func mark_acted() -> void:
	"""Mark that the unit has performed an action"""
	if not can_act:
		return
		
	has_acted_this_turn = true
	actions_taken_this_turn += 1
	
	if actions_taken_this_turn >= max_actions_per_turn:
		can_act = false
	
	# Emit EventBus signals if available
	if EventBus and EventBus.has_signal("unit_acted"):
		EventBus.unit_acted.emit(unit_id, actions_taken_this_turn)
	if not can_act and EventBus and EventBus.has_signal("unit_turn_state_changed"):
		EventBus.unit_turn_state_changed.emit(unit_id, "can_act", false)
	
	print("⚡ UnitRuntimeComponent: %s performed action (%d/%d)" % [unit_id, actions_taken_this_turn, max_actions_per_turn])

func reset_for_new_turn() -> void:
	"""Reset the unit's state for the beginning of its turn"""
	can_move = not is_stunned
	can_act = not is_stunned
	
	has_moved_this_turn = false
	has_acted_this_turn = false
	actions_taken_this_turn = 0
	
	# Clear temporary modifiers at the start of each turn
	clear_temp_modifiers()
	
	# Emit EventBus signal if available
	if EventBus and EventBus.has_signal("unit_turn_reset"):
		EventBus.unit_turn_reset.emit(unit_id, can_move, can_act)
	
	print("🔄 UnitRuntimeComponent: %s reset for new turn (can_move: %s, can_act: %s)" % [unit_id, can_move, can_act])

func handle_turn_end() -> void:
	"""Called by the turn manager at the end of a full round"""
	# Status effects like stun duration would be handled here
	# e.g., poison damage, regeneration, etc.
	
	# Emit EventBus signal if available
	if EventBus and EventBus.has_signal("unit_turn_ended"):
		EventBus.unit_turn_ended.emit(unit_id)
	
	print("🏁 UnitRuntimeComponent: %s turn ended" % unit_id)

# ============================================================================
# STATUS EFFECTS & MODIFIERS
# ============================================================================

func set_stunned(stunned: bool) -> void:
	"""Set stun status"""
	if is_stunned != stunned:
		is_stunned = stunned
		
		# If stunned during turn, disable actions
		if stunned:
			can_move = false
			can_act = false
		
		# Emit EventBus signal if available
		if EventBus and EventBus.has_signal("unit_stunned_changed"):
			EventBus.unit_stunned_changed.emit(unit_id, stunned)
		
		print("😵 UnitRuntimeComponent: %s stunned: %s" % [unit_id, stunned])

func add_temp_modifier(stat_name: String, value: int) -> void:
	"""Add a temporary modifier to a stat, cleared on next turn"""
	if stat_name.is_empty() or value == 0:
		return
		
	temp_stat_modifiers[stat_name] = temp_stat_modifiers.get(stat_name, 0) + value
	
	# Emit EventBus signal if available
	if EventBus and EventBus.has_signal("unit_temp_modifier_added"):
		EventBus.unit_temp_modifier_added.emit(unit_id, stat_name, value)
	
	print("📈 UnitRuntimeComponent: %s temp modifier %s: %+d" % [unit_id, stat_name, value])

func remove_temp_modifier(stat_name: String) -> void:
	"""Remove a specific temporary modifier"""
	if temp_stat_modifiers.has(stat_name):
		temp_stat_modifiers.erase(stat_name)
		
		# Emit EventBus signal if available
		if EventBus and EventBus.has_signal("unit_temp_modifier_removed"):
			EventBus.unit_temp_modifier_removed.emit(unit_id, stat_name)
		
		print("📉 UnitRuntimeComponent: %s removed temp modifier %s" % [unit_id, stat_name])

func clear_temp_modifiers() -> void:
	"""Clear all temporary stat modifiers"""
	if not temp_stat_modifiers.is_empty():
		temp_stat_modifiers.clear()
		
		# Emit EventBus signal if available
		if EventBus and EventBus.has_signal("unit_temp_modifiers_cleared"):
			EventBus.unit_temp_modifiers_cleared.emit(unit_id)
		
		print("🧹 UnitRuntimeComponent: %s cleared all temp modifiers" % unit_id)

func get_temp_modifier(stat_name: String) -> int:
	"""Get current temporary modifier for a stat"""
	return temp_stat_modifiers.get(stat_name, 0)

# ============================================================================
# QUERY METHODS
# ============================================================================

func can_take_turn() -> bool:
	"""Check if unit can take any action this turn"""
	return (can_move or can_act) and not is_stunned

func is_turn_complete() -> bool:
	"""Check if unit has completed all possible actions this turn"""
	return (not can_move or has_moved_this_turn) and (not can_act or actions_taken_this_turn >= max_actions_per_turn)

func get_remaining_actions() -> int:
	"""Get number of actions remaining this turn"""
	if not can_act or is_stunned:
		return 0
	return max(0, max_actions_per_turn - actions_taken_this_turn)

func get_runtime_info() -> Dictionary:
	"""Get comprehensive runtime state information"""
	return {
		"can_move": can_move,
		"can_act": can_act,
		"has_moved_this_turn": has_moved_this_turn,
		"has_acted_this_turn": has_acted_this_turn,
		"actions_taken": actions_taken_this_turn,
		"max_actions": max_actions_per_turn,
		"remaining_actions": get_remaining_actions(),
		"is_stunned": is_stunned,
		"can_take_turn": can_take_turn(),
		"is_turn_complete": is_turn_complete(),
		"temp_modifiers": temp_stat_modifiers.duplicate(),
		"turn_start_hp": turn_start_hp
	}

# ============================================================================
# BATTLE INTEGRATION
# ============================================================================

func on_battle_start() -> void:
	"""Called when battle starts - reset to default state"""
	can_move = true
	can_act = true
	has_moved_this_turn = false
	has_acted_this_turn = false
	actions_taken_this_turn = 0
	is_stunned = false
	temp_stat_modifiers.clear()
	turn_start_hp = 0
	
	print("⚔️ UnitRuntimeComponent: %s battle started, state reset" % unit_id)

func on_battle_end() -> void:
	"""Called when battle ends - cleanup"""
	clear_temp_modifiers()
	is_stunned = false
	
	print("🏁 UnitRuntimeComponent: %s battle ended, cleaned up" % unit_id)

func record_turn_start_hp(hp: int) -> void:
	"""Record HP at start of turn for reference"""
	turn_start_hp = hp

# ============================================================================
# DEBUG AND UTILITY
# ============================================================================

func debug_info() -> String:
	"""Get debug information about this component"""
	var info = "Runtime: "
	if not can_take_turn():
		info += "INACTIVE"
	elif is_turn_complete():
		info += "DONE"
	else:
		var actions = []
		if can_move and not has_moved_this_turn:
			actions.append("MOVE")
		if can_act and get_remaining_actions() > 0:
			actions.append("ACT(%d)" % get_remaining_actions())
		info += actions.join(",") if actions.size() > 0 else "READY"
	
	if is_stunned:
		info += " [STUNNED]"
	if temp_stat_modifiers.size() > 0:
		info += " [MODS:%d]" % temp_stat_modifiers.size()
	
	return info

func get_component_type() -> String:
	"""Get component type for GameUnitState"""
	return "runtime"

func validate_component() -> bool:
	"""Validate component data integrity"""
	var valid = true
	
	if actions_taken_this_turn < 0:
		print("❌ UnitRuntimeComponent: Invalid actions_taken_this_turn %d for unit %s" % [actions_taken_this_turn, unit_id])
		valid = false
	
	if max_actions_per_turn < 1:
		print("❌ UnitRuntimeComponent: Invalid max_actions_per_turn %d for unit %s" % [max_actions_per_turn, unit_id])
		valid = false
	
	if actions_taken_this_turn > max_actions_per_turn:
		print("❌ UnitRuntimeComponent: actions_taken (%d) > max_actions (%d) for unit %s" % [actions_taken_this_turn, max_actions_per_turn, unit_id])
		valid = false
	
	return valid

# ============================================================================
# STATIC HELPER METHODS
# ============================================================================

static func create_default_component(target_unit_id: String) -> UnitRuntimeComponent:
	"""Create a component with default values"""
	var component = UnitRuntimeComponent.new()
	component.unit_id = target_unit_id
	# All other values use their default initializations
	return component

static func create_component_from_template(target_unit_id: String, template_data: Dictionary) -> UnitRuntimeComponent:
	"""Create component - runtime components don't use templates"""
	var component = UnitRuntimeComponent.new()
	component.unit_id = target_unit_id
	# Runtime components start with defaults regardless of template
	return component
