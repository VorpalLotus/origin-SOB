## ============================================================================
## GODOT 4 TOOL SCRIPT RUNNER - CHARACTER SHEET GENERATOR (FIXED)
## ============================================================================
#
#@tool
#extends EditorScript
#
## ============================================================================
## CONFIGURATION
## ============================================================================
#const SCENE_PATH = "res://scenes/ui/CharacterSheetMenu.tscn"
#const SCRIPT_PATH = "res://scripts/ui/CharacterSheetMenu.gd"
#
#var nodes_created = 0
#var creation_log: Array[String] = []
#var scene_root: Control  # Store reference to scene root for ownership
#
## ============================================================================
## MAIN ENTRY POINT - FOR GODOT 4 SCRIPT > RUN
## ============================================================================
#func _run():
	#print("🔧 Running Character Sheet Generator in Godot 4...")
	#generate_character_sheet()
#
## ============================================================================
## SCENE GENERATOR - CORE LOGIC
## ============================================================================
#func generate_character_sheet():
	#"""Main generation function"""
	#print("🔧 Starting Character Sheet Scene Generation...")
	#nodes_created = 0
	#creation_log.clear()
	#
	## Ensure directory exists
	#_ensure_directory_exists()
	#
	## Create the scene
	#var root_node = _create_complete_scene()
	#scene_root = root_node  # Store reference for ownership
	#
	## Save as packed scene
	#var packed_scene = PackedScene.new()
	#var pack_result = packed_scene.pack(root_node)
	#
	#if pack_result != OK:
		#print("❌ Failed to pack scene: Error %d" % pack_result)
		#return false
	#
	#var save_result = ResourceSaver.save(packed_scene, SCENE_PATH)
	#
	#if save_result == OK:
		#print("✅ Character Sheet scene generated successfully!")
		#print("📊 Total nodes created: %d" % nodes_created)
		#print("📁 Saved to: %s" % SCENE_PATH)
		#
		## Refresh filesystem
		#EditorInterface.get_resource_filesystem().scan()
		#
		## Verify the saved scene
		#_verify_saved_scene()
		#return true
	#else:
		#print("❌ Failed to save scene: Error %d" % save_result)
		#return false
#
#func _create_complete_scene() -> Control:
	#"""Create the complete scene structure"""
	#
	## Root node
	#var root = Control.new()
	#root.name = "CharacterSheetMenu"
	#root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#scene_root = root  # Set the scene root reference immediately
	#
	## Try to attach script
	#if ResourceLoader.exists(SCRIPT_PATH):
		#var script = load(SCRIPT_PATH)
		#root.set_script(script)
		#_log("Attached script: %s" % SCRIPT_PATH)
	#else:
		#_log("Script not found at: %s" % SCRIPT_PATH)
	#
	## Build the hierarchy
	#_build_scene_hierarchy(root)
	#
	#return root
#
#func _build_scene_hierarchy(root: Control):
	#"""Build the complete node hierarchy"""
	#
	## MainContainer
	#var main_container = _add_node(root, VBoxContainer, "MainContainer")
	#main_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#main_container.offset_left = 20
	#main_container.offset_top = 20
	#main_container.offset_right = -20
	#main_container.offset_bottom = -20
	#main_container.add_theme_constant_override("separation", 15)
	#
	## HeaderPanel
	#var header_panel = _add_node(main_container, Panel, "HeaderPanel")
	#header_panel.custom_minimum_size = Vector2(0, 80)
	#
	#var header_container = _add_node(header_panel, VBoxContainer, "HeaderContainer")
	#header_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#header_container.offset_left = 15
	#header_container.offset_top = 10
	#header_container.offset_right = -15
	#header_container.offset_bottom = -10
	#
	## CRITICAL: Character name and level labels (script expects these exact names)
	#var name_label = _add_node(header_container, Label, "CharacterNameLabel")
	#name_label.text = "Character Name"
	#name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#name_label.add_theme_font_size_override("font_size", 24)
	#
	#var level_label = _add_node(header_container, Label, "CharacterLevelLabel")
	#level_label.text = "Level 1"
	#level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#level_label.add_theme_font_size_override("font_size", 16)
	#
	## ContentContainer
	#var content_container = _add_node(main_container, HBoxContainer, "ContentContainer")
	#content_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#content_container.add_theme_constant_override("separation", 20)
	#
	## InfoPanel (left side)
	#var info_panel = _add_node(content_container, Panel, "InfoPanel")
	#info_panel.custom_minimum_size = Vector2(300, 0)
	#
	#var info_container = _add_node(info_panel, VBoxContainer, "InfoContainer")
	#info_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#info_container.offset_left = 15
	#info_container.offset_top = 15
	#info_container.offset_right = -15
	#info_container.offset_bottom = -15
	#
	## Portrait section
	#var portrait_container = _add_node(info_container, VBoxContainer, "PortraitContainer")
	#
	## CRITICAL: Portrait (script expects this exact name)
	#var portrait = _add_node(portrait_container, TextureRect, "Portrait")
	#portrait.custom_minimum_size = Vector2(128, 128)
	#portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	#
	## CRITICAL: BasicStatsContainer (script expects this exact name)
	#var basic_stats_container = _add_node(info_container, VBoxContainer, "BasicStatsContainer")
	#basic_stats_container.add_theme_constant_override("separation", 5)
	#
	## DetailsPanel (right side)
	#var details_panel = _add_node(content_container, Panel, "DetailsPanel")
	#details_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#
	#var details_container = _add_node(details_panel, VBoxContainer, "DetailsContainer")
	#details_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#details_container.offset_left = 15
	#details_container.offset_top = 15
	#details_container.offset_right = -15
	#details_container.offset_bottom = -15
	#
	## Navigation section
	#var nav_title = _add_node(details_container, Label, "NavTitle")
	#nav_title.text = "Character Management"
	#nav_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#nav_title.add_theme_font_size_override("font_size", 18)
	#
	#var navigation_container = _add_node(details_container, VBoxContainer, "NavigationContainer")
	#navigation_container.add_theme_constant_override("separation", 10)
	#
	## CRITICAL: Equipment and Bonds buttons (script expects these exact names)
	#var equipment_button = _add_node(navigation_container, Button, "EquipmentButton")
	#equipment_button.text = "🎖️ Manage Equipment"
	#equipment_button.custom_minimum_size = Vector2(250, 45)
	#
	#var bonds_button = _add_node(navigation_container, Button, "BondsButton")
	#bonds_button.text = "🤝 View Relationships"
	#bonds_button.custom_minimum_size = Vector2(250, 45)
	#
	## FooterPanel
	#var footer_panel = _add_node(main_container, Panel, "FooterPanel")
	#footer_panel.custom_minimum_size = Vector2(0, 60)
	#
	#var footer_container = _add_node(footer_panel, HBoxContainer, "FooterContainer")
	#footer_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#footer_container.offset_left = 15
	#footer_container.offset_top = 10
	#footer_container.offset_right = -15
	#footer_container.offset_bottom = -10
	#footer_container.add_theme_constant_override("separation", 15)
	#
	## Spacer
	#var spacer = _add_node(footer_container, Control, "Spacer")
	#spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#
	## CRITICAL: Back and Close buttons (script expects these exact names)
	#var back_button = _add_node(footer_container, Button, "BackButton")
	#back_button.text = "← Back to Army Manager"
	#back_button.custom_minimum_size = Vector2(200, 40)
	#
	#var close_button = _add_node(footer_container, Button, "CloseButton")
	#close_button.text = "Close"
	#close_button.custom_minimum_size = Vector2(100, 40)
#
## ============================================================================
## HELPER FUNCTIONS - FIXED OWNERSHIP
## ============================================================================
#func _add_node(parent: Node, node_class, node_name: String) -> Node:
	#"""Add a node to parent with proper ownership for scene saving"""
	#var node = node_class.new()
	#node.name = node_name
	#parent.add_child(node)
	#
	## FIXED: Set owner to the scene root for proper packing
	## This ensures PackedScene.pack() includes all child nodes
	#if scene_root:
		#node.owner = scene_root
	#
	#nodes_created += 1
	#_log("Created: %s" % node_name)
	#return node
#
#func _log(message: String):
	#"""Log a message"""
	#creation_log.append(message)
	#print("  %s" % message)
#
#func _ensure_directory_exists():
	#"""Ensure target directory exists"""
	#var dir = DirAccess.open("res://")
	#var dir_path = SCENE_PATH.get_base_dir()
	#
	#if not dir.dir_exists(dir_path):
		#var error = dir.make_dir_recursive(dir_path)
		#if error == OK:
			#print("📁 Created directory: %s" % dir_path)
		#else:
			#print("❌ Failed to create directory: %s" % dir_path)
#
#func _verify_saved_scene():
	#"""Verify the saved scene loads correctly"""
	#print("\n🔍 Verifying saved scene...")
	#
	#if not ResourceLoader.exists(SCENE_PATH):
		#print("❌ Scene file not found!")
		#return
	#
	#var scene = load(SCENE_PATH) as PackedScene
	#if not scene:
		#print("❌ Failed to load scene!")
		#return
	#
	#var instance = scene.instantiate()
	#if not instance:
		#print("❌ Failed to instantiate scene!")
		#return
	#
	## Check critical nodes
	#var critical_nodes = [
		#"MainContainer",
		#"MainContainer/HeaderPanel/HeaderContainer/CharacterNameLabel",
		#"MainContainer/HeaderPanel/HeaderContainer/CharacterLevelLabel",
		#"MainContainer/ContentContainer/InfoPanel/InfoContainer/PortraitContainer/Portrait",
		#"MainContainer/ContentContainer/InfoPanel/InfoContainer/BasicStatsContainer",
		#"MainContainer/ContentContainer/DetailsPanel/DetailsContainer/NavigationContainer/EquipmentButton",
		#"MainContainer/ContentContainer/DetailsPanel/DetailsContainer/NavigationContainer/BondsButton",
		#"MainContainer/FooterPanel/FooterContainer/BackButton",
		#"MainContainer/FooterPanel/FooterContainer/CloseButton"
	#]
	#
	#var found = 0
	#for node_path in critical_nodes:
		#if instance.get_node_or_null(node_path):
			#found += 1
		#else:
			#print("❌ Missing: %s" % node_path)
	#
	#print("✅ Found %d/%d critical nodes" % [found, critical_nodes.size()])
	#if found == critical_nodes.size():
		#print("🎉 Scene verification successful!")
	#else:
		#print("⚠️ Some nodes missing - check the scene structure")
	#
	#instance.queue_free()
#
## ============================================================================
## ALTERNATIVE: SIMPLE RUNNER IF THE ABOVE STILL FAILS
## ============================================================================
## If you're still having issues, try this minimal version:
#
#func _run_simple():
	#"""Simplified version if the main one fails"""
	#print("🔧 Running Simple Version...")
	#
	#var root = Control.new()
	#root.name = "CharacterSheetMenu"
	#
	## Create main container
	#var main = VBoxContainer.new()
	#main.name = "MainContainer"
	#root.add_child(main)
	#main.owner = root
	#
	## Create a basic button for testing
	#var test_button = Button.new()
	#test_button.name = "TestButton"
	#test_button.text = "Test Button"
	#main.add_child(test_button)
	#test_button.owner = root
	#
	## Save
	#var scene = PackedScene.new()
	#scene.pack(root)
	#ResourceSaver.save(scene, SCENE_PATH)
	#EditorInterface.get_resource_filesystem().scan()
	#
	#print("✅ Simple scene saved!")
	#
	## Clean up
	#root.queue_free()
