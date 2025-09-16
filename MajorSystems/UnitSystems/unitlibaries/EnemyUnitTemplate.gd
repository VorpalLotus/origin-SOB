# =============================================================================
# EnemyUnitTemplate.gd - Static unit data for enemy units
# =============================================================================
class_name EnemyUnitTemplate
extends Resource

@export var unit_id: String = ""
@export var unit_name: String = ""
@export var bloodline_id: String = ""
@export var difficulty: String = "basic"  # basic, elite, boss, special
# Note: NO runtime data like health, position, etc.
# This is purely static template information

func _init(id: String = "", name: String = "", bloodline: String = "", diff: String = "basic"):
	unit_id = id
	unit_name = name
	bloodline_id = bloodline
	difficulty = diff

func is_valid() -> bool:
	return not unit_id.is_empty() and not unit_name.is_empty() and not bloodline_id.is_empty()
