# ============================================================================
# EFFECTS MANAGER - Unified Turn-Based Effects Only
# ============================================================================
# Role: Coordinate turn-based effects processing in sequence:
#       1) StatusEffectsManager (DoT/HoT, status durations)
#       2) PassiveAbilitiesManager (equipment bonuses, auras, reactions)
#       3) TileEffectTicker (scheduled tile effect processing)
# 
# NO faction-based processing - all effects are unified across all living units
# ============================================================================

extends Node
class_name EffectsManager

# ============================================================================
# SUBSYSTEM REFERENCES - Only turn-based effects
# ============================================================================
@export var status_effects_manager: StatusEffectsManager
@export var passive_abilities_manager: PassiveAbilitiesManager
@export var tile_effect_ticker: TileEffectTicker

# ============================================================================
# DEPENDENCIES
# ============================================================================
@export var battle_registry: BattleRegistry
@export var battle_events: BattleEventBus

# ============================================================================
# PROCESSING STATE
# ============================================================================
var processing_active: bool = false
var current_phase: String = ""
var _order: Array[String] = []
var _index: int = -1
var _step_timer_seconds: float = 10.0
var _pending_subsystem: String = ""
var _timeout_timer: Timer = null

# ============================================================================
# SIGNALS
# ============================================================================
signal effects_processing_started(phase: String)
signal effects_processing_completed(phase: String)
signal subsystem_completed(subsystem: String)

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	print("EffectsManager: Initializing unified turn-based effects coordinator")
	_setup_timeout_timer()
	_connect_subsystem_signals()

func _setup_timeout_timer() -> void:
	_timeout_timer = Timer.new()
	_timeout_timer.wait_time = _step_timer_seconds
	_timeout_timer.one_shot = true
	_timeout_timer.timeout.connect(_on_step_timeout)
	add_child(_timeout_timer)

func _connect_subsystem_signals() -> void:
	"""Connect to subsystem completion signals with validation"""
	print("EffectsManager: Connecting to subsystem signals...")
	
	# StatusEffectsManager - Direct connection only
	if status_effects_manager and status_effects_manager.has_signal("processing_completed"):
		if not status_effects_manager.processing_completed.is_connected(_on_status_completed):
			status_effects_manager.processing_completed.connect(_on_status_completed)
			print("EffectsManager: ✓ Connected to StatusEffectsManager.processing_completed")
		else:
			print("EffectsManager: ✓ Already connected to StatusEffectsManager.processing_completed")
	else:
		print("EffectsManager: ⚠ StatusEffectsManager missing or no processing_completed signal")

	# PassiveAbilitiesManager - Direct connection only
	if passive_abilities_manager and passive_abilities_manager.has_signal("processing_completed"):
		if not passive_abilities_manager.processing_completed.is_connected(_on_passive_completed):
			passive_abilities_manager.processing_completed.connect(_on_passive_completed)
			print("EffectsManager: ✓ Connected to PassiveAbilitiesManager.processing_completed")
		else:
			print("EffectsManager: ✓ Already connected to PassiveAbilitiesManager.processing_completed")
	else:
		print("EffectsManager: ⚠ PassiveAbilitiesManager missing or no processing_completed signal")

	# TileEffectTicker - Direct connection only
	if tile_effect_ticker and tile_effect_ticker.has_signal("processing_completed"):
		if not tile_effect_ticker.processing_completed.is_connected(_on_tile_completed):
			tile_effect_ticker.processing_completed.connect(_on_tile_completed)
			print("EffectsManager: ✓ Connected to TileEffectTicker.processing_completed")
		else:
			print("EffectsManager: ✓ Already connected to TileEffectTicker.processing_completed")
	else:
		print("EffectsManager: ⚠ TileEffectTicker missing or no processing_completed signal")

# ============================================================================
# PUBLIC API
# ============================================================================
func process_effects_phase() -> void:
	"""Process unified turn-based effects for all living units"""
	if processing_active:
		print("EffectsManager: Already processing; ignoring new start")
		return

	print("EffectsManager: Starting unified turn-based effects processing")
	processing_active = true
	current_phase = "effects"

	# Build ordered list - only include available and compatible subsystems
	_order.clear()
	
	if status_effects_manager and status_effects_manager.has_method("process_effects_phase"):
		_order.append("StatusEffectsManager")
	else:
		print("EffectsManager: StatusEffectsManager unavailable - skipping")
		
	if passive_abilities_manager and passive_abilities_manager.has_method("process_effects_phase"):
		_order.append("PassiveAbilitiesManager")
	else:
		print("EffectsManager: PassiveAbilitiesManager unavailable - skipping")
		
	if tile_effect_ticker and tile_effect_ticker.has_method("process_effects_phase"):
		_order.append("TileEffectTicker")
	else:
		print("EffectsManager: TileEffectTicker unavailable - skipping")

	if _order.is_empty():
		print("EffectsManager: No available unified effect subsystems - completing immediately")
		_complete_effects_processing()
		return

	print("EffectsManager: Processing order: %s" % [_order])
	effects_processing_started.emit(current_phase)
	_index = -1
	_next_subsystem_step()

# ============================================================================
# STEP DRIVER
# ============================================================================
func _next_subsystem_step() -> void:
	_index += 1

	# Done?
	if _index >= len(_order):
		print("EffectsManager: All unified effects completed")
		_complete_effects_processing()
		return

	_pending_subsystem = _order[_index]
	print("EffectsManager: Starting subsystem %d/%d -> %s" % [
		_index + 1, len(_order), _pending_subsystem
	])

	# Start the subsystem
	match _pending_subsystem:
		"StatusEffectsManager":
			_start_status_effects()
		"PassiveAbilitiesManager":
			_start_passive_effects()
		"TileEffectTicker":
			_start_tile_effects()
		_:
			print("EffectsManager: Unknown subsystem '%s', skipping" % _pending_subsystem)
			_advance_to_next_subsystem(_pending_subsystem)
			return

	# Start timeout timer
	_start_step_timeout()

func _start_status_effects() -> void:
	if not status_effects_manager:
		print("EffectsManager: StatusEffectsManager missing; skipping")
		_advance_to_next_subsystem("StatusEffectsManager")
		return

	if status_effects_manager.has_method("process_effects_phase"):
		print("EffectsManager: Starting StatusEffectsManager unified processing")
		status_effects_manager.process_effects_phase()
	else:
		print("EffectsManager: StatusEffectsManager missing process_effects_phase; skipping")
		_advance_to_next_subsystem("StatusEffectsManager")

func _start_passive_effects() -> void:
	if not passive_abilities_manager:
		print("EffectsManager: PassiveAbilitiesManager missing; skipping")
		_advance_to_next_subsystem("PassiveAbilitiesManager")
		return

	if passive_abilities_manager.has_method("process_effects_phase"):
		print("EffectsManager: Starting PassiveAbilitiesManager unified processing")
		passive_abilities_manager.process_effects_phase()
	else:
		print("EffectsManager: PassiveAbilitiesManager missing process_effects_phase; skipping")
		_advance_to_next_subsystem("PassiveAbilitiesManager")

func _start_tile_effects() -> void:
	if not tile_effect_ticker:
		print("EffectsManager: TileEffectTicker missing; skipping")
		_advance_to_next_subsystem("TileEffectTicker")
		return

	if tile_effect_ticker.has_method("process_effects_phase"):
		print("EffectsManager: Starting TileEffectTicker unified processing")
		tile_effect_ticker.process_effects_phase()
	else:
		print("EffectsManager: TileEffectTicker missing process_effects_phase; skipping")
		_advance_to_next_subsystem("TileEffectTicker")

func _advance_to_next_subsystem(subsystem_name: String) -> void:
	if _timeout_timer and _timeout_timer.time_left > 0:
		_timeout_timer.stop()
	
	subsystem_completed.emit(subsystem_name)
	_next_subsystem_step()

func _start_step_timeout() -> void:
	if _timeout_timer:
		_timeout_timer.wait_time = _step_timer_seconds
		_timeout_timer.start()

func _on_step_timeout() -> void:
	if processing_active and not _pending_subsystem.is_empty():
		print("EffectsManager: TIMEOUT waiting for %s -> advancing (subsystem may be stuck)" % _pending_subsystem)
		var timed_out_subsystem = _pending_subsystem
		_advance_to_next_subsystem(timed_out_subsystem)

# ============================================================================
# COMPLETION SIGNAL HANDLERS - Unified Only
# ============================================================================
func _on_status_completed(phase: String = "") -> void:
	_on_subsystem_completed("StatusEffectsManager")

func _on_passive_completed(phase: String = "") -> void:
	_on_subsystem_completed("PassiveAbilitiesManager")

func _on_tile_completed(phase: String = "") -> void:
	_on_subsystem_completed("TileEffectTicker")

func _on_subsystem_completed(name: String) -> void:
	if not processing_active:
		print("EffectsManager: Received completion from %s while not processing (ignored)" % name)
		return
		
	# Only react if this is the subsystem we're currently waiting on
	if name != _pending_subsystem:
		print("EffectsManager: Received completion from %s while waiting on %s (ignored)" % 
			  [name, _pending_subsystem])
		return

	print("EffectsManager: %s unified processing completed" % name)
	_advance_to_next_subsystem(name)

# ============================================================================
# COMPLETION
# ============================================================================
func _complete_effects_processing() -> void:
	if not processing_active:
		return
		
	# Stop any running timeout timer
	if _timeout_timer and _timeout_timer.time_left > 0:
		_timeout_timer.stop()
		
	var finishing_phase := current_phase
	processing_active = false
	current_phase = ""
	_order.clear()
	_index = -1
	_pending_subsystem = ""

	print("EffectsManager: Completed unified turn-based effects processing")
	
	# Signal completion
	effects_processing_completed.emit(finishing_phase)
	
	# Also signal BattleEventBus if available
	if battle_events and battle_events.has_signal("effects_phase_completed"):
		battle_events.effects_phase_completed.emit()

# ============================================================================
# STATUS AND DEBUG
# ============================================================================
func is_processing_effects() -> bool:
	return processing_active

func get_processing_status() -> Dictionary:
	var subsystem_status = {}
	
	# Check each subsystem's availability and compatibility
	if status_effects_manager:
		subsystem_status["StatusEffectsManager"] = {
			"available": true,
			"has_method": status_effects_manager.has_method("process_effects_phase"),
			"has_signal": status_effects_manager.has_signal("processing_completed"),
			"is_processing": status_effects_manager.has_method("is_processing_status_effects") and status_effects_manager.is_processing_status_effects()
		}
	else:
		subsystem_status["StatusEffectsManager"] = {"available": false}
	
	if passive_abilities_manager:
		subsystem_status["PassiveAbilitiesManager"] = {
			"available": true,
			"has_method": passive_abilities_manager.has_method("process_effects_phase"),
			"has_signal": passive_abilities_manager.has_signal("processing_completed"),
			"is_processing": passive_abilities_manager.has_method("is_processing_abilities") and passive_abilities_manager.is_processing_abilities()
		}
	else:
		subsystem_status["PassiveAbilitiesManager"] = {"available": false}
	
	if tile_effect_ticker:
		subsystem_status["TileEffectTicker"] = {
			"available": true,
			"has_method": tile_effect_ticker.has_method("process_effects_phase"),
			"has_signal": tile_effect_ticker.has_signal("processing_completed"),
			"is_processing": tile_effect_ticker.has_method("is_processing_tile_effects") and tile_effect_ticker.is_processing_tile_effects()
		}
	else:
		subsystem_status["TileEffectTicker"] = {"available": false}
	
	return {
		"processing_active": processing_active,
		"current_phase": current_phase,
		"order": _order.duplicate(),
		"index": _index,
		"waiting_on": _pending_subsystem,
		"timeout_active": _timeout_timer != null and _timeout_timer.time_left > 0,
		"timeout_remaining": _timeout_timer.time_left if _timeout_timer else 0.0,
		"subsystems": subsystem_status
	}

func debug_effects_status() -> void:
	print("=== UNIFIED EFFECTS MANAGER DEBUG ===")
	var status = get_processing_status()
	
	print("Processing State:")
	print("  Active: %s" % status.processing_active)
	print("  Phase: %s" % status.current_phase)
	print("  Order: %s" % status.order)
	print("  Index: %d" % status.index)
	print("  Waiting on: %s" % status.waiting_on)
	print("  Timeout: %s (%.1fs remaining)" % [status.timeout_active, status.timeout_remaining])
	
	print("Subsystem Status:")
	for subsystem_name in status.subsystems:
		var subsys = status.subsystems[subsystem_name]
		if subsys.available:
			var compat = "✓" if (subsys.has_method and subsys.has_signal) else "✗"
			var proc = "PROCESSING" if subsys.get("is_processing", false) else "idle"
			print("  %s %s [%s] (method:%s signal:%s)" % [
				compat, subsystem_name, proc, 
				"✓" if subsys.has_method else "✗",
				"✓" if subsys.has_signal else "✗"
			])
		else:
			print("  ✗ %s [NOT AVAILABLE]" % subsystem_name)
	
	print("Dependencies:")
	print("  BattleRegistry: %s" % (battle_registry != null))
	print("  BattleEventBus: %s" % (battle_events != null))
	print("  Timer: %s" % (_timeout_timer != null))
	print("=======================================")

func test_subsystem_integration() -> void:
	"""Test that all subsystems are properly integrated for unified processing"""
	print("EffectsManager: Testing unified subsystem integration...")
	
	var issues = []
	
	# Test StatusEffectsManager
	if status_effects_manager:
		if not status_effects_manager.has_method("process_effects_phase"):
			issues.append("StatusEffectsManager missing process_effects_phase method")
		if not status_effects_manager.has_signal("processing_completed"):
			issues.append("StatusEffectsManager missing processing_completed signal")
	else:
		issues.append("StatusEffectsManager not assigned")
	
	# Test PassiveAbilitiesManager
	if passive_abilities_manager:
		if not passive_abilities_manager.has_method("process_effects_phase"):
			issues.append("PassiveAbilitiesManager missing process_effects_phase method")
		if not passive_abilities_manager.has_signal("processing_completed"):
			issues.append("PassiveAbilitiesManager missing processing_completed signal")
	else:
		issues.append("PassiveAbilitiesManager not assigned")
	
	# Test TileEffectTicker
	if tile_effect_ticker:
		if not tile_effect_ticker.has_method("process_effects_phase"):
			issues.append("TileEffectTicker missing process_effects_phase method")
		if not tile_effect_ticker.has_signal("processing_completed"):
			issues.append("TileEffectTicker missing processing_completed signal")
	else:
		issues.append("TileEffectTicker not assigned")
	
	if issues.is_empty():
		print("  SUCCESS: All subsystems properly integrated for unified processing")
	else:
		print("  ISSUES FOUND:")
		for issue in issues:
			print("    - %s" % issue)
	
	print("  Integration test completed")
