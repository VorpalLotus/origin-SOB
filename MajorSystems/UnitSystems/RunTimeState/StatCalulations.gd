# ============================================================================
# WHAT YOU ACTUALLY NEED - STREAMLINED VERSION
# ============================================================================

# 1. KEEP: StatKeys.gd (Essential mapping)
# 2. KEEP: StatModifier.gd (Core modifier system)
# 3. KEEP: UnitStatsComponent.gd (Core logic - your main implementation)
# 4. SIMPLIFY: StatCalculator (reduce to equipment-only helpers)
# 5. OPTIONAL: BattleStatsNode (only if you need reactive signals)

# ============================================================================
# SIMPLIFIED STATCALCULATOR.GD - Equipment Integration Only
# ============================================================================
extends RefCounted
class_name StatCalculator

# Only keep equipment helpers since UnitStatsComponent handles core stats
static func get_equipment_modifiers(equip_comp: UnitEquipComponent) -> Array[StatModifier]:
	"""Convert equipment to StatModifiers for UnitStatsComponent"""
	var modifiers: Array[StatModifier] = []
	
	if not equip_comp:
		return modifiers
	
	# Process blood item
	if "equipped_blood_item" in equip_comp and equip_comp.equipped_blood_item:
		var item_mods = _item_to_modifiers(equip_comp.equipped_blood_item, "blood_item")
		modifiers.append_array(item_mods)
	
	# Process accessories
	if "equipped_accessories" in equip_comp and equip_comp.equipped_accessories is Array:
		for i in range(equip_comp.equipped_accessories.size()):
			var accessory = equip_comp.equipped_accessories[i]
			if accessory:
				var source_id = "accessory_%d" % i
				var item_mods = _item_to_modifiers(accessory, source_id)
				modifiers.append_array(item_mods)
	
	return modifiers

static func get_job_modifiers(job_comp: UnitJobComponent) -> Array[StatModifier]:
	"""Convert job bonuses to StatModifiers for UnitStatsComponent"""
	var modifiers: Array[StatModifier] = []
	
	if not job_comp or not JobManager:
		return modifiers
	
	var job_bonuses = JobManager.get_job_stat_modifiers(job_comp.current_job_id)
	for stat_name in job_bonuses:
		var stat_key = StatKeys.name_to_key(stat_name)
		if stat_key >= 0:
			var bonus = job_bonuses[stat_name]
			if bonus != 0:
				var mod = StatModifier.create_add(stat_key, bonus, "job:" + job_comp.current_job_id)
				modifiers.append(mod)
	
	return modifiers

static func _item_to_modifiers(item, source_id: String) -> Array[StatModifier]:
	"""Convert equipment item to StatModifiers"""
	var modifiers: Array[StatModifier] = []
	var bonuses = {}
	
	# Extract bonuses from item
	if item.has_method("get_stat_bonuses"):
		bonuses = item.get_stat_bonuses()
	elif "stat_bonuses" in item:
		bonuses = item.stat_bonuses
	
	# Convert to modifiers
	for stat_name in bonuses:
		var stat_key = StatKeys.name_to_key(stat_name)
		if stat_key >= 0:
			var bonus = bonuses[stat_name]
			if bonus != 0:
				var mod = StatModifier.create_add(stat_key, bonus, source_id)
				modifiers.append(mod)
	
	return modifiers

# ============================================================================
# ENHANCED UNITSTATSCOMPONENT - Add integration methods
# ============================================================================

# Add these methods to your existing UnitStatsComponent:
