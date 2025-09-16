
# =============================================================================
# UPDATED DROPDOWN MANAGER
# =============================================================================

class_name BondInteractionDropdown
extends Node

signal interaction_selected(interaction_type: String)

@export var dropdown: OptionButton
var visible_state: bool = false

func update_options_dynamically(available_options: Array[String], heart_costs: Dictionary, blocked_reasons: Dictionary = {}) -> void:
	dropdown.clear()
	dropdown.add_item("Select Interaction...")
	
	# Add available options
	for option in available_options:
		var cost = heart_costs.get(option, 1)
		var label = "%s (%d ♥)" % [option.capitalize(), cost]
		dropdown.add_item(label)
	
	# Add blocked options (grayed out)
	for option in heart_costs:
		if not available_options.has(option) and blocked_reasons.has(option):
			var cost = heart_costs.get(option, 1)
			var reason = blocked_reasons[option]
			var label = "%s (%d ♥) - %s" % [option.capitalize(), cost, _format_block_reason(reason)]
			var index = dropdown.get_item_count()
			dropdown.add_item(label)
			dropdown.set_item_disabled(index, true)
	
	dropdown.selected = 0
	dropdown.visible = true
	visible_state = true

func _format_block_reason(reason: String) -> String:
	"""Format blocking reason for display"""
	match reason:
		"bond_level_too_low": return "Bond too low"
		"not_sexually_compatible": return "Not compatible"
		"insufficient_hearts": return "No hearts"
		"requires_enemy_target": return "Enemies only"
		"requires_ally_target": return "Allies only"
		_: return "Blocked"

func toggle_dropdown() -> void:
	visible_state = !visible_state
	dropdown.visible = visible_state
	if visible_state:
		dropdown.selected = 0
		dropdown.grab_focus()

func hide_dropdown() -> void:
	dropdown.visible = false
	visible_state = false

func _ready():
	if dropdown:
		dropdown.item_selected.connect(_on_dropdown_selected)

func _on_dropdown_selected(index: int) -> void:
	if index <= 0:
		return  # "Select Interaction..." or invalid
	
	# Skip disabled items
	if dropdown.is_item_disabled(index):
		dropdown.selected = 0
		return
	
	var text = dropdown.get_item_text(index)
	var interaction_type = text.split("(")[0].strip_edges().to_lower()
	interaction_selected.emit(interaction_type)
