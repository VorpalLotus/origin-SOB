# ============================================================================
# RELATIONSHIP SYSTEM - Central Event Calculator & Coordinator
# REFACTORED: Primary calculation hub for all bond-affecting events
# - Defines event weights and risk/reward profiles
# - Uses TypeMatrix for compatibility calculations
# - Calculates final bond changes with success/failure mechanics
# - Delegates application to SimplifiedBondLogic
# - Coordinates with BondBoardManager for data access
#battle_animation_manager.play_animation_with_direction(unit_id, "betrayal", "west") NEEDS TO BE CALLED TO ANIMATION MANAGER THE TARGET ON FAIL WEST IS THE DERECTION
# ============================================================================

extends Node
class_name RelationshipSystem

# ============================================================================
# SCENE CHILD NODE REFERENCES
# ============================================================================
@onready var type_matrix: TypeMatrix = $TypeMatrix
@export var battle_registry: BattleRegistry
# ============================================================================
# COMPONENT INSTANCES
# ============================================================================
var simplified_bond_logic: SimplifiedBondLogic = null

# ============================================================================
# COMPATIBILITY-DRIVEN SUCCESS RATES
# ============================================================================
const COMPATIBILITY_SUCCESS_RATES = {#this may need to be worked differently as both units hold a beauty type and a personalty 
	#this means that one can match but the other wont 
	"incompatible": 0.33,  # 33% - very risky one good connection one bad
	"neutral": 0.66,       # 66% - moderate risk  
	"compatible": 0.99     # 99% - almost guaranteed
}

# ============================================================================
# CHARM RISK/REWARD PROFILES
# ============================================================================
const CHARM_RISK_PROFILES = {
	# Low Risk Charms - Safe but slow
	"flirt": {"success": 0.15, "failure": -0.05},
	"comfort": {"success": 0.1, "failure": -0.03},
	
	# Medium Risk Charms - Balanced
	"heavy": {"success": 0.3, "failure": -0.15},
	"gift": {"success": 0.25, "failure": -0.1},
	
	# High Risk Charms - Dangerous but powerful
	"kiss": {"success": 0.5, "failure": -0.25},
	"seduce": {"success": 0.6, "failure": -0.3},
	"passion": {"success": 0.8, "failure": -0.4}
}

# ============================================================================
# STORY EVENT WEIGHTS
# ============================================================================
const STORY_EVENT_WEIGHTS = {
	# Positive Events
	"protection": 0.2,
	"healing": 0.1,
	"shared_victory": 0.15,
	
	# Negative Events  
	"betrayal": -0.5,
	"rejection": -0.2,
	"harm_caused": -0.25,
	"competition": -0.05,
	"cult_joining": -0.4
}

# ============================================================================
# BOND LEVEL RESILIENCE
# ============================================================================
const FAILURE_RESILIENCE = {
	0: 1.0,   # Full penalty
	1: 1.0,   # Full penalty
	2: 0.7,   # 30% reduction
	3: 0.7,   # 30% reduction
	4: 0.4,   # 60% reduction
	5: 0.2    # 80% reduction for max bonds
}

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	_setup_components()
	_connect_event_bus()
	print("RelationshipSystem: Central event calculator initialized")

func _setup_components():
	"""Setup bond logic component"""
	simplified_bond_logic = SimplifiedBondLogic.new()
	print("RelationshipSystem: SimplifiedBondLogic instantiated")

func _connect_event_bus():
	"""Connect to EventBus for external events"""
	if EventBus:
		if EventBus.has_signal("story_flag_set"):
			EventBus.story_flag_set.connect(_on_story_event)
		print("RelationshipSystem: Connected to EventBus")

# ============================================================================
# MAIN CHARM PROCESSING API
# ============================================================================
func process_charm_result(charm_result: Dictionary) -> Dictionary:
	"""Process charm execution result and apply bond changes"""
	print("RelationshipSystem: Processing charm result - %s used %s on %s" % [
		charm_result.source_id, charm_result.charm_type, charm_result.target_id
	])
	
	# Get compatibility from TypeMatrix
	var compatibility = _calculate_compatibility_level(charm_result.source_id, charm_result.target_id)
	
	# Determine success based on compatibility
	var success_rate = COMPATIBILITY_SUCCESS_RATES.get(compatibility, 0.66)
	var roll = randf()
	var success = roll <= success_rate
	
	# Calculate bond change amount
	var bond_change = _calculate_bond_change(charm_result.charm_type, success, charm_result.source_id, charm_result.target_id)
	
	# Create bond event for SimplifiedBondLogic
	var bond_event = {
		"source_id": charm_result.source_id,
		"target_id": charm_result.target_id,
		"bond_change_amount": bond_change,
		"reason": "%s_%s" % [charm_result.charm_type, "success" if success else "failure"]
	}
	
	# Apply through SimplifiedBondLogic
	var logic_result = simplified_bond_logic.process_bond_event(bond_event)
	
	# Return comprehensive result
	var result = {
		"success": logic_result.success,
		"charm_success": success,
		"compatibility": compatibility,
		"success_rate": success_rate,
		"roll": roll,
		"bond_change": bond_change,
		"source_id": charm_result.source_id,
		"target_id": charm_result.target_id,
		"charm_type": charm_result.charm_type,
		"logic_result": logic_result
	}
	
	print("RelationshipSystem: Charm %s - %s (%.1f%% chance, rolled %.3f), bond change: %.2f" % [
		charm_result.charm_type,
		"SUCCESS" if success else "FAILURE", 
		success_rate * 100, 
		roll, 
		bond_change
	])
	
	return result

func process_story_event(event_type: String, source_id: String, target_id: String, context: Dictionary = {}) -> Dictionary:
	"""Process story events (protection, betrayal, etc.)"""
	print("RelationshipSystem: Processing story event - %s: %s -> %s" % [event_type, source_id, target_id])
	
	# Get base weight for story event
	var base_change = STORY_EVENT_WEIGHTS.get(event_type, 0.0)
	
	if base_change == 0.0:
		print("RelationshipSystem: Unknown story event type: %s" % event_type)
		return {"success": false, "reason": "unknown_event_type"}
	
	# Apply context modifiers
	if context.get("extreme_success", false):
		base_change *= 2.0
	elif context.get("critical_failure", false):
		base_change *= 1.5
	
	# Story events don't have failure chance - they always apply
	var bond_event = {
		"source_id": source_id,
		"target_id": target_id,
		"bond_change_amount": base_change,
		"reason": event_type
	}
	
	var logic_result = simplified_bond_logic.process_bond_event(bond_event)
	
	return {
		"success": logic_result.success,
		"bond_change": base_change,
		"event_type": event_type,
		"source_id": source_id,
		"target_id": target_id,
		"logic_result": logic_result
	}

# ============================================================================
# COMPATIBILITY CALCULATION
# ============================================================================
func _calculate_compatibility_level(source_id: String, target_id: String) -> String:
	"""Calculate compatibility level using TypeMatrix"""
	if not type_matrix:
		print("RelationshipSystem: No TypeMatrix available, using neutral compatibility")
		return "neutral"
	
	# Get unit data for TypeMatrix
	var source_data = _get_unit_attraction_data(source_id)
	var target_data = _get_unit_attraction_data(target_id)
	
	# Get attraction score from TypeMatrix
	var attraction_score = type_matrix.get_full_attraction_score(source_data, target_data)
	
	# Check sexual compatibility
	var sexually_compatible = type_matrix.is_sexually_compatible_from_dicts(source_data, target_data)
	
	# Determine compatibility level
	if not sexually_compatible:
		return "incompatible"
	elif attraction_score >= 1.5:
		return "compatible"
	elif attraction_score <= 0.7:
		return "incompatible"
	else:
		return "neutral"
func _get_unit_attraction_data(unit_id: String) -> Dictionary:
	"""Get unit data from appropriate source (BattleRegistry during battle, ArmyManager otherwise)"""
	var unit_state = null
	
	# Add BattleRegistry as @export var battle_registry: BattleRegistry to RelationshipSystem
	# and assign it in the Inspector, then use:
	if battle_registry and battle_registry.has_method("get_unit_state"):
		unit_state = battle_registry.get_unit_state(unit_id)
		if unit_state:
			print("RelationshipSystem: Got unit data from BattleRegistry")
	
	# Fall back to ArmyManager for story context
	if not unit_state and ArmyManager and ArmyManager.has_method("get_unit_state"):
		unit_state = ArmyManager.get_unit_state(unit_id)
		if unit_state:
			print("RelationshipSystem: Got unit data from ArmyManager")
	
	if not unit_state:
		return {}
	
	# Get romance component
	var romance_comp = unit_state.get_romance_component() if unit_state.has_method("get_romance_component") else null
	if not romance_comp:
		print("RelationshipSystem: No romance component for %s" % unit_id)
		return {}
	
	# Map UnitRomanceComponent fields to TypeMatrix expected format
	var genital_type = "intersex"  # Default
	if romance_comp.has_penis and romance_comp.has_vagina:
		genital_type = "intersex"
	elif romance_comp.has_penis:
		genital_type = "penis"
	elif romance_comp.has_vagina:
		genital_type = "vagina"
	
	var sexual_orientation = "bi"  # Default
	match romance_comp.orientation:
		0: sexual_orientation = "straight"
		1: sexual_orientation = "gay"
		2: sexual_orientation = "bi"
		3: sexual_orientation = "asexual"
	
	return {
		"sexual_orientation": sexual_orientation,
		"genital_type": genital_type,
		"monogamous": romance_comp.is_monogamous,
		"beauty_value": 0.5,  # Calculate from beauty_type if needed
		"beauty_type": romance_comp.beauty_type,
		"personality_type": romance_comp.personality_type,
		"traits": romance_comp.tags.duplicate(),
		"stamina": romance_comp.stamina,
		"genital_size": romance_comp.penis_size
	}

# ============================================================================
# BOND CHANGE CALCULATION
# ============================================================================
func _calculate_bond_change(charm_type: String, success: bool, source_id: String, target_id: String) -> float:
	"""Calculate final bond change with success/failure and resilience"""
	var profile = CHARM_RISK_PROFILES.get(charm_type)
	if not profile:
		print("RelationshipSystem: Unknown charm type: %s" % charm_type)
		return 0.0
	
	var base_change: float
	
	if success:
		base_change = profile.success
	else:
		# Apply failure with resilience modifier
		var current_bond_level = get_bond_level(source_id, target_id)
		var resilience = FAILURE_RESILIENCE.get(current_bond_level, 1.0)
		base_change = profile.failure * resilience
		
		print("RelationshipSystem: Failure resilience at bond level %d: %.1f%% reduction" % [
			current_bond_level, (1.0 - resilience) * 100
		])
	
	return base_change

# ============================================================================
# BOND DATA ACCESS - DELEGATION TO BONDBOARDMANAGER
# ============================================================================
func get_bond_level(unit_a: String, unit_b: String) -> int:
	"""Get bond level - pure delegation to autoload"""
	if BondBoardManager and BondBoardManager.has_method("get_bond_level"):
		return BondBoardManager.get_bond_level(unit_a, unit_b)
	return 0

func get_bond_score(unit_a: String, unit_b: String) -> float:
	"""Get bond score - pure delegation to autoload"""
	if BondBoardManager and BondBoardManager.has_method("get_bond_score"):
		return BondBoardManager.get_bond_score(unit_a, unit_b)
	return 0.0

func set_bond_level(unit_a: String, unit_b: String, level: int) -> void:
	"""Set bond level - delegate with signal emission"""
	if BondBoardManager and BondBoardManager.has_method("set_bond_level"):
		var result = BondBoardManager.set_bond_level(unit_a, unit_b, level)
		if result.success and result.level_changed:
			_emit_bond_change_signals(unit_a, unit_b, result)

func increment_bond_score(unit_a: String, unit_b: String, amount: float) -> float:
	"""Increment bond score - delegate with signal emission"""
	if BondBoardManager and BondBoardManager.has_method("apply_bond_change"):
		var result = BondBoardManager.apply_bond_change(unit_a, unit_b, amount)
		if result.success:
			_emit_bond_change_signals(unit_a, unit_b, result)
		return result.new_score if result.success else result.get("old_score", 0.0)
	return 0.0

# ============================================================================
# COMPATIBILITY QUERIES FOR OTHER SYSTEMS
# ============================================================================
func is_sexually_compatible(unit_a: String, unit_b: String) -> bool:
	"""Check sexual compatibility for other systems"""
	if not type_matrix:
		return true
	
	var data_a = _get_unit_attraction_data(unit_a)
	var data_b = _get_unit_attraction_data(unit_b)
	
	return type_matrix.is_sexually_compatible_from_dicts(data_a, data_b)

func get_attraction_score(unit_a: String, unit_b: String) -> float:
	"""Get attraction score for other systems"""
	if not type_matrix:
		return 1.0
	
	var data_a = _get_unit_attraction_data(unit_a)
	var data_b = _get_unit_attraction_data(unit_b)
	
	return type_matrix.get_full_attraction_score(data_a, data_b)

func get_compatibility_preview(source_id: String, target_id: String) -> Dictionary:
	"""Get compatibility preview for UI systems"""
	var compatibility = _calculate_compatibility_level(source_id, target_id)
	var success_rate = COMPATIBILITY_SUCCESS_RATES.get(compatibility, 0.66)
	var bond_level = get_bond_level(source_id, target_id)
	var resilience = FAILURE_RESILIENCE.get(bond_level, 1.0)
	
	return {
		"compatibility": compatibility,
		"success_rate": success_rate,
		"bond_level": bond_level,
		"failure_resilience": resilience,
		"attraction_score": get_attraction_score(source_id, target_id),
		"sexually_compatible": is_sexually_compatible(source_id, target_id)
	}

# ============================================================================
# EVENT BUS HANDLERS
# ============================================================================
func _on_story_event(flag_id: String, value):
	"""Handle story events that affect bonds"""
	match flag_id:
		"character_joins_cult":
			_process_cult_joining_event(str(value))
		"battle_victory":
			_process_battle_victory_event(value)
		_:
			print("RelationshipSystem: Unhandled story flag: %s" % flag_id)

func _process_cult_joining_event(character_id: String) -> void:
	"""Process cult joining as batch negative event"""
	if not ArmyManager or not ArmyManager.has_method("get_all_unit_ids"):
		return
	
	var all_units = ArmyManager.get_all_unit_ids()
	var batch_events = []
	
	for other_unit in all_units:
		if other_unit != character_id:
			batch_events.append({
				"source_id": other_unit,
				"target_id": character_id,
				"bond_change_amount": STORY_EVENT_WEIGHTS.cult_joining,
				"reason": "cult_joining"
			})
	
	if simplified_bond_logic and batch_events.size() > 0:
		var result = simplified_bond_logic.process_batch_events(batch_events)
		print("RelationshipSystem: Cult joining processed - %d units affected" % result.successful_count)

func _process_battle_victory_event(battle_data) -> void:
	"""Process shared victory bonds"""
	# Implementation depends on battle data structure
	print("RelationshipSystem: Battle victory event received")

# ============================================================================
# SIGNAL EMISSION
# ============================================================================
func _emit_bond_change_signals(unit_a: String, unit_b: String, result: Dictionary):
	"""Emit EventBus signals for bond changes"""
	if not EventBus:
		return
	
	if result.has("new_score") and EventBus.has_signal("unit_bond_score_changed"):
		EventBus.unit_bond_score_changed.emit(unit_a, unit_b, result.new_score)
	
	if result.get("level_changed", false):
		var old_level = result.get("old_level", 0)
		var new_level = result.get("new_level", 0)
		
		if new_level > old_level and EventBus.has_signal("unit_bond_level_up"):
			EventBus.unit_bond_level_up.emit(unit_a, unit_b, new_level, old_level)

# ============================================================================
# SYSTEM STATUS AND TESTING
# ============================================================================
func get_system_status() -> Dictionary:
	"""Get system status"""
	return {
		"type_matrix": type_matrix != null,
		"simplified_bond_logic": simplified_bond_logic != null,
		"bond_board_manager": BondBoardManager != null,
		"army_manager": ArmyManager != null,
		"event_bus": EventBus != null,
		"total_charm_types": CHARM_RISK_PROFILES.size(),
		"total_story_events": STORY_EVENT_WEIGHTS.size(),
		"architecture": "central_event_calculator"
	}

func run_test() -> bool:
	"""Test the calculation system"""
	print("RelationshipSystem: Running central calculator test...")
	
	var tests_passed = 0
	var total_tests = 0
	
	# Test 1: Component availability
	total_tests += 1
	if type_matrix and simplified_bond_logic:
		tests_passed += 1
		print("✅ Test 1: Core components available")
	else:
		print("❌ Test 1: Missing core components")
	
	# Test 2: Charm profile lookup
	total_tests += 1
	var flirt_profile = CHARM_RISK_PROFILES.get("flirt")
	if flirt_profile and flirt_profile.has("success") and flirt_profile.has("failure"):
		tests_passed += 1
		print("✅ Test 2: Charm profiles structured correctly")
	else:
		print("❌ Test 2: Charm profiles malformed")
	
	# Test 3: Compatibility calculation
	total_tests += 1
	var compatibility = _calculate_compatibility_level("test_a", "test_b")
	if compatibility in ["incompatible", "neutral", "compatible"]:
		tests_passed += 1
		print("✅ Test 3: Compatibility calculation returns valid level")
	else:
		print("❌ Test 3: Invalid compatibility level returned")
	
	var success_rate = float(tests_passed) / float(total_tests) * 100.0
	print("RelationshipSystem: Test complete - %d/%d tests passed (%.1f%%)" % [tests_passed, total_tests, success_rate])
	
	return tests_passed == total_tests
