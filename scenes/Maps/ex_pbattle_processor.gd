# ============================================================================
# BATTLE EXP PROCESSOR - EXP Logic & Level Up Processing
# ============================================================================
class_name BattleExpProcessor
extends Node

# ============================================================================
# ROLE: Process EXP awards and handle level ups during battle
# - Listens for unit defeats and charm successes
# - Calculates threat-based EXP rewards
# - Handles level up processing and stat rolling
# - Emits unit_died signal to avoid race conditions
# ============================================================================

# ============================================================================
# DEPENDENCIES - Self-exported for scene assignment
# ============================================================================
@export var battle_registry: BattleRegistry
@export var battle_events: BattleEventBus
@export var battle_exp_storage: BattleExpStorage
@export var damage_manager: DamageManager
@export var experience_curve: ExperienceCurve
# ============================================================================
# EXP CALCULATION SETTINGS
# ============================================================================

# Threat assessment weights for EXP calculation
@export var threat_weights := {
	"hp": 1.0,
	"power": 2.0,
	"defense": 1.5,
	"magica": 2.0,
	"intellect": 1.5,
	"speed": 1.0,
	"luck": 0.5,
	# movement explicitly ignored
}

# EXP award amounts
@export var base_exp_multiplier: float = 0.1  # Multiplied by threat score
@export var charm_success_exp: int = 10
@export var participation_exp: int = 5

# Level up configuration
@export var base_exp_requirement: int = 100
@export var exp_growth_per_level: int = 25

# ============================================================================
# INITIALIZATION
# ============================================================================

func _ready():
	print("Battle EXP Processor: Ready")
	if not experience_curve:
		experience_curve = ExperienceCurve.new()
		
func _connect_events():
	# Remove the damage_manager connection
	# Connect to BattleStatsNode signals instead
	if battle_registry:
		var all_units = battle_registry.get_all_unit_ids()
		for unit_id in all_units:
			var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
			if battle_stats_node and battle_stats_node.has_signal("unit_defeated"):
				battle_stats_node.unit_defeated.connect(_on_unit_defeated)
	
	# Keep other connections
	if battle_events:
		if battle_events.has_signal("charm_attempted"):
			battle_events.charm_attempted.connect(_on_charm_attempted)
		if battle_events.has_signal("battle_ended"):
			battle_events.battle_ended.connect(_on_battle_ended)
			
func initialize_for_battle() -> bool:
	"""Initialize processor for battle"""
	if not battle_registry or not battle_exp_storage:
		push_error("BattleExpProcessor: Missing required dependencies")
		return false
	
	_connect_events()
	print("Battle EXP Processor: Initialized for battle")
	return true

# ============================================================================
# MAIN EVENT HANDLERS
# ============================================================================

func _on_unit_defeated(defeated_unit_id: String, attacker_id: String, damage_result: Dictionary):
	"""Handle unit defeat and calculate EXP rewards"""
	print("Unit defeated: %s by %s" % [defeated_unit_id, attacker_id])
	
	# Calculate threat-based EXP reward
	var threat_exp = _calculate_threat_exp(defeated_unit_id)
	
	# Award EXP based on defeat circumstances
	if attacker_id == defeated_unit_id:
		# Self-defeat (suicide, DoT, etc.) - award all player units
		_award_exp_to_all_players(threat_exp, "defeat_participation")
	else:
		# Normal defeat by attacker
		if battle_registry.is_player_unit(attacker_id):
			# Player defeated enemy - award double to attacker, half to others
			_award_exp_to_player_attacker(attacker_id, threat_exp * 2)
			_award_exp_to_other_players(attacker_id, threat_exp / 2)
		else:
			# Enemy defeated player - no EXP (or could award consolation EXP)
			print("Enemy defeated player unit - no EXP awarded")
	
	# Now emit the death signal (avoiding race conditions)
	if battle_events and battle_events.has_signal("unit_died"):
		battle_events.unit_died.emit(defeated_unit_id, "defeat", attacker_id)

func _on_charm_attempted(charmer_id: String, target_id: String, success: bool):
	"""Handle charm attempts - award EXP only on success"""
	if success and battle_registry.is_player_unit(charmer_id):
		_award_exp_to_unit(charmer_id, charm_success_exp, "charm_success")
		print("Charm success: %s awarded %d EXP" % [charmer_id, charm_success_exp])

func _on_battle_ended(result: Dictionary, survivors: Array, source: String):
	"""Award final participation EXP"""
	print("Battle ended - awarding participation EXP")
	for unit_id in battle_registry.get_player_units():
		_award_exp_to_unit(unit_id, participation_exp, "battle_participation")

# ============================================================================
# THREAT ASSESSMENT & EXP CALCULATION
# ============================================================================
func _calculate_threat_exp(unit_id: String) -> int:
	"""Calculate EXP reward based on unit's threat level"""
	var initial_state = battle_exp_storage.get_initial_state(unit_id)
	if not initial_state:
		return 20  # Fallback EXP
	
	var threat_score = 0.0
	
	# Calculate weighted threat based on initial stats using enum keys directly
	var threat_weights_enum = {
		StatKeys.Key.HP: 1.0,
		StatKeys.Key.POWER: 2.0,
		StatKeys.Key.DEFENSE: 1.5,
		StatKeys.Key.MAGICA: 2.0,
		StatKeys.Key.INTELLECT: 1.5,
		StatKeys.Key.SPEED: 1.0,
		StatKeys.Key.LUCK: 0.5
		# movement explicitly ignored
	}
	
	for stat_key in threat_weights_enum.keys():
		var weight = threat_weights_enum[stat_key]
		var stat_value = initial_state.base_stats.get(stat_key, 0)
		threat_score += stat_value * weight
	
	# Factor in level
	threat_score += initial_state.level * 5
	
	# Convert to EXP reward
	var exp_reward = int(threat_score * base_exp_multiplier)
	exp_reward = max(exp_reward, 5)  # Minimum 5 EXP
	
	print("Threat assessment for %s: %.1f threat = %d EXP" % [unit_id, threat_score, exp_reward])
	return exp_reward
# ============================================================================
# EXP AWARD METHODS
# ============================================================================

func _award_exp_to_unit(unit_id: String, amount: int, source: String):
	"""Award EXP to a single unit and handle level ups"""
	if not battle_registry.is_player_unit(unit_id):
		return  # Only award EXP to player units
	
	# Add to storage
	if battle_exp_storage.add_exp_gained(unit_id, amount):
		print("%s gained %d EXP from %s" % [unit_id, amount, source])
		
		# Check for level ups
		_process_level_ups(unit_id)

func _award_exp_to_all_players(amount: int, source: String):
	"""Award EXP to all player units"""
	var player_units = battle_registry.get_player_units()
	for unit_id in player_units:
		_award_exp_to_unit(unit_id, amount, source)

func _award_exp_to_player_attacker(attacker_id: String, amount: int):
	"""Award EXP to the attacking player unit"""
	_award_exp_to_unit(attacker_id, amount, "defeat_attacker")

func _award_exp_to_other_players(exclude_unit_id: String, amount: int):
	"""Award EXP to all player units except the specified one"""
	var player_units = battle_registry.get_player_units()
	for unit_id in player_units:
		if unit_id != exclude_unit_id:
			_award_exp_to_unit(unit_id, amount, "defeat_assist")

# ============================================================================
# LEVEL UP PROCESSING
# ============================================================================
func _get_job_growth_rates(unit_id: String) -> Dictionary:
	"""Get growth rates from the unit's current job"""
	var unit_state = battle_registry.get_unit_state(unit_id)
	if not unit_state:
		return {}
	
	var job_comp = unit_state.get_job_component()
	if not job_comp:
		return {}
	
	# Get current job ID from the job component
	var job_id = job_comp.get_current_job()
	if job_id.is_empty():
		return {}
	
	# Get growth rates from JobManager
	return JobManager.get_growth_rates_for_job(job_id)
func _process_level_ups(unit_id: String):
	"""Check and process any level ups for a unit using ExperienceCurve"""
	var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
	if not battle_stats_node or not battle_stats_node.stats:
		return
	
	var stats_comp = battle_stats_node.stats
	var initial_state = battle_exp_storage.get_initial_state(unit_id)
	if not initial_state:
		return
	
	# Calculate current theoretical EXP and level using the curve
	var total_exp_gained = battle_exp_storage.get_exp_gained(unit_id)
	var current_total_exp = initial_state.current_exp + total_exp_gained
	var theoretical_level = experience_curve.level_for_total_xp(current_total_exp)
	var current_battle_level = initial_state.level + battle_exp_storage.get_total_levels_gained(unit_id)
	
	# Check if we can level up
	if theoretical_level > current_battle_level:
		_execute_level_up(unit_id, current_battle_level, theoretical_level, stats_comp, current_total_exp)

# ============================================================================
# STAT ROLLING SYSTEM
# ============================================================================

func _roll_stat_gains(unit_id: String, base_growth_rates: Dictionary) -> Dictionary:
	var gains = {}
	
	# Initialize all stats to 0
	for stat_key in [
		StatKeys.Key.HP, StatKeys.Key.POWER, StatKeys.Key.DEFENSE,
		StatKeys.Key.MAGICA, StatKeys.Key.INTELLECT, StatKeys.Key.EGO,
		StatKeys.Key.SPEED, StatKeys.Key.LUCK, StatKeys.Key.MOVEMENT
	]:
		gains[stat_key] = 0
	
	# Get job growth rates
	var job_growth_rates = _get_job_growth_rates(unit_id)
	
	# Combine base + job growth rates
	for stat_key in StatKeys.Key.values():
		if stat_key == StatKeys.Key.HP:
			continue  # HP handled separately
		
		var base_rate = base_growth_rates.get(stat_key, 0.0)
		var job_rate = job_growth_rates.get(stat_key, 0.0)  # FIXED: Direct enum lookup
		var total_growth_rate = base_rate + job_rate
		
		if total_growth_rate <= 0.0:
			continue
		
		# Handle guaranteed points (integer part)
		var guaranteed_points = int(total_growth_rate)
		gains[stat_key] += guaranteed_points
		
		# Handle fractional chance (decimal part)
		var fractional_chance = total_growth_rate - guaranteed_points
		if fractional_chance > 0.0 and randf() < fractional_chance:
			gains[stat_key] += 1
	
	return gains

func _roll_hp_gain(hp_growth_rate: float) -> int:
	"""Roll HP gain for level up"""
	var base_gain = 3
	var bonus_rolls = 3
	var hp_gain = base_gain
	
	for i in range(bonus_rolls):
		if randf() < hp_growth_rate:
			hp_gain += 1
		else:
			break
	
	return hp_gain

func _execute_level_up(unit_id: String, from_level: int, to_level: int, stats_comp: UnitStatsComponent, total_exp: int):
	# Roll for stat gains using both base and job growth rates
	var stat_gains = _roll_stat_gains(unit_id, stats_comp.growth_rates)
	var hp_gain = _roll_hp_gain(stats_comp.growth_rates.get(StatKeys.Key.HP, 0.5))
	
	# Rest stays the same...
	
	# Store the level up result in storage
	battle_exp_storage.add_level_up(unit_id, from_level, to_level, stat_gains, hp_gain)
	
	# Apply the level up to the battle stats (immediate effect for combat)
	_apply_level_up_to_battle_stats(unit_id, to_level, stat_gains, hp_gain, total_exp)
	
	# Emit level up event
	if battle_events and battle_events.has_signal("unit_level_up"):
		battle_events.unit_level_up.emit(unit_id, from_level, to_level, stat_gains, hp_gain)
	
	print("LEVEL UP: %s (Lv%d -> Lv%d) gained %d HP and stats: %s" % [
		unit_id, from_level, to_level, hp_gain, stat_gains
	])
	
	# Check for additional level ups (recursive)
	_process_level_ups(unit_id)

func _apply_level_up_to_battle_stats(unit_id: String, new_level: int, stat_gains: Dictionary, hp_gain: int, total_exp: int):
	"""Apply level up gains to current battle stats using ExperienceCurve"""
	var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
	if not battle_stats_node or not battle_stats_node.stats:
		return
	
	var stats_comp = battle_stats_node.stats
	
	# Set the new level
	stats_comp.level = new_level
	
	# Apply base stat increases
	for stat_key in stat_gains:
		var gain = stat_gains[stat_key]
		if gain > 0:
			stats_comp.base_stats[stat_key] += gain
	
	# Apply HP increase
	stats_comp.max_hp += hp_gain
	stats_comp.current_hp += hp_gain  # Gain full HP on level up
	
	# Update EXP using the curve
	stats_comp.current_exp = total_exp
	var exp_needed_for_next = experience_curve.total_xp_for_level(new_level + 1)
	stats_comp.exp_to_next_level = max(0, exp_needed_for_next - total_exp)
	
	# Force stats recalculation
	stats_comp._recalculate_all_stats()

func _calculate_exp_for_level(level: int) -> int:
	"""Calculate EXP requirement for a given level"""
	return base_exp_requirement + ((level - 1) * exp_growth_per_level)

# ============================================================================
# UTILITY METHODS
# ============================================================================

func get_status() -> String:
	"""Get processor status"""
	if not battle_registry:
		return "missing_battle_registry"
	if not battle_exp_storage:
		return "missing_exp_storage"
	return "active"

func validate_dependencies() -> Dictionary:
	"""Validate all dependencies"""
	var issues = []
	
	if not battle_registry:
		issues.append("Missing BattleRegistry")
	if not battle_events:
		issues.append("Missing BattleEventBus")
	if not battle_exp_storage:
		issues.append("Missing BattleExpStorage")
	if not damage_manager:
		issues.append("Missing DamageManager")
	
	return {
		"valid": issues.size() == 0,
		"issues": issues
	}

func debug_exp_system():
	"""Debug EXP system status"""
	print("=== BATTLE EXP PROCESSOR DEBUG ===")
	print("Status: %s" % get_status())
	
	var validation = validate_dependencies()
	print("Dependencies: %s" % ("OK" if validation.valid else "MISSING"))
	if not validation.valid:
		print("Issues: %s" % validation.issues)
	
	if battle_exp_storage:
		var totals = battle_exp_storage.get_battle_totals()
		print("Total EXP Awarded: %d" % totals.total_exp_awarded)
		print("Total Levels Gained: %d" % totals.total_levels_gained)
		print("Units Tracked: %d" % totals.units_tracked)
	
	print("==================================")
