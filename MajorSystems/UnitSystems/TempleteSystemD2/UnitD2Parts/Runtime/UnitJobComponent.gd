# ============================================================================
# SYSTEM: UnitJobComponent.gd (Simplified - Data Storage Only)
# ============================================================================
extends RefCounted
class_name UnitJobComponent

# ============================================================================
# 📋 ARCHITECTURE OVERVIEW - READ THIS BEFORE MODIFYING!
# ============================================================================
#
# This component is INTENTIONALLY SIMPLE - it only stores job data!
# 
# WHAT THIS COMPONENT DOES:
# ✅ Store job IDs (current_job_id, default_job_id)
# ✅ Change jobs with basic validation  
# ✅ Initialize from templates
# ✅ Provide save/load data
# ✅ Basic component interface methods
#
# WHAT THIS COMPONENT DOES NOT DO:
# ❌ Load JobData resources (use JobManager.get_job_data())
# ❌ Calculate growth rates (use JobIntegrator.get_growth_rates())  
# ❌ Handle level-up logic (use JobIntegrator.level_up_unit())
# ❌ Get job display names (use JobIntegrator.get_job_display_name())
# ❌ Complex error handling (JobIntegrator handles missing data)
# ❌ Cache job resources (JobManager handles this)
#
# WHY THIS SEPARATION?
# - Component = Pure data storage, fast, predictable
# - JobIntegrator = Game logic, error handling, convenience methods
# - JobManager = Resource loading and management
#
# USAGE EXAMPLES:
# 
# // Data operations (use component directly):
# job_comp.set_job("magi")
# var current = job_comp.get_current_job()
# var changed = job_comp.has_job_changed()
#
# // Game operations (use JobIntegrator):  
# var growth_rates = JobIntegrator.get_growth_rates(unit_state)
# var gains = JobIntegrator.level_up_unit(unit_state)
# var name = JobIntegrator.get_job_display_name(unit_state)
#
# ⚠️  DON'T ADD BACK:
# - get_job_data() methods
# - get_job_name() methods  
# - Growth rate calculations
# - Resource caching
# - Complex validation logic
# 
# If you need those features, put them in JobIntegrator instead!
#
# ============================================================================

# ============================================================================
# JOB ASSIGNMENT - RUNTIME DATA
# ============================================================================
var default_job_id: String = "allrounder"
var current_job_id: String = "allrounder"
var unit_id: String = ""

# ============================================================================
# 🎯 STANDARD TEMPLATE INITIALIZATION INTERFACE
# ============================================================================

func initialize_from_template(template_data: Dictionary) -> bool:
	"""STANDARD INTERFACE: Initialize from template data provided by GameUnitState"""
	print("🏗️ UnitJobComponent: Initializing %s from template" % unit_id)
	
	# Extract job data from template
	var job_id = template_data.get("job_id", "allrounder")
	
	# Set both default and current to the template job
	default_job_id = job_id
	current_job_id = job_id
	
	# Validate the job ID exists
	if not _is_valid_job_id(job_id):
		print("⚠️ UnitJobComponent: Invalid job_id '%s' for unit %s, defaulting to 'allrounder'" % [job_id, unit_id])
		default_job_id = "allrounder"
		current_job_id = "allrounder"
	
	print("💼 UnitJobComponent: Initialized for %s - Job: %s" % [unit_id, current_job_id])
	return true

# ============================================================================
# JOB OPERATIONS (Core functionality only)
# ============================================================================
# Simple data manipulation - no resource loading or complex logic!

func set_job(job_id: String) -> bool:
	"""Change current job (with validation)"""
	if not _is_valid_job_id(job_id):
		print("⚠️ UnitJobComponent: Invalid job_id '%s' for unit %s" % [job_id, unit_id])
		return false
	
	var old_job = current_job_id
	current_job_id = job_id
	
	# Emit EventBus signal if available
	if EventBus and EventBus.has_signal("unit_job_changed"):
		EventBus.unit_job_changed.emit(unit_id, old_job, current_job_id)
	
	print("💼 UnitJobComponent: %s job changed %s → %s" % [unit_id, old_job, current_job_id])
	return true

func get_current_job() -> String:
	"""Get current job ID"""
	return current_job_id

func get_default_job() -> String:
	"""Get default job ID"""
	return default_job_id

func reset_to_default_job() -> bool:
	"""Reset current job to default job"""
	if current_job_id == default_job_id:
		return true  # Already at default
	
	return set_job(default_job_id)

func has_job_changed() -> bool:
	"""Check if current job differs from default job"""
	return current_job_id != default_job_id

# ============================================================================
# VALIDATION  
# ============================================================================
# Only validates data integrity - JobIntegrator handles complex error cases

func is_valid() -> bool:
	"""Validate job component data"""
	if not _is_valid_job_id(current_job_id):
		print("❌ UnitJobComponent: Invalid current_job_id '%s' for unit %s" % [current_job_id, unit_id])
		return false
	
	if not _is_valid_job_id(default_job_id):
		print("❌ UnitJobComponent: Invalid default_job_id '%s' for unit %s" % [default_job_id, unit_id])
		return false
	
	return true

func _is_valid_job_id(job_id: String) -> bool:
	"""Check if job ID exists in JobManager"""
	# Use JobManager to validate (assumes JobManager exists)
	if JobManager:
		return JobManager.has_job_data(job_id)
	
	# Fallback validation for known job IDs
	var valid_jobs = ["allrounder", "attacker", "defender", "healer", "magi"]
	return job_id in valid_jobs

# ============================================================================
# COMPONENT INTERFACE (Required by GameUnitState)
# ============================================================================

func get_component_type() -> String:
	"""Get component type for GameUnitState"""
	return "job"

func validate_component() -> bool:
	"""Validate component data integrity"""
	return is_valid()

# ============================================================================
# SERIALIZATION DATA
# ============================================================================
# Save/load only the essential data - no derived or cached data

func get_save_data() -> Dictionary:
	"""Get data for saving"""
	return {
		"default_job_id": default_job_id,
		"current_job_id": current_job_id
	}

func load_save_data(data: Dictionary) -> bool:
	"""Load data from save"""
	default_job_id = data.get("default_job_id", "allrounder")
	current_job_id = data.get("current_job_id", "allrounder")
	
	# Validate loaded data
	if not is_valid():
		print("⚠️ UnitJobComponent: Invalid save data for %s, resetting to allrounder" % unit_id)
		default_job_id = "allrounder"
		current_job_id = "allrounder"
		return false
	
	return true

# ============================================================================
# DEBUG (Minimal)
# ============================================================================  
# Basic debug only - JobIntegrator has the fancy debug methods

func debug_info() -> String:
	"""Get simple debug string"""
	var info = "Job: %s" % current_job_id
	if has_job_changed():
		info += " (default: %s)" % default_job_id
	return info

func print_info():
	"""Debug helper: print basic job info"""
	print("=== JOB COMPONENT: %s ===" % unit_id)
	print("Current: %s" % current_job_id)
	print("Default: %s" % default_job_id)
	print("Changed: %s" % has_job_changed())

# ============================================================================
# STATIC FACTORY METHODS
# ============================================================================
# These create new components - used by GameUnitState during unit creation

static func create_default_component(target_unit_id: String) -> UnitJobComponent:
	"""Create a component with default values"""
	var component = UnitJobComponent.new()
	component.unit_id = target_unit_id
	component.default_job_id = "allrounder"
	component.current_job_id = "allrounder"
	return component

static func create_component_from_template(target_unit_id: String, template_data: Dictionary) -> UnitJobComponent:
	"""Create component from template data"""
	var component = UnitJobComponent.new()
	component.unit_id = target_unit_id
	component.initialize_from_template(template_data)
	return component
