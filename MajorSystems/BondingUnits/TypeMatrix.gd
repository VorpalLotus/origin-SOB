# Simplified TypeMatrix - Remove UnitAttractionData class and unit conversion#
#this is the unchaning data only, the basic defining orination atarction and maybe personal_preferences
extends Node
class_name TypeMatrix

const BASE_ATTRACTION := 1.0
const LIKE_BONUS := 0.5
const DISLIKE_PENALTY := 0.5
const MIN_ATTRACTION := 0.1
const MAX_ATTRACTION := 2.0

const PERSONALITY_TYPES := ["shy", "bold", "mischievous", "nurturing", "stoic", "obsessive", "playful", "cold"]
const BEAUTY_TYPES := ["fierce", "gentle", "regal", "cute", "wild", "hideous", "alluring"]

func setup():
	"""Called by parent RelationshipSystem"""
	print("🧮 TypeMatrix: Simplified component initialized")

## === CORE API - DICTIONARY BASED ===
func get_full_attraction_score(attacker_data: Dictionary, target_data: Dictionary) -> float:
	"""Calculate raw attraction score from dictionary data"""
	if not _validate_attraction_data(attacker_data) or not _validate_attraction_data(target_data):
		print("🚨 TypeMatrix: Invalid attraction data provided")
		return BASE_ATTRACTION
	
	var score := BASE_ATTRACTION
	
	# Get types using internal logic
	var attacker_personality = determine_personality_type_from_dict(attacker_data)
	var target_beauty = determine_beauty_type_from_dict(target_data)
	
	print("🧮 TypeMatrix: %s attracted to %s beauty (base: %.2f)" % [attacker_personality, target_beauty, score])
	
	# Beauty Type ↔ Personality logic
	var beauty_score = _get_beauty_attraction_score(attacker_personality, target_beauty, target_data.get("beauty_value", 0.5))
	score += beauty_score
	
	# personal_preferences compatibility bonus
	var personal_preferences_score = _get_personal_preferences_attraction_bonus(attacker_data, target_data)
	score += personal_preferences_score
	
	# Opposites attract bonus
	var opposites_bonus = _get_opposites_attract_bonus(attacker_personality, determine_personality_type_from_dict(target_data))
	score += opposites_bonus
	
	var final_score = clamp(score, MIN_ATTRACTION, MAX_ATTRACTION)
	
	print("🧮 TypeMatrix: Final attraction %.2f (beauty: +%.2f, stats: +%.2f, personal_preferences: +%.2f, exp: +%.2f, opposites: +%.2f)" % 
		[final_score, beauty_score, personal_preferences_score, opposites_bonus])
	
	return final_score

## === COMPATIBILITY CHECKS ===
func is_sexually_compatible_from_dicts(data_a: Dictionary, data_b: Dictionary) -> bool:
	"""HARD GATE - fundamental sexual compatibility from dictionaries"""
	if not data_a or not data_b:
		print("🚨 TypeMatrix: Null data provided for compatibility check")
		return false
	
	# HARD CHECK 1: Sexual orientation compatibility
	if not _is_orientation_compatible(data_a.get("sexual_orientation", "bi"), data_b.get("sexual_orientation", "bi")):
		print("💔 TypeMatrix: Orientation incompatible - %s vs %s" % [data_a.get("sexual_orientation"), data_b.get("sexual_orientation")])
		return false
	
	# HARD CHECK 2: Genital compatibility
	if not _is_genital_compatible(data_a.get("genital_type", "intersex"), data_b.get("genital_type", "intersex")):
		print("💔 TypeMatrix: Genital incompatible - %s vs %s" % [data_a.get("genital_type"), data_b.get("genital_type")])
		return false
	
	# HARD CHECK 3: Monogamy preference must match
	if data_a.get("monogamous", true) != data_b.get("monogamous", true):
		print("💔 TypeMatrix: Monogamy mismatch - %s vs %s" % [
			"monogamous" if data_a.get("monogamous", true) else "non-monogamous",
			"monogamous" if data_b.get("monogamous", true) else "non-monogamous"
		])
		return false
	
	print("💕 TypeMatrix: Sexual compatibility confirmed (hard gates passed)")
	return true

## === TYPE DETERMINATION FROM DICTIONARIES ===
func determine_personality_type_from_dict(data: Dictionary) -> String:
	if not data:
		return "playful"
	
	# Check explicit personality type first
	if data.has("personality_type") and data.personality_type != "":
		return data.personality_type
	
	# Check traits array
	var traits = data.get("traits", [])
	for ptype in PERSONALITY_TYPES:
		if traits.has(ptype):
			return ptype
	
	# Simple fallback
	return "playful"

func determine_beauty_type_from_dict(data: Dictionary) -> String:
	if not data:
		return "gentle"
	
	# Check explicit beauty type first
	if data.has("beauty_type") and data.beauty_type != "":
		return data.beauty_type
	
	# Check traits array
	var traits = data.get("traits", [])
	for btype in BEAUTY_TYPES:
		if traits.has(btype):
			return btype
	
	# Simple fallback
	return "gentle"

## === BACKWARD COMPATIBILITY FOR EXISTING UNIT OBJECTS ===
func is_sexually_compatible(unit_a, unit_b) -> bool:
	"""Backward compatibility - convert units to dictionaries"""
	print("⚠️ TypeMatrix: Using deprecated unit object method - consider using dictionary version")
	
	# Convert to dictionaries and use the new method
	var data_a = _unit_to_basic_dict(unit_a)
	var data_b = _unit_to_basic_dict(unit_b)
	
	return is_sexually_compatible_from_dicts(data_a, data_b)

func get_attraction_between_units(unit_a, unit_b) -> float:
	"""Backward compatibility - convert units to dictionaries"""
	print("⚠️ TypeMatrix: Using deprecated unit object method - consider using dictionary version")
	
	var data_a = _unit_to_basic_dict(unit_a)
	var data_b = _unit_to_basic_dict(unit_b)
	
	return get_full_attraction_score(data_a, data_b)

func _unit_to_basic_dict(unit) -> Dictionary:
	"""Minimal unit conversion for backward compatibility"""
	if not unit:
		return {}
	
	return {
		"sexual_orientation": unit.get("sexual_orientation", "bi"),
		"genital_type": unit.get("genital_type", "intersex"),
		"monogamous": unit.get("monogamous", true),
		"beauty_value": unit.get("beauty_value", 0.5),
		"traits": unit.get("traits", []),
		"base_stats": unit.get("base_stats", {}),
		"jealousy": unit.get("jealousy", 1.0),
		"generosity": unit.get("generosity", 1.0),
		"initiation": unit.get("initiation", 1.0)
	}

## === PRIVATE IMPLEMENTATION ===
func _validate_attraction_data(data: Dictionary) -> bool:
	"""Validate dictionary data structure"""
	if not data:
		return false
	if not data.get("base_stats", {}) is Dictionary:
		return false
	return true

# ... [Keep all the existing private methods like _get_beauty_attraction_score, etc.] ...

# === Beauty Types with Preferences ===
func _get_beauty_preferences() -> Dictionary:
	return {
		"fierce": {
			"liked_by": ["bold", "obsessive"],
			"disliked_by": ["shy", "nurturing"]
		},
		"gentle": {
			"liked_by": ["nurturing", "shy", "stoic"],
			"disliked_by": ["cold", "obsessive"]
		},
		"regal": {
			"liked_by": ["stoic", "bold"],
			"disliked_by": ["mischievous", "playful"]
		},
		"cute": {
			"liked_by": ["nurturing", "playful", "bold"],
			"disliked_by": ["cold", "stoic"]
		},
		"wild": {
			"liked_by": ["bold", "mischievous", "playful"],
			"disliked_by": ["shy", "stoic", "nurturing"]
		},
		"hideous": {
			"liked_by": [],
			"disliked_by": ["bold", "playful", "nurturing", "mischievous"]
		},
		"alluring": {
			"liked_by": ["bold", "obsessive", "mischievous", "playful"],
			"disliked_by": ["shy"]
		}
	}

func _get_beauty_attraction_score(personality: String, beauty: String, beauty_strength: float = 1.0) -> float:
	var score := 0.0
	var preferences = _get_beauty_preferences()
	
	if preferences.has(beauty):
		var prefs: Dictionary = preferences[beauty]
		if prefs.get("liked_by", []).has(personality):
			score += LIKE_BONUS * beauty_strength
		if prefs.get("disliked_by", []).has(personality):
			score -= DISLIKE_PENALTY * beauty_strength
	
	return score

func _get_personal_preferences_attraction_bonus(attacker_data: Dictionary, target_data: Dictionary) -> float:
	var total_bonus := 0.0
	
	# Process each personal_preferences resource using personal_preferencesBase interface
	var attacker_personal_preferences = attacker_data.get("personal_preferences", [])
	for personal_preferences_resource in attacker_personal_preferences:
		if personal_preferences_resource and personal_preferences_resource.has_method("calculate_attraction_bonus"):
			# Pass data dictionaries instead of units
			var personal_preferences_bonus = personal_preferences_resource.calculate_attraction_bonus(attacker_data, target_data)
			total_bonus += personal_preferences_bonus
			print("🔥 TypeMatrix: personal_preferences bonus %.2f from %s" % [personal_preferences_bonus, personal_preferences_resource.get_class()])
	
	var clamped_bonus = clamp(total_bonus, 0.0, 2.0)
	if total_bonus != clamped_bonus:
		print("⚠️ TypeMatrix: personal_preferences bonus clamped from %.2f to %.2f" % [total_bonus, clamped_bonus])
	
	return clamped_bonus

func _get_opposites_attract_bonus(personality_a: String, personality_b: String) -> float:
	"""Some opposite personalities have natural chemistry"""
	var opposite_pairs = {
		"shy": "bold",
		"cold": "nurturing", 
		"stoic": "playful",
		"obsessive": "wild"
	}
	
	for pair_key in opposite_pairs:
		var pair_value = opposite_pairs[pair_key]
		if (personality_a == pair_key and personality_b == pair_value) or \
		   (personality_a == pair_value and personality_b == pair_key):
			return 0.2  # Moderate "opposites attract" bonus
	
	return 0.0

func _is_orientation_compatible(orientation_a: String, orientation_b: String) -> bool:
	"""HARD CHECK: Sexual orientation compatibility"""
	if orientation_a == "" or orientation_b == "":
		return true  # Default compatibility if not specified
	
	# Normalize orientations
	var norm_a = orientation_a.to_lower()
	var norm_b = orientation_b.to_lower()
	
	# Bi is compatible with everyone
	if norm_a == "bi" or norm_b == "bi":
		return true
	
	# Same orientations are compatible
	if norm_a == norm_b:
		return true
	
	# Mixed orientations are incompatible
	return false

func _is_genital_compatible(genital_a: String, genital_b: String) -> bool:
	"""HARD CHECK: Genital compatibility"""
	if genital_a == "" or genital_b == "":
		return true  # Default compatibility if not specified
	
	# Normalize genital types
	var norm_a = genital_a.to_lower()
	var norm_b = genital_b.to_lower()
	
	# Define compatible combinations
	var compatible_pairs = [
		["penis", "vagina"],
		["vagina", "penis"],
		["intersex", "penis"],
		["intersex", "vagina"],
		["penis", "intersex"],
		["vagina", "intersex"],
		["intersex", "intersex"]
	]
	
	return [norm_a, norm_b] in compatible_pairs

## === UTILITY FUNCTIONS ===
func get_personality_description(personality_type: String) -> String:
	"""Get a description of a personality type"""
	match personality_type:
		"shy": return "Hesitant and reserved, prefers gentle approaches"
		"bold": return "Confident and assertive, takes charge"
		"mischievous": return "Playful and unpredictable, enjoys surprises"
		"nurturing": return "Caring and protective, values emotional connection"
		"stoic": return "Calm and controlled, logical approach to relationships"
		"obsessive": return "Intense and possessive, forms strong attachments"
		"playful": return "Fun-loving and spontaneous, enjoys variety"
		"cold": return "Distant and calculating, slow to warm up"
		_: return "Unknown personality type"

func get_beauty_description(beauty_type: String) -> String:
	"""Get a description of a beauty type"""
	match beauty_type:
		"fierce": return "Striking and intimidating, commands attention"
		"gentle": return "Soft and approachable, naturally calming"
		"regal": return "Noble and elegant, naturally dignified"
		"cute": return "Adorable and endearing, brings out protective instincts"
		"wild": return "Untamed and exotic, naturally alluring"
		"hideous": return "Unattractive by conventional standards"
		"alluring": return "Irresistibly attractive, naturally seductive"
		_: return "Unknown beauty type"

## === PUBLIC ACCESSORS ===
func get_all_beauty_types() -> PackedStringArray:
	return PackedStringArray(_get_beauty_preferences().keys())

func get_all_personality_types() -> PackedStringArray:
	return PackedStringArray(PERSONALITY_TYPES)

func get_beauty_preferences(beauty_type: String) -> Dictionary:
	return _get_beauty_preferences().get(beauty_type, {})

func is_beauty_type_attracted_by_personality(personality: String, beauty: String) -> bool:
	var preferences = _get_beauty_preferences()
	if preferences.has(beauty):
		return preferences[beauty].get("liked_by", []).has(personality)
	return false

func is_beauty_type_disliked_by_personality(personality: String, beauty: String) -> bool:
	var preferences = _get_beauty_preferences()
	if preferences.has(beauty):
		return preferences[beauty].get("disliked_by", []).has(personality)
	return false

## === TESTING & VALIDATION ===
func run_comprehensive_test() -> bool:
	"""Test dictionary-based compatibility systems"""
	print("🧪 TypeMatrix: Running simplified compatibility test...")
	
	var tests_passed := 0
	var total_tests := 0
	
	# Test 1: Basic data validation
	total_tests += 1
	var test_data = {
		"traits": ["bold"],
		"base_stats": {"ego": 12},
		"beauty_value": 0.7,
		"sexual_orientation": "straight",
		"genital_type": "penis",
		"monogamous": true
	}
	
	if _validate_attraction_data(test_data):
		tests_passed += 1
		print("✅ Test 1: Data validation passed")
	else:
		print("❌ Test 1: Data validation failed")
	
	# Test 2: Orientation compatibility
	total_tests += 1
	if _is_orientation_compatible("bi", "straight"):
		tests_passed += 1
		print("✅ Test 2: Orientation compatibility passed")
	else:
		print("❌ Test 2: Orientation compatibility failed")
	
	# Test 3: Genital compatibility
	total_tests += 1
	if _is_genital_compatible("penis", "vagina"):
		tests_passed += 1
		print("✅ Test 3: Genital compatibility passed")
	else:
		print("❌ Test 3: Genital compatibility failed")
	
	# Test 4: Attraction calculation
	total_tests += 1
	var test_data_2 = {
		"sexual_orientation": "straight",
		"genital_type": "vagina",
		"monogamous": true,
		"beauty_value": 0.6,
		"beauty_type": "gentle",
		"base_stats": {"ego": 10},
		"flexibility": 0.5,
		"stamina": 1.0,
		"initiation": 0.5,
		"genital_size": 1.0,
		"jealousy": 1.0,
		"personal_preferences": [],
		"relationship_growth": 0.0
	}
	
	var attraction = get_full_attraction_score(test_data, test_data_2)
	if attraction >= MIN_ATTRACTION and attraction <= MAX_ATTRACTION:
		tests_passed += 1
		print("✅ Test 4: Attraction calculation in valid range (%.2f)" % attraction)
	else:
		print("❌ Test 4: Attraction calculation out of range (%.2f)" % attraction)
	
	var success_rate = float(tests_passed) / float(total_tests) * 100.0
	print("🧪 TypeMatrix: Simplified test complete - %d/%d tests passed (%.1f%%)" % [tests_passed, total_tests, success_rate])
	
	return tests_passed == total_tests

func log_compatibility_status() -> void:
	"""Debug info output for compatibility system"""
	print("📊 TypeMatrix Simplified Status:")
	print("  Hard Gates: 3 (orientation, genital, monogamy)")
	print("  Soft Factors: 5 (beauty/personality, stats, personal_preferences, opposites)")
	print("  Personality Types: %d - %s" % [PERSONALITY_TYPES.size(), PERSONALITY_TYPES])
	print("  Beauty Types: %d - %s" % [BEAUTY_TYPES.size(), BEAUTY_TYPES])
	print("  Attraction Range: %.1f - %.1f" % [MIN_ATTRACTION, MAX_ATTRACTION])
	print("  Dictionary-based processing: Enabled")
