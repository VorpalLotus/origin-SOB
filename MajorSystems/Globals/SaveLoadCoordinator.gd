# ============================================================================
# MINIMAL SAVE/LOAD COORDINATOR
# ============================================================================
# @role         Save/Load Coordination
# @purpose      Coordinate saving/loading across systems - minimal version
# @singleton    true (autoloaded)
# @scope        Cross-system save coordination only
# @depends_on   Your game systems that have save data

extends Node

# ============================================================================
# BASIC CONFIGURATION
# ============================================================================
@export_group("Save Configuration")
@export var save_directory: String = "user://saves/"
@export var autosave_interval: float = 300.0  # 5 minutes (0 = disabled)
@export var max_autosaves: int = 3

# ============================================================================
# SYSTEM REFERENCES - Add/remove based on your actual systems
# ============================================================================
var global_game_state: Node = null     # Your main game data
var army_manager: Node = null          # If you have army/unit management
var inventory_manager: Node = null     # If you have inventory
var settings: Node = null              # Game settings

# Add more system references as needed for your game

# ============================================================================
# SAVE STATE
# ============================================================================
var save_in_progress: bool = false
var last_save_timestamp: float = 0.0

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("💾 SaveLoadCoordinator: Starting minimal save system...")
	await get_tree().process_frame
	_connect_systems()
	_setup_autosave()
	print("✅ SaveLoadCoordinator: Ready")

func _connect_systems():
	"""Connect to your actual game systems"""
	# Update these paths to match your actual autoload names
	global_game_state = get_node_or_null("/root/GlobalGameState")
	army_manager = get_node_or_null("/root/ArmyManager")
	inventory_manager = get_node_or_null("/root/InventoryManager")
	settings = get_node_or_null("/root/Settings")
	
	# Validate critical systems
	if not global_game_state:
		push_warning("⚠️ SaveLoadCoordinator: No GlobalGameState found")
	
	var connected_systems = 0
	for system in [global_game_state, army_manager, inventory_manager, settings]:
		if system:
			connected_systems += 1
	
	print("📋 SaveLoadCoordinator: Connected to %d systems" % connected_systems)

func _setup_autosave():
	"""Setup automatic saving if enabled"""
	if autosave_interval > 0:
		var timer = Timer.new()
		timer.wait_time = autosave_interval
		timer.timeout.connect(_on_autosave_timer)
		timer.autostart = true
		add_child(timer)
		print("⏰ SaveLoadCoordinator: Autosave every %.1f seconds" % autosave_interval)

# ============================================================================
# CORE SAVE/LOAD OPERATIONS
# ============================================================================
func save_game(save_name: String) -> bool:
	"""Save complete game state"""
	if save_in_progress:
		print("⚠️ SaveLoadCoordinator: Save already in progress")
		return false
	
	save_in_progress = true
	print("💾 SaveLoadCoordinator: Saving game - %s" % save_name)
	
	# Gather data from all systems
	var save_data = {
		"version": "1.0",
		"timestamp": Time.get_unix_time_from_system(),
		"save_name": save_name,
		
		# Add data from each system that has save data
		"game_state": _get_game_state_data(),
		"army": _get_army_data(),
		"inventory": _get_inventory_data(),
		"settings": _get_settings_data(),
	}
	
	# Save to file
	var success = _write_save_file(save_name, save_data)
	
	if success:
		last_save_timestamp = Time.get_unix_time_from_system()
		print("✅ SaveLoadCoordinator: Save successful - %s" % save_name)
		# Emit signal if you have EventBus
		if has_node("/root/EventBus"):
			get_node("/root/EventBus").game_saved.emit(save_name)
	else:
		print("❌ SaveLoadCoordinator: Save failed - %s" % save_name)
	
	save_in_progress = false
	return success

func load_game(save_name: String) -> bool:
	"""Load complete game state"""
	print("📥 SaveLoadCoordinator: Loading game - %s" % save_name)
	
	# Read save file
	var save_data = _read_save_file(save_name)
	if not save_data:
		print("❌ SaveLoadCoordinator: Could not read save file")
		return false
	
	# Load data to each system
	var success = true
	success = _load_game_state_data(save_data.get("game_state", {})) and success
	success = _load_army_data(save_data.get("army", {})) and success
	success = _load_inventory_data(save_data.get("inventory", {})) and success
	success = _load_settings_data(save_data.get("settings", {})) and success
	
	if success:
		print("✅ SaveLoadCoordinator: Load successful - %s" % save_name)
		# Emit signal if you have EventBus
		if has_node("/root/EventBus"):
			get_node("/root/EventBus").game_loaded.emit(save_name)
	else:
		print("❌ SaveLoadCoordinator: Load completed with errors")
	
	return success

func autosave(suffix: String = "") -> bool:
	"""Perform automatic save with timestamp"""
	var save_name = "autosave"
	if not suffix.is_empty():
		save_name += "_" + suffix
	
	var timestamp = Time.get_datetime_string_from_system().replace(":", "-").replace(" ", "_")
	save_name += "_" + timestamp
	
	print("🔄 SaveLoadCoordinator: Autosaving...")
	var success = save_game(save_name)
	
	if success:
		_cleanup_old_autosaves()
	
	return success

# ============================================================================
# SYSTEM DATA AGGREGATION - Customize for your systems
# ============================================================================
func _get_game_state_data() -> Dictionary:
	"""Get main game state data"""
	if global_game_state and global_game_state.has_method("get_save_data"):
		return global_game_state.get_save_data()
	return {}

func _get_army_data() -> Dictionary:
	"""Get army/unit data - remove if you don't have this"""
	if army_manager and army_manager.has_method("get_save_data"):
		return army_manager.get_save_data()
	return {}

func _get_inventory_data() -> Dictionary:
	"""Get inventory data - remove if you don't have this"""
	if inventory_manager and inventory_manager.has_method("get_save_data"):
		return inventory_manager.get_save_data()
	return {}

func _get_settings_data() -> Dictionary:
	"""Get settings data"""
	if settings and settings.has_method("get_save_data"):
		return settings.get_save_data()
	return {}

func _load_game_state_data(data: Dictionary) -> bool:
	"""Load main game state data"""
	if global_game_state and global_game_state.has_method("load_save_data"):
		global_game_state.load_save_data(data)
		return true
	return data.is_empty()  # True if no data to load

func _load_army_data(data: Dictionary) -> bool:
	"""Load army data - remove if you don't have this"""
	if army_manager and army_manager.has_method("load_save_data"):
		army_manager.load_save_data(data)
		return true
	return data.is_empty()

func _load_inventory_data(data: Dictionary) -> bool:
	"""Load inventory data - remove if you don't have this"""
	if inventory_manager and inventory_manager.has_method("load_save_data"):
		inventory_manager.load_save_data(data)
		return true
	return data.is_empty()

func _load_settings_data(data: Dictionary) -> bool:
	"""Load settings data"""
	if settings and settings.has_method("load_save_data"):
		settings.load_save_data(data)
		return true
	return data.is_empty()

# ============================================================================
# FILE OPERATIONS
# ============================================================================
func _write_save_file(save_name: String, data: Dictionary) -> bool:
	"""Write save data to JSON file"""
	if not DirAccess.dir_exists_absolute(save_directory):
		DirAccess.make_dir_recursive_absolute(save_directory)
	
	var file_path = save_directory + save_name + ".json"
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	
	if not file:
		print("❌ SaveLoadCoordinator: Could not create save file - %s" % file_path)
		return false
	
	var json_string = JSON.stringify(data, "\t")
	file.store_string(json_string)
	file.close()
	return true

func _read_save_file(save_name: String) -> Dictionary:
	"""Read save data from JSON file"""
	var file_path = save_directory + save_name + ".json"
	
	if not FileAccess.file_exists(file_path):
		print("❌ SaveLoadCoordinator: Save file not found - %s" % file_path)
		return {}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		print("❌ SaveLoadCoordinator: Could not open save file - %s" % file_path)
		return {}
	
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var parse_result = json.parse(json_string)
	
	if parse_result != OK:
		print("❌ SaveLoadCoordinator: Could not parse save file - %s" % file_path)
		return {}
	
	return json.data

# ============================================================================
# SAVE FILE MANAGEMENT
# ============================================================================
func get_available_saves() -> Array[Dictionary]:
	"""Get list of available save files"""
	var saves: Array[Dictionary] = []
	
	if not DirAccess.dir_exists_absolute(save_directory):
		return saves
	
	var dir = DirAccess.open(save_directory)
	if not dir:
		return saves
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		if file_name.ends_with(".json"):
			var save_name = file_name.get_basename()
			var file_path = save_directory + file_name
			
			saves.append({
				"name": save_name,
				"timestamp": FileAccess.get_modified_time(file_path),
				"is_autosave": save_name.begins_with("autosave")
			})
		
		file_name = dir.get_next()
	
	# Sort by timestamp (newest first)
	saves.sort_custom(func(a, b): return a.timestamp > b.timestamp)
	return saves

func delete_save(save_name: String) -> bool:
	"""Delete a save file"""
	var file_path = save_directory + save_name + ".json"
	
	if not FileAccess.file_exists(file_path):
		print("⚠️ SaveLoadCoordinator: Save file not found - %s" % save_name)
		return false
	
	var dir = DirAccess.open(save_directory)
	if dir and dir.remove(save_name + ".json") == OK:
		print("🗑️ SaveLoadCoordinator: Deleted save - %s" % save_name)
		return true
	
	return false

func _cleanup_old_autosaves():
	"""Remove old autosave files"""
	var saves = get_available_saves()
	var autosaves = saves.filter(func(save): return save.is_autosave)
	
	if autosaves.size() > max_autosaves:
		for i in range(max_autosaves, autosaves.size()):
			delete_save(autosaves[i].name)

# ============================================================================
# EVENT HANDLERS
# ============================================================================
func _on_autosave_timer():
	"""Handle autosave timer"""
	autosave("timer")

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================
func get_save_info() -> Dictionary:
	"""Get basic save system info"""
	return {
		"last_save": last_save_timestamp,
		"save_in_progress": save_in_progress,
		"available_saves": get_available_saves().size(),
		"autosave_enabled": autosave_interval > 0
	}

func quick_save() -> bool:
	"""Quick save with default name"""
	var save_name = "quicksave_" + Time.get_datetime_string_from_system().replace(":", "-").replace(" ", "_")
	return save_game(save_name)

# ============================================================================
# EXAMPLE: How to add new systems
# ============================================================================
# To add a new system (e.g., QuestManager):
# 1. Add reference: var quest_manager: Node = null
# 2. Connect in _connect_systems(): quest_manager = get_node_or_null("/root/QuestManager")  
# 3. Add to save_data: "quests": _get_quest_data(),
# 4. Add aggregation: func _get_quest_data() -> Dictionary: ...
# 5. Add loading: success = _load_quest_data(save_data.get("quests", {})) and success
# 6. Add load function: func _load_quest_data(data: Dictionary) -> bool: ...
