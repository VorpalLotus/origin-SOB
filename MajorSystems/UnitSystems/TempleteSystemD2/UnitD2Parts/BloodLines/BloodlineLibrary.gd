# res://Scripts/Systems/BloodlineLibrary.gd
# === SYSTEM: BloodlineLibrary.gd ===
# === Purpose ===
# Simple registry for BloodlineData templates. Loads from files and provides lookup by ID.
#
# === This system ONLY does: ===
# - Load BloodlineData templates from resource directories
# - Provide lookup by ID and NAME
# - Basic validation
#
# === This system NEVER does: ===
# - Search or filtering (other systems can iterate get_all_bloodlines())
# - Ability management (AbilitySystem can read bloodline.shared_abilities)
# - Scion evolution logic

extends RefCounted
class_name BloodlineLibrary

# ============================================================================  
# SIGNALS
# ============================================================================  
signal library_loaded()

# ============================================================================  
# LIBRARY DATA
# ============================================================================  
var _bloodlines: Dictionary = {}  # bloodline_id -> BloodlineData
var _bloodlines_by_name: Dictionary = {}  # name -> BloodlineData
var _loaded: bool = false

# ============================================================================  
# LIBRARY PATHS
# ============================================================================  
const BLOODLINE_DIRECTORIES = [
	"res://MajorSystems/UnitSystems/TempleteSystemD2/UnitD2Parts/BloodLines/Bloodlinesforgame/"
]


# ============================================================================  
# CORE API
# ============================================================================  
func load_all() -> bool:
	"""Load all BloodlineData templates"""
	print("🩸 BloodlineLibrary: Loading bloodlines...")
	_bloodlines.clear()
	_bloodlines_by_name.clear()
	_loaded = false
	
	var total_loaded = 0
	
	for directory in BLOODLINE_DIRECTORIES:
		total_loaded += _load_from_directory(directory)
	
	if total_loaded == 0:
		print("❌ BloodlineLibrary: No bloodlines loaded")
		return false
	
	_build_name_lookup()
	_loaded = true
	print("✅ BloodlineLibrary: Loaded %d bloodlines" % total_loaded)
	library_loaded.emit()
	return true

func get_bloodline(bloodline_id: String) -> BloodlineData:
	"""Get bloodline template by ID"""
	if not _loaded:
		print("⚠️ BloodlineLibrary: Not loaded yet")
		return null
	
	return _bloodlines.get(bloodline_id, null)

func has_bloodline(bloodline_id: String) -> bool:
	"""Check if bloodline exists"""
	return _loaded and _bloodlines.has(bloodline_id)

func get_all_bloodlines() -> Array[BloodlineData]:
	"""Get all loaded bloodlines"""
	if not _loaded:
		return []
	
	var bloodlines: Array[BloodlineData] = []
	bloodlines.assign(_bloodlines.values())
	return bloodlines

func get_bloodline_count() -> int:
	"""Get total number of bloodlines"""
	return _bloodlines.size()

func is_loaded() -> bool:
	"""Check if library is loaded"""
	return _loaded

# ============================================================================  
# NEW: NAME MAPPING METHODS
# ============================================================================  
func get_bloodline_by_name(bloodline_name: String) -> BloodlineData:
	"""Get bloodline template by display name"""
	if not _loaded:
		print("⚠️ BloodlineLibrary: Not loaded yet")
		return null
	
	return _bloodlines_by_name.get(bloodline_name, null)

func get_bloodline_id_from_name(bloodline_name: String) -> String:
	"""Convert bloodline display name to ID"""
	var bloodline = get_bloodline_by_name(bloodline_name)
	return bloodline.bloodline_id if bloodline else ""

func get_all_bloodline_names() -> Array[String]:
	"""Get array of all bloodline display names"""
	if not _loaded:
		return []
	
	var names = _bloodlines_by_name.keys()
	names.sort()
	return names

func get_all_bloodlines_map() -> Dictionary:
	"""Get dictionary of all bloodlines: {bloodline_id: BloodlineData}"""
	if not _loaded:
		return {}
	
	return _bloodlines.duplicate()

func get_all_bloodline_ids() -> Array[String]:
	"""Get array of all bloodline IDs"""
	if not _loaded:
		return []
	
	var ids = _bloodlines.keys()
	ids.sort()
	return ids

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
			if _load_bloodline_file(full_path):
				loaded_count += 1
		
		file_name = dir.get_next()
	
	return loaded_count

func _load_bloodline_file(path: String) -> bool:
	"""Load single bloodline file"""
	if not ResourceLoader.exists(path):
		return false
	
	var resource = load(path)
	if not resource or not resource is BloodlineData:
		print("⚠️ BloodlineLibrary: Invalid resource: %s" % path)
		return false
	
	var bloodline = resource as BloodlineData
	
	# Basic validation
	if bloodline.bloodline_id == "" or bloodline.name == "":
		print("⚠️ BloodlineLibrary: Invalid bloodline data: %s" % path)
		return false
	
	# Check for duplicates
	if _bloodlines.has(bloodline.bloodline_id):
		print("⚠️ BloodlineLibrary: Duplicate bloodline_id '%s': %s" % [bloodline.bloodline_id, path])
		return false
	
	_bloodlines[bloodline.bloodline_id] = bloodline
	return true

func _build_name_lookup() -> void:
	"""Build name -> BloodlineData lookup table"""
	_bloodlines_by_name.clear()
	
	for bloodline_id in _bloodlines.keys():
		var bloodline = _bloodlines[bloodline_id] as BloodlineData
		if bloodline and not bloodline.name.is_empty():
			if _bloodlines_by_name.has(bloodline.name):
				var existing = _bloodlines_by_name[bloodline.name] as BloodlineData
				print("⚠️ BloodlineLibrary: Duplicate bloodline name '%s' (IDs: %s, %s)" % [
					bloodline.name, 
					existing.bloodline_id,
					bloodline_id
				])
			else:
				_bloodlines_by_name[bloodline.name] = bloodline
