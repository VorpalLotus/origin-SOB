# === CLEAN GAMEUNITFACTORY.GD ===
# @role         Pure Unit Data Creation Factory
# @purpose      Create GameUnitState instances from UnitD2 templates - DATA ONLY
# @singleton    true (autoloaded)
# @scope        Army management data creation
# @depends_on   UnitD2 templates, GameUnitState
# @architecture Clean factory with standard interface - NO component details

extends Node

# ============================================================================
# SIGNALS
# ============================================================================
signal unit_created(unit_id: String, game_unit_state: GameUnitState)
signal unit_creation_failed(unit_id: String, reason: String)

# ============================================================================
# CORE STATE
# ============================================================================
var template_cache: Dictionary = {}  # unit_id -> UnitD2 template

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("🏭 GameUnitFactory: Clean factory initialized")

# ============================================================================
# CORE CREATION API - SUPER CLEAN
# ============================================================================
func create_unit_from_template(unit_id: String) -> GameUnitState:
	"""Create GameUnitState from UnitD2 template - CLEAN STANDARD INTERFACE"""
	if unit_id.is_empty():
		_emit_creation_failed(unit_id, "empty_unit_id")
		return null
	
	var template = _load_template(unit_id)
	if not template:
		_emit_creation_failed(unit_id, "template_not_found")
		return null
	
	# Create unit container
	var game_unit_state = GameUnitState.new(unit_id)
	
	# ONE STANDARD METHOD CALL - Factory doesn't know component details
	if not game_unit_state.initialize_from_template(template):
		_emit_creation_failed(unit_id, "initialization_failed")
		return null
	
	# Optional: External system finalization (cross-system registration, etc.)
	if not _finalize_unit_creation(game_unit_state, template):
		_emit_creation_failed(unit_id, "finalization_failed")
		return null
	
	print("✅ GameUnitFactory: Created unit: %s" % unit_id)
	unit_created.emit(unit_id, game_unit_state)
	return game_unit_state

# ============================================================================
# EXTERNAL FINALIZATION - For cross-system setup only
# ============================================================================
func _finalize_unit_creation(game_unit_state: GameUnitState, template: UnitD2) -> bool:
	"""Handle external system registration - NOT component setup"""
	# This is for things like:
	# - Registering unit with global faction systems
	# - Cross-component validation that spans systems
	# - External service registration
	
	# Use ComponentFinalizer if it exists for cross-system setup
	if ComponentFinalizer:
		return ComponentFinalizer.finalize_unit_components(game_unit_state.unit_id, game_unit_state, template)
	
	return true

# ============================================================================
# TEMPLATE MANAGEMENT - UNCHANGED (Factory's core responsibility)
# ============================================================================
func _load_template(unit_id: String) -> UnitD2:
	"""Load UnitD2 template with caching"""
	if template_cache.has(unit_id):
		return template_cache[unit_id]
	
	var paths = [
		"res://units/templates/%s.tres" % unit_id,
		"res://units/%s.tres" % unit_id,
		"res://data/units/%s.tres" % unit_id,
		"res://templates/units/%s.tres" % unit_id
	]
	
	for path in paths:
		if ResourceLoader.exists(path):
			var template = _safe_load_resource(path, unit_id)
			if template and _validate_template_structure(template, unit_id):
				template_cache[unit_id] = template
				print("📦 GameUnitFactory: Loaded template: %s" % path)
				return template
	
	print("❌ GameUnitFactory: Template not found: %s" % unit_id)
	return null

func _safe_load_resource(path: String, unit_id: String) -> UnitD2:
	"""Safely load resource with type checking"""
	var resource = load(path)
	if not resource:
		print("❌ GameUnitFactory: Failed to load: %s" % path)
		return null
	
	if not resource is UnitD2:
		print("❌ GameUnitFactory: Wrong type: %s" % path)
		return null
	
	return resource as UnitD2
		
func _validate_template_structure(template: UnitD2, unit_id: String) -> bool:
	"""Validate template has minimum required structure"""
	if not template:
		return false
	
	# Basic validation - can be expanded
	if not template.stats_template:
		print("⚠️ GameUnitFactory: Template %s missing stats_template" % unit_id)
		return false
	
	return true

# ============================================================================
# UTILITY METHODS
# ============================================================================
func _emit_creation_failed(unit_id: String, reason: String) -> void:
	"""Emit creation failed signal with error logging"""
	push_error("💥 GameUnitFactory: %s - %s" % [reason, unit_id])
	unit_creation_failed.emit(unit_id, reason)

func template_exists(unit_id: String) -> bool:
	"""Check if template exists"""
	return _load_template(unit_id) != null

func clear_template_cache() -> void:
	"""Clear template cache"""
	template_cache.clear()

func get_cached_template_count() -> int:
	"""Get number of cached templates"""
	return template_cache.size()

# ============================================================================
# BATCH OPERATIONS
# ============================================================================
func create_units_from_templates(unit_ids: Array[String]) -> Dictionary:
	"""Create multiple units from templates"""
	var results = {}
	for unit_id in unit_ids:
		var unit = create_unit_from_template(unit_id)
		results[unit_id] = {
			"success": unit != null,
			"unit": unit
		}
	return results

# ============================================================================
# REMOVED: All component-specific initialization methods
# ============================================================================
# ❌ REMOVED: _initialize_components_from_template()
# ❌ REMOVED: _init_identity_component()
# ❌ REMOVED: _init_stats_component()
# ❌ REMOVED: _init_job_component()
# ❌ REMOVED: All other _init_*_component() methods
# ❌ REMOVED: create_unit_from_save_data() (not Factory's job)
# ❌ REMOVED: _initialize_post_creation()
# ❌ REMOVED: _initialize_charm_hearts_component()
# ❌ REMOVED: _convert_template_to_unit_data()

# 🎉 RESULT: Factory is now ~60% smaller and much cleaner!
