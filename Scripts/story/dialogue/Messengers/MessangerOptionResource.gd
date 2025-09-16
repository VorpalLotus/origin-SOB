## ============================================================================
## MESSENGER OPTION RESOURCE - Improved with Direct Resource References
## ============================================================================
#@tool
#extends Resource
#class_name MessengerOptionResource
#
## ============================================================================
## OPTION TYPE - Determines which fields are used
## ============================================================================
#@export_group("Option Type")
#@export_enum("start_arc", "load_scene", "start_training", "custom") var action_type: String = "start_arc":
	#set(value):
		#action_type = value
		## Auto-update option text when action type changes
		#_update_option_text()
#
## ============================================================================
## RESOURCE REFERENCES - Drag & Drop Support
## ============================================================================
#@export_group("Target Resources")
#@export var target_arc: SimpleArcResource:
	#set(value):
		#target_arc = value
		#_update_option_text()
#
#@export var target_scene: PackedScene:
	#set(value):
		#target_scene = value
		#_update_option_text()
#
#@export var target_training_resource: Resource:  # Your training map resource type
	#set(value):
		#target_training_resource = value
		#_update_option_text()
#
#@export var custom_target_id: String = "":  # For custom actions
	#set(value):
		#custom_target_id = value
		#_update_option_text()
#
## ============================================================================
## OPTION TEXT - Auto-generated or Manual Override
## ============================================================================
#@export_group("Display Text")
#@export var auto_generate_text: bool = true:
	#set(value):
		#auto_generate_text = value
		#_update_option_text()
#
#@export var manual_option_text: String = "":
	#set(value):
		#manual_option_text = value
		## Don't auto-update if manually set
		#if not manual_option_text.is_empty():
			#auto_generate_text = false
#
## ============================================================================
## REQUIREMENTS - Resource-based
## ============================================================================
#@export_group("Requirements")
#@export var always_available: bool = false
#
#@export var required_completed_arcs: Array[SimpleArcResource] = []
#@export var required_available_arcs: Array[SimpleArcResource] = []
#
## Advanced requirements
#@export var custom_requirements: Dictionary = {}
#
## ============================================================================
## EXTRA DATA
## ============================================================================
#@export_group("Extra Data")
#@export var extra_data: Dictionary = {}
#
## ============================================================================
## TEXT GENERATION
## ============================================================================
#func _update_option_text():
	#"""Auto-generate option text based on target resource"""
	#if not auto_generate_text:
		#return
	#
	#match action_type:
		#"start_arc":
			#if target_arc:
				#manual_option_text = "Start: %s" % target_arc.arc_name
			#else:
				#manual_option_text = "Start Arc (No arc selected)"
		#
		#"load_scene":
			#if target_scene:
				#var scene_name = target_scene.resource_path.get_file().get_basename()
				#manual_option_text = "Go to: %s" % scene_name.capitalize()
			#else:
				#manual_option_text = "Go to Scene (No scene selected)"
		#
		#"start_training":
			#if target_training_resource:
				## Safely get training resource name
				#var training_name = _get_resource_property(target_training_resource, "name", "Training")
				#manual_option_text = "Train: %s" % training_name
			#else:
				#manual_option_text = "Start Training (No map selected)"
		#
		#"custom":
			#if not custom_target_id.is_empty():
				#manual_option_text = "Custom: %s" % custom_target_id.capitalize()
			#else:
				#manual_option_text = "Custom Action (No ID set)"
#
## ============================================================================
## VALIDATION
## ============================================================================
#func is_valid() -> bool:
	#"""Validate the option based on action type"""
	#if manual_option_text.is_empty():
		#return false
	#
	#match action_type:
		#"start_arc":
			#return target_arc != null and target_arc.is_valid()
		#"load_scene":
			#return target_scene != null
		#"start_training":
			#return target_training_resource != null
		#"custom":
			#return not custom_target_id.is_empty()
		#_:
			#return false
#
#func get_validation_errors() -> Array[String]:
	#"""Get detailed validation errors for inspector display"""
	#var errors: Array[String] = []
	#
	#if manual_option_text.is_empty():
		#errors.append("Option text is empty")
	#
	#match action_type:
		#"start_arc":
			#if not target_arc:
				#errors.append("No arc resource selected")
			#elif not target_arc.is_valid():
				#errors.append("Selected arc resource is invalid")
		#
		#"load_scene":
			#if not target_scene:
				#errors.append("No scene selected")
		#
		#"start_training":
			#if not target_training_resource:
				#errors.append("No training resource selected")
		#
		#"custom":
			#if custom_target_id.is_empty():
				#errors.append("Custom target ID is empty")
	#
	#return errors
#
## ============================================================================
## DATA ACCESS - For MessengerDialogueSystem
## ============================================================================
#func get_option_data() -> Dictionary:
	#"""Get option data for the dialogue system"""
	#return {
		#"text": get_display_text(),
		#"action": action_type,
		#"target": get_target_id(),
		#"requires": build_requirements(),
		#"extra_data": extra_data
	#}
#
#func get_display_text() -> String:
	#"""Get the text to display in dialogue"""
	#return manual_option_text
#
#func get_target_id() -> String:
	#"""Get the target ID based on action type"""
	#match action_type:
		#"start_arc":
			#return target_arc.arc_id if target_arc else ""
		#"load_scene":
			#return target_scene.resource_path.get_file().get_basename() if target_scene else ""
		#"start_training":
			## Safely get training resource ID
			#return _get_resource_property(target_training_resource, "id", "") if target_training_resource else ""
		#"custom":
			#return custom_target_id
		#_:
			#return ""
#
## ============================================================================
## HELPER FUNCTIONS
## ============================================================================
#func _get_resource_property(resource: Resource, property_name: String, default_value = ""):
	#"""Safely get a property from a resource with a default value
	#
	#CUSTOMIZE THIS for your training/other resources!
	#Add your specific property names here.
	#"""
	#if not resource:
		#return default_value
	#
	## TODO: Customize this section for your specific resource types
	#match property_name:
		#"name":
			## Add your resource's name property here
			## Example: if resource.has_method("get_display_name"):
			##     return resource.get_display_name()
			#
			## Fallback to filename
			#if not resource.resource_path.is_empty():
				#return resource.resource_path.get_file().get_basename().capitalize()
			#return default_value
		#
		#"id":
			## Add your resource's ID property here  
			## Example: if resource.has_method("get_map_id"):
			##     return resource.get_map_id()
			#
			## Fallback to filename without extension
			#if not resource.resource_path.is_empty():
				#return resource.resource_path.get_file().get_basename()
			#return default_value
		#
		#_:
			#return default_value
#
#func build_requirements() -> Dictionary:
	#"""Build requirements dictionary from resource references"""
	#var reqs = {}
	#
	#if always_available:
		#reqs["always_available"] = true
		#return reqs  # Skip other requirements if always available
	#
	## Convert resource arrays to ID arrays
	#if not required_completed_arcs.is_empty():
		#var completed_ids: Array[String] = []
		#for arc in required_completed_arcs:
			#if arc and not arc.arc_id.is_empty():
				#completed_ids.append(arc.arc_id)
		#if not completed_ids.is_empty():
			#reqs["completed_arcs"] = completed_ids
	#
	#if not required_available_arcs.is_empty():
		#var available_ids: Array[String] = []
		#for arc in required_available_arcs:
			#if arc and not arc.arc_id.is_empty():
				#available_ids.append(arc.arc_id)
		#if not available_ids.is_empty():
			#reqs["available_arcs"] = available_ids
	#
	## Add custom requirements
	#for key in custom_requirements:
		#reqs[key] = custom_requirements[key]
	#
	#return reqs
#
## ============================================================================
## INSPECTOR HELPERS
## ============================================================================
#func get_inspector_summary() -> String:
	#"""Get summary for inspector display"""
	#var summary = "[%s] %s" % [action_type.capitalize(), get_display_text()]
	#
	#if not is_valid():
		#summary += " ⚠️"
	#
	#return summary
