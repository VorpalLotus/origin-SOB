## ============================================================================
## PHASE MANAGER COMPONENT - Updated for New Architecture
## ============================================================================
## Pure Service Implementation - Battle Phase Sequence and Timing Authority
##
## RESPONSIBILITIES (OWNS):
## ✅ Phase sequence management (player → enemy → neutral phases)  
## ✅ Phase timing, transitions, and lifecycle events
## ✅ Turn cycle counting and progression
## ✅ Phase-level auto-advance and manual control
## ✅ Signal when all factions are exhausted (to CombatEventManager)
##
## PROVIDES TO LIFECYCLE MANAGER:
## 📤 set_phase_queue(phase_order) -> void - configure phase sequence
## 📤 start_phase_system() -> bool - begin phase-based combat
## 📤 stop_phase_system() -> void - end phase-based combat
## 📤 all_factions_exhausted() signal → CombatEventManager
#
#class_name PhaseManagerComponent
#extends Node
#
## ============================================================================
## SIGNALS - Phase flow events for CombatEventManager
## ============================================================================
#signal phase_started(faction: String, phase_data: Dictionary)
#signal phase_ended(faction: String, reason: String, phase_results: Dictionary)
#signal phase_changed(old_faction: String, new_faction: String)
#signal turn_cycle_completed(cycle_number: int)
#signal combat_round_completed(round_number: int, active_factions: Array)
#signal all_factions_exhausted()  # Emits to CombatEventManager
#
## ============================================================================
## COMPONENT REFERENCES - NEW ARCHITECTURE
## ============================================================================
#var combat_system: Node  # Parent CombatSystem for delegation
#var turn_manager: Node   # DEPENDENCY: PhaseManager depends on TurnManager
#
## ============================================================================
## PHASE STATE - Pure phase flow control
## ============================================================================
#var active_phase: String = "inactive"
#var phase_queue: Array = ["player", "enemy"]
#var current_phase_index: int = 0
#var phase_active: bool = false
#var turn_cycle_count: int = 0
#var combat_round_count: int = 0
#
## Phase timing
#var phase_start_time: int = 0
#var phase_forced_end: bool = false
#var phase_auto_advance: bool = true
#
## Recursion protection
#var _advancing_phase: bool = false
#
## ============================================================================
## INITIALIZATION - Updated for parent delegation
## ============================================================================
#func setup(parent_combat_system: Node, turn_manager_ref: Node):
	#"""Setup with reference to parent CombatSystem and TurnManager dependency"""
	#assert(parent_combat_system != null, "PhaseManager: parent_combat_system cannot be null")
	#assert(turn_manager_ref != null, "PhaseManager: turn_manager cannot be null - PhaseManager depends on TurnManager")
	#
	#combat_system = parent_combat_system
	#turn_manager = turn_manager_ref
	#
	## Validate parent has required methods
	#var required_methods = ["is_system_ready"]
	#for method in required_methods:
		#if not combat_system.has_method(method):
			#push_error("PhaseManager: Parent CombatSystem missing %s method" % method)
			#return
	#
	## CRITICAL: Enable phase manager mode in TurnManager
	#if turn_manager.has_method("set_phase_manager_mode"):
		#turn_manager.set_phase_manager_mode(true)
		#print("⏰ PhaseManager: Enabled phase manager mode in TurnManager")
	#
	## Connect to TurnManager events - CRITICAL INTEGRATION
	#_connect_to_turn_manager()
	#
	#print("⏰ PhaseManager: Component setup complete - using parent delegation")
	#print("📡 PhaseManager: Signals will be handled by CombatEventManager")
#
#func initialize_for_battle(battle_context: Dictionary) -> bool:
	#"""Initialize phase system for battle"""
	#print("⏰ PhaseManager: Initializing for battle")
	#
	## Validate system readiness
	#if not combat_system:
		#print("❌ PhaseManager: No parent CombatSystem available")
		#return false
	#
	#if not combat_system.is_system_ready():
		#print("❌ PhaseManager: Parent CombatSystem not ready")
		#return false
	#
	#if not turn_manager:
		#print("❌ PhaseManager: No TurnManager dependency available")
		#return false
	#
	#return true
#
#func start_combat():
	#"""Start combat phase"""
	#print("⏰ PhaseManager: Combat started")
#
#func end_combat():
	#"""End combat phase"""
	#print("⏰ PhaseManager: Combat ended")
	#
	## Stop phase system if it's running
	#if phase_active:
		#stop_phase_system()
#
#func _connect_to_turn_manager():
	#"""Connect to TurnManager events for phase flow control"""
	#if not turn_manager:
		#print("❌ PhaseManager: Cannot connect to TurnManager - missing reference")
		#return
		#
	## Connect to completion events
	#if turn_manager.has_signal("faction_turn_completed"):
		#if not turn_manager.faction_turn_completed.is_connected(_on_faction_turn_completed):
			#turn_manager.faction_turn_completed.connect(_on_faction_turn_completed)
			#print("🔗 PhaseManager: Connected to TurnManager.faction_turn_completed")
	#
	## Connect to status events for logging/coordination
	#if turn_manager.has_signal("faction_turn_started"):
		#if not turn_manager.faction_turn_started.is_connected(_on_faction_turn_started):
			#turn_manager.faction_turn_started.connect(_on_faction_turn_started)
			#print("🔗 PhaseManager: Connected to TurnManager.faction_turn_started")
			#
	#if turn_manager.has_signal("faction_turn_ended"):
		#if not turn_manager.faction_turn_ended.is_connected(_on_faction_turn_ended):
			#turn_manager.faction_turn_ended.connect(_on_faction_turn_ended)
			#print("🔗 PhaseManager: Connected to TurnManager.faction_turn_ended")
#
## ============================================================================
## PHASE SYSTEM CONTROL - Called by Lifecycle Manager
## ============================================================================
#func set_phase_queue(new_queue: Array):
	#"""Set new phase order (called by Lifecycle Manager)"""
	#phase_queue = new_queue.duplicate()
	#current_phase_index = 0
	#print("⏰ PhaseManager: Phase queue configured: %s" % phase_queue)
#
#func start_phase_system() -> bool:
	#"""Start phase-based combat system (called by Lifecycle Manager)"""
	#print("⏰ PhaseManager: Starting phase-based combat system")
	#
	#if phase_queue.is_empty():
		#print("❌ PhaseManager: Cannot start - no factions in phase queue")
		#return false
	#
	## Reset phase state
	#_reset_phase_state()
	#
	## Start phase system
	#phase_active = true
	#return start_first_phase()
#
#func stop_phase_system():
	#"""Stop the phase system gracefully (called by Lifecycle Manager)"""
	#print("🛑 PhaseManager: Stopping phase system")
	#
	#if active_phase != "inactive":
		#end_current_phase("system_stopped")
	#
	#phase_active = false
	#_reset_phase_state()
	#print("✅ PhaseManager: Phase system stopped")
#
#func _reset_phase_state():
	#"""Reset phase state for new operation"""
	#active_phase = "inactive"
	#current_phase_index = 0
	#turn_cycle_count = 0
	#combat_round_count = 0
	#phase_start_time = 0
	#phase_forced_end = false
	#_advancing_phase = false
#
## ============================================================================
## CORE PHASE MANAGEMENT - Delegates unit management to TurnManager
## ============================================================================
#func start_first_phase() -> bool:
	#"""Start the first faction phase"""
	#if phase_queue.is_empty():
		#print("⚠️ PhaseManager: No factions in phase queue")
		#return false
	#
	#current_phase_index = 0
	#return start_phase(phase_queue[0])
#
#func start_phase(faction: String) -> bool:
	#"""Start a faction's phase - DELEGATES to TurnManager"""
	#if not phase_active:
		#print("⚠️ PhaseManager: Cannot start phase - phase system inactive")
		#return false
	#
	#if active_phase != "inactive" and active_phase != "":
		#print("⚠️ PhaseManager: Cannot start %s phase - %s phase still active" % [faction, active_phase])
		#return false
	#
	#print("⏰ PhaseManager: Starting %s phase" % faction)
	#
	## Set phase state
	#var old_phase = active_phase
	#active_phase = faction
	#phase_start_time = Time.get_ticks_msec()
	#phase_forced_end = false
	#
	## DELEGATE: Get faction units from TurnManager (single source of truth)
	#var faction_units = []
	#if turn_manager and turn_manager.has_method("get_faction_units"):
		#faction_units = turn_manager.get_faction_units(faction)
	#
	## Prepare phase data
	#var phase_data = {
		#"faction": faction,
		#"available_units": faction_units.duplicate(),
		#"phase_start_time": phase_start_time,
		#"cycle_count": turn_cycle_count,
		#"round_count": combat_round_count
	#}
	#
	## EMIT TO COMBATEVENTMANAGER (not CombatSystem directly)
	#phase_started.emit(faction, phase_data)
	#phase_changed.emit(old_phase, faction)
	#
	## DELEGATE: Start faction turn through TurnManager
	#var success = false
	#if turn_manager and turn_manager.has_method("start_faction_turn"):
		#success = turn_manager.start_faction_turn(faction)
	#else:
		#print("❌ PhaseManager: TurnManager.start_faction_turn() not available")
		#return false
	#
	#if not success:
		#print("❌ PhaseManager: TurnManager failed to start %s faction turn" % faction)
		## Rollback phase state
		#active_phase = "inactive"
		#return false
	#
	#print("✅ PhaseManager: %s phase started, TurnManager handling unit turns" % faction)
	#return true
#
#func end_current_phase(reason: String = "manual") -> bool:
	#"""End the current active phase"""
	#if active_phase == "inactive" or active_phase.is_empty():
		#print("⚠️ PhaseManager: No active phase to end")
		#return false
	#
	## RECURSION PROTECTION: Don't end phase if already advancing
	#if _advancing_phase:
		#print("⚠️ PhaseManager: Phase already advancing, ignoring duplicate end call")
		#return false
	#
	#var ending_faction = active_phase
	#var phase_duration = Time.get_ticks_msec() - phase_start_time
	#
	#print("⏰ PhaseManager: Ending %s phase (%s)" % [ending_faction, reason])
	#
	## DELEGATE: Get completion stats from TurnManager
	#var total_units = 0
	#var completion_percentage = 100.0
	#if turn_manager and turn_manager.has_method("get_faction_units"):
		#var faction_units = turn_manager.get_faction_units(ending_faction)
		#total_units = faction_units.size()
	#
	#var phase_results = {
		#"faction": ending_faction,
		#"reason": reason,
		#"duration_ms": phase_duration,
		#"total_units": total_units,
		#"completion_percentage": completion_percentage,
		#"forced_end": phase_forced_end
	#}
	#
	## EMIT TO COMBATEVENTMANAGER (not CombatSystem directly)
	#phase_ended.emit(ending_faction, reason, phase_results)
	#
	## Reset active phase BEFORE advancing
	#active_phase = "inactive"
	#
	## Advance to next phase if system still active
	#if phase_active:
		#_advance_to_next_phase()
	#
	#print("✅ PhaseManager: %s phase ended" % ending_faction)
	#return true
#
#func force_end_current_phase() -> bool:
	#"""Force end current phase immediately"""
	#phase_forced_end = true
	#return end_current_phase("forced_end")
#
#func skip_to_phase(target_faction: String) -> bool:
	#"""Skip to specific faction's phase"""
	#if target_faction not in phase_queue:
		#print("⚠️ PhaseManager: Faction %s not in phase queue" % target_faction)
		#return false
	#
	## End current phase
	#if active_phase != "inactive":
		#end_current_phase("skipped_to_" + target_faction)
	#
	## Find target phase index
	#var target_index = phase_queue.find(target_faction)
	#if target_index != -1:
		#current_phase_index = target_index
		#return start_phase(target_faction)
	#
	#return false
#
## ============================================================================
## PHASE FLOW CONTROL - Core phase advancement logic
## ============================================================================
#func _advance_to_next_phase():
	#"""Advance to next phase in queue"""
	#
	## RECURSION PROTECTION
	#if _advancing_phase:
		#print("⚠️ PhaseManager: Already advancing phase, ignoring duplicate call")
		#return
	#
	#_advancing_phase = true
	#
	#current_phase_index += 1
	#
	## Check if we've completed a full cycle
	#if current_phase_index >= phase_queue.size():
		#current_phase_index = 0
		#turn_cycle_count += 1
		#
		## EMIT TO COMBATEVENTMANAGER
		#turn_cycle_completed.emit(turn_cycle_count)
		#
		## Check if round completed (all factions have acted)
		#combat_round_count += 1
		#var active_factions = _get_active_factions()
		#
		## EMIT TO COMBATEVENTMANAGER
		#combat_round_completed.emit(combat_round_count, active_factions)
		#
		#print("🔄 PhaseManager: Completed turn cycle %d, round %d" % [turn_cycle_count, combat_round_count])
	#
	## Start next phase
	#var next_faction = phase_queue[current_phase_index]
	#
	## DELEGATE: Check if faction has units through TurnManager
	#var faction_units = []
	#if turn_manager and turn_manager.has_method("get_faction_units"):
		#faction_units = turn_manager.get_faction_units(next_faction)
	#
	#var available_units = []
	#if turn_manager and turn_manager.has_method("_get_available_faction_units"):
		#available_units = turn_manager._get_available_faction_units(next_faction)
	#
	#if faction_units.is_empty() or available_units.is_empty():
		#var reason = "no units" if faction_units.is_empty() else "no available units"
		#print("⏩ PhaseManager: Skipping %s phase - %s" % [next_faction, reason])
		#
		## CRITICAL CHECK: Are ALL factions empty/unavailable?
		#var any_faction_available = false
		#for faction in phase_queue:
			#var faction_available_units = []
			#if turn_manager and turn_manager.has_method("_get_available_faction_units"):
				#faction_available_units = turn_manager._get_available_faction_units(faction)
			#if not faction_available_units.is_empty():
				#any_faction_available = true
				#break
		#
		#if not any_faction_available:
			#print("⚠️ PhaseManager: No factions have available units - emitting exhaustion signal")
			#_advancing_phase = false
			#
			## EMIT TO COMBATEVENTMANAGER (not CombatSystem directly)
			#all_factions_exhausted.emit()
			#return
		#
		## Continue trying other factions
		#_advancing_phase = false
		#_advance_to_next_phase()
		#return
	#
	## Clear the flag before starting new phase
	#_advancing_phase = false
	#start_phase(next_faction)
#
#func _get_active_factions() -> Array:
	#"""Get factions that still have units - DELEGATES to TurnManager"""
	#var active_factions: Array = []
	#
	#if not turn_manager or not turn_manager.has_method("get_active_factions"):
		## Fallback: check phase queue
		#return phase_queue.duplicate()
	#
	## Get active factions from TurnManager (authoritative)
	#var all_active = turn_manager.get_active_factions()
	#
	## Filter to only include factions in our phase queue
	#for faction in phase_queue:
		#if faction in all_active:
			#active_factions.append(faction)
	#
	#return active_factions
#
## ============================================================================
## TURNMANAGER EVENT HANDLERS - Clean integration without duplication
## ============================================================================
#func _on_faction_turn_completed(faction: String):
	#"""Handle TurnManager reporting faction completion - CORE INTEGRATION"""
	#print("⏰ PhaseManager: TurnManager reports %s faction completed" % faction)
	#
	## RECURSION PROTECTION: Don't process if we're already inactive
	#if active_phase == "inactive":
		#print("⚠️ PhaseManager: Ignoring completion - already inactive")
		#return
	#
	#if faction == active_phase:
		## Our active phase is complete, advance
		#print("⏰ PhaseManager: Ending current phase due to completion")
		#end_current_phase("all_units_acted")
	#else:
		#print("⚠️ PhaseManager: Got completion for %s but active phase is %s" % [faction, active_phase])
#
#func _on_faction_turn_started(faction: String, available_units: Array):
	#"""Handle TurnManager starting faction turn (coordination/logging)"""
	#print("⏰ PhaseManager: TurnManager started %s faction turn with %d units" % [faction, available_units.size()])
#
#func _on_faction_turn_ended(faction: String, reason: String):
	#"""Handle TurnManager ending faction turn (coordination/logging)"""
	#print("⏰ PhaseManager: TurnManager ended %s faction turn (%s)" % [faction, reason])
#
## ============================================================================
## PHASE QUERIES - Delegate unit queries to TurnManager
## ============================================================================
#func get_active_phase() -> String:
	#"""Get currently active phase faction"""
	#return active_phase
#
#func is_phase_active() -> bool:
	#"""Check if phase system is active"""
	#return phase_active
#
#func get_phase_queue() -> Array:
	#"""Get current phase order"""
	#return phase_queue.duplicate()
#
#func get_current_phase_progress() -> Dictionary:
	#"""Get progress of current phase - DELEGATES to TurnManager"""
	#if active_phase == "inactive":
		#return {"valid": false}
	#
	## DELEGATE: Get faction info from TurnManager
	#var total_units = 0
	#var available_units = 0
	#
	#if turn_manager:
		#if turn_manager.has_method("get_faction_count"):
			#total_units = turn_manager.get_faction_count(active_phase)
		#if turn_manager.has_method("get_available_unit_count"):
			#available_units = turn_manager.get_available_unit_count(active_phase)
	#
	#var units_acted = total_units - available_units
	#var duration = Time.get_ticks_msec() - phase_start_time
	#
	#return {
		#"valid": true,
		#"faction": active_phase,
		#"total_units": total_units,
		#"units_acted": units_acted,
		#"units_remaining": available_units,
		#"completion_percentage": (float(units_acted) / max(total_units, 1)) * 100.0,
		#"duration_ms": duration,
		#"turn_cycle": turn_cycle_count,
		#"round": combat_round_count
	#}
#
#func get_next_phase() -> String:
	#"""Get next faction in phase queue"""
	#var next_index = (current_phase_index + 1) % phase_queue.size()
	#return phase_queue[next_index] if not phase_queue.is_empty() else ""
#
## ============================================================================
## PHASE CONFIGURATION
## ============================================================================
#func add_faction_to_queue(faction: String, position: int = -1):
	#"""Add faction to phase queue"""
	#if faction in phase_queue:
		#print("⚠️ PhaseManager: Faction %s already in queue" % faction)
		#return
	#
	#if position == -1:
		#phase_queue.append(faction)
	#else:
		#phase_queue.insert(position, faction)
	#
	#print("⏰ PhaseManager: Added %s to phase queue at position %d" % [faction, position])
#
#func remove_faction_from_queue(faction: String):
	#"""Remove faction from phase queue"""
	#var index = phase_queue.find(faction)
	#if index != -1:
		#phase_queue.remove_at(index)
		#
		## Adjust current index if needed
		#if current_phase_index > index:
			#current_phase_index -= 1
		#elif current_phase_index == index and active_phase == faction:
			## Currently active faction was removed
			#end_current_phase("faction_removed")
		#
		#print("⏰ PhaseManager: Removed %s from phase queue" % faction)
#
#func set_phase_auto_advance(enabled: bool):
	#"""Enable/disable automatic phase advancement"""
	#phase_auto_advance = enabled
	#print("⏰ PhaseManager: Auto advance %s" % ("enabled" if enabled else "disabled"))
#
## ============================================================================
## STATUS AND DEBUG
## ============================================================================
#func get_status() -> String:
	#"""Get component status"""
	#if not combat_system:
		#return "missing_parent_combat_system"
	#if not combat_system.is_system_ready():
		#return "parent_system_not_ready"
	#if not turn_manager:
		#return "missing_turn_manager_dependency"
	#return "active"
#
#func debug_phase_state():
	#"""Debug current phase state"""
	#print("=== PHASE MANAGER DEBUG (NEW ARCHITECTURE) ===")
	#print("Status: %s" % get_status())
	#print("Phase Active: %s" % phase_active)
	#print("Active Phase: %s" % active_phase)
	#print("Phase Queue: %s" % phase_queue)
	#print("Current Index: %d" % current_phase_index)
	#print("Turn Cycles: %d" % turn_cycle_count)
	#print("Combat Rounds: %d" % combat_round_count)
	#print("Advancing Phase Flag: %s" % _advancing_phase)
	#print("TurnManager Connected: %s" % (turn_manager != null))
	#print("Parent CombatSystem: %s" % (combat_system != null))
	#print("Event Hierarchy: PhaseManager → CombatEventManager → CombatSystem → EventBus")
	#
	#var progress = get_current_phase_progress()
	#if progress.valid:
		#print("Current Progress: %d/%d units (%.1f%%)" % [
			#progress.units_acted, progress.total_units, progress.completion_percentage
		#])
	#
	#print("====================================================")
#
#func get_integration_info() -> Dictionary:
	#"""Get integration status with proper event hierarchy"""
	#return {
		#"component": "PhaseManager", 
		#"role": "Phase Flow Controller (Parent Delegation)",
		#"architecture": "parent_delegation",
		#"event_hierarchy": "PhaseManager → CombatEventManager → CombatSystem → EventBus",
		#"dependency": "TurnManager",
		#"parent_system": "CombatSystem",
		#"signals_emitted_to": "CombatEventManager",
		#"system_ready": combat_system.is_system_ready() if combat_system else false,
		#"turn_manager_available": turn_manager != null,
		#"signals_connected": {
			#"faction_turn_completed": turn_manager != null and turn_manager.faction_turn_completed.is_connected(_on_faction_turn_completed),
			#"faction_turn_started": turn_manager != null and turn_manager.faction_turn_started.is_connected(_on_faction_turn_started),
			#"faction_turn_ended": turn_manager != null and turn_manager.faction_turn_ended.is_connected(_on_faction_turn_ended)
		#},
		#"provides_to_lifecycle": [
			#"set_phase_queue() - configure phase sequence",
			#"start_phase_system() - begin phase-based combat", 
			#"stop_phase_system() - end phase-based combat"
		#]
	#}
#
#func validate_component_integrity() -> bool:
	#"""Validate component integrity"""
	#var issues = []
	#
	## Check parent system
	#if not combat_system:
		#issues.append("Missing parent CombatSystem")
		#return false
	#
	#if not combat_system.is_system_ready():
		#issues.append("Parent CombatSystem not ready")
		#return false
	#
	## Check TurnManager dependency
	#if not turn_manager:
		#issues.append("Missing TurnManager dependency")
		#return false
	#
	## Check signal connections
	#if not turn_manager.faction_turn_completed.is_connected(_on_faction_turn_completed):
		#issues.append("TurnManager faction_turn_completed signal not connected")
	#
	#if issues.size() > 0:
		#print("🚨 PHASE MANAGER INTEGRITY ISSUES:")
		#for issue in issues:
			#print("  %s" % issue)
		#return false
	#else:
		#print("✅ PhaseManager: Component integrity validation passed")
		#return true
