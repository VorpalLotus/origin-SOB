# ============================================================================
# SIMPLE MESSENGER AREA 2D - Click to interact
# ============================================================================
extends Area2D
class_name MessengerArea2D

# ============================================================================
# EXPORTS
# ============================================================================
@export var messenger_id: String = ""
@export var character_name: String = "Messenger"
@export_multiline var greeting_text: String = "Hello! What would you like to do?"
@export var character_portrait: Texture2D
@export var available_arcs: Array[SimpleArcResource] = []

# ============================================================================
# SETUP
# ============================================================================
func _ready():
	if messenger_id.is_empty():
		messenger_id = name
	
	add_to_group("story_map_messenger")
	input_event.connect(_on_input_event)
	
	print("💬 MessengerArea2D ready: %s" % messenger_id)

# ============================================================================
# CLICK INTERACTION
# ============================================================================
func _on_input_event(viewport: Node, event: InputEvent, shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		print("🖱️ Clicked messenger: %s" % messenger_id)
		EventBus.story_map_messenger_selected.emit(messenger_id)

# ============================================================================
# ARC SYSTEM
# ============================================================================
func get_available_arcs() -> Array[SimpleArcResource]:
	var global_game_state = get_node_or_null("/root/GlobalGameState")
	if not global_game_state:
		return available_arcs
	
	var available: Array[SimpleArcResource] = []
	for arc in available_arcs:
		if arc and not global_game_state.is_arc_completed(arc.arc_id):
			available.append(arc)
	
	return available

func get_available_arc_count() -> int:
	return get_available_arcs().size()

func is_messenger_available() -> bool:
	return get_available_arc_count() > 0
