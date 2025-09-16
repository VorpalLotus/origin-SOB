extends Resource
class_name ExperienceCurve

@export var max_level: int = 99
@export var base_to_next: int = 30      # L1→2 baseline
@export var linear_k: float = 8.0       # adds with level
@export var quad_k: float = 2.0         # adds with level^2

var _thresholds: PackedInt64Array = []  # total xp needed to REACH level i (1-indexed: idx 1 = 0 XP)

func _init() -> void:
	_build_thresholds()

func _build_thresholds() -> void:
	_thresholds.resize(max_level + 1)
	_thresholds[1] = 0 # total xp at level 1
	var total := 0
	for L in range(1, max_level):
		var to_next := base_to_next + int(linear_k * L) + int(quad_k * L * L)
		to_next = max(1, to_next)
		total += to_next
		_thresholds[L + 1] = total

func total_xp_for_level(level: int) -> int:
	level = clamp(level, 1, max_level)
	return _thresholds[level]

func level_for_total_xp(total_xp: int) -> int:
	# binary search in thresholds
	if total_xp <= 0:
		return 1
	var lo := 1
	var hi := max_level
	while lo < hi:
		var mid := (lo + hi + 1) >> 1
		if _thresholds[mid] <= total_xp:
			lo = mid
		else:
			hi = mid - 1
	return lo

func xp_to_next(level: int, total_xp: int) -> int:
	level = clamp(level, 1, max_level)
	if level >= max_level:
		return 0
	var next_total := _thresholds[level + 1]
	return max(0, next_total - total_xp)
