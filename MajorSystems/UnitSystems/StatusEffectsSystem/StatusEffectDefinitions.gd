# ============================================================================
# STATUS EFFECT DEFINITIONS - Fixed to match sprite sheet indices
# ============================================================================
class_name StatusEffectDefinitions
extends RefCounted

# ============================================================================
# SPRITE SHEET INDEX MAPPING - Fixed typos and names
# ============================================================================
const NAME_TO_INDEX: Dictionary[String, int] = {
	"acid": 0,
	"slow": 1,        # Note: "slow" vs "slowed" in templates
	"shock": 2,
	"surprise": 3,    # Fixed: was "suprize"
	"haste": 4,
	"web": 5,         # Note: "web" vs "webbed" in templates  
	"burn": 6,
	"immobilized": 7, # Fixed: was "imoblized"
	"charmed": 8,
	"alert": 9,
	"hot": 10,
	"unknown": 11,
	"frozen": 12,
	"defending": 13,
	"buff": 14,
	"locked": 15,
	"confused": 16,
	"darkness": 17,
	"slowed": 18,
	"bleed": 19,
}

# ============================================================================
# STATUS EFFECT TEMPLATES - Complete definitions matching sprite indices
# ============================================================================
const STATUS_EFFECT_TEMPLATES = {
	# ========================================================================
	# DAMAGE OVER TIME EFFECTS
	# ========================================================================
	"burn": {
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
	},
	
	"bleed": {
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
	},
	
	"acid": {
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
	},
	
	"shock": {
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
	},
	
	# ========================================================================
	# HEALING OVER TIME EFFECTS  
	# ========================================================================
	"hot": {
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
	},
	
	# ========================================================================
	# CONTROL EFFECTS
	# ========================================================================
	"frozen": {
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
		"damage_type_multipliers": {"fire": 1.5},
		"dispellable": true,
		"tags": ["ice", "control", "debuff", "stun"]
	},
	
	"web": {
		"effect_id": "web",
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
		"damage_type_multipliers": {"fire": 2.0},
		"dispellable": true,
		"tags": ["web", "control", "debuff", "immobilize"]
	},
	
	"immobilized": {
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
	},
	
	"slowed": {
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
	},
	
	# Add "slow" as alias for "slowed" to match sprite index
	"slow": {
		"effect_id": "slow",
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
	},
	
	"confused": {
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
	},
	
	"charmed": {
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
	},
	
	# ========================================================================
	# BUFF EFFECTS
	# ========================================================================
	"alert": {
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
	},
	
	# ========================================================================
	# NEW EFFECTS - Missing from original but in sprite sheet
	# ========================================================================
	"surprise": {
		"effect_id": "surprise",
		"name": "Surprised",
		"description": "Caught off guard and vulnerable",
		"kind": "DEBUFF",
		"control_type": "none",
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
		"speed_multiplier": 1.0,
		"flat_stat_mods": {"defense": -3},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["debuff", "vulnerable", "mental"]
	},
	
	"haste": {
		"effect_id": "haste",
		"name": "Haste",
		"description": "Enhanced speed and agility",
		"kind": "BUFF",
		"control_type": "none",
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
		"speed_multiplier": 1.5,
		"flat_stat_mods": {"speed": 10},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["buff", "speed", "enhancement"]
	},
	
	"defending": {
		"effect_id": "defending",
		"name": "Defending",
		"description": "Taking a defensive stance",
		"kind": "BUFF",
		"control_type": "none",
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
		"speed_multiplier": 1.0,
		"flat_stat_mods": {"defense": 5},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": false,
		"tags": ["buff", "defense", "tactical"]
	},
	
	"buff": {
		"effect_id": "buff",
		"name": "Enhanced",
		"description": "Temporarily empowered",
		"kind": "BUFF",
		"control_type": "none",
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
		"speed_multiplier": 1.0,
		"flat_stat_mods": {"power": 3, "intellect": 3},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["buff", "enhancement", "generic"]
	},
	
	"locked": {
		"effect_id": "locked",
		"name": "Locked",
		"description": "Abilities are sealed and unusable",
		"kind": "CONTROL",
		"control_type": "silence",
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
		"tags": ["control", "debuff", "silence"]
	},
	
	"darkness": {
		"effect_id": "darkness",
		"name": "Darkness",
		"description": "Shrouded in shadow, accuracy reduced",
		"kind": "DEBUFF",
		"control_type": "none",
		"damage_type": "neutral",
		"tick_flat_value": 0,
		"tick_pct_of_stat": 0.0,
		"tick_stat_ref": "max_hp",
		"triggers_on_turn_start": false,
		"triggers_on_turn_end": false,
		"base_duration_turns": 3,
		"max_duration_turns": 4,
		"stack_mode": "refresh_duration",
		"max_stacks": 1,
		"speed_multiplier": 1.0,
		"flat_stat_mods": {"luck": -5},
		"pct_stat_mods": {},
		"damage_type_multipliers": {},
		"dispellable": true,
		"tags": ["debuff", "darkness", "accuracy"]
	},
	
	"unknown": {
		"effect_id": "unknown",
		"name": "Unknown Effect",
		"description": "An unidentified magical effect",
		"kind": "DEBUFF",
		"control_type": "none",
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
		"tags": ["debuff", "mystery", "unknown"]
	}
}

# ============================================================================
# HELPER FUNCTIONS FOR EFFECT MANAGEMENT
# ============================================================================

static func get_status_effect_template(effect_id: String) -> Dictionary:
	return STATUS_EFFECT_TEMPLATES.get(effect_id, {})

static func has_status_effect(effect_id: String) -> bool:
	return STATUS_EFFECT_TEMPLATES.has(effect_id)

static func get_all_effect_ids() -> Array[String]:
	var ids: Array[String] = []
	for key in STATUS_EFFECT_TEMPLATES.keys():
		ids.append(key)
	return ids

static func get_effects_by_kind(kind: String) -> Array[String]:
	var effects: Array[String] = []
	for effect_id in STATUS_EFFECT_TEMPLATES.keys():
		var template = STATUS_EFFECT_TEMPLATES[effect_id]
		if template.get("kind", "") == kind:
			effects.append(effect_id)
	return effects

static func get_effects_by_tag(tag: String) -> Array[String]:
	var effects: Array[String] = []
	for effect_id in STATUS_EFFECT_TEMPLATES.keys():
		var template = STATUS_EFFECT_TEMPLATES[effect_id]
		var tags = template.get("tags", [])
		if tag in tags:
			effects.append(effect_id)
	return effects

static func effect_has_property(effect_id: String, property: String, expected_value = null) -> bool:
	var template = get_status_effect_template(effect_id)
	if template.is_empty():
		return false
	
	if not template.has(property):
		return false
	
	if expected_value == null:
		return true
	
	return template[property] == expected_value

# ============================================================================
# SPRITE SHEET INTEGRATION HELPER
# ============================================================================
static func get_sprite_frame_index(effect_id: String) -> int:
	"""Get sprite frame index for effect, returns -1 if not found"""
	return NAME_TO_INDEX.get(effect_id, -1)

static func get_effect_id_from_frame(frame_index: int) -> String:
	"""Get effect ID from sprite frame index"""
	for effect_id in NAME_TO_INDEX.keys():
		if NAME_TO_INDEX[effect_id] == frame_index:
			return effect_id
	return "unknown"
