# ============================================================================
# EFFECTS MANAGER INTEGRATION CONTRACT
# ============================================================================
# This subsystem is managed by EffectsManager during turn-based effects processing.
# To ensure proper integration, this subsystem MUST implement the following:
#
# REQUIRED METHODS:
# ----------------
# process_effects_phase() -> void
#   - Main entry point called by EffectsManager
#   - Should process effects for ALL living units (unified processing)
#   - Must be non-blocking and complete within reasonable time
#   - Should handle the case where no living units exist gracefully
#
# REQUIRED SIGNALS:
# ----------------
# signal processing_completed(phase: String)
#   - MUST emit this when process_effects_phase() completes
#   - Parameter should be "effects" or the phase name
#   - EffectsManager waits for this signal to advance to next subsystem
#   - Failure to emit this signal will cause EffectsManager to timeout (10s default)
# ============================================================================

# ============================================================================
# TILE EFFECT TICKER - Pure Scheduling Wrapper
# ============================================================================
# Role: Schedule tile effect processing during turn phases
# Responsibilities:
#   - Implement EffectsManager contract (process_effects_phase + signals)
#   - Delegate all tile effect logic to TileEffectsManager
#   - Handle timing and scheduling only - NO effect logic
#   - NO faction-based processing - unified effects only
# ============================================================================

extends Node
class_name TileEffectTicker

# ============================================================================
# SIGNALS - Required by EffectsManager contract
# ============================================================================
signal processing_completed(phase: String)

# ============================================================================
# DEPENDENCIES - Minimal set for scheduling
# ============================================================================
@export var tile_effects_manager: Node
@export var battle_registry: BattleRegistry

# ============================================================================
# PROCESSING STATE
# ============================================================================
var processing_active: bool = false
var _safety_timer: Timer = null

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	name = "TileEffectTicker"
	_setup_safety_timer()
	print("TileEffectTicker: Unified effects scheduling wrapper ready")

func _setup_safety_timer() -> void:
	_safety_timer = Timer.new()
	_safety_timer.wait_time = 8.0  # Slightly less than EffectsManager's 10s timeout
	_safety_timer.one_shot = true
	_safety_timer.timeout.connect(_on_safety_timeout)
	add_child(_safety_timer)

# ============================================================================
# EFFECTS MANAGER CONTRACT IMPLEMENTATION
# ============================================================================
func process_effects_phase() -> void:
	"""Main entry point called by EffectsManager - implements required contract"""
	if processing_active:
		print("TileEffectTicker: Already processing; ignoring")
		processing_completed.emit("effects")
		return
	
	processing_active = true
	
	# Validate dependencies
	if not _validate_dependencies():
		_complete_processing_with_error("Missing dependencies")
		return
	
	# Get living units count for logging
	var living_units = _get_living_units()
	print("TileEffectTicker: Starting unified tile effects processing for %d units" % living_units.size())
	
	# Handle no units case gracefully
	if living_units.is_empty():
		print("TileEffectTicker: No living units - completing immediately")
		_complete_processing()
		return
	
	# DELEGATE to TileEffectsManager with timeout protection
	if tile_effects_manager.has_method("process_effects_phase"):
		print("TileEffectTicker: Delegating to TileEffectsManager.process_effects_phase()")
		
		# Connect to completion signal
		var signal_connected = _ensure_tile_manager_signal_connected()
		
		if signal_connected:
			# Start safety timer in case TileEffectsManager never signals completion
			_start_safety_timer()
			
			# Delegate the actual work
			tile_effects_manager.process_effects_phase()
		else:
			print("TileEffectTicker: Could not connect to TileEffectsManager signals - completing immediately")
			_complete_processing_with_error("Signal connection failed")
	else:
		print("TileEffectTicker: TileEffectsManager missing process_effects_phase method")
		_complete_processing_with_error("TileEffectsManager method unavailable")

# ============================================================================
# TILE EFFECTS MANAGER SIGNAL HANDLING - Unified Only
# ============================================================================
func _ensure_tile_manager_signal_connected() -> bool:
	"""Ensure we're connected to TileEffectsManager completion signals"""
	if not tile_effects_manager:
		return false
	
	# ONLY connect to unified processing completion signal
	if tile_effects_manager.has_signal("processing_completed"):
		if not tile_effects_manager.processing_completed.is_connected(_on_tile_effects_completed):
			tile_effects_manager.processing_completed.connect(_on_tile_effects_completed)
			print("TileEffectTicker: Connected to unified processing_completed signal")
			return true
		return true  # Already connected
	
	print("TileEffectTicker: TileEffectsManager missing required processing_completed signal")
	return false

func _on_tile_effects_completed(phase: String = "") -> void:
	"""Handle TileEffectsManager unified completion - forward to EffectsManager"""
	if processing_active:
		print("TileEffectTicker: TileEffectsManager unified processing completed - forwarding completion")
		_complete_processing()

# ============================================================================
# SAFETY TIMER - Prevent hanging if TileEffectsManager fails
# ============================================================================
func _start_safety_timer() -> void:
	if _safety_timer:
		_safety_timer.start()
		print("TileEffectTicker: Started 8s safety timer")

func _stop_safety_timer() -> void:
	if _safety_timer and _safety_timer.time_left > 0:
		_safety_timer.stop()

func _on_safety_timeout() -> void:
	if processing_active:
		print("TileEffectTicker: SAFETY TIMEOUT - TileEffectsManager didn't complete within 8s")
		_complete_processing_with_error("TileEffectsManager timeout")

# ============================================================================
# COMPLETION HANDLING
# ============================================================================
func _complete_processing() -> void:
	"""Complete processing and signal EffectsManager"""
	if not processing_active:
		return
	
	_stop_safety_timer()
	processing_active = false
	print("TileEffectTicker: Completed unified tile effects processing")
	processing_completed.emit("effects")

func _complete_processing_with_error(reason: String) -> void:
	"""Complete processing with error - still signal to prevent EffectsManager hang"""
	if not processing_active:
		return
	
	_stop_safety_timer()
	processing_active = false
	print("TileEffectTicker: Completed with error: %s" % reason)
	processing_completed.emit("effects")

# ============================================================================
# VALIDATION AND UTILITIES
# ============================================================================
func _validate_dependencies() -> bool:
	"""Validate required dependencies are available"""
	var missing: Array[String] = []
	
	if not tile_effects_manager:
		missing.append("TileEffectsManager")
	if not battle_registry:
		missing.append("BattleRegistry")
	
	if not missing.is_empty():
		print("TileEffectTicker: Missing dependencies: %s" % ", ".join(missing))
		return false
	
	return true

func _get_living_units() -> Array[String]:
	"""Get living units from battle registry"""
	if not battle_registry:
		return []
	
	return battle_registry.get_living_units()

# ============================================================================
# STATUS AND DEBUG - Required for integration debugging
# ============================================================================
func is_processing_tile_effects() -> bool:
	"""Check if currently processing tile effects"""
	return processing_active

func get_ticker_status() -> Dictionary:
	"""Get ticker status for debugging"""
	return {
		"processing_active": processing_active,
		"has_tile_effects_manager": tile_effects_manager != null,
		"has_battle_registry": battle_registry != null,
		"living_units_count": _get_living_units().size(),
		"safety_timer_active": _safety_timer != null and _safety_timer.time_left > 0
	}

func debug_ticker_state() -> void:
	"""Debug ticker state and dependencies"""
	print("=== TILE EFFECT TICKER DEBUG ===")
	var status = get_ticker_status()
	for key in status.keys():
		print("%s: %s" % [key, status[key]])
	
	if tile_effects_manager:
		print("TileEffectsManager info:")
		print("  Name: %s" % tile_effects_manager.name)
		print("  Has process_effects_phase: %s" % tile_effects_manager.has_method("process_effects_phase"))
		print("  Has processing_completed signal: %s" % tile_effects_manager.has_signal("processing_completed"))
		
		# Check for legacy signals that should NOT be used
		var legacy_signals = []
		if tile_effects_manager.has_signal("faction_effects_completed"):
			legacy_signals.append("faction_effects_completed")
		if tile_effects_manager.has_signal("player_effects_completed"):
			legacy_signals.append("player_effects_completed")
		if tile_effects_manager.has_signal("enemy_effects_completed"):
			legacy_signals.append("enemy_effects_completed")
		
		if not legacy_signals.is_empty():
			print("  WARNING: Found legacy faction signals (should not be used): %s" % legacy_signals)
	else:
		print("TileEffectsManager: NOT AVAILABLE")
	
	print("=================================")

# ============================================================================
# MANUAL CONTROL - For testing and debugging
# ============================================================================
func force_complete_processing(reason: String = "manual") -> void:
	"""Force complete processing - for testing/debugging"""
	if processing_active:
		print("TileEffectTicker: Force completing (%s)" % reason)
		_complete_processing_with_error("force_completed: " + reason)

func test_delegation() -> void:
	"""Test that delegation to TileEffectsManager works"""
	print("TileEffectTicker: Testing unified delegation capabilities...")
	
	if not tile_effects_manager:
		print("  FAIL: No TileEffectsManager reference")
		return
	
	print("  TileEffectsManager found: %s" % tile_effects_manager.name)
	print("  Has process_effects_phase: %s" % tile_effects_manager.has_method("process_effects_phase"))
	print("  Has unified processing_completed signal: %s" % tile_effects_manager.has_signal("processing_completed"))
	
	# Check for problematic legacy signals
	var legacy_issues = []
	if not tile_effects_manager.has_signal("processing_completed"):
		legacy_issues.append("Missing required processing_completed signal")
	
	if tile_effects_manager.has_signal("faction_effects_completed"):
		legacy_issues.append("Has legacy faction_effects_completed signal")
	
	if not legacy_issues.is_empty():
		print("  ISSUES: %s" % ", ".join(legacy_issues))
		print("  TileEffectsManager needs to be updated to unified effects model")
	else:
		print("  SUCCESS: TileEffectsManager appears compatible with unified effects")
	
	print("  Delegation test completed")
