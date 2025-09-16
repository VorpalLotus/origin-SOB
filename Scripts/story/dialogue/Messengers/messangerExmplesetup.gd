## ============================================================================
## MESSENGER SETUP EXAMPLE - Before vs After
## ============================================================================
#
## ============================================================================
## OLD WAY (Error-prone, hard to maintain)
## ============================================================================
#"""
#Before: You had to manually type everything and hope you got the IDs right
#
#In MessengerOptionResource:
  #- option_text: "Start the Forest Campaign"  # Manual typing
  #- action_type: "start_arc"
  #- target_id: "forest_campaign_arc"          # Easy to mistype!
  #- require_available_arc: "tutorial_arc"     # Another manual string
  #- require_completed_arc: ""                 # Empty string = not required
#
#Problems:
  #❌ Typos in arc IDs ("forest_campaing_arc")
  #❌ No validation until runtime
  #❌ Can't see what arcs exist
  #❌ Have to remember exact ID strings
  #❌ Text doesn't auto-update if arc name changes
#"""
#
## ============================================================================
## NEW WAY (Inspector-friendly, robust)
## ============================================================================
#"""
#Now: Drag and drop resources, auto-generated text, real validation
#
#In MessengerOptionResource:
  #- action_type: "start_arc"
  #- target_arc: [DRAG SimpleArcResource HERE]     # Visual drag & drop!
  #- auto_generate_text: true                     # Text auto-fills from arc name
  #- required_completed_arcs: [DRAG tutorial_arc] # Multiple arc support
  #- required_available_arcs: []                  # Array of resources
#
#Benefits:
  #✅ No more typos - drag from file system
  #✅ Auto-generated option text
  #✅ Validation in inspector
  #✅ Multiple requirements support
  #✅ Changes to arc names auto-update
#"""
#
## ============================================================================
## EXAMPLE SETUP CODE - How to create messenger dialogues programmatically
## ============================================================================
#@tool
#extends EditorScript
#
#func _run():
	#"""Example of setting up a messenger dialogue resource"""
	#
	## Create the messenger dialogue
	#var messenger = MessengerDialogueResource.new()
	#messenger.dialogue_id = "training_master"
	#messenger.character_name = "Training Master"
	#messenger.greeting_text = "What kind of training are you interested in today?"
	#messenger.dialogue_color = Color.BLUE
	#
	## Load some arc resources (assuming they exist)
	#var tutorial_arc = load("res://arcs/tutorial_arc.tres") as SimpleArcResource
	#var forest_arc = load("res://arcs/forest_campaign_arc.tres") as SimpleArcResource
	#var mountain_arc = load("res://arcs/mountain_campaign_arc.tres") as SimpleArcResource
	#
	## Option 1: Start tutorial (always available)
	#var tutorial_option = MessengerOptionResource.new()
	#tutorial_option.action_type = "start_arc"
	#tutorial_option.target_arc = tutorial_arc  # Drag & drop in inspector!
	#tutorial_option.always_available = true
	## Text auto-generates as "Start: Tutorial Arc"
	#
	## Option 2: Start forest campaign (requires tutorial completed)
	#var forest_option = MessengerOptionResource.new()
	#forest_option.action_type = "start_arc"
	#forest_option.target_arc = forest_arc
	#forest_option.required_completed_arcs = [tutorial_arc]  # Drag tutorial arc here
	## Text auto-generates as "Start: Forest Campaign"
	#
	## Option 3: Start mountain campaign (requires both tutorial AND forest completed)
	#var mountain_option = MessengerOptionResource.new()
	#mountain_option.action_type = "start_arc"
	#mountain_option.target_arc = mountain_arc
	#mountain_option.required_completed_arcs = [tutorial_arc, forest_arc]  # Multiple requirements!
	## Text auto-generates as "Start: Mountain Campaign"
	#
	## Option 4: Custom training (always available, custom text)
	#var custom_option = MessengerOptionResource.new()
	#custom_option.action_type = "start_training"
	#custom_option.target_training_resource = load("res://training/basic_combat.tres")
	#custom_option.auto_generate_text = false
	#custom_option.manual_option_text = "Let's practice basic combat skills"
	#custom_option.always_available = true
	#
	## Option 5: Go to barracks (requires any arc completed)
	#var scene_option = MessengerOptionResource.new()
	#scene_option.action_type = "load_scene"
	#scene_option.target_scene = load("res://scenes/Barracks.tscn")
	#scene_option.required_completed_arcs = [tutorial_arc]  # Need to complete something first
	## Text auto-generates as "Go to: Barracks"
	#
	## Add all options to messenger
	#messenger.messenger_options = [
		#tutorial_option,
		#forest_option,
		#mountain_option,
		#custom_option,
		#scene_option
	#]
	#
	## Save the messenger resource
	#ResourceSaver.save(messenger, "res://dialogues/training_master_dialogue.tres")
	#
	#print("✅ Created training master dialogue with %d options" % messenger.messenger_options.size())
	#
	## Print validation report
	#var report = messenger.get_validation_report()
	#print("📋 Validation: %s (%d valid options)" % ["✅ VALID" if report.is_valid else "❌ INVALID", report.valid_options])
	#
	#if not report.errors.is_empty():
		#print("❌ Errors: %s" % str(report.errors))
	#if not report.warnings.is_empty():
		#print("⚠️ Warnings: %s" % str(report.warnings))
#
## ============================================================================
## INSPECTOR WORKFLOW - Step by step
## ============================================================================
#"""
#NEW INSPECTOR WORKFLOW:
#
#1. Create MessengerDialogueResource:
   #✅ Set dialogue_id, character_name, greeting_text
   #✅ Add character portrait if desired
#
#2. Add MessengerOptionResource to the array:
   #✅ Choose action_type from dropdown
   #✅ DRAG the target resource from FileSystem dock:
	  #- For "start_arc": Drag SimpleArcResource
	  #- For "load_scene": Drag PackedScene  
	  #- For "start_training": Drag your training resource
   #✅ Option text auto-generates (or uncheck auto_generate_text to customize)
#
#3. Set requirements by DRAGGING arcs:
   #✅ required_completed_arcs: Drag arcs that must be done
   #✅ required_available_arcs: Drag arcs that must be unlocked
   #✅ OR check always_available for no requirements
#
#4. Inspector shows validation:
   #✅ Green checkmark = valid option
   #❌ Red X = validation errors
   #⚠️ Yellow warning = potential issues
#
#5. The system handles everything else automatically!
#
#BENEFITS:
#✨ No more typos in arc IDs
#✨ Real-time validation feedback  
#✨ Auto-updating text when resources change
#✨ Visual drag-and-drop workflow
#✨ Support for complex requirements (multiple arcs)
#✨ Better debugging with detailed error messages
#"""
#
## ============================================================================
## QUICK SETUP HELPER FUNCTIONS
## ============================================================================
#class_name MessengerSetupHelpers
#
#static func create_arc_messenger(
	#character_name: String,
	#greeting: String,
	#arcs_to_offer: Array[SimpleArcResource],
	#arc_requirements: Dictionary = {}
#) -> MessengerDialogueResource:
	#"""Quick helper to create a messenger that offers multiple arcs"""
	#
	#var messenger = MessengerDialogueResource.new()
	#messenger.dialogue_id = character_name.to_lower().replace(" ", "_")
	#messenger.character_name = character_name
	#messenger.greeting_text = greeting
	#
	## Add an option for each arc
	#for arc in arcs_to_offer:
		#var option = MessengerOptionResource.new()
		#option.action_type = "start_arc"
		#option.target_arc = arc
		#
		## Apply requirements if specified
		#if arc_requirements.has(arc.arc_id):
			#var reqs = arc_requirements[arc.arc_id]
			#option.required_completed_arcs = reqs.get("completed", [])
			#option.required_available_arcs = reqs.get("available", [])
			#option.always_available = reqs.get("always", false)
		#else:
			#option.always_available = true
		#
		#messenger.messenger_options.append(option)
	#
	#return messenger
#
## Example usage:
#"""
#var tutorial_arc = load("res://arcs/tutorial.tres")
#var forest_arc = load("res://arcs/forest.tres")
#var mountain_arc = load("res://arcs/mountain.tres")
#
#var campaign_messenger = MessengerSetupHelpers.create_arc_messenger(
	#"Campaign Commander",
	#"Which campaign would you like to undertake?",
	#[tutorial_arc, forest_arc, mountain_arc],
	#{
		#"tutorial": {"always": true},
		#"forest": {"completed": [tutorial_arc]},
		#"mountain": {"completed": [tutorial_arc, forest_arc]}
	#}
#)
#"""
