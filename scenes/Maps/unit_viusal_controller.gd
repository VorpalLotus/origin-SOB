# =============================================================================
# UnitVisualController.gd - Updated for Three SpriteFrames System
# =============================================================================
extends Node
class_name UnitVisualController

# =============================================================================
# DEPENDENCIES
# =============================================================================
@export var battle_event_bus: BattleEventBus
@export var battle_registry: BattleRegistry
@export var tile_manager: TileManager
@export var status_applicator: StatusEffectApplicator
@export var status_effects_manager: StatusEffectsManager
@export_group("Damage Popups")
@export var damage_popup_font: Font
@export var damage_popup_font_size: int = 24
@export var heal_popup_font_size: int = 20
@export var popup_duration: float = 0.5
@export var popup_rise_distance: float = 40.0
@export var popup_fade_delay: float = 0.1
@export var popups_enabled: bool = true
# Add these color constants after your existing variables
const DAMAGE_COLOR = Color.RED
const HEAL_COLOR = Color.GREEN
const CRITICAL_COLOR = Color.ORANGE
const SHIELD_COLOR = Color.CYAN
# =============================================================================
# VISUAL NODE REFERENCES
# =============================================================================
var battle_units_parent: Node2D

# =============================================================================
# MOVEMENT SETTINGS
# =============================================================================
var smooth_movement_enabled: bool = true
var movement_duration: float = 0.3

# =============================================================================
# VISUAL OFFSET TRACKING
# =============================================================================
var unit_visual_offsets: Dictionary = {}
var units_with_drift_animations: Dictionary = {}
var unit_status_displays: Dictionary = {}

var drift_allowed_animations: Array[String] = [
	"attack", "hurt", "death", "special_attack", "knockback"
]
var active_popups_per_unit: Dictionary = {}  # unit_id -> int (count)
var popup_spacing: float = 25.0  # Vertical spacing between popups


# =============================================================================
# STATUS EFFECT VISUAL RESOURCES
# =============================================================================
@export_group("Status Effect Visuals")
@export var status_sprite_sheet: Texture2D
@export var status_icon_size: Vector2i = Vector2i(16, 16)  # Update to 16x16
@export var grid_width: int = 5  # 5 icons wide
@export var status_display_offset: Vector2 = Vector2(50, -40)

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	_find_battle_units_parent()
	_connect_to_events()

func _find_battle_units_parent() -> void:
	var parent_names = ["BattleUnits", "Units", "VisualUnits", "GameUnits"]
	
	for parent_name in parent_names:
		var node = get_node_or_null("../" + parent_name)
		if node and node is Node2D:
			battle_units_parent = node
			print("UnitVisualController: Found battle units parent: %s" % node.name)
			return
	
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
					print("UnitVisualController: Found battle units parent by content: %s" % child.name)
					return
	
	push_error("UnitVisualController: Could not find battle units parent!")

# Then modify the _connect_to_events() method to include this:
func _connect_to_events():
	if not battle_event_bus:
		push_error("UnitVisualController: battle_event_bus not assigned!")
		return
	
	# Movement events
	if battle_event_bus.has_signal("unit_moved"):
		battle_event_bus.unit_moved.connect(_on_unit_moved)
	
	# Spawning events
	if battle_event_bus.has_signal("unit_spawned"):
		battle_event_bus.unit_spawned.connect(_on_unit_spawned)
	if battle_event_bus.has_signal("unit_removed"):
		battle_event_bus.unit_removed.connect(_on_unit_removed)
	
	# Animation events
	if battle_event_bus.has_signal("animation_started"):
		battle_event_bus.animation_started.connect(_on_animation_started)
	if battle_event_bus.has_signal("animation_finished"):
		battle_event_bus.animation_finished.connect(_on_animation_finished)
	
	# Visual state events
	if battle_event_bus.has_signal("unit_hp_changed"):
		battle_event_bus.unit_hp_changed.connect(_on_unit_hp_changed)
	if battle_event_bus.has_signal("unit_shield_changed"):
		battle_event_bus.unit_shield_changed.connect(_on_unit_shield_changed)
	if battle_event_bus.has_signal("damage_dealt"):
		battle_event_bus.damage_dealt.connect(_on_damage_dealt)
	# Add to _connect_to_events() in UnitVisualController
	if battle_event_bus.has_signal("unit_hearts_changed"):
		battle_event_bus.unit_hearts_changed.connect(_on_unit_hearts_changed)
	# Status effect events
	if battle_event_bus.has_signal("status_effect_applied"):
		battle_event_bus.status_effect_applied.connect(_on_status_effect_applied)
	if battle_event_bus.has_signal("status_effect_removed"):
		battle_event_bus.status_effect_removed.connect(_on_status_effect_removed)
	if battle_event_bus.has_signal("attack_cast"):
		battle_event_bus.attack_cast.connect(_on_attack_cast)

	# ADD THIS NEW SECTION - Direct connection to StatusEffectsManager
	if not status_effects_manager:
		# Try to find it in the scene tree
		var candidates = get_tree().get_nodes_in_group("status_effects_manager")
		if candidates.size() > 0:
			status_effects_manager = candidates[0]
	
	if status_effects_manager and status_effects_manager.has_signal("status_effect_expired"):
		status_effects_manager.status_effect_expired.connect(_on_status_effect_expired)
		print("UnitVisualController: Connected to StatusEffectsManager for status expiration")
	else:
		push_warning("UnitVisualController: Could not connect to StatusEffectsManager")

	print("UnitVisualController: All event connections established")

# =============================================================================
# STATUS EFFECT VISUAL HANDLERS
# =============================================================================
@warning_ignore("unused_parameter")
func _on_status_effect_applied(target_id: String, effect_id: String, applier_id: String):
	"""Handle status effect visual application"""
	var visual_node = _find_unit_visual(target_id)
	if not visual_node:
		print("UnitVisualController: No visual node found for %s" % target_id)
		return
	
	# Ensure status display exists
	if not unit_status_displays.has(target_id):
		setup_status_indicator(target_id)
	
	# Add to status display with proper data from definitions
	_add_status_effect_with_definition(target_id, effect_id)
	
	# Add sprite effect overlay using BaseGameUnitNode method
	if visual_node.has_method("add_sprite_effect"):
		visual_node.add_sprite_effect(effect_id)
	else:
		# Fallback: create sprite effect manually
		_create_status_sprite_effect(visual_node, effect_id)
	
	print("UnitVisualController: Added %s visual effect to %s" % [effect_id, target_id])

func _on_status_effect_removed(target_id: String, effect_id: String, reason: String):
	"""Handle status effect visual removal"""
	var visual_node = _find_unit_visual(target_id)
	if not visual_node:
		return
	
	# Remove from status display
	var status_display = unit_status_displays.get(target_id)
	if status_display and status_display.has_method("remove_status_effect"):
		status_display.remove_status_effect(effect_id)
	
	# Remove sprite effect
	if visual_node.has_method("remove_sprite_effect"):
		visual_node.remove_sprite_effect(effect_id)
	else:
		# Fallback: remove manually created sprite effect
		_remove_status_sprite_effect(visual_node, effect_id)
	
	print("UnitVisualController: Removed %s visual effect from %s (%s)" % [effect_id, target_id, reason])
func _on_status_effect_expired(unit_id: String, effect_id: String) -> void:
	"""Handle status effect expiration from StatusEffectsManager"""
	print("UnitVisualController: Status effect %s expired on %s" % [effect_id, unit_id])
	_on_status_effect_removed(unit_id, effect_id, "expired")
# =============================================================================
# STATUS DISPLAY MANAGEMENT
# =============================================================================
func setup_status_indicator(unit_id: String) -> void:
	"""Setup status effect display for the unit"""
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return
	
	# Check if we already have one
	if unit_status_displays.has(unit_id):
		return
	
	# Create simple status display container
	var status_container = Node2D.new()
	status_container.name = "StatusDisplay_%s" % unit_id
	status_container.position = status_display_offset
	
	visual_node.add_child(status_container)
	unit_status_displays[unit_id] = status_container
	
	print("UnitVisualController: Status display created for %s" % unit_id)

func _add_status_effect_with_definition(unit_id: String, effect_id: String) -> void:
	"""Add status effect using proper definition data"""
	var status_container = unit_status_displays.get(unit_id)
	if not status_container:
		return
	
	# Get definition from StatusEffectDefinitions
	var definition = StatusEffectDefinitions.get_status_effect_template(effect_id)
	if definition.is_empty():
		print("UnitVisualController: No definition found for effect %s" % effect_id)
		return
	
	# Create status icon sprite
	var status_icon = _create_status_icon_sprite(effect_id, definition)
	if status_icon:
		status_container.add_child(status_icon)
		
		# Position icons in a row (adjust positioning as needed)
		var icon_count = status_container.get_child_count()
		status_icon.position.x = (icon_count - 1) * (status_icon_size.x + 4)
@warning_ignore("unused_parameter")
func _create_status_icon_sprite(effect_id: String, definition: Dictionary) -> Sprite2D:
	if not status_sprite_sheet:
		print("UnitVisualController: No status sprite sheet assigned!")
		return null
	
	var sprite = Sprite2D.new()
	sprite.name = "StatusIcon_%s" % effect_id
	
	# Get frame index from your definitions
	var frame_index = StatusEffectDefinitions.NAME_TO_INDEX.get(effect_id, -1)
	if frame_index == -1:
		print("UnitVisualController: No sprite frame found for %s (available: %s)" % [effect_id, StatusEffectDefinitions.NAME_TO_INDEX.keys()])
		return null
	
	# Calculate 2D grid position from 1D index
	var grid_x = frame_index % grid_width
	var grid_y = frame_index / grid_width
	
	print("UnitVisualController: Creating icon for %s - index:%d grid:(%d,%d)" % [
		effect_id, frame_index, grid_x, grid_y
	])
	
	# Create atlas region from grid position
	var atlas_texture = AtlasTexture.new()
	atlas_texture.atlas = status_sprite_sheet
	atlas_texture.region = Rect2(
		Vector2(grid_x * status_icon_size.x, grid_y * status_icon_size.y),
		status_icon_size
	)
	
	sprite.texture = atlas_texture
	sprite.scale = Vector2(1.0, 1.0)
	
	# No color modulation - use the original sprite colors
	sprite.modulate = Color.WHITE
	
	print("UnitVisualController: Created sprite for %s" % effect_id)
	return sprite

func _create_status_sprite_effect(visual_node: BaseGameUnitNode, effect_id: String) -> void:
	"""Fallback method to create sprite effect overlay"""
	var effect_sprite = Sprite2D.new()
	effect_sprite.name = "StatusEffect_%s" % effect_id
	
	if status_sprite_sheet:
		var frame_index = StatusEffectDefinitions.NAME_TO_INDEX.get(effect_id, -1)
		if frame_index != -1:
			var texture_region = AtlasTexture.new()
			texture_region.atlas = status_sprite_sheet
			texture_region.region = Rect2(
				Vector2(frame_index * status_icon_size.x, 0),
				status_icon_size
			)
			effect_sprite.texture = texture_region
			effect_sprite.position = Vector2(0, -32)
			effect_sprite.modulate.a = 0.7
			
			visual_node.add_child(effect_sprite)

func _remove_status_sprite_effect(visual_node: BaseGameUnitNode, effect_id: String) -> void:
	"""Fallback method to remove sprite effect overlay"""
	var effect_node = visual_node.get_node_or_null("StatusEffect_%s" % effect_id)
	if effect_node:
		effect_node.queue_free()
# =============================================================================
# POPUP CREATION FUNCTIONS
# =============================================================================
func show_damage_popup(unit_id: String, damage_amount: int, is_critical: bool = false, is_shield: bool = false) -> void:
	if not popups_enabled:
		return
	
	var color := CRITICAL_COLOR if is_critical else (SHIELD_COLOR if is_shield else DAMAGE_COLOR)
	var text := str(damage_amount)
	if is_critical:
		text = "CRIT! " + text
	elif is_shield:
		text = "SHIELD -" + text
	else:
		text = "-" + text
	_create_popup(unit_id, text, color, damage_popup_font_size)


func show_heal_popup(unit_id: String, heal_amount: int, is_shield: bool = false) -> void:
	if not popups_enabled:
		return
	
	var color := SHIELD_COLOR if is_shield else HEAL_COLOR
	var text := "+" + str(heal_amount)
	if is_shield:
		text = "SHIELD " + text
	_create_popup(unit_id, text, color, heal_popup_font_size)


func show_status_popup(unit_id: String, status_name: String, is_applied: bool = true) -> void:
	if not popups_enabled:
		return
	
	var text := status_name.to_upper()
	var color := Color.YELLOW if is_applied else Color.GRAY
	_create_popup(unit_id, text, color, 16, Vector2(0, -60))

func _create_popup(unit_id: String, text: String, color: Color, font_size: int, custom_offset: Vector2 = Vector2.ZERO) -> void:
	var visual_node := _find_unit_visual(unit_id)
	if visual_node == null:
		print("UnitVisualController: Cannot create popup - no visual node for %s" % unit_id)
		return
	
	var popup_label := Label.new()
	popup_label.text = text
	popup_label.modulate = color
	popup_label.z_index = 100
	
	# Font
	if damage_popup_font:
		popup_label.add_theme_font_override("font", damage_popup_font)
	popup_label.add_theme_font_size_override("font_size", font_size)
	
	# Text alignment
	popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Add to scene first for size calculation
	visual_node.add_child(popup_label)
	popup_label.size = popup_label.get_minimum_size()
	popup_label.pivot_offset = popup_label.size * 0.5
	
	# Calculate stacked position
	var stack_index := _get_and_increment_popup_count(unit_id)
	var start_offset := Vector2(0, -30) + custom_offset + Vector2(0, -stack_index * popup_spacing)
	popup_label.position = start_offset - popup_label.pivot_offset
	
	_animate_popup(popup_label, start_offset, unit_id)

func _get_and_increment_popup_count(unit_id: String) -> int:
	var current_count: int = active_popups_per_unit.get(unit_id, 0)
	active_popups_per_unit[unit_id] = current_count + 1
	return current_count

func _decrement_popup_count(unit_id: String) -> void:
	if active_popups_per_unit.has(unit_id):
		active_popups_per_unit[unit_id] -= 1
		if active_popups_per_unit[unit_id] <= 0:
			active_popups_per_unit.erase(unit_id)

func _animate_popup(popup_label: Label, start_offset: Vector2, unit_id: String) -> void:
	var rise_end := start_offset + Vector2(0, -popup_rise_distance)
	var t := create_tween()
	
	# Rise
	t.tween_property(popup_label, "position", rise_end - popup_label.pivot_offset, popup_duration)
	
	# Fade (in parallel after delay)
	t.parallel().tween_property(popup_label, "modulate:a", 0.0, maxf(0.0, popup_duration - popup_fade_delay)).set_delay(popup_fade_delay)
	
	# Punch scale up, then settle back
	t.parallel().tween_property(popup_label, "scale", Vector2(1.2, 1.2), 0.1)
	t.tween_property(popup_label, "scale", Vector2.ONE, maxf(0.0, popup_duration - 0.1)).set_delay(0.1)
	
	# Use bind instead of lambda
	t.finished.connect(_on_popup_finished.bind(unit_id, weakref(popup_label)))

func _on_popup_finished(unit_id: String, popup_ref: WeakRef):
	var popup_label = popup_ref.get_ref()
	if is_instance_valid(popup_label):
		_decrement_popup_count(unit_id)
		popup_label.queue_free()
# =============================================================================
# TILE TO WORLD CONVERSION
# =============================================================================
func _tiles_to_world_position(tiles: Array[Vector2i]) -> Vector2:
	if tiles.is_empty():
		return Vector2.ZERO
	
	if not tile_manager:
		push_error("UnitVisualController: tile_manager required for coordinate conversion")
		return Vector2.ZERO
	
	var min_tile = tiles[0]
	var max_tile = tiles[0]
	for tile in tiles:
		min_tile.x = min(min_tile.x, tile.x)
		min_tile.y = min(min_tile.y, tile.y)
		max_tile.x = max(max_tile.x, tile.x)
		max_tile.y = max(max_tile.y, tile.y)
	
	var center_tile = Vector2(min_tile + max_tile) / 2.0
	var tile_size = tile_manager.get_tile_size()
	
	return Vector2(center_tile.x * tile_size.x + tile_size.x/2, center_tile.y * tile_size.y + tile_size.y/2)

# =============================================================================
# MOVEMENT EVENT HANDLERS
# =============================================================================
@warning_ignore("unused_parameter")
func _on_unit_moved(unit_id: String, from_tiles: Array[Vector2i], to_tiles: Array[Vector2i], direction: String):
	if to_tiles.is_empty():
		return
	
	var world_position = _tiles_to_world_position(to_tiles)
	_move_unit_to_position(unit_id, world_position, true)

func _on_unit_spawned(unit_id: String, spawn_tiles: Array[Vector2i]):
	unit_visual_offsets[unit_id] = Vector2.ZERO
	
	# Setup status display on spawn
	setup_status_indicator(unit_id)
	
	if spawn_tiles.is_empty():
		return
	
	var world_position = _tiles_to_world_position(spawn_tiles)
	_move_unit_to_position(unit_id, world_position, false)

func _on_unit_removed(unit_id: String):
	var visual_node = _find_unit_visual(unit_id)
	if visual_node:
		# Simply kill all tweens created by this controller
		# Godot will handle cleanup when the visual_node is freed
		
		if smooth_movement_enabled:
			var tween = create_tween()
			tween.set_parallel(true)
			tween.tween_property(visual_node, "modulate:a", 0.0, 0.5)
			tween.tween_property(visual_node, "scale", Vector2(0.8, 0.8), 0.5)
			tween.finished.connect(visual_node.queue_free)  # Direct method reference
		else:
			visual_node.queue_free()
	
	# Clean up tracking data
	unit_visual_offsets.erase(unit_id)
	units_with_drift_animations.erase(unit_id)
	unit_status_displays.erase(unit_id)
	active_popups_per_unit.erase(unit_id)
# =============================================================================
# CORE POSITIONING
# =============================================================================
func _move_unit_to_position(unit_id: String, world_position: Vector2, animate: bool = true):
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return
	
	var final_position = _get_visual_position_with_offset(unit_id, world_position)
	
	if animate and smooth_movement_enabled:
		_animate_to_position(visual_node, final_position)
	else:
		visual_node.position = final_position

func _get_visual_position_with_offset(unit_id: String, world_position: Vector2) -> Vector2:
	var offset = unit_visual_offsets.get(unit_id, Vector2.ZERO)
	return world_position + offset

# =============================================================================
# ANIMATION DRIFT MANAGEMENT
# =============================================================================
func _on_animation_started(unit_id: String, animation_name: String):
	if animation_name in drift_allowed_animations:
		units_with_drift_animations[unit_id] = animation_name

func _on_animation_finished(unit_id: String, animation_name: String):
	if animation_name in drift_allowed_animations and units_with_drift_animations.get(unit_id) == animation_name:
		_reset_visual_offset(unit_id)
		units_with_drift_animations.erase(unit_id)

func _reset_visual_offset(unit_id: String, animate: bool = true):
	if not unit_visual_offsets.has(unit_id):
		return
	
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return
	
	var current_world_position = visual_node.position - unit_visual_offsets[unit_id]
	unit_visual_offsets[unit_id] = Vector2.ZERO
	
	if animate and smooth_movement_enabled:
		_animate_to_position(visual_node, current_world_position)
	else:
		visual_node.position = current_world_position

# =============================================================================
# VISUAL OFFSET API
# =============================================================================
func set_visual_offset(unit_id: String, offset: Vector2, animate: bool = false):
	if not units_with_drift_animations.has(unit_id):
		return false
	
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return false
	
	var old_offset = unit_visual_offsets.get(unit_id, Vector2.ZERO)
	var world_position = visual_node.position - old_offset
	
	unit_visual_offsets[unit_id] = offset
	var new_visual_position = world_position + offset
	
	if animate and smooth_movement_enabled:
		_animate_to_position(visual_node, new_visual_position)
	else:
		visual_node.position = new_visual_position
	
	return true

func get_visual_offset(unit_id: String) -> Vector2:
	return unit_visual_offsets.get(unit_id, Vector2.ZERO)

func is_unit_drifting(unit_id: String) -> bool:
	return units_with_drift_animations.has(unit_id)

# =============================================================================
# ANIMATION
# =============================================================================
func _animate_to_position(visual_node: Node2D, target_position: Vector2):
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	
	# Store unit_id before creating lambda
	var unit_id = visual_node.get_unit_id()
	
	tween.tween_property(visual_node, "position", target_position, movement_duration)
	tween.finished.connect(_on_movement_tween_finished.bind(unit_id))

func _on_movement_tween_finished(unit_id: String):
	# Check if the visual node still exists
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return
	
	if battle_event_bus and battle_event_bus.has_signal("movement_animation_finished"):
		battle_event_bus.emit_signal("movement_animation_finished", unit_id)

# =============================================================================
# NODE MANAGEMENT
# =============================================================================
func _find_unit_visual(unit_id: String) -> BaseGameUnitNode:
	if not battle_units_parent:
		return null
	
	for child in battle_units_parent.get_children():
		if child is BaseGameUnitNode and child.get_unit_id() == unit_id:
			return child
	
	return null

# =============================================================================
# OTHER EVENT HANDLERS
# =============================================================================

func show_damage_preview_on_unit(unit_id: String, min_damage: int, max_damage: int) -> void:
	"""Show damage range preview on a unit"""
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return
		
	if visual_node.has_method("show_damage_range_preview"):
		visual_node.show_damage_range_preview(min_damage, max_damage)

func show_heal_preview_on_unit(unit_id: String, min_heal: int, max_heal: int) -> void:
	"""Show heal range preview on a unit"""
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return
		
	if visual_node.has_method("show_heal_range_preview"):
		visual_node.show_heal_range_preview(min_heal, max_heal)

func show_single_damage_on_unit(unit_id: String, damage: int) -> void:
	"""Show single damage value on a unit"""
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return
		
	if visual_node.has_method("show_single_damage_preview"):
		visual_node.show_single_damage_preview(damage)

func hide_damage_preview_on_unit(unit_id: String) -> void:
	"""Hide damage preview on a specific unit"""
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return
		
	if visual_node.has_method("hide_damage_preview"):
		visual_node.hide_damage_preview()

func hide_all_damage_previews() -> void:
	"""Hide damage previews on all units"""
	if not battle_units_parent:
		return
	
	for child in battle_units_parent.get_children():
		if child is BaseGameUnitNode and child.has_method("hide_damage_preview"):
			child.hide_damage_preview()

func _on_unit_hp_changed(unit_id: String, old_hp: int, new_hp: int, max_hp: int, died: bool, revived: bool):
	var visual_node = _find_unit_visual(unit_id)
	if visual_node:
		visual_node.set_health_values(new_hp, max_hp)
		
		# Handle death/revival visual effects
		if died:
			visual_node.add_visual_effect("death")
		elif revived:
			visual_node.remove_visual_effect("death")
		
		# Determine if this was damage or healing based on HP change
		var hp_change = new_hp - old_hp
		
		if hp_change > 0:
			# HP increased = healing
			show_heal_popup(unit_id, hp_change, false)  # false = not shield healing
			#print("UnitVisualController: %s healed for %d HP (%d->%d)" % [unit_id, hp_change, old_hp, new_hp])
		elif hp_change < 0:
			# HP decreased = damage
			var damage_amount = abs(hp_change)
			# We don't know if it was critical from HP change alone, so assume false
			show_damage_popup(unit_id, damage_amount, false, false)  # false = not critical, not shield
			#print("UnitVisualController: %s took %d HP damage (%d->%d)" % [unit_id, damage_amount, old_hp, new_hp])
		# If hp_change == 0, no popup needed (just visual effects like death/revival)
# Add this method to UnitVisualController
func _on_unit_hearts_changed(unit_id: String, old_hearts: int, new_hearts: int, max_hearts: int):
	"""Handle charm heart changes"""
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return
	
	# Store old values for animation
	var previous_hearts = visual_node.current_hearts
	
	# Update the visual node
	visual_node.set_heart_values(new_hearts, max_hearts)
	
	# Animate the change if there was a difference
	if previous_hearts != new_hearts:
		visual_node.animate_heart_change(previous_hearts, new_hearts)
	
	print("UnitVisualController: Hearts updated for %s - %d->%d (max: %d)" % [unit_id, old_hearts, new_hearts, max_hearts])
@warning_ignore("unused_parameter")
func _on_damage_dealt(attacker_id: String, target_id: String, damage_result: Dictionary):
	"""Handle detailed damage information - focuses on critical hits and special effects"""
	var target_visual = _find_unit_visual(target_id)
	if not target_visual:
		return
	
	var is_critical = damage_result.get("critical", false)
	
	# Only handle critical hit special effects here - HP/shield change events handle the popups
	if is_critical:
		if target_visual.has_method("show_critical_indicator"):
			target_visual.show_critical_indicator()
		print("UnitVisualController: Critical hit effect applied to %s" % target_id)
	
	# Always flash damage color for any damage dealt event
	target_visual.flash_damage_color()

func _on_unit_healed(unit_id: String, heal_amount: int, heal_type: String = "health"):
	"""Handle direct healing events (if they exist separately from HP changes)"""
	var is_shield = heal_type == "shield"
	show_heal_popup(unit_id, heal_amount, is_shield)
	print("UnitVisualController: Direct heal event - %s healed %d %s" % [unit_id, heal_amount, heal_type])

func _on_unit_shield_changed(unit_id: String, old_shield: int, new_shield: int, max_shield: int, broken: bool, restored: bool):
	print("UnitVisualController: Received shield change - %s: %d->%d" % [unit_id, old_shield, new_shield])
	var visual_node = _find_unit_visual(unit_id)
	if not visual_node:
		return
	
	visual_node.set_shield_values(new_shield, max_shield)
	
	# Handle special shield events first
	if broken:
		visual_node.add_visual_effect("shield_break")
	elif restored:
		visual_node.add_visual_effect("shield_restore")
	
	# Determine if this was shield damage or shield healing
	var shield_change = new_shield - old_shield
	
	if shield_change > 0:
		# Shield increased = shield healing/restoration
		show_heal_popup(unit_id, shield_change, true)  # true = shield healing
		#print("UnitVisualController: %s gained %d shield (%d->%d)" % [unit_id, shield_change, old_shield, new_shield])
	elif shield_change < 0:
		# Shield decreased = shield damage
		var shield_damage = abs(shield_change)
		show_damage_popup(unit_id, shield_damage, false, true)  # false = not critical, true = shield damage
		#print("UnitVisualController: %s lost %d shield (%d->%d)" % [unit_id, shield_damage, old_shield, new_shield])

@warning_ignore("unused_parameter")
func _on_attack_cast(caster_id: String, ability_id: String, target_position: Vector2i):
	# Play cast animation on the caster unit
	var visual_node = _find_unit_visual(caster_id)
	if visual_node:
		# Trigger cast animation here
		pass

func show_block_popup(unit_id: String) -> void:
	"""Show a block popup"""
	_create_popup(unit_id, "BLOCKED", Color.BLUE, 18)

func show_immune_popup(unit_id: String) -> void:
	"""Show an immune popup"""
	_create_popup(unit_id, "IMMUNE", Color.WHITE, 18)

func clear_all_status_effects(unit_id: String) -> void:
	"""Clear all status effects for unit"""
	var status_container = unit_status_displays.get(unit_id)
	if status_container:
		for child in status_container.get_children():
			child.queue_free()
func _exit_tree():
	# Clear tracking dictionaries
	unit_visual_offsets.clear()
	units_with_drift_animations.clear()
	unit_status_displays.clear()
	active_popups_per_unit.clear()
	
	# Note: Tweens created with create_tween() are automatically cleaned up
	# when their parent node is freed, so we don't need manual cleanup
# =============================================================================
# PUBLIC API - Tile-based
# =============================================================================
func move_unit_to_tiles(unit_id: String, tiles: Array[Vector2i], animate: bool = true):
	var world_position = _tiles_to_world_position(tiles)
	_move_unit_to_position(unit_id, world_position, animate)

func snap_unit_to_tiles(unit_id: String, tiles: Array[Vector2i]):
	move_unit_to_tiles(unit_id, tiles, false)

func force_grid_snap(unit_id: String):
	_reset_visual_offset(unit_id, false)
	
func disable_all_popups() -> void:
	popups_enabled = false

func enable_all_popups() -> void:
	popups_enabled = true

func toggle_all_popups() -> void:
	popups_enabled = not popups_enabled
	
# =============================================================================
# DEBUG
# =============================================================================
func debug_visual_state():
	print("=== VISUAL CONTROLLER DEBUG ===")
	var parent_name = "None"
	if battle_units_parent:
		parent_name = battle_units_parent.name
	print("Battle units parent: %s" % parent_name)
	print("Status sprite sheet: %s" % (status_sprite_sheet != null))
	print("Status displays: %d" % unit_status_displays.size())
	
	for unit_id in unit_status_displays.keys():
		var container = unit_status_displays[unit_id]
		var effect_count = container.get_child_count() if container else 0
		print("  %s: %d status effects" % [unit_id, effect_count])
	
	print("===============================")
