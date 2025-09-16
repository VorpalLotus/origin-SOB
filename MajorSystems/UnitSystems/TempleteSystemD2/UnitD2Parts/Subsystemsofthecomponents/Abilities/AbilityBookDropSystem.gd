# ============================================================================
# ABILITY BOOK DROP - Random book generator for loot
# ============================================================================
extends Resource
class_name AbilityBookDrop

# ============================================================================
# LOOT PROPERTIES
# ============================================================================
@export var drop_name: String = "Ability Tome"
@export var drop_description: String = "A mysterious tome containing an unknown ability"
@export var drop_icon: Texture2D

# ============================================================================
# GENERATION POOLS
# ============================================================================
@export_group("Generation Method")
@export_enum("manual_list", "folder_scan", "rarity_pool")
var generation_method: String = "manual_list"

# Manual list of specific ability IDs
@export var ability_pool: Array[String] = []

# Or folder scanning
@export var ability_folder_path: String = "res://Data/Abilities/Learnable/"

# Or rarity-based generation
@export_group("Rarity Generation")
@export var common_chance: float = 0.6      # 60%
@export var uncommon_chance: float = 0.25   # 25%
@export var rare_chance: float = 0.12       # 12%
@export var legendary_chance: float = 0.03  # 3%

# ============================================================================
# GENERATION LOGIC
# ============================================================================
func generate_ability_book(completed_arcs: Array[String] = []) -> AbilityBook:
	"""Generate a random ability book based on story progression"""
	var selected_ability_id = ""
	
	match generation_method:
		"manual_list":
			selected_ability_id = _generate_from_manual_list(completed_arcs)
		"folder_scan":
			selected_ability_id = _generate_from_folder(completed_arcs)
		"rarity_pool":
			selected_ability_id = _generate_from_rarity_pool(completed_arcs)
	
	if selected_ability_id.is_empty():
		print("❌ AbilityBookDrop: Failed to generate ability book")
		return null
	
	return _create_book_for_ability(selected_ability_id)

func _generate_from_manual_list(completed_arcs: Array[String]) -> String:
	"""Pick random ability from manual list that meets arc requirements"""
	if ability_pool.is_empty():
		return ""
	
	# Filter by arc requirements if we have any books with requirements
	var valid_abilities: Array[String] = []
	for ability_id in ability_pool:
		if _ability_meets_arc_requirements(ability_id, completed_arcs):
			valid_abilities.append(ability_id)
	
	if valid_abilities.is_empty():
		return ""
	
	return valid_abilities[randi() % valid_abilities.size()]

func _generate_from_folder(completed_arcs: Array[String]) -> String:
	"""Scan folder and pick random learnable ability that meets arc requirements"""
	var learnable_abilities = _scan_folder_for_learnable_abilities(completed_arcs)
	if learnable_abilities.is_empty():
		return ""
	
	return learnable_abilities[randi() % learnable_abilities.size()]

func _generate_from_rarity_pool(completed_arcs: Array[String]) -> String:
	"""Generate based on rarity chances, adjusted for story progression"""
	var adjusted_chances = _adjust_rarity_for_progression(completed_arcs.size())
	var roll = randf()
	var target_rarity = ""
	
	if roll < adjusted_chances.legendary:
		target_rarity = "legendary"
	elif roll < adjusted_chances.legendary + adjusted_chances.rare:
		target_rarity = "rare"
	elif roll < adjusted_chances.legendary + adjusted_chances.rare + adjusted_chances.uncommon:
		target_rarity = "uncommon"
	else:
		target_rarity = "common"
	
	# Get abilities of target rarity that meet arc requirements
	var abilities_of_rarity = _get_abilities_by_rarity_and_arcs(target_rarity, completed_arcs)
	if abilities_of_rarity.is_empty():
		# Fallback to any valid learnable ability
		var all_learnable = _get_all_learnable_abilities_for_arcs(completed_arcs)
		return all_learnable[randi() % all_learnable.size()] if not all_learnable.is_empty() else ""
	
	return abilities_of_rarity[randi() % abilities_of_rarity.size()]

# ============================================================================
# HELPER METHODS
# ============================================================================
func _adjust_rarity_for_progression(arcs_completed: int) -> Dictionary:
	"""Adjust rarity chances based on story progression"""
	var base_chances = {
		"common": common_chance,
		"uncommon": uncommon_chance,
		"rare": rare_chance,
		"legendary": legendary_chance
	}
	
	# More story progression = better loot
	match arcs_completed:
		0, 1:
			# Early game - mostly common
			return {
				"common": 0.8,
				"uncommon": 0.18,
				"rare": 0.02,
				"legendary": 0.0
			}
		2, 3:
			# Mid-early game
			return {
				"common": 0.65,
				"uncommon": 0.3,
				"rare": 0.05,
				"legendary": 0.0
			}
		4, 5:
			# Mid game
			return {
				"common": 0.5,
				"uncommon": 0.35,
				"rare": 0.13,
				"legendary": 0.02
			}
		6, 7:
			# Late-mid game
			return {
				"common": 0.35,
				"uncommon": 0.4,
				"rare": 0.2,
				"legendary": 0.05
			}
		_:
			# End game - higher chance of rare/legendary
			return {
				"common": 0.2,
				"uncommon": 0.4,
				"rare": 0.3,
				"legendary": 0.1
			}

func _ability_meets_arc_requirements(ability_id: String, completed_arcs: Array[String]) -> bool:
	"""Check if ability meets arc requirements (placeholder - would need actual book data)"""
	# TODO: This would need to check actual book requirements
	# For now, just return true since we don't have book requirement data
	return true

func _scan_folder_for_learnable_abilities(completed_arcs: Array[String]) -> Array[String]:
	"""Scan folder for abilities that can be learned given current progression"""
	var learnable: Array[String] = []
	
	if not DirAccess.dir_exists_absolute(ability_folder_path):
		print("⚠️ AbilityBookDrop: Folder not found: %s" % ability_folder_path)
		return learnable
	
	var dir = DirAccess.open(ability_folder_path)
	if not dir:
		return learnable
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		if file_name.ends_with(".tres"):
			var full_path = ability_folder_path + file_name
			var resource = load(full_path)
			
			if resource is ActiveAbility or resource is PassiveAbility:
				var ability = resource
				if ability.availability_type == "learned":
					# Check if this ability meets arc requirements
					if _ability_meets_arc_requirements(ability.ability_id, completed_arcs):
						learnable.append(ability.ability_id)
		
		file_name = dir.get_next()
	
	return learnable

func _get_abilities_by_rarity_and_arcs(target_rarity: String, completed_arcs: Array[String]) -> Array[String]:
	"""Get abilities matching rarity that also meet arc requirements"""
	var matching: Array[String] = []
	
	# For now, just get all learnable abilities since we don't have rarity in abilities yet
	# You could add rarity to ActiveAbility/PassiveAbility or determine it another way
	var all_learnable = _get_all_learnable_abilities_for_arcs(completed_arcs)
	
	# TODO: Filter by actual rarity when you add that to abilities
	return all_learnable

func _get_all_learnable_abilities_for_arcs(completed_arcs: Array[String]) -> Array[String]:
	"""Get all abilities that can be learned given current story progression"""
	var learnable: Array[String] = []
	
	# Active abilities
	for ability_id in DataManager.get_all_active_ability_ids():
		var ability = DataManager.get_active_ability(ability_id)
		if ability and ability.availability_type == "learned":
			if _ability_meets_arc_requirements(ability_id, completed_arcs):
				learnable.append(ability_id)
	
	# Passive abilities
	for ability_id in DataManager.get_all_passive_ability_ids():
		var ability = DataManager.get_passive_ability(ability_id)
		if ability and ability.availability_type == "learned":
			if _ability_meets_arc_requirements(ability_id, completed_arcs):
				learnable.append(ability_id)
	
	return learnable

func _create_book_for_ability(ability_id: String) -> AbilityBook:
	"""Create ability book for specific ability"""
	var book = AbilityBook.new()
	
	# Get ability data
	var ability_type = DataManager.get_ability_type(ability_id)
	var ability = null
	
	match ability_type:
		"active":
			ability = DataManager.get_active_ability(ability_id)
		"passive":
			ability = DataManager.get_passive_ability(ability_id)
	
	if not ability:
		return null
	
	# Set book properties
	book.ability_id = ability_id
	book.item_id = "book_" + ability_id
	book.name = "Tome of " + ability.name
	book.description = "Learn the ability: " + ability.name + "\n\n" + ability.description
	book.icon = ability.icon
	
	# Simple value/rarity (you can make this more sophisticated)
	book.rarity = "common"  # Default
	book.value = 100
	
	print("📚 Generated book for ability: %s" % ability_id)
	return book
