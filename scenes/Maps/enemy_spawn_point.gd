# ==============================================================================
# EnemySpawnPoint.gd - Simple Template Resource Holder with Visual Cleanup
# ==============================================================================
# Just holds a UnitD2 resource and provides basic spawn data
# Cleans up editor visuals when transitioning to combat
# Removes itself from scene when combat starts

extends Node2D
class_name EnemySpawnPoint

# ============================================================================
# CONFIGURATION - Simple Resource Assignment + Footprint
# ============================================================================
@export var enemy_template: UnitD2  # Drag UnitD2 .tres file here
@export var spawn_id: String = ""
@export var tiles: Array[Vector2i] = []  # Footprint tiles this spawn point controls

# ============================================================================
# DEPENDENCIES - Exported for cleaner assignment
# ============================================================================
@export var battle_event_bus: BattleEventBus  # Assign in editor or via code

# ============================================================================
# VISUAL CONFIGURATION
# ============================================================================
@export_group("Editor Visuals")
@export var show_in_editor: bool = true
@export var marker_radius: float = 256
@export var spawn_color: Color = Color.RED
@export var icon_size: float = 256
@export var show_footprint: bool = true

# ============================================================================
# STATE
# ============================================================================
var is_spawned: bool = false
var visuals_active: bool = true  # Controls whether to draw visuals

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready() -> void:
	if spawn_id.is_empty():
		var template_name = "unknown"
		if enemy_template:
			template_name = enemy_template.unit_id if not enemy_template.unit_id.is_empty() else enemy_template.name
		spawn_id = "spawn_%s_%d" % [template_name, get_instance_id()]
	
	# Add to group for discovery
	add_to_group("enemy_spawn_points")
	
	if Engine.is_editor_hint():
		set_notify_transform(true)
	else:
		# Runtime: Connect to loading phase signals
		_connect_loading_signals()
	
	print("🎯 EnemySpawnPoint '%s' ready (visuals: %s)" % [spawn_id, visuals_active])

func _connect_loading_signals() -> void:
	"""Connect to loading phase signals for cleanup and removal"""
	# Try exported reference first
	if not battle_event_bus:
		# Fall back to finding BattleEventBus
		battle_event_bus = get_node_or_null("/root/BattleEventBus")
		if not battle_event_bus:
			var buses = get_tree().get_nodes_in_group("battle_event_bus")
			if buses.size() > 0:
				battle_event_bus = buses[0]
	
	if battle_event_bus:
		# Clean up when loading starts (preparing for visuals)
		if battle_event_bus.has_signal("battle_loading_started"):
			if not battle_event_bus.battle_loading_started.is_connected(_on_loading_started):
				battle_event_bus.battle_loading_started.connect(_on_loading_started)
		
		# Also clean up when deployment ends (backup)
		if battle_event_bus.has_signal("deployment_completed"):
			if not battle_event_bus.deployment_completed.is_connected(_on_deployment_completed):
				battle_event_bus.deployment_completed.connect(_on_deployment_completed)
		
		# REMOVE SELF when combat starts
		if battle_event_bus.has_signal("combat_started"):
			if not battle_event_bus.combat_started.is_connected(_on_combat_started):
				battle_event_bus.combat_started.connect(_on_combat_started)
		
		print("✅ EnemySpawnPoint '%s': Connected to BattleEventBus" % spawn_id)
	else:
		print("⚠️ EnemySpawnPoint '%s': No BattleEventBus found" % spawn_id)

func set_event_bus(bus: BattleEventBus) -> void:
	"""Set BattleEventBus reference (for dependency injection)"""
	battle_event_bus = bus
	_connect_loading_signals()

# ============================================================================
# LOADING PHASE CLEANUP & COMBAT REMOVAL
# ============================================================================
func _on_loading_started() -> void:
	"""Clean up when loading phase starts - VISUAL CLEANUP ONLY"""
	print("🧹 EnemySpawnPoint '%s': Loading started, cleaning up visuals" % spawn_id)
	_cleanup_visuals_for_loading()

func _on_deployment_completed(assignments: Dictionary) -> void:
	"""Backup cleanup when deployment explicitly completes - VISUAL CLEANUP ONLY"""
	print("🧹 EnemySpawnPoint '%s': Deployment completed, cleaning up visuals" % spawn_id)
	_cleanup_visuals_for_loading()

func _on_combat_started() -> void:
	"""Remove spawn point when combat starts - it's no longer needed"""
	print("⚔️ EnemySpawnPoint '%s': Combat started, removing from scene" % spawn_id)
	
	# Clean disconnect from signals to avoid errors
	if battle_event_bus:
		if battle_event_bus.battle_loading_started.is_connected(_on_loading_started):
			battle_event_bus.battle_loading_started.disconnect(_on_loading_started)
		if battle_event_bus.deployment_completed.is_connected(_on_deployment_completed):
			battle_event_bus.deployment_completed.disconnect(_on_deployment_completed)
		if battle_event_bus.combat_started.is_connected(_on_combat_started):
			battle_event_bus.combat_started.disconnect(_on_combat_started)
	
	# Remove from groups
	remove_from_group("enemy_spawn_points")
	
	# Queue for deletion (safe removal)
	queue_free()
	
	print("🗑️ EnemySpawnPoint '%s': Queued for removal" % spawn_id)

func _cleanup_visuals_for_loading() -> void:
	"""Hide spawn point visuals for combat - DOES NOT CLEAR DATA"""
	visuals_active = false
	queue_redraw()
	
	# NOTE: spawn_id, enemy_template, tiles, etc. are NOT cleared
	print("✅ EnemySpawnPoint '%s': Visual cleanup complete (data preserved)" % spawn_id)

# ============================================================================
# RESET FOR NEW BATTLE
# ============================================================================
func reset_for_new_deployment() -> void:
	"""Reset spawn point for a completely new deployment phase"""
	is_spawned = false
	visuals_active = true
	queue_redraw()
	print("🔄 EnemySpawnPoint '%s': Reset for new deployment" % spawn_id)

# ============================================================================
# EDITOR DRAWING - UPDATED TO USE UNIT ICON
# ============================================================================
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and Engine.is_editor_hint():
		queue_redraw()

func _draw() -> void:
	"""Draw spawn point marker with unit icon and footprint preview"""
	# Skip drawing if visuals are disabled (during combat)
	if not visuals_active and not Engine.is_editor_hint():
		return
	
	# Skip drawing if disabled in editor
	if not show_in_editor and Engine.is_editor_hint():
		return
	
	var color = spawn_color
	if is_spawned:
		color = color * Color(0.5, 0.5, 0.5, 0.8)
	
	# Try to draw unit icon first
	var icon_drawn = _try_draw_unit_icon(color)
	
	# Draw template name
	_draw_unit_name(color)
	
	# Draw validation indicator
	_draw_validation_status()

func _try_draw_unit_icon(color: Color) -> bool:
	"""Try to draw the unit's icon, returns true if successful"""
	if not enemy_template or not enemy_template.identity_component:
		return false
	
	var icon = enemy_template.identity_component.icon
	if not icon:
		return false
	
	# Calculate icon size and position
	var icon_rect = Rect2(
		Vector2(-icon_size * 0.5, -icon_size * 0.5),
		Vector2(icon_size, icon_size)
	)
	
	# Draw icon background circle
	draw_circle(Vector2.ZERO, icon_size * 0.6, Color(0, 0, 0, 0.5))
	draw_circle(Vector2.ZERO, icon_size * 0.6, color, false, 2.0)
	
	# Draw the icon texture
	var icon_color = Color.WHITE
	if is_spawned:
		icon_color = Color(0.7, 0.7, 0.7, 0.9)
	
	draw_texture_rect(icon, icon_rect, false, icon_color)
	
	# Draw border around icon
	draw_rect(icon_rect, color, false, 2.0)
	
	return true

func _generate_footprint_from_template() -> Array[Vector2i]:
	"""Generate footprint tiles from UnitD2 template"""
	if not enemy_template:
		return []
	
	var footprint = []
	var center_tile = get_tile_position()
	var size = enemy_template.footprint_size
	
	# Generate tiles based on footprint size
	for x in range(size.x):
		for y in range(size.y):
			var tile_pos = center_tile + Vector2i(
				x - size.x / 2,
				y - size.y / 2
			)
			footprint.append(tile_pos)
	
	return footprint

func _draw_unit_name(color: Color) -> void:
	"""Draw unit name from UnitD2 template"""
	var font = ThemeDB.fallback_font
	var template_name = _get_display_name()
	var text_size = font.get_string_size(template_name, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
	var text_pos = Vector2(-text_size.x * 0.5, -icon_size * 0.7 - 15)
	
	# Shadow
	draw_string(font, text_pos + Vector2(1, 1), template_name, HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color.BLACK)
	# Text
	draw_string(font, text_pos, template_name, HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color.WHITE)

func _draw_validation_status() -> void:
	"""Draw validation indicators"""
	var font = ThemeDB.fallback_font
	var text_pos = Vector2(-50, icon_size * 0.7 + 15)
	
	if not enemy_template:
		draw_string(font, text_pos, "❌ No Template", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color.RED)
	elif not enemy_template.identity_component:
		draw_string(font, text_pos, "❌ No Identity", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color.RED)
	elif not enemy_template.identity_component.icon:
		draw_string(font, text_pos, "⚠️ No Icon", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color.YELLOW)
	elif tiles.is_empty() and enemy_template.footprint_size == Vector2i(0, 0):
		draw_string(font, text_pos, "⚠️ No Footprint", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color.YELLOW)

func _get_display_name() -> String:
	"""Get template name for display from UnitD2"""
	if not enemy_template:
		return "No Template"
	
	# Try identity component first
	if enemy_template.identity_component:
		if not enemy_template.identity_component.unit_title.is_empty():
			return enemy_template.identity_component.unit_title
		elif not enemy_template.identity_component.unit_name.is_empty():
			return enemy_template.identity_component.unit_name
	
	# Fall back to UnitD2 properties
	if not enemy_template.name.is_empty():
		return enemy_template.name
	elif not enemy_template.unit_id.is_empty():
		return enemy_template.unit_id
	else:
		return "Unnamed Unit"

# ============================================================================
# VISUAL CONTROL API
# ============================================================================
func show_visuals() -> void:
	"""Show spawn point visuals"""
	visuals_active = true
	queue_redraw()

func hide_visuals() -> void:
	"""Hide spawn point visuals"""
	visuals_active = false
	queue_redraw()

func are_visuals_active() -> bool:
	"""Check if visuals are currently active"""
	return visuals_active

# ============================================================================
# SIMPLE API - Enhanced with UnitD2 Integration
# ============================================================================
func get_enemy_template() -> UnitD2:
	"""Get the assigned enemy template"""
	return enemy_template

func get_footprint_tiles() -> Array[Vector2i]:
	"""Get the configured footprint tiles or generate from template"""
	if not tiles.is_empty():
		return tiles.duplicate()
	elif enemy_template:
		return _generate_footprint_from_template()
	else:
		return []

func get_world_position() -> Vector2:
	"""Get world position"""
	return global_position

func get_tile_position() -> Vector2i:
	"""Calculate tile position (256x256 tiles)"""
	return Vector2i(
		int(global_position.x / 256),
		int(global_position.y / 256)
	)

func can_spawn() -> bool:
	"""Check if can spawn - needs template with valid footprint"""
	if is_spawned or not enemy_template:
		return false
	
	var footprint = get_footprint_tiles()
	return not footprint.is_empty()

func mark_spawned() -> void:
	"""Mark as spawned"""
	is_spawned = true
	queue_redraw()

func reset_spawn() -> void:
	"""Reset for new battle"""
	is_spawned = false
	queue_redraw()

func get_spawn_data() -> Dictionary:
	"""Get all spawn data with UnitD2 information"""
	return {
		"spawn_id": spawn_id,
		"enemy_template": enemy_template,
		"footprint_tiles": get_footprint_tiles(),
		"world_position": global_position,
		"tile_position": get_tile_position(),
		"is_spawned": is_spawned,
		"can_spawn": can_spawn(),
		"visuals_active": visuals_active,
		"unit_data": _get_unit_data()
	}

func _get_unit_data() -> Dictionary:
	"""Extract key unit data from UnitD2 template"""
	if not enemy_template:
		return {}
	
	var data = {
		"unit_id": enemy_template.unit_id,
		"name": enemy_template.name,
		"faction": enemy_template.faction,
		"footprint_size": enemy_template.footprint_size,
		"sprite_resolution": enemy_template.sprite_resolution,
		"is_large_unit": enemy_template.is_large_unit(),
		"total_tiles": enemy_template.get_total_tiles()
	}
	
	# Add identity component data if available
	if enemy_template.identity_component:
		data["unit_title"] = enemy_template.identity_component.unit_title
		data["unit_name"] = enemy_template.identity_component.unit_name
		data["has_icon"] = enemy_template.identity_component.icon != null
		data["has_portrait"] = enemy_template.identity_component.portrait != null
		data["bloodline_id"] = enemy_template.identity_component.bloodline_id
	
	return data

# ============================================================================
# FOOTPRINT HELPERS - Updated for UnitD2
# ============================================================================
func get_footprint_size() -> Vector2i:
	"""Get footprint size from UnitD2 template or calculated from tiles"""
	if enemy_template:
		return enemy_template.footprint_size
	
	# Fall back to calculating from manual tiles
	if tiles.is_empty():
		return Vector2i.ZERO
	
	var min_x = tiles[0].x
	var max_x = tiles[0].x
	var min_y = tiles[0].y
	var max_y = tiles[0].y
	
	for tile in tiles:
		min_x = min(min_x, tile.x)
		max_x = max(max_x, tile.x)
		min_y = min(min_y, tile.y)
		max_y = max(max_y, tile.y)
	
	return Vector2i(max_x - min_x + 1, max_y - min_y + 1)

func get_primary_tile() -> Vector2i:
	"""Get primary tile (first in footprint or center for template)"""
	var footprint = get_footprint_tiles()
	return footprint[0] if not footprint.is_empty() else get_tile_position()

func validate_footprint() -> bool:
	"""Validate footprint configuration"""
	var footprint = get_footprint_tiles()
	if footprint.is_empty():
		return false
	
	# Check for duplicates
	var unique_tiles = {}
	for tile in footprint:
		if unique_tiles.has(tile):
			return false
		unique_tiles[tile] = true
	
	return true

func is_large_unit() -> bool:
	"""Check if this is a large unit (multiple tiles)"""
	return enemy_template and enemy_template.is_large_unit()

# ============================================================================
# DEBUG - Enhanced with UnitD2 Info
# ============================================================================
func debug_spawn_point() -> void:
	"""Debug spawn point information with UnitD2 details"""
	print("=== ENEMY SPAWN POINT DEBUG ===")
	print("ID: %s" % spawn_id)
	
	if enemy_template:
		print("Template: %s (%s)" % [enemy_template.name, enemy_template.unit_id])
		print("Faction: %s" % enemy_template.faction)
		print("Template Footprint: %s" % enemy_template.footprint_size)
		print("Is Large Unit: %s" % enemy_template.is_large_unit())
		print("Total Template Tiles: %s" % enemy_template.get_total_tiles())
		
		if enemy_template.identity_component:
			var identity = enemy_template.identity_component
			print("Unit Title: %s" % identity.unit_title)
			print("Unit Name: %s" % identity.unit_name)
			print("Has Icon: %s" % (identity.icon != null))
			print("Has Portrait: %s" % (identity.portrait != null))
			print("Bloodline: %s" % identity.bloodline_id)
	else:
		print("Template: None")
	
	print("World Position: %s" % global_position)
	print("Tile Position: %s" % get_tile_position())
	print("Manual Tiles: %s (%d tiles)" % [tiles, tiles.size()])
	print("Effective Footprint: %s" % get_footprint_tiles())
	print("Footprint Size: %s" % get_footprint_size())
	print("Primary Tile: %s" % get_primary_tile())
	print("Is Spawned: %s" % is_spawned)
	print("Can Spawn: %s" % can_spawn())
	print("Valid Footprint: %s" % validate_footprint())
	print("Visuals Active: %s" % visuals_active)
	print("BattleEventBus: %s" % (battle_event_bus != null))
	print("===============================")
