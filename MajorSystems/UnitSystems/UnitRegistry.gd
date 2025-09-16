# === SYSTEM: UnitRegistry.gd ===
# @role         Pure Phone Book - READ-ONLY unit lookups
# @purpose      Central registry for GameUnitState instances with read-only access
# @singleton    true (autoloaded)
# @scope        System-wide unit lookups
# @depends_on   GameUnitState instances
# @architecture NO business logic, NO organization, NO component lookups

extends Node

# CORE STORAGE - GAMEUNITSTATE INSTANCES ONLY
var unit_states: Dictionary = {}  # { unit_id: GameUnitState }

func _ready():
	print("📞 UnitRegistry: Pure phone book initialized. I only store and retrieve GameUnitState objects.")

# =============================================================================
# PHONE BOOK OPERATIONS - The core responsibility of this system
# =============================================================================

func register_unit_state(unit_id: String, game_unit_state_instance: GameUnitState) -> bool:
	"""
	Registers a GameUnitState instance with its unique ID.
	This is the primary way units become globally accessible.
	"""
	if unit_id.is_empty():
		push_error("❌ UnitRegistry: Attempted to register with an empty unit_id.")
		return false
	if not is_instance_valid(game_unit_state_instance):
		push_error("❌ UnitRegistry: Attempted to register an invalid GameUnitState instance for ID: %s" % unit_id)
		return false
	if unit_states.has(unit_id) and unit_states[unit_id] != game_unit_state_instance:
		print("⚠️ UnitRegistry: Overwriting unit state for %s with a different object!" % unit_id)
	
	unit_states[unit_id] = game_unit_state_instance
	print("📞 UnitRegistry: Registered unit state: %s" % unit_id)
	return true

func unregister_unit_state(unit_id: String) -> bool:
	"""
	Removes a GameUnitState instance from the registry.
	"""
	if not unit_states.has(unit_id):
		print("⚠️ UnitRegistry: Unit state not found for removal: %s" % unit_id)
		return false
	
	unit_states.erase(unit_id)
	print("📞 UnitRegistry: Unregistered unit state: %s" % unit_id)
	return true

func get_unit_state(unit_id: String) -> GameUnitState:
	"""
	Retrieves the GameUnitState instance for a given ID.
	This is the MAIN and ONLY function for retrieving unit data through the registry.
	Returns null if the unit is not found.
	"""
	return unit_states.get(unit_id, null)

func unit_exists(unit_id: String) -> bool:
	"""
	Checks if a unit ID is currently registered.
	"""
	return unit_states.has(unit_id)

func get_all_unit_ids() -> Array[String]:
	"""
	Returns an array of all currently registered unit IDs.
	"""
	return unit_states.keys()
	
func get_all_unit_states() -> Array[GameUnitState]:
	"""
	Returns an array of all currently registered GameUnitState instances.
	"""
	return unit_states.values()

func get_unit_count() -> int:
	"""
	Returns the total number of registered units.
	"""
	return unit_states.size()

# =============================================================================
# BATCH AND UTILITY OPERATIONS
# =============================================================================

func register_multiple_units(units_data: Dictionary) -> int:
	"""
	Registers multiple units from a dictionary of {unit_id: GameUnitState}.
	"""
	var success_count = 0
	for unit_id in units_data.keys():
		var unit_state = units_data[unit_id]
		if unit_state is GameUnitState:
			if register_unit_state(unit_id, unit_state):
				success_count += 1
		else:
			print("❌ UnitRegistry: Invalid GameUnitState provided for ID %s during batch registration." % unit_id)
	print("📞 UnitRegistry: Batch registered %d/%d units." % [success_count, units_data.size()])
	return success_count

func clear_all_data():
	"""
	Clears the entire registry. Useful for scene changes or game resets.
	"""
	unit_states.clear()
	print("🧹 UnitRegistry: Cleared all unit data.")

# =============================================================================
# DEBUG
# =============================================================================

func debug_registry_state():
	"""
	Prints the current state of the registry for debugging purposes.
	This no longer prints detailed stats, as the registry should not know about them.
	"""
	print("=== UNIT REGISTRY DEBUG (PHONE BOOK ONLY) ===")
	print("Total registered units: %d" % get_unit_count())
	print("--- Registered Unit IDs ---")
	if unit_states.is_empty():
		print("  (No units registered)")
	else:
		for unit_id in unit_states.keys():
			var state_instance = unit_states[unit_id]
			# Check if the instance is still valid
			var instance_status = "Valid Instance" if is_instance_valid(state_instance) else "!!! INVALID/FREED INSTANCE !!!"
			print("  - %s -> [%s]" % [unit_id, instance_status])
	print("===========================================")

# NOTE: All previous helper functions that accessed specific components or data
# (e.g., get_unit_hp, get_unit_name, get_unit_stats_component, get_unit_position)
# have been REMOVED. This enforces the pure "phone book" architecture. To get
# unit data, first call `get_unit_state(unit_id)` and then interact with the
# returned GameUnitState object.
