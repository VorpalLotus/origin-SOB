extends Popup
class_name CharmCancelPopup

# =============================================================================
# INSPECTOR SETTINGS
# =============================================================================
@export var charm_menu: CharmSelectionMenu
@export var unit_action_menu: UnitActionMenu
@export var display_duration: float = 2.5
@export var fade_in_duration: float = 0.3
@export var fade_out_duration: float = 0.5

@export_group("Visual Style")
@export var background_color: Color = Color(0.1, 0.1, 0.1, 0.9)
@export var border_color: Color = Color(0.8, 0.4, 0.4, 1.0)
@export var text_color: Color = Color.WHITE

# =============================================================================
# COMPONENTS
# =============================================================================
@onready var background_panel: Panel
@onready var message_label: Label

# =============================================================================
# STATE
# =============================================================================
var current_tween: Tween

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready() -> void:
	_setup_ui()
	_apply_styling()
	

func _setup_ui() -> void:
	# Background panel
	background_panel = Panel.new()
	add_child(background_panel)
	
	# Message label
	message_label = Label.new()
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	background_panel.add_child(message_label)
	
	# Set popup size
	size = Vector2(200, 60)

func _apply_styling() -> void:
	# Create StyleBox for background
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = background_color
	style_box.border_width_left = 2
	style_box.border_width_right = 2
	style_box.border_width_top = 2
	style_box.border_width_bottom = 2
	style_box.border_color = border_color
	style_box.corner_radius_top_left = 6
	style_box.corner_radius_top_right = 6
	style_box.corner_radius_bottom_left = 6
	style_box.corner_radius_bottom_right = 6
	style_box.content_margin_left = 12
	style_box.content_margin_right = 12
	style_box.content_margin_top = 8
	style_box.content_margin_bottom = 8
	
	background_panel.add_theme_stylebox_override("panel", style_box)
	background_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	message_label.add_theme_color_override("font_color", text_color)

# =============================================================================
# PUBLIC API
# =============================================================================
func show_cancellation(reason: String, context: Dictionary = {}) -> void:
	var message = _get_message_for_reason(reason, context)
	_show_message(message)

# =============================================================================
# MESSAGE GENERATION
# =============================================================================
func _get_message_for_reason(reason: String, context: Dictionary) -> String:
	match reason:
		"missing_charm_data", "missing_dependencies":
			return "❌ System Error"
			
		"no_valid_targets":
			return "🎯 No Valid Targets"
			
		"no_hearts":
			return "💔 No Hearts Remaining"
			
		"insufficient_hearts":
			var needed = context.get("hearts_needed", 0)
			return "💔 Need %d More Hearts" % needed
			
		"invalid_target":
			return "🚫 Invalid Target"
			
		"user_choice":
			return "↩ canceled"
			
		"programmatic_close":
			return "🔄 Menu Closed"
			
		"menu_hidden":
			return "👆 Menu Dismissed"
			
		_:
			return "❓ Action canceled"

# =============================================================================
# DISPLAY LOGIC
# =============================================================================
func _show_message(message: String) -> void:
	message_label.text = message
	
	# Kill any existing tween
	if current_tween:
		current_tween.kill()
	
	# Show popup centered
	popup_centered()
	
	# Animate

	current_tween = create_tween()
	current_tween.tween_property(self, "modulate:a", 1.0, fade_in_duration)
	current_tween.tween_delay(display_duration)
	current_tween.tween_property(self, "modulate:a", 0.0, fade_out_duration)
	current_tween.tween_callback(func(): hide())

# =============================================================================
# INTEGRATION HELPERS
# =============================================================================
func connect_to_charm_menu(menu: CharmSelectionMenu) -> void:
	if menu and menu.has_signal("menu_canceled"):
		menu.menu_canceled.connect(show_cancellation)

func connect_to_unit_menu(menu: UnitActionMenu) -> void:
	if menu and menu.has_signal("charm_action_canceled"):
		menu.charm_action_canceled.connect(show_cancellation)
