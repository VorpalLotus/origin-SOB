# ============================================================================
# SimpleBondPregnancy - Simple RelationshipSystem Integration
# ============================================================================
class_name SimpleBondPregnancy
extends Node

# ============================================================================
# INITIALIZATION - Keep it simple
# ============================================================================
func _ready():
	EventBus.intercourse_ended.connect(_on_intercourse_ended)
	print("🤰 SimpleBondPregnancy: Initialized (using RelationshipSystem)")

# ============================================================================
# EVENT HANDLERS - Minimal changes from original
# ============================================================================
func _on_intercourse_ended(unit_id: String, context: Dictionary):
	"""Handle pregnancy for units with is_bonded_pair=true"""
	
	# Get the unit using RelationshipSystem instead of UnitRegistry directly
	var unit = ArmyManager._get_unit_d2_object(unit_id) #THIS should be getting the pregnancy component from run time not the template
	if not unit:
		print("⚠️ SimpleBondPregnancy: Could not get UnitD2 for %s" % unit_id)
		return
	
	var romance = unit.get_romance_component()
	if not romance or not romance.is_bonded_pair:
		print("🚫 SimpleBondPregnancy: Unit %s is not a bonded pair, skipping pregnancy" % unit_id)
		return  # Not a bonded pair, skip
	
	print("🤰 Checking pregnancy for bonded unit: %s" % unit_id)
	
	# Your simple pregnancy logic here
	_roll_pregnancy_for_bonded_unit(unit_id, unit)

# ============================================================================
# SIMPLE PREGNANCY LOGIC - Unchanged from original
# ============================================================================
func _roll_pregnancy_for_bonded_unit(unit_id: String, unit: UnitD2):
	"""Roll pregnancy for a bonded pair unit"""
	# Your pregnancy chance calculation
	var pregnancy_chance = 0.3  # Or whatever your formula is
	
	if randf() < pregnancy_chance:
		print("🤰 Pregnancy successful for %s!" % unit_id)
		EventBus.bonded_unit_pregnancy_started.emit(unit_id)
		# Set pregnancy state on the unit
		# unit.set_pregnant(true) or however you handle it
	else:
		print("💔 Pregnancy failed for %s" % unit_id)

# ============================================================================
# INTEGRATION NOTES
# ============================================================================
# ONLY CHANGE: Use RelationshipSystem._get_unit_d2_object() instead of 
# accessing UnitRegistry directly
#
# For BondInteractionManager: Change this line:
# OLD: "bond_level": BondBoardManager.instance.get_bond_level(source.unit_id, target.unit_id)
# NEW: "bond_level": RelationshipSystem.get_bond_level(source.unit_id, target.unit_id)
