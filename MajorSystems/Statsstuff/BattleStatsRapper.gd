# BattleStatsNode.gd
extends Node
class_name BattleStatsNode

signal stat_changed(unit_id: String, stat_key: int, old_value: int, new_value: int)
signal hp_changed(unit_id: String, old_hp: int, new_hp: int, max_hp: int, died: bool, revived: bool)
signal shield_changed(unit_id: String, old_shield: int, new_shield: int, max_shield: int, broken: bool, restored: bool)
signal level_up(unit_id: String, old_level: int, new_level: int, hp_gained: int)
signal modifier_added(unit_id: String, modifier: StatModifier)
signal modifier_removed(unit_id: String, modifier: StatModifier)
signal unit_defeated(defeated_unit_id: String, attacker_id: String, damage_result: Dictionary)

@export var unit_id: String = ""
@export var auto_tick_modifiers: bool = true
@export var auto_connect_battle_events: bool = true
@export var auto_connect_turn_events: bool = true
@export var battle_event_bus: BattleEventBus	# ← assign via spawner/inspector
@export var turn_manager: TurnManager	# ← assign via spawner/inspector for shield recharge

var stats: UnitStatsComponent
var _previous_stats: Dictionary = {}
var _previous_hp: int = 0
var _previous_max_hp: int = 0
var _previous_shield: int = 0
var _previous_max_shield: int = 0

var current_shield: int = 0
var max_shield_value: int = 0  # Renamed from max_shield to avoid shadowing
var overcharge_cap: int = 0

func _ready() -> void:
	if not stats:
		stats = UnitStatsComponent.new()
		stats.unit_id = unit_id
	_initialize_tracking()
	if auto_tick_modifiers:
		_connect_to_turn_system()
	if auto_connect_battle_events:
		_connect_to_battle_events()
	if auto_connect_turn_events:
		_connect_to_turn_manager()

func _exit_tree() -> void:
	_disconnect_from_battle_events()
	_disconnect_from_turn_manager()

func set_battle_event_bus(bus: BattleEventBus) -> void:
	# Safe rebind helper if you ever need to change buses at runtime
	if battle_event_bus == bus:
		return
	_disconnect_from_battle_events()
	battle_event_bus = bus
	_connect_to_battle_events()

func set_turn_manager(manager: TurnManager) -> void:
	# Safe rebind helper for turn manager
	if turn_manager == manager:
		return
	_disconnect_from_turn_manager()
	turn_manager = manager
	_connect_to_turn_manager()

func _connect_to_battle_events() -> void:
	if not battle_event_bus:
		# Optional: soft fallback via group to avoid hard-coded autoload paths
		var candidates = get_tree().get_nodes_in_group("battle_event_bus")
		if candidates.size() > 0 and candidates[0] is BattleEventBus:
			battle_event_bus = candidates[0]
	
	if not battle_event_bus:
		push_warning("BattleStatsNode: battle_event_bus not assigned; some features will not work.")
		return
	
	if battle_event_bus.has_signal("round_completed"):
		if not battle_event_bus.round_completed.is_connected(_on_round_completed):
			battle_event_bus.round_completed.connect(_on_round_completed)
			# print("🔋 BattleStatsNode: Connected to BattleEventBus for round events")
	else:
		push_warning("BattleStatsNode: BattleEventBus missing 'round_completed' signal")

func _connect_to_turn_manager() -> void:
	if not turn_manager:
		var candidates = get_tree().get_nodes_in_group("turn_manager")
		if candidates.size() > 0 and candidates[0] is TurnManager:
			turn_manager = candidates[0]
	
	if not turn_manager:
		push_warning("BattleStatsNode: turn_manager not assigned; round events will not work.")
		return
	
	# KEEP connection to turn manager, but connect to round_completed instead of turn_started
	if turn_manager.has_signal("round_completed"):
		if not turn_manager.round_completed.is_connected(_on_round_completed):
			turn_manager.round_completed.connect(_on_round_completed)
			print("🔋 BattleStatsNode: Connected to TurnManager for shield recharging on round completion")
	else:
		push_warning("BattleStatsNode: TurnManager missing 'round_completed' signal")
func _disconnect_from_battle_events() -> void:
	if battle_event_bus and battle_event_bus.has_signal("round_completed"):
		if battle_event_bus.round_completed.is_connected(_on_round_completed):
			battle_event_bus.round_completed.disconnect(_on_round_completed)

func _disconnect_from_turn_manager() -> void:
	if turn_manager and turn_manager.has_signal("round_completed"):
		if turn_manager.round_completed.is_connected(_on_round_completed):
			turn_manager.round_completed.disconnect(_on_round_completed)
			
func _initialize_tracking() -> void:
	"""Initialize tracking of stat changes"""
	# Store initial stat values
	for stat_key in StatKeys.Key.values():
		_previous_stats[stat_key] = stats.get_final_stat(stat_key)
	
	_previous_hp = stats.current_hp
	_previous_max_hp = stats.max_hp
	_previous_shield = current_shield
	_previous_max_shield = max_shield_value
	
	# Calculate initial shield values
	_calculate_shield_values()

# ============================================================================
# BATTLE EVENT INTEGRATION
# ============================================================================

func _on_round_completed(round_number: int) -> void:
	"""Called when a round completes - recharge shields to max"""
	#print("🔋 %s: Round %d completed, recharging shields..." % [unit_id, round_number])
	
	var old_shield = current_shield
	current_shield = max_shield_value  # Fully recharge to normal max (not overcharge)
	
	if old_shield != current_shield:
		var restored = old_shield <= 0 and current_shield > 0
		shield_changed.emit(unit_id, old_shield, current_shield, max_shield_value, false, restored)
		
		# ADD THIS LINE:
		_emit_shield_change_to_battle_event_bus(old_shield, current_shield, max_shield_value, false, restored)
		
		_previous_shield = current_shield
		#print("🔋 %s: Shield recharged from %d to %d" % [unit_id, old_shield, current_shield])
# ============================================================================
# SHIELD CALCULATION AND MANAGEMENT
# ============================================================================

func _calculate_shield_values() -> void:
	"""Calculate shield values from current stats"""
	var speed = stats.get_final_stat(StatKeys.Key.SPEED)
	var ego = stats.get_final_stat(StatKeys.Key.EGO)
	
	var new_max_shield = speed
	var new_overcharge_cap = speed + ego
	
	# Only update if values changed
	if new_max_shield != max_shield_value or new_overcharge_cap != overcharge_cap:
		var old_max = max_shield_value
		max_shield_value = new_max_shield
		overcharge_cap = new_overcharge_cap
		
		# Adjust current shield if max changed
		if max_shield_value != old_max:
			# If shield was at full, keep it at full
			if current_shield == old_max:
				current_shield = max_shield_value
			# If shield exceeds new max (but not overcharged), cap it
			elif current_shield > max_shield_value and current_shield <= old_max:
				current_shield = max_shield_value
			# If overcharged, respect the new overcharge cap
			elif current_shield > overcharge_cap:
				current_shield = overcharge_cap
		
		print("🛡️ %s: Shield values updated - Max: %d, Overcharge Cap: %d, Current: %d" % 
			[unit_id, max_shield_value, overcharge_cap, current_shield])

func modify_shield(amount: int) -> Dictionary:
	"""Modify shield and emit to both local listeners AND BattleEventBus for visuals"""
	if max_shield_value <= 0:
		return {
			"old_shield": 0,
			"new_shield": 0,
			"max_shield": 0,
			"overcharge_cap": 0,
			"change": 0,
			"shield_broken": false,
			"shield_restored": false,
			"overcharged": false
		}
	
	var old_shield = current_shield
	
	# Apply change with overcharge cap
	current_shield = clamp(current_shield + amount, 0, overcharge_cap)
	var actual_change = current_shield - old_shield
	
	var result = {
		"old_shield": old_shield,
		"new_shield": current_shield,
		"max_shield": max_shield_value,
		"overcharge_cap": overcharge_cap,
		"change": actual_change,
		"shield_broken": old_shield > 0 and current_shield <= 0,
		"shield_restored": old_shield <= 0 and current_shield > 0,
		"overcharged": current_shield > max_shield_value
	}
	
	# Emit signal if shield changed
	if actual_change != 0:
		# LOCAL signal for BattleRegistry and direct listeners
		shield_changed.emit(unit_id, old_shield, current_shield, max_shield_value, result.shield_broken, result.shield_restored)
		
		# EMIT TO BATTLE EVENT BUS for visual updates
		_emit_shield_change_to_battle_event_bus(old_shield, current_shield, max_shield_value, result.shield_broken, result.shield_restored)
		
		_previous_shield = current_shield
	
	return result


func take_damage_with_shield_from_attacker(damage_amount: int, attacker_id: String, damage_context: Dictionary) -> Dictionary:
	"""Take damage, applying to shield first, then HP - with attacker tracking for defeat signals"""
	var result = {
		"total_damage": damage_amount,
		"shield_damage": 0,
		"hp_damage": 0,
		"shield_broken": false,
		"died": false,
		"overcharge_lost": current_shield > max_shield_value
	}
	
	if damage_amount <= 0:
		return result
	
	var remaining_damage = damage_amount
	
	# Apply to shield first
	if current_shield > 0:
		var shield_damage = min(remaining_damage, current_shield)
		var shield_result = modify_shield(-shield_damage)
		result.shield_damage = shield_damage
		result.shield_broken = shield_result.shield_broken
		remaining_damage -= shield_damage
	
	# Apply remaining damage to HP
	if remaining_damage > 0:
		var hp_result = modify_hp(-remaining_damage)
		result.hp_damage = remaining_damage
		result.died = hp_result.died
	
	# Handle unit defeat - emit unit_defeated signal with full context
	if result.died:
		print("💀 BattleStatsNode: %s defeated by %s - emitting unit_defeated signal" % [unit_id, attacker_id])
		
		# Create comprehensive damage result for the defeat signal
		var defeat_damage_result = {
			"damage": damage_amount,
			"type": damage_context.get("damage_type", "damage"),
			"damage_category": damage_context.get("damage_category", "physical"),
			"critical": damage_context.get("critical", false),
			"attacker": attacker_id,
			"target": unit_id,
			"success": true,
			"ability": damage_context.get("ability", ""),
			"total_damage": result.total_damage,
			"shield_damage": result.shield_damage,
			"hp_damage": result.hp_damage,
			"shield_broken": result.shield_broken,
			"calculation_details": damage_context.get("calculation_details", {})
		}
		
		# Emit unit_defeated signal for systems like BattleExpProcessor
		unit_defeated.emit(unit_id, attacker_id, defeat_damage_result)
	
	return result
func overcharge_shield(amount: int) -> Dictionary:
	"""Add shield that can exceed normal max (up to overcharge cap)"""
	return modify_shield(amount)

func get_shield_percentage() -> float:
	"""Get shield as percentage of max shield (0.0 to 1.0)"""
	if max_shield_value <= 0:
		return 0.0
	return float(current_shield) / float(max_shield_value)

func get_overcharge_percentage() -> float:
	"""Get overcharge as percentage of overcharge capacity (0.0 to 1.0)"""
	if overcharge_cap <= max_shield_value:
		return 0.0
	
	var overcharge_amount = max(0, current_shield - max_shield_value)
	var overcharge_capacity = overcharge_cap - max_shield_value
	
	return float(overcharge_amount) / float(overcharge_capacity)

func is_shield_overcharged() -> bool:
	"""Check if shield is currently overcharged"""
	return current_shield > max_shield_value

func can_overcharge() -> bool:
	"""Check if shield can be overcharged further"""
	return current_shield < overcharge_cap

func has_shield() -> bool:
	"""Check if unit currently has shield"""
	return current_shield > 0

func can_have_shield() -> bool:
	"""Check if unit can have shields"""
	return max_shield_value > 0

# ============================================================================
# WRAPPER INTERFACE - DELEGATES TO LOGIC COMPONENT
# ============================================================================

func initialize_from_template(template_data: Dictionary) -> void:
	stats.initialize_from_template(template_data)
	_initialize_tracking()  # Reset tracking after initialization

func add_modifier(mod: StatModifier) -> bool:
	"""Add modifier and emit signals"""
	var success = stats.add_modifier(mod)
	if success:
		modifier_added.emit(unit_id, mod)
		_check_and_emit_stat_changes()
	return success

func add_modifiers(mods: Array[StatModifier]) -> bool:
	"""Add multiple modifiers and emit signals"""
	var success = stats.add_modifiers(mods)
	if success:
		for mod in mods:
			modifier_added.emit(unit_id, mod)
		_check_and_emit_stat_changes()
	return success

func remove_modifier(mod: StatModifier) -> bool:
	"""Remove modifier and emit signals"""
	var success = stats.remove_modifier(mod)
	if success:
		modifier_removed.emit(unit_id, mod)
		_check_and_emit_stat_changes()
	return success

func clear_modifiers_from_source(source_id: String) -> Array[StatModifier]:
	"""Clear modifiers from source and emit signals"""
	var removed = stats.clear_modifiers_from_source(source_id)
	for mod in removed:
		modifier_removed.emit(unit_id, mod)
	if not removed.is_empty():
		_check_and_emit_stat_changes()
	return removed

func tick_modifiers_turn() -> Array[StatModifier]:
	"""Tick modifiers and emit signals for expired ones"""
	var expired = stats.tick_modifiers_turn()
	for mod in expired:
		modifier_removed.emit(unit_id, mod)
	if not expired.is_empty():
		_check_and_emit_stat_changes()
	return expired

func modify_hp(amount: int) -> Dictionary:
	"""Modify HP and emit to both local listeners AND BattleEventBus for visuals"""
	var result = stats.modify_hp(amount)
	if result.change != 0:
		# LOCAL signal for BattleRegistry and direct listeners
		hp_changed.emit(unit_id, result.old_hp, result.new_hp, result.max_hp, result.died, result.revived)
		
		# EMIT TO BATTLE EVENT BUS for visual updates
		_emit_hp_change_to_battle_event_bus(result.old_hp, result.new_hp, result.max_hp, result.died, result.revived)
		
		_previous_hp = result.new_hp
	return result

# Add stat change emission too
func _check_and_emit_stat_changes() -> void:
	"""Check for stat changes and emit to both local listeners AND BattleEventBus"""
	var any_changes = false
	
	# Check regular stats
	for stat_key in StatKeys.Key.values():
		var current_val = stats.get_final_stat(stat_key)
		var old_val = _previous_stats.get(stat_key, current_val)
		
		if old_val != current_val:
			# LOCAL signal
			stat_changed.emit(unit_id, stat_key, old_val, current_val)
			
			# EMIT TO BATTLE EVENT BUS for visual updates
			_emit_stat_change_to_battle_event_bus(stat_key, old_val, current_val)
			
			_previous_stats[stat_key] = current_val
			any_changes = true
	
	# Check HP changes (max HP might change due to stat changes)
	var current_max_hp = stats.max_hp
	if current_max_hp != _previous_max_hp:
		# Max HP changed, emit HP change signal
		hp_changed.emit(unit_id, _previous_hp, stats.current_hp, current_max_hp, false, false)
		
		# EMIT TO BATTLE EVENT BUS for visual updates
		_emit_hp_change_to_battle_event_bus(_previous_hp, stats.current_hp, current_max_hp, false, false)
		
		_previous_hp = stats.current_hp
		_previous_max_hp = current_max_hp
		any_changes = true
	
	# Check if shield values need recalculation (speed or ego changed)
	if any_changes:
		_calculate_shield_values()
	
	# Check shield changes
	if current_shield != _previous_shield or max_shield_value != _previous_max_shield:
		shield_changed.emit(unit_id, _previous_shield, current_shield, max_shield_value, false, false)
		
		# EMIT TO BATTLE EVENT BUS for visual updates
		_emit_shield_change_to_battle_event_bus(_previous_shield, current_shield, max_shield_value, false, false)
		
		_previous_shield = current_shield
		_previous_max_shield = max_shield_value

func add_experience(amount: int) -> Dictionary:
	"""Add experience and emit level up signal if applicable"""
	var result = stats.add_experience(amount)
	if result.leveled_up:
		level_up.emit(unit_id, result.old_level, result.new_level, result.get("hp_gained", 0))
		# Stats may have changed due to level up
		_check_and_emit_stat_changes()
		# HP tracking needs update after level up
		_previous_hp = stats.current_hp
		_previous_max_hp = stats.max_hp
	return result

func on_equipment_changed(equipment_mods: Array[StatModifier]) -> Array[StatModifier]:
	"""Handle equipment changes and emit appropriate signals"""
	var old_mods = stats.on_equipment_changed(equipment_mods)
	
	# Emit removal signals for old modifiers
	for mod in old_mods:
		modifier_removed.emit(unit_id, mod)
	
	# Emit addition signals for new modifiers
	for mod in equipment_mods:
		modifier_added.emit(unit_id, mod)
	
	# Check for stat changes
	_check_and_emit_stat_changes()
	return old_mods

# ============================================================================
# PASS-THROUGH GETTERS (NO LOGIC)
# ============================================================================

func get_final_stat(stat_key: int) -> int:
	return stats.get_final_stat(stat_key)

func get_derived_stat(stat_name: String) -> float:
	return stats.get_derived_stat(stat_name)

func get_combat_stats() -> Dictionary:
	var base_stats = stats.get_combat_stats()
	# Add shield information
	base_stats["current_shield"] = current_shield
	base_stats["max_shield"] = max_shield_value
	base_stats["overcharge_cap"] = overcharge_cap
	base_stats["shield_overcharged"] = is_shield_overcharged()
	return base_stats

func get_damage_stats() -> Array[int]:
	return stats.get_damage_stats()

func get_defense_stats() -> Array[int]:
	var base_defense = stats.get_defense_stats()
	# Add shield as defensive resource
	base_defense.append(current_shield)
	return base_defense

func get_stat_breakdown(stat_key: int) -> Dictionary:
	return stats.get_stat_breakdown(stat_key)

func get_all_modifiers() -> Array[StatModifier]:
	return stats.get_all_modifiers()

func get_modifiers_by_source(source_id: String) -> Array[StatModifier]:
	return stats.get_modifiers_by_source(source_id)

func debug_info() -> String:
	return stats.debug_info() + " Shield:%d/%d(cap:%d)" % [current_shield, max_shield_value, overcharge_cap]

# ============================================================================
# SIGNAL HELPERS
# ============================================================================

func force_emit_all_stats() -> void:
	"""Force emit all current stat values (useful for initialization)"""
	for stat_key in StatKeys.Key.values():
		var current_val = stats.get_final_stat(stat_key)
		stat_changed.emit(unit_id, stat_key, 0, current_val)
		_previous_stats[stat_key] = current_val
	
	# Emit current HP state
	hp_changed.emit(unit_id, 0, stats.current_hp, stats.max_hp, false, false)
	_previous_hp = stats.current_hp
	_previous_max_hp = stats.max_hp
	
	# Emit current shield state
	shield_changed.emit(unit_id, 0, current_shield, max_shield_value, false, false)
	_previous_shield = current_shield
	_previous_max_shield = max_shield_value

func reset_tracking() -> void:
	"""Reset change tracking (useful after major changes)"""
	_initialize_tracking()

# ============================================================================
# TURN SYSTEM INTEGRATION
# ============================================================================

func _connect_to_turn_system() -> void:
	"""Override this to connect to your turn system"""
	# Example implementations:
	
	# Option 1: Connect to a global battle manager
	# if BattleManager and BattleManager.has_signal("turn_ended"):
	#     BattleManager.turn_ended.connect(_on_turn_ended)
	
	# Option 2: Connect to a parent battle scene
	# var battle_scene = get_parent()
	# if battle_scene and battle_scene.has_signal("turn_ended"):
	#     battle_scene.turn_ended.connect(_on_turn_ended)
	
	# Option 3: Use a group call system
	# add_to_group("turn_listeners")
	
	# For now, print a warning if auto_tick is enabled but no connection made
	if auto_tick_modifiers:
		push_warning("BattleStatsNode: auto_tick_modifiers is enabled but _connect_to_turn_system() not implemented")

func _on_turn_ended() -> void:
	"""Called when a turn ends - ticks modifiers"""
	if auto_tick_modifiers:
		tick_modifiers_turn()

func manual_turn_tick() -> Array[StatModifier]:
	"""Manually tick turn-based modifiers (alternative to auto-tick)"""
	return tick_modifiers_turn()

# ============================================================================
# UTILITY METHODS
# ============================================================================

func validate_state() -> bool:
	"""Validate the current state (useful for debugging)"""
	var base_valid = stats._validate_state()
	
	# Validate shield state
	if current_shield < 0:
		push_error("Invalid shield state: current_shield (%d) < 0" % current_shield)
		return false
	
	if current_shield > overcharge_cap:
		push_error("Invalid shield state: current_shield (%d) > overcharge_cap (%d)" % [current_shield, overcharge_cap])
		return false
	
	if max_shield_value < 0:
		push_error("Invalid shield state: max_shield (%d) < 0" % max_shield_value)
		return false
	
	if overcharge_cap < max_shield_value:
		push_error("Invalid shield state: overcharge_cap (%d) < max_shield (%d)" % [overcharge_cap, max_shield_value])
		return false
	
	return base_valid

func get_change_summary() -> Dictionary:
	"""Get a summary of what has changed since last check"""
	var stat_changes = {}
	for stat_key in StatKeys.Key.values():
		var current_val = stats.get_final_stat(stat_key)
		var old_val = _previous_stats.get(stat_key, current_val)
		if old_val != current_val:
			stat_changes[StatKeys.key_to_name(stat_key)] = {
				"old": old_val,
				"new": current_val,
				"change": current_val - old_val
			}
	
	# Check HP changes
	var hp_changes = {}
	if stats.current_hp != _previous_hp:
		hp_changes["current"] = {
			"old": _previous_hp,
			"new": stats.current_hp,
			"change": stats.current_hp - _previous_hp
		}
	
	if stats.max_hp != _previous_max_hp:
		hp_changes["max"] = {
			"old": _previous_max_hp,
			"new": stats.max_hp,
			"change": stats.max_hp - _previous_max_hp
		}
	
	# Check shield changes
	var shield_changes = {}
	if current_shield != _previous_shield:
		shield_changes["current"] = {
			"old": _previous_shield,
			"new": current_shield,
			"change": current_shield - _previous_shield
		}
	
	if max_shield_value != _previous_max_shield:
		shield_changes["max"] = {
			"old": _previous_max_shield,
			"new": max_shield_value,
			"change": max_shield_value - _previous_max_shield
		}
	
	return {
		"stats": stat_changes,
		"hp": hp_changes,
		"shield": shield_changes,
		"has_changes": not stat_changes.is_empty() or not hp_changes.is_empty() or not shield_changes.is_empty()
	}

# ============================================================================
# CONVENIENCE METHODS FOR COMMON OPERATIONS
# ============================================================================

func heal(amount: int) -> Dictionary:
	"""Convenience method for healing"""
	return modify_hp(abs(amount))

func damage_unit(amount: int) -> Dictionary:  # Renamed from damage() to avoid shadowing
	"""Convenience method for damage"""
	return modify_hp(-abs(amount))

func set_hp(new_hp: int) -> Dictionary:
	"""Set HP to specific value"""
	var diff = new_hp - stats.current_hp
	return modify_hp(diff)

func set_max_hp(new_max: int) -> void:
	"""Force set max HP (bypasses normal stat calculation)"""
	var old_max = stats.max_hp
	var old_current = stats.current_hp
	
	stats.max_hp = max(1, new_max)  # Ensure at least 1 HP
	stats.current_hp = min(stats.current_hp, stats.max_hp)
	
	if old_max != stats.max_hp or old_current != stats.current_hp:
		hp_changed.emit(unit_id, old_current, stats.current_hp, stats.max_hp, false, false)
		_previous_hp = stats.current_hp
		_previous_max_hp = stats.max_hp

# Shield convenience methods
func restore_shield(amount: int) -> Dictionary:
	"""Convenience method for restoring shield"""
	return modify_shield(abs(amount))

func break_shield(amount: int) -> Dictionary:
	"""Convenience method for breaking shield"""
	return modify_shield(-abs(amount))

func set_shield(new_shield: int) -> Dictionary:
	"""Set shield to specific value (within overcharge cap)"""
	var diff = clamp(new_shield, 0, overcharge_cap) - current_shield
	return modify_shield(diff)

func full_shield_recharge() -> Dictionary:
	"""Fully recharge shield to max (not overcharge)"""
	return set_shield(max_shield_value)

# Status checks
func is_alive() -> bool:
	"""Check if unit is alive"""
	return stats.current_hp > 0

func is_at_full_hp() -> bool:
	"""Check if unit is at full HP"""
	return stats.current_hp >= stats.max_hp

func is_at_full_shield() -> bool:
	"""Check if unit is at full shield"""
	return current_shield >= max_shield_value

func get_hp_percentage() -> float:
	"""Get HP as percentage (0.0 to 1.0)"""
	if stats.max_hp <= 0:
		return 0.0
	return float(stats.current_hp) / float(stats.max_hp)

# ============================================================================
# BATTLE EVENT BUS EMISSION HELPERS
# ============================================================================

func _emit_hp_change_to_battle_event_bus(old_hp: int, new_hp: int, max_hp_value: int, died: bool, revived: bool) -> void:  # Renamed parameter
	"""Emit HP change to BattleEventBus for visual updates"""
	if not battle_event_bus:
		print("⚠️ BattleStatsNode: No BattleEventBus - HP visual update skipped for %s" % unit_id)
		return
	
	if battle_event_bus.has_method("emit_hp_change_flow"):
		battle_event_bus.emit_hp_change_flow(unit_id, old_hp, new_hp, max_hp_value, died, revived)
		#print("📡 BattleStatsNode: Emitted HP change to BattleEventBus: %s (%d->%d)" % [unit_id, old_hp, new_hp])
	elif battle_event_bus.has_signal("unit_hp_changed"):
		battle_event_bus.unit_hp_changed.emit(unit_id, old_hp, new_hp, max_hp_value, died, revived)
		#print("📡 BattleStatsNode: Emitted HP change signal to BattleEventBus: %s (%d->%d)" % [unit_id, old_hp, new_hp])
	else:
		print("❌ BattleStatsNode: BattleEventBus missing HP change methods for %s" % unit_id)

func _emit_shield_change_to_battle_event_bus(old_shield: int, new_shield: int, max_shield_param: int, broken: bool, restored: bool) -> void:  # Renamed parameter
	"""Emit shield change to BattleEventBus for visual updates"""
	if not battle_event_bus:
		#print("⚠️ BattleStatsNode: No BattleEventBus - shield visual update skipped for %s" % unit_id)
		return
	
	if battle_event_bus.has_method("emit_shield_change_flow"):
		battle_event_bus.emit_shield_change_flow(unit_id, old_shield, new_shield, max_shield_param, broken, restored)
		#print("📡 BattleStatsNode: Emitted shield change to BattleEventBus: %s (%d->%d)" % [unit_id, old_shield, new_shield])
	elif battle_event_bus.has_signal("unit_shield_changed"):
		battle_event_bus.unit_shield_changed.emit(unit_id, old_shield, new_shield, max_shield_param, broken, restored)
		#print("📡 BattleStatsNode: Emitted shield change signal to BattleEventBus: %s (%d->%d)" % [unit_id, old_shield, new_shield])
	else:
		print("❌ BattleStatsNode: BattleEventBus missing shield change methods for %s" % unit_id)

func _emit_stat_change_to_battle_event_bus(stat_key: int, old_value: int, new_value: int) -> void:
	"""Emit stat change to BattleEventBus for visual updates"""
	if not battle_event_bus:
		return  # Don't spam logs for stat changes
	
	if battle_event_bus.has_method("emit_stat_change_flow"):
		battle_event_bus.emit_stat_change_flow(unit_id, stat_key, old_value, new_value)
	elif battle_event_bus.has_signal("unit_stat_changed"):
		battle_event_bus.unit_stat_changed.emit(unit_id, stat_key, old_value, new_value)
