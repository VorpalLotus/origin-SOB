# BattleSystemCoordinator.gd - Unified System Connection Manager (Sequential) - FIXED
extends Node
class_name DeploymentSystemCoordinator

signal all_systems_initialized()
signal system_initialization_failed(reason: String)

@export var timeout_seconds: float = 10.0

# System references - UPDATED FOR UNIFIED ARCHITECTURE + PlayerDataLoader
@export var deployment_system: DeploymentSystem  # MOVED TO FIRST
@export var zone_to_tile_translator: ZoneToTileTranslator
@export var player_data_loader: PlayerDataLoader  # NEW: Player unit loading
@export var enemy_spawner: EnemySpawner
@export var unified_visual_spawner: UnifiedVisualSpawner


# System tracking
var required_systems: Dictionary = {}
var initialized_systems: Dictionary = {}
var is_coordinating: bool = false
var timeout_timer: Timer

# --- SEQUENTIAL INITIALIZATION - CORRECTED ORDER ---
# The order in which systems will be initialized. Each system must finish before
# the next one begins.
var initialization_order: Array[String] = [
	"deployment_system",          # FIRST - User interaction, creates zone_assignments
	"zone_to_tile_translator",    # Transfers zone tiles to TileManager
	"player_data_loader",         # NEW - Loads player units from deployment assignments
	"enemy_spawner",              # Registers enemy units to BattleRegistry
	"unified_visual_spawner",     # Creates visual nodes for ALL units
]
var current_initialization_index: int = -1
# --------------------------------------------------

func _ready() -> void:
	print("🎯 SystemCoordinator: Starting up (Unified Sequential Architecture + PlayerDataLoader)...")
	
	# Create timeout timer
	timeout_timer = Timer.new()
	timeout_timer.wait_time = timeout_seconds
	timeout_timer.one_shot = true
	timeout_timer.timeout.connect(_on_timeout)
	add_child(timeout_timer)
	
	# Auto-discover systems and connect to their initialized signals
	_setup_system_connections()
	
	print("✅ SystemCoordinator: Ready - tracking %d systems" % required_systems.size())

func _setup_system_connections() -> void:
	"""Connect to all system initialized signals"""
	
	# Connect to DeploymentSystem (FIRST - user interaction)
	if deployment_system and deployment_system.has_signal("initialized"):
		deployment_system.initialized.connect(_on_system_initialized.bind("deployment_system"))
		required_systems["deployment_system"] = deployment_system
		print("🔗 Connected to DeploymentSystem")
	else:
		print("❌ DeploymentSystem not assigned or missing 'initialized' signal")
	
	# Connect to ZoneToTileTranslator
	if zone_to_tile_translator and zone_to_tile_translator.has_signal("initialized"):
		zone_to_tile_translator.initialized.connect(_on_system_initialized.bind("zone_to_tile_translator"))
		required_systems["zone_to_tile_translator"] = zone_to_tile_translator
		print("🔗 Connected to ZoneToTileTranslator")
	else:
		print("❌ ZoneToTileTranslator not assigned or missing 'initialized' signal")
		
	# Connect to PlayerDataLoader (NEW)
	if player_data_loader and player_data_loader.has_signal("initialized"):
		player_data_loader.initialized.connect(_on_system_initialized.bind("player_data_loader"))
		required_systems["player_data_loader"] = player_data_loader
		print("🔗 Connected to PlayerDataLoader")
	else:
		print("❌ PlayerDataLoader not assigned or missing 'initialized' signal")
		
	# Connect to EnemySpawner (data spawning only)
	if enemy_spawner and enemy_spawner.has_signal("initialized"):
		enemy_spawner.initialized.connect(_on_system_initialized.bind("enemy_spawner"))
		required_systems["enemy_spawner"] = enemy_spawner
		print("🔗 Connected to EnemySpawner")
	else:
		print("❌ EnemySpawner not assigned or missing 'initialized' signal")

	# Connect to UnifiedVisualSpawner
	if unified_visual_spawner and unified_visual_spawner.has_signal("initialized"):
		unified_visual_spawner.initialized.connect(_on_system_initialized.bind("unified_visual_spawner"))
		required_systems["unified_visual_spawner"] = unified_visual_spawner
		print("🔗 Connected to UnifiedVisualSpawner")
	else:
		print("❌ UnifiedVisualSpawner not assigned or missing 'initialized' signal")
		



func start_coordination() -> void:
	"""Start coordinating system initialization in a specific sequence."""
	if is_coordinating:
		return
	
	is_coordinating = true
	initialized_systems.clear()
	current_initialization_index = -1
	
	print("⏳ SystemCoordinator: Starting SEQUENTIAL coordination for %d systems..." % required_systems.size())
	print("📋 Initialization order: %s" % str(initialization_order))
	
	# Start timeout
	timeout_timer.start()
	
	# Trigger the first system in the sequence
	_trigger_next_system()

func _trigger_next_system() -> void:
	"""Finds the next required system in the sequence and triggers its initialization."""
	if not is_coordinating:
		return

	current_initialization_index += 1
	
	# Find the next valid system to initialize from our ordered list
	while current_initialization_index < initialization_order.size():
		var system_name = initialization_order[current_initialization_index]
		if required_systems.has(system_name):
			# Found the next required system, trigger it
			var system = required_systems[system_name]
			print("🚀 Triggering [%d/%d]: %s" % [initialized_systems.size() + 1, required_systems.size(), system_name])
			
			if system.has_method("initialize_for_combat"):
				system.initialize_for_combat()
			elif system.has_method("initialize"):
				system.initialize()
			else:
				print("⚠️ %s has no initialize method - assuming instantly initialized" % system_name)
				_on_system_initialized(system_name)
			return # Exit the function and wait for the 'initialized' signal
		else:
			# This system is not required, skip to the next one
			print("⚫ Skipping optional/missing system in sequence: %s" % system_name)
			current_initialization_index += 1
			
	# If we fall through the loop, it means we've triggered all required systems.
	# The final check for completion will happen in _on_system_initialized.
	pass

func _on_system_initialized(system_name: String) -> void:
	"""A system reported it's initialized. Triggers the next system in the sequence."""
	if not is_coordinating:
		return
	
	# Verify this is the system we were waiting for to maintain strict order
	var expected_system = initialization_order[current_initialization_index]
	if system_name != expected_system:
		print("⚠️ SystemCoordinator: Received out-of-order signal from '%s'. Expected '%s'. Ignoring." % [system_name, expected_system])
		return

	if system_name in required_systems and not initialized_systems.has(system_name):
		initialized_systems[system_name] = true
		print("✅ System Initialized [%d/%d]: %s" % [initialized_systems.size(), required_systems.size(), system_name])
		
		# Check if all required systems are now initialized
		if initialized_systems.size() >= required_systems.size():
			_complete_coordination(true)
		else:
			# Kick off the next system in the chain
			_trigger_next_system()
	else:
		print("⚠️ SystemCoordinator: Received signal from unknown or duplicate system '%s'" % system_name)

func _complete_coordination(success: bool) -> void:
	"""Complete the coordination process"""
	if not is_coordinating:
		return
	
	is_coordinating = false
	timeout_timer.stop()
	
	if success:
		print("🚀 SystemCoordinator: All systems initialized successfully!")
		print("📊 Final initialization order: %s" % str(initialized_systems.keys()))
		all_systems_initialized.emit()
	else:
		print("❌ SystemCoordinator: System coordination failed")
		var missing = []
		for system_name_ordered in initialization_order:
			if required_systems.has(system_name_ordered) and not initialized_systems.has(system_name_ordered):
				missing.append(system_name_ordered)
		system_initialization_failed.emit("Failed or timed out. Missing systems: %s" % str(missing))

func _on_timeout() -> void:
	"""Coordination timed out"""
	print("⏰ SystemCoordinator: Coordination timed out!")
	var last_triggered_system = "None"
	if current_initialization_index >= 0 and current_initialization_index < initialization_order.size():
		last_triggered_system = initialization_order[current_initialization_index]
	print("   - Failed while waiting for: %s" % last_triggered_system)
	_complete_coordination(false)

# ============================================================================
# CONFIGURATION
# ============================================================================
func add_system(system_name: String, system_node: Node) -> void:
	"""Add a system to coordinate"""
	if system_node and system_node.has_signal("initialized"):
		if not required_systems.has(system_name):
			system_node.initialized.connect(_on_system_initialized.bind(system_name))
			required_systems[system_name] = system_node
			print("➕ SystemCoordinator: Added system: %s" % system_name)
	else:
		print("❌ SystemCoordinator: Cannot add system %s - no 'initialized' signal" % system_name)

func remove_system(system_name: String) -> void:
	"""Remove a system from coordination"""
	if system_name in required_systems:
		var system = required_systems[system_name]
		if system.initialized.is_connected(_on_system_initialized):
			system.initialized.disconnect(_on_system_initialized)
		required_systems.erase(system_name)
		print("➖ SystemCoordinator: Removed system: %s" % system_name)

func set_timeout(seconds: float) -> void:
	"""Set coordination timeout"""
	timeout_seconds = seconds
	if timeout_timer:
		timeout_timer.wait_time = timeout_seconds

# ============================================================================
# STATUS & DEBUGGING
# ============================================================================
func get_coordination_status() -> Dictionary:
	"""Get current coordination status"""
	var missing_systems = []
	for system_name in required_systems.keys():
		if not initialized_systems.get(system_name, false):
			missing_systems.append(system_name)
	
	var waiting_for = "N/A"
	if is_coordinating and current_initialization_index >= 0 and current_initialization_index < initialization_order.size():
		waiting_for = initialization_order[current_initialization_index]
	
	return {
		"is_coordinating": is_coordinating,
		"coordination_type": "sequential",
		"initialized_systems": initialized_systems.keys(),
		"missing_systems": missing_systems,
		"waiting_for_system": waiting_for,
		"timeout_remaining": timeout_timer.time_left if timeout_timer else 0.0,
		"total_systems": required_systems.size(),
		"architecture": "unified_visual_spawning_with_player_loader",
		"initialization_order": initialization_order
	}

func debug_status() -> void:
	"""Debug current status"""
	print("=== SYSTEM COORDINATOR DEBUG (UNIFIED SEQUENTIAL + PlayerDataLoader) ===")
	print("Architecture: Unified Visual Spawning with PlayerDataLoader")
	print("Coordination Type: Sequential")
	print("Coordinating: %s" % is_coordinating)
	
	if is_coordinating:
		var waiting_for = "N/A"
		if current_initialization_index >= 0 and current_initialization_index < initialization_order.size():
			waiting_for = initialization_order[current_initialization_index]
		print("Currently waiting for: %s" % waiting_for)
		print("Progress: [%d/%d] systems initialized" % [initialized_systems.size(), required_systems.size()])

	print("Initialization Order: %s" % str(initialization_order))
	print("Initialized systems (%d): %s" % [initialized_systems.size(), str(initialized_systems.keys())])
	print("Required systems (%d): %s" % [required_systems.size(), str(required_systems.keys())])
	
	var missing = []
	for system_name in required_systems.keys():
		if not initialized_systems.get(system_name, false):
			missing.append(system_name)
	print("Missing systems: %s" % str(missing))
	print("Timeout remaining: %.1fs" % (timeout_timer.time_left if timeout_timer else 0.0))
	
	# System assignment check
	print("\n--- SYSTEM ASSIGNMENT CHECK ---")
	for system_name in initialization_order:
		var assigned = "✅" if required_systems.has(system_name) else "❌"
		var initialized = "✅" if initialized_systems.has(system_name) else "⏳"
		print("%s %s %s: %s" % [assigned, initialized, system_name, "assigned" if required_systems.has(system_name) else "NOT ASSIGNED"])
	
	print("===============================================================")

# ============================================================================
# SPECIAL HANDLING METHODS
# ============================================================================
func force_skip_system(system_name: String) -> void:
	"""Force skip a system (for debugging/testing)"""
	if system_name in required_systems and not initialized_systems.has(system_name):
		print("🔧 SystemCoordinator: Force skipping system: %s" % system_name)
		_on_system_initialized(system_name)

func get_system_by_name(system_name: String) -> Node:
	"""Get system node by name"""
	return required_systems.get(system_name, null)

func is_system_initialized(system_name: String) -> bool:
	"""Check if specific system is initialized"""
	return initialized_systems.has(system_name)

func get_next_system_to_initialize() -> String:
	"""Get the next system that needs to be initialized"""
	if not is_coordinating:
		return ""
	
	if current_initialization_index >= 0 and current_initialization_index < initialization_order.size():
		return initialization_order[current_initialization_index]
	
	return ""

# ============================================================================
# ARCHITECTURE INFO
# ============================================================================
func get_architecture_info() -> Dictionary:
	"""Get information about the coordinator architecture"""
	return {
		"architecture_type": "unified_sequential_with_player_loader",
		"coordination_style": "sequential_strict_order",
		"key_features": [
			"Sequential system initialization",
			"PlayerDataLoader integration", 
			"Deployment-first ordering",
			"Data persistence in TileManager + BattleRegistry",
			"Unified visual spawning"
		],
		"system_flow": [
			"1. DeploymentSystem - User interaction, zone assignments",
			"2. ZoneToTileTranslator - Zone tiles to TileManager",
			"3. PlayerDataLoader - Player units to BattleRegistry", 
			"4. EnemySpawner - Enemy units to BattleRegistry",
			"5. UnifiedVisualSpawner - Visual nodes for all units",
		],
		"data_stores": {
			"BattleRegistry": "GameUnitState objects for all units",
			"TileManager": "Unit positions and tile occupancy",
			"cleanup_after_coordination": "DeploymentSystem, spawn points, UI elements"
		}
	}
