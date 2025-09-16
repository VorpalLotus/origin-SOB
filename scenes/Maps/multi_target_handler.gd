# ============================================================================
# MultiTargetHandler.gd - Self-validating multi-target handler
# ============================================================================
extends TargetingHandler
class_name MultiTargetHandler
@export_category("ui needs")
@export var camera: CameraController2D 

var max_targets: int = 0
var min_targets: int = 1

# UI Elements
var selection_ui: Control
var selection_label: Label
var instruction_label: Label
var ui_layer: CanvasLayer  # Track the UI layer for cleanup

func _ready():
	"""Connect to camera signals if available"""
	if camera and camera.has_signal("camera_moved"):
		camera.camera_moved.connect(_update_ui_position)

func start_targeting(unit_id: String, ability_id: String, ability: ActiveAbility) -> bool:
	"""Start multi-target mode"""
	super.start_targeting(unit_id, ability_id, ability)
	
	# Get targeting parameters
	max_targets = ability.max_targets if ability.max_targets > 0 else 999
	min_targets = ability.min_targets if ability.min_targets > 0 else 1
	
	print("=== MULTI TARGET START DEBUG ===")
	print("ability.max_targets: %d" % ability.max_targets)
	print("ability.min_targets: %d" % ability.min_targets)
	print("Final max_targets: %d" % max_targets)
	print("Final min_targets: %d" % min_targets)
	print("===============================")
	
	# Build valid targets list using self-validation
	_build_valid_targets_list()
	
	if valid_targets.is_empty():
		print("MultiTargetHandler: No valid targets for ability %s" % ability_id)
		return false
	
	# Create selection UI using camera-aware method
	_create_selection_ui()
	
	# Highlight valid targets
	_highlight_valid_targets()
	
	print("MultiTargetHandler: %d valid targets for %s (max: %d, min: %d)" % [
		valid_targets.size(), ability_id, max_targets, min_targets
	])
	
	return true

func _build_valid_targets_list():
	"""Build list of valid targets using self-validation"""
	valid_targets.clear()
	
	# Check all living units
	for unit_id in battle_registry.get_living_units():
		if _is_valid_target(unit_id):
			valid_targets.append(unit_id)
	
	print("MultiTargetHandler: Found %d valid targets" % valid_targets.size())

func _create_selection_ui():
	"""Create selection UI that follows camera bounds"""
	# Clean up any existing UI first
	_cleanup_ui()
	
	selection_ui = Control.new()
	selection_ui.name = "MultiTargetSelectionUI"
	
	if camera:
		# Create as child of camera using CanvasLayer
		ui_layer = CanvasLayer.new()
		ui_layer.name = "MultiTargetUILayer"
		ui_layer.layer = 100  # High layer to be on top
		camera.add_child(ui_layer)
		ui_layer.add_child(selection_ui)
		
		# Set to screen coordinates
		selection_ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		selection_ui.position = Vector2(20, 20)
		print("MultiTargetHandler: UI created with camera layer")
	else:
		# Fallback to scene root
		get_tree().current_scene.add_child(selection_ui)
		selection_ui.position = Vector2(20, 20)
		print("MultiTargetHandler: UI created without camera (fallback)")
	
	selection_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Background panel for better visibility
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _create_background_style())
	selection_ui.add_child(panel)
	
	var vbox = VBoxContainer.new()
	panel.add_child(vbox)
	
	# Selection count label
	selection_label = Label.new()
	selection_label.add_theme_font_size_override("font_size", 16)
	selection_label.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(selection_label)
	
	# Instruction label
	instruction_label = Label.new()
	instruction_label.add_theme_font_size_override("font_size", 12)
	instruction_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	vbox.add_child(instruction_label)
	
	# Update display
	_update_selection_display()

func _update_ui_position():
	"""Update UI position when camera moves"""
	if not selection_ui or not camera:
		return
	
	# Keep UI at fixed screen position regardless of camera movement
	# Since we're using CanvasLayer, this should automatically handle screen positioning
	# But we can force update if needed
	selection_ui.position = Vector2(20, 20)  # Always top-left of screen

func _create_background_style() -> StyleBox:
	"""Create a semi-transparent background"""
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.1, 0.8)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.3, 0.3, 0.3, 1.0)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	return style

func handle_unit_clicked(unit_id: String) -> void:
	"""Handle unit click - add/remove from selection"""
	print("handle_unit_clicked: max_targets = %d at entry" % max_targets)
	
	# Check against cached valid targets (built at targeting start)
	if unit_id not in valid_targets:
		_show_invalid_target_feedback(unit_id)
		return
	
	if unit_id in selected_targets:
		_deselect_target(unit_id)
	else:
		print("About to call _select_target, max_targets = %d" % max_targets)
		_select_target(unit_id)
	
	_update_selection_display()

func handle_tile_clicked(tile_pos: Vector2i) -> void:
	"""Handle tile click - check if there's a unit on the tile"""
	if not tile_manager:
		return
	
	var unit_at_tile = tile_manager.get_unit_at_tile(tile_pos)
	if unit_at_tile.is_empty():
		print("MultiTargetHandler: No unit at clicked tile %s" % tile_pos)
		return
	
	# Route to unit click handling
	handle_unit_clicked(unit_at_tile)

func handle_escape() -> bool:
	"""Handle escape - clear selection or end targeting"""
	if selected_targets.size() > 0:
		print("MultiTargetHandler: Escape pressed - clearing selection")
		_clear_selection()
		_update_selection_display()
		return true  # We handled it, don't end targeting yet
	
	return false  # No selection to clear, let coordinator end targeting

func handle_confirm() -> void:
	"""Handle confirm - execute ability if we have valid selection"""
	if selected_targets.size() >= min_targets:
		print("MultiTargetHandler: Confirm pressed - executing ability")
		confirm_selection()
	else:
		print("MultiTargetHandler: Need at least %d targets (have %d)" % [min_targets, selected_targets.size()])
		_flash_insufficient_targets()

func _select_target(target_id: String):
	"""Select a target"""
	print("=== _select_target ENTRY DEBUG ===")
	print("Class max_targets value: %d" % max_targets)
	print("self.max_targets: %d" % self.max_targets)
	print("Current selected count: %d" % selected_targets.size())
	print("Condition check: %d >= %d = %s" % [selected_targets.size(), max_targets, selected_targets.size() >= max_targets])
	
	if selected_targets.size() >= max_targets:
		print("MultiTargetHandler: Maximum targets reached (%d) - BLOCKING SELECTION" % max_targets)
		return
	
	selected_targets.append(target_id)
	coordinator.target_highlighted.emit(target_id)
	
	print("MultiTargetHandler: Selected %s (now %d/%d selected)" % [
		target_id, selected_targets.size(), max_targets
	])

func _deselect_target(target_id: String):
	"""Deselect a target"""
	selected_targets.erase(target_id)
	coordinator.target_unhighlighted.emit(target_id)
	
	print("MultiTargetHandler: Deselected %s (now %d/%d selected)" % [
		target_id, selected_targets.size(), max_targets
	])

func _clear_selection():
	"""Clear all selected targets"""
	for target_id in selected_targets:
		coordinator.target_unhighlighted.emit(target_id)
	selected_targets.clear()

func _update_selection_display():
	"""Update the selection UI"""
	if not selection_label or not instruction_label:
		return
	
	print("MultiTargetHandler: Updating UI - %d/%d selected" % [selected_targets.size(), max_targets])
	
	# Update count
	selection_label.text = "%d / %d targets selected" % [selected_targets.size(), max_targets]
	
	# Update instructions based on current state
	var can_confirm = selected_targets.size() >= min_targets
	
	if selected_targets.size() == 0:
		instruction_label.text = "Click units to select targets"
		instruction_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	elif can_confirm:
		instruction_label.text = "Press ENTER to confirm | ESC to clear | Click to add/remove"
		instruction_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2))  # Green
	else:
		var need_more = min_targets - selected_targets.size()
		instruction_label.text = "Select %d more target(s)" % need_more
		instruction_label.add_theme_color_override("font_color", Color(1.0, 1.0, 0.2))  # Yellow
func handle_tile_hover(tile_pos: Vector2i) -> void:
	"""Handle tile hover - show damage preview"""
	_add_damage_range_preview_on_hover(tile_pos)
func _flash_insufficient_targets():
	"""Flash UI when trying to confirm without enough targets"""
	if not selection_label:
		return
	
	var original_color = selection_label.get_theme_color("font_color")
	selection_label.add_theme_color_override("font_color", Color.RED)
	
	# Flash effect
	await get_tree().create_timer(0.3).timeout
	
	if selection_label:  # Check if still valid
		selection_label.add_theme_color_override("font_color", original_color)

func confirm_selection():
	"""Confirm current selection and execute"""
	if selected_targets.is_empty():
		print("MultiTargetHandler: No targets to confirm")
		return
	
	if selected_targets.size() < min_targets:
		print("MultiTargetHandler: Need at least %d targets" % [min_targets])
		return
	
	print("MultiTargetHandler: Confirming selection: %s" % [selected_targets])
	
	# Emit signal for tracking
	coordinator.multi_target_confirmed.emit(selected_targets)
	
	# Execute ability
	coordinator.execute_ability_with_targets(selected_targets)

func cleanup():
	"""Clean up multi-target state and UI"""
	_clear_all_damage_previews()  # ADD THIS LINE
	_cleanup_ui()
	super.cleanup()
	max_targets = 0
	min_targets = 1
	
func _cleanup_ui():
	"""Remove the selection UI and canvas layer"""
	# Clear references first
	selection_label = null
	instruction_label = null
	
	# Remove UI elements
	if selection_ui:
		selection_ui.queue_free()
		selection_ui = null
	
	# Remove canvas layer if we created one
	if ui_layer:
		ui_layer.queue_free()
		ui_layer = null
	
	print("MultiTargetHandler: UI cleaned up")
# ============================================================================
# DAMAGE PREVIEW SYSTEM
# ============================================================================
func _add_damage_range_preview_on_hover(tile_pos: Vector2i) -> void:
	"""Show damage range when hovering over valid targets"""
	if not tile_manager:
		return
	
	# Check if there's a unit at this tile
	var unit_at_tile = tile_manager.get_unit_at_tile(tile_pos)
	if unit_at_tile.is_empty():
		_clear_all_damage_previews()
		return
	
	# Only show preview for valid targets
	if not valid_targets.has(unit_at_tile):
		_clear_all_damage_previews()
		return
	
	# Show preview for this single unit
	_show_damage_previews_for_units([unit_at_tile])

func _clear_damage_range_previews() -> void:
	"""Clear all damage previews"""
	_clear_all_damage_previews()
