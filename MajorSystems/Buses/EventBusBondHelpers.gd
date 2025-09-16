# === EventBusBondHelpers.gd ===
# Bond system and interaction related EventBus helper functions
class_name EventBusBondHelpers
extends RefCounted

var event_bus: Node

func _initialize():
	"""Initialize bond helpers"""
	print("💕 EventBus Bond Helpers initialized")

# ============================================================================
# CORE BOND INTERACTION HELPERS
# ============================================================================

func emit_interaction_blocked(source_unit_id: String, target_unit_id: String, interaction_type: String, reason: String):
	"""Emit when interaction is blocked with specific reason handling"""
	event_bus.bond_interaction_blocked.emit(source_unit_id, target_unit_id, interaction_type, reason)
	
	# Specific reason handling for better UI feedback
	match reason:
		"insufficient_bond_level":
			# Note: This will need BondInteractionManager reference - handle in the actual system
			event_bus.bond_requirement_failed.emit(source_unit_id, target_unit_id, 0, 0)  # Systems can fill in actual values
		"not_sexually_compatible":
			event_bus.sexual_compatibility_checked.emit(source_unit_id, target_unit_id, false)
		"allies_only":
			print("💔 Bond interaction blocked: %s requires ally target" % interaction_type)
		"passion_requires_enemy":
			print("💔 Passion blocked: requires enemy target")
		"insufficient_hearts":
			print("💔 Interaction blocked: not enough hearts")

func emit_sexual_compatibility_result(unit_a_id: String, unit_b_id: String, compatible: bool, attraction_score: float = 0.0):
	"""Emit sexual compatibility check results"""
	event_bus.sexual_compatibility_checked.emit(unit_a_id, unit_b_id, compatible)
	if compatible:
		print("💕 Sexual compatibility confirmed between %s and %s (%.2f attraction)" % [unit_a_id, unit_b_id, attraction_score])
	else:
		print("💔 Sexual compatibility failed between %s and %s" % [unit_a_id, unit_b_id])

# ============================================================================
# BONDED UNIT MANAGEMENT HELPERS
# ============================================================================
func emit_bonded_unit_unlocked(unit_id: String, member_ids: Array[String]):
	"""Emit bonded unit unlocked with member information"""
	event_bus.bonded_unit_unlocked.emit(unit_id, member_ids)
	print("🤝 Bonded unit unlocked: %s (members: %s)" % [unit_id, member_ids])

func emit_bonded_unit_recruited(unit_id: String):
	"""Emit bonded unit recruited - follows same pattern as unit_recruited"""
	event_bus.bonded_unit_recruited.emit(unit_id)
	event_bus.unit_recruited.emit(unit_id)  # Also emit standard recruitment
	print("✅ Bonded unit recruited: %s" % unit_id)

func emit_bonded_availability_change(newly_available: Array[String], newly_unavailable: Array[String]):
	"""Emit changes in bonded unit availability"""
	event_bus.bonded_unit_availability_changed.emit(newly_available, newly_unavailable)
	
	if newly_available.size() > 0:
		print("🎉 New bonded units available: %s" % newly_available)
	
	if newly_unavailable.size() > 0:
		print("💔 Bonded units lost: %s" % newly_unavailable)

# ============================================================================
# BOND PROGRESSION HELPERS
# ============================================================================
func emit_bond_progression(unit_a, unit_b, bond_increase: int, source: String, new_level: String = ""):
	"""Emit bond increase and level change if applicable"""
	event_bus.bond_increased.emit(unit_a, unit_b, bond_increase, source)
	if new_level != "":
		# Legacy support - modern systems should use bond_level_changed directly
		print("💕 Bond progression: %s ↔ %s increased by %d" % [unit_a, unit_b, bond_increase])

func emit_bond_level_change(unit_id: String, old_level: int, new_level: int):
	"""Emit bond level change"""
	event_bus.bond_level_changed.emit(unit_id, old_level, new_level)
	print("⬆️ Bond level change: %s level %d → %d" % [unit_id, old_level, new_level])

func emit_bond_experience_gain(unit_id: String, amount: float, source: String):
	"""Emit bond experience gain"""
	event_bus.bond_experience_gained.emit(unit_id, amount, source)
	print("✨ Bond experience gained: %s +%.2f from %s" % [unit_id, amount, source])

func emit_bond_score_change(unit_id: String, target_id: String, new_score: float):
	"""Emit bond score change between specific units"""
	event_bus.unit_bond_score_changed.emit(unit_id, target_id, new_score)
	print("💕 Bond score updated: %s ↔ %s = %.2f" % [unit_id, target_id, new_score])

func emit_first_interaction_bonus(unit_id: String, target_id: String, bonus_amount: float):
	"""Emit first interaction bonus application"""
	event_bus.first_interaction_bonus_applied.emit(unit_id, target_id, bonus_amount)
	print("🎁 First interaction bonus: %s ↔ %s (+%.2f)" % [unit_id, target_id, bonus_amount])


# ============================================================================
# PREGNANCY SYSTEM HELPERS
# ============================================================================
func emit_pregnancy_roll(mother, father, success: bool, chance: float):
	"""Emit pregnancy chance roll"""
	event_bus.pregnancy_rolled.emit(mother, father, success, chance)
	
	var result = "succeeded" if success else "failed"
	print("🎲 Pregnancy roll: %s ↔ %s (%.1f%% chance, %s)" % [
		mother.unit_id if mother else "unknown", 
		father.unit_id if father else "unknown", 
		chance * 100, 
		result
	])

func emit_pregnancy_started(mother, father, scion_id: String, turn_started: int):
	"""Emit pregnancy start"""
	event_bus.pregnancy_started.emit(mother, father, scion_id, turn_started)
	print("🤱 Pregnancy started: %s ↔ %s (scion: %s, turn: %d)" % [
		mother.unit_id if mother else "unknown", 
		father.unit_id if father else "unknown", 
		scion_id, 
		turn_started
	])

func emit_birth_occurred(child_id: String, parents: Array, traits: Array, turn_born: int):
	"""Emit birth event"""
	event_bus.birth_occurred.emit(child_id, parents, traits, turn_born)
	print("👶 Birth occurred: %s (parents: %s, turn: %d)" % [child_id, parents, turn_born])

func emit_pregnancy_state_change(unit_id: String, is_pregnant: bool, partner_id: String = ""):
	"""Emit pregnancy state change"""
	event_bus.unit_pregnancy_state_changed.emit(unit_id, is_pregnant, partner_id)
	
	var state = "pregnant" if is_pregnant else "not pregnant"
	print("🤱 Pregnancy state: %s is %s" % [unit_id, state])

func emit_pregnancy_duration_change(unit_id: String, duration: int):
	"""Emit pregnancy duration change"""
	event_bus.unit_pregnancy_duration_changed.emit(unit_id, duration)
	print("⏰ Pregnancy duration: %s (%d turns remaining)" % [unit_id, duration])

func emit_bonded_unit_pregnancy_flow(unit_id: String, started: bool):
	"""Emit bonded unit pregnancy events"""
	if started:
		event_bus.bonded_unit_pregnancy_started.emit(unit_id)
		print("🤱 Bonded unit pregnancy started: %s" % unit_id)
	else:
		event_bus.bonded_unit_pregnancy_ended.emit(unit_id)
		print("👶 Bonded unit pregnancy ended: %s" % unit_id)


# ============================================================================
# COMPLEX BOND FLOWS
# ============================================================================

func emit_bond_unlock_sequence(bond_unit_id: String, unlocked_by_pair: Array, unlock_condition: String):
	"""Emit bond unlock sequence"""
	event_bus.bond_unlocked.emit(bond_unit_id, unlocked_by_pair, unlock_condition)
	
	# Follow up with bonded unit unlocked
	emit_bonded_unit_unlocked(bond_unit_id, unlocked_by_pair)
	
	print("🔓 Bond unlock sequence: %s (unlocked by: %s, condition: %s)" % [bond_unit_id, unlocked_by_pair, unlock_condition])
