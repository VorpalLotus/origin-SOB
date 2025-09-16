# =============================================================================
# 🤰 UnitPregnancyComponent - Simple pregnancy flag for bonded units
# =============================================================================

class_name UnitPregnancyComponent
extends RefCounted

# 🎯 WHAT THIS DOES: Simple pregnancy on/off flag for bonded units
# 🚫 WHAT THIS DOES NOT DO: Any complex logic - just stores the flag

var unit_id: String = ""

# === SIMPLE PREGNANCY STATE ===
var is_pregnant: bool = false
var pregnancy_partner: String = ""  # Partner info (optional, for display)

# =============================================================================
# 🤰 SIMPLE PREGNANCY MANAGEMENT
# =============================================================================

func start_pregnancy(partner_id: String = "") -> void:
	"""Start pregnancy - called by SimpleBondPregnancy"""
	is_pregnant = true
	pregnancy_partner = partner_id
	print("🤰 Pregnancy started for %s" % unit_id)

func end_pregnancy() -> void:
	"""End pregnancy - birth completed"""
	is_pregnant = false
	pregnancy_partner = ""
	print("👶 Pregnancy ended for %s" % unit_id)

func give_birth() -> void:
	"""Complete pregnancy with birth"""
	if not is_pregnant:
		return
	
	print("👶 %s gave birth!" % unit_id)
	
	# Emit birth event
	if EventBus:
		EventBus.bonded_unit_pregnancy_ended.emit(unit_id)
	
	end_pregnancy()

# =============================================================================
# 🔍 SIMPLE QUERIES
# =============================================================================

func get_pregnancy_status() -> String:
	"""Get simple pregnancy status"""
	return "pregnant" if is_pregnant else "not_pregnant"

# =============================================================================
# 💾 SAVE/LOAD SYSTEM
# =============================================================================

func serialize() -> Dictionary:
	"""Serialize pregnancy component for save system"""
	return {
		"unit_id": unit_id,
		"is_pregnant": is_pregnant,
		"pregnancy_partner": pregnancy_partner
	}

func deserialize(data: Dictionary) -> void:
	"""Deserialize pregnancy component from save data"""
	unit_id = data.get("unit_id", "")
	is_pregnant = data.get("is_pregnant", false)
	pregnancy_partner = data.get("pregnancy_partner", "")

func initialize_from_data(data: Dictionary) -> void:
	"""Initialize component from creation data - called by GameUnitState"""
	deserialize(data)

# =============================================================================
# 🔗 INTEGRATION WITH SIMPLEBONDPREGNANCY
# =============================================================================

func can_get_pregnant() -> bool:
	"""Simple check - just not already pregnant"""
	return not is_pregnant

func handle_pregnancy_roll(success: bool, partner_id: String = "") -> void:
	"""Handle pregnancy roll from SimpleBondPregnancy"""
	if success and can_get_pregnant():
		start_pregnancy(partner_id)
	elif success:
		print("🚫 %s pregnancy blocked - already pregnant" % unit_id)

# =============================================================================
# 🐛 DEBUG HELPERS
# =============================================================================

func debug_status() -> void:
	"""Print pregnancy status"""
	var status = "pregnant" if is_pregnant else "not pregnant"
	var partner = " (partner: %s)" % pregnancy_partner if pregnancy_partner != "" else ""
	print("🤰 %s: %s%s" % [unit_id, status, partner])
