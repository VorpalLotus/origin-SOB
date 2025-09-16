# res://Scripts/Data/BloodItem.gd
# === SYSTEM: BloodItem.gd ===
# === Purpose ===
# Equipment template for primary items (weapon + armor combined).
# Simple data container with bloodline compatibility.
#
# === This system ONLY does: ===
# - Store item identity and stat bonuses
# - Basic bloodline compatibility checking
# - Simple validation
#
# === This system NEVER does: ===
# - Handle equipment logic or assignment
# - Modify unit stats directly
# - Manage inventory or ownership

extends Resource
class_name BloodItem

# ============================================================================  
# CORE IDENTITY
# ============================================================================  
@export var item_id: String = ""
@export var name: String = ""
@export var description: String = ""
@export var rarity: Rarity.Type = Rarity.Type.COMMON

# ============================================================================  
# BLOODLINE COMPATIBILITY
# ============================================================================  
@export_enum("Hollows", "vark", "curio", "rifter", "kalixis", "asylon", "luminous", "void", "creator")
var primary_bloodline: String = ""
# ============================================================================  
# STAT BONUSES
# ============================================================================  
@export var hp_bonus: int = 0
@export var power_bonus: int = 0
@export var defense_bonus: int = 0
@export var speed_bonus: int = 0
@export var intellect_bonus: int = 0
@export var ego_bonus: int = 0
@export var beauty_bonus: float = 0.0
@export var luck_bonus: int = 0
@export_group("Pricing")
@export var base_value: int = 100
@export var value_modifier: float = 1.0
# ============================================================================  
# ABILITIES AND EFFECTS
# ============================================================================  
@export var granted_abilities: Array[String] = []  # Ability IDs this item grants these are only gained on battle, this should not touch anything untell battle
@export var passive_effects: Array[String] = []  # Passive ability granted only in battle by adding it to equipt abilities passive in copy from the battle registsry 

# ============================================================================  
# RUNTIME METADATA
# ============================================================================  
var equipped_by_unit_id: String = ""

# ============================================================================  
# CORE API
# ============================================================================  
func is_valid() -> bool:
	"""Basic validation"""
	return item_id != "" and name != "" 


# ============================================================================  
# STAT HELPERS (For StatCalculator)
# ============================================================================  
func get_stat_bonus(stat_key) -> int:
	"""Get bonus using StatKeys.Key enum or stat name string"""
	if typeof(stat_key) == TYPE_STRING:
		stat_key = StatKeys.name_to_key(stat_key)

	match stat_key:
		StatKeys.Key.HP:
			return hp_bonus
		StatKeys.Key.POWER:
			return power_bonus
		StatKeys.Key.DEFENSE:
			return defense_bonus
		StatKeys.Key.SPEED:
			return speed_bonus
		StatKeys.Key.INTELLECT:
			return intellect_bonus
		StatKeys.Key.EGO:
			return ego_bonus
		StatKeys.Key.LUCK:
			return luck_bonus
		StatKeys.Key.MAGICA:
			return 0  # Optional: you can define magica_bonus later
		_:
			return int(beauty_bonus) if stat_key == -1 else 0  # Fallback for beauty or unknown

func get_all_stat_bonuses() -> Dictionary:
	"""Get all stat bonuses using StatKeys.Key enums"""
	return {
		StatKeys.Key.HP: hp_bonus,
		StatKeys.Key.POWER: power_bonus,
		StatKeys.Key.DEFENSE: defense_bonus,
		StatKeys.Key.SPEED: speed_bonus,
		StatKeys.Key.INTELLECT: intellect_bonus,
		StatKeys.Key.EGO: ego_bonus,
		StatKeys.Key.LUCK: luck_bonus,
		# No bonus for MAGICA or MOVEMENT defined
	}
func get_stat_display_name(key: int) -> String:
	match key:
		StatKeys.Key.HP: return "Health"
		StatKeys.Key.POWER: return "Power"
		StatKeys.Key.DEFENSE: return "Defense"
		StatKeys.Key.SPEED: return "Speed"
		StatKeys.Key.INTELLECT: return "Intellect"
		StatKeys.Key.EGO: return "Ego"
		StatKeys.Key.LUCK: return "Luck"
		StatKeys.Key.MAGICA: return "Magica"
		StatKeys.Key.MOVEMENT: return "Movement"
		_: return "Unknown"


# ============================================================================  
# SERIALIZATION
# ============================================================================  
func serialize() -> Dictionary:
	"""Convert to dictionary for saving"""
	return {
		"item_id": item_id,
		"name": name,
		"description": description,
		"rarity": rarity,
		"primary_bloodline": primary_bloodline,
		"power_bonus": power_bonus,
		"defense_bonus": defense_bonus,
		"speed_bonus": speed_bonus,
		"intellect_bonus": intellect_bonus,
		"ego_bonus": ego_bonus,
		"beauty_bonus": beauty_bonus,
		"granted_abilities": granted_abilities,
		"passive_effects": passive_effects,
		"equipped_by_unit_id": equipped_by_unit_id,
		"luck_bonus": luck_bonus,
		"hp_bonus": hp_bonus,
	}

static func deserialize(data: Dictionary) -> BloodItem:
	"""Create BloodItem from dictionary data"""
	var item = BloodItem.new()
	
	# Core identity
	item.item_id = data.get("item_id", "")
	item.name = data.get("name", "")
	item.description = data.get("description", "")
	item.rarity = Rarity.deserialize_rarity(data.get("rarity", "common"))
	
	# Bloodline compatibility
	item.primary_bloodline = data.get("primary_bloodline", "")
	
	# Stat bonuses
	item.power_bonus = data.get("power_bonus", 0)
	item.defense_bonus = data.get("defense_bonus", 0)
	item.speed_bonus = data.get("speed_bonus", 0)
	item.intellect_bonus = data.get("intellect_bonus", 0)
	item.ego_bonus = data.get("ego_bonus", 0)
	item.beauty_bonus = data.get("beauty_bonus", 0.0)
	item.hp_bonus= data.get("hp_bonus", 0.0)
	item.luck_bonus= data.get("luck_bonus", 0.0)
	# Abilities and effects
	item.granted_abilities = data.get("granted_abilities", [])
	item.passive_effects = data.get("passive_effects", [])
	
	# Runtime metadata
	item.equipped_by_unit_id = data.get("equipped_by_unit_id", "")
	item.durability = data.get("durability", 100)
	item.usage_count = data.get("usage_count", 0)
	
	return item
