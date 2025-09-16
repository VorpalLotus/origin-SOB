# === SYSTEM: JobManager.gd (Static Version - Fixed for Typed Arrays) ===
# === Purpose ===
# Simple static registry for the 5 growth rate templates
# No instances needed - just static data access
# ============================================================================
extends RefCounted
class_name JobManager

# ============================================================================
# STATIC JOB REGISTRY - No instances needed
# ============================================================================
static var _jobs: Dictionary = {
	"healer": preload("res://MajorSystems/UnitSystems/Jobs/Healer.tres"),
	"attacker": preload("res://MajorSystems/UnitSystems/Jobs/Attacker.tres"),
	"magi": preload("res://MajorSystems/UnitSystems/Jobs/Magi.tres"),
	"defender": preload("res://MajorSystems/UnitSystems/Jobs/Defender.tres"),
	"allrounder": preload("res://MajorSystems/UnitSystems/Jobs/Allrounder.tres")
}

# ============================================================================
# STATIC METHODS - No instance required (FIXED for typed arrays)
# ============================================================================

static func get_job_data(job_id: String) -> JobData:
	"""Get job data by ID"""
	return _jobs.get(job_id)

static func has_job_data(job_id: String) -> bool:
	"""Check if job exists"""
	return _jobs.has(job_id)

static func get_all_jobs() -> Array[JobData]:
	"""Get all 5 jobs - FIXED for typed arrays"""
	var job_list: Array[JobData] = []
	for job_data in _jobs.values():
		job_list.append(job_data)
	return job_list

static func get_all_job_ids() -> Array[String]:
	"""Get all job IDs - FIXED for typed arrays"""
	var job_ids: Array[String] = []
	for key in _jobs.keys():
		job_ids.append(key)
	return job_ids

static func get_job_count() -> int:
	"""Always returns 5"""
	return _jobs.size()

# JobManager.gd - simplified since no conversion needed
static func get_growth_rates_for_job(job_id: String) -> Dictionary:
	"""Get growth rates for a specific job"""
	var job_data = get_job_data(job_id)
	if not job_data:
		return {}
	return job_data.get_all_growth_rates()

static func get_job_stat_modifiers(job_id: String) -> Dictionary:
	"""Get stat modifiers for StatCalculator compatibility"""
	# For growth-only jobs, return empty dict
	# Growth is handled through UnitStatsComponent's level system
	return {}

static func get_job_display_name(job_id: String) -> String:
	"""Get display name for a job"""
	var job_data = get_job_data(job_id)
	if not job_data:
		return job_id.capitalize()
	
	if job_data.has("display_name"):
		return job_data.display_name
	else:
		return job_id.capitalize()

static func get_job_description(job_id: String) -> String:
	"""Get description for a job"""
	var job_data = get_job_data(job_id)
	if not job_data:
		return "Unknown job"
	
	if job_data.description != "":
		return job_data.description
	else:
		return "No description available"

# ============================================================================
# VALIDATION METHODS
# ============================================================================

static func validate_all_jobs() -> bool:
	"""Validate that all jobs loaded correctly"""
	var issues: Array[String] = []
	
	for job_id in _jobs.keys():
		var job_data = _jobs[job_id]
		if not job_data:
			issues.append("Failed to load job: %s" % job_id)
			continue
		
		# Validate job has required properties
		if not job_data.has("display_name"):
			issues.append("Job %s missing display_name" % job_id)
		
		if not job_data.has("growth_rates"):
			issues.append("Job %s missing growth_rates" % job_id)
	
	if issues.size() > 0:
		print("JobManager validation issues:")
		for issue in issues:
			print("  %s" % issue)
		return false
	
	return true

static func get_jobs_with_stat_growth(stat_name: String, min_growth: float = 0.0) -> Array[String]:
	"""Get jobs that have growth in a specific stat - FIXED for typed arrays"""
	var matching_jobs: Array[String] = []
	
	for job_id in _jobs.keys():
		var growth_rates = get_growth_rates_for_job(job_id)
		if growth_rates.has(stat_name):
			var growth_rate = growth_rates[stat_name]
			if growth_rate >= min_growth:
				matching_jobs.append(job_id)
	
	return matching_jobs

# ============================================================================
# STATIC DEBUG METHODS
# ============================================================================

static func list_jobs() -> void:
	"""Debug: print all jobs"""
	print("=== Available Growth Templates (Static) ===")
	for job_id in _jobs.keys():
		var job_data = _jobs[job_id]
		if job_data:
			var display_name = get_job_display_name(job_id)
			print("✅ %s: %s" % [job_id, display_name])
		else:
			print("❌ %s: Failed to load" % job_id)
	print("==========================================")

static func debug_job_growth_rates(job_id: String) -> void:
	"""Debug: print growth rates for a job"""
	var job_data = get_job_data(job_id)
	if not job_data:
		print("❌ Job not found: %s" % job_id)
		return
	
	var display_name = get_job_display_name(job_id)
	print("=== %s Growth Rates ===" % display_name)
	
	var growth_rates = get_growth_rates_for_job(job_id)
	for stat in growth_rates:
		print("  %s: %.1f%%" % [stat, growth_rates[stat] * 100])
	print("=======================")

static func debug_job_stat_modifiers(job_id: String) -> void:
	"""Debug: print stat modifiers for a job"""
	var modifiers = get_job_stat_modifiers(job_id)
	var display_name = get_job_display_name(job_id)
	print("=== %s Stat Modifiers ===" % display_name)
	if modifiers.is_empty():
		print("  No flat stat modifiers (growth-only job)")
	else:
		for stat in modifiers:
			print("  %s: +%d" % [stat, modifiers[stat]])
	print("========================")

static func debug_all_jobs() -> void:
	"""Debug: print comprehensive info for all jobs"""
	print("=== ALL JOBS DEBUG ===")
	for job_id in get_all_job_ids():
		debug_job_growth_rates(job_id)
		print()
	print("======================")

# ============================================================================
# UTILITY METHODS
# ============================================================================

static func get_job_ids_sorted() -> Array[String]:
	"""Get job IDs sorted alphabetically - FIXED for typed arrays"""
	var job_ids: Array[String] = get_all_job_ids()
	job_ids.sort()
	return job_ids

static func get_random_job_id() -> String:
	"""Get a random job ID"""
	var job_ids = get_all_job_ids()
	if job_ids.is_empty():
		return "allrounder"
	
	var random_index = randi() % job_ids.size()
	return job_ids[random_index]

static func is_valid_job_id(job_id: String) -> bool:
	"""Check if a job ID is valid (alias for has_job_data)"""
	return has_job_data(job_id)

static func get_stat_name_from_key(stat_key: int) -> String:
	"""Get human-readable stat name from StatKeys enum"""
	# Try to use StatKeys if it has a key_to_name method
	# Since we can't call has_method on a static class, we'll try/catch
	if StatKeys:
		# Assume StatKeys has a key_to_name static method
		# If your StatKeys doesn't have this, you'll need to implement it
		return StatKeys.key_to_name(stat_key)
	else:
		# Fallback for common stat keys
		match stat_key:
			0: return "HP"
			1: return "Power"
			2: return "Defense"  
			3: return "Magica"
			4: return "Intellect"
			5: return "Ego"
			6: return "Speed"
			7: return "Luck"
			8: return "Movement"
			_: return "Unknown Stat"
