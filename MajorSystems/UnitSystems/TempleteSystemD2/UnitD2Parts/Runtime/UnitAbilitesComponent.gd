# === UnitAbilitiesComponent.gd ===
# Component for managing unit abilities within GameUnitState architecture
# CLEAN VERSION - ActiveAbility/PassiveAbility system only

extends RefCounted
class_name UnitAbilitiesComponent

# ============================================================================
# CORE ABILITY DATA
# ============================================================================

var unit_id: String = ""  # NO @export - assigned by factory

# Learning and Equipment System - Active/Passive Split
var learned_active_abilities: Array[String] = []   # Active abilities learned
var learned_passive_abilities: Array[String] = []  # Passive abilities learned
var equipped_active_abilities: Array[String] = []  # Active abilities (max 2)
var equipped_passive_abilities: Array[String] = [] # Passive abilities (max 6)

# Runtime State
var ability_uses_remaining: Dictionary = {}        # ability_id -> uses_left (for limited abilities)

# Equipment Limits
const MAX_LEARNED_ABILITIES: int = 99      # Total abilities unit can learn
const MAX_ACTIVE_ABILITIES: int = 3        # Active abilities usable in battle  
const MAX_PASSIVE_ABILITIES: int = 5       # Passive abilities active in battle
var _cached_active: Array[ActiveAbility] = []
var _cached_passive: Array[PassiveAbility] = []
var _abilities_cached: bool = false
var verbose_cache_logging := true 
var ability_applications: Dictionary = {} 
# ============================================================================
# COMPONENT INTERFACE
# ============================================================================
func initialize_from_template(template_data: Dictionary) -> bool:
	"""Initialize from template data - NEW SYSTEM ONLY"""
	if template_data.is_empty():
		print("🎯 UnitAbilitiesComponent: Initializing %s with empty template data" % unit_id)
		_initialize_with_defaults()
		return true
	
	print("🎯 UnitAbilitiesComponent: Initializing %s with template data" % unit_id)
	
	# Load template data - convert to Array[String] explicitly
	learned_active_abilities = _convert_to_string_array(template_data.get("learned_active_ability_ids", []))
	learned_passive_abilities = _convert_to_string_array(template_data.get("learned_passive_ability_ids", []))
	equipped_active_abilities = _convert_to_string_array(template_data.get("equipped_active_ability_ids", []))
	equipped_passive_abilities = _convert_to_string_array(template_data.get("equipped_passive_ability_ids", []))
	ability_uses_remaining = template_data.get("ability_uses_remaining", {}).duplicate()
	
	print("🎯 UnitAbilitiesComponent: Initialized %s successfully" % unit_id)
	_debug_print_initialization()
	return true
	
func _convert_to_string_array(input_array: Array) -> Array[String]:
	"""Convert any array to properly typed Array[String]"""
	var result: Array[String] = []
	for item in input_array:
		if item is String and not item.is_empty():
			result.append(item)
		elif item != null:
			# Convert non-string items to string if they're not null
			var str_item = str(item)
			if not str_item.is_empty():
				result.append(str_item)
	return result

func _initialize_with_defaults() -> void:
	"""Initialize with default empty values"""
	learned_active_abilities = []
	learned_passive_abilities = []
	equipped_active_abilities = []
	equipped_passive_abilities = []
	ability_uses_remaining = {}
	ability_applications = {}
	print("🎯 UnitAbilitiesComponent: Initialized %s with defaults" % unit_id)

func _validate_ability_arrays() -> void:
	"""Ensure ability arrays contain only strings"""
	learned_active_abilities = _clean_string_array(learned_active_abilities)
	learned_passive_abilities = _clean_string_array(learned_passive_abilities)
	equipped_active_abilities = _clean_string_array(equipped_active_abilities)
	equipped_passive_abilities = _clean_string_array(equipped_passive_abilities)

func _clean_string_array(input_array: Array) -> Array[String]:
	"""Clean an array to contain only non-empty strings"""
	var clean_array: Array[String] = []
	for item in input_array:
		if item is String and not item.is_empty():
			clean_array.append(item)
	return clean_array

func _debug_print_initialization() -> void:
	"""Debug print initialization results"""
	if learned_active_abilities.size() > 0:
		print("  Active learned: %s" % [learned_active_abilities])
	if learned_passive_abilities.size() > 0:
		print("  Passive learned: %s" % [learned_passive_abilities])
	if equipped_active_abilities.size() > 0:
		print("  Active equipped: %s" % [equipped_active_abilities])
	if equipped_passive_abilities.size() > 0:
		print("  Passive equipped: %s" % [equipped_passive_abilities])

func initialize_from_data(data: Dictionary) -> void:
	"""Alternative initialization method"""
	initialize_from_template(data)

# ============================================================================
# ACTIVE ABILITY MANAGEMENT
# ============================================================================

func learn_active_ability(ability_id: String, auto_equip: bool = true) -> bool:
	"""Learn a new active ability"""
	if ability_id.is_empty():
		push_error("UnitAbilitiesComponent: Cannot learn empty ability ID")
		return false
	
	if ability_id in learned_active_abilities:
		print("📚 Unit %s already knows active ability: %s" % [unit_id, ability_id])
		return false
	
	learned_active_abilities.append(ability_id)
	print("🎓 Unit %s learned active ability: %s" % [unit_id, ability_id])
	
	# Emit learning event
	if EventBus and EventBus.has_signal("skill_learned"):
		EventBus.skill_learned.emit(unit_id, ability_id, 0)
	
	# Auto-equip if requested and space available
	if auto_equip and can_equip_active_ability():
		equip_active_ability(ability_id)
	
	return true

func has_learned_active_ability(ability_id: String) -> bool:
	"""Check if unit has learned specific active ability"""
	return ability_id in learned_active_abilities

func get_learned_active_abilities() -> Array[String]:
	"""Get copy of learned active abilities"""
	return learned_active_abilities.duplicate()

func equip_active_ability(ability_id: String) -> bool:
	"""Equip an active ability if learned and space available"""
	if not _validate_active_equip_request(ability_id):
		return false
	
	if ability_id in equipped_active_abilities:
		print("⚠️ Active ability %s already equipped for unit %s" % [ability_id, unit_id])
		return false
	
	if not can_equip_active_ability():
		print("❌ No space for active ability %s on unit %s" % [ability_id, unit_id])
		return false
	
	equipped_active_abilities.append(ability_id)
	print("⚔️ Unit %s equipped active ability: %s" % [unit_id, ability_id])
	
	# Emit equip event
	_emit_ability_equipped(ability_id, "active")
	
	return true

func _validate_active_equip_request(ability_id: String) -> bool:
	"""Validate active ability equip request"""
	if ability_id.is_empty():
		push_error("UnitAbilitiesComponent: Cannot equip empty ability ID")
		return false
	
	if not has_learned_active_ability(ability_id):
		print("❌ Unit %s has not learned active ability: %s" % [unit_id, ability_id])
		return false
	
	return true

func can_equip_active_ability() -> bool:
	"""Check if unit can equip another active ability"""
	return equipped_active_abilities.size() < MAX_ACTIVE_ABILITIES

func get_active_ability_slots_used() -> int:
	"""Get number of active ability slots used"""
	return equipped_active_abilities.size()

func get_active_ability_slots_free() -> int:
	"""Get number of free active ability slots"""
	return MAX_ACTIVE_ABILITIES - equipped_active_abilities.size()

func get_equipped_active_abilities() -> Array[String]:
	"""Get copy of equipped active abilities - WITH TRACING"""
	print("=== UNIT ABILITIES COMPONENT TRACE ===")
	print("Unit ID: %s" % unit_id)
	print("equipped_active_abilities type: %s" % typeof(equipped_active_abilities))
	print("equipped_active_abilities content: %s" % str(equipped_active_abilities))  # FIX: Use str()
	print("equipped_active_abilities size: %d" % equipped_active_abilities.size())
	
	var result = equipped_active_abilities.duplicate()
	print("Duplicated result: %s" % str(result))  # FIX: Use str()
	print("=== END COMPONENT TRACE ===")
	return result
	
func has_active_ability_equipped(ability_id: String) -> bool:
	"""Check if specific active ability is equipped"""
	return ability_id in equipped_active_abilities

# ============================================================================
# PASSIVE ABILITY MANAGEMENT
# ============================================================================

func learn_passive_ability(ability_id: String, auto_equip: bool = true) -> bool:
	"""Learn a new passive ability"""
	if ability_id.is_empty():
		push_error("UnitAbilitiesComponent: Cannot learn empty ability ID")
		return false
	
	if ability_id in learned_passive_abilities:
		print("📚 Unit %s already knows passive ability: %s" % [unit_id, ability_id])
		return false
	
	learned_passive_abilities.append(ability_id)
	print("🎓 Unit %s learned passive ability: %s" % [unit_id, ability_id])
	
	# Emit learning event
	if EventBus and EventBus.has_signal("skill_learned"):
		EventBus.skill_learned.emit(unit_id, ability_id, 0)
	
	# Auto-equip if requested and space available
	if auto_equip and can_equip_passive_ability():
		equip_passive_ability(ability_id)
	
	return true

func has_learned_passive_ability(ability_id: String) -> bool:
	"""Check if unit has learned specific passive ability"""
	return ability_id in learned_passive_abilities

func get_learned_passive_abilities() -> Array[String]:
	"""Get copy of learned passive abilities"""
	return learned_passive_abilities.duplicate()

func equip_passive_ability(ability_id: String) -> bool:
	"""Equip a passive ability if learned and space available"""
	if not _validate_passive_equip_request(ability_id):
		return false
	
	if ability_id in equipped_passive_abilities:
		print("⚠️ Passive ability %s already equipped for unit %s" % [ability_id, unit_id])
		return false
	
	if not can_equip_passive_ability():
		print("❌ No space for passive ability %s on unit %s" % [ability_id, unit_id])
		return false
	
	equipped_passive_abilities.append(ability_id)
	print("🛡️ Unit %s equipped passive ability: %s" % [unit_id, ability_id])
	
	# Emit equip event
	_emit_ability_equipped(ability_id, "passive")
	
	return true

func _validate_passive_equip_request(ability_id: String) -> bool:
	"""Validate passive ability equip request"""
	if ability_id.is_empty():
		push_error("UnitAbilitiesComponent: Cannot equip empty ability ID")
		return false
	
	if not has_learned_passive_ability(ability_id):
		print("❌ Unit %s has not learned passive ability: %s" % [unit_id, ability_id])
		return false
	
	return true

func can_equip_passive_ability() -> bool:
	"""Check if unit can equip another passive ability"""
	return equipped_passive_abilities.size() < MAX_PASSIVE_ABILITIES

func get_passive_ability_slots_used() -> int:
	"""Get number of passive ability slots used"""
	return equipped_passive_abilities.size()

func get_passive_ability_slots_free() -> int:
	"""Get number of free passive ability slots"""
	return MAX_PASSIVE_ABILITIES - equipped_passive_abilities.size()

func get_equipped_passive_abilities() -> Array[String]:
	"""Get copy of equipped passive abilities"""
	return equipped_passive_abilities.duplicate()

func has_passive_ability_equipped(ability_id: String) -> bool:
	"""Check if specific passive ability is equipped"""
	return ability_id in equipped_passive_abilities

# ============================================================================
# UNIFIED ABILITY MANAGEMENT
# ============================================================================

func get_all_learned_abilities() -> Array[String]:
	"""Get all learned abilities (active + passive)"""
	var all_abilities: Array[String] = []
	all_abilities.append_array(learned_active_abilities)
	all_abilities.append_array(learned_passive_abilities)
	return all_abilities

func get_all_equipped_abilities() -> Array[String]:
	"""Get all equipped abilities (active + passive)"""
	var all_equipped: Array[String] = []
	all_equipped.append_array(equipped_active_abilities)
	all_equipped.append_array(equipped_passive_abilities)
	return all_equipped

func has_ability_learned(ability_id: String) -> bool:
	"""Check if ability is learned (either type)"""
	return has_learned_active_ability(ability_id) or has_learned_passive_ability(ability_id)

func has_ability_equipped(ability_id: String) -> bool:
	"""Check if ability is equipped in any slot"""
	return has_active_ability_equipped(ability_id) or has_passive_ability_equipped(ability_id)

func unequip_ability(ability_id: String) -> bool:
	"""Unequip an ability from either active or passive slots"""
	var was_in_active = ability_id in equipped_active_abilities
	var was_in_passive = ability_id in equipped_passive_abilities
	
	equipped_active_abilities.erase(ability_id)
	equipped_passive_abilities.erase(ability_id)
	
	var was_removed = was_in_active or was_in_passive
	
	if was_removed:
		var slot_type = "active" if was_in_active else "passive"
		print("📤 Unit %s unequipped %s ability: %s" % [unit_id, slot_type, ability_id])
		_emit_ability_unequipped(ability_id, slot_type)
	
	return was_removed

# ============================================================================
# USAGE TRACKING (for limited-use abilities)
# ============================================================================

func set_ability_uses_remaining(ability_id: String, uses: int) -> void:
	"""Set remaining uses for limited-use ability"""
	if uses <= 0:
		ability_uses_remaining.erase(ability_id)
	else:
		ability_uses_remaining[ability_id] = uses

func get_ability_uses_remaining(ability_id: String) -> int:
	"""Get remaining uses for ability (-1 if unlimited)"""
	return ability_uses_remaining.get(ability_id, -1)

func consume_ability_use(ability_id: String) -> bool:
	"""Consume one use of ability, return false if no uses remaining"""
	var uses = get_ability_uses_remaining(ability_id)
	
	if uses == -1:
		return true
	
	if uses <= 0:
		return false
	
	var new_uses = uses - 1
	set_ability_uses_remaining(ability_id, new_uses)
	
	print("🔢 Ability %s used by unit %s (%d uses remaining)" % [ability_id, unit_id, new_uses])
	return true

# ============================================================================
# EVENT HELPERS
# ============================================================================
func cache_abilities_for_battle() -> void:
	# Resolve equipped IDs to resources exactly once per battle
	_cached_active.clear()
	_cached_passive.clear()
	
	if verbose_cache_logging:
		print("🔒 Caching abilities for %s" % unit_id)
	
	# Cache active abilities
	for id in equipped_active_abilities:
		if id == "": 
			continue
		var a := DataManager.get_active_ability(id) if DataManager else null #static called on intance
		if a:
			_cached_active.append(a)
			if verbose_cache_logging:
				print("  ⚔️ Active cached: %s (%s)" % [id, a.name])
		else:
			if verbose_cache_logging:
				print("  ⚠️ Active missing: %s" % id)
	
	# Cache passive abilities
	for id in equipped_passive_abilities:
		if id == "": 
			continue
		var p := DataManager.get_passive_ability(id) if DataManager else null #data manager is an auto loader
		if p:
			_cached_passive.append(p)
			if verbose_cache_logging:
				print("  🛡️ Passive cached: %s (%s)" % [id, p.ability_name])
		else:
			if verbose_cache_logging:
				print("  ⚠️ Passive missing: %s" % id)

	_abilities_cached = true
	
	if verbose_cache_logging:
		print("✅ Cache complete: %d active, %d passive" % [_cached_active.size(), _cached_passive.size()])

func clear_ability_cache() -> void:
	_cached_active.clear()
	_cached_passive.clear()
	_abilities_cached = false

func is_abilities_cached() -> bool:
	return _abilities_cached

func get_cached_active_abilities() -> Array[ActiveAbility]:
	return _cached_active

func get_cached_passive_abilities() -> Array[PassiveAbility]:
	return _cached_passive
func get_passive_abilities() -> Array[PassiveAbility]:
	"""Get equipped passive abilities as resources"""
	var passive_resources: Array[PassiveAbility] = []
	
	for ability_id in equipped_passive_abilities:
		if not ability_id.is_empty():
			# Load the PassiveAbility resource from DataManager or AbilityLibrary
			var passive_resource = DataManager.get_passive_ability(ability_id)
			if passive_resource:
				passive_resources.append(passive_resource)
			else:
				print("⚠️ Could not load passive ability resource: %s" % ability_id)
	
	return passive_resources

func _emit_ability_equipped(ability_id: String, slot_type: String) -> void:
	"""Emit ability equipped event via EventBus"""
	if EventBus and EventBus.has_signal("ability_equipped"):
		EventBus.ability_equipped.emit(unit_id, ability_id, slot_type)
		print("📡 Emitted ability equipped: %s (%s) for unit %s" % [ability_id, slot_type, unit_id])

func _emit_ability_unequipped(ability_id: String, slot_type: String) -> void:
	"""Emit ability unequipped event via EventBus"""
	if EventBus and EventBus.has_signal("ability_unequipped"):
		EventBus.ability_unequipped.emit(unit_id, ability_id, slot_type)
		print("📡 Emitted ability unequipped: %s (%s) for unit %s" % [ability_id, slot_type, unit_id])

# ============================================================================
# DEBUG HELPERS
# ============================================================================

func debug_print_abilities() -> void:
	"""Debug print all ability information for this unit"""
	print("=== ABILITIES DEBUG: %s ===" % unit_id)
	print("Active Learned (%d): %s" % [learned_active_abilities.size(), learned_active_abilities])
	print("Passive Learned (%d): %s" % [learned_passive_abilities.size(), learned_passive_abilities])
	print("Active Equipped (%d/%d): %s" % [equipped_active_abilities.size(), MAX_ACTIVE_ABILITIES, equipped_active_abilities])
	print("Passive Equipped (%d/%d): %s" % [equipped_passive_abilities.size(), MAX_PASSIVE_ABILITIES, equipped_passive_abilities])
	print("Uses Remaining: %s" % ability_uses_remaining)
	print("=============================")

func get_ability_summary() -> Dictionary:
	"""Get summary of ability status for UI/debugging"""
	return {
		"learned_active_count": learned_active_abilities.size(),
		"learned_passive_count": learned_passive_abilities.size(),
		"learned_total_count": learned_active_abilities.size() + learned_passive_abilities.size(),
		"active_equipped": equipped_active_abilities.size(),
		"active_slots_free": get_active_ability_slots_free(),
		"passive_equipped": equipped_passive_abilities.size(),
		"passive_slots_free": get_passive_ability_slots_free(),
		"limited_use_abilities": ability_uses_remaining.size()
	}

func validate_component_integrity() -> bool:
	"""Validate component integrity after factory creation"""
	var is_valid = true
	
	# Check unit_id is set
	if unit_id.is_empty():
		push_error("UnitAbilitiesComponent: unit_id is empty!")
		is_valid = false
	
	# Check arrays are properly typed
	var arrays_to_check = [
		["learned_active_abilities", learned_active_abilities],
		["learned_passive_abilities", learned_passive_abilities],
		["equipped_active_abilities", equipped_active_abilities],
		["equipped_passive_abilities", equipped_passive_abilities]
	]
	
	for array_info in arrays_to_check:
		var array_name = array_info[0]
		var array_value = array_info[1]
		
		if not (array_value is Array):
			push_error("UnitAbilitiesComponent: %s is not an Array!" % array_name)
			is_valid = false
	
	if not (ability_uses_remaining is Dictionary):
		push_error("UnitAbilitiesComponent: ability_uses_remaining is not a Dictionary!")
		is_valid = false
	
	if not (ability_applications is Dictionary):
		push_error("UnitAbilitiesComponent: ability_applications is not a Dictionary!")
		is_valid = false
	
	# Validate equipped abilities are learned
	for ability in equipped_active_abilities:
		if not ability in learned_active_abilities:
			print("⚠️ Active ability %s is equipped but not learned by %s" % [ability, unit_id])
			is_valid = false
	
	for ability in equipped_passive_abilities:
		if not ability in learned_passive_abilities:
			print("⚠️ Passive ability %s is equipped but not learned by %s" % [ability, unit_id])
			is_valid = false
	
	if is_valid:
		print("✅ UnitAbilitiesComponent integrity check passed for %s" % unit_id)
	else:
		print("❌ UnitAbilitiesComponent integrity check FAILED for %s" % unit_id)
	
	return is_valid
func toggle_cache_logging(enable: bool = true) -> void:
	"""Toggle verbose cache logging on/off"""
	verbose_cache_logging = enable
	print("🔧 Cache logging %s for unit %s" % ["enabled" if enable else "disabled", unit_id])
func get_turns_applied(ability_id: String, current_turn: int) -> int:
	"""Get how many turns this ability has been applied"""
	if not ability_applications.has(ability_id):
		return 0
	
	var app_data = ability_applications[ability_id]
	var start_turn = app_data.get("start_turn", current_turn)
	return current_turn - start_turn + 1

func can_apply_ability(ability_id: String, current_turn: int, turns_applied_for: int) -> bool:
	if turns_applied_for <= 0:
		return true
	
	if ability_applications.has(ability_id):
		if ability_applications[ability_id].get("expired", false):
			return false

	var current_turns = get_turns_applied(ability_id, current_turn)
	return current_turns < turns_applied_for

func track_ability_application(ability_id: String, current_turn: int) -> void:
	"""Track that we've applied this ability this turn"""
	if not ability_applications.has(ability_id):
		# First time applying this ability
		ability_applications[ability_id] = {
			"start_turn": current_turn,
			"turns_applied": 1
		}
	else:
		# Increment turns applied
		ability_applications[ability_id]["turns_applied"] += 1
func cleanup_expired_abilities(current_turn: int) -> void:
	var abilities_to_mark_expired = []

	for ability_id in ability_applications.keys():
		var app_data = ability_applications[ability_id]
		var start_turn = app_data.get("start_turn", 0)
		var turns_running = current_turn - start_turn + 1

		var ability_limit = _get_ability_turn_limit(ability_id)

		# If we've exceeded the limit, mark it as expired but don't erase
		if ability_limit > 0 and turns_running > ability_limit:
			abilities_to_mark_expired.append(ability_id)

	for ability_id in abilities_to_mark_expired:
		ability_applications[ability_id]["expired"] = true

func _get_ability_turn_limit(ability_id: String) -> int:
	"""Get the turns_applied_for limit for an ability"""
	var passive_ability = DataManager.get_passive_ability(ability_id) if DataManager else null
	if passive_ability and passive_ability.has_method("get") and passive_ability.get("turns_applied_for") != null:
		return passive_ability.turns_applied_for
	elif passive_ability and passive_ability.has_method("turns_applied_for"):
		return passive_ability.turns_applied_for
	
	# Default to 1 turn if not specified
	return 1

func reset_ability_applications() -> void:
	"""Reset all ability application tracking (e.g., at start of new combat)"""
	ability_applications.clear()
