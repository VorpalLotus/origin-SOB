
# ============================================================================
# UPDATED ABILITY BOOK - With generation support
# ============================================================================
extends Resource
class_name AbilityBook

# ============================================================================
# CORE PROPERTIES
# ============================================================================
@export var item_id: String = ""  
@export var name: String = ""
@export var description: String = ""
@export var icon: Texture2D
@export var rarity: String = "common"
@export var value: int = 100

# ============================================================================
# ABILITY TEACHING
# ============================================================================
@export var ability_id: String = ""
@export var prerequisite_ability: String = ""  # Required ability (if any)
@export var required_arc: String = ""  # Required story arc (if any)

# ============================================================================
# LOOT GENERATION PROPERTIES
# ============================================================================
@export_group("Loot Generation")
@export var generation_weight: float = 1.0  # Higher = more likely to drop
@export var min_arcs_completed: int = 0     # Minimum arcs needed for this book to drop
@export_group("Pricing")
@export var base_value: int = 100
@export var value_modifier: float = 1.0
# ============================================================================
# VALIDATION
# ============================================================================
func is_valid() -> bool:
	return not item_id.is_empty() and not name.is_empty() and not ability_id.is_empty()

# ============================================================================
# TEACHING LOGIC
# ============================================================================
func can_teach_to_unit(unit_id: String, known_abilities: Array[String], completed_arcs: Array[String]) -> Dictionary:
	var result = {"can_teach": false, "reason": ""}
	
	if ability_id.is_empty():
		result.reason = "no_ability_configured"
		return result
	
	if not DataManager.has_ability(ability_id):
		result.reason = "ability_not_found"
		return result
	
	# Check required story arc
	if not required_arc.is_empty():
		if not required_arc in completed_arcs:
			result.reason = "arc_not_completed"
			return result
	
	# Check prerequisite ability
	if not prerequisite_ability.is_empty():
		if not prerequisite_ability in known_abilities:
			result.reason = "missing_prerequisite"
			return result
	
	if ability_id in known_abilities:
		result.reason = "already_known"
		return result
	
	result.can_teach = true
	return result

func teach_to_unit(unit_id: String, known_abilities: Array[String], completed_arcs: Array[String]) -> Dictionary:
	var result = {"success": false, "reason": ""}
	
	var validation = can_teach_to_unit(unit_id, known_abilities, completed_arcs)
	if not validation.can_teach:
		result.reason = validation.reason
		return result
	
	result.success = true
	result.reason = "ability_learned"
	
	print("🎓 AbilityBook: %s learned %s from book" % [unit_id, ability_id])
	return result

# ============================================================================
# UTILITY METHODS
# ============================================================================
func get_requirements_text() -> String:
	var requirements: Array[String] = []
	
	if not required_arc.is_empty():
		requirements.append("Complete: %s" % required_arc)
	
	if not prerequisite_ability.is_empty():
		requirements.append("Requires: %s" % prerequisite_ability)
	
	if requirements.is_empty():
		return "No requirements"
	
	return ", ".join(requirements)

func get_ability_type() -> String:
	return DataManager.get_ability_type(ability_id)

# ============================================================================
# SERIALIZATION
# ============================================================================
func serialize() -> Dictionary:
	return {
		"item_id": item_id,
		"name": name,
		"description": description,
		"rarity": rarity,
		"value": value,
		"ability_id": ability_id,
		"prerequisite_ability": prerequisite_ability,
		"required_arc": required_arc,
		"generation_weight": generation_weight,
		"min_arcs_completed": min_arcs_completed
	}

static func deserialize(data: Dictionary) -> AbilityBook:
	var book = AbilityBook.new()
	
	book.item_id = data.get("item_id", "")
	book.name = data.get("name", "")
	book.description = data.get("description", "")
	book.rarity = data.get("rarity", "common")
	book.value = data.get("value", 100)
	book.ability_id = data.get("ability_id", "")
	book.prerequisite_ability = data.get("prerequisite_ability", "")
	book.required_arc = data.get("required_arc", "")
	book.generation_weight = data.get("generation_weight", 1.0)
	book.min_arcs_completed = data.get("min_arcs_completed", 0)
	
	return book
