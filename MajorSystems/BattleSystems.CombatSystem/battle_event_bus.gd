
extends Node
class_name BattleEventBus

# ============================================================================
# BATTLE EVENTBUS - Combat/Battle Scoped Events Only
# ============================================================================
# Role: Temporary battle events that exist only during combat
# Scope: Created when battle starts, destroyed when battle ends
# ============================================================================

# ============================================================================
# CORE COMBAT EVENTS (15 signals) - Battle-specific combat
# ============================================================================

signal targets_confirmed (source_unit_ids: Array[String], confirm: bool )
signal target_selection_started(source_unit_id: String, interaction_category: String)
signal target_selection_ended(source_unit_id: String)
signal valid_targets_highlighted(target_ids: Array[String], category: String)
signal attack_cast(caster, ability_id, target_tile)
signal attack_resolved(attacker, targets, damage_results)
signal unit_damaged(unit_id, amount, source, damage_type)
signal unit_healed(unit_id, amount, source)
signal unit_died(unit_id, cause, last_attacker)
signal critical_hit(attacker, target, damage_multiplier)
signal counter_attack_triggered(defender, original_attacker)
signal unit_destroyed(unit_id)
signal enemy_spawned(instance_id: String, enemy_type: int, spawn_source: String)
signal enemy_defeated(instance_id: String, defeated_by: String, rewards: Dictionary)
signal enemy_fled(instance_id: String, reason: String)
signal unit_hp_changed(unit_id: String, old_hp: int, new_hp: int, max_hp: int, died: bool, revived: bool)
signal unit_shield_changed(unit_id: String, old_shield: int, new_shield: int, max_shield: int, broken: bool, restored: bool)
signal unit_stat_changed(unit_id: String, stat_key: int, old_value: int, new_value: int)
signal target_selected(target_id: String)
signal targets_selection_started(ability_id: String, valid_targets: Array[String]) 
signal targets_selection_canceled()
signal multi_target_confirmed(target_ids: Array[String])
signal multi_target_canceled()

signal unit_max_hp_changed(unit_id: String, old_max: int, new_max: int)
signal unit_level_changed(unit_id: String, old_level: int, new_level: int, hp_gained: int)
signal unit_modifier_applied(unit_id: String, modifier_source: String, modifier_type: String)
signal execution_completed(unit_id: String, ability_id: String, results: Dictionary)
signal execution_failed(unit_id: String, ability_id: String, reason: String)

signal unit_hearts_changed(unit_id: String, old_hearts: int, new_hearts: int, max_hearts: int)
# ============================================================================
# TEMPLATE/TILE TARGETING SIGNALS (8 signals) - Add to BattleEventBus
# ============================================================================
signal template_preview_cleared()
# Template targeting lifecycle
signal targeting_started(unit_id: String, ability_id: String, valid_targets: Array[String])
signal targeting_canceled(unit_id: String, ability_id: String)

# Individual target/tile highlighting
signal target_highlighted(target_id: String)
signal target_unhighlighted(target_id: String)
signal tile_highlighted(tile_pos: Vector2i)
signal tile_unhighlighted(tile_pos: Vector2i)

# Template-specific previews
signal template_range_preview_requested(valid_tiles: Array[Vector2i])
signal template_range_preview_cleared()
signal template_preview_updated(affected_tiles: Array[Vector2i])

# Validation feedback
signal invalid_tile_clicked(tile_pos: Vector2i, reason: String)
signal invalid_target_clicked(target_id: String, reason: String)

# Target selection updates
signal valid_targets_updated(valid_targets: Array[String])

# ============================================================================
# TURN MANAGEMENT (7 signals) - Battle turn control
# ============================================================================

signal faction_turn_started(faction: String, available_units: Array[String])
signal faction_turn_ended(faction: String, reason: String)
signal faction_turn_skipped(faction: String, reason: String)
signal end_turn_requested(faction: String)
signal unit_action_executed(unit_id: String, action_type: String, target_pos: Vector2i, target_unit: String)
signal unit_turn_completed_by_action(unit_id: String, action_type: String)
signal round_completed(round_number: int)
# ADD THESE 10 SIGNALS TO BATTLEEVENTBUS:
signal player_actions_completed()
signal enemy_actions_completed()
signal advance_to_next_phase()
signal end_player_turn()
signal player_actions_started()
signal enemy_actions_started()
signal effects_phase_completed()
# ============================================================================
# UNIT ACTIONS & MOVEMENT (8 signals) - Combat actions only
# ============================================================================

signal unit_moved(unit_id: String, from_footprint: Array[Vector2i], to_footprint: Array[Vector2i], direction: String)
signal unit_acted(unit, action_id, phase)
signal unit_selected(unit_id)
signal unit_hovered(unit_id)
signal unit_action_requested(action_type: String, unit_id: String)
signal action_menu_opened(unit_id: String)
signal action_menu_closed(unit_id: String)
signal unit_position_changed(unit_id: String, new_position: Vector2i)
# Add these to BattleEventBus:
signal unit_action_completed(unit_id: String, action: String)
signal combat_round_started(round_number: int)
signal movement_animation_finished(unit_id: String)
# ============================================================================
# BATTLE LIFECYCLE (12 signals) - Battle state management
# ============================================================================

signal combat_initialized()
signal combat_started()
signal combat_ended()
signal battle_state_changed(state: String, battle_id: String)
signal battle_start_requested()
signal battle_started(battle_state: Dictionary)
signal battle_ended(result, surviving_units, trigger_source)
signal victory_achieved(condition_type: String)
signal defeat_detected(condition_type: String)
signal combat_phase_started()
signal battle_initialized(battle_data: Dictionary)
signal battle_phase_changed(old_phase: String, new_phase: String)
signal battle_participant_registered(unit_id: String, faction: String)
signal battle_canceled()
signal map_ready()
signal battle_phase_transition_requested(from_phase: String, to_phase: String)
signal deployment_phase_activated()
signal combat_phase_activated()
signal battle_cleanup_requested()
signal battle_initialization_failed(reason: String)

# ============================================================================
# DEPLOYMENT SYSTEM (15 signals) - Battle deployment only
# ============================================================================

signal deployment_phase(eligible_units: Array[String], deployed_units: Array, config: Dictionary)
signal deployment_confirmed(deployed_units: Dictionary)
signal deployment_failed(reason: String, unit_id: String, position: Vector2i)
signal unit_invalid_placement(unit_id: String, position: Vector2i, reason: String)
signal equipment_locked(unit_id: String, equipment_snapshot: Dictionary)
signal deployment_started(zones: Array)
signal deployment_canceled()
signal deployment_completed(assignments: Dictionary)

# Individual deployment actions
signal unit_deployed(unit_id: String, zone_id: String, tiles: Array)
signal unit_removed_from_deployment(unit_id: String, zone_id: String)
signal deployment_zone_clicked(zone_id: String)
signal deployment_zone_hovered(zone_id: String)
signal deployment_zone_unhovered(zone_id: String)

# Deployment validation
signal deployment_validation_failed(unit_id: String, zone_id: String, reason: String)
signal deployment_units_updated(available_units: Array[String])
signal deployment_finalized(assignments: Dictionary)  # Button finished, BattleMap takes over
signal battle_loading_started()  # BattleMap started loading
signal battle_loading_completed(success: bool)  # Loading finished
signal battle_failed(battle_id: String, reason: String)

# ============================================================================
# SPAWNING SYSTEM (7 signals) - Battle spawning only
# ============================================================================

signal enemy_spawns_processed(spawn_count: int)
signal enemy_spawns_activated(enemy_count: int)
signal enemy_spawning_completed(registered_count: int, summary: Dictionary)  # ADD THIS LINE
signal unit_spawned(unit_data: Dictionary, tile_position: Vector2i, is_player_controlled: bool)
signal unit_removed(unit_id: String, reason: String)  # Battle-specific removal


# ============================================================================
# STATUS EFFECTS (7 signals) - Battle-temporary status effects
# ============================================================================

signal status_applied(target, status_id, duration, source)
signal status_removed(target, status_id, reason)
signal status_expired(target_id: String, status_id: String)
signal turn_effects_processed(unit_id: String, effects_processed: Array)
signal status_effect_applied(target_id: String, effect_id: String, duration: int, source_id: String)
signal status_effect_removed(target_id: String, effect_id: String, reason: String)
signal status_effect_expired(target_id: String, effect_id: String)
signal turn_started(unit_id)
signal turn_ended(unit_id)

# ============================================================================
# ACTION VALIDATION (2 signals) - Battle action validation
# ============================================================================

signal action_validated(unit_id: String, action_type: String, result: Dictionary)
signal action_validation_failed(unit_id: String, action_type: String, reason: String)

# ============================================================================
# COMBAT RESOLUTION (2 signals) - Battle outcome resolution
# ============================================================================

signal combat_action_resolved(action_data: Dictionary, result: Dictionary) 
signal combat_action_failed(action_data: Dictionary, reason: String)

# ============================================================================
# BATTLE ANIMATIONS (8 signals) - Combat-specific animations
# ============================================================================

signal combat_animation_triggered(unit_id: String, anim_id: String, context: Dictionary)
signal animation_started(anim_id: String, unit_id: String, category: String)
signal animation_completed(anim_id: String, unit_id: String, category: String)
signal animation_interrupted(anim_id: String, unit_id: String, category: String, reason: String)
signal animation_stop_requested(unit_id: String, category: String, reason: String)
signal all_animations_stopped()
signal movement_animation_triggered(unit_id: String, anim_id: String, context: Dictionary)
signal status_animation_triggered(unit_id: String, anim_id: String, context: Dictionary)

# ============================================================================
# BATTLE-SPECIFIC INTERACTIONS (4 signals) - Combat charm/passion
# ============================================================================

signal charm_animation_triggered(unit_id: String, anim_id: String, context: Dictionary)
signal enemy_passion_triggered(source_unit_id: String, target_unit_id: String, context: Dictionary)
signal charm_attempted(charmer, target, success)  # Battle-scoped charm attempts
signal bond_interaction_attempted(source_unit, target_unit, interaction_type, success)  # Battle-scoped interactions

signal player_units_loading_started(unit_ids: Array[String])
signal player_units_loading_completed(loaded_count: int)
signal player_units_loading_failed(reason: String)
signal player_unit_loaded_to_battle(unit_id: String, battle_copy: GameUnitState)

var Combat: BattleEventBusCombatHelpers
var Deployment: BattleEventBusDeploymentHelpers
var Spawning: BattleEventBusSpawningHelpers

# ============================================================================
# INITIALIZATION
# ============================================================================

func _ready():
	_initialize_helper_modules()
	print("[BattleEventBus] Battle-scoped EventBus initialized (%d signals)" % _count_signals())

func _initialize_helper_modules():
	"""Initialize battle-specific helper modules"""
	Combat = BattleEventBusCombatHelpers.new(self)
	Deployment = BattleEventBusDeploymentHelpers.new(self)
	Spawning = BattleEventBusSpawningHelpers.new(self)
	
	print("[BattleEventBus] Helper modules initialized: Combat, Deployment, Spawning")

func _count_signals() -> int:
	"""Count total signals for initialization log"""
	var signal_count = 0
	for signal_info in get_signal_list():
		signal_count += 1
	return signal_count

# ============================================================================
# BATTLE LIFECYCLE MANAGEMENT
# ============================================================================

func initialize_battle(battle_data: Dictionary):
	"""Initialize battle and emit startup sequence"""
	battle_start_requested.emit()
	battle_initialized.emit(battle_data)
	combat_initialized.emit()
	print("[BattleEventBus] Battle initialized: %s" % battle_data.get("map_id", "unknown"))

func start_battle(battle_state: Dictionary):
	"""Start battle and emit startup sequence"""
	battle_started.emit(battle_state)
	combat_started.emit()
	print("[BattleEventBus] Battle started")

func end_battle(result: Dictionary, surviving_units: Array, trigger_source: String):
	"""End battle and emit cleanup sequence"""
	battle_ended.emit(result, surviving_units, trigger_source)
	combat_ended.emit()
	battle_cleanup_requested.emit()
	
	# Emit global completion (only outcome, not battle details)
	var victory = result.get("victory", false)
	var map_id = result.get("map_id", "unknown")
	EventBus.battle_completed.emit(map_id, victory, {"outcome_only": true})
	
	print("[BattleEventBus] Battle ended: victory=%s, survivors=%d" % [victory, surviving_units.size()])

# ============================================================================
# COMBAT FLOW METHODS
# ============================================================================

func emit_combat_chain(attacker, target, damage: int, damage_type: String = "physical"):
	"""Emit complete combat damage chain"""
	if Combat:
		Combat.emit_combat_chain(attacker, target, damage, damage_type)
	else:
		push_error("[BattleEventBus] Combat helper not initialized")

func emit_faction_turn_flow(faction: String, available_units: Array[String]):
	"""Start faction turn with complete event flow"""
	faction_turn_started.emit(faction, available_units)
	print("[BattleEventBus] Faction turn started: %s with %d units" % [faction, available_units.size()])

func emit_faction_turn_end_flow(faction: String, reason: String):
	"""End faction turn with complete event flow"""
	faction_turn_ended.emit(faction, reason)
	print("[BattleEventBus] Faction turn ended: %s (%s)" % [faction, reason])

func emit_unit_action_completion_flow(unit_id: String, action_type: String, target_pos: Vector2i = Vector2i(-1, -1), target_unit: String = ""):
	"""Complete unit action with turn integration"""
	unit_action_executed.emit(unit_id, action_type, target_pos, target_unit)
	unit_turn_completed_by_action.emit(unit_id, action_type)
	print("[BattleEventBus] Unit action completed: %s performed %s" % [unit_id, action_type])


# ============================================================================
# SPAWNING FLOW METHODS
# ============================================================================

func emit_unit_spawn_flow(unit_data: Dictionary, tile_position: Vector2i, is_player_controlled: bool):
	"""Handle complete unit spawning process - NO visual signals"""
	var unit_id = unit_data.get("id", "unknown")
	unit_spawned.emit(unit_data, tile_position, is_player_controlled)
	
	var faction = "player" if is_player_controlled else "enemy"
	battle_participant_registered.emit(unit_id, faction)
	print("[BattleEventBus] Unit spawned: %s at %s (%s)" % [unit_id, tile_position, faction])
	# REMOVED: unit_visual_spawned.emit() - UnifiedVisualSpawner handles all visuals

func emit_enemy_spawn_flow(instance_id: String, enemy_type: int, spawn_source: String, position: Vector2i):
	"""Handle complete enemy spawning process - NO visual signals"""
	enemy_spawned.emit(instance_id, enemy_type, spawn_source)
	battle_participant_registered.emit(instance_id, "enemy")
	print("[BattleEventBus] Enemy spawned: %s (type %d) from %s at %s" % [instance_id, enemy_type, spawn_source, position])
	# REMOVED: unit_visual_spawned.emit() - UnifiedVisualSpawner handles all visuals
# ============================================================================
# PHASE TRANSITION METHODS
# ============================================================================

func emit_phase_transition_flow(from_phase: String, to_phase: String):
	"""Handle battle phase transitions"""
	battle_phase_transition_requested.emit(from_phase, to_phase)
	battle_phase_changed.emit(from_phase, to_phase)
	
	# Activate specific phase signals
	match to_phase:
		"deployment":
			deployment_phase_activated.emit()
		"combat":
			combat_phase_activated.emit()
			combat_started.emit()
	
	print("[BattleEventBus] Phase transition: %s -> %s" % [from_phase, to_phase])
# Add to the COMBAT FLOW METHODS section:

# ============================================================================
# UTILITY METHODS
# ============================================================================

func connect_battle_event(signal_name: String, callable: Callable, flags: int = 0):
	"""Helper function to safely connect to battle signals"""
	if has_signal(signal_name):
		var signal_obj = get(signal_name) as Signal
		if not signal_obj.is_connected(callable):
			signal_obj.connect(callable, flags)
			print("[BattleEventBus] Connected to signal: %s" % signal_name)
		else:
			print("[BattleEventBus] Signal already connected: %s" % signal_name)
	else:
		print("[BattleEventBus] Warning: Signal not found: %s" % signal_name)

func cleanup_battle():
	"""Clean up battle-specific state and connections"""
	print("[BattleEventBus] Cleaning up battle state...")
	# Disconnect all signals to prevent memory leaks
	for signal_info in get_signal_list():
		var signal_obj = get(signal_info.name) as Signal
		signal_obj.disconnect_all()
	print("[BattleEventBus] Battle cleanup completed")

# ============================================================================
# DEBUG METHODS
# ============================================================================

func debug_battle_eventbus():
	"""Debug information for the BattleEventBus"""
	print("=== BATTLE EVENTBUS DEBUG ===")
	print("Total Battle Signals: %d" % _count_signals())
	print("Signal Categories:")
	print("  Core Combat Events: 15")
	print("  Turn Management: 7")
	print("  Unit Actions: 8")
	print("  Battle Lifecycle: 20")
	print("  Deployment System: 15")
	print("  Spawning System: 7")
	print("  Status Effects: 9")
	print("  Action Validation: 2")
	print("  Combat Resolution: 2")
	print("  Battle Animations: 8")
	print("  Battle Interactions: 4")
	print("=============================")
	print("Scope: Battle/Combat only")
	print("Temporary, destroyed after battle")
# =============================================================================
# SIGNAL NOTES (migrated from inline comments)
# -----------------------------------------------------------------------------
# CORE COMBAT (specifics)
# - attack_cast: Animation-based cast trigger (drives VFX/animations).
# - attack_resolved: Used for multi-attack resolution bundles (one emit for many targets).
# - unit_died: Emitted only by the EXP processor for the DeathProcessor (single owner).
# - unit_destroyed: Permanent removal from ArmyManager (permadeath / roster purge).
# - enemy_defeated: Consumed by the stat/EXP logic (used by Stat node for EXP processor).
# - enemy_fled: Non-death exit; treat as a distinct outcome from defeat.
# - execution_failed: Visual-only feedback for failed executions (UI/VFX).
#
# TURN / ROUND
# - round_completed: Triggers shield refresh and full turn-cycle reset in TurnManager.
#
# COORDINATION (phase orchestration helpers)
# - player_actions_started / player_actions_completed: Orchestrate player action window.
# - enemy_actions_started / enemy_actions_completed: Orchestrate enemy action window.
# - end_player_turn: Explicit handoff point from player to non-player phases.
# - advance_to_next_phase: Generic “proceed” signal used by coordinators.
# - effects_phase_completed: Marks end of lingering/status effects sub-phase.
#
# SPAWNING
# - enemy_spawning_completed: Added explicit summary of spawn pipeline completion.
# - unit_removed (spawning section): Battle-specific removal event (not global roster).
#
# MISC / NAMING
# - target/selection signals: prefer the “targeting_* / target_* / valid_targets_updated /
#   targets_confirmed / targets_canceled” family to avoid duplicate semantics.
# - Keep a single publisher per semantic event (e.g., only one place emits unit_died).
# -----------------------------------------------------------------------------
# End of SIGNAL NOTES
# =============================================================================
