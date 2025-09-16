# ============================================================================
# STORY BRANCH RESOURCE - For Dynamic Content
# ============================================================================
@tool
extends Resource
class_name StoryBranchResource

@export_group("Branch Info")
@export var branch_name: String = ""
@export var branch_description: String = ""

@export_group("Trigger Conditions")
@export var trigger_on_arcs_completed: Array[String] = []
@export var trigger_on_units_recruited: Array[String] = []
@export var custom_trigger_method: String = ""

@export_group("Modifications")
@export_enum("change_character", "add_requirements", "modify_dialogue") var modification_type: String = "modify_dialogue"
@export var new_character_resource: Resource
@export var additional_requirements: Dictionary = {}
@export var dialogue_modifications: Dictionary = {}

func is_valid() -> bool:
	return not branch_name.is_empty()

func should_apply() -> bool:
	"""Check if this branch should be applied"""
	# Check arc completion triggers
	if not trigger_on_arcs_completed.is_empty():
		var arc_manager = Engine.get_singleton("ArcManager")  # Adjust to your setup
		if arc_manager:
			for arc_id in trigger_on_arcs_completed:
				if not arc_manager.is_arc_completed(arc_id):
					return false
	
	# Check unit recruitment triggers
	if not trigger_on_units_recruited.is_empty():
		var army_manager = Engine.get_singleton("ArmyManager")  # Adjust to your setup
		if army_manager:
			for unit_id in trigger_on_units_recruited:
				if not army_manager.has_unit(unit_id):
					return false
	
	# Custom trigger check
	if not custom_trigger_method.is_empty():
		# Could check global game state, events, etc.
		pass
	
	return true
