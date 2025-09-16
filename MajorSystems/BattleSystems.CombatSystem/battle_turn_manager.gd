# ============================================================================
# TURN MANAGER - Clean Single Effects Phase Version
# ============================================================================
# Handles turn flow with direct connections, no legacy cruft
# Uses unified effects phase that processes all units

extends Node
class_name TurnManager

enum TurnPhase {
	INACTIVE,
	TURN_START,
	EFFECTS_PHASE,      # Single unified phase for all units
	PLAYER_ACTIONS,     # Players act
	ENEMY_ACTIONS,      # Enemies act  
	TURN_END
}

# ============================================================================
# SIGNALS
# ============================================================================
signal turn_started(turn_number: int)
signal turn_ended(turn_number: int)
signal phase_started(phase: TurnPhase, faction: String)
signal phase_ended(phase: TurnPhase, faction: String)
signal round_completed(round_number: int)
# Phase-specific signals
signal player_turn_started()
signal player_turn_ended()
signal enemy_turn_started()
signal enemy_turn_ended()
signal effects_phase_started()
signal effects_phase_ended()

# ============================================================================
# SCENE DEPENDENCIES - All assigned in scene/editor
# ============================================================================
@export var player_turn_coordinator: PlayerTurnCoordinator
@export var enemy_turn_coordinator: EnemyTurnCoordinator
@export var battle_events: BattleEventBus
@export var effects_manager: EffectsManager

# ============================================================================
# STATE
# ============================================================================
var current_phase: TurnPhase = TurnPhase.INACTIVE
var current_turn: int = 0
var turn_active: bool = false
var current_faction: String = ""
var _awakened: bool = false

# ============================================================================
# LIFECYCLE
# ============================================================================
func _ready():
	# Add to group so BattleStatsNodes can find us
	add_to_group("turn_manager")
	print("🎯 TurnManager: Ready - waiting for awakening")

func awaken():
	"""Called by CombatSystem to prepare turn management"""
	if _awakened:
		print("⚠️ TurnManager: Already awakened")
		return
	
	print("🎯 TurnManager: Awakening - preparing for combat...")
	
	if not _validate_dependencies():
		print("❌ TurnManager: Missing required dependencies")
		return
	
	_setup_connections()
	_awakened = true
	
	print("✅ TurnManager: Awakened and ready")

func sleep():
	"""Called by CombatSystem to stop turn management"""
	print("💤 TurnManager: Going to sleep...")
	end_turn_system()
	_awakened = false

func _validate_dependencies() -> bool:
	"""Validate required scene dependencies"""
	print("🔍 TurnManager dependencies:")
	print("  BattleEventBus: %s" % ("✓" if battle_events else "✗"))
	print("  EffectsManager: %s" % ("✓" if effects_manager else "✗"))
	print("  PlayerTurnCoordinator: %s" % ("✓" if player_turn_coordinator else "✗"))
	print("  EnemyTurnCoordinator: %s" % ("✓" if enemy_turn_coordinator else "✗"))
	
	if not player_turn_coordinator:
		print("❌ TurnManager: PlayerTurnCoordinator is required!")
		return false
	
	return true

func _setup_connections():
	"""Setup all direct connections"""
	# Connect to player coordinator
	if player_turn_coordinator and player_turn_coordinator.has_signal("all_units_acted"):
		if not player_turn_coordinator.all_units_acted.is_connected(_on_all_player_units_acted):
			player_turn_coordinator.all_units_acted.connect(_on_all_player_units_acted)
			print("✅ TurnManager: Connected to PlayerTurnCoordinator")
	
	# Connect to enemy coordinator
	if enemy_turn_coordinator and enemy_turn_coordinator.has_signal("all_enemy_units_acted"):
		if not enemy_turn_coordinator.all_enemy_units_acted.is_connected(_on_all_enemy_units_acted):
			enemy_turn_coordinator.all_enemy_units_acted.connect(_on_all_enemy_units_acted)
			print("✅ TurnManager: Connected to EnemyTurnCoordinator")
	else:
		print("⚠️ TurnManager: No EnemyTurnCoordinator - will use fallback timing")
	
	# Connect to battle end events
	if battle_events and battle_events.has_signal("battle_ended"):
		if not battle_events.battle_ended.is_connected(_on_battle_ended):
			battle_events.battle_ended.connect(_on_battle_ended)
			print("✅ TurnManager: Connected to battle end events")

# ============================================================================
# TURN SYSTEM
# ============================================================================
func start_turn_system():
	"""Start the turn system"""
	if not _awakened:
		print("❌ TurnManager: Cannot start - not awakened yet")
		return
	
	print("🎯 TurnManager: Starting turn system")
	turn_active = true
	current_turn = 1
	_start_new_turn()

func end_turn_system():
	"""Stop the turn system"""
	print("🎯 TurnManager: Stopping turn system")
	turn_active = false
	current_phase = TurnPhase.INACTIVE

func _start_new_turn():
	"""Start a new complete turn cycle"""
	if not turn_active:
		return
	
	print("🎯 TurnManager: === TURN %d START ===" % current_turn)
	current_phase = TurnPhase.TURN_START
	current_faction = ""
	
	# Reset coordinators for new turn
	if player_turn_coordinator and player_turn_coordinator.has_method("reset_turn_actions"):
		player_turn_coordinator.reset_turn_actions()
	
	if enemy_turn_coordinator and enemy_turn_coordinator.has_method("reset_turn_actions"):
		enemy_turn_coordinator.reset_turn_actions()
	
	# Emit turn start signal - THIS IS WHAT BATTLE STATS NODES LISTEN FOR
	print("📡 TurnManager: Emitting turn_started signal for turn %d" % current_turn)
	turn_started.emit(current_turn)
	
	# Advance to effects phase
	await get_tree().process_frame
	_advance_to_effects_phase()

func _advance_to_effects_phase():
	"""Single unified effects phase"""
	if not turn_active:
		return
	
	current_phase = TurnPhase.EFFECTS_PHASE
	current_faction = "all"
	
	print("🎯 TurnManager: EFFECTS PHASE - starting effects processing")
	phase_started.emit(current_phase, "all")
	effects_phase_started.emit()
	
	# Process effects and wait for completion
	if effects_manager and effects_manager.has_method("process_effects_phase"):
		effects_manager.process_effects_phase()
		await _wait_for_effects_completion()
	else:
		print("⚠️ TurnManager: No EffectsManager or missing method - skipping effects")
		await get_tree().create_timer(0.1).timeout
	
	phase_ended.emit(current_phase, "all")
	effects_phase_ended.emit()
	
	# Advance to player actions
	await get_tree().process_frame
	_advance_to_player_actions()

func _advance_to_player_actions():
	"""Start player actions phase"""
	if not turn_active:
		return
	
	current_phase = TurnPhase.PLAYER_ACTIONS
	current_faction = "player"
	
	print("🎯 TurnManager: PLAYER ACTIONS phase")
	phase_started.emit(current_phase, "player")
	player_turn_started.emit()
	
	if player_turn_coordinator and player_turn_coordinator.has_method("start_player_actions_phase"):
		player_turn_coordinator.start_player_actions_phase()

func _advance_to_enemy_actions():
	"""Start enemy actions phase"""
	if not turn_active:
		return
	
	current_phase = TurnPhase.ENEMY_ACTIONS
	current_faction = "enemy"
	
	print("🎯 TurnManager: ENEMY ACTIONS phase")
	phase_started.emit(current_phase, "enemy")
	enemy_turn_started.emit()
	
	if enemy_turn_coordinator and enemy_turn_coordinator.has_method("start_enemy_actions_phase"):
		enemy_turn_coordinator.start_enemy_actions_phase()
	else:
		# Fallback timing if no enemy coordinator
		print("⚠️ TurnManager: No enemy coordinator - using fallback timer")
		await get_tree().create_timer(2.0).timeout
		_advance_to_turn_end()

func _advance_to_turn_end():
	"""End current turn and start next"""
	if not turn_active:
		return
	
	var ending_turn = current_turn
	current_phase = TurnPhase.TURN_END
	current_faction = ""
	
	print("🎯 TurnManager: === TURN %d END ===" % ending_turn)
	phase_ended.emit(current_phase, "")
	turn_ended.emit(ending_turn)
	
	# ADD THIS LINE HERE (after turn ends, before victory check):
	round_completed.emit(ending_turn)
	
	# Check for victory conditions
	if battle_events and battle_events.has_signal("turn_ended_check_victory"):
		battle_events.turn_ended_check_victory.emit(ending_turn)
		await get_tree().create_timer(0.1).timeout
		
		if not turn_active:
			return
	
	# Start next turn
	current_turn += 1
	await get_tree().create_timer(0.5).timeout
	_start_new_turn()

# ============================================================================
# EFFECTS COMPLETION - DIRECT CONNECTION
# ============================================================================
func _wait_for_effects_completion():
	"""Wait for effects manager completion - handle race condition"""
	print("🎯 TurnManager: Waiting for effects completion...")
	
	if not effects_manager:
		print("⚠️ TurnManager: No EffectsManager - using fallback")
		await get_tree().create_timer(0.1).timeout
		return
	
	# Check if already completed (race condition protection)
	if effects_manager.has_method("is_processing_effects") and not effects_manager.is_processing_effects():
		print("✅ TurnManager: Effects already completed (no wait needed)")
		return
	
	if not effects_manager.has_signal("effects_processing_completed"):
		print("⚠️ TurnManager: No effects signal available - using fallback")
		await get_tree().create_timer(0.1).timeout
		return
	
	print("🔍 TurnManager: Awaiting direct signal from EffectsManager...")
	
	# Use one-shot connection to avoid missing the signal
	var completed = false
	var connection = func(_phase: String = ""): completed = true
	
	effects_manager.effects_processing_completed.connect(connection, CONNECT_ONE_SHOT)
	
	# Wait with timeout safety
	var timeout = 5.0
	var elapsed = 0.0
	
	while not completed and elapsed < timeout:
		await get_tree().create_timer(0.1).timeout
		elapsed += 0.1
	
	if completed:
		print("✅ TurnManager: Effects phase completed")
	else:
		print("⚠️ TurnManager: Effects timed out after %d seconds" % timeout)

# ============================================================================
# EVENT HANDLERS
# ============================================================================
func _on_battle_ended(result: Dictionary):
	"""Handle battle end"""
	print("🏁 TurnManager: Battle ended - %s" % result.get("result", "unknown"))
	end_turn_system()

func _on_all_player_units_acted():
	"""Handle all player units completing their actions"""
	if current_phase != TurnPhase.PLAYER_ACTIONS:
		return
	
	print("✅ TurnManager: All player units acted")
	phase_ended.emit(current_phase, "player")
	player_turn_ended.emit()
	await get_tree().process_frame
	_advance_to_enemy_actions()

func _on_all_enemy_units_acted():
	"""Handle all enemy units completing their actions"""
	if current_phase != TurnPhase.ENEMY_ACTIONS:
		return
	
	print("✅ TurnManager: All enemy units acted")
	phase_ended.emit(current_phase, "enemy")
	enemy_turn_ended.emit()
	await get_tree().process_frame
	_advance_to_turn_end()

# ============================================================================
# PUBLIC API
# ============================================================================
func get_current_phase() -> TurnPhase:
	"""Get current turn phase"""
	return current_phase

func get_current_turn() -> int:
	"""Get current turn number"""
	return current_turn

func get_current_faction() -> String:
	"""Get current faction (player/enemy/all)"""
	return current_faction

func is_awakened() -> bool:
	"""Check if turn manager is awakened and ready"""
	return _awakened

# ============================================================================
# PHASE CHECKING API
# ============================================================================
func is_player_turn() -> bool:
	"""Can players currently take actions?"""
	return current_phase == TurnPhase.PLAYER_ACTIONS and current_faction == "player"

func is_enemy_turn() -> bool:
	"""Can enemies currently take actions?"""
	return current_phase == TurnPhase.ENEMY_ACTIONS and current_faction == "enemy"

func is_effects_phase() -> bool:
	"""Are we currently in the effects phase?"""
	return current_phase == TurnPhase.EFFECTS_PHASE

func is_actions_phase() -> bool:
	"""Are we in any actions phase (player or enemy)?"""
	return current_phase == TurnPhase.PLAYER_ACTIONS or current_phase == TurnPhase.ENEMY_ACTIONS

func is_turn_active() -> bool:
	"""Is the turn system running?"""
	return turn_active and current_phase != TurnPhase.INACTIVE

# ============================================================================
# UNIT-SPECIFIC API
# ============================================================================
func can_unit_act(unit_id: String) -> bool:
	"""Check if a specific unit can take actions right now"""
	if not is_player_turn():
		return false
	
	if not player_turn_coordinator:
		return false
	
	return player_turn_coordinator.is_unit_actionable(unit_id)

func can_unit_move(unit_id: String) -> bool:
	"""Check if a specific unit can move right now"""
	return can_unit_act(unit_id)  # Same logic for movement

func get_selectable_units() -> Array[String]:
	"""Get units that can currently be selected/acted upon"""
	if not is_player_turn() or not player_turn_coordinator:
		return []
	
	return player_turn_coordinator.get_acting_units()

# ============================================================================
# CONVENIENCE ALIASES
# ============================================================================
func can_player_act() -> bool:
	"""Alias for is_player_turn()"""
	return is_player_turn()

func can_enemy_act() -> bool:
	"""Alias for is_enemy_turn()"""
	return is_enemy_turn()
