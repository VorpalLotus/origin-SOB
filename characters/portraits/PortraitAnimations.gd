# ===================================================================
# SIMPLE PORTRAIT EMOTION CONTROLLER - Finalized Pattern
# ===================================================================
extends AnimatedSprite2D
class_name PortraitEmotion

@export var unit_id: String = ""

func _ready():
	_connect_to_emote_signal()
	if sprite_frames and sprite_frames.has_animation("idle"):
		play("idle")

func _connect_to_emote_signal():
	if EventBus.has_signal("emote"):
		EventBus.emote.connect(_on_emote)

func _on_emote(target_unit_id: String, emotion: String):
	if target_unit_id != unit_id:
		return  # Ignore emotes for other characters
	play_emotion(emotion)

func play_emotion(emotion: String):
	if sprite_frames and sprite_frames.has_animation(emotion):
		play(emotion)
		print("🎭 %s: %s" % [unit_id, emotion])
	elif sprite_frames and sprite_frames.has_animation("idle"):
		play("idle")
