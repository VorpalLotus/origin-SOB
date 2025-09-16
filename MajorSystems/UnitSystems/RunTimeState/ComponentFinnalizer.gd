# === ComponentFinalizer.gd ===
# @purpose      Minimal post-creation component validation and dependency setup
# @singleton    false (used by GameUnitFactory)
# @scope        Unit creation finalization only
# @architecture Simplified - components handle their own validation

extends RefCounted
class_name ComponentFinalizer

# ============================================================================
# SIMPLIFIED FINALIZATION
# ============================================================================

static func finalize_unit_components(unit_id: String, game_unit_state: GameUnitState, template: Resource = null) -> bool:
	"""
	Minimal finalization: check core components exist and set up dependencies.
	Components are responsible for their own validation through initialize_from_template().
	"""
	print("🔧 ComponentFinalizer: Finalizing unit: %s" % unit_id)
	
	# Check core components exist
	var required_components = ["stats", "position", "job"]
	for component_type in required_components:
		if not game_unit_state.has_component(component_type):
			push_error("Missing required component: %s for unit %s" % [component_type, unit_id])
			return false
		
		var component = game_unit_state._get_component(component_type)
		if not component:
			push_error("Component %s is null for unit %s" % [component_type, unit_id])
			return false
	
	# Set up component dependencies
	_setup_component_dependencies(game_unit_state)
	
	print("✅ ComponentFinalizer: Unit %s finalized successfully" % unit_id)
	return true

# ============================================================================
# DEPENDENCY INJECTION
# ============================================================================

static func _setup_component_dependencies(game_unit_state: GameUnitState) -> void:
	"""Set up component references that need container access"""
	
	# Stats component needs container reference for cache management
	var stats_comp = game_unit_state.get_stats_component()
	if stats_comp and stats_comp.has_method("set_container"):
		stats_comp.set_container(game_unit_state)
	
	# Equipment component may need stats reference for calculations
	var equip_comp = game_unit_state.get_equipment_component()
	if equip_comp and equip_comp.has_method("set_stats_component"):
		equip_comp.set_stats_component(stats_comp)
	
	# Job component may need stats reference
	var job_comp = game_unit_state.get_job_component()
	if job_comp and job_comp.has_method("set_stats_component"):
		job_comp.set_stats_component(stats_comp)

# ============================================================================
# OPTIONAL DEBUG UTILITIES
# ============================================================================

static func debug_component_status(unit_id: String, game_unit_state: GameUnitState) -> void:
	"""Print debug info about component status"""
	print("🔍 Component Status for %s:" % unit_id)
	
	for component_type in game_unit_state.get_active_component_types():
		var component = game_unit_state._get_component(component_type)
		if component:
			if component.has_method("debug_info"):
				print("  %s: %s" % [component_type, component.debug_info()])
			else:
				print("  %s: OK" % component_type)
		else:
			print("  %s: NULL" % component_type)

static func quick_repair_unit(unit_id: String, game_unit_state: GameUnitState) -> bool:
	"""Quick repair for common issues - use sparingly"""
	var repaired = false
	
	# Fix basic stats issues
	var stats_comp = game_unit_state.get_stats_component()
	if stats_comp:
		if stats_comp.max_hp <= 0:
			stats_comp.max_hp = 100
			repaired = true
		if stats_comp.current_hp > stats_comp.max_hp:
			stats_comp.current_hp = stats_comp.max_hp
			repaired = true
		if stats_comp.level < 1:
			stats_comp.level = 1
			repaired = true
	
	# Fix job issues
	var job_comp = game_unit_state.get_job_component()
	if job_comp and job_comp.current_job_id.is_empty():
		job_comp.current_job_id = "allrounder"
		repaired = true
	
	if repaired:
		print("🔧 Quick repairs applied to unit %s" % unit_id)
	
	return repaired
