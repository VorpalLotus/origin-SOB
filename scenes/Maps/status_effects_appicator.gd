# ============================================================================
# STATUS EFFECT APPLICATOR - Central regulation node for status applications
# ============================================================================
# @role         Status Effect Application Controller & Validator
# @purpose      Centralized gateway for all status effect applications with validation,
#               resistance checks, immunity handling, and proper event coordination
# @architecture Sits between AbilityExecutor/DamageManager and UnitStatusComponent
# ============================================================================

extends Node
class_name StatusEffectApplicator

# ============================================================================
# DEPENDENCIES
# ============================================================================
@export var battle_registry: BattleRegistry
@export var battle_event_bus: BattleEventBus
@export var status_manager: StatusEffectsManager  # Your existing status manager if you have one

# ============================================================================
# CONFIGURATION
# ============================================================================
@export_group("Application Rules")
@export var allow_self_application: bool = true
@export var respect_immunities: bool = true
@export var apply_resistances: bool = true
@export var stack_limit_enforcement: bool = true

@export_group("Logging")
@export var log_applications: bool = true
@export var log_blocked_applications: bool = true
@export var log_resistance_reductions: bool = false

# ============================================================================
# SIGNALS - Comprehensive event system
# ============================================================================
signal status_application_requested(target_id: String, effect_id: String, applier_id: String)
signal status_application_approved(target_id: String, effect_id: String, applier_id: String, final_data: Dictionary)
signal status_application_blocked(target_id: String, effect_id: String, applier_id: String, reason: String)
signal status_application_modified(target_id: String, effect_id: String, original_data: Dictionary, modified_data: Dictionary)
signal batch_application_completed(results: Array[Dictionary])

# ============================================================================
# INTERNAL STATE
# ============================================================================
var application_queue: Array[Dictionary] = []
var processing_batch: bool = false
var application_history: Array[Dictionary] = []

# Statistics for debugging
var stats: Dictionary = {
	"total_requests": 0,
	"approved_applications": 0,
	"blocked_applications": 0,
	"modified_applications": 0
}

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("🔄 StatusEffectApplicator: Initializing application controller")
	_connect_to_events()

func _connect_to_events():
	"""Connect to relevant battle events for reactive processing"""
	if battle_event_bus:
		# Listen for ability executions to handle their status effects
		if battle_event_bus.has_signal("ability_executed"):
			battle_event_bus.ability_executed.connect(_on_ability_executed)
		
		# Listen for unit deaths to clear pending applications
		if battle_event_bus.has_signal("unit_died"):
			battle_event_bus.unit_died.connect(_on_unit_died)
	
	print("✅ StatusEffectApplicator: Event connections established")

# ============================================================================
# PUBLIC API - MAIN APPLICATION METHODS
# ============================================================================

func apply_status_effect(target_id: String, effect_template: StatusEffectApplication) -> Dictionary:
	"""Apply single status effect with full validation pipeline"""
	return apply_status_effect_detailed(
		target_id,
		effect_template.effect_id,
		effect_template.applier_id,
		effect_template.get_effective_duration(),
		effect_template.get_effective_stacks(),
		effect_template.chance,
		effect_template.power_scaling,
		effect_template.to_dictionary()
	)

func apply_status_effect_detailed(
	target_id: String,
	effect_id: String,
	applier_id: String,
	duration: int,
	stacks: int = 1,
	chance: float = 1.0,
	power_scaling: float = 1.0,
	additional_data: Dictionary = {}
) -> Dictionary:
	"""Apply status without turn tracking - that's the manager's job"""
	
	stats.total_requests += 1
	
	var request = {
		"target_id": target_id,
		"effect_id": effect_id,
		"applier_id": applier_id,
		"duration": duration,
		"stacks": stacks,
		"chance": chance,
		"power_scaling": power_scaling,
		"additional_data": additional_data,
		"timestamp": Time.get_ticks_msec()
	}
	
	status_application_requested.emit(target_id, effect_id, applier_id)
	return _process_application_request(request)

func apply_status_effects_batch(applications: Array[StatusEffectApplication]) -> Array[Dictionary]:
	"""Apply multiple status effects efficiently"""
	if processing_batch:
		push_warning("StatusEffectApplicator: Already processing batch, queueing...")
		application_queue.append_array(applications)
		return []
	
	processing_batch = true
	var results: Array[Dictionary] = []
	
	for application in applications:
		var result = apply_status_effect(application.target_id, application)
		results.append(result)
	
	processing_batch = false
	
	# Process any queued applications
	if not application_queue.is_empty():
		var queued = application_queue.duplicate()
		application_queue.clear()
		results.append_array(apply_status_effects_batch(queued))
	
	batch_application_completed.emit(results)
	return results

# ============================================================================
# VALIDATION PIPELINE - CORE LOGIC
# ============================================================================

func _process_application_request(request: Dictionary) -> Dictionary:
	"""Main validation and processing pipeline"""
	
	# Step 1: Basic validation
	var validation = _validate_basic_request(request)
	if not validation.valid:
		return _create_blocked_result(request, validation.reason)
	
	# Step 2: Check chance roll
	if not _roll_application_chance(request.chance):
		return _create_blocked_result(request, "chance_roll_failed")
	
	# Step 3: Check immunity
	if respect_immunities and _check_target_immunity(request.target_id, request.effect_id):
		return _create_blocked_result(request, "target_immune")
	
	# Step 4: Apply resistances and modifications
	var modified_request = _apply_resistances_and_modifications(request)
	
	# Step 5: Validate modified request still viable
	if modified_request.duration <= 0 or modified_request.stacks <= 0:
		return _create_blocked_result(request, "reduced_to_zero")
	
	# Step 6: Check stacking limits
	if stack_limit_enforcement and not _check_stack_limits(modified_request):
		return _create_blocked_result(request, "stack_limit_exceeded")
	
	# Step 7: Apply to target component
	var application_result = _apply_to_target_component(modified_request)
	
	# Step 8: Record and emit events
	_record_successful_application(modified_request, application_result)
	
	return application_result

func _validate_basic_request(request: Dictionary) -> Dictionary:
	"""Validate basic request parameters"""
	var result = {"valid": false, "reason": ""}
	
	# Check required fields
	if not request.has("target_id") or request.target_id.is_empty():
		result.reason = "missing_target_id"
		return result
	
	if not request.has("effect_id") or request.effect_id.is_empty():
		result.reason = "missing_effect_id"
		return result
	
	# Check effect exists in definitions
	if not StatusEffectDefinitions.has_status_effect(request.effect_id):
		result.reason = "unknown_effect_id"
		return result
	
	# Check target exists and is alive
	if not battle_registry or not battle_registry.has_unit(request.target_id):
		result.reason = "target_not_found"
		return result
	
	if not battle_registry.is_unit_alive(request.target_id):
		result.reason = "target_not_alive"
		return result
	
	# Check self-application rules
	if not allow_self_application and request.target_id == request.applier_id:
		result.reason = "self_application_disabled"
		return result
	
	result.valid = true
	return result

func _roll_application_chance(chance: float) -> bool:
	"""Roll for application chance"""
	return randf() <= chance

func _check_target_immunity(target_id: String, effect_id: String) -> bool:
	"""Check if target has immunity to this effect"""
	var status_comp = battle_registry.get_unit_component(target_id, "status")
	if not status_comp:
		return false
	
	# Check direct immunity
	if status_comp.has_method("has_immunity"):
		if status_comp.has_immunity(effect_id):
			return true
	
	# Check passive ability immunities
	var immunity_ability_id = "immunity_" + effect_id
	var abilities_comp = battle_registry.get_unit_component(target_id, "abilities")
	if abilities_comp and abilities_comp.has_method("has_passive_ability_equipped"):
		return abilities_comp.has_passive_ability_equipped(immunity_ability_id)
	
	return false

func _apply_resistances_and_modifications(request: Dictionary) -> Dictionary:
	"""Apply resistances and other modifications to the request"""
	var modified = request.duplicate()
	var original_duration = modified.duration
	var original_stacks = modified.stacks
	
	# Get status component
	var status_comp = battle_registry.get_unit_component(request.target_id, "status")
	if not status_comp:
		return modified
	
	# Apply resistance to duration
	if apply_resistances and status_comp.has_method("get_resistance"):
		var resistance = status_comp.get_resistance(request.effect_id)
		if resistance > 0:
			modified.duration = int(modified.duration * (1.0 - resistance))
			
			if log_resistance_reductions:
				print("🛡️ StatusEffectApplicator: Resistance reduced duration %d->%d (%.1f%% resistance)" % 
					[original_duration, modified.duration, resistance * 100])
	
	# Apply power scaling modifications
	if request.power_scaling != 1.0:
		# Scale duration and stacks based on power scaling
		modified.duration = int(modified.duration * request.power_scaling)
		modified.stacks = max(1, int(modified.stacks * request.power_scaling))
	
	# Record modification if anything changed
	if modified.duration != original_duration or modified.stacks != original_stacks:
		status_application_modified.emit(
			request.target_id, 
			request.effect_id, 
			{"duration": original_duration, "stacks": original_stacks},
			{"duration": modified.duration, "stacks": modified.stacks}
		)
		stats.modified_applications += 1
	
	return modified

func _check_stack_limits(request: Dictionary) -> bool:
	"""Check if application would exceed stack limits"""
	var effect_template = StatusEffectDefinitions.get_status_effect_template(request.effect_id)
	if effect_template.is_empty():
		return true  # No template, allow it
	
	var max_stacks = effect_template.get("max_stacks", 999)
	if max_stacks == 999:  # No limit
		return true
	
	# Check current stacks
	var status_comp = battle_registry.get_unit_component(request.target_id, "status")
	if status_comp and status_comp.has_method("get_status_stacks"):
		var current_stacks = status_comp.get_status_stacks(request.effect_id)
		return (current_stacks + request.stacks) <= max_stacks
	
	return true

func _apply_to_target_component(request: Dictionary) -> Dictionary:
	"""Apply the status effect to the target's status component"""
	var status_comp = battle_registry.get_unit_component(request.target_id, "status")
	if not status_comp:
		return _create_blocked_result(request, "no_status_component")
	
	# Try the new add_status method first
	var success = false
	if status_comp.has_method("add_status"):
		success = status_comp.add_status(
			request.effect_id,
			request.duration,
			request.stacks,
			request.applier_id
		)
	elif status_comp.has_method("apply_status_effect"):
		# Fallback to old method
		success = status_comp.apply_status_effect(request)
	
	if success:
		return _create_success_result(request)
	else:
		return _create_blocked_result(request, "component_rejected")

# ============================================================================
# RESULT CREATION
# ============================================================================

func _create_success_result(request: Dictionary) -> Dictionary:
	"""Create successful application result"""
	stats.approved_applications += 1
	
	var result = {
		"success": true,
		"target_id": request.target_id,
		"effect_id": request.effect_id,
		"applier_id": request.applier_id,
		"applied_duration": request.duration,
		"applied_stacks": request.stacks,
		"timestamp": Time.get_ticks_msec()
	}
	
	status_application_approved.emit(
		request.target_id, 
		request.effect_id, 
		request.applier_id, 
		result
	)
	
	# Emit to battle event bus
	if battle_event_bus and battle_event_bus.has_signal("status_effect_applied"):
		battle_event_bus.status_effect_applied.emit(
			request.target_id,
			request.effect_id,
			request.applier_id
		)
	
	if log_applications:
		print("✅ StatusEffectApplicator: Applied %s to %s from %s (duration:%d stacks:%d)" % [
			request.effect_id, request.target_id, request.applier_id, 
			request.duration, request.stacks
		])
	
	return result

func _create_blocked_result(request: Dictionary, reason: String) -> Dictionary:
	"""Create blocked application result"""
	stats.blocked_applications += 1
	
	var result = {
		"success": false,
		"target_id": request.target_id,
		"effect_id": request.effect_id,
		"applier_id": request.applier_id,
		"blocked_reason": reason,
		"timestamp": Time.get_ticks_msec()
	}
	
	status_application_blocked.emit(
		request.target_id,
		request.effect_id,
		request.applier_id,
		reason
	)
	
	if log_blocked_applications:
		print("🚫 StatusEffectApplicator: Blocked %s->%s (%s)" % [
			request.effect_id, request.target_id, reason
		])
	
	return result


# ============================================================================
# STATUSEFFECTAPPLICATOR - Remove turn tracking entirely
# ============================================================================

# Remove the GlobalGameState reference completely
func _record_successful_application(request: Dictionary, result: Dictionary):
	"""Record successful application in history - NO TURN TRACKING"""
	var record = {
		"request": request,
		"result": result,
		"timestamp": Time.get_ticks_msec()  # Only timestamp, no battle_turn
	}
	
	application_history.append(record)
	
	# Keep history size manageable
	if application_history.size() > 1000:
		application_history = application_history.slice(-500)

# ============================================================================
# EVENT HANDLERS
# ============================================================================

func _on_ability_executed(unit_id: String, ability_id: String, targets: Array):
	"""Handle ability execution to process status effects"""
	# This could be used to automatically process status effects from abilities
	# if you want to centralize that logic here instead of in AbilityExecutor
	pass

func _on_unit_died(unit_id: String, cause: String, last_attacker: String):
	"""Handle unit death to clean up pending applications"""
	# Remove any queued applications for the dead unit
	application_queue = application_queue.filter(func(app): return app.target_id != unit_id)

# ============================================================================
# UTILITY AND QUERY METHODS
# ============================================================================

func can_apply_effect(target_id: String, effect_id: String, applier_id: String = "") -> Dictionary:
	"""Check if effect can be applied without actually applying it"""
	var mock_request = {
		"target_id": target_id,
		"effect_id": effect_id,
		"applier_id": applier_id,
		"duration": 1,  # Minimal values for testing
		"stacks": 1,
		"chance": 1.0,
		"power_scaling": 1.0,
		"additional_data": {}
	}
	
	var validation = _validate_basic_request(mock_request)
	if not validation.valid:
		return {"can_apply": false, "reason": validation.reason}
	
	if respect_immunities and _check_target_immunity(target_id, effect_id):
		return {"can_apply": false, "reason": "target_immune"}
	
	return {"can_apply": true, "reason": ""}

func get_application_stats() -> Dictionary:
	"""Get application statistics"""
	return stats.duplicate()

func get_recent_applications(count: int = 10) -> Array[Dictionary]:
	"""Get recent application history"""
	var start_index = max(0, application_history.size() - count)
	return application_history.slice(start_index)

func clear_application_history():
	"""Clear application history"""
	application_history.clear()
	print("🧹 StatusEffectApplicator: Cleared application history")

# ============================================================================
# DEBUG AND VALIDATION
# ============================================================================

func debug_applicator_status():
	"""Debug the applicator's current status"""
	print("=== STATUS EFFECT APPLICATOR DEBUG ===")
	print("Dependencies:")
	print("  BattleRegistry: %s" % (battle_registry != null))
	print("  BattleEventBus: %s" % (battle_event_bus != null))
	print("  StatusManager: %s" % (status_manager != null))
	
	print("Configuration:")
	print("  Allow self-application: %s" % allow_self_application)
	print("  Respect immunities: %s" % respect_immunities)
	print("  Apply resistances: %s" % apply_resistances)
	print("  Stack limit enforcement: %s" % stack_limit_enforcement)
	
	print("Statistics:")
	for key in stats.keys():
		print("  %s: %d" % [key, stats[key]])
	
	print("Queue status:")
	print("  Processing batch: %s" % processing_batch)
	print("  Queued applications: %d" % application_queue.size())
	print("  History entries: %d" % application_history.size())
	
	print("=====================================")

func validate_applicator_integrity() -> Dictionary:
	"""Validate the applicator's integrity"""
	var issues: Array[String] = []
	
	if not battle_registry:
		issues.append("Missing BattleRegistry dependency")
	
	if not battle_event_bus:
		issues.append("Missing BattleEventBus dependency")
	
	# Check if key methods exist in status components
	if battle_registry:
		var test_units = battle_registry.get_all_unit_ids()
		if not test_units.is_empty():
			var test_unit = test_units[0]
			var status_comp = battle_registry.get_unit_component(test_unit, "status")
			if status_comp:
				if not status_comp.has_method("add_status"):
					issues.append("Status components missing add_status method")
	
	return {
		"valid": issues.is_empty(),
		"issues": issues,
		"integrity_score": 1.0 - (issues.size() * 0.2)
	}

# ============================================================================
# SYSTEM INTEGRATION
# ============================================================================

func initialize_for_battle(battle_context: Dictionary) -> bool:
	"""Initialize for battle"""
	# Clear any previous state
	application_queue.clear()
	application_history.clear()
	processing_batch = false
	
	# Reset stats
	stats = {
		"total_requests": 0,
		"approved_applications": 0,
		"blocked_applications": 0,
		"modified_applications": 0
	}
	
	print("🔄 StatusEffectApplicator: Initialized for battle")
	return battle_registry != null

func is_system_ready() -> bool:
	"""Check if system is ready"""
	return battle_registry != null and battle_event_bus != null
