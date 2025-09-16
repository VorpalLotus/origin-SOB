# ============================================================================
# UNIT DIALOGUE RESOURCE - Enhanced with getters and access methods
# ============================================================================
@tool
extends Resource
class_name UnitDialogueResource

# ============================================================================
# EXPORTED PROPERTIES
# ============================================================================
@export_group("Basic Info")
@export var dialogue_id: String = ""
@export var character_name: String = ""
@export_multiline var greeting_text: String = ""

@export_group("Display") 
@export var character_portrait: SpriteFrames  # AnimatedSprite2D portrait
@export var dialogue_color: Color = Color.WHITE

@export_group("Character Info")
@export_multiline var backstory_text: String = ""

@export_group("Dialogue Options")
@export var base_options: Array[UnitDialogueOptionResource] = []

# ============================================================================
# VALIDATION
# ============================================================================
func is_valid() -> bool:
	"""Check if this dialogue resource is properly configured"""
	return not dialogue_id.is_empty() and not character_name.is_empty()

func validate_full() -> Dictionary:
	"""Get detailed validation info"""
	var result = {
		"valid": true,
		"errors": [],
		"warnings": []
	}
	
	if dialogue_id.is_empty():
		result.errors.append("Missing dialogue_id")
		result.valid = false
	
	if character_name.is_empty():
		result.errors.append("Missing character_name")
		result.valid = false
	
	if greeting_text.is_empty():
		result.warnings.append("No greeting text set")
	
	if not character_portrait:
		result.warnings.append("No character portrait assigned")
	
	if base_options.is_empty():
		result.warnings.append("No dialogue options available")
	
	# Validate each option
	for i in range(base_options.size()):
		var option = base_options[i]
		if not option or not option.is_valid():
			result.errors.append("Invalid option at index %d" % i)
			result.valid = false
	
	return result

# ============================================================================
# BASIC GETTERS
# ============================================================================
func get_dialogue_id() -> String:
	return dialogue_id

func get_character_name() -> String:
	return character_name

func get_greeting_text() -> String:
	return greeting_text

func get_backstory_text() -> String:
	return backstory_text

func get_character_portrait() -> SpriteFrames:
	return character_portrait

func get_dialogue_color() -> Color:
	return dialogue_color

# ============================================================================
# OPTION ACCESS METHODS
# ============================================================================
func get_base_options() -> Array[UnitDialogueOptionResource]:
	"""Get all base dialogue options"""
	return base_options.duplicate()  # Return copy to prevent external modification

func get_option_count() -> int:
	"""Get number of available options"""
	return base_options.size()

func get_option_at_index(index: int) -> UnitDialogueOptionResource:
	"""Get option at specific index (safe access)"""
	if index < 0 or index >= base_options.size():
		return null
	return base_options[index]

func get_options_by_type(option_type: String) -> Array[UnitDialogueOptionResource]:
	"""Get all options of a specific type"""
	var filtered_options: Array[UnitDialogueOptionResource] = []
	
	for option in base_options:
		if option and option.option_type == option_type:
			filtered_options.append(option)
	
	return filtered_options

func has_options_of_type(option_type: String) -> bool:
	"""Check if this dialogue has options of a specific type"""
	return not get_options_by_type(option_type).is_empty()

# ============================================================================
# CONTENT ANALYSIS
# ============================================================================
func has_dynamic_content() -> bool:
	"""Check if dialogue contains dynamic placeholders"""
	var has_dynamic = false
	
	# Check greeting text
	if _contains_placeholders(greeting_text):
		has_dynamic = true
	
	# Check backstory text
	if _contains_placeholders(backstory_text):
		has_dynamic = true
	
	# Check option texts and responses
	for option in base_options:
		if option:
			var option_data = option.get_option_data()
			if _contains_placeholders(option_data.get("text", "")):
				has_dynamic = true
			if _contains_placeholders(option_data.get("raw_response", "")):
				has_dynamic = true
	
	return has_dynamic

func _contains_placeholders(text: String) -> bool:
	"""Check if text contains dynamic placeholders"""
	return "{" in text and "}" in text

func get_used_placeholders() -> Array[String]:
	"""Get list of all placeholders used in this dialogue"""
	var placeholders: Array[String] = []
	var all_text = [greeting_text, backstory_text]
	
	# Add option texts
	for option in base_options:
		if option:
			var option_data = option.get_option_data()
			all_text.append(option_data.get("text", ""))
			all_text.append(option_data.get("raw_response", ""))
	
	# Extract placeholders using regex
	var regex = RegEx.new()
	regex.compile("\\{([^}]+)\\}")
	
	for text in all_text:
		var matches = regex.search_all(text)
		for match in matches:
			var placeholder = match.get_string(1)
			if placeholder not in placeholders:
				placeholders.append(placeholder)
	
	return placeholders

# ============================================================================
# PORTRAIT MANAGEMENT
# ============================================================================
func has_portrait() -> bool:
	"""Check if character has a portrait assigned"""
	return character_portrait != null

func get_available_emotions() -> Array[String]:
	"""Get list of available emotion animations from portrait"""
	if not character_portrait:
		return []
	
	return Array(character_portrait.get_animation_names())

func has_emotion(emotion_name: String) -> bool:
	"""Check if portrait has specific emotion animation"""
	return character_portrait != null and character_portrait.has_animation(emotion_name)

func get_default_emotion() -> String:
	"""Get the default emotion to use for this character"""
	if not character_portrait:
		return "neutral"
	
	var emotions = get_available_emotions()
	if emotions.is_empty():
		return "neutral"
	
	# Prefer "neutral" if available
	if "neutral" in emotions:
		return "neutral"
	
	# Otherwise return first available
	return emotions[0]

# ============================================================================
# METADATA AND UTILITY
# ============================================================================
func get_summary() -> String:
	"""Get a text summary of this dialogue resource"""
	var summary = "Dialogue: %s (%s)" % [character_name, dialogue_id]
	summary += "\nGreeting: %s" % greeting_text.substr(0, 50).strip_edges()
	if greeting_text.length() > 50:
		summary += "..."
	summary += "\nOptions: %d" % base_options.size()
	summary += "\nHas Portrait: %s" % has_portrait()
	summary += "\nHas Dynamic Content: %s" % has_dynamic_content()
	
	var validation = validate_full()
	summary += "\nValid: %s" % validation.valid
	if not validation.errors.is_empty():
		summary += "\nErrors: %s" % str(validation.errors)
	
	return summary

func get_character_info_dict() -> Dictionary:
	"""Get character info formatted for DialogueUI"""
	return {
		"Character name": character_name,
		"portrait_resource": character_portrait,
		"emotion": get_default_emotion()
	}

func clone() -> UnitDialogueResource:
	"""Create a deep copy of this resource"""
	var cloned = UnitDialogueResource.new()
	cloned.dialogue_id = dialogue_id
	cloned.character_name = character_name
	cloned.greeting_text = greeting_text
	cloned.character_portrait = character_portrait
	cloned.dialogue_color = dialogue_color
	cloned.backstory_text = backstory_text
	
	# Deep copy options array
	cloned.base_options = []
	for option in base_options:
		if option:
			cloned.base_options.append(option.duplicate())
	
	return cloned

# ============================================================================
# MODIFICATION METHODS (for dynamic dialogue)
# ============================================================================
func add_option(option: UnitDialogueOptionResource) -> bool:
	"""Add a new dialogue option"""
	if not option or not option.is_valid():
		return false
	
	base_options.append(option)
	return true

func remove_option_by_type(option_type: String) -> int:
	"""Remove all options of a specific type, return count removed"""
	var removed_count = 0
	var i = base_options.size() - 1
	
	while i >= 0:
		if base_options[i] and base_options[i].option_type == option_type:
			base_options.remove_at(i)
			removed_count += 1
		i -= 1
	
	return removed_count

func replace_option_at_index(index: int, new_option: UnitDialogueOptionResource) -> bool:
	"""Replace option at specific index"""
	if index < 0 or index >= base_options.size():
		return false
	
	if not new_option or not new_option.is_valid():
		return false
	
	base_options[index] = new_option
	return true

# ============================================================================
# DEBUG AND TESTING
# ============================================================================
func debug_print():
	"""Print detailed debug info about this dialogue resource"""
	print("=== DIALOGUE RESOURCE DEBUG ===")
	print("ID: %s" % dialogue_id)
	print("Name: %s" % character_name)
	print("Valid: %s" % is_valid())
	print("Options: %d" % base_options.size())
	print("Has Portrait: %s" % has_portrait())
	
	if has_portrait():
		print("Available Emotions: %s" % str(get_available_emotions()))
	
	print("Has Dynamic Content: %s" % has_dynamic_content())
	if has_dynamic_content():
		print("Placeholders Used: %s" % str(get_used_placeholders()))
	
	var validation = validate_full()
	if not validation.valid:
		print("Validation Errors: %s" % str(validation.errors))
	if not validation.warnings.is_empty():
		print("Validation Warnings: %s" % str(validation.warnings))
	
	print("===============================")

# ============================================================================
# FACTORY METHODS
# ============================================================================
static func create_basic(id: String, name: String, greeting: String) -> UnitDialogueResource:
	"""Factory method to create a basic dialogue resource"""
	var resource = UnitDialogueResource.new()
	resource.dialogue_id = id
	resource.character_name = name
	resource.greeting_text = greeting
	return resource

static func create_with_portrait(id: String, name: String, greeting: String, portrait: SpriteFrames) -> UnitDialogueResource:
	"""Factory method to create dialogue with portrait"""
	var resource = create_basic(id, name, greeting)
	resource.character_portrait = portrait
	return resource
