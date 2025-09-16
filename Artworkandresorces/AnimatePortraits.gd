extends Resource
class_name UnitPortraitResource

@export var default_static: Texture2D  # For fallback
@export var sprite_frames: SpriteFrames = null  # For AnimatedSprite2D
@export var emote_map: Dictionary = {} # {"happy": "happy", "sad": "sad", ...}  (animation names)

# Optional: Custom portrait node for special units
#@export var custom_portrait_scene: PackedScene
