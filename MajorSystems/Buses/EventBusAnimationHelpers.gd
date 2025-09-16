# ============================================================================
# EVENTBUS ANIMATION HELPERS - CORRECTED VERSION
# ============================================================================
# Role: Simple interface for triggering animations without knowing the manager
# Usage: EventBus.Anim.trigger_combat(unit_id, "attack")

extends Node
class_name EventBusAnimationHelpers

# ============================================================================
# DEPENDENCIES
# ============================================================================
var event_bus: Node

func _init():
	# Default constructor - event_bus set externally by EventBus
	pass

func _initialize():
	"""Initialize the animation helper module"""
	if not event_bus:
		push_error("EventBusAnimationHelpers: No EventBus reference provided")
		return
	
	print("🎬 EventBusAnimationHelpers: Initialized animation API")

# ============================================================================
# ANIMATION TRIGGERS
# ============================================================================

func trigger_combat(unit_id: String, anim_id: String, ctx: Dictionary = {}):
	"""Trigger combat animation (attack, hurt, die, cast, etc)"""
	if event_bus:
		event_bus.emit_signal("combat_animation_triggered", unit_id, anim_id, ctx)

func trigger_movement(unit_id: String, anim_id: String = "walk", ctx: Dictionary = {}):
	"""Trigger movement animation (walk, run, etc)"""
	if event_bus:
		event_bus.emit_signal("movement_animation_triggered", unit_id, anim_id, ctx)

func trigger_social(unit_id: String, anim_id: String, ctx: Dictionary = {}):
	"""Trigger social animation (charm, kiss, hug, etc)"""
	if event_bus:
		event_bus.emit_signal("social_animation_triggered", unit_id, anim_id, ctx)

func trigger_status(unit_id: String, anim_id: String, ctx: Dictionary = {}):
	"""Trigger status effect animation (poison, heal, buff, etc)"""
	if event_bus:
		event_bus.emit_signal("status_animation_triggered", unit_id, anim_id, ctx)

# ============================================================================
# ANIMATION LIFECYCLE EVENTS
# ============================================================================

func started(anim_id: String, unit_id: String, category: String):
	"""Report animation started"""
	if event_bus:
		event_bus.emit_signal("animation_started", anim_id, unit_id, category)

func completed(anim_id: String, unit_id: String, category: String):
	"""Report animation completed"""
	if event_bus:
		event_bus.emit_signal("animation_completed", anim_id, unit_id, category)

func interrupted(anim_id: String, unit_id: String, category: String, reason: String):
	"""Report animation interrupted"""
	if event_bus:
		event_bus.emit_signal("animation_interrupted", anim_id, unit_id, category, reason)

# ============================================================================
# ANIMATION CONTROL
# ============================================================================

func stop(unit_id: String, category: String = "", reason: String = "manual"):
	"""Stop animation on unit"""
	if event_bus:
		event_bus.emit_signal("animation_stop_requested", unit_id, category, reason)

func stop_all(category: String = "", reason: String = "manual"):
	"""Stop all animations in category"""
	if event_bus:
		event_bus.emit_signal("animation_stop_all_requested", category, reason)

# ============================================================================
# STANDARD ANIMATION SET - Matching UnitD2 Template Structure
# ============================================================================

func idle(unit_id: String):
	"""idle animation"""
	trigger_movement(unit_id, "idle")

func move(unit_id: String, direction: String = ""):
	"""Movement animation (walk/run)"""
	trigger_movement(unit_id, "move", {"direction": direction})

func attack(unit_id: String, target_id: String = ""):
	"""Attack animation (covers both physical and magical)"""
	trigger_combat(unit_id, "attack", {"target": target_id})

func charm(unit_id: String, target_id: String = ""):
	"""Charm animation"""
	trigger_social(unit_id, "charm", {"target": target_id})

func sexual_acts(unit_id: String, target_id: String = ""):
	"""Sexual acts animation"""
	trigger_social(unit_id, "sexual_acts", {"target": target_id})

func cast(unit_id: String, spell_id: String = ""):
	"""Spell casting animation"""
	trigger_combat(unit_id, "cast", {"spell": spell_id})

func defend(unit_id: String):
	"""Defensive stance animation"""
	trigger_combat(unit_id, "defend")

func use_item(unit_id: String, item_id: String = ""):
	"""Item use animation"""
	trigger_combat(unit_id, "item", {"item": item_id})

# ============================================================================
# LEGACY/BACKWARD COMPATIBILITY
# ============================================================================

func attack_basic(unit_id: String, target_id: String = ""):
	"""Legacy: maps to attack"""
	attack(unit_id, target_id)

func attack_magic(unit_id: String, spell_id: String = ""):
	"""Legacy: maps to cast"""
	cast(unit_id, spell_id)

func walk(unit_id: String, direction: String = ""):
	"""Legacy: maps to move"""
	move(unit_id, direction)

func hurt(unit_id: String, damage: int = 0):
	"""Hurt/damage taken"""
	trigger_combat(unit_id, "hurt", {"damage": damage})

func die(unit_id: String, cause: String = ""):
	"""Death animation"""
	trigger_combat(unit_id, "die", {"cause": cause})

# ============================================================================
# SITUATIONAL ANIMATIONS (may not have dedicated SpriteFrames)
# ============================================================================

func heal(unit_id: String, amount: int = 0):
	"""Healing animation - may use cast or idle frames"""
	trigger_status(unit_id, "heal", {"amount": amount})

func victory(unit_id: String):
	"""Victory celebration - may use charm or idle frames"""
	trigger_social(unit_id, "victory")

func defeat(unit_id: String):
	"""Defeat/surrender - may use defend or idle frames"""
	trigger_combat(unit_id, "defeat")
