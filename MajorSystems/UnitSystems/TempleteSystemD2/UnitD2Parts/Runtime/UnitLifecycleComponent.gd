# UnitLifecycleComponent.gd
extends RefCounted
class_name UnitLifecycleComponent

var unit_id: String
var _army := ArmyManager # autoload

signal lifecycle_changed(old_status: int, new_status: int)
signal story_lock_changed(locked: bool)

# ---------- READ API ----------
func get_status() -> int:
	var s = _army.get_unit_status(unit_id) if _army else null
	return s.lifecycle_status if s else ArmyManager.UnitLifecycleStatus.ALIVE

func is_alive() -> bool:
	return get_status() == ArmyManager.UnitLifecycleStatus.ALIVE

func is_dead() -> bool:
	return get_status() == ArmyManager.UnitLifecycleStatus.DEAD

func is_destroyed() -> bool:
	return get_status() == ArmyManager.UnitLifecycleStatus.DESTROYED

func is_story_unit() -> bool:
	var s = _army.get_unit_status(unit_id) if _army else null
	return s.story_character if s else false

func is_available_for_deployment() -> bool:
	var s = _army.get_unit_status(unit_id) if _army else null
	if not s: return false
	return s.recruited \
		and s.lifecycle_status == ArmyManager.UnitLifecycleStatus.ALIVE \
		and s.availability == ArmyManager.UnitAvailability.AVAILABLE

func can_be_resurrected() -> bool:
	# Your rule: destroyed = hard delete, dead = can resurrect
	return is_dead()

# ---------- WRITE API (delegates to ArmyManager) ----------
func kill(cause: String = "") -> void:
	if not _army: return
	var old = get_status()
	_army.mark_dead(unit_id, cause)
	var new = get_status()
	if new != old:
		lifecycle_changed.emit(old, new)

func destroy() -> void:
	if not _army: return
	var old = get_status()
	_army.mark_destroyed(unit_id)
	var new = get_status()
	if new != old:
		lifecycle_changed.emit(old, new)

func resurrect() -> void:
	if not _army: return
	if not can_be_resurrected(): return
	var old = get_status()
	_army.revive_unit(unit_id)
	var new = get_status()
	if new != old:
		lifecycle_changed.emit(old, new)

func set_story_lock(locked: bool) -> void:
	if not _army: return
	_army.set_availability(
		unit_id,
		ArmyManager.UnitAvailability.STORY_LOCKED if locked else ArmyManager.UnitAvailability.AVAILABLE
	)
	story_lock_changed.emit(locked)
