extends Control
class_name DialogueUI

# === EXTERNAL / TUNABLE ===
@export_group("Fallbacks")
@export var default_sprite_frames: SpriteFrames

@export_group("UI Layer Settings")
@export var overlay_background_color: Color = Color(0, 0, 0, 0.5)
@export var animate_transitions: bool = true
@export var transition_duration: float = 0.3

# === INTERNAL CHILD NODES (guaranteed) ===
@onready var overlay_background: ColorRect      = $overlay_background
@onready var dialogue_panel: Panel              = $overlay_background/DialoguePanel
@onready var character_name_label: Label        = $overlay_background/DialoguePanel/DialogueContent/CharacterInfo/CharacterDetails/Character_name_label
@onready var character_portrait: AnimatedSprite2D = $overlay_background/DialoguePanel/DialogueContent/CharacterInfo/character_portait
@onready var dialogue_text: RichTextLabel       = $overlay_background/DialoguePanel/DialogueContent/DialogueText
@onready var options_container: VBoxContainer   = $overlay_background/DialoguePanel/DialogueContent/OptionsContainer
@onready var close_button: Button               = $overlay_background/DialoguePanel/DialogueContent/VBoxContainer/close_button

var option_buttons: Array[Button] = []
var is_showing := false

func _ready():
	_setup_overlay()
	_setup_connections()
	hide_immediately()

func _setup_overlay():
	# Use Godot 4 preset constants
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if overlay_background:
		overlay_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay_background.color = overlay_background_color
		overlay_background.mouse_filter = Control.MOUSE_FILTER_STOP

func _setup_connections():
	if close_button:
		close_button.pressed.connect(_on_close_pressed)


# === SHOW / HIDE ===
func show_dialogue_overlay(character_info: Dictionary, dialogue_content: String, options: Array):
	_set_character_display(character_info)
	_set_dialogue_content(dialogue_content)
	_create_option_buttons(options)
	_show_overlay()

func _show_overlay():
	is_showing = true
	visible = true
	move_to_front()
	if animate_transitions:
		modulate = Color.TRANSPARENT
		var tween = create_tween()
		tween.tween_property(self, "modulate", Color.WHITE, transition_duration)

func hide_overlay():
	if animate_transitions:
		var tween = create_tween()
		tween.tween_property(self, "modulate", Color.TRANSPARENT, transition_duration)
		tween.tween_callback(hide_immediately)
	else:
		hide_immediately()

func hide_immediately():
	visible = false
	is_showing = false
	_clear_options()

# === CHARACTER DISPLAY ===
func _set_character_display(character_info: Dictionary):
	var character_name = character_info.get("Character name", "Unknown")
	var portrait_resource = character_info.get("portrait_resource", null)
	var emotion = character_info.get("emotion", "neutral")

	if character_name_label:
		character_name_label.text = character_name

	if character_portrait:
		if portrait_resource:
			_set_portrait(portrait_resource, emotion)
		else:
			_set_fallback_portrait()

func _set_portrait(portrait_resource, emotion: String):
	if portrait_resource is SpriteFrames:
		character_portrait.sprite_frames = portrait_resource
		character_portrait.visible = true
		if portrait_resource.has_animation(emotion):
			character_portrait.play(emotion)
		elif portrait_resource.get_animation_names().size() > 0:
			character_portrait.play(portrait_resource.get_animation_names()[0])
	else:
		_set_fallback_portrait()

func _set_fallback_portrait():
	if default_sprite_frames:
		character_portrait.sprite_frames = default_sprite_frames
		character_portrait.visible = true
		if default_sprite_frames.has_animation("neutral"):
			character_portrait.play("neutral")
		elif default_sprite_frames.get_animation_names().size() > 0:
			character_portrait.play(default_sprite_frames.get_animation_names()[0])
	else:
		character_portrait.visible = false

func set_emotion(emotion: String):
	if character_portrait and character_portrait.sprite_frames and character_portrait.sprite_frames.has_animation(emotion):
		character_portrait.play(emotion)

# === DIALOGUE CONTENT ===
func _set_dialogue_content(content: String):
	if dialogue_text:
		dialogue_text.text = content

func update_dialogue_text(new_text: String):
	_set_dialogue_content(new_text)

# === OPTIONS ===
signal option_selected(option_data: Dictionary, index: int)
signal dialogue_closed()

func _create_option_buttons(options: Array):
	_clear_options()
	if options.is_empty():
		if close_button:
			close_button.text = "Continue"
			close_button.visible = true
		return

	for i in options.size():
		var option = options[i]
		var button = _create_single_button(option, i)
		options_container.add_child(button)
		option_buttons.append(button)

	if close_button:
		close_button.text = "End Conversation"
		close_button.visible = true

func _create_single_button(option_data: Dictionary, index: int) -> Button:
	var button := Button.new()
	button.text = option_data.get("text", "Option %d" % (index + 1))
	# Fixed: Use proper Godot 4 alignment enum
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(400, 40)

	match String(option_data.get("type", "")):
		"unlock":
			button.modulate = Color.GOLD
		"relationship":
			button.modulate = Color.LIGHT_GREEN
		"backstory":
			button.modulate = Color.LIGHT_PINK

	button.pressed.connect(_on_option_selected.bind(option_data, index))
	return button

func _clear_options():
	for b in option_buttons:
		if is_instance_valid(b):
			b.queue_free()
	option_buttons.clear()

func _on_option_selected(option_data: Dictionary, index: int):
	option_selected.emit(option_data, index)

func _on_close_pressed():
	dialogue_closed.emit()

# === PUBLIC API ===
func is_dialogue_visible() -> bool:
	return is_showing

func force_close():
	hide_immediately()
