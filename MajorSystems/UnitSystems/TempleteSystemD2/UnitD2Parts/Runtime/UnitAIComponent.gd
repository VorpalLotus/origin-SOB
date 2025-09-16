extends RefCounted
class_name UnitAIComponent

# ============================================================================
# RUNTIME AI DATA
# ============================================================================
var unit_id: String = ""
var ai_type: String = "balanced"        # "defensive", "aggressive", "balanced", "afraid"
var retreat_hp_threshold: int = 25      # HP% when AI considers retreating
var uses_abilities: bool = true         # Whether AI uses special abilities

# Runtime state
var current_target_id: String = ""      # Current target for this turn

# ============================================================================
# 🎯 STANDARD TEMPLATE INITIALIZATION INTERFACE
# ============================================================================

func initialize_from_template(template_data: Dictionary) -> bool:
	"""STANDARD INTERFACE: Initialize from template data provided by GameUnitState"""
	print("🏗️ UnitAIComponent: Initializing %s from template" % unit_id)
	
	ai_type = template_data.get("ai_type", "balanced")
	retreat_hp_threshold = template_data.get("retreat_hp_threshold", 25)
	uses_abilities = template_data.get("uses_abilities", true)
	
	# Adjust retreat threshold based on AI type
	match ai_type:
		"afraid":
			retreat_hp_threshold = max(retreat_hp_threshold, 50)  # Always retreats early
		"aggressive":
			retreat_hp_threshold = min(retreat_hp_threshold, 15)  # Fights longer
	
	current_target_id = ""
	
	print("🤖 UnitAIComponent: Initialized %s as %s AI (retreat at %d%% HP)" % [unit_id, ai_type, retreat_hp_threshold])
	return true

# ============================================================================
# CORE AI DECISION METHODS
# ============================================================================

func should_retreat(current_hp_percent: float) -> bool:
	"""Check if AI should retreat based on current HP"""
	return current_hp_percent <= retreat_hp_threshold

func choose_target(available_enemies: Array[String], battle_context: Dictionary) -> String:
	"""Choose target based on AI type"""
	if available_enemies.is_empty():
		return ""
	
	match ai_type:
		"aggressive":
			# Target strongest/highest HP enemy
			return _find_strongest_enemy(available_enemies, battle_context)
		"defensive":
			# Target nearest enemy
			return _find_nearest_enemy(available_enemies, battle_context)
		"afraid":
			# Target weakest enemy
			return _find_weakest_enemy(available_enemies, battle_context)
		"balanced":
			# Target smartly (weakest enemy that's also close)
			return _find_smart_target(available_enemies, battle_context)
		_:
			return available_enemies[0]  # Fallback

func decide_turn_action(available_abilities: Array[String], battle_context: Dictionary) -> Dictionary:
	"""Decide what to do this turn: move+ability OR just ability"""
	var decision = {
		"action_type": "ability_only",  # "move_and_ability" or "ability_only"
		"chosen_ability": "",
		"target_id": "",
		"move_to_position": ""
	}
	
	if not uses_abilities or available_abilities.is_empty():
		# No abilities available, would need to handle basic attacks here
		decision["action_type"] = "move_and_ability"
		decision["chosen_ability"] = "basic_attack"  # or whatever your basic attack is called
		decision["target_id"] = choose_target(_get_enemies_from_context(battle_context), battle_context)
		return decision
	
	# Choose which ability to use
	decision["chosen_ability"] = choose_ability(available_abilities, battle_context)
	decision["target_id"] = choose_target(_get_enemies_from_context(battle_context), battle_context)
	
	# Decide if we need to move first
	if should_move_before_ability(decision["chosen_ability"], decision["target_id"], battle_context):
		decision["action_type"] = "move_and_ability"
		decision["move_to_position"] = get_preferred_position_for_ability(decision["chosen_ability"], decision["target_id"], battle_context)
	else:
		decision["action_type"] = "ability_only"
	
	return decision

func choose_ability(available_abilities: Array[String], battle_context: Dictionary) -> String:
	"""Choose which ability to use based on AI type and situation"""
	if available_abilities.is_empty():
		return ""
	
	# Get current unit's HP for decision making
	var my_hp_percent = battle_context.get("my_hp_percent", 100.0)
	
	# Filter abilities by situation
	var offensive_abilities = _filter_offensive_abilities(available_abilities, battle_context)
	var defensive_abilities = _filter_defensive_abilities(available_abilities, battle_context)
	var healing_abilities = _filter_healing_abilities(available_abilities, battle_context)
	
	match ai_type:
		"aggressive":
			# Prefer offensive abilities, only heal if very low
			if my_hp_percent < 20 and not healing_abilities.is_empty():
				return healing_abilities[randi() % healing_abilities.size()]
			elif not offensive_abilities.is_empty():
				return offensive_abilities[randi() % offensive_abilities.size()]
			else:
				return available_abilities[randi() % available_abilities.size()]
		
		"defensive":
			# Prefer healing and defensive abilities
			if my_hp_percent < 50 and not healing_abilities.is_empty():
				return healing_abilities[randi() % healing_abilities.size()]
			elif not defensive_abilities.is_empty():
				return defensive_abilities[randi() % defensive_abilities.size()]
			elif not offensive_abilities.is_empty():
				return offensive_abilities[randi() % offensive_abilities.size()]
			else:
				return available_abilities[randi() % available_abilities.size()]
		
		"afraid":
			# Strongly prefer healing and defensive, avoid risky abilities
			if my_hp_percent < 70 and not healing_abilities.is_empty():
				return healing_abilities[randi() % healing_abilities.size()]
			elif not defensive_abilities.is_empty():
				return defensive_abilities[randi() % defensive_abilities.size()]
			elif not offensive_abilities.is_empty() and randf() < 0.3:  # Only 30% chance to use offensive
				return offensive_abilities[randi() % offensive_abilities.size()]
			else:
				return available_abilities[randi() % available_abilities.size()]
		
		"balanced":
			# Smart choice based on situation
			if my_hp_percent < 30 and not healing_abilities.is_empty():
				return healing_abilities[randi() % healing_abilities.size()]
			elif my_hp_percent > 70 and not offensive_abilities.is_empty():
				return offensive_abilities[randi() % offensive_abilities.size()]
			else:
				# Mix of all types
				return available_abilities[randi() % available_abilities.size()]
		
		_:
			return available_abilities[randi() % available_abilities.size()]

# ============================================================================
# ABILITY FILTERING HELPERS
# ============================================================================

func _filter_offensive_abilities(abilities: Array[String], context: Dictionary) -> Array[String]:
	"""Filter abilities that are primarily offensive"""
	var offensive = []
	for ability_id in abilities:
		# You'll need to implement ability data lookup based on your system
		var ability_data = context.get("abilities", {}).get(ability_id, {})
		var ability_type = ability_data.get("type", "unknown")
		if ability_type in ["attack", "damage", "offensive", "spell_attack"]:
			offensive.append(ability_id)
	return offensive

func _filter_defensive_abilities(abilities: Array[String], context: Dictionary) -> Array[String]:
	"""Filter abilities that are primarily defensive"""
	var defensive = []
	for ability_id in abilities:
		var ability_data = context.get("abilities", {}).get(ability_id, {})
		var ability_type = ability_data.get("type", "unknown")
		if ability_type in ["defense", "shield", "buff", "protective"]:
			defensive.append(ability_id)
	return defensive

func _filter_healing_abilities(abilities: Array[String], context: Dictionary) -> Array[String]:
	"""Filter abilities that restore HP"""
	var healing = []
	for ability_id in abilities:
		var ability_data = context.get("abilities", {}).get(ability_id, {})
		var ability_type = ability_data.get("type", "unknown")
		if ability_type in ["heal", "restore", "recovery"]:
			healing.append(ability_id)
	return healing

func should_move_before_ability(ability_id: String, target_id: String, battle_context: Dictionary) -> bool:
	"""Determine if we need to move before using an ability"""
	var ability_data = battle_context.get("abilities", {}).get(ability_id, {})
	var ability_range = ability_data.get("range", 1)  # Default melee range
	
	var target_data = battle_context.get("units", {}).get(target_id, {})
	var distance_to_target = target_data.get("distance", 999)
	
	# Need to move if target is out of range
	if distance_to_target > ability_range:
		return true
	
	# Positional preferences based on AI type
	match ai_type:
		"defensive", "afraid":
			# These types might want to move to a safer position even if in range
			var my_position = battle_context.get("my_position", "unknown")
			if my_position == "front" and ability_range > 1:  # Can attack from range
				return true
		"aggressive":
			# Aggressive might want to close distance even if not necessary
			if distance_to_target > 1 and ability_range == 1:  # Melee ability
				return true
	
	return false

func get_preferred_position_for_ability(ability_id: String, target_id: String, battle_context: Dictionary) -> String:
	"""Get the preferred position for using a specific ability"""
	var ability_data = battle_context.get("abilities", {}).get(ability_id, {})
	var ability_range = ability_data.get("range", 1)
	
	match ai_type:
		"aggressive":
			# Get as close as possible for maximum impact
			return "close_to_target"
		"defensive":
			# Stay at max range if possible
			if ability_range > 1:
				return "max_range"
			else:
				return "defensive_position"
		"afraid":
			# Stay as far back as possible while still in range
			return "max_range"
		"balanced":
			# Optimal range for the ability
			if ability_range == 1:
				return "close_to_target"
			else:
				return "optimal_range"
		_:
			return "any"

func _get_enemies_from_context(battle_context: Dictionary) -> Array[String]:
	"""Extract enemy IDs from battle context"""
	var enemies: Array[String] = []
	var all_units = battle_context.get("units", {})
	for unit_id in all_units.keys():
		var unit_data = all_units[unit_id]
		if unit_data.get("is_enemy", false):
			enemies.append(unit_id)
	return enemies

# ============================================================================
# TARGET SELECTION HELPERS
# ============================================================================

func _find_strongest_enemy(enemies: Array[String], context: Dictionary) -> String:
	"""Find enemy with highest HP"""
	var best_target = enemies[0]
	var highest_hp = 0.0
	
	for enemy_id in enemies:
		var enemy_data = context.get("units", {}).get(enemy_id, {})
		var hp_percent = enemy_data.get("hp_percent", 0.0)
		if hp_percent > highest_hp:
			highest_hp = hp_percent
			best_target = enemy_id
	
	return best_target

func _find_weakest_enemy(enemies: Array[String], context: Dictionary) -> String:
	"""Find enemy with lowest HP"""
	var best_target = enemies[0]
	var lowest_hp = 100.0
	
	for enemy_id in enemies:
		var enemy_data = context.get("units", {}).get(enemy_id, {})
		var hp_percent = enemy_data.get("hp_percent", 100.0)
		if hp_percent < lowest_hp:
			lowest_hp = hp_percent
			best_target = enemy_id
	
	return best_target

func _find_nearest_enemy(enemies: Array[String], context: Dictionary) -> String:
	"""Find closest enemy"""
	var best_target = enemies[0]
	var shortest_distance = 999.0
	
	for enemy_id in enemies:
		var enemy_data = context.get("units", {}).get(enemy_id, {})
		var distance = enemy_data.get("distance", 999.0)
		if distance < shortest_distance:
			shortest_distance = distance
			best_target = enemy_id
	
	return best_target

func _find_smart_target(enemies: Array[String], context: Dictionary) -> String:
	"""Find best target using balanced criteria"""
	var best_target = enemies[0]
	var best_score = -1.0
	
	for enemy_id in enemies:
		var enemy_data = context.get("units", {}).get(enemy_id, {})
		var hp_percent = enemy_data.get("hp_percent", 100.0)
		var distance = enemy_data.get("distance", 999.0)
		
		# Score = prioritize low HP enemies that are close
		var score = (100.0 - hp_percent) * 0.7 + (100.0 - distance) * 0.3
		
		if score > best_score:
			best_score = score
			best_target = enemy_id
	
	return best_target

# ============================================================================
# SIMPLE BATTLE METHODS
# ============================================================================

func start_turn():
	"""Called at start of AI's turn"""
	current_target_id = ""  # Clear target so we choose fresh each turn

func set_target(target_id: String):
	"""Set current target"""
	current_target_id = target_id

func get_current_target() -> String:
	"""Get current target"""
	return current_target_id

# ============================================================================
# QUERY METHODS
# ============================================================================

func get_ai_info() -> Dictionary:
	"""Get basic AI information"""
	return {
		"ai_type": ai_type,
		"retreat_threshold": retreat_hp_threshold,
		"uses_abilities": uses_abilities,
		"current_target": current_target_id
	}

func is_aggressive() -> bool:
	return ai_type == "aggressive"

func is_defensive() -> bool:
	return ai_type == "defensive"

func is_afraid() -> bool:
	return ai_type == "afraid"

func is_balanced() -> bool:
	return ai_type == "balanced"

# ============================================================================
# DEBUG AND UTILITY
# ============================================================================

func debug_info() -> String:
	"""Get debug information about this AI component"""
	return "AI: %s (retreat at %d%% HP)" % [ai_type.capitalize(), retreat_hp_threshold]

func get_component_type() -> String:
	"""Get component type for GameUnitState"""
	return "ai"

func validate_component() -> bool:
	"""Validate component data integrity"""
	var valid_types = ["defensive", "aggressive", "balanced", "afraid"]
	if not valid_types.has(ai_type):
		print("❌ UnitAIComponent: Invalid ai_type '%s' for unit %s" % [ai_type, unit_id])
		return false
	
	if retreat_hp_threshold < 0 or retreat_hp_threshold > 100:
		print("❌ UnitAIComponent: Invalid retreat_hp_threshold %d for unit %s" % [retreat_hp_threshold, unit_id])
		return false
	
	return true

# ============================================================================
# STATIC HELPER METHODS
# ============================================================================

static func create_default_component(target_unit_id: String) -> UnitAIComponent:
	"""Create a component with default balanced AI"""
	var component = UnitAIComponent.new()
	component.unit_id = target_unit_id
	component.ai_type = "balanced"
	component.retreat_hp_threshold = 25
	component.uses_abilities = true
	return component

static func create_aggressive_ai(target_unit_id: String) -> UnitAIComponent:
	"""Create an aggressive AI"""
	var component = UnitAIComponent.new()
	component.unit_id = target_unit_id
	component.ai_type = "aggressive"
	component.retreat_hp_threshold = 15
	component.uses_abilities = true
	return component

static func create_afraid_ai(target_unit_id: String) -> UnitAIComponent:
	"""Create a fearful AI"""
	var component = UnitAIComponent.new()
	component.unit_id = target_unit_id
	component.ai_type = "afraid"
	component.retreat_hp_threshold = 60
	component.uses_abilities = false
	return component
