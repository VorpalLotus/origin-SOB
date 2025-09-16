# === UnitStartingAbilitiesTemplate.gd ===
# Template component for defining starting abilities in UnitD2 templates
# Pure data container - no game logic

extends Resource
class_name UnitStartingAbilitiesTemplate

# ============================================================================
# TEMPLATE DATA - Starting abilities for unit creation
# ============================================================================
@export var learned_active_abilities: Array[ActiveAbility] = []        # Drag-drop active ability resources
@export var learned_passive_abilities: Array[PassiveAbility] = []      # Drag-drop passive ability resources
@export var equipped_active_abilities: Array[ActiveAbility] = []       # Starting equipped active abilities
@export var equipped_passive_abilities: Array[PassiveAbility] = []     # Starting equipped passive abilities

var unit_id: String = ""

# ============================================================================
# TEMPLATE VALIDATION (Editor-time checks only)
# ============================================================================
func _validate_template_data() -> Array[String]:
	"""Validate template data and return list of issues"""
	var issues: Array[String] = []
	
	# Check that equipped abilities are also learned
	for ability in equipped_active_abilities:
		if ability and ability not in learned_active_abilities:
			issues.append("Active ability '%s' is equipped but not learned" % ability.name)
	
	for ability in equipped_passive_abilities:
		if ability and ability not in learned_passive_abilities:
			issues.append("Passive ability '%s' is equipped but not learned" % ability.name)
	
	# Check for duplicates in equipped abilities
	var active_ids_seen = {}
	for ability in equipped_active_abilities:
		if ability:
			var ability_id = ability.ability_id
			if active_ids_seen.has(ability_id):
				issues.append("Active ability '%s' is equipped multiple times" % ability.name)
			active_ids_seen[ability_id] = true
	
	var passive_ids_seen = {}
	for ability in equipped_passive_abilities:
		if ability:
			var ability_id = ability.ability_id
			if passive_ids_seen.has(ability_id):
				issues.append("Passive ability '%s' is equipped multiple times" % ability.name)
			passive_ids_seen[ability_id] = true
	
	# Check for null abilities
	for i in range(learned_active_abilities.size()):
		if not learned_active_abilities[i]:
			issues.append("Null active ability at index %d" % i)
	
	for i in range(learned_passive_abilities.size()):
		if not learned_passive_abilities[i]:
			issues.append("Null passive ability at index %d" % i)
	
	for i in range(equipped_active_abilities.size()):
		if not equipped_active_abilities[i]:
			issues.append("Null equipped active ability at index %d" % i)
	
	for i in range(equipped_passive_abilities.size()):
		if not equipped_passive_abilities[i]:
			issues.append("Null equipped passive ability at index %d" % i)
	
	return issues

func is_valid_template() -> bool:
	"""Check if template data is valid"""
	return _validate_template_data().size() == 0

# ============================================================================
# TEMPLATE HELPERS (Editor/Inspector use)
# ============================================================================
func get_total_learned_count() -> int:
	"""Get count of all learned abilities"""
	return learned_active_abilities.size() + learned_passive_abilities.size()

func get_total_equipped_count() -> int:
	"""Get count of equipped abilities"""
	return equipped_active_abilities.size() + equipped_passive_abilities.size()

func has_ability_by_id(ability_id: String) -> bool:
	"""Check if ability with ID is learned (either type)"""
	for ability in learned_active_abilities:
		if ability and ability.ability_id == ability_id:
			return true
	
	for ability in learned_passive_abilities:
		if ability and ability.ability_id == ability_id:
			return true
	
	return false

# ============================================================================
# TEMPLATE CLEANUP (Editor use)
# ============================================================================
func clean_template_data() -> int:
	"""Clean up template data and return number of fixes applied"""
	var fixes = 0
	
	# Remove null abilities
	var cleaned_learned_active = []
	for ability in learned_active_abilities:
		if ability:
			cleaned_learned_active.append(ability)
		else:
			fixes += 1
	learned_active_abilities = cleaned_learned_active
	
	var cleaned_learned_passive = []
	for ability in learned_passive_abilities:
		if ability:
			cleaned_learned_passive.append(ability)
		else:
			fixes += 1
	learned_passive_abilities = cleaned_learned_passive
	
	# Remove unlearned equipped abilities
	var cleaned_equipped_active = []
	for ability in equipped_active_abilities:
		if ability and ability in learned_active_abilities:
			cleaned_equipped_active.append(ability)
		else:
			fixes += 1
	equipped_active_abilities = cleaned_equipped_active
	
	var cleaned_equipped_passive = []
	for ability in equipped_passive_abilities:
		if ability and ability in learned_passive_abilities:
			cleaned_equipped_passive.append(ability)
		else:
			fixes += 1
	equipped_passive_abilities = cleaned_equipped_passive
	
	return fixes

# ============================================================================
# TEMPLATE SUMMARY (for Inspector display)
# ============================================================================
func get_template_summary() -> String:
	"""Get human-readable summary of template data"""
	var summary = []
	summary.append("Active Learned: %d" % learned_active_abilities.size())
	summary.append("Passive Learned: %d" % learned_passive_abilities.size())
	summary.append("Active Equipped: %d" % equipped_active_abilities.size())
	summary.append("Passive Equipped: %d" % equipped_passive_abilities.size())
	
	var issues = _validate_template_data()
	if issues.size() > 0:
		summary.append("⚠️ %d issues found" % issues.size())
	else:
		summary.append("✅ Template valid")
	
	return "\n".join(summary)

func debug_print_template() -> void:
	"""Debug print template data"""
	print("=== STARTING ABILITIES TEMPLATE ===")
	print("Active Learned (%d): %s" % [
		learned_active_abilities.size(), 
		learned_active_abilities.map(func(a): return a.name if a else "null")
	])
	print("Passive Learned (%d): %s" % [
		learned_passive_abilities.size(), 
		learned_passive_abilities.map(func(a): return a.name if a else "null")
	])
	print("Active Equipped (%d): %s" % [
		equipped_active_abilities.size(), 
		equipped_active_abilities.map(func(a): return a.name if a else "null")
	])
	print("Passive Equipped (%d): %s" % [
		equipped_passive_abilities.size(), 
		equipped_passive_abilities.map(func(a): return a.name if a else "null")
	])
	
	var issues = _validate_template_data()
	if issues.size() > 0:
		print("Issues:")
		for issue in issues:
			print("  - %s" % issue)
	else:
		print("✅ Template is valid")
	print("====================================")

# ============================================================================
# CONVERSION TO RUNTIME DATA - Simple data extraction only
# ============================================================================
func to_runtime_data() -> Dictionary:
	"""Convert template data to format for runtime UnitAbilitiesComponent"""
	return {
		"learned_active_ability_ids": get_learned_active_ability_ids(),
		"learned_passive_ability_ids": get_learned_passive_ability_ids(),
		"equipped_active_ability_ids": get_equipped_active_ability_ids(),
		"equipped_passive_ability_ids": get_equipped_passive_ability_ids(),
		"ability_cooldowns": {},  # Empty - no starting cooldowns from template
		"ability_uses_remaining": {}  # Empty - no starting usage limits from template
	}

# ============================================================================
# UTILITY METHODS FOR ID CONVERSION
# ============================================================================
func get_learned_active_ability_ids() -> Array[String]:
	"""Get array of learned active ability IDs"""
	var ids: Array[String] = []
	for ability in learned_active_abilities:
		if ability and not ability.ability_id.is_empty():
			ids.append(ability.ability_id)
	return ids

func get_learned_passive_ability_ids() -> Array[String]:
	"""Get array of learned passive ability IDs"""
	var ids: Array[String] = []
	for ability in learned_passive_abilities:
		if ability and not ability.ability_id.is_empty():
			ids.append(ability.ability_id)
	return ids

func get_equipped_active_ability_ids() -> Array[String]:
	"""Get array of equipped active ability IDs"""
	var ids: Array[String] = []
	for ability in equipped_active_abilities:
		if ability and not ability.ability_id.is_empty():
			ids.append(ability.ability_id)
	return ids

func get_equipped_passive_ability_ids() -> Array[String]:
	"""Get array of equipped passive ability IDs"""
	var ids: Array[String] = []
	for ability in equipped_passive_abilities:
		if ability and not ability.ability_id.is_empty():
			ids.append(ability.ability_id)
	return ids

func get_all_learned_ability_ids() -> Array[String]:
	"""Get all learned ability IDs (both active and passive)"""
	var ids: Array[String] = []
	ids.append_array(get_learned_active_ability_ids())
	ids.append_array(get_learned_passive_ability_ids())
	return ids

func get_all_equipped_ability_ids() -> Array[String]:
	"""Get all equipped ability IDs (both active and passive)"""
	var ids: Array[String] = []
	ids.append_array(get_equipped_active_ability_ids())
	ids.append_array(get_equipped_passive_ability_ids())
	return ids

# ============================================================================
# SIMPLE QUERIES (for other systems that need to read template data)
# ============================================================================
func has_learned_active_ability(ability: ActiveAbility) -> bool:
	"""Check if active ability is in learned list"""
	return ability in learned_active_abilities

func has_learned_passive_ability(ability: PassiveAbility) -> bool:
	"""Check if passive ability is in learned list"""
	return ability in learned_passive_abilities

func has_equipped_active_ability(ability: ActiveAbility) -> bool:
	"""Check if active ability is equipped"""
	return ability in equipped_active_abilities

func has_equipped_passive_ability(ability: PassiveAbility) -> bool:
	"""Check if passive ability is equipped"""
	return ability in equipped_passive_abilities

# ============================================================================
# BACKWARDS COMPATIBILITY HELPERS (if needed during transition)
# ============================================================================
func get_all_learned_abilities() -> Array:
	"""Get all learned abilities as a single array"""
	var all_abilities = []
	all_abilities.append_array(learned_active_abilities)
	all_abilities.append_array(learned_passive_abilities)
	return all_abilities

func get_all_equipped_abilities() -> Array:
	"""Get all equipped abilities as a single array"""
	var all_abilities = []
	all_abilities.append_array(equipped_active_abilities)
	all_abilities.append_array(equipped_passive_abilities)
	return all_abilities
