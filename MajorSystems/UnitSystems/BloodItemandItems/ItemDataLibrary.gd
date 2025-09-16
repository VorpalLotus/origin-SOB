# res://Scripts/Systems/ItemDataLibrary.gd
# === SYSTEM: ItemDataLibrary.gd ===
# === Purpose ===
# Simple registry for ItemData templates (accessories). Loads from files and provides lookup by ID.
#
# === This system ONLY does: ===
# - Load ItemData templates from resource directories
# - Provide lookup by ID
# - Basic validation
#
# === This system NEVER does: ===
# - Search or filtering (other systems can iterate get_all_items())
# - Store ownership or equipped state
# - Handle equipment logic
# - Stat calculations

extends RefCounted
class_name ItemDataLibrary

# ============================================================================  
# SIGNALS
# ============================================================================  
signal library_loaded()

# ============================================================================  
# LIBRARY DATA
# ============================================================================  
var _items: Dictionary = {}  # item_id -> ItemData
var _loaded: bool = false

# ============================================================================  
# LIBRARY PATHS
# ============================================================================  
const ITEM_DIRECTORIES = [
	"res://Data/Accessories/Rings/",
	"res://Data/Accessories/Trinkets/",
	"res://Data/Accessories/Charms/",
	"res://Data/Accessories/Misc/"
]

# ============================================================================  
# CORE API
# ============================================================================  
func load_all() -> bool:
	"""Load all ItemData templates"""
	print("💍 ItemDataLibrary: Loading accessories...")
	_items.clear()
	_loaded = false
	
	var total_loaded = 0
	
	for directory in ITEM_DIRECTORIES:
		total_loaded += _load_from_directory(directory)
	
	# Accessories are optional, so 0 items is okay
	_loaded = true
	print("✅ ItemDataLibrary: Loaded %d accessories" % total_loaded)
	library_loaded.emit()
	return true

func get_item(item_id: String) -> ItemData:
	"""Get item template by ID"""
	if not _loaded:
		print("⚠️ ItemDataLibrary: Not loaded yet")
		return null
	
	return _items.get(item_id, null)

func has_item(item_id: String) -> bool:
	"""Check if item exists"""
	return _loaded and _items.has(item_id)

func get_all_items() -> Array[ItemData]:
	"""Get all loaded items"""
	if not _loaded:
		return []
	
	var items: Array[ItemData] = []
	items.assign(_items.values())
	return items

func get_item_count() -> int:
	"""Get total number of items"""
	return _items.size()

func is_loaded() -> bool:
	"""Check if library is loaded"""
	return _loaded

# ============================================================================  
# INTERNAL LOADING
# ============================================================================  
func _load_from_directory(directory: String) -> int:
	"""Load all .tres files from directory"""
	if not DirAccess.dir_exists_absolute(directory):
		return 0
	
	var dir = DirAccess.open(directory)
	if not dir:
		return 0
	
	var loaded_count = 0
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		if file_name.ends_with(".tres") or file_name.ends_with(".res"):
			var full_path = directory + file_name
			if _load_item_file(full_path):
				loaded_count += 1
		
		file_name = dir.get_next()
	
	return loaded_count

func _load_item_file(path: String) -> bool:
	"""Load single item file"""
	if not ResourceLoader.exists(path):
		return false
	
	var resource = load(path)
	if not resource or not resource is ItemData:
		print("⚠️ ItemDataLibrary: Invalid resource: %s" % path)
		return false
	
	var item = resource as ItemData
	
	# Basic validation
	if item.item_id == "" or item.name == "":
		print("⚠️ ItemDataLibrary: Invalid item data: %s" % path)
		return false
	
	# Check for duplicates
	if _items.has(item.item_id):
		print("⚠️ ItemDataLibrary: Duplicate item_id '%s': %s" % [item.item_id, path])
		return false
	
	_items[item.item_id] = item
	return true
