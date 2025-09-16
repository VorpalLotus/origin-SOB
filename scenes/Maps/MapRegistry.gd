# ============================================================================
# MAP REGISTRY - BattleMap Scene Lookup
# ============================================================================
extends Node
# Autoload as MapRegistry

# Simple registry that stores paths to BattleMap scenes
# The BattleMap scenes themselves contain all configuration

# ============================================================================
# STORAGE
# ============================================================================
var battle_maps: Dictionary = {}  # { map_id: scene_path }

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("🗺️ MapRegistry: Initialized")
	_scan_for_battle_maps()

func _scan_for_battle_maps():
	"""Scan for BattleMap scenes and register them"""
	# Define your map directories
	var map_directories = [
		"res://scenes/Maps/",
		"res://maps/",
		"res://battle_maps/"
	]
	
	for dir_path in map_directories:
		_scan_directory(dir_path)
	
	print("🗺️ MapRegistry: Found %d battle maps" % battle_maps.size())

func _scan_directory(dir_path: String):
	"""Scan a directory for .tscn files"""
	var dir = DirAccess.open(dir_path)
	if not dir:
		return
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		if file_name.ends_with(".tscn"):
			var full_path = dir_path + file_name
			_try_register_scene(full_path)
		file_name = dir.get_next()

func _try_register_scene(scene_path: String):
	"""Try to register a scene if it's a BattleMap"""
	var scene = load(scene_path)
	if not scene:
		return
	
	# Quick instance to check if it's a BattleMap
	var temp = scene.instantiate()
	if temp and "map_id" in temp and "map_name" in temp:
		var map_id = temp.get("map_id")
		var map_name = temp.get("map_name")
		
		if not map_id.is_empty():
			battle_maps[map_id] = scene_path
			print("  📍 Registered: %s - %s" % [map_id, map_name])
	
	if temp:
		temp.queue_free()

# ============================================================================
# CORE API
# ============================================================================
func register_map(map_id: String, scene_path: String) -> bool:
	"""Manually register a battle map"""
	if map_id.is_empty() or scene_path.is_empty():
		return false
	
	battle_maps[map_id] = scene_path
	print("🗺️ Registered map: %s -> %s" % [map_id, scene_path])
	return true

func get_map_scene_path(map_id: String) -> String:
	"""Get the scene path for a map ID"""
	return battle_maps.get(map_id, "")

func load_map_scene(map_id: String) -> PackedScene:
	"""Load and return the map scene"""
	var path = get_map_scene_path(map_id)
	if path.is_empty():
		push_error("Map not found: %s" % map_id)
		return null
	
	return load(path)

func has_map(map_id: String) -> bool:
	"""Check if a map is registered"""
	return battle_maps.has(map_id)

func get_all_map_ids() -> Array[String]:
	"""Get all registered map IDs"""
	var ids: Array[String] = []
	for id in battle_maps.keys():
		ids.append(id)
	return ids

# ============================================================================
# MAP INFO RETRIEVAL
# ============================================================================
func get_map_info(map_id: String) -> Dictionary:
	"""Get info about a map by loading and checking the scene"""
	var scene_path = get_map_scene_path(map_id)
	if scene_path.is_empty():
		return {}
	
	var scene = load(scene_path)
	if not scene:
		return {}
	
	# Instance temporarily to get properties
	var map = scene.instantiate()
	if not map:
		return {}
	
	var info = {
		"id": map.get("map_id", map_id),
		"name": map.get("map_name", "Unknown"),
		"chapter": map.get("chapter", 0),
		"victory_condition": map.get("victory_condition", "Defeat All"),
		"scene_path": scene_path
	}
	
	map.queue_free()
	return info

func get_maps_for_chapter(chapter: int) -> Array[String]:
	"""Get all map IDs for a specific chapter"""
	var chapter_maps: Array[String] = []
	
	for map_id in battle_maps.keys():
		var info = get_map_info(map_id)
		if info.get("chapter", 0) == chapter:
			chapter_maps.append(map_id)
	
	return chapter_maps

# ============================================================================
# SIMPLIFIED API FOR ARC SYSTEM
# ============================================================================
func get_map_for_arc_step(map_id: String) -> PackedScene:
	"""Get a map scene for use in arc step"""
	return load_map_scene(map_id)

# ============================================================================
# DEBUG
# ============================================================================
func debug_registry():
	"""Print registry state"""
	print("=== MAP REGISTRY ===")
	print("Total maps: %d" % battle_maps.size())
	for map_id in battle_maps.keys():
		print("  %s: %s" % [map_id, battle_maps[map_id]])
	print("====================")
