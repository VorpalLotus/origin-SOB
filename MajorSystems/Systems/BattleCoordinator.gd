# ============================================================================
# BATTLE COORDINATOR — Pure Signal Orchestrator
# ============================================================================
# Role:
#   - Listen for signals and trigger phase transitions
#   - Relay signals between systems and battle map
#   - Does NOT know how deployment/combat work internally
#   - Does NOT manage system lifecycle directly
# ============================================================================

extends Node
class_name BattleCoordinator

# ----------------------------------------------------------------------------
# Signals (simple pass-through)
# ----------------------------------------------------------------------------
signal battle_started(context: Dictionary)
signal battle_phase_changed(old_phase: String, new_phase: String)
signal deployment_completed(units: Array)
signal battle_completed(result: Dictionary)
signal battle_cancelled()

# Phase transition signals (for assembler to listen to)
signal deployment_phase_requested()
signal combat_phase_requested()
signal cleanup_requested()

# ----------------------------------------------------------------------------
# Injected references
# ----------------------------------------------------------------------------
var services: Dictionary[String, Node] = {}
var battle_map: Node = null
var config: BattleMapConfig = null
var battle_context: Dictionary = {}

# ----------------------------------------------------------------------------
# Simple state
# ----------------------------------------------------------------------------
enum Phase { INACTIVE, DEPLOYMENT, COMBAT, COMPLETE, CANCELLED }
var current_phase: Phase = Phase.INACTIVE

# ----------------------------------------------------------------------------
# DI hooks
# ----------------------------------------------------------------------------
func set_battle_config(battle_config: BattleMapConfig) -> void:
	config = battle_config

func set_config(battle_config: BattleMapConfig) -> void:
	set_battle_config(battle_config)

func set_battle_map(map: Node) -> void:
	battle_map = map

func set_services(service_dict: Dictionary[String, Node]) -> void:
	services = service_dict
	call_deferred("_connect_to_systems")

func set_battle_context(ctx: Dictionary) -> void:
	battle_context = ctx.duplicate()

# ----------------------------------------------------------------------------
# Signal Connection (automatic based on what systems exist)
# ----------------------------------------------------------------------------
func _connect_to_systems() -> void:
	# Connect to any deployment system that exists now or gets added later
	_try_connect_to_system("DeploymentSystem", "deployment_completed", _on_deployment_completed)
	_try_connect_to_system("DeploymentSystem", "deployment_cancelled", _on_deployment_cancelled)
	
	# Connect to any combat system that exists now or gets added later
	_try_connect_to_system("CombatSystem", "combat_completed", _on_combat_completed)
	_try_connect_to_system("CombatSystem", "battle_completed", _on_combat_completed)
	_try_connect_to_system("CombatSystem", "combat_started", _on_combat_started)

func _try_connect_to_system(system_name: String, signal_name: String, callback: Callable) -> void:
	var system = services.get(system_name)
	if system and system.has_signal(signal_name):
		if not system.is_connected(signal_name, callback):
			system.connect(signal_name, callback)

# Monitor services for new systems being added
func _on_services_updated() -> void:
	call_deferred("_connect_to_systems")

# ----------------------------------------------------------------------------
# Public API (minimal)
# ----------------------------------------------------------------------------
func start_battle(optional_context: Dictionary = {}) -> void:
	if current_phase != Phase.INACTIVE:
		push_warning("[BattleCoordinator] Battle already active")
		return

	# Merge any additional context
	if not optional_context.is_empty():
		for k in optional_context.keys():
			battle_context[k] = optional_context[k]

	print("🎯 BattleCoordinator: Battle requested")
	_change_phase(Phase.DEPLOYMENT)
	battle_started.emit(battle_context)
	
	# Request deployment phase (assembler will handle the details)
	deployment_phase_requested.emit()

func cancel_battle() -> void:
	print("❌ BattleCoordinator: Cancel requested")
	_change_phase(Phase.CANCELLED)
	battle_cancelled.emit()
	cleanup_requested.emit()
	current_phase = Phase.INACTIVE

func get_current_phase() -> Phase:
	return current_phase

func is_battle_active() -> bool:
	return current_phase not in [Phase.INACTIVE, Phase.COMPLETE, Phase.CANCELLED]

# ----------------------------------------------------------------------------
# Signal Handlers (just relay and trigger transitions)
# ----------------------------------------------------------------------------
func _on_deployment_completed(result: Variant) -> void:
	print("✅ BattleCoordinator: Deployment completed signal received")
	
	# Convert result to expected format for backward compatibility
	var units_array: Array = []
	if result is Dictionary:
		for unit_id in result.keys():
			units_array.append(unit_id)
	elif result is Array:
		units_array = result
	
	# Relay the signal
	deployment_completed.emit(units_array)
	
	# Transition to combat
	_change_phase(Phase.COMBAT)
	combat_phase_requested.emit()

func _on_deployment_cancelled() -> void:
	print("❌ BattleCoordinator: Deployment cancelled signal received")
	cancel_battle()

func _on_combat_started() -> void:
	print("⚔️ BattleCoordinator: Combat started signal received")
	# Just log, phase already set to COMBAT

func _on_combat_completed(result: Dictionary) -> void:
	print("🏁 BattleCoordinator: Combat completed signal received")
	_change_phase(Phase.COMPLETE)
	battle_completed.emit(result)
	cleanup_requested.emit()
	current_phase = Phase.INACTIVE

# ----------------------------------------------------------------------------
# Phase Management (just state tracking)
# ----------------------------------------------------------------------------
func _change_phase(new_phase: Phase) -> void:
	var old_name = Phase.keys()[current_phase]
	var new_name = Phase.keys()[new_phase]
	current_phase = new_phase
	print("🔄 BattleCoordinator: %s -> %s" % [old_name, new_name])
	battle_phase_changed.emit(old_name, new_name)

# ----------------------------------------------------------------------------
# System Integration (for dynamic systems)
# ----------------------------------------------------------------------------
func register_system(system_name: String, system: Node) -> void:
	"""Called when new systems are added during runtime"""
	services[system_name] = system
	_connect_to_systems()

func unregister_system(system_name: String) -> void:
	"""Called when systems are removed during runtime"""
	services.erase(system_name)

# ----------------------------------------------------------------------------
# Debug
# ----------------------------------------------------------------------------
func debug_state() -> void:
	print("=== BATTLE COORDINATOR ===")
	print("Phase: %s" % Phase.keys()[current_phase])
	print("Context keys: %s" % battle_context.keys())
	print("Available services: %s" % services.keys())
	print("==========================")
