class_name BattleEventBusCombatHelpers
extends RefCounted

## Combat Helper for BattleEventBus
## Handles combat damage chains, healing, and critical hit sequences

var battle_event_bus: BattleEventBus

func _init(event_bus: BattleEventBus = null):
	battle_event_bus = event_bus

func initialize(event_bus: BattleEventBus):
	"""Initialize with event bus reference"""
	battle_event_bus = event_bus

func emit_combat_chain(attacker, target, damage: int, damage_type: String = "physical"):
	"""Emit complete combat damage chain"""
	if not battle_event_bus:
		push_error("[BattleEventBusCombatHelpers] No battle_event_bus reference set")
		return
	
	# Emit attack resolution
	battle_event_bus.attack_resolved.emit(attacker, [target], {"damage": damage, "type": damage_type})
	
	# Emit damage to target
	var target_id = _get_unit_id(target)
	battle_event_bus.unit_damaged.emit(target_id, damage, attacker, damage_type)
	
	# Check for death (if target has health data)
	if _should_unit_die(target, damage):
		battle_event_bus.unit_died.emit(target_id, "combat", attacker)
		battle_event_bus.unit_destroyed.emit(target_id)
	
	print("[CombatHelpers] Combat chain: %s damaged %s for %d %s damage" % [attacker, target_id, damage, damage_type])

func emit_healing_chain(healer, target, heal_amount: int):
	"""Emit complete healing chain"""
	if not battle_event_bus:
		push_error("[BattleEventBusCombatHelpers] No battle_event_bus reference set")
		return
	
	var target_id = _get_unit_id(target)
	battle_event_bus.unit_healed.emit(target_id, heal_amount, healer)
	print("[CombatHelpers] Healing chain: %s healed %s for %d" % [healer, target_id, heal_amount])

func emit_critical_hit_chain(attacker, target, multiplier: float, base_damage: int):
	"""Emit critical hit with enhanced damage"""
	if not battle_event_bus:
		push_error("[BattleEventBusCombatHelpers] No battle_event_bus reference set")
		return
	
	battle_event_bus.critical_hit.emit(attacker, target, multiplier)
	var critical_damage = int(base_damage * multiplier)
	emit_combat_chain(attacker, target, critical_damage, "critical")
	print("[CombatHelpers] Critical hit: %s -> %s (%.1fx multiplier)" % [attacker, _get_unit_id(target), multiplier])

func emit_counter_attack_sequence(defender, original_attacker, counter_damage: int):
	"""Emit counter attack sequence"""
	if not battle_event_bus:
		push_error("[BattleEventBusCombatHelpers] No battle_event_bus reference set")
		return
	
	battle_event_bus.counter_attack_triggered.emit(defender, original_attacker)
	emit_combat_chain(defender, original_attacker, counter_damage, "counter")
	print("[CombatHelpers] Counter attack: %s countered %s" % [defender, original_attacker])

func emit_shield_sequence(unit, shield_amount: int, source):
	"""Emit shield gain sequence"""
	if not battle_event_bus:
		push_error("[BattleEventBusCombatHelpers] No battle_event_bus reference set")
		return
	
	var unit_id = _get_unit_id(unit)
	battle_event_bus.shield_gained.emit(unit_id, shield_amount, source)
	print("[CombatHelpers] Shield gained: %s gained %d shield from %s" % [unit_id, shield_amount, source])

# ============================================================================
# PRIVATE HELPER METHODS
# ============================================================================

func _get_unit_id(unit) -> String:
	"""Extract unit ID from various unit representations"""
	if unit is String:
		return unit
	elif unit is Dictionary and unit.has("id"):
		return unit["id"]
	elif unit != null and unit.has_method("get_id"):
		return unit.get_id()
	elif unit != null and "id" in unit:
		return unit.id
	else:
		return str(unit)

func _should_unit_die(target, damage: int) -> bool:
	"""Check if unit should die from damage (basic implementation)"""
	if target is Dictionary:
		var current_health = target.get("health", 100)
		return current_health <= damage
	elif target != null and target.has_method("get_health"):
		return target.get_health() <= damage
	elif target != null and "health" in target:
		return target.health <= damage
	
	# Default: don't assume death without health data
	return false
