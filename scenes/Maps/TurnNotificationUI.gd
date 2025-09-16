extends PopupPanel
class_name TurnNotificationUI

@export var notification_label: Label

@export_group("Timing")
@export var fade_in_duration: float = 0.3
@export var fade_out_duration: float = 0.4  # kept for manual hide, if ever used

@export_group("Styling")
@export var effects_color: Color = Color.CYAN
@export var player_color: Color = Color.GREEN
@export var enemy_color: Color = Color.RED
@export var turn_start_color: Color = Color.YELLOW
@export var turn_end_color: Color = Color.ORANGE

@export_group("Positioning")
@export var popup_size: Vector2 = Vector2(300, 80)
@export var screen_position: Vector2 = Vector2(0.5, 0.3)

var turn_manager
var current_tween: Tween
var is_showing: bool = false
var current_notification_type: String = ""

func _ready():
	_setup_popup()
	_create_label_if_needed()
	_connect_to_turn_manager()
	if has_signal("popup_hide"):
		popup_hide.connect(_on_popup_hide)

func _setup_popup():
	size = popup_size
	visible = false

func _create_label_if_needed():
	if not notification_label:
		notification_label = Label.new()
		add_child(notification_label)
		notification_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		notification_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		notification_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		notification_label.add_theme_font_size_override("font_size", 24)
		notification_label.add_theme_color_override("font_color", Color.WHITE)
	# start transparent; we’ll fade in only on first show
	_set_alpha(notification_label, 0.0)

func _connect_to_turn_manager():
	await get_tree().process_frame
	turn_manager = get_tree().get_first_node_in_group("turn_manager")
	if not turn_manager:
		push_warning("TurnNotificationUI: No TurnManager found in 'turn_manager' group")
		return

	_connect_signal_safe("turn_started", "_on_turn_started")
	_connect_signal_safe("effects_phase_started", "_on_effects_phase_started")
	_connect_signal_safe("player_turn_started", "_on_player_turn_started")
	_connect_signal_safe("enemy_turn_started", "_on_enemy_turn_started")
	_connect_signal_safe("turn_ended", "_on_turn_ended")

func _connect_signal_safe(signal_name: String, method_name: String):
	if turn_manager.has_signal(signal_name):
		var callable = Callable(self, method_name)
		if not turn_manager.is_connected(signal_name, callable):
			turn_manager.connect(signal_name, callable)

func _calculate_popup_position() -> Vector2:
	var screen_size = get_viewport().get_visible_rect().size
	return Vector2(
		screen_size.x * screen_position.x - popup_size.x * 0.5,
		screen_size.y * screen_position.y - popup_size.y * 0.5
	)

# ============================================================================
# CORE SHOW/REPLACE (event-based only)
# ============================================================================

func _show_or_replace(text: String, color: Color, notification_type: String):
	current_notification_type = notification_type

	# Update label immediately to reflect current game state
	if notification_label:
		notification_label.text = text
		_set_tint(notification_label, color)

	position = _calculate_popup_position()

	if not is_showing:
		# First time: popup and fade in
		popup()
		_fade_in_label()
		is_showing = true
	else:
		# Already visible: just ensure alpha is fully visible; no hide between phases
		_set_alpha(notification_label, 1.0)
		if not visible:
			popup()

# ============================================================================
# TURN MANAGER HANDLERS (each phase sets current state)
# ============================================================================

func _on_turn_started(turn_number: int):
	_show_or_replace("Turn %d" % turn_number, turn_start_color, "turn_start")

func _on_effects_phase_started():
	_show_or_replace("Processing Effects...", effects_color, "effects_phase")

func _on_player_turn_started():
	_show_or_replace("Your Turn", player_color, "player_turn")

func _on_enemy_turn_started():
	_show_or_replace("Enemy Turn", enemy_color, "enemy_turn")

func _on_turn_ended(turn_number: int):
	_show_or_replace("Turn %d Complete" % turn_number, turn_end_color, "turn_end")

# ============================================================================
# FADE HELPERS
# ============================================================================

func _fade_in_label():
	if current_tween:
		current_tween.kill()
	current_tween = create_tween().set_parallel(true)
	current_tween.tween_method(
		func(a): _set_alpha(notification_label, a),
		0.0, 1.0, fade_in_duration
	)

# Optional: manual fade-out/hide API (not used by phase flow)
func _fade_out_and_hide():
	if current_tween:
		current_tween.kill()
	current_tween = create_tween().set_parallel(true)
	current_tween.tween_method(
		func(a): _set_alpha(notification_label, a),
		1.0, 0.0, fade_out_duration
	)
	current_tween.tween_callback(_hide_complete).set_delay(fade_out_duration)

func _hide_complete():
	hide()
	is_showing = false
	current_notification_type = ""
	_set_alpha(notification_label, 0.0)

# ============================================================================
# PUBLIC API
# ============================================================================

# For legacy/timed usage, map to event-based behavior (always-on)
func show_notification(text: String, color: Color, _duration: float = 0.0):
	_show_or_replace(text, color, "custom")

func hide_current_notification():
	# Manual hide if you ever want to clear it
	_fade_out_and_hide()

func is_notification_showing() -> bool:
	return is_showing

func get_current_notification_type() -> String:
	return current_notification_type

func set_popup_position(screen_pos: Vector2):
	screen_position = screen_pos

func set_popup_size(new_size: Vector2):
	popup_size = new_size
	size = new_size

func _on_popup_hide():
	is_showing = false
	current_notification_type = ""
	if current_tween:
		current_tween.kill()
	current_tween = null
	_set_alpha(notification_label, 0.0)

# ============================================================================
# Helpers: version-proof alpha & tint for CanvasItem (Control/Label)
# ============================================================================
func _set_alpha(node: CanvasItem, a: float) -> void:
	if not node:
		return
	if node.has_method("set_self_modulate"):
		var c: Color = node.self_modulate
		c.a = clamp(a, 0.0, 1.0)
		node.self_modulate = c
	else:
		var c2: Color = node.modulate
		c2.a = clamp(a, 0.0, 1.0)
		node.modulate = c2

func _set_tint(node: CanvasItem, color: Color) -> void:
	if not node:
		return
	if node.has_method("set_self_modulate"):
		node.self_modulate = color
	else:
		node.modulate = color
