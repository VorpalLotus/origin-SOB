# ============================================================================
# EFFECTS MANAGER INTEGRATION CONTRACT
# ============================================================================
# This subsystem is managed by EffectsManager during turn-based effects processing. 

# To ensure proper integration, this subsystem MUST implement the following:
#
# REQUIRED METHODS:
# ----------------
# process_effects_phase() -> void
#   - Main entry point called by EffectsManager
#   - Should process effects for ALL living units (not faction-specific)
#   - Must be non-blocking and complete within reasonable time
#   - Should handle the case where no living units exist gracefully
#
# REQUIRED SIGNALS:
# ----------------
# signal processing_completed(phase: String)
#   - MUST emit this when process_effects_phase() completes
#   - Parameter should be "effects" or the phase name
#   - EffectsManager waits for this signal to advance to next subsystem
#   - Failure to emit this signal will cause EffectsManager to timeout (10s default)
# ============================================================================
# Role: Process turn-based passive ability effects for all living units
# This manager ONLY handles effects that apply during the unified effects phase
# ============================================================================

extends Node
class_name PassiveAbilitiesManager

# ============================================================================
# SIGNALS
# ============================================================================
signal processing_completed(phase: String)
signal passive_ability_triggered(unit_id: String, ability: PassiveAbility, trigger: String)

# ============================================================================
# DEPENDENCIES
# ============================================================================
@export var battle_registry: BattleRegistry
@export var battle_events: BattleEventBus
@export var require_alive_for_lookup: bool = true
@export var turn_manager: TurnManager

# ============================================================================
# STATE
# ============================================================================
var processing_active: bool = false
var _effect_application_count: int = 0
var _battle_context: Dictionary = {}
var _current_turn: int = 1

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	print("🌟 PassiveAbilitiesManager: Effects-only version initializing")
	_connect_to_battle_events()

# ============================================================================
# MAIN PROCESSING - EFFECTS PHASE ONLY
# ============================================================================
func process_effects_phase() -> void:
	"""Unified effects phase - process turn-based passive effects for all living units"""
	if processing_active:
		print("⚠️ PassiveAbilitiesManager: Already processing; ignoring")
		_complete_processing()
		return

	if not battle_registry:
		print("❌ PassiveAbilitiesManager: Missing BattleRegistry")
		_complete_processing()
		return

	processing_active = true
	_effect_application_count = 0

	# Update current turn tracking
	_update_current_turn()

	var living_units := _get_all_living_units()
	if len(living_units) == 0:
		print("⚠️ PassiveAbilitiesManager: No living units to process")
		_complete_processing()
		return

	print("⚔️ PassiveAbilitiesManager: Processing turn-based effects for %d living units (Turn %d)" % [len(living_units), _current_turn])
	_update_battle_context()

	# Clean up expired applications before applying new ones
	_cleanup_expired_applications()

	for unit_id in living_units:
		_process_unit_effects_phase(unit_id)

	print("✅ PassiveAbilitiesManager: Completed turn-based effects processing (%d effects applied)" % _effect_application_count)
	_complete_processing()

# ============================================================================
# TURN TRACKING
# ============================================================================
func _update_current_turn() -> void:
	"""Update current turn from TurnManager or increment manually"""
	if turn_manager:
		_current_turn = turn_manager.get_current_turn()
	else:
		# Fallback: increment turn counter
		_current_turn += 1
	
	print("📅 PassiveAbilitiesManager: Processing effects for turn %d" % _current_turn)

func _cleanup_expired_applications() -> void:
	"""Clean up tracking for expired ability applications via unit components"""
	var living_units = _get_all_living_units()
	
	for unit_id in living_units:
		var abilities_comp = battle_registry.get_unit_component(unit_id, "abilities")
		if abilities_comp and abilities_comp.has_method("cleanup_expired_abilities"):
			abilities_comp.cleanup_expired_abilities(_current_turn)

# ============================================================================
# UNIT PROCESSING
# ============================================================================
func _process_unit_effects_phase(unit_id: String) -> void:
	"""Process turn-based effects for a single unit"""
	var abilities = _get_unit_passive_abilities(unit_id)
	if abilities.is_empty():
		return
	
	for passive in abilities:
		if _should_process_for_effects_phase(passive):
			_process_turn_based_passive_ability(unit_id, passive)

func _should_process_for_effects_phase(passive: PassiveAbility) -> bool:
	"""Check if passive should be processed during effects phase"""
	if not passive or not passive.is_valid():
		return false
	
	# Only process abilities that have turn-based effects
	return (passive.apply_each_turn or 
			passive.has_regeneration or
			_has_turn_based_custom_effects(passive))

func _has_turn_based_custom_effects(passive: PassiveAbility) -> bool:
	"""Check if passive has custom effects that should run each turn"""
	for effect in passive.special_effects:
		if effect.get("trigger", "") == "per_turn":
			return true
	
	for effect in passive.modifier_effects:
		if effect.get("trigger", "") == "per_turn":
			return true
	
	return false

# ============================================================================
# ABILITY ACCESS - Uses BattleRegistry caching
# ============================================================================
func _get_unit_passive_abilities(unit_id: String) -> Array[PassiveAbility]:
	"""Get passive abilities for a unit using caching system"""
	if require_alive_for_lookup and battle_registry and not battle_registry.is_unit_alive(unit_id):
		return []

	if not battle_registry:
		return []

	# Use high-performance cached abilities from BattleRegistry
	var cached_abilities = battle_registry.get_unit_cached_passive_abilities(unit_id)
	if not cached_abilities.is_empty():
		return cached_abilities
	
	# Fallback for units without caching
	return _get_unit_passive_abilities_fallback(unit_id)

func _get_unit_passive_abilities_fallback(unit_id: String) -> Array[PassiveAbility]:
	"""Fallback method for units without ability caching"""
	var abilities_comp = battle_registry.get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return []

	if abilities_comp.has_method("get_passive_abilities"):
		var arr = abilities_comp.get_passive_abilities()
		return _coerce_passive_array(arr)

	if abilities_comp.has_method("get_equipped_passive_abilities"):
		var arr = abilities_comp.get_equipped_passive_abilities()
		var res = _coerce_passive_array(arr)
		if not res.is_empty():
			return res

	# Fallback to IDs via BattleRegistry helpers
	var out: Array[PassiveAbility] = []
	var id_list: Array[String] = []
	id_list.append_array(battle_registry.get_unit_equipped_passive_ids(unit_id))
	id_list.append_array(battle_registry.get_unit_learned_passive_ids(unit_id))
	id_list = _dedupe_strings(id_list)

	for ability_id in id_list:
		var resource := _resolve_passive_resource(ability_id)
		if resource:
			out.append(resource)

	return out

# ============================================================================
# TURN-BASED PASSIVE PROCESSING
# ============================================================================
func _process_turn_based_passive_ability(unit_id: String, passive: PassiveAbility) -> void:
	"""Process a single turn-based passive ability"""
	if not passive.is_valid():
		return

	# Check turn limits via unit's abilities component
	var abilities_comp = battle_registry.get_unit_component(unit_id, "abilities")
	if abilities_comp:
		# Ensure its internal trackers are trimmed to this turn
		abilities_comp.cleanup_expired_abilities(_current_turn)

		var limit = -1
		if "turns_applied_for" in passive:
			limit = int(passive.turns_applied_for)

		if not abilities_comp.can_apply_ability(passive.ability_id, _current_turn, limit):
			# Respect both: turn window and same-turn double-apply guard
			print("    ⏸️ Skipping %s on %s (turn-limit reached or already applied this turn)" % [passive.ability_name, unit_id])
			return

	print("  🎯 Processing turn-based effects from '%s' on unit '%s'" % [passive.ability_name, unit_id])
	
	var unit_stats = _get_unit_stats_for_processing(unit_id)
	var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
	
	if not battle_stats_node:
		return
	
	var effects_applied = 0
	
	# Process turn-based effects only
	effects_applied += _apply_turn_based_regeneration(unit_id, passive, unit_stats, battle_stats_node)
	effects_applied += _apply_turn_based_stat_effects(unit_id, passive, unit_stats, battle_stats_node)
	effects_applied += _apply_custom_turn_effects(unit_id, passive, unit_stats, battle_stats_node)

	# Mark the application if anything actually happened
	if effects_applied > 0 and abilities_comp:
		abilities_comp.track_ability_application(passive.ability_id, _current_turn)

	# Emit signals and update counters
	if effects_applied > 0:
		passive_ability_triggered.emit(unit_id, passive, "effects_phase")
		_effect_application_count += effects_applied
		print("    ✨ Applied %d turn-based effects from %s" % [effects_applied, passive.ability_name])

# ============================================================================
# TURN-BASED EFFECT APPLICATION
# ============================================================================
func _apply_turn_based_regeneration(unit_id: String, passive: PassiveAbility, unit_stats: Dictionary, battle_stats_node: BattleStatsNode) -> int:
	"""Apply regeneration effects that occur each turn"""
	if not passive.has_regeneration or passive.regen_amount <= 0:
		return 0
	
	# Check if regeneration should trigger per turn
	var should_trigger = false
	for trigger in passive.regen_triggers:
		if trigger == PassiveAbilityEnums.RegenTrigger.PER_TURN:
			should_trigger = true
			break
	
	if not should_trigger:
		return 0
	
	match passive.regen_type:
		PassiveAbilityEnums.RegenType.FLAT_HP:
			var result = battle_stats_node.heal(passive.regen_amount)
			if result.change > 0:
				print("    🔄 Regenerated %d HP on %s" % [result.change, unit_id])
				return 1
		
		PassiveAbilityEnums.RegenType.PERCENT_MAX_HP:
			var max_hp = unit_stats.get("max_hp", 100)
			var heal_amount = int(max_hp * (passive.regen_amount / 100.0))
			var result = battle_stats_node.heal(heal_amount)
			if result.change > 0:
				print("    🔄 Regenerated %d HP (%d%% of max) on %s" % [result.change, passive.regen_amount, unit_id])
				return 1
		
		PassiveAbilityEnums.RegenType.SHIELD_REGEN:
			var result = battle_stats_node.modify_shield(passive.regen_amount)
			if result.change > 0:
				print("    🔄 Regenerated %d shield on %s" % [result.change, unit_id])
				return 1
	
	return 0

func _apply_turn_based_stat_effects(unit_id: String, passive: PassiveAbility, unit_stats: Dictionary, battle_stats_node: BattleStatsNode) -> int:
	"""Apply stat effects that refresh each turn"""
	if not passive.apply_each_turn:
		return 0
	
	# Get applicable bonuses (includes conditional ones if conditions are met)
	var applicable_bonuses = passive.get_applicable_stat_bonuses(unit_stats, _battle_context)
	
	if applicable_bonuses.is_empty():
		return 0
	
	# Convert to modifiers
	var modifiers: Array[StatModifier] = []
	for bonus in applicable_bonuses:
		var modifier = StatModifier.new()
		modifier.source_id = passive.ability_id
		modifier.set_stat_key(int(bonus.stat_key))
		modifier.value = bonus.value
		modifier.op = bonus.modifier_type
		modifier.duration_turns = 1  # Turn-based effects last 1 turn
		modifiers.append(modifier)
	
	var success = battle_stats_node.add_modifiers(modifiers)
	if success:
		print("    📊 Applied %d turn-based stat modifiers from %s to %s" % [
			modifiers.size(), 
			passive.ability_name, 
			unit_id
		])
		return 1
	
	return 0

func _apply_custom_turn_effects(unit_id: String, passive: PassiveAbility, unit_stats: Dictionary, battle_stats_node: BattleStatsNode) -> int:
	"""Apply custom effects that occur each turn"""
	var effects_applied = 0
	
	# Process special effects
	for effect in passive.special_effects:
		if effect.get("trigger", "") == "per_turn":
			if _apply_custom_effect(unit_id, effect, battle_stats_node):
				effects_applied += 1
	
	# Process modifier effects
	for effect in passive.modifier_effects:
		if effect.get("trigger", "") == "per_turn":
			if _apply_modifier_effect(unit_id, effect, battle_stats_node):
				effects_applied += 1
	
	return effects_applied

func _apply_custom_effect(unit_id: String, effect: Dictionary, battle_stats_node: BattleStatsNode) -> bool:
	"""Apply a custom special effect"""
	var effect_type = effect.get("type", "")
	
	match effect_type:
		"heal":
			var amount = effect.get("amount", 0)
			if amount > 0:
				var result = battle_stats_node.heal(amount)
				if result.change > 0:
					print("    💚 Custom heal effect: %d HP to %s" % [result.change, unit_id])
					return true
		
		"shield":
			var amount = effect.get("amount", 0)
			if amount > 0:
				var result = battle_stats_node.modify_shield(amount)
				if result.change > 0:
					print("    🛡️ Custom shield effect: %d shield to %s" % [result.change, unit_id])
					return true
		
		"damage":
			var amount = effect.get("amount", 0)
			if amount > 0:
				var result = battle_stats_node.take_damage_with_shield(amount)
				if result.total_damage > 0:
					print("    💥 Custom damage effect: %d damage to %s" % [result.total_damage, unit_id])
					return true
	
	return false

func _apply_modifier_effect(unit_id: String, effect: Dictionary, battle_stats_node: BattleStatsNode) -> bool:
	"""Apply a custom modifier effect"""
	var stat_key = effect.get("stat_key")
	var amount = effect.get("amount", 0)
	var duration = effect.get("duration_turns", 1)
	
	if stat_key == null or amount == 0:
		return false
	
	var modifier = StatModifier.new()
	modifier.source_id = "custom_effect"
	modifier.set_stat_key(int(stat_key))
	modifier.value = amount
	modifier.op = effect.get("modifier_type", StatModifier.Op.ADD)
	modifier.duration_turns = duration
	
	var success = battle_stats_node.add_modifiers([modifier])
	if success:
		print("    📊 Applied custom modifier effect to %s" % unit_id)
		return true
	
	return false

# ============================================================================
# REACTIVE EVENT HANDLING - Only for effects that modify stats during effects phase
# ============================================================================
func _connect_to_battle_events() -> void:
	"""Connect only to events that might trigger effects phase modifications"""
	if not battle_events:
		return
	
	# Only connect to round completion for abilities that trigger during effects
	if battle_events.has_signal("round_completed"):
		if not battle_events.round_completed.is_connected(_on_round_completed):
			battle_events.round_completed.connect(_on_round_completed)
	
	# Connect to combat start to reset tracking
	if battle_events.has_signal("combat_started"):
		if not battle_events.combat_started.is_connected(_on_combat_started):
			battle_events.combat_started.connect(_on_combat_started)
	
	print("🔗 PassiveAbilitiesManager: Connected to relevant battle events")

func _on_combat_started() -> void:
	"""Reset tracking data when combat starts"""
	var all_units = _get_all_living_units()
	
	for unit_id in all_units:
		var abilities_comp = battle_registry.get_unit_component(unit_id, "abilities")
		if abilities_comp and abilities_comp.has_method("reset_ability_applications"):
			abilities_comp.reset_ability_applications()
	
	_current_turn = 1
	print("🆕 PassiveAbilitiesManager: Reset ability application tracking for new combat")

func _on_round_completed(round_number: int) -> void:
	"""Handle abilities that trigger at round end during effects phase"""
	var all_units = _get_all_living_units()
	
	for unit_id in all_units:
		var abilities = _get_unit_passive_abilities(unit_id)
		
		for passive in abilities:
			# Check for combat-end regeneration triggers (closest to round end)
			if passive.has_regeneration and PassiveAbilityEnums.RegenTrigger.COMBAT_END in passive.regen_triggers:
				var unit_stats = _get_unit_stats_for_processing(unit_id)
				var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
				_apply_turn_based_regeneration(unit_id, passive, unit_stats, battle_stats_node)
			
			# Check for custom effects that trigger on round end
			for effect in passive.special_effects:
				if effect.get("trigger", "") == "round_end":
					var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
					_apply_custom_effect(unit_id, effect, battle_stats_node)

# ============================================================================
# HELPER METHODS
# ============================================================================
func _get_all_living_units() -> Array[String]:
	"""Get all living units regardless of faction"""
	if not battle_registry:
		return []
	
	return battle_registry.get_living_units()

func _get_unit_stats_for_processing(unit_id: String) -> Dictionary:
	"""Get unit stats dictionary for processor functions"""
	var battle_stats_node = battle_registry.get_battle_stats_node(unit_id)
	if not battle_stats_node:
		return {}
	
	var stats_dict = battle_stats_node.get_combat_stats()
	stats_dict["unit_id"] = unit_id
	stats_dict["is_player"] = battle_registry.is_player_unit(unit_id)
	stats_dict["position"] = battle_registry.get_unit_tile_position(unit_id)
	
	return stats_dict

func _update_battle_context() -> void:
	"""Update battle context for condition processors"""
	_battle_context.clear()
	
	if battle_registry:
		var alive_players = battle_registry.get_alive_player_units()
		var alive_enemies = battle_registry.get_alive_enemy_units()
		
		_battle_context["alive_players"] = alive_players.size()
		_battle_context["alive_enemies"] = alive_enemies.size()
		_battle_context["alive_units"] = alive_players.size() + alive_enemies.size()
		_battle_context["dead_allies"] = battle_registry.get_player_units().size() - alive_players.size()
		_battle_context["dead_enemies"] = battle_registry.get_enemy_units().size() - alive_enemies.size()
		
		# Use our tracked turn number
		_battle_context["current_turn"] = _current_turn
		_battle_context["turn_phase"] = "effects"
		_battle_context["turn_number"] = _current_turn  # For condition evaluation

func _coerce_passive_array(arr) -> Array[PassiveAbility]:
	"""Convert mixed array to PassiveAbility array"""
	var out: Array[PassiveAbility] = []
	if arr is Array:
		for v in arr:
			if v is PassiveAbility:
				out.append(v)
			elif v is String:
				var p := _resolve_passive_resource(v)
				if p:
					out.append(p)
	return out

func _resolve_passive_resource(ability_id: String) -> PassiveAbility:
	"""Resolve ability ID to PassiveAbility resource"""
	if ability_id.is_empty():
		return null
	
	if AbilityLibraryManager.has_ability(ability_id):
		return AbilityLibraryManager.get_passive_ability(ability_id)
	
	if ability_id.ends_with(".tres") or ability_id.begins_with("res://"):
		var p = load(ability_id)
		return p if (p is PassiveAbility) else null
	
	return null

func _dedupe_strings(arr: Array[String]) -> Array[String]:
	"""Remove duplicate strings from array"""
	var seen: Dictionary = {}
	var out: Array[String] = []
	for s in arr:
		if not seen.has(s):
			seen[s] = true
			out.append(s)
	return out
# Get how many turns this ability has been applied to the unit
func _get_unit_ability_turns_applied(unit_id: String, ability_id: String) -> int:
	if not battle_registry:
		return 0
	return battle_registry.get_unit_turns_applied(unit_id, ability_id, _current_turn)

# Get the turn limit for a passive ability (from resource)
func _get_ability_turn_limit(passive: PassiveAbility) -> int:
	if not passive:
		return 0
	return int(passive.turns_applied_for) if "turns_applied_for" in passive else 0

# Check if a unit can apply a passive ability this turn
func _can_unit_apply_ability(unit_id: String, passive: PassiveAbility) -> bool:
	if not battle_registry or not passive:
		return false
	return battle_registry.can_unit_apply_ability(unit_id, passive.ability_id, _current_turn, _get_ability_turn_limit(passive))

# ============================================================================
# COMPLETION
# ============================================================================
func _complete_processing() -> void:
	"""Complete the effects processing phase"""
	processing_active = false
	
	print("✅ PassiveAbilitiesManager: Completed effects processing (%d effects applied)" % _effect_application_count)
	processing_completed.emit("effects")

# ============================================================================
# DEBUG HELPERS
# ============================================================================
func debug_unit_abilities(unit_id: String) -> void:
	"""Print summary of unit's turn-based passive abilities"""
	print("\n--- DEBUG: Turn-based Abilities for '%s' (Turn %d) ---" % [unit_id, _current_turn])
	
	var is_cached = battle_registry.is_unit_ability_caching_active(unit_id) if battle_registry else false
	print("  Cache Status: %s" % ("CACHED ⚡" if is_cached else "UNCACHED 📝"))
	
	var abilities = _get_unit_passive_abilities(unit_id)
	if abilities.is_empty():
		print("  - No passive abilities found")
		print("----------------------------------------")
		return
	
	var turn_based_count = 0
	for ability in abilities:
		if _should_process_for_effects_phase(ability):
			turn_based_count += 1
	
	print("  ✅ Found %d passive abilities (%d turn-based)" % [abilities.size(), turn_based_count])
	
	# Show ability application tracking info via component
	var abilities_comp = battle_registry.get_unit_component(unit_id, "abilities")
	if abilities_comp and abilities_comp.has_method("debug_ability_applications"):
		abilities_comp.debug_ability_applications(_current_turn)
	else:
		print("  📊 No ability application tracking available")
	
	for i in abilities.size():
		var p: PassiveAbility = abilities[i]
		if p and p.is_valid():
			var is_turn_based = _should_process_for_effects_phase(p)
			var marker = "🔄" if is_turn_based else "⏸️"
			
			# Get current turn tracking info using helper methods
			var current_turns = _get_unit_ability_turns_applied(unit_id, p.ability_id)
			var limit = _get_ability_turn_limit(p)
			var can_apply = _can_unit_apply_ability(unit_id, p)
			
			print("    %s [%d] %s" % [marker, i, p.ability_name])
			
			if is_turn_based:
				var turn_info = ""
				if p.apply_each_turn:
					var limit_display = "unlimited" if limit <= 0 else str(limit)
					turn_info = " [Turns: %d/%s, %s]" % [current_turns, limit_display, "✅" if can_apply else "❌"]
				
				var effects = []
				if p.has_regeneration:
					effects.append("Regen: %d (%s)" % [p.regen_amount, PassiveAbilityEnums.RegenType.keys()[p.regen_type]])
				if p.apply_each_turn:
					effects.append("Stats: each turn (%d bonuses)%s" % [p.stat_bonuses.size(), turn_info])
				if p.special_effects.size() > 0:
					var turn_effects = 0
					for effect in p.special_effects:
						if effect.get("trigger", "") == "per_turn":
							turn_effects += 1
					if turn_effects > 0:
						effects.append("Special: %d per-turn effects" % turn_effects)
				
				if not effects.is_empty():
					print("        Effects: %s" % ", ".join(effects))
		else:
			print("    ❌ [%d] Invalid PassiveAbility resource" % i)
	print("----------------------------------------\n")

func debug_all_ability_applications() -> void:
	"""Print ability application tracking for all units"""
	print("\n--- DEBUG: All Ability Applications (Turn %d) ---" % _current_turn)
	
	var living_units = _get_all_living_units()
	if living_units.is_empty():
		print("  No living units")
		print("----------------------------------------\n")
		return
	
	for unit_id in living_units:
		var abilities_comp = battle_registry.get_unit_component(unit_id, "abilities")
		if abilities_comp and abilities_comp.has_method("debug_ability_applications"):
			abilities_comp.debug_ability_applications(_current_turn)
		else:
			print("  %s: No tracking available" % unit_id)
	
	print("----------------------------------------\n")

func is_processing_abilities() -> bool:
	"""Check if currently processing abilities"""
	return processing_active
