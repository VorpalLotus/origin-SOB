# =============================================================================
# EVENTBUS - Centralized Signal Management
# =============================================================================
# Purpose: Global event coordination for cross-system communication
# Organized by functional domains with clear categorization
# 
# NOTE: Some signals may appear redundant but serve different UI contexts,
# menu types, or slightly different behaviors. Each has a specific purpose.
# =============================================================================

extends Node

# =============================================================================
# UNIT LIFECYCLE & MANAGEMENT
# =============================================================================

# Unit Creation & Destruction
signal unit_created(unit_id: String, base_data: Dictionary)
signal unit_spawned(unit_data: Dictionary, tile_position: Vector2i, is_player_controlled: bool)
signal unit_destroyed(unit_id: String)
signal unit_removed(unit_id: String, reason: String)
signal unit_removed_from_army(unit_id: String)  # NOTE: Different from unit_removed - specifically for army roster management
signal unit_revived(unit_id: String, method: String)

# Unit Progression
signal exp_gained(unit_id: String, amount: int, source: String, action_type: String)
signal level_up(unit_id: String, old_level: int, new_level: int, stat_gains: Dictionary)
signal skill_learned(unit_id: String, skill_id: String, learned_at_level: int)

# =============================================================================
# EQUIPMENT & INVENTORY
# =============================================================================

signal equipment_requested(unit_id: String)  # NOTE: Opens unit-specific equipment screen
signal army_equipment_requested()  # NOTE: Opens army-wide equipment management screen
signal equipment_equipped(unit_id: String, slot: String, item: Resource)
signal equipment_unequipped(unit_id: String, slot: String)
signal equipment_changed(unit_id: String, slot: String, old_item: Resource, new_item: Resource)  # NOTE: Fires after equip/unequip for UI updates
signal equipment_passives_updated(unit_id: String, new_passives: Array[String])
signal equipment_tags_updated(unit_id: String, new_tags: Array[String])
signal item_picked_up(unit_id: String, item_id: String, tile_position: Vector2i)

# =============================================================================
# BOND & RELATIONSHIP SYSTEM
# =============================================================================

# Bond Mechanics
signal bond_level_changed(unit_id: String, old_level: int, new_level: int)  # NOTE: Single unit bond level (for UI displays)
signal bond_increased(unit_a: String, unit_b: String, amount: float, source: String)  # NOTE: Incremental bond increase event
signal unit_bond_score_changed(unit_a: String, unit_b: String, new_level: float)  # NOTE: Raw score change (decimal values)
signal unit_bond_level_up(unit_a: String, unit_b: String, new_level: int, old_level: int)  # NOTE: Discrete level up event
signal unit_bond_level_down(unit_a: String, unit_b: String, new_level: int, old_level: int)  # NOTE: Discrete level down event

# Bond Interactions
signal bond_interaction_attempted(source_unit: String, target_unit: String, interaction_type: String, success: bool)
signal bond_interaction_blocked(source_unit_id: String, target_unit_id: String, interaction_type: String, reason: String)
signal interaction_dropdown_requested(source_unit_id: String, target_unit_id: String)  # NOTE: Opens interaction menu dropdown
signal first_interaction_bonus_applied(unit_id: String, target_id: String, bonus_amount: float)

# Bonded Units
signal bonded_unit_unlocked(unit_id: String, member_ids: Array[String])
signal bonded_unit_recruited(unit_id: String)
signal bonded_unit_pregnancy_started(unit_id: String)  # NOTE: Different from regular pregnancy - affects bonded unit mechanics
signal bonded_unit_pregnancy_ended(unit_id: String)  # NOTE: Different from regular pregnancy - affects bonded unit mechanics

# =============================================================================
# CHARM & ROMANCE SYSTEM
# =============================================================================

signal charm_attempted(charmer: String, target: String, success: bool)  # NOTE: Real-time charm attempt event
signal charm_attempt_recorded(charmer_id: String, target_id: String, success: bool)  # NOTE: For statistics/history tracking
signal charm_heart_capacity_upgraded(unit_id: String, upgrades: int, new_max: int)
signal charm_hearts_initialized(unit_id: String, heart_data: Dictionary)
signal sexual_compatibility_checked(unit_a_id: String, unit_b_id: String, compatible: bool)

# =============================================================================
# PREGNANCY & BIRTH SYSTEM
# =============================================================================

signal pregnancy_rolled(mother: String, father: String, success: bool, chance: float)  # NOTE: The dice roll event
signal pregnancy_started(mother: String, father: String, scion_id: String, turn_started: int)  # NOTE: Actual pregnancy begins
signal pregnancy_ended(child_id: String, parents: Array[String], traits: Array[String], turn_born: int)  # NOTE: Pregnancy completion
signal birth_occurred(child_id: String, parents: Array[String], traits: Array[String], turn_born: int)  # NOTE: Birth ceremony/event (different UI than pregnancy_ended)

# =============================================================================
# STORY & NARRATIVE PROGRESSION
# =============================================================================

# Story Flow
signal story_flag_set(flag_id: String, value: Variant)
signal dialogue_triggered(node_id: String, context: Dictionary)  # NOTE: Auto-triggered dialogue
signal dialogue_ended(node_id: String, result: Dictionary)
signal dialogue_requested(dialogue_data: Dictionary)  # NOTE: Player-initiated dialogue request
signal scene_transition(to_scene: String, reason: String)

# Map & Arc Progression
signal map_completed(map_data: Dictionary)
signal map_unlocked(map_data: Dictionary)
signal arc_start_requested(arc_id: String, source: String)  # NOTE: Request to start arc (may be denied)
signal arc_unlock_requested(arc_id: String, source: String)  # NOTE: Request to unlock arc (different from starting)

# Cutscenes
signal cutscene_started(cutscene_id: String)
signal cutscene_ended(cutscene_id: String)

# =============================================================================
# MERCHANT & TRADING SYSTEM
# =============================================================================

signal merchant_interaction_started(merchant_id: String)  # NOTE: Opens merchant dialogue/intro
signal merchant_interaction_ended(merchant_id: String)  # NOTE: Closes merchant interaction completely
signal merchant_selected(merchant_id: String, inventory: Resource)  # NOTE: Opens merchant shop interface
signal item_purchased(item: Resource, merchant_id: String, price: int)  # NOTE: Completed purchase event
signal item_sold(item: Resource, merchant_id: String, price: int)  # NOTE: Completed sale event
signal item_purchase_requested(item: Resource, merchant_id: String)  # NOTE: Purchase attempt (may fail)
signal item_sell_requested(item: Resource, merchant_id: String)  # NOTE: Sale attempt (may fail)
signal merchant_transaction_completed(transaction_type: String, item: Resource, price: int)  # NOTE: Generic transaction completion

# =============================================================================
# UI & INTERFACE EVENTS
# =============================================================================
signal unit_context_menu_requested(unit_id: String)  # NOTE: Right-click context menu
signal story_map_unit_selected(unit_id: String)  # NOTE: Unit selection in story map view
signal story_map_merchant_selected(merchant_id: String)  # NOTE: Merchant selection in story map view
signal story_map_messenger_selected(messenger_id: String)  # NOTE: Messenger selection in story map view
signal army_roster_requested()  # NOTE: Opens full army roster screen
signal close_all_menus()  # NOTE: Emergency close all menus signal
signal menu_close_requested()
# =============================================================================
# GAME STATE & FLOW
# =============================================================================

signal time_changed(old_time: int, new_time: int, turn_number: int)
signal victory(reason: String)
signal defeat(reason: String)
signal permadeath_disabled(revived_count: int)
signal battle_initialization_failed(reason: String)

# =============================================================================
# HELPER MODULES
# =============================================================================

var Bond: EventBusBondHelpers
var State: EventBusStateHelpers
var Debug: EventBusDebugHelpers

# =============================================================================
# INITIALIZATION
# =============================================================================

func _ready():
	_initialize_helper_modules()
	_print_initialization_summary()

func _initialize_helper_modules():
	"""Initialize all helper modules with EventBus reference"""
	Bond = EventBusBondHelpers.new()
	State = EventBusStateHelpers.new()
	Debug = EventBusDebugHelpers.new()
	
	# Pass EventBus reference to each module
	Bond.event_bus = self
	State.event_bus = self
	Debug.event_bus = self
	
	# Initialize modules
	Bond._initialize()
	State._initialize()
	Debug._initialize()

# =============================================================================
# UTILITY METHODS
# =============================================================================

func connect_event(signal_name: String, callable: Callable, flags: int = 0):
	"""Convenience method for connecting events with debug logging"""
	Debug.connect_event(signal_name, callable, flags)

func get_signal_count() -> int:
	"""Get total number of signals in EventBus"""
	return get_signal_list().size()

func get_signals_by_category() -> Dictionary:
	"""Get signals organized by category for debugging"""
	return {
		"Unit Lifecycle": 6,
		"Equipment & Inventory": 8,
		"Bond & Relationship": 12,  # Updated count
		"Charm & Romance": 5,
		"Pregnancy & Birth": 4,
		"Story & Narrative": 9,
		"Merchant & Trading": 8,  # Updated count
		"UI & Interface": 6,  # Updated count
		"Game State & Flow": 5
	}

func _print_initialization_summary():
	"""Print initialization summary with redundancy explanation"""
	var categories = get_signals_by_category()
	var total_signals = get_signal_count()
	
	print("=== EVENTBUS INITIALIZED ===")
	print("Total Signals: %d" % total_signals)
	print("Categories:")
	for category in categories:
		print("  %s: %d signals" % [category, categories[category]])
	print("")
	print("NOTE: Some signals may appear similar but serve")
	print("different UI contexts, menu types, or behaviors.")
	print("Each redundancy is intentional and documented.")
	print("============================")

# =============================================================================
# DEBUG METHODS
# =============================================================================

func debug_eventbus_status():
	"""Debug current EventBus status"""
	Debug.debug_enhanced_eventbus()
	
func list_all_signals() -> Array[String]:
	"""Get list of all signal names"""
	var signal_names: Array[String] = []
	for signal_info in get_signal_list():
		signal_names.append(signal_info.name)
	return signal_names

func validate_signal_connections() -> Dictionary:
	"""Validate all signal connections for debugging"""
	var validation_result = {
		"total_signals": get_signal_count(),
		"connected_signals": 0,
		"unconnected_signals": []
	}
	
	for signal_info in get_signal_list():
		var connections = get_signal_connection_list(signal_info.name)
		if connections.size() > 0:
			validation_result.connected_signals += 1
		else:
			validation_result.unconnected_signals.append(signal_info.name)
	
	return validation_result

func explain_signal_redundancies() -> Dictionary:
	"""Explain why certain signals appear redundant"""
	return {
		"equipment_requested vs army_equipment_requested": "Different UI screens - individual unit vs army-wide equipment management",
		"bond_level_changed vs unit_bond_level_up": "Single unit bond display vs specific relationship level events",
		"bond_increased vs unit_bond_score_changed": "Incremental changes vs raw score updates for different UI components",
		"pregnancy_ended vs birth_occurred": "Mechanical completion vs ceremonial birth event with different UI",
		"bonded_unit_pregnancy vs regular pregnancy": "Different mechanics for bonded units vs individual units",
		"dialogue_triggered vs dialogue_requested": "Auto-triggered story dialogue vs player-initiated conversations",
		"merchant_interaction_started vs merchant_selected": "Dialogue/intro sequence vs opening shop interface",
		"item_purchased vs item_purchase_requested": "Completed transaction vs attempted transaction (may fail)",
		"charm_attempted vs charm_attempt_recorded": "Real-time event vs historical record keeping",
		"unit_removed vs unit_removed_from_army": "General removal vs specific army roster management"
	}
