# ============================================================================
# STEP 3: PLACEHOLDER MANAGER - PlaceholderManager.gd
# ============================================================================
# Handles all unit placeholder logic
extends Node
class_name PlaceholderManager

signal unit_selected(unit_id: String)
signal placeholder_visibility_changed(visible_count: int, total_count: int)

var army_manager: Node
var placeholders: Array[UnitStoryMapPlaceholder] = []
var alive_unit_ids: Array[String] = []
var interaction_enabled: bool = true

func _ready():
	print("PlaceholderManager: Initializing...")
	call_deferred("_setup_placeholder_system")

func _setup_placeholder_system():
	"""Setup the placeholder system"""
	_connect_to_army_manager()
	_collect_placeholders()
	_connect_placeholder_signals()
	_update_placeholder_visibility()

func _connect_to_army_manager():
	"""Connect to army manager signals"""
	if not army_manager:
		army_manager = ArmyManager
	
	if army_manager:
		if army_manager.has_signal("unit_recruited"):
			if not army_manager.unit_recruited.is_connected(_on_unit_recruited):
				army_manager.unit_recruited.connect(_on_unit_recruited)
		
		if army_manager.has_signal("unit_died"):
			if not army_manager.unit_died.is_connected(_on_unit_died):
				army_manager.unit_died.connect(_on_unit_died)
		
		if army_manager.has_signal("unit_revived"):
			if not army_manager.unit_revived.is_connected(_on_unit_revived):
				army_manager.unit_revived.connect(_on_unit_revived)
		
		_refresh_alive_units_cache()
		print("PlaceholderManager: Connected to ArmyManager")


func _collect_placeholders():
	"""Find all placeholders in the scene"""
	placeholders.clear()
	var found_placeholders = get_tree().get_nodes_in_group("unit_story_map_placeholder")
	
	for placeholder in found_placeholders:
		if placeholder is UnitStoryMapPlaceholder:
			placeholders.append(placeholder)
	
	print("PlaceholderManager: Found %d placeholders" % placeholders.size())

func _connect_placeholder_signals():
	"""Connect to all placeholder signals"""
	for placeholder in placeholders:
		if not placeholder.unit_placeholder_selected.is_connected(_on_placeholder_selected):
			placeholder.unit_placeholder_selected.connect(_on_placeholder_selected)

func _refresh_alive_units_cache():
	"""Refresh alive units from army manager"""
	alive_unit_ids.clear()
	
	if not army_manager:
		return
	
	if army_manager.has_method("get_available_units"):
		alive_unit_ids = army_manager.get_available_units()
	elif army_manager.has_method("get_recruited_units"):
		var recruited = army_manager.get_recruited_units()
		for unit_id in recruited:
			if army_manager.has_method("is_alive") and army_manager.is_alive(unit_id):
				alive_unit_ids.append(unit_id)
			else:
				alive_unit_ids.append(unit_id)
	
	print("PlaceholderManager: %d alive units cached" % alive_unit_ids.size())

func _update_placeholder_visibility():
	"""Update which placeholders should be visible"""
	var visible_count = 0
	
	for placeholder in placeholders:
		var should_be_visible = _should_placeholder_be_visible(placeholder)
		placeholder.set_enabled(should_be_visible and interaction_enabled)
		
		if should_be_visible:
			visible_count += 1
	
	placeholder_visibility_changed.emit(visible_count, placeholders.size())
	print("PlaceholderManager: %d/%d placeholders visible" % [visible_count, placeholders.size()])

func _should_placeholder_be_visible(placeholder: UnitStoryMapPlaceholder) -> bool:
	"""Check if placeholder should be visible"""
	if not placeholder.has_valid_dialogue_data():
		return false
	
	var unit_id = placeholder.get_unit_id()
	if unit_id.is_empty():
		return false
	
	if not army_manager:
		return true
	
	return unit_id in alive_unit_ids and placeholder.is_available()

func _on_placeholder_selected(dialogue_resource: UnitDialogueResource):
	"""Handle placeholder selection"""
	if not dialogue_resource or not interaction_enabled:
		return
	
	var unit_id = dialogue_resource.dialogue_id
	print("PlaceholderManager: Unit selected - %s" % unit_id)
	unit_selected.emit(unit_id)

func _on_unit_recruited(unit_id: String, source: String = ""):
	"""Handle unit recruitment"""
	print("PlaceholderManager: Unit recruited - %s" % unit_id)
	call_deferred("_refresh_alive_units_cache")
	call_deferred("_update_placeholder_visibility")

func _on_unit_died(unit_id: String, cause: String = "", last_attacker: String = ""): #unit cant be acessed to this point if they are dead that would remove the unit from the map so this is redundent
	"""Handle unit death"""
	print("PlaceholderManager: Unit died - %s" % unit_id)
	call_deferred("_refresh_alive_units_cache")
	call_deferred("_update_placeholder_visibility")

func _on_unit_revived(unit_id: String, method: String = ""):
	"""Handle unit revival"""
	print("PlaceholderManager: Unit revived - %s" % unit_id)
	call_deferred("_refresh_alive_units_cache")
	call_deferred("_update_placeholder_visibility")

func set_interaction_enabled(enabled: bool):
	"""Enable/disable placeholder interactions"""
	interaction_enabled = enabled
	_update_placeholder_visibility()

func refresh_visibility():
	"""Public method to refresh visibility"""
	_refresh_alive_units_cache()
	_update_placeholder_visibility()

func get_placeholder_by_unit_id(unit_id: String) -> UnitStoryMapPlaceholder:
	"""Get placeholder by unit ID"""
	for placeholder in placeholders:
		if placeholder.get_unit_id() == unit_id:
			return placeholder
	return null
