# === SYSTEM: ArmyManager.gd - CLEAN OWNERSHIP === most importent scirpt in the game for units
# @role         Unit Ownership & Personnel Archive - OWNS Player Units
# @purpose      SOURCE OF TRUTH for player units and their complete data
# @singleton    true (autoloaded)
# @scope        Unit ownership, lifecycle tracking, unit data storage
# @depends_on   GameUnitFactory (for creation), UnitRegistry (for global references)
# @architecture Single Source of Truth - OWNS player unit data completely
# @recruitment  Called by RecruitmentSystem ONLY - no logic, pure ownership
# @updated      FIXED issues with level management, position data, and abilities

extends Node
# autoloaded as ArmyManager

# =============================================================================
# DEPENDENCIES
# =============================================================================

var game_unit_factory: GameUnitFactory

# =============================================================================
# CORE DATA - ARMYMANAGER OWNS PLAYER UNITS
# =============================================================================
var player_unit_states: Dictionary = {}  # unit_id -> GameUnitState (THE ACTUAL DATA)
var player_unit_status: Dictionary = {}  # unit_id -> UnitStatus (recruitment metadata)

# Current deployment roster (for upcoming battle)
var deployment_roster: Array[String] = []

# Unit lifecycle status tracking
enum UnitLifecycleStatus {
	ALIVE,
	DEAD,
	DESTROYED,
}

# Unit availability flags
enum UnitAvailability {
	AVAILABLE,
	STORY_LOCKED,
	DEPLOYED,
	UNAVAILABLE
}

# Status data structure for each unit (metadata only - not the unit data itself)
class UnitStatus:
	var unit_id: String
	var recruited: bool = false
	var lifecycle_status: UnitLifecycleStatus = UnitLifecycleStatus.ALIVE
	var availability: UnitAvailability = UnitAvailability.AVAILABLE
	var story_character: bool = false
	var recruitment_date: float = 0.0
	var notes: String = ""
	var last_state_change: float = 0.0
	var last_death_cause: String = ""
	
	func _init(id: String):
		unit_id = id
		recruitment_date = Time.get_ticks_msec()

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	_find_dependencies()
	_connect_to_events()
	
	print("🎖️ ArmyManager: Personnel archive initialized with unit ownership")

func _find_dependencies():
	game_unit_factory = get_node_or_null("/root/GameUnitFactory")
	
	if not game_unit_factory:
		push_warning("⚠️ ArmyManager: GameUnitFactory not found - will retry")
		call_deferred("_find_dependencies")

func _connect_to_events():
	# Listen for unit lifecycle events
	if EventBus.has_signal("unit_died"):
		EventBus.unit_died.connect(_on_unit_died)
	if EventBus.has_signal("unit_destroyed"):
		EventBus.unit_destroyed.connect(_on_unit_destroyed)
	
	# REMOVED: exp_gained handling - let ExperienceManager handle this
	# ArmyManager just stores the data, doesn't manage level-ups
	
	print("📡 ArmyManager: Connected to EventBus")

# =============================================================================
# UNIT ADDITION - CALLED BY RECRUITMENTSYSTEM ONLY
# =============================================================================
func add_unit_to_army(unit_id: String, is_story_character: bool = false) -> bool:
	"""Add unit to army - NO LOGIC, pure ownership - called by RecruitmentSystem only"""
	print("🎖️ ArmyManager: Adding unit to army: %s (story: %s)" % [unit_id, is_story_character])
	
	# Check if we already own this unit
	if has_unit(unit_id) and is_recruited(unit_id):
		print("✅ ArmyManager: Unit already owned: %s" % unit_id)
		return true
	
	# Step 1: Create unit through GameUnitFactory
	if not game_unit_factory:
		push_error("❌ ArmyManager: GameUnitFactory not available")
		return false
	
	var game_unit_state: GameUnitState = null
	
	# Check if we already own this unit state (maybe previous attempt)
	if player_unit_states.has(unit_id):
		game_unit_state = player_unit_states[unit_id]
		print("✅ ArmyManager: Using existing unit state: %s" % unit_id)
	else:
		# Create fresh unit
		game_unit_state = game_unit_factory.create_unit_from_template(unit_id)
		if not game_unit_state:
			push_error("❌ ArmyManager: Failed to create unit: %s" % unit_id)
			return false
		
		# WE OWN THIS UNIT NOW
		player_unit_states[unit_id] = game_unit_state
		print("✅ ArmyManager: Created and stored unit: %s" % unit_id)
	
	# Step 2: Create/update recruitment status
	if not player_unit_status.has(unit_id):
		player_unit_status[unit_id] = UnitStatus.new(unit_id)
	
	var status = player_unit_status[unit_id]
	status.recruited = true
	status.lifecycle_status = UnitLifecycleStatus.ALIVE
	status.availability = UnitAvailability.AVAILABLE
	status.story_character = is_story_character
	
	# Step 4: Emit EventBus signal for other systems (including GlobalGameState)
	if EventBus.has_signal("unit_recruited"):
		EventBus.unit_recruited.emit(unit_id)
	
	print("🎖️ ArmyManager: Successfully added and owns unit: %s" % unit_id)
	return true

# =============================================================================
# UNIT DATA ACCESS - UPDATED for single-unit GameUnitState
# =============================================================================
func get_unit_state(unit_id: String) -> GameUnitState:
	"""Get the actual GameUnitState for a player unit"""
	return player_unit_states.get(unit_id, null)

func get_unit_status(unit_id: String) -> UnitStatus:
	"""Get unit status metadata"""
	return player_unit_status.get(unit_id, null)

func get_unit_component(unit_id: String, component_type: String):
	"""Get specific component from owned unit - UPDATED for single-unit containers"""
	var unit_state = get_unit_state(unit_id)
	if not unit_state:
		return null
	
	# No more unit_id parameter - GameUnitState now handles single units
	match component_type:
		"identity":
			return unit_state.get_identity_component()
		"stats":
			return unit_state.get_stats_component()
		"position":
			return unit_state.get_position_component()
		"equipment":
			return unit_state.get_equipment_component()
		"romance":
			return unit_state.get_romance_component()
		"charm_hearts":
			return unit_state.get_charm_hearts_component()
		"job":
			return unit_state.get_job_component()
		"abilities":
			return unit_state.get_abilities_component()
		"faction":
			return unit_state.get_faction_component()
		"runtime":
			return unit_state.get_runtime_component()
		"status":
			return unit_state.get_status_component()
		"memory":
			return unit_state.get_memory_component()
		"bond":
			return unit_state.get_bond_component()
		"pregnancy":
			return unit_state.get_pregnancy_component()
		"ai":
			return unit_state.get_ai_component()
		_:
			print("❌ ArmyManager: Unknown component type: %s" % component_type)
			return null

# =============================================================================
# UNIT ACCESS - READ-ONLY QUERIES
# =============================================================================
func get_all_units() -> Array[String]:
	"""Get all units in player roster"""
	var result: Array[String] = []
	for key in player_unit_status.keys():
		result.append(str(key))
	return result

func get_recruited_units() -> Array[String]:
	"""Get all recruited units"""
	var recruited: Array[String] = []
	for unit_id in player_unit_status.keys():
		if player_unit_status[unit_id].recruited:
			recruited.append(unit_id)
	return recruited

func get_available_units() -> Array[String]:
	"""Get units available for deployment"""
	var available: Array[String] = []
	for unit_id in player_unit_status.keys():
		var status = player_unit_status[unit_id]
		if status.recruited and status.lifecycle_status == UnitLifecycleStatus.ALIVE and status.availability == UnitAvailability.AVAILABLE:
			available.append(unit_id)
	return available

func get_story_characters() -> Array[String]:
	"""Get units marked as story characters"""
	var story_chars: Array[String] = []
	for unit_id in player_unit_status.keys():
		if player_unit_status[unit_id].story_character:
			story_chars.append(unit_id)
	return story_chars

func has_unit(unit_id: String) -> bool:
	"""Check if unit is in roster"""
	return player_unit_status.has(unit_id)

func is_recruited(unit_id: String) -> bool:
	"""Check if unit is recruited"""
	if not player_unit_status.has(unit_id):
		return false
	return player_unit_status[unit_id].recruited

func is_alive(unit_id: String) -> bool:
	"""Check if unit is alive"""
	if not player_unit_status.has(unit_id):
		return false
	return player_unit_status[unit_id].lifecycle_status == UnitLifecycleStatus.ALIVE

func is_available(unit_id: String) -> bool:
	"""Check if unit is available for deployment"""
	if not player_unit_status.has(unit_id):
		return false
	var status = player_unit_status[unit_id]
	return status.recruited and status.lifecycle_status == UnitLifecycleStatus.ALIVE and status.availability == UnitAvailability.AVAILABLE

func is_story_character(unit_id: String) -> bool:
	"""Check if unit is a story character"""
	if not player_unit_status.has(unit_id):
		return false
	return player_unit_status[unit_id].story_character

# =============================================================================
# UNIT FOOTPRINT ACCESS - FOR DEPLOYMENT SYSTEM (FIXED for RefCounted)
# =============================================================================
func get_unit_footprint(unit_id: String) -> Vector2i:
	"""Get unit footprint from position component - FIXED for RefCounted"""
	
	# PRIMARY SOURCE: Position component (where GameUnitFactory stores it)
	var position_comp = get_unit_component(unit_id, "position")
	if not position_comp:
		print("⚠️ ArmyManager: No position component for %s" % unit_id)
		return Vector2i(1, 1)
	
	# Direct property access - no method calls
	var footprint = position_comp.footprint_size
	
	# Ensure valid Vector2i
	if footprint is Vector2i and footprint.x > 0 and footprint.y > 0:
		return footprint
	elif footprint is Vector2 and footprint.x > 0 and footprint.y > 0:
		return Vector2i(int(footprint.x), int(footprint.y))
	
	# Default for unknown units
	print("⚠️ ArmyManager: Could not determine footprint for %s, using default 1x1" % unit_id)
	return Vector2i(1, 1)

# =============================================================================
# LIFECYCLE STATUS MANAGEMENT
# =============================================================================
func mark_dead(unit_id: String, cause: String = ""):
	"""Mark unit as dead"""
	if not player_unit_status.has(unit_id):
		return
	
	var status = player_unit_status[unit_id]
	status.lifecycle_status = UnitLifecycleStatus.DEAD
	status.availability = UnitAvailability.UNAVAILABLE
	status.notes = "Died: %s" % cause if cause else "Died in battle"
	status.last_state_change = Time.get_unix_time_from_system()
	status.last_death_cause = cause
	# Remove from deployment roster
	deployment_roster.erase(unit_id)
	
	print("💀 ArmyManager: Marked unit as dead: %s (%s)" % [unit_id, cause])

func mark_destroyed(unit_id: String):
	"""Mark unit as destroyed (permanently gone)"""
	if not player_unit_status.has(unit_id):
		return
	
	var status = player_unit_status[unit_id]
	status.lifecycle_status = UnitLifecycleStatus.DESTROYED
	status.availability = UnitAvailability.UNAVAILABLE
	status.notes = "Destroyed"
	status.last_state_change = Time.get_unix_time_from_system()
	# Remove from deployment roster
	deployment_roster.erase(unit_id)
	
	print("🗑️ ArmyManager: Marked unit as destroyed: %s" % unit_id)

func revive_unit(unit_id: String):
	"""Revive a dead unit"""
	if not player_unit_status.has(unit_id):
		return
	
	var status = player_unit_status[unit_id]
	if status.lifecycle_status == UnitLifecycleStatus.DEAD:
		status.lifecycle_status = UnitLifecycleStatus.ALIVE
		status.availability = UnitAvailability.AVAILABLE
		status.notes = "Revived"
		status.last_state_change = Time.get_unix_time_from_system()
		status.last_death_cause = ""
		print("🌟 ArmyManager: Revived unit: %s" % unit_id)
		if EventBus.has_signal("unit_revived"):
			EventBus.unit_revived.emit(unit_id, "army_manager")

# =============================================================================
# AVAILABILITY MANAGEMENT
# =============================================================================
func set_availability(unit_id: String, availability: UnitAvailability):
	"""Set unit availability status"""
	if not player_unit_status.has(unit_id):
		return
	
	player_unit_status[unit_id].availability = availability
	print("🔄 ArmyManager: Set %s availability to %s" % [unit_id, UnitAvailability.keys()[availability]])

func set_story_character(unit_id: String, is_story: bool):
	"""Mark/unmark unit as story character"""
	if not player_unit_status.has(unit_id):
		return
	
	player_unit_status[unit_id].story_character = is_story
	print("⭐ ArmyManager: %s story character: %s" % ["Set" if is_story else "Unset", unit_id])

# =============================================================================
# DEPLOYMENT ROSTER MANAGEMENT
# =============================================================================
func set_deployment_roster(unit_ids: Array[String]):
	"""Set the deployment roster for upcoming battle"""
	deployment_roster.clear()
	
	for unit_id in unit_ids:
		if is_available(unit_id):
			deployment_roster.append(unit_id)
		else:
			push_warning("⚠️ ArmyManager: Cannot deploy unavailable unit: %s" % unit_id)
	
	print("⚔️ ArmyManager: Set deployment roster (%d units)" % deployment_roster.size())
	
	# SAFE: Only emit if signal exists
	if EventBus.has_signal("deployment_roster_changed"):
		EventBus.deployment_roster_changed.emit(deployment_roster.duplicate())

func get_deployment_roster() -> Array[String]:
	"""Get current deployment roster"""
	return deployment_roster.duplicate()

# =============================================================================
# ROSTER ANALYTICS - WITH REAL DATA
# =============================================================================
func get_roster_stats() -> Dictionary:
	"""Get roster statistics from actual owned units"""
	var stats = {
		"total_units": player_unit_status.size(),
		"recruited": 0,
		"alive": 0,
		"dead": 0,
		"destroyed": 0,
		"available": 0,
		"story_characters": 0,
		"deployment_roster_size": deployment_roster.size(),
		"total_owned_states": player_unit_states.size()
	}
	
	for unit_id in player_unit_status.keys():
		var status = player_unit_status[unit_id]
		
		if status.recruited:
			stats.recruited += 1
		
		match status.lifecycle_status:
			UnitLifecycleStatus.ALIVE:
				stats.alive += 1
			UnitLifecycleStatus.DEAD:
				stats.dead += 1
			UnitLifecycleStatus.DESTROYED:
				stats.destroyed += 1
		
		if status.availability == UnitAvailability.AVAILABLE:
			stats.available += 1
		
		if status.story_character:
			stats.story_characters += 1
	
	return stats

# =============================================================================
# SAVE/LOAD - OWNS THE DATA (UPDATED for single-unit containers)
# =============================================================================
func get_save_data() -> Dictionary:
	"""Get complete army save data including owned units"""
	var unit_status_data = {}
	var unit_state_data = {}
	
	# Save status metadata
	for unit_id in player_unit_status.keys():
		var status = player_unit_status[unit_id]
		unit_status_data[unit_id] = {
			"recruited": status.recruited,
			"lifecycle_status": status.lifecycle_status,
			"availability": status.availability,
			"story_character": status.story_character,
			"recruitment_date": status.recruitment_date,
			"notes": status.notes,
			"last_state_change": status.last_state_change,
			"last_death_cause": status.last_death_cause
		}
	
	# Save owned unit states - UPDATED for single-unit GameUnitState
	for unit_id in player_unit_states.keys():
		var unit_state = player_unit_states[unit_id]
		if unit_state:
			# Use GameUnitState serialization if available
			if unit_state.has_method("get_all_components"):
				unit_state_data[unit_id] = _serialize_unit_state_manually(unit_id, unit_state)
			else:
				# Fallback manual serialization
				unit_state_data[unit_id] = _serialize_unit_state_manually(unit_id, unit_state)
	
	return {
		"player_unit_status": unit_status_data,
		"player_unit_states": unit_state_data,
		"deployment_roster": deployment_roster.duplicate()
	}

func _serialize_unit_state_manually(unit_id: String, unit_state: GameUnitState) -> Dictionary:
	"""Manually serialize unit state by component - UPDATED for single-unit containers"""
	var serialized_components = {}
	
	# List of all possible component types
	var component_types = [
		"identity", "position", "stats", "job", "romance", "equipment", 
		"abilities", "runtime", "status", "memory", "bond", 
		"pregnancy", "faction", "charm_hearts", "ai"
	]
	
	for component_type in component_types:
		var component = get_unit_component(unit_id, component_type)
		if component and component.has_method("serialize"):
			serialized_components[component_type] = component.serialize()
	
	return serialized_components

func load_save_data(data: Dictionary):
	"""Load complete army data including owned units"""
	player_unit_status.clear()
	player_unit_states.clear()
	deployment_roster.clear()
	
	# Load status metadata
	var status_data = data.get("player_unit_status", {})
	for unit_id in status_data.keys():
		var status_info = status_data[unit_id]
		var status = UnitStatus.new(unit_id)
		
		status.recruited = status_info.get("recruited", false)
		status.lifecycle_status = status_info.get("lifecycle_status", UnitLifecycleStatus.ALIVE)
		status.availability = status_info.get("availability", UnitAvailability.AVAILABLE)
		status.story_character = status_info.get("story_character", false)
		status.recruitment_date = status_info.get("recruitment_date", 0.0)
		status.notes = status_info.get("notes", "")
		status.last_state_change = status_info.get("last_state_change", 0.0)
		status.last_death_cause = status_info.get("last_death_cause", "")
		
		player_unit_status[unit_id] = status
	
	# Load owned unit states - UPDATED for streamlined factory
	var state_data = data.get("player_unit_states", {})
	for unit_id in state_data.keys():
		var unit_data = state_data[unit_id]
		if game_unit_factory:
			var unit_state = game_unit_factory.create_unit_from_save_data(unit_id, unit_data)
			if unit_state:
				player_unit_states[unit_id] = unit_state
	
	deployment_roster = data.get("deployment_roster", [])
	
	print("📥 ArmyManager: Loaded army - %d units owned, %d in deployment" % [player_unit_states.size(), deployment_roster.size()])

func clear_roster():
	"""Clear all roster data and owned units"""
	# Clear owned data
	player_unit_states.clear()
	player_unit_status.clear()
	deployment_roster.clear()
	
	print("🧹 ArmyManager: Cleared all owned unit data")

# =============================================================================
# UNIT REMOVAL - FOR SYSTEM CLEANUP
# =============================================================================
func remove_unit(unit_id: String) -> bool:
	"""Remove unit from player roster entirely"""
	if not player_unit_status.has(unit_id):
		return false
	
	# Remove from our ownership
	player_unit_states.erase(unit_id)
	player_unit_status.erase(unit_id)
	deployment_roster.erase(unit_id)
	
	print("🗑️ ArmyManager: Removed owned unit: %s" % unit_id)
	
	# SAFE: Only emit if signal exists
	if EventBus.has_signal("unit_removed_from_army"):
		EventBus.unit_removed_from_army.emit(unit_id, "army_manager")
	
	return true

# =============================================================================
# VALIDATION AND DEBUGGING
# =============================================================================
func validate_army_ownership() -> bool:
	"""Validate that ArmyManager properly owns its units"""
	var issues = []
	
	# Check that every status entry has corresponding unit state
	for unit_id in player_unit_status.keys():
		if not player_unit_states.has(unit_id):
			issues.append("Status entry without unit state: %s" % unit_id)
	
	# Check that every unit state has corresponding status
	for unit_id in player_unit_states.keys():
		if not player_unit_status.has(unit_id):
			issues.append("Unit state without status entry: %s" % unit_id)
	
	# Check deployment roster consistency
	for unit_id in deployment_roster:
		if not player_unit_status.has(unit_id):
			issues.append("Deployment unit not owned: %s" % unit_id)
		elif not is_available(unit_id):
			issues.append("Deployment unit not available: %s" % unit_id)
	
	if issues.size() > 0:
		print("🚨 ARMY OWNERSHIP ISSUES:")
		for issue in issues:
			print("  %s" % issue)
		return false
	else:
		print("✅ ArmyManager: Army ownership validation passed")
		return true

func debug_army_ownership():
	"""Debug army ownership state - FIXED for RefCounted components"""
	print("=== ARMY OWNERSHIP DEBUG ===")
	print("Player unit states: %d" % player_unit_states.size())
	print("Player unit status: %d" % player_unit_status.size())
	print("Deployment roster: %d" % deployment_roster.size())
	
	print("\nOwned units:")
	for unit_id in player_unit_states.keys():
		var unit_state = player_unit_states[unit_id]
		var status = player_unit_status.get(unit_id, null)
		print("  %s: State=%s, Status=%s" % [
			unit_id,
			"✅" if unit_state else "❌",
			"✅" if status else "❌"
		])
		
		if unit_state:
			# Identity info - direct property access
			var identity_comp = unit_state.get_identity_component()
			if identity_comp:
				print("    Name: %s, Title: %s, Bloodline: %s" % [
					identity_comp.unit_name if identity_comp.unit_name else "N/A",
					identity_comp.unit_title if identity_comp.unit_title else "",
					identity_comp.get_bloodline_name()
				])
			
			# Stats info - direct property access
			var stats_comp = unit_state.get_stats_component()
			if stats_comp:
				print("    HP: %d/%d, Level: %d" % [
					stats_comp.current_hp, 
					stats_comp.max_hp,
					stats_comp.level
				])
			
			# Abilities info - direct array access
			var abilities_comp = unit_state.get_abilities_component()
			if abilities_comp:
				print("    Abilities: Active %d/2, Passive %d/6" % [
					abilities_comp.equipped_active_abilities.size(),
					abilities_comp.equipped_passive_abilities.size()
				])
	
	print("============================")

# =============================================================================
# EVENT HANDLERS - FIXED to only handle appropriate events
# =============================================================================
func _on_unit_died(unit_id: String, cause: String, last_attacker: String):
	"""Handle unit death events"""
	mark_dead(unit_id, cause)

func _on_unit_destroyed(unit_id: String):
	"""Handle unit destruction events"""
	mark_destroyed(unit_id)

# REMOVED: _on_exp_gained - ArmyManager should NOT handle experience/leveling
# That's the job of ExperienceManager. ArmyManager just stores final values.

# =============================================================================
# COMPONENT HELPER METHODS - SAFE READ-ONLY ACCESS
# =============================================================================

# --- IDENTITY COMPONENT HELPERS ---
func get_unit_display_name(unit_id: String) -> String:
	"""Get unit display name - delegates to identity component"""
	var identity_comp = get_unit_component(unit_id, "identity")
	return identity_comp.get_display_name() if identity_comp else unit_id

func get_unit_portrait(unit_id: String) -> Texture2D:
	"""Get unit portrait - delegates to identity component"""
	var identity_comp = get_unit_component(unit_id, "identity")
	return identity_comp.get_safe_portrait() if identity_comp else null

func get_unit_bloodline_name(unit_id: String) -> String:
	"""Get unit bloodline name - delegates to identity component"""
	var identity_comp = get_unit_component(unit_id, "identity")
	return identity_comp.get_bloodline_name() if identity_comp else "None"

func get_unit_bloodline_id(unit_id: String) -> String:
	"""Get unit bloodline ID - delegates to identity component"""
	var identity_comp = get_unit_component(unit_id, "identity")
	return identity_comp.bloodline_id if identity_comp else ""

func has_unit_valid_identity(unit_id: String) -> bool:
	"""Check if unit has valid identity data - delegates to identity component"""
	var identity_comp = get_unit_component(unit_id, "identity")
	return identity_comp.has_valid_data() if identity_comp else false

func get_unit_icon(unit_id: String) -> Texture2D:
	"""Get unit icon - delegates to identity component"""
	var identity_comp = get_unit_component(unit_id, "identity")
	return identity_comp.icon if identity_comp else null

func get_unit_title(unit_id: String) -> String:
	"""Get unit title - delegates to identity component"""
	var identity_comp = get_unit_component(unit_id, "identity")
	return identity_comp.unit_title if identity_comp else ""

func is_unit_recruitable(unit_id: String) -> bool:
	"""Check if unit is recruitable - delegates to identity component"""
	var identity_comp = get_unit_component(unit_id, "identity")
	return identity_comp.is_recruitable if identity_comp else true

# --- STATS COMPONENT HELPERS - READ-ONLY ACCESS ONLY ---
func get_unit_max_hp(unit_id: String) -> int:
	"""Get unit max HP - READ-ONLY"""
	var stats_comp = get_unit_component(unit_id, "stats")
	return stats_comp.max_hp if stats_comp else 0

func get_unit_level(unit_id: String) -> int:
	"""Get unit level - READ-ONLY"""
	var stats_comp = get_unit_component(unit_id, "stats")
	return stats_comp.level if stats_comp else 1

func get_unit_current_hp(unit_id: String) -> int:
	"""Get unit current HP - READ-ONLY"""
	var stats_comp = get_unit_component(unit_id, "stats")
	return stats_comp.current_hp if stats_comp else 0

func get_unit_current_exp(unit_id: String) -> int:
	"""Get unit current experience - READ-ONLY"""
	var stats_comp = get_unit_component(unit_id, "stats")
	return stats_comp.current_exp if stats_comp else 0

func is_unit_alive_hp(unit_id: String) -> bool:
	"""Check if unit is alive based on HP - READ-ONLY"""
	var stats_comp = get_unit_component(unit_id, "stats")
	return stats_comp.current_hp > 0 if stats_comp else false

# =============================================================================
# BATCH OPERATION HELPERS - Use components efficiently
# =============================================================================

func get_units_by_bloodline(bloodline_id: String) -> Array[String]:
	"""Get all units with specific bloodline - uses identity components"""
	var units_with_bloodline: Array[String] = []
	
	for unit_id in get_recruited_units():
		var identity_comp = get_unit_component(unit_id, "identity")
		if identity_comp and identity_comp.bloodline_id == bloodline_id:
			units_with_bloodline.append(unit_id)
	
	return units_with_bloodline

func get_available_bloodlines() -> Array[String]:
	"""Get list of all bloodlines present in roster - uses identity components"""
	var bloodlines: Array[String] = []
	
	for unit_id in get_recruited_units():
		var identity_comp = get_unit_component(unit_id, "identity")
		if identity_comp and not identity_comp.bloodline_id.is_empty():
			if not bloodlines.has(identity_comp.bloodline_id):
				bloodlines.append(identity_comp.bloodline_id)
	
	return bloodlines

func get_units_with_invalid_identity() -> Array[String]:
	"""Get units with invalid identity data - batch validation"""
	var invalid_units: Array[String] = []
	
	for unit_id in get_recruited_units():
		var identity_comp = get_unit_component(unit_id, "identity")
		if not identity_comp or not identity_comp.has_valid_data():
			invalid_units.append(unit_id)
	
	return invalid_units

# =============================================================================
# ENHANCED DISPLAY DATA - FIXED for proper separation of concerns
# =============================================================================
func get_unit_display_data(unit_id: String) -> Dictionary:
	"""Get unit data formatted for UI display - FIXED to only show owned data"""
	var unit_state = get_unit_state(unit_id)
	var status = get_unit_status(unit_id)
	
	if not unit_state or not status:
		return {}
	
	# Get components
	var identity_comp = unit_state.get_identity_component()
	var stats_comp = unit_state.get_stats_component()
	var abilities_comp = unit_state.get_abilities_component()
	var hearts_comp = unit_state.get_charm_hearts_component()
	var job_comp = unit_state.get_job_component()
	var equip_comp = unit_state.get_equipment_component()
	
	var result = {
		"unit_id": unit_id,
		"recruited": status.recruited,
		"story_character": status.story_character,
		"lifecycle_status": UnitLifecycleStatus.keys()[status.lifecycle_status],
		"availability": UnitAvailability.keys()[status.availability],
		"notes": status.notes
	}
	
	# Identity data - direct property access
	if identity_comp:
		result["identity"] = {
			"display_name": identity_comp.get_display_name(),
			"unit_name": identity_comp.unit_name,
			"unit_title": identity_comp.unit_title,
			"portrait": identity_comp.get_safe_portrait(),
			"icon": identity_comp.icon,
			"bloodline_id": identity_comp.bloodline_id,
			"bloodline_name": identity_comp.get_bloodline_name(),
			"is_recruitable": identity_comp.is_recruitable,
			"has_valid_data": identity_comp.has_valid_data()
		}
		result["name"] = identity_comp.unit_name if identity_comp.unit_name else identity_comp.get_display_name()
	else:
		result["name"] = unit_id
	
	# Stats data - READ-ONLY, direct property access
	if stats_comp:
		result["level"] = stats_comp.level
		result["hp"] = {
			"current": stats_comp.current_hp,
			"max": stats_comp.max_hp
		}
		result["is_alive"] = stats_comp.current_hp > 0
		result["exp"] = {
			"current": stats_comp.current_exp
			# REMOVED: to_next, can_level_up - ArmyManager doesn't handle leveling logic
		}
	else:
		result["level"] = 1
		result["hp"] = {"current": 0, "max": 0}
		result["is_alive"] = false
		result["exp"] = {"current": 0}
	# REMOVED: position data - Position components only store footprint_size
	# Position during battle is handled by BattlePositionManager, not stored here
	
	# Job data - direct property access
	if job_comp:
		result["job"] = {
			"current_job_id": job_comp.current_job_id,
			"default_job_id": job_comp.default_job_id
		}
	
	# Abilities data - direct property access
	if abilities_comp:
		result["abilities"] = {
			"learned_active": abilities_comp.learned_active_abilities.size(),
			"learned_passive": abilities_comp.learned_passive_abilities.size(),
			"equipped_active": abilities_comp.equipped_active_abilities.size(),
			"equipped_passive": abilities_comp.equipped_passive_abilities.size()
		}
	else:
		result["abilities"] = {
			"learned_active": 0,
			"learned_passive": 0,
			"equipped_active": 0,
			"equipped_passive": 0
		}
	
	# Charm hearts data - direct property access
	if hearts_comp:
		result["charm_hearts"] = {
			"current": hearts_comp.current_hearts,
			"max": hearts_comp.max_hearts,
			"cap": hearts_comp.heart_cap
		}
	else:
		result["charm_hearts"] = {
			"current": 0,
			"max": 0,
			"cap": 0
		}
	
	# Equipment data - direct property access
	if equip_comp:
		result["equipment"] = {
			"blood_item": equip_comp.equipped_blood_item,
			"accessories": equip_comp.equipped_accessories
		}
	else:
		result["equipment"] = {
			"blood_item": null,
			"accessories": []
		}
	
	return result
# =============================================================================
# EQUIPMENT OPERATIONS - Delegate to UnitEquipComponent
# =============================================================================
func equip_blood_item(unit_id: String, item: BloodItem) -> bool:
	"""Equip blood item to unit - delegates to component"""
	var equip_comp = get_unit_component(unit_id, "equipment")
	if not equip_comp:
		return false
	
	# Store the item directly
	equip_comp.equipped_blood_item = item
	
	# Emit EventBus signal for other systems
	if EventBus.has_signal("equipment_equipped"):
		EventBus.equipment_equipped.emit(unit_id, "blood_item", item)
	
	return true

func unequip_blood_item(unit_id: String) -> bool:
	"""Unequip blood item from unit - delegates to component"""
	var equip_comp = get_unit_component(unit_id, "equipment")
	if not equip_comp:
		return false
	
	var old_item = equip_comp.equipped_blood_item
	equip_comp.equipped_blood_item = null
	
	# Emit EventBus signal
	if EventBus.has_signal("equipment_unequipped"):
		EventBus.equipment_unequipped.emit(unit_id, "blood_item")
	
	return old_item != null

func equip_accessory(unit_id: String, item: ItemData, slot_index: int) -> bool:
	"""Equip accessory to specific slot - delegates to component"""
	var equip_comp = get_unit_component(unit_id, "equipment")
	if not equip_comp:
		return false
	
	if slot_index < 0 or slot_index >= equip_comp.equipped_accessories.size():
		return false
	
	# Store the item
	equip_comp.equipped_accessories[slot_index] = item
	
	# Emit EventBus signal
	if EventBus.has_signal("equipment_equipped"):
		EventBus.equipment_equipped.emit(unit_id, "accessory_%d" % slot_index, item)
	
	return true

func unequip_accessory(unit_id: String, slot_index: int) -> bool:
	"""Unequip accessory from specific slot - delegates to component"""
	var equip_comp = get_unit_component(unit_id, "equipment")
	if not equip_comp:
		return false
	
	if slot_index < 0 or slot_index >= equip_comp.equipped_accessories.size():
		return false
	
	var old_item = equip_comp.equipped_accessories[slot_index]
	equip_comp.equipped_accessories[slot_index] = null
	
	# Emit EventBus signal
	if EventBus.has_signal("equipment_unequipped"):
		EventBus.equipment_unequipped.emit(unit_id, "accessory_%d" % slot_index)
	
	return old_item != null
# =============================================================================
# ABILITIES MANAGEMENT HELPERS - READ-ONLY ACCESS
# =============================================================================
func get_unit_abilities_summary(unit_id: String) -> Dictionary:
	"""Get detailed abilities summary for a unit - READ-ONLY"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return {}
	
	return {
		"learned_active": abilities_comp.learned_active_abilities,
		"learned_passive": abilities_comp.learned_passive_abilities, 
		"equipped_active": abilities_comp.equipped_active_abilities,
		"equipped_passive": abilities_comp.equipped_passive_abilities,
		"learned_active_count": abilities_comp.learned_active_abilities.size(),
		"learned_passive_count": abilities_comp.learned_passive_abilities.size(),
		"equipped_active_count": abilities_comp.equipped_active_abilities.size(),
		"equipped_passive_count": abilities_comp.equipped_passive_abilities.size()
	}

func can_unit_learn_ability(unit_id: String, ability_id: String, is_active: bool) -> bool:
	"""Check if unit can learn a specific ability - READ-ONLY check"""
	var abilities_comp = get_unit_component(unit_id, "abilities")
	if not abilities_comp:
		return false
	
	# Use direct array checking instead of method calls
	if is_active:
		return not ability_id in abilities_comp.learned_active_abilities
	else:
		return not ability_id in abilities_comp.learned_passive_abilities
