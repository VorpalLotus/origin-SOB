# res://Scripts/Systems/EquipmentCalculator.gd
# === SYSTEM: EquipmentCalculator.gd ===
# === Purpose ===
# Calculate stat bonuses from equipped items. Simple aggregation only.
#
# === This system ONLY does: ===
# - Add up stat bonuses from equipped BloodItem
# - Add up stat bonuses from equipped accessories
# - Return totals for StatCalculator
#
# === This system NEVER does: ===
# - Equipment validation or management
# - Power ratings or analysis
# - Comparisons or summaries
# - UI updates or debugging
extends RefCounted
class_name EquipmentCalculator

# ============================================================================
# CORE API
# ============================================================================
static func get_equipment_stat_bonus(unit_state: GameUnitState, stat_name: String) -> float:
	"""Get total equipment bonus for one stat"""
	if not unit_state:
		return 0.0
	
	var total = 0.0
	
	# BloodItem bonus
	if unit_state.equipped_blood_item:
		total += _get_item_stat_bonus(unit_state.equipped_blood_item, stat_name)
	
	# Accessory bonuses
	if unit_state.equipped_accessories:
		for accessory in unit_state.equipped_accessories:
			if accessory:
				total += _get_accessory_stat_bonus(accessory, stat_name)
	
	return total

static func get_equipment_stat_bonuses(unit_state: GameUnitState, stat_names: Array[String]) -> Dictionary:
	"""Get equipment bonuses for multiple specific stats"""
	if not unit_state:
		return {}
	
	var bonuses = {}
	for stat_name in stat_names:
		bonuses[stat_name] = get_equipment_stat_bonus(unit_state, stat_name)
	
	return bonuses

static func get_all_equipment_bonuses(unit_state: GameUnitState) -> Dictionary:
	"""Get all equipment stat bonuses"""
	if not unit_state:
		return {}
	
	var bonuses = {}
	
	# BloodItem bonuses
	if unit_state.equipped_blood_item:
		var item_bonuses = _get_item_all_bonuses(unit_state.equipped_blood_item)
		for stat_name in item_bonuses:
			bonuses[stat_name] = item_bonuses[stat_name]
	
	# Accessory bonuses
	if unit_state.equipped_accessories:
		for accessory in unit_state.equipped_accessories:
			if accessory:
				var accessory_bonuses = _get_accessory_all_bonuses(accessory)
				for stat_name in accessory_bonuses:
					bonuses[stat_name] = bonuses.get(stat_name, 0.0) + accessory_bonuses[stat_name]
	
	return bonuses

# ============================================================================
# INTERNAL HELPERS
# ============================================================================
static func _get_item_stat_bonus(blood_item: BloodItem, stat_name: String) -> float:
	"""Get stat bonus from BloodItem"""
	if not blood_item:
		return 0.0
	
	return float(blood_item.get_stat_bonus(stat_name))

static func _get_item_all_bonuses(blood_item: BloodItem) -> Dictionary:
	"""Get all bonuses from BloodItem"""
	if not blood_item:
		return {}
	
	return blood_item.get_all_stat_bonuses()

static func _get_accessory_stat_bonus(accessory: ItemData, stat_name: String) -> float:
	"""Get stat bonus from accessory"""
	if not accessory or not accessory.stat_bonuses:
		return 0.0
	
	return float(accessory.stat_bonuses.get(stat_name, 0))

static func _get_accessory_all_bonuses(accessory: ItemData) -> Dictionary:
	"""Get all bonuses from accessory"""
	if not accessory or not accessory.stat_bonuses:
		return {}
	
	var bonuses = {}
	for stat_name in accessory.stat_bonuses:
		bonuses[stat_name] = float(accessory.stat_bonuses[stat_name])
	
	return bonuses
