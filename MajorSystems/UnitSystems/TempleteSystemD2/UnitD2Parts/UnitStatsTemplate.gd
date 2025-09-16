extends Resource
class_name UnitStatsTemplate
# Pure template data only - no runtime values

@export var base_stats: Dictionary = {
	"hp": 3, 
	"power": 1, 
	"defense": 1, 
	"magica": 1,
	"intellect": 1, 
	"ego": 1, 
	"speed": 1, 
	"luck": 1,
	"movement": 3,
}

@export var growth_rates: Dictionary = {
	"hp": 0.5, 
	"power": 0.3, 
	"defense": 0.3, 
	"magica": 0.3,
	"intellect": 0.3, 
	"ego": 0.3, 
	"speed": 0.3, 
	"luck": 0.1,
	"movement": 0,
}

# === VISION & DETECTION (for future) ===
@export var base_vision_range: int = 3
@export var base_detection_range: int = 2
