# ============================================================================
# STATS SYSTEM ARCHITECTURE
# ============================================================================
# This is a two-layer stats system designed for performance and clean separation:
#
# LAYER 1: UnitStatsComponent (RefCounted - Pure Logic)
# - Handles all mathematical calculations, modifier management, and caching
# - Uses dirty-flag system: only recalculates stats when modifiers change
# - Applies modifiers in mathematical order: Override → Multiply → Add
# - No Godot dependencies, making it fast and testable
#
# LAYER 2: BattleStatsNode (Node - Godot Integration) 
# - Wraps the logic component and manages signal emission
# - Tracks previous values to detect exactly what changed
# - Emits precise signals (stat_changed, hp_changed, level_up) for reactive UI
# - Handles turn system integration and modifier expiration
#
# USAGE PATTERN:
# 1. Modify stats through BattleStatsNode methods (add_modifier, modify_hp, etc.)
# 2. Node delegates to UnitStatsComponent for calculations
# 3. Node compares old vs new values and emits change signals
# 4. UI/Battle systems react to signals without needing to poll for changes
#
# PERFORMANCE: Only dirty stats are recalculated, modifiers are grouped by stat,
# and all calculations use cached values until something actually changes.
# ============================================================================

# =============================================================================
# 🏗️ GAMEUNITSTATE - Single Unit Component Container + Template Initialization
# =============================================================================

class_name GameUnitState
extends RefCounted

# =============================================================================
# 📋 SINGLE UNIT STORAGE
# =============================================================================
var unit_id: String = ""
var _components: Dictionary = {}  # component_type -> Component (single instance)

# Component registry - what components exist and their classes
var _component_registry: Dictionary = {
	"identity": {"class": UnitIdentityComponent, "active": true},
	"position": {"class": UnitPositionComponent, "active": true},
	"stats": {"class": UnitStatsComponent, "active": true},
	"job": {"class": UnitJobComponent, "active": true},
	"romance": {"class": UnitRomanceComponent, "active": true},
	"equipment": {"class": UnitEquipComponent, "active": true},
	"abilities": {"class": UnitAbilitiesComponent, "active": true},
	"faction": {"class": UnitFactionComponent, "active": true},
	"charm_hearts": {"class": UnitCharmHeartsComponent, "active": true},
	"bond": {"class": UnitBondComponent, "active": true},
	"runtime": {"class": UnitRuntimeComponent, "active": true},
	"status": {"class": UnitStatusComponent, "active": true},
	"lifecycle": {"class": UnitLifecycleComponent, "active": true},
	"memory": {"class": UnitMemoryComponent, "active": true},
	"pregnancy": {"class": UnitPregnancyComponent, "active": true},
	"ai": {"class": UnitAIComponent, "active": true}
}

# =============================================================================
# 🏗️ INITIALIZATION
# =============================================================================
# GameUnitState.gd
func _init(target_unit_id: String = "", skip_create: bool = false):
	unit_id = target_unit_id
	if not skip_create:
		_create_all_components()

func _create_all_components():
	"""Create all active components for this unit"""
	print("🏗️ GameUnitState: Creating components for unit: %s" % unit_id)
	
	for component_type: String in _component_registry.keys():
		var config: Dictionary = _component_registry[component_type]
		if config.get("active", false):
			var component_class = config.get("class", null)
			if component_class:
				var component = component_class.new()
				component.unit_id = unit_id
				_components[component_type] = component

# =============================================================================
# 🎯 STANDARD TEMPLATE INITIALIZATION INTERFACE
# =============================================================================
func initialize_from_template(template: UnitD2) -> bool:
	"""STANDARD INTERFACE: Initialize all components from template"""
	print("🏗️ GameUnitState: Initializing %s from template" % unit_id)
	
	var success = true
	var failed_components = []
	
	# Initialize each component based on its capabilities
	for component_type in get_active_component_types():
		var component = _get_component(component_type)
		if component:
			if not _setup_component(component, component_type, template):
				success = false
				failed_components.append(component_type)
				push_error("GameUnitState: Failed to initialize %s component" % component_type)
	
	if failed_components.size() > 0:
		push_error("GameUnitState: Failed components: %s" % failed_components)
	
	return success

func _setup_component(component, component_type: String, template: UnitD2) -> bool:
	"""Setup individual component - respects component's preferred initialization method"""
	
	# First: Check if component wants to handle its own initialization
	if component.has_method("initialize_from_template"):
		var component_data = _get_template_data_for_component(component_type, template)
		print("  🧩 %s component self-initializing" % component_type)
		return component.initialize_from_template(component_data)
	
	# Second: GameUnitState handles basic setup for simple components
	print("  🔧 %s component basic setup" % component_type)
	return _basic_component_setup(component, component_type, template)

func _get_template_data_for_component(component_type: String, template: UnitD2) -> Dictionary:
	"""Extract relevant template data for specific component"""
	match component_type:
		"identity":
			if template and template.identity_component:
				return template.identity_component.to_runtime_data()
			else:
				return {"unit_name": template.name if template and template.name else unit_id}
		
		"stats":
			return {"stats_template": template.stats_template} if template and template.stats_template else {}
		
		"job":
			if template and template.job_component:
				return {"job_id": template.job_component.job_id}
			else:
				return {"job_id": "allrounder"}
		
		"romance":
			return template.romance_component.to_runtime_data() if template and template.romance_component else {}
		
		"abilities":
			# Remove the non-existent abilities_component check
			# Only use starting_abilities which exists in your UnitD2
			if template and template.starting_abilities:
				if template.starting_abilities.has_method("to_runtime_data"):
					return template.starting_abilities.to_runtime_data()
				else:
					# Handle case where starting_abilities is just data
					return _convert_starting_abilities_to_template_data(template.starting_abilities)
			else:
				# Empty initialization (component will use defaults)
				return {}
		
		"equipment":
			return template.equipment_template.to_runtime_data() if template and template.equipment_template else {}
		
		"ai":
			return template.ai_component.to_runtime_data() if template and template.ai_component else {}
		
		"position":
			return template.create_position_init_data() if template else {}
		
		"charm_hearts":
			var unit_data = {}
			if template:
				if template.charm_hearts_template:
					unit_data["charm_hearts"] = template.charm_hearts_template.to_runtime_data()
				if template.stats_template:
					unit_data["stats"] = template.stats_template
				if template.job_component:
					unit_data["job_id"] = template.job_component.job_id
			return unit_data
		
		"faction":
			return {"template": template} if template else {}
		
		_:
			return {}

func _basic_component_setup(component, component_type: String, template: UnitD2) -> bool:
	"""Basic setup for components that don't self-initialize"""
	match component_type:
		"identity":
			component.unit_name = template.name if template and template.name else unit_id
			component.unit_title = ""
			component.bloodline_id = ""
			component.is_recruitable = true
			return true
		
		"stats":
			# Use the clean UnitStatsComponent interface
			if template and template.stats_template:
				var template_data = {"stats_template": template.stats_template}
				return component.initialize_from_template(template_data)
			else:
				# Minimal setup for no template - component has sensible defaults
				# Just ensure unit_id is set (already done in _create_all_components)
				return true
		
		"job":
			var job_id = "allrounder"
			if template and template.job_component:
				job_id = template.job_component.job_id
			
			component.default_job_id = job_id
			component.current_job_id = job_id
			
			if component.has_method("initialize_runtime_fields"):
				component.initialize_runtime_fields()
			return true
		
		_:
			# Other components (runtime, status, memory, bond, pregnancy) start with defaults
			return true

# =============================================================================
# 🎯 COMPONENT ACCESS - No changes needed
# =============================================================================
func _get_component(component_type: String):
	"""Get component by type"""
	if not _components.has(component_type):
		push_error("GameUnitState: No %s component for unit '%s'" % [component_type, unit_id])
		return null
	return _components[component_type]

func _set_component(component_type: String, component) -> void:
	"""Set component by type"""
	_components[component_type] = component
	if component and "unit_id" in component:
		component.unit_id = unit_id

# [All the existing getter methods remain unchanged]
func get_identity_component() -> UnitIdentityComponent:
	return _get_component("identity")

func get_position_component() -> UnitPositionComponent:
	return _get_component("position")

func get_stats_component() -> UnitStatsComponent:
	return _get_component("stats")

func get_job_component() -> UnitJobComponent:
	return _get_component("job")

func get_romance_component() -> UnitRomanceComponent:
	return _get_component("romance")

func get_equipment_component() -> UnitEquipComponent:
	return _get_component("equipment")

func get_abilities_component() -> UnitAbilitiesComponent:
	return _get_component("abilities")

func get_faction_component() -> UnitFactionComponent:
	return _get_component("faction")

func get_charm_hearts_component() -> UnitCharmHeartsComponent:
	return _get_component("charm_hearts")

func get_bond_component() -> UnitBondComponent:
	return _get_component("bond")

func get_runtime_component() -> UnitRuntimeComponent:
	return _get_component("runtime")

func get_status_component() -> UnitStatusComponent:
	return _get_component("status")

func get_memory_component() -> UnitMemoryComponent:
	return _get_component("memory")

func get_pregnancy_component() -> UnitPregnancyComponent:
	return _get_component("pregnancy")

func get_ai_component() -> UnitAIComponent:
	return _get_component("ai")
# [All utility methods remain unchanged]
func get_active_component_types() -> Array[String]:
	"""Get list of all active component types"""
	var active_types: Array[String] = []
	for component_type: String in _component_registry.keys():
		var config: Dictionary = _component_registry[component_type]
		if config.get("active", false):
			active_types.append(component_type)
	return active_types
func get_current_faction() -> String:
	"""
	Safely gets the ID of the unit's current faction from its component.
	Returns "neutral" if the component doesn't exist.
	"""
	var faction_comp = get_faction_component() # Step 1: Get the component
	
	if faction_comp: # Step 2: Safety Check
		# Step 3: Call the component's own method and return the data
		return faction_comp.get_faction()
	
	# Step 4: Return a safe default value if the component is missing
	push_warning("Unit %s is missing a FactionComponent." % unit_id)
	return "neutral"
	
func has_component(component_type: String) -> bool:
	"""Check if this unit has a specific component"""
	return _components.has(component_type)

# [Serialization methods remain unchanged]
func get_all_components() -> Dictionary:
	"""Get all components for external serialization"""
	return _components.duplicate()

func set_all_components(components: Dictionary) -> void:
	"""Set all components from external deserialization"""
	_components = components
	for component_type in _components:
		var component = _components[component_type]
		if component and "unit_id" in component:
			component.unit_id = unit_id
func _convert_starting_abilities_to_template_data(starting_abilities) -> Dictionary:
	"""Convert starting abilities data to template format expected by UnitAbilitiesComponent"""
	
	# If starting_abilities is already a Dictionary in the right format
	if starting_abilities is Dictionary:
		return starting_abilities
	
	# If it's a resource with properties, extract them
	var template_data = {}
	
	if "learned_active_abilities" in starting_abilities:
		template_data["learned_active_ability_ids"] = starting_abilities.learned_active_abilities
	if "learned_passive_abilities" in starting_abilities:
		template_data["learned_passive_ability_ids"] = starting_abilities.learned_passive_abilities
	if "equipped_active_abilities" in starting_abilities:
		template_data["equipped_active_ability_ids"] = starting_abilities.equipped_active_abilities
	if "equipped_passive_abilities" in starting_abilities:
		template_data["equipped_passive_ability_ids"] = starting_abilities.equipped_passive_abilities
	
	return template_data
