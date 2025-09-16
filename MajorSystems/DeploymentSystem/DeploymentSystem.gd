# DeploymentSystem.gd - Updated for New Architecture
# A clean, robust deployment system for tactical battle games
# Handles unit placement in deployment zones before battle begins
# Units are gated (locked) once deployed unless explicitly undone

extends Node
class_name DeploymentSystem

# ============================================================================
# DEPENDENCIES  
# ============================================================================
@export var battle_events: BattleEventBus
@export var sprite_service: UnitSpriteService

# UI components
var ui_controller: DeploymentUIController

# ============================================================================
# CORE STATE
# ============================================================================
var deployment_zones: Array[DeploymentZone] = []
var zone_assignments: Dictionary = {}  # zone_id -> unit_id
var deployed_units: Array[String] = []  # Units that are currently deployed (gated)
var available_units: Array[String] = []
var is_active: bool = false
var deployment_ready: bool = false

# ============================================================================
# SETTINGS
# ============================================================================
@export_group("Deployment Settings")
@export var require_all_zones_filled: bool = false
@export var gate_deployed_units: bool = true
@export var show_unit_previews: bool = true

# ============================================================================
# SIGNALS
# ============================================================================
signal deployment_activated()
signal unit_assigned(unit_id: String, zone_id: String)
signal unit_removed(unit_id: String, zone_id: String)
signal unit_gated(unit_id: String)
signal unit_ungated(unit_id: String)
signal deployment_completed(assignments: Dictionary)
signal deployment_canceled()
signal deployment_status_changed(is_ready: bool, deployed_count: int)
signal initialized()

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	print("🎯 DeploymentSystem: Starting initialization...")
	_find_dependencies()
	_setup_ui()
	print("✅ DeploymentSystem: Ready")

func initialize_for_combat() -> void:
	"""Called by SystemCoordinator - deployment should already be complete"""
	print("✅ DeploymentSystem: Already completed - reporting to coordinator")
	initialized.emit()
	
	# Schedule final data cleanup after coordinator acknowledgment
	call_deferred("_cleanup_deployment_data")

func _find_dependencies() -> void:
	"""Locate required dependencies"""
	# Find battle events bus
	if not battle_events:
		battle_events = get_node_or_null("/root/BattleEventBus")
		if not battle_events:
			battle_events = find_child("BattleEventBus", true, false) as BattleEventBus
	
	# Find sprite service if not assigned
	if not sprite_service:
		sprite_service = find_child("UnitSpriteService", true, false) as UnitSpriteService
	
	# Connect to battle events if available
	if battle_events:
		if battle_events.has_signal("deployment_phase_activated"):
			if not battle_events.deployment_phase_activated.is_connected(_start_deployment):
				battle_events.deployment_phase_activated.connect(_start_deployment)
		print("🔗 Connected to BattleEventBus")
	else:
		print("⚠️ No BattleEventBus found - manual activation required")

func _setup_ui() -> void:
	"""Setup the deployment UI controller"""
	ui_controller = DeploymentUIController.new()
	ui_controller.name = "DeploymentUIController"
	
	# Find appropriate parent for UI
	var ui_parent = get_tree().current_scene.find_child("UIRoot", true, false)
	if not ui_parent:
		ui_parent = get_tree().current_scene
	
	ui_parent.add_child(ui_controller)
	ui_controller.visible = false
	
	# Connect UI signals
	ui_controller.unit_selected_for_zone.connect(_on_ui_unit_selected)
	ui_controller.zone_cleared.connect(_on_ui_zone_cleared)
	
	print("🎮 UI Controller setup complete")

# ============================================================================
# DEPLOYMENT ACTIVATION
# ============================================================================
func start_deployment(zones: Array[DeploymentZone] = []) -> bool:
	"""Start the deployment phase"""
	if is_active:
		print("⚠️ Deployment already active")
		return false
	
	print("🚀 Starting deployment phase...")
	
	# Use provided zones or find them in scene
	if not zones.is_empty():
		deployment_zones = zones
	else:
		_find_deployment_zones()
	
	if deployment_zones.is_empty():
		print("❌ No deployment zones found!")
		return false
	
	# Load available units
	_load_available_units()
	
	if available_units.is_empty():
		print("❌ No units available for deployment!")
		return false
	
	# Activate deployment
	is_active = true
	deployment_ready = false
	zone_assignments.clear()
	deployed_units.clear()
	
	# Setup zones
	_setup_zones()
	
	# Show UI
	_show_ui()
	
	# Emit events
	deployment_activated.emit()
	if battle_events:
		battle_events.deployment_started.emit(deployment_zones)
	
	print("✅ Deployment active: %d zones, %d units" % [deployment_zones.size(), available_units.size()])
	return true

func _start_deployment() -> void:
	"""Internal method for event-driven activation"""
	start_deployment()

func _find_deployment_zones() -> void:
	"""Find deployment zones in the current scene"""
	deployment_zones.clear()
	var zone_nodes = get_tree().get_nodes_in_group("deployment_zones")
	
	for node in zone_nodes:
		if node is DeploymentZone:
			deployment_zones.append(node)
			print("📍 Found deployment zone: %s (%d tiles)" % [node.id, node.tiles.size()])

func _load_available_units() -> void:
	"""Load units available for deployment from ArmyManager - FIXED to check unit status"""
	available_units.clear()
	
	if not ArmyManager:
		print("❌ ArmyManager not found!")
		return
	
	# PRIMARY: Try to get properly filtered available units
	if ArmyManager.has_method("get_available_units"):
		var units = ArmyManager.get_available_units()
		if units is Array and not units.is_empty():
			available_units = units
			print("📋 Loaded %d available units (alive & deployable)" % units.size())
			return
	
	# FALLBACK: Get recruited units and manually filter for alive/available
	var all_recruited: Array[String] = []
	
	if ArmyManager.has_method("get_recruited_units"):
		all_recruited = ArmyManager.get_recruited_units()
	elif ArmyManager.has_method("get_all_units"):
		all_recruited = ArmyManager.get_all_units()
	
	if all_recruited.is_empty():
		print("⚠️ No units found in ArmyManager")
		return
	
	# Manual filtering for alive and available units
	for unit_id in all_recruited:
		if _is_unit_deployment_ready(unit_id):
			available_units.append(unit_id)
	
	print("📋 Loaded %d deployment-ready units (filtered from %d total)" % [
		available_units.size(), all_recruited.size()
	])
func _is_unit_deployment_ready(unit_id: String) -> bool:
	"""Check if unit is ready for deployment (alive, available, etc.)"""
	if not ArmyManager:
		return false
	
	# Check if unit is recruited
	if ArmyManager.has_method("is_recruited"):
		if not ArmyManager.is_recruited(unit_id):
			return false
	
	# Check if unit is alive
	if ArmyManager.has_method("is_alive"):
		if not ArmyManager.is_alive(unit_id):
			print("🚫 Unit %s is dead - excluding from deployment" % unit_id)
			return false
	
	# Check if unit is available (not story-locked, etc.)
	if ArmyManager.has_method("is_available"):
		if not ArmyManager.is_available(unit_id):
			print("🚫 Unit %s is unavailable - excluding from deployment" % unit_id)
			return false
	
	return true

func _setup_zones() -> void:
	"""Setup and connect deployment zones"""
	for zone in deployment_zones:
		# Pass sprite service to zone
		if zone.has_method("set_sprite_service") and sprite_service:
			zone.set_sprite_service(sprite_service)

		# Provide event bus
		if zone.has_method("set_event_bus") and battle_events:
			zone.set_event_bus(battle_events)

		# Connect zone signals
		if zone.has_signal("zone_clicked"):
			if not zone.zone_clicked.is_connected(_on_zone_clicked):
				zone.zone_clicked.connect(_on_zone_clicked)

		# Activate zone for deployment
		if zone.has_method("activate_for_deployment"):
			zone.activate_for_deployment()

		print("🎯 Setup zone: %s (%d tiles)" % [zone.id, zone.tiles.size()])

# ============================================================================
# ZONE INTERACTION
# ============================================================================
func _on_zone_clicked(zone_id: String) -> void:
	"""Handle zone click events"""
	if not is_active:
		return
	
	print("🎯 Zone clicked: %s" % zone_id)
	
	var zone = get_zone(zone_id)
	if not zone:
		print("❌ Zone not found: %s" % zone_id)
		return
	
	# Get compatible units for this zone
	var compatible_units = get_available_units_for_zone(zone_id)
	
	# Open unit picker
	if ui_controller:
		ui_controller.open_unit_picker(zone_id, compatible_units)

func _on_ui_unit_selected(unit_id: String, zone_id: String) -> void:
	"""Handle unit selection from UI"""
	assign_unit_to_zone(unit_id, zone_id)

func _on_ui_zone_cleared(zone_id: String) -> void:
	"""Handle zone clearing from UI"""
	remove_unit_from_zone(zone_id)

# ============================================================================
# UNIT GATING SYSTEM
# ============================================================================
func _gate_unit(unit_id: String) -> void:
	"""Gate a unit (mark as deployed and unavailable)"""
	if gate_deployed_units and unit_id not in deployed_units:
		deployed_units.append(unit_id)
		unit_gated.emit(unit_id)
		print("🔒 Unit gated: %s" % unit_id)

func _ungate_unit(unit_id: String) -> void:
	"""Ungate a unit (mark as available again)"""
	if unit_id in deployed_units:
		deployed_units.erase(unit_id)
		unit_ungated.emit(unit_id)
		print("🔓 Unit ungated: %s" % unit_id)

func is_unit_gated(unit_id: String) -> bool:
	"""Check if a unit is currently gated"""
	return gate_deployed_units and unit_id in deployed_units

func get_ungated_units() -> Array[String]:
	"""Get list of units that are not currently gated"""
	if not gate_deployed_units:
		return available_units.duplicate()
	
	var ungated: Array[String] = []
	for unit_id in available_units:
		if unit_id not in deployed_units:
			ungated.append(unit_id)
	
	return ungated

# ============================================================================
# UNIT ASSIGNMENT
# ============================================================================
func assign_unit_to_zone(unit_id: String, zone_id: String) -> bool:
	"""Assign a unit to a deployment zone"""
	if not is_active:
		print("❌ Deployment not active")
		return false
	
	if unit_id not in available_units:
		print("❌ Unit not available: %s" % unit_id)
		return false
	
	# Check if unit is gated (already deployed elsewhere)
	if is_unit_gated(unit_id):
		print("❌ Unit %s is already deployed and gated" % unit_id)
		return false
	
	var zone = get_zone(zone_id)
	if not zone:
		print("❌ Zone not found: %s" % zone_id)
		return false
	
	# Check compatibility
	if not _is_unit_compatible_with_zone(unit_id, zone):
		print("❌ Unit %s not compatible with zone %s" % [unit_id, zone_id])
		return false
	
	# Clear the target zone if it has a unit (this will ungate the previous unit)
	var current_occupant = get_zone_occupant(zone_id)
	if not current_occupant.is_empty():
		_clear_zone_assignment(zone_id)
	
	# Assign unit
	zone_assignments[zone_id] = unit_id
	
	# Gate the unit
	_gate_unit(unit_id)
	
	# Update zone visual
	if zone.has_method("assign_unit_preview"):
		zone.assign_unit_preview(unit_id)
	
	# Emit events
	unit_assigned.emit(unit_id, zone_id)
	if battle_events and battle_events.has_signal("unit_deployed"):
		battle_events.unit_deployed.emit(unit_id, zone_id, zone.tiles)
	
	# Check deployment completion
	_check_deployment_ready()
	
	print("✅ Assigned %s to %s" % [unit_id, zone_id])
	return true

func remove_unit_from_zone(zone_id: String) -> bool:
	"""Remove unit from a specific zone"""
	if not is_active:
		return false
	
	var unit_id = get_zone_occupant(zone_id)
	if unit_id.is_empty():
		return false
	
	_clear_zone_assignment(zone_id)
	
	# Emit events
	unit_removed.emit(unit_id, zone_id)
	if battle_events and battle_events.has_signal("unit_removed"):
		battle_events.unit_removed.emit(unit_id, zone_id)

	# Check deployment completion
	_check_deployment_ready()
	
	print("🗑️ Removed %s from %s" % [unit_id, zone_id])
	return true

func _clear_zone_assignment(zone_id: String) -> void:
	"""Clear a zone assignment and ungate the unit"""
	var unit_id = get_zone_occupant(zone_id)
	
	# Clear zone visual
	var zone = get_zone(zone_id)
	if zone and zone.has_method("clear_assignment"):
		zone.clear_assignment()
	
	# Remove assignment
	zone_assignments.erase(zone_id)
	
	# Ungate the unit
	if not unit_id.is_empty():
		_ungate_unit(unit_id)

# ============================================================================
# COMPATIBILITY SYSTEM
# ============================================================================
func _is_unit_compatible_with_zone(unit_id: String, zone: DeploymentZone) -> bool:
	"""Check if unit can be placed in zone"""
	# Check if unit is gated (deployed elsewhere)
	if is_unit_gated(unit_id):
		return false
	
	# Get unit footprint size directly from position component
	var unit_footprint_size = _get_unit_footprint_size(unit_id)
	
	# Check if unit fits in zone (simple tile count check)
	var zone_tile_count = zone.tiles.size()
	var unit_tile_requirement = unit_footprint_size.x * unit_footprint_size.y
	
	if unit_tile_requirement > zone_tile_count:
		return false
	
	# Check if zone can accommodate unit dimensions
	var zone_bounds = _get_zone_dimensions(zone)
	if unit_footprint_size.x > zone_bounds.x or unit_footprint_size.y > zone_bounds.y:
		return false
	
	return true

func _get_unit_footprint_size(unit_id: String) -> Vector2i:
	"""Get unit footprint size from position component"""
	if not ArmyManager:
		print("⚠️ ArmyManager not available for unit footprint query")
		return Vector2i(1, 1)
	
	# Get the position component directly
	var position_comp = ArmyManager.get_unit_component(unit_id, "position")
	if position_comp:
		if position_comp.has_method("get_footprint_size"):
			return position_comp.get_footprint_size()
		elif "footprint_size" in position_comp:
			return position_comp.footprint_size
	
	# Default fallback
	print("⚠️ Could not determine footprint size for unit %s, using default 1x1" % unit_id)
	return Vector2i(1, 1)

func _get_zone_dimensions(zone: DeploymentZone) -> Vector2i:
	"""Calculate zone dimensions from its tiles"""
	if zone.tiles.is_empty():
		return Vector2i(0, 0)
	
	var min_coord = zone.tiles[0]
	var max_coord = zone.tiles[0]
	
	for tile in zone.tiles:
		min_coord.x = min(min_coord.x, tile.x)
		min_coord.y = min(min_coord.y, tile.y)
		max_coord.x = max(max_coord.x, tile.x)
		max_coord.y = max(max_coord.y, tile.y)
	
	return Vector2i(max_coord.x - min_coord.x + 1, max_coord.y - min_coord.y + 1)

# ============================================================================
# DEPLOYMENT COMPLETION
# ============================================================================
func _check_deployment_ready() -> void:
	"""Check if deployment can be completed"""
	var was_ready = deployment_ready
	deployment_ready = _calculate_deployment_ready()

	# Emit status signal for UI
	deployment_status_changed.emit(deployment_ready, zone_assignments.size())

	if deployment_ready != was_ready:
		print("📊 Deployment ready: %s" % deployment_ready)

func _calculate_deployment_ready() -> bool:
	"""Calculate if deployment is ready"""
	# Must have at least one unit deployed
	if zone_assignments.is_empty():
		return false
	
	# Check if all zones must be filled
	if require_all_zones_filled:
		return zone_assignments.size() == deployment_zones.size()
	
	return true
func complete_deployment() -> bool:
	"""Complete the deployment and transition to battle"""
	if not is_active:
		print("❌ Deployment not active")
		return false
	
	if not deployment_ready:
		print("❌ Deployment not ready")
		return false
	
	print("✅ Completing deployment...")
	
	# Create final assignment data with zone tiles preserved
	var assignments = _create_assignment_data()
	
	# Hide UI but DON'T clean up zones yet - other systems need them
	_hide_ui()
	
	# Only clean up UI interaction, preserve zone data
	_cleanup_ui_only()
	
	# Emit events with zone data preserved
	deployment_completed.emit(assignments)
	if battle_events:
		if battle_events.has_signal("deployment_completed"):
			battle_events.deployment_completed.emit(assignments)
		if battle_events.has_signal("deployment_confirmed"):
			battle_events.deployment_confirmed.emit(assignments)
	
	print("🚀 Deployment completed with %d assignments" % assignments.size())
	return true
func _cleanup_ui_only() -> void:
	"""Clean up only UI elements, preserve zone data for other systems"""
	is_active = false
	deployment_ready = false
	deployed_units.clear()  # Clear gated units
	
	# Disconnect zone signals but DON'T clear the zones array yet
	for zone in deployment_zones:
		if zone.has_signal("zone_clicked") and zone.zone_clicked.is_connected(_on_zone_clicked):
			zone.zone_clicked.disconnect(_on_zone_clicked)
		
		if zone.has_method("deactivate_deployment"):
			zone.deactivate_deployment()
	
	# Clear UI-related data but preserve zones and assignments for other systems
	available_units.clear()
	
	print("🧹 Deployment UI cleaned up (zones and assignments preserved)")

func cancel_deployment() -> void:
	"""Cancel the deployment"""
	if not is_active:
		return
	
	print("❌ Cancelling deployment...")
	
	# Hide UI
	_hide_ui()
	
	# Clean up everything
	_cleanup_ui_and_zones()
	_cleanup_deployment_data()
	
	# Emit events
	deployment_canceled.emit()
	if battle_events and battle_events.has_signal("deployment_canceled"):
		battle_events.deployment_canceled.emit()
		
func _create_assignment_data() -> Dictionary:
	"""Create the final assignment data for battle"""
	var assignments: Dictionary = {}
	
	for zone_id in zone_assignments:
		var unit_id = zone_assignments[zone_id]
		var zone = get_zone(zone_id)
		
		if zone:
			assignments[unit_id] = {
				"zone_id": zone_id,
				"center_tile": zone.get_center_tile(),
				"tiles": zone.tiles.duplicate(),
				"tile_count": zone.tiles.size()
			}
	
	return assignments

# ============================================================================
# UI MANAGEMENT
# ============================================================================
func _show_ui() -> void:
	"""Show deployment UI"""
	if not ui_controller:
		return
	
	# Inject dependencies
	ui_controller.inject_systems({
		"deployment_system": self,
		"army_manager": ArmyManager,
		"sprite_service": sprite_service,
		"battle_events": battle_events
	})
	
	ui_controller.visible = true
	print("🎮 UI shown")

func _hide_ui() -> void:
	"""Hide deployment UI"""
	if ui_controller:
		ui_controller.visible = false
		print("🎮 UI hidden")

# ============================================================================
# CLEANUP
# ============================================================================
func _cleanup_ui_and_zones() -> void:
	"""Clean up UI and deactivate zones, but preserve assignment data"""
	is_active = false
	deployment_ready = false
	deployed_units.clear()  # Clear gated units
	
	# Disconnect and deactivate zones
	for zone in deployment_zones:
		if zone.has_signal("zone_clicked") and zone.zone_clicked.is_connected(_on_zone_clicked):
			zone.zone_clicked.disconnect(_on_zone_clicked)
		
		if zone.has_method("deactivate_deployment"):
			zone.deactivate_deployment()
	
	deployment_zones.clear()
	available_units.clear()
	
	print("🧹 Deployment UI and zones cleaned up (data preserved temporarily)")

func _cleanup_deployment_data() -> void:
	"""Clear ALL deployment data after other systems have used it"""
	deployment_zones.clear()  # Now clear the zones
	zone_assignments.clear()  # And the assignments
	print("🧹 Deployment zones and assignment data finally cleared")

# ============================================================================
# PUBLIC API
# ============================================================================
func get_zone(zone_id: String) -> DeploymentZone:
	"""Get zone by ID"""
	for zone in deployment_zones:
		if zone.id == zone_id:
			return zone
	return null

func get_zone_occupant(zone_id: String) -> String:
	"""Get unit currently in zone"""
	return zone_assignments.get(zone_id, "")

func get_available_units_for_zone(zone_id: String) -> Array[String]:
	"""Get units compatible with specific zone (excluding gated units)"""
	var zone = get_zone(zone_id)
	if not zone:
		return []
	
	var compatible: Array[String] = []
	
	# Get ungated units only
	var ungated_units = get_ungated_units()
	
	for unit_id in ungated_units:
		if _is_unit_compatible_with_zone(unit_id, zone):
			compatible.append(unit_id)
	
	# If this zone already has a unit, also include that unit (for replacement)
	var current_occupant = get_zone_occupant(zone_id)
	if not current_occupant.is_empty() and current_occupant not in compatible:
		compatible.append(current_occupant)
	
	return compatible

func clear_all_deployments() -> void:
	"""Clear all current deployments"""
	if not is_active:
		return
	
	var zones_to_clear = zone_assignments.keys()
	for zone_id in zones_to_clear:
		_clear_zone_assignment(zone_id)
	
	_check_deployment_ready()
	print("🧹 Cleared all deployments")

func get_deployment_status() -> Dictionary:
	"""Get current deployment status"""
	return {
		"is_active": is_active,
		"is_ready": deployment_ready,
		"zones_total": deployment_zones.size(),
		"zones_assigned": zone_assignments.size(),
		"units_available": available_units.size(),
		"units_gated": deployed_units.size(),
		"ungated_units": get_ungated_units().size(),
		"assignments": zone_assignments.duplicate(),
		"gated_units": deployed_units.duplicate(),
		"require_all_zones": require_all_zones_filled,
		"gate_units": gate_deployed_units
	}

func is_deployment_active() -> bool:
	"""Check if deployment is currently active"""
	return is_active

func can_complete_deployment() -> bool:
	"""Check if deployment can be completed"""
	return is_active and deployment_ready

# ============================================================================
# UNIT GATING API
# ============================================================================
func get_deployed_units() -> Array[String]:
	"""Get list of currently deployed (gated) units"""
	return deployed_units.duplicate()

func force_ungate_unit(unit_id: String) -> bool:
	"""Force ungate a unit (admin function)"""
	if unit_id in deployed_units:
		_ungate_unit(unit_id)
		return true
	return false

func set_unit_gating(enabled: bool) -> void:
	"""Enable or disable unit gating system"""
	var was_enabled = gate_deployed_units
	gate_deployed_units = enabled
	
	if not enabled and was_enabled:
		deployed_units.clear()
		print("🔓 Unit gating disabled - all units ungated")
	elif enabled and not was_enabled:
		for unit_id in zone_assignments.values():
			if unit_id not in deployed_units:
				deployed_units.append(unit_id)
		print("🔒 Unit gating enabled - deployed units gated")

# ============================================================================
# DEBUG METHODS
# ============================================================================
func debug_print_status() -> void:
	"""Print current deployment status for debugging"""
	print("=== DEPLOYMENT SYSTEM STATUS ===")
	print("Active: %s" % is_active)
	print("Ready: %s" % deployment_ready)
	print("Zones: %d" % deployment_zones.size())
	print("Available Units: %s" % available_units)
	print("Gated Units: %s" % deployed_units)
	print("Ungated Units: %s" % get_ungated_units())
	print("Assignments: %s" % zone_assignments)
	print("Settings:")
	print("  Require all zones: %s" % require_all_zones_filled)
	print("  Gate deployed units: %s" % gate_deployed_units)
	print("  Show previews: %s" % show_unit_previews)
	print("Dependencies:")
	print("  ArmyManager: %s" % (ArmyManager != null))
	print("  BattleEvents: %s" % (battle_events != null))
	print("  SpriteService: %s" % (sprite_service != null))
	print("  UIController: %s" % (ui_controller != null))
	print("================================")

func force_complete_deployment() -> void:
	"""Force complete deployment (debug only)"""
	if is_active and not zone_assignments.is_empty():
		deployment_ready = true
		complete_deployment()
		print("🔧 Force completed deployment")
