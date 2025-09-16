extends Resource
class_name ActiveAbility

# ============================================================================
# USAGE NOTES
# ============================================================================
# This class defines abilities for tactical combat systems.
#
# CREATION:
# - Create as .tres resources in the editor
# - Abilities are shared between units (stateless design)
# - ability_id = code identifier (snake_case), name = display text
#
# TARGETING MODES:
# - "single": One target within range
# - "self": Self-cast ability
# - "multi": Multiple targets selected by player
# - "template": AoE pattern around selected tile (uses targeting_template)
#
# AVAILABILITY SYSTEM:
# - "learned": Can be acquired through progression/books
# - "bloodline": Bloodline-specific abilities (rock-paper-scissors mechanics)
# - "starting": Available at character creation
#
# INTEGRATION:
# - Status effects processed separately by status component
# - Critical hits rolled from caster's luck stat during processing
# - uses_per_battle validated by processing system (grays out UI)
# - Animations play based on crit results from ability processing
# ============================================================================

# ============================================================================
# CORE IDENTITY
# ============================================================================
@export var name: String = ""
@export var ability_id: String = ""  # Code identifier (snake_case recommended)
@export var description: String = ""
@export var icon: Texture2D
@export var VFX: AudioStream

# ============================================================================
# ANIMATION DATA
# ============================================================================
@export_group("Animation")
@export var basic_animation: SpriteFrames  # Should include crit animations
@export var animation_name: StringName = &"default"
@export var anim_tint: Color = Color.WHITE
@export var anim_fps: float = 12.0
@export var crit_anim_tint: Color = Color.WHITE
@export var crit_anim_fps: float = 16.0
@export var spin_during_cast: bool = false
@export var has_casting_animation: bool = false
@export var has_finale_animation: bool = false
# ============================================================================
# TARGETING SYSTEM
# ============================================================================
@export_group("Targeting")
@export_enum("single", "self", "multi", "template")
var target_type: String = "single" : set = _set_target_type 

# Template targeting (for AoE patterns)
@export var targeting_template: TargetingTemplate  # Only used when target_type = "template"
@export var affects_caster: bool = false
# Multi-targeting configuration (only for "multi" type)
@export var max_targets: int = 3  # Maximum targets for multi-targeting
@export var min_targets: int = 1  # Minimum required targets
@export var can_target_same_unit: bool = false  # Allow hitting same target multiple times
@export var requires_all_targets: bool = false  # Must select max_targets or can use fewer

# ============================================================================
# RANGE AND POSITIONING
# ============================================================================
@export_group("Range")
@export var has_range_limit: bool = true
@export var max_range: int = 1  # Default melee range
@export var min_range: int = 0  # Can attack adjacent targets
@export_enum("melee", "ranged", "magic", "unlimited")
var range_type: String = "melee"

# ============================================================================
# UI CATEGORIZATION
# ============================================================================
@export_group("UI")
@export_enum("attack", "special")
var ui_category: String = "attack"

# ============================================================================
# USAGE RULES
# ============================================================================
@export_group("Usage")
@export var uses_per_battle: int = -1  # -1 = unlimited uses

# ============================================================================
# COST
# ============================================================================
@export_group("Costs")
@export var costs_health: bool = false : set = _set_costs_health
@export var health_cost: int = 0

# ============================================================================
# DAMAGE
# ============================================================================
@export_group("Damage Effects")
@export var deals_damage: bool = false : set = _set_deals_damage
@export var base_damage: int = 0
@export_enum("power", "defense", "magica", "intellect", "ego", "speed", "luck")
var attack_stat: String = "power"
@export_enum("power", "defense", "magica", "intellect", "ego", "speed", "luck")
var defense_stat: String = "defense"
@export_enum("physical", "magic", "true", "void", "bloodline")
var damage_type: String = "physical"
@export var scaling_factor: float = 1.0
@export var ignore_defense: bool = false
@export var crit_chance: float = 0.05  # Base crit chance (modified by luck during processing)
@export var triggers_counter_attack: bool = false
@export var counter_attack_description: String = "Triggers a counter attack from the target"

# ============================================================================
# HEALING
# ============================================================================
@export_group("Healing Effects")
@export var provides_healing: bool = false : set = _set_provides_healing
@export var healing_amount: int = 0
@export_enum("power", "defense", "magica", "intellect", "ego", "speed", "luck")
var healing_stat: String = "magica"
@export var healing_scaling_factor: float = 1.0

# ============================================================================
# STATUS
# ============================================================================
@export_group("Status Effects")
@export var applies_status_effects: bool = false : set = _set_applies_status_effects
@export var status_effects: Array[StatusEffectApplication] = []

# ============================================================================
# AVAILABILITY
# ============================================================================
@export var availability_data: Dictionary = {
	"learned": true,    # Can be learned through progression
	"bloodline": false, # Bloodline-specific ability
	"starting": true    # Available at character creation
}
const BASIC_ANIMATION = "basic"      # or "default"
const CRITICAL_ANIMATION = "critical"

# ============================================================================
# LOGIC SETTERS
# ============================================================================
func _set_costs_health(value: bool):
	costs_health = value
	notify_property_list_changed()

func _set_deals_damage(value: bool):
	deals_damage = value
	notify_property_list_changed()

func _set_provides_healing(value: bool):
	provides_healing = value
	notify_property_list_changed()

func _set_applies_status_effects(value: bool):
	applies_status_effects = value
	notify_property_list_changed()

func _set_target_type(value: String) -> void:
	target_type = value
	notify_property_list_changed()

func _get_property_list() -> Array:
	var props := []
	
	# Show template property only for template targeting
	if target_type == "template":
		props.append({
			"name": "targeting_template",
			"type": TYPE_OBJECT,
			"hint": PROPERTY_HINT_RESOURCE_TYPE,
			"hint_string": "TargetingTemplate"
		})
	
	# Multi-targeting properties are always visible for "multi" type
	# No conditional logic needed since we removed chain targeting
	
	return props

# ============================================================================
# VALIDATION
# ============================================================================
func is_valid() -> bool:
	if name.is_empty() or ability_id.is_empty():
		return false
	
	# Validate multi-targeting setup
	if target_type == "multi" and max_targets <= 1:
		return false
	
	# Validate template targeting
	if target_type == "template" and targeting_template == null:
		return false
		
	return true

func get_usage_restrictions() -> Array[String]:
	var restrictions: Array[String] = []
	if uses_per_battle > 0:
		restrictions.append("Limited uses per battle: %d" % uses_per_battle)
	if costs_health:
		restrictions.append("Costs %d health" % health_cost)
	return restrictions

func should_be_grayed_out(current_uses: int, caster_health: int) -> bool:
	if uses_per_battle > 0 and current_uses >= uses_per_battle:
		return true
	if costs_health and caster_health <= health_cost:
		return true
	return false

# ============================================================================
# EFFECT GETTERS
# ============================================================================
func get_base_damage() -> int:
	return base_damage if deals_damage else 0

func get_healing_amount() -> int:
	return healing_amount if provides_healing else 0

func get_status_effects() -> Array[StatusEffectApplication]:
	return status_effects.duplicate() if applies_status_effects else []

func get_status_effects_as_dictionaries() -> Array[Dictionary]:
	var dict_array: Array[Dictionary] = []
	if applies_status_effects:
		for effect_app in status_effects:
			dict_array.append(effect_app.to_dictionary())
	return dict_array
	
func get_health_cost() -> int:
	return health_cost if costs_health else 0

# ============================================================================
# TARGETING HELPERS
# ============================================================================
func uses_template_targeting() -> bool:
	return target_type == "template" and targeting_template != null

func get_targeting_template() -> TargetingTemplate:
	return targeting_template if uses_template_targeting() else null

func is_multi_targeting() -> bool:
	return target_type == "multi"

func can_repeat_targets() -> bool:
	return target_type == "multi" and can_target_same_unit

func get_targeting_description() -> String:
	match target_type:
		"single": 
			return "Single target"
		"self": 
			return "Self"
		"multi":
			var target_desc = "Select up to %d targets" % max_targets
			if requires_all_targets:
				target_desc = "Select %d targets" % max_targets
			return target_desc
		"template": 
			return "Area of effect"
		_: 
			return "Unknown targeting"

# ============================================================================
# COUNTER ATTACK HELPERS
# ============================================================================
func can_trigger_counter() -> bool:
	return triggers_counter_attack

func get_counter_description() -> String:
	if triggers_counter_attack:
		return counter_attack_description
	return "Does not trigger counter attacks"

# ============================================================================
# RANGE METHODS
# ============================================================================
func get_effective_min_range() -> int:
	var effective_min = min_range
	# logic for temporary range modifiers, status effects, etc. logic should not live here but inside excution or targeting
	# Example: effective_min = max(0, min_range - get_range_bonus())
	return effective_min

func get_effective_max_range() -> int:
	if not has_range_limit or range_type == "unlimited":
		return 999  # Effectively unlimited
	
	var effective_max = max_range
	# Add logic for temporary range modifiers wait logic does not live here
	# Example: effective_max += get_range_bonus()
	return effective_max

func can_target_at_distance(distance: int) -> bool:
	var min_r = get_effective_min_range()
	var max_r = get_effective_max_range()
	return distance >= min_r and distance <= max_r

func get_range_description() -> String:
	var min_r = get_effective_min_range()
	var max_r = get_effective_max_range()
	
	if range_type == "unlimited":
		return "Unlimited range" if min_r == 0 else "Range %d+ tiles" % min_r
	elif min_r == max_r:
		return "%d tile%s" % [min_r, "s" if min_r != 1 else ""]
	elif min_r == 0:
		return "Up to %d tiles" % max_r
	else:
		return "%d-%d tiles" % [min_r, max_r]

# ============================================================================
# ANIMATION HELPERS
# ============================================================================
func has_animations() -> bool:
	return basic_animation != null

func apply_animation_to(sprite: AnimatedSprite2D, was_critical: bool = false) -> void:
	if not has_animations():
		return

	sprite.sprite_frames = basic_animation

	var anim := animation_name
	if not basic_animation.has_animation(anim):
		var names := basic_animation.get_animation_names()
		anim = names[0] if not names.is_empty() else &""

	sprite.modulate = crit_anim_tint if was_critical else anim_tint

	var desired_fps := crit_anim_fps if was_critical else anim_fps
	var base_fps := basic_animation.get_animation_speed(anim)
	if base_fps <= 0.001:
		base_fps = 1.0

	sprite.speed_scale = desired_fps / base_fps

	if not anim.is_empty():
		sprite.play(anim)

# ============================================================================
# AVAILABILITY HELPERS
# ============================================================================
func is_available_by(type: String) -> bool:
	if not availability_data.has(type):
		return false
	var value = availability_data[type]
	return value if typeof(value) == TYPE_BOOL else true

# ============================================================================
# TAGGING SYSTEM
# ============================================================================
func get_tags() -> Array[String]:
	var tags: Array[String] = []

	tags.append("active_ability")
	tags.append("ui_" + ui_category)
	tags.append("target_" + target_type)

	# Simplified - no multi_targeting_mode subtags
	if target_type == "multi":
		tags.append("multi_targeting")

	for key in availability_data.keys():
		if is_available_by(key):
			tags.append("availability_" + key)

	if deals_damage:
		tags.append("damage_dealing")
		tags.append("damage_" + damage_type)

	if provides_healing:
		tags.append("healing")

	if applies_status_effects:
		tags.append("status_effects")

	if costs_health:
		tags.append("health_cost")

	if uses_per_battle > 0:
		tags.append("limited_uses")

	return tags
