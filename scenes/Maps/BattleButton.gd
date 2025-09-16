# StartCombatButton.gd - Deployment + Turn Management UI with Phase Display
extends Button
class_name StartCombatButton

@export_group("Dependencies")
@export var deployment_system: DeploymentSystem
@export var battle_events: BattleEventBus
@export var turn_manager: TurnManager  # NEW: Direct reference to TurnManager
@export var player_turn_coordinator: PlayerTurnCoordinator
@export_group("UI Configuration")
@export var show_unit_count: bool = true
@export var show_turn_timer: bool = false
@export var show_processing_phases: bool = true  # NEW: Show detailed phase info

# Button states
enum ButtonState {
	DEPLOYMENT,     # "Deploy Units" / "Start Battle (3)"
	TURN_PROCESSING,# NEW: "Processing Turn X..." / "Effects Phase..." etc
	TURN_INDICATOR, # "Player Turn" / "Enemy Turn" 
	TURN_SKIP,      # "Skip Turn" (when it's player's turn)
	DISABLED        # Hidden or inactive
}

var current_state: ButtonState = ButtonState.DEPLOYMENT
var current_faction: String = ""
var deployed_units_count: int = 0
var current_turn_number: int = 0  # NEW: Track turn number
var current_phase_name: String = ""  # NEW: Track current phase

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	print("StartCombatButton: Setting up deployment + turn management...")
	
	if not deployment_system:
		push_error("StartCombatButton: DeploymentSystem not set in inspector!")
		set_process(false)
		return
	
	if not battle_events:
		battle_events = get_node_or_null("/root/BattleEventBus") as BattleEventBus
		if not battle_events:
			push_error("StartCombatButton: BattleEventBus not found!")
			set_process(false)
			return
	
	# NEW: Find TurnManager if not set
	if not turn_manager:
		turn_manager = get_tree().get_first_node_in_group("turn_manager") as TurnManager
		if not turn_manager:
			print("StartCombatButton: No TurnManager found - limited turn display")
	
	_setup_button_appearance()
	_position_button()
	_connect_to_systems()
	
	pressed.connect(_on_button_pressed)
	
	print("StartCombatButton: Ready for deployment + turn management")

func _setup_button_appearance():
	disabled = true
	text = "Deploy Units"
	if not custom_minimum_size.x > 0:
		custom_minimum_size = Vector2(250, 45)  # Slightly wider for phase text
	visible = true

func _position_button():
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	position.x -= 20
	position.y -= 20

func _connect_to_systems():
	# Deployment phase connections
	if not deployment_system.deployment_status_changed.is_connected(_on_deployment_status_changed):
		deployment_system.deployment_status_changed.connect(_on_deployment_status_changed)
	
	# Combat/turn phase connections
	if battle_events.has_signal("combat_started") and not battle_events.combat_started.is_connected(_on_combat_started):
		battle_events.combat_started.connect(_on_combat_started)
	
	if battle_events.has_signal("faction_turn_started") and not battle_events.faction_turn_started.is_connected(_on_faction_turn_started):
		battle_events.faction_turn_started.connect(_on_faction_turn_started)
	
	if battle_events.has_signal("faction_turn_ended") and not battle_events.faction_turn_ended.is_connected(_on_faction_turn_ended):
		battle_events.faction_turn_ended.connect(_on_faction_turn_ended)
	
	if battle_events.has_signal("round_completed") and not battle_events.round_completed.is_connected(_on_round_completed):
		battle_events.round_completed.connect(_on_round_completed)
	
	if battle_events.has_signal("battle_ended") and not battle_events.battle_ended.is_connected(_on_battle_ended):
		battle_events.battle_ended.connect(_on_battle_ended)
	
	# NEW: Connect to TurnManager phase signals
	_connect_turn_manager_signals()
	
	print("StartCombatButton: Connected to deployment and turn systems")

func _connect_turn_manager_signals():
	"""NEW: Connect to TurnManager's detailed phase signals"""
	if not turn_manager:
		print("StartCombatButton: No TurnManager - skipping phase signal connections")
		return
	
	# Turn start/end signals
	if turn_manager.has_signal("turn_started") and not turn_manager.turn_started.is_connected(_on_turn_started):
		turn_manager.turn_started.connect(_on_turn_started)
	
	if turn_manager.has_signal("turn_ended") and not turn_manager.turn_ended.is_connected(_on_turn_ended):
		turn_manager.turn_ended.connect(_on_turn_ended)
	
	# Phase-specific signals
	if turn_manager.has_signal("effects_phase_started") and not turn_manager.effects_phase_started.is_connected(_on_effects_phase_started):
		turn_manager.effects_phase_started.connect(_on_effects_phase_started)
	
	if turn_manager.has_signal("effects_phase_ended") and not turn_manager.effects_phase_ended.is_connected(_on_effects_phase_ended):
		turn_manager.effects_phase_ended.connect(_on_effects_phase_ended)
	
	if turn_manager.has_signal("player_turn_started") and not turn_manager.player_turn_started.is_connected(_on_player_turn_started):
		turn_manager.player_turn_started.connect(_on_player_turn_started)
	
	if turn_manager.has_signal("player_turn_ended") and not turn_manager.player_turn_ended.is_connected(_on_player_turn_ended):
		turn_manager.player_turn_ended.connect(_on_player_turn_ended)
	
	if turn_manager.has_signal("enemy_turn_started") and not turn_manager.enemy_turn_started.is_connected(_on_enemy_turn_started):
		turn_manager.enemy_turn_started.connect(_on_enemy_turn_started)
	
	if turn_manager.has_signal("enemy_turn_ended") and not turn_manager.enemy_turn_ended.is_connected(_on_enemy_turn_ended):
		turn_manager.enemy_turn_ended.connect(_on_enemy_turn_ended)
	
	print("StartCombatButton: Connected to TurnManager phase signals")

# =============================================================================
# DEPLOYMENT PHASE HANDLERS
# =============================================================================
func _on_deployment_status_changed(is_ready: bool, deployed_count: int):
	"""Handle deployment status updates"""
	if current_state != ButtonState.DEPLOYMENT:
		return
	
	deployed_units_count = deployed_count
	disabled = not is_ready
	
	if deployed_count == 0:
		text = "Deploy Units"
	else:
		var count_text = " (%d)" % deployed_count if show_unit_count else ""
		text = "Start Battle%s" % count_text
	
	if not is_ready and deployed_count > 0:
		text = "Deploy More Units"
	
	print("StartCombatButton: Deployment status - Ready: %s, Count: %d" % [is_ready, deployed_count])

# =============================================================================
# NEW: TURN MANAGER PHASE HANDLERS
# =============================================================================
func _on_turn_started(turn_number: int):
	"""Handle turn start from TurnManager"""
	current_turn_number = turn_number
	current_state = ButtonState.TURN_PROCESSING
	current_phase_name = "Starting"
	
	text = "Turn %d - Starting..." % turn_number
	disabled = true
	
	print("StartCombatButton: Turn %d started" % turn_number)

func _on_turn_ended(turn_number: int):
	"""Handle turn end from TurnManager"""
	current_state = ButtonState.TURN_PROCESSING
	current_phase_name = "Ending"
	
	text = "Turn %d - Ending..." % turn_number
	disabled = true
	
	print("StartCombatButton: Turn %d ended" % turn_number)

func _on_effects_phase_started():
	"""Handle effects phase start"""
	if not show_processing_phases:
		return
	
	current_state = ButtonState.TURN_PROCESSING
	current_phase_name = "Effects"
	
	text = "Turn %d - Effects Phase" % current_turn_number
	disabled = true
	
	print("StartCombatButton: Effects phase started")

func _on_effects_phase_ended():
	"""Handle effects phase end"""
	current_phase_name = "Effects Complete"
	print("StartCombatButton: Effects phase ended")

func _on_player_turn_started():
	"""Handle player turn start from TurnManager"""
	current_state = ButtonState.TURN_SKIP
	current_faction = "player"
	current_phase_name = "Player Actions"
	
	_update_skip_turn_display()
	
	print("StartCombatButton: Player actions phase started")

func _on_player_turn_ended():
	"""Handle player turn end from TurnManager"""
	current_state = ButtonState.TURN_PROCESSING
	current_phase_name = "Player Complete"
	
	text = "Turn %d - Player Actions Complete" % current_turn_number
	disabled = true
	
	print("StartCombatButton: Player actions phase ended")

func _on_enemy_turn_started():
	"""Handle enemy turn start from TurnManager"""
	current_state = ButtonState.TURN_INDICATOR
	current_faction = "enemy"
	current_phase_name = "Enemy Actions"
	
	text = "Turn %d - Enemy Actions" % current_turn_number
	disabled = true
	_apply_faction_styling("enemy")
	
	print("StartCombatButton: Enemy actions phase started")

func _on_enemy_turn_ended():
	"""Handle enemy turn end from TurnManager"""
	current_state = ButtonState.TURN_PROCESSING
	current_phase_name = "Enemy Complete"
	
	text = "Turn %d - Enemy Actions Complete" % current_turn_number
	disabled = true
	
	print("StartCombatButton: Enemy actions phase ended")

# =============================================================================
# LEGACY COMBAT PHASE HANDLERS (for compatibility)
# =============================================================================
func _on_combat_started():
	"""Transition from deployment to turn management mode"""
	print("StartCombatButton: Combat started - switching to turn management mode")
	current_state = ButtonState.TURN_PROCESSING
	text = "Battle Starting..."
	disabled = true

func _on_faction_turn_started(faction: String, available_units: Array):
	"""Handle faction turn start (legacy compatibility)"""
	# NEW: Only handle if TurnManager signals aren't working
	if turn_manager and turn_manager.is_awakened():
		return  # Let TurnManager signals handle this
	
	current_faction = faction
	
	if _is_player_faction(faction):
		current_state = ButtonState.TURN_SKIP
		_update_skip_turn_display()
	else:
		current_state = ButtonState.TURN_INDICATOR  
		_update_turn_indicator_display()
	
	print("StartCombatButton: Legacy faction turn started for %s" % faction)

func _on_faction_turn_ended(faction: String, reason: String):
	"""Handle faction turn end (legacy compatibility)"""
	# NEW: Only handle if TurnManager signals aren't working
	if turn_manager and turn_manager.is_awakened():
		return
	
	print("StartCombatButton: Legacy faction turn ended for %s (%s)" % [faction, reason])
	current_state = ButtonState.TURN_PROCESSING
	text = "Turn Ending..."
	disabled = true

func _on_round_completed(round_number: int):
	"""Handle round completion"""
	print("StartCombatButton: Round %d completed" % round_number)
	current_state = ButtonState.TURN_PROCESSING
	text = "Round %d Complete" % round_number
	disabled = true

func _on_battle_ended(battle_id: String):
	"""Handle battle end"""
	print("StartCombatButton: Battle ended")
	current_state = ButtonState.DISABLED
	text = "Battle Complete"
	disabled = true

# =============================================================================
# TURN DISPLAY UPDATES
# =============================================================================
func _update_turn_display():
	"""Update display for general turn indicator"""
	if current_faction.is_empty():
		text = "Preparing Turns..."
		disabled = true
	else:
		var turn_text = " %d" % current_turn_number if current_turn_number > 0 else ""
		text = "Turn%s - %s's Turn" % [turn_text, current_faction.capitalize()]
		disabled = true

func _update_turn_indicator_display():
	"""Update display when showing other faction's turn"""
	var faction_display = current_faction.capitalize()
	var turn_text = " %d" % current_turn_number if current_turn_number > 0 else ""
	text = "Turn%s - %s Actions" % [turn_text, faction_display]
	disabled = true
	
	_apply_faction_styling(current_faction)

func _update_skip_turn_display():
	"""Update display when player can skip their turn"""
	var turn_text = " %d" % current_turn_number if current_turn_number > 0 else ""
	
	# Show turn progress if PlayerTurnCoordinator is available
	if player_turn_coordinator and player_turn_coordinator.has_method("get_turn_progress_summary"):
		var progress = player_turn_coordinator.get_turn_progress_summary()
		var remaining = progress.get("available_count", 0)
		
		if remaining > 0:
			text = "End Turn%s (%d units left)" % [turn_text, remaining]
			disabled = false  # Enable the button
		else:
			text = "Turn%s Complete" % turn_text
			disabled = true   # Disable if all units are done
	else:
		text = "End Turn%s" % turn_text
		disabled = false
	
	_apply_faction_styling("player")

func _apply_faction_styling(faction: String):
	"""Apply visual styling based on faction"""
	match faction.to_lower():
		"player":
			modulate = Color.WHITE
		"enemy":
			modulate = Color(1.0, 0.8, 0.8)  # Slight red tint
		"ally":
			modulate = Color(0.8, 1.0, 0.8)  # Slight green tint
		_:
			modulate = Color.WHITE

# =============================================================================
# BUTTON PRESS HANDLING
# =============================================================================
func _on_button_pressed():
	"""Handle button press based on current state"""
	match current_state:
		ButtonState.DEPLOYMENT:
			_handle_deployment_press()
		ButtonState.TURN_SKIP:
			_handle_skip_turn_press()
		ButtonState.TURN_PROCESSING:
			print("StartCombatButton: Button pressed during processing phase (no action)")
		_:
			print("StartCombatButton: Button pressed but no action for state %s" % ButtonState.keys()[current_state])

func _handle_deployment_press():
	"""Handle button press during deployment"""
	if disabled:
		return
	
	print("StartCombatButton: Player requested to finalize deployment")
	
	disabled = true
	text = "Starting..."
	
	var success = deployment_system.complete_deployment()
	
	if not success:
		var status = deployment_system.get_deployment_status()
		_on_deployment_status_changed(status.is_ready, status.zones_assigned)
		print("StartCombatButton: Deployment completion failed, re-enabling")

func _handle_skip_turn_press():
	"""Handle skip turn button press"""
	if disabled or current_faction.is_empty():
		return
	
	print("StartCombatButton: Player requested to skip turn")
	
	disabled = true
	text = "Ending Turn..."
	
	# NEW: Directly call PlayerTurnCoordinator to end all unit turns
	if player_turn_coordinator and player_turn_coordinator.has_method("force_end_turn"):
		print("StartCombatButton: Forcing end of all unit turns")
		player_turn_coordinator.force_end_turn()
	else:
		# Fallback to generic battle events
		if battle_events.has_signal("end_turn_requested"):
			battle_events.end_turn_requested.emit(current_faction)
		if battle_events.has_signal("faction_turn_skipped"):
			battle_events.faction_turn_skipped.emit(current_faction, "player_skip")
# =============================================================================
# NEW: STATUS QUERY METHODS
# =============================================================================
func get_current_turn_info() -> Dictionary:
	"""Get current turn and phase information"""
	return {
		"turn_number": current_turn_number,
		"phase_name": current_phase_name,
		"faction": current_faction,
		"state": ButtonState.keys()[current_state],
		"can_skip": current_state == ButtonState.TURN_SKIP
	}

func is_showing_processing() -> bool:
	"""Check if currently showing processing phase"""
	return current_state == ButtonState.TURN_PROCESSING

# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================
func _is_player_faction(faction: String) -> bool:
	"""Check if the given faction is controlled by the player"""
	return faction.to_lower() in ["player", "human", "user"]

func get_current_state() -> ButtonState:
	"""Get current button state"""
	return current_state

func get_current_faction() -> String:
	"""Get current faction (empty if not in turn management mode)"""
	return current_faction

func force_state(new_state: ButtonState, faction: String = "", turn_num: int = 0):
	"""Force button to specific state (for testing/debugging)"""
	print("StartCombatButton: Forcing state to %s" % ButtonState.keys()[new_state])
	current_state = new_state
	current_faction = faction
	if turn_num > 0:
		current_turn_number = turn_num
	
	match new_state:
		ButtonState.DEPLOYMENT:
			var status = deployment_system.get_deployment_status()
			_on_deployment_status_changed(status.is_ready, status.zones_assigned)
		ButtonState.TURN_PROCESSING:
			text = "Turn %d - Processing..." % current_turn_number
			disabled = true
		ButtonState.TURN_INDICATOR:
			_update_turn_indicator_display()
		ButtonState.TURN_SKIP:
			_update_skip_turn_display()
		ButtonState.DISABLED:
			disabled = true
			text = "Disabled"

# =============================================================================
# DEBUG INFO
# =============================================================================
func get_debug_info() -> Dictionary:
	"""Get debug information about button state"""
	return {
		"current_state": ButtonState.keys()[current_state],
		"current_faction": current_faction,
		"current_turn": current_turn_number,
		"current_phase": current_phase_name,
		"deployed_units": deployed_units_count,
		"button_text": text,
		"is_disabled": disabled,
		"is_visible": visible,
		"has_turn_manager": turn_manager != null,
		"show_processing_phases": show_processing_phases
	}
