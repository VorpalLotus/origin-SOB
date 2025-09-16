# ============================================================================
# SIMPLE VICTORY MANAGER - Condition Checker Only
# ============================================================================
# Role: Check victory conditions and signal results to autoloaded event bus
# Responsibility: ONLY declares victory/defeat - does NOT handle consequences
# ============================================================================

extends Node
class_name VictoryManager

# ============================================================================
# VICTORY CONDITION TOGGLES - Simple boolean flags
# ============================================================================
@export_group("Victory Conditions")
@export var defeat_all_enemies: bool = true
@export var reach_objective_tile: bool = false
@export var turn_limit_victory: bool = false

@export_group("Objective Tile Settings")
@export var objective_tile: Vector2i = Vector2i(0, 0)

@export_group("Turn Limit Settings") 
@export var max_turns: int = 20

@export_group("Dependencies")
@export var battle_registry: BattleRegistry
@export var tile_manager: TileManager
@export var turn_manager: TurnManager

# ============================================================================
# STATE
# ============================================================================
var checking_active: bool = false

# ============================================================================
# LIFECYCLE
# ============================================================================
func awaken() -> void:
	"""Called by CombatSystem to start victory checking"""
	if not _validate_dependencies():
		print("❌ VictoryManager: Missing dependencies")
		return
	
	_connect_to_events()
	checking_active = true
	print("🏆 VictoryManager: Started checking conditions")

func sleep() -> void:
	"""Called by CombatSystem to stop checking"""
	checking_active = false
	print("🏆 VictoryManager: Stopped checking")

func _validate_dependencies() -> bool:
	"""Check required dependencies"""
	var missing = []
	if not battle_registry: missing.append("BattleRegistry")
	if not turn_manager: missing.append("TurnManager") 
	if reach_objective_tile and not tile_manager: missing.append("TileManager")
	
	if missing.size() > 0:
		print("❌ VictoryManager missing: %s" % ", ".join(missing))
		return false
	
	return true

func _connect_to_events() -> void:
	"""Connect to turn events for checking"""
	if turn_manager and turn_manager.has_signal("turn_started"):
		if not turn_manager.turn_started.is_connected(_on_turn_started):
			turn_manager.turn_started.connect(_on_turn_started)
			print("✅ VictoryManager: Connected to turn events")

# ============================================================================
# VICTORY CHECKING - Simple and Direct
# ============================================================================
func _on_turn_started(turn_number: int) -> void:
	"""Check all victory conditions each turn"""
	if not checking_active:
		return
	
	# Always check for player defeat first
	if _check_player_defeat():
		return  # Battle ended in defeat
	
	# Check enabled victory conditions
	if defeat_all_enemies and _check_defeat_all_enemies():
		return  # Victory achieved
	
	if reach_objective_tile and _check_objective_tile():
		return  # Victory achieved
	
	if turn_limit_victory and _check_turn_limit(turn_number):
		return  # Victory or defeat by turn limit

func _check_player_defeat() -> bool:
	"""Check if all player units are dead"""
	var alive_players = battle_registry.get_alive_player_units()
	
	if alive_players.is_empty():
		print("💀 VictoryManager: All players defeated")
		EventBus.defeat.emit("all_players_dead")
		checking_active = false
		return true
	
	return false

func _check_defeat_all_enemies() -> bool:
	"""Check if all enemy units are dead"""
	var alive_enemies = battle_registry.get_alive_enemy_units()
	
	if alive_enemies.is_empty():
		print("🏆 VictoryManager: All enemies defeated")
		EventBus.victory.emit("all_enemies_defeated")
		checking_active = false
		return true
	
	return false

func _check_objective_tile() -> bool:
	"""Check if any player unit is on objective tile"""
	if not tile_manager:
		return false
	
	var player_units = battle_registry.get_alive_player_units()
	
	for unit_id in player_units:
		var footprint = tile_manager.get_unit_footprint(unit_id)
		if objective_tile in footprint:
			print("🎯 VictoryManager: Player unit %s reached objective tile %s" % [unit_id, objective_tile])
			EventBus.victory.emit("objective_reached")
			checking_active = false
			return true
	
	return false

func _check_turn_limit(turn_number: int) -> bool:
	"""Check turn limit victory/defeat"""
	if turn_number < max_turns:
		return false
	
	var alive_players = battle_registry.get_alive_player_units().size()
	var alive_enemies = battle_registry.get_alive_enemy_units().size()
	
	if alive_players > alive_enemies:
		print("⏰ VictoryManager: Turn limit reached - players win (%d vs %d)" % [alive_players, alive_enemies])
		EventBus.victory.emit("turn_limit_victory")
	elif alive_enemies > alive_players:
		print("⏰ VictoryManager: Turn limit reached - enemies win (%d vs %d)" % [alive_enemies, alive_players])
		EventBus.defeat.emit("turn_limit_defeat")
	else:
		print("⏰ VictoryManager: Turn limit reached - draw (%d vs %d)" % [alive_players, alive_enemies])
		EventBus.victory.emit("turn_limit_draw")
	
	checking_active = false
	return true

# ============================================================================
# DEBUG INFO
# ============================================================================
func get_active_conditions() -> Array[String]:
	"""Get list of active victory conditions for UI"""
	var conditions: Array[String] = []
	
	if defeat_all_enemies:
		conditions.append("Defeat all enemies")
	
	if reach_objective_tile:
		conditions.append("Reach objective tile %s" % objective_tile)
	
	if turn_limit_victory:
		conditions.append("Survive %d turns" % max_turns)
	
	return conditions

func debug_status() -> void:
	"""Print current victory status"""
	print("=== VICTORY CONDITIONS ===")
	print("Active: %s" % checking_active)
	
	var conditions = get_active_conditions()
	for condition in conditions:
		print("  - %s" % condition)
	
	if battle_registry:
		print("Players alive: %d" % battle_registry.get_alive_player_units().size())
		print("Enemies alive: %d" % battle_registry.get_alive_enemy_units().size())
	
	if turn_manager:
		print("Current turn: %d" % turn_manager.get_current_turn())
	
	print("==========================")
