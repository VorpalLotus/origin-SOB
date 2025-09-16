#@tool
#extends EditorScript
#
## ============================================================================
## DEPLOYMENT MENU SCENE GENERATOR
## ============================================================================
## Creates a complete DeploymentMenu.tscn with all UI nodes properly connected
## Run this from Tools > Execute Script in Godot
#
#const SCENE_PATH = "res://scenes/ui/DeploymentMenu.tscn"
#
#func _run():
	#print("🔧 Generating DeploymentMenu scene...")
	#
	## Create the scene
	#var scene = create_deployment_menu_scene()
	#
	## Set ownership for all child nodes
	#_set_owner_recursive(scene, scene)
	#
	## Save it
	#var packed_scene = PackedScene.new()
	#packed_scene.pack(scene)
	#
	## Ensure directory exists
	#var dir = SCENE_PATH.get_base_dir()
	#if not DirAccess.dir_exists_absolute(dir):
		#DirAccess.open("res://").make_dir_recursive(dir.trim_prefix("res://"))
	#
	#var result = ResourceSaver.save(packed_scene, SCENE_PATH)
	#
	#if result == OK:
		#print("✅ DeploymentMenu scene created at: %s" % SCENE_PATH)
		#print("📝 Don't forget to:")
		#print("   1. Assign the DeploymentMenu.gd script to the root node")
		#print("   2. Export the UI node references in the inspector")
		#
		## Refresh file system
		#EditorInterface.get_resource_filesystem().scan()
	#else:
		#print("❌ Failed to save scene: %s" % result)
#
#func create_deployment_menu_scene() -> Control:
	#"""Create the complete deployment menu UI"""
	#
	## Root Control
	#var root = Control.new()
	#root.name = "DeploymentMenu"
	#root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#
	## Background Panel
	#var bg_panel = Panel.new()
	#bg_panel.name = "Background"
	#bg_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#
	## Create semi-transparent dark background
	#var style_box = StyleBoxFlat.new()
	#style_box.bg_color = Color(0.1, 0.1, 0.15, 0.9)
	#style_box.border_width_left = 2
	#style_box.border_width_right = 2
	#style_box.border_width_top = 2
	#style_box.border_width_bottom = 2
	#style_box.border_color = Color(0.3, 0.3, 0.4)
	#bg_panel.add_theme_stylebox_override("panel", style_box)
	#
	#root.add_child(bg_panel)
	#
	## Main Container
	#var main_container = VBoxContainer.new()
	#main_container.name = "MainContainer"
	#main_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#main_container.add_theme_constant_override("separation", 16)
	#root.add_child(main_container)
	#
	## Header
	#var header = create_header()
	#main_container.add_child(header)
	#
	## Content Area
	#var content = create_content_area()
	#main_container.add_child(content)
	#
	## Footer
	#var footer = create_footer()
	#main_container.add_child(footer)
	#
	#return root
#
#func create_header() -> Control:
	#"""Create header with title and status"""
	#var header_container = VBoxContainer.new()
	#header_container.name = "Header"
	#header_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	#header_container.add_theme_constant_override("separation", 8)
	#
	## Title
	#var title = Label.new()
	#title.name = "Title"
	#title.text = "DEPLOYMENT PHASE"
	#title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#title.add_theme_font_size_override("font_size", 24)
	#title.add_theme_color_override("font_color", Color(0.9, 0.9, 1.0))
	#header_container.add_child(title)
	#
	## Status Label
	#var status_label = Label.new()
	#status_label.name = "StatusLabel"
	#status_label.text = "Select units and deployment positions"
	#status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#status_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	#header_container.add_child(status_label)
	#
	## Count Label
	#var count_label = Label.new()
	#count_label.name = "CountLabel"
	#count_label.text = "0/8 units deployed"
	#count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#count_label.add_theme_color_override("font_color", Color(0.7, 0.9, 0.7))
	#header_container.add_child(count_label)
	#
	#return header_container
#
#func create_content_area() -> Control:
	#"""Create main content area with unit lists"""
	#var content_container = HBoxContainer.new()
	#content_container.name = "ContentArea"
	#content_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#content_container.add_theme_constant_override("separation", 20)
	#
	## Available Units Panel
	#var available_panel = create_available_units_panel()
	#content_container.add_child(available_panel)
	#
	## Center Controls
	#var center_controls = create_center_controls()
	#content_container.add_child(center_controls)
	#
	## Deployed Units Panel
	#var deployed_panel = create_deployed_units_panel()
	#content_container.add_child(deployed_panel)
	#
	#return content_container
#
#func create_available_units_panel() -> Control:
	#"""Create available units panel"""
	#var panel = VBoxContainer.new()
	#panel.name = "AvailableUnitsPanel"
	#panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#panel.add_theme_constant_override("separation", 8)
	#
	## Label
	#var label = Label.new()
	#label.text = "Available Units"
	#label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#label.add_theme_font_size_override("font_size", 16)
	#label.add_theme_color_override("font_color", Color(0.9, 0.9, 1.0))
	#panel.add_child(label)
	#
	## Unit List
	#var unit_list = ItemList.new()
	#unit_list.name = "UnitList"
	#unit_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#unit_list.custom_minimum_size = Vector2(200, 300)
	#
	## Style the list
	#var list_style = StyleBoxFlat.new()
	#list_style.bg_color = Color(0.15, 0.15, 0.2)
	#list_style.border_width_left = 1
	#list_style.border_width_right = 1
	#list_style.border_width_top = 1
	#list_style.border_width_bottom = 1
	#list_style.border_color = Color(0.3, 0.3, 0.4)
	#unit_list.add_theme_stylebox_override("panel", list_style)
	#
	#panel.add_child(unit_list)
	#
	#return panel
#
#func create_center_controls() -> Control:
	#"""Create center control buttons"""
	#var controls = VBoxContainer.new()
	#controls.name = "CenterControls"
	#controls.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	#controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#controls.add_theme_constant_override("separation", 12)
	#
	## Spacer
	#var spacer1 = Control.new()
	#spacer1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#controls.add_child(spacer1)
	#
	## Deploy Button
	#var deploy_button = Button.new()
	#deploy_button.name = "DeployButton"
	#deploy_button.text = "Deploy Unit"
	#deploy_button.custom_minimum_size = Vector2(120, 40)
	#deploy_button.disabled = true
	#style_button(deploy_button, Color(0.2, 0.7, 0.3))
	#controls.add_child(deploy_button)
	#
	## Remove Button
	#var remove_button = Button.new()
	#remove_button.name = "RemoveButton"
	#remove_button.text = "Remove Unit"
	#remove_button.custom_minimum_size = Vector2(120, 40)
	#remove_button.disabled = true
	#style_button(remove_button, Color(0.7, 0.3, 0.2))
	#controls.add_child(remove_button)
	#
	## Spacer
	#var spacer2 = Control.new()
	#spacer2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#controls.add_child(spacer2)
	#
	#return controls
#
#func create_deployed_units_panel() -> Control:
	#"""Create deployed units panel"""
	#var panel = VBoxContainer.new()
	#panel.name = "DeployedUnitsPanel"
	#panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#panel.add_theme_constant_override("separation", 8)
	#
	## Label
	#var label = Label.new()
	#label.text = "Deployed Units"
	#label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#label.add_theme_font_size_override("font_size", 16)
	#label.add_theme_color_override("font_color", Color(0.9, 0.9, 1.0))
	#panel.add_child(label)
	#
	## Deployed List
	#var deployed_list = ItemList.new()
	#deployed_list.name = "DeployedList"
	#deployed_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#deployed_list.custom_minimum_size = Vector2(200, 300)
	#
	## Style the list
	#var list_style = StyleBoxFlat.new()
	#list_style.bg_color = Color(0.15, 0.2, 0.15)
	#list_style.border_width_left = 1
	#list_style.border_width_right = 1
	#list_style.border_width_top = 1
	#list_style.border_width_bottom = 1
	#list_style.border_color = Color(0.3, 0.4, 0.3)
	#deployed_list.add_theme_stylebox_override("panel", list_style)
	#
	#panel.add_child(deployed_list)
	#
	#return panel
#
#func create_footer() -> Control:
	#"""Create footer with action buttons"""
	#var footer = HBoxContainer.new()
	#footer.name = "Footer"
	#footer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	#footer.add_theme_constant_override("separation", 16)
	#
	## Spacer
	#var spacer = Control.new()
	#spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#footer.add_child(spacer)
	#
	## Cancel Button
	#var cancel_button = Button.new()
	#cancel_button.name = "CancelButton"
	#cancel_button.text = "Cancel"
	#cancel_button.custom_minimum_size = Vector2(100, 40)
	#style_button(cancel_button, Color(0.5, 0.5, 0.5))
	#footer.add_child(cancel_button)
	#
	## Start Battle Button
	#var start_button = Button.new()
	#start_button.name = "StartButton"
	#start_button.text = "Start Battle"
	#start_button.custom_minimum_size = Vector2(120, 40)
	#start_button.disabled = true
	#style_button(start_button, Color(0.2, 0.5, 0.8))
	#footer.add_child(start_button)
	#
	#return footer
#
#func style_button(button: Button, color: Color) -> void:
	#"""Apply consistent button styling"""
	#var normal_style = StyleBoxFlat.new()
	#normal_style.bg_color = color
	#normal_style.corner_radius_bottom_left = 4
	#normal_style.corner_radius_bottom_right = 4
	#normal_style.corner_radius_top_left = 4
	#normal_style.corner_radius_top_right = 4
	#
	#var hover_style = StyleBoxFlat.new()
	#hover_style.bg_color = color.lightened(0.2)
	#hover_style.corner_radius_bottom_left = 4
	#hover_style.corner_radius_bottom_right = 4
	#hover_style.corner_radius_top_left = 4
	#hover_style.corner_radius_top_right = 4
	#
	#var pressed_style = StyleBoxFlat.new()
	#pressed_style.bg_color = color.darkened(0.2)
	#pressed_style.corner_radius_bottom_left = 4
	#pressed_style.corner_radius_bottom_right = 4
	#pressed_style.corner_radius_top_left = 4
	#pressed_style.corner_radius_top_right = 4
	#
	#var disabled_style = StyleBoxFlat.new()
	#disabled_style.bg_color = Color(0.3, 0.3, 0.3)
	#disabled_style.corner_radius_bottom_left = 4
	#disabled_style.corner_radius_bottom_right = 4
	#disabled_style.corner_radius_top_left = 4
	#disabled_style.corner_radius_top_right = 4
	#
	#button.add_theme_stylebox_override("normal", normal_style)
	#button.add_theme_stylebox_override("hover", hover_style)
	#button.add_theme_stylebox_override("pressed", pressed_style)
	#button.add_theme_stylebox_override("disabled", disabled_style)
	#
	## Font color
	#button.add_theme_color_override("font_color", Color.WHITE)
	#button.add_theme_color_override("font_hover_color", Color.WHITE)
	#button.add_theme_color_override("font_pressed_color", Color.WHITE)
	#button.add_theme_color_override("font_disabled_color", Color(0.6, 0.6, 0.6))
#
## ============================================================================
## BONUS: Script Assignment Helper
## ============================================================================
#func assign_script_to_scene():
	#"""Helper to assign script after scene creation"""
	#print("📋 To complete setup:")
	#print("1. Open the created scene: %s" % SCENE_PATH)
	#print("2. Select the root DeploymentMenu node")
	#print("3. In Inspector, click the script icon and attach DeploymentMenu.gd")
	#print("4. Export these node references:")
	#print("   • unit_list → UnitList")
	#print("   • deployed_list → DeployedList") 
	#print("   • deploy_button → DeployButton")
	#print("   • remove_button → RemoveButton")
	#print("   • start_button → StartButton")
	#print("   • status_label → StatusLabel")
	#print("   • count_label → CountLabel")
#
#func _set_owner_recursive(node: Node, owner: Node) -> void:
	#"""Set owner recursively for all child nodes"""
	#for child in node.get_children():
		#child.set_owner(owner)
		#_set_owner_recursive(child, owner)
