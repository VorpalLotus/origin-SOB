class_name BattleEventBusSpawningHelpers
extends RefCounted

## Spawning Helper for BattleEventBus
## Handles enemy spawning, unit creation, death sequences, and visual spawning

var battle_event_bus: BattleEventBus

func _init(event_bus: BattleEventBus = null):
	battle_event_bus = event_bus

func initialize(event_bus: BattleEventBus):
	"""Initialize with event bus reference"""
	battle_event_bus = event_bus

# ==========================================================================
