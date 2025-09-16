
# ============================================================================
# UPDATED ABILITY LIBRARY MANAGER - Handles both types
# ============================================================================
extends Node
class_name AbilityLibraryManager

static var instance: AbilityLibraryManager = null

var active_abilities: Dictionary = {}    # ability_id -> ActiveAbility
var passive_abilities: Dictionary = {}   # ability_id -> PassiveAbility
var abilities_by_tag: Dictionary = {}    # tag -> Array[String]

var ability_directories: Array[String] = [
	"res://MajorSystems/UnitSystems/TempleteSystemD2/UnitD2Parts/Subsystemsofthecomponents/Abilities/InGameAbilities/Active/",
	"res://MajorSystems/UnitSystems/TempleteSystemD2/UnitD2Parts/Subsystemsofthecomponents/Abilities/InGameAbilities/Passive/"
]

func _init():
	if instance == null:
		instance = self
	elif instance != self:
		queue_free()
		return

func _ready():
	if instance == self:
		load_all_abilities()
		print("✅ AbilityLibraryManager: Loaded %d active, %d passive abilities" % [active_abilities.size(), passive_abilities.size()])

# ============================================================================
# STATIC ACCESS METHODS
# ============================================================================
static func get_active_ability(ability_id: String) -> ActiveAbility:
	assert(instance != null, "AbilityLibraryManager not initialized")
	return instance.active_abilities.get(ability_id, null)

static func get_passive_ability(ability_id: String) -> PassiveAbility:
	assert(instance != null, "AbilityLibraryManager not initialized")
	return instance.passive_abilities.get(ability_id, null)

static func has_ability(ability_id: String) -> bool:
	assert(instance != null, "AbilityLibraryManager not initialized")
	return instance.active_abilities.has(ability_id) or instance.passive_abilities.has(ability_id)

static func get_ability_type(ability_id: String) -> String:
	assert(instance != null, "AbilityLibraryManager not initialized")
	if instance.active_abilities.has(ability_id):
		return "active"
	elif instance.passive_abilities.has(ability_id):
		return "passive"
	return ""

static func get_abilities_by_tag(tag: String) -> Array[String]:
	assert(instance != null, "AbilityLibraryManager not initialized")
	return instance.abilities_by_tag.get(tag, []).duplicate()

# ============================================================================
# LOADING SYSTEM
# ============================================================================
func load_all_abilities() -> void:
	active_abilities.clear()
	passive_abilities.clear()
	
	for directory_path in ability_directories:
		_load_abilities_from_directory(directory_path)

func _load_abilities_from_directory(directory_path: String) -> void:
	if not DirAccess.dir_exists_absolute(directory_path):
		return
	
	var dir = DirAccess.open(directory_path)
	if not dir:
		return
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	var loaded_count = 0
	
	while file_name != "":
		if file_name.ends_with(".tres"):
			var full_path = directory_path + file_name
			var resource = load(full_path)
			
			if resource is ActiveAbility:
				var ability = resource as ActiveAbility
				if ability.is_valid():
					active_abilities[ability.ability_id] = ability
					loaded_count += 1
			elif resource is PassiveAbility:
				var ability = resource as PassiveAbility
				if ability.is_valid():
					passive_abilities[ability.ability_id] = ability
					loaded_count += 1
		
		file_name = dir.get_next()
	
	if loaded_count > 0:
		print("  📁 Loaded %d abilities from %s" % [loaded_count, directory_path])

static func initialize_as_child_of(parent_node: Node) -> AbilityLibraryManager:
	if instance != null:
		return instance
	
	var manager = AbilityLibraryManager.new()
	manager.name = "AbilityLibraryManager"
	parent_node.add_child(manager)
	return manager
