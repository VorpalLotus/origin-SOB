extends Node
class_name StatusEffectLibrary

# ============================================================================
# SIMPLE STORAGE - Dictionary-Based
# ============================================================================
var effects: Dictionary = {}  # effect_id: Dictionary

# ============================================================================
# LOAD FROM JSON/DATA FILES OR DEFINE INLINE
# ============================================================================
func _ready() -> void:
	_initialize_effect_templates()

func _initialize_effect_templates() -> void:
	"""Initialize all status effect templates as dictionaries"""
	
	# DAMAGE OVER TIME EFFECTS
	effects["burn"] = {
		"effect_id": "burn",
		"name": "Burn",
		"description": "Takes fire damage each turn",
		"kind": "DOT",
		"control_type": "none",
		"damage_type": "magic",
		"tick_flat_value": 3,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": true,
		"base_duration_turns": 3,
		"max_duration_turns": 5,
		"stack_mode": "add_stacks",
		"max_stacks": 3,
		"speed_multiplier": 1.0,
		"flat_stat_mods": {},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["fire", "dot", "debuff", "magic"]
	}
	
	effects["bleed"] = {
		"effect_id": "bleed",
		"name": "Bleeding",
		"description": "Loses health from bleeding wounds",
		"kind": "DOT",
		"control_type": "none",
		"damage_type": "physical",
		"tick_flat_value": 4,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": true,
		"base_duration_turns": 2,
		"max_duration_turns": 4,
		"stack_mode": "add_stacks",
		"max_stacks": 5,
		"speed_multiplier": 1.0,
		"flat_stat_mods": {},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["physical", "dot", "debuff", "wound"]
	}
	
	effects["acid"] = {
		"effect_id": "acid",
		"name": "Acid Burn",
		"description": "Corroding armor and flesh with acid",
		"kind": "DOT",
		"control_type": "none",
		"damage_type": "magic",
		"tick_flat_value": 2,
		"tick_pct_of_stat": 0.02,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": true,
		"base_duration_turns": 4,
		"max_duration_turns": 6,
		"stack_mode": "refresh_duration",
		"max_stacks": 1,
		"speed_multiplier": 1.0,
		"flat_stat_mods": {"defense": -2},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["acid", "dot", "debuff", "corrosive"]
	}
	
	effects["shock"] = {
		"effect_id": "shock",
		"name": "Shocked", 
		"description": "Electrical damage crackling through the body",
		"kind": "DOT",
		"control_type": "none",
		"damage_type": "magic",
		"tick_flat_value": 6,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": true,
		"triggers_on_turn_end": false,
		"base_duration_turns": 2,
		"max_duration_turns": 3,
		"stack_mode": "refresh_duration",
		"max_stacks": 1,
		"speed_multiplier": 0.8,
		"flat_stat_mods": {},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["electric", "dot", "debuff", "magic"]
	}
	
	# HEALING OVER TIME
	effects["hot"] = {
		"effect_id": "hot",
		"name": "Regeneration",
		"description": "Gradually restoring health",
		"kind": "HOT",
		"control_type": "none",
		"damage_type": "neutral",
		"tick_flat_value": -4,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": true,
		"triggers_on_turn_end": false,
		"base_duration_turns": 3,
		"max_duration_turns": 5,
		"stack_mode": "add_stacks",
		"max_stacks": 2,
		"speed_multiplier": 1.0,
		"flat_stat_mods": {},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["healing", "hot", "buff", "restoration"]
	}
	
	# CONTROL EFFECTS
	effects["frozen"] = {
		"effect_id": "frozen",
		"name": "Frozen",
		"description": "Completely immobilized by ice",
		"kind": "CONTROL",
		"control_type": "stun",
		"damage_type": "neutral",
		"tick_flat_value": 0,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": false,
		"base_duration_turns": 1,
		"max_duration_turns": 2,
		"stack_mode": "refresh_duration",
		"max_stacks": 1,
		"speed_multiplier": 0.0,
		"flat_stat_mods": {},
		"pct_stat_mods": {},
		"damage_type_multipliers": {"magic": 1.5},
		"dispellable": true,
		"tags": ["ice", "control", "debuff", "stun"]
	}
	
	effects["webbed"] = {
		"effect_id": "webbed",
		"name": "Webbed",
		"description": "Trapped in sticky webbing",
		"kind": "CONTROL",
		"control_type": "immobilize",
		"damage_type": "neutral",
		"tick_flat_value": 0,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": false,
		"base_duration_turns": 2,
		"max_duration_turns": 3,
		"stack_mode": "refresh_duration",
		"max_stacks": 1,
		"speed_multiplier": 1.0,
		"flat_stat_mods": {},
		"pct_stat_mods": {},
		"damage_type_multipliers": {"magic": 2.0},
		"dispellable": true,
		"tags": ["web", "control", "debuff", "immobilize"]
	}
	
	effects["immobilized"] = {
		"effect_id": "immobilized", 
		"name": "Immobilized",
		"description": "Unable to move from current position",
		"kind": "CONTROL",
		"control_type": "immobilize",
		"damage_type": "neutral",
		"tick_flat_value": 0,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": false,
		"base_duration_turns": 2,
		"max_duration_turns": 4,
		"stack_mode": "refresh_duration",
		"max_stacks": 1,
		"speed_multiplier": 1.0,
		"flat_stat_mods": {},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["control", "debuff", "immobilize"]
	}
	
	effects["slowed"] = {
		"effect_id": "slowed",
		"name": "Slowed",
		"description": "Movement and actions are sluggish",
		"kind": "CONTROL",
		"control_type": "slow",
		"damage_type": "neutral",
		"tick_flat_value": 0,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": false,
		"base_duration_turns": 3,
		"max_duration_turns": 5,
		"stack_mode": "refresh_duration",
		"max_stacks": 1,
		"speed_multiplier": 0.5,
		"flat_stat_mods": {},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["slow", "control", "debuff", "speed"]
	}
	
	effects["confused"] = {
		"effect_id": "confused",
		"name": "Confused",
		"description": "Disoriented and less effective in combat",
		"kind": "DEBUFF",
		"control_type": "none",
		"damage_type": "neutral",
		"tick_flat_value": 0,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": false,
		"base_duration_turns": 2,
		"max_duration_turns": 3,
		"stack_mode": "refresh_duration",
		"max_stacks": 1,
		"speed_multiplier": 1.0,
		"flat_stat_mods": {},
		"pct_stat_mods": {"power": -0.2, "intellect": -0.2},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["mental", "debuff", "confusion"]
	}
	
	effects["charmed"] = {
		"effect_id": "charmed",
		"name": "Charmed",
		"description": "Mind influenced by magical charm",
		"kind": "CONTROL",
		"control_type": "none",
		"damage_type": "neutral",
		"tick_flat_value": 0,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": false,
		"base_duration_turns": 2,
		"max_duration_turns": 3,
		"stack_mode": "refresh_duration",
		"max_stacks": 1,
		"speed_multiplier": 1.0,
		"flat_stat_mods": {},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"special_rules": "cannot_target_allies",
		"tags": ["mental", "control", "charm", "magic"]
	}
	
	# BUFF EFFECTS
	effects["alert"] = {
		"effect_id": "alert",
		"name": "Alert",
		"description": "Heightened awareness and reflexes",
		"kind": "BUFF",
		"control_type": "none",
		"damage_type": "neutral",
		"tick_flat_value": 0,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": false,
		"base_duration_turns": 4,
		"max_duration_turns": 6,
		"stack_mode": "refresh_duration",
		"max_stacks": 1,
		"speed_multiplier": 1.2,
		"flat_stat_mods": {"luck": 5},
		"pct_stat_mods": {"speed": 0.15},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["awareness", "buff", "speed", "mental"]
	}
	
	print("StatusEffectLibrary: Initialized %d effect templates" % effects.size())

# ============================================================================
# ALTERNATIVE: LOAD FROM JSON FILES
# ============================================================================
func load_effects_from_json(file_path: String = "res://data/status_effects.json") -> void:
	"""Load status effects from JSON file"""
	if not FileAccess.file_exists(file_path):
		print("StatusEffectLibrary: JSON file not found: %s" % file_path)
		return
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		print("StatusEffectLibrary: Cannot open JSON file: %s" % file_path)
		return
	
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var parse_result = json.parse(json_string)
	
	if parse_result != OK:
		print("StatusEffectLibrary: JSON parse error: %s" % json.get_error_message())
		return
	
	var json_data = json.data
	if typeof(json_data) != TYPE_DICTIONARY:
		print("StatusEffectLibrary: JSON root must be a dictionary")
		return
	
	effects = json_data
	print("StatusEffectLibrary: Loaded %d effects from JSON" % effects.size())

# ============================================================================
# ALTERNATIVE: LOAD FROM .TRES FILES (Convert to Dictionary)
# ============================================================================
func load_all_effects_from_tres(directory_path: String = "res://MajorSystems/UnitSystems/StatusEffectsSystem/") -> void:
	"""Load all .tres files from directory and convert to dictionaries"""
	if not DirAccess.dir_exists_absolute(directory_path):
		print("StatusEffectLibrary: Directory not found: %s" % directory_path)
		return
	
	var dir = DirAccess.open(directory_path)
	if not dir:
		print("StatusEffectLibrary: Cannot open directory: %s" % directory_path)
		return
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	var loaded_count = 0
	
	while file_name != "":
		if file_name.ends_with(".tres"):
			var full_path = directory_path + file_name
			var effect_resource = load(full_path)
			
			if effect_resource and effect_resource.has_method("is_valid") and effect_resource.is_valid():
				# Convert StatusEffectBase resource to dictionary
				var effect_dict = _convert_resource_to_dictionary(effect_resource)
				effects[effect_resource.effect_id] = effect_dict
				loaded_count += 1
			else:
				print("StatusEffectLibrary: Failed to load: %s" % file_name)
		
		file_name = dir.get_next()
	
	print("StatusEffectLibrary: Loaded %d effects from %s" % [loaded_count, directory_path])

func _convert_resource_to_dictionary(resource) -> Dictionary:
	"""Convert StatusEffectBase resource to dictionary format"""
	return {
		"effect_id": resource.effect_id,
		"name": resource.name,
		"description": resource.description,
		"kind": _status_kind_to_string(resource.kind),
		"control_type": _control_type_to_string(resource.control_type),
		"damage_type": _damage_type_to_string(resource.damage_type),
		"tick_flat_value": resource.tick_flat_value,
		"tick_pct_of_stat": resource.tick_pct_of_stat,
		"tick_stat_ref": resource.tick_stat_ref,
		"triggers_on_turn_start": resource.triggers_on_turn_start,
		"triggers_on_turn_end": resource.triggers_on_turn_end,
		"base_duration_turns": resource.base_duration_turns,
		"max_duration_turns": resource.max_duration_turns,
		"stack_mode": _stack_mode_to_string(resource.stack_mode),
		"max_stacks": resource.max_stacks,
		"speed_multiplier": resource.speed_multiplier,
		"flat_stat_mods": resource.flat_stat_mods,
		"pct_stat_mods": resource.pct_stat_mods,
		"damage_type_multipliers": resource.damage_type_multipliers,
		"dispellable": resource.dispellable,
		"tags": Array(resource.tags)
	}

func _status_kind_to_string(kind) -> String:
	match kind:
		0: return "BUFF"
		1: return "DEBUFF" 
		2: return "DOT"
		3: return "CONTROL"
		4: return "SPECIAL"
		5: return "HOT"
		_: return "DEBUFF"

func _control_type_to_string(control_type) -> String:
	match control_type:
		0: return "none"
		1: return "stun"
		2: return "slow"
		3: return "immobilize"
		_: return "none"

func _damage_type_to_string(damage_type) -> String:
	match damage_type:
		0: return "physical"
		1: return "magic"
		2: return "true"
		3: return "void"
		4: return "neutral"
		5: return "environmental"
		_: return "physical"

func _stack_mode_to_string(stack_mode) -> String:
	match stack_mode:
		0: return "none"
		1: return "refresh_duration"
		2: return "add_stacks"
		3: return "extend_duration"
		_: return "refresh_duration"

# ============================================================================
# SIMPLE LOOKUP - Updated for Dictionary
# ============================================================================
func get_effect(effect_id: String) -> Dictionary:
	"""Get effect template by ID"""
	return effects.get(effect_id, {})

func has_effect(effect_id: String) -> bool:
	"""Check if effect exists"""
	return effects.has(effect_id)

func get_all_effect_ids() -> Array[String]:
	"""Get all loaded effect IDs"""
	var ids: Array[String] = []
	for key in effects.keys():
		ids.append(key)
	return ids

# ============================================================================
# QUERY METHODS
# ============================================================================
func get_effects_by_kind(kind: String) -> Array[String]:
	"""Get all effects of a specific kind"""
	var result: Array[String] = []
	for effect_id in effects.keys():
		var effect_data = effects[effect_id]
		if effect_data.get("kind", "") == kind:
			result.append(effect_id)
	return result

func get_effects_by_tag(tag: String) -> Array[String]:
	"""Get all effects with a specific tag"""
	var result: Array[String] = []
	for effect_id in effects.keys():
		var effect_data = effects[effect_id]
		var tags = effect_data.get("tags", [])
		if tag in tags:
			result.append(effect_id)
	return result

func get_dot_effects() -> Array[String]:
	"""Get all damage over time effects"""
	return get_effects_by_kind("DOT")

func get_hot_effects() -> Array[String]:
	"""Get all healing over time effects"""
	return get_effects_by_kind("HOT")

func get_control_effects() -> Array[String]:
	"""Get all control effects"""
	return get_effects_by_kind("CONTROL")

func get_buff_effects() -> Array[String]:
	"""Get all buff effects"""
	return get_effects_by_kind("BUFF")

func get_debuff_effects() -> Array[String]:
	"""Get all debuff effects"""
	return get_effects_by_kind("DEBUFF")

# ============================================================================
# DEBUG AND VALIDATION
# ============================================================================
func validate_all_effects() -> bool:
	"""Validate all loaded effects have required fields"""
	var valid = true
	var required_fields = ["effect_id", "name", "kind", "control_type", "damage_type"]
	
	for effect_id in effects.keys():
		var effect_data = effects[effect_id]
		for field in required_fields:
			if not effect_data.has(field):
				print("StatusEffectLibrary: Missing field '%s' in effect '%s'" % [field, effect_id])
				valid = false
	
	return valid

func debug_library() -> void:
	print("=== STATUS EFFECT LIBRARY DEBUG ===")
	print("Total Effects: %d" % effects.size())
	print("DOT Effects: %s" % get_dot_effects())
	print("HOT Effects: %s" % get_hot_effects())
	print("Control Effects: %s" % get_control_effects())
	print("Buff Effects: %s" % get_buff_effects())
	print("=====================================")
