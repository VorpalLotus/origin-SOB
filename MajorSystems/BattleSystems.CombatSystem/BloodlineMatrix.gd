# ============================================================================
# BLOODLINE MATRIX SYSTEM - FIXED VERSION
# ============================================================================
# Implements the 6-way bloodline effectiveness cycle plus special bloodlines
# Hollows > Vark > Curio > Rifter > Kalixis > Asylon > Hollows

extends RefCounted
class_name BloodlineMatrix

# ============================================================================
# BLOODLINE CONSTANTS
# ============================================================================

# All bloodlines with proper capitalization (proper names)
const PRIMARY_BLOODLINES = ["Hollows", "Vark", "Curio", "Rifter", "Kalixis", "Asylon"]
const SPECIAL_BLOODLINES = ["Luminous", "Void", "Creator"]
const ALL_BLOODLINES = PRIMARY_BLOODLINES + SPECIAL_BLOODLINES

# Effectiveness multipliers
const EFFECTIVE_MULTIPLIER = 1.25      # 25% bonus damage
const WEAK_MULTIPLIER = 0.8           # 20% reduced damage
const NEUTRAL_MULTIPLIER = 1.0        # No change
const SPECIAL_RESISTANCE = 0.9        # Special bloodlines resist each other

# ============================================================================
# EFFECTIVENESS MATRICES - Simple string-based
# ============================================================================

# Primary cycle: Hollows > Vark > Curio > Rifter > Kalixis > Asylon > Hollows
static var PRIMARY_EFFECTIVE_VS = {
	"Hollows": "Vark",      # Desire corrupts Dominance
	"Vark": "Curio",        # Dominance suppresses Curiosity
	"Curio": "Rifter",      # Curiosity traps the Escape-seeker
	"Rifter": "Kalixis",    # Escape dissolves Selfhood
	"Kalixis": "Asylon",    # Selfhood rejects Sanctuary
	"Asylon": "Hollows"     # Sanctuary denies Desire
}

# Special bloodline interactions
static var SPECIAL_EFFECTIVE_VS = {
	"Luminous": "Void",     # Light opposes Darkness
	"Void": "Creator",      # Chaos destroys Order
	"Creator": "Luminous"   # Control suppresses Conflict
}

# Special bloodlines that get bonus vs specific primaries
static var SPECIAL_VS_PRIMARY_BONUS = {
	"Luminous": ["Vark", "Rifter"],     # Order opposes dominance and chaos
	"Void": ["Curio", "Asylon"],        # Darkness corrupts knowledge and sanctuary
	"Creator": ["Hollows", "Kalixis"]   # Control manipulates desire and identity
}

# ============================================================================
# MAIN EFFECTIVENESS CALCULATION
# ============================================================================

static func get_bloodline_effectiveness(attacker_bloodline: String, target_bloodline: String) -> float:
	"""
	Calculate damage effectiveness multiplier between bloodlines
	Returns: 1.25 (effective), 1.0 (neutral), 0.8 (weak), or 0.9 (special resistance)
	"""
	
	# Handle empty inputs
	if attacker_bloodline.is_empty() or target_bloodline.is_empty():
		return NEUTRAL_MULTIPLIER
	
	# Normalize bloodline names (capitalize first letter, lowercase rest)
	var attacker = _normalize_bloodline_name(attacker_bloodline)
	var target = _normalize_bloodline_name(target_bloodline)
	
	# Validate bloodlines
	if not _is_valid_bloodline(attacker):
		print("⚠️ BloodlineMatrix: Unknown attacker bloodline: '%s'" % attacker_bloodline)
		return NEUTRAL_MULTIPLIER
	
	if not _is_valid_bloodline(target):
		print("⚠️ BloodlineMatrix: Unknown target bloodline: '%s'" % target_bloodline)
		return NEUTRAL_MULTIPLIER
	
	# Same bloodline = neutral
	if attacker == target:
		return NEUTRAL_MULTIPLIER
	
	# Check primary vs primary effectiveness
	if attacker in PRIMARY_BLOODLINES and target in PRIMARY_BLOODLINES:
		return _get_primary_effectiveness(attacker, target)
	
	# Check special vs special effectiveness
	if attacker in SPECIAL_BLOODLINES and target in SPECIAL_BLOODLINES:
		return _get_special_effectiveness(attacker, target)
	
	# Check special vs primary effectiveness
	if attacker in SPECIAL_BLOODLINES and target in PRIMARY_BLOODLINES:
		return _get_special_vs_primary_effectiveness(attacker, target)
	
	# Check primary vs special (reverse lookup)
	if attacker in PRIMARY_BLOODLINES and target in SPECIAL_BLOODLINES:
		# If special is effective vs primary, primary is weak vs special
		var reverse_effectiveness = _get_special_vs_primary_effectiveness(target, attacker)
		if reverse_effectiveness == EFFECTIVE_MULTIPLIER:
			return WEAK_MULTIPLIER
		elif reverse_effectiveness == WEAK_MULTIPLIER:
			return EFFECTIVE_MULTIPLIER
		else:
			return reverse_effectiveness
	
	return NEUTRAL_MULTIPLIER

# ============================================================================
# HELPER METHODS
# ============================================================================

static func _normalize_bloodline_name(bloodline_name: String) -> String:
	"""Normalize bloodline name to proper capitalization"""
	if bloodline_name.is_empty():
		return ""
	
	var normalized = bloodline_name.strip_edges()
	normalized = normalized.to_lower()
	normalized = normalized.capitalize()
	return normalized

static func _is_valid_bloodline(bloodline_name: String) -> bool:
	"""Check if bloodline name is valid"""
	return bloodline_name in ALL_BLOODLINES

static func _get_primary_effectiveness(attacker: String, target: String) -> float:
	"""Get effectiveness between primary bloodlines using the 6-way cycle"""
	# Check if attacker is effective against target
	var effective_target = PRIMARY_EFFECTIVE_VS.get(attacker, "")
	if effective_target == target:
		return EFFECTIVE_MULTIPLIER
	
	# Check if target is effective against attacker (making attacker weak)
	var target_effective_vs = PRIMARY_EFFECTIVE_VS.get(target, "")
	if target_effective_vs == attacker:
		return WEAK_MULTIPLIER
	
	return NEUTRAL_MULTIPLIER

static func _get_special_effectiveness(attacker: String, target: String) -> float:
	"""Get effectiveness between special bloodlines"""
	# Check if attacker is effective against target
	var effective_target = SPECIAL_EFFECTIVE_VS.get(attacker, "")
	if effective_target == target:
		return EFFECTIVE_MULTIPLIER
	
	# Check if target is effective against attacker (making attacker weak)
	var target_effective_vs = SPECIAL_EFFECTIVE_VS.get(target, "")
	if target_effective_vs == attacker:
		return WEAK_MULTIPLIER
	
	# Special bloodlines have slight resistance to each other by default
	return SPECIAL_RESISTANCE

static func _get_special_vs_primary_effectiveness(special: String, primary: String) -> float:
	"""Get effectiveness of special bloodline vs primary bloodline"""
	var bonus_targets = SPECIAL_VS_PRIMARY_BONUS.get(special, [])
	
	if primary in bonus_targets:
		return EFFECTIVE_MULTIPLIER
	
	return NEUTRAL_MULTIPLIER

# ============================================================================
# UTILITY METHODS
# ============================================================================

static func get_bloodline_domain(bloodline_name: String) -> String:
	"""Get the domain associated with a bloodline"""
	var normalized = _normalize_bloodline_name(bloodline_name)
	
	var domains = {
		"Hollows": "Desire",
		"Vark": "Dominance",
		"Curio": "Curiosity",
		"Rifter": "Escape",
		"Kalixis": "Selfhood",
		"Asylon": "Sanctuary",
		"Luminous": "Conflict",
		"Void": "Void",
		"Creator": "Control"
	}
	
	return domains.get(normalized, "Unknown")

static func get_all_bloodlines() -> Array[String]:
	"""Get array of all valid bloodline names"""
	return ALL_BLOODLINES.duplicate()

static func get_primary_bloodlines() -> Array[String]:
	"""Get array of primary bloodline names"""
	return PRIMARY_BLOODLINES.duplicate()

static func get_special_bloodlines() -> Array[String]:
	"""Get array of special bloodline names"""
	return SPECIAL_BLOODLINES.duplicate()

static func is_primary_bloodline(bloodline_name: String) -> bool:
	"""Check if bloodline is a primary bloodline"""
	var normalized = _normalize_bloodline_name(bloodline_name)
	return normalized in PRIMARY_BLOODLINES

static func is_special_bloodline(bloodline_name: String) -> bool:
	"""Check if bloodline is a special bloodline"""
	var normalized = _normalize_bloodline_name(bloodline_name)
	return normalized in SPECIAL_BLOODLINES

static func is_valid_bloodline(bloodline_name: String) -> bool:
	"""Check if bloodline name is valid (public version)"""
	var normalized = _normalize_bloodline_name(bloodline_name)
	return _is_valid_bloodline(normalized)

static func get_effective_against(bloodline_name: String) -> Array[String]:
	"""Get array of bloodlines this bloodline is effective against"""
	var normalized = _normalize_bloodline_name(bloodline_name)
	
	if not _is_valid_bloodline(normalized):
		print("⚠️ BloodlineMatrix: Invalid bloodline for effectiveness query: '%s'" % bloodline_name)
		return []
	
	var effective_against: Array[String] = []
	
	for target_bloodline in ALL_BLOODLINES:
		if get_bloodline_effectiveness(normalized, target_bloodline) == EFFECTIVE_MULTIPLIER:
			effective_against.append(target_bloodline)
	
	return effective_against

static func get_weak_against(bloodline_name: String) -> Array[String]:
	"""Get array of bloodlines this bloodline is weak against"""
	var normalized = _normalize_bloodline_name(bloodline_name)
	
	if not _is_valid_bloodline(normalized):
		print("⚠️ BloodlineMatrix: Invalid bloodline for weakness query: '%s'" % bloodline_name)
		return []
	
	var weak_against: Array[String] = []
	
	for target_bloodline in ALL_BLOODLINES:
		if get_bloodline_effectiveness(normalized, target_bloodline) == WEAK_MULTIPLIER:
			weak_against.append(target_bloodline)
	
	return weak_against

# ============================================================================
# DEBUG AND TESTING
# ============================================================================

static func print_effectiveness_matrix():
	"""Print the complete effectiveness matrix for debugging"""
	print("=== BLOODLINE EFFECTIVENESS MATRIX ===")
	print("Legend: ✓ = Effective (1.25x), ✗ = Weak (0.8x), ~ = Neutral (1.0x), ◐ = Resistance (0.9x)")
	print()
	
	var header = "%-10s" % "VS"
	for bloodline in ALL_BLOODLINES:
		header += "%-10s" % bloodline
	print(header)
	
	for attacker in ALL_BLOODLINES:
		var row = "%-10s" % attacker
		for target in ALL_BLOODLINES:
			var effectiveness = get_bloodline_effectiveness(attacker, target)
			var symbol = ""
			if effectiveness == EFFECTIVE_MULTIPLIER:
				symbol = "✓"
			elif effectiveness == WEAK_MULTIPLIER:
				symbol = "✗"
			elif effectiveness == SPECIAL_RESISTANCE:
				symbol = "◐"
			else:
				symbol = "~"
			row += "%-10s" % symbol
		print(row)
	print()

static func test_bloodline_cycle():
	"""Test that the primary bloodline cycle works correctly"""
	print("=== TESTING PRIMARY BLOODLINE CYCLE ===")
	
	for i in range(PRIMARY_BLOODLINES.size()):
		var attacker = PRIMARY_BLOODLINES[i]
		var target = PRIMARY_BLOODLINES[(i + 1) % PRIMARY_BLOODLINES.size()]
		var effectiveness = get_bloodline_effectiveness(attacker, target)
		
		var result = "✓" if effectiveness == EFFECTIVE_MULTIPLIER else "✗"
		print("%s > %s: %s (%.2f)" % [attacker, target, result, effectiveness])
	print()

static func test_special_interactions():
	"""Test special bloodline interactions"""
	print("=== TESTING SPECIAL BLOODLINE INTERACTIONS ===")
	
	for special in SPECIAL_BLOODLINES:
		var effective_vs = get_effective_against(special)
		var weak_vs = get_weak_against(special)
		
		print("%s:" % special)
		print("  Effective vs: %s" % effective_vs)
		print("  Weak vs: %s" % weak_vs)
	print()

static func test_normalization():
	"""Test bloodline name normalization"""
	print("=== TESTING BLOODLINE NAME NORMALIZATION ===")
	
	var test_cases = [
		"hollows", "HOLLOWS", "Hollows", " hollows ", "HoLlOwS",
		"vark", "VARK", "Vark", " vark ", "VaRk",
		"invalid", "", "  ", "NotABloodline"
	]
	
	for test_case in test_cases:
		var normalized = _normalize_bloodline_name(test_case)
		var is_valid = _is_valid_bloodline(normalized)
		print("'%s' -> '%s' (valid: %s)" % [test_case, normalized, is_valid])
	print()
