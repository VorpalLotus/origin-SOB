# ============================================================================
# DEATH PROCESSOR - Comprehensive Unit Death Handling
# ============================================================================
# Role: Handle complete unit death cleanup across all systems
# Responsibilities:
#   - Remove from TileManager footprint
#   - Remove from BattleRegistry 
#   - Clean up BattleStatsNode
#   - Update BattleEventBus
#   - Trigger visual death animations
# ============================================================================

extends Node
class_name DeathProcessor

# ============================================================================
# SIGNALS
# ============================================================================
signal death_processing_started(unit_id: String)
signal death_processing_completed(unit_id: String, cleanup_summary: Dictionary)
signal unit_cleanup_failed(unit_id: String, reason: String)

# ============================================================================
# DEPENDENCIES - Injected by parent system
# ============================================================================
@export var battle_registry: BattleRegistry
@export var tile_manager: TileManager
@export var battle_events: BattleEventBus

# Optional systems (may not always be present)
var visual_manager: Node = null
var audio_manager: Node = null

# ============================================================================
# DEATH PROCESSING STATE
# ============================================================================
var _processing_deaths: Dictionary = {}  # unit_id -> processing_start_time
var _death_queue: Array[String] = []     # Queue for batch processing
var _cleanup_summaries: Dictionary = {}   # unit_id -> cleanup_details

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	name = "DeathProcessor"
	print("💀 DeathProcessor: Initialized")

func set_services(services: Dictionary) -> void:
	"""Dependency injection"""
	battle_registry = services.get("BattleRegistry")
	tile_manager = services.get("TileManager") 
	battle_events = services.get("BattleEventBus")
	visual_manager = services.get("VisualManager")
	audio_manager = services.get("AudioManager")
	
	if not battle_registry or not tile_manager or not battle_events:
		push_error("💀 DeathProcessor: Missing critical dependencies!")
		return
	
	_connect_to_events()
	print("💀 DeathProcessor: Dependencies injected and events connected")

func _connect_to_events():
	if battle_events:
		if battle_events.has_signal("unit_died"):
			battle_events.unit_died.connect(_on_unit_died)
			print("💀 DeathProcessor: Connected to unit_died signal")
		else:
			print("💀 DeathProcessor: unit_died signal not found!")
	else:
		print("💀 DeathProcessor: No battle_events reference!")
# ============================================================================
# MAIN DEATH PROCESSING PIPELINE
# ============================================================================
func process_unit_death(unit_id: String, death_context: Dictionary = {}) -> bool:
	"""Main entry point for processing unit death"""
	
	if unit_id.is_empty():
		push_error("💀 DeathProcessor: Invalid unit_id")
		return false
	
	if _processing_deaths.has(unit_id):
		print("⚠️ DeathProcessor: Already processing death for %s" % unit_id)
		return true
	
	print("💀 DeathProcessor: Starting death processing for %s" % unit_id)
	death_processing_started.emit(unit_id)
	
	_processing_deaths[unit_id] = Time.get_ticks_msec()
	var cleanup_summary = {}
	var success = true
	
	# 1. Remove from TileManager (clear footprint)
	var tile_cleanup = _cleanup_tile_manager(unit_id)
	cleanup_summary["tile_manager"] = tile_cleanup
	if not tile_cleanup.success:
		success = false
	
	# 2. Clean up BattleStatsNode (before removing from registry)
	var stats_cleanup = _cleanup_battle_stats_node(unit_id)
	cleanup_summary["battle_stats_node"] = stats_cleanup
	if not stats_cleanup.success:
		success = false
	
	# 3. Remove from BattleRegistry
	var registry_cleanup = _cleanup_battle_registry(unit_id)
	cleanup_summary["battle_registry"] = registry_cleanup
	if not registry_cleanup.success:
		success = false
	
	# 4. Trigger visual death effects (optional)
	var visual_cleanup = _trigger_death_visuals(unit_id, death_context)
	cleanup_summary["visual_effects"] = visual_cleanup
	
	# 5. Update BattleEventBus with final death notification
	var event_cleanup = _notify_death_completed(unit_id, death_context, cleanup_summary)
	cleanup_summary["event_notification"] = event_cleanup
	
	# 6. Store cleanup summary and finish
	cleanup_summary["overall_success"] = success
	cleanup_summary["processing_time_ms"] = Time.get_ticks_msec() - _processing_deaths[unit_id]
	_cleanup_summaries[unit_id] = cleanup_summary
	
	_processing_deaths.erase(unit_id)
	
	if success:
		print("✅ DeathProcessor: Successfully processed death for %s" % unit_id)
		death_processing_completed.emit(unit_id, cleanup_summary)
	else:
		print("❌ DeathProcessor: Death processing failed for %s" % unit_id)
		unit_cleanup_failed.emit(unit_id, "partial_cleanup_failure")
	
	return success

# ============================================================================
# CLEANUP METHODS - Individual system cleanup
# ============================================================================
func _cleanup_tile_manager(unit_id: String) -> Dictionary:
	"""Remove unit from TileManager"""
	var result = {"success": false, "details": "", "footprint_cleared": []}
	
	if not tile_manager:
		result.details = "No TileManager reference"
		return result
	
	# Get footprint before clearing for logging
	var old_footprint = tile_manager.get_unit_footprint(unit_id)
	result.footprint_cleared = old_footprint
	
	# Remove from TileManager
	var removed = tile_manager.remove_unit(unit_id)
	
	if removed:
		result.success = true
		result.details = "Cleared footprint of %d tiles" % old_footprint.size()
		print("🗺️ DeathProcessor: Cleared %s from TileManager (%d tiles)" % [unit_id, old_footprint.size()])
	else:
		result.details = "Unit not found in TileManager or already removed"
		print("⚠️ DeathProcessor: %s was not in TileManager" % unit_id)
		# This is not necessarily an error - unit might not have been placed yet
		result.success = true
	
	return result

func _cleanup_battle_stats_node(unit_id: String) -> Dictionary:
	"""Clean up BattleStatsNode"""
	var result = {"success": false, "details": "", "stats_snapshot": {}}
	
	if not battle_registry:
		result.details = "No BattleRegistry reference"
		return result
	
	var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
	
	if not battle_stats_node:
		result.success = true
		result.details = "No BattleStatsNode found (already cleaned up)"
		return result
	
	# Capture final stats for logging
	if battle_stats_node.stats:
		result.stats_snapshot = {
			"final_hp": battle_stats_node.stats.current_hp,
			"max_hp": battle_stats_node.stats.max_hp,
			"final_shield": battle_stats_node.get_current_shield() if battle_stats_node.has_method("get_current_shield") else 0
		}
	
	# BattleStatsNode cleanup will be handled by BattleRegistry.unregister_unit()
	# We just verify it exists here
	result.success = true
	result.details = "BattleStatsNode found and ready for cleanup"
	print("📊 DeathProcessor: BattleStatsNode for %s ready for cleanup" % unit_id)
	
	return result

func _cleanup_battle_registry(unit_id: String) -> Dictionary:
	"""Remove unit from BattleRegistry"""
	var result = {"success": false, "details": "", "was_player": false, "was_enemy": false}
	
	if not battle_registry:
		result.details = "No BattleRegistry reference"
		return result
	
	# Check faction before removal
	result.was_player = battle_registry.is_player_unit(unit_id)
	result.was_enemy = battle_registry.is_enemy_unit(unit_id)
	
	# Check if unit exists
	if not battle_registry.has_unit(unit_id):
		result.success = true
		result.details = "Unit not in BattleRegistry (already removed)"
		return result
	
	# Remove from registry (this also cleans up BattleStatsNode)
	battle_registry.unregister_unit(unit_id)
	
	# Verify removal
	if not battle_registry.has_unit(unit_id):
		result.success = true
		var faction = "player" if result.was_player else "enemy"
		result.details = "Successfully removed from BattleRegistry (%s)" % faction
		print("📋 DeathProcessor: Removed %s from BattleRegistry (%s)" % [unit_id, faction])
	else:
		result.details = "Failed to remove from BattleRegistry"
		print("❌ DeathProcessor: Failed to remove %s from BattleRegistry" % unit_id)
	
	return result

func _trigger_death_visuals(unit_id: String, death_context: Dictionary) -> Dictionary:
	"""Trigger visual death effects"""
	var result = {"success": true, "details": "", "effects_triggered": []}
	
	# This is optional - don't fail if visual manager is missing
	if not visual_manager:
		result.details = "No visual manager - skipping death animations"
		return result
	
	# Trigger death animation if visual manager supports it
	if visual_manager.has_method("play_death_animation"):
		visual_manager.play_death_animation(unit_id, death_context)
		result.effects_triggered.append("death_animation")
	
	# Trigger death particles if supported
	if visual_manager.has_method("play_death_particles"):
		visual_manager.play_death_particles(unit_id)
		result.effects_triggered.append("death_particles")
	
	# Trigger audio death sound
	if audio_manager and audio_manager.has_method("play_death_sound"):
		audio_manager.play_death_sound(unit_id)
		result.effects_triggered.append("death_sound")
	
	if result.effects_triggered.size() > 0:
		result.details = "Triggered: %s" % ", ".join(result.effects_triggered)
		print("🎭 DeathProcessor: Triggered death effects for %s: %s" % [unit_id, result.details])
	else:
		result.details = "No death effects available or triggered"
	
	return result

func _notify_death_completed(unit_id: String, death_context: Dictionary, cleanup_summary: Dictionary) -> Dictionary:
	var result = {"success": true, "details": "Death processing completed"}

	# ✅ Tell UnitVisualController to clean up visual node
	if battle_events and battle_events.has_signal("unit_removed"):
		battle_events.emit_signal("unit_removed", unit_id)

	print("✅ DeathProcessor: Death processing completed for %s" % unit_id)
	return result

# ============================================================================
# EVENT HANDLERS - React to death events
# ============================================================================
func _on_unit_died(unit_id: String, cause: Variant, last_attacker: Variant):
	"""Handle unit_died event from BattleStatsNode"""
	print("DeathProcessor: Received unit_died event for %s" % unit_id)
	
	var death_context = {
		"cause": str(cause) if cause else "unknown",
		"last_attacker": str(last_attacker) if last_attacker else "",
		"death_source": "unit_died_event"
	}
	
	# Process death with slight delay to ensure all systems have processed the death
	await get_tree().process_frame
	process_unit_death(unit_id, death_context)

# ============================================================================
# BATCH PROCESSING - For multiple deaths
# ============================================================================
func queue_unit_for_death_processing(unit_id: String):
	"""Add unit to death processing queue"""
	if unit_id not in _death_queue:
		_death_queue.append(unit_id)
		print("💀 DeathProcessor: Queued %s for death processing" % unit_id)

func process_death_queue():
	"""Process all queued deaths"""
	if _death_queue.is_empty():
		return
	
	print("💀 DeathProcessor: Processing death queue (%d units)" % _death_queue.size())
	
	var processed_units = []
	
	for unit_id in _death_queue:
		var success = process_unit_death(unit_id, {"death_source": "batch_processing"})
		if success:
			processed_units.append(unit_id)
		await get_tree().process_frame  # Spread processing across frames
	
	# Clear processed units from queue
	for unit_id in processed_units:
		_death_queue.erase(unit_id)
	
	print("💀 DeathProcessor: Completed batch processing (%d processed)" % processed_units.size())

# ============================================================================
# PUBLIC API
# ============================================================================
func is_processing_death(unit_id: String) -> bool:
	"""Check if unit death is currently being processed"""
	return _processing_deaths.has(unit_id)

func get_cleanup_summary(unit_id: String) -> Dictionary:
	"""Get cleanup summary for a processed unit"""
	return _cleanup_summaries.get(unit_id, {})

func force_cleanup_unit(unit_id: String) -> bool:
	"""Force cleanup of a unit (emergency cleanup)"""
	print("🚨 DeathProcessor: Force cleanup requested for %s" % unit_id)
	return process_unit_death(unit_id, {"death_source": "force_cleanup", "emergency": true})

func get_death_processing_status() -> Dictionary:
	"""Get current death processing status"""
	return {
		"currently_processing": _processing_deaths.keys(),
		"death_queue": _death_queue.duplicate(),
		"processed_units": _cleanup_summaries.keys(),
		"active_processing_count": _processing_deaths.size()
	}

# ============================================================================
# CLEANUP AND VALIDATION
# ============================================================================
func cleanup_all_processing_state():
	"""Clear all processing state (for battle end)"""
	_processing_deaths.clear()
	_death_queue.clear()
	_cleanup_summaries.clear()
	print("💀 DeathProcessor: Cleared all processing state")

func validate_system_integrity() -> Dictionary:
	"""Validate death processor integrity"""
	var issues = []
	
	if not battle_registry:
		issues.append("Missing BattleRegistry")
	
	if not tile_manager:
		issues.append("Missing TileManager")
	
	if not battle_events:
		issues.append("Missing BattleEventBus")
	
	# Check for stuck processing
	var stuck_processing = []
	var current_time = Time.get_ticks_msec()
	for unit_id in _processing_deaths.keys():
		var processing_time = current_time - _processing_deaths[unit_id]
		if processing_time > 5000:  # 5 seconds
			stuck_processing.append(unit_id)
	
	if stuck_processing.size() > 0:
		issues.append("Stuck processing: %s" % stuck_processing)
	
	return {
		"valid": issues.is_empty(),
		"issues": issues,
		"stuck_processing": stuck_processing,
		"processing_count": _processing_deaths.size(),
		"queue_size": _death_queue.size()
	}

# ============================================================================
# DEBUG
# ============================================================================
func debug_death_processor():
	"""Debug information about death processor state"""
	print("=== DEATH PROCESSOR DEBUG ===")
	print("Currently processing: %s" % _processing_deaths.keys())
	print("Death queue: %s" % _death_queue)
	print("Processed units: %d" % _cleanup_summaries.size())
	
	print("Dependencies:")
	print("  BattleRegistry: %s" % (battle_registry != null))
	print("  TileManager: %s" % (tile_manager != null))
	print("  BattleEventBus: %s" % (battle_events != null))
	print("  VisualManager: %s" % (visual_manager != null))
	
	var validation = validate_system_integrity()
	print("System integrity: %s" % ("VALID" if validation.valid else "INVALID"))
	if not validation.valid:
		print("Issues: %s" % validation.issues)
	
	print("=============================")
