# =============================================================================
# BattleOutcomeStore.gd (typed, max 8 IDs, storage-only)
# =============================================================================
extends Node
class_name BattleOutcomeStore

@export var battle_event_bus: BattleEventBus

signal outcome_ready(summary: Dictionary)
signal unit_marked_permadead(unit_id: String)
signal recorded_exp(unit_id: String, amount: int)
signal recorded_level(unit_id: String, new_level: int, gains: Dictionary)

const MAX_IDS := 8

# Typed record to avoid Variant warnings
class LevelProgress:
	var new_level: int = 0
	var stat_gains: Dictionary[int, int] = {}  # stat_key -> total gain

# --- State (fully typed) -----------------------------------------------------
var _ended: bool = false

var _permadead: Dictionary[String, bool] = {}           # unit_id -> true
var _exp: Dictionary[String, int] = {}                  # unit_id -> total exp
var _levels: Dictionary[String, LevelProgress] = {}     # unit_id -> LevelProgress
var _temp_stat_clear: Dictionary[String, bool] = {}     # unit_id -> true

# Keep insertion/update order for ID cap
var _id_order: Array[String] = []  # newest at end

func _ready() -> void:
	if battle_event_bus:
		if battle_event_bus.has_signal("unit_death_finalized"):
			battle_event_bus.unit_death_finalized.connect(_on_unit_death_finalized)
		elif battle_event_bus.has_signal("unit_died_permanently"):
			battle_event_bus.unit_died_permanently.connect(_on_unit_death_finalized)

# -----------------------------------------------------------------------------
# Record API (called by other systems during battle)
# -----------------------------------------------------------------------------
func record_experience(unit_id: String, amount: int) -> void:
	if _ended or _permadead.has(unit_id):
		return
	_touch_id(unit_id)
	_exp[unit_id] = int(_exp.get(unit_id, 0)) + amount
	recorded_exp.emit(unit_id, amount)

func record_level_up(unit_id: String, new_level: int, stat_gains: Dictionary) -> void:
	if _ended or _permadead.has(unit_id):
		return
	_touch_id(unit_id)

	var rec: LevelProgress = _levels.get(unit_id) as LevelProgress
	if rec == null:
		rec = LevelProgress.new()
		rec.new_level = new_level
		rec.stat_gains = {}
		_levels[unit_id] = rec
	else:
		rec.new_level = max(rec.new_level, new_level)

	for key in stat_gains.keys():
		var skey: int = int(key)
		var prev: int = int(rec.stat_gains.get(skey, 0))
		rec.stat_gains[skey] = prev + int(stat_gains[key])

	recorded_level.emit(unit_id, new_level, stat_gains)

func request_temporary_stat_clear(unit_id: String) -> void:
	if _ended:
		return
	_touch_id(unit_id)
	_temp_stat_clear[unit_id] = true

# -----------------------------------------------------------------------------
# Deaths (only via event bus)
# -----------------------------------------------------------------------------
func _on_unit_death_finalized(unit_id: String) -> void:
	if _ended:
		return
	_touch_id(unit_id)
	if _permadead.has(unit_id):
		return
	_permadead[unit_id] = true
	unit_marked_permadead.emit(unit_id)

# -----------------------------------------------------------------------------
# End-of-battle (emit once, then freeze)
# -----------------------------------------------------------------------------
func emit_outcome_summary() -> void:
	if _ended:
		return
	_ended = true

	var summary: Dictionary = {
		"experience": _exp.duplicate(true),             # Dictionary[String,int]
		"levels": _copy_levels(),                       # Dictionary[String,Dictionary]
		"permanent_deaths": (_permadead.keys() as Array),      # Array[String]
		"temporary_stat_clears": (_temp_stat_clear.keys() as Array), # Array[String]
	}
	outcome_ready.emit(summary)

func reset_for_next_battle() -> void:
	_ended = false
	_permadead.clear()
	_exp.clear()
	_levels.clear()
	_temp_stat_clear.clear()
	_id_order.clear()

# -----------------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------------
func _copy_levels() -> Dictionary:
	var out: Dictionary = {}
	for uid in _levels.keys():
		var rec: LevelProgress = _levels[uid]
		out[uid] = {
			"new_level": rec.new_level,
			"stat_gains": rec.stat_gains.duplicate(true)
		}
	return out

func _touch_id(unit_id: String) -> void:
	# Move to end if present
	var idx := _id_order.find(unit_id)
	if idx != -1:
		_id_order.remove_at(idx)
	else:
		# New ID: if at cap, evict the oldest
		if _id_order.size() >= MAX_IDS:
			var evict_id: String = _id_order[0]
			_id_order.remove_at(0)
			# Remove from all maps (safe if absent)
			_permadead.erase(evict_id)
			_exp.erase(evict_id)
			_levels.erase(evict_id)
			_temp_stat_clear.erase(evict_id)
	_id_order.append(unit_id)
