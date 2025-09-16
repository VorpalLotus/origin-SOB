extends Resource
class_name UnitRomanceTemplate
# Template version - romance, anatomy, and personality traits for UnitD2

# === Sexual & Romantic Orientation ===
@export_enum("UNDEFINED", "STRAIGHT", "GAY", "BI")
var orientation: int = 2  # BI default

# === Anatomy ===
@export var has_penis: bool = true
@export var has_vagina: bool = true
@export var penis_size: float = 1.0
@export var genital_depth: float = 1.0
@export var stamina: float = 0.5
@export var is_monogamous: bool = true 

# === UNIT TYPE FLAGS ===
@export var is_bonded_pair: bool = false
@export var is_bonded_group: bool = false

# === REPRESENTS THESE CHARACTERS (for combo units) ===
@export var represents_characters: Array[String] = []  # ["alice", "bob", "dragon"]

# === TRAITS & PERSONALITY (merged from UnitTraitsComponent) ===
@export var tags: Array[String] = []
@export var personal_preferences: Array[Resource] = []

@export_enum("fierce", "gentle", "regal", "cute", "wild", "hideous", "alluring") 
var beauty_type: String = ""
@export_enum("bold", "nurturing", "stoic", "obsessive", "shy", "playful", "cold", "mischievous") 
var personality_type: String = ""

# ============================================================================
# CONVERSION TO RUNTIME DATA
# ============================================================================
func to_runtime_data() -> Dictionary:
	"""Convert template to runtime component data"""
	return {
		"orientation": orientation,
		"has_penis": has_penis,
		"has_vagina": has_vagina,
		"penis_size": penis_size,
		"genital_depth": genital_depth,
		"stamina": stamina,
		"is_monogamous": is_monogamous,
		"is_bonded_pair": is_bonded_pair,
		"is_bonded_group": is_bonded_group,
		"represents_characters": represents_characters.duplicate(),
		"tags": tags.duplicate(),
		"personal_preferences": _convert_personal_preferences_to_runtime(),
		"beauty_type": beauty_type,
		"personality_type": personality_type
	}

func _convert_personal_preferences_to_runtime() -> Array[String]:
	"""Convert Resource personal_preferences to string IDs for runtime"""
	var runtime_personal_preferences: Array[String] = []
	for personal_preferences in personal_preferences:
		if personal_preferences is Resource and "personal_preferences_id" in personal_preferences:
			runtime_personal_preferences.append(personal_preferences.personal_preferences_id)
		elif personal_preferences is Resource and "resource_path" in personal_preferences:
			# Extract filename as ID
			var path = personal_preferences.resource_path
			var filename = path.get_file().get_basename()
			runtime_personal_preferences.append(filename)
		else:
			runtime_personal_preferences.append(str(personal_preferences))
	return runtime_personal_preferences
