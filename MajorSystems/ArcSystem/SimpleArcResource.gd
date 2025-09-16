# ============================================================================
# SIMPLE ARC RESOURCE - Inspector Friendly
# ============================================================================
# Focused on story progression with inspector editing
@tool
extends Resource
class_name SimpleArcResource

# ============================================================================
# BASIC ARC INFO
# ============================================================================
@export_group("Arc Info")
@export var arc_id: String = ""
@export var arc_name: String = ""
@export var description: String = ""

# ============================================================================
# UNLOCKING & PROGRESSION
# ============================================================================
@export_group("Unlocking")
@export var is_starter_arc: bool = false  # Available from game start
@export var required_completed_arcs: Array[String] = []  # Arc IDs that must be completed first
@export var unlock_message: String = ""  # Message shown when unlocked

# ============================================================================
# STORY STEPS - Simple array
# ============================================================================
@export_group("Story Steps")
@export var steps: Array[SimpleStepResource] = []

# ============================================================================
# OPTIONAL REWARDS
# ============================================================================
@export_group("Completion Rewards")
@export var reward_units: Array[String] = []  # Units unlocked on completion
@export var unlocks_arcs: Array[String] = []  # Arc IDs this unlocks

# ============================================================================
# DISPLAY INFO - For UI/Hub
# ============================================================================
@export_group("Display")
@export var display_color: Color = Color.WHITE
@export var estimated_battles: int = 1
@export var difficulty_stars: int = 1  # 1-5 stars

# ============================================================================
# VALIDATION - Simple
# ============================================================================
func is_valid() -> bool:
	"""Simple validation"""
	return not arc_id.is_empty() and not arc_name.is_empty() and not steps.is_empty()

func get_step_count() -> int:
	"""Get total step count"""
	return steps.size()

func get_battle_count() -> int:
	"""Count battle steps"""
	var count = 0
	for step in steps:
		if step and step.step_type == "battle":
			count += 1
	return count

# ============================================================================
# HELPER FOR ARC SYSTEM
# ============================================================================
func can_unlock(completed_arc_ids: Array[String]) -> bool:
	"""Check if this arc can be unlocked"""
	if is_starter_arc:
		return true
	
	for required_id in required_completed_arcs:
		if not required_id in completed_arc_ids:
			return false
	
	return true

func get_summary() -> String:
	"""Get arc summary for display"""
	var battles = get_battle_count()
	var total = get_step_count()
	return "%s (%d steps, %d battles)" % [arc_name, total, battles]
