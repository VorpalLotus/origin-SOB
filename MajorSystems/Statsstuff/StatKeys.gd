# StatKeys.gd
extends Node
class_name StatKeys

enum Key { HP, POWER, DEFENSE, MAGICA, INTELLECT, EGO, SPEED, LUCK, MOVEMENT }

static func name_to_key(name: String) -> int:
	match name:
		"hp": return Key.HP
		"power": return Key.POWER
		"defense": return Key.DEFENSE
		"magica": return Key.MAGICA
		"intellect": return Key.INTELLECT
		"ego": return Key.EGO
		"speed": return Key.SPEED
		"luck": return Key.LUCK
		"movement": return Key.MOVEMENT
		_: return -1

static func key_to_name(key: int) -> String:
	match key:
		Key.HP: return "hp"
		Key.POWER: return "power"
		Key.DEFENSE: return "defense"
		Key.MAGICA: return "magica"
		Key.INTELLECT: return "intellect"
		Key.EGO: return "ego"
		Key.SPEED: return "speed"
		Key.LUCK: return "luck"
		Key.MOVEMENT: return "movement"
		_: return "unknown"

static func key_to_display_name(key: int) -> String:
	match key:
		Key.HP: return "Health"
		Key.POWER: return "Power"
		Key.DEFENSE: return "Defense"
		Key.MAGICA: return "Magica"
		Key.INTELLECT: return "Intellect"
		Key.EGO: return "Ego"
		Key.SPEED: return "Speed"
		Key.LUCK: return "Luck"
		Key.MOVEMENT: return "Movement"
		_: return "Unknown"
