extends Resource
class_name ItemData

@export var name: String = ""
@export var item_id: String = ""
@export var description: String = ""
@export var icon: Texture2D

@export var item_type: String = "accessory"  # consider enum later
@export var rarity: Rarity.Type = Rarity.Type.COMMON

# Use stat key enums internally: StatKeys.Key -> int
@export var stat_bonuses: Dictionary = {}

@export_group("Pricing")
@export var base_value: int = 100
@export var value_modifier: float = 1.0

# =============================================================================
# VALIDATION
# =============================================================================
func is_valid() -> bool:
	return not name.is_empty() and not item_id.is_empty()

func get_stat_bonus(stat_key) -> int:
	if typeof(stat_key) == TYPE_STRING:
		stat_key = StatKeys.name_to_key(stat_key)
	return stat_bonuses.get(stat_key, 0)

func get_all_stat_bonuses() -> Dictionary:
	return stat_bonuses.duplicate(true)

# Convenience (optional)
func set_stat_bonus(stat_key, value: int) -> void:
	if typeof(stat_key) == TYPE_STRING:
		stat_key = StatKeys.name_to_key(stat_key)
	if stat_key != -1:
		stat_bonuses[stat_key] = value

# =============================================================================
# SERIALIZATION
# =============================================================================
func serialize() -> Dictionary:
	# Convert enum-keyed bonuses to string keys for JSON safety
	var bonuses_str := {}
	for k in stat_bonuses.keys():
		var name_key := StatKeys.key_to_name(int(k))
		bonuses_str[name_key] = int(stat_bonuses[k])

	return {
		"name": name,
		"item_id": item_id,
		"description": description,
		"item_type": item_type,
		"rarity": Rarity.rarity_to_string(rarity),
		"stat_bonuses": bonuses_str,
		"base_value": base_value,
		"value_modifier": value_modifier
		# Note: icon (Texture2D) is not serialized. If you need it, store a resource path separately.
	}

static func deserialize(data: Dictionary) -> ItemData:
	var item := ItemData.new()

	item.name = data.get("name", "")
	item.item_id = data.get("item_id", "")
	item.description = data.get("description", "")
	item.item_type = data.get("item_type", "accessory")

	# Rarity can come as string (preferred) or legacy int (fallback)
	var raw_rarity: Variant = data.get("rarity", "common")
	if typeof(raw_rarity) == TYPE_STRING:
		item.rarity = Rarity.string_to_rarity(raw_rarity)
	elif typeof(raw_rarity) == TYPE_INT:
		var idx: int = clampi(int(raw_rarity), int(Rarity.Type.COMMON), int(Rarity.Type.LEGENDARY))
		item.rarity = idx
	else:
		item.rarity = Rarity.Type.COMMON



	# Rebuild enum-keyed bonuses from string keys
	var bonuses_enum := {}
	var bonuses_src: Dictionary = data.get("stat_bonuses", {})
	for key_name in bonuses_src.keys():
		var enum_key := StatKeys.name_to_key(str(key_name))
		if enum_key != -1:
			bonuses_enum[enum_key] = int(bonuses_src[key_name])
	item.stat_bonuses = bonuses_enum

	item.base_value = int(data.get("base_value", 100))
	item.value_modifier = float(data.get("value_modifier", 1.0))

	# icon is intentionally not deserialized; handle via resource paths if needed
	return item
