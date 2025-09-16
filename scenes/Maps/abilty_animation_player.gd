extends Node
class_name AbilityAnimationCoordinator

# ============================================================================

@export var battle_event_bus: BattleEventBus
@export var battle_animation_manager: BattleAnimationManager
@export var battle_audio_controller: BattleAudioController
@export var camera: CameraController2D
@export var cast_hold_time := 0.2
@export var travel_time := 0.3
@export var impact_hold_time := 0.2
@export var tile_manager: TileManager

@export var fallback_animation_duration: float = 0.3
@export var casting_animation_duration: float = 0.3
@export var finale_animation_duration: float = 0.3

var active_animations: Dictionary = {}  # caster_unit_id -> { "tween": Tween, "sprites": Array[Node], "caster_ref": WeakRef, "projectile_ref": WeakRef }

# ============================================================================

func coordinate_ability_animation(caster_id: String, ability: ActiveAbility, targets: Array, is_critical: bool, target_tile: Vector2i = Vector2i(-1, -1)) -> void:
	if targets.is_empty() and target_tile == Vector2i(-1, -1):
		return

	if battle_animation_manager:
		battle_animation_manager.play_cast(caster_id)

	var caster_node := _find_unit_visual_node(caster_id)
	if not caster_node:
		push_warning("Could not find caster node for %s" % caster_id)
		return

	var target_global: Vector2
	if ability.uses_template_targeting() and target_tile != Vector2i(-1, -1):
		target_global = _tile_to_world_position(target_tile)
		print("🎯 Template ability targeting tile %s" % target_tile)
	else:
		var target_node := _find_unit_visual_node(targets[0])
		if not target_node:
			push_warning("Could not find target node for %s" % targets[0])
			return
		target_global = target_node.global_position

	if ability.VFX:
		_play_ability_sound(ability.VFX)

	_start_ability_sequence_with_position(caster_node, target_global, ability, is_critical)

# ============================================================================

func _start_ability_sequence_with_position(caster_node: BaseGameUnitNode, target_global: Vector2, ability: ActiveAbility, is_critical: bool) -> void:
	var sequence_tween := create_tween()
	var caster_unit_id := caster_node.get_unit_id()
	var caster_global := caster_node.global_position

	active_animations[caster_unit_id] = {
		"tween": sequence_tween,
		"sprites": [],
		"caster_ref": weakref(caster_node),
		"projectile_ref": null
	}

	# Phase 1: Casting
	if ability.has_casting_animation:
		var casting_sprite := _create_casting_sprite(ability, caster_node)
		add_child(casting_sprite)
		active_animations[caster_unit_id]["sprites"].append(casting_sprite)
		casting_sprite.global_position = caster_global + Vector2(-64, -64)

		sequence_tween.tween_callback(_cb_play_casting.bind(caster_unit_id, weakref(casting_sprite)))
		sequence_tween.tween_interval(casting_animation_duration)
		sequence_tween.tween_callback(_cb_cleanup_sprite.bind(caster_unit_id, weakref(casting_sprite)))

	# Phase 2: Projectile
	var projectile_sprite := _create_projectile_sprite(ability, is_critical)
	projectile_sprite.global_position = caster_global
	add_child(projectile_sprite)
	active_animations[caster_unit_id]["sprites"].append(projectile_sprite)
	active_animations[caster_unit_id]["projectile_ref"] = weakref(projectile_sprite)

	if ability.spin_during_cast:
		_apply_spin_animation(projectile_sprite)

	sequence_tween.tween_interval(cast_hold_time)
	sequence_tween.tween_callback(_cb_guard_continue.bind(caster_unit_id))
	sequence_tween.tween_property(projectile_sprite, "global_position", target_global, travel_time)
	sequence_tween.tween_interval(impact_hold_time)

	# Phase 3: Finale
	if ability.has_finale_animation:
		var finale_sprite := _create_finale_sprite(ability, is_critical)
		add_child(finale_sprite)
		active_animations[caster_unit_id]["sprites"].append(finale_sprite)

		sequence_tween.tween_callback(_cb_play_finale.bind(caster_unit_id, weakref(finale_sprite), target_global))
		sequence_tween.tween_interval(finale_animation_duration)
		sequence_tween.tween_callback(_cb_cleanup_sprite.bind(caster_unit_id, weakref(finale_sprite)))

	# Finished handler (no lambda)
	sequence_tween.finished.connect(_on_sequence_finished_with_cancellation.bind(caster_unit_id, is_critical))

# ============================================================================

func _cb_guard_continue(caster_unit_id: String) -> void:
	# if canceled mid-sequence, do nothing further
	_should_cancel_animation(caster_unit_id)

func _cb_play_casting(caster_unit_id: String, sprite_ref: WeakRef) -> void:
	if _should_cancel_animation(caster_unit_id):
		return
	var sprite: AnimatedSprite2D = sprite_ref.get_ref()
	if is_instance_valid(sprite):
		sprite.play()
		var spin_tween := create_tween()
		spin_tween.tween_property(sprite, "rotation", TAU * 2, casting_animation_duration)

func _cb_play_finale(caster_unit_id: String, sprite_ref: WeakRef, target_global: Vector2) -> void:
	if _should_cancel_animation(caster_unit_id):
		return
	var sprite: AnimatedSprite2D = sprite_ref.get_ref()
	if is_instance_valid(sprite):
		sprite.global_position = target_global
		sprite.play()

func _cb_cleanup_sprite(caster_unit_id: String, sprite_ref: WeakRef) -> void:
	# sprite may already be gone; that's fine
	var sprite: AnimatedSprite2D = sprite_ref.get_ref()
	if is_instance_valid(sprite):
		sprite.queue_free()
	# also remove from tracking list if present
	if active_animations.has(caster_unit_id):
		var arr: Array = active_animations[caster_unit_id]["sprites"]
		if arr:
			for i in range(arr.size()):
				if arr[i] == sprite:
					arr.remove_at(i)
					break

# ============================================================================

func _create_casting_sprite(ability: ActiveAbility, caster_node: BaseGameUnitNode) -> AnimatedSprite2D:
	var sprite = AnimatedSprite2D.new()
	if ability.basic_animation and ability.basic_animation.has_animation("casting"):
		sprite.sprite_frames = ability.basic_animation
		sprite.animation = "casting"
		sprite.speed_scale = ability.anim_fps / max(1.0, sprite.sprite_frames.get_animation_speed("casting"))
		sprite.modulate = ability.anim_tint
	else:
		sprite.sprite_frames = _create_fallback_casting_frames()
		sprite.animation = "spin"
		sprite.speed_scale = 1.0
		sprite.modulate = Color.RED
	sprite.scale = Vector2(0.6, 0.6)
	sprite.position = Vector2(-64, -64)
	return sprite

func _create_fallback_casting_frames() -> SpriteFrames:
	var frames = SpriteFrames.new()
	frames.add_animation("spin")
	var image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(Color.RED)
	var texture = ImageTexture.new()
	texture.set_image(image)
	for i in range(8):
		frames.add_frame("spin", texture)
	frames.set_animation_speed("spin", 8.0)
	frames.set_animation_loop("spin", true)
	return frames

func _create_finale_sprite(ability: ActiveAbility, is_critical: bool) -> AnimatedSprite2D:
	var sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = ability.basic_animation
	var animation_name = _resolve_animation_name(sprite.sprite_frames, ["finale", ("crit" if is_critical else "basic")])
	sprite.animation = animation_name
	sprite.speed_scale = (ability.crit_anim_fps if is_critical else ability.anim_fps) / max(1.0, sprite.sprite_frames.get_animation_speed(animation_name))
	sprite.modulate = ability.crit_anim_tint if is_critical else ability.anim_tint
	sprite.scale = Vector2(0.8, 0.8)
	return sprite

# ============================================================================

func _create_projectile_sprite(ability: ActiveAbility, is_critical: bool) -> AnimatedSprite2D:
	var sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = ability.basic_animation
	var animation_name = "crit" if is_critical else "basic"
	if not sprite.sprite_frames.has_animation(animation_name):
		push_warning("Animation '%s' not found in sprite frames" % animation_name)
		var fallback = sprite.sprite_frames.get_animation_names()
		animation_name = fallback[0] if fallback.size() > 0 else ""
	sprite.animation = animation_name
	var fps := ability.crit_anim_fps if is_critical else ability.anim_fps
	sprite.speed_scale = fps / max(1.0, sprite.sprite_frames.get_animation_speed(animation_name))
	sprite.modulate = ability.crit_anim_tint if is_critical else ability.anim_tint
	sprite.scale = Vector2(0.6, 0.6)
	sprite.play()
	return sprite

func _apply_spin_animation(sprite: AnimatedSprite2D) -> void:
	if not is_instance_valid(sprite):
		return
	var spin_tween = create_tween()
	var total_travel_time = cast_hold_time + travel_time + impact_hold_time
	spin_tween.tween_property(sprite, "rotation", TAU * 3, total_travel_time)

# ============================================================================

func _request_screen_shake() -> void:
	if camera and camera.has_method("add_trauma"):
		camera.add_trauma(0.7)

# ============================================================================

func _play_ability_sound(audio_stream: AudioStream) -> void:
	if battle_audio_controller and battle_audio_controller.has_method("play_effect_sound"):
		battle_audio_controller.play_effect_sound(audio_stream)
		return
	var audio_player := AudioStreamPlayer2D.new()
	add_child(audio_player)
	audio_player.stream = audio_stream
	audio_player.bus = "VFX"
	audio_player.finished.connect(audio_player.queue_free)
	audio_player.play()

# ============================================================================

func get_ability_duration(ability: ActiveAbility, is_critical: bool = false) -> float:
	var total_duration = 0.0
	if ability.has_casting_animation:
		total_duration += casting_animation_duration
	total_duration += cast_hold_time + travel_time + impact_hold_time
	if ability.has_finale_animation:
		total_duration += finale_animation_duration
	return total_duration

func is_effects_playing() -> bool:
	return false

# Kill tweens & sprites added under this node (fallback)
func stop_all_effects() -> void:
	cancel_all_animations()
	for child in get_children():
		if not is_instance_valid(child):
			continue
		if child.get_class() == "Tween":
			child.kill()
			child.queue_free()
		elif child is AnimatedSprite2D:
			child.queue_free()

# ============================================================================

func _tile_to_world_position(tile: Vector2i) -> Vector2:
	if tile_manager:
		return tile_manager.tile_to_world(tile)
	return Vector2(tile.x * 256 + 128, tile.y * 256 + 128)

func _exit_tree() -> void:
	stop_all_effects()

# ============================================================================

func _resolve_animation_name(frames: SpriteFrames, preferred_names: Array) -> String:
	for anim_name in preferred_names:
		if frames.has_animation(anim_name):
			return anim_name
	var fallback_names = frames.get_animation_names()
	return fallback_names[0] if fallback_names.size() > 0 else ""

func _get_ability_duration(ability: ActiveAbility, is_critical: bool) -> float:
	if not ability.has_animations():
		return fallback_animation_duration
	var frames = ability.basic_animation
	var animation_name = "crit" if is_critical else "basic"
	if not frames.has_animation(animation_name):
		var fallback = frames.get_animation_names()
		if fallback.is_empty():
			return fallback_animation_duration
		animation_name = fallback[0]
	var frame_count = frames.get_frame_count(animation_name)
	var fps = _get_effective_fps(ability, is_critical)
	if fps <= 0:
		return fallback_animation_duration
	return frame_count / fps

func _get_effective_fps(ability: ActiveAbility, is_critical: bool) -> float:
	return ability.crit_anim_fps if is_critical else ability.anim_fps

func _find_unit_visual_node(unit_id: String) -> BaseGameUnitNode:
	if battle_animation_manager and battle_animation_manager.has_method("_find_unit_visual"):
		return battle_animation_manager._find_unit_visual(unit_id)
	var parent_names = ["BattleUnits", "Units", "VisualUnits", "GameUnits"]
	for parent_name in parent_names:
		var parent_node = get_node_or_null("../" + parent_name)
		if parent_node:
			for child in parent_node.get_children():
				if child is BaseGameUnitNode and child.get_unit_id() == unit_id:
					return child
	return null

# ============================================================================

func _should_cancel_animation(caster_unit_id: String) -> bool:
	if not active_animations.has(caster_unit_id):
		return true
	var anim_data = active_animations[caster_unit_id]
	var caster_node = anim_data["caster_ref"].get_ref() if anim_data.has("caster_ref") else null
	if not caster_node or not is_instance_valid(caster_node):
		print("Cancelling animation for %s - caster node freed" % caster_unit_id)
		_cancel_animation(caster_unit_id)
		return true
	return false

func _cancel_animation(caster_unit_id: String) -> void:
	if not active_animations.has(caster_unit_id):
		return
	print("Cancelling ability animation for %s" % caster_unit_id)
	var anim_data = active_animations[caster_unit_id]

	# Kill tween
	if anim_data.has("tween"):
		var tw = anim_data["tween"]
		if is_instance_valid(tw):
			tw.kill()

	# Free sprites
	if anim_data.has("sprites"):
		for sprite in anim_data["sprites"]:
			if is_instance_valid(sprite):
				sprite.queue_free()

	active_animations.erase(caster_unit_id)

func _on_sequence_finished_with_cancellation(caster_unit_id: String, is_critical: bool) -> void:
	# If canceled mid-way, tracking was already erased
	if not active_animations.has(caster_unit_id):
		return

	# Free projectile if still around
	var anim_data = active_animations[caster_unit_id]
	if anim_data.has("projectile_ref") and anim_data["projectile_ref"]:
		var proj: AnimatedSprite2D = anim_data["projectile_ref"].get_ref()
		if is_instance_valid(proj):
			proj.queue_free()

	# Clean up tracking
	active_animations.erase(caster_unit_id)

	# Effects
	if is_critical:
		_request_screen_shake()
	if battle_animation_manager and is_instance_valid(battle_animation_manager):
		battle_animation_manager.play_idle(caster_unit_id)

	print("Ability effect completed for: %s" % caster_unit_id)

func cancel_animation_for_unit(unit_id: String) -> void:
	_cancel_animation(unit_id)

func cancel_all_animations() -> void:
	print("Cancelling all ability animations")
	# Use a copy of keys to avoid modifying dict during iteration
	var ids := active_animations.keys()
	for i in ids:
		_cancel_animation(i)

func on_unit_died(unit_id: String) -> void:
	cancel_animation_for_unit(unit_id)
