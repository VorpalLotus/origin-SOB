## ============================================================================
## DAMAGE CONTROLLER COMPONENT - Updated for new ActiveAbility system
## ============================================================================
#class_name DamageControllerComponent
#extends Node
#
## ============================================================================
## SIGNALS - Emit to parent CombatSystem
## ============================================================================
#signal damage_calculated(attacker_id: String, target_id: String, damage_data: Dictionary)
#signal damage_applied(target_id: String, damage_amount: int, attacker_id: String)
#signal unit_defeated(unit_id: String, killer_id: String)
#
## ============================================================================
## COMPONENT REFERENCES
## ============================================================================
#var combat_system: Node
#var turn_tracker: Node
#
## ============================================================================
## GLOBAL DAMAGE RULES (Applied to all damage)
## ============================================================================
#const BASE_VARIANCE_RANGE = 2  # ±2 flat damage variance
#const DEFAULT_CRIT_MULTIPLIER = 1.5
#const BASIC_ATTACK_CRIT_MULTIPLIER = 1.3
#const MINIMUM_DAMAGE = 0
#
## ============================================================================
## INITIALIZATION
## ============================================================================
#func setup(parent_combat_system: Node, turn_tracker_ref: Node = null):
	#"""Setup with reference to parent CombatSystem"""
	#combat_system = parent_combat_system
	#turn_tracker = turn_tracker_ref
	#print("🔢 DamageController: Pipeline orchestrator ready")
#
#func initialize_for_battle(battle_context: Dictionary) -> bool:
	#"""Initialize damage system for battle"""
	#print("🔢 DamageController: Initializing for battle")
	#return combat_system != null and combat_system.is_system_ready()
#
## ============================================================================
## MAIN DAMAGE PIPELINE
## ============================================================================
#func calculate_damage(attacker_id: String, target_id: String, damage_context: Dictionary) -> Dictionary:
	#"""Main damage pipeline - orchestrates the calculation process"""
	#
	## 1. Validate inputs
	#var validation = _validate_damage_request(attacker_id, target_id, damage_context)
	#if not validation.valid:
		#return _create_failed_result(attacker_id, target_id, validation.reason)
	#
	## 2. Route to appropriate calculation method
	#var damage_type = damage_context.get("damage_type", "ability")
	#
	#match damage_type:
		#"ability":
			#return _calculate_ability_damage(attacker_id, target_id, damage_context)
		#"basic_attack":
			#return _calculate_basic_attack_damage(attacker_id, target_id, damage_context)
		#_:
			#return _calculate_generic_damage(attacker_id, target_id, damage_context)
#
## ============================================================================
## ABILITY DAMAGE PIPELINE - Updated for new system
## ============================================================================
#func _calculate_ability_damage(attacker_id: String, target_id: String, context: Dictionary) -> Dictionary:
	#"""Calculate ability damage using new ActiveAbility properties"""
	#
	#var ability_id = context.get("ability_id", "")
	#if ability_id.is_empty():
		#return _create_failed_result(attacker_id, target_id, "missing_ability_id")
	#
	## 1. Get ability
	#var ability = _get_active_ability(ability_id)
	#if not ability:
		#return _create_failed_result(attacker_id, target_id, "ability_not_found")
	#
	#if not ability.deals_damage:
		#return _create_failed_result(attacker_id, target_id, "ability_does_not_deal_damage")
	#
	## 2. Get calculated stats
	#var attacker_stats = _get_calculated_stats(attacker_id)
	#var target_stats = _get_calculated_stats(target_id)
	#
	#if attacker_stats.is_empty() or target_stats.is_empty():
		#return _create_failed_result(attacker_id, target_id, "stats_unavailable")
	#
	## 3. Calculate base damage using ability properties
	#var base_damage = ability.get_base_damage()
	#var attack_stat_value = attacker_stats.get(ability.attack_stat, 10)
	#var attack_bonus = int(attack_stat_value * ability.scaling_factor)
	#
	#var calculated_damage = base_damage + attack_bonus
	#
	## 4. Apply defense if not ignored
	#if not ability.ignore_defense and ability.damage_type != "true":
		#var defense_stat_value = target_stats.get(ability.defense_stat, 10)
		#var defense_reduction = int(defense_stat_value * 0.5)  # Global defense scaling
		#calculated_damage = max(MINIMUM_DAMAGE, calculated_damage - defense_reduction)
	#
	## 5. Apply bloodline effectiveness
	#var bloodline_modifier = _calculate_bloodline_effectiveness(attacker_id, target_id, ability)
	#calculated_damage = int(calculated_damage * bloodline_modifier)
	#
	## 6. Apply damage type modifiers
	#var type_modifier = _get_damage_type_modifier(ability.damage_type, target_stats)
	#calculated_damage = int(calculated_damage * type_modifier)
	#
	## 7. Apply variance (10% by default)
	#var variance_multiplier = 1.0 + randf_range(-0.1, 0.1)
	#calculated_damage = int(calculated_damage * variance_multiplier)
	#
	## 8. Apply flat variance
	#calculated_damage += randi_range(-BASE_VARIANCE_RANGE, BASE_VARIANCE_RANGE)
	#
	## 9. Apply critical hit
	#var is_critical = false
	#var total_crit_chance = ability.crit_chance
	#total_crit_chance += attacker_stats.get("luck", 10) / 100.0  # Luck bonus
	#
	#is_critical = randf() < total_crit_chance
	#if is_critical:
		#calculated_damage = int(calculated_damage * DEFAULT_CRIT_MULTIPLIER)
	#
	## 10. Ensure minimum damage
	#calculated_damage = max(MINIMUM_DAMAGE, calculated_damage)
	#
	## 11. Create result
	#var result = {
		#"damage": calculated_damage,
		#"type": "ability",
		#"damage_category": ability.damage_type,
		#"critical": is_critical,
		#"attacker": attacker_id,
		#"target": target_id,
		#"ability": ability_id,
		#"success": true,
		#"calculation_details": {
			#"base_damage": base_damage,
			#"attack_bonus": attack_bonus,
			#"bloodline_modifier": bloodline_modifier,
			#"type_modifier": type_modifier,
			#"critical_hit": is_critical,
			#"attack_stat": ability.attack_stat,
			#"defense_stat": ability.defense_stat,
			#"ignored_defense": ability.ignore_defense
		#}
	#}
	#
	## 12. Apply damage and emit signals
	#_apply_damage_to_target(target_id, result)
	#damage_calculated.emit(attacker_id, target_id, result)
	#
	#return result
#
## ============================================================================
## BASIC ATTACK PIPELINE
## ============================================================================
#func _calculate_basic_attack_damage(attacker_id: String, target_id: String, context: Dictionary) -> Dictionary:
	#"""Calculate basic attack damage"""
	#
	## Get calculated stats
	#var attacker_stats = _get_calculated_stats(attacker_id)
	#var target_stats = _get_calculated_stats(target_id)
	#
	#if attacker_stats.is_empty() or target_stats.is_empty():
		#return _create_failed_result(attacker_id, target_id, "stats_unavailable")
	#
	## Basic attack calculation
	#var base_damage = context.get("base_damage", 5)
	#var attack_power = attacker_stats.get("power", 10)
	#var defense = target_stats.get("defense", 10)
	#
	#var final_damage = base_damage + int(attack_power * 0.5) - int(defense * 0.3)
	#final_damage = max(MINIMUM_DAMAGE, final_damage)
	#
	## Apply flat variance
	#final_damage += randi_range(-BASE_VARIANCE_RANGE, BASE_VARIANCE_RANGE)
	#
	## Basic attacks can crit based on luck
	#var luck_stat = attacker_stats.get("luck", 10)
	#var is_critical = randf() < (luck_stat / 100.0)
	#if is_critical:
		#final_damage = int(final_damage * BASIC_ATTACK_CRIT_MULTIPLIER)
	#
	#var result = {
		#"damage": final_damage,
		#"type": "basic_attack",
		#"damage_category": "physical",
		#"critical": is_critical,
		#"attacker": attacker_id,
		#"target": target_id,
		#"success": true,
		#"calculation_details": {
			#"base_damage": base_damage,
			#"attack_power": attack_power,
			#"defense": defense
		#}
	#}
	#
	#_apply_damage_to_target(target_id, result)
	#damage_calculated.emit(attacker_id, target_id, result)
	#
	#return result
#
## ============================================================================
## GENERIC DAMAGE PIPELINE
## ============================================================================
#func _calculate_generic_damage(attacker_id: String, target_id: String, context: Dictionary) -> Dictionary:
	#"""Calculate generic/environmental damage"""
	#var damage_amount = context.get("damage", 10)
	#
	#var result = {
		#"damage": damage_amount,
		#"type": "generic",
		#"damage_category": "environmental",
		#"critical": false,
		#"attacker": attacker_id,
		#"target": target_id,
		#"success": true
	#}
	#
	#_apply_damage_to_target(target_id, result)
	#damage_calculated.emit(attacker_id, target_id, result)
	#
	#return result
#
## ============================================================================
## BLOODLINE EFFECTIVENESS - Simplified
## ============================================================================
#func _calculate_bloodline_effectiveness(attacker_id: String, target_id: String, ability: ActiveAbility) -> float:
	#"""Calculate bloodline effectiveness"""
	#
	## Get bloodlines
	#var attacker_bloodline = _get_unit_bloodline(attacker_id)
	#var target_bloodline = _get_unit_bloodline(target_id)
	#
	#if attacker_bloodline.is_empty() or target_bloodline.is_empty():
		#return 1.0
	#
	## Check if ability ignores bloodline effectiveness
	#if ability.ignore_bloodline_effectiveness:
		#return 1.0
	#
	## Check for damage types that ignore bloodlines
	#if ability.damage_type in ["true", "neutral", "pure", "force"]:
		#return 1.0
	#
	## Check for specific bloodline bonuses
	#if not ability.effective_vs_bloodlines.is_empty():
		#var normalized_target = _normalize_bloodline_name(target_bloodline)
		#for effective_bloodline in ability.effective_vs_bloodlines:
			#var normalized_effective = _normalize_bloodline_name(effective_bloodline)
			#if normalized_target == normalized_effective:
				#return ability.bloodline_effectiveness_bonus
	#
	## Use BloodlineMatrix for base effectiveness
	#return BloodlineMatrix.get_bloodline_effectiveness(attacker_bloodline, target_bloodline)
#
#func _normalize_bloodline_name(bloodline_name: String) -> String:
	#"""Normalize bloodline name for comparison"""
	#return bloodline_name.to_lower().strip_edges()
#
## ============================================================================
## DAMAGE TYPE MODIFIERS
## ============================================================================
#func _get_damage_type_modifier(damage_type: String, target_stats: Dictionary) -> float:
	#"""Apply damage type specific effects"""
	#match damage_type:
		#"magic":
			#var magic_resist = target_stats.get("magic_resistance", 0)
			#return 1.0 - (magic_resist / 100.0)
		#"true":
			#return 1.0  # True damage ignores all modifiers
		#"void":
			#return 1.0  # Void damage has special rules
		#_:
			#return 1.0  # Physical and other types use base calculation
#
## ============================================================================
## HELPER METHODS - Updated for new system
## ============================================================================
#func _validate_damage_request(attacker_id: String, target_id: String, context: Dictionary) -> Dictionary:
	#"""Validate damage request"""
	#var result = {"valid": false, "reason": ""}
	#
	#if attacker_id.is_empty() or target_id.is_empty():
		#result.reason = "invalid_unit_ids"
		#return result
	#
	#if not combat_system:
		#result.reason = "combat_system_unavailable"
		#return result
	#
	## Check if units exist and are alive
	#if not _is_unit_alive(attacker_id):
		#result.reason = "attacker_dead_or_missing"
		#return result
	#
	#if not _is_unit_alive(target_id):
		#result.reason = "target_dead_or_missing"
		#return result
	#
	#result.valid = true
	#return result
#
#func _is_unit_alive(unit_id: String) -> bool:
	#"""Check if unit exists and is alive"""
	#var stats_comp = combat_system.get_unit_component(unit_id, "stats")
	#if not stats_comp:
		#return false
	#
	#var current_hp = 0
	#if stats_comp.has_method("get_current_hp"):
		#current_hp = stats_comp.get_current_hp()
	#elif "current_hp" in stats_comp:
		#current_hp = stats_comp.current_hp
	#
	#return current_hp > 0
#
#func _get_active_ability(ability_id: String) -> ActiveAbility:
	#"""Get active ability through DataManager"""
	#return DataManager.get_active_ability(ability_id)
#
#func _get_calculated_stats(unit_id: String) -> Dictionary:
	#"""Get calculated final stats for unit"""
	#var stats_comp = combat_system.get_unit_component(unit_id, "stats")
	#var job_comp = combat_system.get_unit_component(unit_id, "job")
	#var equip_comp = combat_system.get_unit_component(unit_id, "equipment")
	#
	#if not stats_comp:
		#return {}
	#
	## Try StatCalculator if available (autoloaded)
	#if StatCalculator:
		#var calculated = StatCalculator.calculate_final_stats(stats_comp, job_comp, equip_comp)
		#if not calculated.is_empty():
			#return calculated
	#
	## Fallback to direct stats
	#var stats = {}
	#var stat_names = ["power", "defense", "magica", "intellect", "ego", "speed", "luck"]
	#
	#for stat_name in stat_names:
		#if stats_comp.has_method("get_" + stat_name):
			#stats[stat_name] = stats_comp.call("get_" + stat_name)
		#elif stat_name in stats_comp:
			#stats[stat_name] = stats_comp.get(stat_name)
		#else:
			#stats[stat_name] = 10
	#
	#return stats
#
#func _get_unit_bloodline(unit_id: String) -> String:
	#"""Get unit's bloodline"""
	#var bloodline_comp = combat_system.get_unit_component(unit_id, "bloodline")
	#if not bloodline_comp:
		#return ""
	#
	#if bloodline_comp.has_method("get_bloodline_id"):
		#return bloodline_comp.get_bloodline_id()
	#elif "bloodline_id" in bloodline_comp:
		#return bloodline_comp.bloodline_id
	#
	#return ""
#
#func _apply_damage_to_target(target_id: String, damage_result: Dictionary):
	#"""Apply damage to target and check for defeat"""
	#var damage_amount = damage_result.damage
	#var attacker_id = damage_result.attacker
	#
	#var stats_comp = combat_system.get_unit_component(target_id, "stats")
	#if not stats_comp:
		#print("❌ DamageController: Cannot apply damage to %s - no stats component" % target_id)
		#return
	#
	## Apply damage using preferred method
	#if stats_comp.has_method("take_damage"):
		#stats_comp.take_damage(damage_amount)
	#elif stats_comp.has_method("apply_damage"):
		#stats_comp.apply_damage(damage_amount)
	#elif "current_hp" in stats_comp:
		#stats_comp.current_hp = max(0, stats_comp.current_hp - damage_amount)
	#else:
		#print("❌ DamageController: No damage application method available for %s" % target_id)
		#return
	#
	## Emit damage applied
	#damage_applied.emit(target_id, damage_amount, attacker_id)
	#
	## Check for defeat
	#var current_hp = 0
	#if stats_comp.has_method("get_current_hp"):
		#current_hp = stats_comp.get_current_hp()
	#elif "current_hp" in stats_comp:
		#current_hp = stats_comp.current_hp
	#
	#if current_hp <= 0:
		#unit_defeated.emit(target_id, attacker_id)
		#print("💀 DamageController: Unit %s defeated by %s" % [target_id, attacker_id])
#
#func _create_failed_result(attacker_id: String, target_id: String, reason: String) -> Dictionary:
	#"""Create failed damage result"""
	#return {
		#"damage": 0,
		#"type": "failed",
		#"damage_category": "none",
		#"critical": false,
		#"attacker": attacker_id,
		#"target": target_id,
		#"success": false,
		#"error_reason": reason
	#}
#
## ============================================================================
## PUBLIC API METHODS
## ============================================================================
#func calculate_ability_damage(attacker_id: String, target_id: String, ability_id: String, context: Dictionary = {}) -> Dictionary:
	#"""Public API method for ability damage calculation"""
	#context["damage_type"] = "ability"
	#context["ability_id"] = ability_id
	#return calculate_damage(attacker_id, target_id, context)
#
#func calculate_basic_attack_damage(attacker_id: String, target_id: String, context: Dictionary = {}) -> Dictionary:
	#"""Public API method for basic attack damage calculation"""
	#context["damage_type"] = "basic_attack"
	#return calculate_damage(attacker_id, target_id, context)
#
## ============================================================================
## STATUS AND DEBUG
## ============================================================================
#func get_status() -> String:
	#"""Get component status"""
	#if not combat_system:
		#return "missing_parent_combat_system"
	#if not combat_system.is_system_ready():
		#return "parent_system_not_ready"
	#return "active"
#
#func validate_component_integrity() -> bool:
	#"""Validate component integrity"""
	#if not combat_system:
		#print("❌ DamageController: Missing parent CombatSystem")
		#return false
	#
	#if not combat_system.is_system_ready():
		#print("❌ DamageController: Parent CombatSystem not ready")
		#return false
	#
	#print("✅ DamageController: Component integrity validation passed")
	#return true
