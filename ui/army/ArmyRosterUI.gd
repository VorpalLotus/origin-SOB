# === ARMY ROSTER UI - OPTIMIZED IMPLEMENTATION ===
# ArmyRosterUI.gd - Main army roster interface
# Loads once, filters by visibility (no rebuilding)

extends Control
class_name ArmyRosterUI

# =============================================================================
# NODE REFERENCES - AUTO-GENERATED
# =============================================================================
@onready var title_label: Label = $MainContainer/HeaderContainer/TitleLabel
@onready var close_button: Button = $MainContainer/HeaderContainer/CloseButton
@onready var unit_list_container: VBoxContainer = $MainContainer/ContentContainer/RosterPanel/RosterContainer/RosterScrollContainer/UnitListContainer
@onready var character_sheet_container: Panel = $MainContainer/ContentContainer/CharacterSheetContainer
@onready var character_sheet_content: Control = $MainContainer/ContentContainer/CharacterSheetContainer/CharacterSheetContent

# Filter buttons
@onready var show_all_button: Button = $MainContainer/ContentContainer/RosterPanel/RosterContainer/FilterContainer/ShowAllButton
@onready var show_alive_button: Button = $MainContainer/ContentContainer/RosterPanel/RosterContainer/FilterContainer/ShowAliveButton
@onready var show_dead_button: Button = $MainContainer/ContentContainer/RosterPanel/RosterContainer/FilterContainer/ShowDeadButton

# =============================================================================
# STATE
# =============================================================================
@export var unit_item_scene: PackedScene
@export var character_sheet_scene: PackedScene
var current_filter: String = "all"
var army_manager: Node
var current_character_sheet: CharacterSheet
var roster_loaded: bool = false
var unit_items: Dictionary = {}  # unit_id -> UnitListItem mapping

# =============================================================================
# SIGNALS
# =============================================================================
signal unit_selected(unit_id: String)
signal roster_closed()

# =============================================================================
# INITIALIZATION
# =============================================================================
func _ready():
	print("🚀 ArmyRosterUI: _ready() called")
	print("ArmyRosterUI: Initializing...")
	
	# ADDED: Set process mode for pause compatibility
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	
	# Validate exported scenes
	_validate_exported_scenes()
	
	# Get ArmyManager (autoloaded)
	army_manager = get_node("/root/ArmyManager")
	print("🎯 ArmyManager found: %s" % (army_manager != null))
	
	if not army_manager:
		push_error("ArmyRosterUI: ArmyManager not found!")
		return
	
	_setup_ui()
	_connect_signals()
	print("✅ ArmyRosterUI: _ready() complete")
	
func _validate_exported_scenes():
	"""Validate that required scenes are assigned"""
	if not unit_item_scene:
		push_error("ArmyRosterUI: unit_item_scene is not assigned! Please assign UnitListItem.tscn in the inspector.")
	
	if not character_sheet_scene:
		push_error("ArmyRosterUI: character_sheet_scene is not assigned! Please assign CharacterSheet.tscn in the inspector.")

func _setup_ui():
	"""Setup initial UI state"""
	character_sheet_container.visible = false
	_update_filter_buttons("all")
	title_label.text = "Army Roster"

func _connect_signals():
	"""Connect UI signals"""
	close_button.pressed.connect(_on_close_pressed)
	show_all_button.pressed.connect(func(): _set_filter("all"))
	show_alive_button.pressed.connect(func(): _set_filter("alive"))
	show_dead_button.pressed.connect(func(): _set_filter("dead"))

# =============================================================================
# ROSTER MANAGEMENT - LOAD ONCE APPROACH
# =============================================================================

func refresh_roster():
	"""Called by UnifiedUIManager when menu opens"""
	print("📞 ArmyRosterUI: refresh_roster() called")
	show_roster()

func _create_unit_item(unit_id: String):
	"""Create unit item from ArmyManager data - called once per unit"""
	print("🏗️ _create_unit_item() called for: %s" % unit_id)
	
	if not unit_item_scene:
		print("❌ ArmyRosterUI: Unit item scene not loaded")
		return
	
	print("📦 Instantiating unit item scene...")
	var unit_item = unit_item_scene.instantiate() as UnitListItem
	if not unit_item:
		print("❌ ArmyRosterUI: Failed to instantiate unit item for %s" % unit_id)
		return
	
	print("✅ Unit item instantiated successfully")
	
	# Add to tree FIRST, then setup
	print("➕ Adding to unit_list_container...")
	unit_list_container.add_child(unit_item)
	print("✅ Added to tree, child count now: %d" % unit_list_container.get_child_count())
	
	# Setup after it's in the tree (so @onready has fired)
	print("⚙️ Calling setup_unit()...")
	unit_item.setup_unit(unit_id, army_manager)
	print("✅ setup_unit() complete")
	
	# Connect signals
	print("🔗 Connecting signals...")
	unit_item.unit_clicked.connect(_on_unit_clicked)
	print("✅ Signals connected")
	
	# Store reference for filtering
	unit_items[unit_id] = unit_item
	print("💾 Stored in unit_items dictionary")
	print("🏗️ _create_unit_item() complete for: %s" % unit_id)


func _set_filter(filter_type: String):
	"""Set roster filter - no rebuilding, just visibility changes"""
	current_filter = filter_type
	_update_filter_buttons(filter_type)
	_apply_filter()
func _apply_filter():
	"""Apply current filter by showing/hiding existing unit items"""
	print("🔍 _apply_filter() called")
	print("🔍 Current filter: %s" % current_filter)
	print("🔍 roster_loaded: %s" % roster_loaded)
	
	if not roster_loaded:
		print("🔍 Roster not loaded, returning early")
		return
	
	print("🔍 ArmyRosterUI: Applying filter: %s" % current_filter)
	print("🔍 unit_items.size(): %d" % unit_items.size())
	
	var visible_count = 0
	
	for unit_id in unit_items.keys():
		var unit_item = unit_items[unit_id]
		var should_show = _unit_matches_filter(unit_id)
		
		print("🔍 Unit %s: should_show=%s" % [unit_id, should_show])
		unit_item.visible = should_show
		if should_show:
			visible_count += 1
	
	print("👁️ ArmyRosterUI: Showing %d units" % visible_count)
	print("🔍 _apply_filter() complete")
func _on_visibility_changed():
	"""Track when visibility changes"""
	print("👁️ ArmyRosterUI visibility changed to: %s" % visible)
	if visible:
		print("👁️ Menu is now visible - checking if roster should load...")
		if not roster_loaded:
			print("👁️ Roster not loaded, calling _load_roster()...")
			_load_roster()


func _unit_matches_filter(unit_id: String) -> bool:
	"""Check if unit matches current filter"""
	match current_filter:
		"all":
			return true
		"alive":
			return army_manager.is_alive(unit_id)
		"dead":
			return not army_manager.is_alive(unit_id)
		_:
			return true

func _update_filter_buttons(active_filter: String):
	"""Update filter button visual states"""
	show_all_button.modulate = Color.WHITE if active_filter == "all" else Color.GRAY
	show_alive_button.modulate = Color.WHITE if active_filter == "alive" else Color.GRAY
	show_dead_button.modulate = Color.WHITE if active_filter == "dead" else Color.GRAY

func _clear_roster():
	"""Clear all unit items - only used when completely rebuilding"""
	for child in unit_list_container.get_children():
		child.queue_free()
	
	unit_items.clear()
	roster_loaded = false

# =============================================================================
# CHARACTER SHEET MANAGEMENT
# =============================================================================
func _show_character_sheet(unit_id: String):
	"""Show character sheet for selected unit"""
	# Clear existing sheet
	if current_character_sheet and is_instance_valid(current_character_sheet):
		current_character_sheet.queue_free()
		current_character_sheet = null
	
	# Clear any remaining children
	for child in character_sheet_content.get_children():
		child.queue_free()
	
	if not character_sheet_scene:
		print("❌ ArmyRosterUI: Character sheet scene not loaded")
		return
	
	# Create new character sheet
	current_character_sheet = character_sheet_scene.instantiate() as CharacterSheet
	if not current_character_sheet:
		print("❌ ArmyRosterUI: Failed to instantiate character sheet")
		return
	
	# Add to tree first
	character_sheet_content.add_child(current_character_sheet)
	
	# Let the character sheet fetch its own data
	current_character_sheet.call_deferred("setup_character", unit_id, army_manager)
	
	# Show container
	character_sheet_container.visible = true

# =============================================================================
# EVENT HANDLERS
# =============================================================================
func _on_close_pressed():
	"""Handle close button press - properly integrated with MenuManager"""
	# Option 1: Use EventBus to request close (recommended)
	if EventBus.has_signal("menu_close_requested"):
		EventBus.menu_close_requested.emit()
	else:
		# Fallback: try to get MenuManager directly
		var menu_manager = get_node_or_null("/root/MenuManager")
		if menu_manager:
			menu_manager.close_current_menu()
		else:
			# Last resort: close directly but warn
			print("⚠️ MenuManager not found, closing directly")
			hide()
	
	# Still emit your signal for any listeners
	roster_closed.emit()

func _on_unit_clicked(unit_id: String):
	"""Handle unit selection"""
	print("👤 ArmyRosterUI: Unit selected: %s" % unit_id)
	unit_selected.emit(unit_id)
	_show_character_sheet(unit_id)

# =============================================================================
# PUBLIC API
# =============================================================================
func show_roster():
	"""Show the army roster - loads data if first time"""
	print("👁️ ArmyRosterUI: show_roster() called")
	print("👁️ Current visibility: %s" % visible)
	print("👁️ Roster loaded: %s" % roster_loaded)
	
	show()
	_load_roster()  # Only loads if not already loaded
	print("👁️ ArmyRosterUI: show_roster() complete")

# 4. ADD DETAILED TRACE TO _load_roster()
func _load_roster():
	"""Load all units once - called only when roster is first opened"""
	print("🔄 ArmyRosterUI: _load_roster() called")
	print("🔄 roster_loaded flag: %s" % roster_loaded)
	
	if roster_loaded:
		print("📋 Roster already loaded, returning early")
		return
	
	print("🔄 ArmyRosterUI: Loading roster (one-time load)")
	
	if not army_manager:
		print("⚠️ ArmyRosterUI: No ArmyManager available")
		return
	
	print("🎯 ArmyManager is valid, calling get_recruited_units()")
	
	# Get all recruited units
	var recruited_units = army_manager.get_recruited_units()
	print("📊 get_recruited_units() returned: %s" % str(recruited_units))
	print("📊 Unit count: %d" % recruited_units.size())
	
	if recruited_units.is_empty():
		print("⚠️ No units to load!")
		roster_loaded = true
		return
	
	# Create unit items for all units
	print("🏗️ Creating unit items...")
	for unit_id in recruited_units:
		print("👤 Processing unit: %s" % unit_id)
		_create_unit_item(unit_id)
	
	roster_loaded = true
	print("✅ ArmyRosterUI: Loaded %d units" % recruited_units.size())
	print("💾 unit_items dictionary size: %d" % unit_items.size())
	
	# Apply initial filter
	print("🔍 Applying initial filter...")
	_apply_filter()
	print("🔄 _load_roster() complete")

func hide_roster():
	"""Hide the army roster"""
	hide()

func force_reload():
	"""Force complete reload of roster data - use only if army data changes"""
	print("🔄 ArmyRosterUI: Forcing complete reload")
	_clear_roster()
	if visible:
		_load_roster()

func get_roster_stats() -> Dictionary:
	"""Get current roster statistics"""
	if not army_manager:
		return {}
	
	return army_manager.get_roster_stats()

func get_visible_unit_count() -> int:
	"""Get count of currently visible units"""
	var count = 0
	for unit_item in unit_items.values():
		if unit_item.visible:
			count += 1
	return count

func debug_ui_state():
	"""Debug the current UI state and ArmyManager connection"""
	print("=== ARMY ROSTER UI DEBUG ===")
	print("ArmyManager: %s" % ("Found" if army_manager else "NULL"))
	print("Unit item scene: %s" % ("Loaded" if unit_item_scene else "NULL"))
	print("Character sheet scene: %s" % ("Loaded" if character_sheet_scene else "NULL"))
	print("Current filter: %s" % current_filter)
	print("Roster loaded: %s" % roster_loaded)
	print("Total unit items: %d" % unit_items.size())
	print("Visible unit items: %d" % get_visible_unit_count())
	
	# Check node references
	var node_status = {
		"title_label": title_label != null,
		"close_button": close_button != null,
		"unit_list_container": unit_list_container != null,
		"character_sheet_container": character_sheet_container != null,
		"character_sheet_content": character_sheet_content != null,
		"show_all_button": show_all_button != null,
		"show_alive_button": show_alive_button != null,
		"show_dead_button": show_dead_button != null
	}
	
	print("Node references:")
	for node_name in node_status.keys():
		var status = "OK" if node_status[node_name] else "NULL"
		print("  %s: %s" % [node_name, status])
	
	if army_manager:
		print("ArmyManager stats: %s" % str(army_manager.get_roster_stats()))
		var recruited_units = army_manager.get_recruited_units()
		print("Recruited units (%d): %s" % [recruited_units.size(), str(recruited_units)])
	
	print("Unit visibility breakdown:")
	for unit_id in unit_items.keys():
		var unit_item = unit_items[unit_id]
		var is_alive = army_manager.is_alive(unit_id) if army_manager else "unknown"
		print("  %s: visible=%s, alive=%s" % [unit_id, unit_item.visible, is_alive])
	
	print("============================")

# Call this method to debug issues
func _input(event):
	"""Debug input handler - press F12 to debug"""
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F12:
			debug_ui_state()
func cleanup():
	"""Called by UnifiedUIManager when menu closes"""
	# Clear character sheet
	if current_character_sheet and is_instance_valid(current_character_sheet):
		current_character_sheet.queue_free()
		current_character_sheet = null
	
	# Hide character sheet container
	character_sheet_container.visible = false
	
	print("🧹 ArmyRosterUI: Cleanup complete")
