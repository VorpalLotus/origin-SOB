# ============================================================================
# SIMPLE ARC MANAGER - Just Resource Management
# ============================================================================
# @role         Arc Resource Manager
# @purpose      Load arcs, check availability, handle simple progression
# @game_type    Strategy/VN with choice unlocking
# @complexity   Minimal - no complex orchestration
#the way it works is a scene loader for segments of the story, it plays a set events in a conological order (with some skips) then at end gose back to the main story map
#each arc compleation can only happen once and each one advances the story.

extends Node

# ============================================================================
# CONFIGURATION
# ============================================================================
@export_group("Arc Resources")
@export var arc_resources: Array[SimpleArcResource] = []

# ============================================================================
# RUNTIME STATE
# ============================================================================
var arcs: Dictionary = {}  # arc_id -> SimpleArcResource
var global_game_state: Node = null

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	print("📚 ArcManager: Loading arc resources...")
	global_game_state = get_node_or_null("/root/GlobalGameState")
	_load_arcs()
	print("✅ ArcManager: Ready with %d arcs" % arcs.size())

func _load_arcs():
	"""Load arc resources - simple resource management"""
	arcs.clear()
	
	for arc_resource in arc_resources:
		if arc_resource and not arc_resource.arc_id.is_empty():
			arcs[arc_resource.arc_id] = arc_resource
			print("📋 Loaded arc: %s" % arc_resource.arc_name)

# ============================================================================
# ARC AVAILABILITY - Simple Logic
# ============================================================================
func get_available_arcs() -> Array[String]:
	"""Get arcs that can be started right now"""
	if not global_game_state:
		return []
	
	var available: Array[String] = []
	var completed_arcs = global_game_state.get_completed_arcs()
	var choice_progress = global_game_state.get_choice_progress()
	
	for arc_id in arcs.keys():
		# Skip if already completed
		if global_game_state.is_arc_completed(arc_id):
			continue
		
		var arc = arcs[arc_id]
		
		# Check if can unlock based on prerequisites
		if arc.can_unlock(completed_arcs):
			# Special case: finale arcs need choice unlocks
			if arc_id.ends_with("_finale"):
				var choice_type = arc_id.replace("_finale", "")
				if choice_progress.get(choice_type, {}).get("unlocked", false):
					available.append(arc_id)
			else:
				available.append(arc_id)
	
	return available

func is_arc_available(arc_id: String) -> bool:
	"""Check if specific arc is available"""
	return arc_id in get_available_arcs()

func get_arc_info(arc_id: String) -> Dictionary:
	"""Get arc info for UI display"""
	if not arcs.has(arc_id):
		return {}
	
	var arc = arcs[arc_id]
	var is_completed = global_game_state.is_arc_completed(arc_id) if global_game_state else false
	var is_available = is_arc_available(arc_id)
	
	return {
		"id": arc.arc_id,
		"name": arc.arc_name,
		"description": arc.description,
		"is_available": is_available,
		"is_completed": is_completed,
		"steps": arc.get_step_count(),
		"battles": arc.get_battle_count(),
		"difficulty": arc.difficulty_stars,
		"color": arc.display_color,
		"is_finale": arc_id.ends_with("_finale")
	}

# ============================================================================
# ARC EXECUTION - Simplified
# ============================================================================
func start_arc(arc_id: String) -> bool:
	"""Start an arc - simple approach"""
	if not arcs.has(arc_id) or not is_arc_available(arc_id):
		print("❌ Cannot start arc: %s" % arc_id)
		return false
	
	if not global_game_state:
		print("❌ No GlobalGameState reference")
		return false
	
	var arc = arcs[arc_id]
	print("🚀 Starting arc: %s" % arc.arc_name)
	
	# Set as current arc in global state
	global_game_state.set_current_arc(arc_id, 0, "arc_manager")
	global_game_state.set_story_flag("arc_started_" + arc_id, true, "arc_manager")
	
	# Emit for UI/other systems
	EventBus.arc_started.emit(arc_id)
	
	# Handle first step (simple approach)
	_handle_first_step(arc)
	return true

func _handle_first_step(arc: SimpleArcResource):
	"""Handle the first step of an arc - simplified"""
	if arc.steps.is_empty():
		# Arc with no steps - complete immediately
		complete_current_arc()
		return
	
	var first_step = arc.steps[0]
	var step_data = first_step.get_step_data()
	
	print("🎬 First step: %s [%s]" % [step_data.get("id", "unknown"), step_data.get("type", "unknown")])
	
	# Simple step handling - just emit event and let other systems handle it
	EventBus.arc_step_started.emit(arc.arc_id, 0, step_data)

func advance_current_arc() -> bool:
	"""Advance current arc to next step"""
	if not global_game_state:
		return false
	
	var current_arc_id = global_game_state.get_current_arc_id()
	if current_arc_id.is_empty() or not arcs.has(current_arc_id):
		return false
	
	var arc = arcs[current_arc_id]
	var current_step = global_game_state.get_current_step_index()
	
	print("✅ Step %d completed" % (current_step + 1))
	
	# Advance in global state
	global_game_state.advance_arc_step("arc_manager")
	
	# Check if arc is complete
	var new_step = global_game_state.get_current_step_index()
	if new_step >= arc.steps.size():
		complete_current_arc()
		return true
	
	# Handle next step
	var next_step = arc.steps[new_step]
	var step_data = next_step.get_step_data()
	
	print("🎬 Next step: %s [%s]" % [step_data.get("id", "unknown"), step_data.get("type", "unknown")])
	EventBus.arc_step_started.emit(current_arc_id, new_step, step_data)
	
	return true

func complete_current_arc() -> bool:
	"""Complete the current arc"""
	if not global_game_state:
		return false
	
	var current_arc_id = global_game_state.get_current_arc_id()
	if current_arc_id.is_empty() or not arcs.has(current_arc_id):
		return false
	
	var arc = arcs[current_arc_id]
	print("🏆 Arc completed: %s" % arc.arc_name)
	
	# Mark as completed in global state
	global_game_state.complete_arc(current_arc_id, "arc_manager")
	
	# Give rewards
	_give_arc_rewards(arc)
	
	# Clear current arc
	global_game_state.set_current_arc("", 0, "arc_manager")
	
	return true

func _give_arc_rewards(arc: SimpleArcResource):
	"""Give rewards for completing arc"""
	# Recruit reward units
	if not arc.reward_units.is_empty():
		print("🎁 Arc rewards: %s" % str(arc.reward_units))
		
		# Set story flags for rewards
		for unit_id in arc.reward_units:
			global_game_state.set_story_flag("reward_unit_" + unit_id, true, "arc_completion")
		
		# Let army manager handle the actual recruitment
		EventBus.units_rewarded.emit(arc.reward_units, arc.arc_id)

# ============================================================================
# CHOICE INTEGRATION - Simple
# ============================================================================
func check_arc_availability():
	"""Check if new arcs are available (called by GlobalGameState)"""
	var available_now = get_available_arcs()
	
	# Check for newly available arcs
	for arc_id in available_now:
		var was_unlocked = global_game_state.get_story_flag("arc_unlocked_" + arc_id, false)
		if not was_unlocked:
			var arc = arcs[arc_id]
			print("🔓 New arc available: %s" % arc.arc_name)
			global_game_state.set_story_flag("arc_unlocked_" + arc_id, true, "arc_manager")
			EventBus.arc_unlocked.emit(arc_id)

# ============================================================================
# CURRENT ARC INFO
# ============================================================================
func get_current_arc_info() -> Dictionary:
	"""Get info about currently active arc"""
	if not global_game_state:
		return {}
	
	var current_arc_id = global_game_state.get_current_arc_id()
	if current_arc_id.is_empty() or not arcs.has(current_arc_id):
		return {}
	
	var arc = arcs[current_arc_id]
	var current_step = global_game_state.get_current_step_index()
	
	var step_info = {}
	if current_step < arc.steps.size():
		var step = arc.steps[current_step]
		step_info = step.get_step_data()
	
	return {
		"arc_id": current_arc_id,
		"arc_name": arc.arc_name,
		"current_step": current_step + 1,
		"total_steps": arc.steps.size(),
		"progress": float(current_step) / float(arc.steps.size()) if arc.steps.size() > 0 else 1.0,
		"current_step_info": step_info
	}

# ============================================================================
# FINALE ARC INFO - Simple
# ============================================================================
func get_finale_arcs_status() -> Dictionary:
	"""Get status of all finale arcs for UI"""
	if not global_game_state:
		return {}
	
	var finale_status = {}
	var choice_progress = global_game_state.get_choice_progress()
	
	for arc_id in arcs.keys():
		if arc_id.ends_with("_finale"):
			var choice_type = arc_id.replace("_finale", "")
			var arc = arcs[arc_id]
			
			finale_status[choice_type] = {
				"arc_name": arc.arc_name,
				"arc_id": arc_id,
				"choice_progress": choice_progress.get(choice_type, {}),
				"is_unlocked": is_arc_available(arc_id),
				"is_completed": global_game_state.is_arc_completed(arc_id)
			}
	
	return finale_status

# ============================================================================
# EVENT HANDLERS - Simple
# ============================================================================
func _ready_connect_events():
	"""Connect to simple events"""
	# Battle completion
	if EventBus.has_signal("battle_completed"):
		EventBus.battle_completed.connect(_on_step_completed)
	
	# Story events completion  
	if EventBus.has_signal("dialogue_completed"):
		EventBus.dialogue_completed.connect(_on_step_completed)
	
	if EventBus.has_signal("cutscene_completed"):
		EventBus.cutscene_completed.connect(_on_step_completed)

func _on_step_completed(event_data = null):
	"""Handle any step completion - simple approach"""
	# Just advance the current arc, regardless of what completed
	if global_game_state and not global_game_state.get_current_arc_id().is_empty():
		advance_current_arc()

# ============================================================================
# UTILITY & DEBUG - Minimal
# ============================================================================
func get_arc_summary() -> Dictionary:
	"""Get simple arc summary"""
	return {
		"total_arcs": arcs.size(),
		"available_arcs": get_available_arcs().size(),
		"completed_arcs": global_game_state.get_completed_arcs().size() if global_game_state else 0,
		"current_arc": get_current_arc_info()
	}

func debug_arcs():
	"""Simple debug output"""
	print("=== ARC MANAGER DEBUG ===")
	print("Total arcs: %d" % arcs.size())
	
	if global_game_state:
		print("Available arcs: %s" % str(get_available_arcs()))
		print("Completed arcs: %s" % str(global_game_state.get_completed_arcs()))
		
		var current = get_current_arc_info()
		if not current.is_empty():
			print("Current arc: %s (step %d/%d)" % [current.arc_name, current.current_step, current.total_steps])
		else:
			print("Current arc: None")
	else:
		print("❌ No GlobalGameState connection")
	
	print("========================")

# ============================================================================
# SIMPLE API
# ============================================================================
# These are the only methods other systems should call:

# get_available_arcs() -> Array[String]  
# get_arc_info(arc_id: String) -> Dictionary
# start_arc(arc_id: String) -> bool
# advance_current_arc() -> bool (called by systems when step completes)
# get_current_arc_info() -> Dictionary
# get_finale_arcs_status() -> Dictionary
