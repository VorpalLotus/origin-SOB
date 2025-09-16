extends RefCounted
class_name UnitIdentityComponent

# ============================================================================
# RUNTIME IDENTITY DATA
# ============================================================================
var unit_id: String = ""
var unit_name: String = ""
var unit_title: String = ""
var portrait: Texture2D
var icon: Texture2D
var bloodline_id: String = ""
var is_recruitable: bool = true
var always_recruited: bool = false
var recruit_on_battle_end: bool = false 

# NEW: Three separate sprite frame resources
var sprite_frames: SpriteFrames # Basic animations: walk, idle, death
var sprite_frames_action: SpriteFrames # Actions: casting, attack, special
var sprite_frames_charm: SpriteFrames # Charm animations: charm, compliment, gift, kiss, seduce, passion

# Animation category mappings
const BASIC_ANIMATIONS = ["idle", "walk", "death", "defend", "victory"]
const ACTION_ANIMATIONS = ["attack", "cast", "special", "item"]
const CHARM_ANIMATIONS = ["charm", "compliment", "gift", "kiss", "seduce", "passion"]

# ============================================================================
# GETTER FUNCTIONS FOR EXTERNAL ACCESS
# ============================================================================

func get_sprite_frames() -> SpriteFrames:
	"""Get basic sprite frames resource"""
	return sprite_frames

func get_sprite_frames_action() -> SpriteFrames:
	"""Get action sprite frames resource"""
	return sprite_frames_action

func get_sprite_frames_charm() -> SpriteFrames:
	"""Get charm sprite frames resource"""
	return sprite_frames_charm

func get_unit_id() -> String:
	"""Get unit ID"""
	return unit_id

func get_unit_name() -> String:
	"""Get unit name"""
	return unit_name

func get_unit_title() -> String:
	"""Get unit title"""
	return unit_title

func get_portrait() -> Texture2D:
	"""Get portrait texture"""
	return portrait

func get_icon() -> Texture2D:
	"""Get icon texture"""
	return icon

func get_bloodline_id() -> String:
	"""Get bloodline ID"""
	return bloodline_id

func get_is_recruitable() -> bool:
	"""Get recruitable status"""
	return is_recruitable

func get_always_recruited() -> bool:
	"""Get always recruited status"""
	return always_recruited

func get_recruit_on_battle_end() -> bool:
	"""Get recruit on battle end status"""
	return recruit_on_battle_end

# ============================================================================
# SETTER FUNCTIONS FOR EXTERNAL MODIFICATION
# ============================================================================

func set_sprite_frames(new_sprite_frames: SpriteFrames) -> void:
	"""Set basic sprite frames resource"""
	sprite_frames = new_sprite_frames

func set_sprite_frames_action(new_sprite_frames_action: SpriteFrames) -> void:
	"""Set action sprite frames resource"""
	sprite_frames_action = new_sprite_frames_action

func set_sprite_frames_charm(new_sprite_frames_charm: SpriteFrames) -> void:
	"""Set charm sprite frames resource"""
	sprite_frames_charm = new_sprite_frames_charm

func set_unit_name(new_name: String) -> void:
	"""Set unit name"""
	unit_name = new_name

func set_unit_title(new_title: String) -> void:
	"""Set unit title"""
	unit_title = new_title

func set_portrait(new_portrait: Texture2D) -> void:
	"""Set portrait texture"""
	portrait = new_portrait

func set_icon(new_icon: Texture2D) -> void:
	"""Set icon texture"""
	icon = new_icon

func set_bloodline_id(new_bloodline_id: String) -> void:
	"""Set bloodline ID"""
	bloodline_id = new_bloodline_id

func set_is_recruitable(recruitable: bool) -> void:
	"""Set recruitable status"""
	is_recruitable = recruitable

func set_always_recruited(auto_recruit: bool) -> void:
	"""Set always recruited status"""
	always_recruited = auto_recruit

func set_recruit_on_battle_end(recruit_after: bool) -> void:
	"""Set recruit on battle end status"""
	recruit_on_battle_end = recruit_after

# ============================================================================
# PROPERTY CHECK FUNCTIONS (has_* style)
# ============================================================================

func has_sprite_frames() -> bool:
	"""Check if basic sprite frames are assigned"""
	return sprite_frames != null

func has_sprite_frames_action() -> bool:
	"""Check if action sprite frames are assigned"""
	return sprite_frames_action != null

func has_sprite_frames_charm() -> bool:
	"""Check if charm sprite frames are assigned"""
	return sprite_frames_charm != null

func has_portrait() -> bool:
	"""Check if portrait is assigned"""
	return portrait != null

func has_icon() -> bool:
	"""Check if icon is assigned"""
	return icon != null

func has_bloodline() -> bool:
	"""Check if bloodline is assigned"""
	return not bloodline_id.is_empty()

func has_unit_name() -> bool:
	"""Check if unit name is set"""
	return not unit_name.is_empty()

func has_unit_title() -> bool:
	"""Check if unit title is set"""
	return not unit_title.is_empty()

# ============================================================================
# 🎯 STANDARD TEMPLATE INITIALIZATION INTERFACE
# ============================================================================

func initialize_from_template(template_data: Dictionary) -> bool:
	"""STANDARD INTERFACE: Initialize from template data provided by GameUnitState"""
	print("🏗️ UnitIdentityComponent: Initializing %s from template" % unit_id)
	
	# Extract identity data from template
	var _identity_data = template_data
	
	# Basic identity data
	if template_data.has("unit_name"):
		unit_name = template_data.get("unit_name", "")
	if template_data.has("unit_title"):
		unit_title = template_data.get("unit_title", "")
	if template_data.has("portrait"):
		portrait = template_data.get("portrait", null)
	if template_data.has("icon"):
		icon = template_data.get("icon", null)
	if template_data.has("bloodline_id"):
		bloodline_id = template_data.get("bloodline_id", "")
	if template_data.has("is_recruitable"):
		is_recruitable = template_data.get("is_recruitable", true)
	if template_data.has("always_recruited"):
		always_recruited = template_data.get("always_recruited", false)
	if template_data.has("recruit_on_battle_end"):
		recruit_on_battle_end = template_data.get("recruit_on_battle_end", false)
	
	# NEW: Load all three sprite frame resources
	if template_data.has("sprite_frames"):
		sprite_frames = template_data.get("sprite_frames", null)
	if template_data.has("sprite_frames_action"):
		sprite_frames_action = template_data.get("sprite_frames_action", null)
	if template_data.has("sprite_frames_charm"):
		sprite_frames_charm = template_data.get("sprite_frames_charm", null)
	
	# Fallback: use unit_id as name if no name provided
	if unit_name.is_empty():
		unit_name = unit_id
	
	print("👤 UnitIdentityComponent: Initialized for %s - Name: '%s', Title: '%s', Bloodline: '%s'" % [unit_id, unit_name, unit_title, bloodline_id])
	
	# Log animation info for all sprite frame resources
	var total_animations = get_all_available_animations()
	print("🎬 UnitIdentityComponent: Loaded %d total animations across all sprite frames" % total_animations.size())
	_log_sprite_frame_info("Basic", sprite_frames)
	_log_sprite_frame_info("Action", sprite_frames_action)
	_log_sprite_frame_info("Charm", sprite_frames_charm)
	
	return true

func _log_sprite_frame_info(category_name: String, sprite_frame_resource: SpriteFrames):
	"""Helper to log sprite frame information"""
	if sprite_frame_resource:
		var anims = sprite_frame_resource.get_animation_names()
		print("  📦 %s Sprites: %d animations - %s" % [category_name, anims.size(), anims])
	else:
		print("  ⚠️ %s Sprites: Not assigned" % category_name)

# ============================================================================
# ENHANCED ANIMATION HELPERS
# ============================================================================

func get_sprite_frames_for_animation(animation_name: String) -> SpriteFrames:
	"""Get the appropriate sprite frames resource for a given animation"""
	if animation_name in BASIC_ANIMATIONS and sprite_frames:
		return sprite_frames
	elif animation_name in ACTION_ANIMATIONS and sprite_frames_action:
		return sprite_frames_action
	elif animation_name in CHARM_ANIMATIONS and sprite_frames_charm:
		return sprite_frames_charm
	
	# Fallback: check all sprite frames in order
	for sprite_frame_resource in [sprite_frames, sprite_frames_action, sprite_frames_charm]:
		if sprite_frame_resource and sprite_frame_resource.has_animation(animation_name):
			return sprite_frame_resource
	
	return null

func has_animation(animation_name: String) -> bool:
	"""Check if any sprite frames resource contains the specified animation"""
	return get_sprite_frames_for_animation(animation_name) != null

func get_available_animations_by_category() -> Dictionary:
	"""Get animations organized by category"""
	var result = {
		"basic": PackedStringArray(),
		"action": PackedStringArray(),
		"charm": PackedStringArray()
	}
	
	if sprite_frames:
		result.basic = sprite_frames.get_animation_names()
	if sprite_frames_action:
		result.action = sprite_frames_action.get_animation_names()
	if sprite_frames_charm:
		result.charm = sprite_frames_charm.get_animation_names()
	
	return result

func get_all_available_animations() -> PackedStringArray:
	"""Get list of all available animations across all sprite frames"""
	var all_animations = PackedStringArray()
	
	for sprite_frame_resource in [sprite_frames, sprite_frames_action, sprite_frames_charm]:
		if sprite_frame_resource:
			var animations = sprite_frame_resource.get_animation_names()
			for anim in animations:
				if not anim in all_animations:
					all_animations.append(anim)
	
	return all_animations

func get_animation_frame_count(animation_name: String) -> int:
	"""Get number of frames in a specific animation"""
	var sprite_frame_resource = get_sprite_frames_for_animation(animation_name)
	if sprite_frame_resource and sprite_frame_resource.has_animation(animation_name):
		return sprite_frame_resource.get_frame_count(animation_name)
	return 0

func has_required_animations() -> bool:
	"""Check if unit has the minimum required animations"""
	var required = ["idle", "walk", "attack", "charm"]
	for anim_name in required:
		if not has_animation(anim_name):
			return false
	return true

func get_animation_info() -> Dictionary:
	"""Get comprehensive animation information"""
	var categories = get_available_animations_by_category()
	var all_animations = get_all_available_animations()
	
	var info = {
		"has_basic_sprites": sprite_frames != null,
		"has_action_sprites": sprite_frames_action != null,
		"has_charm_sprites": sprite_frames_charm != null,
		"total_animation_count": all_animations.size(),
		"available_animations": all_animations,
		"animations_by_category": categories,
		"has_required_animations": has_required_animations()
	}
	
	# Add frame counts for all animations
	info["frame_counts"] = {}
	for anim_name in all_animations:
		info["frame_counts"][anim_name] = get_animation_frame_count(anim_name)
	
	return info

# ============================================================================
# SMART COMPONENT METHODS - Self-contained logic
# ============================================================================

func get_display_name() -> String:
	"""Get the best display name for this unit"""
	if not unit_title.is_empty():
		return unit_title
	elif not unit_name.is_empty():
		return unit_name
	else:
		return "Unknown Unit"

func get_bloodline_name() -> String:
	"""Get bloodline name - tries DataManager first, fallback to ID"""
	if bloodline_id.is_empty():
		return "None"
	
	# Try DataManager if available
	if DataManager and DataManager.is_initialized():
		var bloodline = DataManager.get_bloodline(bloodline_id)
		if bloodline:
			return bloodline.name
	
	# Fallback: return the ID capitalized
	return bloodline_id.capitalize()

func get_safe_portrait() -> Texture2D:
	"""Get portrait with fallback to icon or default"""
	if portrait:
		return portrait
	elif icon:
		return icon
	else:
		# Return a default portrait if available in DataManager or load system
		if DataManager and DataManager.is_initialized():
			return DataManager.get_default_portrait()
		return null

func has_valid_data() -> bool:
	"""Check if this identity component has the minimum required data"""
	# At minimum, we need either a name or title
	if unit_name.is_empty() and unit_title.is_empty():
		return false
	
	# Check for essential visual data (portrait OR icon)
	if not portrait and not icon:
		return false
	
	# Check for animation data - at least one sprite frames resource
	if not sprite_frames and not sprite_frames_action and not sprite_frames_charm:
		return false
	
	# Check for required animations
	if not has_required_animations():
		return false
	
	return true

# ============================================================================
# QUERY METHODS
# ============================================================================

func get_identity_info() -> Dictionary:
	"""Get comprehensive identity information"""
	return {
		"unit_name": unit_name,
		"unit_title": unit_title,
		"display_name": get_display_name(),
		"bloodline_id": bloodline_id,
		"bloodline_name": get_bloodline_name(),
		"has_bloodline": has_bloodline(),
		"is_recruitable": is_recruitable,
		"always_recruited": always_recruited,
		"recruit_on_battle_end": recruit_on_battle_end,
		"has_portrait": portrait != null,
		"has_icon": icon != null,
		"has_valid_data": has_valid_data(),
		"animation_info": get_animation_info()
	}

func get_recruitment_status() -> Dictionary:
	"""Get recruitment-related information"""
	return {
		"is_recruitable": is_recruitable,
		"always_recruited": always_recruited,
		"recruit_on_battle_end": recruit_on_battle_end
	}

func can_be_recruited() -> bool:
	"""Check if this unit can be recruited"""
	return is_recruitable or always_recruited

func should_auto_recruit() -> bool:
	"""Check if this unit should be automatically recruited"""
	return always_recruited or recruit_on_battle_end

# ============================================================================
# ANIMATION QUERIES FOR EXTERNAL SYSTEMS
# ============================================================================

func get_sprite_frames_for_animator(animation_category: String = "") -> SpriteFrames:
	"""Get sprite_frames resource for animation systems"""
	# If specific category requested
	match animation_category.to_lower():
		"basic", "movement":
			return sprite_frames
		"action", "combat":
			return sprite_frames_action
		"charm", "social":
			return sprite_frames_charm
		_:
			# Default: return the first available sprite frames
			if sprite_frames:
				return sprite_frames
			elif sprite_frames_action:
				return sprite_frames_action
			elif sprite_frames_charm:
				return sprite_frames_charm
			else:
				return null

func get_default_animation() -> String:
	"""Get the default animation name to play"""
	if has_animation("idle"):
		return "idle"
	else:
		var all_animations = get_all_available_animations()
		if all_animations.size() > 0:
			return all_animations[0]
		else:
			return ""

func get_combat_animation() -> String:
	"""Get the primary combat animation"""
	if has_animation("attack"):
		return "attack"
	elif has_animation("cast"):
		return "cast"
	elif has_animation("charm"):
		return "charm"
	else:
		return get_default_animation()

func get_charm_animation() -> String:
	"""Get the primary charm animation"""
	if has_animation("charm"):
		return "charm"
	elif has_animation("compliment"):
		return "compliment"
	elif has_animation("gift"):
		return "gift"
	else:
		return get_default_animation()

# ============================================================================
# DEBUG AND UTILITY
# ============================================================================

func debug_info() -> String:
	"""Get debug information about this component"""
	var info = "Identity: %s" % get_display_name()
	if has_bloodline():
		info += " [%s]" % get_bloodline_name()
	if not is_recruitable:
		info += " [NOT_RECRUITABLE]"
	if always_recruited:
		info += " [AUTO_RECRUIT]"
	
	var total_anims = get_all_available_animations().size()
	info += " [%d anims total]" % total_anims
	
	var sprite_status = []
	if sprite_frames: sprite_status.append("Basic")
	if sprite_frames_action: sprite_status.append("Action")
	if sprite_frames_charm: sprite_status.append("Charm")
	
	if sprite_status.size() > 0:
		info += " [%s]" % ", ".join(sprite_status)
	else:
		info += " [NO_SPRITES]"
	
	return info

func get_component_type() -> String:
	"""Get component type for GameUnitState"""
	return "identity"

func validate_component() -> bool:
	"""Validate component data integrity"""
	var valid = true
	
	if unit_name.is_empty() and unit_title.is_empty():
		print("❌ UnitIdentityComponent: No name or title for unit %s" % unit_id)
		valid = false
	
	if not sprite_frames and not sprite_frames_action and not sprite_frames_charm:
		print("❌ UnitIdentityComponent: No sprite_frames resources for unit %s" % unit_id)
		valid = false
	
	if not has_required_animations():
		print("❌ UnitIdentityComponent: Missing required animations for unit %s" % unit_id)
		var required = ["idle", "walk", "attack", "charm"]
		var missing = []
		for anim in required:
			if not has_animation(anim):
				missing.append(anim)
		print("   Missing: %s" % missing)
		valid = false
	
	if not has_valid_data():
		print("❌ UnitIdentityComponent: Invalid data for unit %s" % unit_id)
		valid = false
	
	return valid

func print_detailed_info():
	"""Print detailed component information for debugging"""
	print("=== UnitIdentityComponent: %s ===" % unit_id)
	print("Display Name: %s" % get_display_name())
	print("Bloodline: %s (%s)" % [get_bloodline_name(), bloodline_id])
	print("Recruitment: recruitable=%s, auto=%s, battle_end=%s" % [is_recruitable, always_recruited, recruit_on_battle_end])
	
	var categories = get_available_animations_by_category()
	print("Animation Resources:")
	print("  Basic Sprites: %s (%d animations)" % ["✓" if sprite_frames else "✗", categories.basic.size()])
	if categories.basic.size() > 0:
		for anim in categories.basic:
			print("    - %s: %d frames" % [anim, get_animation_frame_count(anim)])
	
	print("  Action Sprites: %s (%d animations)" % ["✓" if sprite_frames_action else "✗", categories.action.size()])
	if categories.action.size() > 0:
		for anim in categories.action:
			print("    - %s: %d frames" % [anim, get_animation_frame_count(anim)])
	
	print("  Charm Sprites: %s (%d animations)" % ["✓" if sprite_frames_charm else "✗", categories.charm.size()])
	if categories.charm.size() > 0:
		for anim in categories.charm:
			print("    - %s: %d frames" % [anim, get_animation_frame_count(anim)])
	
	print("Total Animations: %d" % get_all_available_animations().size())
	print("Valid: %s" % has_valid_data())

# ============================================================================
# STATIC HELPER METHODS
# ============================================================================

static func create_default_component(target_unit_id: String) -> UnitIdentityComponent:
	"""Create a component with default values"""
	var component = UnitIdentityComponent.new()
	component.unit_id = target_unit_id
	component.unit_name = target_unit_id
	component.unit_title = ""
	component.bloodline_id = ""
	component.is_recruitable = true
	# Note: sprite_frames will be null - these need to be set later
	return component

static func create_component_from_template(target_unit_id: String, template_data: Dictionary) -> UnitIdentityComponent:
	"""Create component from template data"""
	var component = UnitIdentityComponent.new()
	component.unit_id = target_unit_id
	component.initialize_from_template(template_data)
	return component
