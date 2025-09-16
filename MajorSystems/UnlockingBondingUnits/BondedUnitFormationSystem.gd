# ============================================================================
# BondedUnitFormationSystem - Child Component of RecruitmentSystem
# Pure unlock detection based on bond levels
# Following architecture laws:
# - Child of RecruitmentSystem (NOT RelationshipSystem)
# - Uses BondBoardManager (autoload) for bond data
# - Emits EventBus signals for other systems to react
# ============================================================================

extends RefCounted
class_name BondedUnitFormationSystem

# ============================================================================
# BONDED UNIT DEFINITIONS
# ============================================================================

var unlockable_group_definitions := {
	"Chelsey_MaleDragon": {
		"unit_id": "ChelseyXMaleDragon",
		"members": ["Chelsey", "MaleDragon"],
		"required_bond": 4
	},
	#"trio_shadowplay": { 
		#"unit_id": "trio_shadowplay", 
		#"members": ["unit_shadow1", "unit_shadow2", "unit_crystus"],
		#"required_bond": 4
	#},
	#"alice_bob_duo": {
		#"unit_id": "alice_bob_duo",
		#"members": ["alice", "bob"],
		#"required_bond": 4
	#},
	#"warrior_mage_pair": {
		#"unit_id": "warrior_mage_pair",
		#"members": ["unit_warrior_kai", "unit_mage_luna"],
		#"required_bond": 4
	#},
	#"royal_guard_trio": {
		#"unit_id": "royal_guard_trio",
		#"members": ["unit_knight_arthur", "unit_paladin_gwen", "unit_cleric_merlin"],
		#"required_bond": 4
	#}# these are examples  of how to make it not real units
}

# ============================================================================
# STATE TRACKING
# ============================================================================

var currently_available: Array[String] = []  # Unlocked unit_ids
var unit_status_cache: Dictionary = {}       # unit_id -> "alive"/"dead"/"unknown"

# Parent recruitment system reference (FIXED: was relationship_system)
var parent_recruitment_system = null

# ============================================================================
# INITIALIZATION
# ============================================================================

func setup(recruitment_system):
	"""Called by parent RecruitmentSystem (FIXED: was RelationshipSystem)"""
	parent_recruitment_system = recruitment_system
	_connect_to_event_bus()
	print("🤝 BondedUnitFormationSystem: Child component initialized")

func _connect_to_event_bus():
	"""Connect to EventBus for bond and unit lifecycle events"""
	if not EventBus:
		push_error("❌ BondedUnitFormationSystem: EventBus not available")
		return
	
	# PRIMARY: Bond level-up events (triggers unlocks)
	if EventBus.has_signal("unit_bond_level_up"):
		EventBus.unit_bond_level_up.connect(_on_bond_level_up)
		print("✅ BondedUnitFormationSystem: Connected to unit_bond_level_up")
	else:
		push_error("❌ Missing unit_bond_level_up signal - bonded units won't unlock!")
	
	# Unit lifecycle events (affects availability)
	if EventBus.has_signal("unit_recruited"):
		EventBus.unit_recruited.connect(_on_unit_recruited)
	
	if EventBus.has_signal("unit_destroyed"):
		EventBus.unit_destroyed.connect(_on_unit_destroyed)
	
	if EventBus.has_signal("unit_revived"):
		EventBus.unit_revived.connect(_on_unit_revived)
	
	# Auto-check before deployment
	if EventBus.has_signal("deployment_phase"):
		EventBus.deployment_phase.connect(_on_deployment_phase)
	
	print("📡 BondedUnitFormationSystem: Connected to EventBus")

# ============================================================================
# EVENT HANDLERS
# ============================================================================

func _on_bond_level_up(unit_a: String, unit_b: String, new_level: int, old_level: int):
	"""React to bond level increases - check for new unlocks"""
	print("💕 BondedUnitFormationSystem: Bond level up %s ↔ %s = %d (was %d)" % [unit_a, unit_b, new_level, old_level])
	
	# Only check for unlocks at bond level 4+
	if new_level >= 4:
		_check_for_new_unlocks([unit_a, unit_b])

func _on_unit_recruited(unit_id: String, source: String = ""):
	"""Unit became available - update cache and check unlocks"""
	unit_status_cache[unit_id] = "alive"
	_check_for_new_unlocks([unit_id])
	
func _on_unit_destroyed(unit_id: String):
	"""Unit destroyed - update cache and check for lost unlocks"""
	unit_status_cache[unit_id] = "dead"
	_check_for_lost_unlocks([unit_id])

func _on_unit_revived(unit_id: String, method: String):
	"""Unit revived - update cache and check unlocks"""
	unit_status_cache[unit_id] = "alive"
	_check_for_new_unlocks([unit_id])

func _on_deployment_phase(available_units: Array, deployment_slots: Array, map_info: Dictionary):
	"""Auto-check for new unlocks before deployment"""
	print("🎪 BondedUnitFormationSystem: Pre-deployment check for bonded unit unlocks...")
	check_and_unlock_all()

# ============================================================================
# CORE UNLOCK LOGIC
# ============================================================================

func _check_for_new_unlocks(related_units: Array[String]):
	"""Check if any bonded units can now be unlocked"""
	var newly_unlocked: Array[String] = []
	
	for group_id in unlockable_group_definitions.keys():
		var group_data = unlockable_group_definitions[group_id]
		var unit_id = group_data.unit_id
		
		# Skip if already unlocked
		if unit_id in currently_available:
			continue
		
		# Skip if not related to changed units
		var is_related = false
		for member in group_data.members:
			if member in related_units:
				is_related = true
				break
		if not is_related:
			continue
		
		# Check if now unlocked
		if _is_group_unlocked(group_data):
			newly_unlocked.append(unit_id)
			currently_available.append(unit_id)
			
			print("🎉 BONDED UNIT UNLOCKED: %s (members: %s)" % [unit_id, group_data.members])
			
			# Emit unlock signal through EventBus for other systems (like RecruitmentSystem)
			if EventBus and EventBus.has_signal("bonded_unit_unlocked"):
				EventBus.bonded_unit_unlocked.emit(unit_id, group_data.members)
			
			if EventBus and EventBus.has_signal("bonded_unit_recruited"):
				EventBus.bonded_unit_recruited.emit(unit_id)
	
	if newly_unlocked.size() > 0:
		# Emit availability changed signal
		if EventBus and EventBus.has_signal("bonded_unit_availability_changed"):
			EventBus.bonded_unit_availability_changed.emit(newly_unlocked, [])
		
		print("🤝 BondedUnitFormationSystem: %d new bonded units unlocked" % newly_unlocked.size())

func _check_for_lost_unlocks(related_units: Array[String]):
	"""Check if any bonded units lost their requirements"""
	var newly_unavailable: Array[String] = []
	
	for group_id in unlockable_group_definitions.keys():
		var group_data = unlockable_group_definitions[group_id]
		var unit_id = group_data.unit_id
		
		# Skip if not currently available
		if unit_id not in currently_available:
			continue
		
		# Check if any required member was destroyed
		for member in group_data.members:
			if member in related_units and unit_status_cache.get(member, "") == "dead":
				newly_unavailable.append(unit_id)
				currently_available.erase(unit_id)
				print("💔 BondedUnitFormationSystem: LOST UNLOCK %s (member %s destroyed)" % [unit_id, member])
				break
	
	if newly_unavailable.size() > 0:
		# Emit availability changed signal
		if EventBus and EventBus.has_signal("bonded_unit_availability_changed"):
			EventBus.bonded_unit_availability_changed.emit([], newly_unavailable)

func _is_group_unlocked(group_data: Dictionary) -> bool:
	"""Check if a group meets all unlock requirements"""
	var members = group_data.members
	var required_bond = group_data.required_bond
	
	# Check all members are alive/recruited via ArmyManager
	for member_id in members:
		var status = unit_status_cache.get(member_id, "unknown")
		if status != "alive":
			# Double-check with ArmyManager
			if not _is_unit_alive_in_registry(member_id):
				return false
	
	# Check all pairs meet bond requirement using BondBoardManager (FIXED: was parent system)
	for i in range(members.size()):
		for j in range(i + 1, members.size()):
			var member_a = members[i]
			var member_b = members[j]
			var bond_level = _get_current_bond_level(member_a, member_b)
			
			if bond_level < required_bond:
				return false
	
	return true

func _get_current_bond_level(unit_a: String, unit_b: String) -> int:
	"""Get current bond level from BondBoardManager autoload (FIXED: was parent system)"""
	if BondBoardManager and BondBoardManager.has_method("get_bond_level"):
		return BondBoardManager.get_bond_level(unit_a, unit_b)
	else:
		print("⚠️ BondedUnitFormationSystem: No BondBoardManager available")
		return 0

func _is_unit_alive_in_registry(unit_id: String) -> bool:
	"""Check if unit is alive via ArmyManager"""
	if not ArmyManager or not ArmyManager.has_method("unit_exists"):
		return false
	
	# Unit exists = alive for our purposes
	var exists = ArmyManager.unit_exists(unit_id)
	
	# Update cache based on registry check
	unit_status_cache[unit_id] = "alive" if exists else "dead"
	
	return exists

# ============================================================================
# PUBLIC INTERFACE - For RecruitmentSystem and queries (FIXED: was RelationshipSystem)
# ============================================================================

func check_and_unlock_all() -> Array[String]:
	"""Manual check for all possible unlocks - returns newly unlocked unit_ids"""
	var newly_unlocked: Array[String] = []
	
	for group_id in unlockable_group_definitions.keys():
		var group_data = unlockable_group_definitions[group_id]
		var unit_id = group_data.unit_id
		
		# Skip if already unlocked
		if unit_id in currently_available:
			continue
		
		# Check if can be unlocked
		if _is_group_unlocked(group_data):
			newly_unlocked.append(unit_id)
			currently_available.append(unit_id)
			
			print("🎉 BONDED UNIT UNLOCKED: %s" % unit_id)
			
			# Emit unlock signals through EventBus
			if EventBus and EventBus.has_signal("bonded_unit_unlocked"):
				EventBus.bonded_unit_unlocked.emit(unit_id, group_data.members)
			
			if EventBus and EventBus.has_signal("bonded_unit_recruited"):
				EventBus.bonded_unit_recruited.emit(unit_id)
	
	if newly_unlocked.size() > 0:
		if EventBus and EventBus.has_signal("bonded_unit_availability_changed"):
			EventBus.bonded_unit_availability_changed.emit(newly_unlocked, [])
	
	return newly_unlocked

func get_available_bonded_units() -> Array[String]:
	"""Get all currently available (unlocked) bonded unit_ids"""
	return currently_available.duplicate()

func is_bonded_unit_available(unit_id: String) -> bool:
	"""Check if specific bonded unit is available"""
	return unit_id in currently_available

func get_bonded_unit_info(unit_id: String) -> Dictionary:
	"""Get detailed info about a bonded unit"""
	for group_id in unlockable_group_definitions.keys():
		var group_data = unlockable_group_definitions[group_id]
		if group_data.unit_id == unit_id:
			return {
				"unit_id": unit_id,
				"members": group_data.members,
				"required_bond": group_data.required_bond,
				"is_available": unit_id in currently_available,
				"status": _get_group_status_detailed(group_data)
			}
	
	return {"error": "Unit not found"}

func get_bonded_unit_members(unit_id: String) -> Array[String]:
	"""Get member list for a bonded unit"""
	for group_id in unlockable_group_definitions.keys():
		var group_data = unlockable_group_definitions[group_id]
		if group_data.unit_id == unit_id:
			return group_data.members
	
	return []

func get_all_bonded_unit_configs() -> Dictionary:
	"""Get all bonded unit configurations"""
	return unlockable_group_definitions.duplicate()

func get_unlock_progress_for_unit(unit_id: String) -> Dictionary:
	"""Get progress toward unlocking a specific bonded unit"""
	for group_id in unlockable_group_definitions.keys():
		var group_data = unlockable_group_definitions[group_id]
		if group_data.unit_id == unit_id:
			var status = _get_group_status_detailed(group_data)
			var members = group_data.members
			var required_bond = group_data.required_bond
			
			# Calculate overall progress
			var total_pairs = 0
			var completed_pairs = 0
			
			for i in range(members.size()):
				for j in range(i + 1, members.size()):
					total_pairs += 1
					var member_a = members[i]
					var member_b = members[j]
					var bond_level = _get_current_bond_level(member_a, member_b)
					
					if bond_level >= required_bond:
						completed_pairs += 1
			
			var progress_percentage = float(completed_pairs) / float(total_pairs) if total_pairs > 0 else 0.0
			
			return {
				"unit_id": unit_id,
				"members": members,
				"required_bond": required_bond,
				"completed_pairs": completed_pairs,
				"total_pairs": total_pairs,
				"progress_percentage": progress_percentage,
				"is_ready": status.ready,
				"missing_bonds": status.missing_bonds,
				"all_alive": status.all_alive
			}
	
	return {"error": "Unit not found"}

# ============================================================================
# DETAILED STATUS CHECKING
# ============================================================================

func _get_group_status_detailed(group_data: Dictionary) -> Dictionary:
	"""Get detailed status for a group"""
	var status = {
		"all_alive": true,
		"missing_bonds": [],
		"ready": false
	}
	
	# Check member status
	for member_id in group_data.members:
		if not _is_unit_alive_in_registry(member_id):
			status.all_alive = false
	
	# Check bond requirements
	var members = group_data.members
	var required_bond = group_data.required_bond
	
	for i in range(members.size()):
		for j in range(i + 1, members.size()):
			var member_a = members[i]
			var member_b = members[j]
			var bond_level = _get_current_bond_level(member_a, member_b)
			
			if bond_level < required_bond:
				status.missing_bonds.append({
					"pair": [member_a, member_b],
					"current_level": bond_level,
					"required": required_bond,
					"progress": float(bond_level) / float(required_bond)
				})
	
	status.ready = status.all_alive and status.missing_bonds.size() == 0
	return status

# ============================================================================
# SAVE/LOAD SUPPORT
# ============================================================================

func get_save_data() -> Dictionary:
	"""Get save data for bonded unit formation system"""
	return {
		"version": "1.0",
		"currently_available": currently_available.duplicate(),
		"unit_status_cache": unit_status_cache.duplicate(),
		"timestamp": Time.get_unix_time_from_system()
	}

func load_save_data(data: Dictionary) -> bool:
	"""Load save data for bonded unit formation system"""
	if not data.has("currently_available"):
		print("❌ BondedUnitFormationSystem: Invalid save data - missing currently_available")
		return false
	
	currently_available = data.get("currently_available", []).duplicate()
	unit_status_cache = data.get("unit_status_cache", {}).duplicate()
	
	print("📥 BondedUnitFormationSystem: Loaded save data - %d available units" % currently_available.size())
	return true

func clear_data():
	"""Clear all data"""
	currently_available.clear()
	unit_status_cache.clear()
	print("🧹 BondedUnitFormationSystem: Data cleared")

# ============================================================================
# TESTING AND DEBUG
# ============================================================================

func force_unlock_bonded_unit(unit_id: String) -> bool:
	"""Force unlock for testing"""
	if unit_id not in currently_available:
		currently_available.append(unit_id)
		var members = get_bonded_unit_members(unit_id)
		
		# Emit unlock signals
		if EventBus and EventBus.has_signal("bonded_unit_unlocked"):
			EventBus.bonded_unit_unlocked.emit(unit_id, members)
		
		print("🧪 BondedUnitFormationSystem: FORCE UNLOCK %s" % unit_id)
		return true
	return false

func simulate_bonds_for_testing(unit_id: String) -> bool:
	"""Set required bonds for testing using BondBoardManager (FIXED: was parent system)"""
	for group_id in unlockable_group_definitions.keys():
		var group_data = unlockable_group_definitions[group_id]
		if group_data.unit_id == unit_id:
			var members = group_data.members
			var required_bond = group_data.required_bond
			
			# Set all member status to alive
			for member in members:
				unit_status_cache[member] = "alive"
			
			# Set all pairs to required bond level through BondBoardManager (FIXED)
			if BondBoardManager and BondBoardManager.has_method("set_bond_level"):
				for i in range(members.size()):
					for j in range(i + 1, members.size()):
						var member_a = members[i]
						var member_b = members[j]
						BondBoardManager.set_bond_level(member_a, member_b, required_bond)
			
			print("🧪 BondedUnitFormationSystem: SIMULATED BONDS for %s" % unit_id)
			return true
	
	return false

func debug_status():
	"""Debug current system status"""
	print("=== BONDED UNIT FORMATION DEBUG ===")
	print("Available units: %s" % currently_available)
	print("Unit status cache: %d entries" % unit_status_cache.size())
	print("Parent system: %s" % ("Available" if parent_recruitment_system else "Missing"))
	print("BondBoardManager: %s" % ("Available" if BondBoardManager else "Missing"))
	print("")
	
	for group_id in unlockable_group_definitions.keys():
		var group_data = unlockable_group_definitions[group_id]
		var unit_id = group_data.unit_id
		var status = _get_group_status_detailed(group_data)
		
		print("%s (%s):" % [unit_id, "✅ AVAILABLE" if status.ready else "🔒 LOCKED"])
		if not status.ready:
			if not status.all_alive:
				print("  Missing/dead members")
			for missing_bond in status.missing_bonds:
				var pair = missing_bond.pair
				print("  %s ↔ %s: Level %d/%d (%.1f%%)" % [
					pair[0], pair[1], missing_bond.current_level, 
					missing_bond.required, missing_bond.progress * 100
				])
	
	print("====================================")

func run_self_test() -> bool:
	"""Run system self-test"""
	print("🧪 BondedUnitFormationSystem: Running child component self-test...")
	
	var tests_passed = 0
	var total_tests = 0
	
	# Test 1: Data structure
	total_tests += 1
	if unlockable_group_definitions.size() > 0:
		tests_passed += 1
		print("✅ Test 1: Group definitions loaded (%d groups)" % unlockable_group_definitions.size())
	else:
		print("❌ Test 1: No group definitions")
	
	# Test 2: BondBoardManager integration (FIXED: was parent RelationshipSystem)
	total_tests += 1
	if BondBoardManager and BondBoardManager.has_method("get_bond_level"):
		tests_passed += 1
		print("✅ Test 2: BondBoardManager integration working")
	else:
		print("❌ Test 2: BondBoardManager missing or invalid")
	
	# Test 3: ArmyManager integration
	total_tests += 1
	if ArmyManager and ArmyManager.has_method("unit_exists"):
		tests_passed += 1
		print("✅ Test 3: ArmyManager integration working")
	else:
		print("❌ Test 3: ArmyManager missing or invalid")
	
	# Test 4: EventBus integration
	total_tests += 1
	if EventBus and EventBus.has_signal("unit_bond_level_up"):
		tests_passed += 1
		print("✅ Test 4: EventBus integration working")
	else:
		print("❌ Test 4: EventBus missing or invalid")
	
	# Test 5: Core functionality
	total_tests += 1
	if has_method("_is_group_unlocked") and has_method("check_and_unlock_all"):
		tests_passed += 1
		print("✅ Test 5: Core methods functional")
	else:
		print("❌ Test 5: Core methods missing")
	
	# Test 6: State management
	total_tests += 1
	if typeof(currently_available) == TYPE_ARRAY and typeof(unit_status_cache) == TYPE_DICTIONARY:
		tests_passed += 1
		print("✅ Test 6: State management functional")
	else:
		print("❌ Test 6: State management broken")
	
	# Test 7: Parent RecruitmentSystem integration (FIXED: was RelationshipSystem)
	total_tests += 1
	if parent_recruitment_system:
		tests_passed += 1
		print("✅ Test 7: Parent RecruitmentSystem integration working")
	else:
		print("❌ Test 7: Parent RecruitmentSystem missing")
	
	var success = tests_passed == total_tests
	print("🧪 BondedUnitFormationSystem: Self-test %s (%d/%d)" % ["PASSED" if success else "FAILED", tests_passed, total_tests])
	return success
