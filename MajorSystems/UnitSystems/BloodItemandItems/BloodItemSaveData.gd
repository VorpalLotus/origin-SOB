## res://Scripts/Data/BloodItemSaveData.gd
## === SYSTEM: BloodItemSaveData.gd ===
## === Purpose ===
## Serializable wrapper for BloodItem runtime data. Simple conversion between
## runtime equipment and save-friendly data.
##
## === This system ONLY does: ===
## - Store serializable equipment properties
## - Convert from/to runtime BloodItem data
## - Basic validation
##
## === This system NEVER does: ===
## - Handle equipment logic
## - Modify runtime objects
## - Manage inventory or ownership
#
#extends Resource
#class_name BloodItemSaveData
#
## ============================================================================  
## CORE SAVE DATA
## ============================================================================  
#@export var item_id: String = ""
#@export var name: String = ""
#@export var item_template_path: String = ""
#
## ============================================================================  
## EQUIPMENT PROPERTIES
## ============================================================================  
#@export var power_bonus: int = 0
#@export var defense_bonus: int = 0
#@export var speed_bonus: int = 0
#@export var intellect_bonus: int = 0
#@export var ego_bonus: int = 0
#@export var beauty_bonus: float = 0.0
#
## ============================================================================  
## SPECIAL PROPERTIES
## ============================================================================  
#@export var rarity: String = "common"
#@export var durability: int = 100
#@export var enchantments: Array[String] = []
#@export var item_tags: Array[String] = []
#
## ============================================================================  
## METADATA
## ============================================================================  
#@export var last_equipped_unit_id: String = ""
#@export var times_used: int = 0
#
## ============================================================================  
## CORE API
## ============================================================================  
#func is_valid() -> bool:
	#"""Basic validation"""
	#return item_id != "" and name != "" and durability >= 0 and durability <= 100
#
#static func from_runtime(core) -> BloodItemSaveData:
	#"""Create save data from runtime BloodItem"""
	#if not core:
		#return null
	#
	#var save_data = BloodItemSaveData.new()
	#
	## Core identification
	#save_data.item_id = _safe_get(core, "item_id", "")
	#save_data.name = _safe_get(core, "item_name", "")
	#save_data.item_template_path = _safe_get(core, "resource_path", "")
	#
	## Stats
	#save_data.power_bonus = _safe_get(core, "power_bonus", 0)
	#save_data.defense_bonus = _safe_get(core, "defense_bonus", 0)
	#save_data.speed_bonus = _safe_get(core, "speed_bonus", 0)
	#save_data.intellect_bonus = _safe_get(core, "intellect_bonus", 0)
	#save_data.ego_bonus = _safe_get(core, "ego_bonus", 0)
	#save_data.beauty_bonus = _safe_get(core, "beauty_bonus", 0.0)
	#
	## Properties
	#save_data.rarity = _safe_get(core, "rarity", "common")
	#save_data.durability = _safe_get(core, "durability", 100)
	#save_data.enchantments = _safe_get_array(core, "enchantments")
	#save_data.item_tags = _safe_get_array(core, "tags")
	#
	## Metadata
	#save_data.last_equipped_unit_id = _safe_get(core, "equipped_by_unit_id", "")
	#save_data.times_used = _safe_get(core, "usage_count", 0)
	#
	#return save_data if save_data.is_valid() else null
#
#func create_runtime_data() -> Dictionary:
	#"""Create dictionary for runtime reconstruction"""
	#if not is_valid():
		#return {}
	#
	#return {
		#"item_id": item_id,
		#"item_name": name,
		#"resource_path": item_template_path,
		#"power_bonus": power_bonus,
		#"defense_bonus": defense_bonus,
		#"speed_bonus": speed_bonus,
		#"intellect_bonus": intellect_bonus,
		#"ego_bonus": ego_bonus,
		#"beauty_bonus": beauty_bonus,
		#"rarity": rarity,
		#"durability": durability,
		#"enchantments": enchantments.duplicate(),
		#"tags": item_tags.duplicate(),
		#"equipped_by_unit_id": last_equipped_unit_id,
		#"usage_count": times_used
	#}
#
## ============================================================================  
## HELPER METHODS
## ============================================================================  
#static func _safe_get(object, property: String, default_value):
	#"""Safely get property with fallback"""
	#if not object:
		#return default_value
	#
	#if object.has_method("get") and object.has(property):
		#return object.get(property)
	#elif object.get(property) != null:
		#return object.get(property)
	#
	#return default_value
#
#static func _safe_get_array(object, property: String) -> Array[String]:
	#"""Safely get array property"""
	#var result: Array[String] = []
	#var value = _safe_get(object, property, [])
	#
	#if value is Array:
		#for item in value:
			#result.append(str(item))
	#
	#return result
