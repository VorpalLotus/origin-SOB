# ============================================================================
# BATTLE EXP STORAGE - Simple EXP & Level Tracking Storage
# ============================================================================
class_name BattleExpStorage
extends Node

# ============================================================================
# ROLE: Store initial stats and track EXP/level gains during battle
# - Captures starting stats from BattleRegistry
# - Tracks EXP gained and levels earned
# - Pure storage - no logic or processing
# ============================================================================

# ============================================================================
# DEPENDENCIES - Self-exported for scene assignment
# ============================================================================
@export var battle_registry: BattleRegistry

# ============================================================================
# STORAGE DATA
# ============================================================================

# Initial unit states at battle start (read-only reference)
var initial_unit_states: Dictionary = {}  # unit_id -> InitialUnitState

# Battle progress tracking
var unit_exp_gained: Dictionary = {}  # unit_id -> int
var unit_level_ups: Dictionary = {}  # unit_id -> Array[LevelUpResult]

var battle_active: bool = false

# ============================================================================
# DATA STRUCTURES
# ============================================================================

class InitialUnitState:
	var unit_id: String
	var level: int
	var current_exp: int
	var exp_to_next_level: int
	var base_stats: Dictionary  # StatKey -> int (all 9 base stats)
	var current_hp: int
	var max_hp: int
	
	func _init(id: String, stats_comp: UnitStatsComponent):
		unit_id = id
		level = stats_comp.level
		current_exp = stats_comp.current_exp
		exp_to_next_level = stats_comp.exp_to_next_level
		current_hp = stats_comp.current_hp
		max_hp = stats_comp.max_hp
		
		# Copy all base stats
		base_stats = {}
		for stat_key in [
			StatKeys.Key.HP,
			StatKeys.Key.POWER, 
			StatKeys.Key.DEFENSE,
			StatKeys.Key.MAGICA,
			StatKeys.Key.INTELLECT,
			StatKeys.Key.EGO,
			StatKeys.Key.SPEED,
			StatKeys.Key.LUCK,
			StatKeys.Key.MOVEMENT
		]:
			base_stats[stat_key] = stats_comp.base_stats.get(stat_key, 0)

class LevelUpResult:
	var from_level: int
	var to_level: int
	var stat_gains: Dictionary  # StatKey -> int (gains from this level up)
	var hp_gained: int
	
	func _init(old_level: int, new_level: int, gains: Dictionary, hp_gain: int):
		from_level = old_level
		to_level = new_level
		stat_gains = gains.duplicate()
		hp_gained = hp_gain

# ============================================================================
# INITIALIZATION
# ============================================================================

func _ready():
	print("Battle EXP Storage: Ready")

func initialize_for_battle() -> bool:
	"""Initialize storage by capturing initial states from player units only"""
	if not battle_registry:
		push_error("BattleExpStorage: No BattleRegistry assigned")
		return false
	
	_clear_all_data()
	
	# Only get player units, not all units
	var player_unit_ids = battle_registry.get_player_units()
	for unit_id in player_unit_ids:
		# Get the underlying GameUnitState, not the battle-modified stats
		var unit_state = battle_registry.get_unit_state(unit_id)
		if unit_state:
			var stats_comp = unit_state.get_stats_component()
			if stats_comp:
				# Capture initial state from original component
				var initial_state = InitialUnitState.new(unit_id, stats_comp)
				initial_unit_states[unit_id] = initial_state
				
				# Initialize tracking
				unit_exp_gained[unit_id] = 0
				unit_level_ups[unit_id] = []
				
				print("Captured initial state: %s (Lv%d, %d/%d HP)" % [
					unit_id, initial_state.level, initial_state.current_hp, initial_state.max_hp
				])
			else:
				push_warning("No stats component for unit: %s" % unit_id)
		else:
			push_warning("Could not get unit state for: %s" % unit_id)
	
	battle_active = true
	print("Battle EXP Storage: Initialized for %d player units" % player_unit_ids.size())
	return true

# ============================================================================
# INITIAL STATE ACCESS
# ============================================================================

func get_initial_state(unit_id: String) -> InitialUnitState:
	"""Get complete initial state for a unit"""
	return initial_unit_states.get(unit_id)

func get_initial_level(unit_id: String) -> int:
	"""Get unit's starting level"""
	var state = initial_unit_states.get(unit_id)
	return state.level if state else 1

func get_initial_exp(unit_id: String) -> int:
	"""Get unit's starting EXP"""
	var state = initial_unit_states.get(unit_id)
	return state.current_exp if state else 0

func get_initial_base_stats(unit_id: String) -> Dictionary:
	"""Get unit's starting base stats"""
	var state = initial_unit_states.get(unit_id)
	return state.base_stats.duplicate() if state else {}

func get_initial_hp_data(unit_id: String) -> Dictionary:
	"""Get unit's starting HP data"""
	var state = initial_unit_states.get(unit_id)
	if state:
		return {
			"current_hp": state.current_hp,
			"max_hp": state.max_hp
		}
	return {"current_hp": 0, "max_hp": 0}

# ============================================================================
# EXP TRACKING
# ============================================================================

func add_exp_gained(unit_id: String, amount: int) -> bool:
	"""Add to unit's total EXP gained"""
	if not unit_exp_gained.has(unit_id) or amount <= 0:
		return false
	
	unit_exp_gained[unit_id] += amount
	return true

func get_exp_gained(unit_id: String) -> int:
	"""Get total EXP gained by unit during battle"""
	return unit_exp_gained.get(unit_id, 0)

func set_exp_gained(unit_id: String, total: int) -> bool:
	"""Set unit's total EXP gained"""
	if not unit_exp_gained.has(unit_id):
		return false
	
	unit_exp_gained[unit_id] = max(0, total)
	return true

# ============================================================================
# LEVEL UP TRACKING
# ============================================================================

func add_level_up(unit_id: String, from_level: int, to_level: int, stat_gains: Dictionary, hp_gained: int) -> bool:
	"""Store a level up result"""
	if not unit_level_ups.has(unit_id):
		return false
	
	var level_up = LevelUpResult.new(from_level, to_level, stat_gains, hp_gained)
	unit_level_ups[unit_id].append(level_up)
	return true

func get_level_ups(unit_id: String) -> Array:
	"""Get all level up results for a unit"""
	return unit_level_ups.get(unit_id, []).duplicate()

func get_total_levels_gained(unit_id: String) -> int:
	"""Get total number of levels gained"""
	var level_ups = unit_level_ups.get(unit_id, [])
	return level_ups.size()

func get_total_stat_gains(unit_id: String) -> Dictionary:
	"""Get total stat gains across all level ups"""
	var totals = {}
	var level_ups = unit_level_ups.get(unit_id, [])
	
	# Initialize all stats to 0
	for stat_key in [
		StatKeys.Key.HP, StatKeys.Key.POWER, StatKeys.Key.DEFENSE,
		StatKeys.Key.MAGICA, StatKeys.Key.INTELLECT, StatKeys.Key.EGO,
		StatKeys.Key.SPEED, StatKeys.Key.LUCK, StatKeys.Key.MOVEMENT
	]:
		totals[stat_key] = 0
	
	# Sum gains from all level ups
	for level_up in level_ups:
		for stat_key in level_up.stat_gains:
			totals[stat_key] += level_up.stat_gains[stat_key]
	
	return totals

func get_total_hp_gained(unit_id: String) -> int:
	"""Get total HP gained from all level ups"""
	var total = 0
	var level_ups = unit_level_ups.get(unit_id, [])
	
	for level_up in level_ups:
		total += level_up.hp_gained
	
	return total

# ============================================================================
# UNIT SUMMARIES
# ============================================================================

func get_unit_summary(unit_id: String) -> Dictionary:
	"""Get complete summary for a unit"""
	if not unit_exp_gained.has(unit_id):
		return {}
	
	var initial = get_initial_state(unit_id)
	
	return {
		"unit_id": unit_id,
		"initial_level": initial.level if initial else 1,
		"initial_exp": initial.current_exp if initial else 0,
		"exp_gained": get_exp_gained(unit_id),
		"levels_gained": get_total_levels_gained(unit_id),
		"total_stat_gains": get_total_stat_gains(unit_id),
		"total_hp_gained": get_total_hp_gained(unit_id),
		"level_up_details": get_level_ups(unit_id)
	}

func get_all_summaries() -> Dictionary:
	"""Get summaries for all tracked units"""
	var summaries = {}
	for unit_id in unit_exp_gained.keys():
		summaries[unit_id] = get_unit_summary(unit_id)
	return summaries

func get_battle_totals() -> Dictionary:
	"""Get battle-wide totals"""
	var total_exp = 0
	var total_levels = 0
	var units_count = unit_exp_gained.size()
	
	for unit_id in unit_exp_gained.keys():
		total_exp += get_exp_gained(unit_id)
		total_levels += get_total_levels_gained(unit_id)
	
	return {
		"total_exp_awarded": total_exp,
		"total_levels_gained": total_levels,
		"units_tracked": units_count
	}

# ============================================================================
# DATA MANAGEMENT
# ============================================================================

func has_unit(unit_id: String) -> bool:
	"""Check if unit is being tracked"""
	return unit_exp_gained.has(unit_id)

func get_all_unit_ids() -> Array[String]:
	"""Get all tracked unit IDs"""
	return unit_exp_gained.keys()

func is_battle_active() -> bool:
	"""Check if battle is active"""
	return battle_active

func set_battle_active(active: bool):
	"""Set battle active status"""
	battle_active = active

func _clear_all_data():
	"""Clear all stored data"""
	initial_unit_states.clear()
	unit_exp_gained.clear()
	unit_level_ups.clear()
	battle_active = false

# ============================================================================
# UTILITY & DEBUG
# ============================================================================

func print_battle_summary():
	"""Print a summary of battle progress"""
	print("=== BATTLE EXP STORAGE SUMMARY ===")
	print("Battle Active: %s" % battle_active)
	
	var totals = get_battle_totals()
	print("Total EXP Awarded: %d" % totals.total_exp_awarded)
	print("Total Levels Gained: %d" % totals.total_levels_gained)
	print("Units Tracked: %d" % totals.units_tracked)
	
	for unit_id in unit_exp_gained.keys():
		var summary = get_unit_summary(unit_id)
		print("  %s: +%d EXP, %d levels" % [
			unit_id,
			summary.exp_gained,
			summary.levels_gained
		])
	
	print("==================================")

func validate_data() -> Dictionary:
	"""Validate data integrity for player units only"""
	var issues = []
	
	if not battle_registry:
		issues.append("Missing BattleRegistry reference")
		return {"valid": false, "issues": issues, "units_count": 0}
	
	# Verify we only have player units
	var player_units = battle_registry.get_player_units()
	for unit_id in unit_exp_gained.keys():
		if unit_id not in player_units:
			issues.append("Non-player unit %s being tracked" % unit_id)
	
	# Check that all tracked units have complete data
	for unit_id in unit_exp_gained.keys():
		if not initial_unit_states.has(unit_id):
			issues.append("Unit %s missing initial state" % unit_id)
		if not unit_level_ups.has(unit_id):
			issues.append("Unit %s missing level up tracking" % unit_id)
	
	# Check for negative values
	for unit_id in unit_exp_gained.keys():
		if unit_exp_gained[unit_id] < 0:
			issues.append("Unit %s has negative EXP gained" % unit_id)
	
	return {
		"valid": issues.size() == 0,
		"issues": issues,
		"units_count": unit_exp_gained.size(),
		"player_units_only": true
	}
func get_status() -> String:
	"""Get current status"""
	if not battle_registry:
		return "missing_battle_registry"
	if not battle_active:
		return "inactive"
	return "active"
