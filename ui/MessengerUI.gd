# ============================================================================
# MESSENGER UI - Simple Arc Selection Interface (onready version)
# ============================================================================
extends Control
class_name MessengerUI

# ============================================================================
# SIGNALS
# ============================================================================
signal arc_selected(arc_resource: SimpleArcResource)
signal messenger_closed()

# ============================================================================
# SETTINGS (tunable in Inspector)
# ============================================================================
@export_group("Display Settings")
@export var auto_hide_on_arc_select: bool = true
@export var show_arc_difficulty: bool = true
@export var show_battle_count: bool = true

@export_group("Styling")
@export var description_font_size: int = 10
@export var info_font_size: int = 10
@export var description_color: Color = Color.LIGHT_GRAY
@export var info_color: Color = Color.YELLOW
@export var no_arcs_color: Color = Color.GRAY

# ============================================================================
# UI REFERENCES - onready (owned by this scene)
# Adjust the node paths to match your scene tree.
# ============================================================================
@onready var background_panel: Panel            = $Background
@onready var character_portrait: TextureRect    = $Background/MainVBox/Header/Portrait
@onready var character_name_label: Label        = $Background/MainVBox/Header/CharacterInfo/CharacterName
@onready var close_button: Button               = $Background/MainVBox/Header/CloseButton
@onready var greeting_label: Label              = $Background/MainVBox/GreetingLabel
@onready var options_container: VBoxContainer   = $Background/MainVBox/OptionsScroll/OptionsContainer

# Optional nodes – safe lookups (won't error if missing)
@onready var options_scroll: ScrollContainer    = get_node_or_null("Body/OptionsScroll")
@onready var header_container: Control          = get_node_or_null("Header")

# ============================================================================
# RUNTIME STATE
# ============================================================================
var current_messenger: MessengerArea2D
var available_arcs: Array[SimpleArcResource] = []

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	visible = false
	_validate_components()
	_setup_connections()
	set_process_input(true)

func _validate_components():
	var missing := []
	if character_name_label == null: missing.append("character_name_label ($\"Header/CharacterName\")")
	if greeting_label == null:       missing.append("greeting_label ($\"Body/Greeting\")")
	if options_container == null:    missing.append("options_container ($\"Body/Options\")")
	if close_button == null:         missing.append("close_button ($\"Footer/CloseButton\")")
	if not missing.is_empty():
		print("⚠️ MessengerUI: Missing required components: %s" % str(missing))
		print("   Check the node paths or rename nodes to match.")

func _setup_connections():
	if close_button:
		if close_button.pressed.is_connected(_on_close_pressed):
			close_button.pressed.disconnect(_on_close_pressed)
		close_button.pressed.connect(_on_close_pressed)
	else:
		print("⚠️ MessengerUI: close_button not found")

func _input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		_on_close_pressed()

# ============================================================================
# PUBLIC API
# ============================================================================
func show_messenger_dialogue(messenger: MessengerArea2D):
	if not _check_required_components():
		return

	current_messenger = messenger
	available_arcs = messenger.get_available_arcs()

	_update_character_display(messenger)

	_clear_options()
	_create_arc_options()

	visible = true
	print("🎮 MessengerUI: Showing dialogue for %s with %d arcs" % [messenger.character_name, available_arcs.size()])

func hide_messenger_dialogue():
	visible = false
	current_messenger = null
	available_arcs.clear()
	_clear_options()

# ============================================================================
# INTERNAL METHODS
# ============================================================================
func _check_required_components() -> bool:
	if character_name_label == null or greeting_label == null or options_container == null:
		print("⚠️ MessengerUI: Cannot show dialogue - missing required components!")
		return false
	return true

func _update_character_display(messenger: MessengerArea2D):
	if character_name_label:
		character_name_label.text = messenger.character_name
	if greeting_label:
		greeting_label.text = messenger.greeting_text
	if character_portrait:
		if messenger.character_portrait:
			character_portrait.texture = messenger.character_portrait
			character_portrait.visible = true
		else:
			character_portrait.visible = false

# ============================================================================
# OPTIONS MANAGEMENT
# ============================================================================
func _clear_options():
	if options_container:
		for child in options_container.get_children():
			child.queue_free()

func _create_arc_options():
	if options_container == null:
		print("⚠️ MessengerUI: options_container not found")
		return

	if available_arcs.is_empty():
		_create_no_arcs_message()
		return

	for i in available_arcs.size():
		var arc := available_arcs[i]
		var option_button := _create_arc_option_button(arc, i)
		options_container.add_child(option_button)

func _create_no_arcs_message():
	var no_options := Label.new()
	no_options.text = "No arcs available at this time."
	no_options.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	no_options.modulate = no_arcs_color
	options_container.add_child(no_options)

func _create_arc_option_button(arc: SimpleArcResource, index: int) -> Control:
	var option_container := VBoxContainer.new()

	var button := Button.new()
	button.text = arc.arc_name
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT  # Godot 4
	button.pressed.connect(func(): _on_arc_selected(arc))
	option_container.add_child(button)

	if arc.description and arc.description.length() > 0:
		var desc_label := _create_description_label(arc.description)
		option_container.add_child(desc_label)

	if show_arc_difficulty or show_battle_count:
		var info_label := _create_info_label(arc)
		option_container.add_child(info_label)

	return option_container

func _create_description_label(description: String) -> Label:
	var desc_label := Label.new()
	desc_label.text = description
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.modulate = description_color
	desc_label.add_theme_font_size_override("font_size", description_font_size)
	return desc_label

func _create_info_label(arc: SimpleArcResource) -> Label:
	var info_parts := []
	if show_arc_difficulty:
		info_parts.append("★".repeat(arc.difficulty_stars))
	if show_battle_count:
		info_parts.append("%d battles" % arc.estimated_battles)

	var info_label := Label.new()
	info_label.text = " | ".join(info_parts)
	info_label.modulate = info_color
	info_label.add_theme_font_size_override("font_size", info_font_size)
	return info_label

# ============================================================================
# EVENT HANDLERS
# ============================================================================
func _on_arc_selected(arc: SimpleArcResource):
	print("🎮 MessengerUI: Arc selected: %s" % arc.arc_name)
	arc_selected.emit(arc)
	if auto_hide_on_arc_select:
		hide_messenger_dialogue()

func _on_close_pressed():
	print("🎮 MessengerUI: Closing messenger dialogue")
	messenger_closed.emit()
	hide_messenger_dialogue()

# ============================================================================
# CONVENIENCE
# ============================================================================
func is_showing() -> bool:
	return visible

func get_current_messenger_id() -> String:
	return current_messenger.messenger_id if current_messenger else ""

func refresh_display():
	if current_messenger and visible:
		show_messenger_dialogue(current_messenger)
