extends Resource
class_name StatModifier

enum Op { ADD, MUL, OVERRIDE }

@export var stat_key: int : set = set_stat_key, get = get_stat_key
@export var op: Op = Op.ADD
@export var value: float = 0.0
@export var source_id: String : set = set_source_id, get = get_source_id
@export var duration_turns: int = -1 : set = set_duration_turns, get = get_duration_turns
@export var priority: int = 0
@export var stacks: int = 1 : set = set_stacks, get = get_stacks

# Internal storage
var _stat_key: int = 0
var _source_id: String = ""
var _duration_turns: int = -1
var _stacks: int = 1

# -----------------------------------------------------------------------------
# VALIDATION SETTERS/GETTERS
# -----------------------------------------------------------------------------

func set_stat_key(new_stat_key: int) -> void:
	if new_stat_key < 0 or new_stat_key >= StatKeys.Key.size():
		push_error("Invalid stat key: %d. Must be between 0 and %d" % [new_stat_key, StatKeys.Key.size() - 1])
		return
	_stat_key = new_stat_key

func get_stat_key() -> int:
	return _stat_key

func set_source_id(new_source_id: String) -> void:
	if new_source_id.is_empty():
		push_warning("StatModifier source_id is empty - this may cause issues with removal")
	_source_id = new_source_id

func get_source_id() -> String:
	return _source_id

func set_duration_turns(new_duration_turns: int) -> void:
	if new_duration_turns == 0:
		push_warning("StatModifier duration set to 0 - modifier will expire immediately")
	_duration_turns = new_duration_turns

func get_duration_turns() -> int:
	return _duration_turns

func set_stacks(new_stacks: int) -> void:
	if new_stacks < 0:
		push_error("StatModifier stacks cannot be negative: %d" % new_stacks)
		_stacks = 0
		return
	_stacks = new_stacks

func get_stacks() -> int:
	return _stacks

# -----------------------------------------------------------------------------
# CONSTRUCTOR AND FACTORY METHODS
# -----------------------------------------------------------------------------

func _init(
	new_stat_key: int = 0,
	new_op: Op = Op.ADD,
	new_value: float = 0.0,
	new_source_id: String = "",
	new_duration: int = -1,
	new_priority: int = 0,
	new_stacks: int = 1
) -> void:
	set_stat_key(new_stat_key)
	op = new_op
	value = new_value
	set_source_id(new_source_id)
	set_duration_turns(new_duration)
	priority = new_priority
	set_stacks(new_stacks)

static func create_add(new_stat_key: int, new_value: float, new_source_id: String, new_duration: int = -1, new_stacks: int = 1) -> StatModifier:
	return StatModifier.new(new_stat_key, Op.ADD, new_value, new_source_id, new_duration, 0, new_stacks)

static func create_multiply(new_stat_key: int, multiplier: float, new_source_id: String, new_duration: int = -1, new_stacks: int = 1) -> StatModifier:
	return StatModifier.new(new_stat_key, Op.MUL, multiplier, new_source_id, new_duration, 0, new_stacks)

static func create_override(new_stat_key: int, new_value: float, new_source_id: String, new_priority: int = 0, new_duration: int = -1) -> StatModifier:
	return StatModifier.new(new_stat_key, Op.OVERRIDE, new_value, new_source_id, new_duration, new_priority, 1)

# -----------------------------------------------------------------------------
# UTILITY METHODS
# -----------------------------------------------------------------------------

func is_expired() -> bool:
	return _duration_turns == 0

func is_infinite() -> bool:
	return _duration_turns < 0

func tick_duration() -> bool:
	if _duration_turns > 0:
		_duration_turns -= 1
		return _duration_turns <= 0
	return false

func get_effective_value() -> float:
	return value * max(1, _stacks)

func add_stacks(amount: int) -> void:
	set_stacks(_stacks + amount)

func remove_stacks(amount: int) -> bool:
	set_stacks(_stacks - amount)
	return _stacks <= 0

func duplicate_modifier() -> StatModifier:
	return StatModifier.new(_stat_key, op, value, _source_id, _duration_turns, priority, _stacks)

# -----------------------------------------------------------------------------
# VALIDATION AND DEBUG
# -----------------------------------------------------------------------------

func validate() -> bool:
	if _stat_key < 0 or _stat_key >= StatKeys.Key.size():
		push_error("Invalid stat_key: %d" % _stat_key)
		return false
	if _source_id.is_empty():
		push_warning("Empty source_id may cause removal issues")
	if _stacks < 0:
		push_error("Negative stacks: %d" % _stacks)
		return false
	match op:
		Op.MUL:
			if value < -1.0:
				push_warning("Multiplier %f will result in negative stats" % value)
		Op.OVERRIDE:
			if value < 0:
				push_warning("Override value %f is negative" % value)
	return true

func to_debug_string() -> String:
	var op_name = ["ADD", "MUL", "OVERRIDE"][op]
	var stat_name = StatKeys.key_to_name(_stat_key)
	var duration_str = "∞" if _duration_turns < 0 else str(_duration_turns)
	var stacks_str = "" if _stacks <= 1 else " x%d" % _stacks
	
	return "%s %s %+.1f%s [%s] (%s turns)%s" % [
		_source_id, stat_name, value, 
		"%" if op == Op.MUL else "",
		op_name, duration_str, stacks_str
	]

func _to_string() -> String:
	return to_debug_string()

func to_dictionary() -> Dictionary:
	return {
		"stat_key": _stat_key,
		"stat_name": StatKeys.key_to_name(_stat_key),
		"op": op,
		"op_name": ["ADD", "MUL", "OVERRIDE"][op],
		"value": value,
		"source_id": _source_id,
		"duration_turns": _duration_turns,
		"priority": priority,
		"stacks": _stacks,
		"effective_value": get_effective_value()
	}

static func from_dictionary(data: Dictionary) -> StatModifier:
	var modifier = StatModifier.new()
	
	if data.has("stat_key"):
		modifier.set_stat_key(data["stat_key"])
	elif data.has("stat_name"):
		modifier.set_stat_key(StatKeys.name_to_key(data["stat_name"]))
	
	modifier.op = data.get("op", Op.ADD)
	modifier.value = data.get("value", 0.0)
	modifier.set_source_id(data.get("source_id", ""))
	modifier.set_duration_turns(data.get("duration_turns", -1))
	modifier.priority = data.get("priority", 0)
	modifier.set_stacks(data.get("stacks", 1))
	
	return modifier

# -----------------------------------------------------------------------------
# COMPARISON OPERATORS
# -----------------------------------------------------------------------------

func _eq(other) -> bool:
	if not other is StatModifier:
		return false
	
	return (_stat_key == other._stat_key and
			op == other.op and
			value == other.value and
			_source_id == other._source_id and
			priority == other.priority)

func has_same_source(other: StatModifier) -> bool:
	return _source_id == other._source_id

func affects_same_stat(other: StatModifier) -> bool:
	return _stat_key == other._stat_key

func can_stack_with(other: StatModifier) -> bool:
	return (
		has_same_source(other) and
		affects_same_stat(other) and
		op == other.op and
		value == other.value and
		op != Op.OVERRIDE
	)

# -----------------------------------------------------------------------------
# BUILT-IN MODIFIER TEMPLATES
# -----------------------------------------------------------------------------

class Templates:
	static func strength_boost(amount: int, source: String, turns: int = -1) -> StatModifier:
		return StatModifier.create_add(StatKeys.Key.POWER, amount, source, turns)

	static func defense_boost(amount: int, source: String, turns: int = -1) -> StatModifier:
		return StatModifier.create_add(StatKeys.Key.DEFENSE, amount, source, turns)

	static func speed_boost(amount: int, source: String, turns: int = -1) -> StatModifier:
		return StatModifier.create_add(StatKeys.Key.SPEED, amount, source, turns)

	static func stat_boost_percentage(stat_key: int, percent: float, source: String, turns: int = -1) -> StatModifier:
		return StatModifier.create_multiply(stat_key, percent / 100.0, source, turns)

	static func curse_stat(stat_key: int, reduction: int, source: String, turns: int = 3) -> StatModifier:
		return StatModifier.create_add(stat_key, -reduction, source, turns)

	static func equipment_bonus(stat_key: int, bonus: int, equipment_id: String) -> StatModifier:
		return StatModifier.create_add(stat_key, bonus, "equipment:" + equipment_id, -1)

	static func temporary_override(stat_key: int, new_value: int, source: String, turns: int, priority: int = 0) -> StatModifier:
		return StatModifier.create_override(stat_key, new_value, source, priority, turns)
