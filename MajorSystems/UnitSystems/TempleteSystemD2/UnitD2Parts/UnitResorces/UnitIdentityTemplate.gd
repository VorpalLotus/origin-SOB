extends Resource
class_name UnitIdentityTemplate
# Template version - for UnitD2 resources, contains all the complex loading logic

# ============================================================================
# CORE IDENTITY
# ============================================================================
@export var unit_title: String = ""  # Optional: "Commander", "Feral Mage", etc.
@export var portrait: Texture2D
@export var icon: Texture2D
@export var unit_name: String = ""

# ============================================================================
# RECRUITMENT FLAGS
# ============================================================================
@export var is_recruitable: bool = true
@export var always_recruited: bool = false
@export var recruit_on_battle_end: bool = false

# ============================================================================
# ANIMATIONS - THREE SEPARATE SPRITEFRAMES RESOURCES
# ============================================================================
# Basic animations: walk, idle, death, defend, victory
@export var sprite_frames: SpriteFrames
# Actions: casting, attack, special, item
@export var sprite_frames_action: SpriteFrames
# Charm animations: charm, compliment, gift, kiss, seduce, passion
@export var sprite_frames_charm: SpriteFrames

# Animation category definitions
const BASIC_ANIMATIONS = ["idle", "walk", "death", "defend", "victory"]
const ACTION_ANIMATIONS = ["attack", "cast", "special", "item"]
const CHARM_ANIMATIONS = ["charm", "compliment", "gift", "kiss", "seduce", "passion"]
const REQUIRED_ANIMATIONS = ["idle", "walk", "attack", "charm"]

# ============================================================================
# BLOODLINE - HARDCODED DROPDOWN
# ============================================================================
@export_enum("Hollows", "vark", "curio", "rifter", "kalixis", "asylon", "luminous", "void", "creator")
var bloodline_id: String = ""

# Cached bloodline resource (loaded on demand)
var _cached_bloodline: BloodlineData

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

func get_available_animations() -> PackedStringArray:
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

func validate_animations() -> bool:
	"""Validate that required animations are present"""
	var missing_animations = []
	for anim_name in REQUIRED_ANIMATIONS:
		if not has_animation(anim_name):
			missing_animations.append(anim_name)
	
	if missing_animations.size() > 0:
		print("❌ UnitIdentityTemplate: Missing required animations for '%s': %s" % [unit_title, missing_animations])
		return false
	
	# Check that at least one sprite frames resource is assigned
	if not sprite_frames and not sprite_frames_action and not sprite_frames_charm:
		print("❌ UnitIdentityTemplate: No sprite_frames resources assigned for '%s'" % unit_title)
		return false
	
	return true

func get_sprite_frames_status() -> Dictionary:
	"""Get status of all sprite frames resources"""
	return {
		"has_basic": sprite_frames != null,
		"has_action": sprite_frames_action != null,
		"has_charm": sprite_frames_charm != null,
		"basic_count": sprite_frames.get_animation_names().size() if sprite_frames else 0,
		"action_count": sprite_frames_action.get_animation_names().size() if sprite_frames_action else 0,
		"charm_count": sprite_frames_charm.get_animation_names().size() if sprite_frames_charm else 0
	}

# ============================================================================
# BLOODLINE ACCESS
# ============================================================================
func get_bloodline() -> BloodlineData:
	"""Get bloodline resource - loads and caches on demand"""
	if _cached_bloodline != null:
		return _cached_bloodline
	
	if bloodline_id.is_empty():
		return null
	
	_cached_bloodline = _load_bloodline(bloodline_id)
	return _cached_bloodline

func _load_bloodline(id: String) -> BloodlineData:
	"""Load bloodline from available sources"""
	# Try DataManager first (if available)
	if DataManager and DataManager.is_initialized():
		return DataManager.get_bloodline(id)
	
	# Fallback: Direct file loading
	var path = "res://Data/Bloodlines/%s.tres" % id
	if ResourceLoader.exists(path):
		return load(path) as BloodlineData
	
	# Scan directory fallback
	return _scan_for_bloodline(id)

func _scan_for_bloodline(id: String) -> BloodlineData:
	"""Scan bloodline directory for matching ID"""
	var dir = DirAccess.open("res://Data/Bloodlines/")
	if not dir:
		return null
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		if file_name.ends_with(".tres"):
			var bloodline = load("res://Data/Bloodlines/" + file_name) as BloodlineData
			if bloodline and bloodline.bloodline_id == id:
				return bloodline
		file_name = dir.get_next()
	
	return null

# ============================================================================
# BLOODLINE HELPERS
# ============================================================================
func has_bloodline() -> bool:
	return not bloodline_id.is_empty()

func get_bloodline_name() -> String:
	var bloodline = get_bloodline()
	return bloodline.name if bloodline else "None"

func get_bloodline_description() -> String:
	var bloodline = get_bloodline()
	return bloodline.description if bloodline else ""

func get_bloodline_symbol() -> Texture2D:
	var bloodline = get_bloodline()
	return bloodline.symbol if bloodline else null

func get_shared_abilities() -> Array[String]:
	var bloodline = get_bloodline()
	return bloodline.get_ability_ids() if bloodline else []

# ============================================================================
# VALIDATION
# ============================================================================
func is_valid() -> bool:
	# Validate animations
	if not validate_animations():
		return false
	
	# Validate bloodline exists if specified
	if not bloodline_id.is_empty():
		if get_bloodline() == null:
			print("❌ UnitIdentityTemplate: Invalid bloodline_id '%s'" % bloodline_id)
			return false
	
	return true

# ============================================================================
# CACHE MANAGEMENT
# ============================================================================
func clear_bloodline_cache():
	_cached_bloodline = null

func refresh_bloodline_cache():
	clear_bloodline_cache()
	if has_bloodline():
		get_bloodline()  # Reload

# ============================================================================
# CONVERSION TO RUNTIME DATA
# ============================================================================
func to_runtime_data() -> Dictionary:
	"""Convert template to runtime component data"""
	return {
		"unit_title": unit_title,
		"unit_name": unit_name,
		"portrait": portrait,
		"icon": icon,
		"bloodline_id": bloodline_id,
		"is_recruitable": is_recruitable,
		"always_recruited": always_recruited,
		"recruit_on_battle_end": recruit_on_battle_end,
		"sprite_frames": sprite_frames,
		"sprite_frames_action": sprite_frames_action,
		"sprite_frames_charm": sprite_frames_charm,
		"available_animations": get_available_animations()
	}

# ============================================================================
# DEBUG
# ============================================================================
func print_info():
	print("=== Unit Identity: %s ===" % unit_title)
	print("Name: %s" % unit_name)
	print("Bloodline: %s (%s)" % [get_bloodline_name(), bloodline_id])
	print("Recruitable: %s" % is_recruitable)
	print("Abilities: %s" % get_shared_abilities())
	
	var categories = get_available_animations_by_category()
	var status = get_sprite_frames_status()
	
	print("Animation Resources:")
	print("  Basic Sprites: %s (%d animations)" % ["✓" if status.has_basic else "✗", status.basic_count])
	if status.basic_count > 0:
		for anim in categories.basic:
			print("    - %s: %d frames" % [anim, get_animation_frame_count(anim)])
	
	print("  Action Sprites: %s (%d animations)" % ["✓" if status.has_action else "✗", status.action_count])
	if status.action_count > 0:
		for anim in categories.action:
			print("    - %s: %d frames" % [anim, get_animation_frame_count(anim)])
	
	print("  Charm Sprites: %s (%d animations)" % ["✓" if status.has_charm else "✗", status.charm_count])
	if status.charm_count > 0:
		for anim in categories.charm:
			print("    - %s: %d frames" % [anim, get_animation_frame_count(anim)])
	
	print("Total Animations: %d" % get_available_animations().size())

# ============================================================================
# SPRITE FRAMES UTILITY METHODS
# ============================================================================

func get_sprite_frames_by_category(category: String) -> SpriteFrames:
	"""Get sprite frames resource by category name"""
	match category.to_lower():
		"basic", "movement":
			return sprite_frames
		"action", "combat":
			return sprite_frames_action
		"charm", "social":
			return sprite_frames_charm
		_:
			return null

func has_complete_animation_set() -> bool:
	"""Check if all three sprite frames categories are assigned"""
	return sprite_frames != null and sprite_frames_action != null and sprite_frames_charm != null

func get_missing_sprite_frame_categories() -> Array[String]:
	"""Get list of missing sprite frame categories"""
	var missing = []
	if not sprite_frames:
		missing.append("basic")
	if not sprite_frames_action:
		missing.append("action")
	if not sprite_frames_charm:
		missing.append("charm")
	return missing

func get_animation_distribution() -> Dictionary:
	"""Get detailed breakdown of animations by category"""
	var categories = get_available_animations_by_category()
	return {
		"basic_animations": categories.basic,
		"action_animations": categories.action,
		"charm_animations": categories.charm,
		"total_count": get_available_animations().size(),
		"has_complete_set": has_complete_animation_set(),
		"missing_categories": get_missing_sprite_frame_categories()
	}

# ============================================================================
# MIGRATION HELPER (Updated for three sprite frames)
# ============================================================================
func create_sprite_frames_from_paths(
	basic_paths: Dictionary = {},  # {"idle": "path", "walk": "path", etc.}
	action_paths: Dictionary = {}, # {"attack": "path", "cast": "path", etc.}
	charm_paths: Dictionary = {}   # {"charm": "path", "gift": "path", etc.}
) -> Dictionary:
	"""Helper function to migrate from old path-based system to three SpriteFrames"""
	var result = {
		"sprite_frames": null,
		"sprite_frames_action": null,
		"sprite_frames_charm": null
	}
	
	# Create basic sprite frames
	if basic_paths.size() > 0:
		result.sprite_frames = _create_sprite_frames_from_path_dict(basic_paths)
	
	# Create action sprite frames
	if action_paths.size() > 0:
		result.sprite_frames_action = _create_sprite_frames_from_path_dict(action_paths)
	
	# Create charm sprite frames
	if charm_paths.size() > 0:
		result.sprite_frames_charm = _create_sprite_frames_from_path_dict(charm_paths)
	
	return result

func _create_sprite_frames_from_path_dict(path_dict: Dictionary) -> SpriteFrames:
	"""Helper to create SpriteFrames from a dictionary of animation_name: path"""
	var new_sprite_frames = SpriteFrames.new()
	
	for anim_name in path_dict:
		var path = path_dict[anim_name]
		if path != "" and ResourceLoader.exists(path):
			var anim_resource = load(path)
			# This would need to be adapted based on your animation resource structure
			# You might need to extract frames from your existing animation resources
			new_sprite_frames.add_animation(anim_name)
			# Add frames to the animation here...
			# Example: new_sprite_frames.add_frame(anim_name, frame_texture)
	
	return new_sprite_frames

# Example usage of migration helper:
func migrate_from_old_format(old_data: Dictionary):
	"""Example of how to migrate old single sprite_frames to new three-category system"""
	if old_data.has("sprite_frames") and old_data.sprite_frames != null:
		var old_sprite_frames = old_data.sprite_frames as SpriteFrames
		var old_animations = old_sprite_frames.get_animation_names()
		
		# Split animations into categories
		sprite_frames = SpriteFrames.new()
		sprite_frames_action = SpriteFrames.new()
		sprite_frames_charm = SpriteFrames.new()
		
		for anim_name in old_animations:
			var target_sprite_frames: SpriteFrames
			
			if anim_name in BASIC_ANIMATIONS:
				target_sprite_frames = sprite_frames
			elif anim_name in ACTION_ANIMATIONS:
				target_sprite_frames = sprite_frames_action
			elif anim_name in CHARM_ANIMATIONS:
				target_sprite_frames = sprite_frames_charm
			else:
				# Default to basic for unknown animations
				target_sprite_frames = sprite_frames
			
			# Copy animation to appropriate sprite frames
			target_sprite_frames.add_animation(anim_name)
			var frame_count = old_sprite_frames.get_frame_count(anim_name)
			for i in range(frame_count):
				var frame = old_sprite_frames.get_frame_texture(anim_name, i)
				target_sprite_frames.add_frame(anim_name, frame)
		
		print("✅ Migrated animations from old format to new three-category system")
		print_info()  # Show the results
