extends Node
class_name Rarity

enum Type {
	COMMON,
	RARE,
	EPIC,
	LEGENDARY
}

static func rarity_to_string(rarity: Type) -> String:
	match rarity:
		Type.COMMON: return "common"
		Type.RARE: return "rare"
		Type.EPIC: return "epic"
		Type.LEGENDARY: return "legendary"
		_: return "unknown"
static func string_to_rarity(rarity_name: String) -> Type:
	match rarity_name.to_lower():
		"common": return Type.COMMON
		"rare": return Type.RARE
		"epic": return Type.EPIC
		"legendary": return Type.LEGENDARY
		_: return Type.COMMON


static func get_color(rarity: Type) -> Color:
	match rarity:
		Type.COMMON: return Color(1, 1, 1)
		Type.RARE: return Color(0.3, 0.6, 1)
		Type.EPIC: return Color(0.6, 0.2, 1)
		Type.LEGENDARY: return Color(1, 0.5, 0.1)
		_: return Color(1, 1, 1)
		

static func clamp_legacy_index(idx: int) -> Type:
	var clamped: int = clampi(idx, int(Type.COMMON), int(Type.LEGENDARY))
	return clamped
# Rarity.gd

static func deserialize_rarity(value: Variant) -> Rarity.Type:
	if typeof(value) == TYPE_STRING:
		return string_to_rarity(value)
	elif typeof(value) == TYPE_INT:
		return clamp_legacy_index(value)
	else:
		return Type.COMMON
