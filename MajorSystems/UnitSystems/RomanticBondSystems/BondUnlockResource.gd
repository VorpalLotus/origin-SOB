extends Resource
class_name BondUnlockResource

@export var unit_to_unlock: String
@export var unlock_type: String = "simple_pair"  # "dragon_hub", "full_poly", etc.
@export var required_partners: Array[String] = []

# This becomes much simpler - just data for the recruitment system to use
func get_unlock_data() -> Dictionary:
	return {
		"unit_id": unit_to_unlock,
		"type": unlock_type,
		"partners": required_partners
}
