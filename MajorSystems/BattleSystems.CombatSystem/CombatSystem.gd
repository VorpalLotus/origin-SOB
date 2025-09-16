# =============================================================================
# PURE COMBAT COORDINATOR - Wake up systems, don't inject dependencies
# =============================================================================
extends Node
class_name CombatSystem

# =============================================================================
# SCENE-BASED MANAGER REFERENCES - Just for awakening
# =============================================================================
@export var turn_manager: TurnManager
@export var movement_controller: UnifiedMovementSystem
@export var action_controller: ActionController
@export var combat_ui_manager: CombatUIManager
@export var combat_effects_manager: EffectsManager
@export var damage_controller: DamageManager
@export var victory_manager: VictoryManager
@export var death_processor: DeathProcessor
@export var battle_exp_storage: BattleExpStorage
@export var battle_exp_processor: BattleExpProcessor

# =============================================================================
# EXPORTED DEPENDENCIES - All assigned in scene/editor
# =============================================================================
@export var battle_registry: BattleRegistry
@export var battle_events: BattleEventBus
@export var tile_manager: TileManager
@export var highlight_manager: HighlightManager

# =============================================================================
# LOGGING
# =============================================================================
@export var debug_logging: bool = false
@export var log_level: int = 1	# 0=ERROR, 1=INFO, 2=DEBUG

const _CAT := "Combat"

func _L(lvl: int, msg: String, once_key: String = "") -> void:
	# lvl: 0=ERROR,1=INFO,2=DEBUG
	if lvl > log_level and not debug_logging:
		return
	if Engine.has_singleton("Logger"):
		var LoggerRef = Engine.get_singleton("Logger")
		if LoggerRef and LoggerRef.has_method("log"):
			# Map to Logger.Level
			var map := {0: 0, 1: 2, 2: 3}
			LoggerRef.log(_CAT, msg, map.get(lvl, 2), once_key)
			return
	# Fallback
	match lvl:
		0: push_error("[%s] %s" % [_CAT, msg])
		1, 2: print("[%s] %s" % [_CAT, msg])

func _E(msg: String) -> void: _L(0, msg)
func _I(msg: String, once_key: String = "") -> void: _L(1, msg, once_key)
func _D(msg: String, once_key: String = "") -> void:
	if debug_logging: _L(2, msg, once_key)

# =============================================================================
# STATE - Simple combat lifecycle state only
# =============================================================================
var combat_active: bool = false
var _system_ready: bool = false

# =============================================================================
# SIGNALS - Combat coordination lifecycle events
# =============================================================================
signal combat_coordination_started()
signal combat_coordination_ended(result: Dictionary)

# =============================================================================
# INITIALIZATION - Minimal setup
# =============================================================================
func _ready():
	set_process(false)
	_I("Initializing combat coordinator…", "init_once")
	_validate_setup()
	_connect_to_combat_events()
	_system_ready = true
	_I("Ready - coordinating combat lifecycle", "ready_once")

func _validate_setup() -> void:
	var required_deps = [
		{"ref": battle_registry, "name": "battle_registry"},
		{"ref": battle_events, "name": "battle_events"}
	]
	var optional_deps = [
		{"ref": tile_manager, "name": "tile_manager"},
		{"ref": highlight_manager, "name": "highlight_manager"},
		{"ref": battle_exp_storage, "name": "battle_exp_storage"},
		{"ref": battle_exp_processor, "name": "battle_exp_processor"}
	]

	var missing_required: Array[String] = []
	for d in required_deps:
		if not d.ref:
			missing_required.append(d.name)
	if missing_required.size() > 0:
		_E("Missing required dependencies: %s" % ", ".join(missing_required))

	var missing_optional: Array[String] = []
	for d in optional_deps:
		if not d.ref:
			missing_optional.append(d.name)
	if missing_optional.size() > 0:
		_L(1, "Missing optional dependencies: %s" % ", ".join(missing_optional))

	_D("Scene dependencies validated")

func _connect_to_combat_events() -> void:
	if not battle_events:
		_E("No battle_events to connect to!")
		return

	# Print only the count, not the whole list
	var sigs := battle_events.get_signal_list()
	_D("BattleEventBus signals: %d" % sigs.size(), "signals_count_once")

	if battle_events.has_signal("combat_phase_started"):
		battle_events.combat_phase_started.connect(_on_combat_phase_started)
		_D("Connected to combat_phase_started", "connect_cps_once")
	else:
		_E("combat_phase_started signal not found!")

	if battle_events.has_signal("battle_ended"):
		battle_events.battle_ended.connect(_on_battle_ended)
	if battle_events.has_signal("battle_canceled"):
		battle_events.battle_canceled.connect(_on_battle_canceled)
	_D("Connected to combat lifecycle events", "connect_life_once")

# =============================================================================
# COMBAT LIFECYCLE - Pure awakening/coordination
# =============================================================================
func _on_combat_phase_started() -> void:
	if not _system_ready:
		_E("Cannot start combat - coordinator not ready")
		return

	_I("=== COMBAT PHASE START ===")
	combat_active = true

	if battle_registry:
		var all_units := battle_registry.get_all_unit_ids()
		if all_units.is_empty():
			_E("No units in battle!")
			_end_combat({"result": "no_units", "reason": "no_units_available"})
			return
		_I("Units in battle: %d" % all_units.size())

	_awaken_all_systems()
	_I("Coordination started")
	combat_coordination_started.emit()

func _awaken_all_systems() -> void:
	_awaken_exp_system()
	_awaken_turn_system()
	_awaken_victory_system()
	_awaken_other_systems()

func _awaken_exp_system() -> void:
	"""Initialize EXP system components first"""
	if battle_exp_storage:
		_D("Initializing BattleExpStorage...")
		if not battle_exp_storage.initialize_for_battle():
			_E("Failed to initialize BattleExpStorage")
	else:
		_L(1, "No BattleExpStorage available")
	
	if battle_exp_processor:
		_D("Initializing BattleExpProcessor...")
		if not battle_exp_processor.initialize_for_battle():
			_E("Failed to initialize BattleExpProcessor")
	else:
		_L(1, "No BattleExpProcessor available")

func _awaken_turn_system() -> void:
	if not turn_manager:
		_L(1, "No TurnManager available")
		return

	if turn_manager.has_method("awaken"):
		_D("Awakening TurnManager…")
		turn_manager.awaken()
		if turn_manager.has_method("start_turn_system"):
			_D("Starting TurnManager turn system…")
			turn_manager.start_turn_system()
	elif turn_manager.has_method("start_turn_system"):
		_D("Starting TurnManager (legacy)…")
		turn_manager.start_turn_system()
	else:
		_L(1, "TurnManager has no awaken/start method")

func _awaken_victory_system() -> void:
	if not victory_manager:
		_L(1, "No VictoryManager available")
		return

	if victory_manager.has_method("awaken"):
		_D("Awakening VictoryManager…")
		victory_manager.awaken()
	elif victory_manager.has_method("start_victory_checking"):
		_D("Starting VictoryManager (legacy)…")
		victory_manager.start_victory_checking()
	else:
		_L(1, "VictoryManager has no awaken/start method")

func _awaken_other_systems() -> void:
	var systems_to_awaken = [
		{"system": movement_controller, "name": "MovementController"},
		{"system": action_controller, "name": "ActionController"},
		{"system": combat_ui_manager, "name": "CombatUIManager"},
		{"system": combat_effects_manager, "name": "EffectsManager"},
		{"system": damage_controller, "name": "DamageManager"},
		{"system": death_processor, "name": "DeathProcessor"}
	]

	for s in systems_to_awaken:
		var sys = s.system
		var name: String = s.name
		if not sys:
			_D("No %s available" % name)
			continue
			
		# Special setup for DeathProcessor
		if name == "DeathProcessor":
			_setup_death_processor(sys)
		
		# Special setup for DamageManager (dependency injection)
		if name == "DamageManager":
			_setup_damage_manager(sys)
			
		if sys.has_method("awaken"):
			_D("Awakening %s…" % name)
			sys.awaken()
		elif sys.has_method("start_combat"):
			_D("Starting %s (legacy)…" % name)
			sys.start_combat()
		else:
			_D("%s doesn't need activation" % name)

func _on_battle_ended(result: Variant, surviving_units: Array, trigger_source: String) -> void:
	_I("Battle ended via %s" % trigger_source)
	var result_dict = {
		"result": result,
		"surviving_units": surviving_units,
		"trigger_source": trigger_source
	}
	_end_combat(result_dict)

func _on_battle_canceled() -> void:
	_L(1, "Battle canceled")
	_end_combat({"result": "canceled", "reason": "battle_canceled"})

func _end_combat(result: Dictionary) -> void:
	combat_active = false
	_I("=== COMBAT PHASE END ===")
	_sleep_all_systems()
	_I("Coordination ended")
	combat_coordination_ended.emit(result)
	set_process(false)

func _sleep_all_systems() -> void:
	var all_systems = [
		{"system": turn_manager, "name": "TurnManager"},
		{"system": victory_manager, "name": "VictoryManager"},
		{"system": movement_controller, "name": "MovementController"},
		{"system": action_controller, "name": "ActionController"},
		{"system": combat_ui_manager, "name": "CombatUIManager"},
		{"system": combat_effects_manager, "name": "EffectsManager"},
		{"system": damage_controller, "name": "DamageManager"},
		{"system": battle_exp_storage, "name": "BattleExpStorage"},
		{"system": battle_exp_processor, "name": "BattleExpProcessor"}
	]

	for s in all_systems:
		var sys = s.system
		var name: String = s.name
		if not sys:
			_D("No %s to sleep" % name)
			continue
		if sys.has_method("sleep"):
			_D("Sleeping %s…" % name)
			sys.sleep()
		elif sys.has_method("end_turn_system"):
			_D("Ending %s (legacy)..." % name)
			sys.end_turn_system()
		elif sys.has_method("stop_victory_checking"):
			_D("Stopping %s (legacy)..." % name)
			sys.stop_victory_checking()
		else:
			_D("%s doesn't need sleep cleanup" % name)

func _setup_death_processor(death_proc: DeathProcessor) -> void:
	if not death_proc:
		return
		
	var services = {
		"BattleRegistry": battle_registry,
		"TileManager": tile_manager,
		"BattleEventBus": battle_events
	}
	death_proc.set_services(services)
	_D("DeathProcessor dependencies injected")

func _setup_damage_manager(damage_mgr: DamageManager) -> void:
	"""Setup DamageManager with dependency injection"""
	if not damage_mgr:
		return
		
	var services = {
		"CombatSystem": self,
		"BattleRegistry": battle_registry,
		"BattleEventBus": battle_events
	}
	damage_mgr.set_services(services)
	_D("DamageManager dependencies injected")

# =============================================================================
# MANUAL CONTROLS - Simple delegation
# =============================================================================
func force_end_turn() -> void:
	if not turn_manager:
		_E("No TurnManager for force_end_turn")
		return
	if turn_manager.has_method("force_end_player_actions"):
		turn_manager.force_end_player_actions()
	else:
		_E("TurnManager missing force_end_player_actions")

func force_end_combat(reason: String = "manual") -> void:
	if combat_active:
		var result = {
			"result": "forced_end",
			"reason": reason,
			"manual_end": true
		}
		_end_combat(result)

# =============================================================================
# MANAGER ACCESS - For systems that need direct access
# =============================================================================
func get_turn_manager() -> TurnManager: return turn_manager
func get_action_controller() -> ActionController: return action_controller
func get_battle_registry() -> BattleRegistry: return battle_registry
func get_battle_events() -> BattleEventBus: return battle_events
func get_battle_exp_storage() -> BattleExpStorage: return battle_exp_storage
func get_battle_exp_processor() -> BattleExpProcessor: return battle_exp_processor

# =============================================================================
# STATUS - Pure coordination status
# =============================================================================
func is_combat_active() -> bool: return combat_active
func is_system_ready() -> bool: return _system_ready

func get_combat_status() -> Dictionary:
	return {
		"system_ready": _system_ready,
		"combat_active": combat_active,
		"coordination_only": true,
		"managers_available": {
			"turn_manager": turn_manager != null,
			"movement_controller": movement_controller != null,
			"action_controller": action_controller != null,
			"victory_manager": victory_manager != null,
			"battle_registry": battle_registry != null,
			"battle_events": battle_events != null,
			"battle_exp_storage": battle_exp_storage != null,
			"battle_exp_processor": battle_exp_processor != null
		}
	}
