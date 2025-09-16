# ============================================================================
# UNIT CONTEXT MENU GENERATOR TOOL
# ============================================================================
# Place this script in addons/unit_menu_generator/plugin.cfg and create as editor plugin
# Or run as @tool script in the editor

@tool
extends EditorScript

# ============================================================================
# CONFIGURATION
# ============================================================================
const SAVE_PATH = "res://scenes/ui/UnitContextMenu.tscn"
const SCRIPT_PATH = "res://scripts/ui/UnitContextMenu.gd"

# ============================================================================
# MAIN GENERATION FUNCTION
# ============================================================================
func _run():
	print("=== UNIT CONTEXT MENU GENERATOR ===")
	
	# Create the scene
	var scene = _create_unit_context_menu_scene()
	
	# Save the scene
	var result = _save_scene(scene, SAVE_PATH)
	
	if result == OK:
		print("✅ UnitContextMenu scene created successfully!")
		print("📁 Saved to: %s" % SAVE_PATH)
		print("📝 Don't forget to attach the script: %s" % SCRIPT_PATH)
	else:
		print("❌ Failed to save scene: Error %d" % result)
	
	print("====================================")

# ============================================================================
# SCENE CREATION
# ============================================================================
func _create_unit_context_menu_scene() -> PackedScene:
	"""Create the complete UnitContextMenu scene structure"""
	
	# Root node - Control
	var root = Control.new()
	root.name = "UnitContextMenu"
	root.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	root.custom_minimum_size = Vector2(300, 400)
	
	# Background Panel
	var background_panel = _create_background_panel()
	root.add_child(background_panel, true)
	background_panel.owner = root
	
	# Main VBox Container
	var main_vbox = _create_main_container()
	root.add_child(main_vbox, true)
	main_vbox.owner = root
	
	# Unit Info Section
	var unit_info_container = _create_unit_info_section()
	main_vbox.add_child(unit_info_container, true)
	unit_info_container.owner = root
	
	# Set owners for unit info children
	for child in unit_info_container.get_children():
		child.owner = root
	
	# Button Section
	var button_container = _create_button_section()
	main_vbox.add_child(button_container, true)
	button_container.owner = root
	
	# Set owners for button children
	for child in button_container.get_children():
		child.owner = root
	
	# Create PackedScene
	var packed_scene = PackedScene.new()
	packed_scene.pack(root)
	
	return packed_scene

func _create_background_panel() -> Panel:
	"""Create the background panel"""
	var panel = Panel.new()
	panel.name = "BackgroundPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	# Create a simple theme for the panel
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = Color(0.2, 0.2, 0.2, 0.9)  # Dark semi-transparent
	style_box.border_width_left = 2
	style_box.border_width_right = 2
	style_box.border_width_top = 2
	style_box.border_width_bottom = 2
	style_box.border_color = Color(0.6, 0.6, 0.6, 1.0)  # Gray border
	style_box.corner_radius_top_left = 8
	style_box.corner_radius_top_right = 8
	style_box.corner_radius_bottom_left = 8
	style_box.corner_radius_bottom_right = 8
	
	# Apply the style
	var theme = Theme.new()
	theme.set_stylebox("panel", "Panel", style_box)
	panel.theme = theme
	
	return panel

func _create_main_container() -> VBoxContainer:
	"""Create the main VBox container"""
	var vbox = VBoxContainer.new()
	vbox.name = "VBox"
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 10)
	
	# Add margins
	var margin_container = MarginContainer.new()
	margin_container.add_theme_constant_override("margin_left", 15)
	margin_container.add_theme_constant_override("margin_right", 15)
	margin_container.add_theme_constant_override("margin_top", 15)
	margin_container.add_theme_constant_override("margin_bottom", 15)
	
	return vbox

func _create_unit_info_section() -> VBoxContainer:
	"""Create the unit info section"""
	var container = VBoxContainer.new()
	container.name = "UnitInfoContainer"
	container.add_theme_constant_override("separation", 8)
	
	# Unit Portrait
	var portrait = TextureRect.new()
	portrait.name = "UnitPortrait"
	portrait.custom_minimum_size = Vector2(64, 64)
	portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	container.add_child(portrait, true)
	
	# Unit Name Label
	var name_label = Label.new()
	name_label.name = "UnitNameLabel"
	name_label.text = "Unit Name"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", Color.WHITE)
	container.add_child(name_label, true)
	
	# Unit Class Label
	var class_label = Label.new()
	class_label.name = "UnitClassLabel"
	class_label.text = "Class (Lv.1)"
	class_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	class_label.add_theme_font_size_override("font_size", 14)
	class_label.add_theme_color_override("font_color", Color.LIGHT_GRAY)
	container.add_child(class_label, true)
	
	# Separator
	var separator = HSeparator.new()
	separator.add_theme_constant_override("separation", 2)
	container.add_child(separator, true)
	
	return container

func _create_button_section() -> VBoxContainer:
	"""Create the button section"""
	var container = VBoxContainer.new()
	container.name = "ButtonContainer"
	container.add_theme_constant_override("separation", 5)
	
	# Button configurations
	var button_configs = [
		{"name": "DialogueButton", "text": "💬 Talk", "color": Color.LIGHT_BLUE},
		{"name": "EquipmentButton", "text": "⚔️ Equipment", "color": Color.ORANGE},
		{"name": "BondButton", "text": "💝 Bonds", "color": Color.PINK},
		{"name": "ScionAwakeningButton", "text": "✨ Awakening", "color": Color.GOLD},
		{"name": "CloseButton", "text": "❌ Close", "color": Color.LIGHT_GRAY}
	]
	
	for config in button_configs:
		var button = _create_styled_button(config.name, config.text, config.color)
		container.add_child(button, true)
	
	return container

func _create_styled_button(button_name: String, button_text: String, color: Color) -> Button:
	"""Create a styled button"""
	var button = Button.new()
	button.name = button_name
	button.text = button_text
	button.custom_minimum_size = Vector2(0, 40)
	
	# Create button theme
	var theme = Theme.new()
	
	# Normal state
	var normal_style = StyleBoxFlat.new()
	normal_style.bg_color = color * 0.7
	normal_style.border_width_left = 1
	normal_style.border_width_right = 1
	normal_style.border_width_top = 1
	normal_style.border_width_bottom = 1
	normal_style.border_color = color
	normal_style.corner_radius_top_left = 4
	normal_style.corner_radius_top_right = 4
	normal_style.corner_radius_bottom_left = 4
	normal_style.corner_radius_bottom_right = 4
	
	# Hover state
	var hover_style = normal_style.duplicate()
	hover_style.bg_color = color * 0.9
	
	# Pressed state
	var pressed_style = normal_style.duplicate()
	pressed_style.bg_color = color * 0.5
	
	# Disabled state
	var disabled_style = normal_style.duplicate()
	disabled_style.bg_color = Color.GRAY * 0.5
	disabled_style.border_color = Color.GRAY
	
	# Apply styles
	theme.set_stylebox("normal", "Button", normal_style)
	theme.set_stylebox("hover", "Button", hover_style)
	theme.set_stylebox("pressed", "Button", pressed_style)
	theme.set_stylebox("disabled", "Button", disabled_style)
	
	# Font color
	theme.set_color("font_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color.DARK_GRAY)
	
	button.theme = theme
	
	return button

# ============================================================================
# SAVE FUNCTIONALITY
# ============================================================================
func _save_scene(scene: PackedScene, path: String) -> int:
	"""Save the scene to disk"""
	# Ensure directory exists
	var dir = path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.open("res://").make_dir_recursive(dir)
		print("📁 Created directory: %s" % dir)
	
	# Save the scene
	var result = ResourceSaver.save(scene, path)
	
	if result == OK:
		print("💾 Scene saved successfully")
		
		# Also generate the script file
		_generate_script_file()
	else:
		print("❌ Failed to save scene: %s" % result)
	
	return result

func _generate_script_file():
	"""Generate the UnitContextMenu.gd script file"""
	var script_content = _get_script_template()
	
	# Ensure script directory exists
	var script_dir = SCRIPT_PATH.get_base_dir()
	if not DirAccess.dir_exists_absolute(script_dir):
		DirAccess.open("res://").make_dir_recursive(script_dir)
	
	# Write script file
	var file = FileAccess.open(SCRIPT_PATH, FileAccess.WRITE)
	if file:
		file.store_string(script_content)
		file.close()
		print("📝 Script template saved to: %s" % SCRIPT_PATH)
	else:
		print("❌ Failed to save script template")

func _get_script_template() -> String:
	"""Get the script template content"""
	return '''# ============================================================================
# UNIT CONTEXT MENU - Generated by UnitContextMenu Generator Tool
# ============================================================================
extends Control
class_name UnitContextMenu

# ============================================================================
# SIGNALS
# ============================================================================
signal menu_closed()

# ============================================================================
# SYSTEM REFERENCES
# ============================================================================
var menu_manager: MenuManager
var dialogue_manager: DialogueManager
var equipment_manager: EquipmentMenuManager

# ============================================================================
# UI REFERENCES
# ============================================================================
@onready var background_panel: Panel = $BackgroundPanel
@onready var unit_info_container: VBoxContainer = $VBox/UnitInfoContainer
@onready var unit_name_label: Label = $VBox/UnitInfoContainer/UnitNameLabel
@onready var unit_class_label: Label = $VBox/UnitInfoContainer/UnitClassLabel
@onready var unit_portrait: TextureRect = $VBox/UnitInfoContainer/UnitPortrait

@onready var button_container: VBoxContainer = $VBox/ButtonContainer
@onready var dialogue_button: Button = $VBox/ButtonContainer/DialogueButton
@onready var equipment_button: Button = $VBox/ButtonContainer/EquipmentButton
@onready var bond_button: Button = $VBox/ButtonContainer/BondButton
@onready var awakening_button: Button = $VBox/ButtonContainer/ScionAwakeningButton
@onready var close_button: Button = $VBox/ButtonContainer/CloseButton

# ============================================================================
# STATE
# ============================================================================
var current_unit_id: String = ""
var unit_data: Dictionary = {}

# ============================================================================
# INITIALIZATION
# ============================================================================
func _ready():
	_setup_ui()
	_connect_signals()
	visible = false

func _setup_ui():
	"""Setup UI appearance and behavior"""
	mouse_filter = Control.MOUSE_FILTER_STOP
	if background_panel:
		background_panel.mouse_filter = Control.MOUSE_FILTER_STOP

func _connect_signals():
	"""Connect button signals"""
	if dialogue_button:
		dialogue_button.pressed.connect(_on_dialogue_pressed)
	if equipment_button:
		equipment_button.pressed.connect(_on_equipment_pressed)
	if bond_button:
		bond_button.pressed.connect(_on_bond_pressed)
	if awakening_button:
		awakening_button.pressed.connect(_on_awakening_pressed)
	if close_button:
		close_button.pressed.connect(_on_close_pressed)

# ============================================================================
# PUBLIC API
# ============================================================================
func show_menu_for_unit(unit_id: String, system_refs: Dictionary = {}):
	"""Show menu for specific unit with system references"""
	if unit_id.is_empty():
		return false
	
	current_unit_id = unit_id
	
	# Store system references
	menu_manager = system_refs.get("menu_manager", null)
	dialogue_manager = system_refs.get("dialogue_manager", null)
	equipment_manager = system_refs.get("equipment_manager", null)
	
	# TODO: Load unit data and update display
	_update_unit_display()
	
	visible = true
	return true

func close_menu():
	"""Close the menu"""
	visible = false
	current_unit_id = ""
	unit_data.clear()
	menu_closed.emit()
	call_deferred("queue_free")

# ============================================================================
# BUTTON HANDLERS - TODO: Implement these
# ============================================================================
func _on_dialogue_pressed():
	print("Dialogue requested for: ", current_unit_id)
	# TODO: Implement dialogue logic
	close_menu()

func _on_equipment_pressed():
	print("Equipment requested for: ", current_unit_id)
	# TODO: Implement equipment logic
	close_menu()

func _on_bond_pressed():
	print("Bond requested for: ", current_unit_id)
	# TODO: Implement bond logic
	close_menu()

func _on_awakening_pressed():
	print("Awakening requested for: ", current_unit_id)
	# TODO: Implement awakening logic
	close_menu()

func _on_close_pressed():
	close_menu()

# ============================================================================
# PRIVATE METHODS - TODO: Implement these
# ============================================================================
func _update_unit_display():
	"""Update unit info display"""
	if unit_name_label:
		unit_name_label.text = current_unit_id.replace("_", " ").capitalize()
	
	if unit_class_label:
		unit_class_label.text = "Unknown Class"
	
	# TODO: Load actual unit data and populate UI

# ============================================================================
# INPUT HANDLING
# ============================================================================
func _input(event: InputEvent):
	if not visible:
		return
	
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			close_menu()
			get_viewport().set_input_as_handled()

# ============================================================================
# STATIC HELPER
# ============================================================================
static func create_unit_menu(unit_id: String, parent_node: Node, system_refs: Dictionary = {}) -> UnitContextMenu:
	"""Static helper to create and show unit menu"""
	var menu_scene = preload("res://scenes/ui/UnitContextMenu.tscn")
	var menu_instance = menu_scene.instantiate()
	
	parent_node.add_child(menu_instance)
	menu_instance.show_menu_for_unit(unit_id, system_refs)
	
	return menu_instance
'''

# ============================================================================
# USAGE INSTRUCTIONS
# ============================================================================
# To use this tool:
# 1. Copy this script to your project
# 2. In Godot editor, go to File > Run Script
# 3. Select this script and run it
# 4. The tool will create:
#    - UnitContextMenu.tscn scene file
#    - UnitContextMenu.gd script template
# 5. Attach the script to the scene
# 6. Customize the script as needed

# Alternative: Create as Editor Plugin
# 1. Create addons/unit_menu_generator/ folder
# 2. Create plugin.cfg:
#    [plugin]
#    name="Unit Menu Generator"
#    description="Generates UnitContextMenu scenes"
#    author="Your Name"
#    version="1.0"
#    script="plugin.gd"
# 3. Create plugin.gd with this content wrapped in EditorPlugin class
