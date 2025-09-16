# ============================================================================
# RecruitmentSystem - CLEAN Logic-Only Recruitment Coordinator
# @role         Recruitment logic and eligibility - NOTHING ELSE
# @singleton    true (autoloaded)
# @scope        System-wide recruitment coordination
# @depends_on   ArmyManager (ownership only)
# ============================================================================

extends Node
# autoloaded as RecruitmentSystem

# ============================================================================
# SIGNALS
# ============================================================================
signal recruitment_completed(recruited_units: Array[String])
signal recruitment_failed(unit_id: String, reason: String)

# ============================================================================
# DEPENDENCIES - MINIMAL
# ============================================================================
var army_manager: ArmyManager

# ============================================================================
# CONFIGURATION
# ============================================================================
const DEBUG_AUTO_RECRUIT_START_UNITS = true  # Set to false for production
const UNITS_PATH = "res://Units/"

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	_setup_dependencies()
	
	# DEBUG: Auto-recruit starting units during development
	if DEBUG_AUTO_RECRUIT_START_UNITS:
		call_deferred("_debug_auto_initialize_starting_units")
	
	print("🎪 RecruitmentSystem: Clean logic-only recruitment initialized")

func _setup_dependencies():
	"""Find required dependencies - FAIL LOUD if missing"""
	army_manager = get_node("/root/ArmyManager")
	if not army_manager:
		push_error("💥 RecruitmentSystem: ArmyManager REQUIRED but not found!")
		get_tree().quit(1)
	
	print("🔗 RecruitmentSystem: Dependencies connected")

# ============================================================================
# DEBUG INITIALIZATION - DEVELOPMENT ONLY
# ============================================================================
func _debug_auto_initialize_starting_units():
	"""DEBUG: Auto-recruit starting units for development testing"""
	print("🛠️ DEBUG: Auto-initializing starting roster for development...")
	var success = recruit_start_units()
	if success:
		print("🛠️ DEBUG: Starting roster initialized successfully")
	else:
		print("🛠️ DEBUG: Starting roster initialization failed")

# ============================================================================
# MAIN RECRUITMENT API - SIMPLIFIED
# ============================================================================
func recruit_for_map(map_name: String) -> bool:#this is silly maps dont have this functionality maps dont deside the recurtiment 
#the arc manager is the most likly place that desides before the map arc manager is the truth of flow in the story
	"""Recruit units for specific map (called by battle start)"""
	var unit_ids = _get_map_recruitment_data(map_name)
	if unit_ids.is_empty():
		unit_ids = ["warrior_basic", "mage_novice"]  # Fallback
		print("⚠️ RecruitmentSystem: No map data for %s, using fallback units" % map_name)
	
	return _recruit_unit_list(unit_ids)

func recruit_start_units() -> bool:
	"""Recruit units flagged as start units (discovered from templates)"""
	var start_unit_ids = _discover_always_recruited_units()
	
	if start_unit_ids.is_empty():
		print("⚠️ RecruitmentSystem: No always_recruited units found, using fallback")
		start_unit_ids = ["Chelsey"]  # Emergency fallback
	
	return _recruit_unit_list(start_unit_ids)

func recruit_specific_unit(unit_id: String) -> bool: #this is the prime way they get recruited 
	#there is no need for any other method really, may keep others just in case
	"""Manually recruit a specific unit"""
	return _recruit_single_unit(unit_id)

# ============================================================================
# UNIT TEMPLATE DISCOVERY SYSTEM
# ============================================================================
func _discover_always_recruited_units() -> Array[String]:#this is for test runs
	"""Scan all unit templates and find those with always_recruited = true"""
	var always_recruited_units: Array[String] = []
	
	print("🔍 RecruitmentSystem: Scanning %s for always_recruited units..." % UNITS_PATH)
	
	var unit_files = _get_all_unit_files()
	
	for file_path in unit_files:
		var unit_template = _load_unit_template(file_path)
		if unit_template and _is_always_recruited(unit_template):
			always_recruited_units.append(unit_template.unit_id)
			print("✅ Found always_recruited unit: %s" % unit_template.unit_id)
	
	print("🎯 RecruitmentSystem: Found %d always_recruited units: %s" % [
		always_recruited_units.size(), 
		always_recruited_units
	])
	
	return always_recruited_units

func _get_all_unit_files() -> Array[String]:
	"""Get all .tres unit template files from the Units directory"""
	var unit_files: Array[String] = []
	
	if not DirAccess.dir_exists_absolute(UNITS_PATH):
		push_error("💥 RecruitmentSystem: Units directory not found: %s" % UNITS_PATH)
		return unit_files
	
	var dir = DirAccess.open(UNITS_PATH)
	if not dir:
		push_error("💥 RecruitmentSystem: Could not open Units directory: %s" % UNITS_PATH)
		return unit_files
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		if file_name.ends_with(".tres"):
			var full_path = UNITS_PATH + file_name
			unit_files.append(full_path)
		file_name = dir.get_next()
	
	dir.list_dir_end()
	
	print("📁 RecruitmentSystem: Found %d unit template files" % unit_files.size())
	return unit_files

func _load_unit_template(file_path: String) -> UnitD2:
	"""Load a unit template from file path"""
	if not ResourceLoader.exists(file_path):
		print("⚠️ RecruitmentSystem: Template file not found: %s" % file_path)
		return null
	
	var resource = ResourceLoader.load(file_path)
	if not resource is UnitD2:
		print("⚠️ RecruitmentSystem: File is not UnitD2 template: %s" % file_path)
		return null
	
	return resource as UnitD2

func _is_always_recruited(unit_template: UnitD2) -> bool:#testing only uses this do not use this in main game
	"""Check if a unit template should always be recruited"""
	# Check identity component (this is where the flag should be)
	if unit_template.identity_component:
		return unit_template.identity_component.always_recruited
	
	print("⚠️ RecruitmentSystem: Unit %s has no identity_component" % unit_template.unit_id)
	return false

# ============================================================================
# CORE RECRUITMENT FLOW - SIMPLIFIED
# ============================================================================
func _recruit_unit_list(unit_ids: Array[String]) -> bool:#seems overkill for 1-2 units max
	"""Recruit a list of units"""
	var recruited_count = 0
	var recruited_units = []
	var failed_units = []
	
	for unit_id in unit_ids:
		if _recruit_single_unit(unit_id):
			recruited_count += 1
			recruited_units.append(unit_id)
		else:
			failed_units.append(unit_id)
	
	if recruited_units.size() > 0:
		recruitment_completed.emit(recruited_units)
	
	if failed_units.size() > 0:
		for unit_id in failed_units:
			recruitment_failed.emit(unit_id, "recruitment_failed")
	
	print("⚔️ RecruitmentSystem: Recruited %d/%d units" % [recruited_count, unit_ids.size()])
	return recruited_count > 0

func _recruit_single_unit(unit_id: String) -> bool:
	"""THE definitive recruitment method - all recruitment flows through here"""
	if unit_id.is_empty():
		push_error("💥 RecruitmentSystem: Empty unit_id provided")
		return false
	
	# 1. Check recruitment eligibility (THIS IS OUR JOB)
	if not _can_recruit_unit(unit_id):
		return false
	
	# 2. Delegate to ArmyManager for actual ownership (NOT OUR JOB)
	if not army_manager.add_unit_to_army(unit_id):
		push_error("💥 RecruitmentSystem: ArmyManager failed to add unit: %s" % unit_id)
		return false
	
	# 3. Success - ArmyManager handles EventBus and registration
	print("✅ RecruitmentSystem: Successfully recruited unit: %s" % unit_id)
	return true

func _can_recruit_unit(unit_id: String) -> bool:#this should only check if a unit is already recuited and not care about alive or dead
	"""Recruitment business logic - eligibility checks"""
	
	# Basic validation
	if unit_id.is_empty():
		print("❌ RecruitmentSystem: Empty unit_id")
		return false
	
	# Already recruited and alive? (Use ArmyManager, not GlobalGameState)
	if army_manager.has_unit(unit_id) and army_manager.is_recruited(unit_id) and army_manager.is_alive(unit_id):
		print("⚠️ RecruitmentSystem: Unit already recruited and alive: %s" % unit_id)
		return true  # Not an error, just already done
	
	# Story locks (simplified - add your specific logic here)
	if _is_story_locked(unit_id):
		print("🔒 RecruitmentSystem: Unit story locked: %s" % unit_id)
		return false
	
	# Resource requirements (simplified - add your logic here)
	if not _meets_resource_requirements(unit_id):
		print("💰 RecruitmentSystem: Unit resource requirements not met: %s" % unit_id)
		return false
	
	print("✅ RecruitmentSystem: Unit eligible for recruitment: %s" % unit_id)
	return true

func _is_story_locked(unit_id: String) -> bool: #this is an odd function why would i need story lock i can just simply not recurte them
	#the recuritment is not a active choice for the player but a built in system that recuits based on porgression area. 
	#there is no need to story lock a charature because there would never be an option to try and recruit as recuritment is an event 
	#not a choice 
	"""Check if unit is locked by story progression - SIMPLIFIED"""
	# TODO: Implement your story lock logic if needed
	# For now, no story locks
	return false

func _meets_resource_requirements(unit_id: String) -> bool:#also odd no recurement is a chioce this is unessary
	"""Check if player has resources to recruit unit - SIMPLIFIED"""
	# TODO: Implement your resource checking logic if needed
	# For now, always allow
	return true

# ============================================================================
# MAP DATA - SIMPLIFIED
# ============================================================================
func _get_map_recruitment_data(map_name: String) -> Array[String]:
	"""Get recruitment data for a specific map"""
	# Simplified hardcoded data
	var map_data = {
		"tutorial": ["warrior_basic"],
		"forest_battle": ["warrior_basic", "archer_swift"],
		"mountain_pass": ["warrior_basic", "mage_novice", "archer_swift"],
		"desert_oasis": ["warrior_basic", "mage_novice", "healer_acolyte"],
		"final_boss": ["warrior_elite", "mage_master", "archer_master", "healer_divine"]
	}
	
	return map_data.get(map_name, [])

# ============================================================================
# SAVE/LOAD SUPPORT - MINIMAL
# ============================================================================
func get_save_data() -> Dictionary:
	"""Get recruitment data for saving - minimal state"""
	return {
		"version": "1.0"
		# Add any recruitment-specific state here if needed
	}

func load_save_data(data: Dictionary):
	"""Load recruitment data from save - minimal state"""
	# Load any recruitment-specific state here if needed
	print("📥 RecruitmentSystem: Loaded save data")

func clear_recruitment_data():
	"""Clear recruitment data (for new game) - minimal state"""
	# Clear any recruitment-specific state here if needed
	print("🧹 RecruitmentSystem: Cleared all recruitment data")

# ============================================================================
# TESTING AND DEBUG - SIMPLIFIED
# ============================================================================
func test_recruitment_eligibility(unit_id: String) -> bool:
	"""Test recruitment eligibility without actually recruiting"""
	print("🧪 Testing recruitment eligibility for: %s" % unit_id)
	return _can_recruit_unit(unit_id)

func debug_recruitment_state():
	"""Debug current recruitment state - simplified"""
	print("=== RECRUITMENT DEBUG ===")
	print("Dependencies:")
	print("  ArmyManager: %s" % ("✅" if army_manager else "❌"))
	var always_recruited = _discover_always_recruited_units()
	print("Always Recruited Units: %s" % always_recruited)
	print("========================")

func get_recruitment_info() -> Dictionary:
	"""Get recruitment system info for other systems"""
	return {
		"dependencies_connected": army_manager != null,
		"system_ready": army_manager != null,
		"always_recruited_units": _discover_always_recruited_units()
	}

# ============================================================================
# MANUAL TESTING METHODS
# ============================================================================
func force_discover_units() -> Array[String]:
	"""Manually trigger unit discovery for testing"""
	return _discover_always_recruited_units()

func test_unit_template_loading(unit_id: String) -> bool:
	"""Test if we can load a specific unit template"""
	var template_path = UNITS_PATH + unit_id + ".tres"
	var template = _load_unit_template(template_path)
	return template != null
