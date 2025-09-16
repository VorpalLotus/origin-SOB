# ============================================================================
# BATTLE ANIMATION MANAGER - Updated for Three SpriteFrames System
# ============================================================================
extends Node
class_name BattleAnimationManager

# ============================================================================
# CONSTANTS
# ============================================================================
const TILE_SIZE: int = 256

# ============================================================================
# DEPENDENCY INJECTION
# ============================================================================
@export var battle_registry: BattleRegistry
@export var tile_manager: TileManager
@export var battle_event_bus: BattleEventBus
var dependencies_ready: bool = false

# ============================================================================
# VISUAL NODE REFERENCES
# ============================================================================
var battle_units_parent: Node2D
var active_animation_timers: Dictionary = {}  # unit_id -> Timer
var looping_animations: Array[String] = ["idle", "walk"]  # Animations that should loop
var auto_return_to_idle: bool = true  # Global setting

# ============================================================================
# RESOURCE CACHING - Updated for Three SpriteFrames
# ============================================================================
var sprite_frames_cache: Dictionary = {}    # sprite_frames_resource -> reference_count
var units_with_sprite_frames: Dictionary = {}  # unit_id -> {"basic": SpriteFrames, "action": SpriteFrames, "charm": SpriteFrames}
var cache_access_order: Array[SpriteFrames] = []
var cache_size_limit: int = 30  # Increased for three resources per unit

# ============================================================================
# ANIMATION CATEGORY MAPPINGS
# ============================================================================
const BASIC_ANIMATIONS = ["idle", "walk", "death", "defend", "victory"]
const ACTION_ANIMATIONS = ["attack", "cast", "special", "item"]
const CHARM_ANIMATIONS = ["charm", "compliment", "gift", "kiss", "seduce", "passion", "betrayal"]

# ============================================================================
# DIRECTIONAL ANIMATION CONFIG
# ============================================================================
enum Direction {
	WEST,   # Base direction
	EAST,   # Flipped horizontally
	NORTH,  # Flipped horizontally
	SOUTH   # Uses west sprites
}

var direction_mappings: Dictionary = {
	"west": Direction.WEST,
	"east": Direction.EAST,
	"north": Direction.NORTH,
	"south": Direction.SOUTH,
	"left": Direction.WEST,
	"right": Direction.EAST,
	"up": Direction.NORTH,
	"down": Direction.SOUTH
}

# ============================================================================
# BATTLE STATE
# ============================================================================
var is_combat_active: bool = false

# ============================================================================
# INITIALIZATION
# ============================================================================
func _dependencies_ready() -> bool:
	return battle_registry != null and tile_manager != null and battle_event_bus != null

func _ready():
	if _dependencies_ready():
		_complete_initialization()
	else:
		print("BattleAnimationManager: Waiting for Inspector-assigned dependencies...")

func _complete_initialization():
	if not _dependencies_ready():
		push_error("BattleAnimationManager: Cannot complete initialization without dependencies")
		return
	_find_battle_units_parent()
	_connect_to_event_bus()
	print("BattleAnimationManager: Ready for three-sprite-frames animation management")

func _connect_to_event_bus():
	"""Connect to essential events"""
	if not battle_event_bus:
		push_error("BattleAnimationManager: battle_event_bus not assigned in Inspector")
		return

	# Visual update events
	if battle_event_bus.has_signal("unit_moved"):
		battle_event_bus.unit_moved.connect(_on_unit_moved)
		print("Connected to unit_moved")

	# Movement animation completion
	if battle_event_bus.has_signal("movement_animation_finished"):
		battle_event_bus.movement_animation_finished.connect(_on_movement_animation_finished)

	# Battle state events
	if battle_event_bus.has_signal("combat_phase_started"):
		battle_event_bus.combat_phase_started.connect(_on_combat_started)

	# Unit selection events
	if battle_event_bus.has_signal("unit_selected"):
		battle_event_bus.unit_selected.connect(_on_unit_selected)
	# In BattleAnimationManager's _connect_to_event_bus():
	if battle_event_bus.has_signal("play_charm_animation"):
		battle_event_bus.play_charm_animation.connect(_on_play_charm_animation)
	print("BattleAnimationManager: Connected to BattleEventBus")

# ============================================================================
# VISUAL NODE MANAGEMENT
# ============================================================================
func _find_unit_visual(unit_id: String) -> BaseGameUnitNode:
	"""Find visual node spawned by UnifiedVisualSpawner"""
	if not battle_units_parent:
		_find_battle_units_parent()
	
	if not battle_units_parent:
		return null
	
	for child in battle_units_parent.get_children():
		if child is BaseGameUnitNode and child.get_unit_id() == unit_id:
			return child
	
	return null

func _find_battle_units_parent() -> void:
	"""Find the parent node containing battle unit visuals"""
	var parent_names = ["BattleUnits", "Units", "VisualUnits", "GameUnits"]
	
	for parent_name in parent_names:
		var node = get_node_or_null("../" + parent_name)
		if node and node is Node2D:
			battle_units_parent = node
			print("Found battle units parent: %s" % node.name)
			return
	
	# Try finding in current scene
	var current_scene = get_tree().current_scene
	if current_scene:
		for child in current_scene.get_children():
			if child is Node2D and ("Unit" in child.name or "Battle" in child.name):
				var has_unit_visuals = false
				for grandchild in child.get_children():
					if grandchild is BaseGameUnitNode:
						has_unit_visuals = true
						break
				
				if has_unit_visuals:
					battle_units_parent = child
					print("Found battle units parent by content: %s" % child.name)
					return
	
	print("Could not find battle units parent - visual updates may not work")

# ============================================================================
# THREE SPRITE FRAMES MANAGEMENT - NEW SYSTEM
# ============================================================================
func load_sprite_frames_for_unit(unit_id: String) -> bool:
	"""Load all three SpriteFrames resources for unit from identity component"""
	if not _dependencies_ready():
		push_warning("BattleAnimationManager: Dependencies not ready")
		return false
	
	if units_with_sprite_frames.has(unit_id):
		return true  # Already loaded
	
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		print("No visual node for: %s" % unit_id)
		return false
	
	var sprite_frames_set = _get_unit_sprite_frames_set(unit_id)
	if sprite_frames_set.is_empty():
		print("No sprite_frames resources for: %s" % unit_id)
		return false
	
	# Store the sprite frames set
	units_with_sprite_frames[unit_id] = sprite_frames_set
	
	# Cache all sprite frames
	for category in sprite_frames_set:
		var sprite_frames = sprite_frames_set[category]
		if sprite_frames:
			_cache_sprite_frames(sprite_frames)
	
	# Set the basic sprite frames as the default on the visual node
	if sprite_frames_set.has("basic") and sprite_frames_set.basic:
		visual_node.set_animated_sprite(sprite_frames_set.basic)
	
	print("Loaded SpriteFrames set for: %s - Basic: %s, Action: %s, Charm: %s" % [
		unit_id,
		"✓" if sprite_frames_set.get("basic") else "✗",
		"✓" if sprite_frames_set.get("action") else "✗", 
		"✓" if sprite_frames_set.get("charm") else "✗"
	])
	
	return true

func _get_unit_sprite_frames_set(unit_id: String) -> Dictionary:
	"""Get all three SpriteFrames from unit's identity component"""
	if not battle_registry or not battle_registry.has_unit(unit_id):
		print("Unit %s not found in BattleRegistry" % unit_id)
		return {}
	
	var identity_comp = battle_registry.get_unit_component(unit_id, "identity")
	if not identity_comp:
		print("No identity component for %s" % unit_id)
		return {}
	
	var sprite_frames_set = {}
	
	# Get basic sprite frames
	if identity_comp.get("sprite_frames") and identity_comp.sprite_frames:
		sprite_frames_set["basic"] = identity_comp.sprite_frames
	
	# Get action sprite frames
	if identity_comp.get("sprite_frames_action") and identity_comp.sprite_frames_action:
		sprite_frames_set["action"] = identity_comp.sprite_frames_action
	
	# Get charm sprite frames
	if identity_comp.get("sprite_frames_charm") and identity_comp.sprite_frames_charm:
		sprite_frames_set["charm"] = identity_comp.sprite_frames_charm
	
	return sprite_frames_set

func get_sprite_frames_for_animation(unit_id: String, animation_name: String) -> SpriteFrames:
	"""Get the appropriate sprite frames resource for a specific animation"""
	if not units_with_sprite_frames.has(unit_id):
		return null
	
	var sprite_frames_set = units_with_sprite_frames[unit_id]
	
	# Check which category the animation belongs to
	if animation_name in BASIC_ANIMATIONS:
		return sprite_frames_set.get("basic", null)
	elif animation_name in ACTION_ANIMATIONS:
		return sprite_frames_set.get("action", null)
	elif animation_name in CHARM_ANIMATIONS:
		return sprite_frames_set.get("charm", null)
	
	# Fallback: search all sprite frames for the animation
	for category in ["basic", "action", "charm"]:
		var sprite_frames = sprite_frames_set.get(category, null)
		if sprite_frames and sprite_frames.has_animation(animation_name):
			return sprite_frames
	
	return null

# ============================================================================
# ENHANCED ANIMATION PLAYBACK
# ============================================================================
func play_animation_with_direction(unit_id: String, animation_name: String, direction_str: String = "") -> bool:
	"""Enhanced version with auto-return-to-idle"""
	if not _dependencies_ready():
		return false

	if not load_sprite_frames_for_unit(unit_id):
		return false

	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return false

	# Get the correct sprite frames resource for this animation
	var sprite_frames = get_sprite_frames_for_animation(unit_id, animation_name)
	if not sprite_frames:
		print("No sprite frames found for animation '%s' in unit %s" % [animation_name, unit_id])
		_debug_available_animations(unit_id)
		return false

	# Validate animation exists in the sprite frames
	if not sprite_frames.has_animation(animation_name):
		print("Animation '%s' not found in sprite frames for %s" % [animation_name, unit_id])
		return false

	# Cancel any existing timer for this unit
	_cancel_animation_timer(unit_id)

	# Switch to the correct sprite frames resource if needed
	var current_sprite_frames = visual_node.get_animated_sprite() if visual_node.has_method("get_animated_sprite") else null
	if current_sprite_frames != sprite_frames:
		visual_node.set_animated_sprite(sprite_frames)
		print("Switched sprite frames for %s to play %s" % [unit_id, animation_name])

	# Apply directional flipping
	var direction = _parse_direction(direction_str)
	_apply_directional_flipping(visual_node, direction)

	# Play the animation
	visual_node.play_animation(animation_name)

	# Set up auto-return-to-idle for non-looping animations
	if auto_return_to_idle and not animation_name in looping_animations:
		_setup_auto_return_to_idle(unit_id, animation_name, sprite_frames, direction_str)

	print("Playing %s on %s facing %s (using %s sprite frames)" % [
		animation_name, 
		unit_id, 
		direction_str,
		_get_sprite_frames_category(sprite_frames, unit_id)
	])

	return true
func _setup_auto_return_to_idle(unit_id: String, animation_name: String, sprite_frames: SpriteFrames, direction: String):
	var duration = _calculate_animation_duration(sprite_frames, animation_name)
	
	if duration <= 0:
		print("Warning: Could not calculate duration for %s, using fallback" % animation_name)
		duration = 1.0
	
	# Create timer
	var timer = Timer.new()
	timer.wait_time = duration
	timer.one_shot = true
	
	# Use a safer connection approach
	timer.timeout.connect(_on_animation_timer_timeout.bind(unit_id, animation_name, direction))
	
	# Store and start timer
	active_animation_timers[unit_id] = timer
	add_child(timer)
	timer.start()

# New safer callback method
func _on_animation_timer_timeout(unit_id: String, animation_name: String, direction: String):
	# Check if the unit still exists before proceeding
	if not _find_unit_visual(unit_id):
		print("Unit %s no longer exists, skipping animation completion" % unit_id)
		_cancel_animation_timer(unit_id)
		return
	
	# Check if we're still managing this timer
	if not active_animation_timers.has(unit_id):
		return
	
	_on_animation_completed(unit_id, animation_name, direction)
func _calculate_animation_duration(sprite_frames: SpriteFrames, animation_name: String) -> float:
	"""Calculate how long an animation takes to complete"""
	if not sprite_frames.has_animation(animation_name):
		return 0.0
	
	var frame_count = sprite_frames.get_frame_count(animation_name)
	var fps = sprite_frames.get_animation_speed(animation_name)
	
	if fps <= 0:
		return 0.0
	
	return float(frame_count) / fps

func _on_animation_completed(unit_id: String, completed_animation: String, original_direction: String):
	print("Animation completed: %s finished %s, returning to idle" % [unit_id, completed_animation])
	
	# Clean up timer first
	_cancel_animation_timer(unit_id)
	
	# Verify unit still exists
	if not _find_unit_visual(unit_id):
		return
	
	# Return to idle (preserve direction)
	play_idle(unit_id, original_direction)
	
	# Emit event for other systems
	if battle_event_bus and battle_event_bus.has_signal("unit_animation_completed"):
		battle_event_bus.unit_animation_completed.emit(unit_id, completed_animation)
		
func _cancel_animation_timer(unit_id: String):
	if active_animation_timers.has(unit_id):
		var timer = active_animation_timers[unit_id]
		if is_instance_valid(timer):
			# Disconnect the signal before freeing
			if timer.timeout.is_connected(_on_animation_timer_timeout):
				timer.timeout.disconnect(_on_animation_timer_timeout)
			timer.queue_free()
		active_animation_timers.erase(unit_id)


func _get_sprite_frames_category(sprite_frames: SpriteFrames, unit_id: String) -> String:
	"""Helper to identify which category a sprite frames resource belongs to"""
	if not units_with_sprite_frames.has(unit_id):
		return "unknown"
	
	var sprite_frames_set = units_with_sprite_frames[unit_id]
	for category in sprite_frames_set:
		if sprite_frames_set[category] == sprite_frames:
			return category
	
	return "unknown"

func _debug_available_animations(unit_id: String):
	"""Debug helper to show available animations"""
	if not units_with_sprite_frames.has(unit_id):
		print("No sprite frames loaded for %s" % unit_id)
		return
	
	var sprite_frames_set = units_with_sprite_frames[unit_id]
	print("Available animations for %s:" % unit_id)
	
	for category in ["basic", "action", "charm"]:
		var sprite_frames = sprite_frames_set.get(category, null)
		if sprite_frames:
			var animations = sprite_frames.get_animation_names()
			print("  %s: %s" % [category.capitalize(), animations])
		else:
			print("  %s: Not loaded" % category.capitalize())

# ============================================================================
# DIRECTIONAL ANIMATION WITH FLIPPING
# ============================================================================
func _parse_direction(direction_str: String) -> Direction:
	"""Parse direction string to Direction enum"""
	var dir_lower = direction_str.to_lower()
	return direction_mappings.get(dir_lower, Direction.WEST)

func _apply_directional_flipping(visual_node: Node, direction: Direction):
	"""Apply horizontal flipping based on direction"""
	var sprite: Node = null
	if visual_node.has_method("get_current_sprite"):
		sprite = visual_node.get_current_sprite()
	
	if not sprite:
		return
	
	match direction:
		Direction.WEST, Direction.NORTH, Direction.SOUTH:
			sprite.flip_h = false
		Direction.EAST:
			sprite.flip_h = true

# ============================================================================
# PUBLIC ANIMATION API - Updated for Three Sprite Frames
# ============================================================================
func play_idle(unit_id: String, direction: String = "west"):
	# Cancel any existing timer since idle is manual
	_cancel_animation_timer(unit_id)
	play_animation_with_direction(unit_id, "idle", direction)

func play_attack(unit_id: String, direction: String = "west"):
	play_animation_with_direction(unit_id, "attack", direction)

func play_movement_with_direction(unit_id: String, direction: String) -> bool:
	"""Play walk animation with provided direction"""
	return play_animation_with_direction(unit_id, "walk", direction)

func play_attack_towards_direction(unit_id: String, direction: String) -> bool:
	"""Play attack animation towards direction"""
	return play_animation_with_direction(unit_id, "attack", direction)

func play_charm(unit_id: String, direction: String = "west") -> bool:
	"""Play charm animation"""
	return play_animation_with_direction(unit_id, "charm", direction)
	
func play_cast(unit_id: String, direction: String = "west") -> bool:
	return play_animation_with_direction(unit_id, "cast", direction)

func play_special(unit_id: String, direction: String = "west") -> bool:
	"""Play special animation"""
	return play_animation_with_direction(unit_id, "special", direction)

func play_gift(unit_id: String, direction: String = "west") -> bool:
	"""Play gift animation"""
	return play_animation_with_direction(unit_id, "gift", direction)
	
func _on_play_charm_animation(unit_id: String, animation_name: String):
	# Use existing animation system
	play_animation_with_direction(unit_id, animation_name, "west")  # or calculate direction

func play_compliment(unit_id: String, direction: String = "west") -> bool:
	"""Play compliment animation"""
	return play_animation_with_direction(unit_id, "compliment", direction)

func play_death(unit_id: String, direction: String = "west") -> bool:
	# Death should not auto-return to idle
	var old_setting = auto_return_to_idle
	auto_return_to_idle = false
	var result = play_animation_with_direction(unit_id, "death", direction)
	auto_return_to_idle = old_setting
	return result
# ============================================================================
# ANIMATION VALIDATION - Updated
# ============================================================================
func validate_unit_animations(unit_id: String) -> Dictionary:
	"""Validate unit animations across all three sprite frames"""
	var result = {
		"unit_id": unit_id,
		"has_identity_component": false,
		"sprite_frames_status": {
			"basic": false,
			"action": false,
			"charm": false
		},
		"sprite_frames_loaded": false,
		"available_animations": {
			"basic": PackedStringArray(),
			"action": PackedStringArray(),
			"charm": PackedStringArray()
		},
		"missing_required": [],
		"validation_passed": false
	}
	
	# Check identity component
	if battle_registry and battle_registry.has_unit(unit_id):
		var identity_comp = battle_registry.get_unit_component(unit_id, "identity")
		if identity_comp:
			result.has_identity_component = true
			
			# Check each sprite frames resource
			if identity_comp.has("sprite_frames") and identity_comp.sprite_frames:
				result.sprite_frames_status.basic = true
				result.available_animations.basic = identity_comp.sprite_frames.get_animation_names()
			
			if identity_comp.has("sprite_frames_action") and identity_comp.sprite_frames_action:
				result.sprite_frames_status.action = true
				result.available_animations.action = identity_comp.sprite_frames_action.get_animation_names()
			
			if identity_comp.has("sprite_frames_charm") and identity_comp.sprite_frames_charm:
				result.sprite_frames_status.charm = true
				result.available_animations.charm = identity_comp.sprite_frames_charm.get_animation_names()
			
			# Check required animations across all sprite frames
			var required = ["idle", "walk", "attack", "charm"]
			var all_available = PackedStringArray()
			for category in result.available_animations.values():
				for anim in category:
					if not anim in all_available:
						all_available.append(anim)
			
			for anim in required:
				if not anim in all_available:
					result.missing_required.append(anim)
			
			result.validation_passed = result.missing_required.size() == 0
	
	result.sprite_frames_loaded = units_with_sprite_frames.has(unit_id)
	
	return result

# ============================================================================
# EVENT HANDLERS
# ============================================================================
func _on_unit_moved(unit_id: String, _from_footprint: Array[Vector2i], _to_footprint: Array[Vector2i], direction: String):
	"""Handle unit movement - play walk animation"""
	print("BattleAnimationManager: Unit moved: %s - playing walk animation (direction: %s)" % [unit_id, direction])
	play_animation_with_direction(unit_id, "walk", direction)
	
func on_unit_removed(unit_id: String):
	"""Call this when a unit is removed from the battle"""
	_cancel_animation_timer(unit_id)
	if units_with_sprite_frames.has(unit_id):
		units_with_sprite_frames.erase(unit_id)
	print("Cleaned up animation data for removed unit: %s" % unit_id)
	
func _on_movement_animation_finished(unit_id: String):
	var visual_node = _find_unit_visual(unit_id)
	if visual_node and visual_node.has_method("stop_animation"):
		visual_node.stop_animation()
	
	play_idle(unit_id, "west")
	print("BattleAnimationManager: %s returned to idle after movement" % unit_id)

func _on_combat_started():
	is_combat_active = true
	print("Combat started - Three SpriteFrames will load on demand")

func _on_unit_selected(unit_id: String):
	if is_combat_active:
		load_sprite_frames_for_unit(unit_id)
		print("Selected unit: %s (Three SpriteFrames loaded)" % unit_id)

# ============================================================================
# CACHE MANAGEMENT
# ============================================================================
func _cache_sprite_frames(sprite_frames: SpriteFrames):
	"""Add SpriteFrames to cache with reference counting"""
	if not sprite_frames:
		return
	
	if sprite_frames_cache.has(sprite_frames):
		sprite_frames_cache[sprite_frames] += 1
	else:
		sprite_frames_cache[sprite_frames] = 1
		_update_lru_access(sprite_frames)
	
	_enforce_cache_limit()

func _update_lru_access(sprite_frames: SpriteFrames):
	cache_access_order.erase(sprite_frames)
	cache_access_order.append(sprite_frames)

func _enforce_cache_limit():
	while sprite_frames_cache.size() > cache_size_limit:
		if cache_access_order.is_empty():
			break
		
		var oldest_sprite_frames = cache_access_order[0]
		cache_access_order.remove_at(0)
		
		if sprite_frames_cache.get(oldest_sprite_frames, 0) <= 0:
			sprite_frames_cache.erase(oldest_sprite_frames)
			print("LRU evicted SpriteFrames from cache")
func _exit_tree():
	# Clean up all active timers
	for unit_id in active_animation_timers.keys():
		_cancel_animation_timer(unit_id)
# ============================================================================
# PUBLIC API - Updated
# ============================================================================
func is_unit_animated(unit_id: String) -> bool:
	return units_with_sprite_frames.has(unit_id)

func get_animated_units() -> Array[String]:
	return units_with_sprite_frames.keys()

func get_unit_available_animations(unit_id: String) -> Dictionary:
	"""Get available animations organized by category"""
	if not units_with_sprite_frames.has(unit_id):
		return {}
	
	var sprite_frames_set = units_with_sprite_frames[unit_id]
	var result = {}
	
	for category in ["basic", "action", "charm"]:
		var sprite_frames = sprite_frames_set.get(category, null)
		if sprite_frames:
			result[category] = sprite_frames.get_animation_names()
		else:
			result[category] = PackedStringArray()
	
	return result

func get_cache_stats() -> Dictionary:
	return {
		"cached_sprite_frames": sprite_frames_cache.size(),
		"total_references": sprite_frames_cache.values().reduce(func(a, b): return a + b, 0) if sprite_frames_cache.size() > 0 else 0,
		"units_with_sprite_frames": units_with_sprite_frames.size(),
		"dependencies_ready": _dependencies_ready(),
		"battle_units_parent_found": battle_units_parent != null
	}

func debug_animation_state():
	print("=== BATTLE ANIMATION MANAGER DEBUG (Three SpriteFrames System) ===")
	print("Dependencies ready: %s" % _dependencies_ready())
	print("Combat active: %s" % is_combat_active)
	var parent_name_str = "NOT FOUND"
	if battle_units_parent:
		parent_name_str = battle_units_parent.name
	print("Battle units parent: %s" % parent_name_str)
	
	var stats = get_cache_stats()
	print("Cache: %d SpriteFrames, %d total refs, %d units animated" % [
		stats.cached_sprite_frames, 
		stats.total_references, 
		stats.units_with_sprite_frames
	])
	
	print("Units with SpriteFrames:")
	for unit_id in units_with_sprite_frames:
		var sprite_frames_set = units_with_sprite_frames[unit_id]
		print("  %s:" % unit_id)
		for category in ["basic", "action", "charm"]:
			var sprite_frames = sprite_frames_set.get(category, null)
			if sprite_frames:
				var animations = sprite_frames.get_animation_names()
				print("    %s: %d animations (%s)" % [category.capitalize(), animations.size(), animations])
			else:
				print("    %s: Not loaded" % category.capitalize())
	
	print("Visual nodes found:")
	if battle_units_parent:
		for child in battle_units_parent.get_children():
			if child is BaseGameUnitNode:
				var unit_id = child.get_unit_id()
				var animated = units_with_sprite_frames.has(unit_id)
				print("  %s: animated=%s, position=%s" % [
					unit_id, 
					"Yes" if animated else "No",
					child.position
				])
	else:
		print("  No battle units parent found!")
	
	print("============================================================")
