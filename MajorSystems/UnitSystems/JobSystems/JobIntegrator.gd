# ============================================================================
# SYSTEM: JobIntegrator.gd (Simplified & Focused)
# ============================================================================
extends RefCounted
class_name JobIntegrator

# ============================================================================
# 🎯 ARCHITECTURE OVERVIEW - READ THIS BEFORE MODIFYING!
# ============================================================================
#
# JobIntegrator is the GAME LOGIC LAYER for job operations
#
# WHAT JOBINTEGRATOR DOES:
# ✅ Bridge between components and external systems
# ✅ Handle complex job operations (level-ups, growth rates)
# ✅ Provide error handling and fallbacks
# ✅ Offer convenience methods for UI and gameplay
# ✅ Validate job operations across the system
#
# WHAT JOBINTEGRATOR DOES NOT DO:
# ❌ Store job data (that's UnitJobComponent's job)
# ❌ Load job resources (that's JobManager's job)  
# ❌ Basic getters/setters (use component directly)
#
# DATA FLOW:
# GameUnitState → UnitJobComponent (data) → JobIntegrator (logic) → JobManager (resources)
#
# WHEN TO USE WHAT:
# 
# Use UnitJobComponent directly for:
# - job_comp.set_job("magi")  
# - job_comp.get_current_job()
# - job_comp.has_job_changed()
# - Template initialization
# - Save/load operations
#
# Use JobIntegrator for:
# - JobIntegrator.level_up_unit(unit_state)
# - JobIntegrator.get_growth_rates(unit_state) 
# - JobIntegrator.get_job_display_name(unit_state)
# - JobIntegrator.change_job(unit_state, "magi") // with validation
# - Any UI or gameplay that needs job info
#
# Use JobManager directly for:
# - JobManager.get_job_data("magi")
# - JobManager.get_all_job_ids()
# - Resource management
#
# RESPONSIBILITY SEPARATION:
# - UnitJobComponent = Fast data access, no dependencies
# - JobIntegrator = Game logic, error handling, convenience  
# - JobManager = Resource loading and validation
#
# ============================================================================

# ============================================================================
# PURPOSE: Static utility methods for job operations across the game
# - Level-up growth calculations
# - Job validation & error handling  
# - Consistent interface for UI/gameplay systems
# ============================================================================

const DEFAULT_JOB_ID = "allrounder"

# ============================================================================
# CORE JOB ACCESS (with error handling)
# ============================================================================

static func get_current_job_id(unit_state: GameUnitState) -> String:
	"""Get current job ID with fallback"""
	var job_comp = unit_state.get_job_component()
	if not job_comp:
		push_error("JobIntegrator: No job component for unit %s" % unit_state.unit_id)
		return DEFAULT_JOB_ID
	
	var job_id = job_comp.get_current_job()
	return job_id if job_id != "" else DEFAULT_JOB_ID

static func get_current_job_data(unit_state: GameUnitState) -> Resource:
	"""Get current JobData resource with validation"""
	var job_id = get_current_job_id(unit_state)
	var job_data = JobManager.get_job_data(job_id)
	
	if not job_data:
		push_error("JobIntegrator: Failed to load job data for %s" % job_id)
		return JobManager.get_job_data(DEFAULT_JOB_ID)
	
	return job_data

static func get_job_display_name(unit_state: GameUnitState) -> String:
	"""Get display name with fallback"""
	var job_data = get_current_job_data(unit_state)
	return job_data.display_name if job_data else "Unknown Job"

# ============================================================================
# JOB ASSIGNMENT (with validation)
# ============================================================================

static func change_job(unit_state: GameUnitState, new_job_id: String) -> bool:
	"""Change unit's job with full validation"""
	# Validate job exists
	if not JobManager.has_job_data(new_job_id):
		push_warning("JobIntegrator: Invalid job ID '%s'" % new_job_id)
		return false
	
	# Get job component
	var job_comp = unit_state.get_job_component()
	if not job_comp:
		push_error("JobIntegrator: No job component for unit %s" % unit_state.unit_id)
		return false
	
	# Apply change
	job_comp.set_job(new_job_id)
	print("JobIntegrator: Changed %s job to %s" % [unit_state.unit_id, new_job_id])
	return true

static func reset_to_default_job(unit_state: GameUnitState) -> bool:
	"""Reset unit to their default job"""
	var job_comp = unit_state.get_job_component()
	if not job_comp:
		return false
	
	job_comp.reset_to_default_job()
	return true

# ============================================================================
# GROWTH RATE INTEGRATION (main value of JobIntegrator)
# ============================================================================

static func get_growth_rates(unit_state: GameUnitState) -> Dictionary:
	"""Get all growth rates for current job"""
	var job_data = get_current_job_data(unit_state)
	if not job_data or not "growth_rates" in job_data:
		return {}
	
	return job_data.growth_rates.duplicate()

static func get_growth_rate(unit_state: GameUnitState, stat_name: String) -> float:
	"""Get specific stat growth rate"""
	var growth_rates = get_growth_rates(unit_state)
	return growth_rates.get(stat_name, 0.0)


# ============================================================================
# QUERY METHODS (convenience)
# ============================================================================

static func get_available_jobs() -> Array[String]:
	"""Get all available job IDs"""
	return JobManager.get_all_job_ids()

static func get_job_info(unit_state: GameUnitState) -> Dictionary:
	"""Get comprehensive job information"""
	var job_comp = unit_state.get_job_component()
	if not job_comp:
		return {}
	
	return {
		"current_job_id": get_current_job_id(unit_state),
		"current_job_name": get_job_display_name(unit_state),
		"default_job_id": job_comp.get_default_job(),
		"has_changed": job_comp.has_job_changed(),
		"available_jobs": get_available_jobs(),
		"growth_rates": get_growth_rates(unit_state)
	}

# ============================================================================
# VALIDATION & DEBUG
# ============================================================================

static func validate_unit_job(unit_state: GameUnitState) -> bool:
	"""Validate unit's job setup"""
	var job_comp = unit_state.get_job_component()
	if not job_comp:
		return false
	
	var current_job = job_comp.get_current_job()
	var default_job = job_comp.get_default_job()
	
	# Check both jobs are valid
	if not JobManager.has_job_data(current_job):
		push_error("JobIntegrator: Invalid current job '%s' for unit %s" % [current_job, unit_state.unit_id])
		return false
	
	if not JobManager.has_job_data(default_job):
		push_error("JobIntegrator: Invalid default job '%s' for unit %s" % [default_job, unit_state.unit_id])
		return false
	
	return true

static func debug_unit_job(unit_state: GameUnitState) -> void:
	"""Print debug info about unit's job"""
	print("=== JOB DEBUG: %s ===" % unit_state.unit_id)
	var info = get_job_info(unit_state)
	for key in info:
		print("  %s: %s" % [key, info[key]])
	print("========================")
