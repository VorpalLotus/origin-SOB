# === AbilityTags.gd (Simple Constants) ===
class_name AbilityTags
extends RefCounted

const VALID_TAGS = [
	"offensive", "defensive", "supportive", "healing", "utility",
	"effects_magic", "power_magic", "magic_magic", "complex_magic", 
	"weapon_skill", "range_skill", "blood_item", "charm_ability",
	"single_target", "multi_target", "aoe", "melee", "ranged",
	"active", "passive", "basic", "advanced", "legendary"
]

static func is_valid_tag(tag: String) -> bool:
	return tag in VALID_TAGS
