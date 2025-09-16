# This is a two-layer stats system designed for performance and clean separation:
#
# LAYER 1: UnitStatsComponent (RefCounted - Pure Logic)
# - Handles all mathematical calculations, modifier management, and caching
# - Uses dirty-flag system: only recalculates stats when modifiers change
# - Applies modifiers in mathematical order: Override → Multiply → Add
# - No Godot dependencies, making it fast and testable
#
# LAYER 2: BattleStatsNode (Node - Godot Integration) 
# - Wraps the logic component and manages signal emission
# - Tracks previous values to detect exactly what changed
# - Emits precise signals (stat_changed, hp_changed, level_up) for reactive UI
# - Handles turn system integration and modifier expiration
#
# USAGE PATTERN:
# 1. Modify stats through BattleStatsNode methods (add_modifier, modify_hp, etc.)
# 2. Node delegates to UnitStatsComponent for calculations
# 3. Node compares old vs new values and emits change signals
# 4. UI/Battle systems react to signals without needing to poll for changes
#
# PERFORMANCE: Only dirty stats are recalculated, modifiers are grouped by stat,
# and all calculations use cached values until something actually changes.
# UnitStatsComponent.gd - Pure logic, RefCounted for performance
extends RefCounted
class_name UnitStatsComponent

# ============================================================================
# PURE LOGIC - NO NODE DEPENDENCIES
# ============================================================================

var unit_id: String = ""
var level: int = 1
var current_exp: int = 0
var exp_to_next_level: int = 100

# Health
var current_hp: int = 100
var max_hp: int = 100

# Base stats using enums
var base_stats := {
	StatKeys.Key.HP: 10,
	StatKeys.Key.POWER: 10,
	StatKeys.Key.DEFENSE: 10,
	StatKeys.Key.MAGICA: 10,
	StatKeys.Key.INTELLECT: 10,
	StatKeys.Key.EGO: 10,
	StatKeys.Key.SPEED: 10,
	StatKeys.Key.LUCK: 1,
	StatKeys.Key.MOVEMENT: 3
}

# Growth rates by enum
var growth_rates := {
	StatKeys.Key.HP: 0.5,
	StatKeys.Key.POWER: 0.3,
	StatKeys.Key.DEFENSE: 0.3,
	StatKeys.Key.MAGICA: 0.3,
	StatKeys.Key.INTELLECT: 0.3,
	StatKeys.Key.EGO: 0.3,
	StatKeys.Key.SPEED: 0.3,
	StatKeys.Key.LUCK: 0.1,
	StatKeys.Key.MOVEMENT: 0
}

# Combat-optimized modifier system
var _modifiers: Array[StatModifier] = []
var _dirty_stats: Dictionary = {}  # Changed from PackedInt32Array for O(1) lookup
var _modifier_version: int = 0

# Cache system
var cached_final_stats := {
	StatKeys.Key.HP: 0,
	StatKeys.Key.POWER: 0,
	StatKeys.Key.DEFENSE: 0,
	StatKeys.Key.MAGICA: 0,
	StatKeys.Key.INTELLECT: 0,
	StatKeys.Key.EGO: 0,
	StatKeys.Key.SPEED: 0,
	StatKeys.Key.LUCK: 0,
	StatKeys.Key.MOVEMENT: 0
}

var cached_derived_stats := {
	"crit_rate": 0.0,
	"spell_power": 0.0,
	"charm_resistance": 0.0,
	"max_hp": 0,
}

var is_cache_valid: bool = false
var _last_modifier_version: int = 0

# ============================================================================
# INITIALIZATION
# ============================================================================
func initialize_from_template(template_data: Dictionary) -> bool:
	"""Initialize from template data passed by GameUnitState
	Expected format: {"stats_template": UnitStatsTemplate}
	"""
	var success = true
	
	# GameUnitState passes: {"stats_template": UnitStatsTemplate}
	var stats_template = template_data.get("stats_template", null)
	
	if not stats_template:
		push_warning("UnitStatsComponent: No stats_template provided for unit %s" % unit_id)
		return false
	
	if stats_template is UnitStatsTemplate:
		# Direct Resource usage - preferred path
		_initialize_from_stats_template(stats_template)
	else:
		# Fallback for Dictionary format (legacy support)
		push_warning("UnitStatsComponent: Expected UnitStatsTemplate Resource, got Dictionary")
		_initialize_from_dictionary(stats_template)
	
	# Initialize core values
	level = 1
	current_exp = 0
	exp_to_next_level = _calculate_exp_for_next_level()
	
	# Calculate initial max HP from stats
	var hp_stat = base_stats.get(StatKeys.Key.HP, 100 )
	max_hp = hp_stat
	current_hp = max_hp
	
	_recalculate_all_stats()
	return success
func _initialize_from_stats_template(template: UnitStatsTemplate) -> void:
	"""Initialize from UnitStatsTemplate Resource - main path"""
	# Convert string keys to enum keys for base_stats
	for stat_name in template.base_stats:
		var stat_key = StatKeys.name_to_key(stat_name)
		if stat_key >= 0:
			base_stats[stat_key] = template.base_stats[stat_name]
		else:
			push_warning("UnitStatsComponent: Unknown stat name '%s'" % stat_name)
	
	# Convert string keys to enum keys for growth_rates
	for stat_name in template.growth_rates:
		var stat_key = StatKeys.name_to_key(stat_name)
		if stat_key >= 0:
			growth_rates[stat_key] = template.growth_rates[stat_name]
		else:
			push_warning("UnitStatsComponent: Unknown growth rate '%s'" % stat_name)
func _initialize_from_dictionary(template_dict: Dictionary) -> void:
	"""Initialize from Dictionary (legacy support)"""
	if template_dict.has("base_stats"):
		var template_stats = template_dict["base_stats"]
		for stat_name in template_stats:
			var stat_key = StatKeys.name_to_key(stat_name)
			if stat_key >= 0:
				base_stats[stat_key] = template_stats[stat_name]
	
	if template_dict.has("growth_rates"):
		var template_growth = template_dict["growth_rates"]
		for stat_name in template_growth:
			var stat_key = StatKeys.name_to_key(stat_name)
			if stat_key >= 0:
				growth_rates[stat_key] = template_growth[stat_name]
static func create_from_template(template: UnitStatsTemplate, target_unit_id: String = "") -> UnitStatsComponent:
	"""Factory method for direct creation from UnitStatsTemplate"""
	var stats_comp = UnitStatsComponent.new()
	stats_comp.unit_id = target_unit_id
	
	# Direct Resource initialization
	stats_comp._initialize_from_stats_template(template)
	
	# Initialize core values
	stats_comp.level = 1
	stats_comp.current_exp = 0
	stats_comp.exp_to_next_level = stats_comp._calculate_exp_for_next_level()
	
	# Calculate HP
	var hp_stat = stats_comp.base_stats.get(StatKeys.Key.HP, 100)
	stats_comp.max_hp = hp_stat 
	stats_comp.current_hp = stats_comp.max_hp
	
	stats_comp._recalculate_all_stats()
	return stats_comp
# ============================================================================
# MODIFIER SYSTEM (PURE LOGIC)
# ============================================================================

func add_modifier(mod: StatModifier) -> bool:
	"""Add a single modifier - returns true if successful"""
	if not _validate_modifier(mod):
		return false
	
	_modifiers.append(mod)
	_mark_stat_dirty(mod.stat_key)
	_modifier_version += 1
	return true

func add_modifiers(mods: Array[StatModifier]) -> bool:
	"""Batch add modifiers for efficiency"""
	if mods.is_empty():
		return true
	
	# Validate all modifiers first
	for mod in mods:
		if not _validate_modifier(mod):
			return false
	
	_modifiers.append_array(mods)
	for mod in mods:
		_mark_stat_dirty(mod.stat_key)
	_modifier_version += 1
	return true

func remove_modifier(mod: StatModifier) -> bool:
	"""Remove specific modifier"""
	var idx = _modifiers.find(mod)
	if idx >= 0:
		_modifiers.remove_at(idx)
		_mark_stat_dirty(mod.stat_key)
		_modifier_version += 1
		return true
	return false

func clear_modifiers_from_source(source_id: String) -> Array[StatModifier]:
	"""Remove all modifiers from source, return what was removed"""
	var removed_mods: Array[StatModifier] = []
	var affected_stats: Dictionary = {}
	
	for i in range(_modifiers.size() - 1, -1, -1):
		var mod = _modifiers[i]
		if mod.source_id == source_id:
			affected_stats[mod.stat_key] = true
			removed_mods.append(mod)
			_modifiers.remove_at(i)
	
	for stat_key in affected_stats.keys():
		_mark_stat_dirty(stat_key)
	
	if not affected_stats.is_empty():
		_modifier_version += 1
	
	return removed_mods

func tick_modifiers_turn() -> Array[StatModifier]:
	"""Process turn durations, return expired modifiers"""
	var expired_mods: Array[StatModifier] = []
	var changed_stats: Dictionary = {}
	
	for i in range(_modifiers.size() - 1, -1, -1):
		var mod = _modifiers[i]
		if mod.duration_turns > 0:
			mod.duration_turns -= 1
			if mod.duration_turns <= 0:
				changed_stats[mod.stat_key] = true
				expired_mods.append(mod)
				_modifiers.remove_at(i)
	
	if not changed_stats.is_empty():
		for stat_key in changed_stats.keys():
			_mark_stat_dirty(stat_key)
		_modifier_version += 1
	
	return expired_mods

func _validate_modifier(mod: StatModifier) -> bool:
	"""Validate modifier before adding"""
	if not mod:
		push_error("Cannot add null modifier")
		return false
	
	if mod.stat_key < 0 or mod.stat_key >= StatKeys.Key.size():
		push_error("Invalid stat key: %d" % mod.stat_key)
		return false
	
	if mod.stacks < 0:
		push_error("Invalid stacks value: %d" % mod.stacks)
		return false
	
	return true

# ============================================================================
# STAT CALCULATION (PURE LOGIC)
# ============================================================================

func get_final_stat(stat_key: int) -> int:
	"""Get final calculated stat value"""
	_ensure_cache_valid()
	return cached_final_stats.get(stat_key, base_stats.get(stat_key, 0))

func get_derived_stat(stat_name: String) -> float:
	"""Get derived stat value"""
	_ensure_cache_valid()
	return cached_derived_stats.get(stat_name, 0.0)

func _ensure_cache_valid() -> void:
	"""Ensure cache is current with clearer logic"""
	var needs_update = false
	
	# Check if modifiers changed
	if _modifier_version != _last_modifier_version:
		needs_update = true
		_last_modifier_version = _modifier_version
	
	# Check if stats are dirty
	if not _dirty_stats.is_empty():
		needs_update = true
	
	if needs_update:
		_recalculate_dirty_stats()
		_recalculate_derived_stats()
		_dirty_stats.clear()
		is_cache_valid = true

func _mark_stat_dirty(stat_key: int) -> void:
	"""Mark stat as needing recalculation"""
	_dirty_stats[stat_key] = true
	is_cache_valid = false

func _recalculate_all_stats() -> void:
	"""Force recalculation of all stats"""
	for stat_key in base_stats.keys():
		_mark_stat_dirty(stat_key)
	_ensure_cache_valid()

func _recalculate_dirty_stats() -> void:
	"""Recalculate only changed stats"""
	if _dirty_stats.is_empty():
		return
	
	# Group modifiers by stat
	var grouped_mods := {}
	for mod in _modifiers:
		if mod.stat_key in _dirty_stats:
			if not grouped_mods.has(mod.stat_key):
				grouped_mods[mod.stat_key] = []
			grouped_mods[mod.stat_key].append(mod)
	
	# Recalculate each dirty stat
	for stat_key in _dirty_stats.keys():
		_recalculate_single_stat(stat_key, grouped_mods.get(stat_key, []))

func _recalculate_single_stat(stat_key: int, mods: Array) -> void:
	"""Recalculate one stat with modifiers in proper mathematical order"""
	var base_value = base_stats.get(stat_key, 0)
	var growth_bonus = _calculate_level_growth_bonus_by_key(stat_key)
	var final_value = float(base_value + growth_bonus)
	
	if mods.is_empty():
		cached_final_stats[stat_key] = int(round(final_value))
		return
	
	# Apply modifiers in proper order: OVERRIDE → MUL → ADD
	
	# 1. Check for overrides - if present, use highest priority override as base
	var overrides = mods.filter(func(m): return m.op == StatModifier.Op.OVERRIDE)
	if not overrides.is_empty():
		overrides.sort_custom(func(a, b): return a.priority > b.priority)
		final_value = float(overrides[0].value)
		# Note: When overriding, we ignore base+growth and start from override value
	
	# 2. Apply multipliers to the current value (base+growth OR override)
	for mod in mods:
		if mod.op == StatModifier.Op.MUL:
			var multiplier = mod.value * max(1, mod.stacks)
			final_value *= (1.0 + multiplier)
	
	# 3. Apply additions last
	for mod in mods:
		if mod.op == StatModifier.Op.ADD:
			final_value += mod.value * max(1, mod.stacks)
	
	cached_final_stats[stat_key] = int(round(max(0, final_value)))

func _recalculate_derived_stats() -> void:
	"""Calculate derived stats from final stats"""
	var hp_stat = cached_final_stats.get(StatKeys.Key.HP, 100)
	var luck = cached_final_stats.get(StatKeys.Key.LUCK, 1)
	var magica = cached_final_stats.get(StatKeys.Key.MAGICA, 10)
	var intellect = cached_final_stats.get(StatKeys.Key.INTELLECT, 10)
	var ego = cached_final_stats.get(StatKeys.Key.EGO, 10)
	
	# Update max HP if changed
	var new_max_hp = hp_stat 
	if new_max_hp != max_hp:
		_update_max_hp(new_max_hp)
	
	# Calculate derived stats
	cached_derived_stats["crit_rate"] = 5.0 + (luck * 0.2)
	cached_derived_stats["spell_power"] = magica + (intellect * 0.5)
	cached_derived_stats["charm_resistance"] = ego * 0.2
	cached_derived_stats["max_hp"] = max_hp

func _calculate_level_growth_bonus_by_key(stat_key: int) -> int:
	"""Calculate level growth bonus"""
	if level <= 1:
		return 0
	var growth_rate = growth_rates.get(stat_key, 0.0)
	return int(growth_rate * (level - 1))

# ============================================================================
# HEALTH & EXPERIENCE (PURE LOGIC)
# ============================================================================

func modify_hp(amount: int) -> Dictionary:
	"""Modify HP and return change info"""
	var old_hp = current_hp
	current_hp = clamp(current_hp + amount, 0, max_hp)
	var actual_change = current_hp - old_hp
	
	return {
		"old_hp": old_hp,
		"new_hp": current_hp,
		"max_hp": max_hp,
		"change": actual_change,
		"died": old_hp > 0 and current_hp <= 0,
		"revived": old_hp <= 0 and current_hp > 0
	}

func add_experience(amount: int) -> Dictionary:
	"""Add experience and return level up info"""
	if amount <= 0:
		return {"leveled_up": false, "exp_added": 0}
	
	var old_level = level
	var old_exp = current_exp
	current_exp += amount
	
	var level_up_result = null
	if can_level_up():
		level_up_result = try_level_up()
	
	return {
		"leveled_up": level_up_result != null and level_up_result.success,
		"old_level": old_level,
		"new_level": level,
		"exp_added": amount,
		"old_exp": old_exp,
		"new_exp": current_exp,
		"hp_gained": level_up_result.get("hp_gained", 0) if level_up_result else 0
	}

func try_level_up() -> Dictionary:
	"""Attempt to level up with better HP handling"""
	if not can_level_up():
		return {"success": false}
	
	var old_level = level
	var old_max_hp = max_hp
	
	level += 1
	current_exp -= exp_to_next_level
	exp_to_next_level = _calculate_exp_for_next_level()
	
	# Recalculate stats for new level
	_recalculate_all_stats()
	
	# Handle HP increase from level up
	var hp_gained = max_hp - old_max_hp
	if hp_gained > 0:
		current_hp += hp_gained  # Give full HP bonus on level up
		current_hp = min(current_hp, max_hp)
	
	return {
		"success": true,
		"old_level": old_level,
		"new_level": level,
		"hp_gained": hp_gained,
		"old_max_hp": old_max_hp,
		"new_max_hp": max_hp
	}

func can_level_up() -> bool:
	return current_exp >= exp_to_next_level

func _calculate_exp_for_next_level() -> int:
	return 100 + (level * 25)

func _update_max_hp(new_max_hp: int) -> Dictionary:
	"""Update max HP with better tracking"""
	var old_max = max_hp
	var old_current = current_hp
	
	if new_max_hp != max_hp:
		var hp_ratio = float(current_hp) / float(max_hp) if max_hp > 0 else 1.0
		max_hp = new_max_hp
		# Maintain ratio (can be changed to maintain absolute value if preferred)
		current_hp = min(int(max_hp * hp_ratio), max_hp)
	
	return {
		"old_max": old_max,
		"new_max": max_hp,
		"old_current": old_current,
		"new_current": current_hp,
		"changed": old_max != max_hp
	}

# ============================================================================
# COMBAT QUERIES (HIGH PERFORMANCE)
# ============================================================================

func get_combat_stats() -> Dictionary:
	"""Get essential combat stats"""
	_ensure_cache_valid()
	return {
		"power": cached_final_stats.get(StatKeys.Key.POWER, 10),
		"defense": cached_final_stats.get(StatKeys.Key.DEFENSE, 10),
		"speed": cached_final_stats.get(StatKeys.Key.SPEED, 10),
		"luck": cached_final_stats.get(StatKeys.Key.LUCK, 1),
		"crit_rate": cached_derived_stats.get("crit_rate", 5.0),
		"max_hp": max_hp,
		"current_hp": current_hp
	}

func get_damage_stats() -> Array[int]:
	"""Get damage stats as array for fast access"""
	_ensure_cache_valid()
	return [
		cached_final_stats.get(StatKeys.Key.POWER, 10),
		cached_final_stats.get(StatKeys.Key.MAGICA, 10),
		int(cached_derived_stats.get("spell_power", 10.0))
	]

func get_defense_stats() -> Array[int]:
	"""Get defense stats as array for fast access"""
	_ensure_cache_valid()
	return [
		cached_final_stats.get(StatKeys.Key.DEFENSE, 10),
		cached_final_stats.get(StatKeys.Key.EGO, 10),
		int(cached_derived_stats.get("charm_resistance", 0.0))
	]

# ============================================================================
# EQUIPMENT/STATUS INTEGRATION
# ============================================================================

func on_equipment_changed(equipment_mods: Array[StatModifier]) -> Array[StatModifier]:
	"""Handle equipment changes, return old modifiers"""
	var old_mods = clear_modifiers_from_source("equipment")
	if not equipment_mods.is_empty():
		add_modifiers(equipment_mods)
	return old_mods

func on_status_effect_changed(effect_mods: Array[StatModifier], source_id: String) -> Array[StatModifier]:
	"""Handle status effect changes, return old modifiers"""
	var old_mods = clear_modifiers_from_source(source_id)
	if not effect_mods.is_empty():
		add_modifiers(effect_mods)
	return old_mods
func sync_with_equipment(equip_comp: UnitEquipComponent) -> void:
	"""Sync equipment modifiers with component"""
	var equipment_mods = StatCalculator.get_equipment_modifiers(equip_comp)
	on_equipment_changed(equipment_mods)

func sync_with_job(job_comp: UnitJobComponent) -> void:
	"""Sync job modifiers with component"""
	var job_mods = StatCalculator.get_job_modifiers(job_comp)
	on_status_effect_changed(job_mods, "job")

func sync_all_external_modifiers(game_unit_state: GameUnitState) -> void:
	"""Sync all external modifiers (equipment, job, etc.)"""
	var equip_comp = game_unit_state.get_equipment_component()
	var job_comp = game_unit_state.get_job_component()
	
	if equip_comp:
		sync_with_equipment(equip_comp)
	
	if job_comp:
		sync_with_job(job_comp)

# ============================================================================
# GAMEUNITSTATE COMPATIBILITY METHODS
# ============================================================================

func invalidate_cache() -> void:
	"""GameUnitState compatibility - force cache invalidation"""
	_recalculate_all_stats()

# Legacy property access for GameUnitState compatibility
func set_base_stats(new_base_stats: Dictionary) -> void:
	"""Set base stats from Dictionary (GameUnitState compatibility)"""
	for stat_name in new_base_stats:
		var stat_key = StatKeys.name_to_key(stat_name)
		if stat_key >= 0:
			base_stats[stat_key] = new_base_stats[stat_name]
	_recalculate_all_stats()

func set_growth_rates(new_growth_rates: Dictionary) -> void:
	"""Set growth rates from Dictionary (GameUnitState compatibility)"""
	for stat_name in new_growth_rates:
		var stat_key = StatKeys.name_to_key(stat_name)
		if stat_key >= 0:
			growth_rates[stat_key] = new_growth_rates[stat_name]
	_recalculate_all_stats()

func get_base_stats() -> Dictionary:
	"""Get base stats as Dictionary (GameUnitState compatibility)"""
	var result = {}
	for stat_key in base_stats:
		result[StatKeys.key_to_name(stat_key)] = base_stats[stat_key]
	return result

func get_growth_rates() -> Dictionary:
	"""Get growth rates as Dictionary (GameUnitState compatibility)"""
	var result = {}
	for stat_key in growth_rates:
		result[StatKeys.key_to_name(stat_key)] = growth_rates[stat_key]
	return result

func debug_info() -> String:
	return "Stats[%s]: Lv%d HP:%d/%d Pow:%d Cache:%s Mods:%d" % [
		unit_id, level, current_hp, max_hp, 
		get_final_stat(StatKeys.Key.POWER), 
		is_cache_valid, _modifiers.size()
	]

func get_stat_breakdown(stat_key: int) -> Dictionary:
	"""Get detailed breakdown of how a stat is calculated"""
	var base_val = base_stats.get(stat_key, 0)
	var growth_val = _calculate_level_growth_bonus_by_key(stat_key)
	var mods = _modifiers.filter(func(m): return m.stat_key == stat_key)
	
	return {
		"base": base_val,
		"growth": growth_val,
		"modifiers": mods.map(func(m): return {"op": m.op, "value": m.value, "source": m.source_id}),
		"final": get_final_stat(stat_key)
	}

func get_all_modifiers() -> Array[StatModifier]:
	"""Get copy of all active modifiers"""
	return _modifiers.duplicate()

func get_modifiers_by_source(source_id: String) -> Array[StatModifier]:
	"""Get all modifiers from a specific source"""
	return _modifiers.filter(func(m): return m.source_id == source_id)

func _validate_state() -> bool:
	"""Debug validation of internal state"""
	if current_hp > max_hp:
		push_error("Invalid state: current_hp (%d) > max_hp (%d)" % [current_hp, max_hp])
		return false
	
	for stat_key in cached_final_stats:
		if stat_key < 0 or stat_key >= StatKeys.Key.size():
			push_error("Invalid stat key in cache: %d" % stat_key)
			return false
	
	return true
