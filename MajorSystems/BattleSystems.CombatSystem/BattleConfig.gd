# ============================================================================
# MINIMAL BATTLE MAP CONFIG
# ============================================================================
extends Resource
class_name BattleMapConfig

# ============================================================================
# BASIC INFO
# ============================================================================
@export var map_name: String = "Untitled Map"
@export var map_id: String = ""

# ============================================================================
# UTILITY METHODS
# ============================================================================
func get_battle_id() -> String:
	if map_id != "":
		return map_id
	return "battle_" + map_name.to_lower().replace(" ", "_")

func to_dictionary() -> Dictionary:
	return {
		"name": map_name,
		"id": get_battle_id()
	}

func from_dictionary(data: Dictionary) -> void:
	map_name = data.get("name", "Untitled Map")
	map_id = data.get("id", "")
