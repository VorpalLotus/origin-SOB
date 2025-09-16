# =============================================================================
# UnitSpriteService.gd — Updated for SpriteFrames System
# =============================================================================
# @role         Get sprites from recruited units via ArmyManager
# @purpose      Access sprite data from units that are actually owned/recruited
# @architecture Uses ArmyManager as source of truth for unit data

extends Node
class_name UnitSpriteService

# =============================================================================
# DEPENDENCIES
# =============================================================================
var army_manager: Node = null
var dependencies_ready: bool = false

# =============================================================================
# DEPENDENCY INJECTION
# =============================================================================
func inject_dependencies(deps: Array):
	"""Inject dependencies - ArmyManager required"""
	if deps.size() >= 1:
		army_manager = deps[0]
		dependencies_ready = true
		print("UnitSpriteService: Dependencies injected successfully")
	else:
		push_error("UnitSpriteService: Required dependencies not provided (ArmyManager)")

func inject_named_dependencies(p_army_manager: Node):
	"""Alternative injection method with named parameters"""
	army_manager = p_army_manager
	dependencies_ready = true
	print("UnitSpriteService: Named dependencies injected successfully")

func _ready():
	"""Fallback: Try to find ArmyManager if not injected"""
	if not dependencies_ready:
		army_manager = get_node_or_null("/root/ArmyManager")
		if army_manager:
			dependencies_ready = true
			print("UnitSpriteService: Found ArmyManager via autoload")
		else:
			print("UnitSpriteService: ArmyManager not found - injection required")

func _dependencies_ready() -> bool:
	"""Check if all required dependencies are available"""
	return dependencies_ready and army_manager != null

# =============================================================================
# PRIMARY SPRITE ACCESS - UPDATED FOR SPRITEFRAMES
# =============================================================================

func get_unit_sprite_frames(unit_id: String) -> SpriteFrames:
	"""Get unit's SpriteFrames from recruited unit's identity component"""
	if not _dependencies_ready():
		push_warning("UnitSpriteService: Dependencies not ready")
		return null
	
	if not army_manager.has_unit(unit_id):
		print("UnitSpriteService: Unit not recruited: %s" % unit_id)
		return null
	
	# Get the GameUnitState for this recruited unit
	var unit_state = army_manager.get_unit_state(unit_id)
	if not unit_state:
		print("UnitSpriteService: No unit state for: %s" % unit_id)
		return null
	
	# Get identity component from the unit state
	var identity_comp = unit_state.get_identity_component()
	if not identity_comp:
		print("UnitSpriteService: No identity component for: %s" % unit_id)
		return null
	
	# NEW: Get SpriteFrames directly from identity component
	if not identity_comp.has_method("get_sprite_frames_for_animator"):
		print("UnitSpriteService: Identity component missing SpriteFrames accessor for: %s" % unit_id)
		return null
	
	var sprite_frames = identity_comp.get_sprite_frames_for_animator()
	if sprite_frames:
		print("UnitSpriteService: Loaded SpriteFrames for %s" % unit_id)
		return sprite_frames
	else:
		print("UnitSpriteService: No SpriteFrames assigned for: %s" % unit_id)
		return null

func get_unit_icon(unit_id: String) -> Texture2D:
	"""Get unit's icon from recruited unit's identity component"""
	if not _dependencies_ready():
		push_warning("UnitSpriteService: Dependencies not ready")
		return null
	
	if not army_manager.has_unit(unit_id):
		print("UnitSpriteService: Unit not recruited: %s" % unit_id)
		return null
	
	# Get the GameUnitState for this recruited unit
	var unit_state = army_manager.get_unit_state(unit_id)
	if not unit_state:
		print("UnitSpriteService: No unit state for: %s" % unit_id)
		return null
	
	# Get identity component from the unit state
	var identity_comp = unit_state.get_identity_component()
	if not identity_comp:
		print("UnitSpriteService: No identity component for: %s" % unit_id)
		return null
	
	# Return icon directly from identity component
	if identity_comp.icon:
		print("UnitSpriteService: Found icon for %s" % unit_id)
		return identity_comp.icon
	else:
		print("UnitSpriteService: No icon for: %s" % unit_id)
		return null

func get_unit_portrait(unit_id: String) -> Texture2D:
	"""Get unit's portrait from recruited unit's identity component"""
	if not _dependencies_ready():
		push_warning("UnitSpriteService: Dependencies not ready")
		return null
	
	if not army_manager.has_unit(unit_id):
		print("UnitSpriteService: Unit not recruited: %s" % unit_id)
		return null
	
	# Get the GameUnitState for this recruited unit
	var unit_state = army_manager.get_unit_state(unit_id)
	if not unit_state:
		return null
	
	# Get identity component from the unit state
	var identity_comp = unit_state.get_identity_component()
	if not identity_comp:
		return null
	
	# Use the smart portrait method from identity component
	return identity_comp.get_safe_portrait()

# =============================================================================
# COMPREHENSIVE SPRITE DATA ACCESS
# =============================================================================

func get_unit_sprite_data(unit_id: String) -> Dictionary:
	"""Get comprehensive sprite data for unit"""
	var sprite_frames = get_unit_sprite_frames(unit_id)
	var icon = get_unit_icon(unit_id)
	var portrait = get_unit_portrait(unit_id)
	
	return {
		"unit_id": unit_id,
		"sprite_frames": sprite_frames,
		"icon": icon,
		"portrait": portrait,
		"has_sprite_frames": sprite_frames != null,
		"has_icon": icon != null,
		"has_portrait": portrait != null,
		"ready_for_animated_sprite": sprite_frames != null or icon != null,
		"ready_for_sprite2d": icon != null or portrait != null
	}

func get_best_sprite_for_unit(unit_id: String) -> Dictionary:
	"""Get the best available sprite data with recommendations"""
	var data = get_unit_sprite_data(unit_id)
	
	# Determine best approach
	var preferred_type = "none"
	var recommended_node = "none"
	
	if data.has_sprite_frames:
		preferred_type = "sprite_frames"
		recommended_node = "AnimatedSprite2D"
	elif data.has_icon:
		preferred_type = "icon"
		recommended_node = "AnimatedSprite2D"  # Can use icon in AnimatedSprite2D
	elif data.has_portrait:
		preferred_type = "portrait"
		recommended_node = "Sprite2D"
	
	data["preferred_type"] = preferred_type
	data["recommended_node"] = recommended_node
	data["has_animation"] = data.has_sprite_frames
	data["has_fallback"] = data.has_icon or data.has_portrait
	
	return data

# =============================================================================
# ANIMATEDSPRITE2D SETUP HELPERS - UPDATED
# =============================================================================

func setup_animated_sprite(animated_sprite: AnimatedSprite2D, unit_id: String) -> bool:
	"""Setup AnimatedSprite2D with best available sprite data"""
	var data = get_unit_sprite_data(unit_id)
	
	# Try SpriteFrames first (preferred)
	if data.sprite_frames:
		animated_sprite.sprite_frames = data.sprite_frames
		
		# Try standard animation names
		if data.sprite_frames.has_animation("idle"):
			animated_sprite.play("idle")
		elif data.sprite_frames.has_animation("walk"):
			animated_sprite.play("walk")
		else:
			# Fallback to first available animation
			var animations = data.sprite_frames.get_animation_names()
			if animations.size() > 0:
				animated_sprite.play(animations[0])
				print("UnitSpriteService: No idle animation found, using: %s" % animations[0])
			else:
				print("UnitSpriteService: No animations in SpriteFrames")
				return false
		
		print("UnitSpriteService: AnimatedSprite2D configured with SpriteFrames for %s" % unit_id)
		return true
	
	# Fallback: create SpriteFrames from icon
	if data.icon:
		var temp_frames = SpriteFrames.new()
		temp_frames.add_animation("static")
		temp_frames.add_frame("static", data.icon)
		
		animated_sprite.sprite_frames = temp_frames
		animated_sprite.play("static")
		print("UnitSpriteService: AnimatedSprite2D using static icon for %s" % unit_id)
		return true
	
	# Last resort: use portrait
	if data.portrait:
		var temp_frames = SpriteFrames.new()
		temp_frames.add_animation("static")
		temp_frames.add_frame("static", data.portrait)
		
		animated_sprite.sprite_frames = temp_frames
		animated_sprite.play("static")
		print("UnitSpriteService: AnimatedSprite2D using portrait for %s" % unit_id)
		return true
	
	print("UnitSpriteService: Cannot setup AnimatedSprite2D for %s" % unit_id)
	return false

func setup_sprite2d(sprite: Sprite2D, unit_id: String) -> bool:
	"""Setup Sprite2D with best available texture"""
	var data = get_unit_sprite_data(unit_id)
	
	# Try icon first
	if data.icon:
		sprite.texture = data.icon
		print("UnitSpriteService: Sprite2D configured with icon for %s" % unit_id)
		return true
	
	# Fallback to portrait
	if data.portrait:
		sprite.texture = data.portrait
		print("UnitSpriteService: Sprite2D using portrait for %s" % unit_id)
		return true
	
	print("UnitSpriteService: Cannot setup Sprite2D for %s" % unit_id)
	return false

# =============================================================================
# FACTORY HELPERS
# =============================================================================

func create_animated_sprite_for_unit(unit_id: String) -> AnimatedSprite2D:
	"""Create AnimatedSprite2D with unit's best available sprite data"""
	var animated_sprite = AnimatedSprite2D.new()
	
	if setup_animated_sprite(animated_sprite, unit_id):
		return animated_sprite
	else:
		animated_sprite.queue_free()
		return null

func create_sprite_for_unit(unit_id: String) -> Sprite2D:
	"""Create Sprite2D with unit's best available texture"""
	var sprite = Sprite2D.new()
	
	if setup_sprite2d(sprite, unit_id):
		return sprite
	else:
		sprite.queue_free()
		return null

func create_best_sprite_for_unit(unit_id: String) -> Node2D:
	"""Create best available sprite node for unit (prefers AnimatedSprite2D)"""
	# Try AnimatedSprite2D first
	var animated = create_animated_sprite_for_unit(unit_id)
	if animated:
		return animated
	
	# Fallback to Sprite2D
	var sprite = create_sprite_for_unit(unit_id)
	return sprite

# =============================================================================
# BACKWARD COMPATIBILITY
# =============================================================================

func get_unit_sprite(unit_id: String) -> Texture2D:
	"""DEPRECATED: Use get_unit_icon() instead"""
	return get_unit_icon(unit_id)

func get_unit_texture(unit_id: String) -> Texture2D:
	"""Alias for get_unit_icon()"""
	return get_unit_icon(unit_id)

# =============================================================================
# BATCH OPERATIONS
# =============================================================================

func get_multiple_sprites(unit_ids: Array[String]) -> Dictionary:
	"""Get sprite data for multiple units"""
	var results = {}
	for unit_id in unit_ids:
		results[unit_id] = get_best_sprite_for_unit(unit_id)
	return results

func get_all_recruited_sprites() -> Dictionary:
	"""Get sprite data for all recruited units"""
	if not _dependencies_ready():
		return {}
	
	var recruited_units = army_manager.get_recruited_units()
	return get_multiple_sprites(recruited_units)

# =============================================================================
# CONVENIENCE METHODS
# =============================================================================

func has_sprite_frames(unit_id: String) -> bool:
	"""Check if unit has SpriteFrames available"""
	return get_unit_sprite_frames(unit_id) != null

func has_icon(unit_id: String) -> bool:
	"""Check if unit has icon available"""
	return get_unit_icon(unit_id) != null

func has_portrait(unit_id: String) -> bool:
	"""Check if unit has portrait available"""
	return get_unit_portrait(unit_id) != null

func has_any_sprite(unit_id: String) -> bool:
	"""Check if unit has any sprite data available"""
	return has_sprite_frames(unit_id) or has_icon(unit_id) or has_portrait(unit_id)

func is_unit_recruited(unit_id: String) -> bool:
	"""Check if unit is recruited (convenience method)"""
	return _dependencies_ready() and army_manager.has_unit(unit_id)

# =============================================================================
# DEBUG AND VALIDATION - UPDATED
# =============================================================================

func validate_unit_sprites(unit_id: String) -> Dictionary:
	"""Validate unit sprite availability"""
	var result = {
		"unit_id": unit_id,
		"dependencies_ready": _dependencies_ready(),
		"unit_recruited": false,
		"unit_state_found": false,
		"identity_component": false,
		"sprite_frames_available": false,
		"sprite_frames_valid": false,
		"icon_available": false,
		"portrait_available": false,
		"recommended_node": "none",
		"recommendations": []
	}
	
	if not _dependencies_ready():
		result.recommendations.append("Fix dependency injection (ArmyManager)")
		return result
	
	result.unit_recruited = army_manager.has_unit(unit_id)
	if not result.unit_recruited:
		result.recommendations.append("Unit must be recruited first")
		return result
	
	var unit_state = army_manager.get_unit_state(unit_id)
	result.unit_state_found = unit_state != null
	if not result.unit_state_found:
		result.recommendations.append("No GameUnitState found for recruited unit")
		return result
	
	var identity_comp = unit_state.get_identity_component()
	result.identity_component = identity_comp != null
	
	if identity_comp:
		# Check for SpriteFrames via the new system
		if identity_comp.has_method("get_sprite_frames_for_animator"):
			var sprite_frames = identity_comp.get_sprite_frames_for_animator()
			result.sprite_frames_available = sprite_frames != null
			result.sprite_frames_valid = sprite_frames != null
		
		result.icon_available = identity_comp.icon != null
		result.portrait_available = identity_comp.portrait != null
		
		# Recommendations
		if result.sprite_frames_valid:
			result.recommended_node = "AnimatedSprite2D"
			result.recommendations.append("Use AnimatedSprite2D with SpriteFrames (preferred)")
		elif result.icon_available:
			result.recommended_node = "AnimatedSprite2D"
			result.recommendations.append("Use AnimatedSprite2D with icon fallback")
		elif result.portrait_available:
			result.recommended_node = "Sprite2D"
			result.recommendations.append("Use Sprite2D with portrait")
		else:
			result.recommended_node = "none"
			result.recommendations.append("No visual data available in identity component")
	else:
		result.recommendations.append("No identity component found in unit state")
	
	return result

func debug_service_status() -> void:
	"""Debug service status"""
	print("=== UNIT SPRITE SERVICE DEBUG (SpriteFrames System) ===")
	print("Dependencies ready: %s" % _dependencies_ready())
	print("ArmyManager: %s" % (army_manager != null))
	
	if _dependencies_ready():
		var recruited = army_manager.get_recruited_units()
		print("Recruited units: %d" % recruited.size())
		
		var with_animations = 0
		var with_icons = 0
		var with_portraits = 0
		
		for unit_id in recruited:
			if has_sprite_frames(unit_id):
				with_animations += 1
			if has_icon(unit_id):
				with_icons += 1
			if has_portrait(unit_id):
				with_portraits += 1
		
		print("Units with SpriteFrames: %d" % with_animations)
		print("Units with icons: %d" % with_icons)
		print("Units with portraits: %d" % with_portraits)
	
	print("=======================================================")

func get_service_stats() -> Dictionary:
	"""Get service statistics"""
	var stats = {
		"dependencies_ready": _dependencies_ready(),
		"army_manager_available": army_manager != null
	}
	
	if _dependencies_ready():
		var recruited = army_manager.get_recruited_units()
		stats["recruited_units"] = recruited.size()
		stats["units_with_sprite_frames"] = 0
		stats["units_with_icons"] = 0
		stats["units_with_portraits"] = 0
		
		for unit_id in recruited:
			if has_sprite_frames(unit_id):
				stats.units_with_sprite_frames += 1
			if has_icon(unit_id):
				stats.units_with_icons += 1
			if has_portrait(unit_id):
				stats.units_with_portraits += 1
	
	return stats
