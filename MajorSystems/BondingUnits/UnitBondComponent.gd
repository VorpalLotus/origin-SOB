class_name UnitBondComponent
extends RefCounted

# --- CONFIG ---
const TURN_EXP_CAP_TOTAL         := 3.0
const PER_TARGET_COOLDOWN_TURNS  := 1
const DIMINISHING_BACKOFF        := 0.5
const FIRST_TIME_BONUS           := 1.25
const CRITICAL_EVENT_MULTIPLIER  := 2.0

# Keep a local mirror so we don't depend on autoload constants here
const MAX_PAIR_LEVEL             := 5

var interaction_multipliers: Dictionary[String, float] = {
	"talk": 1.5, "assist": 1.2, "heal": 1.0, "adjacent": 0.25, "gift": 1.4
}

# --- STATE ---
var unit_id: String = ""
var bond_experience: float = 0.0
var bond_level: int = 1

var total_interactions: int = 0
var successful_interactions: int = 0
var targets_interacted: Array[String] = []
var last_interaction_turn: int = -1

var exp_gained_this_turn: float = 0.0
var exp_gained_this_battle: float = 0.0
var per_target_counts_this_turn: Dictionary[String, int] = {}
var per_target_last_turn: Dictionary[String, int] = {}

signal bond_experience_gained(amount: float)
signal bond_level_up(old_level: int, new_level: int)
signal interaction_attempt_made(target_id: String, success: bool, interaction_type: String)
signal pair_bond_changed(target_id: String, delta: float, result: Dictionary)
signal pair_conversation_unlocked(target_id: String, new_level: int)

# --- Autoload resolver (works from RefCounted) ---
func _bond_store() -> Object:
	var st := Engine.get_main_loop() as SceneTree
	if st:
		return st.root.get_node_or_null("BondDataStorage")
	return null

# --- Lifecycle ---
func begin_turn(current_turn: int) -> void:
	exp_gained_this_turn = 0.0
	per_target_counts_this_turn.clear()
	last_interaction_turn = current_turn

# --- XP (unit meta) ---
func add_experience(amount: float) -> void:
	var old_exp: float = bond_experience
	bond_experience += amount
	bond_experience_gained.emit(amount)

	var new_level: int = _calculate_level_from_exp(bond_experience)
	if new_level > bond_level:
		var old_level: int = bond_level
		bond_level = new_level
		bond_level_up.emit(old_level, new_level)

# --- Interaction pipeline ---
func gain_with_target(
		target_id: String,
		base_amount: float,
		interaction_type: String,
		turn_number: int,
		is_critical: bool = false,
		success: bool = true
	) -> Dictionary:

	record_interaction(target_id, success, interaction_type, turn_number)

	if not _can_gain_from(target_id, turn_number):
		return {"gained": 0.0, "reason": "cooldown_or_cap"}

	var adjusted: float = _compute_amount(base_amount, target_id, interaction_type, turn_number, is_critical)
	if adjusted <= 0.0:
		return {"gained": 0.0, "reason": "adjusted_to_zero"}

	var remaining: float = max(TURN_EXP_CAP_TOTAL - exp_gained_this_turn, 0.0)
	var applied: float = min(adjusted, remaining)
	if applied <= 0.0:
		return {"gained": 0.0, "reason": "turn_cap_reached"}

	add_experience(applied)
	exp_gained_this_turn += applied
	exp_gained_this_battle += applied

	var store := _bond_store()
	if store and store.has_method("apply_bond_change"):
		var result: Dictionary = store.apply_bond_change(unit_id, target_id, applied)
		pair_bond_changed.emit(target_id, applied, result)
		if result.has("level_changed") and result["level_changed"] and result.has("new_level"):
			pair_conversation_unlocked.emit(target_id, int(result["new_level"]))
		return {"gained": applied, "result": result}
	else:
		# No storage available; still report local gain
		return {"gained": applied, "result": {}}

# --- Interaction log ---
func record_interaction(target_id: String, success: bool, interaction_type: String, turn_number: int) -> void:
	total_interactions += 1
	last_interaction_turn = turn_number

	if not targets_interacted.has(target_id):
		targets_interacted.append(target_id)

	if success:
		successful_interactions += 1

	var count: int = int(per_target_counts_this_turn.get(target_id, 0))
	per_target_counts_this_turn[target_id] = count + 1
	per_target_last_turn[target_id] = turn_number

	interaction_attempt_made.emit(target_id, success, interaction_type)

func get_success_rate() -> float:
	return 0.0 if total_interactions == 0 else float(successful_interactions) / float(total_interactions)

# --- Progress helper for UI ---
func get_progress_to_next_with(target_id: String) -> Dictionary:
	var store := _bond_store()
	if not store:
		return {"level": 0, "score": 0.0, "this_threshold": 0.0, "next_threshold": 1.0, "progress_01": 0.0}

	var score: float = 0.0
	var level: int = 0
	var this_t: float = 0.0
	var next_t: float = 1.0

	if store.has_method("get_bond_score"):
		score = float(store.get_bond_score(unit_id, target_id))
	if store.has_method("get_bond_level"):
		level = int(store.get_bond_level(unit_id, target_id))
	if store.has_method("get_level_threshold"):
		this_t = float(store.get_level_threshold(level))
		next_t = float(store.get_level_threshold(min(level + 1, MAX_PAIR_LEVEL)))

	var span: float = max(next_t - this_t, 0.001)
	var pct: float = clamp((score - this_t) / span, 0.0, 1.0)
	return {
		"level": level,
		"score": score,
		"this_threshold": this_t,
		"next_threshold": next_t,
		"progress_01": pct
	}

# --- Gating & math ---
func _can_gain_from(target_id: String, turn_number: int) -> bool:
	if exp_gained_this_turn >= TURN_EXP_CAP_TOTAL:
		return false
	var last: int = int(per_target_last_turn.get(target_id, -9999))
	return (turn_number - last) >= PER_TARGET_COOLDOWN_TURNS

func _compute_amount(base_amount: float, target_id: String, interaction_type: String, turn_number: int, is_critical: bool) -> float:
	var mult: float = float(interaction_multipliers.get(interaction_type, 1.0))

	var first_time: bool = not targets_interacted.has(target_id)
	if first_time:
		mult *= FIRST_TIME_BONUS

	var count_this_turn: int = int(per_target_counts_this_turn.get(target_id, 0))
	if count_this_turn > 0:
		mult *= pow(DIMINISHING_BACKOFF, count_this_turn)

	if is_critical:
		mult *= CRITICAL_EVENT_MULTIPLIER

	return max(base_amount * mult, 0.0)

func _calculate_level_from_exp(exp: float) -> int:
	return int(sqrt(exp / 100.0)) + 1

# --- Save/Load (unchanged typing-friendly) ---
func to_dict() -> Dictionary:
	return {
		"unit_id": unit_id,
		"bond_experience": bond_experience,
		"bond_level": bond_level,
		"total_interactions": total_interactions,
		"successful_interactions": successful_interactions,
		"targets_interacted": targets_interacted.duplicate(),
		"last_interaction_turn": last_interaction_turn,
		"exp_gained_this_turn": exp_gained_this_turn,
		"exp_gained_this_battle": exp_gained_this_battle
	}

func from_dict(d: Dictionary) -> void:
	unit_id = d.get("unit_id", unit_id)
	bond_experience = float(d.get("bond_experience", bond_experience))
	bond_level = int(d.get("bond_level", bond_level))
	total_interactions = int(d.get("total_interactions", total_interactions))
	successful_interactions = int(d.get("successful_interactions", successful_interactions))
	targets_interacted = d.get("targets_interacted", targets_interacted) if d.has("targets_interacted") else []
	last_interaction_turn = int(d.get("last_interaction_turn", last_interaction_turn))
	exp_gained_this_turn = float(d.get("exp_gained_this_turn", exp_gained_this_turn))
	exp_gained_this_battle = float(d.get("exp_gained_this_battle", exp_gained_this_battle))
