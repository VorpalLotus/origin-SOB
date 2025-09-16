# ============================================================================
# STREAMLINED GLOBAL GAME STATE - Strategy/VN Game
# ============================================================================
# @role         Master Game State Authority
# @purpose      Story flags, choice accumulation, arc completion tracking
# @singleton    true (autoloaded)
# @scope        Master authority for persistent game state
# @game_type    Strategy with Visual Novel elements

extends Node

# ============================================================================
# CORE PERSISTENT STATE - We Own This
# ============================================================================
var story_flags: Dictionary = {}
var player_choices: Dictionary = {
	"sicon_points": 0,
	"cult_points": 0,
	"neutral_points": 3  # Default starting neutral
}
var completed_arcs: Array[String] = []
var completed_battles: Array[String] = []  # Just track completion, not results

# ============================================================================
# BASIC GAME STATE
# ============================================================================
var current_scene: String = ""
var game_mode: String = "campaign"

# ============================================================================
# CHOICE SYSTEM CONFIGURATION
# ============================================================================
@export_group("Choice Thresholds")
@export var sicon_threshold: int = 3
@export var cult_threshold: int = 3
@export var neutral_threshold: int = 5

# ============================================================================
# SYSTEM REFERENCES - For delegation to strategy game systems
# ============================================================================
var army_manager: Node = null
var arc_manager: Node = null

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("🌍 GlobalGameState: Initializing streamlined state system...")
	await get_tree().process_frame
	_connect_systems()
	_connect_events()
	_load_game_data()
	print("✅ GlobalGameState: Ready - Choice tracking + Arc completion")

func _connect_systems():
	"""Connect to other game systems"""
	army_manager = get_node_or_null("/root/ArmyManager")
	arc_manager = get_node_or_null("/root/ArcManager")
	
	if army_manager:
		print("🔗 Connected to ArmyManager")
	if arc_manager:
		print("🔗 Connected to ArcManager")

func _connect_events():
	"""Connect to essential events only"""
	# Scene transitions
	if EventBus.has_signal("scene_transition"):
		EventBus.scene_transition.connect(_on_scene_transition)
	
	# Battle completion (just completion, not results)
	if EventBus.has_signal("battle_completed"):
		EventBus.battle_completed.connect(_on_battle_completed)
	
	# Arc completion
	if EventBus.has_signal("arc_completed"):
		EventBus.arc_completed.connect(_on_arc_completed)

# ============================================================================
# STORY FLAGS - MASTER AUTHORITY
# ============================================================================
func set_story_flag(flag_name: String, value: Variant, source: String = "manual") -> bool:
	"""Set story flag - WE ARE THE AUTHORITY"""
	if flag_name.is_empty():
		push_warning("Empty story flag name!")
		return false
	
	var old_value = story_flags.get(flag_name, null)
	if old_value != value:
		story_flags[flag_name] = value
		print("🏳️ Story flag: %s = %s (from: %s)" % [flag_name, str(value), source])
		
		# Emit for UI updates and other systems
		EventBus.story_flag_changed.emit(flag_name, value)
		
		# Auto-save on important changes
		_save_game_data()
		return true
	
	return false

func get_story_flag(flag_name: String, default_value: Variant = null) -> Variant:
	"""Get story flag value"""
	return story_flags.get(flag_name, default_value)

func has_story_flag(flag_name: String) -> bool:
	"""Check if story flag exists"""
	return story_flags.has(flag_name)

func clear_story_flag(flag_name: String) -> bool:
	"""Remove a story flag"""
	if story_flags.has(flag_name):
		story_flags.erase(flag_name)
		print("🗑️ Story flag cleared: %s" % flag_name)
		EventBus.story_flag_changed.emit(flag_name, null)
		_save_game_data()
		return true
	return false

# ============================================================================
# CHOICE TRACKING - Accumulation System
# ============================================================================

func record_choice(choice_type: String, points: int = 1, source: String = "dialogue") -> bool:
	"""Record accumulated choice points"""
	var choice_key = choice_type.to_lower() + "_points"
	
	if not player_choices.has(choice_key):
		push_warning("Unknown choice type: %s" % choice_type)
		return false
	
	player_choices[choice_key] += points
	var total = player_choices[choice_key]
	
	print("📊 Choice: %s (+%d) = %d total [%s]" % [choice_type, points, total, source])
	
	# Set corresponding story flag for easy checking
	set_story_flag("choice_" + choice_type.to_lower() + "_total", total, "choice_system")
	
	# Check if we've reached any thresholds
	_check_choice_unlocks(choice_type, total)
	
	# Emit for UI updates
	EventBus.choice_recorded.emit(choice_type, points, total)
	return true

func _check_choice_unlocks(choice_type: String, new_total: int):
	"""Check if choice total unlocks new content"""
	var threshold = _get_choice_threshold(choice_type)
	
	if new_total >= threshold and not get_story_flag("choice_" + choice_type.to_lower() + "_unlocked", false):
		set_story_flag("choice_" + choice_type.to_lower() + "_unlocked", true, "threshold_reached")
		print("🔓 Choice threshold reached: %s (%d/%d)" % [choice_type, new_total, threshold])
		
		# Notify arc manager that new arcs might be available
		if arc_manager and arc_manager.has_method("check_arc_availability"):
			arc_manager.check_arc_availability()

func _get_choice_threshold(choice_type: String) -> int:
	"""Get threshold for choice type"""
	match choice_type.to_lower():
		"sicon": return sicon_threshold
		"cult": return cult_threshold  
		"neutral": return neutral_threshold
		_: return 999  # Unknown choice types need very high threshold

func get_choice_progress() -> Dictionary:
	"""Get current choice progress for UI"""
	return {
		"sicon": {
			"points": player_choices.sicon_points,
			"threshold": sicon_threshold,
			"unlocked": player_choices.sicon_points >= sicon_threshold
		},
		"cult": {
			"points": player_choices.cult_points,
			"threshold": cult_threshold,
			"unlocked": player_choices.cult_points >= cult_threshold
		},
		"neutral": {
			"points": player_choices.neutral_points,
			"threshold": neutral_threshold,
			"unlocked": player_choices.neutral_points >= neutral_threshold
		}
	}

func get_dominant_choice() -> String:
	"""Get choice type with most points"""
	var max_points = 0
	var dominant = "neutral"  # Default
	
	for choice_type in ["sicon", "cult", "neutral"]:
		var points = player_choices.get(choice_type + "_points", 0)
		if points > max_points:
			max_points = points
			dominant = choice_type
	
	return dominant

# ============================================================================
# ARC COMPLETION - Simple System
# ============================================================================
func complete_arc(arc_id: String, source: String = "arc_manager") -> bool:
	"""Mark arc as completed - simple completion tracking"""
	if arc_id in completed_arcs:
		return false  # Already completed
	
	completed_arcs.append(arc_id)
	set_story_flag("arc_completed_" + arc_id, true, source)
	
	print("🏆 Arc completed: %s [%s]" % [arc_id, source])
	EventBus.arc_completed.emit(arc_id)
	return true

func is_arc_completed(arc_id: String) -> bool:
	"""Check if arc is completed"""
	return arc_id in completed_arcs

func get_completed_arcs() -> Array[String]:
	"""Get list of completed arc IDs"""
	return completed_arcs.duplicate()

func get_completion_count() -> int:
	"""Get number of completed arcs"""
	return completed_arcs.size()

# ============================================================================
# BATTLE COMPLETION - Simple Tracking
# ============================================================================
func complete_battle(battle_id: String, source: String = "battle_system") -> bool:
	"""Mark battle as completed - just completion, no results"""
	if battle_id in completed_battles:
		return false  # Already completed
	
	completed_battles.append(battle_id)
	set_story_flag("battle_completed_" + battle_id, true, source)
	
	print("⚔️ Battle completed: %s [%s]" % [battle_id, source])
	EventBus.battle_completed_simple.emit(battle_id)
	return true

func is_battle_completed(battle_id: String) -> bool:
	"""Check if battle is completed"""
	return battle_id in completed_battles

func get_completed_battles() -> Array[String]:
	"""Get list of completed battle IDs"""
	return completed_battles.duplicate()

# ============================================================================
# DELEGATION TO STRATEGY GAME SYSTEMS
# ============================================================================
# Army/Unit queries - delegate to ArmyManager
func is_unit_recruited(unit_id: String) -> bool: #this is redundent they would not be in the army manager at all if they are not recrruted 
	return army_manager.is_recruited(unit_id) if army_manager else false

func get_recruited_units() -> Array[String]:#also redundent army manager is owner of recruted units only
	return army_manager.get_recruited_units() if army_manager else []

func get_army_size() -> int:
	return army_manager.get_army_size() if army_manager else 0

# Arc queries - delegate to ArcManager  
func get_available_arcs() -> Array[String]:
	return arc_manager.get_available_arcs() if arc_manager else []

func is_arc_available(arc_id: String) -> bool:
	return arc_manager.is_arc_available(arc_id) if arc_manager else false

func get_arc_info(arc_id: String) -> Dictionary:
	return arc_manager.get_arc_info(arc_id) if arc_manager else {}

# ============================================================================
# SCENE MANAGEMENT - Basic
# ============================================================================
func _on_scene_transition(to_scene: String, reason: String = ""):
	"""Handle scene transitions"""
	var from_scene = current_scene
	current_scene = to_scene
	
	print("🚪 Scene: %s → %s" % [from_scene, to_scene])
	set_story_flag("current_scene", to_scene, "scene_transition")
	
	# Update game mode based on scene
	_update_game_mode(to_scene)

func _update_game_mode(scene: String):
	"""Update game mode from scene"""
	var new_mode = "campaign"  # Default
	
	if scene.contains("battle"):
		new_mode = "battle"
	elif scene.contains("dialogue"):
		new_mode = "dialogue"
	elif scene.contains("hub"):
		new_mode = "hub"
	
	if new_mode != game_mode:
		game_mode = new_mode

# ============================================================================
# EVENT HANDLERS
# ============================================================================
func _on_battle_completed(battle_id: String, victory: bool = true, data: Dictionary = {}):
	"""Handle battle completion - we only care about completion"""
	complete_battle(battle_id, "battle_system")

func _on_arc_completed(arc_id: String):
	"""Handle arc completion from external systems"""
	complete_arc(arc_id, "external_system")

# ============================================================================
# SAVE/LOAD - Master Authority
# ============================================================================
func get_save_data() -> Dictionary:
	"""Get all persistent data for saving"""
	return {
		"version": "2.0",
		"timestamp": Time.get_unix_time_from_system(),
		
		# Core persistent data
		"story_flags": story_flags,
		"player_choices": player_choices,
		"completed_arcs": completed_arcs,
		"completed_battles": completed_battles,
		
		# Current state
		"current_scene": current_scene,
		"game_mode": game_mode,
		
		# Summary stats for debugging
		"stats": {
			"flags_count": story_flags.size(),
			"arcs_completed": completed_arcs.size(),
			"battles_completed": completed_battles.size(),
			"dominant_choice": get_dominant_choice()
		}
	}

func load_save_data(data: Dictionary) -> bool:
	"""Load all persistent data"""
	if not data:
		print("❌ GlobalGameState: No save data provided")
		return false
	
	# Load core data
	story_flags = data.get("story_flags", {})
	player_choices = data.get("player_choices", {
		"sicon_points": 0,
		"cult_points": 0,
		"neutral_points": 3
	})
	completed_arcs = data.get("completed_arcs", [])
	completed_battles = data.get("completed_battles", [])
	
	# Load current state
	current_scene = data.get("current_scene", "")
	game_mode = data.get("game_mode", "campaign")
	
	var stats = data.get("stats", {})
	print("📥 GlobalGameState loaded: %d flags, %d arcs, %d battles" % [
		story_flags.size(),
		completed_arcs.size(), 
		completed_battles.size()
	])
	
	# Notify other systems that data has loaded
	EventBus.game_state_loaded.emit()
	return true

func _save_game_data():
	"""Auto-save game data to file"""
	var save_data = get_save_data()
	var file_path = "user://game_state.json"
	
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data, "\t"))
		file.close()

func _load_game_data():
	"""Auto-load game data from file"""
	var file_path = "user://game_state.json"
	
	if not FileAccess.file_exists(file_path):
		print("📂 No save file found, starting fresh")
		return
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		return
	
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	if json.parse(json_string) == OK:
		load_save_data(json.data)

# ============================================================================
# UTILITY & DEBUG
# ============================================================================
func get_game_summary() -> Dictionary:
	"""Get summary of current game state"""
	return {
		"scene": current_scene,
		"mode": game_mode,
		"choices": get_choice_progress(),
		"arcs_completed": completed_arcs.size(),
		"battles_completed": completed_battles.size(),
		"flags_set": story_flags.size(),
		"dominant_path": get_dominant_choice()
	}

func debug_state():
	"""Print current state for debugging"""
	print("=== GLOBAL GAME STATE DEBUG ===")
	print("Scene: %s | Mode: %s" % [current_scene, game_mode])
	print("Choices: Sicon=%d, Cult=%d, Neutral=%d" % [
		player_choices.sicon_points,
		player_choices.cult_points, 
		player_choices.neutral_points
	])
	print("Completed: %d arcs, %d battles" % [completed_arcs.size(), completed_battles.size()])
	print("Story flags: %d total" % story_flags.size())
	print("Dominant path: %s" % get_dominant_choice())
	print("===============================")

# Quick access functions for common checks
func can_access_sicon_content() -> bool:
	return player_choices.sicon_points >= sicon_threshold

func can_access_cult_content() -> bool:
	return player_choices.cult_points >= cult_threshold

func can_access_neutral_content() -> bool:
	return player_choices.neutral_points >= neutral_threshold
