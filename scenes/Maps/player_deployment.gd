# PlayerDataLoader.gd - CLEAN DATA COPIER (FIXED)
# RESPONSIBILITIES: 
# 1. Copy GameUnitStates from ArmyManager to BattleRegistry
# That's it. No tile management, no footprints, just pure data copying.

extends Node
class_name PlayerDataLoader

# ============================================================================
# SIGNALS - SystemCoordinator Integration
# ============================================================================
signal initialized()

# ============================================================================
# DEPENDENCIES
# ============================================================================
var army_manager: ArmyManager
var battle_registry: BattleRegistry
var deployment_system: DeploymentSystem

# ============================================================================
# STATE
# ============================================================================
var is_initialized: bool = false

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	print("📋 PlayerDataLoader: Starting simple data copier...")
	_setup_dependencies()

func _setup_dependencies() -> void:
	"""Find required systems"""
	army_manager = ArmyManager
	battle_registry = _find_battle_registry()
	deployment_system = _find_deployment_system()
	
	if not army_manager:
		push_error("❌ PlayerDataLoader: ArmyManager not found")
	elif not battle_registry:
		push_error("❌ PlayerDataLoader: BattleRegistry not found") 
	elif not deployment_system:
		push_error("❌ PlayerDataLoader: DeploymentSystem not found")
	else:
		print("✅ PlayerDataLoader: Dependencies found")

func _find_battle_registry() -> BattleRegistry:
	"""Find BattleRegistry"""
	var registry = get_node_or_null("/root/BattleRegistry")
	if registry:
		return registry
	return _search_for_type(get_tree().current_scene, "BattleRegistry")

func _find_deployment_system() -> DeploymentSystem:
	"""Find DeploymentSystem"""
	return _search_for_type(get_tree().current_scene, "DeploymentSystem")

func _search_for_type(node: Node, type_name: String) -> Node:
	"""Find node by class name"""
	if node.get_script() and node.get_script().get_global_name() == type_name:
		return node
	
	for child in node.get_children():
		var result = _search_for_type(child, type_name)
		if result:
			return result
	return null

# ============================================================================
# SYSTEMCOORDINATOR INTERFACE
# ============================================================================
func initialize_for_combat() -> void:
	"""Called by SystemCoordinator - copy data only"""
	if is_initialized:
		print("⚠️ PlayerDataLoader: Already initialized")
		initialized.emit()
		return
	
	print("🚀 PlayerDataLoader: Copying player data for combat...")
	
	# Get deployed unit IDs from DeploymentSystem
	var unit_ids = _get_deployed_unit_ids()
	
	if unit_ids.is_empty():
		print("⚠️ PlayerDataLoader: No deployed units found")
		initialized.emit()
		return
	
	# Copy each unit: ArmyManager → BattleRegistry ONLY
	var copied_count = 0
	for unit_id in unit_ids:
		if _copy_unit_data(unit_id):
			copied_count += 1
	
	print("✅ PlayerDataLoader: Copied %d units (data only)" % copied_count)
	
	is_initialized = true
	initialized.emit()

# ============================================================================
# CORE FUNCTIONALITY - DATA COPYING ONLY
# ============================================================================
func _get_deployed_unit_ids() -> Array[String]:
	"""Get list of deployed unit IDs from DeploymentSystem"""
	if not deployment_system:
		return []
	
	# Get deployment status which contains assignments
	var status = deployment_system.get_deployment_status()
	var assignments = status.get("assignments", {})
	
	# Extract unit IDs from zone assignments (zone_id -> unit_id)
	var unit_ids: Array[String] = []
	for zone_id in assignments:
		var unit_id = assignments[zone_id]
		if unit_id is String and not unit_id.is_empty():
			unit_ids.append(unit_id)
	
	print("📋 PlayerDataLoader: Found %d deployed units: %s" % [unit_ids.size(), unit_ids])
	return unit_ids

func _copy_unit_data(unit_id: String) -> bool:
	"""Copy unit data: ArmyManager → BattleRegistry ONLY"""
	# Get GameUnitState from ArmyManager
	var army_unit_state = army_manager.get_unit_state(unit_id)
	if not army_unit_state:
		print("❌ PlayerDataLoader: Unit %s not found in ArmyManager" % unit_id)
		return false
	
	# Create battle copy to avoid modifying army data
	var battle_unit_state = _create_battle_copy(army_unit_state, unit_id)
	if not battle_unit_state:
		print("❌ PlayerDataLoader: Failed to create battle copy for %s" % unit_id)
		return false
	
	# Register battle copy with BattleRegistry ONLY
	battle_registry.register_player_unit(unit_id, battle_unit_state)
	
	print("✅ PlayerDataLoader: Copied %s data (Army → Battle)" % unit_id)
	return true

func _create_battle_copy(original_state: GameUnitState, unit_id: String) -> GameUnitState:
	print("  🔧 Manual deep copy for %s" % unit_id)

	# Create empty container without auto-creating components
	var battle_copy := GameUnitState.new(unit_id, true)  # skip_create = true

	# Deep-copy each component
	var original_components := original_state.get_all_components()
	var copied_components := {}
	for component_type in original_components:
		var original_component = original_components[component_type]
		if original_component != null:
			copied_components[component_type] = _manual_copy_component(original_component)

	# Install all copied components at once
	battle_copy.set_all_components(copied_components)
	return battle_copy


func _manual_copy_component(original_component):
	"""Manual component copying - deep copy all properties"""
	# Create new instance of same type
	var component_class = original_component.get_script()
	if not component_class:
		push_error("Cannot get script class for component")
		return null
	
	var new_component = component_class.new()
	
	# Copy all properties
	var property_list = original_component.get_property_list()
	for property in property_list:
		var property_name = property.name
		# Skip built-in properties BUT preserve _initialized
		if property_name.begins_with("_") and property_name != "_initialized":
			continue
		if property_name in ["script", "RefCounted"]:
			continue
		
		var value = original_component.get(property_name)
		if value != null:
			# Deep copy collections
			if value is Array:
				new_component.set(property_name, value.duplicate(true))
			elif value is Dictionary:
				new_component.set(property_name, value.duplicate(true))
			else:
				new_component.set(property_name, value)
	
	return new_component

# ============================================================================
# ADDITIONAL UTILITY METHODS
# ============================================================================
func get_deployment_summary() -> Dictionary:
	"""Get summary of what will be copied"""
	if not deployment_system:
		return {}
	
	var status = deployment_system.get_deployment_status()
	var assignments = status.get("assignments", {})
	var summary = {}
	
	for zone_id in assignments:
		var unit_id = assignments[zone_id]
		summary[unit_id] = {
			"zone_id": zone_id,
			"has_army_data": army_manager.get_unit_state(unit_id) != null if army_manager else false
		}
	
	return summary

func validate_deployment_data() -> Dictionary:
	"""Validate that deployment data is ready for copying"""
	var issues: Array[String] = []
	var warnings: Array[String] = []
	
	# Check systems
	if not army_manager:
		issues.append("ArmyManager not available")
	if not battle_registry:
		issues.append("BattleRegistry not available")
	if not deployment_system:
		issues.append("DeploymentSystem not available")
	
	# Check deployment status
	if deployment_system:
		var status = deployment_system.get_deployment_status()
		var assignments = status.get("assignments", {})
		
		if assignments.is_empty():
			issues.append("No units deployed")
		
		# Check each assignment
		for zone_id in assignments:
			var unit_id = assignments[zone_id]
			
			if army_manager and not army_manager.get_unit_state(unit_id):
				issues.append("Unit %s not found in ArmyManager" % unit_id)
	
	return {
		"is_valid": issues.is_empty(),
		"issues": issues,
		"warnings": warnings,
		"ready_for_combat": issues.is_empty()
	}

# ============================================================================
# DEBUG
# ============================================================================
func debug_status() -> void:
	"""Debug current status"""
	print("=== PLAYER DATA LOADER DEBUG ===")
	print("Initialized: %s" % is_initialized)
	print("ArmyManager: %s" % (army_manager != null))
	print("BattleRegistry: %s" % (battle_registry != null))
	print("DeploymentSystem: %s" % (deployment_system != null))
	
	if deployment_system:
		var status = deployment_system.get_deployment_status()
		var assignments = status.get("assignments", {})
		print("Deployment assignments: %s" % assignments)
		
		# Show which units can be copied
		for zone_id in assignments:
			var unit_id = assignments[zone_id]
			var has_army_data = army_manager.get_unit_state(unit_id) != null if army_manager else false
			print("  %s -> Army data available: %s" % [unit_id, has_army_data])
	
	# Validation
	var validation = validate_deployment_data()
	print("Validation: %s" % validation)
	
	print("===============================")

func get_status() -> Dictionary:
	"""Get loader status"""
	return {
		"is_initialized": is_initialized,
		"army_manager_available": army_manager != null,
		"battle_registry_available": battle_registry != null,
		"deployment_system_available": deployment_system != null,
		"validation": validate_deployment_data(),
		"architecture": "data_only_copier"
	}

# ============================================================================
# TESTING METHODS (for development)
# ============================================================================
func test_copy_single_unit(unit_id: String) -> bool:
	"""Test copying a single unit (for debugging)"""
	print("🧪 Testing copy for unit: %s" % unit_id)
	
	if not army_manager or not battle_registry:
		print("❌ Missing dependencies for test")
		return false
	
	# Check if unit exists in army
	var army_state = army_manager.get_unit_state(unit_id)
	if not army_state:
		print("❌ Unit not found in ArmyManager")
		return false
	
	# Try the copy process
	var result = _copy_unit_data(unit_id)
	print("🧪 Copy result: %s" % result)
	
	return result

func force_copy_deployed_units() -> int:
	"""Force copy all deployed units (for debugging)"""
	print("🔧 Force copying all deployed units...")
	
	var unit_ids = _get_deployed_unit_ids()
	var copied_count = 0
	
	for unit_id in unit_ids:
		if _copy_unit_data(unit_id):
			copied_count += 1
	
	print("🔧 Force copied %d/%d units" % [copied_count, unit_ids.size()])
	return copied_count
