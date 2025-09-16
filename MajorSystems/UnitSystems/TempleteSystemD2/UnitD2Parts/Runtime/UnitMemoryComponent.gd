# =============================================================================
# 🗣️ UNIT MEMORY COMPONENT - Story & Quest Flag Tracking (Repurposed)
# =============================================================================

class_name UnitMemoryComponent
extends RefCounted

var unit_id: String = ""

# =============================================================================
# DIALOG AVAILABILITY FLAGS
# =============================================================================
var personal_mission_available: bool = false
var sicon_awakening_available: bool = false
var romance_dialog_unlocked: bool = false
var backstory_revealed: bool = false
var special_event_seen: bool = false
#==============================================================================
#units current state
#==============================================================================
var is_alive: bool = true 
var is_destroyed: bool = false
var is_story_unit: bool = false 
# =============================================================================
# STORY PROGRESSION FLAGS
# =============================================================================
var story_flags: Dictionary = {}  # Custom story flags: flag_name -> bool
var dialog_seen: Dictionary = {}  # dialog_id -> bool (to prevent repeats)
var choices_made: Dictionary = {}  # choice_id -> selected_option

# =============================================================================
# RELATIONSHIP MILESTONES
# =============================================================================
var first_conversation: bool = false
var friendship_established: bool = false
var rivalry_established: bool = false
var romance_started: bool = false
var personal_quest_completed: bool = false

# =============================================================================
# KILL/ACHIEVEMENT TRACKING
# =============================================================================
var total_kills: int = 0
var boss_kills: Array[String] = []  # List of boss IDs killed
var special_achievements: Array[String] = []  # Achievement IDs unlocked

# =============================================================================
# CORE FUNCTIONALITY
# =============================================================================

func set_story_flag(flag_name: String, value: bool = true) -> void:
	"""Set a custom story flag"""
	story_flags[flag_name] = value

func get_story_flag(flag_name: String) -> bool:
	"""Get a custom story flag"""
	return story_flags.get(flag_name, false)

func mark_dialog_seen(dialog_id: String) -> void:
	"""Mark a dialog as seen"""
	dialog_seen[dialog_id] = true

func has_seen_dialog(dialog_id: String) -> bool:
	"""Check if dialog was already seen"""
	return dialog_seen.get(dialog_id, false)

func record_choice(choice_id: String, selected_option: String) -> void:
	"""Record a dialog choice made"""
	choices_made[choice_id] = selected_option

func get_choice(choice_id: String) -> String:
	"""Get what choice was made for a specific choice ID"""
	return choices_made.get(choice_id, "")

func add_kill() -> void:
	"""Add a kill to the counter"""
	total_kills += 1

func add_boss_kill(boss_id: String) -> void:
	"""Record killing a specific boss"""
	if not boss_kills.has(boss_id):
		boss_kills.append(boss_id)
		total_kills += 1

func unlock_achievement(achievement_id: String) -> void:
	"""Unlock a special achievement"""
	if not special_achievements.has(achievement_id):
		special_achievements.append(achievement_id)

# =============================================================================
# DIALOG AVAILABILITY CHECKS
# =============================================================================

func can_start_personal_mission() -> bool:
	"""Check if personal mission dialog is available"""
	return personal_mission_available and not personal_quest_completed

func can_trigger_sicon_awakening() -> bool:
	"""Check if sicon awakening is available"""
	return sicon_awakening_available and not get_story_flag("sicon_awakened")

func can_start_romance() -> bool:
	"""Check if romance dialog can start"""
	return romance_dialog_unlocked and friendship_established and not romance_started

func get_available_dialogs() -> Array[String]:
	"""Get list of currently available dialog options"""
	var available: Array[String] = []
	
	if not first_conversation:
		available.append("first_meeting")
	
	if can_start_personal_mission():
		available.append("personal_mission")
	
	if can_trigger_sicon_awakening():
		available.append("sicon_awakening")
	
	if can_start_romance():
		available.append("romance_start")
	
	if backstory_revealed and not has_seen_dialog("backstory_deep"):
		available.append("backstory_deep")
	
	# Add custom story dialogs based on flags
	for flag_name in story_flags:
		if story_flags[flag_name] and not has_seen_dialog("story_" + flag_name):
			available.append("story_" + flag_name)
	
	return available

# =============================================================================
# PROGRESSION HELPERS
# =============================================================================

func complete_first_conversation() -> void:
	"""Mark first conversation as complete"""
	first_conversation = true
	mark_dialog_seen("first_meeting")

func establish_friendship() -> void:
	"""Mark friendship as established"""
	friendship_established = true
	romance_dialog_unlocked = true  # Friendship unlocks romance potential

func establish_rivalry() -> void:
	"""Mark rivalry as established"""
	rivalry_established = true

func start_romance() -> void:
	"""Begin romance storyline"""
	romance_started = true
	mark_dialog_seen("romance_start")

func complete_personal_quest() -> void:
	"""Mark personal quest as completed"""
	personal_quest_completed = true
	set_story_flag("personal_quest_done")

# =============================================================================
# UNLOCK CONDITIONS (called by external systems)
# =============================================================================

func check_unlock_conditions() -> void:
	"""Check and update unlock conditions based on current state"""
	
	# Personal mission unlocks after friendship + some kills
	if friendship_established and total_kills >= 5:
		personal_mission_available = true
	
	# Sicon awakening unlocks based on story progression
	if get_story_flag("chapter_3_complete") and total_kills >= 10:
		sicon_awakening_available = true
	
	# Backstory unlocks after personal mission available
	if personal_mission_available and not backstory_revealed:
		backstory_revealed = true

# =============================================================================
# DEBUG & UTILITY
# =============================================================================

func get_dialog_summary() -> Dictionary:
	"""Get summary of dialog state for debugging"""
	return {
		"available_dialogs": get_available_dialogs(),
		"story_flags_set": story_flags.keys().size(),
		"dialogs_seen": dialog_seen.keys().size(),
		"choices_made": choices_made.keys().size(),
		"total_kills": total_kills,
		"boss_kills": boss_kills.size(),
		"achievements": special_achievements.size(),
		"relationship_status": {
			"friendship": friendship_established,
			"rivalry": rivalry_established,
			"romance": romance_started
		}
	}
