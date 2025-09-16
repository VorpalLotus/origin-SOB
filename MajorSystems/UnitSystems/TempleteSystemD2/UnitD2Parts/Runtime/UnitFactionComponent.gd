# ============================================================================
# UNIT FACTION COMPONENT - Corrected and Refactored
# ============================================================================
# This component now fully embraces the "smart component" pattern. It handles
# its own initialization from a template and manages its own registration in the
# static registry, removing the need for special handling in GameUnitState.

extends RefCounted
class_name UnitFactionComponent

# ============================================================================
# STATIC REGISTRY - Manages all faction components
# ============================================================================
# A simple static dictionary to track all faction components by unit ID.
# This avoids needing a separate manager for global access.
static var _unit_factions: Dictionary = {} # unit_id -> UnitFactionComponent

static func register_unit_faction(unit_id: String, component: UnitFactionComponent):
	"""Registers a unit's faction component for easy global access."""
	_unit_factions[unit_id] = component

static func get_unit_faction_component(unit_id: String) -> UnitFactionComponent:
	"""Gets a registered faction component by unit ID."""
	return _unit_factions.get(unit_id, null)

static func unregister_unit_faction(unit_id: String):
	"""Removes a unit's faction component from the registry when it's destroyed."""
	if _unit_factions.has(unit_id):
		_unit_factions.erase(unit_id)

# ============================================================================
# FACTION DATA - Pure component state
# ============================================================================
var current_faction: String = "neutral"
var original_faction: String = "neutral"
var can_change_faction: bool = false
var faction_loyalty: int = 100
var faction_change_history: Array[Dictionary] = []
var conversion_immunity: bool = false
var hostile_to: Array[String] = []
var allied_with: Array[String] = []

# Unit reference for this component
var unit_id: String = ""

# ============================================================================
# 🎯 STANDARD TEMPLATE INITIALIZATION INTERFACE
# ============================================================================

func initialize_from_template(template_data: Dictionary) -> bool:
	# Accept both shapes:
	# 1) {"template": UnitD2}
	# 2) {"faction": "player"|"enemy"|"neutral"}
	var initial_faction := ""

	if template_data.has("faction"):
		initial_faction = String(template_data["faction"]).to_lower()
	elif template_data.has("template") and template_data["template"] != null:
		var t = template_data["template"]
		# Defensive: make sure it looks like a UnitD2 with a 'faction' field
		if t is Resource and t.has_method("validate_template"):
			initial_faction = String(t.faction).to_lower()

	if initial_faction == "":
		push_warning("UnitFactionComponent: No faction provided for %s; defaulting to neutral." % unit_id)
		_setup_for_neutral_unit()
	else:
		match initial_faction:
			"player":  _setup_for_player_unit()
			"enemy":   _setup_for_enemy_unit()
			"neutral": _setup_for_neutral_unit()
			_: 
				push_warning("UnitFactionComponent: Unknown faction '%s' for %s; defaulting to neutral." % [initial_faction, unit_id])
				_setup_for_neutral_unit()

	# Register globally here (self-initializing)
	register_unit_faction(unit_id, self)
	print("🏴 UnitFactionComponent: Initialized and registered for %s - Faction: %s" % [unit_id, current_faction])
	return true

# --- Private setup helpers ---
func _setup_for_player_unit():
	"""Setup as player faction unit"""
	original_faction = "player"
	current_faction = "player"
	can_change_faction = false
	faction_loyalty = 100
	conversion_immunity = true
	hostile_to = ["enemy"]
	allied_with = ["player"]

func _setup_for_enemy_unit():
	"""Setup as enemy faction unit"""
	original_faction = "enemy"
	current_faction = "enemy"
	can_change_faction = false
	faction_loyalty = 50
	conversion_immunity = false
	hostile_to = ["player"]
	allied_with = ["enemy"]

func _setup_for_neutral_unit():
	"""Setup as neutral faction unit"""
	original_faction = "neutral"
	current_faction = "neutral"
	can_change_faction = true
	faction_loyalty = 25
	conversion_immunity = false
	hostile_to = []
	allied_with = ["neutral"]

# ============================================================================
# FACTION OPERATIONS - Pure data manipulation
# ============================================================================
func get_faction() -> String:
	"""Get current faction"""
	return current_faction


# UnitFactionComponent.gd (only the init part changed)

# [ ... other methods like can_convert, attempt_conversion, etc. remain unchanged ... ]
# NOTE: All other methods from your original script are still valid and are omitted here for brevity.
# You can copy them back into this structure.
