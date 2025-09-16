## ============================================================================
## STORY MAP SCENE BUILDER TOOL
## ============================================================================
## @tool script to automatically create the complete story map scene structure
## Usage: Run this script in the editor to generate the scene
#@tool
#extends EditorScript
#
#func _run():
	#"""Build the complete story map scene structure"""
	#
	#print("🏗️ Building Story Map Scene...")
	#
	## Create the scene
	#var scene = _create_story_map_scene()
	#
	## Save the scene
	#var scene_path = "res://StoryMapScene.tscn"
	#var packed_scene = PackedScene.new()
	#packed_scene.pack(scene)
	#
	#ResourceSaver.save(packed_scene, scene_path)
	#
	#print("✅ Story Map Scene created at: %s" % scene_path)
	#print("🎯 Next steps:")
	#print("   1. Open the scene in the editor")
	#print("   2. Add the StoryMapUIController script to the Control node")
	#print("   3. Set up NodePaths in the StoryMapUIController")
	#print("   4. Add your dialogue system scripts to the dialogue system nodes")
	#print("   5. Configure the placeholders with your dialogue resources")
#
#func _create_story_map_scene() -> Node2D:
	#"""Create the complete scene structure"""
	#
	## Root node
	#var root = Node2D.new()
	#root.name = "StoryMapScene"
	#
	## Add all child structures
	#_add_background(root)
	#_add_ui_controller(root)
	#_add_characters_container(root)
	#_add_dialogue_systems(root)
	#_add_story_map_controller(root)
	#
	#return root
#
## ============================================================================
## BACKGROUND
## ============================================================================
#func _add_background(parent: Node):
	#"""Add background sprite"""
	#var background = Sprite2D.new()
	#background.name = "Background"
	#parent.add_child(background)
	#background.owner = parent
#
## ============================================================================
## UI CONTROLLER STRUCTURE
## ============================================================================
#func _add_ui_controller(parent: Node):
	#"""Add complete UI controller structure"""
	#var ui_controller = Control.new()
	#ui_controller.name = "StoryMapUIController"
	#ui_controller.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#parent.add_child(ui_controller)
	#ui_controller.owner = parent
	#
	## Add UI panels
	#_add_map_view_panel(ui_controller, parent)
	#_add_dialogue_panel(ui_controller, parent)
	#_add_character_info_panel(ui_controller, parent)
#
#func _add_map_view_panel(ui_controller: Control, root: Node):
	#"""Add map view panel"""
	#var map_panel = Control.new()
	#map_panel.name = "MapViewPanel"
	#map_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#ui_controller.add_child(map_panel)
	#map_panel.owner = root
	#
	## Map background
	#var map_bg = TextureRect.new()
	#map_bg.name = "MapBackground"
	#map_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#map_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	#map_panel.add_child(map_bg)
	#map_bg.owner = root
#
#func _add_dialogue_panel(ui_controller: Control, root: Node):
	#"""Add dialogue panel with all elements"""
	#var dialogue_panel = Control.new()
	#dialogue_panel.name = "DialoguePanel"
	#dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#dialogue_panel.visible = false  # Hidden by default
	#ui_controller.add_child(dialogue_panel)
	#dialogue_panel.owner = root
	#
	## Dialogue background
	#var dialogue_bg = NinePatchRect.new()
	#dialogue_bg.name = "DialogueBackground"
	#dialogue_bg.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	#dialogue_bg.size = Vector2(600, 400)
	#dialogue_bg.position = Vector2(-300, -200)  # Center it
	#dialogue_panel.add_child(dialogue_bg)
	#dialogue_bg.owner = root
	#
	## Character name
	#var char_name = Label.new()
	#char_name.name = "CharacterName"
	#char_name.text = "Character Name"
	#char_name.position = Vector2(20, 10)
	#char_name.add_theme_font_size_override("font_size", 24)
	#dialogue_bg.add_child(char_name)
	#char_name.owner = root
	#
	## Character portrait
	#var char_portrait = TextureRect.new()
	#char_portrait.name = "CharacterPortrait"
	#char_portrait.size = Vector2(80, 80)
	#char_portrait.position = Vector2(20, 40)
	#char_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	#dialogue_bg.add_child(char_portrait)
	#char_portrait.owner = root
	#
	## Dialogue text
	#var dialogue_text = RichTextLabel.new()
	#dialogue_text.name = "DialogueText"
	#dialogue_text.position = Vector2(120, 40)
	#dialogue_text.size = Vector2(460, 120)
	#dialogue_text.text = "Dialogue text will appear here..."
	#dialogue_text.fit_content = true
	#dialogue_bg.add_child(dialogue_text)
	#dialogue_text.owner = root
	#
	## Options container
	#var options_container = VBoxContainer.new()
	#options_container.name = "OptionsContainer"
	#options_container.position = Vector2(20, 180)
	#options_container.size = Vector2(560, 160)
	#dialogue_bg.add_child(options_container)
	#options_container.owner = root
	#
	## Close button
	#var close_button = Button.new()
	#close_button.name = "CloseButton"
	#close_button.text = "Close"
	#close_button.position = Vector2(520, 360)
	#close_button.size = Vector2(60, 30)
	#dialogue_bg.add_child(close_button)
	#close_button.owner = root
#
#func _add_character_info_panel(ui_controller: Control, root: Node):
	#"""Add character info panel"""
	#var info_panel = Control.new()
	#info_panel.name = "CharacterInfoPanel"
	#info_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#info_panel.visible = false  # Hidden by default
	#ui_controller.add_child(info_panel)
	#info_panel.owner = root
	#
	## Info background
	#var info_bg = NinePatchRect.new()
	#info_bg.name = "InfoBackground"
	#info_bg.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	#info_bg.size = Vector2(400, 300)
	#info_bg.position = Vector2(-200, -150)
	#info_panel.add_child(info_bg)
	#info_bg.owner = root
	#
	## Info name
	#var info_name = Label.new()
	#info_name.name = "InfoName"
	#info_name.text = "Character Info"
	#info_name.position = Vector2(20, 10)
	#info_name.add_theme_font_size_override("font_size", 20)
	#info_bg.add_child(info_name)
	#info_name.owner = root
	#
	## Info portrait
	#var info_portrait = TextureRect.new()
	#info_portrait.name = "InfoPortrait"
	#info_portrait.size = Vector2(100, 100)
	#info_portrait.position = Vector2(20, 40)
	#info_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	#info_bg.add_child(info_portrait)
	#info_portrait.owner = root
	#
	## Info description
	#var info_desc = RichTextLabel.new()
	#info_desc.name = "InfoDescription"
	#info_desc.position = Vector2(140, 40)
	#info_desc.size = Vector2(240, 200)
	#info_desc.text = "Character description and details..."
	#info_desc.fit_content = true
	#info_bg.add_child(info_desc)
	#info_desc.owner = root
	#
	## Info close button
	#var info_close = Button.new()
	#info_close.name = "InfoCloseButton"
	#info_close.text = "Close"
	#info_close.position = Vector2(320, 260)
	#info_close.size = Vector2(60, 30)
	#info_bg.add_child(info_close)
	#info_close.owner = root
#
## ============================================================================
## CHARACTERS CONTAINER
## ============================================================================
#func _add_characters_container(parent: Node):
	#"""Add characters container with example placeholders"""
	#var characters = Node2D.new()
	#characters.name = "Characters"
	#parent.add_child(characters)
	#characters.owner = parent
	#
	## Add example placeholders at different positions
	#_add_placeholder(characters, parent, "Messenger_Crow", "messenger", Vector2(100, 100))
	#_add_placeholder(characters, parent, "Unit_Elena", "unit", Vector2(300, 150))
	#_add_placeholder(characters, parent, "Merchant_Blacksmith", "merchant", Vector2(500, 200))
	#_add_placeholder(characters, parent, "Unit_Marcus", "unit", Vector2(200, 300))
#
#func _add_placeholder(characters: Node2D, root: Node, placeholder_name: String, placeholder_type: String, pos: Vector2):
	#"""Add a story map placeholder with AnimatedSprite2D"""
	#var placeholder = Area2D.new()
	#placeholder.name = placeholder_name
	#placeholder.position = pos
	#characters.add_child(placeholder)
	#placeholder.owner = root
	#
	## Add collision shape
	#var collision = CollisionShape2D.new()
	#collision.name = "CollisionShape2D"
	#var shape = RectangleShape2D.new()
	#shape.size = Vector2(64, 64)
	#collision.shape = shape
	#placeholder.add_child(collision)
	#collision.owner = root
	#
	## Add AnimatedSprite2D instead of Sprite2D
	#var animated_sprite = AnimatedSprite2D.new()
	#animated_sprite.name = "AnimatedSprite2D"
	#placeholder.add_child(animated_sprite)
	#animated_sprite.owner = root
	#
	## Add hover effect animator (optional)
	#var animator = AnimationPlayer.new()
	#animator.name = "HoverEffect"
	#placeholder.add_child(animator)
	#animator.owner = root
	#
	## Add availability indicator (also animated for status effects)
	#var indicator = AnimatedSprite2D.new()
	#indicator.name = "AvailabilityIndicator"
	#indicator.position = Vector2(20, -20)
	#indicator.scale = Vector2(0.5, 0.5)
	#placeholder.add_child(indicator)
	#indicator.owner = root
	#
	#print("   📍 Added animated placeholder: %s (%s) at %s" % [placeholder_name, placeholder_type, str(pos)])
#
## ============================================================================
## DIALOGUE SYSTEMS
## ============================================================================
#func _add_dialogue_systems(parent: Node):
	#"""Add dialogue systems container"""
	#var dialogue_systems = Node.new()
	#dialogue_systems.name = "DialogueSystems"
	#parent.add_child(dialogue_systems)
	#dialogue_systems.owner = parent
	#
	## Add dialogue system nodes
	#var messenger_system = Node.new()
	#messenger_system.name = "MessengerDialogueSystem"
	#dialogue_systems.add_child(messenger_system)
	#messenger_system.owner = parent
	#
	#var unit_system = Node.new()
	#unit_system.name = "UnitDialogueSystem"
	#dialogue_systems.add_child(unit_system)
	#unit_system.owner = parent
	#
	#var merchant_system = Node.new()
	#merchant_system.name = "MerchantDialogueSystem"
	#dialogue_systems.add_child(merchant_system)
	#merchant_system.owner = parent
	#
	#print("   💬 Added dialogue systems container")
#
## ============================================================================
## STORY MAP CONTROLLER
## ============================================================================
#func _add_story_map_controller(parent: Node):
	#"""Add your existing story map controller"""
	#var controller = Node2D.new()
	#controller.name = "StoryMapController"
	#parent.add_child(controller)
	#controller.owner = parent
	#
	#print("   🎮 Added story map controller")
#
## ============================================================================
## BONUS: SCRIPT ATTACHMENT HELPER
## ============================================================================
#func _run_attach_scripts():
	#"""Optional: Run this separately to attach scripts to the created scene"""
	#print("🔧 To attach scripts:")
	#print("   1. StoryMapUIController → Add the StoryMapUIController script")
	#print("   2. Each placeholder → Add the StoryMapPlaceholder script")
	#print("   3. MessengerDialogueSystem → Scripts/story/dialogue/Messengers/MessengerDialogueSystem.gd")
	#print("   4. UnitDialogueSystem → Scripts/story/dialogue/UnitDialogue/UnitDialogueSystem.gd")
	#print("   5. MerchantDialogueSystem → Scripts/story/dialogue/Merchants/MerchantDialogueSystem.gd")
	#print("   6. StoryMapController → Your existing controller script")
#
## ============================================================================
## BONUS: NODEPATH SETUP HELPER
## ============================================================================
#func print_nodepath_setup():
	#"""Print the NodePaths you need to set in StoryMapUIController"""
	#print("🔗 NodePath setup for StoryMapUIController:")
	#print("   UI References:")
	#print("     map_view_panel: 'MapViewPanel'")
	#print("     dialogue_panel: 'DialoguePanel'")
	#print("     character_info_panel: 'CharacterInfoPanel'")
	#print("     character_name_label: 'DialoguePanel/DialogueBackground/CharacterName'")
	#print("     character_portrait: 'DialoguePanel/DialogueBackground/CharacterPortrait'")
	#print("     dialogue_text_label: 'DialoguePanel/DialogueBackground/DialogueText'")
	#print("     options_container: 'DialoguePanel/DialogueBackground/OptionsContainer'")
	#print("     close_dialogue_button: 'DialoguePanel/DialogueBackground/CloseButton'")
	#print("     info_name_label: 'CharacterInfoPanel/InfoBackground/InfoName'")
	#print("     info_portrait: 'CharacterInfoPanel/InfoBackground/InfoPortrait'")
	#print("     info_description_label: 'CharacterInfoPanel/InfoBackground/InfoDescription'")
	#print("     info_close_button: 'CharacterInfoPanel/InfoBackground/InfoCloseButton'")
	#print("")
	#print("   System References:")
	#print("     messenger_system_path: '../DialogueSystems/MessengerDialogueSystem'")
	#print("     unit_system_path: '../DialogueSystems/UnitDialogueSystem'")
	#print("     merchant_system_path: '../DialogueSystems/MerchantDialogueSystem'")
