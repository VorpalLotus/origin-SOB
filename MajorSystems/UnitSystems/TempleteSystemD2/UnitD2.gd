extends Resource
class_name UnitD2 
# === CORE IDENTIFICATION (Immutable) ===
@export var unit_id: String = ""
@export var name: String = ""
# === FACTION & CONTROL (Template Defaults) ===
@export_enum("player", "enemy", "neutral") var faction: String = "player"
@export_enum("player", "ai", "guest", "auto") var control_mode: String = "player"
@export var template_version: String = "1.0"
# === PHYSICAL PROPERTIES (Immutable) ===
# Physical footprint (how many tiles the unit occupies)
@export var footprint_size: Vector2i = Vector2i(1, 1)
# Sprite resolution category for visual scaling
@export_enum("standard", "large", "tiny", "small") var sprite_resolution: String = "standard"
# === COMPONENT REFERENCES ===
@export var stats_template: UnitStatsTemplate
@export var identity_component: UnitIdentityTemplate
@export var job_component: UnitJobTemplate
@export var romance_component: UnitRomanceTemplate
@export var starting_abilities: UnitStartingAbilitiesTemplate
@export var ai_component: UnitAITemplate
@export var charm_hearts_template: UnitCharmHeartsTemplate
# === COUPLE/GROUP UNIT PROPERTIES ===
var is_couple_unit: bool = false
var partner_unit_ids: Array[String] = []
# === HELPER METHODS ===
func is_large_unit() -> bool:
	"""Check if this unit occupies more than one tile"""
	return footprint_size.x > 1 or footprint_size.y > 1
func get_total_tiles() -> int:
	"""Get total number of tiles this unit occupies"""
	return footprint_size.x * footprint_size.y
# === TEMPLATE DATA VALIDATION ===
func validate_template() -> bool:
	"""Validate that template has required data"""
	if unit_id.is_empty():
		push_error("UnitD2: unit_id cannot be empty")
		return false

	if name.is_empty():
		push_warning("UnitD2: name is empty for unit_id '%s'" % unit_id)

	if footprint_size.x <= 0 or footprint_size.y <= 0:
		push_error("UnitD2: footprint_size must be positive for '%s'" % unit_id)
		return false


	return true
# === RUNTIME DATA CREATION HELPERS ===
func create_position_init_data() -> Dictionary:
	"""Create initialization data for UnitPositionComponent"""
	return {
		"footprint_size": footprint_size,
		"sprite_resolution": sprite_resolution,
		"display_name": name if not name.is_empty() else unit_id,
		"movement_type": "normal",  # Default, can be overridden by abilities
		"terrain_modifier": 1.0,
		"is_airborne": false,
		"can_traverse_water": false
	}
