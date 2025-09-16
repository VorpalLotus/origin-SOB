# BattleMap.gd - Simple Battle Phase Controller
# RESPONSIBILITIES:
# - Manage battle phases (inactive → deployment → coordination → combat)
# - Start deployment phase
# - Start system coordinator when deployment completes
# - Transition to combat when coordinator reports ready
# - NO unit management, NO loading details, NO zone/unit checking

extends Node2D
class_name BattleMap

@export var battle_events: BattleEventBus
@export var system_coordinator: DeploymentSystemCoordinator
@export var auto_start_battle: bool = true

enum BattlePhase {
	INACTIVE, 
	DEPLOYMENT_ACTIVE, 
	SYSTEM_COORDINATION, 
	COMBAT_ACTIVE, 
	BATTLE_COMPLETE
}

var current_phase: BattlePhase = BattlePhase.INACTIVE
var battle_id: String = ""

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	print("🗺️ BattleMap: Starting up (Simplified Phase Controller)...")
	
	# Find dependencies
	if not battle_events:
		battle_events = get_node_or_null("BattleEventBus") as BattleEventBus
		if not battle_events:
			push_error("❌ BattleMap: BattleEventBus not found")
			return
	
	if not system_coordinator:
		system_coordinator = get_node_or_null("DeploymentSystemCoordinator") as DeploymentSystemCoordinator
		if not system_coordinator:
			push_error("❌ BattleMap: DeploymentSystemCoordinator not found")
			return
	
	# Connect to ONLY the signals we care about for phase management
	_connect_phase_signals()
	
	print("✅ BattleMap: Ready")
	
	if auto_start_battle:
		call_deferred("start_battle")

func _connect_phase_signals() -> void:
	"""Connect only to phase-relevant signals"""
	# Deployment phase signals
	battle_events.deployment_completed.connect(_on_deployment_completed)
	battle_events.deployment_canceled.connect(_on_deployment_canceled)
	
	# System coordinator signals  
	system_coordinator.all_systems_initialized.connect(_on_all_systems_ready)
	system_coordinator.system_initialization_failed.connect(_on_system_coordination_failed)
	
	print("🔗 BattleMap: Connected to phase management signals")

# ============================================================================
# PHASE MANAGEMENT - SIMPLIFIED
# ============================================================================
func start_battle() -> void:
	"""Start battle - activate deployment phase"""
	if current_phase != BattlePhase.INACTIVE:
		print("⚠️ BattleMap: Battle already active (phase: %s)" % BattlePhase.keys()[current_phase])
		return
	
	battle_id = "battle_%d" % Time.get_ticks_msec()
	current_phase = BattlePhase.DEPLOYMENT_ACTIVE
	
	print("🎬 BattleMap: Starting battle %s" % battle_id)
	print("📍 BattleMap: Entering DEPLOYMENT phase")
	
	# Just tell the world deployment should start - let deployment system handle the details
	battle_events.deployment_phase_activated.emit()

func start_system_coordination() -> void:
	"""Start system coordination phase"""
	current_phase = BattlePhase.SYSTEM_COORDINATION
	print("⚙️ BattleMap: Entering SYSTEM_COORDINATION phase")
	
	# Tell coordinator to start its work
	if system_coordinator:
		system_coordinator.start_coordination()
	else:
		push_error("❌ BattleMap: Cannot start coordination - no coordinator!")
		_fail_battle("missing_coordinator")
func start_combat_phase():
	"""Start combat phase - proper event-driven approach"""
	current_phase = BattlePhase.COMBAT_ACTIVE
	print("⚔️ BattleMap: Entering COMBAT phase")
	
	# Signal that combat phase should start - let the CombatSystem handle itself
	if battle_events and battle_events.has_signal("combat_phase_started"):
		battle_events.combat_phase_started.emit()
		print("📡 BattleMap: Emitted combat_phase_started signal")
	else:
		push_error("❌ BattleMap: Cannot start combat - no combat_phase_started signal")
		_fail_battle("missing_combat_signal")

func end_battle() -> void:
	current_phase = BattlePhase.BATTLE_COMPLETE
	print("🏁 BattleMap: Battle ended")

	# Match CombatSystem's expected signature (result, survivors, source)
	if battle_events and battle_events.has_signal("battle_ended"):
		battle_events.battle_ended.emit("completed", [], "BattleMap")

func _fail_battle(reason: String) -> void:
	"""Handle battle failure"""
	print("❌ BattleMap: Battle failed - %s" % reason)
	current_phase = BattlePhase.INACTIVE
	
	if battle_events.has_signal("battle_failed"):
		battle_events.battle_failed.emit(battle_id, reason)

# ============================================================================
# PHASE TRANSITION EVENT HANDLERS
# ============================================================================
func _on_deployment_completed(assignments: Dictionary) -> void:
	"""Deployment finished - start system coordination"""
	if current_phase != BattlePhase.DEPLOYMENT_ACTIVE:
		print("⚠️ BattleMap: Received deployment_completed but not in deployment phase")
		return
	
	print("✅ BattleMap: Deployment completed")
	print("🔄 BattleMap: Transitioning to system coordination...")
	
	# Move to coordination phase
	start_system_coordination()

func _on_deployment_canceled() -> void:
	"""Deployment canceled - back to inactive"""
	print("❌ BattleMap: Deployment canceled")
	current_phase = BattlePhase.INACTIVE

func _on_all_systems_ready() -> void:
	"""System coordinator reports all systems ready - start combat"""
	if current_phase != BattlePhase.SYSTEM_COORDINATION:
		print("⚠️ BattleMap: Received all_systems_ready but not in coordination phase")
		return
	
	print("🚀 BattleMap: All systems ready - starting combat!")
	start_combat_phase()

func _on_system_coordination_failed(reason: String) -> void:
	"""System coordination failed"""
	print("❌ BattleMap: System coordination failed: %s" % reason)
	_fail_battle("system_coordination_failed: %s" % reason)

# ============================================================================
# SIMPLE STATE QUERIES
# ============================================================================
func get_current_phase() -> BattlePhase:
	"""Get current battle phase"""
	return current_phase

func get_phase_name() -> String:
	"""Get current phase as string"""
	return BattlePhase.keys()[current_phase]

func is_battle_active() -> bool:
	"""Check if battle is currently active"""
	return current_phase != BattlePhase.INACTIVE and current_phase != BattlePhase.BATTLE_COMPLETE

func is_in_combat() -> bool:
	"""Check if currently in combat phase"""
	return current_phase == BattlePhase.COMBAT_ACTIVE

func get_battle_id() -> String:
	"""Get current battle ID"""
	return battle_id

# ============================================================================
# DEBUG - MINIMAL
# ============================================================================
func debug_phase_status() -> void:
	"""Debug current phase status"""
	print("=== BATTLE MAP PHASE STATUS ===")
	print("Battle ID: %s" % battle_id)
	print("Current Phase: %s" % get_phase_name())
	print("Battle Active: %s" % is_battle_active())
	print("In Combat: %s" % is_in_combat())
	
	if system_coordinator and current_phase == BattlePhase.SYSTEM_COORDINATION:
		print("--- Coordinator Status ---")
		var coord_status = system_coordinator.get_coordination_status()
		print("Coordinating: %s" % coord_status.get("is_coordinating", false))
		print("Waiting for: %s" % coord_status.get("waiting_for_system", "N/A"))
	
	print("===============================")

func get_simple_status() -> Dictionary:
	"""Get minimal status info"""
	return {
		"battle_id": battle_id,
		"phase": get_phase_name(),
		"is_active": is_battle_active(),
		"in_combat": is_in_combat()
	}

# ============================================================================
# MANUAL PHASE CONTROL (for testing/debugging)
# ============================================================================
func force_phase_transition(target_phase: BattlePhase) -> void:
	"""Force transition to specific phase (debug only)"""
	print("🔧 BattleMap: Force transitioning to %s" % BattlePhase.keys()[target_phase])
	current_phase = target_phase

func force_start_coordination() -> void:
	"""Force start coordination (debug only)"""
	print("🔧 BattleMap: Force starting coordination")
	start_system_coordination()

func force_start_combat() -> void:
	"""Force start combat (debug only)"""
	print("🔧 BattleMap: Force starting combat")
	start_combat_phase()

# ============================================================================
# ARCHITECTURE INFO
# ============================================================================
func get_architecture_info() -> Dictionary:
	"""Get architecture information"""
	return {
		"architecture_type": "simple_phase_controller",
		"responsibilities": [
			"Manage battle phases",
			"Start deployment phase", 
			"Start system coordinator",
			"Transition to combat when ready"
		],
		"does_not_handle": [
			"Unit management",
			"Loading details", 
			"Zone management",
			"Unit counting",
			"Data validation"
		],
		"phase_flow": [
			"INACTIVE → deployment_phase_activated",
			"DEPLOYMENT_ACTIVE → deployment_completed → start_coordination", 
			"SYSTEM_COORDINATION → all_systems_ready → combat_started",
			"COMBAT_ACTIVE → (battle continues)",
			"BATTLE_COMPLETE → (reset for new battle)"
		],
		"key_principle": "Dumb coordinator - just manages phases, lets specialists handle details"
	}
