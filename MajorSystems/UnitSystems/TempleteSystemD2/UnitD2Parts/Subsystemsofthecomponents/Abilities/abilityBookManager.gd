
# ============================================================================
# ABILITY BOOK MANAGER - For bulk operations
# ============================================================================
class_name AbilityBookManager
extends RefCounted

static func create_themed_drop(theme: String) -> AbilityBookDrop:
	"""Create book drop for specific themes"""
	var drop = AbilityBookDrop.new()
	drop.generation_method = "manual_list"
	
	match theme:
		"combat":
			drop.ability_pool = DataManager.get_abilities_by_ui_category("attack")
		"magic":
			drop.ability_pool = DataManager.get_abilities_by_ui_category("special")
		"defensive":
			drop.ability_pool = DataManager.get_abilities_by_tag("defensive")
		"healing":
			drop.ability_pool = DataManager.get_abilities_by_tag("healing")
	
	return drop

static func create_progression_drop(arcs_completed: int) -> AbilityBookDrop:
	"""Create drop appropriate for story progression"""
	var drop = AbilityBookDrop.new()
	drop.generation_method = "rarity_pool"
	
	# Rarity chances are automatically adjusted based on arc count in _adjust_rarity_for_progression()
	return drop

static func create_arc_specific_drop(required_arc: String, theme: String = "") -> AbilityBookDrop:
	"""Create drop for abilities unlocked by specific story arc"""
	var drop = AbilityBookDrop.new()
	drop.generation_method = "manual_list"
	
	# TODO: You'd populate this with abilities that specifically unlock after required_arc
	# For now, just use themed abilities
	if not theme.is_empty():
		match theme:
			"combat":
				drop.ability_pool = DataManager.get_abilities_by_ui_category("attack") 
			"magic":
				drop.ability_pool = DataManager.get_abilities_by_ui_category("special")
	
	return drop

static func create_rarity_drop(common: float = 0.6, uncommon: float = 0.25, rare: float = 0.12, legendary: float = 0.03) -> AbilityBookDrop:
	"""Create rarity-based drop with custom percentages"""
	var drop = AbilityBookDrop.new()
	drop.generation_method = "rarity_pool"
	drop.common_chance = common
	drop.uncommon_chance = uncommon
	drop.rare_chance = rare
	drop.legendary_chance = legendary
	return drop
