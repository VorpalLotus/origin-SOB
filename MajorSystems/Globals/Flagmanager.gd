## ============================================================================
## GLOBAL FLAGS MANAGER - Enhanced System-Style Centralized Flag Management legacy and also completety unnessary 
## ============================================================================
#extends Node
#class_name GlobalFlagsManager
## Autoload: GlobalFlagsManager
#
## === SYSTEM: GlobalFlagsManager.gd ===
## @role         Centralized Game State Flag Authority
## @purpose      Manages categorized flags for progression, romance, battles, and system state
## @singleton    true
## @depends_on   None (independent system)
## @emits        flag_changed, flag_changed_detailed, story_milestone_reached
## @never_mods   save files directly, UI elements, battle state, unit stats
## @testable     true
## @lazy_init    false
## @only_does:
##   - Store and manage categorized flags (global, story, romance, battle, system)
##   - Track progression milestones and trigger events
##   - Provide flag query APIs for other systems
##   - Handle bulk flag operations for save/load
##   - Manage character romance progression tracking
##   - Validate flag conditions and dependencies
## @never_does:
##   - Handle save/load file operations directly
##   - Modify UI elements or visual state
##   - Control battle flow or unit statistics
##   - Manage scene transitions or gameplay mechanics
##   - Handle input events or user interactions
#
## ============================================================================
## CENTRALIZED FLAG MANAGEMENT SYSTEM
##
## This system ONLY handles:
## - Categorized flag storage and retrieval
## - Flag change tracking and event emission
## - Milestone detection and progression logic
## - Bulk flag operations for persistence
## - Conditional flag queries and validation
##
## This system NEVER:
## - Directly manipulates save files or persistence
## - Controls UI updates or visual elements
## - Manages battle state or unit progression
## - Handles scene loading or gameplay flow
## - Makes strategic or combat decisions
## ============================================================================
#
## === Flag Categories ===
#var global_flags: Dictionary = {}      # World state, progression, etc.
#var story_flags: Dictionary = {}       # Story progression, choices made
#var romance_flags: Dictionary = {}     # Romance progression for each character
#var battle_flags: Dictionary = {}      # Battle achievements, unlocks
#var system_flags: Dictionary = {}      # Settings, tutorials shown, etc.
#
## === Signals ===
#signal flag_changed(category: String, flag_name: String, old_value, new_value)
#signal flag_changed_detailed(category: String, flag_name: String, old_value, new_value, source: String)
#signal story_milestone_reached(milestone: String)
#
## === Milestone Configuration (Data-Driven) ===
#var milestone_map = {
	#"first_battle_won": "combat_tutorial_complete",
	#"met_lynea": "first_character_met", 
	#"prologue_completed": "prologue_complete",
	#"tutorial_completed": "ready_for_battle",
	#"current_chapter": {2: "chapter_2_unlocked", 3: "chapter_3_unlocked"}
#}
#
## === Initialization ===
#func _ready():
	#print("🏁 GlobalFlagsManager initialized")
	#setup_default_flags()
#
#func setup_default_flags():
	#"""Setup default flag values for new games"""
	## Global progression flags
	#set_global_flag("game_started", true)
	#set_global_flag("prologue_completed", false)
	#set_global_flag("current_chapter", 1)
	#set_global_flag("battles_won", 0)
	#set_global_flag("total_game_time", 0.0)
	#
	## Story progression flags
	#set_story_flag("met_lynea", false)
	#set_story_flag("first_battle_won", false)
	#set_story_flag("tutorial_completed", false)
	#
	## System flags
	#set_system_flag("first_launch", true)
	#set_system_flag("tutorial_shown", false)
	#set_system_flag("intro_cutscene_played", false)
#
## === GLOBAL FLAGS (World State, Progression) ===
#func set_global_flag(flag_name: String, value, source := "system") -> void:
	#var old_value = global_flags.get(flag_name)
	#global_flags[flag_name] = value
	#flag_changed.emit("global", flag_name, old_value, value)
	#flag_changed_detailed.emit("global", flag_name, old_value, value, source)
	#print("🌍 Global Flag: %s = %s (source: %s)" % [flag_name, value, source])
#
#func get_global_flag(flag_name: String, default_value = false):
	#return global_flags.get(flag_name, default_value)
#
#func has_global_flag(flag_name: String) -> bool:
	#return global_flags.has(flag_name)
#
#func increment_global_flag(flag_name: String, amount = 1, source := "system"):
	#var current = get_global_flag(flag_name, 0)
	#set_global_flag(flag_name, current + amount, source)
#
## === STORY FLAGS (Narrative Progression) ===
#func set_story_flag(flag_name: String, value, source := "system") -> void:
	#var old_value = story_flags.get(flag_name)
	#story_flags[flag_name] = value
	#flag_changed.emit("story", flag_name, old_value, value)
	#flag_changed_detailed.emit("story", flag_name, old_value, value, source)
	#
	## Check for story milestones (data-driven)
	#check_story_milestones(flag_name, value)
	#print("📖 Story Flag: %s = %s (source: %s)" % [flag_name, value, source])
#
#func get_story_flag(flag_name: String, default_value = false):
	#return story_flags.get(flag_name, default_value)
#
#func has_story_flag(flag_name: String) -> bool:
	#return story_flags.has(flag_name)
#
#func check_story_milestones(flag_name: String, value):
	#"""Data-driven milestone checking"""
	## Simple boolean milestones
	#if milestone_map.has(flag_name) and value == true:
		#var milestone = milestone_map[flag_name]
		#if milestone is String:
			#story_milestone_reached.emit(milestone)
	#
	## Value-based milestones (like chapter progression)
	#if milestone_map.has(flag_name) and milestone_map[flag_name] is Dictionary:
		#var value_map = milestone_map[flag_name]
		#if value_map.has(value):
			#story_milestone_reached.emit(value_map[value])
#
## === ROMANCE FLAGS (Character Relationships) ===
#func set_romance_flag(character_id: String, flag_name: String, value, source := "system") -> void:
	#var full_flag = "%s_%s" % [character_id, flag_name]
	#var old_value = romance_flags.get(full_flag)
	#romance_flags[full_flag] = value
	#flag_changed.emit("romance", full_flag, old_value, value)
	#flag_changed_detailed.emit("romance", full_flag, old_value, value, source)
	#print("💕 Romance Flag: %s = %s (source: %s)" % [full_flag, value, source])
#
#func get_romance_flag(character_id: String, flag_name: String, default_value = false):
	#var full_flag = "%s_%s" % [character_id, flag_name]
	#return romance_flags.get(full_flag, default_value)
#
#func set_romance_level(character_id: String, level: int, source := "system"):
	#set_romance_flag(character_id, "romance_level", level, source)
#
#func get_romance_level(character_id: String) -> int:
	#return get_romance_flag(character_id, "romance_level", 0)
#
#func increment_romance(character_id: String, amount: int = 1, source := "system"):
	#var current_level = get_romance_level(character_id)
	#set_romance_level(character_id, current_level + amount, source)
#
## === BATTLE FLAGS (Combat Achievements) ===
#func set_battle_flag(flag_name: String, value, source := "system") -> void:
	#var old_value = battle_flags.get(flag_name)
	#battle_flags[flag_name] = value
	#flag_changed.emit("battle", flag_name, old_value, value)
	#flag_changed_detailed.emit("battle", flag_name, old_value, value, source)
	#print("⚔️ Battle Flag: %s = %s (source: %s)" % [flag_name, value, source])
#
#func get_battle_flag(flag_name: String, default_value = false):
	#return battle_flags.get(flag_name, default_value)
#
#func record_battle_victory(battle_id: String, source := "battle_system"):
	#set_battle_flag("battle_%s_won" % battle_id, true, source)
	#increment_global_flag("battles_won", 1, source)
#
#func record_perfect_victory(battle_id: String, source := "battle_system"):
	#set_battle_flag("battle_%s_perfect" % battle_id, true, source)
#
## === SYSTEM FLAGS (Settings, UI State) ===
#func set_system_flag(flag_name: String, value, source := "system") -> void:
	#var old_value = system_flags.get(flag_name)
	#system_flags[flag_name] = value
	#flag_changed.emit("system", flag_name, old_value, value)
	#flag_changed_detailed.emit("system", flag_name, old_value, value, source)
#
#func get_system_flag(flag_name: String, default_value = false):
	#return system_flags.get(flag_name, default_value)
#
#func mark_tutorial_shown(tutorial_name: String, source := "tutorial_system"):
	#set_system_flag("tutorial_%s_shown" % tutorial_name, true, source)
#
#func has_seen_tutorial(tutorial_name: String) -> bool:
	#return get_system_flag("tutorial_%s_shown" % tutorial_name, false)
#
## === BULK OPERATIONS ===
#func get_all_flags() -> Dictionary:
	#"""Get all flags for saving"""
	#return {
		#"global_flags": global_flags,
		#"story_flags": story_flags,
		#"romance_flags": romance_flags,
		#"battle_flags": battle_flags,
		#"system_flags": system_flags
	#}
#
#func set_all_flags(flags_data: Dictionary) -> void:
	#"""Restore all flags from save data with null safety"""
	#if flags_data.has("global_flags") and typeof(flags_data.global_flags) == TYPE_DICTIONARY:
		#global_flags = flags_data.global_flags.duplicate()
	#if flags_data.has("story_flags") and typeof(flags_data.story_flags) == TYPE_DICTIONARY:
		#story_flags = flags_data.story_flags.duplicate()
	#if flags_data.has("romance_flags") and typeof(flags_data.romance_flags) == TYPE_DICTIONARY:
		#romance_flags = flags_data.romance_flags.duplicate()
	#if flags_data.has("battle_flags") and typeof(flags_data.battle_flags) == TYPE_DICTIONARY:
		#battle_flags = flags_data.battle_flags.duplicate()
	#if flags_data.has("system_flags") and typeof(flags_data.system_flags) == TYPE_DICTIONARY:
		#system_flags = flags_data.system_flags.duplicate()
	#
	#print("✅ Restored all flag categories with null safety")
#
#func save_to_dict() -> Dictionary:
	#"""Modular save method for external tools or partial saves"""
	#return {
		#"global": global_flags.duplicate(),
		#"story": story_flags.duplicate(),
		#"romance": romance_flags.duplicate(),
		#"battle": battle_flags.duplicate(),
		#"system": system_flags.duplicate()
	#}
#
#func load_from_dict(data: Dictionary) -> void:
	#"""Modular load method with type safety"""
	#for key in data:
		#if typeof(data[key]) != TYPE_DICTIONARY:
			#print("⚠️ Skipping invalid flag category: %s (not a dictionary)" % key)
			#continue
			#
		#match key:
			#"global": global_flags = data[key].duplicate()
			#"story": story_flags = data[key].duplicate()
			#"romance": romance_flags = data[key].duplicate()
			#"battle": battle_flags = data[key].duplicate()
			#"system": system_flags = data[key].duplicate()
			#_: print("⚠️ Unknown flag category: %s" % key)
	#
	#print("✅ Loaded flags from modular format")
#
#func clear_all_flags():
	#"""Clear all flags (for new game)"""
	#global_flags.clear()
	#story_flags.clear()
	#romance_flags.clear()
	#battle_flags.clear()
	#system_flags.clear()
	#setup_default_flags()
	#print("🧹 All flags cleared and reset to defaults")
#
## === CATEGORY-SPECIFIC RESET FUNCTIONS ===
#func clear_global_flags():
	#"""Clear only global flags"""
	#global_flags.clear()
	#print("🧹 Global flags cleared")
#
#func clear_story_flags():
	#"""Clear only story flags"""
	#story_flags.clear()
	#print("🧹 Story flags cleared")
#
#func clear_romance_flags():
	#"""Clear only romance flags"""
	#romance_flags.clear()
	#print("🧹 Romance flags cleared")
#
#func clear_battle_flags():
	#"""Clear only battle flags"""
	#battle_flags.clear()
	#print("🧹 Battle flags cleared")
#
#func clear_system_flags():
	#"""Clear only system flags"""
	#system_flags.clear()
	#print("🧹 System flags cleared")
#
#func reset_character_romance(character_id: String):
	#"""Reset romance flags for a specific character"""
	#var keys_to_remove = []
	#for key in romance_flags.keys():
		#if key.begins_with(character_id + "_"):
			#keys_to_remove.append(key)
	#
	#for key in keys_to_remove:
		#romance_flags.erase(key)
	#
	#print("🧹 Romance flags cleared for %s" % character_id)
#
## === QUERY HELPERS ===
#func is_chapter_unlocked(chapter_number: int) -> bool:
	#return get_global_flag("current_chapter", 1) >= chapter_number
#
#func can_romance_character(character_id: String) -> bool:
	## Check if character is met and not locked out
	#var met = get_story_flag("met_%s" % character_id, false)
	#var locked_out = get_romance_flag(character_id, "locked_out", false)
	#return met and not locked_out
#
#func get_character_romance_status(character_id: String) -> String:
	#var level = get_romance_level(character_id)
	#match level:
		#0: return "stranger"
		#1, 2: return "acquaintance"
		#3, 4: return "friend"
		#5, 6: return "interested"
		#7, 8: return "romantic"
		#_: return "soulmate"
#
## === MILESTONE CONFIGURATION HELPERS ===
#func add_milestone(flag_name: String, milestone_name: String):
	#"""Add a new milestone mapping at runtime"""
	#milestone_map[flag_name] = milestone_name
#
#func add_value_milestone(flag_name: String, value, milestone_name: String):
	#"""Add a value-based milestone (like chapter unlocks)"""
	#if not milestone_map.has(flag_name):
		#milestone_map[flag_name] = {}
	#elif not milestone_map[flag_name] is Dictionary:
		## Convert existing string milestone to dictionary
		#var old_milestone = milestone_map[flag_name]
		#milestone_map[flag_name] = {true: old_milestone}
	#
	#milestone_map[flag_name][value] = milestone_name
#
#func remove_milestone(flag_name: String):
	#"""Remove a milestone mapping"""
	#milestone_map.erase(flag_name)
#
## === ADVANCED DEBUGGING ===
#func debug_flag_history():
	#"""Connect to detailed signal for audit trail"""
	#if not flag_changed_detailed.is_connected(_on_flag_changed_detailed):
		#flag_changed_detailed.connect(_on_flag_changed_detailed)
#
#func _on_flag_changed_detailed(category: String, flag_name: String, old_value, new_value, source: String):
	#"""Audit trail for flag changes"""
	#print("🕵️ FLAG AUDIT: [%s] %s: %s → %s (source: %s)" % [category, flag_name, old_value, new_value, source])
#
#func check_conditions(conditions: Array[Dictionary]) -> bool:
	#"""Check if all conditions are met. Format: [{flag: "name", value: true, category: "story"}]"""
	#for condition in conditions:
		#var category = condition.get("category", "global")
		#var flag_name = condition.get("flag", "")
		#var required_value = condition.get("value", true)
		#
		#var actual_value = false
		#match category:
			#"global": actual_value = get_global_flag(flag_name)
			#"story": actual_value = get_story_flag(flag_name)
			#"battle": actual_value = get_battle_flag(flag_name)
			#"system": actual_value = get_system_flag(flag_name)
			#"romance":
				#var parts = flag_name.split("_", false, 1)
				#if parts.size() >= 2:
					#actual_value = get_romance_flag(parts[0], parts[1])
		#
		#if actual_value != required_value:
			#return false
	#
	#return true
#
## === DEBUG HELPERS ===
#func debug_all_flags():
	#print("=== ALL FLAGS DEBUG ===")
	#print("Global flags (%d):" % global_flags.size())
	#for flag in global_flags:
		#print("  %s: %s" % [flag, global_flags[flag]])
	#
	#print("Story flags (%d):" % story_flags.size())
	#for flag in story_flags:
		#print("  %s: %s" % [flag, story_flags[flag]])
	#
	#print("Romance flags (%d):" % romance_flags.size())
	#for flag in romance_flags:
		#print("  %s: %s" % [flag, romance_flags[flag]])
	#
	#print("Battle flags (%d):" % battle_flags.size())
	#for flag in battle_flags:
		#print("  %s: %s" % [flag, battle_flags[flag]])
	#
	#print("System flags (%d):" % system_flags.size())
	#for flag in system_flags:
		#print("  %s: %s" % [flag, system_flags[flag]])
	#print("========================")
#
#func debug_character_romance(character_id: String):
	#print("=== ROMANCE DEBUG: %s ===" % character_id)
	#print("Romance level: %d (%s)" % [get_romance_level(character_id), get_character_romance_status(character_id)])
	#print("Can romance: %s" % can_romance_character(character_id))
	#print("Met character: %s" % get_story_flag("met_%s" % character_id))
	#print("Locked out: %s" % get_romance_flag(character_id, "locked_out"))
	#print("==========================")
#
## ============================================================================
## PROPER USAGE EXAMPLES (for documentation)
## ============================================================================
#"""
#✅ CORRECT USAGE:
#
## Flag management (by story systems, battle systems)
#GlobalFlagsManager.set_story_flag("met_lynea", true, "dialogue_system")
#GlobalFlagsManager.increment_global_flag("battles_won", 1, "victory_system")
#GlobalFlagsManager.record_battle_victory("forest_ambush", "battle_manager")
#
## Flag queries (by conditional systems, UI)
#var can_proceed = GlobalFlagsManager.get_story_flag("tutorial_completed")
#var romance_level = GlobalFlagsManager.get_romance_level("lynea")
#var chapter_unlocked = GlobalFlagsManager.is_chapter_unlocked(3)
#
## Bulk operations (by save/load systems)
#var save_data = GlobalFlagsManager.get_all_flags()
#GlobalFlagsManager.set_all_flags(loaded_data)
#
## Conditional checking (by quest systems, dialogue)
#var conditions = [
	#{"flag": "met_lynea", "value": true, "category": "story"},
	#{"flag": "current_chapter", "value": 2, "category": "global"}
#]
#var requirements_met = GlobalFlagsManager.check_conditions(conditions)
#
## Event handling (by other systems)
#GlobalFlagsManager.flag_changed.connect(_on_flag_changed)
#GlobalFlagsManager.story_milestone_reached.connect(_on_milestone_reached)
#
#❌ INCORRECT USAGE:
#
## DON'T handle save/load files directly in GlobalFlagsManager
#GlobalFlagsManager.save_to_file()            # → Use SaveSystem
#GlobalFlagsManager.load_from_file()          # → Use SaveSystem
#
## DON'T control UI or visuals
#GlobalFlagsManager.update_progress_bar()     # → Use UIManager
#GlobalFlagsManager.show_romance_scene()      # → Use SceneManager
#
## DON'T handle gameplay mechanics
#GlobalFlagsManager.spawn_unit()              # → Use UnitSpawner
#GlobalFlagsManager.start_battle()            # → Use BattleManager
#GlobalFlagsManager.advance_turn()            # → Use TurnTracker
#"""
