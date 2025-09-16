# =============================================================================
# EnemyTurnCoordinator.gd - Manages Enemy Unit Actions by Speed Order
# =============================================================================
extends Node
class_name EnemyTurnCoordinator

# =============================================================================
# DEPENDENCIES
# =============================================================================
@export var battle_registry: BattleRegistry
@export var battle_event_bus: Node  # Your BattleEventBus node
@export var ai_system: Node  # AI system that handles individual unit actions

# =============================================================================
# TURN ORDER STATE
# =============================================================================

# Current turn order (sorted by speed)
var turn_order: Array[String] = []
var current_unit_index: int = 0

# Track which units have acted this turn
var units_acted: Array[String] = []
var units_acting: Array[String] = []  # Units currently processing actions

# Current phase tracking
var current_phase: String = ""
var phase_active: bool = false

# Turn order calculation cache
var cached_turn_order: Array[String] = []
var turn_order_dirty: bool = true

# =============================================================================
# SIGNALS
# =============================================================================
signal enemy_unit_turn_started(unit_id: String, turn_index: int, total_units: int)
signal enemy_unit_turn_completed(unit_id: String)
signal all_enemy_units_acted()
signal turn_order_calculated(unit_order: Array[String])

# AI Integration signals
signal ai_action_requested(unit_id: String, context: Dictionary)
signal ai_action_completed(unit_id: String, success: bool)

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready() -> void:
	print("🤖 EnemyTurnCoordinator: Starting up...")
	_connect_to_battle_event_bus()
	_connect_to_ai_system()

func _connect_to_battle_event_bus() -> void:
	"""Connect to the BattleEventBus signals"""
	if not battle_event_bus:
		push_warning("EnemyTurnCoordinator: No BattleEventBus assigned!")
		return
	
	# Connect to phase start signal from TurnManager
	if battle_event_bus.has_signal("enemy_actions_phase_started"):
		battle_event_bus.enemy_actions_phase_started.connect(_on_enemy_actions_phase_started)
		print("🔗 Connected to enemy_actions_phase_started signal")
	
	# Connect to unit action completion
	if battle_event_bus.has_signal("unit_acted"):
		battle_event_bus.unit_acted.connect(_on_unit_acted)
		print("🔗 Connected to unit_acted signal")

func _connect_to_ai_system() -> void:
	"""Connect to AI system for action delegation"""
	if not ai_system:
		push_warning("EnemyTurnCoordinator: No AI system assigned!")
		return
	
	# Connect to AI completion signals
	if ai_system.has_signal("unit_action_completed"):
		ai_system.unit_action_completed.connect(_on_ai_unit_action_completed)
		print("🔗 Connected to AI system completion signals")

# =============================================================================
# PHASE MANAGEMENT - Entry point from TurnManager
# =============================================================================

func start_enemy_actions_phase():
	"""Handle the start of enemy actions phase - called by TurnManager signal"""
	print("🤖 EnemyTurnCoordinator: Starting enemy actions phase")
	
	# Reset for new phase
	current_phase = "action"
	phase_active = true
	units_acted.clear()
	units_acting.clear()
	current_unit_index = 0
	
	# Calculate turn order based on speed
	_calculate_turn_order()
	
	# Start processing units
	if turn_order.is_empty():
		print("⚠️ EnemyTurnCoordinator: No enemy units available - auto-completing phase")
		_complete_enemy_phase()
	else:
		print("✅ EnemyTurnCoordinator: %d enemy units ready to act in speed order: %s" % [turn_order.size(), turn_order])
		_start_next_unit_turn()

func _on_enemy_actions_phase_started():
	"""Handle signal from TurnManager via BattleEventBus"""
	start_enemy_actions_phase()

# =============================================================================
# TURN ORDER CALCULATION - Speed-based sorting
# =============================================================================

func _calculate_turn_order():
	"""Calculate turn order based on unit speed stats"""
	print("📊 EnemyTurnCoordinator: Calculating turn order by speed...")
	
	if not battle_registry:
		push_error("EnemyTurnCoordinator: No BattleRegistry available for speed calculation")
		turn_order.clear()
		return
	
	# Get all alive enemy units
	var alive_enemies = battle_registry.get_alive_enemy_units()
	print("🎯 Found %d alive enemy units: %s" % [alive_enemies.size(), alive_enemies])
	
	# Create speed data for sorting
	var unit_speed_data: Array[Dictionary] = []
	
	for unit_id in alive_enemies:
		var speed = _get_unit_speed(unit_id)
		var data = {
			"unit_id": unit_id,
			"speed": speed,
			"name": battle_registry.get_unit_display_name(unit_id)
		}
		unit_speed_data.append(data)
		print("  %s [%s]: Speed %d" % [unit_id, data.name, speed])
	
	# Sort by speed (highest first) with tiebreaker
	unit_speed_data.sort_custom(_compare_unit_speed)
	
	# Extract sorted unit IDs
	turn_order.clear()
	for data in unit_speed_data:
		turn_order.append(data.unit_id)
	
	print("📋 EnemyTurnCoordinator: Turn order calculated: %s" % [turn_order])
	turn_order_calculated.emit(turn_order)
	turn_order_dirty = false

func _get_unit_speed(unit_id: String) -> int:
	"""Get unit's speed stat from BattleStatsNode (authoritative source)"""
	if not battle_registry:
		push_warning("EnemyTurnCoordinator: No BattleRegistry available for speed calculation")
		return 0
	
	# Get BattleStatsNode from registry - this is the authoritative source
	var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
	if not battle_stats_node:
		push_warning("EnemyTurnCoordinator: No BattleStatsNode for unit %s" % unit_id)
		return 0
	
	if not battle_stats_node.stats:
		push_warning("EnemyTurnCoordinator: BattleStatsNode for %s has no stats component" % unit_id)
		return 0
	
	# Get speed from the battle stats node (includes all modifiers, buffs, etc.)
	return battle_stats_node.stats.get_final_stat(StatKeys.Key.SPEED)

func _compare_unit_speed(a: Dictionary, b: Dictionary) -> bool:
	"""Custom comparison for speed sorting (highest speed first)"""
	# Primary: Sort by speed (descending)
	if a.speed != b.speed:
		return a.speed > b.speed
	
	# Tiebreaker: Sort by unit_id (ascending for consistency)
	return a.unit_id < b.unit_id

func invalidate_turn_order():
	"""Mark turn order as needing recalculation (e.g., after speed buffs/debuffs)"""
	turn_order_dirty = true
	print("🔄 EnemyTurnCoordinator: Turn order marked for recalculation")

# =============================================================================
# UNIT TURN PROCESSING - Sequential execution by speed order
# =============================================================================

func _start_next_unit_turn():
	"""Start the next unit's turn in speed order"""
	if not phase_active:
		return
	
	# Check if all units have acted
	if current_unit_index >= turn_order.size():
		print("✅ EnemyTurnCoordinator: All units have had their turns")
		_complete_enemy_phase()
		return
	
	# Get current unit
	var unit_id = turn_order[current_unit_index]
	
	# Validate unit is still actionable
	if not _is_unit_actionable(unit_id):
		print("⚠️ EnemyTurnCoordinator: Unit %s no longer actionable, skipping" % unit_id)
		_skip_current_unit()
		return
	
	# Start unit's turn
	print("🎯 EnemyTurnCoordinator: Starting turn for unit %s (%d/%d)" % [unit_id, current_unit_index + 1, turn_order.size()])
	
	units_acting.append(unit_id)
	enemy_unit_turn_started.emit(unit_id, current_unit_index, turn_order.size())
	
	# Delegate to AI system
	_request_ai_action(unit_id)

func _skip_current_unit():
	"""Skip the current unit and move to next"""
	var unit_id = turn_order[current_unit_index]
	print("⏭️ EnemyTurnCoordinator: Skipping unit %s" % unit_id)
	
	current_unit_index += 1
	_start_next_unit_turn()

func _complete_current_unit():
	"""Complete the current unit's turn and move to next"""
	if current_unit_index >= turn_order.size():
		return
	
	var unit_id = turn_order[current_unit_index]
	print("✅ EnemyTurnCoordinator: Completed turn for unit %s" % unit_id)
	
	# Mark unit as acted
	if not units_acted.has(unit_id):
		units_acted.append(unit_id)
	
	units_acting.erase(unit_id)
	enemy_unit_turn_completed.emit(unit_id)
	
	# Move to next unit
	current_unit_index += 1
	_start_next_unit_turn()

func _complete_enemy_phase():
	"""Complete the entire enemy actions phase"""
	print("🏁 EnemyTurnCoordinator: Enemy actions phase completed")
	
	phase_active = false
	current_phase = ""
	
	# Signal completion to TurnManager
	if battle_event_bus and battle_event_bus.has_signal("enemy_actions_completed"):
		battle_event_bus.enemy_actions_completed.emit()
	
	all_enemy_units_acted.emit()

# =============================================================================
# AI SYSTEM INTEGRATION
# =============================================================================

func _request_ai_action(unit_id: String):
	"""Request AI system to handle unit's action"""
	if not ai_system:
		push_warning("EnemyTurnCoordinator: No AI system available for unit %s" % unit_id)
		_complete_current_unit()
		return
	
	# Prepare context for AI
	var context = _build_ai_context(unit_id)
	
	print("🧠 EnemyTurnCoordinator: Requesting AI action for unit %s" % unit_id)
	ai_action_requested.emit(unit_id, context)
	
	# Delegate to AI system
	if ai_system.has_method("process_unit_turn"):
		ai_system.process_unit_turn(unit_id, context)
	elif ai_system.has_method("handle_unit_action"):
		ai_system.handle_unit_action(unit_id, context)
	else:
		push_warning("EnemyTurnCoordinator: AI system missing expected methods")
		_complete_current_unit()

func _build_ai_context(unit_id: String) -> Dictionary:
	"""Build context information for AI decision making"""
	var context = {
		"unit_id": unit_id,
		"turn_index": current_unit_index,
		"total_units": turn_order.size(),
		"phase": current_phase,
		"turn_order": turn_order.duplicate(),
		"units_acted": units_acted.duplicate(),
		"remaining_units": turn_order.slice(current_unit_index + 1)
	}
	
	# Add unit stats if available
	if battle_registry:
		var stats_comp = battle_registry.get_unit_component(unit_id, "stats")
		if stats_comp:
			context["unit_stats"] = {
				"current_hp": battle_registry.get_unit_current_hp(unit_id),
				"speed": _get_unit_speed(unit_id)
			}
		
		context["unit_position"] = battle_registry.get_unit_tile_position(unit_id)
		context["unit_name"] = battle_registry.get_unit_display_name(unit_id)
	
	return context

func _on_ai_unit_action_completed(unit_id: String, success: bool):
	"""Handle AI action completion"""
	print("🧠 EnemyTurnCoordinator: AI completed action for unit %s (success: %s)" % [unit_id, success])
	
	ai_action_completed.emit(unit_id, success)
	
	# Complete unit's turn regardless of success
	if units_acting.has(unit_id):
		_complete_current_unit()

# =============================================================================
# UNIT VALIDATION
# =============================================================================

func _is_unit_actionable(unit_id: String) -> bool:
	"""Check if a unit can still take actions"""
	if not battle_registry:
		return false
	
	# Must be an enemy unit
	if not battle_registry.is_enemy_unit(unit_id):
		return false
	
	# Must be alive
	if not battle_registry.is_unit_alive(unit_id):
		return false
	
	# Must not have already acted this turn
	if units_acted.has(unit_id):
		return false
	
	# Check for status effects that prevent action (if status system exists)
	var status_comp = battle_registry.get_unit_component(unit_id, "status")
	if status_comp and status_comp.has_method("can_take_actions"):
		if not status_comp.can_take_actions():
			return false
	
	return true

# =============================================================================
# EVENT HANDLERS
# =============================================================================

func _on_unit_acted(unit_id: String, action_id: String, phase: String):
	"""Handle unit_acted signal from BattleEventBus"""
	# Only track enemy units in our phase
	if phase != current_phase or not battle_registry.is_enemy_unit(unit_id):
		return
	
	print("📝 EnemyTurnCoordinator: Unit %s performed %s" % [unit_id, action_id])
	
	# This is handled by AI completion, but can be backup
	if not units_acted.has(unit_id):
		units_acted.append(unit_id)

# =============================================================================
# MANUAL CONTROL & UTILITIES
# =============================================================================

func force_complete_current_unit(reason: String = "manual"):
	"""Manually complete current unit's turn"""
	if current_unit_index < turn_order.size():
		var unit_id = turn_order[current_unit_index]
		print("🛑 EnemyTurnCoordinator: Force completing unit %s (%s)" % [unit_id, reason])
		_complete_current_unit()

func force_complete_phase(reason: String = "manual"):
	"""Manually complete entire enemy phase"""
	print("🛑 EnemyTurnCoordinator: Force completing enemy phase (%s)" % reason)
	_complete_enemy_phase()

func skip_to_unit(target_unit_id: String) -> bool:
	"""Skip to a specific unit in turn order"""
	var target_index = turn_order.find(target_unit_id)
	if target_index == -1:
		print("❌ EnemyTurnCoordinator: Unit %s not found in turn order" % target_unit_id)
		return false
	
	print("⏭️ EnemyTurnCoordinator: Skipping to unit %s (index %d)" % [target_unit_id, target_index])
	current_unit_index = target_index
	_start_next_unit_turn()
	return true

# =============================================================================
# QUERY METHODS
# =============================================================================

func get_current_unit() -> String:
	"""Get the unit currently taking their turn"""
	if current_unit_index < turn_order.size():
		return turn_order[current_unit_index]
	return ""

func get_remaining_units() -> Array[String]:
	"""Get units that haven't acted yet"""
	if current_unit_index >= turn_order.size():
		return []
	return turn_order.slice(current_unit_index)

func get_next_unit() -> String:
	"""Get the next unit in turn order"""
	var next_index = current_unit_index + 1
	if next_index < turn_order.size():
		return turn_order[next_index]
	return ""

func get_turn_progress() -> Dictionary:
	"""Get current turn progress information"""
	return {
		"total_units": turn_order.size(),
		"current_index": current_unit_index,
		"units_completed": units_acted.size(),
		"units_remaining": get_remaining_units().size(),
		"current_unit": get_current_unit(),
		"next_unit": get_next_unit(),
		"turn_order": turn_order.duplicate(),
		"units_acted": units_acted.duplicate(),
		"units_acting": units_acting.duplicate()
	}

# =============================================================================
# DEBUG METHODS
# =============================================================================

func debug_turn_state():
	"""Print current turn state for debugging"""
	print("=== ENEMY TURN COORDINATOR DEBUG ===")
	print("Phase Active: %s | Current Phase: %s" % [phase_active, current_phase])
	
	var progress = get_turn_progress()
	print("Turn Progress: %d/%d units completed" % [progress.units_completed, progress.total_units])
	print("Current Unit: %s (index %d)" % [progress.current_unit, progress.current_index])
	print("Next Unit: %s" % progress.next_unit)
	
	print("Turn Order: %s" % turn_order)
	print("Units Acted: %s" % units_acted)
	print("Units Acting: %s" % units_acting)
	print("Remaining: %s" % get_remaining_units())
	
	if battle_registry:
		var alive_enemies = battle_registry.get_alive_enemy_units()
		print("Alive Enemies: %s (%d)" % [alive_enemies, alive_enemies.size()])
	
	print("====================================")

func debug_speed_calculation():
	"""Debug speed calculation for all enemy units"""
	print("=== ENEMY SPEED DEBUG ===")
	
	if not battle_registry:
		print("No BattleRegistry available")
		return
	
	var alive_enemies = battle_registry.get_alive_enemy_units()
	print("Alive Enemy Units: %s" % alive_enemies)
	
	for unit_id in alive_enemies:
		var speed = _get_unit_speed(unit_id)
		var name = battle_registry.get_unit_display_name(unit_id)
		var hp = battle_registry.get_unit_current_hp(unit_id)
		print("  %s [%s]: Speed %d, HP %d" % [unit_id, name, speed, hp])
	
	print("Current Turn Order: %s" % turn_order)
	print("========================")
