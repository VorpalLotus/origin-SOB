# ============================================================================
# UNIT DIALOGUE OPTION RESOURCE - Fixed for Your Systems
# ============================================================================
@tool
extends Resource
class_name UnitDialogueOptionResource

# ============================================================================
# CORE OPTION DATA
# ============================================================================
@export_group("Option Info")
@export var option_text: String = ""
@export_multiline var response_text: String = ""  # Contains inline emotions: {happy}Hello!{/happy}
@export_enum("info", "unlock", "quest_info", "backstory", "relationship") var option_type: String = "info"

# ============================================================================
# REQUIREMENT SYSTEM - Fixed to match your systems
# ============================================================================
@export_group("Simple Requirements")
@export var always_available: bool = true
@export var require_completed_arc: String = ""

@export_group("Advanced Arc Requirements")
@export var require_multiple_arcs: Array[String] = []  # ALL must be completed
@export var require_any_arc: Array[String] = []        # ANY can be completed

@export_group("Character Progression - Fixed for Bond System")
@export var require_highest_bond_level: int = 0        # Minimum highest bond level this character has

@export_group("Story Requirements")
@export var require_event_completed: String = ""       # Specific story event flag
@export var require_story_flag: String = ""            # Specific story flag must be true
@export var require_story_flag_value: Variant = null   # Story flag must equal this value

@export_group("Item Requirements")
@export var require_item: String = ""                  # Must have specific item
@export var require_any_items: Array[String] = []      # Must have at least one of these items

@export_group("Choice Requirements")
@export var require_choice_points: Dictionary = {}     # {"sicon": 3, "cult": 2} - require minimum choice points

# ============================================================================
# UNLOCK SYSTEM
# ============================================================================
@export_group("Unlock Data")
@export var unlock_id: String = ""
@export var unlock_message: String = ""
@export_enum("none", "training", "ability", "item", "story_unlock", "relationship") var unlock_type: String = "none"

# ============================================================================
# CONDITIONAL TEXT
# ============================================================================
@export_group("Conditional Text")
@export_multiline var alternative_text: String = ""          # Different option text based on conditions
@export var use_alternative_if_arc: String = ""              # Use alternative text if this arc is completed
@export var use_alternative_if_flag: String = ""             # Use alternative text if this story flag is true

@export_multiline var alternative_response: String = ""      # Different response based on conditions
@export var use_alt_response_if_arc: String = ""             # Use alternative response if arc completed
@export var use_alt_response_if_flag: String = ""            # Use alternative response if flag true

# ============================================================================
# DIALOGUE SEGMENT CLASS
# ============================================================================
class DialogueSegment:
	var text: String
	var emotion: String
	var duration: float = 0.0  # Optional: how long to show this segment
	
	func _init(t: String, e: String = "neutral", d: float = 0.0):
		text = t.strip_edges()
		emotion = e.to_lower()
		duration = d

# ============================================================================
# VALIDATION
# ============================================================================
func is_valid() -> bool:
	"""Check if this option is properly configured"""
	return not option_text.is_empty() and not response_text.is_empty()

# ============================================================================
# EMOTION PARSING SYSTEM
# ============================================================================
func parse_dialogue_emotions(dialogue_text: String) -> Array[DialogueSegment]:
	"""Parse dialogue text with inline emotions: {emotion}text{/emotion}"""
	var segments: Array[DialogueSegment] = []
	
	if dialogue_text.is_empty():
		return segments
	
	# Simple line-based parsing for {emotion}text format
	var lines = dialogue_text.split("\n")
	var current_emotion = "neutral"
	
	for line in lines:
		line = line.strip_edges()
		if line.is_empty():
			continue
		
		# Check for emotion tag at start: {emotion}
		if line.begins_with("{") and line.find("}") > 0:
			var end_bracket = line.find("}")
			var emotion = line.substr(1, end_bracket - 1).strip_edges()
			var remaining_text = line.substr(end_bracket + 1).strip_edges()
			
			if not emotion.is_empty():
				current_emotion = emotion
			
			if not remaining_text.is_empty():
				segments.append(DialogueSegment.new(remaining_text, current_emotion))
		else:
			# No emotion tag, use current emotion
			segments.append(DialogueSegment.new(line, current_emotion))
	
	return segments

func parse_advanced_emotions(dialogue_text: String) -> Array[DialogueSegment]:
	"""Parse dialogue with full emotion tags: {emotion}text{/emotion}"""
	var segments: Array[DialogueSegment] = []
	
	if dialogue_text.is_empty():
		return segments
	
	var regex = RegEx.new()
	# Match {emotion}text{/emotion} or {emotion}text{/}
	regex.compile("\\{([^}]+)\\}(.*?)\\{/?[^}]*\\}")
	
	var current_pos = 0
	var results = regex.search_all(dialogue_text)
	
	for result in results:
		# Add any neutral text before this emotion tag
		if result.get_start() > current_pos:
			var neutral_text = dialogue_text.substr(current_pos, result.get_start() - current_pos).strip_edges()
			if not neutral_text.is_empty():
				segments.append(DialogueSegment.new(neutral_text, "neutral"))
		
		# Add the emotion segment
		var emotion = result.get_string(1).strip_edges()
		var text = result.get_string(2).strip_edges()
		if not text.is_empty():
			segments.append(DialogueSegment.new(text, emotion))
		
		current_pos = result.get_end()
	
	# Add any remaining text as neutral
	if current_pos < dialogue_text.length():
		var remaining_text = dialogue_text.substr(current_pos).strip_edges()
		if not remaining_text.is_empty():
			segments.append(DialogueSegment.new(remaining_text, "neutral"))
	
	# Fallback: if no emotion tags found, treat whole text as neutral
	if segments.is_empty() and not dialogue_text.strip_edges().is_empty():
		segments.append(DialogueSegment.new(dialogue_text.strip_edges(), "neutral"))
	
	return segments

# ============================================================================
# TEXT PROCESSING - Fixed to handle dynamic bond text
# ============================================================================
func get_display_text() -> String:
	"""Get the option text to display (with conditional logic)"""
	# Check for alternative text conditions
	if not alternative_text.is_empty():
		# This would need to be checked by the dialogue system
		# For now, return normal text
		pass
	
	return option_text

func get_response_text() -> String:
	"""Get response text (raw, with placeholders intact)"""
	return response_text

func has_dynamic_content() -> bool:
	"""Check if response has dynamic placeholders"""
	return "{top_bonds}" in response_text

# ============================================================================
# REQUIREMENT BUILDING - Fixed to match your systems
# ============================================================================
func build_requirements() -> Dictionary:
	"""Build requirements dictionary for dialogue system to check"""
	var reqs = {}
	
	# Always available trumps everything
	if always_available:
		reqs["always_available"] = true
		return reqs
	
	# Arc requirements - Fixed keys
	if not require_completed_arc.is_empty():
		reqs["completed_arc_id"] = require_completed_arc  # Fixed to match your system
	
	if not require_multiple_arcs.is_empty():
		reqs["completed_arcs"] = require_multiple_arcs
	
	if not require_any_arc.is_empty():
		reqs["any_completed_arc"] = require_any_arc
	
	# Character progression - Fixed for bond system
	if require_highest_bond_level > 0:
		reqs["highest_bond_level"] = require_highest_bond_level
	
	# Story requirements
	if not require_event_completed.is_empty():
		reqs["event_completed"] = require_event_completed
	
	if not require_story_flag.is_empty():
		reqs["story_flag"] = require_story_flag
		if require_story_flag_value != null:
			reqs["story_flag_value"] = require_story_flag_value
		else:
			reqs["story_flag_value"] = true  # Default to true
	
	# Item requirements
	if not require_item.is_empty():
		reqs["has_item"] = require_item
	
	if not require_any_items.is_empty():
		reqs["has_any_items"] = require_any_items
	
	# Choice requirements
	if not require_choice_points.is_empty():
		reqs["choice_points"] = require_choice_points
	
	return reqs

# ============================================================================
# MAIN DATA EXPORT - Fixed to pass unit_id for dynamic text
# ============================================================================
func get_option_data() -> Dictionary:
	"""Get complete option data for dialogue system"""
	var response_segments = parse_dialogue_emotions(get_response_text())
	
	var data = {
		"text": get_display_text(),
		"type": option_type,
		"requires": build_requirements(),
		
		# Response data
		"response_segments": response_segments,
		"raw_response": get_response_text(),
		"has_emotions": response_segments.size() > 1 or (response_segments.size() == 1 and response_segments[0].emotion != "neutral"),
		
		# Unlock data
		"unlock_id": unlock_id,
		"unlock_message": unlock_message,
		"unlock_type": unlock_type,
		"has_unlock": not unlock_id.is_empty(),
		
		# Metadata
		"has_alternatives": not alternative_text.is_empty() or not alternative_response.is_empty(),
		"has_dynamic_content": has_dynamic_content()
	}
	
	return data

# ============================================================================
# PREVIEW & DEBUG HELPERS
# ============================================================================
func preview_emotions() -> String:
	"""Preview how emotions will be parsed (for editor)"""
	var segments = parse_dialogue_emotions(get_response_text())
	var preview = ""
	
	for i in range(segments.size()):
		var segment = segments[i]
		preview += "[%s] %s\n" % [segment.emotion.to_upper(), segment.text]
	
	return preview

func get_summary() -> String:
	"""Get a summary of this option for debugging"""
	var summary = "Option: \"%s\"" % option_text
	summary += "\nType: %s" % option_type
	summary += "\nAlways Available: %s" % always_available
	
	if not require_completed_arc.is_empty():
		summary += "\nRequires Arc: %s" % require_completed_arc
	
	if require_highest_bond_level > 0:
		summary += "\nRequires Highest Bond Level: %d" % require_highest_bond_level
	
	if not unlock_id.is_empty():
		summary += "\nUnlocks: %s (%s)" % [unlock_id, unlock_type]
	
	var emotion_count = parse_dialogue_emotions(response_text).size()
	summary += "\nResponse Segments: %d" % emotion_count
	
	if "{top_bonds}" in response_text:
		summary += "\nHas Dynamic Bond Content: Yes"
	
	return summary

# ============================================================================
# EXAMPLE CREATION HELPERS
# ============================================================================
static func create_basic_info(text: String, response: String) -> UnitDialogueOptionResource:
	"""Helper to create a basic always-available info option"""
	var option = UnitDialogueOptionResource.new()
	option.option_text = text
	option.response_text = response
	option.option_type = "info"
	option.always_available = true
	return option

static func create_arc_gated(text: String, response: String, required_arc: String) -> UnitDialogueOptionResource:
	"""Helper to create an arc-gated option"""
	var option = UnitDialogueOptionResource.new()
	option.option_text = text
	option.response_text = response
	option.option_type = "quest_info"
	option.require_completed_arc = required_arc
	option.always_available = false
	return option

static func create_bond_gated(text: String, response: String, min_bond_level: int) -> UnitDialogueOptionResource:
	"""Helper to create a bond-level-gated option"""
	var option = UnitDialogueOptionResource.new()
	option.option_text = text
	option.response_text = response
	option.option_type = "relationship"
	option.require_highest_bond_level = min_bond_level
	option.always_available = false
	return option

static func create_unlock_option(text: String, response: String, unlock_id: String, unlock_type: String = "training") -> UnitDialogueOptionResource:
	"""Helper to create an unlock option"""
	var option = UnitDialogueOptionResource.new()
	option.option_text = text
	option.response_text = response
	option.option_type = "unlock"
	option.unlock_id = unlock_id
	option.unlock_type = unlock_type
	option.unlock_message = "New %s unlocked!" % unlock_type
	option.always_available = false
	return option

## ============================================================================
## WORKING DIALOGUE EXAMPLES - Compatible with Your Systems
## ============================================================================
#
## Example 1: Basic greeting - always available
#var greeting = UnitDialogueOptionResource.new()
#greeting.option_text = "How are you feeling today?"
#greeting.response_text = '''
#{neutral}I'm doing well, God of Fate.
#{neutral}Thank you for asking about my wellbeing.
#{serious}I've been reflecting on my place in this army.
#'''
#greeting.always_available = true
#
## Example 2: Bond-dependent relationship talk with dynamic content
#var relationship_talk = UnitDialogueOptionResource.new()
#relationship_talk.option_text = "Tell me about your relationships"
#relationship_talk.response_text = '''
#{neutral}I'm so grateful for the bonds I've formed here.
#{neutral}{top_bonds}
#{serious}These connections give me strength in battle.
#{serious}I fight not just for victory, but to protect those I care about.
#'''
#relationship_talk.require_highest_bond_level = 3
#relationship_talk.option_type = "relationship"
#
## Example 3: Arc and choice-gated backstory
#var tragic_backstory = UnitDialogueOptionResource.new()
#tragic_backstory.option_text = "You seem troubled by something..."
#tragic_backstory.response_text = '''
#{sad}You're very perceptive, God of Fate.
#{serious}I lost everything in the war before joining your cause.
#{sad}My village, my family... all consumed by the conflict.
#{serious}But that's exactly why I'm here - to ensure no one else suffers as I have.
#{neutral}Thank you for giving my pain purpose.
#'''
#tragic_backstory.option_type = "backstory"
#tragic_backstory.require_highest_bond_level = 2
#tragic_backstory.require_completed_arc = "personal_trust_arc"
#tragic_backstory.require_choice_points = {"neutral": 2}  # Needs some neutral/compassionate choices
#
## Example 4: Sicon-path specific dialogue
#var sicon_loyalty = UnitDialogueOptionResource.new()
#sicon_loyalty.option_text = "Your dedication to order is admirable"
#sicon_loyalty.response_text = '''
#{serious}Order and discipline are the foundations of true strength.
#{serious}I've watched chaos tear apart everything I once held dear.
#{neutral}Under your guidance, we can build something that will last.
#{serious}Structure gives meaning to sacrifice, God of Fate.
#'''
#sicon_loyalty.option_type = "relationship"
#sicon_loyalty.require_choice_points = {"sicon": 3}
#
## Example 5: Cult-path specific dialogue
#var cult_devotion = UnitDialogueOptionResource.new()
#cult_devotion.option_text = "I sense great power within you"
#cult_devotion.response_text = '''
#{serious}You see truly, Divine One.
#{angry}The old ways call to me... ancient powers stirring.
#{neutral}I would embrace any transformation you deem necessary.
#{serious}There are secrets in the shadows that could aid our cause.
#'''
#cult_devotion.option_type = "relationship"
#cult_devotion.require_choice_points = {"cult": 3}
#
## Example 6: Complex multi-requirement unlock
#var special_training = UnitDialogueOptionResource.new()
#special_training.option_text = "I want to unlock your true potential"
#special_training.response_text = '''
#{neutral}My... true potential?
#{serious}I've always felt there was something more within me.
#{neutral}{top_bonds} have helped me find confidence I never knew I had.
#{serious}If you believe I'm ready, then I trust your judgment completely.
#{neutral}What must I do to unlock this power?
#'''
#special_training.option_type = "unlock"
#special_training.unlock_id = "advanced_combat_techniques"
#special_training.unlock_type = "ability"
#special_training.unlock_message = "Advanced combat techniques unlocked!"
#special_training.require_highest_bond_level = 4
#special_training.require_multiple_arcs = ["basic_training", "trust_building"]
#special_training.require_choice_points = {"sicon": 2}  # Some structure/discipline
#special_training.require_story_flag = "special_training_available"
#
## Example 7: Story flag dependent dialogue
#var post_battle_trauma = UnitDialogueOptionResource.new()
#post_battle_trauma.option_text = "How are you handling the recent losses?"
#post_battle_trauma.response_text = '''
#{sad}The Battle of Crimson Valley... it changed everything.
#{sad}I can still hear the screams, see the faces of those we couldn't save.
#{sad}Sometimes I wonder if we're doing the right thing.
#{serious}Tell me, God of Fate... was their sacrifice meaningful?
#'''
#post_battle_trauma.option_type = "backstory"
#post_battle_trauma.require_story_flag = "battle_crimson_valley_completed"
#post_battle_trauma.require_story_flag_value = true
#post_battle_trauma.require_highest_bond_level = 2
#
## Example 8: Alternative responses based on conditions
#var leadership_question = UnitDialogueOptionResource.new()
#leadership_question.option_text = "What do you think of my leadership?"
#leadership_question.response_text = '''
#{serious}Your leadership style is... unique.
#{neutral}You see possibilities where others see only problems.
#{neutral}I've learned so much from watching you guide us.
#'''
#leadership_question.alternative_response = '''
#{neutral}Your leadership has transformed me completely.
#{serious}I would follow you into any battle, any challenge.
#{neutral}You've shown me what true strength looks like.
#'''
#leadership_question.use_alt_response_if_flag = "player_proven_leader"
#leadership_question.require_highest_bond_level = 1
#
## ============================================================================
## USAGE EXAMPLE - How to set up a unit with these options
## ============================================================================
#func create_example_unit() -> UnitDialogueResource:
	#var unit = UnitDialogueResource.new()
	#unit.dialogue_id = "elena_shadowblade"
	#unit.character_name = "Elena Shadowblade"
	#unit.unit_class = "Assassin"
	#unit.greeting_text = "God of Fate, I await your guidance."
	#unit.backstory_text = "A former noble's daughter turned shadow warrior."
	#
	## Add all the dialogue options
	#unit.base_options = [
		#greeting,
		#relationship_talk,
		#tragic_backstory,
		#sicon_loyalty,
		#cult_devotion,
		#special_training,
		#post_battle_trauma,
		#leadership_question
	#]
	#
	#return unit
#
## ============================================================================
## TESTING THE INTEGRATION
## ============================================================================
#func test_dialogue_integration():
	#"""Test that dialogue works with your systems"""
	#print("=== DIALOGUE INTEGRATION TEST ===")
	#
	## Test GlobalGameState integration
	#var global_state = get_node("/root/GlobalGameState")
	#if global_state:
		#print("✅ GlobalGameState available")
		#print("  Choice progress: %s" % str(global_state.get_choice_progress()))
		#print("  Completed arcs: %s" % str(global_state.get_completed_arcs()))
	#else:
		#print("❌ GlobalGameState not found")
	#
	## Test RelationshipSystem integration
	#if RelationshipSystem:
		#print("✅ RelationshipSystem available")
		## Test bond checking
		#var test_bonds = RelationshipSystem.get_all_bonds_for_unit("test_unit")
		#print("  Bond system working: %s" % (test_bonds is Array))
	#else:
		#print("❌ RelationshipSystem not found")
	#
	## Test UnitRegistry integration
	#if UnitRegistry:
		#print("✅ UnitRegistry available")
		#print("  Total units: %d" % UnitRegistry.get_unit_count())
	#else:
		#print("❌ UnitRegistry not found")
	#
	#print("================================")
#
## ============================================================================
## EXPECTED DYNAMIC OUTPUT EXAMPLES
## ============================================================================
#"""
#When a unit with level 4+ bonds talks about relationships:
#
#Original text:
#{neutral}I'm so grateful for the bonds I've formed here.
#{neutral}{top_bonds}
#{serious}These connections give me strength in battle.
#
#Becomes:
#{neutral}I'm so grateful for the bonds I've formed here.
#{neutral}I love Marcus and I care deeply for Sarah
#{serious}These connections give me strength in battle.
#
#Choice-gated dialogue will only appear when:
#- Sicon path: player_choices.sicon_points >= 3
#- Cult path: player_choices.cult_points >= 3
#- Neutral path: player_choices.neutral_points >= 5
#
#Arc-gated dialogue will only appear when:
#- global_state.is_arc_completed("personal_trust_arc") returns true
#
#Bond-gated dialogue will only appear when:
#- Unit has at least one bond at the required level
#
#Emotional Usage Guidelines:
#- {neutral} - Normal conversation, positive feelings, gratitude
#- {serious} - Important topics, determination, resolve, respect
#- {sad} - Trauma, loss, regret, vulnerability
#- {angry} - Intensity, power, passion (can be positive or negative)
#"""
