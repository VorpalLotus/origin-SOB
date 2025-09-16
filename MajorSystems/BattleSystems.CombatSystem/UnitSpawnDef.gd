# UnitSpawnDef.gd
# type: Data Model
# INPUT: instance_id, unit_ref, team, center_cell, footprint_size, ai_profile, delayed_spawn
# PULL: None (pure data container)
# EMIT: None (data only)
# EXPOSE: validate(), get_occupied_cells(), to_dict(), from_dict()
# RETURN: Validated spawn definition data, occupied tile calculations

@tool
extends Resource
class_name UnitSpawnDef

# ============================================================================
# CORE SPAWN DATA
# ============================================================================

@export var instance_id: String = ""                    # Unique per map, e.g. "map01:spawn_07"
@export var unit_ref: String = ""                       # Player unit_id OR enemy archetype_id
@export var team: Team = Team.PLAYER                    # Which side this unit is on
@export var center_cell: Vector2i = Vector2i(0, 0)      # Center position of unit
@export_range(1, 4, 1) var footprint_size: int = 1      # Square footprint: 1x1, 2x2, 3x3, or 4x4
@export var ai_profile: String = ""                     # AI behavior profile
@export var delayed_spawn: bool = false                 # Wave/reinforcement flag

# ============================================================================
# TACTICAL RPG PROPERTIES
# ============================================================================

@export_group("Wave System")
@export var wave_tag: String = ""                       # "wave_1", "reinforcements", "boss_phase"
@export_range(0.0, 30.0, 0.5) var spawn_delay: float = 0.0  # Delay within wave
@export var spawn_condition: String = ""                # "player_enters_zone", "turn_5", "unit_dies"
@export_range(0.0, 1.0, 0.1) var spawn_probability: float = 1.0  # For random encounters

@export_group("Positioning & Behavior")
@export_enum("north", "south", "east", "west") var initial_facing: String = "south"
@export_enum("spawn", "patrol", "guard", "ambush") var spawn_behavior: String = "spawn"
@export var patrol_points: PackedVector2Array = PackedVector2Array()  # For patrol behavior
@export_range(0, 10, 1) var guard_radius: int = 3       # For guard behavior

@export_group("Tactical Role")
@export var formation_role: String = ""                 # "front_line", "back_line", "flanker"
@export var priority_target: bool = false               # Mark as high-value target

# ============================================================================
# INSPECTOR ENHANCEMENTS - Current Templates Only
# ============================================================================

@export_group("Template Selection")

# Current available enemy templates (TODO: Add more as created)
@export_enum("Void_01") var enemy_template: String = "" : set = _set_enemy_template

# TODO: Future enemy templates to add:
# - Void_02, Void_03, etc.
# - Luminous_01, Luminous_02, etc. 
# - Animal_Wolf_01, Animal_Bear_01, etc.
# - NPC_Guard_01, NPC_Merchant_01, etc.

# AI profiles for current enemies
@export_enum("default", "aggressive", "defensive") var ai_behavior: String = "default" : set = _set_ai_behavior

@export_group("Quick Setup")
@export var setup_enemy_void: bool = false : set = _setup_enemy_void
@export var setup_player_template: bool = false : set = _setup_player_template

# Instance ID management
@export_group("ID Management")
@export var auto_generate_id: bool = true
@export var regenerate_id_button: bool = false : set = _regenerate_id

# ============================================================================
# TEAM ENUMERATION
# ============================================================================

enum Team {
	PLAYER,
	ENEMY,
	NEUTRAL
}

# ============================================================================
# VALIDATION STATE
# ============================================================================

var _validation_cache: Dictionary = {}
var _is_valid: bool = false
var _validation_errors: PackedStringArray = PackedStringArray()

# ============================================================================
# INITIALIZATION
# ============================================================================

func _init(id: String = "", unit: String = "", spawn_team: Team = Team.PLAYER, 
		   center: Vector2i = Vector2i(0, 0), size: int = 1):
	"""Initialize with basic required data"""
	instance_id = id
	unit_ref = unit
	team = spawn_team
	center_cell = center
	footprint_size = clampi(size, 1, 4)  # 1x1 to 4x4 only
	
	if not instance_id.is_empty():
		_validate_all()

# ============================================================================
# INSPECTOR HELPER METHODS
# ============================================================================

func _set_enemy_template(value: String):
	enemy_template = value
	if not value.is_empty():
		unit_ref = value
		if team != Team.ENEMY:
			team = Team.ENEMY

func _set_ai_behavior(value: String):
	ai_behavior = value
	ai_profile = value

func _setup_enemy_void(value: bool):
	if value and Engine.is_editor_hint():
		team = Team.ENEMY
		unit_ref = "Void_01"
		enemy_template = "Void_01"
		ai_profile = "default"
		ai_behavior = "default"
		footprint_size = 1
		if instance_id.is_empty():
			instance_id = "enemy_void_1"
		print("✅ UnitSpawnDef: Set up as Void_01 enemy")

func _regenerate_id(value: bool):
	if value and Engine.is_editor_hint():
		instance_id = _generate_unique_id()
		print("🔄 UnitSpawnDef: Generated new instance_id: %s" % instance_id)

func _setup_player_template(value: bool):
	if value and Engine.is_editor_hint():
		team = Team.PLAYER
		unit_ref = "player_unit_placeholder"
		footprint_size = 1
		wave_tag = ""
		formation_role = ""
		if instance_id.is_empty():
			instance_id = "player_1"
		print("✅ UnitSpawnDef: Set up as player template (update unit_ref with actual player unit ID)")

func _generate_unique_id() -> String:
	"""Generate a unique instance ID"""
	var timestamp = Time.get_ticks_msec()
	var random_suffix = randi() % 1000
	
	var prefix = ""
	match team:
		Team.ENEMY: prefix = "enemy"
		Team.PLAYER: prefix = "player" 
		Team.NEUTRAL: prefix = "neutral"
	
	if not unit_ref.is_empty():
		return "%s_%s_%d_%d" % [prefix, unit_ref, timestamp, random_suffix]
	else:
		return "%s_%d_%d" % [prefix, timestamp, random_suffix]

# ============================================================================
# VALIDATION SYSTEM
# ============================================================================

func validate() -> bool:
	"""Validate this spawn definition and cache results"""
	_validation_errors.clear()
	_validation_cache.clear()
	
	_is_valid = _validate_all()
	return _is_valid

func _validate_all() -> bool:
	"""Run all validation checks"""
	var valid = true
	
	# Required fields
	if instance_id.is_empty():
		_add_validation_error("instance_id cannot be empty")
		valid = false
	
	if unit_ref.is_empty():
		_add_validation_error("unit_ref cannot be empty")
		valid = false
	
	# Instance ID format validation
	if not _validate_instance_id_format():
		valid = false
	
	# Footprint validation
	if not _validate_footprint():
		valid = false
	
	# Team-specific validation
	if not _validate_team_requirements():
		valid = false
	
	# Cache results
	_validation_cache["timestamp"] = Time.get_ticks_msec()
	_validation_cache["is_valid"] = valid
	_validation_cache["errors"] = _validation_errors.duplicate()
	
	return valid

func _validate_instance_id_format() -> bool:
	"""Validate instance_id follows expected format"""
	if instance_id.is_empty():
		return false
	
	# Check for valid characters (alphanumeric, underscore, colon, dash)
	var regex = RegEx.new()
	regex.compile("^[a-zA-Z0-9_:-]+$")
	
	if not regex.search(instance_id):
		_add_validation_error("instance_id contains invalid characters: %s" % instance_id)
		return false
	
	# Recommended format: "mapXX:spawnXX" but not enforced
	return true

func _validate_footprint() -> bool:
	"""Validate footprint size and constraints"""
	if footprint_size < 1:
		_add_validation_error("footprint_size must be at least 1 (1x1)")
		return false
	
	if footprint_size > 4:
		_add_validation_error("footprint_size cannot exceed 4 (4x4 max)")
		return false
	
	# Note: Position validation requires external tile system
	# That's handled by TileManager during placement
	
	return true

func _validate_team_requirements() -> bool:
	"""Enhanced validation for current templates"""
	match team:
		Team.ENEMY:
			# Validate against available enemy templates
			if unit_ref == "Void_01":
				# Valid current template
				pass
			elif unit_ref.is_empty():
				_add_validation_error("Enemy unit_ref cannot be empty")
				return false
			else:
				# TODO: Remove this warning when more templates are added
				print("⚠️ UnitSpawnDef: Enemy template '%s' not in current list (Void_01 only)" % unit_ref)
			
			# AI profile recommendation
			if ai_profile.is_empty():
				print("ℹ️ UnitSpawnDef: Enemy %s has no ai_profile, using 'default'" % instance_id)
				ai_profile = "default"
		
		Team.PLAYER:
			# Players use individual unit IDs, not templates
			if unit_ref.is_empty():
				_add_validation_error("Player unit_ref cannot be empty (use player unit ID)")
				return false
			
			# Clear AI profile for players
			if not ai_profile.is_empty():
				print("ℹ️ UnitSpawnDef: Player %s ai_profile cleared (not used for players)" % instance_id)
				ai_profile = ""
		
		Team.NEUTRAL:
			# Neutrals can use either templates or individual IDs
			if unit_ref.is_empty():
				_add_validation_error("Neutral unit_ref cannot be empty")
				return false
	
	return true

func _add_validation_error(error: String):
	"""Add validation error to list"""
	_validation_errors.append(error)
	print("❌ UnitSpawnDef validation: %s" % error)

# ============================================================================
# SPATIAL CALCULATIONS
# ============================================================================

func get_occupied_cells() -> Array[Vector2i]:
	"""Get all cells this unit will occupy (centered on center_cell)"""
	var cells: Array[Vector2i] = []
	
	# Calculate offset from center to top-left corner
	var half_size = footprint_size / 2
	var top_left = center_cell - Vector2i(half_size, half_size)
	
	for x in range(footprint_size):
		for y in range(footprint_size):
			cells.append(top_left + Vector2i(x, y))
	
	return cells

func get_footprint_bounds() -> Rect2i:
	"""Get bounding rectangle of footprint"""
	var half_size = footprint_size / 2
	var top_left = center_cell - Vector2i(half_size, half_size)
	return Rect2i(top_left, Vector2i(footprint_size, footprint_size))

func get_center_cell() -> Vector2i:
	"""Get center cell of footprint (which is just center_cell)"""
	return center_cell

func get_top_left_cell() -> Vector2i:
	"""Get top-left corner cell for systems that need it"""
	var half_size = footprint_size / 2
	return center_cell - Vector2i(half_size, half_size)

func contains_cell(cell: Vector2i) -> bool:
	"""Check if a cell is within this unit's footprint"""
	var bounds = get_footprint_bounds()
	return bounds.has_point(cell)

func overlaps_with(other: UnitSpawnDef) -> bool:
	"""Check if this spawn overlaps with another"""
	if not other:
		return false
	
	var our_bounds = get_footprint_bounds()
	var their_bounds = other.get_footprint_bounds()
	
	return our_bounds.intersects(their_bounds)

func get_distance_to(other: UnitSpawnDef) -> int:
	"""Get Manhattan distance to another spawn (center to center)"""
	if not other:
		return -1
	
	var our_center = get_center_cell()
	var their_center = other.get_center_cell()
	
	return absi(our_center.x - their_center.x) + absi(our_center.y - their_center.y)

func set_center_position(pos: Vector2i):
	"""Set the center position of this unit"""
	center_cell = pos

func move_by(offset: Vector2i):
	"""Move the unit by an offset"""
	center_cell += offset

# ============================================================================
# TEAM UTILITIES
# ============================================================================

func is_player() -> bool:
	"""Check if this is a player unit"""
	return team == Team.PLAYER

func is_enemy() -> bool:
	"""Check if this is an enemy unit"""
	return team == Team.ENEMY

func is_neutral() -> bool:
	"""Check if this is a neutral unit"""
	return team == Team.NEUTRAL

func get_team_name() -> String:
	"""Get team name as string"""
	match team:
		Team.PLAYER: return "Player"
		Team.ENEMY: return "Enemy"
		Team.NEUTRAL: return "Neutral"
		_: return "Unknown"

func is_ally_of(other: UnitSpawnDef) -> bool:
	"""Check if this unit is allied with another"""
	if not other:
		return false
	
	# Same team = allies (except neutrals)
	if team == other.team and team != Team.NEUTRAL:
		return true
	
	return false

func is_enemy_of(other: UnitSpawnDef) -> bool:
	"""Check if this unit is an enemy of another"""
	if not other:
		return false
	
	# Different teams = enemies (neutrals are not enemies of anyone)
	if team != Team.NEUTRAL and other.team != Team.NEUTRAL:
		return team != other.team
	
	return false

# ============================================================================
# TEMPLATE INFORMATION
# ============================================================================

func get_expected_template_path() -> String:
	"""Get expected file path for this template"""
	if team == Team.ENEMY and not unit_ref.is_empty():
		return "res://Units/templates/%s.tres" % unit_ref
	return ""

func is_current_template() -> bool:
	"""Check if this uses a current available template"""
	if team == Team.ENEMY:
		return unit_ref == "Void_01"  # TODO: Expand this list as templates are added
	return true  # Players use individual IDs

func get_template_info() -> String:
	"""Get info string for inspector display"""
	match team:
		Team.ENEMY:
			if unit_ref == "Void_01":
				return "✅ Current template"
			elif unit_ref.is_empty():
				return "❌ No template specified"
			else:
				return "⚠️ Template not yet created"
		Team.PLAYER:
			return "Player unit ID"
		_:
			return "Neutral unit"

# ============================================================================
# SERIALIZATION
# ============================================================================

func to_dict() -> Dictionary:
	"""Convert to dictionary for saving/loading"""
	return {
		"instance_id": instance_id,
		"unit_ref": unit_ref,
		"team": Team.keys()[team],
		"center_cell": {"x": center_cell.x, "y": center_cell.y},
		"footprint_size": footprint_size,
		"ai_profile": ai_profile,
		"delayed_spawn": delayed_spawn,
		# Tactical RPG properties
		"wave_tag": wave_tag,
		"spawn_delay": spawn_delay,
		"spawn_condition": spawn_condition,
		"spawn_probability": spawn_probability,
		"initial_facing": initial_facing,
		"spawn_behavior": spawn_behavior,
		"patrol_points": _serialize_packed_vector2_array(patrol_points),
		"guard_radius": guard_radius,
		"formation_role": formation_role,
		"priority_target": priority_target,
		"version": "2.2"
	}

func from_dict(data: Dictionary) -> bool:
	"""Load from dictionary"""
	if not data.has("instance_id") or not data.has("unit_ref"):
		push_error("UnitSpawnDef: Invalid data - missing required fields")
		return false
	
	instance_id = data.get("instance_id", "")
	unit_ref = data.get("unit_ref", "")
	
	# Parse team
	var team_str = data.get("team", "PLAYER")
	if Team.has(team_str):
		team = Team[team_str]
	else:
		team = Team.PLAYER
		print("⚠️ UnitSpawnDef: Unknown team '%s', defaulting to PLAYER" % team_str)
	
	# Parse center cell (handle backward compatibility with anchor_cell)
	var pos_data = data.get("center_cell", data.get("anchor_cell", {"x": 0, "y": 0}))
	center_cell = Vector2i(pos_data.get("x", 0), pos_data.get("y", 0))
	
	# If loading old anchor_cell data, convert to center
	if data.has("anchor_cell") and not data.has("center_cell"):
		var old_size = data.get("footprint_size", data.get("footprint_tiles", 1))
		var half_size = old_size / 2
		center_cell = Vector2i(pos_data.get("x", 0), pos_data.get("y", 0)) + Vector2i(half_size, half_size)
		print("ℹ️ UnitSpawnDef: Converted anchor_cell to center_cell")
	
	# Core properties
	footprint_size = data.get("footprint_size", data.get("footprint_tiles", 1))
	ai_profile = data.get("ai_profile", "")
	delayed_spawn = data.get("delayed_spawn", false)
	
	# Tactical RPG properties
	wave_tag = data.get("wave_tag", "")
	spawn_delay = data.get("spawn_delay", 0.0)
	spawn_condition = data.get("spawn_condition", "")
	spawn_probability = data.get("spawn_probability", 1.0)
	initial_facing = data.get("initial_facing", "south")
	spawn_behavior = data.get("spawn_behavior", "spawn")
	patrol_points = _deserialize_packed_vector2_array(data.get("patrol_points", []))
	guard_radius = data.get("guard_radius", 3)
	formation_role = data.get("formation_role", "")
	priority_target = data.get("priority_target", false)
	
	# Sync inspector fields
	if team == Team.ENEMY and unit_ref in ["Void_01"]:
		enemy_template = unit_ref
	ai_behavior = ai_profile if not ai_profile.is_empty() else "default"
	
	# Validate after loading
	return validate()

func _serialize_packed_vector2_array(arr: PackedVector2Array) -> Array:
	"""Convert PackedVector2Array to serializable format"""
	var result = []
	for vec in arr:
		result.append({"x": vec.x, "y": vec.y})
	return result

func _deserialize_packed_vector2_array(data: Array) -> PackedVector2Array:
	"""Convert serialized data back to PackedVector2Array"""
	var result = PackedVector2Array()
	for item in data:
		if item is Dictionary and item.has("x") and item.has("y"):
			result.append(Vector2(item.x, item.y))
	return result

func to_json() -> String:
	"""Convert to JSON string"""
	return JSON.stringify(to_dict())

func from_json(json_str: String) -> bool:
	"""Load from JSON string"""
	var json = JSON.new()
	var parse_result = json.parse(json_str)
	
	if parse_result != OK:
		push_error("UnitSpawnDef: Invalid JSON")
		return false
	
	return from_dict(json.get_data())

# ============================================================================
# DEBUGGING AND UTILITIES
# ============================================================================

func get_validation_info() -> Dictionary:
	"""Get validation state and errors"""
	return {
		"is_valid": _is_valid,
		"errors": _validation_errors,
		"last_validation": _validation_cache.get("timestamp", 0)
	}

func debug_print():
	"""Print debug information"""
	print("=== UnitSpawnDef Debug: %s ===" % instance_id)
	print("  Unit Ref: %s" % unit_ref)
	print("  Team: %s" % get_team_name())
	print("  Center: %s" % center_cell)
	print("  Footprint: %dx%d" % [footprint_size, footprint_size])
	print("  AI Profile: %s" % (ai_profile if not ai_profile.is_empty() else "none"))
	print("  Delayed Spawn: %s" % delayed_spawn)
	print("  Valid: %s" % _is_valid)
	print("  Template Info: %s" % get_template_info())
	print("  Occupied Cells: %s" % get_occupied_cells())
	print("  Top-Left: %s" % get_top_left_cell())
	
	if _validation_errors.size() > 0:
		print("  Validation Errors:")
		for error in _validation_errors:
			print("    - %s" % error)
	
	print("===============================")

func clone() -> UnitSpawnDef:
	"""Create a copy of this spawn definition"""
	var copy = UnitSpawnDef.new()
	copy.from_dict(to_dict())
	return copy

func _to_string() -> String:
	"""String representation for debugging"""
	return "UnitSpawnDef[%s: %s at %s (%dx%d)]" % [
		instance_id, unit_ref, center_cell, footprint_size, footprint_size
	]

# ============================================================================
# EDITOR SUPPORT
# ============================================================================

func _get_property_list() -> Array:
	"""Custom property list for Godot Inspector"""
	var properties = []
	
	# Group core properties
	properties.append({
		"name": "Spawn Configuration",
		"type": TYPE_NIL,
		"usage": PROPERTY_USAGE_GROUP
	})
	
	# Add validation and template status display
	if Engine.is_editor_hint():
		properties.append({
			"name": "validation_status",
			"type": TYPE_STRING,
			"usage": PROPERTY_USAGE_READ_ONLY,
			"hint": PROPERTY_HINT_NONE
		})
		
		properties.append({
			"name": "template_status",
			"type": TYPE_STRING,
			"usage": PROPERTY_USAGE_READ_ONLY,
			"hint": PROPERTY_HINT_NONE
		})
	
	return properties

func _get(property: StringName):
	"""Custom property getter"""
	match property:
		"validation_status":
			return "✅ Valid" if _is_valid else ("❌ Invalid: " + str(_validation_errors))
		"template_status":
			return get_template_info()
	
	return null

# ============================================================================
# STATIC UTILITIES
# ============================================================================

static func create_player_spawn(instance_id: String, unit_id: String, center_position: Vector2i, size: int = 1) -> UnitSpawnDef:
	"""Create a player spawn definition"""
	return UnitSpawnDef.new(instance_id, unit_id, Team.PLAYER, center_position, size)

static func create_enemy_spawn(instance_id: String, archetype_id: String, center_position: Vector2i, 
							   size: int = 1, ai_profile: String = "default") -> UnitSpawnDef:
	"""Create an enemy spawn definition"""
	var spawn = UnitSpawnDef.new(instance_id, archetype_id, Team.ENEMY, center_position, size)
	spawn.ai_profile = ai_profile
	spawn.ai_behavior = ai_profile
	if archetype_id == "Void_01":
		spawn.enemy_template = archetype_id
	return spawn

static func create_neutral_spawn(instance_id: String, unit_ref: String, center_position: Vector2i, size: int = 1) -> UnitSpawnDef:
	"""Create a neutral spawn definition"""
	return UnitSpawnDef.new(instance_id, unit_ref, Team.NEUTRAL, center_position, size)
